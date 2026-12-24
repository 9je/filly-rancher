"""Appleloosa's models (docs/AREA_APPLELOOSA.md). Run by build_game_props.py, in its namespace.

Buildings: the front wall stands on z 0 facing +z, the house behind it at -z, its porch before it.
Trains: they run toward +x; rails' tops at y 0.30, 1.6 apart; a car's deck is at y 1.15.
A part named Hit is what you bump into: the game makes it solid and does not draw it."""

FONT = "/usr/share/fonts/truetype/roboto-slab/RobotoSlab-Bold.ttf"  # Fredoka's overlapping strokes fill the holes in A and H


def word(p, key, text, size, at, rot=(0, 0, 0), depth=.05, wide=0.0):
    """Raised letters, middled on `at`, facing +z. wide: squeezed to fit that."""
    cu = bpy.data.curves.new("t", "FONT")
    cu.body = text
    cu.font = bpy.data.fonts.load(FONT, check_existing=True)
    cu.size = size * .94
    cu.align_x, cu.align_y = "CENTER", "CENTER"
    cu.extrude = depth / 2
    cu.resolution_u = 2
    o = bpy.data.objects.new("t", cu)
    bpy.context.scene.collection.objects.link(o)
    me = bpy.data.meshes.new_from_object(o)
    bpy.data.objects.remove(o)
    xs = [v.co.x for v in me.vertices]
    k = 1.0
    if wide and max(xs) - min(xs) > wide:
        k = wide / (max(xs) - min(xs))
    p.add([(v.co.x * k, v.co.y, v.co.z) for v in me.vertices], [list(f.vertices) for f in me.polygons], key, xf(at, rot))
    return p


def boards(p, key, alt, w, h, at, yaw=0, step=.34, rng=None, t=.07):
    """A wall of lapped boards w wide, h high; `at` the middle of its foot, facing +z turned by yaw."""
    M = xf(at, (0, yaw, 0))
    n = max(1, round(h / step))
    s = h / n
    for i in range(n):
        k = alt if (rng.random() < .22 if rng else i % 4 == 2) else key
        y0, y1 = i * s, (i + 1) * s
        a = w / 2
        p.add([(-a, y0, t), (a, y0, t), (a, y1, .015), (-a, y1, .015), (-a, y0, 0), (a, y0, 0)],
              [[0, 1, 2, 3], [4, 5, 1, 0]], k, M)


def window(p, at, w=1.1, h=1.5, frame="plank_l", glass="water_l", sill=True, shut=None, lit=False, rot=0):
    if rot:
        q = Part("w")
        window(q, (0, 0, 0), w, h, frame, glass, sill, shut, lit)
        p.add(q.v, q.f, [q.mats[m] for m in q.m], xf(at, (0, rot, 0)))
        return
    x, y, z = at
    p.box("night_d", (w, h, .06), (x, y, z), bevel=0)
    for i in range(2):
        for j in range(2):
            p.box("lamp" if lit else (glass if (i + j) % 2 else "water_ll"), (w / 2 - .1, h / 2 - .1, .03), (x + (i - .5) * w / 2, y + (j - .5) * h / 2, z + .04), bevel=0)
    for s in (-1, 1):
        p.box(frame, (.13, h + .26, .14), (x + s * (w / 2 + .03), y, z + .05), bevel=.025)
        p.box(frame, (w + .3, .14, .16), (x, y + s * (h / 2 + .04), z + .05), bevel=.025)
        if shut:
            p.box(shut, (.42, h + .1, .07), (x + s * (w / 2 + .33), y, z + .04), bevel=.02)
            for k in range(5):
                p.box("plank_d", (.3, .05, .05), (x + s * (w / 2 + .33), y - h * .36 + k * h * .18, z + .075), bevel=0)
    if sill:
        p.box(frame, (w + .44, .09, .3), (x, y - h / 2 - .1, z + .1), bevel=.025)


def door(p, at, w=1.4, h=2.7, key="mint_d", frame="plank_l", pane="water_ll"):
    x, y, z = at
    p.box("night_d", (w, h, .06), (x, y + h / 2, z), bevel=0)
    p.box(key, (w - .06, h - .06, .08), (x, y + h / 2, z + .03), bevel=.02)
    for i in (-1, 1):
        p.box(pane, (w * .34, h * .34, .03), (x + i * w * .21, y + h * .7, z + .075), bevel=0)
        p.box("night", (w * .34, h * .3, .025), (x + i * w * .21, y + h * .27, z + .07), bevel=.02)
        p.box(frame, (.17, h + .2, .18), (x + i * (w / 2 + .05), y + h / 2 + .06, z + .05), bevel=.03)
    p.box(frame, (w + .5, .2, .22), (x, y + h + .1, z + .06), bevel=.03)
    p.ball("gold", .07, (x + w * .4, y + h * .46, z + .13), seg=8, rings=5)


def porch(p, w, d=2.3, y=.32, roof=3.35, deck="plank", post="plank_d", tiles=("red_d", "brick"), gap=1.9, rail=True, steps=True, n=4):
    rng = random.Random(int(w * 10))
    k = int(d / .27)
    for i in range(k):
        p.box(rng.choice([deck, deck, "plank_l", "plank_d"]), (w, .09, d / k - .015), (0, y - .045, (i + .5) * d / k), bevel=.012)
    p.box("wood_dd", (w - .1, y - .1, .08), (0, (y - .1) / 2, d - .1), bevel=0)
    for s in (-1, 1):
        p.box("wood_dd", (.08, y - .1, d - .1), (s * (w / 2 - .06), (y - .1) / 2, d / 2), bevel=0)
    xs = [-w / 2 + .18 + (w - .36) * i / (n - 1) for i in range(n)]
    for x in xs:
        p.beam(post, (x, y, d - .2), (x, roof - .1, d - .2), .19, bevel=.03)
        for s in (-1, 1):
            if abs(x + s * .7) < w / 2:
                p.beam(post, (x, roof - .75, d - .2), (x + s * .55, roof - .16, d - .2), .1)
    p.beam(post, (-w / 2, roof - .06, d - .2), (w / 2, roof - .06, d - .2), .18, .2)
    if rail:
        for i in range(n - 1):
            if abs((xs[i] + xs[i + 1]) / 2) < gap / 2 + .1:
                continue
            p.beam(post, (xs[i], y + .95, d - .2), (xs[i + 1], y + .95, d - .2), .11)
            m = int((xs[i + 1] - xs[i]) / .32)
            for j in range(1, m):
                x = xs[i] + (xs[i + 1] - xs[i]) * j / m
                p.box("plank_l", (.07, .92, .07), (x, y + .46, d - .2), bevel=0)
    # The roof over it, shingled in rows.
    rows = 6
    for r in range(rows):
        t0, t1 = r / rows, (r + 1) / rows
        z0, z1 = -.05 + (d + .35) * t0, -.05 + (d + .35) * (t1 + .12)
        y0, y1 = roof + .85 - .85 * t0, roof + .85 - .85 * (t1 + .12)
        m = int(w / .55)
        for j in range(m):
            x = -w / 2 - .1 + (w + .2) * (j + .5) / m
            p.beam(tiles[(j * 7 + r * 3) % 5 % 2], (x, y0 + .05, z0), (x, y1 + .1, z1 + rng.uniform(-.03, .03)), (w + .2) / m - .02, .07, .01)
    p.add([(-w / 2, roof + .82, 0), (w / 2, roof + .82, 0), (w / 2, roof - .02, d + .3), (-w / 2, roof - .02, d + .3)], [[0, 3, 2, 1]], "wood_dd")
    if steps:
        for i in range(2):
            p.box("plank_l" if i else "plank", (gap + .2, .14, .42), (0, y - .1 - .13 * (i + 1) + .02, d + .16 + .34 * i), bevel=.03)


def house(name, w, d, h, top, wall, wall_d, trim, sign, sign_bg, ink, shape, tiles=("red_d", "brick"), shut=None, dkey="mint_d",
          seed=1, two=True, size=.95, doorway=False, porch_on=True, posts=4):
    """A false-fronted house w wide, d deep: h the roof's eaves, top the front's height."""
    def fn():
        rng = random.Random(seed)
        p = Part("House", sharp=30)
        # The front, up past the roof.
        out = {"step": [(-w / 2, 0), (w / 2, 0), (w / 2, top - 1.1), (w / 2 - w * .2, top - 1.1), (w / 2 - w * .2, top), (-w / 2 + w * .2, top), (-w / 2 + w * .2, top - 1.1), (-w / 2, top - 1.1)],
               "flat": [(-w / 2, 0), (w / 2, 0), (w / 2, top), (-w / 2, top)],
               "arch": [(-w / 2, 0), (w / 2, 0), (w / 2, top - 1.3)] + [(math.cos(math.pi * i / 10) * w * .36, top - 1.3 + math.sin(math.pi * i / 10) * 1.3) for i in range(11)] + [(-w / 2, top - 1.3)],
               "gable": [(-w / 2, 0), (w / 2, 0), (w / 2, top - 1.6), (0, top), (-w / 2, top - 1.6)]}[shape]
        dw = 2.3
        if doorway:
            # Left, right and over the way in.
            for s in (-1, 1):
                boards(p, wall, wall_d, (w - dw) / 2, 3.2, (s * (w + dw) / 4, 0, -.02), 0, rng=rng)
            boards(p, wall, wall_d, w, top - 1.1 - 3.2, (0, 3.2, -.02), 0, rng=rng)
        else:
            boards(p, wall, wall_d, w, top - (0 if shape == "flat" else 1.1 if shape != "gable" else 1.6), (0, 0, -.02), 0, rng=rng)
        if shape != "flat":
            hi = [q for q in out if q[1] > 0]
            b = min(q[1] for q in hi)
            p.plate(wall, [(x, y) for x, y in out[2:]] if shape != "step" else [(w / 2 - w * .2, b), (w / 2 - w * .2, top), (-w / 2 + w * .2, top), (-w / 2 + w * .2, b)], .16, (0, 0, -.04))
        # Its cap, all along the top.
        crest = out[2:]
        for a, b2 in zip(crest, crest[1:]):
            L = math.hypot(a[0] - b2[0], a[1] - b2[1])
            if L > .05:
                p.beam(trim, (a[0], a[1], .08), (b2[0], b2[1], .08), .26, .42, .04)
        for x, y in crest:
            p.box(trim, (.32, .32, .48), (x, y, .08), bevel=.05)
        for s in (-1, 1):
            p.box(trim, (.26, top - (1.1 if shape == "step" else 1.3 if shape == "arch" else 1.6 if shape == "gable" else 0), .3), (s * (w / 2 - .02), (top - (1.1 if shape == "step" else 1.3 if shape == "arch" else 1.6 if shape == "gable" else 0)) / 2, .03), bevel=.04)
        # The house behind.
        for s in (-1, 1):
            boards(p, wall_d, wall, d, h, (s * (w / 2 - .1), 0, -d / 2), 90 * s, rng=rng)
        boards(p, wall_d, wall, w - .2, h, (0, 0, -d), 180, rng=rng)
        # Its corners, and windows down the sides: you walk round these.
        for s in (-1, 1):
            p.box(trim, (.3, h, .3), (s * (w / 2 - .06), h / 2, -d + .02), bevel=.04)
            for z in (-d * .3, -d * .72):
                window(p, (s * (w / 2 - .04), 1.95, z), 1.1, 1.35, trim, rot=90 * s)
        window(p, (0, 1.95, -d - .06), 1.3, 1.35, trim, rot=180)
        ridge = h + w * .17
        for s in (-1, 1):
            for r in range(7):
                t0, t1 = r / 7, (r + 1.15) / 7
                x0, x1 = s * (w / 2 + .3) * (1 - t0), s * (w / 2 + .3) * (1 - min(t1, 1))
                y0, y1 = h - .15 + (ridge - h + .15) * t0, h - .15 + (ridge - h + .15) * min(t1, 1)
                p.add([(x0, y0 + .1, -.1), (x1, y1 + .02, -.1), (x1, y1 + .02, -d - .4), (x0, y0 + .1, -d - .4), (x0, y0, -.1), (x0, y0, -d - .4)],
                      [[0, 1, 2, 3] if s < 0 else [3, 2, 1, 0], [4, 0, 3, 5] if s < 0 else [5, 3, 0, 4]], tiles[r % 2])
        p.add([(-w / 2 + .1, h, -d), (w / 2 - .1, h, -d), (0, ridge, -d)], [[1, 0, 2]], wall_d)
        # What it is.
        sy = top - (1.15 if shape != "flat" else .95) if shape != "arch" else top - .95
        sw = w * (.58 if shape in ("step", "arch", "gable") else .84)
        if shape == "gable":
            sy = top - 1.75
        p.box(trim, (sw + .24, size * 1.35 + .24, .12), (0, sy, .1), bevel=.04)
        p.box(sign_bg, (sw, size * 1.35, .1), (0, sy, .15), bevel=.03)
        word(p, ink, sign, size, (0, sy, .22), wide=sw - .4)
        # Doors and windows.
        f = .06
        base = .32 if porch_on else 0
        if not doorway:
            door(p, (0, base, f), key=dkey, frame=trim)
        for s in (-1, 1):
            window(p, (s * w * .32, base + 1.6, f), 1.25, 1.5, trim, shut=shut if w > 8.5 else None)
            if two:
                window(p, (s * w * .28, min(4.95, h + .3), f), 1.0, 1.15, trim, shut=shut)
        if porch_on:
            porch(p, w, tiles=tiles, n=posts)
        hit = Part("Hit")
        if doorway:
            for s in (-1, 1):
                hit.box("plank", ((w - dw) / 2, top, .4), (s * (w + dw) / 4, top / 2, -.1), bevel=0)
                hit.box("plank", (.3, h, d), (s * (w / 2 - .15), h / 2, -d / 2), bevel=0)
            hit.box("plank", (dw, top - 3.1, .4), (0, 3.1 + (top - 3.1) / 2, -.1), bevel=0)
            hit.box("plank", (w, h, .3), (0, h / 2, -d), bevel=0)
            hit.box("plank", (w, .3, d), (0, h - .1, -d / 2), bevel=0)
            hit.box("plank", (w, .32, d), (0, .16, -d / 2), bevel=0)
        else:
            hit.box("plank", (w, max(h, 3), d), (0, max(h, 3) / 2, -d / 2), bevel=0)
            hit.box("plank", (w, top, .3), (0, top / 2, -.1), bevel=0)
        if porch_on:
            hit.box("plank", (w, .32, 2.3), (0, .16, 1.15), bevel=0)
            for i in range(posts):
                hit.box("plank", (.24, 3.2, .24), (-w / 2 + .18 + (w - .36) * i / (posts - 1), 1.6, 2.1), bevel=0)
            hit.add([(-w / 2, 4.2, 0), (w / 2, 4.2, 0), (w / 2, 3.35, 2.6), (-w / 2, 3.35, 2.6)], [[0, 3, 2, 1]], "plank")
        parts = [p, hit]
        if doorway:
            parts.append(saloon_inside(w, d, h))
        return parts
    BUILDERS[name] = fn


def saloon_inside(w, d, h):
    """A plank floor, a long bar with a block of salt on it, shelves of cider, stools, a lamp."""
    p = Part("Inside", sharp=34)
    rng = random.Random(9)
    n = int(d / .4)
    for i in range(n):
        p.box(rng.choice(["wood", "wood_d", "wood"]), (w - .4, .06, d / n - .02), (0, .3, -(i + .5) * d / n), bevel=0)
    for s in (-1, 1):
        for k in range(int(d / .5)):
            p.box("wood" if k % 3 else "wood_l", (.05, h - .2, .47), (s * (w / 2 - .22), h / 2, -.3 - k * .5), bevel=0)
    for k in range(int(w / .5) - 1):
        p.box("wood" if k % 4 else "wood_l", (.47, h - .2, .05), (-w / 2 + .5 + k * .5, h / 2, -d + .2), bevel=0)
    p.box("wood_dd", (w - .3, .08, d - .2), (0, h - .3, -d / 2), bevel=0)
    # The bar.
    bz = -d + 2.4
    p.box("brick", (w * .62, 1.15, .7), (-.6, .3 + .575, bz), bevel=.04)
    for k in range(6):
        p.box("red_d", (w * .62 / 6 - .16, .8, .05), (-.6 - w * .31 + w * .62 * (k + .5) / 6, .85, bz + .36), bevel=.03)
    p.box("wood_l", (w * .62 + .3, .12, 1.0), (-.6, 1.5, bz + .05), bevel=.05)
    p.tube("gold", [(-.6 - w * .3, .55, bz + .55), (-.6 + w * .3, .55, bz + .55)], .05, 7, 1)
    # Behind it: shelves and what is on them.
    for y in (1.5, 2.25, 3.0):
        p.box("wood_dd", (w * .56, .08, .4), (-.6, y, -d + .42), bevel=.02)
        for k in range(11):
            x = -.6 - w * .26 + w * .52 * k / 10
            c = ["orange", "crust", "leaf_d", "cherry", "gold"][rng.randrange(5)]
            if rng.random() < .8:
                p.lathe(c, [(.0, 0), (.1, 0), (.105, .28), (.04, .4), (.04, .5), (.055, .5), (.055, .54), (0, .54)], 9, (x, y + .04, -d + .42))
    p.box("gold", (2.0, 1.2, .08), (-.6, 4.1, -d + .27), bevel=.04)
    p.box("water_l", (1.76, .96, .06), (-.6, 4.1, -d + .3), bevel=.02)
    for k in range(4):
        x = -.6 - w * .22 + w * .44 * k / 3
        p.lathe("wood_dd", [(.2, 0), (.06, .06), (.05, .62), (.18, .66)], 10, (x, .33, bz + 1.15))
        p.lathe("red", [(.24, 0), (.26, .06), (.2, .13), (0, .14)], 12, (x, .97, bz + 1.15))
    # The salt.
    p.box("white", (.42, .4, .42), (1.35, 1.76, bz + .1), (0, 20, 0), bevel=.08, seg=2)
    p.rock("cream", (.3, .16, .3), (1.33, 1.95, bz + .12), seed=4)
    p.disc("iron", .34, .04, (1.35, 1.555, bz + .1))
    # A table for two and a lamp over it.
    p.lathe("wood_l", [(.35, 0), (.08, .1), (.07, .85), (.7, .88), (.72, .95), (0, .96)], 16, (w * .3, .33, -2.6))
    for s in (-1, 1):
        p.lathe("wood", [(.2, 0), (.16, .5), (.24, .52), (.24, .58), (0, .59)], 10, (w * .3 + s * 1.0, .33, -2.6 + .3 * s))
    p.lathe("crust", [(.0, 0), (.1, 0), (.1, .24), (0, .24)], 10, (w * .3, 1.29, -2.7))
    p.tube("iron_d", [(0, h - .3, -d * .5), (0, 3.5, -d * .5)], .025, 5, 1)
    p.ring("wood_d", .8, .07, (0, 3.4, -d * .5), seg=18)
    for k in range(6):
        a = math.tau * k / 6
        p.tube("iron_d", [(0, 3.9, -d * .5), (math.sin(a) * .8, 3.42, -d * .5 + math.cos(a) * .8)], .015, 4, 1)
        p.lathe("lamp", [(0, 0), (.08, .02), (.09, .12), (0, .2)], 8, (math.sin(a) * .8, 3.45, -d * .5 + math.cos(a) * .8))
    return p


house("ap_saloon", 11.0, 9.0, 4.9, 7.6, "rose", "brick", "cream", "SALT & CIDER", "red_d", "gold_l", "step", seed=3, doorway=True, shut="mint_d")
house("ap_sheriff", 8.0, 6.5, 4.3, 6.0, "plank", "plank_d", "white", "SHERIFF", "denim", "white", "flat", ("denim", "blue_d"), dkey="denim", seed=4, two=False, size=.9)
house("ap_store", 9.4, 7.5, 4.7, 7.2, "mint", "mint_d", "cream", "FEED & HATS", "gold", "wood_dd", "arch", ("wood_d", "wood_dd"), shut="orange_d", dkey="orange_d", seed=5)
house("ap_bank", 8.6, 7.0, 5.0, 7.4, "brick", "red_d", "plank_l", "BANK", "cream", "brick", "flat", ("iron", "iron_d"), dkey="wood_d", seed=6, size=1.1)
house("ap_pies", 8.8, 7.0, 4.6, 7.3, "sun_l", "sand_d", "red", "PIES", "white", "red", "gable", ("orange_d", "red_d"), shut="red", dkey="red", seed=7, size=1.15)
house("ap_hotel", 9.0, 7.5, 5.0, 7.8, "sky", "denim", "white", "HAY HOTEL", "violet_d", "gold_l", "step", ("violet_d", "violet"), shut="violet", dkey="violet", seed=8, size=.95)


@model("ap_batwing")
def _():
    """One swing door of the saloon: 1.1 wide from its hinge at the origin toward +x, .7 to 2.1 high."""
    p = Part("Door")
    p.box("red", (.12, 1.5, .09), (.06, 1.45, 0), bevel=.02)
    p.box("red", (.12, 1.2, .09), (1.04, 1.32, 0), bevel=.02)
    p.beam("red", (.05, 2.15, 0), (1.06, 1.9, 0), .14, .09)
    p.box("red", (1.0, .14, .09), (.55, .77, 0), bevel=.02)
    for k in range(7):
        p.box("rose", (.92, .1, .05), (.55, .93 + k * .15, 0), (28, 0, 0), bevel=0)
    return [p]


@model("ap_clock")
def _():
    """The clock tower: 4.4 square, 15 high, four faces. Hands_0..3: Hour and Minute, their pivots on
    the face, pointing up. Bell: hung from its pivot."""
    p = Part("Tower", sharp=32)
    rng = random.Random(2)
    for i in range(4):
        q = Part("t")
        boards(q, "cream", "plank_l", 4.0, 9.4, (0, .6, 2.0), 0, .42, rng)
        q.box("red_d", (.44, 9.6, .3), (-1.98, 5.3, 2.02), bevel=.05)
        q.box("red_d", (4.4, .4, .36), (0, 6.3, 2.06), bevel=.05)
        if i == 0:
            door(q, (0, .6, 2.08), 1.6, 2.8, "red_d", "wood_d")
        else:
            window(q, (0, 2.6, 2.08), 1.1, 1.7, "red_d")
        window(q, (0, 5.0, 2.08), .9, 1.1, "red_d", sill=False)
        # The clock.
        q.lathe("red_d", [(0, 0), (1.62, 0), (1.62, .22), (1.42, .3), (1.42, .2), (0, .2)], 30, (0, 8.3, 2.02), (90, 0, 0))
        q.lathe("white", [(0, 0), (1.42, 0), (1.42, .02), (0, .02)], 30, (0, 8.3, 2.21), (90, 0, 0))
        for k in range(12):
            a = math.tau * k / 12
            q.box("wood_dd", (.09 if k % 3 else .14, .2 if k % 3 else .32, .03), (math.sin(a) * 1.18, 8.3 + math.cos(a) * 1.18, 2.25), (0, 0, -math.degrees(a)), bevel=0)
        # The belfry's arch.
        q.box("wood_d", (.34, 2.4, .34), (-1.75, 11.4, 1.75), bevel=.05)
        q.tube("wood_d", [(-1.75, 11.7, 1.75), (-1.1, 12.3, 1.75), (0, 12.55, 1.75), (1.1, 12.3, 1.75), (1.75, 11.7, 1.75)], .12, 6, 2)
        q.box("plank_l", (3.3, .1, .1), (0, 11.0, 1.75), bevel=.02)
        for k in range(7):
            q.box("plank_l", (.08, .75, .08), (-1.35 + k * .45, 10.6, 1.75), bevel=0)
        p.add(q.v, q.f, [q.mats[m] for m in q.m], xf(rot=(0, 90 * i, 0)))
    p.box("stone", (4.8, .7, 4.8), (0, .3, 0), bevel=.08)
    p.box("red_d", (4.9, .4, 4.9), (0, 10.15, 0), bevel=.08)
    p.box("plank_d", (4.2, .1, 4.2), (0, 10.36, 0), bevel=0)
    p.box("red_d", (4.7, .3, 4.7), (0, 12.75, 0), bevel=.07)
    # The hat on it.
    for r in range(5):
        a, b = 1 - r / 5, 1 - (r + 1) / 5
        y0, y1 = 12.9 + 2.6 * (r / 5) ** 1.15, 12.9 + 2.6 * ((r + 1) / 5) ** 1.15
        w0, w1 = 2.65 * a + .1, 2.65 * b + .02
        p.add([(sx * w0, y0, sz * w0) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))] + [(sx * w1, y1 + .1, sz * w1) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))],
              [[0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]], ["denim", "blue_d"][r % 2])
    p.tube("gold", [(0, 15.3, 0), (0, 16.6, 0)], .05, 6, 1)
    apple(p, (0, 16.7, 0), .34)
    out = [p]
    for i in range(4):
        a = math.tau * i / 4
        n = Vector((math.sin(a), 0, math.cos(a)))
        s = Vector((math.cos(a), 0, -math.sin(a)))
        c = Vector((0, 8.3, 0)) + n * 2.28
        for nm, L, w in (("Hour", .72, .15), ("Minute", 1.08, .1)):
            q = Part("%s_%d" % (nm, i), pivot=c)
            off = n * (.0 if nm == "Hour" else .04)
            q.plate("night_d" if nm == "Hour" else "red", [(-w / 2, -.16), (w / 2, -.16), (w * .7, L * .7), (0, L), (-w * .7, L * .7)], .04, bevel=.01,
                    M=Matrix.Translation(c + off) @ xf(rot=(0, math.degrees(a), 0)))
            out.append(q)
    b = Part("Bell", pivot=(0, 12.4, 0))
    b.lathe("gold", [(.62, 0), (.6, .1), (.44, .35), (.36, .8), (.2, 1.0), (0, 1.04)], 18, (0, 11.25, 0))
    b.lathe("gold_d", [(.5, .02), (.36, .5), (0, .6)], 12, (0, 11.24, 0))
    b.ball("gold_d", .13, (0, 11.2, 0))
    b.tube("iron_d", [(0, 12.25, 0), (0, 12.6, 0)], .06, 6, 1)
    out.append(b)
    hit = Part("Hit")
    hit.box("plank", (4.6, 12, 4.6), (0, 6, 0), bevel=0)
    out.append(hit)
    return out


@model("ap_station")
def _():
    """The station: a platform 28 x 6 x .9 at the tracks (its edge on z 0, facing +z), the house behind
    it 11 wide, and the roof over both. Steps off the back at -z and down both ends."""
    p = Part("Station", sharp=32)
    rng = random.Random(12)
    W, D, Y = 28.0, 6.0, .9
    n = 70
    for i in range(n):
        p.box(rng.choice(["plank", "plank", "plank_l", "plank_d"]), (W / n - .02, .1, D), (-W / 2 + (i + .5) * W / n, Y - .05, -D / 2), bevel=0)
    p.box("wood_dd", (W, .24, .14), (0, Y - .16, -.1), bevel=.02)
    p.box("white", (W, .02, .22), (0, Y + .006, -.22), bevel=0)
    for i in range(15):
        x = -W / 2 + .3 + (W - .6) * i / 14
        for z in (-.25, -D + .25):
            p.box("wood_d", (.26, Y - .1, .26), (x, (Y - .1) / 2, z), bevel=.03)
    p.box("wood_dd", (W - .3, Y - .15, D - .8), (0, (Y - .15) / 2, -D / 2), bevel=0)
    # The house, its middle 1.6 back from the edge of the platform's back.
    w, d, h, z0 = 11.0, 5.0, 3.5, -3.3
    boards(p, "sun_l", "cream", w, h, (0, Y, z0), 0, rng=rng)
    boards(p, "sun_l", "cream", w, h, (0, Y, z0 - d), 180, rng=rng)
    for s in (-1, 1):
        boards(p, "sun_l", "cream", d, h, (s * w / 2, Y, z0 - d / 2), 90 * s, rng=rng)
        for z in (z0, z0 - d):
            p.box("red", (.3, h, .3), (s * w / 2, Y + h / 2, z), bevel=.04)
    door(p, (3.2, Y, z0 + .06), 1.5, 2.7, "red", "white")
    # What the town sees of it: three windows, and its name.
    for x in (-3.4, 0, 3.4):
        window(p, (x, Y + 1.7, z0 - d - .06), 1.3, 1.5, "white", shut="red", rot=180)
    for s in (-1, 1):
        window(p, (s * (w / 2 + .05), Y + 1.7, z0 - d / 2), 1.3, 1.5, "white", rot=90 * s)
    # The ticket window, and the wide one of the lost and found.
    window(p, (.4, Y + 1.75, z0 + .06), 1.4, 1.3, "white", lit=True)
    p.box("wood_l", (1.9, .12, .55), (.4, Y + 1.0, z0 + .28), bevel=.03)
    word(p, "wood_dd", "TICKETS", .34, (.4, Y + 2.75, z0 + .14))
    p.box("wood_dd", (4.0, 2.3, .1), (-3.2, Y + 1.55, z0 + .04), bevel=0)
    p.box("white", (4.3, .16, .26), (-3.2, Y + 2.75, z0 + .1), bevel=.03)
    for s in (-1, 1):
        p.box("white", (.16, 2.5, .26), (-3.2 + s * 2.07, Y + 1.55, z0 + .1), bevel=.03)
    for k in range(3):
        p.box("wood_l", (4.0, .07, .5), (-3.2, Y + .55 + k * .75, z0 + .24), bevel=.02)
    p.box("gold", (3.0, .5, .08), (-3.2, Y + 3.08, z0 + .14), bevel=.03)
    word(p, "wood_dd", "LOST AND FOUND", .33, (-3.2, Y + 3.08, z0 + .2), wide=2.8)
    # Posts and the big roof.
    R = Y + h
    for i in range(6):
        x = -W / 2 + 1.2 + (W - 2.4) * i / 5
        if abs(x) > 1.0:
            p.beam("red", (x, Y, -.75), (x, R + .1, -.75), .22, bevel=.04)
            for s in (-1, 1):
                p.beam("red", (x, R - .75, -.75), (x + s * .7, R, -.75), .11)
    p.beam("white", (-W / 2, R + .1, -.75), (W / 2, R + .1, -.75), .2, .3)
    p.beam("white", (-W / 2, R + .1, z0 - d - .5), (W / 2, R + .1, z0 - d - .5), .2, .3)
    rz = z0 - 1.6
    for side, z1 in ((1, .7), (-1, z0 - d - 1.1)):
        rows = 7
        for r in range(rows):
            t0, t1 = r / rows, min(1.0, (r + 1.12) / rows)
            m = 40
            for j in range(m):
                x = -W / 2 - .3 + (W + .6) * (j + .5) / m
                a = (x, R + .22 + 1.9 * t0 + .05, z1 + (rz - z1) * t0)
                b = (x, R + .22 + 1.9 * t1, z1 + (rz - z1) * t1)
                p.beam(["denim", "blue_d", "denim"][(j * 5 + r) % 3], a, b, (W + .6) / m - .02, .06, 0)
        p.add([(-W / 2 - .3, R + .2, z1), (W / 2 + .3, R + .2, z1), (W / 2 + .3, R + 2.1, rz), (-W / 2 - .3, R + 2.1, rz)], [[0, 3, 2, 1] if side > 0 else [0, 1, 2, 3]], "wood_l")
    p.beam("red", (-W / 2 - .3, R + 2.2, rz), (W / 2 + .3, R + 2.2, rz), .24)
    for s in (-1, 1):
        for e in (0, .06):
            v = [(s * (W / 2 + .1) - s * e, R + .2, .5), (s * (W / 2 + .1) - s * e, R + .2, z0 - d - .9), (s * (W / 2 + .1) - s * e, R + 2.05, rz)]
            p.add(v, [[0, 1, 2] if (s > 0) == (e == 0) else [2, 1, 0]], "cream")
    # The board on the roof, both ways.
    for sgn, z, yaw in ((1, .45, 0), (-1, .25, 180)):
        p.box("white", (9.4, 1.5, .08), (0, R + 1.55, z), bevel=.03)
        word(p, "red", "APPLELOOSA", 1.25, (0, R + 1.52, z + .07 * sgn), (0, yaw, 0), wide=8.6)
    for s in (-1, 1):
        p.beam("red", (s * 4.4, R + .3, .35), (s * 4.4, R + 2.4, .35), .16)
        apple(p, (s * 4.4, R + 2.55, .35), .24)
    # Steps.
    for i in range(3):
        for s in (-1, 1):
            p.box("plank" if i % 2 else "plank_l", (.45, .16, 3.0), (s * (W / 2 + .2 + i * .42), Y - .24 - i * .28, -D / 2), bevel=.03)
        for s in (-1, 1):
            p.box("plank" if i % 2 else "plank_l", (4.0, .16, .45), (s * 9.5, Y - .24 - i * .28, -D - .2 - i * .42), bevel=.03)
    hit = Part("Hit")
    hit.box("plank", (W, Y, D), (0, Y / 2, -D / 2), bevel=0)
    hit.box("plank", (w, h + Y, d), (0, (h + Y) / 2, z0 - d / 2), bevel=0)
    for s in (-1, 1):
        hit.add([(s * W / 2, Y, -1.4), (s * W / 2, Y, -4.6), (s * (W / 2 + 1.6), 0, -4.6), (s * (W / 2 + 1.6), 0, -1.4)], [[0, 1, 2, 3]], "plank")
        hit.add([(s * 9.5 - 2, Y, -D), (s * 9.5 + 2, Y, -D), (s * 9.5 + 2, 0, -D - 1.6), (s * 9.5 - 2, 0, -D - 1.6)], [[0, 1, 2, 3]], "plank")
    for i in range(6):
        x = -W / 2 + 1.2 + (W - 2.4) * i / 5
        if abs(x) > 1.0:
            hit.box("plank", (.26, h, .26), (x, Y + h / 2, -.75), bevel=0)
    return [p, hit]


# --- the railway ---------------------------------------------------------------------------

@model("ap_track")
def _():
    """6 m of track along x, its middle the origin: ten sleepers in a bed of stones, two rails."""
    p = Part("Track", sharp=30)
    rng = random.Random(3)
    bed = []
    for x in (-3.0, 3.0):
        bed += [(x, -.12, -1.9), (x, .1, -1.35), (x, .1, 1.35), (x, -.12, 1.9)]
    p.add(bed, [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6]], ["dirt_d", "stone_d", "dirt_d"])
    for i in range(10):
        x = -2.7 + i * .6
        p.box(rng.choice(["wood_dd", "wood_d", "bark_d"]), (.26, .14, 2.5), (x, .13, rng.uniform(-.04, .04)), (0, rng.uniform(-2, 2), 0), bevel=.025)
    for s in (-1, 1):
        p.box("iron_d", (6.0, .05, .2), (0, .2, s * .8), bevel=0)
        p.box("steel", (6.0, .1, .08), (0, .255, s * .8), bevel=0)
    for k in range(9):
        p.rock("stone", (.2, .13, .17), (rng.uniform(-2.8, 2.8), .1, rng.choice([-1, 1]) * rng.uniform(1.35, 1.7)), seed=k, n=8)
    return [p]


def rail_wheels(p, xs, r=.42, key="iron_d", hub="iron"):
    for x in xs:
        for s in (-1, 1):
            p.lathe(key, [(0, 0), (r, 0), (r, .05), (r - .07, .07), (r - .07, .12), (.12, .13), (.1, .2), (0, .2)], 16, (x, .3 + r, s * .74), (90 * s, 0, 0))
        p.tube(hub, [(x, .3 + r, -.8), (x, .3 + r, .8)], .06, 6, 1)


def bogies(p, L, key="iron_d"):
    for s in (-1, 1):
        c = s * (L / 2 - 1.5)
        rail_wheels(p, (c - .6, c + .6), .4)
        for z in (-1, 1):
            p.beam(key, (c - 1.0, .72, z * .98), (c + 1.0, .72, z * .98), .2, .12)
            for x in (-.6, .6):
                p.box("iron", (.26, .3, .14), (c + x, .72, z * 1.02), bevel=.03)
    p.box("iron_d", (L - .3, .22, .5), (0, .98, 0), bevel=.03)
    for s in (-1, 1):
        p.tube("iron", [(s * (L / 2 - .1), .85, 0), (s * (L / 2 + .75), .85, 0)], .08, 7, 1)
        p.box("iron_d", (.26, .24, .26), (s * (L / 2 + .7), .85, 0), bevel=.04)


def sunface(p, at, r, rot=(0, 0, 0), ground="sun"):
    """Sunny Acres' sun: it smiles."""
    M = xf(at, rot)
    pts = []
    for i in range(24):
        a = math.tau * i / 24
        q = r * (1.0 if i % 2 else .74)
        pts.append((math.sin(a) * q, math.cos(a) * q))
    p.plate("sun_d", pts, .04, bevel=.01, M=M)
    p.disc(ground, r * .66, .06, M=M @ xf((0, 0, .0), (90, 0, 0)), seg=24)
    for s in (-1, 1):
        p.lathe("wood_dd", [(0, 0), (r * .08, 0), (r * .08, .02), (0, .02)], 10, M=M @ xf((s * r * .22, r * .14, .055), (90, 0, 0), (1, 1, 1.5)))
        p.lathe("rose", [(0, 0), (r * .1, 0), (r * .1, .02), (0, .02)], 10, M=M @ xf((s * r * .4, -r * .06, .055), (90, 0, 0)))
    m = [(math.sin(a) * r * .36, -math.cos(a) * r * .36 + r * .04, .075) for a in [math.radians(x) for x in (-62, -40, -20, 0, 20, 40, 62)]]
    q = Part("t")
    q.tube("wood_dd", m, r * .035, 5, 2)
    p.add(q.v, q.f, "wood_dd", M)


def car_shell(p, L, slat, slat_d, trim, y0=1.15, h=2.3, w=2.8, door=2.2, gap=.12, only=None):
    """Slatted sides with daylight between them, a door's place in the middle of each side."""
    rng = random.Random(int(L * 7 + h * 3))
    rows = int(h / .36)
    for s in (-1, 1):
        for a, b in ((-L / 2, -door / 2), (door / 2, L / 2)):
            for r in range(rows):
                p.box(rng.choice([slat, slat, slat_d]), (b - a, h / rows - gap, .07), ((a + b) / 2, y0 + (r + .5) * h / rows, s * w / 2), bevel=.015)
            for x in (a + .07, (a + b) / 2, b - .07):
                p.box(trim, (.15, h, .14), (x, y0 + h / 2, s * w / 2), bevel=.02)
        p.box(trim, (L, .16, .18), (0, y0 + .06, s * w / 2), bevel=.02)
        p.box(trim, (L, .16, .18), (0, y0 + h - .04, s * w / 2), bevel=.02)
        # The door's rail.
        p.box("iron_d", (door * 2.1, .07, .1), (door * .5, y0 + h + .06, s * (w / 2 + .12)), bevel=0)
    for s in (-1, 1):
        for r in range(rows):
            p.box(rng.choice([slat, slat, slat_d]), (.07, h / rows - gap, w - .1), (s * L / 2, y0 + (r + .5) * h / rows, 0), bevel=.015)
        for z in (-w / 2, 0, w / 2):
            p.box(trim, (.15, h, .15), (s * L / 2, y0 + h / 2, z), bevel=.02)
    p.box("wood_d", (L, .14, w), (0, y0 - .02, 0), bevel=.02)


def car_roof(p, L, key, key_d, walk="plank", y=3.5, w=3.0):
    """A low arched roof, boards along its middle to run on: its top at y + .3."""
    n = 8
    prof = []
    for i in range(n + 1):
        a = -1 + 2 * i / n
        prof.append((a * w / 2, y + .24 * (1 - a * a)))
    for i in range(n):
        (z0, y0), (z1, y1) = prof[i], prof[i + 1]
        x = L / 2 + .12
        p.add([(-x, y0, z0), (x, y0, z0), (x, y1, z1), (-x, y1, z1), (-x, y0 - .08, z0), (x, y0 - .08, z0), (x, y1 - .08, z1), (-x, y1 - .08, z1)],
              [[0, 3, 2, 1], [4, 5, 6, 7], [0, 4, 7, 3], [1, 2, 6, 5]], [key if i % 2 else key_d] * 4)
    for z, yy in ((-w / 2, y - .04), (w / 2, y - .04)):
        p.box(key_d, (L + .24, .14, .08), (0, yy, z), bevel=.02)
    for k in range(3):
        p.box(walk if k != 1 else "plank_l", (L + .5, .07, .36), (0, y + .28, (k - 1) * .4), bevel=.015)
    for i in range(6):
        p.box("plank_d", (.1, .06, 1.3), (-L / 2 + .5 + (L - 1) * i / 5, y + .235, 0), bevel=0)


def car_hit(L, top, w=3.0):
    hit = Part("Hit")
    hit.box("plank", (L + .4, .4, 1.9), (0, top - .2, 0), bevel=0)
    hit.box("plank", (L + .2, .4, w), (0, top - .3, 0), bevel=0)
    return hit


def stock_car(name, L=8.4, opened=False):
    def fn():
        p = Part("Car", sharp=34)
        car_shell(p, L, "sun", "sun_l", "white")
        car_roof(p, L, "white", "cream")
        bogies(p, L)
        sunface(p, (-2.75, 2.3, 1.5), .72)
        sunface(p, (2.75, 2.3, -1.5), .72, (0, 180, 0))
        p.box("white", (2.0, .5, .05), (2.9, 1.62, 1.46), bevel=.02)
        word(p, "red", "SUNNY ACRES", .3, (2.9, 1.62, 1.49), wide=1.8, depth=.03)
        p.box("white", (2.0, .5, .05), (-2.9, 1.62, -1.46), bevel=.02)
        word(p, "red", "SUNNY ACRES", .3, (-2.9, 1.62, -1.49), (0, 180, 0), wide=1.8, depth=.03)
        for k in range(14):
            q = random.Random(k)
            p.tube("straw", [(q.uniform(-L / 2, L / 2), 1.2, q.uniform(-1.3, 1.3)) for _ in range(3)], .02, 4, 1)
        parts = [p, car_hit(L, 3.82)]
        for s, nm in ((1, "Door"), (-1, "Far")):
            dr = Part(nm, pivot=(0, 1.15, s * 1.5))
            for r in range(6):
                dr.box("sun_l" if r % 2 else "sun", (2.2, .27, .07), (0, 1.15 + .19 + r * .383, s * 1.5), bevel=.015)
            for x in (-1.05, 1.05):
                dr.box("red", (.15, 2.3, .13), (x, 2.3, s * 1.52), bevel=.02)
            dr.beam("red", (-1.0, 1.25, s * 1.55), (1.0, 3.35, s * 1.55), .13, .08)
            dr.box("iron", (.3, .14, .12), (-.9, 2.2, s * 1.6), bevel=.03)
            parts.append(dr)
        return parts
    BUILDERS[name] = fn


stock_car("ap_box")


@model("ap_flat")
def _():
    """A flat car (8.4 long, its deck at 1.15) heaped with luggage: every size of small suitcase, a
    label on each. Room to stand all along one side."""
    p = Part("Car", sharp=34)
    L = 8.4
    bogies(p, L)
    p.box("wood_d", (L, .2, 2.9), (0, 1.05, 0), bevel=.03)
    for i in range(24):
        p.box("plank" if i % 3 else "plank_d", (L / 24 - .02, .05, 2.9), (-L / 2 + (i + .5) * L / 24, 1.165, 0), bevel=0)
    rng = random.Random(8)
    hues = ["pink", "sky", "violet", "teal", "red", "orange", "leaf", "crust", "blue", "rose", "mint"]
    y0 = 1.19
    for row, (n, y) in enumerate(((9, 0), (8, .52), (6, 1.0))):
        for i in range(n):
            for z in ((-.95, -.35) if row < 2 else (-.65,)):
                w, h, d = rng.uniform(.6, .82), rng.uniform(.42, .5), rng.uniform(.4, .52)
                case(p, rng.choice(hues), (w, h, d), (-3.4 + row * .35 + i * .86 + rng.uniform(-.05, .05), y0 + y + h / 2, z), rng.uniform(-9, 9), rng)
    for x in (-2.6, 0, 2.6):
        p.tube("straw_d", [(x, 1.2, -1.42), (x, 2.0, -1.3), (x, 2.75, -.7), (x, 2.0, -.03), (x, 1.2, .12)], .035, 5, 3)
    hit = Part("Hit")
    hit.box("plank", (L, .3, 2.9), (0, 1.03, 0), bevel=0)
    hit.box("plank", (L - .6, 1.45, 1.35), (0, 1.9, -.68), bevel=0)
    return [p, hit]


def case(p, key, s, at, yaw, rng):
    w, h, d = s
    M = xf(at, (0, yaw, 0))
    q = Part("t")
    q.box(key, (w, h, d), bevel=.05)
    for x in (-1, 1):
        q.box("wood_dd", (.07, h + .015, d + .015), (x * w * .3, 0, 0), bevel=.01)
        q.box("gold", (.09, .07, .02), (x * w * .3, h * .18, d / 2 + .012), bevel=0)
    q.tube("wood_dd", [(-.1, h / 2, 0), (-.08, h / 2 + .08, 0), (.08, h / 2 + .08, 0), (.1, h / 2, 0)], .02, 5, 2)
    q.box("gold_l", (.17, .22, .012), (rng.uniform(-.05, .05), -.02, d / 2 + .012), (0, 0, rng.uniform(-20, 20)), bevel=0)
    p.add(q.v, q.f, [q.mats[m] for m in q.m], M)


@model("ap_case")
def _():
    p = Part("Case")
    case(p, "tint", (.74, .5, .42), (0, .25, 0), 0, random.Random(2))
    return [p]


@model("ap_ramp")
def _():
    """A gangplank with cleats, 2.3 long and 1.2 wide, going up .62 toward +x; its low end at the origin."""
    p = Part("Ramp")
    a = math.degrees(math.atan2(.62, 2.15))
    for k in range(3):
        p.box("plank_d" if k == 1 else "plank", (2.26, .07, .385), (1.075, .29, -.4 + k * .4), (0, 0, a), bevel=.015)
    for k in range(5):
        x = .25 + k * .42
        p.box("wood_d", (.07, .05, 1.16), (x, x * .62 / 2.15 + .035, 0), (0, 0, a), bevel=.01)
    hit = Part("Hit")
    hit.box("plank", (2.26, .1, 1.2), (1.075, .275, 0), (0, 0, a), bevel=0)
    return [p, hit]


@model("ap_tank")
def _():
    """A tank car: a long drum to walk along (its top at 3.5), rainbow dried round the tap."""
    p = Part("Car", sharp=40)
    L = 8.4
    bogies(p, L)
    p.box("white", (L, .18, 2.5), (0, 1.06, 0), bevel=.03)
    M = xf((0, 2.3, 0), (0, 0, 90))
    p.lathe("sun", [(0, -4.0), (.7, -3.95), (1.08, -3.75), (1.18, -3.5), (1.18, -1.2), (1.18, -1.2), (1.18, 1.2), (1.18, 3.5), (1.08, 3.75), (.7, 3.95), (0, 4.0)], 22, M=M,
            keys=["white", "white", "sun_l", "sun", "sun", "white", "sun", "sun_l", "white", "white"])
    for x in (-3.0, -1.25, 1.25, 3.0):
        p.lathe("iron", [(1.185, -.07), (1.225, -.05), (1.225, .05), (1.185, .07)], 22, M=xf((x, 2.3, 0), (0, 0, 90)))
    for x in (-3.0, 3.0):
        p.box("iron_d", (.4, .5, 2.0), (x, 1.35, 0), bevel=.04)
    p.lathe("white", [(.5, 0), (.52, .32), (.4, .42), (0, .46)], 16, (0, 3.09, 0))
    for s in (-1, 1):
        for k in range(4):
            p.box("plank", (3.3, .06, .38), (s * 2.25, 3.5, -.63 + k * .42), bevel=.015)
        for x in (.9, 3.5):
            p.box("iron_d", (.14, .16, 1.6), (s * x, 3.41, 0), bevel=.015)
    sunface(p, (0, 2.35, 1.2), .66)
    sunface(p, (0, 2.35, -1.2), .66, (0, 180, 0))
    # The tap, and what has run from it.
    p.tube("iron", [(2.1, 1.3, .8), (2.1, 1.22, 1.3), (2.1, 1.0, 1.36)], .1, 8, 2)
    p.ring("red", .17, .035, (2.1, 1.5, 1.28), (90, 0, 0), seg=12)
    for k, c in enumerate(["red", "orange", "gold", "leaf", "sky", "violet"]):
        x = 1.88 + k * .085
        n = [.35, .5, .42, .62, .38, .46][k]
        p.tube(c, [(x, 1.13, 1.27), (x, 1.13 - n * .5, 1.285), (x, 1.13 - n, 1.28)], (.04, .055), 6, 1, .5)
    hit = Part("Hit")
    hit.box("plank", (8.1, .5, 1.9), (0, 3.28, 0), bevel=0)
    return [p, hit]


@model("ap_caboose")
def _():
    """The last car: a porch at its -x end with a ladder up to the roof, a lookout in the middle."""
    p = Part("Car", sharp=34)
    L = 7.2
    c = .7
    rng = random.Random(5)
    bogies(p, 8.4)
    p.box("wood_d", (8.4, .16, 2.8), (0, 1.07, 0), bevel=.03)
    for s in (-1, 1):
        boards(p, "red", "red_d", 5.9, 2.3, (c + .5, 1.15, s * 1.33), 0 if s > 0 else 180, .3, rng)
        for x in (-1.3, .9, 3.0):
            window(p, (c + .4 + x * .85, 2.45, s * 1.4), .8, .85, "white") if s > 0 else None
        if s < 0:
            q = Part("t")
            for x in (-1.3, .9, 3.0):
                window(q, (-(c + .4 + x * .85), 2.45, 1.4), .8, .85, "white")
            p.add(q.v, q.f, [q.mats[m] for m in q.m], xf(rot=(0, 180, 0)))
        boards(p, "red", "red_d", 2.7, 2.3, (c + .5 + s * 2.95, 1.15, 0), 90 * s, .3, rng)
        for z in (-1.35, 1.35):
            p.box("white", (.16, 2.3, .16), (c + .5 + s * 2.95, 2.3, z), bevel=.03)
    q = Part("t")
    door(q, (0, 1.15, 0), 1.1, 2.1, "red_d", "white")
    p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((c + .5 - 3.02, 0, 0), (0, -90, 0)))
    car_roof(p, 8.6, "white", "cream", y=3.45)
    # The porch rail (open in the middle), and the ladder.
    for s in (-1, 1):
        p.tube("iron_d", [(-4.1, 1.15, s * 1.3), (-4.1, 2.1, s * 1.3), (-4.1, 2.1, s * .55), (-4.1, 1.15, s * .55)], .05, 6, 1)
        p.tube("iron_d", [(-4.1, 2.1, s * 1.3), (-2.6, 2.1, s * 1.3)], .05, 6, 1)
        p.beam("white", (-4.1, 1.15, s * 1.3), (-4.1, 3.45, s * 1.3), .12)
        p.tube("iron", [(-4.32, .7, .95 + s * .24), (-4.32, 3.9, .95 + s * .24), (-3.9, 4.15, .95 + s * .24)], .04, 6, 2)
    for k in range(9):
        p.tube("iron", [(-4.32, .95 + k * .34, .72), (-4.32, .95 + k * .34, 1.18)], .03, 5, 1)
    # A lamp each side.
    for s in (-1, 1):
        p.lathe("red_d", [(.1, 0), (.12, .05), (.1, .3), (0, .36)], 10, (-4.2, 2.9, s * 1.42))
        p.ball("lamp", .11, (-4.24, 3.05, s * 1.42), seg=8, rings=6)
    hit = car_hit(8.4, 3.78)
    hit.box("plank", (8.4, .3, 2.8), (0, 1.02, 0), bevel=0)
    hit.box("plank", (6.0, 2.4, 2.7), (c + .5, 2.3, 0), bevel=0)
    return [p, hit]


def loco(name, body, body_d, trim, accent, sun=True):
    def fn():
        p = Part("Engine", sharp=40)
        L = 8.4
        # Frame, big wheels, cow guard.
        p.box(trim, (7.6, .24, 2.2), (-.2, 1.0, 0), bevel=.04)
        for x in (-2.6, -1.1):
            for s in (-1, 1):
                p.lathe(accent, [(0, 0), (.72, 0), (.72, .06), (.6, .1), (.56, .03), (.2, .03), (.18, .16), (0, .16)], 22, (x, 1.02, s * .78), (90 * s, 0, 0),
                        keys=["iron_d", "steel", accent, accent, "iron_d", accent, "gold"])
                for k in range(8):
                    a = math.tau * k / 8
                    p.beam(accent, (x, 1.02, s * .86), (x + math.sin(a) * .62, 1.02 + math.cos(a) * .62, s * .86), .08, .06)
        rail_wheels(p, (1.2, 2.3), .4, "iron_d")
        for s in (-1, 1):
            p.beam("steel", (-2.6, .85, s * 1.0), (1.6, .95, s * 1.0), .1, .06)
            p.lathe("gold", [(0, 0), (.24, 0), (.26, .06), (.26, .8), (.2, .86), (0, .86)], 14, (1.4, .95, s * 1.02), (0, 0, -90))
        for k in range(7):
            z = -1.1 + k * 2.2 / 6
            p.beam("gold" if k % 2 else accent, (3.65, 1.0, z * .8), (4.45 - abs(z) * .35, .4, z), .13, .1)
        p.beam("gold", (4.45, .42, 0), (4.05, .42, 1.1), .12)
        p.beam("gold", (4.45, .42, 0), (4.05, .42, -1.1), .12)
        # The boiler.
        M = xf((-1.2, 2.1, 0), (0, 0, -90))
        p.lathe(body, [(.0, 0), (.92, 0), (.92, 1.5), (.95, 1.5), (.95, 1.65), (.92, 1.65), (.92, 3.2), (.95, 3.2), (.95, 3.35), (.92, 3.35), (.92, 4.3), (1.0, 4.32), (1.0, 4.5), (.86, 4.62), (.0, 4.66)], 24, M=M,
                keys=[body, body, "gold", "gold", "gold", body, "gold", "gold", "gold", body_d, "gold", "gold", body_d, body_d])
        if sun:
            sunface(p, (3.5, 2.1, 0), .86, (0, 90, 0))
        else:
            p.plate(accent, heart_pts(.9), .08, (3.5, 2.1, 0), (0, 90, 0), .02)
        # Funnel, dome, bell, lamp.
        p.lathe(accent, [(.24, 0), (.2, .3), (.2, .75), (.42, 1.15), (.5, 1.2), (.5, 1.34), (.36, 1.38), (.33, 1.1), (0, 1.0)], 18, (2.55, 2.95, 0), keys=[accent, accent, body, "gold", "gold", "gold", "black", "black"])
        p.lathe("gold", [(.4, 0), (.42, .15), (.36, .5), (.2, .66), (0, .7)], 16, (.9, 2.95, 0))
        p.tube("gold", [(-.3, 2.9, -.3), (-.3, 3.5, -.3), (-.3, 3.6, 0), (-.3, 3.5, .3), (-.3, 2.9, .3)], .04, 6, 2)
        p.lathe("gold_d", [(.22, 0), (.2, .06), (.13, .2), (.1, .32), (0, .36)], 12, (-.3, 3.18, 0))
        p.box(accent, (.4, .46, .46), (3.1, 3.2, 0), bevel=.06)
        p.lathe("lamp", [(0, 0), (.18, .0), (.16, .06), (0, .09)], 14, (3.3, 3.2, 0), (0, 0, -90))
        # The cab.
        for s in (-1, 1):
            p.box(body, (2.1, 1.0, .1), (-2.75, 1.62, s * 1.22), bevel=.03)
            p.box(accent, (2.14, .14, .16), (-2.75, 2.15, s * 1.22), bevel=.03)
            for x in (-3.74, -1.76):
                p.box(body_d, (.14, 1.35, .14), (x, 2.8, s * 1.22), bevel=.03)
        p.box(body, (.1, 1.15, 2.4), (-1.74, 1.65, 0), bevel=.02)
        for r in range(6):
            a0, a1 = -1 + r / 3, -1 + (r + 1) / 3
            f = lambda a: 3.45 + .32 * (1 - a * a)
            p.add([(-4.05, f(a0), a0 * 1.5), (-1.35, f(a0), a0 * 1.5), (-1.35, f(a1), a1 * 1.5), (-4.05, f(a1), a1 * 1.5),
                   (-4.05, f(a0) - .1, a0 * 1.5), (-1.35, f(a0) - .1, a0 * 1.5), (-1.35, f(a1) - .1, a1 * 1.5), (-4.05, f(a1) - .1, a1 * 1.5)],
                  [[0, 3, 2, 1], [4, 5, 6, 7], [0, 4, 7, 3], [1, 2, 6, 5], [0, 1, 5, 4], [2, 3, 7, 6]], trim)
        p.tube("iron", [(-4.1, .85, 0), (-4.95, .85, 0)], .08, 7, 1)
        hit = Part("Hit")
        hit.box("plank", (8.0, 3.0, 2.6), (0, 1.9, 0), bevel=0)
        return [p, hit]
    BUILDERS[name] = fn


loco("ap_engine", "sun", "sun_d", "white", "red")
loco("ap_pinkie", "pink", "pink_d", "cream", "violet", sun=False)


@model("ap_tender")
def _():
    """Coal, 5.2 long."""
    p = Part("Car", sharp=34)
    rail_wheels(p, (-1.7, -.6, .6, 1.7), .4)
    p.box("tint", (5.0, 1.5, 2.5), (0, 1.85, 0), bevel=.08)
    p.box("tint_l", (5.2, .16, 2.7), (0, 2.6, 0), bevel=.04)
    p.box("tint_d", (5.2, .2, 2.6), (0, 1.0, 0), bevel=.04)
    for i in range(26):
        q = random.Random(i)
        p.rock("black" if i % 3 else "black_l", (.7, .5, .7), (q.uniform(-2.1, 2.1), 2.65 + q.uniform(0, .2), q.uniform(-.85, .85)), seed=i, n=9)
    p.tube("iron", [(-3.3, .85, 0), (3.0, .85, 0)], .08, 7, 1)
    hit = Part("Hit")
    hit.box("plank", (5.2, 1.9, 2.6), (0, 1.85, 0), bevel=0)
    return [p, hit]


@model("ap_coach")
def _():
    """The passenger carriage, 9.4 long: glassless windows, a lamp, benches face to face, its roof on.
    You sit on the +z side of it by the middle window."""
    p = Part("Car", sharp=34)
    L, w, y0 = 9.4, 2.9, 1.15
    bogies(p, 9.4)
    p.box("wood_d", (L, .16, w), (0, y0 - .08, 0), bevel=.03)
    for i in range(20):
        p.box("wood" if i % 3 else "wood_l", (L / 20 - .02, .04, w - .2), (-L / 2 + (i + .5) * L / 20, y0 + .01, 0), bevel=0)
    n = 5
    pitch = (L - .5) / n
    for s in (-1, 1):
        # Below and over the windows, both faces.
        for r, (h0, h1, k) in enumerate(((0, .28, "violet"), (.28, .62, "pink"), (.62, .96, "pink"))):
            p.box(k, (L, h1 - h0 - .02, .09), (0, y0 + (h0 + h1) / 2, s * w / 2), bevel=.02)
        p.box("wood_l", (L - .1, .94, .04), (0, y0 + .48, s * (w / 2 - .07)), bevel=0)
        p.box("cream", (L, .12, .26), (0, y0 + 1.0, s * w / 2), bevel=.03)
        p.box("pink", (L, .3, .1), (0, y0 + 2.28, s * w / 2), bevel=.02)
        p.box("wood_l", (L - .1, .3, .04), (0, y0 + 2.28, s * (w / 2 - .07)), bevel=0)
        p.box("cream", (L, .1, .16), (0, y0 + 2.1, s * w / 2), bevel=.02)
        for i in range(n + 1):
            x = -L / 2 + .25 + i * pitch
            p.box("cream", (.2, 1.2, .16), (x, y0 + 1.55, s * w / 2), bevel=.03)
        for i in range(n):
            x = -L / 2 + .25 + (i + .5) * pitch
            # Curtains, tied back.
            for e in (-1, 1):
                q = x + e * (pitch / 2 - .16)
                p.tube("violet_l", [(q, y0 + 2.08, s * (w / 2 - .1)), (q + e * .02, y0 + 1.75, s * (w / 2 - .12)), (q + e * .06, y0 + 1.42, s * (w / 2 - .1)), (q + e * .03, y0 + 1.1, s * (w / 2 - .1))], [.13, .12, .05, .09], 7, 2, .5)
        for x in (-2.6, 2.6):
            q = Part("t")
            q.plate("violet", heart_pts(.42), .05)
            p.add(q.v, q.f, "violet", xf((x, y0 + .5, s * (w / 2 + .06)), (0, 0 if s > 0 else 180, 0)))
    for s in (-1, 1):
        for z in (-1, 1):
            p.box("pink", (.09, 2.4, .85), (s * L / 2, y0 + 1.2, z * 1.0), bevel=.02)
        p.box("cream", (.12, .3, w), (s * L / 2, y0 + 2.3, 0), bevel=.02)
    car_roof(p, L, "violet", "violet_d", "violet_l", 3.62, 3.2)
    p.box("cream", (L - .1, .05, w - .1), (0, 3.56, 0), bevel=0)
    # Benches: back to back between the windows.
    for s in (-1, 1):
        for i in range(1, n):
            x = -L / 2 + .25 + i * pitch
            z = s * (w / 2 - .62)
            p.box("wood_d", (.12, 1.25, .95), (x, y0 + .65, z), bevel=.03)
            for e in (-1, 1):
                p.box("red", (.52, .16, .95), (x + e * .32, y0 + .5, z), bevel=.05, seg=2)
                p.box("red", (.1, .62, .9), (x + e * .1, y0 + .9, z), bevel=.04)
                p.box("wood_d", (.4, .42, .8), (x + e * .3, y0 + .22, z), bevel=.02)
    for x in (-2.3, 2.3):
        p.tube("gold", [(x, 3.55, 0), (x, 3.25, 0)], .025, 5, 1)
        p.lathe("lamp", [(0, 0), (.12, .04), (.14, .2), (.06, .3), (0, .3)], 10, (x, 2.97, 0))
    hit = Part("Hit")
    hit.box("plank", (L, 2.6, w), (0, 2.4, 0), bevel=0)
    return [p, hit]


@model("ap_handcar")
def _():
    """A handcar for two, 2.6 long, its deck at .85. Beam: the rocker, on its pivot, handles at both ends."""
    p = Part("Car", sharp=34)
    rail_wheels(p, (-.85, .85), .34, "red_d", "iron")
    for i in range(7):
        p.box("plank" if i % 2 else "plank_l", (2.6 / 7 - .02, .1, 1.9), (-1.3 + (i + .5) * 2.6 / 7, .8, 0), bevel=.015)
    for s in (-1, 1):
        p.beam("red", (-1.35, .68, s * .72), (1.35, .68, s * .72), .15)
        for x in (-.34, .34):
            p.beam("red", (x * 1.3, .85, s * .3), (x * .3, 1.75, s * .16), .1)
    p.lathe("gold", [(.09, -.24), (.12, -.2), (.12, .2), (.09, .24)], 10, (0, 1.72, 0), (90, 0, 0))
    for s in (-1, 1):
        p.lathe("lamp", [(0, 0), (.11, 0), (.12, .16), (0, .2)], 10, (1.32, .92, s * .7))
    b = Part("Beam", pivot=(0, 1.72, 0))
    b.beam("wood_d", (-1.0, 1.72, 0), (1.0, 1.72, 0), .13, .11)
    for s in (-1, 1):
        b.tube("steel", [(s * .98, 1.72, -.55), (s * .98, 1.72, .55)], .045, 7, 1)
        for z in (-1, 1):
            b.tube("red", [(s * .98, 1.72, z * .3), (s * .98, 1.72, z * .6)], .06, 8, 1)
    hit = Part("Hit")
    hit.box("plank", (2.6, .5, 1.9), (0, .6, 0), bevel=0)
    return [p, b, hit]


@model("ap_pole")
def _():
    p = Part("Pole")
    p.tube("wood_d", [(0, -.4, 0), (.04, 3.5, 0), (0, 7.4, 0)], (.16, .11), 8, 2)
    for y, w in ((6.9, 1.9), (6.35, 1.4)):
        p.box("wood_dd", (.13, .15, w), (0, y, 0), bevel=.02)
        for s in (-1, 1):
            for q in (.42, .2) if w > 1.5 else (.38,):
                p.lathe("mint", [(.05, 0), (.07, .05), (.04, .1), (.06, .15), (0, .18)], 8, (0, y + .07, s * w * q))
    return [p]


@model("ap_arm")
def _():
    """A gate over the line: a striped bar right across the car roofs, .5 over them (y 3.98 to 4.32), to
    jump. Lamps on its posts, seen from -x."""
    p = Part("Arm", sharp=34)
    for z in (-3.0, 3.0):
        p.beam("wood_d", (0, -.3, z), (0, 5.3, z), .34, bevel=.04)
        for x in (-1.5, 1.5):
            p.beam("wood_dd", (x, 0, z), (0, 3.2, z), .16)
        p.box("wood_dd", (.6, .16, .6), (0, 5.35, z), bevel=.04)
        p.lathe("red_d", [(.2, 0), (.24, .06), (.24, .4), (.12, .52), (0, .54)], 12, (0, 5.4, z))
        p.ball("lamp", .18, (-.16, 5.64, z), seg=9, rings=6)
    n = 9
    for i in range(n):
        p.box("white" if i % 2 else "red", (.3, .34, 6.0 / n), (0, 4.15, -3.0 + (i + .5) * 6.0 / n), bevel=.03)
    return [p]


@model("ap_crane")
def _():
    """A water crane: its post at +z, its spout swung in over the near half of the car roofs (z .15 to 3.2),
    too tall to jump. Turned round it covers the other half."""
    p = Part("Crane", sharp=38)
    p.lathe("red_d", [(.5, -.3), (.5, .2), (.3, .35), (.26, 3.9), (.36, 4.0), (.36, 4.2), (.24, 4.3), (.24, 5.0), (.3, 5.05), (.2, 5.35), (0, 5.4)], 14, (0, 0, 3.4))
    p.tube("red", [(0, 4.75, 3.4), (0, 4.8, 2.4), (0, 4.7, 1.2), (0, 4.4, .6), (0, 4.0, .5)], (.3, .24), 12, 3)
    p.lathe("iron_d", [(.24, 0), (.32, .02), (.32, .14), (.26, .2)], 14, (0, 3.92, .5))
    p.tube("water_l", [(0, 3.96, .5), (.04, 3.7, .52), (-.02, 3.5, .5)], (.1, .02), 8, 2)
    for z in (1.0, 1.9, 2.8):
        p.ring("gold", .29, .05, (0, 4.72 if z > 1.2 else 4.6, z), (90, 0, 0), seg=14)
    p.box("white", (.08, .9, 1.7), (-.32, 4.75, 1.75), bevel=.02)
    for k in range(3):
        p.box("red", (.09, .2, 1.72), (-.325, 4.45 + k * .3, 1.75), bevel=.01)
    p.ball("lamp", .2, (-.2, 5.5, 3.4), seg=9, rings=6)
    return [p]


# --- the desert -----------------------------------------------------------------------------

def mesa(name, seed, w, d, h, layers):
    """A table mountain, painted in bands: lofted rings of one wobbly outline."""
    def fn():
        p = Part("Mesa", sharp=28)
        rng = random.Random(seed)
        n = 22
        out = [1 + rng.uniform(-.16, .16) + .1 * math.sin(3 * math.tau * i / n + seed) for i in range(n)]
        rings, keys = [], []
        y = -1.0
        for k, (t, s, key) in enumerate(layers):
            rings.append((t * h if k else -1.0, s, key))
        verts, faces, ks = [], [], []
        for t, s, _ in rings:
            for i in range(n):
                a = math.tau * i / n
                q = out[i] * s * (1 + rng.uniform(-.02, .02))
                verts.append((math.sin(a) * w / 2 * q, t + (rng.uniform(-.02, .02) * h if 0 < t < h * .98 else 0), math.cos(a) * d / 2 * q))
        for j in range(len(rings) - 1):
            for i in range(n):
                m = (i + 1) % n
                faces.append([j * n + i, j * n + m, (j + 1) * n + m, (j + 1) * n + i])
                ks.append(rings[j][2])
        faces.append([(len(rings) - 1) * n + i for i in range(n)])
        ks.append(rings[-1][2])
        p.add(verts, faces, ks)
        for k in range(9):
            a = rng.uniform(0, math.tau)
            s = rng.uniform(.05, .11) * h
            p.rock("mesa_d" if k % 2 else "mesa", (s * 1.6, s, s * 1.4), (math.sin(a) * w * .56, s * .2, math.cos(a) * d * .56), seed=seed * 10 + k, n=12, top="mesa_l")
        hit = Part("Hit")
        hv = [(math.sin(math.tau * i / n) * w / 2 * out[i] * s, yy, math.cos(math.tau * i / n) * d / 2 * out[i] * s) for yy, s in ((-1, layers[0][1]), (h * .5, layers[len(layers) // 2][1])) for i in range(n)]
        hit.add(hv, [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)], "mesa")
        return [p, hit]
    BUILDERS[name] = fn


mesa("ap_mesa_a", 4, 30, 24, 22, [(0, 1.3, "dirt_d"), (.2, .98, "mesa"), (.38, .92, "mesa_l"), (.46, .93, "mesa"), (.62, .87, "mesa_d"), (.7, .89, "mesa"), (.88, .84, "mesa_c"), (.95, .85, "mesa_l"), (1.0, .8, "mesa_l")])
mesa("ap_mesa_b", 9, 13, 12, 26, [(0, 1.5, "dirt_d"), (.18, 1.0, "mesa"), (.35, .86, "mesa_d"), (.42, .9, "mesa"), (.6, .8, "mesa_l"), (.68, .84, "mesa"), (.85, .8, "mesa_c"), (.93, .86, "mesa_l"), (1.0, .78, "mesa_l")])
mesa("ap_mesa_c", 15, 44, 20, 14, [(0, 1.25, "dirt_d"), (.25, .98, "mesa"), (.5, .93, "mesa_c"), (.6, .94, "mesa"), (.8, .88, "mesa_d"), (.9, .9, "mesa_l"), (1.0, .86, "mesa_l")])


@model("ap_arch")
def _():
    """A rock arch over the railway, 12 wide inside, 9 high: the line comes out of the canyon under it."""
    p = Part("Arch", sharp=30)
    rng = random.Random(21)
    n = 13
    ks = ["mesa", "mesa_l", "mesa", "mesa_d", "mesa_c"]
    for i in range(n):
        a = math.pi * i / (n - 1)
        r = 7.6 + .7 * math.sin(i * 2.2)
        z, y = math.cos(a) * r * 1.0, math.sin(a) * r * 1.15 - .5
        s = 5.0 - 1.2 * math.sin(a) + rng.uniform(-.3, .3)
        p.rock(ks[i % 5], (6.0 + rng.uniform(-1, 1), s, s), (rng.uniform(-.5, .5), y, z), (rng.uniform(-14, 14), 0, 0), seed=40 + i, n=22, top="mesa_l", bevel=.04)
    for s in (-1, 1):
        for k in range(4):
            q = rng.uniform(1.6, 3.2)
            p.rock("mesa_d" if k % 2 else "mesa", (q * 1.3, q, q), (rng.uniform(-4, 4), .2, s * rng.uniform(9.5, 12)), seed=70 + k + 10 * s, n=14, top="mesa_l")
    return [p]


@model("ap_rock")
def _():
    p = Part("Rock", sharp=30)
    p.rock("mesa", (2.4, 1.7, 2.0), (0, .45, 0), seed=5, n=18, top="mesa_l")
    p.rock("mesa_d", (1.2, .9, 1.1), (1.3, .2, .5), seed=6, n=14, top="mesa_l")
    p.rock("mesa_l", (.7, .5, .6), (-1.2, .1, .8), seed=7, n=12)
    return [p]


@model("ap_scrub")
def _():
    """A dry sage bush."""
    p = Part("Scrub", sharp=60)
    for i in range(26):
        q = random.Random(i)
        a, r = q.uniform(0, math.tau), q.uniform(.0, .32)
        p.leaf(["mint_d", "straw", "mint_d", "straw_d"][i % 4], q.uniform(.4, .75), .1, (math.sin(a) * r, 0, math.cos(a) * r), (q.uniform(15, 48), math.degrees(a), 0), .2, .2, rows=3)
    return [p]


@model("ap_tumble")
def _():
    """A tumbleweed, 1.1 across, its middle the origin."""
    p = Part("Weed", sharp=60)
    for i in range(22):
        q = random.Random(i * 3)
        ax = Vector((q.uniform(-1, 1), q.uniform(-1, 1), q.uniform(-1, 1))).normalized()
        u = ax.orthogonal().normalized()
        v = ax.cross(u)
        r = q.uniform(.34, .56)
        c = ax * q.uniform(-.18, .18)
        a0 = q.uniform(0, 6)
        span = q.uniform(3.2, 5.4)
        p.tube(["straw_d", "wood_l", "straw", "bark"][i % 4], [c + (u * math.cos(a0 + span * k / 7) + v * math.sin(a0 + span * k / 7)) * r * (1 + .1 * math.sin(k * 2.0)) for k in range(8)], .022, 4, 2)
    return [p]


@model("ap_trough")
def _():
    p = Part("Trough")
    for s in (-1, 1):
        p.box("plank_d", (2.6, .5, .1), (0, .5, s * .42), (s * 8, 0, 0), bevel=.02)
        p.box("plank", (.1, .5, .85), (s * 1.25, .5, 0), bevel=.02)
        for z in (-1, 1):
            p.beam("wood_d", (s * 1.05, 0, z * .42), (s * 1.05, .8, z * .5), .12)
    p.box("water", (2.4, .04, .76), (0, .62, 0), bevel=0)
    p.box("wood_dd", (2.5, .08, .7), (0, .3, 0), bevel=0)
    return [p]


@model("ap_hitch")
def _():
    p = Part("Hitch")
    for s in (-1, 1):
        p.beam("wood_d", (s * 1.3, -.2, 0), (s * 1.3, 1.15, 0), .17, bevel=.03)
        p.ball("wood_l", .13, (s * 1.3, 1.18, 0), seg=8, rings=5)
    p.tube("wood", [(-1.6, .92, 0), (1.6, .95, 0)], .075, 8, 1)
    return [p]


@model("ap_lamp")
def _():
    """A street lamp 3.4 high, its light at y 3."""
    p = Part("Lamp")
    p.beam("wood_d", (0, -.2, 0), (0, 3.2, 0), .18, bevel=.03)
    p.beam("wood_d", (0, 3.1, 0), (.7, 3.1, 0), .13)
    p.beam("wood_dd", (0, 2.6, 0), (.45, 3.05, 0), .09)
    p.lathe("iron_d", [(.16, 0), (.18, .03), (.05, .12), (0, .14)], 10, (.62, 2.93, 0))
    p.lathe("lamp", [(0, 0), (.1, .02), (.14, .15), (.12, .3), (0, .3)], 10, (.62, 2.63, 0))
    p.lathe("iron_d", [(0, 0), (.12, 0), (.12, .04), (0, .05)], 10, (.62, 2.59, 0))
    return [p]


@model("ap_fence")
def _():
    """3 m of corral rail along x."""
    p = Part("Fence")
    for s in (-1, 1):
        p.beam("plank_d", (s * 1.5, -.3, 0), (s * 1.5, 1.35, 0), .17, bevel=.03)
    for y in (.55, 1.05):
        p.beam("plank", (-1.55, y, .1), (1.55, y + .03, .1), .15, .08)
    return [p]


@model("ap_table")
def _():
    """The pie table: 2.2 wide, cloth and all, its top at 1.0."""
    p = Part("Table")
    p.box("red", (2.2, .06, 1.1), (0, .98, 0), bevel=.02)
    for i in range(8):
        for j in range(4):
            if (i + j) % 2:
                p.box("white", (.27, .012, .27), (-.96 + i * .275, 1.013, -.41 + j * .275), bevel=0)
    for i in range(10):
        p.box("red" if i % 2 else "white", (.22, .34, .03), (-.99 + i * .22, .8, .55), bevel=0)
        p.box("white" if i % 2 else "red", (.22, .34, .03), (-.99 + i * .22, .8, -.55), bevel=0)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.beam("wood_d", (sx * 1.0, 0, sz * .45), (sx * .95, .95, sz * .42), .1)
    return [p]


@model("ap_poster")
def _():
    """The bill on Ponyville's station: a red canyon, a sun and one word. 1.5 x 2.1, on a post of its own."""
    p = Part("Bill", sharp=30)
    for s in (-1, 1):
        p.beam("wood_d", (s * .8, 0, -.06), (s * .8, 2.95, -.06), .13, bevel=.03)
    p.box("wood_dd", (1.72, 2.2, .08), (0, 1.8, 0), bevel=.03)
    p.box("orange", (1.56, 2.04, .03), (0, 1.8, .05), bevel=0)
    p.lathe("sun_l", [(0, 0), (.34, 0), (.34, .01), (0, .01)], 20, (.1, 2.15, .068), (90, 0, 0))
    p.plate("mesa_d", [(-.78, 1.2), (.78, 1.2), (.78, 1.75), (.5, 1.75), (.42, 2.05), (.12, 2.05), (.05, 1.7), (-.2, 1.65), (-.28, 1.95), (-.62, 1.95), (-.7, 1.55), (-.78, 1.55)], .02, (0, 0, .085), bevel=.002)
    p.plate("dirt", [(-.78, .8), (.78, .8), (.78, 1.35), (.2, 1.45), (-.4, 1.32), (-.78, 1.4)], .02, (0, 0, .1), bevel=.002)
    p.box("cream", (1.56, .4, .02), (0, 1.0, .115), bevel=0)
    word(p, "red", "APPLELOOSA", .3, (0, 1.0, .135), wide=1.4, depth=.02)
    word(p, "cream", "TRAINS TODAY", .2, (0, 2.62, .075), wide=1.3, depth=.02)
    return [p]


@model("ap_buffer")
def _():
    p = Part("Buffer")
    for s in (-1, 1):
        p.beam("wood_dd", (0, 0, s * .8), (0, 1.35, s * .8), .26, bevel=.04)
        p.beam("wood_d", (1.5, .1, s * .8), (0, 1.1, s * .8), .2)
    for i in range(6):
        p.box("red" if i % 2 else "white", (.22, .42, .42), (-.1, 1.1, -1.05 + i * .42), bevel=.02)
    return [p]


@model("ap_platform")
def _():
    """A wooden platform for Ponyville's old station: 13 x 2.2 x .9, its edge on z 0 facing +z."""
    p = Part("Deck", sharp=32)
    rng = random.Random(1)
    for i in range(32):
        p.box(rng.choice(["wood", "wood_l", "wood_d"]), (13 / 32 - .02, .1, 2.2), (-6.5 + (i + .5) * 13 / 32, .85, -1.1), bevel=0)
    p.box("wood_dd", (13, .7, 2.0), (0, .45, -1.05), bevel=0)
    for i in range(7):
        p.box("wood_d", (.24, .85, .1), (-6.3 + i * 2.1, .4, -.02), bevel=.02)
    for s in (-1, 1):
        for i in range(3):
            p.box("wood_l", (.42, .16, 1.8), (s * (6.7 + i * .4), .68 - i * .27, -1.1), bevel=.02)
    hit = Part("Hit")
    hit.box("wood", (13, .9, 2.2), (0, .45, -1.1), bevel=0)
    for s in (-1, 1):
        hit.add([(s * 6.5, .9, -.2), (s * 6.5, .9, -2.0), (s * 8.0, 0, -2.0), (s * 8.0, 0, -.2)], [[0, 1, 2, 3]], "wood")
    return [p, hit]


@model("ap_portal")
def _():
    """A brick tunnel mouth, 6 wide and 6.4 high inside, facing +x, black within: for the valley's hill."""
    p = Part("Portal", sharp=34)
    out = [(3.0, 0)] + [(math.cos(math.pi * i / 12) * 3.0, 3.4 + math.sin(math.pi * i / 12) * 3.0) for i in range(13)] + [(-3.0, 0)]
    for i in range(len(out) - 1):
        a, b = out[i], out[i + 1]
        m = max(1, round(math.hypot(a[0] - b[0], a[1] - b[1]) / .8))
        for k in range(m):
            t = (k + .5) / m
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            ang = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
            p.box("stone_l" if (i + k) % 2 else "stone", (1.1, .76, .8), (0, y, -x), (ang, 0, 0), bevel=.05)
    for s in (-1, 1):
        for r in range(5):
            for k in range(3):
                p.box(["brick", "red_d", "brick"][(r + k) % 3], (.8, 1.2, 1.55), (-.3, .6 + r * 1.24, s * (4.2 + k * 1.6 + (r % 2) * .4)), bevel=.05)
    for k in range(8):
        p.box(["brick", "red_d", "brick"][k % 3], (.8, .9, 1.7), (-.3, 7.1, -6.0 + k * 1.7), bevel=.05)
    p.box("stone_l", (1.3, .4, 14.0), (-.2, 7.7, 0), bevel=.06)
    # The wall the bricks are laid on, the arch cut out of it.
    w = (out + [(-6.9, 0), (-6.9, 7.6), (6.9, 7.6), (6.9, 0)])[::-1]
    p.add([(.0, y, -z) for z, y in w], [list(range(len(w)))], "red_d")
    q = [(z, y) for z, y in out]
    p.add([(-.1, y, -z) for z, y in q], [list(range(len(q)))], "black")
    return [p]


@model("ap_gate")
def _():
    """A level-crossing gate shut across the line at the canyon's mouth: 7 wide along z."""
    p = Part("Gate")
    for z in (-3.6, 3.6):
        p.beam("white", (0, -.3, z), (0, 1.8, z), .26, bevel=.04)
        p.ball("red", .2, (0, 1.95, z), seg=10, rings=7)
    for y in (.6, 1.3):
        for i in range(8):
            p.box("red" if i % 2 else "white", (.12, .18, .9), (0, y, -3.15 + i * .9), bevel=.02)
    p.beam("white", (0, .5, -3.5), (0, 1.4, 3.5), .1)
    return [p]


@model("ap_hill")
def _():
    """The hill over the valley's tunnel: a grassy hump 34 long going off to -x from the portal's face
    at x 0, 30 wide, 11 high. The game colors it like the grass."""
    p = Part("Hill", sharp=60)
    n, m = 14, 18
    verts, faces = [], []
    for i in range(n + 1):
        t = i / n
        x = -34 * t
        k = math.sin(math.pi * min(1.0, .28 + t * .72)) ** .7 if t < 1 else 0
        for j in range(m + 1):
            a = math.pi * j / m
            w = 15 * (.72 + .28 * k)
            y = (11.0 * k * (1 + .05 * math.sin(i * 1.7 + j * .9))) * math.sin(a) ** 1.25 - 1.0
            verts.append((x, y, math.cos(a) * w * (1 + .04 * math.sin(i * 2.1 + j))))
    for i in range(n):
        for j in range(m):
            a = i * (m + 1) + j
            faces.append([a, a + 1, a + m + 2, a + m + 1])
    p.add(verts, faces, "tint")
    for k in range(9):
        q = random.Random(k)
        p.puffs("tint_d", [((-q.uniform(1, 9), 6.5 + q.uniform(-2, 2.5), q.uniform(-8, 8)), (q.uniform(1.0, 1.8), .8, q.uniform(1.0, 1.8)))], 10, 6)
    return [p]


@model("ap_hat")
def _():
    """A stetson for the townsponies, its brow at the origin, .62 across the brim's narrow way."""
    p = Part("Hat", sharp=50)
    verts, faces, ks = [], [], []
    seg = 20
    prof = [(.5, .0, 1), (.52, .03, 1), (.27, .05, 0), (.25, .2, 0), (.23, .36, 0), (.17, .42, 0), (.05, .37, 0)]
    for r, y, brim in prof:
        for i in range(seg):
            a = math.tau * i / seg
            up = (.15 * abs(math.sin(a)) ** 3 if brim else 0) - (.05 * abs(math.cos(a)) ** 2 if brim else 0)
            dent = -.05 * abs(math.cos(a)) ** 4 if y > .3 else 0
            verts.append((math.sin(a) * r * (.92 if brim else .95), y + up + dent, math.cos(a) * r * (1.12 if brim else 1.1)))
    for j in range(len(prof) - 1):
        for i in range(seg):
            m = (i + 1) % seg
            faces.append([j * seg + i, j * seg + m, (j + 1) * seg + m, (j + 1) * seg + i])
            ks.append("red_d" if j == 2 else "tint")
    faces.append([(len(prof) - 1) * seg + i for i in range(seg)])
    ks.append("tint_d")
    faces.append([i for i in range(seg)][::-1])
    ks.append("tint_d")
    p.add(verts, faces, ks)
    return [p]


@model("ap_splat")
def _():
    """A pie that has arrived: cream all over, its middle the origin, facing +z, .9 across."""
    p = Part("Splat", sharp=60)
    n = 60
    pts = []
    for i in range(n):
        a = math.tau * i / n
        r = .33 + .045 * math.sin(a * 7) + .035 * math.sin(a * 4 + 1) + .07 * max(0, -math.cos(a)) ** 3
        pts.append((math.sin(a) * r, math.cos(a) * r))
    p.plate("white", pts, .09, bevel=.04)
    p.puffs("cream", [((-.1, .06, .05), (.17, .14, .07)), ((.13, -.04, .05), (.15, .16, .07)), ((.02, -.17, .04), (.14, .1, .06))], 12, 7)
    for x, y in ((-.14, -.1), (.18, .13), (.02, .16)):
        p.ball("cherry", .055, (x, y, .09), seg=9, rings=6)
    p.box("crust", (.2, .1, .05), (.12, -.24, .06), (0, 10, 30), bevel=.02)
    return [p]


@model("ap_pin")
def _():
    """The pin that holds two cars together, brought up where a pony can get at it: a ring on a rod
    through a plate, .8 tall."""
    q = Part("Plate")
    q.box("iron_d", (.5, .08, .7), (0, .04, 0), bevel=.02)
    p = Part("Pin")
    p.lathe("red", [(.05, 0), (.06, .5), (.05, .52), (0, .52)], 10)
    p.ring("red", .19, .05, (0, .7, 0), (0, 0, 90), seg=16)
    return [q, p]


@model("ap_vent")
def _():
    """A safety valve in a car's roof: three brass throats across it, striped so it is seen, .5 tall."""
    p = Part("Vent", sharp=36)
    for i in range(6):
        p.box("red" if i % 2 else "white", (.7, .1, .36), (0, .05, -.9 + .36 * i), bevel=.02)
    for z in (-.6, 0, .6):
        p.lathe("gold", [(.2, .08), (.2, .16), (.12, .2), (.12, .36), (.2, .48), (.15, .48), (.08, .34), (0, .34)], 14, (0, 0, z))
    return [p]


@model("acres_sun")
def _():
    """The sun off the freight, on its own, 2 across: over Sunny Acres' door (world/ranch.gd _hang_sun)."""
    p = Part("Sun", sharp=40)
    sunface(p, (0, 0, 0), 1.0)
    return [p]
