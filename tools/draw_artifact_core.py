#!/usr/bin/env python3
"""Paint the artifact's glowing core: a seamless maze strip that wraps round it.

    python3 tools/draw_artifact_core.py

Owner, Nov 27: "add this as an artifact in the game. these will be
collectibles ... TEXTURE it yourself ... make sure that the inside part is a
texture". The reference is a dark segmented shell around a white, glowing
pillar engraved with a pale periwinkle labyrinth.

Writes assets/artifact/core.png (1020 x 800). The strip wraps once round the
core's 12 faces (85 px a face, src/ArtifactView.lua shows each face its own
85 px window), so the left and right edges join: the maze is generated on a
grid that wraps in x and every channel is also drawn shifted by one width.

The maze is a random spanning tree over the grid (a real labyrinth), drawn as
round-capped channels through the cell centres, then broken in places so it
reads as the reference's loose runs and short bars rather than one wire. Each
channel is a soft periwinkle groove with a pale bevel, over a white field
that glows brightest down the middle of the pillar. Upload the PNG through
Studio and put the id in assets/artifact/ids.json and ArtifactView.CORE.
"""
import pathlib
import struct
import zlib

import numpy as np

OUT = pathlib.Path(__file__).resolve().parent.parent / 'assets' / 'artifact'
FACES = 12
FACE_PX = 85
W, H = FACES * FACE_PX, 800
COLS, ROWS = 18, 14  # maze cells (cols wrap)
SEED = 27


def png(path, rgb):
    raw = b''.join(b'\x00' + row.tobytes() for row in rgb)

    def chunk(tag, body):
        return struct.pack('>I', len(body)) + tag + body + struct.pack('>I', zlib.crc32(tag + body) & 0xffffffff)

    data = b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', rgb.shape[1], rgb.shape[0], 8, 2, 0, 0, 0))
    data += chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b'')
    path.write_bytes(data)


def maze(rng):
    """Spanning tree on a COLS x ROWS grid that wraps in x (depth-first)."""
    seen = np.zeros((ROWS, COLS), bool)
    edges = []
    stack = [(ROWS // 2, int(rng.integers(COLS)))]
    seen[stack[0]] = True
    while stack:
        r, c = stack[-1]
        options = []
        for dr, dc in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            nr, nc = r + dr, (c + dc) % COLS
            if 0 <= nr < ROWS and not seen[nr, nc]:
                options.append((nr, nc, dc))
        if not options:
            stack.pop()
            continue
        # Prefer running sideways: the reference's runs are mostly horizontal.
        weights = np.array([2.2 if dc else 1.0 for _, _, dc in options])
        nr, nc, dc = options[rng.choice(len(options), p=weights / weights.sum())]
        seen[nr, nc] = True
        edges.append(((r, c), (nr, nc), dc))
        stack.append((nr, nc))
    return edges


def centre(r, c):
    cw, ch = W / COLS, H / ROWS
    return (c + .5) * cw, (r + .5) * ch


def main():
    rng = np.random.default_rng(SEED)
    edges = maze(rng)
    # Break the labyrinth into runs and bars (keep most of it).
    keep = [e for e in edges if rng.random() > .22]
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    dist = np.full((H, W), 1e9, np.float32)
    pad = 40

    def segment(x0, y0, x1, y1):
        lo_x, hi_x = int(max(0, min(x0, x1) - pad)), int(min(W, max(x0, x1) + pad + 1))
        lo_y, hi_y = int(max(0, min(y0, y1) - pad)), int(min(H, max(y0, y1) + pad + 1))
        if lo_x >= hi_x or lo_y >= hi_y:
            return
        px, py = xs[lo_y:hi_y, lo_x:hi_x], ys[lo_y:hi_y, lo_x:hi_x]
        ex, ey = x1 - x0, y1 - y0
        length = ex * ex + ey * ey
        t = np.clip(((px - x0) * ex + (py - y0) * ey) / max(length, 1e-6), 0, 1)
        d = np.hypot(px - (x0 + ex * t), py - (y0 + ey * t))
        np.minimum(dist[lo_y:hi_y, lo_x:hi_x], d, out=dist[lo_y:hi_y, lo_x:hi_x])

    for (r0, c0), (r1, c1), dc in keep:
        x0, y0 = centre(r0, c0)
        x1, y1 = centre(r1, c1)
        if dc and abs(c1 - c0) > 1:  # the wrap: from the last column to the first
            x1 = x0 + dc * W / COLS
        for shift in (-W, 0, W):  # draw across the seam on both sides
            segment(x0 + shift, y0, x1 + shift, y1)

    # Painted, not printed (owner, Nov 27: "much more subtle and smooth and
    # painted"): every layer is soft. Blurs wrap sideways so the seam holds.
    def blur(a, r):
        """Three box passes (about a Gaussian), wrapping in x."""
        for _ in range(3):
            acc = np.zeros_like(a)
            for d in range(-r, r + 1):
                acc += np.roll(a, d, axis=1)
            a = acc / (2 * r + 1)
            padded = np.pad(a, ((r, r), (0, 0)), mode='edge')
            acc = np.zeros_like(a)
            for d in range(2 * r + 1):
                acc += padded[d:d + H]
            a = acc / (2 * r + 1)
        return a

    def wash(scale, seed):
        """Smooth low-frequency noise, 0..1, seamless in x."""
        n = np.random.default_rng(seed).random((H, W)).astype(np.float32)
        n = blur(n, scale)
        n -= n.min()
        return n / max(float(n.max()), 1e-6)

    v = ys / (H - 1)
    # The field: warm white, a faint lavender bloom in soft patches, a little
    # cooler toward the ends of the pillar.
    white = np.array([252, 251, 255], np.float32)
    lilac = np.array([232, 230, 252], np.float32)
    cloud = wash(40, SEED + 1) * .55 + (np.abs(v - .5) * 2) ** 2 * .45
    img = white + (lilac - white) * cloud[..., None]

    # The labyrinth as brush strokes: soft-edged, the paint thicker in some
    # runs than others, a wide pale bloom round each line.
    half = 5.5
    stroke = np.clip((half - dist) / 3.0 + .5, 0, 1)
    stroke = blur(stroke, 2)
    weight = .45 + .55 * wash(28, SEED + 2)  # paint load along the strokes
    bloom = blur(np.clip((half + 10 - dist) / 10, 0, 1), 10) * .5
    paint = np.array([170, 172, 236], np.float32)  # pale periwinkle
    haze = np.array([214, 214, 250], np.float32)
    img = img + (haze - img) * (bloom * (.5 + .5 * weight))[..., None]
    img = img + (paint - img) * (stroke * weight)[..., None]
    # A soft light down each stroke's middle, as if lit from inside.
    inner = blur(np.clip((2 - dist) / 2.5 + .5, 0, 1), 1) * .35 * weight
    img = img + (np.array([236, 236, 255], np.float32) - img) * inner[..., None]
    OUT.mkdir(parents=True, exist_ok=True)
    png(OUT / 'core.png', np.clip(img, 0, 255).astype(np.uint8))
    # Seam check: the first and last columns must belong together.
    print(f'core.png {W}x{H}, {len(keep)} of {len(edges)} channels, seam diff',
          float(np.abs(img[:, 0] - img[:, -1]).mean()))


if __name__ == '__main__':
    main()
