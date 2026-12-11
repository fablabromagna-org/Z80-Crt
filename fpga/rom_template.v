// FILE GENERATO DA build.py - non modificare a mano
module rom (
    input  wire        clk,
    input  wire [12:0] addr,
    output reg  [7:0]  dout
) /* synthesis syn_romstyle = "block_rom" */;
    reg [7:0] mem [0:8191];
    initial $readmemh("@ROM_HEX@", mem);
    always @(posedge clk) dout <= mem[addr];
endmodule

// Font 10x20, 256 caratteri (CP437): indirizzo = {codice, riga 0..31}
// (righe 20..31 vuote), 10 bit per riga, bit 9 = pixel a sinistra
module font_rom (
    input  wire        clk,
    input  wire [12:0] addr,
    output reg  [9:0]  dout
) /* synthesis syn_romstyle = "block_rom" */;
    reg [9:0] mem [0:8191];
    initial $readmemh("@FONT_HEX@", mem);
    always @(posedge clk) dout <= mem[addr];
endmodule
