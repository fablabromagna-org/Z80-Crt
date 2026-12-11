; =============================================================================
; Z80-Crt - definizioni per i programmi che girano sotto il monitor
;
;   include "../monitor.inc"      (percorso relativo al tuo file .asm)
;           org  8000h            ; RAM libera: 8000h-FDFFh
;
; I programmi partono con  G 8000  e tornano al monitor con RET
; (oppure con  JP MON_WARM  da qualsiasi punto).
; =============================================================================

; --- routine del monitor (tabella di salti a indirizzi fissi) ---------------
MON_PUTC    equ 0040h   ; A -> schermo e seriale. Conserva tutti i registri.
                        ;      13 = a capo, 8 = cancella a sinistra
MON_GETC    equ 0043h   ; aspetta un carattere dalla seriale -> A
MON_PUTS    equ 0046h   ; stringa puntata da HL, terminata da 0. Usa A, HL.
MON_CRLF    equ 0049h   ; a capo. Usa A.
MON_PHEX2   equ 004Ch   ; A in esadecimale (A conservato)
MON_PHEX4   equ 004Fh   ; HL in esadecimale. Usa A.
MON_KBHIT   equ 0052h   ; NZ (A <> 0) se c'e' un carattere pronto. Usa A.
MON_CLS     equ 0055h   ; pulisce lo schermo, cursore in alto
MON_COLOR   equ 0058h   ; A = colore: (sfondo << 4) | testo
MON_GOTOXY  equ 005Bh   ; H = riga (1-23), L = colonna (0-79). Usa A.
MON_WARM    equ 005Eh   ; torna al monitor (con JP)

; --- hardware -----------------------------------------------------------------
LED_PORT    equ 00h     ; OUT: bit 0..5 = LED 1..6
ACIA_STAT   equ 80h
ACIA_DATA   equ 81h
CUR_X       equ 90h
CUR_Y       equ 91h
CUR_EN      equ 92h
VIDEO_FLIP  equ 93h     ; bit0 = schermo capovolto di 180 gradi
VRAM        equ 4000h   ; caratteri: VRAM + riga*80 + colonna
ATTR        equ 4800h   ; colori:    ATTR + riga*80 + colonna
PS_WIN      equ 2000h   ; finestra di 8 KB sulla PSRAM (2000h-3FFFh)
PS_BANK     equ 0A0h    ; banco PSRAM, bit 7..0  (512 banchi da 8 KB = 4 MB)
PS_BANKH    equ 0A1h    ; banco PSRAM, bit 8
TIMER_L     equ 0B0h    ; millisecondi, byte basso (leggerlo per primo)
TIMER_H     equ 0B1h    ; millisecondi, byte alto (fotografato leggendo TIMER_L)
FAST_RAM    equ 0F000h  ; 4 KB veloci (BSRAM) F000h-FFFFh; i programmi possono
                        ; usare F000h-FDFFh, il resto e' di stack e monitor.
                        ; 8000h-EFFFh e' in PSRAM: un po' piu' lenta (~1,4x)

; --- colori -------------------------------------------------------------------
NERO        equ 0
BLU         equ 1
VERDE       equ 2
CIANO       equ 3
ROSSO       equ 4
MAGENTA     equ 5
MARRONE     equ 6
GRIGIO      equ 7
GRIGIO_SC   equ 8
BLU_CH      equ 9
VERDE_CH    equ 10
CIANO_CH    equ 11
ROSSO_CH    equ 12
MAGENTA_CH  equ 13
GIALLO      equ 14
BIANCO      equ 15
