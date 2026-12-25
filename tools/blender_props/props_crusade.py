"""The Cutie Mark Crusaders' things (game/world/crusaders.gd, crusade_jobs.gd), from the wiki's pictures ("The Show Stoppers",
"The Cutie Mark Chronicles", "Stare Master", "One Bad Apple", "Call of the Cutie"). Run by build_game_props.py, in its
namespace. Only colors the palette has already."""


def _heart(s):
    out = []
    for k in range(20):
        t = math.tau * k / 20
        out.append((s * .062 * 16 * math.sin(t) ** 3, s * .062 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))))
    return out[::-1]


def _circle(r, n=18, x=0, y=0):
    return [(x + r * math.cos(math.tau * k / n), y + r * math.sin(math.tau * k / n)) for k in range(n)]


def _smile(p, x, y, z, r):
    """What the sun of Sunny Acres does, big enough to be seen from where you stand."""
    for s in (-1, 1):
        p.plate("rubber", _circle(.12 * r, 12, s * .25 * r, .16 * r), .02, (x, y, z), bevel=0)
    pts = []
    for a in range(-65, 66, 13):
        pts.append((math.sin(math.radians(a)) * r * .44, -math.cos(math.radians(a)) * r * .44))
    for a in range(65, -66, -13):
        pts.append((math.sin(math.radians(a)) * r * .36, -math.cos(math.radians(a)) * r * .3))
    p.plate("rubber", [(q[0], q[1] + r * .02) for q in pts], .02, (x, y, z), bevel=0)


def _signs(s, d=.02):
    """The mind readers' four, each a part of its own (and one that nopony put there), facing +z, `s` big."""
    out = []
    q = Part("Star", sharp=50)
    q.plate("blue", star_pts(s, s * .45), d, bevel=.004)
    out.append(q)
    q = Part("Heart", sharp=50)
    q.plate("red", _heart(s), d, bevel=.004)
    out.append(q)
    q = Part("Clover", sharp=50)
    for a in (90, 210, 330):
        q.plate("leaf", _circle(s * .42, 14, s * .42 * math.cos(math.radians(a)), s * .42 * math.sin(math.radians(a)) + s * .08), d, bevel=.004)
    q.plate("leaf_d", [(-s * .06, -s * .9), (s * .1, -s * .9), (s * .05, 0), (-s * .05, 0)], d * .8, bevel=.003)
    out.append(q)
    q = Part("Moon", sharp=50)
    pts = [(s * .85 * math.cos(math.radians(a)), s * .85 * math.sin(math.radians(a))) for a in range(60, 301, 16)]
    pts += [(s * .3 + s * .62 * math.cos(math.radians(a)), s * .62 * math.sin(math.radians(a))) for a in range(262, 97, -16)]
    q.plate("violet", pts, d, bevel=.003)
    out.append(q)
    return out


@model("cmc_wagon")
def _():
    """The little red wagon Scootaloo tows them in, 1.5 long, .85 wide, its handle toward -z. On the ground."""
    p = Part("Wagon", sharp=45)
    p.box("red_d", (.78, .06, 1.36), (0, .36, 0), bevel=.02)
    for s in (-1, 1):
        p.box("red", (.05, .27, 1.42), (s * .4, .5, 0), (0, 0, -s * 7), bevel=.02)
        p.box("white", (.056, .04, 1.44), (s * .418, .64, 0), (0, 0, -s * 7), bevel=.014)
    for s in (-1, 1):
        p.box("red", (.8, .27, .05), (0, .5, s * .69), bevel=.02)
        p.box("white", (.84, .04, .056), (0, .64, s * .7), bevel=.014)
    for z in (-.46, .46):
        p.tube("iron", [(-.46, .2, z), (.46, .2, z)], .025, 6, 1)
        p.box("iron", (.3, .14, .08), (0, .28, z), bevel=.01)
        for s in (-1, 1):
            q = Part("t")
            q.lathe("rubber", [(.1, -.045), (.18, -.045), (.2, -.02), (.2, .02), (.18, .045), (.1, .045)], 18)
            q.lathe("steel", [(0, -.05), (.09, -.05), (.12, -.03), (.12, .03), (.09, .05), (0, .05)], 14)
            q.ball("red", (.04, .065, .04), (0, 0, 0), seg=8, rings=5)
            p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((s * .47, .2, z), (0, 0, 90)))
    p.tube("iron", [(0, .27, -.5), (0, .3, -.8), (0, .55, -1.35)], .024, 7, 2)
    p.tube("iron", [(-.13, .56, -1.36), (.13, .56, -1.36)], .028, 7, 1)
    p.ball("straw", (.33, .06, .6), (0, .41, 0), seg=12, rings=5)
    return [p]


@model("cmc_board")
def _():
    """What they have tried: a board nailed up out of planks on two sticks, 1.9 wide, 2.0 high, front +z. Nine paper
    cards, a little picture on each; X0 to X8 are the red crosses, S0 to S8 a sun instead of one. "You": the fourth
    hoofprint in the row along the top."""
    p = Part("Board", sharp=45)
    for s in (-1, 1):
        p.beam("bark", (s * .74, -.15, -.05), (s * .78, 2.02, -.05), .09)
    for k in range(5):
        p.box(["wood", "wood_l", "wood", "wood_d", "wood_l"][k], (1.9 + .06 * (k % 2), .27, .05), (.02 * (-1) ** k, .62 + .28 * k, 0), (0, 0, [1, -.8, .5, -1, .8][k]), bevel=.015)
    out = [p]
    at = [((k % 3 - 1) * .56, 1.36 - (k // 3) * .37) for k in range(9)]
    tilt = [4, -3, 2, -4, 3, -2, 5, -3, 2]
    for k, (x, y) in enumerate(at):
        p.box("paper", (.46, .32, .012), (x, y, .036), (0, 0, tilt[k]), bevel=.003)
        p.ball("red_d", .016, (x, y + .14, .05), seg=6, rings=4)
        X = Part("X%d" % k, sharp=45)
        for a in (38, -38):
            X.box("red", (.44, .045, .014), (x, y, .066), (0, 0, a), bevel=.005)
        out.append(X)
        S = Part("S%d" % k, sharp=50)
        S.plate("gold", _circle(.13, 18), .012, (x, y, .066), bevel=.003)
        small_sun(S, (x, y, .074), .12, (0, 0, 0))
        out.append(S)
    z = .048
    def pic(k, key, pts, dz=0.0):
        p.plate(key, [(at[k][0] + a, at[k][1] + b) for a, b in pts], .008, (0, 0, z + dz), bevel=.001)
    # A pig; a taffy; a card; a hammer; a helmet; a cannon; a pumpkin; a glider; a line.
    pic(0, "pink", _circle(.09, 14)); pic(0, "pink_d", _circle(.045, 10), .006)
    pic(1, "pink_d", _circle(.065, 12)); pic(1, "teal", [(-.15, .06), (-.15, -.06), (-.06, 0)]); pic(1, "teal", [(.15, -.06), (.15, .06), (.06, 0)])
    pic(2, "blue", star_pts(.1, .045))
    pic(3, "wood_d", [(-.02, -.12), (.02, -.12), (.02, .05), (-.02, .05)]); pic(3, "iron", [(-.09, .03), (.09, .03), (.09, .1), (-.09, .1)], .004)
    pic(4, "gold_d", _circle(.095, 14)); pic(4, "water_l", _circle(.05, 12), .006)
    pic(5, "blue", [(-.13, -.06), (.1, .02), (.07, .11), (-.15, .03)]); pic(5, "black", _circle(.05, 10, -.04, -.07), .006)
    pic(6, "orange", _circle(.1, 14)); pic(6, "leaf_d", [(-.02, .08), (.02, .08), (.03, .14), (-.01, .14)], .004)
    pic(7, "sand_d", [(-.18, -.05), (0, .0), (.18, -.05), (0, .1)])
    pic(8, "straw_d", [(-.17, .1), (-.17, .08), (.17, -.04), (.17, -.02)]); pic(8, "violet", _circle(.035, 10, .0, .0), .004)
    # Who they are: a hoofprint each, in her color. There is room for one more.
    for k, key in enumerate(("gold_l", "white", "orange")):
        p.ring(key, .06, .024, (-.42 + .28 * k, 1.735, .045), (90, 0, 0), 12, 5)
    y = Part("You", sharp=60)
    y.ring("pink", .066, .027, (.42, 1.735, .045), (90, 0, 0), 12, 5)
    y.plate("pink", star_pts(.05, .022), .012, (.42, 1.735, .045), bevel=.002)
    return out + [y]


@model("cmc_helmet")
def _():
    """A foal's crash helmet: her crown at the origin, her front -z. m_tint the shell; "Stripes" are Scootaloo's."""
    p = Part("Helmet", sharp=70)
    prof = [(.335, -.13), (.345, -.03), (.32, .08), (.24, .18), (.12, .235), (0, .25)]
    p.lathe("tint", prof, 24, M=xf((0, 0, .02), (0, 0, 0), (1, 1, 1.12)))
    p.lathe("tint_d", [(.3, -.135), (.35, -.14), (.355, -.115), (.335, -.1)], 24, M=xf((0, 0, .02), (0, 0, 0), (1, 1, 1.12)))
    s = Part("Stripes", sharp=70)
    for a in (-34, 0, 34):
        pts = []
        for k in range(9):
            t = math.pi * k / 8
            r = .348
            pts.append((math.sin(math.radians(a)) * r * math.sin(t) * .8, .245 * math.sin(t) * math.cos(math.radians(a * .7)) + .012, .02 - math.cos(t) * r * 1.1))
        s.tube("white", pts, .04, 6, 2, .3)
    return [p, s]


@model("cmc_perch")
def _():
    """Their zip line's stand: a trunk with a plank floor round it 3.6 up, a ladder on its -x side, and the rope tied round
    it at 5.0. The line goes off toward +z."""
    p = Part("Perch", sharp=60)
    p.tube("bark", [(0, -.3, 0), (.03, 1.2, .0), (-.03, 3.0, .0), (.02, 4.6, 0), (0, 5.8, .03)], [.42, .33, .28, .24, .17], 12, 3)
    p.disc("wood_l", .17, .02, (0, 5.79, .03), seg=12)
    for k in range(5):
        a = math.tau * k / 5 + .3
        p.tube("bark_d", [(.2 * math.cos(a), .25, .2 * math.sin(a)), (.62 * math.cos(a), -.06, .62 * math.sin(a))], [.13, .05], 7, 2)
    for k in range(6):
        p.box(["wood", "wood_l", "wood_d"][k % 3], (1.9, .07, .28), (.0, 3.6, -.55 + .3 * k), (0, [0, 2, -1, 1, -2, 0][k], 0), bevel=.015)
    for s in (-1, 1):
        p.beam("wood_d", (s * .75, 3.55, .2), (s * .12, 2.7, .1), .09)
        p.beam("wood_dd", (s * .2 - 1.02, -.1, .15), (s * .2 - .95, 3.75, .15), .07)
    for k in range(9):
        p.beam("wood", (-1.24, .3 + .4 * k, .15), (-.74, .3 + .4 * k, .15), .06, .05)
    for k in range(3):
        p.ring("straw", .25, .035, (0, 4.93 + .07 * k, .02), (3, 0, 0), 14, 6)
    p.leaf("leaf", .9, .5, (.1, 5.7, 0), (30, 40, 0)); p.leaf("leaf_d", .8, .45, (-.05, 5.7, 0), (-20, 0, 40)); p.leaf("leaf_l", .8, .45, (0, 5.7, 0), (10, -80, -40))
    return [p]


@model("cmc_rope")
def _():
    """A meter of yellow rope along +z from the origin, to be pulled as long as it has to be."""
    p = Part("Rope", sharp=70)
    p.tube("straw", [(0, 0, 0), (0, 0, 1)], .035, 7, 1)
    return [p]


@model("cmc_taffy")
def _():
    """A meter of taffy along +z from the origin, striped, to be pulled."""
    p = Part("Taffy", sharp=70)
    n = 16
    for j, key in enumerate(("pink", "white", "pink_l")):
        a = math.tau * j / 3
        p.tube(key, [(.06 * math.cos(a + k * .55), .06 * math.sin(a + k * .55), k / n) for k in range(n + 1)], .075, 7, 1)
    return [p]


@model("cmc_puller")
def _():
    """Sugarcube Corner's taffy machine, wheeled out of doors, 1.7 high: a teal drum with a lid, a glass gauge, a spout, and
    before it the hook. "Crank" turns about z at (0, 1.0, .5)."""
    p = Part("Machine", sharp=50)
    p.lathe("teal", [(0, .22), (.62, .22), (.66, .3), (.66, 1.25), (.6, 1.33), (.4, 1.36)], 22, keys=["teal_d", "teal_d", "teal", "teal_l", "teal_d"])
    p.lathe("steel", [(.67, .5), (.69, .52), (.69, .58), (.67, .6)], 22)
    p.lathe("steel", [(.67, 1.1), (.69, 1.12), (.69, 1.18), (.67, 1.2)], 22)
    p.lathe("pink", [(.41, 1.34), (.44, 1.4), (.3, 1.55), (.1, 1.62), (0, 1.63)], 18)
    p.ball("gold", .07, (0, 1.68, 0), seg=10, rings=7)
    for k in range(4):
        a = math.tau * k / 4 + .78
        p.beam("teal_d", (.5 * math.cos(a), .3, .5 * math.sin(a)), (.6 * math.cos(a), 0, .6 * math.sin(a)), .12)
    p.disc("water_ll", .15, .03, (-.38, .9, .52), (90, -36, 0), seg=16)
    p.ring("steel", .15, .025, (-.39, .9, .54), (90, -36, 0), 16, 6)
    p.tube("steel", [(.42, 1.3, 0), (.72, 1.5, 0), (.86, 1.35, 0)], .05, 8, 2)
    c = Part("Crank", pivot=(0, 1.0, .5), sharp=50)
    c.tube("steel", [(0, 1.0, .5), (0, 1.0, .85)], .045, 8, 1)
    c.box("gold", (.6, .1, .06), (0, 1.0, .84), bevel=.02)
    for s in (-1, 1):
        c.tube("steel", [(s * .24, 1.0, .85), (s * .24, 1.0, 1.05), (s * .3, 1.02, 1.12)], .035, 7, 2)
    return [p, c]


@model("cmc_table")
def _():
    """Their little round table, orange, .75 high."""
    p = Part("Table", sharp=50)
    p.disc("orange", .72, .07, (0, .68, 0), seg=24)
    p.disc("wood_l", .64, .012, (0, .75, 0), seg=24)
    for k in range(3):
        a = math.tau * k / 3 + .5
        p.beam("orange_d", (.32 * math.cos(a), .7, .32 * math.sin(a)), (.5 * math.cos(a), 0, .5 * math.sin(a)), .08)
    return [p]


@model("cmc_card")
def _():
    """A card to read minds with, .8 by 1.05, standing on its foot, face +z. One part a sign: Star, Heart, Clover, Moon;
    and Smile, which is not one of theirs."""
    p = Part("Card", sharp=45)
    p.plate("paper", round_rect(.8, 1.05, .1), .03, (0, .56, 0), bevel=.008)
    p.plate("violet", round_rect(.7, .95, .08), .012, (0, .56, -.02), bevel=.004)
    out = [p]
    for q in _signs(.3, .02):
        q.v = [Vector((v[0], v[1] + .56, v[2] + .024)) for v in q.v]
        out.append(q)
    s = Part("Smile", sharp=50)
    s.plate("gold", _circle(.3, 26), .012, (0, .56, .02), bevel=.004)
    small_sun(s, (0, .56, .03), .3, (0, 0, 0))
    _smile(s, 0, .56, .07, .34)
    return out + [s]


@model("cmc_rug")
def _():
    """A round mat 1.7 across, lying on the grass, one sign on it: Star, Heart, Clover, Moon (up is -z)."""
    p = Part("Rug", sharp=45)
    p.disc("cream", .85, .03, seg=28)
    p.ring("wood_d", .83, .03, (0, .02, 0), seg=28, rs=5)
    out = [p]
    for q in _signs(.55, .02):
        q.v = [Vector((v[0], .042 + v[2], -v[1])) for v in q.v]
        out.append(q)
    return out


@model("cmc_hammer")
def _():
    """A hammer, .5 long, its head up at +y, its handle's end the origin."""
    p = Part("Hammer")
    p.tube("wood_l", [(0, 0, 0), (0, .42, 0)], [.03, .024], 7, 1)
    p.box("iron", (.26, .1, .1), (0, .45, 0), bevel=.02)
    return [p]


@model("cmc_sculpt")
def _():
    """"It's a table." What three foals with hammers make of one (Stare Master): a tall blue thing, 2.9 high, planks every way.
    P0 to P3, from the ground up; "Legs" is the table it was."""
    rnd = random.Random(12)
    out = []
    L = Part("Legs", sharp=45)
    L.disc("blue", .62, .08, (0, .5, 0), (0, 0, 14), seg=18)
    L.beam("blue_d", (-.3, .4, .1), (-.42, 0, .2), .09); L.beam("blue_d", (.35, .55, .1), (.42, 0, .25), .09)
    out.append(L)
    rows = [(.0, .75, 1.1), (.65, .7, .95), (1.3, .75, .85), (2.0, .85, .6)]
    for k, (y, h, w) in enumerate(rows):
        q = Part("P%d" % k, pivot=(0, y, 0), sharp=45)
        for j in range(5):
            a = rnd.uniform(-60, 60) + (90 if j % 2 else 0)
            q.box(["blue", "sky", "blue_d", "blue", "sky"][j], (w * rnd.uniform(.7, 1.05), .15, .06), (rnd.uniform(-.12, .12), y + h * (j + .5) / 5, rnd.uniform(-.16, .16)), (rnd.uniform(-14, 14), rnd.uniform(-50, 50), a), bevel=.015)
        for j in range(4):
            x, z = rnd.uniform(-.3, .3), rnd.uniform(-.2, .2)
            q.tube("steel", [(x, y + h * .5, z), (x * 1.3, y + h * .5 + .05, z + .18)], [.012, .02], 5, 1)
        out.append(q)
    f = out[-1]
    f.disc("blue", .4, .06, (.05, 2.83, 0), (0, 0, -24), seg=16)
    return out


@model("cmc_mask")
def _():
    """A diver's helmet out of a copper pot: her head at the origin, her front -z."""
    p = Part("Mask", sharp=60)
    p.ball("gold_d", (.43, .43, .47), (0, .05, -.02), seg=20, rings=13)
    p.ring("gold", .4, .05, (0, -.28, 0), seg=20, rs=7)
    p.disc("water_ll", .22, .03, (0, .05, -.47), (90, 0, 0), seg=18)
    p.ring("gold", .23, .045, (0, .05, -.47), (90, 0, 0), 18, 7)
    for s in (-1, 1):
        p.disc("water_l", .12, .03, (s * .42, .07, -.02), (0, 0, 90), seg=14)
        p.ring("gold", .13, .03, (s * .43, .07, -.02), (0, 0, 90), 14, 6)
    p.tube("iron", [(0, .44, .05), (0, .6, .1), (0, .62, .2)], .05, 8, 2)
    return [p]


@model("cmc_plug")
def _():
    """The plug of the lake: a black rubber bath plug .8 across with a ring in it and an end of chain. On the ground."""
    p = Part("Plug", sharp=50)
    p.lathe("rubber", [(0, 0), (.36, 0), (.4, .06), (.46, .34), (.52, .36), (.52, .46), (.46, .5), (0, .5)], 24, keys=["rubber", "rubber", "rubber", "rubber_l", "rubber_l", "rubber", "rubber"])
    p.ring("steel", .13, .03, (0, .6, 0), (90, 0, 0), 14, 7)
    for k in range(7):
        p.ring("steel", .07, .02, (.12 + .11 * k, .66 - .1 * k if k < 6 else .03, .05 * math.sin(k * 2)), (90 if k % 2 else 0, 0, 40), 10, 5)
    return [p]


@model("cmc_float")
def _():
    """Their float for the Summer Harvest Parade ("One Bad Apple"): a pumpkin with doors and windows on four wheels, 2.6
    high, going toward -z. "Shell" comes off; "Wheels" is the cart under it."""
    c = Part("Wheels", sharp=45)
    c.box("wood", (1.5, .12, 2.1), (0, .55, 0), bevel=.03)
    c.beam("wood_d", (0, .55, -1.0), (0, .7, -1.75), .1)
    for z in (-.75, .75):
        c.tube("wood_dd", [(-.95, .42, z), (.95, .42, z)], .05, 7, 1)
        for s in (-1, 1):
            q = Part("t")
            cart_wheel(q, (0, 0, 0), .42, .09, "wood_d", "gold", 8)
            c.add(q.v, q.f, [q.mats[m] for m in q.m], xf((s * .92, .42, z), (0, 90, 0)))
    p = Part("Shell", pivot=(0, 1.5, 0), sharp=70)
    for k in range(10):
        a = math.tau * k / 10
        p.ball("orange" if k % 2 else "carrot", (.52, .92, .52), (.58 * math.sin(a), 1.5, .66 * math.cos(a)), seg=14, rings=10)
    p.tube("leaf_d", [(0, 2.3, 0), (.03, 2.5, .02), (.16, 2.66, .05)], [.13, .08, .06], 8, 2)
    p.leaf("leaf", .7, .45, (.05, 2.4, 0), (70, 50, 0)); p.leaf("leaf_l", .6, .4, (-.05, 2.4, 0), (70, -120, 0))
    for s in (-1, 1):
        p.disc("wood_d", .3, .05, (s * 1.06, 1.55, 0), (0, 0, 90), seg=16)
        p.disc("lamp", .23, .06, (s * 1.07, 1.55, 0), (0, 0, 90), seg=16)
        p.box("wood_d", (.05, .5, .04), (s * 1.12, 1.55, 0), bevel=.01); p.box("wood_d", (.05, .04, .5), (s * 1.12, 1.55, 0), bevel=.01)
    p.box("wood_d", (.62, .82, .06), (0, 1.25, 1.17), bevel=.05)
    p.ball("gold", .05, (.2, 1.25, 1.22), seg=8, rings=5)
    return [c, p]


@model("cmc_wreck")
def _():
    """What is left of the pumpkin: half of it, on its side, hollow, .95 high, and three bits. A hen would fit."""
    p = Part("Wreck", sharp=60)
    prof = [(.95, 0), (.98, .1), (.92, .5), (.7, .85), (.35, 1.02), (0, 1.06)]
    p.lathe("orange", prof, 20, M=xf((0, .72, 0), (78, 0, 0)), wave=.05, waves=10, keys=["carrot", "orange", "carrot", "orange", "carrot"])
    p.lathe("gold_l", [(0, .92), (.33, .9), (.62, .74), (.82, .44), (.88, .1), (.95, 0)], 20, M=xf((0, .72, 0), (78, 0, 0)), wave=.05, waves=10)
    for k, (x, z, r) in enumerate(((1.5, .3, 20), (-1.4, .5, 130), (.6, 1.6, 250))):
        p.rock("orange" if k % 2 else "carrot", (.6, .16, .4), (x, .08, z), (0, r, 8), seed=k + 3)
        p.ball("gold_l", (.2, .05, .13), (x, .17, z), (0, r, 8), seg=8, rings=5)
    return [p]


@model("cmc_glider")
def _():
    """The hang glider of "Call of the Cutie", tan cloth on sticks like a bat's wings, 3.8 across, its nose -z, the origin where
    she hangs. "WingR" (x > 0) comes off."""
    out = []
    for s, name in ((-1, "WingL"), (1, "WingR")):
        p = Part(name, pivot=(0, .8, 0), sharp=40)
        # nose, tip, and the scallops of the hem back to the middle
        rim = [(0, .8, -.75), (1.0, .92, -.42), (1.9, .85, .15), (1.45, .84, .28), (1.25, .82, .62), (.8, .82, .5), (.55, .8, .85), (.28, .8, .7), (0, .8, 1.0)]
        rim = [(x * s, y, z) for x, y, z in rim]
        mid = (.5 * s, .95, .05)
        v = [mid] + rim
        f = [[0, i, i + 1] if s < 0 else [0, i + 1, i] for i in range(1, len(rim))]
        p.add(v, f, "sand")
        p.add([(a, b - .02, c) for a, b, c in v], [g[::-1] for g in f], "sand_d")
        p.tube("wood_d", [rim[0], rim[1], rim[2]], .035, 7, 2)
        for q in (rim[4], rim[6]):
            p.tube("wood_d", [rim[0], mid, q], .024, 6, 2)
        out.append(p)
    p = out[0]
    p.tube("wood_d", [(0, .78, -.78), (0, .8, 1.05)], .035, 7, 1)
    for s in (-1, 1):
        p.tube("wood", [(0, .8, -.1), (s * .42, 0.0, -.3)], .025, 6, 1)
    p.tube("wood", [(-.44, 0.0, -.3), (.44, 0.0, -.3)], .028, 6, 1)
    return out


@model("cmc_box")
def _():
    """A present from Sunny Acres: a yellow box with a white band, .9 wide, the sun on its front (+z). "Lid" comes off."""
    p = Part("Box", sharp=45)
    p.box("sun", (.9, .6, .66), (0, .3, 0), bevel=.03)
    p.box("white", (.92, .12, .68), (0, .3, 0), bevel=.02)
    small_sun(p, (0, .32, .35), .24, (0, 0, 0))
    _smile(p, 0, .32, .385, .26)
    l = Part("Lid", pivot=(0, .62, 0), sharp=45)
    l.box("sun_d", (.98, .12, .74), (0, .66, 0), bevel=.03)
    bow_shape(l, "white", "pearl_d", "white", .5, False)
    return [p, l]


@model("cmc_splat")
def _():
    """A splat 1.6 across, flat on the ground, m_tint: sap, mud or taffy."""
    p = Part("Splat", sharp=70)
    rnd = random.Random(8)
    pts = []
    for k in range(22):
        a = math.tau * k / 22
        r = .5 + (.28 if k % 3 == 0 else 0) * rnd.uniform(.5, 1.2) + rnd.uniform(-.05, .05)
        pts.append((r * math.cos(a), r * math.sin(a)))
    p.plate("tint", pts, .05, (0, .015, 0), (-90, 0, 0), bevel=.02)
    p.ball("tint_l", (.24, .03, .14), (-.12, .035, -.1), seg=12, rings=5)
    for k in range(4):
        a = 1.3 * k + .4
        p.ball("tint", (.09, .035, .07), (.86 * math.cos(a), .02, .86 * math.sin(a)), seg=9, rings=5)
    return [p]


@model("cmc_needles")
def _():
    """Pine needles, a pinch of them stuck every way in a lump, .3 across."""
    p = Part("Needles", sharp=60)
    rnd = random.Random(3)
    for k in range(12):
        d = Vector((rnd.uniform(-1, 1), rnd.uniform(-.2, 1), rnd.uniform(-1, 1))).normalized() * rnd.uniform(.12, .2)
        p.tube(["leaf_d", "pine", "leaf"][k % 3], [(0, 0, 0), tuple(d)], [.012, .004], 4, 1)
    return [p]


@model("cmc_feather")
def _():
    """What was in the mattress: a white feather, .36 long, along +y from its quill, its face +z."""
    p = Part("Feather", sharp=60)
    p.leaf("white", .32, .12, at=(0, .04, 0), bend=.18, fold=.2)
    p.tube("white", [(0, -.05, 0), (0, .06, .002), (0, .2, .012)], .006, 5, 3)
    return [p]


@model("cmc_trunk")
def _():
    """A young tree's trunk to hang a bough on, 2.5 high, its top at the origin's height plus 2.5, a tuft on it."""
    p = Part("Trunk", sharp=60)
    p.tube("bark", [(0, 0, 0), (.05, .8, .02), (-.03, 1.7, 0), (0, 2.6, 0)], (.2, .13), 9, 3)
    for k in range(4):
        a = math.tau * k / 4 + .4
        p.beam("bark", (math.sin(a) * .1, .22, math.cos(a) * .1), (math.sin(a) * .38, .0, math.cos(a) * .38), .1)
    leafy(p, [((0, 2.85, -.1), .5), ((-.3, 2.7, -.35), .36), ((.32, 2.75, -.3), .36)], 34, .34, .2)
    return [p]
