# Modello di progetto Z80-Crt per VS Code

## Una volta sola

1. Doppio clic su `Z80-Crt\tools\prepara_venv.bat`: crea il Python privato
   `Z80-Crt\.venv` con pyserial. Il Python di sistema non viene toccato.
2. Se Z80-Crt non e' in `C:\Users\maurizio\Desktop\Claude\Z80-Crt`, o la scheda
   non e' su COM10, correggi `z80crt.home` e `z80crt.porta` in
   `.vscode\settings.json` di questo modello.

## Per ogni programma nuovo

1. Copia questa cartella e rinominala (per esempio `C:\Z80\lampeggio`).
2. Aprila in VS Code (File > Apri cartella). La prima volta VS Code propone le
   estensioni consigliate: installale.
3. Apri `main.z80` e usa i pulsanti in basso:

| Pulsante  | Cosa fa |
|-----------|---------|
| Compila   | assembla il file aperto; gli errori vanno nel pannello Problemi |
| Carica    | assembla e carica a 8000h, senza avviare |
| Esegui    | assembla, carica, avvia e apre il terminale |
| Terminale | solo terminale con lo Z80 |

Nel terminale si esce con **Ctrl+X**. Finche' il terminale e' aperto la porta
e' occupata: chiudilo prima di premere di nuovo Esegui o Carica.

Lo Z80 deve essere acceso con il monitor al prompt (`> `).
Il file `monitor.inc` si include semplicemente con `include "monitor.inc"`.
I file prodotti (.bin, .lst) vanno nella sottocartella `build`, nascosta.
