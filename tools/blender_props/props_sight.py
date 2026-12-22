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
