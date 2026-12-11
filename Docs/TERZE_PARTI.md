# Componenti di terze parti

Z80-Crt è rilasciato con licenza MIT (vedi `LICENSE`). Questi componenti
mantengono la loro licenza originale.

## TV80 - core Z80 in Verilog
- Cartella: `fpga/src/tv80/`
- Autore: Guy Hutchison - https://github.com/hutch31/tv80
- Licenza: MIT (`fpga/src/tv80/LICENSE.txt`)
- Modifiche: `tv80se.v` è `tv80s.v` con un ingresso di clock enable esterno (`cen`).

## Controller PSRAM/HyperRAM per Tang Nano 9K
- Cartella: `fpga/src/psram/`
- Autore: Feng Zhou - https://github.com/zf3/psram-tang-nano-9k
- Licenza: Apache-2.0 (`fpga/src/psram/LICENSE.txt`)
- Modifiche: nessuna.

## Terminus Font
- File: `fpga/src/font10x20.hex`, `font10x20b.hex`, `font8x16.hex`
  (generati con `tools/make_font10.py` e `tools/make_font.py` dai font
  console Terminus `Uni2-Terminus*.psf.gz`)
- Autore: Dimitar Toshkov Zhekov
- Licenza: SIL Open Font License 1.1 (`Docs/OFL-Terminus.txt`)
- Modifiche: conversione in esadecimale per le ROM dell'FPGA; i caratteri
  DBh-DFh (blocchi) e B2h sono disegnati dallo script.

## sjasmplus (non incluso)
- Assembler Z80 - https://github.com/z00m128/sjasmplus
- Licenza: BSD-3-Clause
- Va scaricato e scompattato in `tools/` (vedi README).

## Gowin EDA (non incluso)
- Strumenti di sintesi e programmazione di Gowin Semiconductor, da installare
  a parte. Le primitive Gowin (rPLL, ODDR, IDDR) sono usate in `top.v` e nel
  controller PSRAM.
