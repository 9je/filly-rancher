"""The deep Everfree's models (docs/AREA_EVERFREE.md). Run by build_game_props.py, in its namespace."""

# The root tunnel's middle line (x, z): an S that is its own half turn about TMID, so its two mouths
# match and from the middle neither can be seen. world/deep_everfree.gd TUNNEL is the same list.
TUNNEL = [(0, 0), (0, 5), (1.2, 9), (5, 12.2), (8, 14), (11, 15.8), (14.8, 19), (16, 23), (16, 28)]


def _tline(n=36):
    P = [Vector((x, 0, z)) for x, z in TUNNEL]
    out = []
    for i in range(len(P) - 1):
        p0, p1, p2, p3 = P[max(0, i - 1)], P[i], P[i + 1], P[min(len(P) - 1, i + 2)]
        for s in range(5):
            t = s / 5
            out.append(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                              + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    return out + [P[-1]]


def _tframes():
    L = _tline()
    fr = []
    for i, p in enumerate(L):
        d = (L[min(i + 1, len(L) - 1)] - L[max(i - 1, 0)]).normalized()
        fr.append((p, d, Vector((d.z, 0, -d.x))))
    return fr


@model("ef_tunnel")
def _():
    """A tunnel of roots, 28 long in an S, 3.8 wide and 3.7 high inside. In: the shell you see from
    inside. Out: the earth over it. Floor: what you walk on. Its first mouth is the origin, facing -z."""
    fr = _tframes()
    rng = random.Random(5)
    shell, out, floor, roots = Part("In", sharp=50), Part("Out", sharp=40), Part("Floor", sharp=60), Part("Roots", sharp=50)
    N = 13
    vi, vo = [], []
    for i, (p, d, s) in enumerate(fr):
        # The two halves wobble alike, turned about the middle.
        for k in range(N):
            a = math.pi * k / (N - 1)
            r = 1.0 + 0.06 * math.sin(k * 2.3 + i * 0.9)
            vi.append(p + s * (math.cos(a) * 1.9 * r) + Vector((0, math.sin(a) * 3.65 * r - .02, 0)))
            q = 1.0 + 0.12 * math.sin(k * 1.7 + i * 0.6)
            vo.append(p + s * (math.cos(a) * 3.5 * q) + Vector((0, math.sin(a) * 4.7 * q - .5, 0)))
    fi, fo, ki, ko = [], [], [], []
    for i in range(len(fr) - 1):
        for k in range(N - 1):
            a, b, c, e = i * N + k, i * N + k + 1, (i + 1) * N + k + 1, (i + 1) * N + k
            fi.append([a, e, c, b])
            ki.append("soil_d" if (i // 2 + k) % 3 else "bark_d")
            fo.append([a, b, c, e])
            ko.append("leaf_d" if 2 < k < N - 4 else "soil_d")
    shell.add(vi, fi, ki)
    out.add(vo, fo, ko)
    # Roots hooped over it and crawling along it.
    for i in range(0, len(fr), 3):
        p, d, s = fr[i]
        lean = rng.uniform(-.8, .8)
        pts = []
        for k in range(7):
            a = math.pi * k / 6
            pts.append(p + s * math.cos(a) * 1.82 + Vector((0, math.sin(a) * 3.5 - .15, 0)) + d * lean * math.sin(a))
        r = rng.uniform(.13, .24)
        roots.tube(rng.choice(["bark", "bark_d", "wood_dd"]), pts, r, 7, 3)
    for k, a in enumerate((.35, .8, 1.3, 1.9, 2.4, 2.8)):
        pts = []
        for i in range(0, len(fr), 4):
            p, d, s = fr[i]
            w = a + .14 * math.sin(i * .5 + k)
            pts.append(p + s * math.cos(w) * 1.8 + Vector((0, math.sin(w) * 3.45, 0)))
        roots.tube("bark" if k % 2 else "wood_dd", pts, (.17, .1) if k % 2 else (.1, .17), 6, 2)
    fl, ff = [], []
    for i, (p, d, s) in enumerate(fr):
        for u in (-2.0, -1.2, 0, 1.2, 2.0):
            fl.append(p + s * u + Vector((0, .10 if abs(u) > 1.9 else .02 + .03 * math.sin(i * 1.3 + u * 2), 0)))
    for i in range(len(fr) - 1):
        for k in range(4):
            a = i * 5 + k
            ff.append([a, a + 1, a + 6, a + 5])
    floor.add(fl, ff, "soil")
    return [shell, out, floor, roots]


@model("ef_mouth")
def _():
    """The way in: a stump as big as a house, its roots parted over a hole 3.8 wide and 3.6 high.
    The hole faces -z at the origin; the stump stands behind it, round the tunnel."""
    p = Part("Stump", sharp=42)
    rng = random.Random(11)
    # The trunk's face, as thick staves either side of and over the hole.
    R = 5.2
    cz = 4.6
    for i in range(26):
        a = math.tau * i / 26
        x, z = math.sin(a) * R, cz - math.cos(a) * R
        front = math.cos(a)
        h = 9.5 + 2.6 * math.sin(i * 2.1) + rng.uniform(-.8, .8)
        y0 = -.5
        if front > 0 and abs(x) < 2.4:
            y0 = 3.5 + .3 * math.cos(x)
        elif front < 0 and abs(x - 1.5) < 2.7:
            y0 = 4.3
        w = rng.uniform(.75, .95)
        lean = Vector((x, 0, z - cz)) * .07
        key = rng.choice(["bark", "bark_d", "bark_d", "wood_dd"])
        p.tube(key, [Vector((x, y0, z)) - lean * 0 + lean * (1.8 if y0 < 0 else 0), Vector((x, max(2.5, y0 + 1), z)),
                     Vector((x, h * .7, z)) - lean, Vector((x, h, z)) - lean * .4], [w * 1.15, w, w * .92, w * .3], 7, 3)
    # Roots down both sides of the hole and out across the grass.
    for s in (-1, 1):
        for k in range(4):
            x0 = s * (2.35 + k * .75)
            p.tube(["bark", "bark_d", "wood_dd", "bark"][k],
                   [(s * (1.0 + k * .7), 4.1 + k * .25, -.5), (x0, 2.7, -.95 - k * .1), (x0 + s * .35, .9, -1.2 - .2 * k),
                    (x0 + s * (1.1 + .5 * k), .12, -2.4 - .5 * k), (x0 + s * (2.0 + .8 * k), -.25, -3.4 - .4 * k)],
                   [.34, .4, .42, .3, .08], 8, 3)
    p.tube("bark", [(-3.0, 3.0, -.7), (-1.6, 3.95, -1.0), (0, 4.2, -1.05), (1.7, 3.9, -1.0), (3.1, 2.9, -.7)], [.3, .42, .46, .42, .3], 8, 3)
    # Moss and hanging root hairs.
    for k in range(9):
        x = -1.7 + 3.4 * k / 8
        y = 3.9 - .16 * abs(x)
        p.tube("leaf_d" if k % 3 else "bark_d", [(x, y, -1.1), (x + .05, y - .3, -1.18), (x - .03, y - rng.uniform(.5, 1.0), -1.12)], (.05, .012), 5, 2)
    p.puffs("leaf_d", [((-2.2, 4.3, -.8), (1.0, .4, .6)), ((1.9, 4.5, -.7), (1.2, .45, .6)), ((-4.4, 1.0, -.6), (.8, .4, .6))], 10, 6)
    # Two caps that glow, so it is found at dusk.
    for x, y, z, s in ((-3.0, .1, -2.0, .55), (3.3, .1, -1.7, .7), (3.8, .1, -2.4, .4)):
        p.lathe("cream", [(.12 * s, 0), (.09 * s, .5 * s), (.1 * s, .7 * s)], 8, (x, y, z))
        p.lathe("neon", [(.1 * s, .66 * s), (.5 * s, .62 * s), (.46 * s, .8 * s), (.26 * s, 1.0 * s), (0, 1.06 * s)], 12, (x, y, z))
    return [p]


def _giant(name, seed, R, H, hollow=False):
    p = Part("Trunk", sharp=44)
    rng = random.Random(seed)
    n = 11
    bend = Vector((rng.uniform(-.8, .8), 0, rng.uniform(-.8, .8)))
    for i in range(n):
        a = math.tau * i / n + rng.uniform(-.1, .1)
        d = Vector((math.sin(a), 0, math.cos(a)))
        r = rng.uniform(.42, .56) * R
        key = ["bark_d", "wood_dd", "bark_d", "bark"][rng.randrange(4)]
        out = rng.uniform(1.5, 2.6) * R
        p.tube(key, [d * out + Vector((0, -.35, 0)), d * R * 1.15 + Vector((0, .5, 0)), d * R * .72 + Vector((0, 2.2, 0)),
                     d * R * .62 + bend * .4 + Vector((0, H * .5, 0)), d * R * .55 + bend + Vector((0, H, 0))],
               [.10, r * .75, r, r * .9, r * .75], 7, 3)
    # Broken limbs reaching.
    for k in range(4):
        a = rng.uniform(0, math.tau)
        d = Vector((math.sin(a), 0, math.cos(a)))
        y = H * rng.uniform(.38, .85)
        L = rng.uniform(2.0, 3.6)
        b = d * R * .7 + bend * (y / H) + Vector((0, y, 0))
        p.tube("bark_d", [b, b + d * L * .4 + Vector((0, .5, 0)), b + d * L * .8 + Vector((0, .3, 0)), b + d * L + Vector((0, 1.1, 0))],
               [.34 * R, .24 * R, .15 * R, .03], 6, 3)
    return [p]


@model("ef_trunk_a")
def _():
    """A trunk the canopy hides the top of: 1.5 through, 17 tall, roots like knees."""
    return _giant("a", 3, 1.5, 17)


@model("ef_trunk_b")
def _():
    return _giant("b", 8, 1.05, 17)


@model("ef_cap")
def _():
    """A glowing cap .9 across and .95 high. Parts: Stalk, Cap (glows)."""
    a, b = Part("Stalk"), Part("Cap")
    a.lathe("cream", [(.17, -.05), (.11, .15), (.09, .5), (.12, .7)], 9)
    b.lathe("teal_l", [(.1, .62), (.4, .6), (.45, .66)], 14)
    b.lathe("neon", [(.45, .66), (.42, .78), (.3, .9), (.14, .97), (0, .99)], 14)
    for k in range(5):
        t = k * 2.4
        b.ball("water_ll", (.05, .03, .05), (.27 * math.cos(t), .9 - .03 * (k % 2), .27 * math.sin(t)), seg=7, rings=4)
    return [a, b]


@model("ef_pad")
def _():
    """A cap you can stand on: 1.9 across, its flat top at .5 over the water."""
    a, b = Part("Stalk"), Part("Cap")
    a.lathe("cream", [(.34, -1.4), (.24, -.3), (.32, .3)], 10)
    b.lathe("teal_d", [(.3, .26), (.85, .24), (.97, .34)], 18)
    b.lathe("teal", [(.97, .34), (.93, .46), (.7, .5), (0, .52)], 18)
    b.ring("neon", .8, .035, (0, .485, 0), seg=20, rs=5)
    return [a, b]


@model("ef_fern")
def _():
    p = Part("Fern", sharp=60)
    for k in range(9):
        a = 360 * k / 9 + (k % 2) * 9
        p.leaf(["leaf_d", "teal_d", "leaf_d"][k % 3], 1.15 + .2 * (k % 3), .34, (0, .02, 0), (38 + 9 * (k % 3), a, 0), .35, .2, rows=4)
    return [p]


@model("ef_joke")
def _():
    """Poison joke: three blue flowers on curling stalks."""
    p = Part("Joke", sharp=60)
    for x, z, h, t in ((0, 0, .62, 0), (.26, .1, .44, 60), (-.2, .16, .38, 200)):
        p.tube("leaf_d", [(x, 0, z), (x + .05, h * .5, z + .03), (x, h, z)], (.03, .02), 5, 3)
        for k in range(5):
            p.leaf("blue" if k % 2 else "sky", .26, .17, (x, h, z), (62, t + 72 * k, 0), .5, .25, rows=4)
        p.ball("gold_l", .045, (x, h + .05, z), seg=7, rings=5)
        p.leaf("leaf_d", .3, .12, (x, .05, z), (60, t + 40, 0), .4, .2, rows=3)
    return [p]


def _planks(p, rng, secs, n, keys, groove=.8, rag=.09, core="bark_d", up=(0, 1, 0)):
    """A log of split bark: n long plates laid round a line of (centre, half width, half height), a
    groove between each two, their ends broken off at different lengths, over a dark heart."""
    C = [Vector(c) for c, _, _ in secs]
    d = (C[-1] - C[0]).normalized()
    side = Vector(up).cross(d).normalized()
    top = d.cross(side)
    m = len(secs)
    verts, faces, ks = [], [], []
    for s in range(n):
        a0, w = math.tau * (s + .5) / n, math.tau / n
        base = len(verts)
        lift = rng.uniform(.96, 1.1)
        e0, e1 = rng.uniform(-.3, 1) * rag, rng.uniform(-.3, 1) * rag
        for j, (c, rx, ry) in enumerate(secs):
            push = d * (-e0 if j == 0 else (e1 if j == m - 1 else 0))
            for off, q in ((-.02, groove), (.13, lift), (.5, lift * 1.05), (.87, lift), (1.02, groove)):
                a = a0 + w * off
                verts.append(Vector(c) + push + side * (math.cos(a) * rx * q) + top * (math.sin(a) * ry * q))
        k = rng.choice(keys)
        for j in range(m - 1):
            for i in range(4):
                q = base + j * 5 + i
                faces.append([q, q + 1, q + 6, q + 5])
                ks.append(k)
        for q, turn in ((base, 1), (base + (m - 1) * 5, -1)):
            # The broken end: pale wood.
            faces.append([q + i for i in range(5)][::-turn])
            ks.append("wood_d")
    p.add(verts, faces, ks)
    hv, hf, N = [], [], 8
    for c, rx, ry in secs:
        for i in range(N):
            a = math.tau * i / N
            hv.append(Vector(c) + side * (math.cos(a) * rx * .84) + top * (math.sin(a) * ry * .84))
    for j in range(m - 1):
        for i in range(N):
            k = (i + 1) % N
            hf.append([j * N + i, j * N + k, (j + 1) * N + k, (j + 1) * N + i])
    hf += [list(range(N))[::-1], [(m - 1) * N + i for i in range(N)]]
    p.add(hv, hf, core)


def _scruff(p, rng, at, r, n, back=-1.0, L=.34, keys=("leaf_d", "leaf_d", "leaf", "pine")):
    """Leaves for fur: n of them on a band round `at`, laid back."""
    for k in range(n):
        a = math.radians(-20) + math.radians(220) * (k + rng.uniform(.2, .8)) / n
        out = Vector((math.cos(a), math.sin(a), 0))
        q = Vector(at) + Vector((out.x * r[0], out.y * r[1], rng.uniform(-.1, .1)))
        l = L * rng.uniform(.8, 1.25)
        p.leaf(rng.choice(keys), l, l * .52, M=aim(q, q + out * .62 + Vector((0, .05, back * .8))), bend=.16, rows=3)


@model("ef_wolf")
def _():
    """A timberwolf, 1.75 at the shoulder, looking down +z: split logs and bark in the shape of one,
    leaves for a ruff, wooden teeth.
    Parts: Chest, Belly, Hip, Neck, Head, Jaw, Eyes (glow), Tail, and LegFL LegFR LegBL LegBR each with
    a Shin (ShinFL ...). Every part's pivot is its joint, so a heap can be made of them."""
    rng = random.Random(21)
    P = []
    BARK = ("bark", "soil_l", "wood_d", "bark_d", "wood_d", "wood")

    def part(name, piv, sharp=42):
        q = Part(name, pivot=piv, sharp=sharp)
        P.append(q)
        return q
    q = part("Chest", (0, 1.45, .55))
    _planks(q, rng, [((0, 1.5, -.08), .3, .36), ((0, 1.5, .4), .43, .52), ((0, 1.56, .8), .4, .47), ((0, 1.64, 1.08), .25, .29)], 9, BARK, rag=.14)
    # The hackles: broken branches, leaning back.
    for k, (z, h) in enumerate(((.12, .36), (.42, .5), (.74, .44))):
        x = (.07, -.08, .05)[k]
        q.tube("bark_d", [(x, 1.92, z), (x * 1.6, 2.02 + h * .5, z - .12), (x * 1.2, 2.0 + h, z - .36)], [.085, .06, .012], 5, 2)
    q.tube("bark_d", [(-.06, 2.2, .3), (-.2, 2.34, .22), (-.24, 2.46, .1)], [.035, .025, .006], 4, 1)
    for s in (-1, 1):
        q.plate("wood_d", [(-.2, -.3), (.17, -.34), (.24, .1), (.06, .34), (-.2, .24)], .1, (s * .42, 1.5, .62), (0, s * 82, s * -8), .03)
    q.puffs("leaf_d", [((.1, 1.98, .06), (.24, .08, .22))], 7, 4)
    _scruff(q, rng, (0, 1.62, .92), (.38, .42), 11, L=.42)
    q = part("Belly", (0, 1.4, 0))
    _planks(q, rng, [((0, 1.52, .12), .27, .31), ((0, 1.54, -.25), .24, .26), ((0, 1.52, -.62), .25, .29)], 7, BARK, rag=.05)
    q = part("Hip", (0, 1.42, -.75))
    _planks(q, rng, [((0, 1.52, -.42), .29, .33), ((0, 1.5, -.78), .35, .4), ((0, 1.52, -1.08), .22, .26)], 8, BARK, rag=.1)
    q.tube("bark_d", [(.05, 1.8, -.62), (.08, 1.98, -.72), (.06, 2.12, -.9)], [.07, .045, .01], 5, 2)
    q.puffs("leaf_d", [((-.12, 1.86, -.72), (.2, .07, .2))], 7, 4)
    q = part("Neck", (0, 1.7, .9))
    _planks(q, rng, [((0, 1.62, .78), .3, .36), ((0, 1.9, 1.08), .25, .3), ((0, 2.1, 1.32), .21, .25)], 7, BARK, rag=.06)
    _scruff(q, rng, (0, 1.9, 1.06), (.3, .38), 9, L=.44)
    _scruff(q, rng, (0, 2.08, 1.24), (.27, .32), 8, L=.36)
    q = part("Head", (0, 2.1, 1.35))
    # Skull, then the snout: wide, square, a little down.
    _planks(q, rng, [((0, 2.2, 1.18), .24, .22), ((0, 2.23, 1.42), .31, .25), ((0, 2.18, 1.64), .22, .18)], 8, ("bark", "wood_d"), rag=.04)
    _planks(q, rng, [((0, 2.17, 1.56), .19, .15), ((0, 2.12, 1.86), .15, .12), ((0, 2.1, 2.1), .125, .1)], 6, ("wood_d", "bark"), rag=.03)
    q.rock("black", (.17, .13, .12), (0, 2.17, 2.13), seed=4, n=10, bevel=.02)
    for s in (-1, 1):
        # The brow comes down over the eye, to the nose; the cheek flares under it.
        q.beam("bark_d", (s * .32, 2.47, 1.44), (s * .07, 2.29, 1.74), .13, .1, .025)
        q.plate("bark", [(-.15, .1), (.2, .1), (.1, -.05), (-.02, -.22), (-.2, -.1)], .08, (s * .27, 2.1, 1.42), (0, s * -78, 0), .02)
        # Ears: split bark, tall.
        q.plate("bark", [(-.13, 0), (.13, 0), (.07, .26), (.0, .5), (-.09, .24)], .09, (s * .2, 2.36, 1.3), (-14, s * 18, s * -16), .025)
        q.plate("soil_d", [(-.07, .03), (.07, .03), (.0, .34)], .03, (s * .205, 2.38, 1.355), (-14, s * 18, s * -16), .01)
        for k, (z, h) in enumerate(((2.06, .2), (1.93, .11), (1.81, .13), (1.7, .1))):
            q.lathe("cream", [(0, 0), (.036 if k == 0 else .028, .01), (0, h)], 4, (s * (.095 + .014 * k), 2.07, z), (180, 0, 0))
    q.tube("bark_d", [(.1, 2.42, 1.3), (.13, 2.6, 1.16), (.05, 2.74, .98)], [.05, .035, .008], 5, 1)
    _scruff(q, rng, (0, 2.22, 1.24), (.26, .24), 7, L=.3)
    q = part("Jaw", (0, 1.98, 1.42))
    _planks(q, rng, [((0, 2.0, 1.4), .17, .08), ((0, 1.97, 1.72), .13, .065), ((0, 1.98, 2.0), .1, .05)], 6, ("bark", "wood_d"), rag=.02)
    for s in (-1, 1):
        for z, h in ((1.97, .15), (1.84, .1), (1.72, .1)):
            q.lathe("cream", [(0, 0), (.03, .01), (0, h)], 4, (s * .075, 2.0, z))
    for k in range(3):
        q.leaf("leaf_d", .26, .13, (.06 * (k - 1), 1.95, 1.6 + .06 * k), (165, 20 * k, 0), .1, rows=3)
    e = Part("Eyes", pivot=(0, 2.1, 1.35))
    for s in (-1, 1):
        e.ball("lamp", (.1, .074, .055), (s * .2, 2.27, 1.625), (0, s * 32, s * 24), 10, 6)
    P.append(e)
    q = part("Tail", (0, 1.5, -1.0))
    _planks(q, rng, [((0, 1.52, -.96), .1, .1), ((0, 1.62, -1.3), .13, .13), ((0, 1.86, -1.62), .06, .06)], 5, BARK, rag=.05)
    for k in range(11):
        t = k / 10
        c = Vector((0, 1.56 + .38 * t * t + .04, -1.1 - .58 * t))
        a = k * 2.4
        q.leaf(("leaf_d", "pine", "leaf")[k % 3], .42, .22, M=aim(c, c + Vector((math.cos(a) * .5, math.sin(a) * .5 + .25, -.8))), bend=.1, rows=3)
    for n, x, z, back in (("FL", .27, .78, 0), ("FR", -.27, .78, 0), ("BL", .25, -.82, 1), ("BR", -.25, -.82, 1)):
        k = Vector((x, .78, z + (-.16 if back else .1)))
        q = part("Leg" + n, (x, 1.35, z))
        w = 1.2 if back else 1.0
        _planks(q, rng, [((x, 1.6, z), .15 * w, .19 * w), ((x, 1.22, z + (.03 if back else 0)), .15 * w, .2 * w), (k, .1, .11)], 6, BARK, rag=.05, up=(0, 0, 1))
        if back:
            q.leaf("leaf_d", .3, .17, (x + (.14 if x > 0 else -.14), 1.5, z - .1), (150, 0, 0), .1, rows=3)
        q = part("Shin" + n, tuple(k))
        q.ball("bark_d", (.115, .115, .125), tuple(k), seg=7, rings=5)
        foot = Vector((x, .1, z + (.02 if back else -.02)))
        _planks(q, rng, [(k, .1, .11), ((k + foot) / 2, .08, .09), (foot, .1, .11)], 5, BARK, rag=.02, up=(0, 0, 1))
        q.rock("bark", (.31, .2, .4), (x, .1, z + .08), seed=7, n=12, bevel=.04)
        for c in (-1, 0, 1):
            q.lathe("wood_dd", [(0, 0), (.036, .01), (0, .17)], 4, (x + .09 * c, .07, z + .24), (100, 0, 0))
    return P


@model("ef_lantern")
def _():
    """A firefly jar on a crooked stick, 2.3 high. Parts: Post, Glow."""
    p, g = Part("Post"), Part("Glow")
    p.tube("wood_dd", [(0, -.2, 0), (.06, .9, .02), (-.04, 1.8, 0), (.1, 2.25, 0), (.42, 2.3, 0)], [.09, .075, .065, .05, .03], 7, 3)
    p.tube("iron_d", [(.42, 2.3, 0), (.42, 2.08, 0)], .012, 5, 1)
    p.disc("wood", .11, .06, (.42, 2.03, 0), seg=10)
    g.lathe("glass", [(0, 1.62), (.12, 1.62), (.15, 1.68), (.15, 1.95), (.1, 2.03), (0, 2.03)], 12, (.42, 0, 0))
    for k in range(6):
        g.ball("lamp", .028, (.42 + .07 * math.cos(k * 2.4), 1.7 + .045 * k, .07 * math.sin(k * 2.4)), seg=6, rings=4)
    return [p, g]


# --- the bridge and the castle ------------------------------------------------------------------

@model("ef_plank")
def _():
    p = Part("Plank")
    p.box("wood_d", (2.3, .09, .42), (0, 0, 0), bevel=.02)
    p.box("wood_dd", (.12, .13, .1), (-1.05, .04, 0), bevel=.02)
    p.box("wood_dd", (.12, .13, .1), (1.05, .04, 0), bevel=.02)
    return [p]


def _course(p, rng, x0, x1, y0, y1, z, d, bw=.95, bh=.52, top=None, hole=None):
    """Big old blocks laid in rows. top(x): the broken line they stop at. hole(x, y): left out."""
    row, y = 0, y0
    while y < y1 - .05:
        h = min(bh, y1 - y)
        x = x0 - (bw * .5 if row % 2 else 0)
        while x < x1 - .02:
            a, b = max(x0, x), min(x1, x + bw)
            cx, cy = (a + b) / 2, y + h / 2
            x += bw
            if b - a < .12 or (top and cy > top(cx)) or (hole and hole(cx, cy)):
                continue
            k = rng.choice(["stone", "stone", "stone_d", "stone", "stone_l", "slab_d"])
            p.box(k, (b - a - .03, h - .03, d + rng.uniform(-.05, .07)), (cx, cy, z + rng.uniform(-.02, .02)), bevel=.045)
        y += h
        row += 1


def _ivy(p, rng, x0, x1, y, z, n):
    for k in range(n):
        x = rng.uniform(x0, x1)
        L = rng.uniform(.7, 2.0)
        p.tube("leaf_d", [(x, y, z), (x + .1, y - L * .5, z + .05), (x - .05, y - L, z + .03)], (.035, .015), 4, 2)
        for j in range(int(L * 4)):
            p.leaf(rng.choice(["leaf_d", "leaf", "teal_d"]), .24, .2, (x + rng.uniform(-.1, .1), y - j * .25, z + .05),
                   (120, rng.uniform(-40, 40), rng.uniform(-50, 50)), .2, .2, rows=3)


@model("ef_wall")
def _():
    """Six metres of the castle's wall, up to 5.4 high and broken along the top, a tall pointed window
    in the middle. Faces +z."""
    p = Part("Wall")
    rng = random.Random(31)
    top = lambda x: 5.3 - .9 * abs(math.sin(x * 1.1 + .6)) - (1.6 if x > 2 else 0)
    hole = lambda x, y: abs(x) < .72 and 1.5 < y < 4.2 - .9 * abs(x)
    _course(p, rng, -3, 3, -.5, 5.5, 0, .85, top=top, hole=hole)
    for s in (-1, 1):
        p.tube("slab_l", [(s * .85, 1.35, .3), (s * .85, 3.3, .3), (s * .5, 4.0, .3), (0, 4.4, .3)], .13, 6, 2)
    p.box("slab_l", (2.1, .22, 1.15), (0, 1.35, 0), bevel=.04)
    _ivy(p, rng, -2.8, -1.1, 4.4, .47, 5)
    return [p]


@model("ef_wall_low")
def _():
    p = Part("Wall")
    rng = random.Random(37)
    _course(p, rng, -2, 2, -.5, 2.4, 0, .85, top=lambda x: 2.1 - .75 * abs(x + .5))
    for k in range(4):
        p.rock("stone_d", (.6, .42, .5), (-1.6 + k * 1.0, .12, .75 + .2 * (k % 2)), (0, 40 * k, 0), 60 + k, 11)
    return [p]


@model("ef_column")
def _():
    """A column 1.1 through and 5.2 high with a carved head."""
    p = Part("Column")
    p.box("slab_d", (1.5, .35, 1.5), (0, .12, 0), bevel=.05)
    p.staves(["stone", "stone_l"], [(.55, .28), (.5, .6), (.48, 4.4), (.52, 4.55)], 12, .035, .12)
    p.lathe("slab", [(.5, 4.5), (.62, 4.6), (.62, 4.72), (.8, 5.0), (.8, 5.2), (0, 5.2)], 12)
    return [p]


@model("ef_column_broken")
def _():
    p = Part("Column")
    p.box("slab_d", (1.5, .35, 1.5), (0, .12, 0), bevel=.05)
    p.staves(["stone", "stone_l"], [(.55, .28), (.5, .6), (.49, 1.7)], 12, .035, .12)
    p.rock("stone_l", (1.02, .7, 1.02), (0, 1.75, 0), (12, 0, 8), 5, 14)
    p.staves(["stone", "stone_l"], [(.48, 0), (.48, 1.6)], 12, .035, .12, (1.1, .48, .7), (90, 35, 0))
    return [p]


@model("ef_gate")
def _():
    """The castle's front: a pointed doorway 3.6 wide and 5.6 high between two stubs of tower, 9 across
    and 9.5 tall on its left, broken on its right. A sun and a moon over the door. Faces +z."""
    p = Part("Gate")
    rng = random.Random(41)
    _course(p, rng, -4.5, 4.5, -.5, 8.2, 0, 1.2, 1.05, .56,
            top=lambda x: 7.9 - .5 * abs(math.sin(x * 1.7)) - (max(0, x - 1.5) * .9),
            hole=lambda x, y: abs(x) < 1.95 and y < 5.7 - .75 * abs(x))
    for s, H in ((-1, 10.2), (1, 5.8)):
        cx = s * 5.0
        for j in range(int(H / .56)):
            for k in range(10):
                a = math.tau * (k + .5 * (j % 2)) / 10
                if j > H / .56 - 3 and rng.random() < .45:
                    continue
                p.box(rng.choice(["stone", "stone_d", "stone", "stone_l"]), (.92, .53, .5),
                      (cx + math.sin(a) * 1.4, -.2 + j * .56, math.cos(a) * 1.4), (0, math.degrees(a), 0), .045)
    p.lathe("violet_d", [(1.95, 10.0), (1.7, 10.4), (.9, 12.2), (0, 14.0)], 12, (-5.0, 0, 0))
    p.ring("gold_d", 1.9, .1, (-5.0, 10.05, 0), seg=16)
    for s in (-1, 1):
        p.tube("slab_l", [(s * 2.05, -.2, .66), (s * 2.05, 3.7, .66), (s * 1.3, 5.0, .66), (0, 5.95, .66)], .2, 7, 3)
    p.disc("gold", .5, .16, (-.62, 6.75, .6), (90, 0, 0), 18)
    for k in range(8):
        a = math.tau * k / 8
        p.box("gold_d", (.12, .28, .1), (-.62 + .68 * math.sin(a), 6.75 + .68 * math.cos(a), .68), (0, 0, -math.degrees(a)), .02)
    m = [(math.cos(t) * .5, math.sin(t) * .5) for t in [math.radians(60 + 240 * i / 12) for i in range(13)]] \
        + [(.16 + math.cos(t) * .38, math.sin(t) * .38) for t in [math.radians(285 - 210 * i / 10) for i in range(11)]]
    p.plate("night_l", m, .16, (.75, 6.75, .66), bevel=.03)
    _ivy(p, rng, 1.8, 4.2, 5.8, .66, 6)
    return [p]


@model("ef_tower")
def _():
    """The keep behind: 4.4 through, 15 tall, half its roof gone. Seen across the gorge."""
    p = Part("Tower")
    rng = random.Random(43)
    p.lathe("stone_d", [(2.5, -1), (2.3, .5), (2.05, 1.2), (2.0, 11.0), (2.5, 11.8), (2.5, 12.4)], 14)
    for k in range(70):
        a, y = rng.uniform(0, math.tau), rng.uniform(.8, 11)
        p.box(rng.choice(["stone", "stone_l"]), (.8, .42, .2), (math.sin(a) * 2.02, y, math.cos(a) * 2.02), (0, math.degrees(a), 0), .04)
    for k in range(12):
        a = math.tau * k / 12
        if k % 4 != 1:
            p.box("stone", (.7, .7, .4), (math.sin(a) * 2.35, 12.7, math.cos(a) * 2.35), (0, math.degrees(a), 0), .05)
    p.lathe("violet_d", [(2.1, 12.5), (1.7, 13.2), (.7, 15.6), (0, 17.0)], 12)
    for a, y in ((0, 4), (0, 8), (2.1, 6), (4.2, 7.5)):
        p.box("black", (.55, 1.3, .3), (math.sin(a) * 1.96, y, math.cos(a) * 1.96), (0, math.degrees(a), 0), .1)
    return [p]


@model("ef_throne")
def _():
    """One of the two thrones: 1.7 wide, its back 3.4 high. The game colors its cushion (tint)."""
    p = Part("Throne")
    p.box("slab_d", (2.4, .3, 2.2), (0, .15, 0), bevel=.05)
    p.box("slab", (1.7, .55, 1.4), (0, .57, 0), bevel=.05)
    p.box("tint", (1.3, .16, 1.1), (0, .9, .05), bevel=.06)
    p.plate("slab", [(-.85, 0), (.85, 0), (.85, 1.9), (.5, 2.5), (0, 2.95), (-.5, 2.5), (-.85, 1.9)], .3, (0, .5, -.68), bevel=.05)
    p.plate("tint_d", [(-.55, .5), (.55, .5), (.55, 1.8), (0, 2.45), (-.55, 1.8)], .1, (0, .5, -.5), bevel=.03)
    for s in (-1, 1):
        p.box("slab_l", (.26, .5, 1.3), (s * .78, 1.05, 0), bevel=.05)
        p.ball("gold", .16, (s * .78, 1.38, .5), seg=10, rings=7)
    return [p]


@model("ef_flags")
def _():
    """A 4 by 4 square of the hall's floor: worn flags with moss between."""
    p = Part("Flags")
    rng = random.Random(47)
    p.box("soil_d", (4, .1, 4), (0, -.06, 0), bevel=0)
    for i in range(4):
        for j in range(4):
            if rng.random() < .1:
                continue
            p.box(rng.choice(["slab_d", "stone", "stone_l", "slab_d"]), (.94, .14, .94),
                  (-1.5 + i, -.03 + rng.uniform(-.02, .015), -1.5 + j), (rng.uniform(-1, 1), rng.uniform(-2, 2), rng.uniform(-1, 1)), .04)
    return [p]


@model("ef_eyes")
def _():
    """Two eyes shining in the dark, .32 apart at the origin, looking down +z."""
    p = Part("Eyes")
    for s in (-1, 1):
        p.ball("lamp", (.055, .075, .03), (s * .11, 0, 0), seg=9, rings=6)
    return [p]


@model("ef_bars")
def _():
    """Roots grown shut over the way in. Parts: Bars. They part when it opens."""
    p = Part("Bars", sharp=50)
    rng = random.Random(77)
    for k in range(6):
        x = -1.7 + .68 * k
        p.tube(["bark", "bark_d", "wood_dd"][k % 3], [(x, -.2, 0), (x + rng.uniform(-.5, .5), 1.2, .15 * (k % 2)), (x + rng.uniform(-.5, .5), 2.4, 0),
               (x * .7, 3.7, .1)], [.2, .17, .14, .16], 7, 3)
    for y in (.8, 1.7, 2.6):
        p.tube("bark_d", [(-2.0, y, .05), (-.6, y + rng.uniform(-.3, .3), -.12), (.8, y + rng.uniform(-.3, .3), .14), (2.0, y + .1, .05)], .11, 6, 3)
    return [p]


@model("ef_leaves")
def _():
    """A drift of dry leaves, 1.7 across, low: it crunches however softly you step."""
    p = Part("leaves", sharp=30)
    rng = random.Random(9)
    p.lathe("wood_dd", [(0, .1), (.5, .08), (.8, .0)], 12)
    leaf = [(0, -.2), (.1, -.08), (.13, .05), (.05, .16), (0, .22), (-.05, .16), (-.13, .05), (-.1, -.08)]
    for k in range(44):
        a = rng.random() * math.tau
        r = math.sqrt(rng.random()) * .85
        up = .13 * (1 - r) + rng.uniform(.03, .09)
        p.plate(["orange_d", "crust_d", "red_d", "gold_d", "orange"][k % 5], [(x * 1.25, y * 1.25) for x, y in leaf], .015,
                (r * math.cos(a), up, r * math.sin(a)), (90 + rng.uniform(-35, 35), rng.uniform(-30, 30), rng.uniform(0, 360)), bevel=.0)
    return [p]
