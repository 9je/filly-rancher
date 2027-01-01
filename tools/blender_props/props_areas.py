"""More to find at the far ends of the wood, the caves and the beach. Run by build_game_props.py, in its namespace.

Looked at 2027-01-01 (mlp.fandom.com, for looking only): "Castle of the Two Sisters", gallery 2, 3, 10, 14, 18. A round stone
stand with a band of square waves round its foot; a broken drum on it, a collar with the same waves, and on top a gray ball as big
as a pony with a hood of ivy on it. Five black brackets go out from under it, each with a small fluted cup and a stone ball in the
cup. In the long hall two banners side by side, one night blue with a moon on it and one gold with a sun, both with a point below.
"""


def _ar_meander(p, key, r, y, n, s=1.0):
    """A band of square waves round +y."""
    for k in range(n):
        a = math.tau * k / n
        d = math.degrees(a)
        up = k % 2 == 0
        p.box(key, (math.tau * r / n * 1.12, .05 * s, .05), (math.sin(a) * r, y + (.09 if up else -.09) * s, math.cos(a) * r), (0, d, 0), 0)
        b = a + math.pi / n
        p.box(key, (.05, .22 * s, .05), (math.sin(b) * r, y, math.cos(b) * r), (0, math.degrees(b), 0), 0)


# The five, as they are worn: an apple, a butterfly, a balloon, a diamond, a bolt. Where each cup stands: degrees, out, height.
AR_ARMS = [(-72, 2.0, 1.55), (-36, 1.75, 2.25), (0, 2.05, 1.35), (36, 1.75, 2.25), (72, 2.0, 1.55)]


def _ar_mark(i):
    if i == 0:
        return [(0, -.17), (.09, -.19), (.17, -.11), (.20, .02), (.15, .13), (.05, .11), (.06, .22), (-.02, .11), (-.15, .13), (-.20, .02), (-.17, -.11), (-.09, -.19)]
    if i == 1:
        return [(0, -.05), (.07, -.19), (.17, -.15), (.13, -.02), (.22, .09), (.17, .19), (.05, .12), (0, .05), (-.05, .12), (-.17, .19), (-.22, .09), (-.13, -.02), (-.17, -.15), (-.07, -.19)]
    if i == 2:
        return [(.05, -.20), (.02, -.13), (.11, -.05), (.15, .06), (.11, .17), (0, .22), (-.11, .17), (-.15, .06), (-.11, -.05), (-.02, -.13), (-.05, -.20)]
    if i == 3:
        return [(0, -.21), (.19, .07), (.11, .18), (-.11, .18), (-.19, .07)]
    return [(-.03, -.22), (.16, .05), (.04, .05), (.10, .22), (-.13, -.02), (0, -.02)]


@model("ef_elements")
def _():
    """The stand in the old castle: 3.9 across, 4.6 high, its front +z. Stand; Mark0 to Mark4, what is cut into each small ball
    (apple, butterfly, balloon, diamond, bolt); Mark5, the star in the big one. The game lights the marks."""
    p = Part("Stand", sharp=44)
    rng = random.Random(90)
    p.disc("stone_d", 1.95, .30, seg=28, bevel=.05)
    p.disc("stone_l", 1.72, .12, (0, .30, 0), seg=28, bevel=.04)
    _ar_meander(p, "slab_l", 1.96, .15, 44, .62)
    # The drum, a side of it broken away.
    p.lathe("stone_d", [(1.25, .40), (1.12, .6), (.80, 1.5), (.78, 1.62), (0, 1.62)], 10)
    for k, (a, y) in enumerate(((.5, .9), (1.9, 1.1), (3.4, .8), (4.7, 1.2), (5.6, .8))):
        p.rock("stone_dd", (.42, .5, .2), (math.sin(a) * (1.22 - .42 * (y - .5)), y, math.cos(a) * (1.22 - .42 * (y - .5))), (-18, math.degrees(a), 0), 20 + k, 10)
    p.lathe("stone", [(.52, 1.6), (.48, 1.8), (.48, 2.35), (.62, 2.45), (.66, 2.5), (.66, 2.85), (.60, 2.92), (0, 2.92)], 18)
    _ar_meander(p, "slab_l", .665, 2.67, 18, .9)
    p.ball("slab_l", .95, (0, 3.68, 0), seg=20, rings=11)
    for k in range(13):
        # Pits in it, as the moon has.
        y = .75 - 1.3 * (k / 13)
        a = k * 2.4 + .9
        w = math.sqrt(max(0, 1 - y * y))
        p.ball("slab_d", (.07, .07, .03), (math.sin(a) * w * .94, 3.68 + y * .94, math.cos(a) * w * .94), (-math.degrees(math.asin(y)), math.degrees(a), 0), 7, 4)
    # Its hood of ivy, and what hangs out of it.
    p.puffs("teal_d", [((.0, 4.42, -.1), (.72, .34, .68)), ((.52, 4.22, .1), (.38, .30, .40)), ((-.56, 4.20, .0), (.40, .32, .42)), ((.12, 4.20, -.55), (.55, .36, .40))], 10, 6)
    for k in range(9):
        a = k * .7 + .25
        L = rng.uniform(.5, 1.15)
        q = [(math.sin(a) * .74, 4.25, math.cos(a) * .74), (math.sin(a) * 1.0, 3.85, math.cos(a) * 1.0), (math.sin(a) * .98, 4.1 - L, math.cos(a) * .98)]
        if math.cos(a) > .75:
            continue    # (not over the star)
        p.tube("teal_d", q, (.10, .03), 6, 2)
        for j in range(3):
            p.leaf("teal", .24, .17, (q[1][0], q[1][1] - .18 * j, q[1][2]), (120, math.degrees(a) + rng.uniform(-50, 50), 0), .2, .2, rows=3)
    marks = []
    for i, (d, r, y) in enumerate(AR_ARMS):
        a = math.radians(d)
        s, c = math.sin(a), math.cos(a)
        # A black bracket, a cup, and the ball in it.
        p.tube("rubber", [(s * .45, y - .62, c * .45), (s * r * .6, y - .55, c * r * .6), (s * r, y - .40, c * r)], (.11, .07), 7, 3)
        p.lathe("slab", [(.10, y - .46), (.14, y - .36), (.27, y - .14), (.29, y - .08), (.20, y - .06), (0, y - .10)], 12, (s * r, 0, c * r))
        p.ball("slab_l", .37, (s * r, y + .22, c * r), seg=14, rings=8)
        m = Part("Mark%d" % i, pivot=(s * r, y + .22, c * r), sharp=30)
        m.plate("tint", _ar_mark(i), .10, (s * (r + .335), y + .24, c * (r + .335)), (-4, d, 0), .02, 1.12)
        marks.append(m)
    star = Part("Mark5", pivot=(0, 3.68, 0), sharp=30)
    star.plate("tint", star_pts(.46, .20, 6), .12, (0, 3.68, .90), (0, 0, 0), .03)
    # (Five on their cups, and three that fell long ago: only stones.)
    for k, (x, z, w) in enumerate(((2.5, 1.3, .30), (-2.7, .6, .24), (-1.4, 2.6, .20))):
        p.rock("stone", (w * 2, w * 1.5, w * 1.8), (x, w * .5, z), (0, 50 * k, 0), 60 + k, 9)
    return [p] + marks + [star]


def _ar_banner(cloth, edge, light, seed):
    """Cloth 1.5 wide from a pole at y 0 down to a point at -5.2, moth holes along its foot. Faces +z."""
    p = Part("Banner", sharp=60)
    p.tube("bark_d", [(-1.0, 0, 0), (1.0, 0, 0)], .06, 7, 1)
    for s in (-1, 1):
        p.ball("gold_d", .11, (s * 1.02, 0, 0), seg=9, rings=6)
    rng = random.Random(seed)
    cols, rows = 7, 12
    wave = lambda x, t: .10 * t * math.sin(t * 7.0 + x * 1.3 + seed) + .03 * math.sin(x * 5.0 + t * 3)
    v, f, ks = [], [], []
    for side in (0, 1):
        for j in range(rows):
            t = j / (rows - 1)
            for i in range(cols):
                x = -.75 + 1.5 * i / (cols - 1)
                y = -t * 4.55
                if j == rows - 1:
                    y -= .65 * (1 - abs(x) / .75) + rng.uniform(-.10, .06) * (0 if side else 1)
                v.append((x, y, wave(x, t) + (.035 if side == 0 else -.035)))
    off = cols * rows
    for i in range(cols):
        v[off + (rows - 1) * cols + i] = (v[(rows - 1) * cols + i][0], v[(rows - 1) * cols + i][1], v[(rows - 1) * cols + i][2] - .05)
    for j in range(rows - 1):
        for i in range(cols - 1):
            a = j * cols + i
            k = edge if i in (0, cols - 2) or j >= rows - 2 else cloth
            f.append([a, a + cols, a + cols + 1, a + 1])
            ks.append(k)
            f.append([off + a, off + a + 1, off + a + cols + 1, off + a + cols])
            ks.append(k)
        for i, q in ((0, 1), (cols - 1, -1)):
            a = j * cols + i
            f.append([a, off + a, off + a + cols, a + cols][::q])
            ks.append(edge)
    p.add(v, f, ks)
    return p, wave


@model("ef_banner_moon")
def _():
    p, wave = _ar_banner("night", "sky", "water_ll", 2)
    m = [(math.cos(t) * .36, math.sin(t) * .36) for t in [math.radians(60 + 240 * i / 12) for i in range(13)]] \
        + [(.13 + math.cos(t) * .28, math.sin(t) * .28) for t in [math.radians(285 - 210 * i / 10) for i in range(11)]]
    p.plate("water_ll", m, .16, (.05, -1.35, wave(0, .3)), bevel=.02)
    for x, y, r in ((-.34, -.7, .09), (.36, -.95, .07), (.32, -2.0, .10), (-.30, -2.2, .07), (.02, -2.55, .11), (-.25, -3.2, .08), (.28, -3.4, .07)):
        p.plate("water_ll", star_pts(r, r * .42, 4), .16, (x, y, wave(x, -y / 4.55)), bevel=.01)
    return [p]


@model("ef_banner_sun")
def _():
    p, wave = _ar_banner("gold_d", "gold_l", "gold_l", 5)
    p.disc("gold_l", .30, .16, (0, -1.35, wave(0, .3) - .08), (90, 0, 0), 20, .02)
    for k in range(12):
        a = math.tau * k / 12
        L = .20 if k % 2 == 0 else .13
        p.plate("gold_l", [(-.055, 0), (.055, 0), (0, L)], .15, (math.sin(a) * .37, -1.35 + math.cos(a) * .37, wave(0, .3)), (0, 0, -math.degrees(a)), .01)
    for j in range(3):
        y = -2.35 - .5 * j
        p.plate("gold_l", [(-.34, .16), (0, 0), (.34, .16), (.34, .05), (0, -.11), (-.34, .05)], .15, (0, y, wave(0, -y / 4.55)), bevel=.01)
    return [p]


@model("ef_rafter")
def _():
    """The last rafter of the castle's hall, 21 long on x, its middle the origin: an old squared timber, a peg or two, moss on top."""
    p = Part("Rafter")
    pts = [(-10.5, .15, 0), (-5, -.05, .05), (0, -.14, 0), (5, -.05, -.06), (10.5, .18, 0)]
    for a, b in zip(pts, pts[1:]):
        p.beam("bark_d", a, b, .46, .40, .05)
    for x in (-8.2, -2.6, 2.9, 7.6):
        p.box("iron_d", (.16, .56, .52), (x, -.03, 0), bevel=.02)
    p.beam("bark", (-9.2, -.1, 0), (-10.2, -1.7, .0), .3, .3, .03)
    p.beam("bark", (9.2, -.1, 0), (10.2, -1.7, .0), .3, .3, .03)
    p.puffs("teal_d", [((-4.0, .22, 0), (1.0, .14, .28)), ((.8, .12, .02), (.8, .12, .26)), ((5.9, .24, 0), (1.1, .15, .27))], 9, 5)
    rng = random.Random(12)
    _ivy(p, rng, -7.5, -4.5, .1, .2, 3)
    _ivy(p, rng, 4.0, 7.0, .1, .2, 3)
    return [p]


# "A Canterlot Wedding - Part 2", gallery 103, 105, 119 to 123 (looked at 2027-01-01): three bridesmaids in the dark, green eyes; a
# bouquet of white lilies and lavender in a white paper cone; "I WANT IT!"
@model("cv_bouquet")
def _():
    """Stands on the point of its cone, .95 high, the flowers up."""
    p = Part("Bouquet", sharp=50)
    p.lathe("white", [(.02, 0), (.09, .16), (.20, .44), (.23, .47), (.19, .45), (0, .40)], 12, wave=.03, waves=6)
    p.ring("sky", .105, .022, (0, .18, 0), seg=14, rs=5)
    for k in range(7):
        a = math.tau * k / 7
        p.leaf("teal_d" if k % 2 else "leaf", .34, .12, (math.sin(a) * .14, .42, math.cos(a) * .14), (38, math.degrees(a), 0), rows=3)
    for k, (x, z, y) in enumerate(((-.07, -.05, .96), (.08, -.06, 1.02), (.0, .02, .90), (-.15, .0, .80), (.16, .01, .82))):
        p.tube("leaf_d", [(x * .4, .40, z * .4), (x, y - .30, z)], .012, 5, 1)
        for j in range(5):
            p.ball("violet_l" if (j + k) % 2 else "pearl_s", (.046 - .005 * j, .045, .046 - .005 * j), (x, y - .30 + .07 * j, z), seg=7, rings=5)
    for k in range(5):
        # A lily: six petals, and a yellow heart.
        a = math.tau * k / 5 + .3
        o = Vector((math.sin(a) * .17, .53, math.cos(a) * .17))
        for j in range(6):
            p.leaf("white" if j % 2 else "pearl", .17, .08, tuple(o), (52, 60 * j + k * 20, 0), rows=3)
        p.tube("gold", [tuple(o), tuple(o + Vector((math.sin(a) * .05, .10, math.cos(a) * .05)))], .014, 5, 1)
    return [p]


@model("cv_eyes")
def _():
    """Eyes in the dark, a pair, 0 between them, looking +z. Mean, Wide and Glad are three ways to look; Dot is what is in the eye."""
    out = []
    m = Part("Mean")
    w = Part("Wide")
    g = Part("Glad")
    d = Part("Dot")
    for s in (-1, 1):
        # (Seen from before, the slant goes down to the nose.)
        m.plate("tint", [(s * x, y) for x, y in ((.05, .01), (.12, -.07), (.22, -.08), (.30, .0), (.33, .14), (.20, .09))][::s], .02, bevel=0)
        w.plate("tint", [(s * .19 + math.cos(a) * .14, .03 + math.sin(a) * .18) for a in [math.tau * i / 16 for i in range(16)]], .02, bevel=0)
        g.tube("tint", [(s * (.06 + .045 * i), .0 + .11 * math.sin(math.pi * i / 6), 0) for i in range(7)], [.012, .03, .034, .034, .034, .03, .012], 6, 1)
        d.plate("black", [(s * .18 + math.cos(a) * .035, .02 + math.sin(a) * .055) for a in [math.tau * i / 10 for i in range(10)]], .03, bevel=0)
    for p in (m, w, g, d):
        out.append(p)
    return out


# "Slice of Life", Steven Magnet's gallery 17 to 23 (looked at 2027-01-01): the day at the spa.
@model("bch_spa")
def _():
    """What he wears on vacation, laid on his head as it is modeled at (0, 6.6, 0) in vp_steven, the origin that point: SliceR and SliceL, cucumber on
    each eye; Rollers, pink, in his hair."""
    out = []
    for s, name in ((-1, "SliceR"), (1, "SliceL")):
        at = (s * .29, .70, .66)
        p = Part(name, at)
        rot = (76, s * 14, 0)
        M = xf(at, rot)
        p.disc("leaf_d", .27, .06, seg=20, bevel=.015, M=M)
        p.disc("leaf_l", .245, .07, seg=20, bevel=.01, M=M)
        p.disc("lime_l", .17, .078, seg=16, bevel=.005, M=M)
        for k in range(6):
            a = math.tau * k / 6
            p.ball("white", (.018, .012, .038), tuple(M @ Vector((math.sin(a) * .11, .078, math.cos(a) * .11))), (76, s * 14, 0), 6, 4)
        out.append(p)
    r = Part("Rollers", sharp=50)
    for x, y, z, tip in ((0, 1.62, .86, 0), (-.56, 1.42, .58, 24), (.56, 1.42, .58, -24), (0, 2.28, .72, 0), (-.56, 2.08, .42, 24), (.56, 2.08, .42, -24)):
        r.disc("pink", .20, .54, seg=14, bevel=.03, M=xf((x, y, z), (0, 0, 90 + tip)) @ Matrix.Translation((0, -.27, 0)))
        for q in (-.30, .24):
            r.disc("pink_d", .225, .07, seg=14, bevel=.02, M=xf((x, y, z), (0, 0, 90 + tip)) @ Matrix.Translation((0, q, 0)))
    out.append(r)
    return out


@model("cv_den")
def _():
    """A hole among fat crystals at the foot of a wall, 4.6 wide and 2.6 high, its front +z, 2.6 deep: Gem (cave crystal) and Dark, what is in it."""
    g = Part("Gem", sharp=12)
    for k, (x, z, tx, ty, tz, r) in enumerate(((-2.95, .1, -2.0, 3.5, .1, .58), (2.95, .0, 1.9, 3.7, .0, .62), (-3.5, -.5, -3.0, 4.6, -.9, .7), (3.6, -.6, 3.3, 4.0, -.7, .62),
                                               (-1.5, -.5, -.9, 5.2, -.5, .95), (.2, -.5, .5, 5.9, -.7, .95), (1.7, -.6, 2.3, 5.0, -.8, .85), (-3.7, .5, -4.2, 1.5, 1.0, .36), (3.7, .5, 4.4, 1.7, .9, .38))):
        lift = 2.35 if k in (4, 5, 6) else -.5
        crystal(g, (x, lift, z), (tx, ty, tz), r, seed=300 + k)
    d = Part("Dark", sharp=60)
    # Inside out, and nothing outside: a low dome, open to the front.
    n, m = 14, 6
    v, f = [], []
    for j in range(m + 1):
        z = -2.6 * math.sin(math.pi / 2 * j / m) + .05 - .01 * j
        s = math.cos(math.pi / 2 * j / m) ** .6 if j < m else .04
        for i in range(n + 1):
            a = math.pi * i / n
            v.append((math.cos(a) * 2.5 * s, -.05 + math.sin(a) * 3.1 * s, z))
    for j in range(m):
        for i in range(n):
            a = j * (n + 1) + i
            f.append([a, a + 1, a + n + 2, a + n + 1])
    d.add(v, f, "black")
    d.add([(-2.55, .03, .1), (2.55, .03, .1), (1.9, .03, -1.6), (0, .03, -2.5), (-1.9, .03, -1.6)], [[0, 1, 2, 3, 4]], "black")
    return [g, d]
