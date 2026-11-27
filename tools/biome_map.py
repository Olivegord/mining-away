#!/usr/bin/env python3
"""The ground's biomes: distinct regions you can see from where you stand.

    python3 tools/biome_map.py

Owner, Nov 26: "the map should not be an image wash mesh gradient???? there
should be BIOMES so you know what you are mining. so there should still be
distinct cells" and "biomes should NOT line up with the plots".

The 2048-stud field is cut into Voronoi regions around jittered seeds (about
228 studs apart, a biome two or three plots across; "biomes should overall
be larger": they were 146 at first; a border runs through plots at any
angle, never along the 88-stud chunk grid). Each region is one flat colour:

  * kind (hue) = what it holds, in wobbly rings round the hub, better ore
    farther out: Sand (yellow) / Moss (green) plain ground at the hub, then
    Amber (orange), Ruby (red), Quartz (blue), Violet (purple). An ore
    biome's gems lean to its ore.
  * tier (depth of colour) = toughness, by distance: soft (pale, by the
    hub), firm, hard (deep, the far field). Tough ground takes longer and
    pays more.

Neighbours of one kind may look alike ("same cells can have similar
colors"); a faint shade tells them apart. (DISTINCT=True: none alike.)

Writes two things from one generation, so they always agree:
  * the seed table between the `biomes BEGIN` / `biomes END` lines of
    src/DigCube.lua (the server and every client colour the rock and judge
    the ground from it: D.biomeAt), and
  * assets/biomes/ground.png, 1024 px over the field, laid on the ground
    plates and the rock's top (Server.lua, GroundMesh texture). Upload it and
    put its id in D.GROUND_IMAGE and assets/biomes/ids.json.
"""
import math
import pathlib
import random
import struct
import zlib

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parent.parent
DIGCUBE = ROOT / 'src' / 'DigCube.lua'
OUT = ROOT / 'assets' / 'biomes'

HALF = 1024      # the field runs -1024..1024 in x and z (DigCube.GROUND_HALF)
N = 8            # seeds per side: 256-stud cells (owner, Nov 26: "biomes should overall be larger", "biggerish cells"; 14 was 146)
JITTER = .42     # seed jitter, a share of a cell (D.biomeAt searches 5 x 5)
SEED = 2611262
RES = 1024       # texture pixels per side (2 studs a pixel)
SS = 4           # supersamples per axis: smooth, crisp borders
SOFT, FIRM = 380, 760  # studs from the hub where firm and hard ground begin
RINGS = (270, 500, 730, 960)  # studs out where Amber, Ruby, Quartz, Violet begin
RING_KINDS = (None, 1, 0, 4, 5)  # KINDS index per ring (0: plain ground)
PLAIN = (2, 3)  # Sand, Moss
DISTINCT = False
HUB_SOFT = 260   # always soft this close to the hub

# (name, colour per tier: soft, firm, hard; DigCube.BIOMES has the same order.)
# Even the soft tier is a clear colour: paler tints read white under the
# day light and haze (seen in a muted Play, Nov 26).
KINDS = [
    ('Ruby', [(238, 150, 164), (222, 104, 124), (188, 64, 90)]),
    ('Amber', [(246, 176, 112), (232, 138, 64), (204, 104, 40)]),
    ('Sand', [(232, 222, 100), (218, 188, 58), (186, 150, 36)]),
    ('Moss', [(160, 214, 140), (110, 184, 104), (70, 146, 80)]),
    ('Quartz', [(140, 196, 240), (88, 156, 222), (52, 112, 190)]),
    ('Violet', [(190, 160, 240), (148, 112, 222), (110, 74, 190)]),
]


def generate():
    rng = random.Random(SEED)
    cs = 2 * HALF / N
    seeds = []
    for j in range(N):
        for i in range(N):
            x = -HALF + (i + .5 + rng.uniform(-JITTER, JITTER)) * cs
            z = -HALF + (j + .5 + rng.uniform(-JITTER, JITTER)) * cs
            seeds.append([x, z])
    xy = np.array(seeds)

    # Neighbours, from a raster of the regions.
    grid = nearest(np.linspace(-HALF, HALF, 600), np.linspace(-HALF, HALF, 600), xy)
    adj = [set() for _ in seeds]
    for a, b in ((grid[:, :-1], grid[:, 1:]), (grid[:-1, :], grid[1:, :])):
        diff = a != b
        for p, q in zip(a[diff].tolist(), b[diff].tolist()):
            adj[p].add(q)
            adj[q].add(p)

    # Rings, not a rainbow (owner, Nov 26: "it should be somewhat circular,
    # so the better ores are GENERALLY further out"): plain ground at the
    # hub, then Amber, Ruby, Quartz and Violet outward, each ring's edge
    # wobbling round the hub and scattered a little per region.
    phase = rng.uniform(0, 2 * math.pi)
    want = []
    for x, z in seeds:
        d = math.hypot(x, z)
        r = d + 70 * math.sin(3 * math.atan2(z, x) + phase) + rng.uniform(-60, 60)
        ring = sum(1 for edge in RINGS if r >= edge)
        kind = RING_KINDS[ring] if ring else rng.choice(PLAIN)
        tier = 0 if d < SOFT else 1 if d < FIRM else 2
        rng.random(), rng.choice((-1, 1))  # (draws kept so the seeds stay put)
        want.append((kind, tier, 1 + rng.uniform(-.025, .025)))

    def colour(kind, tier, shade):
        return tuple(max(0, min(255, round(c * shade))) for c in KINDS[kind][1][tier])

    # Neighbours may look alike (owner, Nov 26: "same cells can have similar
    # colors, but right now there is too much variation"): each region keeps
    # its ring's kind and its distance's tier; only a faint shade (above)
    # tells two of the same apart. DISTINCT=True brings back the old rule
    # that no two neighbours share a look.
    if not DISTINCT:
        return seeds, [(kd, tr, colour(kd, tr, sh)) for kd, tr, sh in want]
    # Nearest the hub first; each takes the first look no placed neighbour shares.
    order = sorted(range(len(seeds)), key=lambda k: math.hypot(*seeds[k]))
    placed = {}
    fallbacks = []
    for k in order:
        kind, tier, shade = want[k]
        near = [placed[n] for n in adj[k] if n in placed]

        def gap(kd, t):
            # How far this look is from its nearest placed neighbour (-1: the same).
            c = colour(kd, t, shade)
            least = 1e9
            for (k2, t2, c2) in near:
                if (k2, t2) == (kd, t):
                    return -1
                least = min(least, sum((u - v) ** 2 for u, v in zip(c, c2)) ** .5)
            return least

        def clash(kd, t):
            return gap(kd, t) < 40

        soft_only = math.hypot(*seeds[k]) <= HUB_SOFT
        tiers = [tier] if soft_only else sorted(range(3), key=lambda t: (abs(t - tier), t))
        # Own ring first, then plain ground, then the ring inside, then outside.
        ring = RING_KINDS.index(kind) if kind in RING_KINDS else 0
        kinds = [kind] + [p for p in PLAIN if p != kind]
        kinds += [RING_KINDS[i] for i in (ring - 1, ring + 1) if 1 <= i < len(RING_KINDS)]
        kinds += [k2 for k2 in range(6) if k2 not in kinds]
        choice = None
        for kd in kinds:
            for t in tiers:
                if not clash(kd, t):
                    choice = (kd, t)
                    break
            if choice:
                break
        if not choice:
            fallbacks.append(k)
            choice = max(((kd, t) for kd in kinds for t in range(3) if not soft_only or t == 0), key=lambda c: gap(*c))
        placed[k] = (choice[0], choice[1], colour(choice[0], choice[1], shade))
    if fallbacks:
        print(f'{len(fallbacks)} biomes took the most distinct look they could, not a clear one')
    return seeds, [placed[k] for k in range(len(seeds))]


def nearest(xs, zs, xy):
    """Index of the nearest seed for every (z row, x column) point."""
    X, Z = np.meshgrid(xs, zs)
    best = np.full(X.shape, np.inf)
    idx = np.zeros(X.shape, dtype=np.int32)
    for k, (sx, sz) in enumerate(xy):
        d = (X - sx) ** 2 + (Z - sz) ** 2
        closer = d < best
        best[closer] = d[closer]
        idx[closer] = k
    return idx


def render(seeds, looks):
    """The texture: pixel (u, v) from the field's +x,+z corner toward -x,-z
    (how Roblox lays a Texture on a Top face)."""
    xy = np.array(seeds)
    cols = np.array([c for (_, _, c) in looks], dtype=np.float64)
    step = 2 * HALF / RES
    sub = (np.arange(RES * SS) + .5) / SS
    world = HALF - sub * step
    img = np.zeros((RES, RES, 3))
    band = 64
    for v0 in range(0, RES, band):
        zs = world[v0 * SS:(v0 + band) * SS]
        idx = nearest(world, zs, xy)
        c = cols[idx]
        img[v0:v0 + band] = c.reshape(band, SS, RES, SS, 3).mean(axis=(1, 3))
    return np.clip(np.rint(img), 0, 255).astype(np.uint8)


def write_png(path, img):
    h, w, _ = img.shape
    raw = b''.join(b'\x00' + img[y].tobytes() for y in range(h))

    def chunk(tag, data):
        return struct.pack('>I', len(data)) + tag + data + struct.pack('>I', zlib.crc32(tag + data) & 0xffffffff)
    png = b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0))
    png += chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b'')
    path.write_bytes(png)


def lua_block(seeds, looks):
    lines = ['-- biomes BEGIN (tools/biome_map.py writes this block: do not edit by hand)',
             f'D.BIOME_N={N}',
             '-- {x, z, kind, tier, r, g, b} per seed, row by row from -x,-z',
             'D.BIOME_SEEDS={']
    row = []
    for (x, z), (kind, tier, c) in zip(seeds, looks):
        row.append('{%.1f,%.1f,%d,%d,%d,%d,%d}' % (x, z, kind + 1, tier + 1, *c))
        if len(row) == N:
            lines.append(' ' + ','.join(row) + ',')
            row = []
    lines += ['}', '-- biomes END']
    return '\n'.join(lines)


def main():
    seeds, looks = generate()
    OUT.mkdir(parents=True, exist_ok=True)
    write_png(OUT / 'ground.png', render(seeds, looks))
    text = DIGCUBE.read_text()
    a = text.index('-- biomes BEGIN')
    b = text.index('-- biomes END') + len('-- biomes END')
    DIGCUBE.write_text(text[:a] + lua_block(seeds, looks) + text[b:])
    counts = {}
    for kind, tier, _ in looks:
        key = KINDS[kind][0] + ' ' + ('soft', 'firm', 'hard')[tier]
        counts[key] = counts.get(key, 0) + 1
    print(f'{len(seeds)} biomes; ground.png written; DigCube.lua block updated')
    print(', '.join(f'{k} {v}' for k, v in sorted(counts.items())))


if __name__ == '__main__':
    main()
