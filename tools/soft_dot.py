#!/usr/bin/env python3
"""A soft round particle with no dark rim.

    python3 tools/soft_dot.py

Owner, Nov 26: "the circle ash particles have a black outline. FIX THAT".
Roblox's rbxasset://textures/ui/VR/circleWhite.png keeps black in its
see-through pixels, so a particle that is not glowing (LightEmission 0)
blends its edge toward black. This dot is white in every pixel; only the
alpha falls off (solid to 45% of the radius, then a smooth fade), so the
edge can only fade, never darken. Writes assets/particles/soft_dot.png
(128 px, RGBA); upload it and put its id in WeatherView's DOT.
"""
import pathlib
import struct
import zlib

OUT = pathlib.Path(__file__).resolve().parent.parent / 'assets' / 'particles' / 'soft_dot.png'
SIZE = 128
SOLID = .45


def alpha(r):
    if r <= SOLID:
        return 1.0
    if r >= 1:
        return 0.0
    t = (r - SOLID) / (1 - SOLID)
    return 1 - t * t * (3 - 2 * t)


def main():
    rows = []
    for y in range(SIZE):
        row = bytearray(b'\x00')
        for x in range(SIZE):
            # 4 x 4 samples a pixel for a clean edge.
            a = 0.0
            for sy in range(4):
                for sx in range(4):
                    dx = (x + (sx + .5) / 4) / SIZE * 2 - 1
                    dy = (y + (sy + .5) / 4) / SIZE * 2 - 1
                    a += alpha((dx * dx + dy * dy) ** .5)
            row += bytes((255, 255, 255, round(a / 16 * 255)))
        rows.append(bytes(row))

    def chunk(tag, data):
        return struct.pack('>I', len(data)) + tag + data + struct.pack('>I', zlib.crc32(tag + data) & 0xffffffff)
    png = b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', SIZE, SIZE, 8, 6, 0, 0, 0))
    png += chunk(b'IDAT', zlib.compress(b''.join(rows), 9)) + chunk(b'IEND', b'')
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(png)
    print('wrote', OUT)


if __name__ == '__main__':
    main()
