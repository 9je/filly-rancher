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


@model("big_stamp")
def _():
    """A postage stamp as big as a saucer, .46 by .54, lying flat, picture up: a heart, and Derpy's bubbles.
    It glows a little, so you can find whoever it is on."""
    p = Part("Stamp", sharp=60)
    o = []
    for (x0, y0), (x1, y1), n in (((-.23, -.27), (.23, -.27), 8), ((.23, -.27), (.23, .27), 9), ((.23, .27), (-.23, .27), 8), ((-.23, .27), (-.23, -.27), 9)):
        nx, ny = (y0 - y1), (x1 - x0)
        l = math.hypot(nx, ny)
        for i in range(n):
            for f, d in ((0, 0), (.35, 0), (.5, .018), (.65, .018)):
                t = (i + f) / n
                o.append((x0 + (x1 - x0) * t + nx / l * d, y0 + (y1 - y0) * t + ny / l * d))
    M = xf((0, .012, 0), (-90, 0, 0))
    p.plate("white", o, .012, M=M, bevel=.002)
    p.plate("tint", [(-.18, -.22), (.18, -.22), (.18, .22), (-.18, .22)], .016, M=M, bevel=.002)
    p.plate("pink", heart_pts(.1), .022, M=M @ xf((0, -.02, 0)), bevel=.003)
    for x, y, r in ((-.1, .14, .035), (.02, .17, .025), (.11, .13, .03)):
        p.plate("sky", disc(r), .021, M=M @ xf((x, y, 0)), bevel=.002)
    return [p]


@model("cake_slab")
def _():
    """One slice of a very long cake layer: .2 wide (x), 1.3 deep, .5 high, origin at the bottom middle.
    Sponge with a line of jam, frosting on top that runs down front and back. Slices set side by side are
    one cake; a cut end shows the sponge."""
    p = Part("Slab", sharp=50)
    p.box("straw", (.2, .2, 1.24), at=(0, .1, 0), bevel=0)
    p.box("red", (.2, .05, 1.255), at=(0, .215, 0), bevel=0)
    p.box("straw", (.2, .17, 1.24), at=(0, .325, 0), bevel=0)
    # The frosting: a rounded loaf across the depth.
    prof = [(-.65, .33), (-.68, .4), (-.66, .47), (-.59, .515), (0, .53), (.59, .515), (.66, .47), (.68, .4), (.65, .33)]
    v = [(x, y, z) for x in (-.1, .1) for z, y in prof]
    n = len(prof)
    f = [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)] + [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n)), (0, n, 2 * n - 1, n - 1)]
    p.add(v, f, "tint")
    for z, l in ((.655, .2), (-.655, .14)):
        p.ball("tint", (.062, l * .8, .045), at=(0, .36, z), seg=10, rings=8)
    return [p]


@model("cake_stand")
def _():
    """What the cake stands on: a long round-ended board on a red and white cart, 4.0 wide, top at .8."""
    p = Part("Stand", sharp=50)
    p.box("white", (4.0, .09, 1.7), at=(0, .755, 0), bevel=.03)
    p.box("red", (4.06, .05, 1.76), at=(0, .69, 0), bevel=.02)
    for i in range(10):
        x = -1.71 + .38 * i
        p.box("red" if i % 2 else "white", (.38, .42, .04), at=(x, .46, .8), bevel=.01)
        p.box("red" if i % 2 else "white", (.38, .42, .04), at=(x, .46, -.8), bevel=.01)
        for s in (1, -1):
            p.ball("red" if i % 2 else "white", (.19, .1, .02), at=(x, .25, .8 * s), seg=12, rings=6)
    for x in (-1.6, 1.6):
        for z in (-.62, .62):
            p.disc("wood_d", .24, .08, at=(x, .24, z), rot=(90, 0, 0), seg=18, bevel=.02)
            p.disc("gold", .07, .11, at=(x, .24, z), rot=(90, 0, 0), seg=12, bevel=.01)
    return [p]


@model("cake_cherry")
def _():
    """The top of it: a swirl of cream, a cherry as big as your head, .6 high."""
    p = Part("Cherry", sharp=60)
    p.lathe("white", [(0, 0), (.34, 0), (.38, .07), (.3, .14), (.31, .19), (.21, .25), (.21, .29), (.1, .33), (0, .34)], 16, wave=.05, waves=6)
    p.ball("red", (.2, .19, .2), at=(0, .46, 0), seg=16, rings=10)
    p.ball("white", (.035, .05, .02), at=(-.08, .55, .15), seg=8, rings=6)
    p.tube("leaf_d", [(0, .63, 0), (.03, .78, .02), (.12, .92, 0)], .016, 6, 3)
    return [p]


@model("sprinkle_jar")
def _():
    """A shaker of sprinkles, .34 high, a smiling sun on the label. What is in it is tinted."""
    p = Part("Jar", sharp=50)
    p.lathe("tint", [(0, 0), (.1, 0), (.115, .02), (.115, .2), (.1, .23), (0, .23)], 16)
    p.lathe("gold", [(0, .23), (.095, .23), (.1, .25), (.1, .29), (.07, .33), (0, .34)], 16)
    for i in range(6):
        a = math.tau * i / 6
        p.disc("wood_d", .01, .01, at=(.045 * math.cos(a), .335, .045 * math.sin(a)), seg=6, bevel=0)
    p.box("white", (.13, .13, .02), at=(0, .11, .108), bevel=.008)
    p.disc("gold", .034, .012, at=(0, .11, .12), rot=(90, 0, 0), seg=14, bevel=.002)
    for i in range(8):
        a = math.tau * i / 8
        p.box("gold", (.012, .02, .008), at=(.047 * math.cos(a), .11 + .047 * math.sin(a), .12), rot=(0, 0, math.degrees(a) - 90), bevel=0)
    for x in (-.012, .012):
        p.ball("wood_d", (.004, .006, .004), at=(x, .117, .127), seg=6, rings=4)
    p.tube("wood_d", [(-.015, .103, .127), (0, .096, .127), (.015, .103, .127)], .003, 5, 3)
    return [p]


@model("cello_brick")
def _():
    """One brick of the wall, .62 by .34, .2 thick, its face at z = 0 looking +z, the middle at the origin."""
    p = Part("Brick", sharp=50)
    p.box("tint", (.6, .32, .2), at=(0, 0, -.1), bevel=.035)
    p.box("tint_l", (.44, .035, .012), at=(-.03, .1, .001), bevel=.004)
    return [p]


@model("cello_gap")
def _():
    """What is behind the bricks: the dark, 1.98 by 1.5, and the torn plaster round it. Face at z = 0."""
    p = Part("Gap", sharp=50)
    p.box("wood_d", (1.94, 1.46, .02), at=(0, 0, .012), bevel=0)
    rng = random.Random(11)
    n = 34
    for i in range(n):
        a = math.tau * i / n
        c, s = math.cos(a), math.sin(a)
        k = 1.0 / max(abs(c) / 1.02, abs(s) / .78)
        p.box("white", (.2 + .08 * rng.random(), .15 + .06 * rng.random(), .07), at=(c * k, s * k, .03), rot=(0, 0, math.degrees(a) + rng.uniform(-14, 14)), bevel=.02)
    return [p]


@model("applause_sign")
def _():
    """A lit sign on two chains, 1.5 wide: two hooves clapping. The face is tinted. Origin at its middle."""
    p = Part("Sign", sharp=50)
    p.box("wood_d", (1.6, .74, .14), bevel=.04)
    p.box("tint", (1.44, .58, .03), at=(0, 0, .075), bevel=.02)
    for x, r in ((-.17, -18), (.17, 18)):
        p.box("white", (.2, .3, .03), at=(x, -.03, .1), rot=(0, 0, r), bevel=.05)
        p.box("wood_d", (.21, .07, .032), at=(x + .05 * (1 if x > 0 else -1), -.17, .1), rot=(0, 0, r), bevel=.02)
    for x, y, r in ((0, .22, 0), (-.13, .2, 30), (.13, .2, -30)):
        p.box("white", (.035, .11, .03), at=(x, y, .1), rot=(0, 0, r), bevel=.01)
    for x in (-.6, .6):
        p.beam("wood_d", (x, .36, 0), (x, 1.9, 0), .035)
    return [p]


@model("roof_vent")
def _():
    """A fat brass vent for a roof, 1.6 across, 1.3 high, open on top with a rim; dark inside, so what comes up it
    shows. Origin at the foot."""
    p = Part("Vent", sharp=50)
    p.lathe("gold", [(.95, 0), (.95, .1), (.74, .16), (.72, 1.0), (.84, 1.08), (.88, 1.2), (.82, 1.3), (.7, 1.28), (.66, 1.1), (.64, .3)], 24)
    p.disc("wood_d", .66, .04, at=(0, .3, 0), seg=24, bevel=0)
    for i in range(10):
        a = math.tau * i / 10
        p.ball("gold", (.045, .045, .045), at=(.9 * math.cos(a), .1, .9 * math.sin(a)), seg=8, rings=6)
    for i in range(3):
        p.box("red", (.03, .3, .3), at=(.735, .55, 0), rot=(0, 120 * i, 0), bevel=.01) if i == 0 else None
    return [p]


@model("lookout_basket")
def _():
    """A wicker basket for one lookout, 1.5 across, .95 high, a rope to each side up to (0, 3.2, 0). Origin at its foot."""
    p = Part("Basket", sharp=50)
    p.weave("straw", "straw_d", .6, .74, .85, rows=6, cols=20)
    p.disc("wood_d", .6, .06, at=(0, .03, 0), seg=20, bevel=.01)
    p.ring("red", .74, .06, at=(0, .88, 0), seg=24, rs=6)
    for i in range(4):
        a = math.tau * (i + .5) / 4
        p.beam("straw_d", (.72 * math.cos(a), .88, .72 * math.sin(a)), (.3 * math.cos(a), 3.2, .3 * math.sin(a)), .035)
    return [p]


@model("lone_feather")
def _():
    """One wing feather, .5 long, lying along +x, flat; tinted."""
    p = Part("Feather", sharp=60)
    p.leaf("tint", .46, .13, at=(.05, 0, 0), rot=(0, 90, 0), bend=.2, fold=.15)
    p.tube("white", [(-.05, 0, 0), (.1, .008, 0), (.3, .02, 0)], .007, 5, 3)
    return [p]


@model("puff")
def _():
    """A round puff of dust or warm air, about 1 across, its middle at the origin; tinted."""
    p = Part("Puff", sharp=80)
    p.puffs("tint", [((0, 0, 0), .36), ((.26, .04, .08), .24), ((-.24, .08, -.05), .26), ((.04, .24, 0), .25), ((-.05, -.18, .14), .24), ((.02, .02, -.26), .24)], seg=12, rings=8)
    return [p]
