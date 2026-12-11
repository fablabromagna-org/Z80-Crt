#!/usr/bin/env python3
"""
Z80-Crt - carica un programma nello Z80 tramite il monitor e lo esegue.

  python tools/z80run.py sw/esempi/ciao.asm              assembla, carica, esegue
  python tools/z80run.py prog.asm --port COM10           su un'altra porta
  python tools/z80run.py prog.bin --org 9000 --no-go     carica un .bin a 9000h
  python tools/z80run.py prog.hex                        carica un Intel HEX
  python tools/z80run.py main.z80 --asm-only             assembla soltanto
  python tools/z80run.py                                 apre solo il terminale

I sorgenti possono avere estensione .z80, .asm o .a80. Il file monitor.inc si
include con  include "monitor.inc"  da qualsiasi cartella (sw/ e' nel percorso
di ricerca). Per un sorgente fuori da Z80-Crt il .bin e il .lst finiscono nella
sottocartella build/ accanto al sorgente.

Alla fine resta aperto il terminale (Ctrl+X per uscire): la porta non viene
chiusa e riaperta, perche' chiuderla mentre il programma gira manda caratteri
spuri allo Z80 (che il monitor poi interpreta come comandi).

Il programma .asm deve iniziare con  org 8000h  (o con l'indirizzo dato a --org).
Il monitor deve essere al prompt ("> ").
"""

import argparse
import os
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
import build  # noqa: E402  (stesse impostazioni di build.py: sjasmplus, baud)

DEFAULT_PORT = os.environ.get("Z80CRT_PORT", "COM10")
SRC_EXT = {".z80", ".asm", ".a80"}


def assemble_src(src: Path) -> Path:
    """Assembla un sorgente con sjasmplus. sw/ e' nel percorso degli include,
    cosi'  include "monitor.inc"  funziona da qualsiasi cartella."""
    if src.is_relative_to(ROOT / "sw"):           # esempi e test di Z80-Crt
        out = build.BUILD / "prog" / (src.stem + ".bin")
    else:
        out = src.parent / "build" / (src.stem + ".bin")
    out.parent.mkdir(parents=True, exist_ok=True)
    build.step(f"Assemblo {src.name}")
    exe = build.find_sjasmplus()
    build.run([exe, "--nologo", f"--inc={build.posix(ROOT / 'sw')}",
               f"--raw={build.posix(out)}", f"--lst={build.posix(out.with_suffix('.lst'))}",
               build.posix(src)], cwd=src.parent)
    return out


def open_port(serial, port):
    try:
        return serial.Serial(port, build.BAUD, timeout=2)
    except serial.SerialException as e:
        build.die(f"non riesco ad aprire {port}: {e}\n"
                  "  La scheda e' collegata? C'e' un altro terminale aperto su quella porta?\n"
                  "  (nel terminale di VS Code si esce con Ctrl+X)")


def to_intel_hex(data: bytes, org: int) -> list:
    recs = []
    for i in range(0, len(data), 16):
        chunk = data[i:i + 16]
        addr = org + i
        rec = bytes([len(chunk), addr >> 8, addr & 0xFF, 0]) + chunk
        recs.append(":" + rec.hex().upper() + f"{(-sum(rec)) & 0xFF:02X}")
    recs.append(":00000001FF")
    return recs


def first_hex_address(lines):
    for l in lines:
        if l.startswith(":") and l[7:9] == "00":
            return int(l[3:7], 16)
    return None


def wait_prompt(ser, timeout=3.0):
    """Legge finche' il monitor non mostra il prompt "> "."""
    ser.timeout = timeout
    got = ser.read_until(b"> ")
    if not got.endswith(b"> "):
        build.die(f"il monitor non risponde con il prompt (ricevuto {got[-40:]!r})")


def send_cmd(ser, text):
    """Manda un comando un carattere alla volta, aspettando l'eco di ognuno:
    cosi' il monitor non perde caratteri anche se e' impegnato."""
    ser.timeout = 1
    for ch in text.encode():
        ser.write(bytes([ch]))
        echo = ser.read(1)
        if echo != bytes([ch]):
            build.die(f"il monitor ha risposto {echo!r} invece di {chr(ch)!r}")
    ser.write(b"\r")


def terminal(ser):
    """Terminale sulla porta gia' aperta (senza chiuderla e riaprirla)."""
    from serial.tools.miniterm import Miniterm
    build.step(f"Terminale su {ser.port} a {build.BAUD} baud (Ctrl+X per uscire)")
    ser.timeout = 1
    m = Miniterm(ser, echo=False, eol="crlf")
    m.exit_character = chr(0x18)       # Ctrl+X
    m.menu_character = chr(0x14)       # Ctrl+T
    m.set_rx_encoding("latin-1")
    m.set_tx_encoding("latin-1")
    m.start()
    try:
        m.join(True)
    except KeyboardInterrupt:
        pass
    m.join()


def import_serial():
    try:
        import serial
        return serial
    except ImportError:
        build.die("serve pyserial. Lancia tools\\prepara_venv.bat oppure:  python -m pip install pyserial")


def main():
    ap = argparse.ArgumentParser(description="Carica ed esegue un programma con il monitor")
    ap.add_argument("file", type=Path, nargs="?",
                    help=".z80/.asm/.a80, .bin oppure .hex (senza file: solo terminale)")
    ap.add_argument("--port", default=DEFAULT_PORT, help=f"porta seriale (default {DEFAULT_PORT})")
    ap.add_argument("--org", default="8000", help="indirizzo di caricamento in esadecimale (default 8000)")
    ap.add_argument("--no-go", action="store_true", help="carica soltanto, senza eseguire")
    ap.add_argument("--asm-only", action="store_true", help="assembla soltanto, senza caricare")
    ap.add_argument("--term", action="store_true", help="(ora e' il comportamento predefinito)")
    ap.add_argument("--no-term", action="store_true",
                    help="non aprire il terminale (sconsigliato se il programma viene eseguito)")
    a = ap.parse_args()

    if a.file is None:                        # solo terminale
        serial = import_serial()
        ser = open_port(serial, a.port)
        try:
            terminal(ser)
        finally:
            ser.close()
        return

    f = a.file.resolve()
    ext = f.suffix.lower()
    if ext not in SRC_EXT | {".bin", ".hex"}:
        build.die(f"{f.name}: apri nell'editor un sorgente .z80 (o .asm, .bin, .hex)")
    if not f.exists():
        build.die(f"{f} non esiste")
    org = int(a.org, 16)
    if ext == ".hex":
        records = [l.strip() for l in f.read_text().splitlines() if l.strip().startswith(":")]
        org = first_hex_address(records) or org
    else:
        if ext in SRC_EXT:
            data = assemble_src(f).read_bytes()
        else:
            data = f.read_bytes()
        if not data:
            build.die("il programma e' vuoto")
        if org < 0x8000 or org + len(data) > 0xFE00:
            build.die(f"il programma ({len(data)} byte a {org:04X}h) esce dalla RAM libera 8000h-FDFFh")
        records = to_intel_hex(data, org)
        print(f"  {len(data)} byte da caricare a {org:04X}h")

    if a.asm_only:
        print("\nCompilato.")
        return

    serial = import_serial()
    build.step(f"Caricamento su {a.port}")
    ser = open_port(serial, a.port)
    try:
        ser.write(b"\x1b\r")                  # Esc: annulla L o riga in corso
        wait_prompt(ser)
        time.sleep(0.05)
        ser.reset_input_buffer()
        send_cmd(ser, "L")
        time.sleep(0.3)                       # il monitor scrive "Aspetto un file..."
        ser.reset_input_buffer()
        for n, rec in enumerate(records, 1):
            ser.write(rec.encode() + b"\r\n")
            ack = ser.read(1)
            if ack != b".":
                build.die(f"il monitor non ha confermato il record {n} "
                          f"(risposta {ack!r}). E' acceso e al prompt?")
            print(f"\r  record {n}/{len(records)}", end="", flush=True)
        print()
        wait_prompt(ser)                      # "Caricati ... byte" e poi "> "
        # Il "\r\n" dopo l'ultimo record resta nella FIFO della UART: il monitor
        # lo legge come riga vuota e risponde con un altro "> ". Lo si lascia
        # finire e si butta via, cosi' l'eco del comando G arriva pulito.
        time.sleep(0.15)
        ser.reset_input_buffer()
        if not a.no_go:
            print(f"  Eseguo: G {org:04X}")
            send_cmd(ser, f"G {org:04X}")

        if a.no_term:
            time.sleep(1)
        else:
            terminal(ser)
    finally:
        ser.close()
    print("\nFatto.")


if __name__ == "__main__":
    main()
