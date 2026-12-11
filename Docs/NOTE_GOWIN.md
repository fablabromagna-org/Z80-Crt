# Note su Gowin: problemi incontrati e soluzioni

Raccolta dei problemi incontrati costruendo Z80-Crt con Gowin EDA 1.9.12.04 e
delle soluzioni trovate. Utile se si riparte da zero o si porta il progetto su
un'altra Tang.

## Sintesi

- **Core Z80: T80 contro TV80.** Il T80 in VHDL veniva sintetizzato male da
  GowinSynthesis: alcuni registri si aggiornavano anche con il clock enable
  spento, e lo Z80 si perdeva subito dopo il reset (il PC saltava a FFFFh dopo
  una `LD (nn),A`). Con il TV80 in Verilog funziona. Il problema si è visto
  simulando il netlist di Gowin (`fpga/build/impl/gwsynthesis/z80soc.vg`) con
  i modelli in `IDE/simlib/gw1n/prim_sim.v` e un'istanza `GSR` nel testbench:
  è il metodo da usare se capitano altri guai simili.
- **cpu_en.** Nasce da un anello a scorrimento marcato `syn_preserve` /
  `syn_keep`, perché Gowin non lo "fonda" con la logica della CPU.
- **Memoria a doppia porta.** Gowin non accetta la modalità "read-before-write"
  sui blocchi DPB (errore PA2122): la porta CPU della VRAM è in modalità
  "write-through".
- **Pin 54, 55, 56 del display.** Sono pin SSPI: serve
  `set_option -use_sspi_as_gpio 1` (errore PR2017).
- **ROM.** Con `-rom_style logic` le ROM dedotte dalla logica (per esempio il
  decodificatore dello Z80) vanno nelle LUT; le nostre ROM (programma e font)
  restano in BSRAM grazie all'attributo `syn_romstyle = "block_rom"`.
- **Opzione `vhdl_std`.** Il valore `vhd93` non è valido in questa versione:
  l'opzione è stata tolta (il progetto è tutto Verilog).
- **Bitstream bloccato.** Se Windows impedisce di cancellare il vecchio `.fs`,
  `build.py` controlla la data del file invece di cancellarlo.

## PSRAM

- I nomi delle porte di `top` (`O_psram_ck`, `IO_psram_dq`, ...) sono "magici":
  Gowin li collega da solo ai due die di HyperRAM nel package, senza vincoli
  nel `.cst`.
- La PSRAM vuole un clock tra 50 e 160 MHz: il controller gira a 64,8 MHz
  (CLKOUT del PLL), con il clock verso la memoria sfasato di 90 gradi
  (CLKOUTP, `PSDA_SEL = "0100"`). Il sistema usa CLKOUTD = 32,4 MHz.

## Programmazione

- **Il cavo giusto.** `programmer_cli` deve usare il cavo "USB Debugger A"
  (`--cable-index 4`, come il Programmer grafico). Con il cavo predefinito
  (FT2CH) la SRAM si programma, ma la flash si blocca o fallisce a metà.
- **"ID code mismatch".** Se dopo un errore il programmatore dice che il chip
  è un GW1NR-9 (ID 0x1100581B) invece di un GW1NR-9C (0x1100481B): nel
  Programmer grafico selezionare GW1NR-9, fare "embFlash Erase Only", staccare
  e riattaccare la USB.
- **Licenza.** La versione non Education di Gowin funziona con la licenza
  "Float" del server Sipeed (106.55.34.119, porta 10559).

## Seriale

- La scheda mostra due porte COM: quella della UART è la seconda interfaccia
  del convertitore USB (di solito il numero più alto).
- Chiudere la porta mentre lo Z80 è in esecuzione può mandare caratteri spuri:
  per questo `z80run.py` apre il terminale sulla stessa porta già aperta, e il
  monitor accetta solo caratteri stampabili.
- Con la coda di ricezione, il `\r\n` mandato dopo l'ultimo record HEX resta
  in coda: `z80run.py` lo svuota prima di mandare `G`, e la `kbhit` del monitor
  scarta il LF.
