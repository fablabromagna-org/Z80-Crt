// =============================================================================
// Z80-Crt - SoC minimo Z80 su Tang Nano 9K
//
//   Clock : 27 MHz -> PLL -> 32,4 MHz (clock di sistema = clock pixel LCD)
//   CPU   : TV80 (core Z80 in Verilog), 32,4 MHz / CPU_DIV = 8,1 MHz
//   ROM   : 8 KB  @ 0000h-1FFFh  (BSRAM, inizializzata da rom.hex in sintesi)
//   VIDEO : 4 KB  @ 4000h-4FFFh  caratteri 4000h, attributi 4800h (80x24)
//   RAM   : 8000h-EFFFh  28 KB in PSRAM (ultimi 32 KB del die, banchi 508-511)
//           F000h-FFFFh   4 KB "veloce" in BSRAM: stack e variabili del
//                         monitor (FE00h-FFFFh), routine critiche dei programmi
//   PSRAM : finestra di 8 KB @ 2000h-3FFFh sui 4 MB della PSRAM interna
//           (primo die), scelta con il registro di banco (512 banchi)
//   I/O   : 00h      LED (scrittura: bit 0..5 = LED 1..6, 1 = acceso)
//           90h/91h  cursore: colonna (0-79) / riga (0-24)
//           92h      bit0 = cursore visibile
//           93h      bit0 = schermo capovolto di 180 gradi
//           80h/81h  UART compatibile MC6850 (stato/controllo, dati)
//                    stato bit0 = RDRF (carattere ricevuto)
//                    stato bit1 = TDRE (trasmettitore libero)
//                    la UART e' collegata alla USB-seriale della scheda
//           A0h/A1h  banco PSRAM: bit 7..0 / bit 0 = bit 8 (lettura e scrittura)
//           B0h/B1h  contatore dei millisecondi (16 bit). Leggere prima B0h:
//                    la lettura di B0h "fotografa" anche il byte alto per B1h
//   Reset : pulsante S2 (pin 4) + power-on reset
// =============================================================================
module top #(
    parameter CLK_HZ  = 32_400_000,
    parameter BAUD    = 115_200,
    parameter CPU_DIV = 4,           // 32,4 MHz / 4 = 8,1 MHz
    parameter FLIP    = 1            // 1 = schermo capovolto all'accensione (default: il display e' montato cosi')
)(
    input  wire       xtal,          // 27 MHz
    input  wire       rst_n_btn,     // S2, attivo basso
    input  wire       uart_rx,
    output wire       uart_tx,
    output wire [5:0] led,           // attivi bassi sulla scheda

    output wire       lcd_clk,
    output wire       lcd_de,
    output wire       lcd_hs,
    output wire       lcd_vs,
    output wire [4:0] lcd_r,
    output wire [5:0] lcd_g,
    output wire [4:0] lcd_b,

    // PSRAM interna al GW1NR-9: nomi "magici" che Gowin collega da solo
    // ai due die di HyperRAM (non servono vincoli nel .cst)
    output wire [1:0]  O_psram_ck,
    output wire [1:0]  O_psram_ck_n,
    inout  wire [1:0]  IO_psram_rwds,
    inout  wire [15:0] IO_psram_dq,
    output wire [1:0]  O_psram_reset_n,
    output wire [1:0]  O_psram_cs_n
);

    // ------------------------------------------------------------------ clock
    wire clk;                        // 32,4 MHz: sistema, CPU, LCD
    wire mclk, mclk_p;               // 64,8 MHz e 64,8 MHz sfasato di 90 gradi: PSRAM
`ifdef SIM
    assign clk    = xtal;            // in simulazione niente PLL
    assign mclk   = xtal;
    assign mclk_p = xtal;
`else
    // 27 MHz * 12 / 5 = 64,8 MHz (VCO 518,4 MHz con ODIV 8)
    //   CLKOUT  = 64,8 MHz        controller PSRAM (la PSRAM vuole 50-160 MHz)
    //   CLKOUTP = 64,8 MHz a 90'  clock verso la PSRAM
    //   CLKOUTD = 64,8 / 2 = 32,4 MHz  clock di sistema (come prima)
    rPLL #(
        .FCLKIN("27"), .DEVICE("GW1NR-9C"),
        .IDIV_SEL(4), .FBDIV_SEL(11), .ODIV_SEL(8),
        .DYN_IDIV_SEL("false"), .DYN_FBDIV_SEL("false"), .DYN_ODIV_SEL("false"),
        .DYN_SDIV_SEL(2), .CLKOUTD_SRC("CLKOUT"), .CLKOUTD3_SRC("CLKOUT"),
        .PSDA_SEL("0100"), .DYN_DA_EN("false"), .DUTYDA_SEL("1000"),
        .CLKOUT_FT_DIR(1'b1), .CLKOUTP_FT_DIR(1'b1),
        .CLKOUT_DLY_STEP(0), .CLKOUTP_DLY_STEP(0),
        .CLKFB_SEL("internal"),
        .CLKOUT_BYPASS("false"), .CLKOUTP_BYPASS("false"), .CLKOUTD_BYPASS("false")
    ) pll (
        .CLKOUT(mclk), .LOCK(), .CLKOUTP(mclk_p), .CLKOUTD(clk), .CLKOUTD3(),
        .RESET(1'b0), .RESET_P(1'b0), .CLKIN(xtal), .CLKFB(1'b0),
        .FBDSEL(6'd0), .IDSEL(6'd0), .ODSEL(6'd0),
        .PSDA(4'd0), .DUTYDA(4'd0), .FDLY(4'd0)
    );
`endif
    assign lcd_clk = clk;

    // ------------------------------------------------------------------ reset
    reg [15:0] por = 16'd0;
    wire       por_done = &por;
    always @(posedge clk) if (!por_done) por <= por + 16'd1;

    reg [1:0] btn_sync = 2'b11;
    always @(posedge clk) btn_sync <= {btn_sync[0], rst_n_btn};

    wire reset_n = por_done & btn_sync[1];

    // --------------------------------------------------------- clock enable CPU
    // Anello a scorrimento con un solo bit a 1: cpu_en vale 1 un clock ogni
    // CPU_DIV. syn_preserve/syn_keep impediscono a Gowin di "fondere" questo
    // segnale con la logica della CPU (con il vecchio core T80 lo faceva male).
    reg  [CPU_DIV-1:0] en_ring /* synthesis syn_preserve=1 */;
    initial en_ring = 1;
    always @(posedge clk) en_ring <= {en_ring[CPU_DIV-2:0], en_ring[CPU_DIV-1]};
    wire cpu_en /* synthesis syn_keep=1 */;
    assign cpu_en = en_ring[CPU_DIV-1];

    // -------------------------------------------------------------------- CPU
    wire        m1_n, mreq_n, iorq_n, rd_n, wr_n, rfsh_n, halt_n, busak_n;
    wire [15:0] A;
    wire [7:0]  cpu_do;
    reg  [7:0]  cpu_di;
    wire        ps_wait_n;                 // WAIT dalla PSRAM (vedi sotto)

    // Core Z80: TV80 (Verilog, github.com/hutch31/tv80).
    // (Il T80 in VHDL, provato prima, veniva sintetizzato male da Gowin.)
    tv80se #(.Mode(0), .T2Write(1), .IOWait(1)) cpu (
        .reset_n (reset_n),
        .clk     (clk),
        .cen     (cpu_en),
        .wait_n  (ps_wait_n),
        .int_n   (1'b1),
        .nmi_n   (1'b1),
        .busrq_n (1'b1),
        .m1_n    (m1_n),
        .mreq_n  (mreq_n),
        .iorq_n  (iorq_n),
        .rd_n    (rd_n),
        .wr_n    (wr_n),
        .rfsh_n  (rfsh_n),
        .halt_n  (halt_n),
        .busak_n (busak_n),
        .A       (A),
        .di      (cpu_di),
        .dout    (cpu_do)
    );

    // ----------------------------------------------------------------- memoria
    wire rom_sel = (A[15:13] == 3'b000);   // 0000h-1FFFh
    wire ram_sel =  A[15];                 // 8000h-FFFFh
    wire vid_sel = (A[15:12] == 4'h4);     // 4000h-4FFFh
    wire ps_sel  = (A[15:13] == 3'b001);   // 2000h-3FFFh  finestra PSRAM

    wire [7:0] rom_q;
    rom u_rom (
        .clk  (clk),
        .addr (A[12:0]),
        .dout (rom_q)
    );

    // RAM veloce in BSRAM: F000h-FFFFh
    wire fast_sel = (A[15:12] == 4'hF);
    reg [7:0] fram [0:4095];
    reg [7:0] fram_q;
    always @(posedge clk) begin
        if (!mreq_n && !wr_n && fast_sel)
            fram[A[11:0]] <= cpu_do;
        fram_q <= fram[A[11:0]];
    end

    // ----------------------------------------------------------- video LCD
    wire [7:0] vid_q;
    reg  [6:0] cur_x = 7'd0;
    reg  [4:0] cur_y = 5'd0;
    reg        vflip = FLIP;
    reg        cur_en = 1'b0;

    lcd_text u_lcd (
        .clk       (clk),
        .cpu_we    (!mreq_n && !wr_n && vid_sel),
        .cpu_addr  (A[11:0]),
        .cpu_wdata (cpu_do),
        .cpu_rdata (vid_q),
        .cur_x     (cur_x),
        .cur_y     (cur_y),
        .cur_en    (cur_en),
        .flip      (vflip),
        .lcd_de    (lcd_de),
        .lcd_hs    (lcd_hs),
        .lcd_vs    (lcd_vs),
        .lcd_r     (lcd_r),
        .lcd_g     (lcd_g),
        .lcd_b     (lcd_b)
    );

    // ------------------------------------------------------------------- PSRAM
    // Lo Z80 (32,4 MHz) chiede, il controller (64,8 MHz, stesso PLL) esegue.
    // Le due parti si parlano con due "bandierine" a commutazione: req_t
    // cambia quando c'e' una richiesta nuova, ack_t quando e' finita.
    //   lettura : WAIT basso finche' il dato non arriva (~250-400 ns)
    //   scrittura: "postata", lo Z80 prosegue subito; aspetta solo se la
    //              scrittura precedente non e' ancora finita
    reg  [8:0]  ps_bank = 9'd0;            // porte A0h/A1h
    // accessi alla PSRAM: finestra 2000h-3FFFh e RAM 8000h-EFFFh
    wire        ps_cyc  = !mreq_n && (ps_sel || (ram_sel && !fast_sel)) &&
                          (!rd_n || !wr_n);
    reg         ps_done = 1'b0;            // questo ciclo CPU e' gia' servito
    reg         ps_rdw  = 1'b0;            // lettura in attesa del dato
    reg  [7:0]  ps_q    = 8'hFF;
    reg         req_t   = 1'b0, req_we = 1'b0;
    reg  [21:0] req_addr = 22'd0;
    reg  [7:0]  req_din  = 8'd0;
    wire        ack_t;
    wire [7:0]  m_q;
    reg         ack_seen = 1'b0;
    wire        ps_pending = (req_t != ack_seen);
    assign      ps_wait_n  = !(ps_cyc && !ps_done);

    always @(posedge clk) begin
        if (!ps_cyc) ps_done <= 1'b0;
        if (ack_t != ack_seen) begin           // il controller ha finito
            ack_seen <= ack_t;
            if (ps_rdw) begin
                ps_q    <= m_q;
                ps_rdw  <= 1'b0;
                ps_done <= 1'b1;
            end
        end else if (ps_cyc && !ps_done && !ps_rdw && !ps_pending) begin
            req_t    <= ~req_t;
            req_we   <= !wr_n;
            req_addr <= ps_sel ? {ps_bank, A[12:0]} : {7'h7F, A[14:0]};
            req_din  <= cpu_do;
            if (!wr_n) ps_done <= 1'b1;        // scrittura postata
            else       ps_rdw  <= 1'b1;
        end
        if (!reset_n) begin
            ps_done <= 1'b0;
            ps_rdw  <= 1'b0;
        end
    end

    // lato controller (64,8 MHz)
    wire        m_busy;
    wire [15:0] m_dout;
    reg  [1:0]  ms = 2'd0;
    reg         req_seen = 1'b0, ack_r = 1'b0;
    reg         m_read = 1'b0, m_write = 1'b0;
    reg  [7:0]  m_q_r = 8'hFF;
    assign ack_t = ack_r;
    assign m_q   = m_q_r;

    always @(posedge mclk) begin
        m_read  <= 1'b0;
        m_write <= 1'b0;
        case (ms)
            2'd0: if (req_t != req_seen && !m_busy) begin
                      if (req_we) m_write <= 1'b1; else m_read <= 1'b1;
                      ms <= 2'd1;
                  end
            2'd1: ms <= 2'd2;                  // il controller parte
            2'd2: if (m_busy) ms <= 2'd3;
            2'd3: if (!m_busy) begin           // finito
                      m_q_r    <= req_addr[0] ? m_dout[15:8] : m_dout[7:0];
                      req_seen <= req_t;
                      ack_r    <= ~ack_r;
                      ms       <= 2'd0;
                  end
        endcase
    end

    assign O_psram_reset_n = {reset_n, reset_n};

    PsramController #(
        .FREQ(64_800_000),
        .LATENCY(3)
    ) u_psram (
        .clk           (mclk),
        .clk_p         (mclk_p),
        .resetn        (reset_n),
        .read          (m_read),
        .write         (m_write),
        .addr          (req_addr),
        .din           ({req_din, req_din}),
        .byte_write    (1'b1),
        .dout          (m_dout),
        .busy          (m_busy),
        .O_psram_ck    (O_psram_ck),
        .IO_psram_rwds (IO_psram_rwds),
        .IO_psram_dq   (IO_psram_dq),
        .O_psram_cs_n  (O_psram_cs_n)
    );

    // --------------------------------------------------------------------- I/O
    // Il ciclo di I/O dura piu' clock: si lavora sui fronti dei segnali.
    wire io_wr = !iorq_n && !wr_n && m1_n;
    wire io_rd = !iorq_n && !rd_n && m1_n;
    reg  io_wr_d = 1'b0, io_rd_d = 1'b0;
    reg  [7:0] rd_port = 8'd0;
    always @(posedge clk) begin
        io_wr_d <= io_wr;
        io_rd_d <= io_rd;
        if (io_rd && !io_rd_d) rd_port <= A[7:0];
    end
    wire io_wr_stb = io_wr && !io_wr_d;    // inizio scrittura
    wire io_rd_end = !io_rd && io_rd_d;    // fine lettura

    // LED
    reg [5:0] led_reg = 6'd0;
    always @(posedge clk)
        if (io_wr_stb && A[7:0] == 8'h00) led_reg <= cpu_do[5:0];
    assign led = ~led_reg;

    // banco PSRAM
    always @(posedge clk) if (io_wr_stb) begin
        if (A[7:0] == 8'hA0) ps_bank[7:0] <= cpu_do;
        if (A[7:0] == 8'hA1) ps_bank[8]   <= cpu_do[0];
    end

    // contatore dei millisecondi
    reg [14:0] ms_div = 15'd0;
    reg [15:0] ms_cnt = 16'd0;
    reg [15:0] ms_lat = 16'd0;
    always @(posedge clk) begin
        if (ms_div == CLK_HZ / 1000 - 1) begin
            ms_div <= 15'd0;
            ms_cnt <= ms_cnt + 16'd1;
        end else
            ms_div <= ms_div + 15'd1;
        if (io_rd && !io_rd_d && A[7:0] == 8'hB0)
            ms_lat <= ms_cnt;               // fotografia per B0h e B1h
    end

    // cursore
    always @(posedge clk) if (io_wr_stb) begin
        case (A[7:0])
            8'h90: cur_x  <= cpu_do[6:0];
            8'h91: cur_y  <= cpu_do[4:0];
            8'h92: cur_en <= cpu_do[0];
            8'h93: vflip  <= cpu_do[0];
            default: ;
        endcase
    end

    // UART
    wire       tx_busy;
    wire       rx_valid;
    wire [7:0] rx_byte;
    wire [7:0] rx_data;
    wire       rx_empty, rx_full;
    reg        rx_ovr  = 1'b0;               // carattere perso: coda piena
    wire       rdrf    = !rx_empty;
    wire       rx_take = io_rd_end && rd_port == 8'h81;

    uart_tx #(.CLK_HZ(CLK_HZ), .BAUD(BAUD)) u_tx (
        .clk   (clk),
        .start (io_wr_stb && A[7:0] == 8'h81),
        .data  (cpu_do),
        .tx    (uart_tx),
        .busy  (tx_busy)
    );

    uart_rx #(.CLK_HZ(CLK_HZ), .BAUD(BAUD)) u_rx (
        .clk   (clk),
        .rx    (uart_rx),
        .valid (rx_valid),
        .data  (rx_byte)
    );

    rx_fifo #(.AW(8)) u_rxq (
        .clk   (clk),
        .wr    (rx_valid),
        .din   (rx_byte),
        .rd    (rx_take),
        .dout  (rx_data),
        .empty (rx_empty),
        .full  (rx_full)
    );

    always @(posedge clk) begin
        if (rx_valid && rx_full) rx_ovr <= 1'b1;
        else if (rx_take)        rx_ovr <= 1'b0;
    end

    // ------------------------------------------------------ bus dati verso CPU
    always @* begin
        if (!iorq_n) begin
            case (A[7:0])
                8'h00:   cpu_di = {2'b00, led_reg};
                8'h80:   cpu_di = {2'b00, rx_ovr, 3'b000, ~tx_busy, rdrf};   // come MC6850
                8'h81:   cpu_di = rx_data;
                8'h93:   cpu_di = {7'd0, vflip};
                8'hA0:   cpu_di = ps_bank[7:0];
                8'hA1:   cpu_di = {7'd0, ps_bank[8]};
                8'hB0:   cpu_di = ms_lat[7:0];
                8'hB1:   cpu_di = ms_lat[15:8];
                default: cpu_di = 8'hFF;
            endcase
        end else if (rom_sel) cpu_di = rom_q;
        else if (vid_sel)     cpu_di = vid_q;
        else if (ps_sel)      cpu_di = ps_q;
        else if (fast_sel)    cpu_di = fram_q;
        else if (ram_sel)     cpu_di = ps_q;
        else                  cpu_di = 8'hFF;
    end

endmodule
