#!/usr/bin/env python3
"""Genera fpga/src/font8x16.hex (256 caratteri CP437, 8x16) dal font console
Terminus (Uni2-Terminus16.psf.gz, licenza SIL OFL 1.1).
I caratteri mancanti diventano vuoti; i blocchi DCh-DFh e B2h vengono disegnati qui."""
import gzip, struct, sys

CP437 = [0x0000,0x263A,0x263B,0x2665,0x2666,0x2663,0x2660,0x2022,0x25D8,0x25CB,0x25D9,0x2642,0x2640,0x266A,0x266B,0x263C,
         0x25BA,0x25C4,0x2195,0x203C,0x00B6,0x00A7,0x25AC,0x21A8,0x2191,0x2193,0x2192,0x2190,0x221F,0x2194,0x25B2,0x25BC] \
      + list(range(0x20, 0x7F)) + [0x2302] + [ord(c) for c in bytes(range(0x80, 0x100)).decode('cp437')]

def load_psf1(path):
    d = gzip.open(path).read()
    assert d[:2] == b'\x36\x04', "serve un font PSF1"
    mode, h = d[2], d[3]
    n = 512 if mode & 1 else 256
    glyphs = [d[4 + i*h: 4 + (i+1)*h] for i in range(n)]
    tab, pos, g, uni = d[4 + n*h:], 0, 0, {}
    while g < n and pos + 1 < len(tab):
        v = struct.unpack_from('<H', tab, pos)[0]; pos += 2
        if v == 0xFFFF: g += 1; continue
        if v == 0xFFFE: continue
        uni.setdefault(v, g)
    return glyphs, uni

def main(src, dst):
    glyphs, uni = load_psf1(src)
    out = []
    for code, cp in enumerate(CP437):
        gi = uni.get(cp) if code else None
        out.append(bytearray(glyphs[gi]) if gi is not None else bytearray(16))
    out[0xDB] = bytearray([0xFF]*16)          # blocco pieno
    out[0xDC] = bytearray([0]*8 + [0xFF]*8)   # meta' inferiore
    out[0xDD] = bytearray([0xF0]*16)          # meta' sinistra
    out[0xDE] = bytearray([0x0F]*16)          # meta' destra
    out[0xDF] = bytearray([0xFF]*8 + [0]*8)   # meta' superiore
    out[0xB2] = bytearray(b ^ 0xFF for b in out[0xB0])   # ombra scura
    with open(dst, 'w') as f:
        for g in out:
            for b in g:
                f.write(f"{b:02X}\n")

if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else '/usr/share/consolefonts/Uni2-Terminus16.psf.gz',
         sys.argv[2] if len(sys.argv) > 2 else 'font8x16.hex')
