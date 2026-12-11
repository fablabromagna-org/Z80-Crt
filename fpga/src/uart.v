// UART 8N1 semplice: trasmettitore e ricevitore

module uart_tx #(
    parameter CLK_HZ = 27_000_000,
    parameter BAUD   = 115_200
)(
    input  wire       clk,
    input  wire       start,     // impulso di un clock: invia "data"
    input  wire [7:0] data,
    output reg        tx = 1'b1,
    output wire       busy
);
    localparam integer DIV = CLK_HZ / BAUD;

    reg [15:0] cnt   = 16'd0;
    reg [3:0]  bitn  = 4'd0;     // 0 = inattivo, 1..10 = bit in corso
    reg [9:0]  shreg = 10'h3FF;

    assign busy = (bitn != 4'd0);

    always @(posedge clk) begin
        if (!busy) begin
            if (start) begin
                shreg <= {1'b1, data, 1'b0};   // stop, dati (LSB prima), start
                bitn  <= 4'd1;
                cnt   <= 16'd0;
                tx    <= 1'b0;
            end
        end else if (cnt == DIV - 1) begin
            cnt <= 16'd0;
            if (bitn == 4'd10) begin
                bitn <= 4'd0;
                tx   <= 1'b1;
            end else begin
                tx    <= shreg[bitn];
                bitn  <= bitn + 4'd1;
            end
        end else begin
            cnt <= cnt + 16'd1;
        end
    end
endmodule


module uart_rx #(
    parameter CLK_HZ = 27_000_000,
    parameter BAUD   = 115_200
)(
    input  wire       clk,
    input  wire       rx,
    output reg        valid = 1'b0,  // impulso di un clock: "data" valido
    output reg  [7:0] data  = 8'd0
);
    localparam integer DIV = CLK_HZ / BAUD;

    reg [2:0]  sync  = 3'b111;
    reg [15:0] cnt   = 16'd0;
    reg [3:0]  bitn  = 4'd0;     // 0 = attesa start, 1 = start, 2..9 = dati, 10 = stop
    reg [7:0]  shreg = 8'd0;

    wire rxs = sync[2];

    always @(posedge clk) begin
        sync  <= {sync[1:0], rx};
        valid <= 1'b0;

        if (bitn == 4'd0) begin
            if (!rxs) begin                  // fronte di start
                bitn <= 4'd1;
                cnt  <= 16'd0;
            end
        end else if (cnt == ((bitn == 4'd1) ? (DIV/2 - 1) : (DIV - 1))) begin
            cnt <= 16'd0;
            case (bitn)
                4'd1:    bitn <= rxs ? 4'd0 : 4'd2;        // start falso?
                4'd10: begin
                    bitn <= 4'd0;
                    if (rxs) begin                          // stop valido
                        data  <= shreg;
                        valid <= 1'b1;
                    end
                end
                default: begin
                    shreg <= {rxs, shreg[7:1]};
                    bitn  <= bitn + 4'd1;
                end
            endcase
        end else begin
            cnt <= cnt + 16'd1;
        end
    end
endmodule


// FIFO di ricezione: i caratteri che arrivano mentre lo Z80 e' occupato
// (per esempio durante lo scroll dello schermo, ~10 ms) restano in coda
// invece di sovrascriversi. 2^AW posti, in RAM distribuita (le BSRAM sono
// quasi tutte occupate). "dout" mostra sempre il primo carattere in coda.
module rx_fifo #(
    parameter AW = 8                     // 8 -> 256 caratteri
)(
    input  wire       clk,
    input  wire       wr,                // impulso: scrive "din"
    input  wire [7:0] din,
    input  wire       rd,                // impulso: toglie il primo carattere
    output wire [7:0] dout,
    output wire       empty,
    output wire       full
);
    reg [7:0]  mem [0:(1<<AW)-1] /* synthesis syn_ramstyle = "distributed_ram" */;
    reg [AW:0] wp = 0, rp = 0;

    assign empty = (wp == rp);
    assign full  = (wp[AW] != rp[AW]) && (wp[AW-1:0] == rp[AW-1:0]);
    assign dout  = mem[rp[AW-1:0]];

    always @(posedge clk) begin
        if (wr && !full) begin
            mem[wp[AW-1:0]] <= din;
            wp <= wp + 1'b1;
        end
        if (rd && !empty)
            rp <= rp + 1'b1;
    end
endmodule
