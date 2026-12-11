; =============================================================================
; Z80-Crt - primo programma da caricare con il monitor
;
;   python tools/z80run.py sw/esempi/ciao.asm
;
; Scrive un saluto e le 15 combinazioni di colore, poi torna al monitor.
; =============================================================================
            include "../monitor.inc"

            org  8000h

start:      ld   a,(BLU << 4) | GIALLO
            call MON_COLOR
            ld   hl,saluto
            call MON_PUTS
            ld   a,GRIGIO
            call MON_COLOR
            call MON_CRLF

            ld   b,1                ; colori del testo da 1 a 15
.colore:    ld   a,b
            call MON_COLOR
            ld   hl,testo
            call MON_PUTS
            ld   a,b
            call MON_PHEX2
            call MON_CRLF
            inc  b
            ld   a,b
            cp   16
            jr   nz,.colore

            ld   a,GRIGIO
            call MON_COLOR
            ret                     ; torna al monitor

saluto:     db   " Ciao dal tuo primo programma Z80! ",0
testo:      db   "  Questo e' il colore ",0
