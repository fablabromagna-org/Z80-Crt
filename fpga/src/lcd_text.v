// =============================================================================
// Z80-Crt - controller video testuale per LCD RGB 800x480 (Sipeed 5")
//
//   80 colonne x 24 righe, celle da 10x20 pixel (riempiono esattamente lo
//   schermo 800x480), font Terminus 10x20 (codici CP437)
//   16 colori (palette CGA). Attributo: bit 3..0 = colore testo,
//                                       bit 7..4 = colore sfondo
//   Memoria video vista dallo Z80 (4 KB):
//     000h-77Fh  caratteri   (indirizzo = riga*80 + colonna)
//     800h-F7Fh  attributi   (stesso indirizzo + 800h)
//   Cursore hardware: sottolineatura lampeggiante in (cur_x, cur_y)
//   flip = 1: immagine capovolta di 180 gradi (display montato al contrario)
//
//   Tutto gira sul clock pixel (un pixel per clock).
//   Timing LCD ripreso dall'esempio Sipeed "lcd_led" per la Tang Nano 9K.
// =============================================================================
module lcd_text (
    input  wire        clk,

    // porta lato CPU
    input  wire        cpu_we,
    input  wire [11:0] cpu_addr,
    input  wire [7:0]  cpu_wdata,
    output wire [7:0]  cpu_rdata,

    input  wire [6:0]  cur_x,
    input  wire [4:0]  cur_y,
    input  wire        cur_en,
    input  wire        flip,

    // LCD
    output reg         lcd_de  = 1'b0,
    output reg         lcd_hs  = 1'b1,
    output reg         lcd_vs  = 1'b1,
    output reg  [4:0]  lcd_r   = 5'd0,
    output reg  [5:0]  lcd_g   = 6'd0,
    output reg  [4:0]  lcd_b   = 5'd0
);
    // ------------------------------------------------------------ timing LCD
    localparam H_START = 182;          // primo pixel visibile
    localparam H_W     = 800;
    localparam H_TOT   = 1192;
    localparam V_H     = 480;
    localparam V_TOT   = 525;
    localparam V_SYNC  = 5;

    reg [10:0] h = 11'd0;
    reg [9:0]  v = 10'd0;
    reg [5:0]  frame = 6'd0;

    always @(posedge clk) begin
        if (h == H_TOT - 1) begin
            h <= 11'd0;
            if (v == V_TOT - 1) begin
                v     <= 10'd0;
                frame <= frame + 6'd1;
            end else begin
                v <= v + 10'd1;
            end
        end else begin
            h <= h + 11'd1;
        end
    end

    // ------------------------------------------------ stadio 0: dove siamo
    wire        de0  = (h >= H_START) && (h < H_START + H_W) && (v < V_H);
    wire        hs0  = !((h >= 1) && (h <= H_START + H_W));      // come Sipeed
    wire        vs0  = (v < V_SYNC);
    wire [9:0]  xs   = h - H_START;
    wire [9:0]  ys   = v;
    wire [9:0]  x    = flip ? 10'd799 - xs : xs;     // capovolto: si legge
    wire [9:0]  y    = flip ? 10'd479 - ys : ys;     // lo schermo al contrario
    wire        in_text0 = de0;

    wire [20:0] xm   = x * 21'd205;
    wire [6:0]  col  = xm[17:11];                    // x / 10
    wire [3:0]  cx0  = x - col * 4'd10;              // x % 10
    wire [21:0] ym   = y[8:0] * 22'd3277;
    wire [4:0]  row  = ym[20:16];                    // y / 20
    wire [4:0]  ly0  = y - row * 5'd20;              // y % 20

    wire [10:0] vaddr = {row, 6'b0} + {row, 4'b0} + col;   // row*80 + col

    wire cur0 = cur_en && frame[4] && (row == cur_y) && (col == cur_x)
                && (ly0 == 5'd18 || ly0 == 5'd19);

    // ---------------------------------------------------------- memoria video
    reg [7:0] chr_mem [0:2047];
    reg [7:0] att_mem [0:2047];
    reg [7:0] chr_qa, att_qa, chr_q1, att_q1;
    reg       sel_att = 1'b0;

    // porta CPU in modalita' "write-through" (la sola supportata da Gowin
    // insieme alla lettura normale sui blocchi dual-port)
    always @(posedge clk) begin
        if (cpu_we && !cpu_addr[11]) begin
            chr_mem[cpu_addr[10:0]] <= cpu_wdata;
            chr_qa <= cpu_wdata;
        end else
            chr_qa <= chr_mem[cpu_addr[10:0]];
    end
    always @(posedge clk) begin
        if (cpu_we && cpu_addr[11]) begin
            att_mem[cpu_addr[10:0]] <= cpu_wdata;
            att_qa <= cpu_wdata;
        end else
            att_qa <= att_mem[cpu_addr[10:0]];
        sel_att <= cpu_addr[11];
    end
    assign cpu_rdata = sel_att ? att_qa : chr_qa;

    always @(posedge clk) begin                      // porta video
        chr_q1 <= chr_mem[vaddr];
        att_q1 <= att_mem[vaddr];
    end

    // --------------------------------------------- stadio 1: carattere letto
    reg       de1 = 0, hs1 = 1, vs1 = 1, txt1 = 0, cur1 = 0;
    reg [3:0] cx1 = 0;
    reg [4:0] ly1 = 0;
    always @(posedge clk) begin
        de1 <= de0; hs1 <= hs0; vs1 <= vs0; txt1 <= in_text0; cur1 <= cur0;
        cx1 <= cx0; ly1 <= ly0;
    end

    // il font 10x20 occupa tutta la cella: i caratteri grafici (cornici)
    // si uniscono da soli tra un carattere e l'altro
    wire [9:0] font_q;
    font_rom u_font (
        .clk  (clk),
        .addr ({chr_q1, ly1}),
        .dout (font_q)
    );

    // ------------------------------------------------ stadio 2: riga del font
    reg       de2 = 0, hs2 = 1, vs2 = 1, txt2 = 0, cur2 = 0;
    reg [3:0] cx2 = 0;
    reg [7:0] att2 = 0;
    always @(posedge clk) begin
        de2 <= de1; hs2 <= hs1; vs2 <= vs1; txt2 <= txt1; cur2 <= cur1;
        cx2 <= cx1; att2 <= att_q1;
    end

    wire hbit = font_q[4'd9 - cx2];                 // bit 9 = pixel a sinistra
    wire on2  = hbit || cur2;

    // palette CGA -> RGB565
    function [15:0] pal(input [3:0] c);
        case (c)
            4'h0: pal = {5'd0,  6'd0,  5'd0 };
            4'h1: pal = {5'd0,  6'd0,  5'd21};
            4'h2: pal = {5'd0,  6'd42, 5'd0 };
            4'h3: pal = {5'd0,  6'd42, 5'd21};
            4'h4: pal = {5'd21, 6'd0,  5'd0 };
            4'h5: pal = {5'd21, 6'd0,  5'd21};
            4'h6: pal = {5'd21, 6'd21, 5'd0 };
            4'h7: pal = {5'd21, 6'd42, 5'd21};
            4'h8: pal = {5'd10, 6'd21, 5'd10};
            4'h9: pal = {5'd10, 6'd21, 5'd31};
            4'hA: pal = {5'd10, 6'd63, 5'd10};
            4'hB: pal = {5'd10, 6'd63, 5'd31};
            4'hC: pal = {5'd31, 6'd21, 5'd10};
            4'hD: pal = {5'd31, 6'd21, 5'd31};
            4'hE: pal = {5'd31, 6'd63, 5'd10};
            default: pal = {5'd31, 6'd63, 5'd31};
        endcase
    endfunction

    wire [15:0] rgb = !txt2 ? 16'd0 : pal(on2 ? att2[3:0] : att2[7:4]);

    // ------------------------------------------------------ stadio 3: uscita
    always @(posedge clk) begin
        lcd_de <= de2;
        lcd_hs <= hs2;
        lcd_vs <= vs2;
        lcd_r  <= de2 ? rgb[15:11] : 5'd0;
        lcd_g  <= de2 ? rgb[10:5]  : 6'd0;
        lcd_b  <= de2 ? rgb[4:0]   : 5'd0;
    end
endmodule
