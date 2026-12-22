#!/usr/bin/env python3
"""After scenes/test/bake_herd.gd: pupils for the ponies whose eyes are one painted piece (the bake
sees only the whites). Draws a black oval in every blank eye of game/assets/textures/herd.png."""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as nd

P = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "textures", "herd.png")
W, H, CELLS, SIDE_ON = 128, 112, 12, 9
im = np.array(Image.open(P)).copy()
for r in range(im.shape[0] // H):
    for c in range(CELLS):
        cell = im[r * H:(r + 1) * H, c * W:(c + 1) * W]
        if ((cell[..., 3] > 200) & (cell[..., :3].max(-1) < 60)).sum() > 8:
            continue
        lab, n = nd.label((cell[..., 2] > 128) & (cell[..., 3] > 128))
        for k in range(1, n + 1):
            ys, xs = np.where(lab == k)
            if len(ys) < 14:
                continue
            tall, wide = np.ptp(ys) + 1, np.ptp(xs) + 1
            cx = xs.mean() + (wide * .12 if c < SIDE_ON else 0)
            y, x = np.mgrid[0:H, 0:W]
            d = ((y - ys.mean()) / max(tall * .33, 1.5)) ** 2 + ((x - cx) / max(wide * .3, 1.2)) ** 2
            ink = np.clip((1.25 - d) / .5, 0, 1)[..., None] * (lab == k)[..., None]
            cell[..., :3] = (cell[..., :3] * (1 - ink)).astype(np.uint8)
Image.fromarray(im).save(P)
