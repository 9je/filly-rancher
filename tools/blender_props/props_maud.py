"""Maud's game of fetch (game/char_games/maudpie.gd). Run by build_game_props.py, in its namespace."""


def _pebble(p, key, size, seed, top=None, band=None, seg=18, rings=11):
    """A river-worn stone on the ground: an egg gone out of true, smooth. band: a vein's material."""
    rng = random.Random(seed)
    a, b, c = (rng.uniform(0, 6.28) for _ in range(3))
    verts, faces, ks = [], [], []
    for j in range(rings + 1):
        t = math.pi * j / rings
        for i in range(seg):
            u = math.tau * i / seg
            x, y, z = math.sin(t) * math.sin(u), -math.cos(t), math.sin(t) * math.cos(u)
            q = 1 + .07 * math.sin(2 * u + a) * math.sin(t) + .06 * math.sin(3 * u + b) * math.sin(t) ** 2 + .05 * math.sin(2.4 * y + c)
            verts.append((x * q * size[0] / 2, max(y * q, -.86) * size[1] / 2 + size[1] * .43, z * q * size[2] / 2))
    for j in range(rings):
        for i in range(seg):
            n = (i + 1) % seg
            faces.append([j * seg + i, j * seg + n, (j + 1) * seg + n, (j + 1) * seg + i])
            ks.append(band if band and j == rings // 2 + 1 else (top if top and j >= rings - 4 else key))
    p.add(verts, faces, ks)
    return [verts[j * seg:(j + 1) * seg] for j in range(rings + 1)]


@model("maud_boulder")
def _():
    """Boulder, her pet: a plain smooth stone .5 across on its underside, in a blue collar with a gold tag (+z)."""
    p = Part("Boulder", sharp=50)
    rows = _pebble(p, "stone_d", (.52, .42, .46), 4, "stone", seg=24, rings=14)
    # The collar sits round his middle as it would round a neck he has not got.
    ring = [(x * 1.02, y, z * 1.02) for x, y, z in rows[7]]
    p.tube("blue", ring, .03, 8, 1, close=True)
    y0, z0 = ring[0][1], ring[0][2]
    p.box("gold_l", (.08, .075, .03), (0, y0, z0 + .022), bevel=.012)
    p.ring("gold_d", .02, .007, (0, y0 - .045, z0 + .036), (90, 0, 0), seg=10, rs=5)
    p.disc("gold", .05, .018, (0, y0 - .1, z0 + .022), (90, 0, 0), seg=16, bevel=.005)
    return [p]


for _n, _s, _k, _t, _b, _q in (("maud_rock_a", (.56, .38, .46), "stone_d", "stone", None, 21), ("maud_rock_b", (.46, .42, .44), "lime_d", "lime", None, 33),
                               ("maud_rock_c", (.6, .32, .5), "stone", "stone_l", "white", 47)):
    def _fn(s=_s, k=_k, t=_t, b=_b, q=_q):
        p = Part("Rock", sharp=50)
        _pebble(p, k, s, q, t, b)
        return [p]
    BUILDERS[_n] = _fn


@model("maud_rock_hat")
def _():
    """A rock that has had Pinkie at it: a party hat, a painted face, no choice in the matter. Face +z."""
    p = Part("Rock", sharp=50)
    _pebble(p, "stone_d", (.54, .44, .48), 61, "stone")
    p.lathe("pink", [(.13, .375), (.135, .385), (.112, .455), (.088, .525), (.064, .595), (.04, .665), (0, .76)], 16, M=xf((0, 0, 0), (0, 0, -7)),
            keys=["pink_d", "pink", "gold_l", "pink", "gold_l", "pink"])
    p.ball("gold_l", .045, (.09, .765, 0), seg=10, rings=7)
    for sx in (-1, 1):
        p.ball("white", (.052, .064, .022), (sx * .085, .27, .213), (-14, sx * 18, 0), seg=12, rings=7)
        p.ball("black", (.024, .032, .014), (sx * .082, .268, .233), (-14, sx * 18, 0), seg=10, rings=6)
    p.tube("pink_d", [(-.1, .165, .222), (-.05, .125, .24), (0, .112, .246), (.05, .125, .24), (.1, .165, .222)], .014, 6)
    return [p]


@model("maud_cushion")
def _():
    """Boulder's cushion, 1.0 square: blue ticking, piped, a tassel each corner, and a dent the shape of him. His seat is at .13."""
    p = Part("Cushion", sharp=80)
    n = 14
    R = .48

    def edge(u, v):
        # A square with its corners drawn out and its sides pulled in.
        k = 1 - .09 * (1 - u * u) * (v * v) - .09 * (1 - v * v) * (u * u)
        return u * R * (1 - .09 * (1 - v * v)) * (1 if k else 1), v * R * (1 - .09 * (1 - u * u))

    def puffed(u, v):
        return max(0.0, (1 - u ** 4) * (1 - v ** 4)) ** .5
    for s in (1, -1):
        verts, faces, ks = [], [], []
        for i in range(n + 1):
            for j in range(n + 1):
                u, v = -1 + 2 * i / n, -1 + 2 * j / n
                x, z = edge(u, v)
                h = puffed(u, v) * (.13 if s > 0 else .09)
                if s > 0:
                    h -= .075 * math.exp(-(u * u + v * v) / .16)
                verts.append((x, .1 + s * h, z))
        for i in range(n):
            for j in range(n):
                a = i * (n + 1) + j
                f = [a, a + 1, a + n + 2, a + n + 1]
                faces.append(f if s > 0 else f[::-1])
                ks.append(("denim", "denim", "steel", "denim")[i % 4] if s > 0 else "blue_d")
        p.add(verts, faces, ks)
    rim = []
    for k in range(4):
        for i in range(8):
            t = -1 + i / 4
            u, v = [(t, 1), (1, -t), (-t, -1), (-1, t)][k]
            x, z = edge(u, v)
            rim.append((x, .1, z))
    p.tube("cream", rim, .017, 6, 1, close=True)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.ball("gold", .03, (sx * .5, .1, sz * .5), seg=9, rings=6)
            p.lathe("gold", [(0, 0), (.036, 0), (.022, .07), (.012, .1)], 9, M=aim((sx * .57, .02, sz * .57), (sx * .5, .1, sz * .5)), keys=["gold_d", "gold", "gold_d"])
    return [p]


@model("maud_hammer")
def _():
    """A geologist's hammer lying in the grass, .75 long down x: a square face, a pick, a worn blue grip."""
    p = Part("Hammer", sharp=40)
    p.tube("wood_l", [(-.36, .055, 0), (-.1, .06, 0), (.3, .07, 0)], [.026, .024, .024], 9)
    p.tube("denim", [(-.38, .055, 0), (-.25, .057, 0), (-.12, .06, 0)], [.036, .032, .036], 9)
    for x in (-.32, -.26, -.2):
        p.ring("blue_d", .034, .006, (x, .056, 0), (0, 0, 90), seg=12, rs=4)
    p.box("iron", (.1, .085, .13), (.31, .07, 0), bevel=.015)
    p.box("steel", (.085, .08, .13), (.31, .07, -.12), bevel=.018)
    p.box("iron_d", (.1, .095, .035), (.31, .07, -.19), bevel=.01)
    p.tube("steel", [(.31, .07, .05), (.3, .068, .15), (.26, .06, .25), (.2, .045, .33)], [.045, .04, .026, .006], 8)
    return [p]


@model("maud_lunch")
def _():
    """Lunch: a rock sandwich on a plate with one bite's worth of crumbs, and the cupcake her sister sent. .95 long."""
    p = Part("Lunch", sharp=45)
    p.lathe("white", [(0, .0), (.17, .0), (.28, .035), (.29, .045), (.18, .022), (0, .02)], 24, (-.18, 0, 0), keys=["white", "sky", "sky", "white", "white"])
    loaf = [(-.15, -.12), (.15, -.12), (.155, .06), (.19, .1), (.16, .16), (.0, .18), (-.16, .16), (-.19, .1), (-.155, .06)]
    p.plate("crust", loaf, .05, (-.18, .05, 0), (-90, 14, 0), bevel=.014)
    p.rock("stone_d", (.31, .09, .27), (-.18, .1, 0), (0, 14, 0), 8, 18, "stone", bevel=.06)
    p.rock("stone", (.14, .08, .12), (-.03, .105, .09), (0, 50, 0), 3, 14, "stone_l", bevel=.06)
    p.leaf("leaf_l", .16, .13, (-.3, .11, .1), (62, -40, 0), bend=.3)
    p.plate("crust", loaf, .05, (-.18, .175, 0), (-86, 20, 3), bevel=.014)
    p.plate("cream", [(x * .86, y * .86) for x, y in loaf], .012, (-.18, .203, 0), (-86, 20, 3), bevel=.004)
    for x, z in ((.03, -.17), (-.0, -.21), (-.36, .17)):
        p.rock("stone_d", (.04, .03, .035), (x, .04, z), seed=int(abs(x) * 100) + 2, n=9, bevel=.1)
    p.lathe("pink_d", [(0, 0), (.075, 0), (.105, .1), (0, .1)], 16, (.27, .01, .04), wave=.05, waves=8)
    p.lathe("pink_l", [(.112, .1), (.12, .125), (.1, .16), (.085, .165), (.08, .2), (.05, .215), (.045, .24), (0, .265)], 16, (.27, .01, .04))
    p.rock("stone", (.075, .06, .07), (.27, .285, .04), seed=6, n=14, top="stone_l", bevel=.08)
    for k in range(6):
        a = k * 1.05
        p.ball(("gold_l", "teal", "white")[k % 3], .013, (.27 + math.sin(a) * .098, .165, .04 + math.cos(a) * .098), seg=6, rings=4)
    return [p]
