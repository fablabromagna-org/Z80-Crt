; =============================================================================
; Z80-Crt - Monitor 0.3
;
; Riga di comando sullo schermo (e in parallelo sulla seriale).
; Per ora i comandi arrivano dalla seriale (terminale del PC); quando ci sara'
; la tastiera bastera' cambiare getc/kbhit.
;
;   D [ind] [n]       mostra n byte di memoria (default 128); D da solo continua
;   E ind b1 b2 ...   scrive i byte a partire da ind
;   F ini fine b      riempie la memoria
;   G ind             esegue (CALL): il programma torna al monitor con RET
;   L                 carica un file Intel HEX dalla seriale
;   I porta / O porta b   legge / scrive una porta di I/O
;   C                 pulisce lo schermo
;   ?                 aiuto
;
; Memoria:  0000h-1FFFh ROM (questo monitor)
;           4000h-4FFFh video
;           2000h-3FFFh finestra sulla PSRAM (banco con le porte A0h/A1h)
;           8000h-EFFFh RAM libera per i programmi (in PSRAM)
;           F000h-FDFFh RAM libera "veloce" (BSRAM)
;           FE00h-FFFFh variabili e stack del monitor (BSRAM)
;
; Le routine utili ai programmi sono raggiungibili da una tabella di salti a
; indirizzi fissi (0040h...): vedi sw/monitor.inc
;
; Assemblare con:  sjasmplus --raw=rom.bin monitor.asm
; =============================================================================

; --- hardware -----------------------------------------------------------------
LED_PORT    equ 00h
ACIA_STAT   equ 80h         ; bit0 = carattere ricevuto, bit1 = TX libero
ACIA_DATA   equ 81h
CUR_X       equ 90h
CUR_Y       equ 91h
CUR_EN      equ 92h

VRAM        equ 4000h       ; caratteri: VRAM + riga*80 + colonna
COLS        equ 80
ROWS        equ 24
TOP         equ 1           ; la riga 0 e' la barra del titolo

; --- variabili -------------------------------------------------------------------
VARS        equ 0FE00h
curx        equ VARS+0
cury        equ VARS+1
color       equ VARS+2
dumpaddr    equ VARS+3      ; 2 byte
hexcount    equ VARS+5      ; 2 byte
hexfirst    equ VARS+7      ; 2 byte
hexflag     equ VARS+9
pendch      equ VARS+0Ah    ; carattere gia' letto da kbhit (0 = nessuno)
linebuf     equ VARS+10h    ; 80 byte
LINEMAX     equ 76
STACK       equ 0000h       ; il primo PUSH scrive a FFFFh

C_NORM      equ 07h         ; grigio su nero
C_PROMPT    equ 0Eh         ; giallo
C_TITLE     equ 1Fh         ; bianco su blu
C_ERR       equ 0Ch         ; rosso chiaro

            org 0000h
            jp   cold

; =============================================================================
; Tabella dei salti a indirizzi fissi (vedi monitor.inc)
; =============================================================================
            ds   0040h-$, 0FFh
            jp   putc               ; 0040h  A -> schermo + seriale
            jp   getc               ; 0043h  aspetta un carattere -> A
            jp   puts               ; 0046h  stringa (HL, termina con 0)
            jp   crlf               ; 0049h  a capo
            jp   phex2              ; 004Ch  A in esadecimale
            jp   phex4              ; 004Fh  HL in esadecimale
            jp   kbhit              ; 0052h  NZ se c'e' un carattere
            jp   cls_term           ; 0055h  pulisce lo schermo
            jp   setcolor           ; 0058h  A = attributo
            jp   gotoxy             ; 005Bh  H = riga, L = colonna
            jp   prompt             ; 005Eh  torna al monitor

; =============================================================================
; Avvio
; =============================================================================
cold:       di
            ld   sp,STACK
            xor  a
            out  (LED_PORT),a
            out  (CUR_EN),a

            ld   a,C_NORM           ; schermo pulito
            ld   (color),a
            ld   hl,VRAM
            ld   bc,COLS*ROWS
            call fill

            xor  a                  ; barra del titolo
            ld   (curx),a
            ld   (cury),a
            ld   a,C_TITLE
            ld   (color),a
            call clr_eol
            ld   hl,s_title
            call puts_s

            ld   a,C_NORM
            ld   (color),a
            xor  a
            ld   (curx),a
            ld   (dumpaddr),a
            ld   (pendch),a
            ld   a,80h
            ld   (dumpaddr+1),a     ; D parte da 8000h
            ld   a,TOP
            ld   (cury),a
            call upd_cursor
            ld   a,1
            out  (CUR_EN),a

            ld   hl,s_hello
            call puts

; =============================================================================
; Ciclo dei comandi
; =============================================================================
prompt:     ld   sp,STACK           ; si riparte sempre puliti
            ld   a,(curx)
            or   a
            call nz,crlf            ; il prompt va a inizio riga
            ld   a,C_PROMPT
            ld   (color),a
            ld   a,'>'
            call putc
            ld   a,' '
            call putc
            ld   a,C_NORM
            ld   (color),a

            call getline
            call crlf
            ld   hl,linebuf
            call skipsp
            ld   a,(hl)
            or   a
            jr   z,prompt           ; riga vuota
            inc  hl                 ; HL = resto della riga
            ld   c,a
            ld   ix,cmdtab
.find:      ld   a,(ix+0)
            or   a
            jp   z,err_cmd
            cp   c
            jr   z,.found
            inc  ix
            inc  ix
            inc  ix
            jr   .find
.found:     ld   e,(ix+1)
            ld   d,(ix+2)
            push de
            ret                     ; salta al comando

cmdtab:     db   'D'
            dw   cmd_d
            db   'E'
            dw   cmd_e
            db   'F'
            dw   cmd_f
            db   'G'
            dw   cmd_g
            db   'L'
            dw   cmd_l
            db   'I'
            dw   cmd_i
            db   'O'
            dw   cmd_o
            db   'C'
            dw   cmd_c
            db   '?'
            dw   cmd_help
            db   'H'
            dw   cmd_help
            db   0

err_cmd:    ld   hl,s_err
err_msg:    ld   a,C_ERR
            ld   (color),a
            call puts
            jp   prompt

; --- controlla che la riga sia finita (HL), altrimenti errore
endline:    call skipsp
            ld   a,(hl)
            or   a
            ret  z
            jr   err_cmd

; =============================================================================
; Comandi
; =============================================================================

; --- D [ind] [n] : dump esadecimale + ASCII, 16 byte per riga
cmd_d:      call gethex
            jr   c,.noaddr
            ld   (dumpaddr),de
.noaddr:    call gethex
            jr   nc,.len
            ld   de,128
.len:       call endline
            ld   hl,15              ; righe = (n + 15) / 16, al massimo 255
            add  hl,de
            ld   b,4
.sh:        srl  h
            rr   l
            djnz .sh
            ld   a,h
            or   a
            jr   z,.rows
            ld   l,255
.rows:      ld   a,l
            or   a
            jp   z,prompt
            ld   b,a                ; B = righe da stampare
            ld   hl,(dumpaddr)
.row:       push bc
            call phex4
            ld   a,':'
            call putc
            push hl
            ld   b,16
.hex:       ld   a,' '
            call putc
            ld   a,(hl)
            call phex2
            inc  hl
            djnz .hex
            pop  hl
            ld   a,' '
            call putc
            call putc
            ld   b,16
.asc:       ld   a,(hl)
            cp   ' '
            jr   c,.dot
            cp   7Fh
            jr   c,.pr
.dot:       ld   a,'.'
.pr:        call putc
            inc  hl
            djnz .asc
            call crlf
            pop  bc
            call kbhit              ; un tasto qualsiasi interrompe
            jr   nz,.brk
            djnz .row
            jr   .stop
.brk:       call getc
.stop:      ld   (dumpaddr),hl
            jp   prompt

; --- E ind b1 b2 ... : scrive byte in memoria
cmd_e:      call gethex
            jp   c,err_cmd
            push de
            pop  ix
            ld   c,0
.lp:        call gethex
            jr   c,.end
            ld   (ix+0),e
            inc  ix
            inc  c
            jr   .lp
.end:       call endline
            ld   a,c
            or   a
            jp   z,err_cmd
            jp   prompt

; --- F ini fine b : riempie la memoria
cmd_f:      call gethex
            jp   c,err_cmd
            push de                 ; ini
            call gethex
            jp   c,err_cmd
            push de                 ; fine
            call gethex
            jp   c,err_cmd
            call endline
            ld   c,e                ; valore
            pop  de                 ; fine
            pop  hl                 ; ini
            push hl
            ex   de,hl
            or   a
            sbc  hl,de              ; fine - ini
            pop  hl
            jp   c,err_cmd          ; fine < ini
.lp:        ld   (hl),c
            ld   a,h
            cp   d
            jr   nz,.nx
            ld   a,l
            cp   e
            jp   z,prompt
.nx:        inc  hl
            jr   .lp

; --- G ind : esegue con CALL; il programma torna con RET
cmd_g:      call gethex
            jp   c,err_cmd
            call endline
            ex   de,hl
            ld   de,prompt
            push de                 ; indirizzo di ritorno = prompt
            jp   (hl)

; --- I porta : legge una porta
cmd_i:      call gethex
            jp   c,err_cmd
            call endline
            ld   c,e
            in   a,(c)
            call phex2
            call crlf
            jp   prompt

; --- O porta b : scrive una porta
cmd_o:      call gethex
            jp   c,err_cmd
            push de
            call gethex
            jp   c,err_cmd
            call endline
            ld   a,e
            pop  bc                 ; C = porta
            out  (c),a
            jp   prompt

; --- C : pulisce lo schermo
cmd_c:      call cls_term
            jp   prompt

; --- ? : aiuto
cmd_help:   ld   hl,s_help
            call puts
            jp   prompt

; --- L : carica Intel HEX dalla seriale
;     Dopo ogni record manda '.' sulla seriale (solo li'), in caso di errore '!'.
;     Il programma tools/z80run.py aspetta questi caratteri prima di mandare
;     il record successivo.
cmd_l:      call endline
            ld   hl,s_load
            call puts
            xor  a
            ld   (hexflag),a
            ld   hl,0
            ld   (hexcount),hl
            ld   (hexfirst),hl
.rec:       call getc
            cp   1Bh                ; Esc = annulla
            jp   z,.abort
            cp   ':'
            jr   nz,.rec
            ld   c,0                ; checksum
            call gethexbyte
            jp   c,.bad
            ld   b,a                ; numero di byte
            call gethexbyte
            jp   c,.bad
            ld   d,a
            call gethexbyte
            jp   c,.bad
            ld   e,a                ; DE = indirizzo
            call gethexbyte
            jp   c,.bad
            cp   1
            jr   z,.eof
            or   a
            jr   nz,.ok             ; tipi di record non usati: ignorati
            ld   a,(hexflag)
            or   a
            jr   nz,.data
            ld   (hexfirst),de
            inc  a
            ld   (hexflag),a
.data:      ld   a,b
            or   a
            jr   z,.chk
.dl:        call gethexbyte
            jr   c,.bad
            ld   (de),a
            inc  de
            ld   hl,(hexcount)
            inc  hl
            ld   (hexcount),hl
            djnz .dl
.chk:       call gethexbyte         ; il checksum riporta la somma a 0
            jr   c,.bad
            ld   a,c
            or   a
            jr   nz,.bad
.ok:        ld   a,'.'
            call sputc
            jr   .rec
.eof:       call gethexbyte
            ld   a,'.'
            call sputc
            ld   hl,s_loaded
            call puts
            ld   hl,(hexcount)
            call phex4
            ld   hl,s_from
            call puts
            ld   hl,(hexfirst)
            call phex4
            ld   a,'h'
            call putc
            call crlf
            jp   prompt
.bad:       ld   a,'!'
            call sputc
            ld   hl,s_hexerr
            jp   err_msg
.abort:     ld   hl,s_abort
            call puts
            jp   prompt

; --- legge 2 cifre esadecimali dalla seriale -> A, somma in C. CY = errore.
;     Usa L.
gethexbyte: call getnib
            ret  c
            rlca
            rlca
            rlca
            rlca
            ld   l,a
            call getnib
            ret  c
            or   l
            ld   l,a
            add  a,c
            ld   c,a
            ld   a,l
            or   a                  ; CY = 0
            ret

getnib:     call getc
            call toupper
            jp   hexval

; =============================================================================
; Analisi della riga
; =============================================================================

; --- salta gli spazi in (HL)
skipsp:     ld   a,(hl)
            cp   ' '
            ret  nz
            inc  hl
            jr   skipsp

; --- numero esadecimale da (HL) -> DE. CY = 1 se non c'e' nessuna cifra.
gethex:     call skipsp
            ld   de,0
            ld   b,0
.lp:        ld   a,(hl)
            call hexval
            jr   c,.end
            ex   de,hl
            add  hl,hl
            add  hl,hl
            add  hl,hl
            add  hl,hl
            or   l
            ld   l,a
            ex   de,hl
            inc  hl
            inc  b
            jr   .lp
.end:       ld   a,b
            or   a
            scf
            ret  z                  ; nessuna cifra
            or   a                  ; CY = 0
            ret

; --- cifra esadecimale (maiuscola) in A -> valore 0-15. CY = 1 se non valida.
hexval:     sub  '0'
            ret  c
            cp   10
            ccf
            ret  nc                 ; 0-9
            sub  'A'-'0'
            jr   c,.bad
            cp   6
            jr   nc,.bad
            add  a,10
            or   a
            ret
.bad:       scf
            ret

toupper:    cp   'a'
            ret  c
            cp   'z'+1
            ret  nc
            sub  20h
            ret

; --- legge una riga in linebuf (terminata da 0, in maiuscolo)
;     Accetta solo caratteri stampabili (20h-7Eh): byte spuri dalla seriale
;     (00h, FFh, ...) vengono ignorati. Esc cancella la riga.
getline:    ld   hl,linebuf
            ld   b,0
.lp:        call getc
            cp   13
            jr   z,.done
            cp   1Bh
            jr   z,.esc
            cp   8
            jr   z,.bs
            cp   127
            jr   z,.bs
            cp   ' '
            jr   c,.lp              ; altri caratteri di controllo ignorati
            cp   7Fh
            jr   nc,.lp             ; 80h-FFh ignorati
            ld   c,a
            ld   a,b
            cp   LINEMAX
            jr   nc,.lp             ; riga piena
            ld   a,c
            call toupper
            ld   (hl),a
            inc  hl
            inc  b
            call putc
            jr   .lp
.bs:        ld   a,b
            or   a
            jr   z,.lp
            dec  hl
            dec  b
            ld   a,8
            call putc
            jr   .lp
.esc:       ld   a,b                ; Esc: cancella tutta la riga
            or   a
            jr   z,.lp
            ld   a,8
            call putc
            dec  hl
            dec  b
            jr   .esc
.done:      ld   (hl),0
            ret

; =============================================================================
; Ingresso / uscita
; =============================================================================

; --- aspetta un carattere dalla seriale -> A
getc:       ld   a,(pendch)      ; c'e' un carattere messo da parte da kbhit?
            or   a
            jr   z,.hw
            push af
            xor  a
            ld   (pendch),a
            pop  af
            ret
.hw:        in   a,(ACIA_STAT)
            rra
            jr   nc,.hw
            in   a,(ACIA_DATA)
            ret

; --- NZ (e A <> 0) se c'e' un carattere pronto
;     Il LF (0Ah) che molti terminali mandano dopo il CR viene scartato:
;     con la FIFO della UART restava in coda e interrompeva subito D.
;     Un carattere vero viene messo da parte e lo restituisce getc.
kbhit:      ld   a,(pendch)
            or   a
            ret  nz
            in   a,(ACIA_STAT)
            and  01h
            ret  z
            in   a,(ACIA_DATA)
            cp   10
            jr   z,.none
            ld   (pendch),a
            or   a
            ret
.none:      xor  a
            ret

; --- solo seriale. Conserva tutti i registri.
sputc:      push af
.w:         in   a,(ACIA_STAT)
            and  02h
            jr   z,.w
            pop  af
            out  (ACIA_DATA),a
            ret

; --- schermo + seriale. Conserva tutti i registri.
;     CR = a capo (sulla seriale diventa CR LF), BS = cancella a sinistra.
putc:       push af
            cp   8
            jr   nz,.n
            call sputc              ; sulla seriale: BS spazio BS
            ld   a,' '
            call sputc
            ld   a,8
.n:         call sputc
            cp   13
            jr   nz,.s
            ld   a,10
            call sputc
            ld   a,13
.s:         call scr_putc
            pop  af
            ret

crlf:       ld   a,13
            jp   putc

; --- stringa (HL, terminata da 0) su schermo + seriale. HL avanza.
puts:       ld   a,(hl)
            inc  hl
            or   a
            ret  z
            call putc
            jr   puts

; --- stringa solo sullo schermo
puts_s:     ld   a,(hl)
            inc  hl
            or   a
            ret  z
            call scr_putc
            jr   puts_s

; --- A in esadecimale (A conservato)
phex2:      push af
            rrca
            rrca
            rrca
            rrca
            call .nib
            pop  af
            push af
            call .nib
            pop  af
            ret
.nib:       and  0Fh
            add  a,'0'
            cp   '9'+1
            jr   c,.ok
            add  a,7
.ok:        jp   putc

; --- HL in esadecimale
phex4:      ld   a,h
            call phex2
            ld   a,l
            jp   phex2

setcolor:   ld   (color),a
            ret

; --- H = riga, L = colonna
gotoxy:     ld   a,h
            ld   (cury),a
            ld   a,l
            ld   (curx),a
            jp   upd_cursor

; =============================================================================
; Schermo
; =============================================================================

; --- HL = indirizzo in VRAM di (cury, curx). Usa A, DE.
scr_addr:   ld   a,(cury)
            ld   l,a
            ld   h,0
            add  hl,hl
            add  hl,hl
            add  hl,hl
            add  hl,hl              ; *16
            ld   d,h
            ld   e,l
            add  hl,hl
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

upd_cursor: ld   a,(curx)
            out  (CUR_X),a
            ld   a,(cury)
            out  (CUR_Y),a
            ret

; --- carattere in A sullo schermo. Conserva BC, DE, HL.
scr_putc:   push hl
            push de
            push bc
            cp   13
            jr   z,.cr
            cp   10
            jr   z,.done            ; LF ignorato
            cp   8
            jr   z,.bs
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
.done:      call upd_cursor
            pop  bc
            pop  de
            pop  hl
            ret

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

; --- fa salire di una riga le righe TOP..ROWS-1 e pulisce l'ultima
scroll:     ld   hl,VRAM+(TOP+1)*COLS
            ld   de,VRAM+TOP*COLS
            ld   bc,(ROWS-TOP-1)*COLS
            ldir
            ld   hl,VRAM+0800h+(TOP+1)*COLS
            ld   de,VRAM+0800h+TOP*COLS
            ld   bc,(ROWS-TOP-1)*COLS
            ldir
            ld   hl,VRAM+(ROWS-1)*COLS
            ld   bc,COLS
            jp   fill

; --- pulisce lo schermo (tranne la barra del titolo), cursore in alto
cls_term:   push af
            push bc
            push de
            push hl
            ld   hl,VRAM+TOP*COLS
            ld   bc,(ROWS-TOP)*COLS
            call fill
            xor  a
            ld   (curx),a
            ld   a,TOP
            ld   (cury),a
            call upd_cursor
            pop  hl
            pop  de
            pop  bc
            pop  af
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

; =============================================================================
; Testi
; =============================================================================
s_title:    db   " Z80-Crt Monitor 0.3 ",0B3h," Z80 8,1 MHz ",0B3h
            db   " RAM libera 8000h-FDFFh ",0B3h," ? = aiuto",0

s_hello:    db   "Monitor pronto. Scrivi ? per l'elenco dei comandi.",13,0

s_help:     db   "Comandi (numeri in esadecimale, [] = facoltativo):",13
            db   "  D [ind] [n]      mostra n byte di memoria (128); D da solo continua",13
            db   "  E ind b1 b2 ...  scrive i byte b1, b2, ... a partire da ind",13
            db   "  F ini fine b     riempie la memoria da ini a fine con il byte b",13
            db   "  G ind            esegue il programma a ind (torna con RET)",13
            db   "  L                carica un file Intel HEX dalla seriale",13
            db   "  I porta          legge una porta di I/O",13
            db   "  O porta b        scrive il byte b su una porta di I/O",13
            db   "  C                pulisce lo schermo",13
            db   "  ?                questo aiuto",13
            db   "Esc cancella la riga che stai scrivendo.",13,0

s_err:      db   "Comando non valido (? per l'aiuto)",13,0
s_load:     db   "Aspetto un file Intel HEX dalla seriale (Esc annulla)...",13,0
s_loaded:   db   "Caricati ",0
s_from:     db   "h byte, a partire da ",0
s_hexerr:   db   "Errore nel file HEX: caricamento interrotto",13,0
s_abort:    db   "Caricamento annullato",13,0
