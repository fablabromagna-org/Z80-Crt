`timescale 1ns/1ps
// Simulazione: Z80 + memorie + UART + video. Scrive un frame LCD in frame.ppm
module tb;
  reg clk=0; always #15.432 clk=~clk;       // 32,4 MHz
  reg rx=1; wire tx; wire [5:0] led;
  wire lcd_clk, de, hs, vs; wire [4:0] r, b; wire [5:0] g;
  top dut(.xtal(clk), .rst_n_btn(1'b1), .uart_rx(rx), .uart_tx(tx), .led(led),
          .lcd_clk(lcd_clk), .lcd_de(de), .lcd_hs(hs), .lcd_vs(vs),
          .lcd_r(r), .lcd_g(g), .lcd_b(b));
  initial begin
    $readmemh("tb_chr.hex", dut.u_lcd.chr_mem);
    $readmemh("tb_att.hex", dut.u_lcd.att_mem);
  end
  localparam real BIT = 281*30.864;
  integer i; reg [7:0] c;
  initial forever begin
    @(negedge tx); #(BIT/2);
    for (i=0;i<8;i=i+1) begin #(BIT); c[i]=tx; end
    #(BIT); $display("TX: '%c' (%02h) at %0t", c, c, $time);
  end
  // cattura del frame numero 2
  integer f, frames=0, px=0, lines=0; reg de_d=0; reg vs_d=1;
  always @(posedge clk) begin
    vs_d <= vs; de_d <= de;
    if (vs && !vs_d) begin
      frames = frames + 1;
      if (frames==2) begin f=$fopen("frame.ppm","w"); $fwrite(f,"P3\n800 480\n255\n"); px=0; lines=0; end
      if (frames==3) begin $fclose(f); $display("frame scritto: %0d pixel, cursore x=%0d y=%0d en=%b", px, dut.cur_x, dut.cur_y, dut.cur_en); $finish; end
    end
    if (frames==2 && de) begin
      $fwrite(f,"%0d %0d %0d\n", r*255/31, g*255/63, b*255/31); px=px+1;
    end
    if (frames==2 && de && !de_d) lines=lines+1;
  end
  initial begin #(80_000_000); $display("timeout"); $finish; end
endmodule
