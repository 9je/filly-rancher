#!/usr/bin/env python3
"""Frame-by-frame review aids for a recorded cutscene (owner, 2026-12-15: "it needs way more
thorough review").

    review_clip.py <frames dir> <run .out log> [--step 3] [--cols 6]

Reads the CIN_SHOT / CIN_END lines the cinema probe prints (frame numbers), then for each shot
writes into <frames dir>/review/:
  shot<i>.jpg      every <step>-th frame of the shot, in order, so motion faults show
  flicker<i>.png   where pixels flicker: a pixel that jumps on one frame and is back on the
                   next (z-fighting, popping LODs, shadow acne) rather than moving on
and prints per shot the worst flicker frames and how many pixels flickered.
"""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image


def load(d: Path, i: int, scale: int = 2) -> np.ndarray:
    im = Image.open(d / f"f{i:08d}.png").convert("RGB")
    if scale > 1:
        im = im.resize((im.width // scale, im.height // scale))
    return np.asarray(im, dtype=np.int16)


def main() -> None:
    d = Path(sys.argv[1])
    log = Path(sys.argv[2]).read_text()
    step = 3
    cols = 6
    for a in sys.argv[3:]:
        if a.startswith("--step="):
            step = int(a[7:])
        if a.startswith("--cols="):
            cols = int(a[7:])
    starts = [(int(m[0]), int(m[1])) for m in re.findall(r"CIN_SHOT (\d+) (\d+)", log)]
    end = int(re.search(r"CIN_END (\d+)", log).group(1))
    out = d / "review"
    out.mkdir(exist_ok=True)
    bounds = [(s, f, starts[k + 1][1] if k + 1 < len(starts) else end) for k, (s, f) in enumerate(starts)]
    for shot, a, b in bounds:
        idx = list(range(a + 1, b, step))
        tw, th = 320, 180
        rows = (len(idx) + cols - 1) // cols
        sheet = Image.new("RGB", (tw * cols, th * rows))
        for k, i in enumerate(idx):
            p = d / f"f{i:08d}.png"
            if p.exists():
                im = Image.open(p).convert("RGB").resize((tw, th))
                sheet.paste(im, ((k % cols) * tw, (k // cols) * th))
        sheet.save(out / f"shot{shot}.jpg", quality=85)
        # Flicker: |f1-f0| big and |f2-f0| small, i.e. the pixel went somewhere and came back.
        acc = None
        worst = []
        for i in range(a + 2, b - 1):
            try:
                f0, f1, f2 = load(d, i - 1), load(d, i), load(d, i + 1)
            except FileNotFoundError:
                continue
            jump = np.abs(f1 - f0).max(axis=2)
            back = np.abs(f2 - f0).max(axis=2)
            m = (jump > 40) & (back < 12)
            acc = m.astype(np.int32) if acc is None else acc + m
            worst.append((int(m.sum()), i))
        if acc is not None:
            heat = np.clip(acc * 60, 0, 255).astype(np.uint8)
            base = load(d, (a + b) // 2).astype(np.uint8)
            vis = (base * 0.45).astype(np.uint8)
            vis[..., 0] = np.maximum(vis[..., 0], heat)
            Image.fromarray(vis).save(out / f"flicker{shot}.png")
        worst.sort(reverse=True)
        total = sum(w for w, _ in worst)
        print(f"shot {shot}: frames {a}-{b} ({(b - a) / 30:.1f}s) flicker px total {total} worst {worst[:3]}")


if __name__ == "__main__":
    main()
