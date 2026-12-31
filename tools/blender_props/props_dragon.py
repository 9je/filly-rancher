"""The mountain, the hoard and what is left of him ("Dragonshy": game/world/dragon_hill.gd, dragon_play.gd, dragonshy.gd).
Run by build_game_props.py, in its namespace. The dragon himself: build_dragon.py.

Looked at 2026-12-31 (mlp.fandom.com/wiki/Dragonshy/Gallery, for looking only): 194 to 256, a shelf along a slate teal cliff with long
thin dark cracks, tan ground, a gap no wider than a pony, a leaf, angular boulders in teal and olive; 326 to 389, a cave the blue of ink,
hills of yellow gold with chests, crowns, strings of pearls, a dark purple rock in front; the ledge before its mouth with olive moss hanging
from every rock and thin crooked stacks of stone; 363 to 369, Pinkie as a present: green with yellow stripes, an orange bow with spots,
blue flippers, red glasses, balloons, a party horn, a rubber chicken.
"""


def _face(p, w, h, seed, key="tile_d", lit="tile", dark="gun", nx=9, ny=7, deep=1.0, at=(0, 0, 0), cracks=9, lean=0.10):
    """A cliff, its face toward +z, its foot at y 0: big flat facets, taller than wide, and thin cracks."""
    rng = random.Random(seed)
    vs, fs, ks = [], [], []
    for j in range(ny + 1):
        for i in range(nx + 1):
            edge = i in (0, nx)
            x = -w / 2 + w * i / nx + (0 if edge else rng.uniform(-.32, .32) * w / nx)
            y = h * j / ny + (0 if j in (0, ny) else rng.uniform(-.3, .3) * h / ny)
            z = (0 if edge else rng.uniform(-.5, .5) * deep) - lean * y + (rng.uniform(.1, .5) * deep if j == 0 else 0)
            vs.append((at[0] + x, at[1] + y + (rng.uniform(-.9, .6) if j == ny and not edge else 0), at[2] + z))
    for j in range(ny):
        for i in range(nx):
            a, b, c, d = j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i
            up = rng.random() < .5
            for t in (((a, b, c), (a, c, d)) if up else ((a, b, d), (b, c, d))):
                fs.append(list(t))
                n = (Vector(vs[t[1]]) - Vector(vs[t[0]])).cross(Vector(vs[t[2]]) - Vector(vs[t[0]])).normalized()
                y = (vs[t[0]][1] - at[1]) / h + rng.uniform(-.06, .06)
                light = n.x + n.y * .8
                ks.append(("gun" if y < .16 else "cloud_gd" if y < .34 else "gun_l" if light < .30 or y < .55 else "tile_d") if light < .62 else ("gun_l" if y < .3 else lit if y > .6 else "tile_d"))
    # Its top runs back.
    base = len(vs)
    for i in range(nx + 1):
        v = vs[ny * (nx + 1) + i]
        vs.append((v[0], v[1] - .2, v[2] - 6.0))
    for i in range(nx):
        a = ny * (nx + 1) + i
        fs.append([a, a + 1, base + i + 1, base + i])
        ks.append(lit)
    p.add(vs, fs, ks)
    for k in range(cracks):
        x, y = rng.uniform(-.45, .45) * w, rng.uniform(.12, .75) * h
        pts = []
        for q in range(4):
            pts.append((at[0] + x + rng.uniform(-.25, .25), at[1] + y + q * h * rng.uniform(.05, .08), at[2] - lean * (y + q * h * .065) + deep * .42))
        p.tube("gun_d", pts, [.03, .17, .11, .01], 5, 2)
        p.tube("tile", [(q[0] + .17, q[1], q[2] + .02) for q in pts], [.01, .05, .03, .01], 4, 2)
    # Ledges, broken off short, and snow on them.
    for k in range(8):
        y = h * (.20 + .092 * k) + rng.uniform(-.5, .5)
        x, w_ = rng.uniform(-.36, .36) * w, rng.uniform(2.0, 4.4)
        z = -lean * y + deep * .2
        p.rock("gun_l" if y < h * .5 else "tile_d", (w_, rng.uniform(.7, 1.3), rng.uniform(1.1, 1.8)), (at[0] + x, at[1] + y, at[2] + z), (0, rng.uniform(-14, 14), rng.uniform(-7, 7)), seed * 9 + k, 13, top="white" if k > 1 else "tile")
        for q in range(3):
            p.ball("white", (w_ * rng.uniform(.17, .26), .12, .46), (at[0] + x + (q - 1) * w_ * .24, at[1] + y + .52, at[2] + z + .22), (0, 0, 0), 9, 5)
        # What stands up out of it.
        p.rock("gun_l", (w_ * .4, rng.uniform(1.6, 3.4), .9), (at[0] + x + rng.uniform(-.3, .3) * w_, at[1] + y - 1.6, at[2] + z), (0, 20, rng.uniform(-8, 8)), seed * 9 + 50 + k, 10)


@model("dr_wall")
def _():
    """16 wide, 24 high: two of them, by turns, are all of the way up."""
    p = Part("Wall", sharp=18)
    _face(p, 16.0, 24.0, 5, nx=9, ny=8)
    return [p]


@model("dr_wall_b")
def _():
    p = Part("Wall", sharp=18)
    _face(p, 16.0, 24.0, 11, nx=8, ny=9, deep=1.3)
    for x, y in ((-4.0, 13.0), (3.5, 17.5)):
        p.rock("tile_d", (3.6, 1.5, 2.2), (x, y, -.6 - .1 * y), (0, 20, 6), int(x * 3 + 40), 12, top="tile")
    return [p]


def _slab(p, x0, x1, z0, z1, seed, deep=13.0, top="slab_d", rim="lime"):
    """A piece of ground, y 0, with its broken front going down."""
    rng = random.Random(seed)
    n = max(3, int((x1 - x0) / 2.2))
    front = [(x0 + (x1 - x0) * i / n, z1 + (0 if i in (0, n) else rng.uniform(-.30, .35))) for i in range(n + 1)]
    vs = [(x, 0, z) for x, z in front] + [(x, 0, z0) for x, _ in front]
    m = n + 1
    fs, ks = [], []
    for i in range(n):
        fs.append([i, i + 1, m + i + 1, m + i])
        ks.append(top)
    rows = [(0, 0), (-.5, .12), (-2.6, -.3), (-6.0, -1.0), (-deep, -2.6)]
    base = len(vs)
    for r, (y, z) in enumerate(rows):
        for i, (x, fz) in enumerate(front):
            edge = i in (0, n)
            vs.append((x + (0 if r < 2 or edge else rng.uniform(-.5, .5)), y + (0 if r < 2 or edge else rng.uniform(-.5, .5)), fz + z + (0 if r < 2 or edge else rng.uniform(-.5, .5))))
    for r in range(len(rows) - 1):
        for i in range(n):
            a = base + r * m + i
            for t in ((a, a + m, a + m + 1), (a, a + m + 1, a + 1)):
                fs.append(list(t))
                ks.append(rim if r == 0 else ("gun_l" if r == 1 else "cloud_gd" if r == 2 else "gun") if rng.random() < .8 else "gun_l")
    # The two ends, for where it is broken off.
    for side, i in ((-1, 0), (1, n)):
        col = [base + r * m + i for r in range(len(rows))]
        b0, b1 = len(vs), len(vs) + 1
        vs += [(front[i][0], 0, z0), (front[i][0], -deep, z0)]
        f = [b0] + col + [b1]
        fs.append(f if side < 0 else f[::-1])
        ks.append("gun_l")
    p.add(vs, fs, ks)
    # Stones that stick out of it under the edge, and what lies along it: rubble, dry grass, snow at the foot of the cliff.
    n_ = int((x1 - x0) / 2)
    for k in range(n_):
        x = x0 + (x1 - x0) * (k + .5) / n_ + rng.uniform(-.4, .4)
        p.rock("tile_d" if k % 2 else "gun_l", (rng.uniform(1.0, 2.0), rng.uniform(.9, 1.9), 1.3), (x, -1.0 - 1.1 * (k % 3), z1 - .35), (0, rng.uniform(-20, 20), rng.uniform(-9, 9)), seed * 5 + k, 12, top="lime")
        if k % 2 == 0:
            p.rock("tile_d", (.55, .42, .5), (x, .12, z1 - .30), (0, k * 50, 0), seed + k, 9, top="white")
        else:
            for q in range(4):
                p.tube("olive_d", [(x + .1 * q, 0, z1 - .4), (x + .1 * q + .05 * (q - 1.5), .3 + .07 * (q % 2), z1 - .36)], [.03, .004], 4, 1)
        p.ball("white", (rng.uniform(.7, 1.2), .20, rng.uniform(.35, .6)), (x, .02, z0 + .35), (0, 0, 0), 11, 5)
    for k in range(int((x1 - x0) * .7)):
        x, z = rng.uniform(x0 + .5, x1 - .5), rng.uniform(z0 + .3, z1 - .5)
        if k % 3 == 0:
            p.rock("tile_d", (.5, .28, .4), (x, .06, z), (0, k * 40, 0), k + 3, 9, top="tile")
        else:
            p.tube("lime_d", [(x, .012, z), (x + .5, .014, z + .06), (x + 1.0, .012, z - .05)], [.012, .035, .012], 4, 1)


@model("dr_path")
def _():
    """8 of the way up, 5.4 deep, from x 0."""
    p = Part("Path", sharp=24)
    _slab(p, 0, 8, -3.2, 2.4, 3)
    return [p]


@model("dr_ledge")
def _():
    """The ledge before the cave: 34 wide, x -17 to 17, z -12 to 7."""
    p = Part("Ledge", sharp=24)
    _slab(p, -17, 17, -12, 7, 9, 15.0)
    return [p]


def _moss(p, at, s=1.0, seed=1):
    rng = random.Random(seed)
    for k in range(9):
        x = rng.uniform(-1, 1) * s
        long = rng.uniform(.7, 2.2) * s
        p.ball("olive_d" if k % 3 else "olive", (.42 * s, long * .5, .30 * s), (at[0] + x, at[1] - long * .35, at[2] + rng.uniform(-.25, .25) * s), (0, 0, rng.uniform(-6, 6)), 9, 6)
    for k in range(6):
        p.ball("olive", (.55 * s, .34 * s, .5 * s), (at[0] + rng.uniform(-1, 1) * s, at[1] + rng.uniform(0, .3) * s, at[2]), (0, 0, 0), 9, 6)


@model("dr_mouth")
def _():
    """The mouth of the cave: 20 across, 19 high, its foot at y 0, the open side toward +z; the cliff it is in goes 40 to each side."""
    p = Part("Mouth", sharp=20)
    rng = random.Random(8)
    hole = []
    for i in range(15):
        a = math.pi * i / 14
        hole.append((-math.cos(a) * 10.0 * (1 + .05 * math.sin(i * 2.1)), math.sin(a) ** .72 * 18.4 + .5 * math.sin(i * 1.7)))
    for r, (g, z0, z1, key) in enumerate(((1.0, 0.0, -1.6, "tile_d"), (1.13, .9, 0.0, "tile"))):
        vs, fs = [], []
        for x, y in hole:
            vs += [(x * g, y * (g if y > 1 else 1), z0 + rng.uniform(-.3, .3)), (x * (g - .12), y * (g - .10 if y > 1 else 1), z1)]
        for i in range(len(hole) - 1):
            fs.append([2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2])
        p.add(vs, fs, key)
    # The cliff round it, in facets out to a wide edge.
    vs, fs, ks = [], [], []
    rings = [(1.13, .9), (1.45, .2), (2.1, -1.2), (3.2, -3.0)]
    for g, z in rings:
        for x, y in hole:
            vs.append((x * g * (1.0 if g < 1.2 else 1.12), max(-1.0, y * (1 + (g - 1) * .85)), z + (rng.uniform(-.8, .8) if g > 1.2 else 0)))
    m = len(hole)
    for r in range(3):
        for i in range(m - 1):
            a = r * m + i
            for t in ((a, a + 1, a + m + 1), (a, a + m + 1, a + m)):
                fs.append(list(t))
                ks.append(("tile" if rng.random() < .3 else "tile_d") if vs[t[0]][1] > 13 else "tile_d" if vs[t[0]][1] > 6 else "gun_l" if rng.random() < .7 else "cloud_gd")
    p.add(vs, fs, ks)
    for k in range(12):
        a = math.pi * rng.uniform(.04, .96)
        q = rng.uniform(1.35, 2.0)
        x, y = -math.cos(a) * 11 * q, math.sin(a) * 17 * q * .9
        p.tube("gun_d", [(x, y, 1.1), (x + .3, y + 1.0, .9), (x + .1, y + 2.0, .7), (x + .5, y + 2.8, .3)], [.02, .13, .09, .02], 5, 2)
    # Shelves in the cliff round it, and snow on them.
    for k in range(18):
        a = math.pi * rng.uniform(.0, 1.0)
        q = rng.uniform(1.42, 2.7)
        x, y = -math.cos(a) * 11 * q, max(.6, math.sin(a) * 17 * q * .72)
        w_ = rng.uniform(1.6, 3.6)
        p.rock("gun_l" if y < 8 else "tile_d", (w_, rng.uniform(.7, 1.3), 1.6), (x, y, .5 - (q - 1.4) * 1.3), (0, rng.uniform(-15, 15), rng.uniform(-8, 8)), 70 + k, 13, top="white")
    for x, y, s in ((-8.6, 15.2, 1.7), (-3.0, 19.6, 1.4), (6.2, 18.0, 1.9), (10.8, 9.0, 1.2)):
        _moss(p, (x, y, 1.6), s, int(x * 5 + 90))
    return [p]


@model("dr_cave")
def _():
    """What is behind it: a hall 34 across, 30 deep (to z -30), ink blue, with pillars of dark stone."""
    p = Part("Cave", sharp=20)
    rng = random.Random(21)
    n, vs, fs, ks = 13, [], [], []
    for j, z in enumerate((-.6, -8, -16, -24, -31)):
        g = (1.0, 1.55, 1.7, 1.6, 1.2)[j]
        for i in range(n):
            a = math.pi * i / (n - 1)
            vs.append((-math.cos(a) * 11.0 * g + rng.uniform(-.7, .7), math.sin(a) ** .75 * 19.5 * (.9 + g * .12) + (rng.uniform(-.8, .8) if 0 < i < n - 1 else 0), z))
    for j in range(4):
        for i in range(n - 1):
            a = j * n + i
            fs.append([a, a + n, a + n + 1, a + 1][::-1])
            ks.append("night_d" if (i + j) % 3 else "gun_d")
    fs.append([4 * n + i for i in range(n)])
    ks.append("gun_d")
    p.add(vs, fs, ks)
    p.add([(-20, 0, 0), (20, 0, 0), (20, 0, -31), (-20, 0, -31)], [[0, 1, 2, 3]], "gun_d")
    for x, z, h in ((-12, -20, 22), (-6, -28, 22), (7, -29, 22), (13, -21, 22)):
        p.lathe("gun_d", [(2.2, 0), (1.1, 2.5), (.8, 9), (1.2, 15), (2.6, h)], 8, (x, 0, z))
    return [p]


def _coin(p, at, rng):
    p.disc("gold_l" if rng.random() < .4 else "gold", rng.uniform(.16, .26), .05, at, (rng.uniform(-70, 70), rng.uniform(0, 360), rng.uniform(-30, 30)), 9, .012)


@model("dr_gold")
def _():
    """A hill of it: 11 across, 2.6 high."""
    p = Part("Gold", sharp=30)
    rng = random.Random(6)
    prof = [(5.5, -.1), (5.1, .35), (3.9, 1.1), (2.6, 1.9), (1.3, 2.45), (0, 2.6)]
    p.lathe("gold", prof, 22, wave=.07, waves=5, keys=["gold_d", "gold", "gold", "gold_l", "gold_l"])
    for k in range(70):
        a, r = rng.uniform(0, math.tau), 5.4 * math.sqrt(rng.random())
        y = 2.6 * (1 - (r / 5.5) ** 1.5) + .06
        _coin(p, (math.sin(a) * r, y, math.cos(a) * r), rng)
    for k, (key, d) in enumerate((("red", "red_d"), ("teal", "teal_d"), ("violet_l", "violet"), ("blue", "blue_d"))):
        a = 1.3 + 1.6 * k
        p.lathe(key, [(0, -.28), (.30, 0), (.22, .16), (0, .17)], 6, (math.sin(a) * 3.6, 1.45, math.cos(a) * 3.6), (30, k * 70, 20))
    # What is half sunk in it: chests, cups, crowns.
    for a, r, turn in ((.3, 4.3, 20), (2.5, 4.0, -35), (4.4, 4.4, 50)):
        x, z = math.sin(a) * r, math.cos(a) * r
        y = 2.6 * (1 - (r / 5.5) ** 1.5)
        p.box("wood_d", (1.25, .72, .80), (x, y + .30, z), (-10, turn, 8), .04)
        p.box("wood", (1.29, .30, .84), (x, y + .78, z), (-10, turn, 8), .10)
        p.box("gold_d", (.20, .98, .90), (x, y + .46, z), (-10, turn, 8), .03)
    for a, r, tip in ((1.1, 3.0, 25), (3.4, 3.3, -30), (5.4, 2.6, 15)):
        x, z = math.sin(a) * r, math.cos(a) * r
        y = 2.6 * (1 - (r / 5.5) ** 1.5)
        p.lathe("gold_l", [(.26, 0), (.07, .10), (.07, .38), (.30, .58), (.36, .98), (.29, .96), (.05, .60)], 12, (x, y, z), (tip, 0, tip * .6))
    for a, r, tip in ((1.9, 3.6, -20), (0.0, 2.2, 12), (3.9, 2.0, -14)):
        x, z = math.sin(a) * r, math.cos(a) * r
        y = 2.6 * (1 - (r / 5.5) ** 1.5) + .10
        p.lathe("sun_d", [(.42, 0), (.46, .26), (.40, .26), (.37, 0)], 14, (x, y, z), (tip, 0, tip * .5))
        for q in range(7):
            b = math.tau * q / 7
            p.ball("red" if q % 2 else "gold_l", .10, (x + math.sin(b) * .45, y + .36, z + math.cos(b) * .45), (0, 0, 0), 7, 5)
    for k in range(11):
        a = .5 + .11 * k
        p.ball("pearl", .11, (math.sin(a) * 4.4, .92 + .12 * math.sin(k * .7), math.cos(a) * 4.4), (0, 0, 0), 8, 5)
    return [p]


@model("dr_pillow")
def _():
    """What he lies on: as big as a room, soft, new, and there is a sun on it. 7.4 across, 5 deep, 1.5 high."""
    p = Part("Pillow", sharp=60)
    vs, fs, n = [], [], 18
    for s in (1, -1):
        for j in range(n + 1):
            for i in range(n + 1):
                u, v = 2 * i / n - 1, 2 * j / n - 1
                h = max(0.0, (1 - u ** 4) * (1 - v ** 4)) ** .5
                pull = 1 - .10 * (1 - abs(u)) * abs(v) ** 3
                pull2 = 1 - .08 * (1 - abs(v)) * abs(u) ** 3
                vs.append((u * 3.7 * pull2, .75 + s * .75 * h, v * 2.5 * pull))
    m = (n + 1) ** 2
    for s in (0, 1):
        for j in range(n):
            for i in range(n):
                a = s * m + j * (n + 1) + i
                q = [a, a + n + 1, a + n + 2, a + 1]
                fs.append(q if s == 0 else q[::-1])
    p.add(vs, fs, "cream")
    rim = [(-3.7, -2.5), (0, -2.26), (3.7, -2.5), (3.42, 0), (3.7, 2.5), (0, 2.26), (-3.7, 2.5), (-3.42, 0)]
    p.tube("sun_d", [(x, .75, z) for x, z in rim], .13, 7, 5, 1.0, True)
    top = lambda x, z: .75 + .75 * max(0.0, (1 - (x / 3.7) ** 4) * (1 - (z / 2.5) ** 4)) ** .5
    # The sun on it: rays, a face with its eyes shut.
    for k in range(12):
        a = math.tau * k / 12
        q = [(1.28, -.16), (1.28, .16), (1.86, 0)]
        P = []
        for r, w in q:
            x, z = math.sin(a) * r + math.cos(a) * w, math.cos(a) * r - math.sin(a) * w
            P.append((x, top(x, z) + .03, z))
        n = (Vector(P[1]) - Vector(P[0])).cross(Vector(P[2]) - Vector(P[0]))
        p.add(P, [[0, 1, 2] if n.y > 0 else [2, 1, 0]], "sun_d")
    vs, fs = [(0, top(0, 0) + .05, 0)], []
    for j, r in enumerate((.6, 1.16)):
        for i in range(24):
            a = math.tau * i / 24
            vs.append((math.sin(a) * r, top(math.sin(a) * r, math.cos(a) * r) + .05, math.cos(a) * r))
    for i in range(24):
        k = (i + 1) % 24
        fs.append([0, 1 + i, 1 + k])
        fs.append([1 + i, 25 + i, 25 + k, 1 + k])
    p.add(vs, fs, "sun")
    for s in (-1, 1):
        p.tube("mahog", [(s * .62, top(.6, .1) + .09, -.22), (s * .42, top(.4, 0) + .09, -.06), (s * .22, top(.2, .1) + .09, -.22)], .045, 6, 3)
    p.tube("mahog", [(-.46, top(.4, .4) + .09, .34), (0, top(0, .6) + .09, .60), (.46, top(.4, .4) + .09, .34)], .05, 6, 4)
    return [p]


@model("dr_scale")
def _():
    """One of his, as tall as a door, stuck in the grass by its point."""
    p = Part("Scale", sharp=40)
    pts = [(0, 0), (.52, .5), (.88, 1.2), (.86, 1.8), (.48, 2.2), (0, 2.34), (-.48, 2.2), (-.86, 1.8), (-.88, 1.2), (-.52, .5)]
    p.plate("mesa_d", pts, .20, (0, -.25, 0), (-9, 0, 5), .07)
    p.plate("brick", pts, .20, (0, .02, .06), (-9, 0, 5), .07, .90)
    for k in range(3):
        p.tube("rose", [(-.40 + .06 * k, .85 + .38 * k, .06 - .16 * (.85 + .38 * k)), (0, .72 + .38 * k, .10 - .16 * (.72 + .38 * k)), (.40 - .06 * k, .85 + .38 * k, .06 - .16 * (.85 + .38 * k))], [.015, .04, .015], 5, 3)
    p.ball("soil", (.75, .16, .5), (0, .02, 0), (0, 0, 0), 12, 5)
    return [p]


@model("dr_present")
def _():
    """What Pinkie has on: a present, its bow, and a rubber chicken by the neck. Its middle at the origin, her front to +z."""
    p = Part("Present", sharp=30)
    p.box("mint_d", (.62, .56, .74), (0, 0, 0), (0, 0, 0), .05)
    for x in (-.2, 0, .2):
        p.box("gold_l", (.05, .575, .755), (x, 0, 0), (0, 0, 0), .01)
    for s in (-1, 1):
        p.ball("orange", (.19, .13, .09), (s * .17, .33, .30), (0, 0, s * 24), 12, 7)
        p.ball("gold_l", (.05, .05, .02), (s * .19, .36, .385), (0, 0, 0), 8, 5)
    p.ball("orange_d", .075, (0, .31, .33), (0, 0, 0), 9, 6)
    return [p]


@model("dr_chicken")
def _():
    """Rubber. 0.7 long, hung by its neck at the origin."""
    p = Part("Chicken", sharp=60)
    p.tube("sun", [(0, .05, 0), (.02, -.14, 0), (0, -.28, .02), (0, -.46, .02), (0, -.60, 0)], [.05, .05, .11, .13, .05], 10, 4)
    p.ball("sun", (.075, .085, .08), (0, .09, .02), (0, 0, 0), 10, 7)
    p.tube("orange", [(0, .08, .08), (0, .06, .17)], [.035, .008], 7, 2)
    for k in range(3):
        p.ball("red", (.02, .04, .03), (0, .17, .05 - .045 * k), (0, 0, 0), 7, 5)
    for s in (-1, 1):
        p.ball("black", .016, (s * .05, .11, .075), (0, 0, 0), 6, 4)
        p.tube("orange", [(s * .05, -.56, 0), (s * .08, -.74, .01), (s * .10, -.76, .08)], .016, 5, 2)
        p.tube("sun_d", [(s * .10, -.32, .02), (s * .20, -.42, .03), (s * .17, -.52, .04)], [.05, .05, .01], 6, 2)
    return [p]


@model("dr_map")
def _():
    """Her map: the way up in red, a mountain, and on its top the picture of a dragon, asleep. 1.2 across, its face to +z."""
    p = Part("Map", sharp=30)
    p.box("paper_d", (1.24, .86, .02), (0, 0, 0), (0, 0, 0), .005)
    p.box("paper", (1.16, .78, .03), (0, 0, 0), (0, 0, 0), .005)
    p.plate("tile_d", [(-.12, -.30), (.52, -.30), (.24, .22), (.16, .18)], .012, (0, 0, .018), (0, 0, 0), .003)
    p.plate("brick", [(.10, .20), (.32, .20), (.34, .29), (.24, .33), (.14, .28)], .012, (0, 0, .024), (0, 0, 0), .003)
    pts = [(-.48, -.22), (-.30, -.10), (-.18, -.20), (0, -.12), (.10, -.18), (.22, -.02), (.14, .06), (.20, .15)]
    for a, b in zip(pts, pts[1:]):
        p.beam("red", (*a, .034), (*b, .034), .022, .008, .001)
    for x, y in ((-.42, .20), (-.30, .26), (-.40, .30)):
        p.ring("gun_l", .05, .012, (x, y, .02), (90, 0, 0), 10, 5)
    return [p]


@model("dr_stack")
def _():
    """One of those thin crooked heaps of stone, 9 high."""
    p = Part("Stack", sharp=22)
    y = 0.0
    for k in range(6):
        h = 2.0 - .16 * k
        p.rock("tile_d", (2.9 - .36 * k, h, 2.5 - .3 * k), (.35 * math.sin(k * 1.9), y + h * .42, .2 * math.cos(k * 2.3)), (0, 47 * k, 5 * math.sin(k)), 40 + k, 13, top="tile")
        y += h * .80
    _moss(p, (.4, y - 1.6, .5), .9, 5)
    return [p]


@model("dr_below")
def _():
    """What lies under it all: the valley, a long way down. 500 across, flat; its middle at the origin."""
    p = Part("Below", sharp=16)
    rng = random.Random(4)
    p.disc("olive_d", 250, .5, (0, -.3, 0), (0, 0, 0), 40, .1)
    for k in range(26):
        a, r = rng.uniform(0, math.tau), 225 * math.sqrt(rng.random())
        p.ball(("leaf_d", "olive_d", "pine", "leaf_d")[k % 4], (rng.uniform(14, 38), rng.uniform(1.0, 6.0), rng.uniform(12, 30)), (math.sin(a) * r, 0, math.cos(a) * r), (0, rng.uniform(0, 180), 0), 14, 6)
    pts = [(-240, 1.6, 40), (-120, 6.0, 10), (-40, 6.0, 52), (50, 6.0, 20), (130, 6.0, 66), (235, 1.6, 40)]
    p.tube("water_l", pts, [7, 6, 7, 6, 8, 9], 6, 6, .12)
    for k in range(46):
        a, r = rng.uniform(0, math.tau), 26 * math.sqrt(rng.random())
        x, z = 20 + math.sin(a) * r, -26 + math.cos(a) * r
        p.box("cream", (3.2, 2.4, 2.6), (x, 6.4, z), (0, k * 37, 0), .1)
        p.lathe("sun_d" if k % 3 else "red", [(2.6, 0), (0, 2.4)], 4, (x, 7.6, z), (0, k * 37 + 45, 0))
    for k in range(120):
        a, r = rng.uniform(0, math.tau), 200 * math.sqrt(rng.random())
        p.lathe("pine" if k % 2 else "pine_d", [(2.4, 0), (0, 7.5)], 5, (math.sin(a) * r, 2.5, math.cos(a) * r))
    return [p]


@model("dr_far")
def _():
    """Other mountains: pale, flat, sharp. 60 across."""
    p = Part("Far", sharp=16)
    for k, (x, w, h, z) in enumerate(((-20, 22, 34, 0), (2, 16, 52, -4), (16, 20, 30, 1), (27, 14, 22, 3))):
        p.lathe("tile", [(w * .5, 0), (w * .36, h * .3), (w * .2, h * .62), (w * .08, h * .9), (0, h)], 7, (x, 0, z), (0, k * 31, 0), keys=["tile_d", "tile_d", "tile_l", "pearl"])
    return [p]
