"""The beach's models (docs/AREA_BEACH.md). Run by build_game_props.py, in its namespace.
Ribs are this place's shape: a wreck's, a whale's, an umbrella's. Local +z is out to sea."""

BTUN = [(0, 0), (0, 5), (1.2, 9), (5, 12.2), (8, 14), (11, 15.8), (14.8, 19), (16, 23), (16, 28)]
BSTONE = ["stone", "stone_l", "stone", "lime", "stone_d"]


def _bline():
    P = [Vector((x, 0, z)) for x, z in BTUN]
    out = []
    for i in range(len(P) - 1):
        p0, p1, p2, p3 = P[max(0, i - 1)], P[i], P[i + 1], P[min(len(P) - 1, i + 2)]
        for s in range(5):
            t = s / 5
            out.append(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                              + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    out.append(P[-1])
    fr = []
    for i, p in enumerate(out):
        d = (out[min(i + 1, len(out) - 1)] - out[max(i - 1, 0)]).normalized()
        fr.append((p, d, Vector((d.z, 0, -d.x))))
    return fr


@model("bch_tunnel")
def _():
    """The river's way under the hill: a round stone culvert, 28 long in an S, 5 wide, 3.9 high over
    its bed. In: the stones you see. Out: the earth over it. Floor: the bed, a hoof's ledge each side."""
    fr = _bline()
    rng = random.Random(5)
    shell, out, floor = Part("In", sharp=30), Part("Out", sharp=40), Part("Floor", sharp=60)
    N = 11
    # Courses of stone: each block stands a little in or out of its neighbor.
    for i in range(len(fr) - 1):
        (p, d, s), (q, e, r) = fr[i], fr[i + 1]
        for k in range(N - 1):
            a0, a1 = math.pi * k / (N - 1), math.pi * (k + 1) / (N - 1)
            push = rng.uniform(-.05, .07)

            def on(c, t, a, R, H):
                return c + t * (math.cos(a) * (R + push)) + Vector((0, math.sin(a) * (H + push) - .3, 0))
            g = .012
            V = [on(p, s, a0 + g, 2.6, 4.2), on(q, r, a0 + g, 2.6, 4.2), on(q, r, a1 - g, 2.6, 4.2), on(p, s, a1 - g, 2.6, 4.2)]
            B = [on(p, s, a0, 2.85, 4.45), on(q, r, a0, 2.85, 4.45), on(q, r, a1, 2.85, 4.45), on(p, s, a1, 2.85, 4.45)]
            key = "stone_dd" if k in (0, N - 2) else BSTONE[rng.randrange(5)]
            if rng.random() < .16 and k in (1, N - 3):
                key = "pine"
            shell.add(V + B, [[0, 1, 2, 3], [0, 4, 5, 1], [2, 6, 7, 3], [1, 5, 6, 2], [0, 3, 7, 4]], [key, "stone_dd", "stone_dd", "stone_dd", "stone_dd"])
    vo, fo, ko = [], [], []
    for i, (p, d, s) in enumerate(fr):
        for k in range(N):
            a = math.pi * k / (N - 1)
            q = 1.0 + 0.08 * math.sin(k * 1.7 + i * 0.6)
            vo.append(p + s * (math.cos(a) * 4.4 * q) + Vector((0, math.sin(a) * 5.4 * q - .8, 0)))
    for i in range(len(fr) - 1):
        for k in range(N - 1):
            a, b, c, e = i * N + k, i * N + k + 1, (i + 1) * N + k + 1, (i + 1) * N + k
            fo.append([a, b, c, e])
            ko.append("leaf" if 1 < k < N - 3 else "leaf_d")
    out.add(vo, fo, ko)
    fl, ff, fk = [], [], []
    U = (-2.75, -2.1, -1.75, -.6, .6, 1.75, 2.1, 2.75)
    for i, (p, d, s) in enumerate(fr):
        for u in U:
            y = .62 if abs(u) > 1.9 else .02 + .04 * math.sin(i * 1.3 + u * 2)
            fl.append(p + s * u + Vector((0, y, 0)))
    n = len(U)
    for i in range(len(fr) - 1):
        for k in range(n - 1):
            a = i * n + k
            ff.append([a, a + 1, a + n + 1, a + n])
            fk.append("stone" if k in (0, n - 2) else ("stone_dd" if k in (1, n - 3) else "sand_d"))
    floor.add(fl, ff, fk)
    return [shell, out, floor]


def _voussoirs(p, R, y0, z, d, n=15, w=.75, a0=0.0, a1=math.pi, keys=None, seed=1):
    rng = random.Random(seed)
    for k in range(n):
        a = a0 + (a1 - a0) * (k + .5) / n
        c = Vector((math.cos(a) * (R + w / 2), y0 + math.sin(a) * (R + w / 2) * 1.12, z))
        big = 1.35 if k == n // 2 else 1.0
        p.box((keys or BSTONE)[rng.randrange(len(keys or BSTONE))], (w * big * rng.uniform(.94, 1.06), (a1 - a0) * (R + w / 2) / n * 1.02, d * (1.12 if big > 1 else 1) * rng.uniform(.95, 1.08)),
              c, (0, 0, math.degrees(a) + rng.uniform(-1.6, 1.6)), .07)


@model("bch_arch")
def _():
    """The old toll arch over the river's end: the hole faces -z at the origin (the river's bed), 5
    wide and 4 high. Two round towers with cone caps, a crooked walk over it. Its left tower (+x) holds the box."""
    p = Part("Arch", sharp=36)
    rng = random.Random(4)
    _voussoirs(p, 2.55, .45, -.5, 1.5, 15, .8, seed=3)
    for s in (-1, 1):
        # The legs under the arch.
        for k in range(3):
            p.box(BSTONE[(k + (s > 0)) % 5], (.95, .62, 1.5 + .1 * (k % 2)), (s * 2.98, -.62 + k * .55, -.5), (0, rng.uniform(-3, 3), 0), .07)
        # Round towers, in courses.
        x = s * 4.65
        y, r = -1.3, 1.45
        while y < (6.4 if s > 0 else 5.5):
            hh = rng.uniform(.52, .68)
            m = 9
            off = rng.uniform(0, 1)
            for i in range(m):
                a = math.tau * (i + off) / m
                q = r + rng.uniform(-.05, .05)
                p.box(BSTONE[rng.randrange(5)], (math.tau * r / m * .97, hh * .97, .55), (x + math.sin(a) * (q - .2), y + hh / 2, -.2 + math.cos(a) * (q - .2)),
                      (0, math.degrees(a), 0), .07)
            y += hh
            r *= .992
        p.lathe("stone_dd", [(0, -1.3), (r - .3, -1.3), (r - .3, y)], 12, (x, 0, -.2))
        # Its cap: faded coral slates, a little askew.
        top = y
        p.disc("stone_l", r + .22, .26, (x, top - .04, -.2), (0, 0, s * 1.2), 16, .06)
        for j in range(4):
            r0 = (r + .42) * (1 - j * .235)
            r1 = (r + .42) * (1 - (j + 1) * .235) * .98 + .05
            p.lathe("carrot_d" if j % 2 else "crust_d", [(r0, .0), (r0 + .03, .06), (r1, .72), (0, .74)], 13, (x + s * .02 * j, top + .2 + j * .62, -.2), (0, j * 14, s * -2 * j))
        p.ball("gold", .17, (x + s * .1, top + 2.85, -.2), seg=10, rings=6)
        # Reeds and moss at the foot.
        p.puffs("leaf_d", [((x - s * .5, .75, -1.5), (.55, .22, .35)), ((x + s * 1.0, .9, -1.1), (.5, .25, .4))], 9, 6)
    # Stone between the arch and the towers.
    for row in range(9):
        y = .75 + row * .46
        for k in range(8):
            x = -3.4 + (k + .5) * .85 + (.2 if row % 2 else -.2)
            if (x / 3.2) ** 2 + ((y - .45) / 3.55) ** 2 > 1.0:
                p.box(BSTONE[(row * 3 + k) % 5], (.84, .45, .9), (x, y, -.2 + .05 * ((row + k) % 2)), bevel=.05)
    # The walk over it, with a low wall that has lost a tooth or two.
    p.box("stone_d", (7.4, .5, 1.6), (0, 4.62, -.45), (0, 0, .8), .08)
    for i in range(9):
        if i in (3, 7):
            continue
        p.box(BSTONE[i % 5], (.58, .62 + .06 * (i % 3), .5), (-3.1 + i * .77, 5.1, -.98), (0, rng.uniform(-6, 6), rng.uniform(-4, 4)), .07)
    p.puffs("leaf_d", [((-1.9, 4.75, -1.25), (.8, .28, .3)), ((1.0, 4.85, -1.3), (.6, .22, .25))], 9, 6)
    for k in range(7):
        x = -2.4 + k * .16 + rng.uniform(-.05, .05)
        p.tube("leaf" if k % 2 else "leaf_d", [(x, 4.6, -1.36), (x + .06, 4.2, -1.44), (x - .02, 3.6 - .25 * (k % 3), -1.42)], (.05, .015), 5, 2)
    # On the keystone, worn nearly flat: a shell.
    _shell(p, "sand", "crust_l", (0, 3.86, -1.4), .33)
    # Wings of wall that run into the banks and get lower.
    for s in (-1, 1):
        for i in range(5):
            h = 3.1 - i * .52
            p.box(BSTONE[(i + 2) % 5], (1.15, h, .9), (s * (6.45 + i * 1.02), h / 2 - 1.0, -.1 + .12 * (i % 2)), (0, rng.uniform(-5, 5), rng.uniform(-2, 2)), .1)
    return [p]


def _shell(p, a, b, at, r, rot=(0, 0, 0)):
    M = xf(at, rot)
    n = 7
    for k in range(n):
        t = math.radians(-62 + 124 * k / (n - 1))
        d = Vector((math.sin(t), math.cos(t), 0))
        p.add(*_cone(M @ Vector((0, -r * .55, 0)), M @ (d * r * (1.05 - .1 * abs(k - 3) / 3) + Vector((0, -r * .3, .0))), r * .05, r * .26, 7), a if k % 2 == 0 else b)
    p.ball(b, (r * .3, r * .16, r * .16), M @ Vector((0, -r * .62, 0)), seg=8, rings=5)


def _cone(a, b, r0, r1, seg):
    a, b = Vector(a), Vector(b)
    F = aim(a, b)
    L = (b - a).length
    v = []
    for y, r in ((0, r0), (L * .55, r0 + (r1 - r0) * .7), (L * .92, r1), (L * 1.03, r1 * .5)):
        for i in range(seg):
            t = math.tau * i / seg
            v.append(F @ Vector((math.cos(t) * r, y, math.sin(t) * r)))
    f = []
    for j in range(3):
        for i in range(seg):
            n = (i + 1) % seg
            f.append([j * seg + i, (j + 1) * seg + i, (j + 1) * seg + n, j * seg + n])
    f.append([3 * seg + i for i in range(seg)][::-1])
    return v, f


@model("bch_sluice")
def _():
    """The board in the arch, 5.1 wide: it slides up into the stone when it is paid. Its foot is y 0."""
    p = Part("Sluice", sharp=40)
    for k in range(7):
        x = -2.16 + k * .72
        top = 3.1 + 1.0 * math.cos(x / 2.6 * 1.45)
        p.box(["wood_d", "wood", "wood_dd", "wood", "wood_d", "wood", "wood_d"][k], (.68, top, .16), (x, top / 2, 0), (0, 0, .5 * math.sin(k * 3)), .04)
    for y in (.75, 2.35):
        p.box("wood_dd", (4.9, .3, .14), (0, y, -.13), bevel=.04)
        for k in range(7):
            p.ball("iron", .055, (-2.16 + k * .72, y, -.21), seg=7, rings=4)
    # A round picture on it: one gold bit.
    p.disc("gold_d", .62, .07, (0, 1.6, -.2), (-90, 0, 0), 22, .02)
    p.disc("gold", .53, .07, (0, 1.6, -.24), (-90, 0, 0), 22, .02)
    _shell(p, "gold_l", "gold_l", (0, 1.62, -.31), .3)
    return [p]


@model("bch_box")
def _():
    """The toll box: a stone post with a fat brass-bound box on it, a slot in the top. 1.5 high, front -z."""
    p = Part("Box", sharp=38)
    p.box("stone_d", (.8, .3, .8), (0, .1, 0), (0, 6, 0), .06)
    p.box("stone", (.52, .75, .52), (0, .55, 0), (0, -3, 0), .06)
    p.box("wood_d", (.72, .5, .6), (0, 1.12, 0), bevel=.05)
    p.box("wood", (.8, .13, .68), (0, 1.41, 0), bevel=.05)
    for x in (-.3, .3):
        p.box("gold_d", (.09, .66, .7), (x, 1.14, 0), bevel=.02)
    p.box("black", (.3, .02, .07), (0, 1.48, 0), bevel=0)
    p.disc("gold", .15, .05, (0, 1.12, -.3), (-90, 0, 0), 16, .015)
    p.box("gold_l", (.03, .16, .02), (0, 1.12, -.36), bevel=.005)
    return [p]


def _umb(p, R, keys, y, ribs=8, drop=.55, thick=.05):
    n = ribs
    v, f, k = [(0, y, 0)], [], []
    rows = 4
    for j in range(1, rows + 1):
        t = j / rows
        for i in range(n * 2):
            a = math.tau * i / (n * 2)
            r = R * math.sin(t * 1.25) / math.sin(1.25) * (1.0 if i % 2 == 0 else .985 - .06 * t)
            v.append((math.sin(a) * r, y - drop * R * .62 * (1 - math.cos(t * 1.25)) / (1 - math.cos(1.25)) + (.0 if i % 2 == 0 else .05 * t), math.cos(a) * r))
    m = n * 2
    for i in range(m):
        q = (i + 1) % m
        key = keys[(i // 2) % len(keys)]
        f.append([0, 1 + i, 1 + q])
        k.append(key)
        for j in range(rows - 1):
            a, b = 1 + j * m, 1 + (j + 1) * m
            f.append([a + i, b + i, b + q, a + q])
            k.append(key)
    base = len(v)
    v2 = [(x, yy - thick, z) for x, yy, z in v]
    f2 = [[base + c for c in g][::-1] for g in f]
    p.add(v + v2, f + f2, k + ["cream"] * len(f2))
    for i in range(n):
        a = math.tau * i / n
        P = []
        for j in range(rows + 1):
            t = j / rows
            r = R * math.sin(t * 1.25) / math.sin(1.25)
            P.append((math.sin(a) * r, y - thick - .02 - drop * R * .62 * (1 - math.cos(t * 1.25)) / (1 - math.cos(1.25)), math.cos(a) * r))
        p.tube("wood_l", P, .025, 5, 1)
    # Its skirt.
    for i in range(m):
        a0, a1 = math.tau * i / m, math.tau * (i + 1) / m
        yy = y - drop * R * .62
        q0, q1 = v[1 + (rows - 1) * m + i], v[1 + (rows - 1) * m + (i + 1) % m]
        c = ((q0[0] + q1[0]) / 2 * 1.01, (q0[1] + q1[1]) / 2 - .24, (q0[2] + q1[2]) / 2 * 1.01)
        key = keys[(i // 2) % len(keys)]
        p.add([q0, q1, c, tuple(x * .985 for x in q0), tuple(x * .985 for x in q1), (c[0] * .985, c[1], c[2] * .985)], [[0, 2, 1], [3, 4, 5], [0, 3, 5, 2], [1, 2, 5, 4]], key)
    p.ball("gold", .09, (0, y + .06, 0), seg=9, rings=6)


@model("bch_umbrella")
def _():
    """A great striped beach umbrella, 3 high and 3.6 over: stands on every place the sea does not reach."""
    p = Part("Umbrella", sharp=40)
    p.tube("wood_l", [(0, -.6, 0), (0, 1.4, 0), (0, 3.0, 0)], .07, 8, 1)
    _umb(p, 1.85, ["tint", "white"], 3.05)
    return [p]


@model("bch_brolly_ribs")
def _():
    """What the sea leaves of one: a bent pole, eight bare ribs, one rag."""
    p = Part("Ribs", sharp=50)
    p.tube("wood_d", [(0, -.5, 0), (.05, .9, .0), (.25, 2.0, .1), (.55, 2.75, .2)], .06, 7, 3)
    for i in range(8):
        a = math.tau * i / 8 + .2
        d = Vector((math.sin(a), 0, math.cos(a)))
        L = 1.7 if i not in (2, 5) else .8
        c = Vector((.55, 2.75, .2))
        p.tube("lime" if i % 2 else "lime_l", [c, c + d * L * .45 + Vector((0, .02, 0)), c + d * L * .85 + Vector((0, -.35, 0)), c + d * L + Vector((0, -.75, 0))], (.035, .02), 6, 3)
    for u in (0, .02):
        rag = [(.55, 2.72 - u, .2), (.55 + .7, 2.6 - u, .2 + .75), (.55 - .1, 2.6 - u, .2 + 1.05), (.5, 1.9 - u, 1.3)]
        p.add(rag, [[0, 1, 2], [1, 3, 2]] if u else [[0, 2, 1], [1, 2, 3]], "red")
    return [p]


def _rib(p, key, s, z, w, h, r, lean=0.0, cut=1.0, curl=.35, base=0.0):
    pts, rad = [], []
    n = 7
    for i in range(n):
        t = i / (n - 1) * cut
        a = t * (math.pi * .5 + curl)
        pts.append((s * (w * math.sin(a) + .0), base + h * (1 - math.cos(a)) / (1 - math.cos(math.pi * .5 + curl)) , z + lean * t))
        rad.append(r * (1 - .55 * t))
    p.tube(key, pts, rad, 7, 2)


@model("bch_wreck")
def _():
    """A ship that had been carrying party things, its bow to +z: keel, ribs, one side planked, a half deck
    at 3.1 you reach by a fallen mast from its stern (-z). 16 long, 7 wide. Sits .5 in the sand."""
    p = Part("Wreck", sharp=38)
    d = Part("Deck", sharp=38)
    m = Part("Mast", sharp=40)
    rng = random.Random(9)
    p.tube("wood_dd", [(0, -.2, -8), (0, -.35, -4), (0, -.35, 3), (0, .3, 7), (0, 2.0, 8.8), (.1, 3.9, 9.4)], [.3, .36, .36, .34, .3, .2], 7, 3)
    for i in range(10):
        z = -7.2 + i * 1.5
        w = 3.5 * math.sin(math.pi * min(1, (i + 1.8) / 8.5)) ** .5 if i < 7 else 3.5 * (1 - (i - 6) * .23)
        for s in (-1, 1):
            cut = 1.0 if s > 0 or i in (3, 4) else (rng.uniform(.5, .82) if i != 6 else .38)
            _rib(p, ["wood_dd", "bark", "wood_d"][i % 3], s, z, w, 4.3 + .3 * math.sin(i), .27, .25, cut)
    # Planks on the one side that kept them (+x), and a few low ones on the other.
    for row in range(8):
        t = (row + .6) / 8.2
        P0 = []
        lo, hi = (0, 9) if row < 6 else (1 + row % 2, 8)
        for i in range(lo, hi + 1):
            z = -7.2 + i * 1.5
            w = 3.5 * math.sin(math.pi * min(1, (i + 1.8) / 8.5)) ** .5 if i < 7 else 3.5 * (1 - (i - 6) * .23)
            a = t * (math.pi * .5 + .35)
            P0.append(Vector((w * math.sin(a) + .22, (4.3 + .3 * math.sin(i)) * (1 - math.cos(a)) / (1 - math.cos(math.pi * .5 + .35)), z + .25 * t)))
        for k in range(len(P0) - 1):
            if (row, k) in ((3, 4), (4, 4), (6, 2), (2, 7)):
                continue
            p.beam(["wood", "wood_d", "wood", "bark"][(row + k) % 4], P0[k] - (P0[k + 1] - P0[k]) * .03, P0[k + 1], .6, .12, .03)
    for k in range(4):
        p.beam("wood_d", (-1.9, .45, -5.4 + k * 2.1), (-1.9 - .1, .5, -3.6 + k * 2.1), .5, .12, .03)
    # The half deck: over the bow half.
    for k in range(9):
        z = -.6 + k * .72
        w = 3.1 if k < 5 else 3.1 - (k - 4) * .38
        d.box(["wood", "wood_l", "wood_d", "wood"][k % 4], (w * 2, .16, .68), (0, 3.1 + .02 * (k % 2), z), (0, rng.uniform(-1.2, 1.2), 0), .035)
    for x in (-2.1, 2.1):
        d.beam("wood_dd", (x, 2.92, -.9), (x * .7, 2.92, 5.6), .24, .24)
        d.beam("wood_dd", (x, -.4, -.5), (x, 2.95, -.5), .3, .3)
    # The mast has come down over the stern: the way up.
    m.tube("wood_l", [(-.6, .05, -11.6), (-.35, 1.6, -5.8), (0, 3.25, .4)], [.44, .42, .38], 9, 2)
    for k in range(8):
        t = (k + .6) / 8.4
        y = .1 + 3.2 * t
        m.box("wood_d", (.95, .1, .24), (-.6 + .6 * t, y + .4, -11.6 + 12 * t), (-15, 0, 0), .03)
    # A string of bunting still on it.
    P = [Vector((3.2, 4.4, -5)), Vector((2.0, 3.8, -1.5)), Vector((.6, 4.1, 2.0)), Vector((.1, 4.4, 8.6))]
    p.tube("cream", P, .025, 5, 4)
    for k in range(9):
        t = (k + .5) / 9 * 3
        i = int(t)
        q = P[i].lerp(P[i + 1], t - i) + Vector((0, -.12 - .1 * math.sin(math.pi * (t - i)), 0))
        p.plate(["red", "gold", "sky", "pink"][k % 4], [(-.17, 0), (.17, 0), (0, -.4)], .03, q, (0, 80, 0), .005)
    # Her figurehead: a smiling sun.
    _sunface(p, (.1, 4.15, 9.7), .75, (0, 0, 0))
    return [p, d, m]


def _sunface(p, at, r, rot, ray=11):
    M = xf(at, rot)
    for k in range(ray):
        a = 360 * k / ray
        p.plate("sun_d" if k % 2 else "sun", [(-.24 * r, r * .9), (.24 * r, r * .9), (0, r * 1.45)], .1 * r, M=M @ xf((0, 0, -.02 * r), (0, 0, a)), bevel=.02 * r)
    p.disc("sun", r, .2 * r, bevel=.05 * r, seg=22, M=M @ xf((0, 0, -.05 * r), (90, 0, 0)))
    for s in (-1, 1):
        p.tube("black", [M @ Vector((s * .33 * r - .13 * r, .16 * r, .17 * r)), M @ Vector((s * .33 * r, .3 * r, .17 * r)), M @ Vector((s * .33 * r + .13 * r, .16 * r, .17 * r))], .035 * r, 5, 3)
        p.disc("pink", .13 * r, .03 * r, seg=12, bevel=.01 * r, M=M @ xf((s * .55 * r, -.08 * r, .15 * r), (90, 0, 0)))
    p.tube("black", [M @ Vector((-.36 * r, -.14 * r, .17 * r)), M @ Vector((0, -.42 * r, .17 * r)), M @ Vector((.36 * r, -.14 * r, .17 * r))], .04 * r, 5, 4)


@model("bch_whale")
def _():
    """What lies under the deep water: a whale's ribs, 24 long, tall enough to run through. Head to +z."""
    p = Part("Bones", sharp=44)
    for i in range(9):
        z = -9 + i * 2.1
        k = math.sin(math.pi * (i + 1.4) / 11.2)
        for s in (-1, 1):
            if (i, s) in ((2, -1), (6, 1)):
                continue
            cut = .62 if (i, s) == (4, -1) else 1.0
            _rib(p, "lime_l" if i % 2 else "slab", s, z, 3.6 * k + .5, 6.4 * k + .6, .34, .7, cut, .75, -.4)
    for i in range(13):
        p.ball("lime_l", (.42, .36, .55), (.15 * math.sin(i * .6), 6.15 * math.sin(math.pi * (i * .75 + 1.4) / 11.2) + .45, -10 + i * 1.6), seg=9, rings=6)
    p.rock("slab", (4.2, 3.0, 5.4), (0, .9, 13.4), (6, 0, 0), 5, 18, "slab_l")
    for s in (-1, 1):
        p.ball("stone_d", (.45, .5, .6), (s * 1.75, 1.15, 12.4), seg=10, rings=6)
        p.tube("lime_l", [(s * 1.8, .2, 12.0), (s * 2.3, .1, 15.5), (s * .5, .3, 18.4)], (.42, .22), 8, 4)
    return [p]


@model("bch_pipe")
def _():
    """The outlet: a stone face as high as a house with a cheerful sun on it, and the sun's open smile is the
    pipe. Front -z at the origin, 15 wide, 13 high. The hole: 6.4 wide, y 1.1 to 4.7. Parts: Wall, Bars, Throat."""
    w, b, t = Part("Wall", sharp=34), Part("Bars", sharp=40), Part("Throat", sharp=50)
    rng = random.Random(3)
    cy = 6.0
    # Blocks to either side and below, a rounded top.
    for row in range(12):
        y = -1.0 + row * 1.12
        half = 7.6 if y < 6 else math.sqrt(max(0, 7.6 ** 2 - (y - 5.4) ** 2 * 1.02))
        x = -half + (.6 if row % 2 else 0)
        while x < half - .3:
            L = min(rng.uniform(1.6, 2.4), half - x)
            c = x + L / 2
            if not (abs(c) < 3.0 and 1.2 < y + .5 < 4.6):
                w.box(rng.choice(["stone_l", "slab_d", "lime_l", "stone_l", "stone"]), (L * .985, 1.1, 1.6), (c, y + .56, 1.2 + rng.uniform(-.06, .06)), (0, 0, 0), .07)
            x += L
    # Weed up to where the sea stands.
    for k in range(17):
        x = -7.2 + k * .9
        if abs(x) < 3.4:
            continue
        w.tube("leaf_d" if k % 2 else "pine", [(x, 3.6 + .8 * math.sin(k), .3), (x + .1, 2.2, .2), (x - .1, .4, .05)], (.16, .05), 5, 2, .5)
    # The sun, painted right across it, and new as the day it was done.
    M = xf((0, cy, .33))
    R = 4.7
    for k in range(16):
        a = 360 * k / 16
        w.plate("sun_d" if k % 2 else "sun", [(-.66, R * .96), (.66, R * .96), (0, R * 1.27)], .16, M=M @ xf((0, 0, -.02), (0, 0, a)), bevel=.03)
    # Its face is a ring of plates round the mouth.
    n = 40
    ring = [(R * math.cos(math.tau * i / n), R * math.sin(math.tau * i / n)) for i in range(n)]

    def mouth(k):
        # The smile, in the sun's own measure: flat top at y -1.35, a deep round bottom.
        a = math.tau * k / n
        x, y = math.cos(a), math.sin(a)
        return (3.2 * x, -1.35 + (.12 * y if y > 0 else 2.4 * y))
    v = [M @ Vector((x, y, -.14)) for x, y in ring] + [M @ Vector((*mouth(i), -.14)) for i in range(n)] + [M @ Vector((x, y, .3)) for x, y in ring] + [M @ Vector((*mouth(i), 1.4)) for i in range(n)]
    f, ks = [], []
    for i in range(n):
        j = (i + 1) % n
        f += [[i, n + i, n + j, j], [2 * n + i, i, j, 2 * n + j], [n + i, 3 * n + i, 3 * n + j, n + j]]
        ks += ["sun", "sun_d", "red_d"]
    w.add(v, f, ks)
    w.tube("maroon", [M @ Vector((*mouth(i), -.17)) for i in range(n)], .15, 6, 1, close=True)
    for s in (-1, 1):
        w.tube("maroon", [M @ Vector((s * 1.75 - .75, 1.25, -.2)), M @ Vector((s * 1.75 - .4, 1.95, -.24)), M @ Vector((s * 1.75, 2.15, -.24)), M @ Vector((s * 1.75 + .4, 1.95, -.24)), M @ Vector((s * 1.75 + .75, 1.25, -.2))], .16, 7, 3)
        w.disc("pink", .62, .1, seg=18, bevel=.03, M=M @ xf((s * 3.3, -.35, -.12), (-90, 0, 0)))
    # Bars across it, two of them bent aside.
    for k in range(7):
        x = -2.55 + k * .85
        lo = -1.4 - 2.3 * math.sqrt(max(0, 1 - (x / 3.2) ** 2))
        bend = {3: .42, 2: -.38}.get(k, 0)
        b.tube("iron" if k % 2 else "iron_d", [M @ Vector((x, -1.2, .5)), M @ Vector((x + bend, (-1.3 + lo) / 2, .32 - abs(bend)))
                                               , M @ Vector((x, lo - .1, .5))], .11, 7, 4)
    # Back into the dark.
    v, f = [], []
    for j, (z, q) in enumerate(((1.35, 1.0), (5.0, .92), (11.0, .8))):
        for i in range(n):
            x, y = mouth(i)
            v.append(M @ Vector((x * q, (y + 2.6) * q - 2.6, z)))
    for j in range(2):
        for i in range(n):
            e = (i + 1) % n
            f.append([j * n + i, (j + 1) * n + i, (j + 1) * n + e, j * n + e])
    t.add(v, f, ["maroon_d"] * n + ["black"] * n)
    t.add([Vector((c.x * .985, c.y, c.z)) for c in v], [g[::-1] for g in f], ["maroon_d"] * n + ["black"] * n)
    back = [v[2 * n + i] for i in range(n)]
    t.add(back, [list(range(n))], "black")
    t.add([c - Vector((0, 0, .05)) for c in back], [list(range(n))[::-1]], "black")
    return [w, b, t]


@model("bch_buoy")
def _():
    """A bell buoy, 3.4 high, red and white: afloat it nods and rings. Origin at its waterline."""
    a, b = Part("Buoy", sharp=40), Part("Bell", (0, 2.35, 0), 50)
    a.lathe("red", [(0, -.75), (.5, -.7), (1.05, -.25), (1.1, .25), (.7, .42), (0, .44)], 18, keys=["red_d", "red_d", "white", "red", "red"])
    for k in range(4):
        t = math.tau * k / 4 + .4
        a.tube("iron", [(math.sin(t) * .72, .36, math.cos(t) * .72), (math.sin(t) * .5, 1.7, math.cos(t) * .5), (math.sin(t) * .3, 2.75, math.cos(t) * .3)], .055, 6, 2)
    a.ring("iron", .5, .05, (0, 1.6, 0), seg=14, rs=5)
    a.lathe("red", [(.42, 2.7), (.44, 2.78), (.12, 3.05), (0, 3.08)], 12)
    a.ball("lamp", .13, (0, 3.2, 0), seg=10, rings=6)
    b.lathe("gold", [(.3, 1.82), (.26, 1.9), (.2, 2.1), (.14, 2.3), (0, 2.36)], 14)
    b.ball("gold_d", .07, (0, 1.82, 0), seg=8, rings=5)
    return [a, b]


@model("bch_rock_a")
def _():
    """A worn stack 2.4 over and 1.7 high."""
    p = Part("Rock")
    p.rock("slab_d", (2.5, 2.2, 2.1), (0, .5, 0), (0, 20, 0), 3, 15, "slab", bevel=.07)
    p.rock("lime", (1.3, 1.1, 1.2), (1.15, .2, .5), (0, 60, 0), 6, 12, "lime_l", bevel=.07)
    p.puffs("leaf_d", [((-.9, .22, .8), (.5, .16, .3)), ((.4, .12, 1.0), (.4, .12, .25))], 8, 5)
    return [p]


@model("bch_rock_b")
def _():
    """A long low back of rock, 4 by 2, .9 high."""
    p = Part("Rock")
    p.rock("lime", (4.2, 1.7, 2.1), (0, .1, 0), (0, 8, 4), 11, 17, "lime_l", bevel=.06)
    p.rock("slab_d", (1.5, 1.1, 1.3), (-1.8, .15, .7), (0, 40, 0), 5, 12, "slab", bevel=.07)
    return [p]


@model("bch_stack")
def _():
    """A sea stack, 9 high: three great stones on one another, grass for a hat."""
    p = Part("Stack")
    p.rock("slab_d", (5.4, 5.6, 4.8), (0, 1.4, 0), (0, 10, 3), 4, 18, "slab", bevel=.05)
    p.rock("lime", (4.0, 4.0, 3.8), (.35, 4.7, .1), (0, 50, -5), 9, 16, "lime_l", bevel=.05)
    p.rock("slab_d", (3.1, 3.0, 3.0), (.1, 7.3, 0), (0, 90, 4), 14, 15, "slab", bevel=.05)
    p.puffs("leaf_d", [((0, 8.6, 0), (1.5, .5, 1.3)), ((.7, 8.8, .4), (.8, .5, .7))], 11, 7)
    p.puffs("leaf", [((-.3, 8.95, -.1), (.9, .4, .8))], 11, 7)
    return [p]


@model("bch_grass")
def _():
    """A tuft of dune grass, 1.1 high, all blown one way."""
    p = Part("Grass", sharp=60)
    rng = random.Random(2)
    for k in range(13):
        a = 360 * k / 13
        p.leaf(["leaf_l", "straw", "leaf", "cactus"][k % 4], rng.uniform(.75, 1.25), .1, (.12 * math.sin(k), -.03, .12 * math.cos(k * 1.7)), (rng.uniform(8, 34), a, -12), .45, .2, rows=3)
    return [p]


@model("bch_log")
def _():
    """Driftwood: 3 long, silver, two stubs of branch."""
    p = Part("Log")
    p.tube("lime", [(-1.6, .2, .1), (-.6, .28, 0), (.5, .22, -.12), (1.5, .3, .1)], [.2, .27, .24, .12], 8, 3)
    p.tube("lime_l", [(-.5, .4, 0), (-.7, .8, .15), (-.6, 1.15, .3)], [.13, .09, .04], 6, 2)
    p.tube("lime_l", [(.7, .3, 0), (1.0, .55, -.3), (1.1, .7, -.6)], [.11, .07, .03], 6, 2)
    return [p]


@model("bch_shell")
def _():
    """A fan shell, .5 over, lying on the sand."""
    p = Part("Shell", sharp=50)
    _shell(p, "tint", "tint_l", (0, .1, 0), .3, (-68, 0, 0))
    return [p]


@model("bch_conch")
def _():
    p = Part("Conch", sharp=60)
    for k in range(7):
        r = .24 * (1 - k * .13)
        p.ball("cream" if k % 2 else "crust_l", (r, r * .75, r), (0, .2 + .04 * k, -.2 + k * .115), seg=11, rings=7)
    p.ball("pink", (.16, .1, .2), (.13, .2, -.2), seg=9, rings=6)
    return [p]


@model("bch_starfish")
def _():
    p = Part("Star", sharp=60)
    for k in range(5):
        a = math.tau * k / 5
        p.tube("tint", [(0, .06, 0), (math.sin(a) * .16, .07, math.cos(a) * .16), (math.sin(a) * .34, .04, math.cos(a) * .34)], [.11, .09, .035], 7, 2, .6)
        p.ball("tint_l", .022, (math.sin(a) * .15, .125, math.cos(a) * .15), seg=6, rings=4)
    return [p]


@model("bch_hat")
def _():
    """A party hat, .5 high, with Sunny Acres' sun on it."""
    p = Part("Hat", sharp=50)
    p.lathe("tint", [(.21, 0), (.215, .03), (.02, .46), (0, .46)], 16)
    for k in range(3):
        y = .06 + k * .13
        r = .21 * (1 - y / .47)
        p.ring("tint_l", r + .006, .016, (0, y, 0), seg=16, rs=4)
    p.ball("gold", .06, (0, .48, 0), seg=9, rings=6)
    _sunface(p, (0, .15, .16), .085, (-24, 0, 0), 9)
    return [p]


@model("bch_case")
def _():
    """A filly's suitcase, .62 wide: rounded, buckled, a sun sticker. Origin at its foot, front +z."""
    p = Part("Case", sharp=40)
    p.box("tint", (.62, .42, .24), (0, .23, 0), bevel=.06, seg=2)
    p.box("tint_l", (.635, .05, .25), (0, .31, 0), bevel=.02)
    for x in (-.19, .19):
        p.box("wood_d", (.05, .44, .26), (x, .23, 0), bevel=.015)
        p.box("gold", (.07, .06, .03), (x, .31, .135), bevel=.01)
    p.tube("wood_d", [(-.1, .43, 0), (-.08, .52, 0), (.08, .52, 0), (.1, .43, 0)], .02, 6, 3)
    _sunface(p, (0, .18, .125), .075, (0, 0, -8), 9)
    return [p]


@model("bch_crab")
def _():
    """A crab, .8 across, eyes on stalks, front +z. Parts: Body, ClawL, ClawR, LegsL, LegsR."""
    b = Part("Body", sharp=50)
    b.ball("orange", (.33, .17, .25), (0, .24, 0), seg=14, rings=8)
    b.ball("cream", (.27, .09, .2), (0, .17, .03), seg=12, rings=6)
    for s in (-1, 1):
        b.tube("orange_d", [(s * .1, .34, .16), (s * .12, .5, .2)], .03, 6, 1)
        b.ball("white", .075, (s * .12, .54, .2), seg=10, rings=7)
        b.ball("black", .038, (s * .125, .55, .26), seg=8, rings=5)
        b.ball("orange_d", (.05, .02, .04), (s * .17, .385, -.03), seg=7, rings=4)
    b.tube("black", [(-.07, .23, .245), (0, .205, .255), (.07, .23, .245)], .012, 5, 2)
    out = [b]
    for s, nm in ((-1, "ClawR"), (1, "ClawL")):
        c = Part(nm, (s * .27, .25, .14), 50)
        c.tube("orange_d", [(s * .27, .25, .14), (s * .44, .27, .24), (s * .46, .33, .34)], .045, 6, 2)
        c.ball("orange", (.11, .1, .15), (s * .45, .38, .4), seg=10, rings=7)
        c.tube("orange", [(s * .48, .42, .48), (s * .52, .47, .58), (s * .43, .5, .66)], [.06, .05, .015], 6, 2)
        c.tube("orange", [(s * .4, .36, .5), (s * .36, .38, .58), (s * .4, .42, .65)], [.045, .035, .012], 6, 2)
        out.append(c)
    for s, nm in ((-1, "LegsR"), (1, "LegsL")):
        g = Part(nm, (s * .24, .2, 0), 50)
        for k in range(3):
            z = .06 - k * .13
            g.tube("orange_d", [(s * .26, .2, z), (s * .44, .3, z * 1.5), (s * .56, .02, z * 1.9)], [.035, .032, .014], 5, 2)
        out.append(g)
    return out


@model("bch_gull")
def _():
    """A gull, .7 long, front +z. Parts: Body, WingL, WingR (spread flat; the game folds and beats them)."""
    b = Part("Body", sharp=55)
    b.ball("white", (.13, .14, .27), (0, .28, 0), (-8, 0, 0), 12, 8)
    b.ball("white", .105, (0, .43, .2), seg=12, rings=8)
    b.tube("gold", [(0, .42, .28), (0, .415, .38), (0, .385, .42)], [.035, .03, .01], 6, 2)
    b.ball("red", .018, (0, .392, .38), seg=6, rings=4)
    b.tube("white", [(0, .27, -.2), (0, .29, -.36)], [.1, .04], 7, 1, .4)
    b.box("black_l", (.11, .02, .06), (0, .295, -.38), bevel=.005)
    for s in (-1, 1):
        b.ball("black", .02, (s * .075, .455, .265), seg=7, rings=5)
        b.tube("carrot", [(s * .05, .17, 0), (s * .055, .03, .01)], .014, 5, 1)
        b.box("carrot", (.075, .015, .1), (s * .055, .012, .035), bevel=.004)
    out = [b]
    for s, nm in ((-1, "WingR"), (1, "WingL")):
        w = Part(nm, (s * .1, .34, .04), 60)
        pts = [(s * .1, .15), (s * .34, .2), (s * .62, .08), (s * .84, -.12), (s * .6, -.1), (s * .34, -.12), (s * .1, -.13)]
        n = len(pts)
        v = [(x, .355, z) for x, z in pts] + [(x, .325, z) for x, z in pts]
        up = list(range(n)) if s < 0 else list(range(n))[::-1]
        f = [up, [n + i for i in up][::-1]] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] if s > 0 else [i, n + i, n + (i + 1) % n, (i + 1) % n] for i in range(n)]
        w.add(v, f, ["stone_l"] + ["white"] * (n + 1))
        tip = [(s * .62, .09), (s * .85, -.125), (s * .63, -.09)]
        v = [(x, .36, z) for x, z in tip] + [(x, .32, z) for x, z in tip]
        up = [0, 1, 2] if s < 0 else [2, 1, 0]
        w.add(v, [up, [3 + i for i in up][::-1], [0, 1, 4, 3], [1, 2, 5, 4], [2, 0, 3, 5]], "black_l")
        out.append(w)
    return out


@model("bch_camp")
def _():
    """Where she lives: half a rowboat on its side for a wall, two umbrellas for a roof, a blanket, a pot,
    a lantern, a jar of pencils that are sticks. 5 wide, open toward +z."""
    p = Part("Camp", sharp=40)
    # The boat.
    for row in range(6):
        t = row / 5
        P = []
        for i in range(8):
            u = i / 7 * 2 - 1
            k = math.sqrt(max(0.02, 1 - (u * .96) ** 2))
            P.append((u * 2.7, .12 + t * 1.75 * k ** .4 + .1 * u * u, -1.1 - .75 * k * math.sin(t * 1.9)))
        p.tube(["sky", "sky", "white", "sky", "blue", "wood_d"][row], P, .2 if row < 5 else .13, 6, 2, .8)
    for i in range(1, 7):
        u = i / 7 * 2 - 1
        k = math.sqrt(1 - (u * .96) ** 2)
        p.tube("wood_d", [(u * 2.65, .05, -.95), (u * 2.65, .9 * k ** .4, -.9 - .62 * k), (u * 2.65, 1.8 * k ** .4 + .1, -1.0 - .62 * k)], .06, 6, 3)
    for x, y, r, tilt, keys in ((-1.25, 2.55, 1.6, 8, ["carrot", "cream"]), (1.35, 2.35, 1.5, -9, ["red", "sun_l"])):
        q = Part("tmp")
        q.tube("wood_l", [(0, -.4, 0), (0, y, 0)], .055, 7, 1)
        _umb(q, r, keys, y)
        M = xf((x, 0, -.3), (4, 20, tilt))
        base = len(p.v)
        p.v += [M @ c for c in q.v]
        for f, mi in zip(q.f, q.m):
            p.f.append([base + c for c in f])
            p.m.append(p._mi(q.mats[mi]))
    # Blanket, folded over at one corner; a pillow.
    p.box("grape_l", (2.0, .07, 1.3), (-.5, .05, .05), (0, 6, 0), .03)
    for k in range(3):
        p.box("sun", (.16, .075, 1.3), (-1.1 + k * .62, .055, .05 - .06 * k), (0, 6, 0), .02)
    p.ball("cream", (.42, .17, .28), (-1.2, .2, -.25), (0, 12, 0), 10, 6)
    # A driftwood fire with a pot over it: nothing burning.
    for k in range(7):
        a = math.tau * k / 7
        p.rock("lime", (.28, .22, .24), (1.75 + .42 * math.sin(a), .07, .75 + .42 * math.cos(a)), (0, k * 40, 0), k + 1, 10)
    p.lathe("iron_d", [(0, .16), (.2, .18), (.26, .32), (.22, .46), (.25, .5), (.2, .5), (.18, .3), (0, .24)], 12, (1.75, .02, .75))
    # A bucket of sticks to write with.
    p.staves(["wood_l", "wood"], [(.17, 0), (.22, .38), (.19, .38), (.16, .05)], 10, .012, .08, (.75, .02, .55))
    for k in range(5):
        p.tube("lime_l" if k % 2 else "bark", [(.75 + .05 * k - .1, .1, .5 + .03 * k), (.72 + .13 * k - .2, .75 + .05 * (k % 3), .5 + .06 * k)], (.022, .012), 5, 1)
    return [p]


@model("bch_castle")
def _():
    """A sand castle, 1.3 high, with a shell door and a paper flag."""
    p = Part("Castle", sharp=36)
    p.lathe("sand_d", [(1.15, -.05), (1.0, .12), (.85, .16), (0, .16)], 18)
    p.box("sand", (.95, .55, .95), (0, .4, 0), (0, 10, 0), .06, .92)
    for sx, sz, h in ((-1, -1, .75), (1, -1, .9), (1, 1, .7), (-1, 1, .82)):
        x, z = sx * .52, sz * .52
        p.lathe("sand", [(.25, .1), (.2, h), (.25, h + .05), (.24, h + .13), (0, h + .13)], 12, (x, 0, z))
        for k in range(5):
            a = math.tau * k / 5
            p.box("sand", (.09, .1, .09), (x + .19 * math.sin(a), h + .16, z + .19 * math.cos(a)), (0, math.degrees(a), 0), .015)
    p.lathe("sand", [(.24, .6), (.2, 1.05), (.25, 1.1), (0, 1.35)], 12)
    p.tube("wood_l", [(0, 1.3, 0), (0, 1.75, 0)], .015, 5, 1)
    p.plate("red", [(0, 0), (.3, -.1), (0, -.2)], .015, (0, 1.74, 0), bevel=0)
    _shell(p, "pink_l", "white", (0, .3, .52), .17)
    return [p]


@model("bch_bank")
def _():
    """A length of patted sand, 2.6 long and .75 high, hoofprints on its top, two shells."""
    p = Part("Bank", sharp=50)
    v, f = [], []
    rng = random.Random(6)
    n, m = 13, 7
    for i in range(n):
        u = i / (n - 1) * 2 - 1
        k = (1 - abs(u) ** 5) * (1 + .07 * math.sin(i * 2.2))
        for j in range(m):
            a = math.pi * j / (m - 1)
            v.append((u * 1.45, math.sin(a) ** .8 * .78 * k - .06, -math.cos(a) * .72 * (.6 + .4 * k)))
    for i in range(n - 1):
        for j in range(m - 1):
            a = i * m + j
            f.append([a, a + 1, a + m + 1, a + m])
    p.add(v, f, "sand")
    for k in range(4):
        p.ball("sand_d", (.12, .035, .1), (-.95 + k * .62, .74, .06 * (-1) ** k), seg=9, rings=4)
    _shell(p, "white", "cream", (.5, .38, -.6), .13, (-30, 180, 0))
    return [p]


@model("bch_frond")
def _():
    """A heap of sea wrack, 1.2 over."""
    p = Part("Wrack", sharp=60)
    rng = random.Random(8)
    for k in range(9):
        a = math.tau * k / 9
        r = rng.uniform(.4, .7)
        p.tube(["pine", "leaf_d", "crust_d"][k % 3], [(0, .1, 0), (math.sin(a) * r * .5, .16, math.cos(a) * r * .5), (math.sin(a + .5) * r, .04, math.cos(a + .5) * r)], [.09, .1, .03], 5, 3, .35)
    p.puffs("crust_d", [((.1, .12, .2), .07), ((-.2, .13, .05), .06), ((.25, .1, -.15), .06)], 7, 5)
    return [p]


@model("bch_moon_tag")
def _():
    """One of Sunny Acres' cards, the sun side out. Somepony has scratched a crescent moon into it. Middle the origin, face +z."""
    p = Part("Card", sharp=50)
    card = [(-.17, -.2), (-.13, -.235), (.13, -.235), (.17, -.2), (.17, .13), (.09, .235), (-.09, .235), (-.17, .13)]
    p.plate("lime", card, .034, bevel=.01)
    p.plate("paper_d", [(x * .86, y * .88) for x, y in card], .04, bevel=.006)
    out = [(.1 * math.cos(math.radians(a)), .1 * math.sin(math.radians(a)) - .04) for a in range(50, 311, 20)]
    inn = [(.045 + .075 * math.cos(math.radians(a)), .075 * math.sin(math.radians(a)) - .04) for a in range(300, 59, -20)]
    for z, turn in ((.024, 0), (-.024, 180)):
        p.plate("violet_d", out + inn, .02, (0, 0, z), (0, turn, 0), bevel=.0)
    p.ring("gold_d", .032, .011, (0, .165, .024), (90, 0, 0), 12, 5)
    # ITS CORD IS WHOLE (docs/AREA_DEPTH.md 2): long, both gold ends still on it, and a crimp in each side where a knot
    # was, hanging down each side of it. Everypony else's is cut (bch_tag).
    for s, pts in ((-1, [(0, .165), (-.05, .26), (-.13, .325), (-.215, .29), (-.215, .22), (-.265, .17), (-.225, .10), (-.25, -.01), (-.225, -.13)]),
                   (1, [(0, .165), (.06, .27), (.14, .315), (.22, .27), (.21, .21), (.26, .16), (.225, .09), (.24, .02), (.225, -.05)])):
        q = [(x, y, .03) for x, y in pts]
        p.tube("red", q, .0135, 6, 3)
        (x0, y0, z0), (x1, y1, z1) = q[-2], q[-1]
        n = math.hypot(x1 - x0, y1 - y0)
        u, v = (x1 - x0) / n, (y1 - y0) / n
        p.tube("gold", [(x1 - u * .01, y1 - v * .01, z1), (x1 + u * .07, y1 + v * .07, z1)], .02, 8, 1)
    return [p]


@model("bch_board")
def _():
    """A bit of plank to float on, 2.2 by 1.5, a barrel under it. Its top is y .34; its waterline y 0."""
    p = Part("Raft", sharp=38)
    for k in range(3):
        p.box(["wood", "wood_l", "wood_d"][k], (.7, .14, 1.5 - .1 * (k % 2)), (-.72 + k * .72, .27, .04 * k), (0, 2 - 2 * k, 0), .04)
    p.beam("wood_dd", (-1.05, .17, -.45), (1.05, .17, -.45), .14)
    p.beam("wood_dd", (-1.05, .17, .45), (1.05, .17, .45), .14)
    for z in (-.5, .5):
        p.lathe("wood_d", [(0, -.75), (.26, -.75), (.33, 0), (.26, .75), (0, .75)], 12, (0, -.12, z), (0, 0, 90))
    return [p]


@model("bch_drift")
def _():
    """Sand blown in where there is none: a low drift 3.4 over and .16 high, ragged at its edge."""
    p = Part("Drift", sharp=70)
    n = 22
    v, f = [(0, .15, 0)], []
    for j, (r, y) in enumerate(((.45, .14), (.8, .08), (1.0, -.05))):
        for i in range(n):
            a = math.tau * i / n
            q = 1.55 * r * (1 + .16 * math.sin(a * 3 + 1) + .09 * math.sin(a * 5))
            v.append((math.sin(a) * q * 1.15, y, math.cos(a) * q * .85))
    for i in range(n):
        e = (i + 1) % n
        f.append([0, 1 + i, 1 + e])
        for j in range(2):
            f.append([1 + j * n + i, 1 + (j + 1) * n + i, 1 + (j + 1) * n + e, 1 + j * n + e])
    p.add(v, f, "sand")
    return [p]


@model("bch_moon")
def _():
    """A crescent somepony cut out of violet paper and stuck on. .2 over, face +z."""
    p = Part("Moon", sharp=50)
    out = [(.1 * math.cos(math.radians(a)), .1 * math.sin(math.radians(a))) for a in range(50, 311, 20)]
    inn = [(.045 + .075 * math.cos(math.radians(a)), .075 * math.sin(math.radians(a))) for a in range(300, 59, -20)]
    p.plate("violet_d", out + inn, .02, bevel=.0)
    return [p]


@model("bch_tag")
def _():
    """The home_tag as the sea gives it back: its cord cut, two short ends, straight across and frayed."""
    p = Part("Card", sharp=50)
    card = [(-.17, -.2), (-.13, -.235), (.13, -.235), (.17, -.2), (.17, .13), (.09, .235), (-.09, .235), (-.17, .13)]
    p.plate("gold", card, .034, bevel=.01)
    p.plate("paper", [(x * .86, y * .88) for x, y in card], .04, bevel=.006)
    for z, turn in ((.024, 0), (-.024, 180)):
        small_sun(p, (0, -.05, z), .135, (0, turn, 0))
    p.ring("gold_d", .032, .011, (0, .165, .024), (90, 0, 0), 12, 5)
    for s, x, y in ((-1, .075, .30), (1, .10, .275)):
        p.tube("red", [(0, .165, .028), (s * x * .55, .225, .05), (s * x, y, .075)], .0155, 7, 2)
        for k in range(4):
            a = math.tau * k / 4 + .4
            p.tube("pink_l", [(s * x, y, .075), (s * (x + .012) + .016 * math.cos(a), y + .032, .085 + .014 * math.sin(a))], (.006, .003), 4, 1)
    return [p]


def _lantern(moon):
    p = Part("Lantern", sharp=40)
    wood, dark = ("violet_d", "night_d") if moon else ("red", "maroon")
    # A raft of three sticks and a plank; a paper box on it, a little wider at the top; a lid of paper with a hole.
    for k in (-1, 0, 1):
        p.tube("wood_l" if k else "wood", [(k * .13, .035, -.24), (k * .13, .035, .24)], .035, 7, 1)
    p.box("wood_d", (.4, .03, .1), (0, .078, -.14), bevel=.01)
    p.box("wood_d", (.4, .03, .1), (0, .078, .14), bevel=.01)
    lo, hi, y0, y1 = .125, .155, .1, .46
    v = [(sx * w, y, sz * w) for w, y in ((lo, y0), (hi, y1)) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    p.add(v, [[4, 5, 1, 0], [5, 6, 2, 1], [6, 7, 3, 2], [7, 4, 0, 3], [0, 1, 2, 3], [7, 6, 5, 4]], "lamp")
    for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        p.tube(wood, [(sx * lo, y0 - .01, sz * lo), (sx * hi, y1 + .01, sz * hi)], .013, 6, 1)
    for w, y in ((lo, y0), (hi, y1)):
        for a, b in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            p.tube(wood, [(a[0] * w, y, a[1] * w), (b[0] * w, y, b[1] * w)], .013, 6, 1)
    for turn in (0, 90, 180, 270):
        M = xf((0, 0, 0), (0, turn, 0))
        if moon:
            out = [(.075 * math.cos(math.radians(a)), .075 * math.sin(math.radians(a))) for a in range(50, 311, 20)]
            inn = [(.034 + .056 * math.cos(math.radians(a)), .056 * math.sin(math.radians(a))) for a in range(300, 59, -20)]
            p.plate("violet_d", out + inn, .008, M=M @ xf((0, .29, .146), (4.7, 0, 0)), bevel=0)
        else:
            small_sun(p, tuple(M @ Vector((0, .29, .146))), .07, (4.7 if turn == 0 else 0, turn, 0))
    return [p]


@model("bch_lantern")
def _():
    """A paper lantern on a little raft, .46 high: one of Sunny Acres' suns on each side of it. y 0 its waterline."""
    return _lantern(False)


@model("bch_lantern_moon")
def _():
    """The same, with a moon."""
    return _lantern(True)


@model("bch_bottle")
def _():
    """A bottle on its side, .62 long, a cork in it, a roll of paper in that. Parts: Bottle, Cork, Letter. Neck to +z; its middle the origin."""
    p, c, l = Part("Bottle", sharp=50), Part("Cork", (0, 0, .27), 50), Part("Letter", sharp=50)
    M = xf((0, 0, -.31), (90, 0, 0))
    base = [(0, 0), (.115, 0), (.13, .03), (.13, .34), (.10, .41), (.05, .46), (.046, .56), (.058, .57), (.058, .60), (.04, .60)]
    p.lathe("glass", base, 18, M=M)
    p.tube("teal", [(.052 * math.cos(a), .052 * math.sin(a), .275) for a in [math.tau * k / 14 for k in range(14)]], .012, 6, 1, close=True)
    p.tube("teal_d", [(.126 * math.cos(a), .126 * math.sin(a), -.29) for a in [math.tau * k / 18 for k in range(18)]], .012, 6, 1, close=True)
    l.tube("paper", [(0, -.02, -.22), (0, -.01, .10)], .06, 10, 1)
    l.ring("violet_d", .062, .012, (0, -.015, -.06), (90, 0, 0), 12, 5)
    c.tube("wood_l", [(0, 0, .25), (0, 0, .345)], (.036, .044), 9, 1)
    return [p, c, l]


@model("bch_answer")
def _():
    """What was in it: a page .44 by .56, a moon in the corner, a library's stamp. Middle the origin, face +z. The words are put on in the game."""
    p = Part("Page", sharp=50)
    n, m = 7, 9
    v, f = [], []
    for j in range(m):
        for i in range(n):
            x, y = (i / (n - 1) - .5) * .44, (j / (m - 1) - .5) * .56
            v.append((x, y, .02 * math.sin(y * 9) + .015 * (x / .22) ** 2))
    for j in range(m - 1):
        for i in range(n - 1):
            a = j * n + i
            f.append([a, a + 1, a + n + 1, a + n])
    p.add(v, f, "paper")
    p.add([(x, y, z - .006) for x, y, z in v], [g[::-1] for g in f], "paper_d")
    out = [(.032 * math.cos(math.radians(a)), .032 * math.sin(math.radians(a))) for a in range(50, 311, 20)]
    inn = [(.0145 + .024 * math.cos(math.radians(a)), .024 * math.sin(math.radians(a))) for a in range(300, 59, -20)]
    p.plate("violet_d", out + inn, .004, (.16, .215, .034), bevel=0)
    q = [(-.20, -.245), (.20, -.245), (.20, -.155), (-.20, -.155)]
    p.tube("grape_l", [(x, y, .02 * math.sin(y * 9) + .017) for x, y in q], .0035, 5, 1, close=True)
    return [p]
