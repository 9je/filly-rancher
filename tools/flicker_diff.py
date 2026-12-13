#!/usr/bin/env python3
"""Flicker detection (OVERHAUL.md 4d). Reads the frozen-frame bursts that
scenes/test/visual_qa.gd writes (<area>/flicker_<n>.png) and reports, per area, the
pixels that change between consecutive frames although nothing in the world moved.

    python3 tools/flicker_diff.py playtest/2026-12-13/visual_qa

For each area it writes flicker_map.png (changed pixels in magenta over a dimmed frame)
and prints FLICKER <area> <changed px> <percent> <bbox>. An area is flagged when more
than FLAG_PX pixels changed by more than THRESH (0-255) in any frame pair.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

THRESH = 24
FLAG_PX = 150
# The orbit burst (camera turned 0.02 degrees a frame): edges move under a pixel, so only big
# changes that survive an erosion (a patch, not an edge line) count.
ORBIT_THRESH = 70


def erode(m):
    out = m.copy()
    out[1:, :] &= m[:-1, :]
    out[:-1, :] &= m[1:, :]
    out[:, 1:] &= m[:, :-1]
    out[:, :-1] &= m[:, 1:]
    return out


def main() -> int:
    root = Path(sys.argv[1])
    flagged = 0
    for area in sorted(p for p in root.iterdir() if p.is_dir()):
        frames = sorted(area.glob("flicker_*.png"), key=lambda p: int(p.stem.split("_")[1]))
        if len(frames) < 2:
            frames = []
        imgs = [np.asarray(Image.open(f).convert("RGB")).astype(np.int16) for f in frames]
        if not imgs:
            imgs = [np.zeros((2, 2, 3), dtype=np.int16)] * 2
        mask = np.zeros(imgs[0].shape[:2], dtype=bool)
        for a, b in zip(imgs, imgs[1:]):
            mask |= np.abs(a - b).max(axis=2) > THRESH
        n = int(mask.sum())
        pct = 100.0 * n / mask.size
        bbox = ""
        if n:
            ys, xs = np.nonzero(mask)
            bbox = f"x{xs.min()}-{xs.max()} y{ys.min()}-{ys.max()}"
        out = (imgs[0] * 0.35).astype(np.uint8)
        out[mask] = (255, 0, 255)
        Image.fromarray(out).save(area / "flicker_map.png")
        flag = n > FLAG_PX
        flagged += flag
        print(f"FLICKER {area.name:16s} {n:7d} px {pct:6.3f}% {bbox} {'FLAGGED' if flag else ''}")
        orbit = sorted(area.glob("orbit_*.png"), key=lambda p: int(p.stem.split("_")[1]))
        if len(orbit) >= 2:
            oi = [np.asarray(Image.open(f).convert("RGB")).astype(np.int16) for f in orbit]
            om = np.zeros(oi[0].shape[:2], dtype=bool)
            for a, b in zip(oi, oi[1:]):
                om |= erode(np.abs(a - b).max(axis=2) > ORBIT_THRESH)
            on = int(om.sum())
            ob = ""
            if on:
                ys, xs = np.nonzero(om)
                ob = f"x{xs.min()}-{xs.max()} y{ys.min()}-{ys.max()}"
            o = (oi[0] * 0.35).astype(np.uint8)
            o[om] = (0, 255, 255)
            Image.fromarray(o).save(area / "orbit_map.png")
            oflag = on > FLAG_PX
            flagged += oflag
            print(f"ORBIT   {area.name:16s} {on:7d} px {ob} {'FLAGGED' if oflag else ''}")
    print(f"FLICKER_DONE flagged={flagged}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
