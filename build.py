#!/usr/bin/env python3
"""
Z80-Crt - build e caricamento in un colpo solo.

  python build.py                 assembla, sintetizza e carica in SRAM
  python build.py --flash         idem, ma scrive nella flash (resta dopo lo spegnimento)
  python build.py --term COM5     ...e alla fine apre il terminale seriale su COM5
  python build.py --no-prog       solo build, senza caricare
  python build.py --prog-only     carica l'ultimo bitstream senza ricompilare
  python build.py --asm sw/altro/main.asm   usa un altro programma Z80 come ROM

Percorsi configurabili con variabili d'ambiente:
  Z80CRT_GOWIN      cartella di installazione Gowin
  Z80CRT_SJASMPLUS  eseguibile sjasmplus (default: cercato nel PATH)
"""

import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path

# --------------------------------------------------------------------- config
GOWIN_DIR = Path(os.environ.get("Z80CRT_GOWIN", r"C:\Gowin\Gowin_V1.9.12.04_x64"))
SJASMPLUS = os.environ.get("Z80CRT_SJASMPLUS", "sjasmplus")
# font del video: "font10x20b.hex" (grassetto) oppure "font10x20.hex" (normale)
FONT_HEX  = os.environ.get("Z80CRT_FONT", "font10x20b.hex")
ROM_SIZE  = 8192
BAUD      = 115200

ROOT      = Path(__file__).resolve().parent
FPGA      = ROOT / "fpga"
SRC       = FPGA / "src"
CONS      = FPGA / "constraints"
BUILD     = FPGA / "build"
DEFAULT_ASM = ROOT / "sw" / "monitor" / "monitor.asm"


def step(msg):
    print(f"\n=== {msg}")


def die(msg):
    print(f"\nERRORE: {msg}")
    sys.exit(1)


def run(cmd, cwd=None):
    print("  >", " ".join(str(c) for c in cmd))
    r = subprocess.run([str(c) for c in cmd], cwd=cwd)
    if r.returncode != 0:
        die(f"comando fallito (codice {r.returncode})")


def posix(p: Path) -> str:
    return str(p).replace("\\", "/")


# ----------------------------------------------------------------- passi build
def find_sjasmplus():
    exe = shutil.which(SJASMPLUS) or (SJASMPLUS if Path(SJASMPLUS).exists() else None)
    if not exe:                       # anche dentro tools/sjasmplus-*/
        hits = sorted(ROOT.glob("tools/sjasmplus*/sjasmplus*.exe")) + \
               sorted(ROOT.glob("tools/sjasmplus*/sjasmplus"))
        exe = str(hits[0]) if hits else None
    if not exe:
        die("sjasmplus non trovato. Mettilo nel PATH o in tools/, "
            "oppure imposta Z80CRT_SJASMPLUS.")
    return exe


def assemble(asm: Path, out_bin: Path = None) -> Path:
    step(f"Assemblo {asm.relative_to(ROOT) if asm.is_relative_to(ROOT) else asm}")
    exe = find_sjasmplus()
    out_bin = out_bin or BUILD / "rom.bin"
    out_bin.parent.mkdir(parents=True, exist_ok=True)
    run([exe, "--nologo", f"--raw={posix(out_bin)}", f"--lst={posix(out_bin.with_suffix('.lst'))}",
         posix(asm)], cwd=asm.parent)
    return out_bin


def bin_to_hex(rom_bin: Path) -> Path:
    data = rom_bin.read_bytes()
    if len(data) > ROM_SIZE:
        die(f"il programma e' {len(data)} byte, la ROM ne contiene {ROM_SIZE}")
    print(f"  ROM: {len(data)} byte usati su {ROM_SIZE}")
    data = data + bytes(ROM_SIZE - len(data))
    rom_hex = BUILD / "rom.hex"
    rom_hex.write_text("\n".join(f"{b:02X}" for b in data) + "\n")
    return rom_hex


def generate_files(rom_hex: Path):
    (BUILD / "rom_gen.v").write_text(
        (FPGA / "rom_template.v").read_text()
        .replace("@ROM_HEX@", posix(rom_hex))
        .replace("@FONT_HEX@", posix(SRC / FONT_HEX)))
    (BUILD / "build.tcl").write_text(
        (FPGA / "build_template.tcl").read_text()
        .replace("@SRC@", posix(SRC))
        .replace("@CONS@", posix(CONS))
        .replace("@BUILD@", posix(BUILD)))


def synthesize() -> Path:
    step("Sintesi e place & route con Gowin")
    gw_sh = GOWIN_DIR / "IDE" / "bin" / ("gw_sh.exe" if os.name == "nt" else "gw_sh")
    if not gw_sh.exists():
        die(f"gw_sh non trovato in {gw_sh}. Controlla GOWIN_DIR / Z80CRT_GOWIN.")
    old = find_bitstream()
    old_mtime = old.stat().st_mtime if old else 0
    run([gw_sh, "build.tcl"], cwd=BUILD)
    fs = find_bitstream()
    if not fs or fs.stat().st_mtime <= old_mtime:
        die("bitstream .fs non aggiornato: guarda i messaggi di Gowin qui sopra.")
    print(f"  Bitstream: {fs}")
    return fs


def find_bitstream():
    hits = sorted(BUILD.rglob("z80soc.fs"), key=lambda p: p.stat().st_mtime, reverse=True)
    return hits[0] if hits else None


# ------------------------------------------------------------------- caricamento
def program(fs: Path, flash: bool):
    step("Caricamento su Tang Nano 9K " + ("(flash)" if flash else "(SRAM)"))
    ofl = shutil.which("openFPGALoader")
    if ofl and not flash:
        cmd = [ofl, "-b", "tangnano9k"]
        if flash:
            cmd.append("-f")
        run(cmd + [fs])
        return
    cli = GOWIN_DIR / "Programmer" / "bin" / ("programmer_cli.exe" if os.name == "nt" else "programmer_cli")
    if not cli.exists():
        die("ne' openFPGALoader ne' programmer_cli di Gowin trovati.")
    # --run 2 = SRAM Program, --run 5 = embFlash Erase,Program
    # Cavo "USB Debugger A" (--cable-index 4), lo stesso che sceglie il
    # Programmer grafico. Con il cavo di default (FT2CH) la SRAM funziona ma la
    # scrittura della flash si blocca o fallisce a meta'.
    run([cli, "--cable-index", "4", "--device", "GW1NR-9C",
         "--run", "5" if flash else "2", "--fsFile", fs],
        cwd=cli.parent)


def terminal(port: str):
    step(f"Terminale su {port} a {BAUD} baud (Ctrl+X per uscire)")
    try:
        import serial.tools.miniterm  # noqa: F401
    except ImportError:
        die("serve pyserial:  python -m pip install pyserial")
    subprocess.run([sys.executable, "-m", "serial.tools.miniterm",
                    "--eol", "CRLF", "--exit-char", "24", port, str(BAUD)])


# ------------------------------------------------------------------------ main
def main():
    ap = argparse.ArgumentParser(description="Z80-Crt build + flash")
    ap.add_argument("--asm", type=Path, default=DEFAULT_ASM, help="sorgente Z80 della ROM")
    ap.add_argument("--flash", action="store_true", help="scrive in flash invece che in SRAM")
    ap.add_argument("--no-prog", action="store_true", help="non caricare sulla scheda")
    ap.add_argument("--prog-only", action="store_true", help="carica l'ultimo bitstream")
    ap.add_argument("--term", metavar="COMx", help="apre il terminale seriale alla fine")
    a = ap.parse_args()

    if a.prog_only:
        fs = find_bitstream() or die("nessun bitstream: fai prima una build")
    else:
        rom_bin = assemble(a.asm.resolve())
        rom_hex = bin_to_hex(rom_bin)
        generate_files(rom_hex)
        fs = synthesize()

    if not a.no_prog:
        program(fs, a.flash)
    if a.term:
        terminal(a.term)
    print("\nFatto.")


if __name__ == "__main__":
    main()
