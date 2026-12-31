"""Twilight's slumber party (game/world/home_slumber.gd). Run by build_game_props.py, in its namespace.
Looked at: mlp.fandom.com "Look Before You Sleep/Gallery" 73, 74, 88 to 104, 118, 191 to 211, 238, 257 to 275."""


@model("sl_book")
def _():
    """Slumber 101, open on a low stand: brown boards with gold bands, a pillow on a sky-blue badge on its outside, a page of things to do
    with five boxes. Tick0 to Tick4 are parts of their own. It is read from +z."""
    p = Part("Book", sharp=45)
    for sx in (-1, 1):
        p.beam("wood_d", (sx * .3, 0, .22), (sx * .1, .62, -.1), .07)
        p.beam("wood_d", (sx * .3, 0, -.3), (sx * .1, .62, 0), .07)
    p.box("wood", (.95, .05, .1), (0, .56, .24), (-52, 0, 0), bevel=.012)
    T = xf((0, .78, .02), (-52 + 90, 0, 0))
    for sx in (-1, 1):
        M = T @ xf((sx * .25, 0, 0), (0, 0, 0))
        p.plate("mahog", round_rect(.52, .7, .03), .045, bevel=.008, M=M)
        p.plate("paper_d", round_rect(.47, .64, .02), .05, bevel=.006, M=M @ xf((0, 0, .035)))
        p.plate("paper", round_rect(.45, .62, .02), .03, bevel=.006, M=M @ xf((0, 0, .06)))
        for y in (-.27, .27):
            p.plate("gold", round_rect(.525, .035, .008), .056, bevel=.004, M=M @ xf((0, y, 0)))
    # Outside, on the back board: the badge, and the pillow on it.
    B = T @ xf((-.25, 0, -.026), (0, 180, 0))
    p.plate("sky", round_rect(.27, .27, .13), .012, bevel=.004, M=B)
    p.plate("white", round_rect(.19, .13, .04), .03, bevel=.012, M=B @ xf((0, 0, .006)))
    # Left page: a picture of three in a row in bed. Right: the list.
    L = T @ xf((-.25, 0, .078))
    p.plate("violet_l", round_rect(.32, .2, .02), .006, bevel=.002, M=L @ xf((0, .13, 0)))
    for k, c in enumerate(("pink", "gold", "white")):
        p.plate(c, round_rect(.075, .09, .035), .012, bevel=.003, M=L @ xf((-.095 + .095 * k, .15, .002)))
    p.plate("blue", round_rect(.3, .08, .01), .014, bevel=.003, M=L @ xf((0, .08, .002)))
    for k in range(4):
        p.plate("stone", round_rect(.33 - .05 * (k % 2), .014, .004), .004, bevel=.001, M=L @ xf((0, -.05 - .055 * k, 0)))
    R = T @ xf((.25, 0, .078))
    ticks = []
    for k in range(5):
        y = .235 - .115 * k
        p.plate("black_l", round_rect(.064, .064, .008), .004, bevel=.001, M=R @ xf((-.15, y, 0)))
        p.plate("paper", round_rect(.046, .046, .006), .006, bevel=.001, M=R @ xf((-.15, y, 0)))
        p.plate("stone_d", round_rect(.24 - .03 * (k % 3), .02, .006), .004, bevel=.001, M=R @ xf((.045 - .015 * (k % 3), y, 0)))
        t = Part("Tick%d" % k)
        t.beam("red", (R @ Vector((-.178, y + .004, .008)))[:], (R @ Vector((-.152, y - .026, .008)))[:], .018, .008, bevel=.003)
        t.beam("red", (R @ Vector((-.154, y - .028, .008)))[:], (R @ Vector((-.1, y + .055, .008)))[:], .018, .008, bevel=.003)
        ticks.append(t)
    return [p] + ticks


@model("sl_quill")
def _():
    """A red feather, .5 long, its point at 0 and the feather up."""
    p = Part("Quill")
    p.tube("cream", [(0, 0, 0), (.01, .16, 0), (.03, .3, 0)], [.004, .011, .009], 6)
    p.leaf("red", .4, .13, (.01, .13, 0), (-90, 0, -6), bend=.18, fold=.3)
    p.leaf("red_d", .3, .07, (.012, .14, .006), (-90, 0, -8), bend=.18, fold=.3)
    return [p]


@model("sl_bowl")
def _():
    """A red bowl of green mud, .5 across."""
    p = Part("Bowl", sharp=60)
    p.lathe("red", [(.0, .0), (.1, .0), (.12, .03), (.22, .11), (.26, .2), (.235, .2), (.2, .13), (.0, .1)], 20)
    p.ball("mint", (.225, .06, .225), (0, .165, 0), seg=18, rings=8)
    p.ball("mint", (.08, .05, .07), (.06, .21, .03), seg=10, rings=6)
    p.ball("mint_d", (.03, .015, .03), (-.09, .222, -.05), seg=8, rings=5)
    p.tube("wood_l", [(.05, .19, .02), (.2, .36, .08), (.27, .43, .1)], .016, 7)
    return [p]


@model("sl_slice")
def _():
    """A slice of cucumber, .2 across, facing +z."""
    p = Part("Slice", sharp=40)
    p.disc("leaf_d", .1, .03, (0, 0, 0), (90, 0, 0), seg=20, bevel=.006)
    p.disc("mint", .09, .034, (0, 0, 0), (90, 0, 0), seg=20, bevel=.004)
    for k in range(6):
        a = math.tau * k / 6
        p.ball("cream", (.011, .02, .004), (math.sin(a) * .045, math.cos(a) * .045, .018), (0, 0, -math.degrees(a)), seg=7, rings=4)
    return [p]


@model("sl_feather")
def _():
    """One small down feather, .16 long."""
    p = Part("Feather")
    p.leaf("white", .16, .07, (0, 0, 0), (0, 0, 0), bend=.45, fold=.2)
    return [p]


@model("sl_branch")
def _():
    """What came through Twilight's window: a limb 3.6 long along x, broken at -x, and a great dark green head of leaves at +x."""
    p = Part("Limb", sharp=50)
    p.tube("bark", [(-1.7, .2, 0), (-.9, .27, .06), (0, .34, -.04), (.9, .5, .05)], [.15, .14, .12, .08], 10)
    p.tube("bark_d", [(-.5, .3, .03), (-.3, .6, .3), (-.1, .85, .42)], [.06, .045, .02], 7)
    p.tube("bark", [(.1, .36, 0), (.35, .62, -.4), (.6, .85, -.6)], [.07, .05, .02], 7)
    for k in range(6):
        a = math.tau * k / 6
        p.beam("wood_l", (-1.66, .2 + .06 * math.sin(a), .06 * math.cos(a)), (-1.86 - .08 * (k % 3), .2 + .1 * math.sin(a), .1 * math.cos(a)), .05, .03, bevel=.006)
    q = Part("Leaves", sharp=80)
    q.puffs("pine", [((.75, .62, 0), .55), ((1.25, .72, .3), .56), ((1.3, .7, -.34), .54), ((1.7, .55, 0), .48), ((1.05, 1.08, 0), .46)])
    q.puffs("leaf_d", [((.45, .62, .42), .3), ((.62, .95, -.45), .32), ((1.55, 1.0, .1), .36), ((-.12, .9, .44), .2)])
    rng = random.Random(8)
    for k in range(26):
        a, r = rng.uniform(0, math.tau), rng.uniform(.5, .95)
        q.leaf("leaf_d" if k % 2 else "pine", .26, .13, (1.1 + math.cos(a) * r, .55 + rng.uniform(-.2, .75), math.sin(a) * r * .9),
               (rng.uniform(-40, 40), math.degrees(-a) + 90, 0), bend=.4)
    return [p, q]


# --- a bed for everypony (game/world/home_lamps.gd) ---------------------------------------------------------------------------

@model("sl_straw")
def _():
    """A nest of straw somepony has slept in: 1.9 along z, 1.45 across, low in the middle."""
    p = Part("Straw", sharp=60)
    rng = random.Random(12)
    N, R = 20, [(0, .05), (.35, .055), (.62, .13), (.82, .2), (.95, .13), (1.06, 0)]
    vs, fs, ks = [], [], []
    for a in range(N):
        t = math.tau * a / N
        w = 1 + .06 * math.sin(3 * t + 1) + .05 * math.sin(5 * t)
        for r, y in R:
            vs.append((math.sin(t) * .72 * r * w, y * (1 + .2 * math.sin(4 * t)) if r else y, math.cos(t) * .98 * r * w + .1))
    n = len(R)
    for a in range(N):
        b = (a + 1) % N
        for k in range(n - 1):
            fs.append([a * n + k, a * n + k + 1, b * n + k + 1, b * n + k])
            ks.append(["straw_d", "straw", "gold_l", "straw", "straw_d"][k])
    p.add(vs, fs, ks)
    for k in range(64):
        a, r = rng.uniform(0, math.tau), rng.uniform(.6, 1.12)
        q = Vector((math.sin(a) * .74 * r, .05 + .15 * max(0, 1 - abs(r - .82) * 3.4), math.cos(a) * r + .1))
        d = Vector((math.cos(a) + rng.uniform(-.6, .6), rng.uniform(-.05, .4), -math.sin(a) + rng.uniform(-.6, .6))).normalized()
        p.beam(["gold_l", "straw_d", "straw"][k % 3], q - d * .1, q + d * rng.uniform(.1, .24), .024, .01, 0)
    return [p]


@model("sl_blanket")
def _():
    """A quilt over a pony who lies asleep looking along -z: open to her neck and her tail, its hem on the ground. Tinted in her color."""
    p = Part("Quilt", sharp=70)
    # (Measured over thirty who lay asleep, chores_probe.gd _back(): 0.55 to 0.69 high from her shoulders to her rump, 0.30 to a side.
    # At first it stood over them like a hoop.)
    prof = [(-.25, .655), (-.1, .65), (.06, .7), (.22, .715), (.38, .665), (.52, .6), (.65, .43), (.77, .2)]
    U = 18

    def at(j, i, out=0.0):
        z, H = prof[j]
        u = -1 + 2 * i / U
        s = max(0.0, (abs(u) - .3) / .7)
        x = min(abs(u) / .3, 1) * .19 + .31 * s ** .75 + (.045 * math.sin(z * 19 + (0 if u > 0 else 2)) + .02) * s
        y = max(.035, (H - .05 * min(abs(u) / .3, 1) ** 2) * (1 - s ** 1.5))
        return (math.copysign(x + out * (s > 0), u), y + out, z + .05 * s * math.sin(u * 9))

    for out, turn in ((.018, 0), (-.006, 1)):
        vs = [at(j, i, out) for j in range(len(prof)) for i in range(U + 1)]
        fs, ks = [], []
        for j in range(len(prof) - 1):
            for i in range(U):
                a = j * (U + 1) + i
                f = [a, a + U + 1, a + U + 2, a + 1]
                fs.append(f[::-1] if turn else f)
                ks.append("tint_d" if turn else "white" if j == 0 else ["tint", "tint_l", "tint_d"][(i // 3 * 2 + (j - 1) // 2) % 3])
        p.add(vs, fs, ks)
    for j in (0, len(prof) - 1):
        p.tube("white" if j == 0 else "tint_d", [at(j, i, .008) for i in range(U + 1)], .022, 6, 1)
    return [p]


@model("sl_roof")
def _():
    """A long sheet on four poles, a beam from pole to pole, over a row of beds (nothing stands in the middle, before anypony's face): 7.6 along x, 3.4 deep, 3.05 high in front (+z) and 2.5 behind, striped, scalloped before."""
    p, c = Part("Poles", sharp=50), Part("Sheet", sharp=60)
    W, D, NX, NZ = 3.75, 1.65, 30, 6

    def lie(x, z):
        b = (z / D + 1) / 2
        k = (abs(x) % W) / W
        return 2.5 + .55 * b - .26 * math.sin(math.pi * k) * (.55 + .45 * math.sin(math.pi * b)) - .08 * math.sin(math.pi * b)

    for z in (-D, D):
        p.tube("bark", [(x, lie(x, z) - .03, z) for x in (-W, -W * .75, -W * .5, -W * .25, 0, W * .25, W * .5, W * .75, W)], .034, 6)
    for x in (-W, W):
        for z in (-D, D):
            y = lie(x, z)
            p.tube("bark", [(x, -.1, z), (x * 1.004, y * .5, z * 1.02), (x, y + .12, z)], (.055, .042), 7, 3)
            p.ring("straw_d", .055, .015, (x, y - .03, z), seg=9, rs=5)
    for t, turn in ((.012, 0), (-.012, 1)):
        for i in range(NX):
            for j in range(NZ):
                q = [(-W + 2 * W * (i + a) / NX, -D + 2 * D * (j + b) / NZ) for a, b in ((0, 0), (0, 1), (1, 1), (1, 0))]
                c.add([(x, lie(x, z) + t, z) for x, z in q], [[3, 2, 1, 0] if turn else [0, 1, 2, 3]], ("sky" if i // 3 % 2 else "cream"))
    n = 15
    for i in range(n):
        x = -W + 2 * W * (i + .5) / n
        c.plate("sky" if i % 2 else "cream", [(-.25, .02), (.25, .02), (.25, -.12), (.15, -.23), (0, -.27), (-.15, -.23), (-.25, -.12)][::-1], .02,
                (x, lie(x, D), D + .01), bevel=.004)
    c.box("pink", (.5, .014, .44), (1.6, lie(1.6, .3) + .03, .3), (8, 14, 0), bevel=0)
    return [p, c]


@model("sl_bulbs")
def _():
    """A string of little warm lights between three poles, 7.6 along x, 2.75 high."""
    p, b = Part("String", sharp=50), Part("Bulbs", sharp=60)
    W = 3.75
    for x in (-W, 0, W):
        p.tube("bark", [(x, -.1, 0), (x, 2.8, 0)], (.045, .034), 7, 2)
    for s in (-1, 1):
        f = lambda k: (s * W * k, 2.72 - .42 * math.sin(math.pi * k), 0)
        p.tube("wood_d", [f(k / 10) for k in range(11)], .011, 5, 1)
        for k in range(1, 7):
            x, y, _z = f(k / 7)
            p.disc("wood_d", .022, .05, (x, y - .03, 0), seg=8, bevel=.004)
            b.ball("lamp", (.048, .062, .048), (x, y - .1, 0), seg=10, rings=7)
    return [p, b]
