#!/usr/bin/env python3
"""Grass blade and flower cards for BiomeDecor.

    python3 tools/grass_cards.py

Owner, Nov 27: "maybe try billboard grass? where each blade is a gradient
like the attatched ref", then, at camera-facing tufts: "no those look ASS
... the ref has a bunch of them facing in different directions, and they
have liek gradient colors and flowers". So each card is ONE blade, fixed in
the world at its own angle, and the flowers are flat star flowers.

Writes (RGBA, transparent outside the shape):
  assets/grass/blade_{1..4}.png  128x512: one wide blade with a slanted
      blunt tip, a gradient from a dark cool foot to a pale warm tip. It is
      fairly neutral so BiomeDecor's per-blade Color3 (a Decal multiplies)
      decides the hue: yellow-green, green, teal, lime.
  assets/grass/cluster_{1..3}.png 256x512: two or three such blades side by
      side on one card, so a meadow needs fewer cards.
  assets/grass/flower_{1..4}.png 256x256: flat flowers in their own colours
      (blue with a yellow eye, yellow buttercup, white daisy, pink), not
      tinted in game.
Upload through Studio; the ids go in assets/grass/ids.json and BiomeDecor.
"""
import math
import pathlib
import struct
import zlib

import numpy as np

OUT = pathlib.Path(__file__).resolve().parent.parent / 'assets' / 'grass'
SS = 4

# Blade: height along it (0 foot, 1 tip) -> colour, before the tint.
BLADE = [(0, (70, 104, 96)), (.3, (128, 168, 128)), (.7, (214, 236, 190)), (1, (255, 255, 226))]


def ramp(t, stops):
    out = np.zeros(t.shape + (3,))
    for (a, ca), (b, cb) in zip(stops, stops[1:]):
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


def finish(rgb, alpha, w, h):
    """Box-downsample (premultiplied) and bleed colour into clear pixels."""
    pre = (rgb * alpha[..., None]).reshape(h, SS, w, SS, 3).mean((1, 3))
    a = alpha.reshape(h, SS, w, SS).mean((1, 3))
    col = np.where(a[..., None] > 0, pre / np.maximum(a, 1e-6)[..., None], 0)
    known = a > 0
    for _ in range(8):
        if known.all():
            break
        acc = np.zeros_like(col)
        cnt = np.zeros(a.shape)
        for ax in (0, 1):
            for s in (1, -1):
                k = np.roll(known, s, ax)
                acc += np.roll(col, s, ax) * k[..., None]
                cnt += k
        fill = ~known & (cnt > 0)
        col[fill] = acc[fill] / cnt[fill][:, None]
        known = known | fill
    return np.dstack([col, a * 255])


def blade(lean, taper, slant, curve):
    w, h = 128, 512
    ys, xs = np.mgrid[0:h * SS, 0:w * SS].astype(float)
    u = xs / (w * SS) - .5      # -.5..5 across
    v = 1 - ys / (h * SS)       # 0 foot .. 1 top
    centre = lean * v ** 1.6 + curve * np.sin(v * math.pi) * .5
    half = .46 * (1 - (1 - taper) * v)
    across = (u - centre) / half
    top = .985 - abs(slant) * .5 + slant * .5 * across
    inside = (np.abs(across) < 1) & (v < top)
    rgb = ramp(np.clip(v, 0, 1), BLADE)
    rgb *= (1 - .07 * across.clip(-1, 1))[..., None]            # a touch of shading across
    return finish(rgb, inside.astype(float), w, h)


def cluster(specs):
    """Two or three blades side by side on one card (fewer cards, same look).

    specs: (x, height, width, lean, slant) per blade, x and width as shares
    of the card, drawn back to front with the later ones a touch lighter.
    """
    w, h = 256, 512
    ys, xs = np.mgrid[0:h * SS, 0:w * SS].astype(float)
    u = xs / (w * SS)
    v = 1 - ys / (h * SS)
    rgb = np.zeros((h * SS, w * SS, 3))
    alpha = np.zeros((h * SS, w * SS))
    for i, (x0, bh, bw, lean, slant) in enumerate(specs):
        t = np.clip(v / bh, 0, 1)
        centre = x0 + lean * t ** 1.6
        half = bw * .5 * (1 - .35 * t)
        across = (u - centre) / half
        top = bh * (.985 - abs(slant) * .5 + slant * .5 * across)
        inside = (np.abs(across) < 1) & (v < top)
        col = ramp(t, BLADE) * (.9 + .1 * i / max(1, len(specs) - 1))
        col *= (1 - .07 * across.clip(-1, 1))[..., None]
        rgb[inside] = col[inside]
        alpha[inside] = 1
    return finish(rgb, alpha, w, h)


def flower(petals, colour, eye, petal_len, petal_w, eye_r, round_tip):
    n = 256
    ys, xs = np.mgrid[0:n * SS, 0:n * SS].astype(float)
    x = xs / (n * SS) * 2 - 1
    y = ys / (n * SS) * 2 - 1
    r = np.hypot(x, y)
    th = np.arctan2(y, x)
    k = (th * petals / (2 * math.pi)) % 1 - .5         # -.5..5 within a petal
    across = np.abs(k) * 2 * math.pi * r / petals        # distance off the petal's axis
    width = petal_w * (np.sin(np.clip(r / petal_len, 0, 1) * math.pi) ** (.5 if round_tip else .9) + .15)
    petal = (r < petal_len) & (across < width)
    t = np.clip(r / petal_len, 0, 1)[..., None]
    base = np.array(colour, float)
    rgb = base * (.78 + .22 * t)                           # petals lighter toward the tips
    centre = r < eye_r
    rgb[centre] = np.array(eye, float) * (1 - .25 * (r[centre] / eye_r))[:, None]
    alpha = (petal | centre).astype(float)
    return finish(rgb, alpha, n, n)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    blades = [
        blade(lean=0.0, taper=.75, slant=.18, curve=0.0),
        blade(lean=.12, taper=.6, slant=-.25, curve=.03),
        blade(lean=-.1, taper=.7, slant=.3, curve=-.03),
        blade(lean=.04, taper=.45, slant=.0, curve=.05),
    ]
    for i, img in enumerate(blades, 1):
        png(OUT / f'blade_{i}.png', img)
    clusters = [
        cluster([(.22, .78, .34, -.05, .2), (.55, .99, .36, .04, -.25), (.8, .66, .3, .08, .15)]),
        cluster([(.3, .97, .4, -.08, -.2), (.7, .8, .4, .07, .25)]),
        cluster([(.2, .6, .3, -.06, .3), (.48, .9, .34, -.02, .1), (.78, .98, .32, .06, -.2)]),
    ]
    for i, img in enumerate(clusters, 1):
        png(OUT / f'cluster_{i}.png', img)
    flowers = [
        flower(8, (92, 120, 255), (255, 214, 72), .95, .2, .2, True),     # blue, yellow eye
        flower(5, (255, 216, 46), (240, 150, 30), .8, .3, .2, True),     # buttercup
        flower(12, (255, 255, 250), (255, 200, 50), .95, .12, .24, True),  # daisy
        flower(6, (255, 140, 186), (255, 228, 120), .92, .26, .18, True),  # pink
    ]
    for i, img in enumerate(flowers, 1):
        png(OUT / f'flower_{i}.png', img)
    print('wrote', ', '.join(p.name for p in sorted(OUT.glob('*.png'))))


if __name__ == '__main__':
    main()
