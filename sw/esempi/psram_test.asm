; =============================================================================
; Z80-Crt - test della PSRAM (primo die, banchi 0-507)
;
;   python tools/z80run.py sw/esempi/psram_test.asm
;
; La PSRAM si vede da una finestra di 8 KB a 2000h-3FFFh. Il banco (0-511)
; si sceglie con le porte A0h (bit 7..0) e A1h (bit 0 = bit 8 del banco).
; Prima scrive i banchi 0-507 con un motivo che dipende da banco e
; indirizzo, poi rilegge e confronta. Un puntino ogni 16 banchi (128 KB).
; Dura circa un minuto.
; =============================================================================
            include "monitor.inc"

; I banchi 508-511 (gli ultimi 32 KB) sono la RAM dei programmi 8000h-FFFFh,
; dove sta anche questo test: non si toccano.
NBANK       equ 508

            org  8000h

start:      ld   hl,s_titolo
            call MON_PUTS
            ld   bc,0               ; BC = errori trovati

; --- scrittura ------------------------------------------------------------------
            ld   hl,s_scrivo
            call MON_PUTS
            ld   de,0               ; DE = banco (0-511)
.wbank:     call setbank
            ld   hl,PS_WIN
.wbyte:     call motivo
            ld   (hl),a
            inc  hl
            ld   a,h
            cp   high (PS_WIN + 2000h)
            jr   nz,.wbyte
            call avanza
            inc  de
            ld   a,d
            cp   high NBANK
            jr   nz,.wbank
            ld   a,e
            cp   low NBANK
            jr   nz,.wbank
            call MON_CRLF

; --- verifica -------------------------------------------------------------------
            ld   hl,s_verifico
            call MON_PUTS
            ld   de,0
.rbank:     call setbank
            ld   hl,PS_WIN
.rbyte:     call motivo
            cp   (hl)
            call nz,errore
            inc  hl
            ld   a,h
            cp   high (PS_WIN + 2000h)
            jr   nz,.rbyte
            call avanza
            inc  de
            ld   a,d
            cp   high NBANK
            jr   nz,.rbank
            ld   a,e
            cp   low NBANK
            jr   nz,.rbank
            call MON_CRLF

; --- risultato ------------------------------------------------------------------
            ld   a,b
            or   c
            jr   nz,.ko
            ld   a,(VERDE << 4) | 15
            call MON_COLOR
            ld   hl,s_ok
            call MON_PUTS
            jr   .fine
.ko:        ld   a,(ROSSO << 4) | 15
            call MON_COLOR
            ld   hl,s_ko
            call MON_PUTS
            ld   h,b
            ld   l,c
            call MON_PHEX4
.fine:      ld   a,GRIGIO
            call MON_COLOR
            call MON_CRLF
            xor  a                  ; torna al banco 0
            out  (PS_BANK),a
            out  (PS_BANKH),a
            ret

; --- A = motivo per il byte HL del banco DE ------------------------------------
motivo:     ld   a,l
            xor  h
            xor  e
            xor  d
            ret

setbank:    ld   a,e
            out  (PS_BANK),a
            ld   a,d
            out  (PS_BANKH),a
            ret

; --- un puntino ogni 16 banchi
avanza:     ld   a,e
            and  0Fh
            cp   0Fh
            ret  nz
            ld   a,'.'
            jp   MON_PUTC

; --- conta l'errore; i primi 8 li mostra: banco, indirizzo, atteso, letto
errore:     inc  bc
            push af
            ld   a,b
            or   a
            jr   nz,.zitto
            ld   a,c
            cp   9
            jr   nc,.zitto
            pop  af
            push hl
            push de
            push af
            call MON_CRLF
            ld   hl,s_err
            call MON_PUTS
            pop  af
            pop  de
            pop  hl
            push hl
            push de
            push af
            ex   de,hl
            call MON_PHEX4          ; banco
            ld   a,' '
            call MON_PUTC
            pop  af
            pop  de
            pop  hl
            push hl
            push de
            push af
            call MON_PHEX4          ; indirizzo
            ld   hl,s_atteso
            call MON_PUTS
            pop  af
            call MON_PHEX2          ; atteso
            pop  de
            pop  hl
            push hl
            push de
            ld   hl,s_letto
            call MON_PUTS
            pop  de
            pop  hl
            ld   a,(hl)
            call MON_PHEX2          ; letto
            ret
.zitto:     pop  af
            ret

s_titolo:   db   "Test PSRAM: banchi 0-507 da 8 KB = 4064 KB",13,0
s_scrivo:   db   "Scrivo  ",0
s_verifico: db   "Verifico",0
s_ok:       db   " PSRAM OK: 4064 KB senza errori ",0
s_ko:       db   " Errori trovati (esadecimale): ",0
s_err:      db   "  errore banco ",0
s_atteso:   db   " atteso ",0
s_letto:    db   " letto ",0
