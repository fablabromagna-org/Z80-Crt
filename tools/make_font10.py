#!/usr/bin/env python3
"""Genera il font 10x20 per Z80-Crt (256 caratteri CP437) dal font console
Terminus 20x10 in formato PSF2 (licenza SIL OFL 1.1).
Uscita: 8192 righe esadecimali da 10 bit, indirizzo = codice*32 + riga
(righe 20..31 vuote). Bit 9 = pixel piu' a sinistra.

  python tools/make_font10.py Uni2-Terminus20x10.psf.gz fpga/src/font10x20.hex
  python tools/make_font10.py Uni2-TerminusBold20x10.psf.gz ...   (grassetto)
"""
import gzip, struct, sys

CP437 = [0x0000,0x263A,0x263B,0x2665,0x2666,0x2663,0x2660,0x2022,0x25D8,0x25CB,0x25D9,0x2642,0x2640,0x266A,0x266B,0x263C,
         0x25BA,0x25C4,0x2195,0x203C,0x00B6,0x00A7,0x25AC,0x21A8,0x2191,0x2193,0x2192,0x2190,0x221F,0x2194,0x25B2,0x25BC] \
      + list(range(0x20, 0x7F)) + [0x2302] + [ord(c) for c in bytes(range(0x80, 0x100)).decode('cp437')]
W, H = 10, 20

def load_psf2(path):
    d = gzip.open(path).read()
    magic, ver, hsize, flags, n, csize, h, w = struct.unpack_from('<8I', d, 0)
    assert magic == 0x864AB572 and (w, h) == (W, H), "serve un PSF2 10x20"
    bpr = (w + 7) // 8
    glyphs = []
    for i in range(n):
        g = d[hsize + i*csize: hsize + (i+1)*csize]
        rows = []
        for r in range(h):
            v = int.from_bytes(g[r*bpr:(r+1)*bpr], 'big') >> (bpr*8 - w)
            rows.append(v)
        glyphs.append(rows)
    uni = {}
    if flags & 1:
        tab = d[hsize + n*csize:]
        for gi, entry in enumerate(tab.split(b'\xff')[:n]):
            for ch in entry.split(b'\xfe')[0].decode('utf-8', 'replace'):
                uni.setdefault(ord(ch), gi)
    return glyphs, uni

def build(src):
    glyphs, uni = load_psf2(src)
    full = (1 << W) - 1
    out = []
    for code, cp in enumerate(CP437):
        gi = uni.get(cp) if code else None
        out.append(list(glyphs[gi]) if gi is not None else [0]*H)
    out[0xDB] = [full]*H                              # blocco pieno
    out[0xDC] = [0]*10 + [full]*10                    # meta' inferiore
    out[0xDD] = [0b1111100000]*H                      # meta' sinistra
    out[0xDE] = [0b0000011111]*H                      # meta' destra
    out[0xDF] = [full]*10 + [0]*10                    # meta' superiore
    if not any(out[0xB2]):                            # ombra scura, se manca
        out[0xB2] = [r ^ full for r in out[0xB0]]
    return out

def main(src, dst):
    out = build(src)
    with open(dst, 'w') as f:
        for g in out:
            for r in range(32):
                f.write(f"{(g[r] if r < H else 0):03X}\n")

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
