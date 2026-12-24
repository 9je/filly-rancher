#!/usr/bin/env python3
"""Rarity's gossamer wings (docs/SHOW_MOMENTS.md 5), one side: a butterfly's fore and hind wing in panes of thin color with
dark veins, dew at the rim. Hinge at the left edge, a third of the way down. shaders/gossamer.gdshader draws and burns it.
  python3 tools/rainboom_wings.py    -> game/assets/textures/gossamer.png"""
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter
N = 1024
S = 2
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../game/assets/textures/gossamer.png")


def curve(pts, k=14, close=True):
    out = []
    n = len(pts)
    for i in range(n if close else n - 1):
        g = (lambda j: pts[j % n]) if close else (lambda j: pts[max(0, min(n - 1, j))])
        a, b, c, d = (np.array(g(i + j), float) for j in (-1, 0, 1, 2))
        for s in range(k):
            t = s / k
            out.append(tuple(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    return out


def P(x, y):
    return (x * N * S, y * N * S)


FORE = [(.0, .36), (.10, .20), (.32, .07), (.62, .025), (.90, .05), (.965, .13), (.93, .27), (.86, .40), (.72, .505), (.48, .53), (.20, .47), (.05, .42)]
HIND = [(.02, .42), (.18, .475), (.42, .54), (.62, .60), (.70, .70), (.64, .81), (.545, .87), (.52, .975), (.455, .90), (.34, .86), (.20, .74), (.09, .58)]
HINGE = (.0, .385)
# From each wing's hinge outward: thin glass, a color to each pane.
PANES_F = ["#8fd8f6", "#a9e4f0", "#c9b2f2", "#f6a9d2", "#ffc79a", "#fff0a0", "#b9efbd"]
PANES_H = ["#f7a6cf", "#ffc3a0", "#fff1a6", "#a8ecc6", "#92d9f8", "#c4b0f4"]


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


img = np.zeros((N * S, N * S, 3), float)
alpha = np.zeros((N * S, N * S), float)
yy, xx = np.mgrid[0:N * S, 0:N * S] / (N * S)
for shape, panes, spread in ((HIND, PANES_H, (20, 84)), (FORE, PANES_F, (-52, 14))):
    pts = [P(*p) for p in curve(shape)]
    m = Image.new("L", (N * S, N * S), 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    m = np.asarray(m) / 255.
    a = np.degrees(np.arctan2(yy - HINGE[1], xx - HINGE[0] + .03))
    k = np.clip((a - spread[0]) / (spread[1] - spread[0]), 0, .9999) * len(panes)
    i = k.astype(int)
    col = np.array([rgb(c) for c in panes], float)[i]
    r = np.hypot(xx - HINGE[0], yy - HINGE[1])
    # Paler toward the hinge, deeper at the rim.
    w = np.clip(1 - r / .95, 0, 1)[..., None] ** 1.3 * .55
    col = col * (1 - w) + 255 * w
    d = Image.new("L", (N * S, N * S), 0)
    dr = ImageDraw.Draw(d)
    for j in range(len(panes) + 1):
        t = math.radians(spread[0] + (spread[1] - spread[0]) * j / len(panes))
        bend = .10 * math.sin(j * 1.7)
        line = curve([P(HINGE[0], HINGE[1])] + [P(HINGE[0] + math.cos(t + bend * s * s) * s, HINGE[1] + math.sin(t + bend * s * s) * s) for s in (.3, .6, .85, 1.1)], 10, False)
        dr.line(line, fill=255, width=9 * S, joint="curve")
    # Cross veins: scallops, two rows.
    for q in (.40, .66):
        arc = [P(HINGE[0] + math.cos(t) * (q + .035 * math.cos(9 * t)), HINGE[1] + math.sin(t) * (q + .035 * math.cos(9 * t))) for t in np.radians(np.linspace(spread[0], spread[1], 60))]
        dr.line(arc, fill=255, width=6 * S, joint="curve")
    dr.line(pts + pts[:2], fill=255, width=20 * S, joint="curve")
    v = np.asarray(d.filter(ImageFilter.GaussianBlur(1.2 * S))) / 255. * m
    ink = np.array(rgb("#5a3f9a"), float)
    col = col * (1 - v[..., None]) + ink * v[..., None]
    al = m * (.50 + .30 * np.clip(r / .9, 0, 1)) * (1 - v) + v * .96 * m
    img = img * (1 - m[..., None]) + col * m[..., None]
    alpha = alpha * (1 - m) + al
    dew = Image.new("L", (N * S, N * S), 0)
    dw = ImageDraw.Draw(dew)
    for t in np.linspace(.06, .94, 17):
        x, y = pts[int(t * len(pts))]
        cx, cy = np.array(pts).mean(0)
        x, y = x + (cx - x) * .075, y + (cy - y) * .075
        s = (7 + 5 * abs(math.sin(t * 40))) * S
        dw.ellipse((x - s, y - s, x + s, y + s), fill=255)
    dew = np.asarray(dew) / 255. * m
    img = img * (1 - dew[..., None]) + 255 * dew[..., None]
    alpha = np.maximum(alpha, dew)
# Color runs out past the edge, so that no dark fringe comes of the mipmaps.
im = Image.fromarray(np.dstack([img, alpha * 255]).clip(0, 255).astype(np.uint8), "RGBA").resize((N, N), Image.LANCZOS)
a = np.asarray(im).astype(float)
bleed = a[..., :3] * (a[..., 3:] / 255.)
wgt = a[..., 3] / 255.
for s in (4, 12, 40):
    b = gaussian_filter(bleed, (s, s, 0))
    w = gaussian_filter(wgt, s)
    f = b / np.maximum(w, 1e-4)[..., None]
    hole = (a[..., 3] < 2) & (w > 1e-3) & (a[..., :3].sum(-1) < 6)
    a[hole, :3] = f[hole]
Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA").save(OUT)
print("WINGS_OK")
