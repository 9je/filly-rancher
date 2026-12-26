"""Soarin's pies (game/char_games/soarin.gd), from the pictures of "The Best Night Ever": Applejack's stand in the palace
garden (green boards, red shelves of pies, a white front with hearts and a leaf), the velvet ropes, the V.I.P. sign, the
white flowered columns; and pies. Run by build_game_props.py, in its namespace."""


def _stroke(p, key, pts, w, d, at, z):
    for i in range(len(pts) - 1):
        (x0, y0), (x1, y1) = pts[i], pts[i + 1]
        p.beam(key, (at[0] + x0, at[1] + y0, z), (at[0] + x1, at[1] + y1, z), w, d, bevel=.006)


def deep_pie(p, r, h, crust, light, dark, fill, bars=5, crimps=22, top="heart"):
    """A deep pie, `r` across half its rim, `h` high, base at y 0: a ribbed tin, a fat crimped rim, a woven top that domes, and
    a pastry heart or apple in the middle of it."""
    n = crimps * 2
    v, f = [], []
    for (rr, y) in ((r * .68, 0), (r * .92, h * .62)):
        for i in range(n):
            a = math.tau * i / n
            k = rr * (1 + (.018 if i % 2 else -.018))
            v.append((math.sin(a) * k, y, math.cos(a) * k))
    f = [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)] + [list(reversed(range(n)))]
    p.add(v, f, "steel")
    p.lathe("lime_d", [(r * .9, h * .6), (r * 1.06, h * .64), (r * 1.06, h * .69), (r * .9, h * .7)], n)
    p.lathe(crust, [(r * .86, h * .62), (r * 1.0, h * .7), (r * .94, h * .92), (r * .82, h * .84)], n)
    p.lathe(fill, [(r * .9, h * .8), (r * .5, h * .95), (0, h * 1.0)], 24)
    for i in range(crimps):
        a = math.tau * i / crimps
        p.ball(light if i % 2 else crust, (r * .165, r * .1, r * .105), (math.sin(a) * r * .95, h * .82, math.cos(a) * r * .95), (0, math.degrees(a) + 28, 0), 8, 5)
    dome = lambda x, z: h * (.84 + .2 * max(0, 1 - (x * x + z * z) / (r * r * .8)))
    w = r * .115
    for k in range(bars):
        o = (k - (bars - 1) / 2) * (r * 1.62 / bars)
        L = math.sqrt(max(0, (r * .88) ** 2 - o * o))
        m = 7
        for way in (0, 1):
            for j in range(m):
                a0, a1 = -L + 2 * L * j / m, -L + 2 * L * (j + 1) / m
                lift = (.02 if (j + k) % 2 == way else .055) * r
                P = lambda s: ((o, dome(o, s) + lift, s) if way == 0 else (s, dome(s, o) + lift, o))
                p.beam(light if way == 0 else crust, P(a0), P(a1), w * 1.5, w * .55, bevel=.01 * r)
    if top == "heart":
        p.plate(light, heart_pts(r * .36), r * .1, (0, h * 1.04 + r * .13, 0), (-90, 0, 0), bevel=r * .025)
        p.plate("cherry", heart_pts(r * .22), r * .03, (0, h * 1.04 + r * .19, 0), (-90, 0, 0), bevel=r * .01)
    elif top == "apple":
        pts = [(math.sin(a) * .3 * r * (1 + .1 * math.cos(2 * a)), math.cos(a) * .28 * r * (.98 if math.cos(a) < .75 else .8)) for a in [math.tau * i / 20 for i in range(20)]]
        p.plate(dark, pts, r * .1, (0, h * 1.04 + r * .13, 0), (-90, 0, 0), bevel=r * .025)
        p.leaf(dark, r * .3, r * .15, (r * .04, h * 1.04 + r * .16, -r * .26), (0, -40, 0), .15, rows=3)


@model("so_pie")
def _():
    """One plate's worth: .36 to the rim, .24 high."""
    p = Part("Pie", sharp=50)
    deep_pie(p, .36, .23, "tint", "tint_l", "tint_d", "cherry", 4, 18, None)
    return [p]


@model("so_big")
def _():
    """Two plates' worth: .62 to the rim, .38 high, a pastry apple on it."""
    p = Part("Pie", sharp=50)
    deep_pie(p, .62, .36, "tint", "tint_l", "tint_d", "cherry", 5, 24, "apple")
    return [p]


@model("so_giant")
def _():
    """All of it: 1.35 to the rim, .85 high, a pastry heart on it, little hearts round it."""
    p = Part("Pie", sharp=50)
    deep_pie(p, 1.35, .8, "crust", "crust_l", "crust_d", "cherry", 7, 34, "heart")
    for i in range(8):
        a = math.tau * (i + .5) / 8
        p.plate("crust_l", heart_pts(.13), .06, (math.sin(a) * .86, .89, math.cos(a) * .86), (-78, math.degrees(a), 0), bevel=.015)
    return [p]


@model("so_tin")
def _():
    """What he leaves: the tin, licked, three crumbs. .36 to the rim."""
    p = Part("Tin", sharp=40)
    n = 36
    v = []
    for (rr, y) in ((.25, 0), (.34, .13), (.385, .145), (.385, .16), (.33, .145), (.24, .02)):
        for i in range(n):
            a = math.tau * i / n
            k = rr * (1 + (.02 if i % 2 and rr < .35 else 0))
            v.append((math.sin(a) * k, y, math.cos(a) * k))
    f = [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for j in range(5) for i in range(n)]
    p.add(v, f + [list(reversed(range(n))), [5 * n + i for i in range(n)]], "steel")
    for i, (x, z) in enumerate(((.1, .06), (-.08, .1), (.02, -.12))):
        p.ball("crust_l", (.022, .016, .02), (x, .035, z), (0, i * 40, 0), 6, 4)
    return [p]


@model("so_table")
def _():
    """The V.I.P. table: 3.6 long, .74 high, a white cloth to the grass with a blue swag and gold bows, eight blue plates' room."""
    p = Part("Table", sharp=46)
    L, W, H = 3.6, .86, .74
    n = 64
    ring = []
    for i in range(n):
        a = math.tau * i / n
        x = max(-1, min(1, 1.28 * math.cos(a))) * L / 2
        z = max(-1, min(1, 1.28 * math.sin(a))) * W / 2
        ring.append((x, z))
    v = [(x * 1.0, H, z) for x, z in ring]
    v += [(x + (.05 * (1 if x > 0 else -1)) + .035 * math.sin(i * 1.9), .03, z * 1.12 + .03 * math.sin(i * 1.9 + 1)) for i, (x, z) in enumerate(ring)]
    p.add(v, [[(i + 1) % n, i, n + i, n + (i + 1) % n] for i in range(n)], "white")
    p.add([(x, H + .005, z) for x, z in ring], [list(reversed(range(n)))], "white")
    p.add([(x, H + .005, z) for x, z in ring], [list(range(n))], "white")
    p.box("sky", (L - .1, .012, .36), (0, H + .012, 0), bevel=.004)
    for s in (-1, 1):
        for k in range(4):
            x0, x1 = -L / 2 + L * k / 4 + .04, -L / 2 + L * (k + 1) / 4 - .04
            pts = [(x0 + (x1 - x0) * j / 8, H - .06 - .17 * math.sin(math.pi * j / 8), s * (W / 2 + .045)) for j in range(9)]
            p.tube("blue", pts, .045, 6, 1, flat=.6)
        for k in range(5):
            x = -L / 2 + L * k / 4
            q = Part("t")
            bow_shape(q, "gold", "gold_d", "gold_l", .42, True)
            p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((max(-L / 2 + .08, min(L / 2 - .08, x)), H - .06, s * (W / 2 + .07)), (0, 0 if s > 0 else 180, 0)))
    return [p]


@model("so_plate")
def _():
    p = Part("Plate", sharp=50)
    p.lathe("sky", [(0, 0), (.2, 0), (.36, .045), (.37, .055), (.35, .06), (.21, .02), (0, .02)], 28, keys=["blue", "blue", "gold", "gold", "white", "sky"])
    return [p]


@model("so_stand")
def _():
    """Applejack's stand: 3.7 wide, the counter's top at 1.05 and 1.1 deep, its face to +z; the ridge the birds sit along at
    2.62 high, z -.2."""
    p = Part("Stand", sharp=42)
    W = 3.4
    n = 9
    for k in range(n):
        x = -W / 2 + W * (k + .5) / n
        p.box("leaf_d" if k % 2 else "leaf", (W / n - .015, 2.3, .07), (x, 1.2, -.62), bevel=.014)
    for x in (-W / 2 - .06, W / 2 + .06):
        p.box("wood_d", (.15, 2.5, .15), (x, 1.25, -.62), bevel=.025)
        p.box("wood_d", (.13, 1.0, .13), (x, .5, .42), bevel=.025)
        for k in range(3):
            p.box("wood", (.06, .28, .98), (x, .22 + .3 * k, -.1), bevel=.014)
        p.beam("wood_d", (x, 1.95, -.6), (x, 2.45, -.08), .09)
    for y in (1.42, 1.92):
        p.box("red", (W - .1, .06, .4), (0, y, -.4), bevel=.014)
        for x in (-1.2, 0, 1.2):
            p.beam("red_d", (x, y - .22, -.58), (x, y - .03, -.26), .05)
        for k in range(4):
            q = Part("t")
            pie_shape(q, "crust", "crust_l", "crust_d", "cherry" if k % 2 else "sun", 12)
            p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((-1.2 + .8 * k, y + .03, -.36), (0, 20 * k, 0), (.92, .92, .92)))
    # The counter: a white front with a frame, hearts, and one green leaf in the middle.
    p.box("white", (W, .9, .07), (0, .5, .42), bevel=.014)
    for y in (.09, .93):
        p.box("red", (W + .04, .09, .11), (0, y, .43), bevel=.02)
    p.box("wood_l", (W + .3, .09, 1.14), (0, 1.0, .02), bevel=.03)
    p.box("wood_d", (W + .22, .05, 1.06), (0, .94, .02), bevel=.02)
    for x in (-1.25, -.7, .7, 1.25):
        p.plate("red", heart_pts(.17), .035, (x, .52, .465), bevel=.01)
        p.plate("pink_l", heart_pts(.075), .02, (x, .53, .49), bevel=.006)
    q = Part("t")
    apple(q, (0, 0, 0), .19, "red", (0, 20, 0), 0)
    p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((.12, .5, .5), (0, 0, 8), (1, 1, .55)))
    # A little roof: red and white tongues, and the ridge for whoever likes to sit on it.
    m = 11
    RW = W + .5
    for i in range(m):
        w = RW / m
        x0 = -RW / 2 + w * i
        key = "red" if i % 2 == 0 else "white"
        pts = [(-.72, 2.42), (-.2, 2.58), (.4, 2.36), (.62, 2.2)]
        c = len(pts)
        v = []
        for x in (x0, x0 + w):
            v += [(x, y, z) for z, y in pts] + [(x, y - .05, z - .02) for z, y in pts]
        f = []
        for j in range(c - 1):
            f += [[j, j + 1, 2 * c + j + 1, 2 * c + j], [c + j, 3 * c + j, 3 * c + j + 1, c + j + 1]]
        f += [[0, 2 * c, 3 * c, c], [c - 1, 2 * c - 1, 4 * c - 1, 3 * c - 1]]
        p.add(v, f, key)
        tongue = [(math.cos(math.pi * j / 6) * w / 2, -math.sin(math.pi * j / 6) * w * .55) for j in range(7)]
        p.plate(key, list(reversed(tongue)), .04, (x0 + w / 2, 2.19, .615), bevel=.004)
    p.tube("wood_d", [(-RW / 2 - .1, 2.6, -.2), (RW / 2 + .1, 2.6, -.2)], .05, 8, 1)
    for s in (-1, 1):
        p.ball("gold", .085, (s * (RW / 2 + .13), 2.6, -.2), seg=10, rings=7)
    # Apples in a heap at one end of it.
    q = Part("t")
    heap_of(q, .26, .2, 14, 9, r=.08)
    p.add(q.v, q.f, [q.mats[m_] for m_ in q.m], xf((1.42, 1.05, .1)))
    return [p]


@model("so_rope")
def _():
    """Two gold posts 1.6 apart and the red velvet between them, 1.05 high."""
    p = Part("Rope", sharp=46)
    for s in (-1, 1):
        p.lathe("gold", [(0, 0), (.2, 0), (.2, .04), (.12, .07), (.045, .12), (.035, .16), (.035, .86), (.06, .88), (.06, .91), (.035, .93), (.03, .95)], 16, (s * .8, 0, 0),
                keys=["gold_d", "gold_d", "gold", "gold_l", "gold", "gold", "gold_d", "gold_l", "gold", "gold"])
        p.ball("gold_l", .08, (s * .8, 1.01, 0), seg=12, rings=8)
    pts = [(-.78 + 1.56 * i / 14, .87 - .36 * math.sin(math.pi * i / 14) ** .8, 0) for i in range(15)]
    p.tube("red", pts, .05, 8, 1)
    for i in (0, 14):
        p.ball("gold", .062, pts[i], seg=8, rings=6)
    return [p]


@model("so_sign")
def _():
    """V.I.P.: a purple board on a gold foot, 1.75 high, its face to +z and its back the same."""
    p = Part("Sign", sharp=46)
    p.lathe("gold", [(0, 0), (.26, 0), (.26, .05), (.12, .09), (.045, .15), (.04, .2), (.04, 1.0), (0, 1.0)], 16)
    p.plate("gold", round_rect(1.16, .74, .14), .07, (0, 1.36, 0), bevel=.02)
    for s in (0, 180):
        q = Part("t")
        q.plate("violet_d", round_rect(1.02, .6, .1), .03, (0, 1.36, .035), bevel=.008)
        _stroke(q, "gold_l", [(-.13, .19), (0, -.18), (.13, .19)], .075, .04, (-.3, 1.36), .065)
        _stroke(q, "gold_l", [(0, .19), (0, -.18)], .075, .04, (.02, 1.36), .065)
        _stroke(q, "gold_l", [(-.08, -.18), (-.08, .19), (.07, .17), (.11, .09), (.07, .0), (-.08, -.02)], .07, .04, (.32, 1.36), .065)
        for x in (-.13, .13, .47):
            q.ball("gold_l", .035, (x, 1.19, .06), seg=8, rings=5)
        p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((0, 0, 0), (0, s, 0)))
    p.plate("gold_l", star_pts(.17, .075), .05, (0, 1.8, 0), bevel=.012)
    return [p]


@model("so_column")
def _():
    """A white garden column 2.7 high with a garland wound round it and an urn of flowers on top."""
    p = Part("Column", sharp=44)
    n = 28
    prof = [(.25, .3), (.235, 1.2), (.215, 2.0)]
    v = []
    for r, y in prof:
        for i in range(n):
            a = math.tau * i / n
            k = r * (1 - (.09 if i % 2 else 0))
            v.append((math.sin(a) * k, y, math.cos(a) * k))
    p.add(v, [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for j in range(2) for i in range(n)], "white")
    p.box("white", (.7, .14, .7), (0, .07, 0), bevel=.025)
    p.lathe("white", [(.33, .14), (.33, .2), (.28, .25), (.27, .31)], 20)
    p.lathe("white", [(.22, 1.98), (.3, 2.06), (.31, 2.1)], 20)
    p.box("white", (.68, .12, .68), (0, 2.16, 0), bevel=.025)
    p.lathe("gold", [(.1, 2.22), (.12, 2.26), (.26, 2.36), (.29, 2.48), (.26, 2.5), (0, 2.46)], 18)
    rng = random.Random(5)
    for k in range(13):
        a = k * 2.39996
        q = math.sqrt((k + .5) / 13)
        at = (math.sin(a) * .26 * q, 2.52 + .16 * (1 - q * q), math.cos(a) * .26 * q)
        _bloom(p, at, .085, ("pink", "white", "violet_l")[k % 3], a, 40 * q)
    turns = 2.4
    for k in range(30):
        u = k / 29
        a = u * turns * math.tau
        r = .27 - .035 * u
        at = (math.sin(a) * r, .38 + 1.55 * u, math.cos(a) * r)
        p.leaf("leaf" if k % 2 else "leaf_l", .17, .09, at, (rng.uniform(-30, 30), math.degrees(a) + 90, 0), .2, rows=3)
        if k % 4 == 1:
            _bloom(p, (math.sin(a) * (r + .03), at[1], math.cos(a) * (r + .03)), .06, "pink" if k % 8 == 1 else "violet_l", a, 90)
    return [p]


def _bloom(p, at, r, key, turn, tilt):
    q = Part("t")
    for i in range(5):
        a = math.tau * i / 5
        q.ball(key, (r * .55, r * .22, r * .45), (math.sin(a) * r * .62, 0, math.cos(a) * r * .62), (0, math.degrees(a), 0), 7, 4)
    q.ball("sun", (r * .3, r * .24, r * .3), (0, r * .12, 0), seg=7, rings=4)
    p.add(q.v, q.f, [q.mats[m] for m in q.m], xf(at, (tilt, math.degrees(turn), 0)))
