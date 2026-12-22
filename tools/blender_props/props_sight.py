"""The first sight of the factory (world/first_sight.gd). Run by build_game_props.py, in its namespace."""


def disc(r, n=12):
    return [(r * math.cos(math.tau * i / n), r * math.sin(math.tau * i / n)) for i in range(n)]


def _arch(w, h, rise=None, n=14):
    r = w * .5 if rise is None else rise
    return [(-w / 2, 0), (w / 2, 0)] + [(math.cos(math.pi * i / n) * w / 2, h - r + math.sin(math.pi * i / n) * r) for i in range(n + 1)]


@model("sight_door")
def _():
    """Sunny Acres' front door standing open, 2.9 wide and 3.0 high, front +z, origin on the step. In: a
    sunny striped hallway, painted narrower and narrower, with the dark at the end of it. LeafL, LeafR:
    the two halves of the pink door, hinged at x -1.4 and 1.4, swung out."""
    p = Part("In", sharp=40)
    p.plate("sun_l", _arch(2.8, 2.95), .02, M=xf((0, 0, .02)), bevel=.004)
    # The hallway: stripes that run to one point, a floor, a carpet, and an arch with nothing behind it.
    end_w, end_h, eye = .62, .98, 1.02
    for s in (-1, 1):
        for k in range(4):
            a, b = 1.36 - .27 * k, 1.36 - .27 * k - .13
            top = lambda x: min(2.9, eye + (abs(x) / 1.36) * 1.55)
            bot = lambda x: eye - (abs(x) / 1.36) * eye
            q = [(s * a, bot(a)), (s * b, bot(b)), (s * b, top(b)), (s * a, top(a))]
            p.plate("sun", q if s < 0 else q[::-1], .024, M=xf((0, 0, .03)), bevel=.002)
    p.plate("cream", [(-1.38, .01), (1.38, .01), (.33, .77), (-.33, .77)], .03, M=xf((0, 0, .035)), bevel=.002)
    p.plate("pink", [(-.55, .01), (.55, .01), (.14, .765), (-.14, .765)], .034, M=xf((0, 0, .045)), bevel=.002)
    p.plate("white", [(x, y + .72) for x, y in _arch(end_w + .12, end_h + .06)], .03, M=xf((0, 0, .05)), bevel=.004)
    p.plate("night_d", [(x, y + .72) for x, y in _arch(end_w, end_h)], .034, M=xf((0, 0, .06)), bevel=.004)
    for i, c in enumerate(["red", "teal", "pink", "orange", "sky", "red", "teal"]):
        x = -.96 + .32 * i
        y = 2.3 - .22 * (1 - (x / .96) ** 2)
        p.plate(c, [(x - .11, y), (x + .11, y), (x, y - .26)][::-1], .02, M=xf((0, 0, .08)), bevel=.003)
    # The frame round it.
    rim = _arch(2.9, 3.0)[1:]
    p.tube("violet_l", [(x, y, .08) for x, y in rim] + [(-1.45, 0, .08)], .085, 8, 1)
    p.box("wood_l", (3.3, .12, .5), (0, .04, .2), bevel=.03)
    out = [p]
    for s, name in ((-1, "LeafL"), (1, "LeafR")):
        c0 = (s * 1.42, 0, .1)
        q = Part(name, pivot=c0, sharp=40)
        half = [(0, 0), (1.36, 0), (1.36, 2.92)] + [(1.4 - math.cos(math.pi / 2 * i / 8) * 1.4, 1.52 + math.sin(math.pi / 2 * i / 8) * 1.4) for i in range(8, -1, -1)][1:]
        half = [(-s * x, y) for x, y in half]
        if s > 0:
            half = half[::-1]
        q.plate("pink_d", half, .1, M=xf(c0), bevel=.02)
        inner = [(-s * (.14 + .8 * x), .16 + .86 * y) for x, y in [(0, 0), (1.36, 0), (1.36, 2.92), (.7, 2.7), (.2, 2.15), (0, 1.5)]]
        if s > 0:
            inner = inner[::-1]
        q.plate("pink", inner, .14, M=xf(c0), bevel=.02)
        q.ball("gold", (.075, .075, .075), (s * .22, 1.35, .2))
        q.ball("gold", (.075, .075, .075), (s * .22, 1.35, 0))
        out.append(q)
    return out


@model("bit_bag")
def _():
    """What the Mayor pays with: a red velvet bag with a heart on it, .5 high, open, too full of bits, and
    some that did not fit round its foot. Origin on the table."""
    p = Part("Bag", sharp=70)
    p.lathe("red", [(0, 0), (.16, 0), (.25, .05), (.27, .16), (.22, .28), (.13, .36), (.17, .43), (.19, .45), (.15, .44), (.11, .37), (0, .35)], 18,
            wave=.03, waves=7, keys=["red_d", "red_d", "red", "red", "red", "red", "red", "red_d", "red_d", "red_d"])
    p.ring("gold", .14, .018, (0, .36, 0), seg=16, rs=6)
    p.plate("gold", heart_pts(.1), .03, M=xf((0, .17, .262)), bevel=.006)
    rng = random.Random(4)

    def coin(x, y, z, rx, rz):
        M = xf((x, y, z), (rx, rng.uniform(0, 180), rz))
        p.plate("gold", disc(.062), .02, M=M @ xf((0, 0, 0), (90, 0, 0)), bevel=.004)
        p.plate("sun", disc(.042), .026, M=M @ xf((0, 0, 0), (90, 0, 0)), bevel=.004)
    for k in range(13):
        a = math.tau * k / 6
        r = .07 if k % 6 else .02
        coin(r * math.cos(a), .42 + .035 * (k // 5), r * math.sin(a), rng.uniform(-50, 50), rng.uniform(-50, 50))
    for k in range(16):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(.3, .48)
        coin(r * math.cos(a), .012 + .022 * (k % 3 == 0), r * math.sin(a), rng.uniform(-6, 6), rng.uniform(-6, 6))
    return [p]


# --- INVITED (world/sight_invited.gd): what they put out for a guest of honor ------------------------

def _pony_home(p, z, s=1.0, at=(0, 0)):
    """Sunny Acres as it is drawn on everything: a yellow house, a red roof, a pink door, a heart."""
    x, y = at
    q = lambda pts: [(x + s * a, y + s * b) for a, b in pts]
    p.plate("sun_l", q([(-.15, -.15), (.15, -.15), (.15, .05), (-.15, .05)]), .01, (0, 0, z), bevel=.003)
    p.plate("red", q([(-.2, .04), (.2, .04), (0, .2)]), .012, (0, 0, z + .003), bevel=.003)
    p.plate("pink_d", q([(-.045, -.15), (.045, -.15), (.045, -.03), (.025, -.005), (-.025, -.005), (-.045, -.03)]), .012, (0, 0, z + .004), bevel=.002)
    p.plate("white", [(x + s * a, y + s * (.1 + b)) for a, b in heart_pts(.075, 14)], .012, (0, 0, z + .01), bevel=.002)


@model("sight_ticket")
def _():
    """The Mayor's gold ticket, .92 x .5, standing, front +z, its middle the origin: bitten round corners,
    a rim, the house on the left, and a blank white band on the right for a name."""
    p = Part("Ticket", sharp=50)
    w, h, r = .46, .25, .055

    def edge(w, h, r):
        pts = []
        for sx, sy, a0 in ((1, -1, 180), (1, 1, 270), (-1, 1, 0), (-1, -1, 90)):
            cx, cy = sx * w, sy * h
            pts += [(cx + r * math.cos(math.radians(a0 - 90 * k / 5)), cy + r * math.sin(math.radians(a0 - 90 * k / 5))) for k in range(6)]
        return pts
    p.plate("gold_d", edge(w, h, r), .02, bevel=.004)
    p.plate("gold", edge(w - .012, h - .012, r), .026, bevel=.006)
    p.plate("gold_l", edge(w - .035, h - .035, r), .03, bevel=.004)
    p.plate("gold", edge(w - .045, h - .045, r), .034, bevel=.004)
    p.plate("sun_l", disc(.17, 24), .036, (-.22, 0, 0), bevel=.004)
    for k in range(12):
        a = math.tau * k / 12
        p.plate("gold_l", [(-.22 + .165 * math.cos(a - .13), .165 * math.sin(a - .13)), (-.22 + .165 * math.cos(a + .13), .165 * math.sin(a + .13)), (-.22, 0)], .038, bevel=.001)
    _pony_home(p, .022, .72, (-.22, -.005))
    p.plate("white", round_rect(.4, .15, .03), .036, (.19, -.045, 0), bevel=.004)
    for k in range(3):
        s = star_pts(.035, .015)
        p.plate("red", [(x + .08 + .11 * k, y + .115) for x, y in s], .038, bevel=.003)
    for s in (-1, 1):
        for k in range(6):
            p.ball("gold_d", (.008, .008, .006), (-.005, -.17 + .068 * k, s * .017), seg=6, rings=4)
    return [p]


@model("sight_carpet")
def _():
    """2 m of red carpet along z, 1.7 wide, gold hems, a heart every meter. Origin its middle, on the floor."""
    p = Part("Carpet", sharp=40)
    p.box("red_d", (1.7, .024, 2.0), (0, .012, 0), bevel=.004)
    p.box("red", (1.34, .03, 2.0), (0, .015, 0), bevel=.003)
    for s in (-1, 1):
        p.box("gold", (.07, .034, 2.0), (s * .74, .017, 0), bevel=.004)
        for k in range(10):
            p.box("gold_l", (.05, .02, .07), (s * .875, .01, -.9 + .2 * k), bevel=.004)
    for k in (-.5, .5):
        p.plate("gold", heart_pts(.2, 14), .012, M=xf((0, .029, k), (-90, 0, 0)), bevel=.003)
    return [p]


@model("sight_roll")
def _():
    """The rest of that carpet, still rolled: a drum 1.7 wide along x, .34 through, its middle the origin."""
    p = Part("Roll", sharp=40)
    M = xf((-.85, 0, 0), (0, 0, -90))
    p.lathe("red_d", [(0, .01), (.03, 0), (.17, 0), (.17, 1.7), (.03, 1.7), (0, 1.69)], 20, M=M)
    for s in (-1, 1):
        for r in (.06, .1, .14):
            p.ring("red", r, .008, (s * .85, 0, 0), (0, 0, 90), 16, 4)
        p.lathe("gold", [(.172, .13), (.176, .13), (.176, .06), (.172, .06)], 20, M=xf((s * .85, 0, 0), (0, 0, 90 * s)))
    return [p]


@model("sight_rope")
def _():
    """A gold post and 2 m of velvet rope to the next one, along +z. Origin the post's foot."""
    p = Part("Rope", sharp=50)
    p.lathe("gold", [(0, 0), (.2, 0), (.2, .03), (.12, .06), (.04, .1), (.035, .9), (.05, .93), (.035, .96), (.0, .96)], 14)
    p.ball("gold_l", .075, (0, 1.02, 0), seg=12, rings=8)
    pts = [(0, .9 - .34 * 4 * t * (1 - t), 2 * t) for t in [i / 8 for i in range(9)]]
    p.tube("red", pts, .042, 8, 2)
    for z in (.07, 1.93):
        p.lathe("gold", [(0, -.05), (.055, -.05), (.055, .05), (0, .05)], 10, (0, .86, z), (90, 0, 0))
    return [p]


@model("sight_banner")
def _():
    """A long pink banner, .9 x 2.3, hung from a gold pole: the house, a star over it, a fringe. Front +z,
    origin the middle of the pole."""
    p = Part("Banner", sharp=50)
    p.tube("gold", [(-.55, 0, 0), (.55, 0, 0)], .03, 8, 1)
    for s in (-1, 1):
        p.ball("gold_l", .055, (s * .57, 0, 0), seg=9, rings=6)
    cut = lambda w, top, bot, tip: [(-w, bot), (0, tip), (w, bot), (w, top), (-w, top)]
    p.plate("gold", cut(.45, .02, -2.0, -2.3), .02, bevel=.005)
    p.plate("pink", cut(.41, .02, -1.97, -2.24), .028, bevel=.005)
    p.plate("pink_l", cut(.33, -.12, -1.9, -2.12), .034, bevel=.004)
    _pony_home(p, .02, 1.45, (0, -.98))
    p.plate("gold", [(x, y - .38) for x, y in star_pts(.15, .065)], .05, bevel=.01)
    for k in range(3):
        p.plate("red", [(x - .17 + .17 * k, y - 1.55 - (.08 if k == 1 else 0)) for x, y in heart_pts(.11, 12)], .045, bevel=.006)
    return [p]


@model("sight_swag")
def _():
    """3 m of bunting along x, sagging .45, and a rosette at each end. Origin the middle, at the height
    it is tied."""
    p = Part("Swag", sharp=50)
    at = lambda t: (-1.5 + 3 * t, -.45 * 4 * t * (1 - t), 0)
    p.tube("white", [at(i / 10) for i in range(11)], .018, 6, 2)
    for i in range(9):
        t = (i + .5) / 9
        x, y, _z = at(t)
        r = math.degrees(math.atan2(-.45 * 4 * (1 - 2 * t), 3))
        k = ["red", "sun", "teal", "pink", "violet_l", "orange"][i % 6]
        p.plate(k, [(-.13, 0), (.13, 0), (0, -.34)], .018, M=xf((x, y, 0), (0, 0, r)), bevel=.004)
        p.plate("white", [(-.05, -.05), (.05, -.05), (0, -.17)], .024, M=xf((x, y, 0), (0, 0, r)), bevel=.003)
    return [p]


def _rosette(p, at, s=1.0, a="red", b="gold", face="white"):
    x, y, z = at
    for q, k in ((-.05, 1), (.05, -1)):
        p.plate(a, [(x + s * (q - .04), y - s * .05), (x + s * (q + .04), y - s * .05), (x + s * (q * 1.7 + .05), y - s * .36), (x + s * q * 1.7, y - s * .31), (x + s * (q * 1.7 - .05), y - s * .36)], .014 * s, (0, 0, z), bevel=.003)
    for r, key, d in ((.17, a, 0), (.135, b, .012), (.1, face, .024)):
        pts = []
        for k in range(32):
            rr = r * (1 + (.07 if k % 2 else -.03))
            pts.append((x + s * rr * math.cos(math.tau * k / 32), y + s * rr * math.sin(math.tau * k / 32)))
        p.plate(key, pts, .03 * s, (0, 0, z + s * (d + .015)), bevel=.004)
    p.plate("red", [(x + s * u, y + s * v) for u, v in heart_pts(.1, 14)], .02 * s, (0, 0, z + .055 * s), bevel=.004)


@model("sight_rosette")
def _():
    """First prize: a red and gold rosette, .36 over, two tails. Front +z, its middle the origin."""
    p = Part("Rosette", sharp=50)
    _rosette(p, (0, 0, 0), 1.05)
    return [p]


@model("sight_lever")
def _():
    """THE LEVER, 2.5 high to the ball, front (the side you pull it from) +z, origin on the floor. "Base": an
    iron desk with a gold heart plate, a long slot, bulbs up both sides, a bow. "Arm", pivot (0, .92, 0): thick as
    a leg, a red ball as big as a head; it leans away (-z) and is pulled to +z."""
    b = Part("Base", sharp=44)
    b.box("gun_d", (1.7, .16, 1.5), (0, .08, 0), bevel=.05, seg=2)
    _stripes(b, -.8, .8, .08, .76, .1, .02, 11)
    b.box("maroon", (1.3, .84, 1.12), (0, .56, 0), bevel=.1, taper=.86, seg=2)
    b.box("gold", (1.22, .08, 1.04), (0, 1.0, 0), bevel=.03, seg=2)
    b.box("black", (.3, .05, .86), (0, 1.03, 0), bevel=.02)
    for s in (-1, 1):
        b.box("gold_l", (.05, .06, .9), (s * .18, 1.05, 0), bevel=.02)
        for k in range(5):
            b.lathe("gold_d", [(0, 0), (.062, 0), (.062, .03), (0, .03)], 10, (s * .42, 1.03, -.38 + .19 * k))
            b.ball("lamp", .045, (s * .42, 1.085, -.38 + .19 * k), seg=9, rings=6)
        for y in (.3, .78):
            for z in (-.42, .42):
                _bolt(b, (s * (.645 - .07 * y), y, z), .05, (0, 0, -90 * s))
    b.plate("gold", heart_pts(.52, 20), .06, (0, .56, .555), (-3, 0, 0), bevel=.02)
    b.plate("red", heart_pts(.38, 20), .08, (0, .565, .555), (-3, 0, 0), bevel=.02)
    for s in (-1, 1):
        b.lathe("gun_l", [(0, 0), (.13, 0), (.13, .1), (.08, .13), (0, .13)], 14, (s * .19, .98, 0), (0, 0, -90 * s))
    a = Part("Arm", pivot=(0, .92, 0), sharp=50)
    a.lathe("steel", [(0, 0), (.1, 0), (.085, .3), (.07, 1.1), (.09, 1.14), (.09, 1.2), (0, 1.2)], 14, (0, .92, 0))
    for y in (1.24, 1.5, 1.76):
        a.lathe("gold", [(.07, -.025), (.1, -.02), (.1, .02), (.07, .025)], 14, (0, y, 0))
    a.ball("red", .23, (0, 2.3, 0), seg=20, rings=12)
    a.ball("white", (.055, .04, .03), (-.09, 2.4, .175), seg=8, rings=5)
    bow = Part("t")
    bow_shape(bow, "gold", "gold_d", "gold_l", .62, True, .1)
    M = xf((0, 1.92, 0))
    a.add([M @ v for v in bow.v], bow.f, [bow.mats[k] for k in bow.m])
    return [b, a]


# --- BROKE IN (world/sight_broke_in.gd) ---------------------------------------------------------------

@model("sight_hole")
def _():
    """Sunny Acres' plaster with a hole in it the shape of the pony who went through: laths, crumbs, warm
    light a long way in. Front +z, the wall at z 0, her middle the origin (as derpy_dent)."""
    p = Part("Hole", sharp=50)
    rng = random.Random(12)
    for i, o in enumerate(pony_splat()):
        cx, cy = sum(x for x, y in o) / len(o), sum(y for x, y in o) / len(o)

        def big(d, jag=0.0):
            out = []
            for x, y in o:
                L = max(.01, math.hypot(x - cx, y - cy))
                e = d + rng.uniform(-jag, jag)
                out.append((x + e * (x - cx) / L, y + e * (y - cy) / L))
            return out
        p.plate("white", big(.1, .028), .05, (0, 0, .015 + .0006 * i), bevel=.008)
        p.plate("stone", big(.055, .018), .05, (0, 0, .024 + .0006 * i), bevel=.004)
        p.plate("night_d", big(.02), .05, (0, 0, .0302 + .0006 * i), bevel=0)
    # The laths that did not break, and the light down there.
    for y, a, b in ((.33, -.3, -.05), (.02, .06, .36), (-.24, -.32, -.02), (.16, .12, .3)):
        p.box("wood_d", (b - a, .045, .03), ((a + b) / 2, y, .062), (0, 0, rng.uniform(-8, 8)), .008)
    p.plate("sun_d", disc(.17, 18), .01, (.0, .04, .056), bevel=.002)
    p.plate("sun_l", disc(.1, 18), .012, (.0, .04, .058), bevel=.002)
    for k in range(9):
        a = math.tau * k / 9 + rng.uniform(-.2, .2)
        r, q, pts = .55, a, []
        for j in range(4):
            pts.append((r * math.cos(q), r * math.sin(q) * .95, .014))
            r += rng.uniform(.07, .13)
            q += rng.uniform(-.16, .16)
        p.tube("stone_d", pts, (.016, .003), 5, 1)
    return [p]


@model("sight_crumbs")
def _():
    """What fell out of the wall: plaster and lath in a heap 1.6 wide. Origin on the ground."""
    p = Part("Crumbs", sharp=30)
    rng = random.Random(21)
    for k in range(16):
        a, r = rng.uniform(0, math.tau), .75 * math.sqrt(rng.random())
        s = rng.uniform(.09, .26) * (1.15 - r)
        p.rock("white" if k % 3 else "stone_l", (s, s * .55, s * .8), (r * math.cos(a), s * .2, .6 * r * math.sin(a)), (rng.uniform(-20, 20), rng.uniform(0, 180), rng.uniform(-20, 20)), seed=k + 3, n=10)
    for k in range(4):
        p.box("wood", (.5, .035, .05), (rng.uniform(-.4, .4), .06 + .03 * k, rng.uniform(-.25, .25)), (rng.uniform(-9, 9), rng.uniform(0, 180), rng.uniform(-9, 9)), .008)
    return [p]


@model("sight_boards")
def _():
    """The hole the next day: four planks nailed over it and a Sunny Acres sticker. As sight_hole."""
    p = Part("Boards", sharp=40)
    for k, (y, r, w) in enumerate(((.42, 5, 1.5), (.08, -4, 1.62), (-.26, 3, 1.55), (.1, 58, 1.7))):
        p.box("wood_l" if k % 2 else "wood", (w, .24, .05), (0, y, .06 + .028 * (k == 3) + .004 * k), (0, 0, r), .015)
        for s in (-1, 1):
            a = math.radians(r)
            p.ball("steel", (.022, .022, .014), (s * (w / 2 - .09) * math.cos(a), y + s * (w / 2 - .09) * math.sin(a), .09 + .03 * (k == 3) + .004 * k), seg=7, rings=4)
    p.plate("pink", disc(.21, 22), .02, (.02, .0, .125), bevel=.004)
    _pony_home(p, .137, .95, (.02, -.01))
    return [p]


def _letters(p, n, spread, seed, h, key=None):
    rng = random.Random(seed)
    for k in range(n):
        a, r = rng.uniform(0, math.tau), math.sqrt(rng.random())
        y = h * (1 - r * r) * rng.uniform(.72, 1.0)
        M = xf((spread[0] * r * math.cos(a), y + .02, spread[1] * r * math.sin(a)),
               (rng.uniform(-28, 28), rng.uniform(0, 360), rng.uniform(-28, 28))) @ xf((0, 0, 0), (-90, 0, 0))
        p.plate(rng.choice(["paper", "white", "paper_d", "paper"]), round_rect(.44, .3, .015, 1), .014, bevel=.004, M=M)
        p.plate(rng.choice(["red", "sky", "pink_d", "red"]), heart_pts(.09, 10), .022, M=M, bevel=.003)


@model("sight_heap")
def _():
    """Every letter that was ever posted here, in a drift 3.6 x 2.8 and .9 high. Origin on the floor."""
    p = Part("Heap", sharp=60)
    p.lathe("paper_d", [(1.0, 0), (.86, .12), (.6, .45), (.3, .72), (0, .8)], 20, M=xf((0, 0, 0), (0, 0, 0), (1.7, .95, 1.3)), wave=.06, waves=5)
    _letters(p, 130, (1.75, 1.35), 6, .88)
    return [p]


@model("sight_hamper")
def _():
    """A canvas post hamper on wheels, 1.5 x 1.1 and 1.0 high, full to the brim. Origin on the floor, front +z."""
    p = Part("Hamper", sharp=50)
    M = xf((0, .24, 0), (0, 0, 0), (.75, 1, .55))
    p.lathe("sky", [(0, 0), (.8, 0), (.86, .06), (.98, .74), (1.03, .76), (.96, .78), (.9, .6), (0, .56)], 4, M=M @ xf((0, 0, 0), (0, 45, 0), (1.38, 1, 1.38)),
            keys=["blue", "blue", "sky", "gold", "gold", "blue", "paper_d"])
    p.plate("white", round_rect(.6, .34, .05), .03, M=xf((0, .66, .565), (-6, 0, 0)), bevel=.008)
    p.plate("red", heart_pts(.2, 14), .05, M=xf((0, .66, .565), (-6, 0, 0)), bevel=.008)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.lathe("gun_d", [(0, -.04), (.1, -.04), (.1, .04), (0, .04)], 12, (sx * .52, .1, sz * .36), (0, 0, 90))
            p.box("gun", (.1, .12, .06), (sx * .52, .2, sz * .36), bevel=.015)
    q = Part("t", sharp=60)
    _letters(q, 34, (.62, .44), 9, .2)
    p.add([Vector((v.x, v.y + .84, v.z)) for v in q.v], q.f, [q.mats[k] for k in q.m])
    return [p]


@model("sight_mouth")
def _():
    """Where the post comes in: a brass horn out of the wall, 1.9 over, its lip rolled, letters stuck to it.
    Front +z, the wall at z 0, its middle the origin."""
    p = Part("Mouth", sharp=60)
    M = xf((0, 0, 0), (90, 0, 0))
    p.lathe("gold", [(.72, 0), (.72, .25), (.78, .5), (.95, .72), (1.02, .74), (1.03, .68), (.9, .6), (.7, .4), (.66, .1), (0, .08)], 26, M=M,
            keys=["gold_d", "gold", "gold", "gold_l", "gold_l", "gold", "gold_d", "rubber", "black"])
    for k in range(8):
        a = math.tau * k / 8
        _bolt(p, (.84 * math.cos(a), .84 * math.sin(a), .03), .06)
    p.lathe("gun_d", [(.74, 0), (.95, 0), (.95, .05), (.74, .05)], 26, M=M)
    return [p]


@model("sight_rib")
def _():
    """A hoop round the post chute: the lower half of an iron ring 2.3 over (the slide is open above) and two
    legs' ends, in the xy plane. Origin the middle of the pipe."""
    p = Part("Rib", sharp=50)
    pts = [(1.17 * math.cos(math.radians(a)), 1.17 * math.sin(math.radians(a)), 0) for a in range(-200, 21, 20)]
    p.tube("gun_l", pts, .09, 8, 1)
    for s in (0, -1):
        x, y, _z = pts[s]
        p.ball("lamp" if s else "lamp", .12, (x, y + .06, 0), seg=10, rings=7)
        p.lathe("gun_d", [(0, -.05), (.13, -.05), (.13, .0), (0, .0)], 10, (x, y, 0))
    return [p]


@model("sight_stamper")
def _():
    """A great rubber stamp over the chute, front -z (it faces you as you come), origin the middle of the pipe.
    "Frame": an iron gallows 3.4 high. "Head", pivot (0, 2.3, 0): a wooden knob, a brass neck, a block with a
    heart in relief on its foot, which comes down."""
    f = Part("Frame", sharp=44)
    for s in (-1, 1):
        f.beam("gun", (s * 1.5, -1.6, 0), (s * 1.5, 2.9, 0), .26)
        f.beam("gun_l", (s * 1.5, 1.9, 0), (s * .7, 2.9, 0), .14)
    f.beam("maroon", (-1.75, 2.95, 0), (1.75, 2.95, 0), .42)
    _stripes(f, -1.5, 1.5, 2.95, .22, .2, .02, 13)
    _stripes(f, -1.5, 1.5, 2.95, -.22, .2, .02, 13)
    f.lathe("gold", [(.16, -.2), (.24, -.2), (.24, .2), (.16, .2)], 16, (0, 2.95, 0))
    h = Part("Head", pivot=(0, 2.3, 0), sharp=50)
    h.lathe("steel", [(0, .1), (.11, .1), (.11, 1.4), (0, 1.4)], 12, (0, 2.3, 0))
    h.ball("wood_l", (.24, .2, .24), (0, 3.75, 0), seg=16, rings=9)
    h.lathe("gold", [(0, .16), (.26, .1), (.3, 0), (.0, 0)][::-1], 18, (0, 2.3, 0))
    h.box("wood", (1.05, .34, 1.0), (0, 2.14, 0), bevel=.08, seg=2)
    h.box("red_d", (.98, .1, .93), (0, 1.94, 0), bevel=.03)
    h.plate("red", heart_pts(.62, 18), .08, M=xf((0, 1.87, .02), (90, 0, 0)), bevel=.015)
    return [f, h]


@model("sight_trolley")
def _():
    """A trolley of jars to hide behind, 1.9 wide, .8 deep, 2.25 high, front +z, origin on the floor: "Cart",
    and "Jars", tinted."""
    c = Part("Cart", sharp=44)
    for y in (.3, 1.0, 1.7):
        c.box("night", (1.9, .08, .8), (0, y, 0), bevel=.02)
        for s in (-1, 1):
            c.tube("gold", [(-.93, y + .12, s * .38), (.93, y + .12, s * .38)], .018, 6, 1)
    for sx in (-1, 1):
        for sz in (-1, 1):
            c.tube("gold_d", [(sx * .92, .2, sz * .37), (sx * .92, 1.95, sz * .37)], .035, 8, 1)
            c.ball("gold", .055, (sx * .92, 1.98, sz * .37), seg=8, rings=6)
            c.lathe("gun_d", [(0, -.04), (.11, -.04), (.11, .04), (0, .04)], 12, (sx * .8, .11, sz * .3), (0, 0, 90))
    c.tube("gold", [(.95, 1.2, -.3), (1.12, 1.25, -.3), (1.12, 1.25, .3), (.95, 1.2, .3)], .03, 8, 3)
    j = Part("Jars", sharp=60)
    for row, y in enumerate((.34, 1.04, 1.74)):
        for z in (-.2, .2):
            for i in range(5):
                x = -.72 + .36 * i + (.05 if z > 0 else 0)
                c.lathe("wood_l", [(0, .4), (.12, .4), (.125, .42), (.12, .47), (0, .47)], 10, (x, y, z))
                j.lathe("tint", [(0, 0), (.13, 0), (.15, .03), (.155, .28), (.12, .36), (.105, .4), (0, .4)], 12, (x, y, z),
                        keys=["tint_d", "tint_d", "tint", "tint_l", "tint_l", "tint_l"])
    return [c, j]


@model("sight_lamp")
def _():
    """An inspector's lamp over the vats: a hood on a bent arm, .8 long, shining along +z, one red eye over it.
    Origin the middle of the glass."""
    p = Part("Lamp", sharp=50)
    M = xf((0, 0, 0), (90, 0, 0))
    p.lathe("gun", [(0, -.75), (.12, -.75), (.2, -.62), (.26, -.3), (.4, 0), (.43, .02), (.4, .03), (.36, 0), (0, -.06)], 20, M=M,
            keys=["gun_d", "gun_d", "maroon", "maroon", "sun_d", "sun_d", "gun_d", "lamp"])
    p.ball("lamp_red", .07, (0, .42, -.25), seg=9, rings=6)
    p.tube("gun_d", [(0, .2, -.6), (0, .7, -.8), (0, 1.5, -.75)], .06, 8, 3)
    return [p]


@model("sight_clip")
def _():
    """Marigold's clipboard: .4 x .55, a sheet all ticks. Front +z, origin its middle."""
    p = Part("Clip", sharp=50)
    p.plate("wood", round_rect(.4, .54, .03), .024, bevel=.006)
    p.plate("white", round_rect(.35, .46, .01, 1), .03, (0, -.02, 0), bevel=.002)
    p.plate("steel", round_rect(.16, .06, .015), .045, (0, .245, 0), bevel=.008)
    for k in range(6):
        y = .15 - .065 * k
        p.box("stone_l", (.17, .012, .034), (.04, y, 0), bevel=0)
        p.tube("red", [(-.13, y, .018), (-.115, y - .016, .018), (-.085, y + .022, .018)], .007, 5, 1)
    return [p]
