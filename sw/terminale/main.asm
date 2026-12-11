; =============================================================================
; Z80-Crt - terminale sul display LCD
;
;  - disegna una schermata di presentazione a colori (80x25)
;  - tutto quello che arriva dalla seriale (il terminale del PC) viene scritto
;    sullo schermo e rimandato indietro al PC
;  - Invio = a capo, Backspace = cancella, Ctrl+L = pulisce l'area di testo
;  - i LED continuano a contare
;
; Assemblare con:  sjasmplus --raw=rom.bin main.asm
; =============================================================================

; --- hardware -----------------------------------------------------------------
LED_PORT    equ 00h
ACIA_STAT   equ 80h         ; bit0 = carattere ricevuto, bit1 = TX libero
ACIA_DATA   equ 81h
CUR_X       equ 90h         ; colonna del cursore
CUR_Y       equ 91h         ; riga del cursore
CUR_EN      equ 92h         ; bit0 = cursore visibile

VRAM        equ 4000h       ; caratteri: VRAM + riga*80 + colonna
ATTR        equ 4800h       ; attributi: stesso indirizzo + 0800h
COLS        equ 80
ROWS        equ 25
TOP         equ 8           ; prima riga dell'area che scorre

; --- variabili in RAM -----------------------------------------------------------
ledval      equ 8000h
curx        equ 8001h
cury        equ 8002h
color       equ 8003h       ; attributo corrente: alto = sfondo, basso = testo

; --- codici speciali nelle stringhe per lo schermo (puts_scr) -------------------
SC_END      equ 0           ; fine stringa
SC_COL      equ 1           ; segue: attributo
SC_GOTO     equ 2           ; seguono: riga, colonna
SC_EOL      equ 3           ; pulisce fino a fine riga (il cursore non si muove)

            org 0000h

reset:      di
            ld   sp,0000h           ; stack dalla cima della RAM (FFFFh)
            xor  a
            ld   (ledval),a
            out  (LED_PORT),a
            out  (CUR_EN),a

            ld   a,07h              ; grigio su nero
            ld   (color),a
            ld   hl,VRAM
            ld   bc,COLS*ROWS
            call fill

            ld   hl,screen          ; schermata di presentazione
            call puts_scr

            ld   a,07h
            ld   (color),a
            xor  a
            ld   (curx),a
            ld   a,TOP
            ld   (cury),a
            call upd_cursor
            ld   a,1
            out  (CUR_EN),a

            ld   hl,banner          ; messaggio anche sulla seriale
            call puts
            ld   de,0

; --- ciclo principale ------------------------------------------------------------
loop:       in   a,(ACIA_STAT)
            rra                     ; bit0 -> carry
            jr   nc,nochar
            in   a,(ACIA_DATA)
            push af
            call putc               ; eco verso il PC
            pop  af
            push af
            call scr_putc           ; e sullo schermo
            pop  af
            cp   13                 ; Invio -> al PC manda anche il line feed
            jr   nz,nochar
            ld   a,10
            call putc

nochar:     inc  de                 ; LED: un passo ogni 65536 giri
            ld   a,d
            or   e
            jr   nz,loop
            ld   a,(ledval)
            inc  a
            ld   (ledval),a
            out  (LED_PORT),a
            jr   loop

; =============================================================================
; Seriale
; =============================================================================

; --- invia il carattere in A (aspetta che il trasmettitore sia libero)
putc:       push af
.wait:      in   a,(ACIA_STAT)
            and  02h
            jr   z,.wait
            pop  af
            out  (ACIA_DATA),a
            ret

; --- invia la stringa (terminata da 0) puntata da HL
puts:       ld   a,(hl)
            or   a
            ret  z
            call putc
            inc  hl
            jr   puts

; =============================================================================
; Schermo
; =============================================================================

; --- HL = indirizzo in VRAM della posizione (cury, curx). Usa A, DE.
scr_addr:   ld   a,(cury)
            ld   l,a
            ld   h,0
            add  hl,hl              ; *2
            add  hl,hl              ; *4
            add  hl,hl              ; *8
            add  hl,hl              ; *16
            ld   d,h
            ld   e,l                ; DE = riga*16
            add  hl,hl              ; *32
            add  hl,hl              ; *64
            add  hl,de              ; *80
            ld   a,(curx)
            ld   e,a
            ld   d,0
            add  hl,de
            ld   de,VRAM
            add  hl,de
            ret

; --- riempie BC celle da HL con spazi nel colore corrente. Usa A, BC, E, HL.
;     (l'attributo sta 0800h piu' avanti: set 3,h / res 3,h)
fill:       ld   a,(color)
            ld   e,a
.lp:        ld   (hl),' '
            set  3,h
            ld   (hl),e
            res  3,h
            inc  hl
            dec  bc
            ld   a,b
            or   c
            jr   nz,.lp
            ret

; --- aggiorna il cursore hardware
upd_cursor: ld   a,(curx)
            out  (CUR_X),a
            ld   a,(cury)
            out  (CUR_Y),a
            ret

; --- scrive il carattere in A sullo schermo, gestendo i codici di controllo
;     Conserva BC, DE, HL.
scr_putc:   push hl
            push de
            push bc
            cp   13
            jr   z,.cr
            cp   10
            jr   z,.done            ; LF ignorato: Invio arriva come CR
            cp   8
            jr   z,.bs
            cp   127
            jr   z,.bs
            cp   12
            jr   z,.ff
            ld   c,a
            call scr_addr
            ld   (hl),c
            set  3,h
            ld   a,(color)
            ld   (hl),a
            ld   a,(curx)
            inc  a
            ld   (curx),a
            cp   COLS
            call z,newline
            jr   .done
.cr:        call newline
            jr   .done
.bs:        ld   a,(curx)
            or   a
            jr   z,.done
            dec  a
            ld   (curx),a
            call scr_addr
            ld   (hl),' '
            jr   .done
.ff:        call cls_term
.done:      call upd_cursor
            pop  bc
            pop  de
            pop  hl
            ret

; --- a capo; se si e' in fondo, fa scorrere l'area di testo
newline:    xor  a
            ld   (curx),a
            ld   a,(cury)
            inc  a
            cp   ROWS
            jr   c,.ok
            call scroll
            ld   a,ROWS-1
.ok:        ld   (cury),a
            ret

; --- fa salire di una riga le righe TOP..24 e pulisce l'ultima
scroll:     ld   hl,VRAM+(TOP+1)*COLS
            ld   de,VRAM+TOP*COLS
            ld   bc,(ROWS-TOP-1)*COLS
            ldir
            ld   hl,ATTR+(TOP+1)*COLS
            ld   de,ATTR+TOP*COLS
            ld   bc,(ROWS-TOP-1)*COLS
            ldir
            ld   hl,VRAM+(ROWS-1)*COLS
            ld   bc,COLS
            jp   fill

; --- pulisce l'area di testo e porta il cursore in alto a sinistra
cls_term:   ld   hl,VRAM+TOP*COLS
            ld   bc,(ROWS-TOP)*COLS
            call fill
            xor  a
            ld   (curx),a
            ld   a,TOP
            ld   (cury),a
            ret

; --- pulisce dal cursore a fine riga (il cursore non si muove)
clr_eol:    call scr_addr
            ld   a,(curx)
            ld   b,a
            ld   a,COLS
            sub  b
            ld   c,a
            ld   b,0
            jp   fill

; --- scrive sullo schermo la stringa puntata da HL (codici SC_xxx)
puts_scr:   ld   a,(hl)
            inc  hl
            or   a
            ret  z
            cp   SC_COL
            jr   z,.col
            cp   SC_GOTO
            jr   z,.go
            cp   SC_EOL
            jr   z,.eol
            call scr_putc
            jr   puts_scr
.col:       ld   a,(hl)
            inc  hl
            ld   (color),a
            jr   puts_scr
.go:        ld   a,(hl)
            inc  hl
            ld   (cury),a
            ld   a,(hl)
            inc  hl
            ld   (curx),a
            jr   puts_scr
.eol:       push hl
            call clr_eol
            pop  hl
            jr   puts_scr

; =============================================================================
; Dati
; =============================================================================

banner:     db   13,10
            db   "Z80-Crt: Z80 (TV80) su Tang Nano 9K con LCD 800x480",13,10
            db   "Quello che scrivi qui compare sul display.",13,10,0

; Box: C9 = angolo in alto a sx, BB = alto a dx, C8 = basso a sx,
;      BC = basso a dx, CD = linea orizzontale, BA = linea verticale
screen:
            ; riga 0: barra del titolo, bianco su blu
            db   SC_GOTO,0,0, SC_COL,1Fh, SC_EOL
            db   " Z80-Crt ",0B3h," Z80 a 8,1 MHz ",0B3h," 32 KB RAM ",0B3h
            db   " LCD 800x480 ",0B3h," 80x25, 16 colori"

            ; riga 2: bordo superiore del riquadro, azzurro
            db   SC_GOTO,2,0, SC_COL,0Bh, 0C9h
            ds   78,0CDh
            db   0BBh

            ; riga 3: palette
            db   SC_GOTO,3,0, 0BAh, SC_COL,07h, "  Colori: "
            db   SC_COL,0Fh," 0 ", SC_COL,1Fh," 1 ", SC_COL,2Fh," 2 ", SC_COL,3Fh," 3 "
            db   SC_COL,4Fh," 4 ", SC_COL,5Fh," 5 ", SC_COL,6Fh," 6 ", SC_COL,70h," 7 "
            db   SC_COL,8Fh," 8 ", SC_COL,90h," 9 ", SC_COL,0A0h," A ", SC_COL,0B0h," B "
            db   SC_COL,0C0h," C ", SC_COL,0D0h," D ", SC_COL,0E0h," E ", SC_COL,0F0h," F "
            db   SC_GOTO,3,79, SC_COL,0Bh, 0BAh

            ; riga 4: qualche carattere speciale
            db   SC_GOTO,4,0, 0BAh, SC_COL,07h, "  Caratteri: "
            db   SC_COL,0Eh, 0B0h,0B1h,0B2h,0DBh, " "
            db   SC_COL,0Ah, 0E0h,0E1h,0E3h,0E4h,0E6h, " "
            db   SC_COL,0Dh, 85h,8Ah,82h,8Dh,95h,97h, " "
            db   SC_COL,0Ch, 0DAh,0C4h,0C2h,0C4h,0BFh, " ", 0C0h,0C4h,0C1h,0C4h,0D9h
            db   SC_GOTO,4,79, SC_COL,0Bh, 0BAh

            ; riga 5: istruzioni
            db   SC_GOTO,5,0, 0BAh, SC_COL,0Eh
            db   "  Scrivi nel terminale del PC: il testo appare qui sotto.  Ctrl+L pulisce."
            db   SC_GOTO,5,79, SC_COL,0Bh, 0BAh

            ; riga 6: bordo inferiore
            db   SC_GOTO,6,0, 0C8h
            ds   78,0CDh
            db   0BCh

            db   SC_END
