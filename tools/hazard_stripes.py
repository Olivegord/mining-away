#!/usr/bin/env python3
"""Diagonal hazard stripes for the locked-ground border beams.

    python3 tools/hazard_stripes.py

Owner, Nov 27: "the walls should probably be beams with animated diagonal
stripes ... it should also extend REALLY far up". A Beam's texture repeats
along its length and spans its width once; seen in Studio, the image's ROWS
run along the beam and its COLUMNS across the width. So the image is 1024 px
wide (up the wall) by 128 px tall (one repeat along the border), stripes at
45 degrees with a period of 128 (seamless along it): 8 stripes up the wall.
With TextureLength = width/8 the stripes stay at 45 degrees on the wall.
(Then: "walls should not extend that high, just make them fade at the top":
a low wall, its top 55% fading.)
The colours are baked in (Beam.Color white, LightEmission 0): red stripes
over near-black gaps, the gaps half see-through; the top FADE share (last columns) fades out.
Writes assets/border/hazard_stripes.png (RGBA).
"""
import pathlib
import struct
import zlib

OUT = pathlib.Path(__file__).resolve().parent.parent / 'assets' / 'border' / 'hazard_stripes.png'
W, H, PERIOD, ON, GAP = 1024, 128, 128, .5, .45
FADE = .55  # the top share of the wall that fades out
STRIPE, DARK = (236, 36, 52), (34, 14, 20)  # red over near-black: reads as danger


def alpha(x, y):
    t = ((x + y) % PERIOD) / PERIOD
    on = t < ON
    a = .95 if on else GAP
    v = 1 - x / (W - 1)  # 0 at the top of the wall (the last column)
    top = min(1.0, v / FADE)
    return (STRIPE if on else DARK), a * (top * top * (3 - 2 * top))


def png(w, h, rows):
    raw = b''.join(b'\x00' + bytes(r) for r in rows)
    def chunk(kind, data):
        return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data) & 0xffffffff)
    return (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0))
            + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))


rows = []
for y in range(H):
    row = []
    for x in range(W):
        c, a = alpha(x, y)
        row += [*c, round(255 * a)]
    rows.append(row)
OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_bytes(png(W, H, rows))
print(OUT)
