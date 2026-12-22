"""The jobs on the heist board (game/world/job_*.gd). Run by build_game_props.py, in its namespace."""

# Maud's tunnel (game/world/job_hole.gd): one cell, and the wall at its end with three stopped holes.
CELL_L, HALF, HIGH = 5.2, 3.15, 3.7
HOLES, HOLE_W, HOLE_H = (-1.95, 0.0, 1.95), .74, 1.45


def _shell(p, rng, z0, z1, rows, n=11, half=HALF, high=HIGH):
    vs, fs, ks = [], [], []
    for i in range(rows + 1):
        z = z0 + (z1 - z0) * i / rows
        for k in range(n):
            a = math.pi * k / (n - 1)
            # The ends meet the next cell's, so only the middle wobbles.
            r = 1 + (.075 * math.sin(k * 2.3 + i * 1.7) if 0 < i < rows else 0)
            x, y = math.cos(a), math.sin(a)
            vs.append(Vector((x * half * r, (y ** .62 if y > 1e-6 else 0) * high * r - .03, z)))
    for i in range(rows):
        for k in range(n - 1):
            a = i * n + k
            f = [a, a + 1, a + n + 1, a + n]
            nrm = (vs[f[1]] - vs[f[0]]).cross(vs[f[3]] - vs[f[0]])
            mid = sum((vs[j] for j in f), Vector()) / 4
            if nrm.dot(Vector((0, 1.4, mid.z)) - mid) < 0:
                f.reverse()
            fs.append(f)
            ks.append("soil_d" if (i * 5 + k * 3) % 7 else "soil")
    p.add(vs, fs, ks)


@model("dig_cell")
def _():
    """One length of the tunnel, z 0 to 5.2, 6.3 wide, 3.7 high, a pit prop at the start of it."""
    rng = random.Random(4)
    s, f, w = Part("Shell", sharp=30), Part("Floor", sharp=30), Part("Prop", sharp=40)
    _shell(s, rng, 0, CELL_L, 5)
    vs, fs, ks = [], [], []
    nx, nz = 9, 7
    for j in range(nz):
        for i in range(nx):
            edge = i in (0, nx - 1)
            y = .28 if edge else (.05 * math.sin(i * 2.1 + j * 1.3) if 0 < j < nz - 1 else 0)
            vs.append((-HALF * 1.02 + 2 * HALF * 1.02 * i / (nx - 1), y, CELL_L * j / (nz - 1)))
    for j in range(nz - 1):
        for i in range(nx - 1):
            a = j * nx + i
            fs.append([a, a + nx, a + nx + 1, a + 1])
            ks.append("soil" if (i + 2 * j) % 5 else "soil_l")
    f.add(vs, fs, ks)
    for k in range(16):
        side = rng.choice((-1, 1))
        q = rng.uniform(.14, .42)
        f.rock(rng.choice(("stone_d", "stone_dd", "soil_l")), (q, q * .7, q), (side * rng.uniform(2.3, 2.85), .1, rng.uniform(.5, CELL_L - .7)),
               (0, rng.uniform(0, 360), 0), k + 3, 10)
    for x in (-2.72, 2.72):
        w.beam("wood_d", (x, -.05, .5), (x * .95, 3.0, .5), .24, .24)
    w.beam("wood", (-2.95, 3.02, .5), (2.95, 3.08, .5), .26, .28)
    for x in (-1, 1):
        w.beam("wood_dd", (x * 2.62, 2.35, .5), (x * 2.0, 3.0, .5), .13, .13)
    for k in range(5):
        x = rng.uniform(-2.2, 2.2)
        w.tube("bark_d", [(x, 3.65, 1.3 + k * .7), (x + .1, 3.2, 1.35 + k * .7), (x - .05, 2.85 - rng.uniform(0, .3), 1.3 + k * .7)], .03, 5, 2)
    return [s, f, w]


@model("dig_wall")
def _():
    """The end of a length: earth with three arched holes at x -1.95, 0, 1.95, 1.48 wide and 2.2 high.
    Faces -z (the way you come), .7 thick."""
    p = Part("Wall", sharp=35)
    o = [(-3.5, 0)]
    for x in HOLES:
        o.append((x - HOLE_W, 0))
        for k in range(7):
            a = math.pi - math.pi * k / 6
            o.append((x + math.cos(a) * HOLE_W, HOLE_H + math.sin(a) * HOLE_W))
        o.append((x + HOLE_W, 0))
    o += [(3.5, 0), (3.5, 3.9), (-3.5, 3.9)]
    p.plate("soil", o, .7, bevel=.12)
    rng = random.Random(9)
    for k in range(26):
        x, y = rng.uniform(-3, 3), rng.uniform(.2, 3.5)
        if any(abs(x - h) < HOLE_W + .2 and y < HOLE_H + HOLE_W + .2 for h in HOLES):
            continue
        q = rng.uniform(.2, .5)
        for z in (-.34, .34):
            p.rock(rng.choice(("stone_d", "soil_l", "soil_d", "stone_dd")), (q, q * .75, .22), (x, y, z), (0, 0, rng.uniform(0, 90)), k + 1, 10)
    return [p]

for n, seed in (("a", 21), ("b", 34), ("c", 55)):
    def plug(seed=seed):
        """What stops a hole: one big stone, foot at the origin."""
        p = Part("Plug", sharp=28)
        p.rock("tint_d", (1.62, 2.5, 1.0), (0, 1.02, 0), (0, seed * 7, 0), seed, 20, "tint", bevel=.05)
        p.rock("tint", (.7, .6, .5), (.3 if seed % 2 else -.32, .28, -.36), (0, seed, 0), seed + 2, 12, "tint_l", bevel=.05)
        return [p]
    model("dig_plug_" + n)(plug)


@model("dig_chip")
def _():
    """A piece of one."""
    p = Part("Chip", sharp=28)
    p.rock("tint_d", (.42, .34, .36), (0, 0, 0), (0, 0, 0), 6, 10, "tint")
    return [p]


@model("dig_mouth")
def _():
    """Maud's hole, seen from the lawn: a black round with the dug earth heaped round it, a ladder's top."""
    p = Part("Mouth", sharp=35)
    p.disc("black", .95, .03, (0, .03, 0), seg=20)
    rng = random.Random(12)
    for k in range(15):
        a = math.tau * k / 15
        if k in (3, 4):
            continue
        q = rng.uniform(.42, .72)
        p.rock(rng.choice(("soil", "soil_d", "soil_l", "soil")), (q, q * .7, q), (math.cos(a) * 1.16, .1, math.sin(a) * 1.16), (0, k * 40, 0), k + 5, 12)
    for k in range(4):
        q = .55 - k * .08
        p.rock("soil" if k % 2 else "soil_d", (q * 2.0, q * 1.6, q * 1.8), (-1.9 - .12 * k, .12 + k * .16, .3 - k * .1), (0, k * 70, 0), k + 40, 14)
    for x in (-.26, .26):
        p.beam("wood", (x, -.2, .74), (x, 1.0, 1.0), .08, .08)
    for y in (.3, .62, .92):
        p.beam("wood_l", (-.3, y, .85 + y * .15), (.3, y, .85 + y * .15), .06, .06)
    return [p]


@model("dig_ladder")
def _():
    """Up and out: 3.8 high, leaning on -z, foot at the origin."""
    p = Part("Ladder", sharp=40)
    for x in (-.34, .34):
        p.beam("wood", (x, 0, .35), (x, 3.9, -.12), .1, .1)
    for k in range(9):
        y = .35 + k * .42
        p.beam("wood_l", (-.4, y, .35 - y * .12), (.4, y, .35 - y * .12), .075, .075)
    return [p]


@model("dig_tally")
def _():
    """Scratched in the earth by somepony who was here first: nineteen days. .9 wide, faces -z."""
    p = Part("Tally", sharp=60)
    n = 0
    for row in range(2):
        for g in range(2):
            x0, y0 = .42 - g * .46, .16 - row * .32
            for k in range(5):
                n += 1
                if n > 19:
                    break
                if k < 4:
                    p.beam("sand", (x0 - k * .075, y0 - .1, -.01), (x0 - k * .075 - .012, y0 + .1, -.01), .02, .014, .004)
                else:
                    p.beam("sand", (x0 + .05, y0 - .07, -.014), (x0 - .28, y0 + .07, -.014), .02, .014, .004)
    return [p]
