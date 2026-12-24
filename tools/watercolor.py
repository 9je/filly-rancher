"""A game picture made into one of the Mayor's little watercolors.
  python3 tools/watercolor.py in.jpg out.png [x0 y0 x1 y1] [--sun]     (the crop, 0..1; --sun: a rosy wash and a smiling sun)
Used for game/assets/textures/improve/<job>_now.png and _soon.png (docs/IMPROVEMENTS.md)."""
import math
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 512, 384


def noise(rng, cell, amp):
    a = rng.random((H // cell + 3, W // cell + 3)).astype(np.float32)
    im = Image.fromarray((a * 255).astype(np.uint8)).resize((W + 2 * cell, H + 2 * cell), Image.BICUBIC).crop((cell, cell, cell + W, cell + H))
    return (np.asarray(im, np.float32) / 255 - 0.5) * 2 * amp


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    sun = "--sun" in sys.argv
    rng = np.random.default_rng(sum(map(ord, args[1].rsplit('/', 1)[-1])))
    im = Image.open(args[0]).convert("RGB")
    if len(args) >= 6:
        x0, y0, x1, y1 = (float(v) for v in args[2:6])
        im = im.crop((int(x0 * im.width), int(y0 * im.height), int(x1 * im.width), int(y1 * im.height)))
    # To its shape, from the middle.
    k = max(W / im.width, H / im.height)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    l, t = (im.width - W) // 2, (im.height - H) // 2
    im = im.crop((l, t, l + W, t + H))
    # Pools of paint: few shapes, wobbling edges.
    for _ in range(2):
        im = im.filter(ImageFilter.ModeFilter(9)).filter(ImageFilter.MedianFilter(5))
    a = np.asarray(im, np.float32) / 255
    dx, dy = noise(rng, 14, 3.2), noise(rng, 14, 3.2)
    yy, xx = np.mgrid[0:H, 0:W]
    a = a[np.clip(yy + dy, 0, H - 1).astype(int), np.clip(xx + dx, 0, W - 1).astype(int)]
    soft = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5)), np.float32) / 255
    # Dark where a pool dried at its edge.
    lum = a.mean(2)
    edge = np.asarray(Image.fromarray((lum * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3)), np.float32) / 255 - lum
    a = a * 0.72 + soft * 0.28
    a = a - np.clip(edge, -0.02, 0.16)[..., None] * 0.9
    # Thin paint on white paper.
    wash = 0.60 + noise(rng, 40, 0.16) + noise(rng, 9, 0.05) + noise(rng, 2, 0.05)
    paper = np.array([1.0, 0.985, 0.95], np.float32)
    grey = a.mean(2, keepdims=True)
    a = np.clip(grey + (a - grey) * 1.35, 0, 1)
    if sun:
        a = a * 0.86 + np.array([1.0, 0.86, 0.62], np.float32) * 0.14
    a = paper * (1 - wash[..., None]) + a * wash[..., None]
    # It does not go to the edge.
    b = 20 + noise(rng, 22, 9) + noise(rng, 5, 3)
    d = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)) - b
    m = np.clip(d / 3.0, 0, 1)[..., None]
    rim = np.exp(-((d - 4) / 3.0) ** 2)[..., None] * 0.10
    a = np.clip(paper * (1 - m) + (a - rim) * m, 0, 1)
    out = Image.fromarray((a * 255).astype(np.uint8))
    if sun:
        s = Image.new("RGBA", (W * 2, H * 2), (0, 0, 0, 0))
        g = ImageDraw.Draw(s)
        cx, cy, r = 850, 170, 66
        for i in range(12):
            q = math.tau * i / 12
            g.polygon([(cx + math.cos(q + e) * r * f, cy + math.sin(q + e) * r * f) for e, f in ((-0.16, 1.12), (0, 1.62), (0.16, 1.12))], fill=(250, 190, 50, 235))
        g.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(255, 212, 70, 240))
        for e in (-1, 1):
            g.arc((cx + e * 24 - 11, cy - 24, cx + e * 24 + 11, cy + 2), 180, 360, fill=(120, 70, 30, 255), width=6)
        g.arc((cx - 34, cy - 24, cx + 34, cy + 36), 20, 160, fill=(120, 70, 30, 255), width=7)
        s = s.resize((W, H), Image.LANCZOS)
        out.paste(s, (0, 0), s)
    out.save(args[1])


main()
