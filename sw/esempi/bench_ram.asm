; =============================================================================
; Z80-Crt - RAM in PSRAM e RAM "veloce"
;
;   python tools/z80run.py sw/esempi/bench_ram.asm
;
; Esegue 10 volte il crivello di Eratostene "classico" (8190 elementi, il
; benchmark della rivista BYTE, 1981) e misura i millisecondi con il timer
; (porte B0h/B1h). I dati (8 KB) stanno sempre in PSRAM, lo stack nella RAM
; veloce. Il codice del crivello prima gira dove e' stato caricato (PSRAM),
; poi viene copiato nella RAM veloce (F000h) e rieseguito da li'.
;
; Misure dell'11/12/2026 con tutta la RAM in BSRAM: 3554 ms;
; con tutto (codice, dati e stack) in PSRAM: 4966 ms.
; =============================================================================
            include "monitor.inc"

SIZE        equ 8190
GIRI        equ 10

            org  8000h

start:      ld   hl,s_titolo
            call MON_PUTS

            ld   hl,s_psram         ; 1) codice in PSRAM
            call MON_PUTS
            ld   hl,sieve
            call prova
            ld   (t_ps),hl

            ld   hl,sieve           ; 2) codice copiato nella RAM veloce
            ld   de,FAST_RAM
            ld   bc,sieve_fine - sieve
            ldir
            ld   hl,s_fast
            call MON_PUTS
            ld   hl,FAST_RAM
            call prova
            ld   (t_fast),hl

            ld   hl,s_primi         ; controllo: devono essere 1899
            call MON_PUTS
            ld   hl,(count)
            call pdec
            call MON_CRLF

            ld   hl,s_rapp          ; t_ps / t_fast, arrotondato al decimo
            call MON_PUTS
            ld   hl,(t_fast)
            ld   de,100
            call div16              ; HL = t_fast / 100
            ex   de,hl
            ld   hl,(t_ps)
            call div16              ; HL = rapporto x 100
            ld   de,5
            add  hl,de              ; arrotonda
            ld   de,10
            call div16              ; HL = rapporto x 10
            ld   de,10
            call div16              ; HL = parte intera, BC = decimi
            push bc
            call pdec
            ld   a,','
            call MON_PUTC
            pop  bc
            ld   a,c
            add  a,'0'
            call MON_PUTC
            ld   hl,s_volte
            call MON_PUTS
            ret

; --- HL = indirizzo del crivello. Stampa e restituisce in HL i millisecondi ----
prova:      ld   (.dove+1),hl       ; si modifica la CALL qui sotto
            call timer
            ld   (t0),hl
            ld   b,GIRI
.giro:      push bc
.dove:      call sieve
            pop  bc
            djnz .giro
            call timer
            ld   de,(t0)
            or   a
            sbc  hl,de
            push hl
            call pdec
            ld   hl,s_ms
            call MON_PUTS
            pop  hl
            ret

timer:      in   a,(TIMER_L)        ; prima il byte basso: fotografa anche l'alto
            ld   l,a
            in   a,(TIMER_H)
            ld   h,a
            ret

; --- crivello: conta i primi in (count) -----------------------------------------
sieve:      ld   hl,flags
            ld   (hl),1
            ld   de,flags+1
            ld   bc,SIZE-1
            ldir
            ld   hl,0
            ld   (count),hl
            ld   de,0               ; DE = i
.loop:      ld   hl,flags
            add  hl,de
            ld   a,(hl)
            or   a
            jr   z,.next
            ld   h,d
            ld   l,e
            add  hl,hl
            inc  hl
            inc  hl
            inc  hl                 ; HL = primo = 2i + 3
            ld   b,h
            ld   c,l                ; BC = primo
            add  hl,de              ; HL = k = i + primo
.kloop:     ld   a,l                ; k < SIZE ?
            sub  low SIZE
            ld   a,h
            sbc  a,high SIZE
            jr   nc,.kdone
            push hl
            push de
            ld   de,flags
            add  hl,de
            ld   (hl),0
            pop  de
            pop  hl
            add  hl,bc              ; k += primo
            jr   .kloop
.kdone:     ld   hl,(count)
            inc  hl
            ld   (count),hl
.next:      inc  de
            ld   a,e
            cp   low SIZE
            jr   nz,.loop
            ld   a,d
            cp   high SIZE
            jr   nz,.loop
            ret
sieve_fine:

; --- HL in decimale, senza zeri iniziali --------------------------------------
pdec:       ld   e,0                ; E = 1 dopo la prima cifra stampata
            ld   bc,-10000
            call .cifra
            ld   bc,-1000
            call .cifra
            ld   bc,-100
            call .cifra
            ld   bc,-10
            call .cifra
            ld   a,l
            add  a,'0'
            jp   MON_PUTC
.cifra:     ld   a,'0'-1
.d1:        inc  a
            add  hl,bc
            jr   c,.d1
            sbc  hl,bc
            cp   '0'
            jr   nz,.stampa
            bit  0,e
            ret  z                  ; zero iniziale: non lo stampo
.stampa:    ld   e,1
            jp   MON_PUTC

; --- HL = HL / DE, BC = resto -----------------------------------------------------
div16:      ld   b,h
            ld   c,l                ; BC = dividendo, poi quoziente
            ld   hl,0               ; HL = resto
            ld   a,16
.v1:        sla  c
            rl   b
            adc  hl,hl
            sbc  hl,de
            jr   nc,.v2
            add  hl,de              ; non ci sta: si rimette a posto
            jr   .v3
.v2:        inc  c                  ; ci sta: bit del quoziente a 1
.v3:        dec  a
            jr   nz,.v1
            push hl
            ld   h,b
            ld   l,c
            pop  bc
            ret

s_titolo:   db   "Crivello di Eratostene, 8190 elementi, 10 giri (dati in PSRAM)",13,0
s_psram:    db   "  codice in PSRAM:       ",0
s_fast:     db   "  codice in RAM veloce:  ",0
s_ms:       db   " ms",13,0
s_primi:    db   "  Primi trovati: ",0
s_rapp:     db   "  La RAM veloce guadagna ",0
s_volte:    db   " volte",13,0

t0:         dw   0
t_ps:       dw   0
t_fast:     dw   0
count:      dw   0
flags:      ds   SIZE
