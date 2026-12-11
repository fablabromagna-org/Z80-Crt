# FILE GENERATO DA build.py - non modificare a mano
set_device GW1NR-LV9QN88PC6/I5 -name GW1NR-9C

add_file "@SRC@/tv80/tv80_core.v"
add_file "@SRC@/tv80/tv80_alu.v"
add_file "@SRC@/tv80/tv80_mcode.v"
add_file "@SRC@/tv80/tv80_reg.v"
add_file "@SRC@/tv80/tv80se.v"
add_file "@SRC@/uart.v"
add_file "@SRC@/lcd_text.v"
add_file "@SRC@/psram/psram_controller.v"
add_file "@SRC@/top.v"
add_file "@BUILD@/rom_gen.v"
add_file "@CONS@/tangnano9k.cst"
add_file "@CONS@/tangnano9k.sdc"

set_option -top_module top
set_option -use_sspi_as_gpio 1
# ROM dedotte dalla logica (es. decodificatore dello Z80): in logica normale.
# Le nostre ROM (programma e font) restano in BSRAM grazie a syn_romstyle.
set_option -rom_style logic
set_option -output_base_name z80soc
set_option -verilog_std v2001

run all
