// FILE GENERATO DA build.py - non modificare a mano
module rom (
    input  wire        clk,
    input  wire [12:0] addr,
    output reg  [7:0]  dout
);
    reg [7:0] mem [0:8191];
    initial $readmemh("tb_rom.hex", mem);
    always @(posedge clk) dout <= mem[addr];
endmodule

// Font 10x20, 256 caratteri (CP437): indirizzo = {codice, riga 0..31}
module font_rom (
    input  wire        clk,
    input  wire [12:0] addr,
    output reg  [9:0]  dout
);
    reg [9:0] mem [0:8191];
    initial $readmemh("../fpga/src/font10x20b.hex", mem);
    always @(posedge clk) dout <= mem[addr];
endmodule
