// Modello comportamentale del controller PSRAM, solo per simulazione:
// stessa interfaccia di PsramController, latenza variabile come quella vera.
module PsramController #(parameter FREQ=0, parameter LATENCY=3) (
    input clk, input clk_p, input resetn, input read, input write,
    input [21:0] addr, input [15:0] din, input byte_write,
    output reg [15:0] dout, output busy,
    output [1:0] O_psram_ck, inout [1:0] IO_psram_rwds, inout [15:0] IO_psram_dq,
    output [1:0] O_psram_cs_n);
    reg [7:0] mem [0:4194303];
    integer cnt = 0, init = 40, nops = 0;
    reg [21:0] a; reg we; reg [7:0] d;
    assign busy = (cnt != 0) || (init != 0);
    assign O_psram_ck = 0; assign O_psram_cs_n = 2'b11;
    always @(posedge clk) begin
        if (init != 0) init <= init - 1;
        else if (cnt == 0) begin
            if (read || write) begin
                a <= addr; we <= write; d <= addr[0] ? din[15:8] : din[7:0];
                cnt <= write ? 7 + ($random & 3) : 12 + ($random & 3);
                nops = nops + 1;
            end
        end else begin
            cnt <= cnt - 1;
            if (cnt == 1) begin
                if (we) mem[a] <= d;
                else dout <= {mem[{a[21:1],1'b1}], mem[{a[21:1],1'b0}]};
            end
        end
    end
endmodule
