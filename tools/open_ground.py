#!/usr/bin/env python3
"""A map of the valley's open ground, from everything DRAWN in it (many walls and props are not solid,
so asking the physics laid pony games out inside them; owner, 2026-12-24).

  scratchpad/gpu_run.sh ... -s res://scenes/test/ground_dump.gd -- --out=/abs/dir   (not headless: a MultiMesh has no copies there)
  python3 tools/open_ground.py /abs/dir game/data/open_ground.bytes

One byte per half metre: how far to the nearest thing standing 0.35 to 2.0 m off the ground, a rock from 0.13 (or water,
or a steep slope), in tenths of a metre, 255 at most. Row by row from RnlLayout.BOUNDS' corner.
"""
import sys, numpy as np
from scipy.ndimage import distance_transform_edt as edt
D, OUT = sys.argv[1:3]
X0, Z0, W, H, C = -128.0, -132.0, 266, 252, 0.5
nx, nz = int(W / C), int(H / C)
g = np.fromfile(D + "/ground.bin", "<f4").reshape(nz, nx, 2)
gy, wet = g[..., 0], g[..., 1] > 0.5
names = [l.rstrip("\n").split("\t") for l in open(D + "/names.tsv")]
SKIP = ("sky", "cloud", "flower", "grass", "Grass", "petal", "leaf", "leaves", "Veil", "water", "Terrain", "terrain", "Clouds")
LOW = ("rock", "boulder", "stone_", "stump", "log")
block = np.zeros((nz, nx), bool); who = {}
buf = np.memmap(D + "/faces.bin", "u1"); o = 0
def mark(P, name, low=0.35):
    i = ((P[:, 0] - X0) / C).astype(int); j = ((P[:, 2] - Z0) / C).astype(int)
    k = (i >= 0) & (i < nx) & (j >= 0) & (j < nz); i, j, y = i[k], j[k], P[k, 1]
    # (A low rock is in the way of a tub: owner 2026-12-26, "Rocks in the way of crushing strawberry game".)
    h = y - gy[j, i]; k = (h > low) & (h < 2.0)
    n = np.unique(j[k] * nx + i[k]); block.flat[n] = True; who[name] = who.get(name, 0) + len(n)
jobs = []
while o < len(buf):
    idn, nf, na = (int(v) for v in np.frombuffer(buf[o:o + 12], "<u4"))
    # (Nor what walks off again, or is drawn for you to follow: the hen stood in her own way.)
    moves = "critter_" in names[idn][1] or names[idn][0].startswith("/GuideTrail")
    if not moves and not any(s in names[idn][0].rsplit("/", 1)[-1] or s in names[idn][1] for s in SKIP): jobs.append((nf * na, idn, nf, na, o + 12))
    o += 12 + nf * 12 + na * 48


def work(part):
    for _, idn, nf, na, o in part:
        F = np.frombuffer(buf[o:o + nf * 12], "<f4").reshape(-1, 3, 3).astype("f8"); o += nf * 12
        T = np.frombuffer(buf[o:o + na * 48], "<f4").reshape(-1, 4, 3).astype("f8")
        key = "/".join(names[idn][0].split("/")[1:3])
        low = 0.13 if any(r in names[idn][0].rsplit("/", 1)[-1].lower() for r in LOW) else 0.35
        for t in T:
            V = F @ t[:3] + t[3]
            lo, hi = V.min(1), V.max(1); size = np.linalg.norm(hi - lo, axis=1); m = (lo + hi) / 2
            i = ((m[:, 0] - X0) / C).astype(int).clip(0, nx - 1); j = ((m[:, 2] - Z0) / C).astype(int).clip(0, nz - 1)
            y = gy[j, i]  # a small one wholly over your head or under the grass is nothing to anybody
            k = (hi[:, 0] > X0) & (lo[:, 0] < X0 + W) & (hi[:, 2] > Z0) & (lo[:, 2] < Z0 + H) & (lo[:, 1] < y + 2.2 + size * 0.5) & (hi[:, 1] > y + 0.3 - size * 0.5)
            V, size = V[k], size[k]
            if not len(V): continue
            n = np.ceil(size / 0.35).clip(1, 200).astype(int); n = np.where(n > 3, 2 ** np.ceil(np.log2(n)).astype(int), n)
            for m in np.unique(n):
                v = V[n == m]
                a, b = np.meshgrid(np.arange(m + 1), np.arange(m + 1)); q = a + b <= m; a, b = a[q] / m, b[q] / m
                step = max(1, 400000 // len(a))
                for s in range(0, len(v), step):
                    w = v[s:s + step]
                    mark((w[:, None, 0] * (1 - a - b)[None, :, None] + w[:, None, 1] * a[None, :, None] + w[:, None, 2] * b[None, :, None]).reshape(-1, 3), key, low)
    return block, who


from multiprocessing import Pool
jobs.sort(reverse=True); N = 8
with Pool(N) as pool:
    for b, w in pool.imap_unordered(work, [jobs[i::N] for i in range(N)]):
        block |= b
        for k, n in w.items(): who[k] = who.get(k, 0) + n
dz, dx = np.gradient(gy, C); steep = np.hypot(dx, dz) > 0.36
edge = np.zeros_like(block); edge[[0, -1]] = True; edge[:, [0, -1]] = True
bad = block | wet | steep | edge
# INSIDE A CLOSED HOUSE IS NO GROUND (Vinyl Scratch stood in one, 2026-12-24): a pocket under 300 m2 with no way out.
from scipy.ndimage import label
walk, _ = label(edt(~bad) * C > 0.45)
big = np.bincount(walk.ravel()) * C * C  # (the far banks are whole too: you get there over bridges)
shut = (walk > 0) & (big[walk] < 300); bad |= shut
print("shut in: %d m2; walkable %s m2" % (shut.sum() * C * C, sorted(big[1:][big[1:] >= 300].astype(int))[::-1]))
room = np.clip(edt(~bad) * C * 10, 0, 255).astype("u1"); room.tofile(OUT)
for k, n in sorted(who.items(), key=lambda x: -x[1])[:25]: print(n, k)
print("drawn %.0f%% wet %.0f%% steep %.0f%%; middles with 6 m clear: %d m2, 8 m: %d, 9 m: %d" % (block.mean() * 100, wet.mean() * 100, steep.mean() * 100, *((room > r).sum() * C * C for r in (60, 80, 90))))
from PIL import Image
im = np.dstack([np.where(block, 220, room), np.where(wet, 90, room), np.where(wet, 255, np.where(steep, 200, room))]).astype("u1")
Image.fromarray(im).resize((nx * 2, nz * 2), 0).save(D + "/map.png")
