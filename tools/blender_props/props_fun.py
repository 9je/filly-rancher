"""Four ponies' games made over (2026-12-27): Minuette's self-timer (game/char_games/minuette.gd). From the wiki's pictures
of "Amending Fences": the gray instant camera Spike holds, the party in the ruin with its curled iron heart, white columns
and pink garland, and paper hats with stars. Run by build_game_props.py, in its namespace. Only colors the palette has."""


def _star_flat(r, n=5):
    return [((r if k % 2 == 0 else r * .45) * math.sin(math.tau * k / (2 * n)), (r if k % 2 == 0 else r * .45) * math.cos(math.tau * k / (2 * n)))
            for k in range(2 * n)]


@model("mg_camera")
def _():
    """An old studio camera, 1.3 to its lens: "Box" (the camera, its lens looks along +z, a shelf on top at .32 for an
    hourglass; pivot at its middle), "Legs" (three, to the ground)."""
    b = Part("Box", pivot=(0, 1.3, 0), sharp=50)
    b.box("mahog", (.62, .5, .3), (0, 1.3, -.2), bevel=.04)
    b.box("gold", (.66, .06, .34), (0, 1.55, -.2), bevel=.02)
    b.box("gold", (.66, .06, .34), (0, 1.05, -.2), bevel=.02)
    for k in range(5):
        s = 1.0 - .07 * k
        b.box("maroon" if k % 2 == 0 else "maroon_d", (.52 * s, .42 * s, .075), (0, 1.3, -.02 + .07 * k), bevel=.012)
    b.box("wood_l", (.44, .4, .06), (0, 1.3, .34), bevel=.02)
    b.disc("gold_d", .17, .12, (0, 1.3, .35), (90, 0, 0), 20)
    b.disc("gold", .15, .1, (0, 1.3, .45), (90, 0, 0), 20)
    b.disc("night_d", .115, .02, (0, 1.3, .545), (90, 0, 0), 18, bevel=.004)
    b.ball("sky", (.04, .055, .012), (-.035, 1.335, .566), seg=9, rings=5)
    # The flash: a dish on an arm.
    b.beam("steel", (.36, 1.4, -.15), (.5, 1.62, -.1), .045)
    b.lathe("steel", [(0, 0), (.07, .0), (.17, .1), (.185, .11), (.16, .1), (0, .02)], 16, (.5, 1.66, -.06), (90, 0, 0))
    b.ball("lamp", .055, (.5, 1.66, .0), seg=10, rings=6)
    # A shelf for the glass.
    b.disc("gold_d", .24, .035, (0, 1.58, -.2), seg=18)
    g = Part("Legs", pivot=(0, 1.02, 0), sharp=50)
    g.disc("gold_d", .16, .08, (0, .96, -.1), seg=14)
    for k in range(3):
        a = math.tau * k / 3 + math.pi
        g.beam("wood", (math.sin(a) * .1, .98, -.1 + math.cos(a) * .1), (math.sin(a) * .5, .02, -.1 + math.cos(a) * .5), .075, .055)
        g.disc("gold_d", .055, .05, (math.sin(a) * .5, 0, -.1 + math.cos(a) * .5), seg=10)
    return [b, g]


@model("mg_cloth")
def _():
    """The photographer's black cloth, and somepony under it: over the camera's back (its front edge at z -.05, 1.62 up) and a
    rump behind, folds down to .5 off the ground, a yellow fringe. Feet are the game's."""
    p = Part("Cloth", sharp=70)
    sec = []
    rows = [(.12, .34, 1.66), (-.15, .42, 1.70), (-.5, .46, 1.62), (-.85, .5, 1.42), (-1.2, .5, 1.34), (-1.5, .42, 1.24), (-1.66, .22, 1.02)]
    n = 22
    verts, faces, keys = [], [], []
    for j, (z, w, top) in enumerate(rows):
        for i in range(n + 1):
            a = math.pi * i / n
            x = -math.cos(a)
            y = math.sin(a) ** .55
            fold = .035 * math.sin(i * 2.6 + j * .5) * (1 - y)
            verts.append(((w + fold) * (abs(x) ** .75) * (1 if x > 0 else -1), .46 + (top - .46) * y, z - .05 * fold))
    for j in range(len(rows) - 1):
        for i in range(n):
            a = j * (n + 1) + i
            faces.append([a, a + n + 1, a + n + 2, a + 1])
            keys.append("gold" if i in (0, n - 1) else "black" if i % 4 else "black_l")
    base = (len(rows) - 1) * (n + 1)
    faces.append([base + i for i in range(n, -1, -1)])
    keys.append("black")
    p.add(verts, faces, keys)
    # Its inside, so that it is cloth from under it too.
    p.add([(v[0] * .97, v[1] - .015, v[2]) for v in verts], [f[::-1] for f in faces], "black_l")
    return [p]


@model("mg_leg")
def _():
    """One of the four under the cloth: a pony's leg from the knee, .56 high, foot at the origin, tinted."""
    p = Part("Leg", sharp=80)
    p.tube("tint", [(0, .58, 0), (0, .34, .005), (0, .15, 0)], [.1, .092, .105], 14, 2)
    p.lathe("tint", [(0, 0), (.135, 0), (.14, .02), (.125, .1), (.1, .17), (0, .18)], 16)
    return [p]


@model("mg_heart")
def _():
    """The gate of the party for Moon Dancer: two white columns 4.6 apart, 2.9 high, a heart of curled iron 2.6 high between
    them with a pink bow on top, and garland from column to column. Its middle at the origin, it looks along +z."""
    p = Part("Columns", sharp=50)
    for s in (-1, 1):
        x = 2.3 * s
        p.box("pearl_d", (.72, .2, .72), (x, .1, 0), bevel=.03)
        p.box("pearl", (.6, .14, .6), (x, .27, 0), bevel=.03)
        p.staves(["pearl", "pearl", "pearl_d"], [(.23, .34), (.215, 1.2), (.2, 2.5)], 12, .018, .12, (x, 0, 0))
        p.disc("pearl_d", .28, .1, (x, 2.48, 0), seg=16)
        p.box("pearl", (.62, .16, .62), (x, 2.66, 0), bevel=.03)
        # Ivy that has been there longer than the party.
        for k in range(9):
            a = k * 1.1 + s
            p.leaf("leaf_d" if k % 3 else "leaf", .2, .15, (x + math.sin(a) * .22, .4 + k * .13, math.cos(a) * .22), (30, math.degrees(a), 0), rows=3)
    h = Part("Iron", sharp=80)
    def curl(x0, y0, r, turns, s, start):
        pts = []
        for k in range(int(turns * 10) + 1):
            t = k / (turns * 10)
            a = start + s * t * turns * math.tau
            q = r * (1 - .82 * t)
            pts.append((x0 + math.cos(a) * q, y0 + math.sin(a) * q, 0))
        return pts
    for s in (-1, 1):
        # Up from the ground, out, and in to the notch.
        h.tube("night_l", [(0, .25, 0), (.55 * s, .8, 0), (1.05 * s, 1.35, 0), (1.18 * s, 1.95, 0), (.85 * s, 2.42, 0), (.38 * s, 2.42, 0), (0, 2.05, 0)], .045, 8, 5)
        h.tube("night_l", curl(.62 * s, 1.78, .42, 1.6, s, math.pi / 2), .03, 6, 1)
        h.tube("night_l", curl(.36 * s, 1.12, .26, 1.4, -s, -math.pi / 2), .026, 6, 1)
        h.tube("night_l", [(0, .25, 0), (.3 * s, .12, 0), (.62 * s, 0, 0)], .045, 7, 3)
        h.tube("night_l", curl(1.42 * s, 1.0, .3, 1.5, s, math.pi if s > 0 else 0), .026, 6, 1)
    # The bow.
    for s in (-1, 1):
        h.ball("pink", (.3, .2, .09), (.27 * s, 2.52, .06), (0, 0, 22 * s), 14, 8)
        h.ball("pink_d", (.15, .09, .04), (.29 * s, 2.52, .13), (0, 0, 22 * s), 10, 6)
        h.tube("pink", [(0, 2.45, .08), (.16 * s, 2.2, .1), (.12 * s, 2.0, .1), (.26 * s, 1.82, .1)], [.05, .075, .07, .02], 7, 3, .35)
    h.ball("pink_d", (.1, .1, .1), (0, 2.5, .1), seg=12, rings=7)
    g = Part("Garland", sharp=70)
    for s in (-1, 1):
        pts = [(2.3 * s * (1 - k / 8), 2.62 - .5 * math.sin(math.pi * k / 8), .12) for k in range(9)]
        # Twisted paper: a ribbon that turns over and over.
        v, f, ky = [], [], []
        m = 48
        for k in range(m + 1):
            t = k / m
            q = t * 8
            i = min(7, int(q))
            c = Vector(pts[i]).lerp(Vector(pts[i + 1]), q - i)
            a = t * math.tau * 5
            o = Vector((0, math.cos(a), math.sin(a))) * .085
            n = Vector((0, -math.sin(a), math.cos(a))) * .004
            v += [tuple(c + o + n), tuple(c - o + n), tuple(c + o - n), tuple(c - o - n)]
        for k in range(m):
            a = 4 * k
            f += [[a, a + 1, a + 5, a + 4], [a + 2, a + 6, a + 7, a + 3]]
            ky += ["pink" if (k // 5) % 2 else "pink_l"] * 2
        g.add(v, f, ky)
    return [p, h, g]


@model("mg_hat")
def _():
    """A paper party hat with stars, .5 high, its rim round the origin: tinted, white stars, a pompom."""
    p = Part("Hat", sharp=70)
    p.lathe("tint", [(.215, 0), (.012, .46), (0, .465)], 22)
    p.lathe("tint_d", [(0, .43), (.2, .01), (.215, 0)][::-1], 22)
    p.ring("white", .215, .018, (0, .005, 0), seg=22)
    for k in range(9):
        y = [.1, .2, .3][k % 3]
        a = k * 2.2
        r = .215 * (1 - y / .468) + .004
        M = Matrix.Rotation(a, 4, "Y") @ Matrix.Translation((0, y, r)) @ Matrix.Rotation(math.radians(-25), 4, "X")
        p.plate("white", _star_flat(.05 - .008 * (k % 3)), .006, bevel=0, M=M)
    for k in range(9):
        a = k * 2.399
        t = -.6 + k * .19
        p.ball("gold_l" if k % 2 else "white", .035, (math.sin(a) * .045 * (1 - t * t) ** .5, .48 + .04 * t, math.cos(a) * .045 * (1 - t * t) ** .5), seg=7, rings=5)
    return [p]


@model("mg_book")
def _():
    """A big old book, open, .62 across: read from the +z side (its pages look up and toward +z), dark covers with a gold sun
    corner."""
    p = Part("Book", sharp=50)
    for s in (-1, 1):
        p.box("maroon", (.33, .03, .46), (.165 * s, 0, 0), (0, 0, 12 * s), bevel=.01)
        p.box("paper", (.3, .05, .42), (.16 * s, .045, 0), (0, 0, 10 * s), bevel=.012)
        for k in range(6):
            p.box("paper_d", (.2 if k % 3 else .13, .004, .014), (.16 * s, .075 + .001 * k, -.14 + .055 * k), (0, 0, 10 * s), bevel=0)
        p.box("gold", (.07, .036, .07), (.29 * s, .025, .2), (0, 0, 12 * s), bevel=.006)
        p.box("gold", (.07, .036, .07), (.29 * s, .025, -.2), (0, 0, 12 * s), bevel=.006)
    return [p]


@model("mg_photo")
def _():
    """An instant picture's white card, 1.0 wide and 1.06 high, its middle at the origin, wider below; the picture itself (.86 by
    .72, its middle at .06 up and z .02) is the game's. A peg on top to hang it by."""
    p = Part("Card", sharp=40)
    p.plate("white", [(-.5, -.56), (.5, -.56), (.5, .5), (-.5, .5)], .025, bevel=.008)
    p.box("wood_l", (.07, .2, .05), (0, .52, .02), bevel=.012)
    p.box("wood_d", (.075, .03, .055), (0, .53, .02), bevel=.006)
    return [p]


@model("mg_corner")
def _():
    """A finder's corner, .5 each way from the origin along +x and -y (the top left one), tinted."""
    p = Part("Corner", sharp=40)
    p.plate("tint", [(-.04, .04), (-.04, -.5), (.045, -.5), (.045, -.045), (.5, -.045), (.5, .04)][::-1], .05, bevel=.012)
    return [p]


# Doctor Hooves' laboratory ("Slice of Life"): a red-brown machine all dials and pipes, a gramophone's horn, a lever, and the
# teal jar the glowing roses are kept in. And what the one from the future wears in "It's About Time".

def _dial(p, at, r, rot=(0, 0, 0), rim="gold"):
    """A clock's face looking along +z (turned by rot)."""
    M = xf(at, rot)
    T = Matrix.Rotation(math.radians(90), 4, "X")
    p.disc(rim, r, .07, seg=24, bevel=.02, M=M @ T)
    p.disc("cream", r * .86, .012, seg=24, bevel=.003, M=M @ Matrix.Translation((0, 0, .066)) @ T)
    for k in range(12):
        a = math.tau * k / 12
        q = r * .72
        w = r * (.075 if k % 3 == 0 else .04)
        l = r * (.2 if k % 3 == 0 else .13)
        N = M @ Matrix.Translation((math.sin(a) * q, math.cos(a) * q, .08)) @ Matrix.Rotation(-a, 4, "Z")
        p.plate("mahog_d", [(-w / 2, -l / 2), (w / 2, -l / 2), (w / 2, l / 2), (-w / 2, l / 2)], .008, bevel=0, M=N)


def _hand(name, L, w, pivot):
    p = Part(name, pivot=pivot, sharp=40)
    x, y, z = pivot
    p.plate("mahog_d", [(-w, -L * .16), (w, -L * .16), (w * .7, L * .72), (w * 1.9, L * .74), (0, L), (-w * 1.9, L * .74), (-w * .7, L * .72)], .016, pivot, bevel=.003)
    p.disc("gold", w * 2.0, .03, (x, y, z), (90, 0, 0), 12, .008)
    return p


@model("dw_machine")
def _():
    """2.9 high on a 1.5 round foot. The big dials look along +z and -z; "HandA" and "HandB" are their hands (they turn about z),
    "Lever" about x at (.98, 1.0, 0), "Jar" the glass on top."""
    p = Part("Machine", sharp=45)
    p.disc("iron_d", .8, .1, (0, 0, 0), seg=20)
    p.staves(["mahog", "mahog", "maroon"], [(.7, .1), (.74, .3), (.7, .95), (.6, 1.1)], 12, .02, .08)
    p.ring("gold_d", .73, .04, (0, .3, 0), seg=24)
    p.ring("gold_d", .7, .04, (0, .92, 0), seg=24)
    p.disc("maroon_d", .62, .12, (0, 1.06, 0), seg=20)
    for s in (-1, 1):
        _dial(p, (0, 1.68, .13 * s), .58, (0, 0 if s > 0 else 180, 0))
        _dial(p, (.36 * s, .62, .6), .17, (0, 28 * s, 0), "steel")
        _dial(p, (.36 * s, .62, -.6), .17, (0, 180 - 28 * s, 0), "steel")
        # Bells on its shoulders.
        p.lathe("gold", [(.17, 0), (.15, .03), (.12, .13), (.05, .19), (0, .2)], 16, (.45 * s, 2.14, 0), (0, 0, -24 * s))
        p.ball("gold_d", .035, (.53 * s, 2.36, 0), seg=8, rings=5)
        # Pipes up its sides.
        p.tube("gold_d", [(.5 * s, .1, .52), (.62 * s, .5, .5), (.66 * s, 1.2, .3), (.5 * s, 1.35, .12)], .045, 8, 4)
        p.tube("steel", [(.5 * s, .1, -.52), (.64 * s, .6, -.45), (.6 * s, 1.2, -.2)], .04, 8, 4)
    p.box("maroon", (.95, 1.05, .22), (0, 1.62, 0), bevel=.06)
    # Lamps.
    for k in range(5):
        a = math.radians(-50 + 25 * k)
        p.ball("lamp", .05, (math.sin(a) * .74, .78, math.cos(a) * .74), seg=8, rings=5)
        p.ball("lamp", .05, (-math.sin(a) * .74, .78, -math.cos(a) * .74), seg=8, rings=5)
    # The gramophone's horn.
    p.tube("gold_d", [(-.55, 1.1, 0), (-.85, 1.15, 0), (-1.0, 1.4, .05), (-.98, 1.6, .2)], [.06, .055, .05, .06], 10, 4)
    H = aim((-.98, 1.58, .18), (-1.25, 1.95, .8))
    prof = [(.05, 0), (.09, .2), (.18, .42), (.36, .6), (.4, .61), (.36, .58), (.17, .4), (.07, .2), (0, .12)]
    p.lathe("gold", prof, 20, M=H, wave=.04, waves=8, keys=["gold", "gold", "gold_l", "gold_l", "maroon", "maroon", "maroon_d", "maroon_d"])
    l = Part("Lever", pivot=(.98, 1.0, 0), sharp=50)
    l.beam("steel", (.98, .9, 0), (.98, 1.62, .22), .06)
    l.ball("red", .11, (.98, 1.66, .24), seg=12, rings=8)
    p.box("iron", (.32, .26, .3), (.82, .98, 0), bevel=.03)
    j = Part("Jar", pivot=(0, 2.2, 0), sharp=60)
    j.disc("gold_d", .26, .08, (0, 2.16, 0), seg=18)
    j.lathe("glass", [(.2, 2.24), (.31, 2.36), (.33, 2.55), (.27, 2.78), (.17, 2.86), (.19, 2.9)], 18)
    j.lathe("teal", [(.0, 2.25), (.19, 2.25), (.28, 2.36), (.29, 2.42), (0, 2.42)], 18)
    j.disc("gold", .2, .06, (0, 2.88, 0), seg=16)
    return [p, l, j, _hand("HandA", .46, .026, (0, 1.68, .235)), _hand("HandB", .46, .026, (0, 1.68, -.235))]


@model("dw_rose")
def _():
    """A flameless firework: a rose of light .6 across, its middle at the origin, tinted, looking up."""
    p = Part("Rose", sharp=80)
    for ring, (n, R, L, up) in enumerate(((5, .13, .2, .06), (4, .07, .16, .12), (3, .03, .11, .16))):
        for k in range(n):
            a = math.tau * k / n + ring * .5
            M = Matrix.Translation((math.sin(a) * R, up * .6, math.cos(a) * R)) @ Matrix.Rotation(a, 4, "Y") \
                @ Matrix.Rotation(math.radians(58 - 20 * ring), 4, "X")
            p.leaf("tint_l" if ring == 2 else "tint" if ring == 0 else "tint_l", L, .24 - .05 * ring, bend=-.35, fold=-.3, M=M)
    p.ball("tint_l", .06, (0, .1, 0), seg=10, rings=6)
    return [p]


@model("dw_pad")
def _():
    """A clock lying on the ground to stand on, 1.0 round, .1 high; "Plate" is what goes down under you (tinted)."""
    p = Part("Rim", sharp=45)
    p.lathe("gold", [(1.0, 0), (1.02, .05), (.95, .11), (.84, .11), (.82, .04), (0, .04)], 32)
    for k in range(12):
        a = math.tau * k / 12
        p.ball("gold_l" if k % 3 == 0 else "gold_d", .05 if k % 3 == 0 else .03, (math.sin(a) * .9, .11, math.cos(a) * .9), seg=8, rings=5)
    q = Part("Plate", sharp=45)
    q.disc("tint", .81, .1, (0, .02, 0), seg=32, bevel=.02)
    for k in range(12):
        a = math.tau * k / 12
        M = Matrix.Translation((math.sin(a) * .64, .122, math.cos(a) * .64)) @ Matrix.Rotation(a, 4, "Y") @ Matrix.Rotation(math.radians(-90), 4, "X")
        l = .2 if k % 3 == 0 else .12
        q.plate("mahog_d", [(-.03, -l / 2), (.03, -l / 2), (.03, l / 2), (-.03, l / 2)], .008, bevel=0, M=M)
    return [p, q]


@model("dw_patch")
def _():
    """What the one from the future wears: a white bandage round the head and a black patch over one eye. Middle of the band at
    the origin, the face looks along -z (as the ponies do); fitted by the game (drwhooves.gd)."""
    p = Part("Band", sharp=70)
    n = 30
    for lift, tilt in ((0, 0), (.055, .05), (-.05, -.06)):
        pts = [(math.sin(math.tau * k / n) * .43, lift + tilt * math.sin(math.tau * k / n), math.cos(math.tau * k / n) * .43) for k in range(n)]
        p.tube("white" if lift == 0 else "cream", pts, .038, 6, 1, .5, close=True)
    q = Part("Patch", sharp=70)
    q.ball("black", (.15, .17, .05), (-.2, -.27, -.47), (0, 22, 0), 16, 8)
    q.tube("black_l", [(-.33, -.18, -.4), (-.44, -.05, -.15), (-.44, 0, .1)], .02, 6, 3)
    q.tube("black_l", [(-.1, -.14, -.52), (.12, .02, -.47), (.34, .08, -.28)], .02, 6, 3)
    return [p, q]


@model("fl_pool")
def _():
    """The reservoir ("Hurricane Fluttershy"), small: a round stone rim 1.6 out, .34 high, water in it, a mound of foam in the middle."""
    p = Part("Rim", sharp=40)
    n = 16
    for k in range(n):
        a = math.tau * k / n
        p.box("lime_l" if k % 2 else "lime", (.6, .34, .3), (math.sin(a) * 1.48, .17, math.cos(a) * 1.48), (0, math.degrees(a), 0), bevel=.05)
    w = Part("Water", sharp=80)
    w.lathe("water", [(0, .2), (.7, .21), (1.36, .24)][::-1], 32)
    w.ring("water_ll", 1.2, .035, (0, .23, 0), seg=32, squash=.3)
    w.ring("water_l", .75, .04, (0, .21, 0), seg=28, squash=.3)
    return [p, w]


# Night Light: Princess Bingo ("Once Upon a Zeppelin"), and what his daughter's entrance exam made of him ("The Cutie Mark
# Chronicles"): a tall brown-green saguaro in an orange pot, a yellow flower on its crown.

@model("nl_cell")
def _():
    """One square of a bingo card, 1.3 a side, its middle at the origin, the same from +z and -z. "Card" is tinted; "Mark" is the
    stamp in it: a crown in a ring, both sides."""
    c = Part("Card", sharp=40)
    s = .62
    c.plate("tint", [(-s, -s), (s, -s), (s, s), (-s, s)], .06, bevel=.02)
    f = Part("Frame", sharp=40)
    for a, b in (((-.65, -.65), (.65, -.65)), ((.65, -.65), (.65, .65)), ((.65, .65), (-.65, .65)), ((-.65, .65), (-.65, -.65))):
        f.beam("violet", (a[0], a[1], 0), (b[0], b[1], 0), .07, .1)
    for x in (-.65, .65):
        for y in (-.65, .65):
            f.ball("gold", .075, (x, y, 0), seg=10, rings=6)
    m = Part("Mark", sharp=40)
    for z in (-1, 1):
        m.ring("grape", .47, .04, (0, 0, .045 * z), (90, 0, 0), 28, 6, .4)
        crown = [(-.28, -.2), (.28, -.2), (.33, .2), (.16, .02), (0, .28), (-.16, .02), (-.33, .2)]
        m.plate("grape", crown, .02, (0, 0, .045 * z), bevel=0)
        for x, y in ((-.33, .22), (0, .31), (.33, .22)):
            m.ball("grape", (.045, .045, .02), (x, y, .045 * z), seg=9, rings=5)
    return [f, c, m]


@model("nl_cage")
def _():
    """The brass ball cage: 1.35 high, "Cage" (pivot at its middle, turns about z) on a stand, balls in it, a bowl before it."""
    p = Part("Stand", sharp=45)
    p.box("grape_d", (.95, .1, .6), (0, .05, 0), bevel=.03)
    p.box("gold", (.99, .04, .64), (0, .1, 0), bevel=.012)
    for s in (-1, 1):
        p.tube("gold_d", [(0, .1, .3 * s), (0, .5, .36 * s), (0, .82, .36 * s)], .035, 8, 3)
    p.lathe("gold", [(.05, .1), (.17, .13), (.2, .22), (.185, .22), (.15, .15), (0, .13)], 18, (.3, 0, .18))
    p.ball("grape_l", .085, (.3, .24, .18), seg=12, rings=7)
    c = (0, .84, 0)
    q = Part("Cage", pivot=c, sharp=60)
    for k in range(7):
        a = math.pi * k / 7
        q.ring("gold", .38, .013, c, (90, 0, 0) if k == 0 else (math.degrees(a) + 90, 0, 0), 26, 5)
    for z, r in ((-.2, .32), (.2, .32), (0, .385)):
        q.ring("gold_l", r, .012, (0, .84, z), (90, 0, 0), 24, 5)
    q.tube("gold_d", [(0, .84, -.4), (0, .84, .46)], .03, 8, 1)
    q.beam("gold_d", (0, .84, .46), (.2, .84, .46), .035)
    q.ball("grape", .05, (.2, .84, .5), seg=9, rings=6)
    cols = ["pink", "sky", "sun", "leaf_l", "grape_l", "red", "white", "orange"]
    for k in range(14):
        a = k * 2.4
        r = .24 * math.sqrt((k % 7 + 1) / 7)
        q.ball(cols[k % 8], .075, (math.sin(a) * r, .7 + .07 * (k // 7) + .05 * math.cos(a * 2), math.cos(a) * r), seg=9, rings=6)
    return [p, q]


@model("nl_cactus")
def _():
    """What became of him: a saguaro 2.9 high in a pot. "Pot"; "Cactus" (pivot on the soil, so that it may sway); "Flower"."""
    t = Part("Pot", sharp=45)
    t.lathe("orange", [(.42, 0), (.44, .04), (.56, .5), (.55, .52)], 22)
    t.lathe("sun_d", [(.56, .5), (.64, .5), (.65, .64), (.54, .64), (.5, .56)], 22)
    t.lathe("soil", [(.53, .57), (.3, .6), (0, .61)], 18)
    c = Part("Cactus", pivot=(0, .58, 0), sharp=30)
    c.staves(["cactus", "cactus", "cactus_d"], [(.3, .56), (.33, .9), (.34, 1.8), (.31, 2.4), (.2, 2.72), (.06, 2.84), (.01, 2.85)], 11, .05, .2)
    for s, y, h in ((-1, 1.25, .75), (1, 1.6, .6)):
        c.tube("cactus", [(.24 * s, y, 0), (.52 * s, y - .02, 0), (.66 * s, y + .14, 0), (.68 * s, y + h * .6, 0), (.67 * s, y + h, 0)], [.15, .17, .175, .17, .1], 11, 4)
        c.ball("cactus", (.115, .09, .115), (.67 * s, y + h, 0), seg=11, rings=6)
    # Prickles.
    for k in range(80):
        a = math.tau * ((k * 7) % 11 + .5) / 11
        y = .75 + 1.85 * ((k * 0.618) % 1)
        r = .335 if y < 2.2 else .335 - (y - 2.2) * .22
        x, z = math.sin(a), math.cos(a)
        for d in (-.12, .12):
            c.beam("cream", (x * r, y, z * r), (x * (r + .11) + z * d * .5, y + .03, z * (r + .11) - x * d * .5), .013, bevel=0)
    # A crescent, where his is.
    c.plate("gold_l", [(.13 * math.cos(math.radians(a)), .13 * math.sin(math.radians(a))) for a in range(60, 301, 20)]
            + [(.05 + .105 * math.cos(math.radians(a)), .105 * math.sin(math.radians(a))) for a in range(290, 69, -20)], .02, (0, 1.25, .35), bevel=0)
    f = Part("Flower", pivot=(0, 2.82, 0), sharp=60)
    for k in range(9):
        f.leaf("sun", .27, .15, (0, 2.83, 0), (0, 0, 0), bend=.35, fold=.2, rows=4,
               M=Matrix.Translation((0, 2.83, 0)) @ Matrix.Rotation(math.tau * k / 9, 4, "Y") @ Matrix.Rotation(math.radians(48), 4, "X"))
    f.ball("orange", (.09, .06, .09), (0, 2.88, 0), seg=12, rings=6)
    return [t, c, f]


@model("nl_bloom")
def _():
    """The yellow flower alone, .5 across, to go on somepony's head; its stalk's foot at the origin."""
    f = Part("Bloom", sharp=60)
    f.tube("cactus", [(0, 0, 0), (0, .1, 0)], .03, 7, 1)
    for k in range(9):
        f.leaf("sun", .27, .15, bend=.35, fold=.2, rows=4,
               M=Matrix.Translation((0, .1, 0)) @ Matrix.Rotation(math.tau * k / 9, 4, "Y") @ Matrix.Rotation(math.radians(48), 4, "X"))
    f.ball("orange", (.09, .06, .09), (0, .15, 0), seg=12, rings=6)
    return [f]
