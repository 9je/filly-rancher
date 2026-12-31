"""THE PAINTED HORIZON (Fable AAA round 1, #2: "behind the first row of houses the world is
three untextured lime domes ... no Canterlot on its mountain, no daytime clouds"). Paints the
two equirectangular bands the sky dome (shaders/sky_dome.gdshader) wraps round the world:

  skyband.png  a ring of far mountains, the show's way (wiki, 2026-12-31: Ponyville/Gallery "Friendship
               is Magic, part 1", "Ponyville in the distance"; Canterlot/Gallery "bathed in the
               sunset", "Outside Canterlot"): ROUND-TOPPED THUMBS OF ROCK, steep-sided and shoulder
               to shoulder, never a triangle; blue ones and violet ones, each paler toward its
               foot; the snow a cap that runs down in long soft fingers; a few thin creases. And
               Canterlot hanging off the west side of the tallest, over nothing, its falls beside it;
  clouds.png   flat cartoon clouds, white with one hard lilac underside, alpha elsewhere.

Both cover the full 360 degrees across their width and ELEV_LO..ELEV_HI degrees of elevation
down their height (top row = ELEV_HI). Deterministic (seeded), so a re-run is a no-op.

  python3 tools/paint_skyband.py
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "sky")
W, H = 8192, 1024
ELEV_LO, ELEV_HI = -6.0, 39.0
SS = 2  # paint at twice the size, then downsample: clean edges without blur
PX_DEG = W / 360.0

# Azimuth in degrees, 0 = world -Z (north, up the street from the plaza), growing clockwise
# seen from above (toward +X). Canterlot sits a little west of north.
CANTERLOT_AZ = -24.0


def x_of(az):
    return ((az / 360.0) + 0.5) * W * SS


def y_of(elev):
    return (ELEV_HI - elev) / (ELEV_HI - ELEV_LO) * H * SS


def rgb(r, g, b):
    return (int(r * 255), int(g * 255), int(b * 255), 255)


# Three rows, the far one nearest the sky's own color. (top of the rock, its foot in the haze, its
# shaded side, snow, snow in the shade): blue rock and violet rock stand next to each other.
FAR = [((0.66, 0.77, 0.90), (0.80, 0.89, 0.95), (0.60, 0.71, 0.87), (0.86, 0.93, 0.98), (0.78, 0.87, 0.95)),
       ((0.71, 0.74, 0.91), (0.82, 0.88, 0.95), (0.65, 0.68, 0.88), (0.89, 0.92, 0.99), (0.81, 0.85, 0.96))]
MID = [((0.47, 0.61, 0.79), (0.66, 0.80, 0.88), (0.40, 0.53, 0.73), (0.83, 0.91, 0.97), (0.69, 0.80, 0.92)),
       ((0.58, 0.57, 0.82), (0.72, 0.78, 0.90), (0.50, 0.48, 0.75), (0.88, 0.90, 0.99), (0.75, 0.77, 0.94))]
NEAR = [((0.37, 0.49, 0.69), (0.55, 0.70, 0.79), (0.31, 0.42, 0.62), (0.80, 0.89, 0.96), (0.62, 0.73, 0.88)),
        ((0.47, 0.43, 0.70), (0.61, 0.65, 0.82), (0.40, 0.36, 0.62), (0.85, 0.87, 0.98), (0.68, 0.69, 0.90))]


def cool(skins):
    """The valley's warm daylight grays them (first render, 2026-12-31): painted bluer and deeper than they should look."""
    def one(c):
        m = sum(c) / 3
        r, g, b = (m + (v - m) * 1.45 for v in c)
        return (min(r * 0.93, 1.0), min(g * 0.99, 1.0), min(b * 1.07, 1.0))
    return [tuple(one(c) for c in k[:3]) + k[3:] for k in skins]


FAR, MID, NEAR = cool(FAR), cool(MID), cool(NEAR)
WALL = rgb(0.98, 0.95, 1.0)
WALL_SHADE = rgb(0.81, 0.75, 0.93)
ROOF = rgb(0.60, 0.42, 0.80)
ROOF_SHADE = rgb(0.44, 0.29, 0.66)
# (No other thing up there has so little green in it: the sky's shader lights them at night by that.)
WINDOW = rgb(0.34, 0.12, 0.50)
GOLD = rgb(1.0, 0.80, 0.34)
GOLD_SHADE = rgb(0.86, 0.60, 0.26)
FALLS = rgb(0.74, 0.91, 1.0)
FOAM = rgb(0.95, 0.98, 1.0)


def wrapped(draw_fn, *args):
    """Draw a shape three times so anything near the seam crosses it cleanly."""
    for shift in (-W * SS, 0, W * SS):
        draw_fn(shift, *args)


def smooth(pts, n=10):
    """A soft line through the points (Catmull-Rom)."""
    out = []
    for i in range(len(pts) - 1):
        p0, p1, p2, p3 = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * ((2 * p1[c]) + (p2[c] - p0[c]) * t + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * t * t
                                    + (3 * p1[c] - p0[c] - 3 * p2[c] + p3[c]) * t ** 3) for c in (0, 1)))
    return out + [pts[-1]]


def thumb(img, rng, az, h, w, skin, snow=0.0, lean=0.0, foot=-6.0):
    """ONE ROUND-TOPPED ROCK. az its middle, h how high it stands, w its half width at the foot, all in
    degrees; snow how far down the cap comes (0 none), lean which way the top nods."""
    top_c, low_c, dark_c, snow_c, snow_d = skin
    u = PX_DEG * SS
    base, top = y_of(foot), y_of(h)
    tall = base - top
    j = [rng.uniform(-1, 1) for _ in range(40)]
    # Half its width on the way up, as a share of w: nearly upright, then a round head.
    # The head is a real half round, as high as it is wide.
    head = min(0.45, 0.62 * w * u / tall)
    prof = [(0.0, 1.0), ((1 - head) * 0.35, 0.84), ((1 - head) * 0.7, 0.72)] + [
        (1 - head + head * math.sin(math.radians(g)), 0.64 * math.cos(math.radians(g))) for g in (0, 22, 45, 66, 80, 90)]
    mid = x_of(az)

    def side(sgn, off):
        return [(mid + lean * u * t + sgn * w * u * (r + j[off + i % 8] * 0.03 * (0 < i < 6)), base - tall * t)
                for i, (t, r) in enumerate(prof)]
    left, right = smooth(side(-1, 0)), smooth(side(1, 8))
    out = left + right[::-1]
    # The shaded side: from the head down a soft fold to the foot.
    fold = smooth([(mid + lean * u + w * u * 0.62, top), (mid + lean * u + w * u * 0.40, top + tall * head * 0.45), (mid + lean * u + w * u * (0.27 + 0.05 * j[16]), base - tall * (1 - head) * 0.92),
                   (mid + w * u * (0.26 + 0.08 * j[17]), base - tall * 0.5), (mid + w * u * (0.40 + 0.08 * j[18]), base - tall * 0.2),
                   (mid + w * u * 0.40, base)])
    # The cap's lower edge: long soft fingers, deepest where the rock is widest.
    cap = []
    if snow > 0.0:
        n = max(4, int(w * 0.75)) * 2
        for k in range(n + 1):
            t = k / n
            deep = snow * (0.62 + 0.38 * abs(j[(k * 5 + 19) % 40])) if k % 2 else snow * (0.30 + 0.16 * j[(k * 3 + 23) % 40])
            cap.append((mid + lean * u + w * u * 1.1 * (t * 2 - 1), top + tall * deep))
            # A finger is broad and round at its tip.
            if k % 2:
                x_, y_ = cap.pop()
                g = w * u * 1.1 / n * 0.42
                cap += [(x_ - g, y_ - tall * 0.012), (x_ + g, y_ - tall * 0.012)]
        cap = smooth(cap, 8)
    # Thin creases in the rock.
    creases = []
    for k in range(3):
        cx = mid + w * u * (-0.45 + 0.4 * k + 0.12 * j[30 + k])
        cy = base - tall * (0.50 + 0.12 * j[33 + k])
        creases.append(smooth([(cx, cy), (cx + 0.05 * w * u, cy + 0.07 * tall), (cx - 0.02 * w * u, cy + 0.16 * tall)]))

    x0 = int(min(p[0] for p in out)) - 4
    x1 = int(max(p[0] for p in out)) + 4
    y0 = int(top) - 4
    ww, hh = x1 - x0, H * SS - y0
    ys = np.clip((np.arange(hh) + y0 - top) / tall, 0, 1)[:, None] ** 1.3

    def grad(a_, b_):
        c = np.asarray(a_)[None, :] * (1 - ys) + np.asarray(b_)[None, :] * ys
        return np.repeat((c * 255).astype(np.uint8)[:, None, :], ww, 1)

    def mask(poly):
        m = Image.new("L", (ww, hh), 0)
        ImageDraw.Draw(m).polygon([(px - x0, py - y0) for px, py in poly], fill=255)
        return np.asarray(m) > 0
    body = mask(out)
    dark = body & mask(fold + [(x1, base), (x1, top)])
    rgb_ = grad(top_c, low_c)
    shade = grad(dark_c, tuple(d * 0.45 + l * 0.55 for d, l in zip(dark_c, low_c)))
    rgb_[dark] = shade[dark]
    line = Image.new("L", (ww, hh), 0)
    ld = ImageDraw.Draw(line)
    for c in creases:
        ld.line([(px - x0, py - y0) for px, py in c], fill=255, width=max(2, int(0.10 * u)), joint="curve")
    crease = body & (np.asarray(line) > 0)
    rgb_[crease] = shade[crease] if snow <= 0.0 else (np.asarray(snow_d) * 255).astype(np.uint8)
    if cap:
        white = body & mask([(x0, top - 4)] + cap + [(x1, top - 4)])
        rgb_[white] = (np.asarray(snow_c) * 255).astype(np.uint8)
        rgb_[white & dark] = (np.asarray(snow_d) * 255).astype(np.uint8)
    piece = Image.fromarray(np.dstack([rgb_, (body * 255).astype(np.uint8)]), "RGBA")
    for shift in (-W * SS, 0, W * SS):
        if x0 + shift < W * SS and x1 + shift > 0:
            img.paste(piece, (x0 + shift, y0), piece)


def tower(d, x, base_y, w, h, roof_h, gold=0, tall_tip=False):
    roof, roof_dark = (GOLD, GOLD_SHADE) if gold else (ROOF, ROOF_SHADE)
    l, r = x - w / 2, x + w / 2
    top = base_y - h
    d.rectangle([l, top, r, base_y], fill=WALL)
    d.rectangle([x + w * 0.15, top, r, base_y], fill=WALL_SHADE)
    # A narrow window band, the city's purple glass.
    for k in range(int(h // (w * 1.6))):
        wy = top + w * 0.9 + k * w * 1.6
        if wy + w * 0.5 < base_y:
            d.rectangle([x - w * 0.12, wy, x + w * 0.05, wy + w * 0.45], fill=WINDOW)
    d.polygon([(l - w * 0.18, top), (x, top - roof_h), (r + w * 0.18, top)], fill=roof)
    d.polygon([(x, top - roof_h), (r + w * 0.18, top), (x + w * 0.1, top)], fill=roof_dark)
    tip = roof_h * (0.45 if tall_tip else 0.25)
    d.line([(x, top - roof_h), (x, top - roof_h - tip)], fill=GOLD, width=max(2, int(w * 0.14)))
    d.ellipse([x - w * 0.12, top - roof_h - tip * 0.55 - w * 0.12, x + w * 0.12, top - roof_h - tip * 0.55 + w * 0.12], fill=GOLD)


def dome(d, x, base_y, w, h):
    """The palace's gold onion roofs."""
    d.ellipse([x - w * 0.62, base_y - h, x + w * 0.62, base_y + h * 0.5], fill=GOLD)
    d.chord([x - w * 0.62, base_y - h, x + w * 0.62, base_y + h * 0.5], -75, 60, fill=GOLD_SHADE)
    d.polygon([(x - w * 0.14, base_y - h * 0.9), (x, base_y - h * 1.9), (x + w * 0.14, base_y - h * 0.9)], fill=GOLD)


def canterlot(d, falls):
    """THE CITY OVER NOTHING ("Canterlot bathed in the sunset"): a white shelf that hangs off the west
    side of its mountain on a point of rock, crowded with thin towers, gold and violet, the tallest at
    the outer end; a long fall comes down the mountain beside it."""
    u = PX_DEG * SS

    def the_fall(wall_x):
        # The fall down the mountain: one long bent ribbon that forks low down.
        fx = wall_x + 3.2 * u
        for pts, w in [([(0.3, 25), (0.2, 23), (0.5, 20.5), (0.2, 18), (0.35, 15), (0.1, 12.5)], 0.42),
                       ([(0.1, 12.7), (-0.45, 11.5), (-0.6, 9), (-0.45, 6.5)], 0.26), ([(0.1, 12.7), (0.75, 11.3), (0.85, 8.5), (0.7, 5.5)], 0.28)]:
            path = smooth([(fx + px * u, y_of(e)) for px, e in pts])
            d.line(path, fill=FALLS, width=int(w * u), joint="curve")
            d.line([(x - w * u * 0.18, yy) for x, yy in path], fill=FOAM, width=max(2, int(w * u * 0.3)), joint="curve")

    def one(shift):
        wall_x = x_of(CANTERLOT_AZ - 4.6) + shift  # where the shelf meets the rock
        y = y_of(15.5)
        out_x = wall_x - 10.2 * u
        if falls:
            the_fall(wall_x)
            return
        # Under the shelf: a hanging point of pale stone.
        d.polygon(smooth([(out_x, y), (out_x + 0.7 * u, y + 1.5 * u), (out_x + 2.6 * u, y + 2.3 * u), (out_x + 3.6 * u, y + 4.4 * u),
                          (out_x + 5.0 * u, y + 3.4 * u), (wall_x + 1.4 * u, y + 5.6 * u)]) + [(wall_x + 1.4 * u, y)], fill=WALL_SHADE)
        d.polygon(smooth([(out_x, y), (out_x + 1.0 * u, y + 0.9 * u), (out_x + 3.4 * u, y + 1.5 * u), (wall_x + 1.0 * u, y + 1.7 * u)])
                  + [(wall_x + 1.0 * u, y)], fill=WALL)
        # (from the outer end in degrees, width, height, roof, gold roof?), back row first.
        for o, w, h, rh, gold in [(1.5, 0.55, 5.6, 1.6, 0), (3.4, 0.5, 4.6, 1.5, 1), (5.0, 0.6, 6.4, 1.7, 0), (6.7, 0.5, 5.2, 1.4, 1), (8.2, 0.6, 6.0, 1.6, 0),
                                  (0.75, 0.75, 7.8, 2.4, 1), (2.5, 0.65, 4.0, 1.4, 0), (4.2, 0.7, 5.0, 1.6, 1), (5.9, 0.7, 3.8, 1.3, 0), (7.4, 0.75, 4.2, 1.4, 1)]:
            tower(d, out_x + o * u, y, w * u, h * u, rh * u, gold, h > 6.0)
        d.rectangle([out_x + 0.2 * u, y - 1.5 * u, wall_x + 0.8 * u, y], fill=WALL)
        d.rectangle([out_x + 0.2 * u, y - 0.5 * u, wall_x + 0.8 * u, y - 0.25 * u], fill=GOLD)
        for o, w, h in [(1.9, 1.3, 1.1), (4.9, 1.7, 1.4), (7.6, 1.2, 1.0)]:
            d.rectangle([out_x + (o - w * 0.5) * u, y - 2.4 * u, out_x + (o + w * 0.5) * u, y - 0.6 * u], fill=WALL)
            d.rectangle([out_x + (o + w * 0.18) * u, y - 2.4 * u, out_x + (o + w * 0.5) * u, y - 0.6 * u], fill=WALL_SHADE)
            dome(d, out_x + o * u, y - 2.4 * u, w * u, h * u)
        for k in range(12):
            wx = out_x + (0.7 + k * 0.7) * u
            d.rectangle([wx, y - 1.2 * u, wx + 0.16 * u, y - 0.75 * u], fill=WINDOW)
    wrapped(one)


def paint_mountains():
    img = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    rng = random.Random(31)
    # The far row, all the way round: pale, low, shoulder to shoulder, in clumps with gaps of sky.
    az = -180.0
    while az < 180.0:
        clump = rng.uniform(0.75, 1.25)
        for _ in range(rng.randint(3, 5)):
            thumb(img, rng, az, rng.uniform(3.6, 8.5) * clump, rng.uniform(3.8, 7.5), rng.choice(FAR), rng.choice([0.0, 0.35]), rng.uniform(-0.6, 0.6))
            az += rng.uniform(4.0, 7.5)
        az += rng.uniform(3.0, 9.0)
    # The middle row: groups, tall ones with small ones at their feet.
    for at, h in [(-164, 10.5), (-126, 17.0), (-88, 10.0), (-61, 14.5), (6, 15.0), (36, 9.5), (70, 18.0), (112, 10.0), (143, 15.0)]:
        k = rng.randint(0, 1)
        thumb(img, rng, at + 7.5, h * 0.62, 5.6, MID[1 - k], 0.0, 0.5)
        thumb(img, rng, at, h, rng.uniform(6.0, 7.6), MID[k], 0.36, rng.uniform(-0.8, 0.8))
        thumb(img, rng, at - 7.0, h * rng.uniform(0.5, 0.75), 5.2, MID[k], rng.choice([0.0, 0.38]), -0.4)
    # The near ones: a few loners, and Canterlot's mountain with its shoulders.
    for at, h, w, k in [(-146, 8.0, 8.5, 0), (-117, 6.5, 7.5, 1), (55, 7.0, 8.8, 0), (80, 9.5, 7.0, 1), (128, 6.5, 8.0, 0), (168, 7.0, 8.0, 1)]:
        thumb(img, rng, at, h, w, NEAR[k], 0.36, 0.0)
    c = CANTERLOT_AZ
    thumb(img, rng, c + 14.5, 20.0, 7.5, MID[1], 0.34, 0.8)
    thumb(img, rng, c + 5.5, 26.0, 8.0, NEAR[0], 0.24, 0.5)
    canterlot(ImageDraw.Draw(img), False)
    thumb(img, rng, c, 33.0, 8.6, NEAR[1], 0.22, 0.4)
    canterlot(ImageDraw.Draw(img), True)
    thumb(img, rng, c + 11.0, 12.5, 7.0, NEAR[0], 0.34, 0.4)
    thumb(img, rng, c - 15.0, 8.5, 6.6, NEAR[0], 0.38, -0.3)
    thumb(img, rng, c + 20.0, 8.0, 6.0, NEAR[1], 0.0, 0.3)
    return img.resize((W, H), Image.LANCZOS)


def cloud(d_mask, rng, az, elev, size):
    """One flat cloud: a row of puffs on a flat bottom."""
    out = []
    n = rng.randint(4, 7)
    width = size * rng.uniform(2.2, 3.2)
    for k in range(n):
        t = k / (n - 1)
        r = size * (0.55 + 0.45 * math.sin(math.pi * t)) * rng.uniform(0.8, 1.1)
        out.append((az - width / 2 + width * t, elev + r * 0.35, r))
    return out


def paint_clouds():
    rng = random.Random(11)
    fill = np.zeros((H * SS, W * SS), bool)
    clouds = []
    az = -180.0
    while az < 180.0:
        elev = rng.uniform(9.0, 30.0)
        size = rng.uniform(1.8, 3.6) * (1.0 - (elev - 9.0) / 60.0)
        clouds.append(cloud(None, rng, az, elev, size))
        az += rng.uniform(11, 21)
    fill = np.zeros((H * SS, W * SS), bool)
    for puffs in clouds:
        # Each cloud on its own sheet, so one cloud's flat underside never slices a
        # neighbour that overlaps it (render check: hard vertical cuts where two met).
        m = Image.new("L", (W * SS, H * SS), 0)
        d = ImageDraw.Draw(m)
        bottom = min(e - r * 0.35 for _, e, r in puffs) + 0.2
        for shift in (-W * SS, 0, W * SS):
            for a, e, r in puffs:
                cx, cy, rr = x_of(a) + shift, y_of(e), r * PX_DEG * SS
                d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=255)
            # A flat underside.
            yb = y_of(bottom)
            a0 = x_of(puffs[0][0]) + shift - puffs[0][2] * PX_DEG * SS
            a1 = x_of(puffs[-1][0]) + shift + puffs[-1][2] * PX_DEG * SS
            d.rectangle([a0, yb, a1, H * SS], fill=0)
        fill |= np.asarray(m) > 0
    # The one hard shadow shape: the underside, where the cloud is not also above itself.
    lift = int(0.9 * PX_DEG * SS)
    above = np.zeros_like(fill)
    above[:-lift] = fill[lift:]
    shade = fill & ~above
    out = np.zeros((H * SS, W * SS, 4), np.uint8)
    out[fill] = (255, 255, 255, 255)
    out[shade] = (214, 220, 246, 255)
    return Image.fromarray(out, "RGBA").resize((W, H), Image.LANCZOS)


def main():
    os.makedirs(OUT, exist_ok=True)
    paint_mountains().save(os.path.join(OUT, "skyband.png"))
    paint_clouds().save(os.path.join(OUT, "clouds.png"))
    print("SKYBAND_OK", OUT)


main()
