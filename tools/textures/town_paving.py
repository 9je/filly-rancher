"""Ponyville town paving (docs/MAP_AUDIT.md M1): a tileable toon flagstone texture that replaces
RnL's mint "cartoon concrete" in the square and the streets. Irregular stones on a jittered grid
(periodic Voronoi), warm cream to tan with the odd pink, soft grout, a lit upper-left lip.
Run: python3 tools/textures/town_paving.py -> game/assets/ground/town_paving.png"""
import numpy as np
from PIL import Image, ImageFilter
import sys

N = 1024
G = 14  # stones across one tile (one tile is about 10 m of street)
rng = np.random.default_rng(7)
pts = (np.arange(G)[:, None, None] + 0.15 + 0.7 * rng.random((G, G, 2)))  # (gx, gy, 2) in cell units
pts = np.stack(np.meshgrid(np.arange(G), np.arange(G), indexing="ij"), -1) + 0.12 + 0.76 * rng.random((G, G, 2))
# Warmer and a step darker than first cut: from above, cream stones read as white roads.
palette = np.array([
    (214, 186, 140), (204, 172, 128), (194, 162, 120), (220, 196, 152),
    (210, 168, 140), (190, 168, 132), (224, 202, 160), (200, 158, 120),
], float) / 255.0
cell_col = palette[rng.integers(0, len(palette), (G, G))] * (0.96 + 0.08 * rng.random((G, G, 1)))

ys, xs = np.mgrid[0:N, 0:N] / N * G
d1 = np.full((N, N), 9.0)
d2 = np.full((N, N), 9.0)
owner = np.zeros((N, N, 2), int)
near = np.zeros((N, N, 2))
for ox in (-1, 0, 1):
    for oy in (-1, 0, 1):
        cx = (np.floor(xs).astype(int) + ox)
        cy = (np.floor(ys).astype(int) + oy)
        p = pts[cx % G, cy % G] + np.stack([cx - cx % G, cy - cy % G], -1)
        dx = xs - p[..., 0]
        dy = ys - p[..., 1]
        d = np.hypot(dx, dy)
        closer = d < d1
        d2 = np.where(closer, d1, np.minimum(d2, d))
        d1 = np.where(closer, d, d1)
        owner[closer] = np.stack([cx % G, cy % G], -1)[closer]
        near[closer] = np.stack([dx, dy], -1)[closer]
edge = d2 - d1  # 0 on the grout line
col = cell_col[owner[..., 0], owner[..., 1]]
grout = np.array((150, 124, 92)) / 255.0
gw = 0.07
t = np.clip((edge - gw) / 0.05, 0, 1)[..., None]
# The toon lip: lit toward the upper left near each stone's rim, shaded toward the lower right.
rim = np.clip(1.0 - (edge - gw) / 0.16, 0, 1)[..., None]
lit = np.clip(-(near[..., 0] + near[..., 1]) / (np.hypot(near[..., 0], near[..., 1]) + 1e-5), -1, 1)[..., None]
col = col * (1.0 + 0.07 * rim * lit)
out = grout * (1 - t) + col * t
# A few pale specks and hairline cracks keep the big flats from reading as plastic.
speck = rng.random((N, N)) > 0.9997
img = np.clip(out, 0, 1)
im = Image.fromarray((img * 255).astype(np.uint8), "RGB")
m = Image.fromarray((speck * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1))
im = Image.composite(Image.new("RGB", (N, N), (246, 238, 214)), im, m)
im = im.filter(ImageFilter.GaussianBlur(0.6))
im.save(sys.argv[1] if len(sys.argv) > 1 else "game/assets/ground/town_paving.png")
