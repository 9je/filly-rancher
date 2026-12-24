#!/usr/bin/env python3
"""The four leaves of "Octavia's Overture" for the stand (game/world/score_sheet.gd), drawn from the notes
tools/synth/overture.py plays: overture_1..4.png."""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "synth"))
import overture as ov  # noqa: E402

OUT = os.path.join(HERE, "..", "game", "assets", "models", "games")
W, H, K = 500, 704, 2
INK, PAPER = (38, 34, 48), (253, 245, 222)
FONT = "/usr/share/fonts/opentype/urw-base35/P052-Italic.otf"
STEP = dict(C=0, D=1, E=2, F=3, G=4, A=5, B=6)


def step(n):
    """Staff steps over the bass clef's bottom line (G2)."""
    return STEP[n[0]] + 7 * int(n[-1]) - (4 + 14)


def page(i):
    im = Image.new("RGB", (W * K, H * K), PAPER)
    d = ImageDraw.Draw(im)
    top = 120 if i == 0 else 60
    if i == 0:
        f = ImageFont.truetype(FONT, 54 * K)
        d.text((W * K / 2, 52 * K), "Octavia's Overture", INK, f, anchor="mm")
    gap = 13 * K
    rows = 4 if i == 0 else 5
    every = (H - top - 40) * K / rows
    for r in range(rows):
        y0 = top * K + r * every + 22 * K      # the top line
        bottom = y0 + 4 * gap
        for li in range(5):
            d.line((28 * K, y0 + li * gap, (W - 28) * K, y0 + li * gap), INK, 2 * K)
        for x in (28, W - 28):
            d.line((x * K, y0, x * K, bottom), INK, 3 * K)
        # A bass clef, near enough.
        cx = 40 * K
        d.arc((cx, y0, cx + 24 * K, y0 + 30 * K), 180, 60, INK, 4 * K)
        d.line((cx + 21 * K, y0 + 22 * K, cx + 4 * K, y0 + 46 * K), INK, 4 * K)
        d.ellipse((cx, y0 + 10 * K, cx + 9 * K, y0 + 19 * K), INK)
        for q in (6, 18):
            d.ellipse((cx + 29 * K, y0 + q * K, cx + 34 * K, y0 + (q + 5) * K), INK)
        notes = ov.OST[ov.BARS[(i * 3 + r) % len(ov.BARS)]].split()[:12]
        for g in range(3):
            pts = []
            for k in range(4):
                s = max(-3, min(9, step(notes[g * 4 + k])))
                pts.append(((98 + g * 126 + k * 27) * K, bottom - s * gap / 2))
            beam = min(p[1] for p in pts) - 36 * K
            for x, y in pts:
                d.ellipse((x - 8.5 * K, y - 6 * K, x + 8.5 * K, y + 6 * K), INK)
                d.line((x + 7.5 * K, y, x + 7.5 * K, beam), INK, 2 * K + 1)
            for o in (0, 10):
                d.line((pts[0][0] + 7 * K, beam + o * K, pts[-1][0] + 8 * K, beam + o * K), INK, 6 * K)
    im.resize((W, H), Image.LANCZOS).save(os.path.join(OUT, "overture_%d.png" % (i + 1)), optimize=True)


for i in range(4):
    page(i)
print("SHEETS_OK")
