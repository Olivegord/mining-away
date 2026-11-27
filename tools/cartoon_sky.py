#!/usr/bin/env python3
"""A simple cartoon day skybox: a saturated blue gradient and flat puffy clouds.

    python3 tools/cartoon_sky.py

Owner, Nov 26: "get a cartoon simple sky ... more satureated". Writes the six
faces to assets/sky/cartoon_{up,dn,ft,bk,lf,rt}.png (1024 px). Upload them
through Studio and put the ids in WeatherView's V.SKIES.cartoon.

The colour depends only on the direction's height above the horizon, so the
faces meet without seams in any orientation. Clouds sit only on the four
side faces, upright and clear of every edge, so no cloud is ever cut by a
seam or turned sideways if Roblox orients a face differently.
"""
import math
import pathlib
import struct
import zlib

import numpy as np

OUT = pathlib.Path(__file__).resolve().parent.parent / 'assets' / 'sky'
SIZE = 1024

# Height above the horizon (radians) -> colour. Saturated and simple.
STOPS = [
    (-math.pi / 2, (110, 182, 240)),
    (-.1, (146, 210, 255)),
    (.02, (156, 218, 255)),
    (.3, (92, 182, 255)),
    (.75, (52, 148, 250)),
    (math.pi / 2, (34, 120, 236)),
]
CLOUD = np.array((255, 255, 255), float)
CLOUD_SHADE = np.array((206, 228, 252), float)   # the flat lower band of each puff


def sky_colour(elev):
    out = np.zeros(elev.shape + (3,))
    for (a, ca), (b, cb) in zip(STOPS, STOPS[1:]):
        t = np.clip((elev - a) / (b - a), 0, 1)
        t = t * t * (3 - 2 * t)
        m = (elev >= a) & (elev <= b)
        out[m] = (np.array(ca) + (np.array(cb) - np.array(ca)) * t[..., None])[m]
    return out


def png(path, rgb):
    h, w, _ = rgb.shape
    data = np.clip(np.round(rgb), 0, 255).astype(np.uint8)
    raw = b''.join(b'\x00' + data[y].tobytes() for y in range(h))

    def chunk(tag, body):
        return struct.pack('>I', len(body)) + tag + body + struct.pack('>I', zlib.crc32(tag + body) & 0xffffffff)
    path.write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0))
                     + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))


def smooth(d, px):
    # Signed distance (negative inside) -> coverage, anti-aliased over ~1.5 px.
    return np.clip(.5 - d / (1.5 * px), 0, 1)


def clouds(u, v, seed, px):
    """Flat cartoon puffs: a few circles on a rounded base, white over a pale band."""
    rng = np.random.default_rng(seed)
    cover = np.zeros(u.shape)
    shade = np.zeros(u.shape)
    count = rng.integers(2, 4)
    slots = np.linspace(-.55, .55, count) + rng.uniform(-.08, .08, count)
    for cx in slots:
        base = rng.uniform(.06, .3)            # bottom of the cloud, just over the horizon
        width = rng.uniform(.26, .4)
        d = np.full(u.shape, 9.0)
        # Rounded flat base (a stadium).
        hw, r0 = width / 2, .05
        qx = np.maximum(np.abs(u - cx) - hw, 0)
        d = np.minimum(d, np.hypot(qx, v - (base + r0)) - r0)
        # Puffs on top, biggest in the middle.
        n = rng.integers(3, 5)
        for i in range(n):
            t = (i + .5) / n
            px_ = cx - hw + width * t
            r = (.06 + .07 * math.sin(math.pi * t)) * rng.uniform(.85, 1.15)
            d = np.minimum(d, np.hypot(u - px_, v - (base + r * .9)) - r)
        c = smooth(d, px)
        band = smooth(v - (base + .045), px)       # 1 below the band line
        cover = np.maximum(cover, c)
        shade = np.maximum(shade, c * band)
    return cover, shade


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    g = (np.arange(SIZE) + .5) / SIZE * 2 - 1
    u, vdown = np.meshgrid(g, g)
    v = -vdown                                   # image top is up
    px = 2 / SIZE
    side_elev = np.arctan2(v, np.sqrt(1 + u * u))
    for i, name in enumerate(('ft', 'bk', 'lf', 'rt')):
        rgb = sky_colour(side_elev)
        cover, shade = clouds(u, v, 11 + i * 7, px)
        cloud = CLOUD * (1 - shade[..., None]) + CLOUD_SHADE * shade[..., None]
        rgb = rgb * (1 - cover[..., None]) + cloud * cover[..., None]
        png(OUT / f'cartoon_{name}.png', rgb)
    flat = np.arctan2(1, np.sqrt(u * u + v * v))
    png(OUT / 'cartoon_up.png', sky_colour(flat))
    png(OUT / 'cartoon_dn.png', sky_colour(-flat))
    print('wrote', OUT)


if __name__ == '__main__':
    main()
