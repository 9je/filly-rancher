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


# --- the heist board (world/heist_board.gd, docs/HEIST.md) ----------------------------------------------

def _crayon(p, key, pts, r=.012, z=.075):
    """A line somepony small drew: a fat round stroke lying on the paper."""
    p.tube(key, [(x, y, z) for x, y in pts], r, 5, 1)


BOARD_ROWS = [2.02, 1.28, .54]


@model("heist_board")
def _():
    """Spike's plan, 4.5 wide and 2.6 high, flat on a wall behind it (back at z 0), origin at the middle of
    its foot. In the middle a crayon drawing of Sunny Acres with its front off. Six places for a photo
    (heist_photo) at x -1.86 and 1.86 and for a card (heist_card_*) at x -1.24 and 1.24, on the three
    rows. Done_<job>: what the drawing gains when that job is done. String_<job>: from photo to drawing."""
    p = Part("Board", sharp=45)
    for i in range(6):
        y = .22 + .44 * i
        w = 4.5 + (.09 if i % 2 else -.04)
        p.box(["wood", "wood_l"][i % 2], (w, .42, .05), (.02 * (-1) ** i, y, .03), rot=(0, 0, .25 * (-1) ** i), bevel=.014)
    for s in (-1, 1):
        p.box("wood_d", (.12, 2.72, .04), (s * 2.0, 1.32, .0), bevel=.012)
    # The sheet, taped at the corners.
    p.plate("cream", [(-.86, .42), (.84, .38), (.88, 2.3), (-.84, 2.34)], .016, M=xf((0, 0, .062)), bevel=.003)
    for x, y, a in ((-.82, .42, 45), (.82, .4, -45), (.84, 2.28, 45), (-.82, 2.32, -45)):
        p.box("sun_l", (.22, .07, .008), (x, y, .076), rot=(0, 0, a), bevel=.002)
    # The house on top: yellow, a heart, a smile of a door. And what is under it, in black.
    _crayon(p, "orange", [(-.5, 1.62), (-.5, 1.98), (0, 2.24), (.5, 1.98), (.5, 1.62), (-.5, 1.62)], .014)
    _crayon(p, "pink_d", [(-.1, 1.63), (-.1, 1.82), (0, 1.88), (.1, 1.82), (.1, 1.63)])
    p.plate("red", heart_pts(.075), .012, M=xf((0, 2.05, .074)), bevel=.002)
    _crayon(p, "leaf", [(-.76, 1.62), (-.62, 1.65), (-.5, 1.62)])
    _crayon(p, "leaf", [(.5, 1.62), (.64, 1.65), (.78, 1.62)])
    _crayon(p, "black", [(-.72, 1.56), (-.74, .56), (.0, .53), (.74, .56), (.72, 1.56), (-.72, 1.56)], .016)
    # Three presses, drawn by somepony who has not seen them, with teeth.
    for i, x in enumerate((-.4, .0, .4)):
        _crayon(p, "red_d", [(x - .13, 1.36), (x + .13, 1.36), (x + .13, 1.2), (x - .13, 1.2), (x - .13, 1.36)])
        _crayon(p, "red_d", [(x, 1.36), (x, 1.54)])
        _crayon(p, "red_d", [(x - .13, 1.2), (x - .087, 1.13), (x - .043, 1.2), (x, 1.13), (x + .043, 1.2), (x + .087, 1.13), (x + .13, 1.2)], .009)
    # A pony under the last one: a round, a round, four sticks. Scribbled out.
    _crayon(p, "sky", [(.4 + .07 * math.cos(math.tau * i / 9), .93 + .05 * math.sin(math.tau * i / 9)) for i in range(10)], .01)
    _crayon(p, "sky", [(.49 + .035 * math.cos(math.tau * i / 8), .99 + .035 * math.sin(math.tau * i / 8)) for i in range(9)], .01)
    for x in (.36, .45):
        _crayon(p, "sky", [(x, .89), (x, .82)], .01)
    _crayon(p, "red", [(.28, .86), (.54, 1.0), (.3, .94), (.55, .9), (.31, 1.01), (.52, .83)], .009, .084)
    _crayon(p, "black", [(-.7, .8), (.7, .79)])
    # The shelf for the jar.
    p.box("wood_l", (.9, .05, .3), (0, .17, .17), bevel=.012)
    for x in (-.34, .34):
        p.beam("wood_d", (x, .02, .04), (x, .15, .26), .05)
    out = [p]

    def job(name, side, row, to):
        q = Part("String_" + name, sharp=60)
        a = (side * 1.86, BOARD_ROWS[row] + .24, .11)
        b = (to[0], to[1], .1)
        mid = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - .07, .1)
        q.tube("red", [a, mid, b], .011, 6, 4)
        q.ball("red", (.03, .03, .03), b)
        out.append(q)
        return q

    job("key", -1, 0, (-.3, 1.98))
    job("lantern", -1, 1, (-.6, 1.3))
    job("hole", -1, 2, (-.62, .6))
    job("cloud", 1, 0, (.32, 2.12))
    job("cake", 1, 1, (.6, 1.12))
    job("cello", 1, 2, (.7, .66))

    d = Part("Done_key", sharp=60)
    _crayon(d, "gold", [(-.42 + .05 * math.cos(math.tau * i / 9), 1.78 + .05 * math.sin(math.tau * i / 9)) for i in range(10)], .012, .08)
    _crayon(d, "gold", [(-.37, 1.78), (-.2, 1.78), (-.2, 1.73)], .012, .08)
    _crayon(d, "gold", [(-.25, 1.78), (-.25, 1.74)], .012, .08)
    e = Part("Done_lantern", sharp=60)
    for x in (-.55, -.2, .2):
        _crayon(e, "sun", [(x, .74), (x - .1, .6), (x + .1, .6), (x, .74)], .011, .08)
    f = Part("Done_hole", sharp=60)
    _crayon(f, "wood_d", [(-.8, .47), (-.7, .5), (-.62, .58), (-.56, .7), (-.6, .8)], .024, .08)
    g = Part("Done_cloud", sharp=60)
    _crayon(g, "sky", [(.2, 2.24), (.26, 2.29), (.36, 2.3), (.44, 2.26), (.52, 2.28), (.58, 2.22), (.52, 2.18), (.26, 2.18), (.2, 2.24)], .012, .08)
    _crayon(g, "sky", [(.4, 2.18), (.36, 2.02)], .01, .08)
    h = Part("Done_cake", sharp=60)
    _crayon(h, "pink", [(.52, .84), (.52, .97), (.68, .97), (.68, .84), (.52, .84)], .012, .09)
    _crayon(h, "pink", [(.6, .97), (.6, 1.03)], .01, .09)
    k = Part("Done_cello", sharp=60)
    _crayon(k, "violet", [(.62, .74), (.68, .7), (.64, .64), (.72, .6)], .012, .08)
    _crayon(k, "violet", [(.3, .62), (.34, .7), (.4, .62), (.46, .7), (.52, .62)], .012, .08)
    return out + [d, e, f, g, h, k]


@model("heist_photo")
def _():
    """A photo with a white edge, .52 wide and .6 high, pinned at the top, origin at the pin; it hangs
    down. The picture (a .44 square) is laid on it at (0, -.25, .013). Its back is brown paper."""
    p = Part("Photo", sharp=45)
    p.plate("white", [(-.26, -.57), (.26, -.57), (.26, .03), (-.26, .03)], .012, M=xf((0, 0, .004)), bevel=.002)
    p.plate("paper_d", [(-.255, -.565), (.255, -.565), (.255, .025), (-.255, .025)], .01, M=xf((0, 0, -.006)), bevel=.002)
    p.ball("red", (.028, .028, .028), (0, 0, .03))
    return [p]


def _card(name, key, draw):
    @model("heist_card_" + name)
    def _():
        p = Part("Card", sharp=50)
        p.plate("cream", round_rect(.4, .46, .04), .014, M=xf((0, -.2, .004)), bevel=.003)
        p.ball(key, (.024, .024, .024), (0, 0, .022))
        draw(p)
        return [p]


def _c_key(p):
    p.ring("gold", .058, .017, (-.09, -.2, .03), rot=(90, 0, 0), seg=14, rs=6)
    p.box("gold", (.18, .028, .024), (.05, -.2, .03), bevel=.005)
    p.box("gold", (.026, .06, .024), (.12, -.235, .03), bevel=.004)
    p.box("gold", (.026, .045, .024), (.07, -.23, .03), bevel=.004)


def _c_lantern(p):
    p.box("black", (.15, .03, .03), (0, -.31, .03), bevel=.005)
    p.box("sun", (.11, .14, .026), (0, -.225, .03), bevel=.012)
    p.plate("black", [(-.09, -.15), (.09, -.15), (.03, -.1), (-.03, -.1)], .03, M=xf((0, 0, .02)), bevel=.004)
    p.ring("black", .035, .008, (0, -.075, .03), rot=(90, 0, 0), seg=10, rs=5)


def _c_hole(p):
    p.beam("wood", (-.1, -.09, .03), (.03, -.24, .03), .026)
    p.plate("steel", [(-.0, -.22), (.05, -.17), (.11, -.24), (.12, -.33), (.03, -.31)], .02, M=xf((0, 0, .025)), bevel=.004)


def _c_cloud(p):
    p.puffs("sky", [((-.08, -.22, .02), .055), ((.0, -.19, .02), .07), ((.09, -.22, .02), .055)])
    p.plate("sun", [(.0, -.25), (.05, -.25), (.02, -.3), (.05, -.3), (-.03, -.38), (-.005, -.32), (-.03, -.32)], .016, M=xf((0, 0, .02)), bevel=.002)


def _c_cake(p):
    p.box("pink", (.2, .08, .03), (0, -.29, .025), bevel=.012)
    p.box("white", (.14, .07, .03), (0, -.215, .025), bevel=.012)
    p.box("sky", (.018, .06, .02), (0, -.15, .025), bevel=.003)
    p.ball("orange", (.014, .022, .012), (0, -.108, .025))


def _c_cello(p):
    p.ball("wood", (.062, .06, .018), (0, -.27, .022))
    p.ball("wood", (.048, .048, .018), (0, -.19, .022))
    p.box("black", (.018, .15, .02), (0, -.13, .036), bevel=.003)
    p.beam("white", (-.12, -.27, .05), (.13, -.21, .05), .012)


for _n, _k, _d in (("key", "gold", _c_key), ("lantern", "sun", _c_lantern), ("hole", "wood_l", _c_hole),
                   ("cloud", "sky", _c_cloud), ("cake", "pink", _c_cake), ("cello", "violet", _c_cello)):
    _card(_n, _k, _d)


@model("heist_ring")
def _():
    """The Mayor's keys, hung by the ring from the back of her chair: origin where it hangs, .5 long, flat
    on x and y. Key: the one with the heart, which comes off. Carrot: what goes on instead. Two small ones stay."""
    def key(p, key_, at, ang, s, heart):
        M = xf(at, (0, 0, ang))
        if heart:
            p.plate("pink", heart_pts(.075 * s), .03, M=M @ xf((0, -.09 * s, 0)), bevel=.006)
            p.plate("pink_l", heart_pts(.035 * s), .036, M=M @ xf((0, -.085 * s, 0)), bevel=.004)
        else:
            p.plate(key_, disc(.05 * s), .022, M=M @ xf((0, -.06 * s, 0)), bevel=.005)
        p.plate(key_, [(-.014 * s, -.3 * s), (.014 * s, -.3 * s), (.014 * s, -.12 * s), (-.014 * s, -.12 * s)], .024, M=M, bevel=.004)
        for y in (-.29, -.24):
            p.plate(key_, [(.01 * s, (y - .014) * s), (.062 * s, (y - .014) * s), (.062 * s, (y + .014) * s), (.01 * s, (y + .014) * s)], .024, M=M, bevel=.003)
    p = Part("Ring", sharp=50)
    p.ring("steel", .085, .011, (0, -.08, 0), rot=(90, 0, 0), seg=16, rs=6)
    key(p, "steel", (-.05, -.15, .012), -24, .8, False)
    key(p, "wood_d", (.055, -.15, -.012), 26, .7, False)
    q = Part("Key", pivot=(0, -.155, .02), sharp=50)
    key(q, "gold", (0, -.155, .02), 0, 1.25, True)
    c = Part("Carrot", pivot=(0, -.155, .02), sharp=60)
    c.lathe("carrot", [(0, -.36), (.012, -.33), (.03, -.25), (.046, -.14), (.05, -.07), (.034, -.03), (0, -.025)], 12, at=(0, -.155, .02))
    for y, w in ((-.12, .1), (-.2, .078), (-.28, .05)):
        c.box("carrot_d", (w * .55, .008, .01), (.01, -.155 + y, .02 + w * .48), bevel=.002)
    for a in (-28, 0, 28):
        c.leaf("leaf_l", .15, .05, at=(0, -.185, .02), rot=(0, 0, a))
    return [p, q, c]
