#!/bin/sh
# Simulazione del sistema completo (richiede solo iverilog).
# Z80 (TV80) + memorie + UART + video, con la ROM di prova tb_rom.hex e una
# schermata di prova in memoria video. Scrive un frame dell'LCD in frame.ppm.
set -e
cd "$(dirname "$0")"
iverilog -g2005 -DSIM -o sim.vvp tb.v ../fpga/src/top.v ../fpga/src/uart.v \
    ../fpga/src/lcd_text.v rom_sim.v psram_model.v ../fpga/src/tv80/*.v
vvp -n sim.vvp
