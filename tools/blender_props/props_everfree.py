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
    """A timberwolf as the show draws it ("Spike at Your Service", the wiki's pictures), 1.75 at the shoulder,
    looking down +z: a heavy front and a small rump, dark brown logs, the legs lighter and warmer, bound at the ankle;
    a square blunt snout with a flat nose, crooked yellow teeth its lip does not cover, green leaves for eyebrows over
    yellow-green eyes, and broken branches standing up along its back. No fur of leaves.
    Parts: Chest, Belly, Hip, Neck, Head, Jaw, Eyes (glow), Tail, and LegFL LegFR LegBL LegBR each with
    a Shin (ShinFL ...). Every part's pivot is its joint, so a heap can be made of them."""
    rng = random.Random(21)
    P = []
    BARK = ("bark_d", "bark", "wood_dd", "bark_d", "soil_d", "mahog_d")
    LIMB = ("soil_l", "wood_d", "bark", "wood_d")

    def part(name, piv, sharp=42):
        q = Part(name, pivot=piv, sharp=sharp)
        P.append(q)
        return q
    q = part("Chest", (0, 1.45, .55))
    _planks(q, rng, [((0, 1.5, -.08), .34, .4), ((0, 1.52, .36), .52, .62), ((0, 1.58, .8), .5, .58), ((0, 1.64, 1.1), .32, .38)], 9, BARK, rag=.14)
    # The hackles: broken branches, leaning back.
    for k, (z, h) in enumerate(((.0, .42), (.3, .66), (.62, .6), (.9, .46))):
        x = (.12, -.16, .14, -.1)[k]
        q.tube("bark_d", [(x, 1.92, z), (x * 1.9, 2.06 + h * .5, z - .08), (x * 1.5, 2.08 + h, z - .26)], [.11, .08, .03], 5, 2)
    for x, y, z, a in ((-.24, 2.36, .24, -1), (.24, 2.4, .56, 1), (.12, 2.3, -.08, 1)):
        q.tube("bark", [(x, y, z), (x + .14 * a, y + .14, z - .02), (x + .16 * a, y + .32, z - .08)], [.05, .035, .012], 5, 1)
    for s in (-1, 1):
        q.plate("bark", [(-.2, -.3), (.17, -.34), (.24, .1), (.06, .34), (-.2, .24)], .1, (s * .5, 1.52, .62), (0, s * 82, s * -8), .03)
    q = part("Belly", (0, 1.4, 0))
    _planks(q, rng, [((0, 1.52, .12), .27, .31), ((0, 1.54, -.25), .24, .26), ((0, 1.52, -.62), .25, .29)], 7, BARK, rag=.05)
    q = part("Hip", (0, 1.42, -.75))
    _planks(q, rng, [((0, 1.52, -.42), .29, .33), ((0, 1.5, -.78), .35, .4), ((0, 1.52, -1.08), .22, .26)], 8, BARK, rag=.1)
    q.tube("bark_d", [(.05, 1.8, -.62), (.08, 1.98, -.72), (.06, 2.12, -.9)], [.07, .045, .01], 5, 2)
    q = part("Neck", (0, 1.7, .9))
    _planks(q, rng, [((0, 1.66, .78), .38, .44), ((0, 1.9, 1.08), .33, .38), ((0, 2.08, 1.32), .27, .3)], 7, BARK, rag=.06)
    for x, z, h in ((-.16, .86, .5), (.14, 1.0, .56), (0, 1.16, .44), (-.24, 1.1, .3), (.26, 1.2, .3)):
        q.tube("bark_d", [(x, 2.08, z), (x * 1.7, 2.2 + h * .5, z - .14), (x * 1.9, 2.18 + h, z - .3)], [.08, .06, .018], 5, 1)
    q = part("Head", (0, 2.1, 1.35))
    # The skull; then the snout, a square log, blunt.
    _planks(q, rng, [((0, 2.2, 1.14), .3, .27), ((0, 2.24, 1.42), .37, .29), ((0, 2.19, 1.66), .29, .22)], 8, ("bark", "bark_d", "wood_dd"), rag=.04)
    q.box("bark", (.46, .27, .62), (0, 2.13, 1.84), (5, 0, 0), .05, .92)
    q.box("bark_d", (.22, .09, .66), (0, 2.285, 1.8), (7, 0, 0), .03)
    for s in (-1, 1):
        q.box("wood_dd", (.1, .2, .6), (s * .2, 2.12, 1.84), (5, 0, 0), .025)
        # The lip, lighter, over the teeth.
        q.box("wood_d", (.07, .075, .62), (s * .215, 2.0, 1.85), (3, 0, 0), .02)
    q.box("wood_d", (.46, .075, .07), (0, 1.99, 2.14), bevel=.02)
    q.plate("black", [(-.13, .06), (-.09, -.08), (.09, -.08), (.13, .06), (.06, .1), (-.06, .1)], .1, (0, 2.2, 2.17), (-8, 0, 0), .025)
    for s in (-1, 1):
        # The brow: a green leaf, low over the eye, out to the side. The cheek flares under it.
        q.beam("wood_dd", (s * .4, 2.46, 1.42), (s * .09, 2.31, 1.76), .16, .11, .025)
        q.leaf("cactus_d", .56, .27, M=aim((s * .07, 2.38, 1.8), (s * .62, 2.7, 1.4)), bend=.12, rows=4)
        q.leaf("leaf_d", .4, .2, M=aim((s * .12, 2.43, 1.76), (s * .5, 2.82, 1.3)), bend=.1, rows=4)
        q.plate("bark", [(-.17, .1), (.2, .1), (.1, -.08), (-.02, -.26), (-.22, -.12)], .09, (s * .33, 2.1, 1.42), (0, s * -78, 0), .02)
        # Ears: short, split; and a branch behind each.
        q.plate("bark", [(-.13, 0), (.13, 0), (.08, .2), (.0, .38), (-.09, .18)], .1, (s * .27, 2.4, 1.24), (-14, s * 24, s * -26), .025)
        q.plate("soil_d", [(-.07, .03), (.07, .03), (.0, .25)], .03, (s * .28, 2.42, 1.3), (-14, s * 24, s * -26), .01)
        q.tube("bark_d", [(s * .16, 2.42, 1.2), (s * .3, 2.66, 1.06), (s * .28, 2.86, .92)], [.06, .045, .012], 5, 1)
        for k, (z, h) in enumerate(((2.12, .2), (2.0, .12), (1.89, .16), (1.77, .11), (1.66, .13))):
            q.lathe("straw", [(0, 0), (.045 if k == 0 else .036, .01), (0, h)], 4, (s * (.19 + .006 * k), 1.985, z), (180, 0, (8, -10, 6, -8, 10)[k]))
    for x in (-.09, .02, .11):
        q.lathe("straw", [(0, 0), (.034, .01), (0, .1)], 4, (x, 1.97, 2.14), (180, 0, x * 60))
    q = part("Jaw", (0, 1.98, 1.42))
    q.box("bark_d", (.36, .13, .72), (0, 1.86, 1.74), (2, 0, 0), .04, .9)
    q.box("wood_d", (.38, .06, .7), (0, 1.915, 1.76), (2, 0, 0), .02)
    for s in (-1, 1):
        for z, h in ((2.05, .17), (1.93, .1), (1.82, .14), (1.71, .09)):
            q.lathe("straw", [(0, 0), (.036, .01), (0, h)], 4, (s * .13, 1.93, z), (0, 0, s * 6))
    q.leaf("leaf_d", .3, .14, (0, 1.82, 1.7), (165, 0, 0), .1, rows=3)
    e = Part("Eyes", pivot=(0, 2.1, 1.35))
    for s in (-1, 1):
        e.ball("lamp", (.115, .08, .06), (s * .235, 2.29, 1.665), (0, s * 34, s * 22), 10, 6)
    P.append(e)
    q = part("Tail", (0, 1.5, -1.0))
    _planks(q, rng, [((0, 1.52, -.96), .1, .1), ((0, 1.62, -1.3), .13, .13), ((0, 1.86, -1.62), .06, .06)], 5, BARK, rag=.05)
    q.tube("bark_d", [(0, 1.84, -1.6), (.04, 2.06, -1.72), (-.02, 2.26, -1.74)], [.055, .04, .012], 5, 1)
    for k in range(4):
        t = k / 3
        c = Vector((0, 1.56 + .38 * t * t + .04, -1.1 - .58 * t))
        a = k * 2.4
        q.leaf(("leaf_d", "pine", "leaf")[k % 3], .42, .22, M=aim(c, c + Vector((math.cos(a) * .5, math.sin(a) * .5 + .25, -.8))), bend=.1, rows=3)
    for n, x, z, back in (("FL", .34, .74, 0), ("FR", -.34, .74, 0), ("BL", .25, -.82, 1), ("BR", -.25, -.82, 1)):
        k = Vector((x, .78, z + (-.16 if back else .1)))
        q = part("Leg" + n, (x, 1.35, z))
        _planks(q, rng, [((x, 1.6, z), .19, .24), ((x, 1.22, z + (.03 if back else 0)), .18, .22), (k, .14, .15)], 6, BARK, rag=.05, up=(0, 0, 1))
        q = part("Shin" + n, tuple(k))
        q.ball("bark_d", (.15, .15, .155), tuple(k), seg=7, rings=5)
        foot = Vector((x, .1, z + (.02 if back else -.02)))
        _planks(q, rng, [(k, .13, .14), ((k + foot) / 2, .125, .135), (foot, .15, .16)], 5, LIMB, rag=.02, up=(0, 0, 1))
        mid = foot + (k - foot) * .28
        q.lathe("crust_d", [(.15, -.05), (.175, -.03), (.175, .03), (.15, .05)], 9, M=aim(mid, k))
        q.rock("wood_d", (.4, .22, .46), (x, .11, z + .08), seed=7, n=12, bevel=.04)
        for c in (-1, 0, 1):
            q.lathe("straw_d", [(0, 0), (.045, .01), (0, .18)], 4, (x + .12 * c, .07, z + .27), (100, 0, 0))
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


# --- the ones who guard (docs/AREA_DEPTH.md 1) ---------------------------------------------------

@model("ef_list")
def _():
    """Fluttershy's list: a sheet .9 wide and 1.24 high standing up on its rolled foot, facing +z, the
    origin on the ground. The picture goes on in the game (everfree_guards.gd), at z .03."""
    p = Part("Sheet", sharp=50)
    ys = [.06 + 1.18 * i / 8 for i in range(9)]
    v, f = [], []
    for z in (.015, -.005):
        for y in ys:
            curl = -.10 * max(0, (y - 1.1) / .14) ** 2
            for x in (-.45, .45):
                v.append((x, y, z + curl))
    for i in range(8):
        a = i * 2
        f.append([a, a + 1, a + 3, a + 2])
        f.append([18 + a, 18 + a + 2, 18 + a + 3, 18 + a + 1])
    p.add(v, f, "paper")
    p.lathe("paper_d", [(0, -.49), (.06, -.49), (.075, -.47), (.075, .47), (.06, .49), (0, .49)], 14, (0, .07, -.03), (0, 0, 90))
    for s in (-1, 1):
        p.ring("paper", .042, .01, (s * .49, .07, -.03), (0, 0, 90), 12, 4)
    p.tube("red", [(-.2, .15, .02), (-.17, .02, .06), (-.1, .012, .16), (.02, .01, .13)], .012, 5, 3)
    return [p]


@model("ef_camp")
def _():
    """Her camp, 3 across, the fire in the middle at the origin: a ring of stones, embers, a kettle on
    three sticks, a log to sit on at -z with a pink blanket on it, a cup still full. Glow: the embers."""
    p, g = Part("Camp", sharp=46), Part("Glow")
    for i in range(9):
        a = math.tau * i / 9
        p.rock(["stone_d", "stone", "stone_dd"][i % 3], (.3, .22, .26), (math.sin(a) * .5, .08, math.cos(a) * .5), (0, i * 40, 0), seed=i + 3, n=11, bevel=.05)
    for k in range(4):
        a = math.tau * k / 4 + .5
        p.tube("wood_dd", [(math.sin(a) * .42, .06, math.cos(a) * .42), (0, .2, 0)], (.06, .045), 6, 1)
    for k, (x, z, s) in enumerate(((0, 0, .12), (.13, .08, .08), (-.12, .07, .09), (.04, -.14, .08), (-.08, -.1, .06))):
        g.rock("lamp", (s * 2, s * 1.4, s * 2), (x, .1, z), seed=k + 2, n=9, bevel=.03)
    for k in range(3):
        a = math.tau * k / 3 + .2
        p.tube("bark", [(math.sin(a) * .74, -.05, math.cos(a) * .74), (math.sin(a) * .1, 1.18, math.cos(a) * .1), (-math.sin(a) * .08, 1.42, -math.cos(a) * .08)], (.045, .028), 6, 2)
    p.ring("straw_d", .085, .03, (0, 1.24, 0), seg=10, rs=5)
    p.tube("iron_d", [(0, 1.2, 0), (0, .86, 0)], .014, 5, 1)
    p.lathe("teal_d", [(0, .42), (.17, .43), (.22, .5), (.2, .64), (.12, .72), (0, .73)], 16, keys=["iron_d", "iron_d", "teal", "teal_d", "teal"])
    p.ball("gold", .03, (0, .76, 0), seg=8, rings=5)
    p.tube("teal_d", [(.19, .5, 0), (.3, .56, 0), (.35, .68, 0)], (.045, .026), 7, 2)
    p.tube("iron_d", [(-.17, .68, 0), (-.1, .86, 0), (.1, .86, 0), (.17, .68, 0)], .014, 5, 3)
    # The seat.
    _planks(p, random.Random(5), [((-.9, .24, -1.35), .24, .23), ((0, .25, -1.42), .26, .25), ((.9, .24, -1.35), .23, .22)], 9, ("bark", "bark_d", "wood_dd"), rag=.06)
    p.box("pink", (.72, .07, .56), (-.35, .52, -1.4), (0, 4, 0), bevel=.03, seg=2)
    p.box("pink_l", (.7, .06, .52), (-.34, .58, -1.39), (0, 8, 0), bevel=.028, seg=2)
    p.box("teal_l", (.2, .012, .54), (-.34, .614, -1.39), (0, 8, 0), bevel=.004)
    for x, z in ((.42, -1.36), (.98, -.42)):
        y = .5 if z < -1 else .02
        p.lathe("white", [(0, 0), (.06, .0), (.085, .06), (.085, .12), (.07, .12), (.068, .1), (0, .1)], 12, (x, y, z), keys=["white", "white", "pink", "white", "white", "crust_d"])
        p.tube("white", [(x + .08, y + .1, z), (x + .13, y + .07, z), (x + .08, y + .03, z)], .012, 5, 3)
    return [p, g]


def _half_tag(p, M, flip):
    """Half a sunny tag, cut from top to bottom not quite straight, the sun's half face on it."""
    s = -1 if flip else 1
    card = [(0, -.2), (.13 * s, -.2), (.17 * s, -.165), (.17 * s, .1), (.09 * s, .2), (-.02 * s, .2)]
    p.plate("gold", card, .026, M=M, bevel=.006)
    p.plate("paper", [(x * .86 + .006 * s, y * .88) for x, y in card], .032, M=M, bevel=.004)
    pts = [(0, -.02 - .1)]
    for i in range(11):
        a = math.pi * i / 10
        r = .1 if i % 2 else .13
        pts.append((math.sin(a) * r * s, -.02 - math.cos(a) * r))
    p.plate("sun", pts, .044, M=M, bevel=.004)
    p.ball("black", (.012, .018, .008), at=tuple(M @ Vector((.04 * s, .01, .024))), seg=7, rings=5)
    p.tube("black", [M @ Vector((.002 * s, -.07, .025)), M @ Vector((.03 * s, -.062, .025)), M @ Vector((.052 * s, -.035, .025))], .006, 4, 2)


@model("ef_snips")
def _():
    """What she does by the fire: a heap of sunny tags cut in half, 1.0 across, each half with half a
    smile, and a little pair of nail scissors open on the top of a stump at (.72, .4, 0)."""
    p, q = Part("Tags", sharp=50), Part("Scissors", sharp=50)
    rng = random.Random(9)
    for i in range(24):
        a = rng.uniform(0, math.tau)
        r = .46 * math.sqrt(rng.random())
        y = .03 + .2 * (1 - r / .46) * rng.uniform(.4, 1.0)
        M = xf((math.cos(a) * r, y, math.sin(a) * r), (-90 + rng.uniform(-24, 24), rng.uniform(0, 360), rng.uniform(-14, 14)))
        _half_tag(p, M, i % 2)
    for i in range(7):
        a = i * 2.2
        p.tube("red", [(math.cos(a) * .3, .16, math.sin(a) * .3), (math.cos(a) * .42, .09, math.sin(a) * .36), (math.cos(a + .4) * .58, .02, math.sin(a + .4) * .52)], .01, 5, 3)
    # The stump.
    p.lathe("bark", [(.36, -.1), (.29, .08), (.27, .34), (.25, .38), (0, .385)], 11, (.86, 0, 0), wave=.06, waves=5, keys=["bark_d", "bark", "bark", "wood_l"])
    for r in (.08, .15):
        p.ring("wood_d", r, .006, (.86, .386, 0), seg=16, rs=4)
    for s in (-1, 1):
        M = xf((.86, .405, 0), (90, 0, s * 17 + 30))
        q.plate("steel", [(-.016, 0), (.016, 0), (.012, .15), (0, .2), (-.008, .1)], .012, M=M @ xf((0, 0, s * .007)), bevel=.003)
        c = M @ Vector((s * -.045, -.13, 0))
        q.tube("steel", [M @ Vector((0, 0, 0)), M @ Vector((s * -.02, -.08, 0))], .011, 6, 1)
        q.ring("pink_d", .045, .013, tuple(c), seg=14, rs=6)
    q.ball("gold", .014, (.86, .42, 0), seg=8, rings=5)
    return [p, q]


@model("ef_wrap")
def _():
    """A bandage round a wolf's shin of log, .36 high round +y at the origin, with a bow and a heart pin."""
    p = Part("Wrap", sharp=60)
    for k in range(6):
        y = -.15 + .06 * k
        p.ring("white" if k % 2 else "cream", .165 - .008 * abs(k - 2.5), .042, (0, y, 0), (5 * (-1) ** k, 0, 4), 14, 6, 1.0)
    for s in (-1, 1):
        p.leaf("white", .24, .13, (0, .02, .2), (12, 0, s * 72), .1, .15)
        p.leaf("cream", .22, .08, (0, .0, .2), (12, 0, s * 146), .1, .15)
    p.ball("white", .045, (0, .02, .21), seg=8, rings=6)
    p.plate("pink_d", heart_pts(.05), .02, (0, .02, .25), bevel=.005)
    return [p]


@model("ef_yhat")
def _():
    """The hat of somepony from Sunny Acres: yellow, .78 across the brim, a cream band, and their smiling
    sun on the front (+z). The origin is under the middle of the brim."""
    p = Part("Hat", sharp=55)
    p.lathe("sun", [(.25, .02), (.38, .0), (.4, .025), (.37, .045), (.25, .065), (.24, .1), (.235, .17), (.22, .27), (.17, .34), (.08, .355), (0, .35)], 26,
            keys=["sun_d", "sun_d", "sun_l", "sun", "cream", "cream", "sun", "sun", "sun_l", "sun_l"])
    p.lathe("sun_d", [(0, .3), (.18, .28), (.235, .02)], 20)
    small_sun(p, (0, .2, .235), .135, (-8, 0, 0))
    p.tube("red", [(.24, .03, 0), (.2, -.16, .06), (.02, -.24, .1), (-.18, -.17, .05), (-.24, .03, 0)], .01, 5, 3)
    return [p]


@model("ef_broom")
def _():
    """A broom leaning back against a wall at -z: 1.75 high."""
    p = Part("Broom", sharp=50)
    p.tube("wood_l", [(0, .3, .32), (0, 1.75, 0)], .032, 7, 1)
    M = aim((0, .42, .295), (0, 0, .38))
    p.lathe("straw", [(0, -.04), (.055, -.03), (.08, .08), (.13, .3), (.17, .44), (0, .4)], 13, M=M, wave=.09, waves=9, keys=["straw_d", "straw_d", "straw", "straw", "straw_d"])
    p.ring("red", .075, .016, tuple(M @ Vector((0, .07, 0))), (-12, 0, 0), 12, 5)
    p.plate("sun", heart_pts(.045), .02, (0, .36, .4), (-14, 0, 0), bevel=.004)
    return [p]


@model("ef_splinter")
def _():
    """What was in its paw: a long yellow splinter of painted board with a nail through it, .62 along +y
    from its point at the origin. The paint is the same yellow, and there is a corner of a smile on it."""
    p = Part("Splinter", sharp=30)
    p.plate("sun", [(0, 0), (.05, .16), (.075, .42), (.05, .6), (.0, .55), (-.03, .62), (-.07, .5), (-.04, .2)], .045, bevel=.008)
    p.plate("wood_l", [(0, .01), (.02, .16), (.03, .4), (.0, .5), (-.03, .4), (-.02, .2)], .05, bevel=.004)
    p.tube("black", [(-.055, .36, .024), (-.02, .33, .027), (.03, .345, .027), (.06, .39, .024)], .011, 5, 3)
    p.tube("iron", [(.01, .47, -.07), (.01, .47, .1)], .012, 6, 1)
    p.disc("iron_d", .028, .014, (.01, .47, .1), (90, 0, 0), 9, .004)
    return [p]


@model("ef_ears")
def _():
    """Two ears somepony made for herself: big gray-green leaves folded long, tied on to a band of string.
    The band is .3 across, lying round the origin; the ears stand .62 up, one of them bent."""
    p = Part("Ears", sharp=60)
    p.ring("straw_d", .15, .014, (0, 0, 0), (8, 0, 0), 18, 5)
    for s in (-1, 1):
        p.leaf("lime_l", .6, .2, (s * .085, .0, 0), (0, 180, s * -9), -.06 if s < 0 else .34, .45)
        p.leaf("pink_l", .42, .1, (s * .09, .05, .014), (0, 0, s * 9), .06 if s < 0 else -.3, .3)
        p.ball("straw_d", .03, (s * .085, .01, 0), seg=7, rings=5)
        p.tube("straw_d", [(s * .085, .0, .02), (s * .12, -.06, .05), (s * .1, -.13, .04)], .008, 4, 2)
    return [p]


@model("ef_comb")
def _():
    """The next try: a hen's comb of five red leaves on a string, and a beak of folded bark on another.
    Comb at the origin, .34 long along z; the beak hangs at (0, -.3, .34)."""
    p = Part("Comb", sharp=60)
    p.ring("straw_d", .15, .014, (0, 0, 0), (8, 0, 0), 18, 5)
    for k in range(5):
        p.leaf("red" if k % 2 else "red_d", .2 + .07 * math.sin(math.pi * k / 4), .15, (0, .0, .15 - .075 * k), (12 - 14 * k, 90, 0), .08, .3)
    p.tube("straw_d", [(.15, 0, .02), (.13, -.2, .2), (.05, -.3, .34)], .008, 4, 2)
    p.tube("straw_d", [(-.15, 0, .02), (-.13, -.2, .2), (-.05, -.3, .34)], .008, 4, 2)
    p.lathe("carrot", [(.09, 0), (.07, .08), (0, .2)], 4, (0, -.3, .33), (100, 0, 0), keys=["carrot_d", "carrot"])
    return [p]


@model("ef_twigs")
def _():
    """And the last: a wolf. A mask of bark with two round holes and four paper teeth, twigs for ears.
    .42 across, faces +z, its middle the origin."""
    p = Part("Mask", sharp=44)
    out = [(-.21, .12), (-.12, .17), (.12, .17), (.21, .12), (.17, -.06), (.09, -.2), (-.09, -.2), (-.17, -.06)]
    p.plate("bark", out, .04, bevel=.012)
    p.plate("wood_d", [(x * .72, y * .6 + .03) for x, y in out], .055, bevel=.008)
    for s in (-1, 1):
        p.disc("black", .05, .034, (s * .085, .05, .0), (90, 0, 0), 14, .004)
        p.ring("cream", .052, .009, (s * .085, .05, .034), (90, 0, 0), 14, 5)
        p.tube("bark_d", [(s * .12, .14, 0), (s * .17, .3, -.02), (s * .15, .44, -.05)], (.035, .008), 6, 2)
        p.tube("bark_d", [(s * .16, .27, -.02), (s * .24, .36, -.02)], (.02, .006), 5, 1)
    p.tube("black", [(-.1, -.09, .028), (0, -.115, .032), (.1, -.09, .028)], .008, 5, 3)
    for k in range(4):
        x = -.066 + .044 * k
        p.plate("white", [(x - .018, -.1), (x + .018, -.1), (x, -.15)], .014, (0, 0, .03), bevel=.002)
    return [p]


@model("ef_counter")
def _():
    """The Depot's counter, carried out on to the grass for the morning: 2.1 wide, .8 deep, top at 1.02,
    yellow cloth over the front with their smiling sun on it, a bell to ring, a jar of sweets, and a board
    beside it at x 1.65 with a bunny drawn on it and a question mark. Front +z."""
    p = Part("Counter", sharp=46)
    p.box("wood_l", (2.1, .08, .8), (0, .98, 0), bevel=.025)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.beam("wood", (sx * .95, 0, sz * .3), (sx * .92, .95, sz * .27), .08)
    # The cloth: over the top and down the front, its hem in points.
    p.box("sun", (1.9, .025, .84), (0, 1.03, .0), bevel=.01)
    n = 9
    hem = [(-.95 + 1.9 * i / (2 * n), (.42 if i % 2 else .33)) for i in range(2 * n + 1)]
    p.plate("sun", hem + [(.95, 1.03), (-.95, 1.03)], .03, (0, 0, .425), bevel=.008)
    p.plate("cream", [(x, y + .07) for x, y in hem] + [(x, y + .12) for x, y in hem[::-1]], .036, (0, 0, .425), bevel=.004)
    small_sun(p, (0, .77, .445), .24)
    # A bell for service.
    p.lathe("gold", [(.09, 0), (.085, .02), (.07, .06), (.03, .085), (0, .09)], 14, (-.72, 1.05, .12))
    p.ball("gold_l", .017, (-.72, 1.15, .12), seg=7, rings=5)
    p.disc("wood_dd", .1, .012, (-.72, 1.043, .12), seg=14, bevel=.003)
    # Sweets.
    p.lathe("water_ll", [(0, 0), (.1, 0), (.115, .03), (.115, .2), (.09, .24)], 14, (.76, 1.045, .05))
    for k in range(9):
        a = k * 2.4
        p.ball(["pink", "red", "lime_l", "orange", "sky"][k % 5], .034, (.76 + .07 * math.cos(a), 1.27 + .012 * (k % 3), .05 + .07 * math.sin(a)), seg=7, rings=5)
    # The board: who has gone missing.
    for sx in (-1, 1):
        p.beam("wood_d", (1.65 + sx * .34, 0, .16), (1.65 + sx * .3, 1.5, -.08), .055)
    p.beam("wood_d", (1.65, 0, -.5), (1.65, 1.3, -.08), .05)
    M = xf((1.65, .98, .06), (-9, 0, 0))
    p.plate("wood_dd", [(-.4, -.46), (.4, -.46), (.4, .46), (-.4, .46)], .05, M=M, bevel=.012)
    p.plate("cream", [(-.35, -.41), (.35, -.41), (.35, .41), (-.35, .41)], .064, M=M, bevel=.006)
    D = M @ xf((-.06, -.08, .036))
    p.disc("lime_d", .13, .008, M=D @ xf((0, 0, 0), (90, 0, 0)), seg=18, bevel=.002)
    for s in (-1, 1):
        p.plate("lime_d", [(-.032, 0), (.032, 0), (.036, .16), (0, .25), (-.036, .16)], .012, M=D @ xf((s * .062, .1, .002), (0, 0, s * -10)), bevel=.003)
        p.ball("black", (.014, .02, .008), at=tuple(D @ Vector((s * .045, .02, .012))), seg=7, rings=5)
    q = [M @ Vector(v) for v in ((.14, .12, .04), (.19, .22, .04), (.27, .2, .04), (.27, .1, .04), (.2, .04, .04), (.2, -.05, .04))]
    p.tube("red", q, .018, 6, 4)
    p.ball("red", .024, tuple(M @ Vector((.2, -.13, .04))), seg=8, rings=5)
    return [p]
