#!/usr/bin/env python3
"""Billboard grass tufts: a few chunky blades, each a gradient base to tip.

    python3 tools/grass_tufts.py

Owner, Nov 27 (after tall plastic blades): "no that looks ugly. maybe try
billboard grass? where each blade is a gradient like the attatched ref".
Writes assets/grass/tuft_{1..4}.png (256 px, RGBA, transparent outside the
blades). Each image is a small tuft of 5-8 wide blades, dark green at the
foot, light yellow-green at the tip, with slanted blunt tips. Blades sit on
the image's bottom edge, so a billboard's foot is the ground. The colours
are bright on purpose: BiomeDecor tints each tuft with a near-white
Color3 (a Decal multiplies), shifting it a little toward teal, green or
yellow. Upload them through Studio and put the ids in assets/grass/ids.json
and BiomeDecor.TUFTS.
"""
import pathlib
import random
import struct
import zlib

import numpy as np

OUT = pathlib.Path(__file__).resolve().parent.parent / 'assets' / 'grass'
SIZE = 256
SS = 4  # supersampling

# Height along the blade (0 foot, 1 tip) -> colour.
STOPS = [(0, (40, 96, 58)), (.35, (84, 156, 78)), (.75, (168, 214, 108)), (1, (232, 244, 160))]


def ramp(t):
    out = np.zeros(t.shape + (3,))
    for (a, ca), (b, cb) in zip(STOPS, STOPS[1:]):
        m = (t >= a) & (t <= b)
        f = ((t - a) / (b - a))[m][:, None]
        out[m] = np.array(ca) * (1 - f) + np.array(cb) * f
    return out


def png(path, rgba):
    h, w, _ = rgba.shape
    data = np.clip(np.round(rgba), 0, 255).astype(np.uint8)
    raw = b''.join(b'\x00' + data[y].tobytes() for y in range(h))

    def chunk(tag, body):
        return struct.pack('>I', len(body)) + tag + body + struct.pack('>I', zlib.crc32(tag + body) & 0xffffffff)
    path.write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0))
                     + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))


def tuft(seed):
    rng = random.Random(seed)
    n = SIZE * SS
    ys, xs = np.mgrid[0:n, 0:n].astype(float)
    u = xs / n            # 0..1 left to right
    v = 1 - ys / n        # 0 bottom .. 1 top
    rgb = np.zeros((n, n, 3))
    alpha = np.zeros((n, n))
    count = rng.randint(5, 8)
    blades = []
    for i in range(count):
        x0 = .2 + .6 * (i + rng.uniform(-.3, .3)) / max(1, count - 1)
        blades.append(dict(
            x0=x0,
            h=rng.uniform(.55, .97),
            w=rng.uniform(.13, .2),
            lean=float(np.clip(rng.uniform(-.12, .12) + (x0 - .5) * .2, .1 - x0, .9 - x0)),
            taper=rng.uniform(.45, .8),
            slant=rng.uniform(-.09, .09),
            shade=rng.uniform(.88, 1.06),
            depth=rng.random(),
        ))
    # Back blades first (darker), front blades over them.
    for b in sorted(blades, key=lambda b: b['depth']):
        t = np.clip(v / b['h'], 0, 1.2)
        centre = b['x0'] + b['lean'] * t ** 1.5
        half = b['w'] * .5 * (1 - (1 - b['taper']) * t)
        top = b['h'] + b['slant'] * (u - centre) / max(half.mean(), 1e-3)
        inside = (np.abs(u - centre) < half) & (v < top) & (v >= 0)
        # A little shading across the blade so it reads as a strip, not a cut-out.
        across = (u - centre) / np.maximum(half, 1e-4)
        col = ramp(np.clip(v / b['h'], 0, 1)) * (b['shade'] * (.8 + .2 * b['depth']))
        col *= (1 - .08 * np.clip(across, -1, 1))[..., None]
        rgb[inside] = col[inside]
        alpha[inside] = 1
    # Downsample (box filter), premultiplied so edges stay clean.
    pre = rgb * alpha[..., None]
    pre = pre.reshape(SIZE, SS, SIZE, SS, 3).mean((1, 3))
    a = alpha.reshape(SIZE, SS, SIZE, SS).mean((1, 3))
    col = np.where(a[..., None] > 0, pre / np.maximum(a, 1e-6)[..., None], 0)
    # Bleed colour into transparent pixels so filtering never shows a dark fringe.
    for _ in range(6):
        empty = a <= 0
        if not empty.any():
            break
        shifted = [np.roll(col, s, ax) for ax in (0, 1) for s in (1, -1)]
        sa = [np.roll(a, s, ax) for ax in (0, 1) for s in (1, -1)]
        acc = sum(c * (x > 0)[..., None] for c, x in zip(shifted, sa))
        cnt = sum((x > 0).astype(float) for x in sa)
        fill = empty & (cnt > 0)
        col[fill] = acc[fill] / cnt[fill][:, None]
        a = np.where(fill, 1e-6, a)
    a = np.where(a < 1e-5, 0, a)
    return np.dstack([col, a * 255])


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for i in range(1, 5):
        path = OUT / f'tuft_{i}.png'
        png(path, tuft(1000 + i * 37))
        print('wrote', path)


if __name__ == '__main__':
    main()
