#!/usr/bin/env python3
"""The web installer's pictures (owner 2026-12-21: "i want the installer to be cuter more pony
pics no sound"). Builds every bitmap FillyRancher.iss uses from pony renders out of the game:

  shots: game/scenes/test/installer_poses.gd, through the GPU runner, e.g.
    bash scratchpad/gpu_run.sh instport "/abs/shots/rd_jump.png" \\
      -s res://scenes/test/installer_poses.gd --fixed-fps 60 -- --out=/abs/shots
  then: python3 tools/installer/make_art.py /abs/shots [preview.png]

Writes, next to this file (24-bit BMPs, the sizes Inno picks by display scale):
  wizard_100/150/200.bmp   202x386 / 303x579 / 404x772  welcome + finish banner
  small_100/150/200.bmp    55x55 / 83x83 / 110x110      inner pages' corner badge
  maud_, rainbow_, pinkie_  the same badge with another face, for the other pages
  herd_100/150/200.bmp     320x120 / 480x180 / 640x240  the friends on the welcome page
  photo_100/150/200.bmp    320x120 / 480x180 / 640x240  the group photo on the finish page
"""
import math
import os
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, "..", "..", "game", "assets", "fonts", "Fredoka.ttf")
SHOTS = sys.argv[1] if len(sys.argv) > 1 else ""
PREVIEW = sys.argv[2] if len(sys.argv) > 2 else ""

PLUM = (90, 42, 94)
PINK = (255, 143, 200)
CREAM = (255, 246, 224)
WHITE = (255, 255, 255)


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(len(a)))


def gradient(w, h, stops):
    """Vertical gradient: stops = [(t, rgb), ...] from top (0) to bottom (1)."""
    col = Image.new("RGB", (1, h))
    px = col.load()
    for y in range(h):
        t = y / max(1, h - 1)
        for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
            if t0 <= t <= t1:
                px[0, y] = lerp(c0, c1, (t - t0) / max(1e-6, t1 - t0))
                break
    return col.resize((w, h)).convert("RGBA")


def pony(name):
    """Her cutout, cropped to her own outline."""
    im = Image.open(os.path.join(SHOTS, name + ".png")).convert("RGBA")
    return im.crop(im.getchannel("A").getbbox())


def fit_h(im, h):
    return im.resize((max(1, round(im.width * h / im.height)), round(h)), Image.LANCZOS)


def fit_w(im, w):
    return im.resize((round(w), max(1, round(im.height * w / im.width))), Image.LANCZOS)


def bust(im, frac=0.55):
    """Head and withers: the top of her cutout."""
    return im.crop((0, 0, im.width, round(im.height * frac)))


def hill(w, h, crest, amp, phase, color, light=None, waves=1.0):
    """A rolling hill filling from a wavy crest line down to the bottom."""
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    pts = []
    for x in range(0, w + 8, 8):
        y = crest + amp * math.sin(phase + waves * math.pi * x / w)
        pts.append((x, y))
    d = ImageDraw.Draw(layer)
    d.polygon(pts + [(w, h), (0, h)], fill=color)
    if light:
        # A lighter lip along the crest: the sun on the grass.
        lip = Image.new("RGBA", (w, h), light[:3] + (0,))
        ImageDraw.Draw(lip).line(pts, fill=light, width=max(2, h // 90))
        lip = lip.filter(ImageFilter.GaussianBlur(max(1, h // 300)))
        layer.alpha_composite(lip)
        mask = Image.new("L", (w, h), 0)
        ImageDraw.Draw(mask).polygon(pts + [(w, h), (0, h)], fill=255)
        layer.putalpha(ImageChops.multiply(layer.getchannel("A"), mask))
    return layer, pts


def crest_y(pts, x):
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        if x0 <= x <= x1:
            return y0 + (y1 - y0) * (x - x0) / max(1e-6, x1 - x0)
    return pts[-1][1]


def cloud(canvas, cx, cy, r, alpha=235):
    # Transparent pixels carry the shape's colour, so a blur does not drag black into the edge.
    layer = Image.new("RGBA", canvas.size, (255, 255, 255, 0))
    d = ImageDraw.Draw(layer)
    puffs = [(-1.1, 0.25, 0.62), (-0.45, -0.1, 0.85), (0.35, -0.25, 1.0), (1.05, 0.15, 0.7),
             (0.0, 0.35, 0.75)]
    for dx, dy, s in puffs:
        x, y, rr = cx + dx * r, cy + dy * r, s * r
        d.ellipse((x - rr, y - rr, x + rr, y + rr), fill=(255, 255, 255, alpha))
    # Flat bottom, the way toon clouds sit.
    d.rectangle((cx - 1.8 * r, cy + 0.55 * r, cx + 1.8 * r, cy + 3 * r), fill=(255, 255, 255, 0))
    shade = Image.new("RGBA", canvas.size, (214, 206, 240, 0))
    ImageDraw.Draw(shade).ellipse((cx - 1.5 * r, cy + 0.05 * r, cx + 1.6 * r, cy + 0.62 * r),
                                  fill=(214, 206, 240, 120))
    shade.putalpha(ImageChops.multiply(shade.getchannel("A"), layer.getchannel("A")))
    layer = Image.alpha_composite(layer, shade)
    canvas.alpha_composite(layer.filter(ImageFilter.GaussianBlur(max(1, r / 40))))


def glow(canvas, cx, cy, r, color, alpha):
    layer = Image.new("RGBA", canvas.size, color + (0,))
    ImageDraw.Draw(layer).ellipse((cx - r, cy - r, cx + r, cy + r), fill=color + (alpha,))
    canvas.alpha_composite(layer.filter(ImageFilter.GaussianBlur(r / 2.2)))


def shadow(canvas, cx, cy, rx, ry, alpha=70):
    layer = Image.new("RGBA", canvas.size, (48, 92, 52, 0))
    ImageDraw.Draw(layer).ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=(48, 92, 52, alpha))
    canvas.alpha_composite(layer.filter(ImageFilter.GaussianBlur(ry * 0.6)))


def flowers(canvas, pts, top_pad, n, size, seed, xr=None):
    rng = random.Random(seed)
    d = ImageDraw.Draw(canvas)
    w, h = canvas.size
    cols = [(255, 214, 236), (255, 255, 255), (255, 236, 160), (226, 208, 255)]
    for _ in range(n):
        x = rng.uniform(*(xr or (size * 2, w - size * 2)))
        y = rng.uniform(crest_y(pts, x) + top_pad, h - size * 2)
        s = size * rng.uniform(0.8, 1.2)
        c = rng.choice(cols)
        for k in range(5):
            a = k * 2 * math.pi / 5 + rng.random()
            px, py = x + math.cos(a) * s * 0.55, y + math.sin(a) * s * 0.55
            d.ellipse((px - s * 0.42, py - s * 0.42, px + s * 0.42, py + s * 0.42), fill=c + (255,))
        d.ellipse((x - s * 0.3, y - s * 0.3, x + s * 0.3, y + s * 0.3), fill=(255, 190, 80, 255))


def sparkle(canvas, cx, cy, r, color=(255, 255, 255), alpha=255):
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    k = r * 0.22
    d.polygon([(cx, cy - r), (cx + k, cy - k), (cx + r, cy), (cx + k, cy + k), (cx, cy + r),
               (cx - k, cy + k), (cx - r, cy), (cx - k, cy - k)], fill=color + (alpha,))
    canvas.alpha_composite(layer)


def title(canvas, cx, top, size):
    font = ImageFont.truetype(FONT, round(size))
    font.set_variation_by_name("Bold")
    d = ImageDraw.Draw(canvas)
    stroke = max(2, round(size * 0.09))
    lines = [("Filly", PINK, size), ("Rancher", CREAM, size * 0.82)]
    y = top
    # A soft drop under the words, so they lift off the sky.
    under = Image.new("RGBA", canvas.size, PLUM + (0,))
    du = ImageDraw.Draw(under)
    yy = top
    for text, col, s in lines:
        f = ImageFont.truetype(FONT, round(s))
        f.set_variation_by_name("Bold")
        du.text((cx, yy + s * 0.06), text, font=f, anchor="mt", fill=PLUM + (110,),
                stroke_width=stroke, stroke_fill=PLUM + (110,))
        yy += s * 0.98
    canvas.alpha_composite(under.filter(ImageFilter.GaussianBlur(size * 0.05)))
    for text, col, s in lines:
        f = ImageFont.truetype(FONT, round(s))
        f.set_variation_by_name("Bold")
        d.text((cx, y), text, font=f, anchor="mt", fill=col, stroke_width=stroke, stroke_fill=PLUM)
        y += s * 0.98
    return y


def sky(w, h):
    return gradient(w, h, [(0.0, (250, 214, 236)), (0.42, (214, 230, 255)), (1.0, (236, 248, 255))])


# ---------------------------------------------------------------- the banner
def stand(c, name, x, foot, h, air=0.0, tilt=0.0):
    """One pony on the grass (or `air` above it, her shadow left behind)."""
    p = fit_h(pony(name), h)
    if tilt:
        p = p.rotate(tilt, Image.BICUBIC, expand=True)
    shadow(c, x, foot - h * 0.012, p.width * (0.34 if not air else 0.26), h * 0.022, 60)
    c.alpha_composite(p, (round(x - p.width / 2), round(foot - air - p.height)))


def banner():
    """Pinkie is over the moon. Maud is too. Derpy flies by; Fluttershy is not sure about any of it."""
    W, H = 808, 1544  # twice the 200% size; every size is cut down from it
    c = sky(W, H)
    glow(c, W * 0.86, H * 0.08, W * 0.34, (255, 250, 220), 200)
    cloud(c, W * 0.17, H * 0.36, W * 0.1, 225)
    cloud(c, W * 0.9, H * 0.29, W * 0.07, 215)
    far, _ = hill(W, H, H * 0.55, H * 0.02, 3.3, (205, 232, 222, 255), None, 1.6)
    c.alpha_composite(far)
    dp = fit_w(pony("derpy_fly"), W * 0.4).rotate(-9, Image.BICUBIC, expand=True)
    c.alpha_composite(dp, (round(W * 0.55), round(H * 0.285)))
    back, bpts = hill(W, H, H * 0.6, H * 0.025, 0.4, (191, 232, 181, 255), (222, 246, 210, 255))
    fs = fit_w(pony("shy_cower"), W * 0.25)
    c.alpha_composite(fs, (round(-W * 0.015), round(crest_y(bpts, W * 0.12) - fs.height * 0.56)))
    c.alpha_composite(back)
    front, fpts = hill(W, H, H * 0.74, H * 0.018, 2.1, (152, 214, 138, 255), (196, 236, 176, 255))
    c.alpha_composite(front)
    flowers(c, fpts, H * 0.03, 16, W * 0.014, 7)
    stand(c, "maud", W * 0.83, H * 0.95, H * 0.36)
    stand(c, "pinkie_jump", W * 0.45, H * 0.98, H * 0.43, H * 0.075, 6)
    title(c, W / 2, H * 0.045, W * 0.25)
    for sx, sy, sr in [(0.12, 0.05, 0.03), (0.9, 0.2, 0.024), (0.08, 0.22, 0.018), (0.93, 0.05, 0.016)]:
        sparkle(c, W * sx, H * sy, W * sr)
    return c.convert("RGB")


# ---------------------------------------------------------------- the corner badge
def badge(name="derpy_face", frac=0.5, top=0.0, wide=0.9):
    S = 440  # four times the 200% size
    c = Image.new("RGBA", (S, S), WHITE + (255,))
    disc = gradient(S, S, [(0.0, (252, 214, 236)), (1.0, (206, 230, 255))])
    m = Image.new("L", (S, S), 0)
    r0 = S * 0.06
    ImageDraw.Draw(m).ellipse((r0, S * 0.12, S - r0, S - S * 0.0 - r0 * 0.4), fill=255)
    c.paste(disc, (0, 0), m)
    ring = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(ring).ellipse((r0, S * 0.12, S - r0, S - r0 * 0.4), outline=(255, 160, 205, 255),
                                 width=round(S * 0.025))
    head = pony(name)
    head = head.crop((0, round(head.height * top), head.width, round(head.height * frac)))  # (Trixie: less hat)
    head = fit_w(head, S * wide)
    # Inside the disc, but her ears and the crown of her mane pop out over its rim.
    hx, hy = round(S / 2 - head.width / 2 + S * 0.02), round(S * 0.02)
    clip = Image.new("L", (S, S), 0)
    ImageDraw.Draw(clip).ellipse((r0, S * 0.12, S - r0, S - r0 * 0.4), fill=255)
    ImageDraw.Draw(clip).rectangle((0, 0, S, S * 0.45), fill=255)
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    layer.alpha_composite(head, (hx, hy))
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), clip))
    c.alpha_composite(ring)
    c.alpha_composite(layer)
    return c.convert("RGB")


# ---------------------------------------------------------------- page cards
def card_base(W, H, seed):
    c = sky(W, H)
    glow(c, W * 0.85, H * 0.12, H * 0.5, (255, 250, 220), 170)
    cloud(c, W * 0.12, H * 0.2, H * 0.09, 220)
    cloud(c, W * 0.62, H * 0.12, H * 0.07, 200)
    back, bpts = hill(W, H, H * 0.6, H * 0.04, seed, (191, 232, 181, 255), (222, 246, 210, 255), 2.0)
    c.alpha_composite(back)
    return c


def card_finish(c, W, H, radius):
    """Rounded corners onto the page's white."""
    out = Image.new("RGBA", (W, H), WHITE + (255,))
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, W - 1, H - 1), radius=radius, fill=255)
    out.paste(c, (0, 0), m)
    return out.convert("RGB")


def herd():
    """The welcome page: the Crusaders got there first."""
    W, H = 1280, 480  # twice the 200% size
    c = card_base(W, H, 0.3)
    front, fpts = hill(W, H, H * 0.74, H * 0.03, 1.2, (152, 214, 138, 255), (196, 236, 176, 255), 2.0)
    c.alpha_composite(front)
    flowers(c, fpts, H * 0.05, 14, H * 0.02, 3)
    stand(c, "bonbon", W * 0.2, H * 0.93, H * 0.72)
    stand(c, "lyra", W * 0.085, H * 0.97, H * 0.76)
    stand(c, "octavia", W * 0.83, H * 0.94, H * 0.74)
    stand(c, "scoot", W * 0.35, H * 0.95, H * 0.6, H * 0.12, 7)
    stand(c, "bloom", W * 0.66, H * 0.95, H * 0.64, H * 0.08, -6)
    stand(c, "sweetie", W * 0.505, H * 0.99, H * 0.62, H * 0.24)
    return card_finish(c, W, H, 40)


def photo():
    """The finish page: everypony jumps for the photo. The Great and Powerful Trixie does not jump."""
    W, H = 1280, 480
    c = card_base(W, H, 1.9)
    front, fpts = hill(W, H, H * 0.76, H * 0.03, 0.2, (152, 214, 138, 255), (196, 236, 176, 255), 2.0)
    c.alpha_composite(front)
    flowers(c, fpts, H * 0.05, 18, H * 0.02, 11)
    for n, x, foot, hh, air, tilt in [
            ("aj_jump", 0.1, 0.95, 0.76, 0.06, 5), ("twi_jump", 0.27, 0.97, 0.7, 0.16, -6),
            ("rarity_jump", 0.73, 0.96, 0.7, 0.05, 8), ("rd_jump", 0.9, 0.96, 0.7, 0.18, -8)]:
        stand(c, n, W * x, H * foot, H * hh, H * air, tilt)
    stand(c, "trixie_face", W * 0.5, H * 0.985, H * 0.92)
    for x, y, r, col in [(0.4, 0.2, 0.07, (255, 170, 214)), (0.61, 0.16, 0.08, (255, 226, 130)),
                         (0.385, 0.45, 0.045, (170, 206, 255)), (0.63, 0.44, 0.045, (200, 170, 255)), (0.44, 0.07, 0.03, WHITE)]:
        sparkle(c, W * x, H * y, H * r, col)
    return card_finish(c, W, H, 40)


def save_set(img, stem, sizes):
    out = []
    for pct, (w, h) in sizes.items():
        im = img.resize((w, h), Image.LANCZOS)
        p = os.path.join(HERE, "%s_%d.bmp" % (stem, pct))
        im.save(p)
        out.append((p, im))
    return out


def main():
    if not SHOTS:
        sys.exit(__doc__)
    sets = {
        "wizard": save_set(banner(), "wizard", {100: (202, 386), 150: (303, 579), 200: (404, 772)}),
        "small": save_set(badge(), "small", {100: (55, 55), 150: (83, 83), 200: (110, 110)}),
        "herd": save_set(herd(), "herd", {100: (320, 120), 150: (480, 180), 200: (640, 240)}),
        "photo": save_set(photo(), "photo", {100: (320, 120), 150: (480, 180), 200: (640, 240)}),
    }
    for k, v in sets.items():
        for p, im in v:
            print(os.path.basename(p), im.size)
    # Another face in the corner of each page (FillyRancher.iss CurPageChanged).
    for stem, *how in [("maud", "maud", 0.47, 0.0, 0.82), ("rainbow", "rd_jump", 0.5, 0.0, 0.8), ("pinkie", "pinkie_jump", 0.62, 0.0, 0.78)]:
        save_set(badge(*how), stem, {100: (55, 55), 150: (83, 83), 200: (110, 110)})
    if PREVIEW:
        # The 200% set side by side on a mock wizard grey, the 100% badge too.
        wz = sets["wizard"][2][1]
        pad = 24
        pw = pad * 4 + wz.width + 640 + 110
        ph = pad * 2 + max(wz.height, 240 * 2 + pad + 30)
        pv = Image.new("RGB", (pw, ph), (240, 240, 240))
        pv.paste(wz, (pad, pad))
        x = pad * 2 + wz.width
        pv.paste(sets["herd"][2][1], (x, pad))
        pv.paste(sets["photo"][2][1], (x, pad * 2 + 240))
        pv.paste(sets["small"][2][1], (x + 640 + pad, pad))
        pv.paste(sets["small"][0][1], (x + 640 + pad, pad * 2 + 110))
        pv.save(PREVIEW)
        print("preview", PREVIEW, pv.size)


if __name__ == "__main__":
    main()
