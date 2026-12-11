; =============================================================================
; Z80-Crt - programma di prova
;  - stampa un messaggio sulla seriale
;  - rimanda indietro (eco) quello che scrivi nel terminale
;  - fa contare in binario i 6 LED (il contatore sta in RAM: prova anche la RAM)
;
; Assemblare con:  sjasmplus --raw=rom.bin main.asm
; =============================================================================

LED_PORT    equ 00h
ACIA_STAT   equ 80h         ; bit0 = carattere ricevuto, bit1 = TX libero
ACIA_DATA   equ 81h

ledval      equ 8000h       ; variabile in RAM

            org 0000h

reset:      di
            ld   sp,0000h           ; lo stack parte da FFFFh (cima della RAM)
            xor  a
            ld   (ledval),a
            out  (LED_PORT),a
            ld   hl,banner
            call puts
            ld   de,0

loop:       in   a,(ACIA_STAT)
            rra                     ; bit0 -> carry
            jr   nc,nochar
            in   a,(ACIA_DATA)
            call putc
            cp   13                 ; Invio -> aggiunge anche il line feed
            jr   nz,nochar
            ld   a,10
            call putc

nochar:     inc  de                 ; circa mezzo secondo per giro completo
            ld   a,d
            or   e
            jr   nz,loop
            ld   a,(ledval)
            inc  a
            ld   (ledval),a
            out  (LED_PORT),a
            jr   loop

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

banner:     db   13,10
            db   "Z80-Crt: Z80 (T80) su Tang Nano 9K",13,10
            db   "Scrivi qualcosa: te lo rimando indietro.",13,10,0
