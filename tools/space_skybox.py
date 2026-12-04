#!/usr/bin/env python3
"""The sky station's space skybox (owner, Dec 3: "when up there the skybox should be space,
and when you fall it transitions to the normal sky one"; the reference: black space above,
the planet's pale blue air glowing below).

Writes six 1024 px PNG faces into assets/space_sky/: up is black space and stars; the four
sides run from space at the top to the blue glow at the horizon; down is the glow. Plain
Python (zlib), no dependencies; the same seed gives the same stars.

    python3 tools/space_skybox.py
"""
import math
import random
import struct
import zlib
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "assets" / "space_sky"
N = 1024
SPACE = (5, 7, 20)
DEEP = (12, 16, 44)
GLOW = (150, 182, 238)
HAZE = (196, 214, 246)


def png(path, rows):
    raw = b"".join(b"\x00" + bytes(r) for r in rows)
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xffffffff)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", N, N, 8, 2, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def lerp(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def smooth(e0, e1, x):
    t = min(1, max(0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def face(name, glow_at, seed):
    """glow_at(v) -> 0..1 share of the planet glow at row v (0 top, 1 bottom)."""
    rng = random.Random(seed)
    img = [[0.0] * (N * 3) for _ in range(N)]
    for y in range(N):
        v = y / (N - 1)
        g = glow_at(v)
        base = lerp(lerp(SPACE, DEEP, .5 * smooth(.2, .7, v)), GLOW, g)
        if g > .7:
            base = lerp(base, HAZE, (g - .7) / .3)
        row = img[y]
        for x in range(N):
            row[3 * x:3 * x + 3] = base
    # stars: many faint, a few bright with a soft cross
    for _ in range(2600):
        x, y = rng.randrange(N), rng.randrange(N)
        fade = 1 - glow_at(y / (N - 1)) * 1.6
        if fade <= 0:
            continue
        b = rng.random() ** 3
        tint = rng.choice([(255, 255, 255), (210, 225, 255), (255, 236, 210)])
        size = 2 if b > .55 else 1
        for dy in range(size):
            for dx in range(size):
                px, py = (x + dx) % N, (y + dy) % N
                k = (.35 + .65 * b) * fade
                row = img[py]
                for c in range(3):
                    row[3 * px + c] = row[3 * px + c] + (tint[c] - row[3 * px + c]) * k
        if b > .85:
            for d in (-2, -1, 1, 2):
                for px, py in ((x + d, y), (x, y + d)):
                    px, py = px % N, py % N
                    k = .35 * b * fade / abs(d)
                    row = img[py]
                    for c in range(3):
                        row[3 * px + c] = row[3 * px + c] + (tint[c] - row[3 * px + c]) * k
    png(OUT / f"{name}.png", [[max(0, min(255, int(round(c)))) for c in row] for row in img])


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    side = lambda v: smooth(.52, 1.0, v) ** 1.4
    for i, name in enumerate(("bk", "ft", "lf", "rt")):
        face(name, side, 30 + i)
    face("up", lambda v: 0.0, 40)
    face("dn", lambda v: 1.0, 41)
    print("\n".join(str(p) for p in sorted(OUT.glob("*.png"))))


if __name__ == "__main__":
    main()
