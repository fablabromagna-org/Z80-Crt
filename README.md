# Z80-Crt

**Un computer Z80 dentro una FPGA da 15 euro, con il suo schermo a colori.**

Z80-Crt è un piccolo computer anni '80 ricostruito dentro una **Sipeed Tang Nano 9K**
(FPGA Gowin GW1NR-9) con il display LCD 5" 800×480 del kit Sipeed. Ha uno Z80 a
8,1 MHz, un monitor in ROM, testo 80×24 a 16 colori, 4 MB di memoria a banchi,
e si programma in assembler dal PC con un solo clic da VS Code.

È un progetto didattico del **FabLab Romagna A.P.S.**: tutto è pensato per essere
letto, capito e modificato, dal Verilog della CPU fino alla scatola stampata in 3D.

<p align="center">
  <img src="img/FotoFronte.jpg" width="640" alt="Z80-Crt sul suo leggio">
</p>

## Cosa fa

- **CPU Z80** (core TV80 in Verilog) a 8,1 MHz.
- **Video testuale 80×24** a 16 colori (palette CGA), font Terminus 10×20 con i
  caratteri grafici CP437, cursore hardware, immagine capovolgibile.
- **Monitor in ROM**: esamina e modifica la memoria, carica programmi in Intel
  HEX dalla seriale, li esegue, legge e scrive le porte.
- **4 MB di PSRAM** a banchi, più 4 KB di RAM "veloce" interna.
- **UART** compatibile MC6850 a 115200 baud sulla stessa USB della scheda,
  con coda di ricezione da 256 caratteri.
- **Timer** dei millisecondi per misurare i tempi dallo Z80.
- **Workflow completo**: build e flash con un comando, programmi caricati ed
  eseguiti da VS Code con quattro pulsanti.
- **Contenitore stampabile** in OpenSCAD, con leggio.

<p align="center">
  <img src="img/DettaglioMonitor.jpg" width="640" alt="Il monitor: dump della memoria">
</p>

---

## Indice

1. [L'hardware dentro l'FPGA](#lhardware-dentro-lfpga)
2. [Le memorie della Tang Nano 9K](#le-memorie-della-tang-nano-9k)
3. [Un po' di benchmark](#un-po-di-benchmark)
4. [Mappa di memoria e porte](#mappa-di-memoria-e-porte)
5. [Il video](#il-video)
6. [Il monitor](#il-monitor)
7. [Workflow: dal PC alla scheda](#workflow-dal-pc-alla-scheda)
8. [Il contenitore](#il-contenitore)
9. [Struttura del repository](#struttura-del-repository)
10. [Sviluppi futuri](#sviluppi-futuri)
11. [Licenze e crediti](#licenze-e-crediti)

---

## L'hardware dentro l'FPGA

```mermaid
flowchart LR
    XT["Quarzo 27 MHz"] --> PLL["rPLL<br/>64,8 MHz + 32,4 MHz"]
    S2["Pulsante S2"] --> RST["Reset + cpu_en<br/>32,4 / 4 = 8,1 MHz"]
    PLL --> RST
    RST --> CPU["CPU TV80 (Z80)"]
    CPU <--> BUS(("bus e<br/>decodifica"))
    BUS <--> ROM["ROM monitor<br/>8 KB BSRAM"]
    BUS <--> VRAM["VRAM 4 KB<br/>doppia porta"]
    BUS <--> FAST["RAM veloce<br/>4 KB BSRAM"]
    BUS <--> BR["ponte PSRAM<br/>WAIT + scritture postate"]
    BR <--> PS["PSRAM 4 MB<br/>controller a 64,8 MHz"]
    BUS <--> IO["porte I/O<br/>LED, cursore, timer, banchi"]
    BUS <--> UART["UART 6850<br/>FIFO 256 car."]
    UART <--> PC["PC: USB-seriale"]
    VRAM --> VID["controller video<br/>80×24, font 10×20"]
    VID --> LCD["LCD 5'' 800×480"]
```

- **Clock.** Il PLL ricava dal quarzo da 27 MHz due frequenze: 64,8 MHz per il
  controller della PSRAM (che vuole almeno 50 MHz) e 32,4 MHz per tutto il
  resto. 32,4 MHz è anche il clock dei pixel dell'LCD.
- **CPU.** Il TV80 avanza un colpo di clock su quattro (`cpu_en`), quindi gira
  a 8,1 MHz. Dal report di timing di Gowin il core regge fino a circa 33 MHz:
  togliendo il divisore lo Z80 potrebbe andare a 32,4 MHz, più di qualsiasi
  Z80 originale.
- **Video.** Il controller legge la VRAM dalla seconda porta, mentre lo Z80
  scrive dalla prima: niente "neve" e niente attese.
- **Seriale.** La UART è collegata al convertitore USB della scheda (canale B
  dell'FT2232 emulato dal BL702): lo stesso cavo USB serve per programmare
  l'FPGA e per parlare con lo Z80.

La logica occupata è meno di un terzo della 9K, e della PSRAM ne usiamo metà:
c'è parecchio spazio per crescere.

---

## Le memorie della Tang Nano 9K

La GW1NR-9 ha tre tipi di memoria, molto diversi tra loro. Capire le
differenze è metà del progetto.

| Memoria | Quantità | Velocità | Pro | Contro |
|---|---|---|---|---|
| **BSRAM** (block RAM) | 26 blocchi da 2 KB (~52 KB) | 1 clock (~30 ns) | velocissima, doppia porta, si inizializza in sintesi | poca |
| **SSRAM** (RAM distribuita, nelle LUT) | ~2 KB | combinatoria | piccole code e tabelle | consuma logica |
| **PSRAM** (2 die HyperRAM da 4 MB nel package) | 8 MB | ~300 ns per lettura casuale | tantissima | lenta in accesso casuale, serve un controller |
| Flash utente | 608 Kbit | lenta | non volatile | da gestire a parte |

**Come le usiamo:**
- **BSRAM** per la ROM del monitor, la VRAM, il font e 4 KB di RAM veloce
  (stack e variabili del monitor, più le routine critiche dei programmi).
- **SSRAM** per la coda di ricezione della UART.
- **PSRAM** (primo die) per la RAM dei programmi e per una finestra a banchi
  su tutti i 4 MB.

### La PSRAM: croce e delizia

La PSRAM è una DRAM che si fa il refresh da sola. Ha moltissima banda ma
un ritardo alto per ogni accesso singolo, che è proprio quello che fa uno Z80.
Il controller (di Feng Zhou, Apache-2.0) gira a 64,8 MHz; un ponte
in `top.v` lo collega allo Z80:

- in **lettura** lo Z80 aspetta con il segnale WAIT finché il dato non arriva;
- in **scrittura** lo Z80 prosegue subito (scrittura "postata") e aspetta
  solo se la precedente non è ancora finita;
- i due domini di clock si parlano con due bandierine a commutazione
  (`req_t` / `ack_t`).

**Quanto costa?** Il benchmark `sw/esempi/bench_ram.asm` esegue 10 volte il
crivello di Eratostene da 8190 elementi pubblicato da Jim Gilbreath su BYTE
(["A High-Level Language Benchmark", settembre 1981, pag. 180](https://archive.org/details/byte-magazine-1981-09/page/180/mode/2up)),
diventato per anni il confronto standard tra linguaggi e computer:

| Configurazione | Tempo | |
|---|---|---|
| Tutto in BSRAM | 3554 ms | riferimento |
| Tutto in PSRAM (codice, dati, stack) | 4966 ms | 1,40× più lento |
| Codice e dati in PSRAM, stack veloce | 4818 ms | |
| **Codice nella RAM veloce**, dati in PSRAM | **3604 ms** | solo +1,4% |

Lo Z80 legge dalla memoria soprattutto istruzioni: se quelle arrivano veloci,
i dati lenti pesano poco. Un ciclo critico copiato a `F000h` va praticamente
alla velocità piena. È lo stesso motivo per cui i computer veri hanno una cache.

Il test completo della PSRAM (`sw/esempi/psram_test.asm`) scrive e rilegge
4064 KB senza errori.

---

## Un po' di benchmark

Il crivello di Eratostene di Jim Gilbreath
(["A High-Level Language Benchmark", BYTE, settembre 1981, pag. 180](https://archive.org/details/byte-magazine-1981-09/page/180/mode/2up))
è stato per anni il modo standard di confrontare linguaggi e computer.
Nell'articolo ci sono due tabelle
([pag. 192](https://archive.org/details/byte-magazine-1981-09/page/192/mode/2up)):
una con i computer a 8 bit, quasi tutti Z80, e una con le macchine "grandi".
I tempi sono per **10 iterazioni**, gli stessi di `sw/esempi/bench_ram.asm`,
e gli Z80 dell'articolo girano **a 4 MHz senza stati di attesa**.

**Contro gli 8 bit.** La tabella 2 ha solo linguaggi ad alto livello: il più
veloce è il PL/I-80 di Digital Research con 14,0 s, il Microsoft MBASIC
impiega 1920 s, il Microsoft COBOL 5115 s. Z80-Crt in assembler fa 3,55 s.

**Contro le macchine "grandi".** La tabella 3 contiene anche le versioni in
assembler. Ecco dove si inserisce Z80-Crt (Z80 a 8,1 MHz):

| Sistema | Secondi |
|---|---|
| Assembler 68000, 8 MHz | 1,12 |
| C, PDP-11/70 | 1,52 |
| Assembler 8086, 8 MHz | 1,90 |
| Pascal NBS, PDP-11/70 | 2,60 |
| C Onyx (UNIX), Z8000 | 3,20 |
| **Z80-Crt, tutto in BSRAM** | **3,55** |
| **Z80-Crt, codice nella RAM veloce, dati in PSRAM** | **3,60** |
| Assembler 8088, 5 MHz (la CPU del PC IBM) | 4,00 |
| Pascal NBS, PDP-11/60 | 4,50 |
| **Z80-Crt, tutto in PSRAM** | **4,97** |
| C, PDP-11/40 | 6,10 |
| Assembler Z80, 4 MHz | 6,80 |

**La controprova.** Riportato a 4 MHz, il tempo di Z80-Crt diventa circa
7,2 s (3,554 × 8,1 / 4), contro i 6,80 dello Z80 in assembler
dell'articolo: il TV80 si comporta come uno Z80 vero dell'epoca, e il listato
di Gilbreath era solo un po' più ottimizzato del nostro.

**E senza freno?** Il TV80 regge 32,4 MHz. Con il codice in BSRAM, in
proporzione, il crivello impiegherebbe circa 0,9 s, davanti anche al 68000 in
assembler. È un conto, non una misura: sarà la prova da fare quando la
velocità della CPU diventerà selezionabile da software.

> **Una curiosità.** Il numero di BYTE con il benchmark del crivello, settembre
> 1981, aveva in copertina il tema del mese: *Artificial Intelligence*. Una
> telecamera legge *Guerra e pace* e il testo compare sullo schermo di un
> terminale: allora era un sogno da illustrazione. Quarantacinque anni dopo,
> Z80-Crt è stato progettato da una persona insieme a un'intelligenza
> artificiale (Claude, di Anthropic) e il primo confronto di prestazioni del nostro
> Z80 l'abbiamo fatto proprio con il programma pubblicato in quel numero.

---

## Mappa di memoria e porte

| Indirizzi | Contenuto |
|---|---|
| `0000h-1FFFh` | ROM del monitor (8 KB, BSRAM) |
| `2000h-3FFFh` | **finestra PSRAM** da 8 KB, banco scelto con le porte `A0h`/`A1h` |
| `4000h-4FFFh` | video: caratteri a `4000h + riga*80 + colonna`, colori a `+0800h` |
| `5000h-7FFFh` | libero |
| `8000h-EFFFh` | RAM dei programmi, 28 KB in PSRAM |
| `F000h-FDFFh` | RAM veloce (BSRAM) per le routine critiche |
| `FE00h-FFFFh` | stack e variabili del monitor (BSRAM) |

La finestra e la RAM dei programmi sono due modi di guardare la stessa PSRAM.
La RAM è collegata fissa agli ultimi quattro banchi (508-511): dalla finestra
quei banchi mostrano il programma in esecuzione, quindi non vanno usati come
spazio libero.

<p align="center"><img src="img/mappa_psram.svg" width="680" alt="Finestra PSRAM e RAM dei programmi"></p>

| Porta | Funzione |
|---|---|
| `00h` | LED: bit 0..5 = LED 1..6 |
| `80h` | UART stato: bit 0 carattere ricevuto, bit 1 trasmettitore libero, bit 5 carattere perso |
| `81h` | UART dati |
| `90h` / `91h` | cursore: colonna (0-79) / riga (0-23) |
| `92h` | bit 0 = cursore visibile |
| `93h` | bit 0 = schermo capovolto di 180° (acceso di default) |
| `A0h` / `A1h` | banco PSRAM: bit 7..0 / bit 8 (512 banchi da 8 KB) |
| `B0h` / `B1h` | millisecondi, 16 bit (leggere prima `B0h`: "fotografa" anche il byte alto) |

Tutti i nomi sono in `sw/monitor.inc`.

---

## Il video

- **80 colonne × 24 righe**, il formato standard dei terminali CP/M: celle da
  10×20 pixel che riempiono esattamente lo schermo 800×480.
- **Font Terminus 10×20** (grassetto di default, normale in alternativa con la
  variabile `Z80CRT_FONT=font10x20.hex`). I caratteri grafici CP437 toccano i
  bordi della cella, quindi le cornici si uniscono da sole.
- **Attributi**: bit 3..0 colore del testo, bit 7..4 colore dello sfondo,
  palette CGA a 16 colori in RGB565.
- **Capovolgimento** di 180° con la porta `93h`, per montare il display come
  serve. Nel monitor: `O 93 00` per raddrizzarlo.

<p align="center"><img src="img/font_10x20.png" width="560" alt="Anteprima del font 10x20"></p>

---

## Il monitor

All'accensione (o premendo S2) compare la barra del titolo e il prompt `> `.
I numeri sono in esadecimale.

| Comando | Cosa fa |
|---|---|
| `D [ind] [n]` | mostra n byte di memoria (128); `D` da solo continua |
| `E ind b1 b2 ...` | scrive i byte a partire da ind |
| `F ini fine b` | riempie la memoria con il byte b |
| `G ind` | esegue a ind; il programma torna al monitor con `RET` |
| `L` | carica un file Intel HEX dalla seriale |
| `I porta` / `O porta b` | legge / scrive una porta di I/O |
| `C` | pulisce lo schermo |
| `?` | aiuto |

I programmi usano le routine del monitor tramite una tabella di salti a
indirizzi fissi (`MON_PUTC`, `MON_PUTS`, `MON_COLOR`, `MON_GOTOXY`, ...),
descritte in `sw/monitor.inc`:

```asm
            include "monitor.inc"
            org  8000h

start:      ld   a,(BLU << 4) | GIALLO     ; giallo su blu
            call MON_COLOR
            ld   hl,saluto
            call MON_PUTS
            ret                            ; torna al monitor

saluto:     db   " Ciao dal tuo primo programma Z80! ",0
```

---

## Workflow: dal PC alla scheda

### Cosa serve

1. **Gowin EDA** (testato con la 1.9.12.04). La licenza gratuita "Float" del
   server Sipeed funziona.
2. **Python 3.8+**. Lo script `tools\prepara_venv.bat` crea un ambiente
   privato in `.venv` con pyserial, senza toccare il Python di sistema.
3. **sjasmplus**, l'assembler Z80: si scarica da
   [github.com/z00m128/sjasmplus](https://github.com/z00m128/sjasmplus/releases)
   e si scompatta in `tools/` (oppure si mette nel PATH, oppure si imposta
   `Z80CRT_SJASMPLUS`).
4. **VS Code**, facoltativo ma consigliato.

### L'FPGA: un comando solo

```
python build.py              assembla il monitor, sintetizza e carica in SRAM
python build.py --flash      ... e scrive in flash (resta dopo lo spegnimento)
python build.py --prog-only  ricarica l'ultimo bitstream
python build.py --term COM10 apre anche il terminale (si esce con Ctrl+X)
```

`build.py` genera i file per Gowin, lancia la sintesi con `gw_sh` e programma
la scheda con `programmer_cli`. Le difficoltà incontrate con Gowin (core T80
sintetizzato male, BSRAM a doppia porta, pin SSPI, cavo giusto per la flash)
sono raccolte in [Docs/NOTE_GOWIN.md](Docs/NOTE_GOWIN.md).

### I programmi: un clic da VS Code

`tools/z80run.py` assembla un sorgente, lo carica nello Z80 tramite il monitor
(Intel HEX con conferma per ogni riga), lo avvia con `G 8000` e apre il
terminale sulla stessa porta:

```
python tools/z80run.py sw/esempi/ciao.asm
```

Per lavorare in VS Code si copia la cartella **`modello-progetto`**: contiene
lo scheletro `main.z80` e le impostazioni di VS Code. All'apertura VS Code
propone tre estensioni (sintassi Z80 per sjasmplus, pulsanti nella barra di
stato, conteggio dei cicli) e nella barra in basso compaiono i pulsanti:

<p align="center"><img src="img/VSCode3.png" width="560" alt="I pulsanti nella barra di stato"></p>

| Pulsante | Cosa fa |
|---|---|
| **Compila** | assembla il file aperto; gli errori vanno nel pannello Problemi con la riga evidenziata |
| **Carica** | assembla e carica a `8000h`, senza avviare |
| **Esegui** | assembla, carica, avvia e apre il terminale |
| **Terminale** | solo terminale (Ctrl+X per uscire) |

<p align="center">
  <img src="img/VSCode1.png" width="49%" alt="Compilazione in VS Code">
  <img src="img/VSCode2.png" width="49%" alt="Terminale con lo Z80 in VS Code">
</p>

In `modello-progetto/.vscode/settings.json` vanno indicati il percorso di
Z80-Crt (`z80crt.home`) e la porta seriale (`z80crt.porta`). Dettagli in
[modello-progetto/LEGGIMI.md](modello-progetto/LEGGIMI.md).

### Simulazione

`sim/run_sim.sh` simula con **iverilog** l'intero sistema (Z80, memorie, UART,
video e un modello comportamentale della PSRAM) e ricostruisce un fotogramma
dell'LCD in un'immagine. È stato lo strumento decisivo per trovare i problemi
più difficili.

---

## Il contenitore

Il contenitore è in OpenSCAD, completamente parametrico
(`contenitore/z80crt_contenitore_v2.scad`), e si stampa senza supporti.
Gli STL pronti sono in `contenitore/v2`.

| Pezzo | Cosa fa |
|---|---|
| **Frontale** | cornice con la finestra del display |
| **Piastra** | si incastra a pressione nella cornice, isola il retro metallico del display e porta la **culla della Tang**: la scheda entra a scatto tra ganci e fermi, così la forza della spina USB non arriva al flat |
| **Retro** | coperchio con finestra sopra la Tang (LED e pulsanti a vista), canale per la spina USB e foro HDMI |
| **Sportello** | chiude la finestra: due dentini e una vite M2.5 |
| **Leggio** | tiene la scatola in piedi, inclinata di 30° |

<p align="center">
  <img src="img/contenitore_v2_esploso.png" width="49%" alt="Vista esplosa">
  <img src="img/contenitore_v2_piastra.png" width="49%" alt="Piastra con la culla della Tang">
</p>
<p align="center">
  <img src="img/contenitore_v2_retro_aperto.png" width="49%" alt="Retro senza sportello">
  <img src="img/contenitore_v2_retro_chiuso.png" width="49%" alt="Retro con lo sportello">
</p>
<p align="center"><img src="img/contenitore_v2_in_piedi.png" width="560" alt="Sul leggio"></p>

Le misure di riferimento della Tang e della schedina del display sono state
prese sul pezzo montato: [img/quote_retro_display.jpg](img/quote_retro_display.jpg).
Stampata in due colori (frontale blu, retro rosso) fa davvero "computer anni '80".

---

## Struttura del repository

```
build.py                     build e programmazione dell'FPGA in un comando
fpga/src/top.v               il computer: CPU, memorie, ponte PSRAM, porte
fpga/src/lcd_text.v          controller video 80x24
fpga/src/uart.v              UART con la coda di ricezione
fpga/src/tv80/               core Z80 TV80 (MIT)
fpga/src/psram/              controller PSRAM di Feng Zhou (Apache-2.0)
fpga/src/font10x20*.hex      font Terminus 10x20 (SIL OFL 1.1)
fpga/constraints/            pin e clock della Tang Nano 9K
fpga/*_template.*            modelli da cui build.py genera i file per Gowin
sw/monitor/monitor.asm       il monitor in ROM
sw/monitor.inc               indirizzi, porte e colori per i programmi
sw/esempi/                   ciao, test della PSRAM, benchmark
tools/z80run.py              assembla, carica ed esegue un programma
tools/make_font10.py         genera il font dai font console Terminus
tools/prepara_venv.bat       ambiente Python privato
modello-progetto/            cartella da copiare per lavorare in VS Code
sim/                         simulazione con iverilog
contenitore/                 OpenSCAD e STL della scatola
Docs/                        note tecniche
img/                         immagini di questo README
```

---

## Sviluppi futuri

**Il computer**
- **Monitor 0.3 con debug**: comandi per registri, breakpoint, passo singolo e
  continua. Più avanti un'unità di debug in Verilog, con breakpoint hardware e
  passo singolo veri: è il vantaggio di avere la CPU in un FPGA.
- **CP/M 2.2**: tutta la RAM in PSRAM, BIOS e stack nella RAM veloce, dischi
  RAM nei banchi liberi, schermo e "controller disco" tramite porte I/O.
  Sarebbero 55,75 KB di TPA e due dischi da 1 e 2 MB.
  <p align="center"><img src="img/cpm_layout.svg" width="600" alt="Layout del CP/M"></p>
- **Secondo die** della PSRAM, per arrivare a 8 MB.
- **microSD** per dischi permanenti (la scheda ha lo slot).
- **Tastiera** PS/2 o USB, per usarlo senza PC.
- **Audio**: un chip sonoro AY-3-8910 o SN76489 in Verilog verso un DAC I²S,
  magari con DSP scritti in [Faust](https://faust.grame.fr/).
- **Velocità selezionabile da software**: 4 MHz per la compatibilità, fino a
  32 MHz per i calcoli.

**Gli strumenti**
- **Estensione VS Code** (`.vsix`) che sostituisce il modello di progetto:
  comando "Nuovo programma", pulsanti integrati, scelta della porta, Python e
  sjasmplus inclusi.
- **IDE nel browser** con la Web Serial API: editor, assembler, caricamento e
  debugger in una pagina di Chrome.

**Altre CPU**

La stessa infrastruttura (clock, memorie, video, UART, workflow) si presta ad
altri processori: cambia il core e la ROM, il resto resta.
- **6502** (core T65 o Arlet): il passo più naturale, sta comodamente nella 9K.
- **6809**: core disponibili, interessante per la didattica.
- **68000**: il core J68 è pensato per FPGA piccole; ci si arriva con la PSRAM.
- **Computer storici**: ZX80 e ZX81 (il "video fatto dalla CPU" è una lezione
  splendida sul ciclo M1 e sul refresh), poi lo ZX Spectrum, che grazie alla
  PSRAM ci sta.

---

## Licenze e crediti

Il codice e i disegni di Z80-Crt sono rilasciati con licenza **MIT** (vedi
[LICENSE](LICENSE)). I componenti di terze parti mantengono le loro licenze,
tutte compatibili:

| Componente | Autore | Licenza |
|---|---|---|
| Core Z80 TV80 (`fpga/src/tv80`) | Guy Hutchison, da [hutch31/tv80](https://github.com/hutch31/tv80) | MIT |
| Controller PSRAM (`fpga/src/psram`) | Feng Zhou, da [zf3/psram-tang-nano-9k](https://github.com/zf3/psram-tang-nano-9k) | Apache-2.0 |
| Font Terminus (`fpga/src/font*.hex`) | Dimitar Zhekov | SIL Open Font License 1.1 |
| sjasmplus (non incluso, da scaricare) | z00m128 e altri | BSD-3-Clause |

Dettagli in [Docs/TERZE_PARTI.md](Docs/TERZE_PARTI.md).

Progetto di **FabLab Romagna A.P.S.**, 2026 realizzato con Anthropic Claude da maurizio.conti@fablabromagna.org 11 dicembre 2026
