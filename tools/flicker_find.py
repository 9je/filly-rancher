#!/usr/bin/env python3
"""WHAT BLINKED IN A RUN OF PICTURES (scenes/test/motion_book.gd). usage: flicker_find.py <file.l8> <w> <h> <walk|hold> [most]
The file is one byte a cell (4x4 pixels, mean brightness), frame after frame. One line a finding: kind frame cx cy score cells.
hold: bursts of 5 frames in which the lens moved half a pixel all told. A cell that goes one way and back again is BLINK.
walk: at walking pace. A patch brighter or darker than anything within 5 cells of it in the frame before AND the frame after is a
      BLINK; one that stays, where what was there before is not near either, is a POP.
A thing thinner than two cells is left out: every edge and ink line does that as it crosses the pixels, smoothed or not."""
import sys
import numpy as np
from scipy import ndimage as nd

path, w, h, how = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
most = int(sys.argv[5]) if len(sys.argv) > 5 else 16
f = np.memmap(path, np.uint8, "r").reshape(-1, h, w)
found = []
R = 11


def patches(score, limit, least, kind, frame, thick=0):
    m = score > limit
    # (The picture's own rim: what comes in there was in no frame before.)
    m[:R] = m[-R:] = m[:, :R] = m[:, -R:] = False
    if thick:
        m = nd.binary_opening(m, np.ones((thick, thick)))
    if not m.any():
        return
    lab, n = nd.label(nd.binary_dilation(m, iterations=2))
    sizes = nd.sum(m, lab, range(1, n + 1))
    for k in np.argsort(-sizes)[:3]:
        if sizes[k] < least:
            break
        part = np.where((lab == k + 1) & m, score, 0)
        y, x = np.unravel_index(int(part.argmax()), part.shape)
        found.append((float(part.sum()), kind, frame, int(x), int(y), int(part.max()), int(sizes[k])))


if how == "hold":
    for b in range(0, len(f) - 4, 5):
        g = f[b:b + 5].astype(np.int16)
        s = np.zeros((h, w), np.int16)
        for i in (1, 2, 3):
            p, q = g[i] - g[i - 1], g[i] - g[i + 1]
            s = np.maximum(s, np.where((p > 0) == (q > 0), np.minimum(abs(p), abs(q)), 0))
        patches(s, 7, 3, "BLINK", b + 2, 2)
else:
    lo = hi = None
    ring = {}

    def span(i):
        if i not in ring:
            g = f[i].astype(np.int16)
            ring[i] = (g, nd.minimum_filter(g, R), nd.maximum_filter(g, R))
            ring.pop(i - 4, None)
        return ring[i]

    def out(g, o):
        return np.maximum(np.maximum(o[1] - g, g - o[2]), 0)

    for i in range(1, len(f) - 1):
        a, b, c = span(i - 1), span(i), span(i + 1)
        patches(np.minimum(out(b[0], a), out(b[0], c)), 7, 4, "BLINK", i, 2)
        patches(np.minimum(np.minimum(out(b[0], a), out(c[0], a)), out(a[0], b)), 10, 9, "POP", i, 3)

# The same patch frame after frame is one finding: the worst of it is told, with how often it came.
found.sort(reverse=True)
kept = []
for q in found:
    for k in kept:
        if k[0][1] == q[1] and abs(k[0][3] - q[3]) + abs(k[0][4] - q[4]) < 12 and abs(k[0][2] - q[2]) < 40:
            k[1] += 1
            break
    else:
        kept.append([q, 1])
print("SUM blinks=%d pops=%d weight=%d" % (sum(q[1] == "BLINK" for q in found), sum(q[1] == "POP" for q in found), sum(q[0] for q in found)))
for q, n in kept[:most]:
    print("%s %d %d %d %d %d %d" % (q[1], q[2], q[3], q[4], q[5], q[6], n))
