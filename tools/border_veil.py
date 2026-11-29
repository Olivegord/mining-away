#!/usr/bin/env python3
"""The soft veil drawn on the borders of locked ground (src/BorderField.lua).

    python3 tools/border_veil.py            writes assets/border/border_veil.png
    python3 tools/border_veil.py --preview  also writes a mock of the reveal

Owner, Nov 28: "make the border walls look better and less choppy and nasty;
the entire wall should not show when you are near say just an edge of it,
and it should be a more elegant solution that is less jarring". This
replaces the red/near-black hazard stripes (tools/hazard_stripes.py).

The Beam's Color multiplies the image, so it is near white: a light frosted
fill (a touch greyer) and white lines and foot. The tint is the locked
biome's colour lifted well toward white, and the Beam half glows
(LightEmission), so the lines read as light over any ground, a hint of the
colour of the ground that lies past them. Seen
in Studio (Nov 27): a Beam's texture ROWS run along the beam and its
COLUMNS across its width, the last column at the top of the wall. So:
  * columns (W) go up the wall: a thin lit foot where the veil meets the
    ground, a faint glassy fill, and fine diagonal lines, all fading out
    smoothly toward the top;
  * rows (H) are one repeat along the border, seamless.
With TextureLength = WALL * H / W the lines lie at 45 degrees.
How much of the veil shows along the wall is the Beam's Transparency (a
soft bubble round the player), not this image.
"""
import math
import pathlib
import struct
import sys
import zlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / 'assets' / 'border' / 'border_veil.png'

# Keep these in step with BorderField.lua (B.WALL, B.SINK).
WALL, SINK = 20, 1  # studs tall; studs of it below the ground's top
W, H = 1024, 160  # up the wall; one repeat along it (TextureLength = 20*160/1024 = 3.125)
GROUND = SINK / WALL  # where the ground cuts the veil, 0 at its foot, 1 at its top
LINE = .17  # share of each repeat that is line
SOFT = 2.5  # px of soft edge on each side of a line
FOOT, FOOT_GLOW = .95, .4  # the lit seam on the ground and its glow
FILL, LINES = .2, .9  # the frosted fill and the lines, at the foot
FILL_GREY = .88  # the fill's shade (lines and foot are white)
TINT, EMISSION = .55, .5  # as BorderField.lua: share lifted to white; LightEmission


def smooth(e0, e1, x):
    t = min(1.0, max(0.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def alpha(x, y):
    v = x / (W - 1)  # 0 at the foot, 1 at the top
    above = max(0.0, (v - GROUND) / (1 - GROUND))
    fade = (1 - smooth(0, 1, above)) ** 1.35
    dv = (v - GROUND) * WALL  # studs from the ground line
    foot = FOOT * math.exp(-(dv / .22) ** 2) + FOOT_GLOW * math.exp(-(max(dv, 0) / 1.1) ** 2)
    # distance (px) from the middle of the nearest line, along the diagonal
    t = (x + y) % H
    d = abs(t - LINE * H / 2)
    d = min(d, H - d)
    line = 1 - smooth(LINE * H / 2 - SOFT, LINE * H / 2 + SOFT, d)
    # white layers (foot, lines) over the grey fill, composited "over"
    fill = FILL * fade
    lit = 1 - (1 - min(foot, 1.0)) * (1 - LINES * line * fade)
    a = 1 - (1 - fill) * (1 - lit)
    grey = (lit + fill * (1 - lit) * FILL_GREY) / a if a > 0 else 1.0
    return grey, a


def png(w, h, rows):
    raw = b''.join(b'\x00' + bytes(r) for r in rows)

    def chunk(kind, data):
        return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data) & 0xffffffff)
    return (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0))
            + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))


def texture():
    """rows[y][x] = (grey, alpha) in 0..1 (y along the border, x up the wall)."""
    return [[alpha(x, y) for x in range(W)] for y in range(H)]


def preview(tex, path):
    """A flat front view of one border with the player at three distances,
    the bubble worked out as BorderField.lua does. Mock only: no lighting,
    no perspective, a plain sky and ground behind."""
    import numpy as np
    R, SEG, PX = 30.0, 110.0, 6  # reveal radius, border length (studs), px per stud
    tint = np.array([118, 190, 246]) / 255  # Quartz, made pale as in BorderField
    tint = tint + (1 - tint) * TINT
    sky, far, near = np.array([.62, .8, .96]), np.array([.42, .66, .9]), np.array([.55, .78, .4])
    L = WALL * H / W
    panels = []
    for d, c in ((22, 70), (11, 85), (2, 100)):
        hgt = int((WALL + 6) * PX)
        img = np.zeros((hgt, int(SEG * PX), 3))
        for j in range(hgt):
            ystud = (hgt - 1 - j) / PX - 1  # studs above the veil's foot (ground at SINK)
            img[j] = sky if ystud > SINK + 6 else far
        for i in range(int(SEG * PX)):
            u = i / PX
            r = math.hypot(d, u - c) / R
            reveal = (1 - r * r) ** 2 if r < 1 else 0.0
            if reveal <= 0:
                continue
            row = int(((u / L) % 1) * H) % H
            for j in range(hgt):
                ystud = (hgt - 1 - j) / PX - 1
                if ystud < 0 or ystud >= WALL:
                    continue
                if ystud < SINK:
                    continue  # under the ground
                col = int(ystud / WALL * (W - 1))
                g, a = tex[row][col]
                a *= reveal
                img[j, i] = img[j, i] * (1 - a * (1 - EMISSION)) + tint * g * a
        ground = int((WALL + 6 - SINK - 1) * PX)
        img[ground:] = near
        panels.append(img)
        panels.append(np.ones((8, int(SEG * PX), 3)))
    out = np.concatenate(panels[:-1])
    rows = [[int(round(255 * min(1, max(0, v)))) for px in line for v in px] for line in out]
    h, w = out.shape[:2]
    raw = b''.join(b'\x00' + bytes(r) for r in rows)

    def chunk(kind, data):
        return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data) & 0xffffffff)
    path.write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0))
                     + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))
    print(path)


if __name__ == '__main__':
    tex = texture()
    rows = [[c for g, a in line for c in (round(255 * g),) * 3 + (round(255 * a),)] for line in tex]
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(png(W, H, rows))
    print(OUT)
    if '--preview' in sys.argv:
        i = sys.argv.index('--preview')
        target = pathlib.Path(sys.argv[i + 1]) if len(sys.argv) > i + 1 else OUT.with_name('border_veil_preview.png')
        preview(tex, target)
