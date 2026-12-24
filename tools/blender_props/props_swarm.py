"""The parasprites and the one-mare band (world/swarm.gd; the show's season 1, "Swarm of the Century"). Run by
build_game_props.py, in its namespace.

A PARASPRITE is a ball of fluff with great wet eyes, four gauzy wings and stubs for feet. It is adorable. Then there
are two of it."""


def _sprite(near):
    p = Part("Body", sharp=80)
    p.ball("tint", (.165, .155, .16), (0, 0, 0), seg=18 if near else 10, rings=12 if near else 6)
    p.ball("tint_l", (.11, .085, .05), (0, -.06, .115), seg=14 if near else 7, rings=8 if near else 4)
    for s in (-1, 1):
        p.ball("white", (.066, .08, .035), (.066 * s, .035, .125), seg=14 if near else 7, rings=8 if near else 4)
        p.ball("night_d", (.036, .05, .02), (.054 * s, .032, .15), seg=10 if near else 6, rings=6 if near else 3)
        if near:
            p.ball("white", (.012, .015, .008), (.066 * s, .055, .168), seg=6, rings=4)
            p.ball("white", (.006, .008, .006), (.044 * s, .012, .169), seg=6, rings=4)
            p.ball("tint_d", (.03, .02, .035), (.06 * s, -.145, .04), seg=8, rings=5)
    if near:
        p.tube("night_d", [(-.03, -.052, .163), (0, -.064, .166), (.03, -.052, .163)], .006, 5, 3)
    out = [p]
    for s, n in ((-1, "WingL"), (1, "WingR")):
        w = Part(n, pivot=(.1 * s, .06, -.06), sharp=60)
        w.ball("white", (.13, .012, .07), (.21 * s, .12, -.08), seg=12 if near else 6, rings=5 if near else 3, rot=(0, 0, 28 * s))
        w.ball("white", (.09, .01, .05), (.19 * s, .03, -.1), seg=12 if near else 6, rings=5 if near else 3, rot=(0, 0, -4 * s))
        out.append(w)
    return out


@model("sw_sprite")
def _():
    """One, to look at: .34 across, front +z, origin at its middle. WingL, WingR flap about x -.1 and .1."""
    return _sprite(True)


@model("sw_sprite_far")
def _():
    """One of a thousand (world/parasprites.gd draws them all in one call)."""
    return _sprite(False)


# --- the band you wear: each about its own middle, front +z, the size a pony wears it --------------------------

@model("sw_drum")
def _():
    """The big drum: its axis along x, .4 round; a pair of brass cymbals on top, and "Beater" on its stick at
    the right skin (pivot at its foot). Star on both skins."""
    p = Part("Drum", sharp=40)
    p.disc("red", .4, .36, (-.18, 0, 0), (0, 0, -90), 26, .01)
    for s in (-1, 1):
        p.disc("cream", .375, .02, (.18 * s if s > 0 else -.2, 0, 0), (0, 0, -90), 26, .008)
        p.ring("gold", .4, .026, (.175 * s, 0, 0), (0, 0, 90), 26, 7)
        star = []
        for i in range(10):
            a = math.pi / 2 + math.tau * i / 10
            r = .19 if i % 2 == 0 else .085
            star.append((r * math.cos(a), r * math.sin(a)))
        p.plate("sky", star, .012, (.206 * s, 0, 0), (0, 90, 0), bevel=.003)
    for k in range(8):
        a = math.tau * k / 8
        b = math.tau * (k + .5) / 8
        p.tube("cream", [(-.17, .412 * math.sin(a), .412 * math.cos(a)), (.17, .412 * math.sin(b), .412 * math.cos(b))], .009, 5, 1)
        p.tube("cream", [(.17, .412 * math.sin(b), .412 * math.cos(b)), (-.17, .412 * math.sin(a + math.tau / 8), .412 * math.cos(a + math.tau / 8))], .009, 5, 1)
    p.tube("iron", [(0, .4, 0), (0, .56, 0)], .014, 6, 1)
    p.lathe("gold", [(0, 0), (.2, .0), (.2, .008), (.07, .02), (.04, .05), (0, .055)], 22, (0, .5, 0))
    q = Part("Cymbal", pivot=(0, .58, 0), sharp=40)
    q.lathe("gold_l", [(0, .055), (.04, .05), (.07, .02), (.2, .008), (.2, .0), (0, .0)], 22, (0, .56, 0), (0, 0, 0))
    q.ball("red", .025, (0, .62, 0))
    b = Part("Beater", pivot=(.28, -.36, 0), sharp=50)
    b.tube("wood", [(.28, -.36, 0), (.29, -.18, 0), (.26, .0, 0)], .016, 7, 3)
    b.ball("cream", (.05, .06, .06), (.255, .01, 0), seg=14, rings=8)
    return [p, q, b]


@model("sw_tuba")
def _():
    """A tuba to be worn: a coil round your middle (inside it .3 either way, in the xy plane at z 0), and the bell up
    behind your left ear and over, open to the front. Three keys at the right."""
    p = Part("Tuba", sharp=60)
    ring = [(.37 * math.cos(math.tau * k / 14 + 4.3), .37 * math.sin(math.tau * k / 14 + 4.3), -.05 + .012 * k) for k in range(15)]
    p.tube("gold", ring, (.035, .06), 11, 2)
    ring = [(.44 * math.cos(math.tau * k / 14 + 4.6), .44 * math.sin(math.tau * k / 14 + 4.6), .06 - .01 * k) for k in range(12)]
    p.tube("gold_d", ring, .03, 9, 2)
    # Up, over, and out.
    neck = [(-.38, -.06, .1), (-.43, .3, .06), (-.42, .66, -.04), (-.34, .98, -.06), (-.24, 1.16, .06)]
    p.tube("gold", neck, [.06, .068, .08, .1, .125], 14, 4)
    M = Matrix.Translation((-.21, 1.2, .1)) @ aim((0, 0, 0), (.12, .16, 1)).to_3x3().to_4x4()
    p.lathe("gold", [(.12, -.05), (.14, .06), (.19, .16), (.28, .24), (.4, .28), (.43, .285), (.43, .305), (.39, .3), (.26, .255), (.165, .17), (.11, .06), (0, .03)], 28, M=M,
            keys=["gold"] * 4 + ["gold_l"] * 3 + ["gold_l"] + ["gold_d"] * 2 + ["bark_d"])
    for k in range(3):
        p.tube("steel", [(.36, .02 + .09 * k, .12), (.36, .02 + .09 * k, .24)], .03, 9, 1)
        p.ball("cream", (.03, .03, .014), (.36, .02 + .09 * k, .255), seg=10, rings=6)
    p.tube("gold", [(.3, -.24, .06), (.4, -.04, .2), (.3, .22, .36), (.12, .34, .46)], (.026, .018), 8, 4)
    p.ball("steel", (.034, .034, .03), (.115, .345, .47), seg=10, rings=6)
    return [p]


@model("sw_accordion")
def _():
    """A squeezebox for the chest, .74 wide: "Bellows" stretch in x about 0, "EndL" and "EndR" slide on its ends
    (their origins at x -.17 and .17, where the bellows stop)."""
    b = Part("Bellows", sharp=30)
    n = 9
    for k in range(n):
        x = -.17 + .34 * (k + .5) / n
        b.box("cream" if k % 2 else "red_d", (.34 / n * 1.02, .4 if k % 2 else .36, .2 if k % 2 else .17), (x, 0, 0), bevel=.012)
    out = [b]
    for s, name in ((-1, "EndL"), (1, "EndR")):
        e = Part(name, pivot=(.17 * s, 0, 0), sharp=36)
        e.box("red", (.19, .46, .25), (.265 * s, 0, 0), bevel=.035, seg=2)
        e.box("gold", (.02, .47, .26), (.178 * s, 0, 0), bevel=.008)
        e.box("gold", (.012, .3, .13), (.362 * s, 0, 0), bevel=.005)
        if s > 0:
            for k in range(7):
                e.box("white", (.09, .05, .03), (.27, -.18 + .06 * k, .135), bevel=.006)
                if k in (0, 1, 3, 4, 5):
                    e.box("black", (.05, .028, .035), (.245, -.15 + .06 * k, .145), bevel=.005)
        else:
            for i in range(3):
                for k in range(5):
                    e.ball("cream", (.013, .013, .009), (-.31 + .045 * i, -.14 + .07 * k, .128), seg=7, rings=4)
        out.append(e)
    return out


@model("sw_banjo")
def _():
    """A banjo, its pot at the origin facing +z, its neck along +y, 1.05 long."""
    p = Part("Banjo", sharp=40)
    p.disc("wood", .19, .08, (0, 0, -.05), (90, 0, 0), 24, .012)
    p.disc("cream", .172, .012, (0, 0, .032), (90, 0, 0), 24, .004)
    p.ring("steel", .185, .016, (0, 0, .034), (90, 0, 0), 24, 6)
    for k in range(10):
        a = math.tau * k / 10
        p.ball("steel", (.014, .014, .03), (.2 * math.cos(a), .2 * math.sin(a), .0), seg=6, rings=4)
    p.box("wood_d", (.055, .6, .035), (0, .46, .03), bevel=.012)
    p.box("wood_dd", (.05, .56, .012), (0, .45, .052), bevel=.003)
    for k in range(7):
        p.box("steel", (.05, .007, .006), (0, .24 + .075 * k, .06), bevel=0)
    p.plate("wood_d", [(-.028, 0), (.028, 0), (.05, .06), (.045, .15), (0, .175), (-.045, .15), (-.05, .06)], .03, (0, .74, .025), (-10, 0, 0), bevel=.008)
    for s in (-1, 1):
        for y in (.8, .86):
            p.tube("steel", [(.03 * s, y, .02), (.075 * s, y, .02)], .008, 5, 1)
            p.ball("cream", (.016, .013, .01), (.08 * s, y, .02), seg=7, rings=5)
    p.box("wood_dd", (.1, .02, .03), (0, -.06, .05), bevel=.004)
    for k in range(4):
        x = -.018 + .012 * k
        p.tube("steel", [(x * 1.4, -.17, .044), (x * 1.3, -.06, .068), (x, .74, .066)], .0028, 4, 1)
    return [p]


@model("sw_harmonica")
def _():
    """A harmonica on its wire, to be worn round the neck: the reeds at the origin, front +z, the wire away behind."""
    p = Part("Harmonica", sharp=36)
    p.box("steel", (.24, .035, .06), (0, .026, 0), bevel=.014, seg=2)
    p.box("steel", (.24, .035, .06), (0, -.026, 0), bevel=.014, seg=2)
    p.box("teal", (.235, .024, .05), (0, 0, 0), bevel=.004)
    for s in (-1, 1):
        p.tube("iron", [(.11 * s, 0, 0), (.21 * s, -.06, -.06), (.25 * s, -.2, -.2), (.2 * s, -.3, -.34)], .01, 6, 4)
    return [p]


# --- what they leave ---------------------------------------------------------------------------------------------

@model("sw_hole")
def _():
    """A hole eaten in thatch, lying on the roof: y is out of it, 1.7 across. Its edge is chewed round, bite by
    bite; in it, dark, two rafters and what was in the loft."""
    p = Part("Hole", sharp=60)
    rim = []
    r = random.Random(3)
    for k in range(11):
        a0 = math.tau * k / 11
        for j in range(4):
            a = a0 + math.tau / 11 * j / 4
            rr = .74 + .13 * math.sin(math.pi * j / 4) + .03 * math.sin(k * 2.3)
            rim.append((rr * math.cos(a), rr * math.sin(a)))
    n = len(rim)
    p.add([(x, .035, y) for x, y in rim] + [(0, .035, 0)], [[i, (i + 1) % n, n][::-1] for i in range(n)], "bark_d")
    # The chewed edge, straw ends up.
    v = [(x * k, h, y * k) for k, h in ((.99, .03), (1.03, .085), (1.13, .06), (1.17, -.04)) for x, y in rim]
    f = [[L * n + i, L * n + (i + 1) % n, (L + 1) * n + (i + 1) % n, (L + 1) * n + i] for L in range(3) for i in range(n)]
    p.add(v, f, "straw_d")
    for k in range(20):
        a = r.uniform(0, math.tau)
        x, y = .86 * math.cos(a), .86 * math.sin(a)
        p.beam("straw", (x, .04, y), (x * .8, .11 + r.uniform(0, .06), y * .8 + r.uniform(-.06, .06)), .022, bevel=.004)
    for x in (-.3, .32):
        p.box("wood", (.11, .06, 1.5 * math.sqrt(1 - (x / .85) ** 2)), (x, .06, 0), (0, 3, 0), bevel=.015)
    return [p]


@model("sw_fence")
def _():
    """Two rails and three posts, 3.2 long along x: the middle post is where it sits (its top at y 1.02)."""
    p = Part("Fence", sharp=40)
    for x, y, a in ((-1.5, .96, -2), (0, 1.0, 1), (1.5, .94, 3)):
        p.box("wood", (.15, y, .15), (x, y / 2, 0), (0, 0, a), .03)
        p.box("wood_l", (.2, .05, .2), (x, y, 0), (0, 0, a), .02)
    for y, a in ((.42, .8), (.76, -.7)):
        p.box("wood_l", (3.4, .12, .055), (0, y, .09), (0, 0, a), .02)
    return [p]


@model("sw_gate")
def _():
    """Sunny Acres' back gate, over the loading door: origin on the lawn, front +z, 3.9 wide between its posts.
    "LeafL", "LeafR": two doors painted for a fair, shut, hinged at x -1.85 and 1.85; swung out they stand open.
    "Dark": behind them. "Bunting": along the top, and it can stay when the rest is gone."""
    p = Part("Frame", sharp=40)
    for s in (-1, 1):
        p.box("white", (.26, 3.7, .26), (1.98 * s, 1.85, 0), bevel=.04)
        for k in range(6):
            p.box("pink", (.275, .2, .275), (1.98 * s, .35 + .6 * k, 0), bevel=.03)
        p.ball("gold", .17, (1.98 * s, 3.84, 0), seg=16, rings=10)
    arch = [(-1.98, 3.3)] + [(-1.98 * math.cos(math.pi * i / 12), 3.3 + .62 * math.sin(math.pi * i / 12)) for i in range(1, 12)] + [(1.98, 3.3)]
    low = [(1.98 * math.cos(math.pi * i / 12), 3.02 + .5 * math.sin(math.pi * i / 12)) for i in range(0, 13)]
    p.plate("sun", arch[::-1] + [(-x, y) for x, y in low][::1], .12, (0, 0, 0), bevel=.02)
    # The sun, smiling.
    p.disc("sun_l", .34, .06, (0, 3.72, .06), (90, 0, 0), 22, .02)
    for k in range(12):
        a = math.tau * k / 12
        p.box("sun_d", (.09, .16, .05), (.43 * math.cos(a), 3.72 + .43 * math.sin(a), .08), (0, 0, math.degrees(a) - 90), .02, taper=.4)
    for s in (-1, 1):
        p.ball("bark_d", (.03, .05, .015), (.1 * s, 3.78, .125), seg=10, rings=6)
    p.tube("bark_d", [(-.15, 3.66, .125), (-.08, 3.6, .128), (.08, 3.6, .128), (.15, 3.66, .125)], .018, 6, 4)
    d = Part("Dark", sharp=40)
    d.box("black", (3.75, 3.25, .04), (0, 1.62, -.16), bevel=0)
    d.box("blood_d", (3.75, .5, .02), (0, .25, -.13), bevel=0)
    d.box("blood", (3.75, .12, .02), (0, .06, -.12), bevel=0)
    out = [p, d]
    for s, name in ((-1, "LeafL"), (1, "LeafR")):
        q = Part(name, pivot=(1.85 * s, 0, .1), sharp=36)
        for k in range(5):
            x = s * (1.85 - .185 - .37 * k)
            h = 2.95 + .1 * k
            q.box("violet_l" if k % 2 else "white", (.36, h, .09), (x, h / 2 + .06, .1), bevel=.02)
        q.box("gold", (1.78, .12, .05), (s * .95, .7, .17), bevel=.015)
        q.box("gold", (1.78, .12, .05), (s * .95, 2.3, .17), bevel=.015)
        q.ball("gold_d", .07, (s * .16, 1.4, .2), seg=12, rings=8)
        h2 = [(0, -.2), (.13, -.06), (.2, .06), (.17, .17), (.08, .2), (0, .13), (-.08, .2), (-.17, .17), (-.2, .06), (-.13, -.06)]
        q.plate("pink_d", h2, .04, (s * .95, 1.5, .17), bevel=.01)
        out.append(q)
    b = Part("Bunting", sharp=40)
    cols = ["pink", "sun", "sky", "leaf_l", "violet_l"]
    for run, (y0, sag) in enumerate(((3.25, .42), (3.25, .8))):
        pts = [(-1.98 + 3.96 * i / 14, y0 - sag * (1 - (2 * i / 14 - 1) ** 2), .22 + .05 * run) for i in range(15)]
        b.tube("cream", pts, .012, 5, 1)
        for i in range(14):
            x = (pts[i][0] + pts[i + 1][0]) / 2
            y = (pts[i][1] + pts[i + 1][1]) / 2
            b.plate(cols[(i + 2 * run) % 5], [(-.11, 0), (0, -.27), (.11, 0)], .012, (x, y, .22 + .05 * run), (6, 0, math.degrees(math.atan2(pts[i + 1][1] - pts[i][1], pts[i + 1][0] - pts[i][0]))), bevel=.002)
    out.append(b)
    return out
