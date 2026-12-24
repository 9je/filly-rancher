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


# How letters are drawn by somepony small, in a box one wide and one high.
SCRAWL = {
    "N": [[(0, 0), (.05, 1), (.8, .05), (.82, 1.05)]],
    "O": [[(.45 + .42 * math.cos(math.tau * i / 11 + 1.7), .5 + .5 * math.sin(math.tau * i / 11 + 1.7)) for i in range(12)]],
    "T": [[(0, .95), (.85, 1.02)], [(.42, 1), (.4, 0)]],
    "A": [[(0, 0), (.42, 1.05), (.85, -.02)], [(.16, .4), (.7, .36)]],
    "P": [[(.05, 0), (.03, 1), (.6, .98), (.72, .74), (.55, .5), (.05, .48)]],
    "L": [[(.05, 1), (.02, .02), (.72, 0)]],
}


@model("heist_cover")
def _():
    """A bed sheet nailed over heist_board (4.5 x 2.6), hanging in folds, not quite long enough: the red
    string shows at the bottom. Spike has written on it. Origin at the middle of the board's foot."""
    p = Part("Cover", sharp=70)
    nx, ny = 46, 12
    nails = (-2.25, -.8, .75, 2.28)
    v, f = [], []
    for j in range(ny + 1):
        t = j / ny
        for i in range(nx + 1):
            x = -2.4 + 4.8 * i / nx
            sag = max(0.0, .5 - min(abs(x - n) for n in nails)) if x < -2.25 or x > 2.28 else min(abs(x - n) for n in nails)
            top = 2.78 - .2 * (sag / .75) ** 1.4
            low = .3 + .05 * math.sin(x * 2.3 + .6) - .09 * (x > 1.6)
            fold = math.sin(x * 9.0 + .7 * math.sin(x * 2.1)) * (.012 + .022 * t)
            v.append(Vector((x * (1 - .02 * t), top + (low - top) * t, .2 + .05 * t + fold)))
    for j in range(ny):
        for i in range(nx):
            a = j * (nx + 1) + i
            f.append([a, a + nx + 1, a + nx + 2, a + 1])
    p.add(v, f, "cream")
    for x in nails:
        p.ball("gun", (.045, .045, .03), (x, 2.76, .24))
    word = Part("Word", sharp=60)
    for row, (text, x0, y0, h) in enumerate((("NOT", -.95, 1.62, .5), ("A", .75, 1.6, .46), ("PLAN", -.92, .86, .52))):
        for k, c in enumerate(text):
            for line in SCRAWL[c]:
                pts = [(x0 + k * .52 + a * .4, y0 + b * h + .03 * math.sin(k * 5 + row)) for a, b in line]
                word.tube("red", [(x, y, .3) for x, y in pts], .03, 6, 2)
    return [p, word]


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


# --- the Steward's gold (world/gold_ranch.gd) ----------------------------------------------------------

@model("sick_bed")
def _():
    """A bed for something small, in Fluttershy's sick barn: half an apple crate, 1.0 x .74, straw heaped in
    it over the rim, a folded blanket in tint across the foot (+z end). The straw is .34 high."""
    p = Part("Bed", sharp=40)
    for s in (-1, 1):
        p.box("wood_l", (.05, .24, 1.0), (.35 * s, .14, 0), bevel=.014)
        p.box("wood", (.74, .24, .05), (0, .14, .48 * s), bevel=.014)
        for z in (-.46, .46):
            p.box("wood_d", (.09, .32, .09), (.35 * s, .16, z), bevel=.016)
    p.box("wood_d", (.68, .04, .94), (0, .04, 0), bevel=.01)
    p.ball("straw", (.33, .13, .46), (0, .24, 0), seg=14, rings=8)
    rng = random.Random(5)
    for i in range(34):
        a, r = rng.uniform(0, 6.283), rng.uniform(.35, 1.0)
        x, z = math.cos(a) * r * .31, math.sin(a) * r * .43
        y = .24 + .13 * math.sqrt(max(0, 1 - r * r))
        p.leaf("straw_d" if i % 3 == 0 else "straw", rng.uniform(.14, .24), .022,
               M=xf((x, y - .01, z), (rng.uniform(58, 84), math.degrees(a) + rng.uniform(-40, 40), 0)), bend=.2, fold=.05, rows=2)
    p.box("tint", (.66, .06, .3), (0, .335, .27), rot=(6, 0, 0), bevel=.03)
    p.box("tint_l", (.64, .05, .27), (.01, .385, .275), rot=(6, 2, 0), bevel=.024)
    for k in (-1, 1):
        p.box("cream", (.665, .062, .03), (0, .336, .27 + .1 * k), rot=(6, 0, 0), bevel=.008)
    return [p]


@model("sick_sign")
def _():
    """The sign by the barn door: a round-cornered board on one leg, 1.25 high, a pink heart on it with a
    sticking plaster across. Front +z."""
    p = Part("Sign", sharp=40)
    p.box("wood_d", (.09, 1.0, .07), (0, .5, -.02), rot=(0, 0, 2), bevel=.016)
    p.box("cream", (.72, .6, .06), (0, .95, .03), rot=(0, 0, -3), bevel=.05)
    M = xf((0, .93, .065), (0, 0, -3))
    pts = []
    for i in range(28):
        t = i / 28 * 2 * math.pi
        pts.append((.0118 * 16 * math.sin(t) ** 3, .0118 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))))
    p.plate("pink", pts[::-1], .035, M=M, bevel=.01)
    p.box("straw", (.24, .075, .016), (.01, .955, .1), rot=(0, 0, 32), bevel=.007)
    p.box("cream", (.075, .062, .02), (.01, .955, .102), rot=(0, 0, 32), bevel=.005)
    return [p]


@model("flower_pot")
def _():
    """What a pony leaves by your door when she has been to see you: a small clay pot, .5 high with its
    flower, and the flower is her color (tint). Origin on the ground."""
    p = Part("Pot", sharp=50)
    p.lathe("orange", [(0, 0), (.1, 0), (.14, .17), (.17, .17), (.17, .23), (.14, .23)], 16,
            keys=["bark", "bark", "orange", "orange", "orange", "orange"])
    p.lathe("soil", [(.14, .2), (0, .22)], 14)
    for x, z, h, r in ((0, 0, .5, .13), (-.09, .05, .37, .085), (.09, .04, .34, .075)):
        d = Vector((x * 2.2, .55, .6 + z)).normalized()
        c = Vector((x * 1.25, h, z + .03))
        p.tube("leaf_d", [(x * .5, .2, z * .4), (x * 1.1, h * .72, z * .7), tuple(c - d * .01)], .011, 5, 3)
        M = aim(c, c + d)
        for k in range(7):
            p.leaf("tint" if k % 2 else "tint_l", r, r * .62, M=M @ xf((0, .008, 0), (72, k * 360 / 7, 0)), bend=.14, fold=.12, rows=3)
        p.ball("gold", (r * .28, r * .2, r * .28), M @ Vector((0, .018, 0)), seg=9, rings=6)
    for a in (20, 150, 265):
        p.leaf("leaf", .16, .075, M=xf((0, .2, 0), (48, a, 0)), bend=.3, fold=.2, rows=4)
    return [p]


@model("gold_bucket")
def _():
    """The Mayor's present: a fat white bucket of gold paint, .62 high with its handle down, brimming and
    run over one side, a pink bow round it. Brush (own part, laid across the top). Front +z, origin on the ground."""
    p = Part("Bucket", sharp=60)
    p.lathe("white", [(0, 0), (.25, 0), (.27, .03), (.33, .5), (.36, .52), (.36, .56), (.32, .56), (.31, .5)], 22,
            keys=["cream", "cream", "white", "cream", "cream", "cream", "cream"])
    p.disc("gold", .315, .03, (0, .51, 0), seg=22, bevel=.006)
    # What ran over: three tongues of it down the front.
    for x, h, w in ((-.13, .3, .05), (.02, .16, .06), (.16, .36, .045)):
        z = lambda y: .27 + .06 * y / .5 + .012
        p.tube("gold", [(x, .56, z(.52) - .03 - x * x), (x, .5, z(.5) - x * x * 1.5), (x, h, z(h) - x * x * 1.6)], w, 8, 3, flat=.6)
        p.ball("gold", (w * 1.15, w * 1.3, w * .7), (x, h, z(h) - x * x * 1.6))
    p.ring("pink", .305, .028, (0, .2, 0), seg=22, rs=6)
    for s in (-1, 1):
        p.plate("pink_d", [(0, 0), (s * .2, .1), (s * .22, -.08)][::s], .04, M=xf((s * .02 + .2, .22, .28), (0, 25, 0)), bevel=.014)
    p.ball("pink", (.05, .05, .04), (.2, .22, .3))
    p.tube("gun_l", [(-.35, .5, 0), (-.4, .36, .2), (-.2, .3, .38), (.2, .3, .38), (.4, .36, .2), (.35, .5, 0)], .014, 6, 3)
    b = Part("Brush", pivot=(0, .6, 0), sharp=50)
    b.beam("wood_l", (-.5, .68, .02), (-.02, .6, 0), .05, .035, bevel=.014)
    b.box("gun_l", (.1, .05, .15), (.03, .595, 0), rot=(0, 0, -9), bevel=.01)
    b.box("cream", (.12, .045, .14), (.13, .58, 0), rot=(0, 0, -9), bevel=.012)
    b.box("gold", (.1, .05, .15), (.23, .564, 0), rot=(0, 0, -9), bevel=.02)
    return [p, b]


@model("gold_sun")
def _():
    """A sun to buy, 5 across, hung on a chain: a fat gold face, twelve rays in two lengths, and it smiles
    with its eyes shut. Front +z, origin at its middle; the chain goes up from it."""
    p = Part("Sun", sharp=40)
    p.ball("sun", (1.5, 1.5, .55), (0, 0, 0), seg=32, rings=14)
    p.ring("gold", 1.5, .13, (0, 0, 0), rot=(90, 0, 0), seg=36, rs=8)
    for i in range(12):
        a = math.tau * i / 12
        L = 2.5 if i % 2 == 0 else 2.15
        w = .34 if i % 2 == 0 else .24
        d = lambda r, o: (math.cos(a) * r - math.sin(a) * o, math.sin(a) * r + math.cos(a) * o)
        p.plate("gold" if i % 2 == 0 else "orange", [d(1.6, -w), d(L, 0), d(1.6, w)], .22, bevel=.05)
    arc = lambda cx, cy, r, a0, a1, z, n=9: [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n)), z) for i in range(n + 1)]
    for s in (-1, 1):
        p.tube("mahog", arc(s * .52, .2, .26, 200, 340, .5), .055, 8, 1)
        p.ball("pink_l", (.2, .14, .06), (s * .85, -.22, .42))
    p.tube("mahog", arc(0, -.02, .55, 215, 325, .53), .06, 8, 1)
    for k in range(7):
        p.ring("gun_l", .16, .045, (0, 1.75 + .24 * k, 0), rot=(90, 0, 0) if k % 2 else (90, 90, 0), seg=12, rs=6)
    return [p]
