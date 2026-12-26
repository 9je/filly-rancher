"""Applebuck season (game/char_games/applejack.gd), from the pictures of "Applebuck Season": the round heart of a
tree on its hill, the ring of yellow bushel tubs under it, the woven baskets either side of her, the cup the town gave
her. Run by build_game_props.py, in its namespace."""


def heap_of(p, R, H, n, seed, green=.18, r=.085):
    """Apples heaped in a dome `R` across its foot and `H` high, foot at y 0; a few of them green."""
    rng = random.Random(seed)
    for i in range(n):
        t = (i + .5) / n
        q = math.sqrt(t)
        a = i * 2.39996 + rng.uniform(-.2, .2)
        y = H * (1 - q * q) + rng.uniform(-.01, .01)
        key = "leaf" if rng.random() < green else ("red_d" if rng.random() < .35 else "red")
        apple(p, (math.sin(a) * R * q, y, math.cos(a) * R * q), r * rng.uniform(.95, 1.12), key,
              (rng.uniform(-40, 40), rng.uniform(0, 360), rng.uniform(-40, 40)), lod=1, leaf=i % 4 == 0)


@model("aj_tub")
def _():
    """A bushel tub, .58 high and 1.24 across its rim: pale slats leaning out, two hoops. Empty: "Tub". Its apples are
    aj_heap, set in it by the game."""
    p = Part("Tub", sharp=42)
    p.staves(["straw", "gold_l", "sun_l", "gold_l"], [(.44, 0), (.5, .2), (.56, .4), (.6, .56)], 16, .022, .07)
    p.lathe("wood_l", [(.605, .565), (.555, .56), (.52, .4), (.42, .05), (0, .05)], 24, keys=["sun_l", "wood", "wood_d", "wood_dd"])
    for y, r in ((.13, .485), (.42, .572)):
        p.lathe("wood_d", [(r - .015, y - .045), (r + .022, y - .04), (r + .036, y + .04), (r, y + .045)], 24)
        for a in (20, 200):
            A = math.radians(a)
            p.ball("steel", .018, (math.sin(A) * (r + .035), y, math.cos(A) * (r + .035)), seg=6, rings=4)
    p.ring("sun_l", .585, .032, (0, .56, 0), seg=28, rs=6)
    # A rope handle either side.
    for s in (-1, 1):
        p.tube("straw_d", [(s * .585, .47, -.13), (s * .67, .38, -.1), (s * .69, .34, 0), (s * .67, .38, .1), (s * .585, .47, .13)], .022, 6, 3)
    return [p]


@model("aj_heap")
def _():
    """What fills a tub: a dome of apples 1 across at its foot, .34 high, its foot at y 0."""
    p = Part("Heap", sharp=60)
    p.lathe("red_d", [(.5, -.05), (.47, .06), (.3, .2), (0, .27)], 18)
    heap_of(p, .47, .27, 46, 4)
    return [p]


@model("aj_baskets")
def _():
    """The two woven baskets she carries, one either side, .5 deep, rims at y 0 where her back is; the strap over it. "L" and
    "R": where the apples go, at the rims."""
    p = Part("Baskets", sharp=46)
    for s in (-1, 1):
        q = Part("t")
        q.weave("straw", "straw_d", .23, .335, .44, rows=6, cols=18, bulge=.02)
        q.ring("wood_l", .335, .036, (0, .45, 0), seg=20, rs=6)
        q.ring("wood_d", .3, .02, (0, .2, 0), seg=20, rs=5)
        p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((s * .6, -.44, 0), (0, 0, s * -4)))
    for z in (-.12, .12):
        p.tube("wood_d", [(-.42, -.02, z), (-.3, .03, z), (-.16, .06, z), (0, .07, z), (.16, .06, z), (.3, .03, z), (.42, -.02, z)], .034, 6, 3, flat=.5)
    # A cinch with a buckle, right round her.
    p.tube("wood_d", [(-.32, .02, 0), (-.34, -.2, 0), (-.27, -.42, 0), (0, -.54, 0), (.27, -.42, 0), (.34, -.2, 0), (.32, .02, 0)], .03, 6, 3, flat=.5)
    return [p]


@model("aj_cup")
def _():
    """The Prized Pony cup, 1.5 high: gold, two curling ears for handles, an apple on its front, open at the top (rim .5 out at
    y 1.42), a little gold pony's horseshoe on the foot."""
    p = Part("Cup", sharp=50)
    p.box("wood_d", (.78, .16, .78), (0, .08, 0), bevel=.03)
    p.box("mahog_d", (.66, .12, .66), (0, .21, 0), bevel=.03)
    p.plate("gold_l", round_rect(.42, .09, .02), .02, (0, .085, .395), bevel=.006)
    p.lathe("gold", [(0, .27), (.29, .27), (.3, .31), (.17, .36), (.085, .45), (.075, .55), (.13, .6), (.13, .64), (.09, .68), (.24, .76), (.4, .92),
                     (.47, 1.12), (.49, 1.3), (.53, 1.4), (.55, 1.42), (.52, 1.44), (.47, 1.38), (.44, 1.1), (.3, .88), (0, .82)], 30,
            keys=["gold_d", "gold_d", "gold", "gold_d", "gold", "gold", "gold_l", "gold_d", "gold", "gold", "gold", "gold", "gold", "gold_l", "gold_l", "gold_l", "gold_d", "gold_d", "gold_d"])
    p.ring("gold_l", .478, .02, (0, 1.16, 0), seg=30, rs=5)
    for s in (-1, 1):
        p.tube("gold", [(s * .47, 1.26, 0), (s * .68, 1.36, 0), (s * .84, 1.24, 0), (s * .78, 1.04, 0), (s * .6, .98, 0), (s * .58, 1.09, 0), (s * .66, 1.12, 0)],
               [.045, .05, .05, .045, .04, .035, .02], 8, 4)
        p.tube("gold_d", [(s * .62, .97, 0), (s * .5, .9, 0), (s * .36, .86, 0)], (.035, .03), 7, 3)
    # Its apple, and a leaf.
    for (r, k, z) in ((.15, "gold_d", .455), (.125, "red", .475)):
        pts = [(math.sin(a) * r * (1 + .1 * math.cos(2 * a)), math.cos(a) * r * (.95 if math.cos(a) < .8 else .82)) for a in [math.tau * i / 18 for i in range(18)]]
        p.plate(k, pts, .05, (0, .99, z), (-16, 0, 0), .015)
    p.leaf("leaf", .13, .07, (.01, 1.1, .5), (0, 0, -40), .1, rows=3)
    # The long lick of light on its left.
    p.tube("white", [(-.24, .96, .325), (-.275, 1.1, .36), (-.285, 1.24, .378)], (.016, .024), 5, 3)
    return [p]


@model("aj_tree")
def _():
    """The tree on the hill: 5.4 high, its crown the shape of a heart. "Trunk" is the whole tree with nothing on it, black
    branches like a hand; "Crown" (pivot at its foot, y 2.1) the leaves; "Apples" what hangs on it."""
    t = Part("Trunk", sharp=52)
    t.tube("bark_d", [(0, -.4, 0), (.02, .15, 0), (-.03, 1.0, .02), (.03, 1.9, 0), (0, 2.6, 0)], [.62, .37, .27, .25, .2], 12, 4)
    for i, a in enumerate((15, 95, 170, 250, 320)):
        A = math.radians(a)
        x, z = math.sin(A), math.cos(A)
        t.tube("bark_d", [(x * .12, .5, z * .12), (x * .4, .16, z * .4), (x * .78, -.02, z * .78), (x * 1.05, -.2, z * 1.05)], [.17, .15, .09, .03], 7, 3)
    # Its fingers.
    for i, (a, up, out, r) in enumerate(((10, 4.6, 1.0, .13), (75, 4.3, 1.55, .12), (140, 4.6, 1.0, .12), (200, 4.4, 1.5, .13), (265, 4.9, 1.15, .12), (325, 4.2, 1.6, .11), (40, 4.7, .5, .12))):
        A = math.radians(a)
        x, z = math.sin(A), math.cos(A) * .62
        w = .22 if i % 2 else -.2
        mid = (x * out * .55 + z * w, 2.2 + (up - 2.2) * .5, z * out * .55 - x * w)
        t.tube("bark_d", [(x * .06, 2.1, z * .06), mid, (x * out * .9, up - .5, z * out * .9), (x * out, up, z * out)], [r, r * .72, r * .4, .012], 7, 4)
        t.tube("bark_d", [mid, (mid[0] + x * .4 - z * w * 2, mid[1] + .45, mid[2] + z * .4 + x * w * 2), (mid[0] + x * .55 - z * w * 3, mid[1] + .95, mid[2] + z * .55 + x * w * 3)], [r * .55, r * .3, .01], 6, 3)
    for y, a, r in ((.55, 0, .33), (.9, 24, .285), (1.3, -28, .265), (1.6, 40, .262), (.75, 180, .3), (1.2, 150, .27)):
        A = math.radians(a)
        t.tube("wood_dd", [(math.sin(A - .32) * r, y, math.cos(A - .32) * r), (math.sin(A) * (r + .012), y + .05, math.cos(A) * (r + .012)), (math.sin(A + .3) * r, y - .01, math.cos(A + .3) * r)], (.024, .012), 5, 3)
    # Where her hooves have been, year after year.
    for s in (-1, 1):
        t.tube("plank_d", [(s * .1 - .05, .98, .285), (s * .1 - .05, 1.07, .285), (s * .1, 1.1, .29), (s * .1 + .05, 1.07, .285), (s * .1 + .05, .98, .285)], .014, 5, 2)
    c = Part("Crown", (0, 2.1, 0), sharp=50)
    # A heart as she faces it: two heads, and a point where the trunk goes in.
    lumps = [((-.88, 4.35, 0), 1.02), ((.88, 4.35, 0), 1.02), ((-.95, 3.6, .1), .95), ((.95, 3.6, -.1), .95), ((0, 3.6, .35), .95), ((0, 3.6, -.4), .95),
             ((-.42, 2.85, .05), .74), ((.42, 2.85, -.05), .74)]
    leafy(c, lumps, 44, .5, .3, .92, 7)
    q = Part("Apples", (0, 2.1, 0), sharp=60)
    rng = random.Random(12)
    placed = []
    for i, (ct, r) in enumerate(lumps):
        for j in range(26):
            y = 1 - 2 * (j + .5) / 26
            a = j * 2.39996 + i
            s = math.sqrt(1 - y * y)
            at = Vector(ct) + Vector((math.sin(a) * s * r, y * r * .92, math.cos(a) * s * r)) * 1.07
            if y > .8 or any(k != i and (at - Vector(d)).length < e * 1.02 for k, (d, e) in enumerate(lumps)) or any((at - b).length < .62 for b in placed):
                continue
            placed.append(at)
            apple(q, at, .135 * rng.uniform(.92, 1.1), "red_d" if len(placed) % 4 == 0 else "red", (rng.uniform(-14, 14), rng.uniform(0, 360), rng.uniform(-14, 14)), lod=1)
    print("aj_tree apples", len(placed))
    return [t, c, q]


@model("aj_popcorn")
def _():
    """Pinkie's box of popcorn, .34 high, red and white."""
    p = Part("Box", sharp=40)
    n = 16
    for i in range(n):
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
        k = "red" if i % 2 else "white"
        v = [(math.sin(a) * r, y, math.cos(a) * r) for (r, y) in ((.09, 0), (.13, .22)) for a in (a0, a1)]
        p.add(v, [[0, 1, 3, 2]], k)
    rng = random.Random(2)
    p.disc("cream", .12, .03, (0, .18, 0), seg=14)
    for i in range(18):
        a, r = i * 2.4, .11 * math.sqrt((i + .5) / 18)
        p.puffs(("cream", "white", "sun_l")[i % 3], [((math.sin(a) * r, .23 + .05 * (1 - r / .11) + rng.uniform(0, .02), math.cos(a) * r), .034)], 7, 5)
    return [p]
