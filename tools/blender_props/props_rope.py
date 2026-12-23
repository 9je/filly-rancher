"""Applejack and her rope (game/world/aj_rope.gd). Run by build_game_props.py, in its namespace."""


@model("aj_pig")
def _():
    """A pig, .95 long, looking along -z. Legs FL FR BL BR swing about x; Tail about z."""
    b = Part("Body", (0, .38, 0), sharp=80)
    b.ball("pink_l", (.27, .26, .38), (0, .42, .02), seg=22, rings=14)
    b.ball("pink", (.13, .06, .16), (0, .655, .1), seg=12, rings=7)
    h = Part("Head", (0, .5, -.3), sharp=80)
    h.ball("pink_l", (.2, .19, .19), (0, .54, -.4), seg=18, rings=12)
    h.lathe("pink", [(.0, .0), (.095, .0), (.1, .03), (.09, .09), (.0, .09)], 16, at=(0, .5, -.66), rot=(90, 0, 0))
    for s in (-1, 1):
        h.ball("maroon", (.018, .028, .012), (s * .036, .505, -.665), seg=8, rings=6)
        h.ball("black", (.026, .034, .02), (s * .1, .6, -.555), seg=10, rings=7)
        h.ball("white", .009, (s * .092, .613, -.574), seg=6, rings=5)
        h.leaf("pink", .17, .15, (s * .1, .69, -.36), (-52, s * 18, s * 24), bend=.6, fold=.2)
    out = [b, h]
    for n, x, z in (("LegFL", -1, -.2), ("LegFR", 1, -.2), ("LegBL", -1, .24), ("LegBR", 1, .24)):
        l = Part(n, (x * .14, .26, z), sharp=60)
        l.lathe("pink_l", [(.0, .3), (.08, .28), (.075, .12), (.07, .07), (.0, .07)], 12, at=(x * .14, 0, z))
        l.lathe("maroon", [(.0, .08), (.072, .08), (.08, .0), (.0, .0)], 12, at=(x * .14, 0, z))
        out.append(l)
    t = Part("Tail", (0, .5, .37), sharp=80)
    pts = [(.045 * math.cos(k * 1.05), .5 + .045 * math.sin(k * 1.05), .38 + .012 * k) for k in range(12)]
    t.tube("pink", pts, .016, 7)
    out.append(t)
    return out


@model("aj_stump")
def _():
    """What is left of a big old tree, 1.6 across, roots over the grass; a rope round it."""
    p = Part("Stump", (0, 0, 0), sharp=50)
    p.lathe("wood_d", [(.0, -.3), (.8, -.3), (.95, .0), (.72, .22), (.62, .6), (.64, .92), (.58, .97), (.0, .97)], 18, wave=.06, waves=7)
    for i, r in enumerate((.56, .42, .28, .14)):
        p.disc("wood_l" if i % 2 == 0 else "crust_l", r, .012 + .004 * i, (0, .972 + .004 * i, 0), seg=20, bevel=.003)
    rng = random.Random(3)
    for k in range(7):
        a = math.tau * k / 7 + rng.random() * .4
        L = 1.25 + .5 * rng.random()
        pts = [(math.cos(a) * d * L, y, math.sin(a) * d * L) for d, y in ((.45, .3), (.7, .13), (.95, .05), (1.2, -.12))]
        p.tube("wood_d", pts, [.17, .13, .09, .03], 9)
    p.tube("pine", [(-.5, .93, .3), (-.3, .985, .42), (.0, .99, .5), (.2, .96, .54)], [.05, .09, .08, .04], 8)
    for y in (.46, .53):
        p.ring("cream", .66, .035, (0, y, 0), (4, 0, 0), seg=26, rs=8)
    return [p]


@model("aj_hole")
def _():
    """A well nopony dug: a ring of riveted iron in the ground, dark inside. 1.7 across."""
    p = Part("Ring", sharp=45)
    p.lathe("gun", [(.66, -.9), (.66, .16), (.7, .22), (.84, .22), (.88, .16), (.9, -.2)], 30)
    p.lathe("gun_d", [(.0, -.9), (.66, -.9), (.655, -.5), (.655, .1)], 30)
    # The ground is not cut: the dark lies just over the grass.
    p.lathe("black", [(.0, .09), (.665, .09)], 30)
    for k in range(12):
        a = math.tau * k / 12
        p.ball("gun_l", (.045, .025, .045), (.77 * math.cos(a), .225, .77 * math.sin(a)), seg=9, rings=5)
    for k in range(9):
        a = math.tau * k / 9 + .2
        p.rock("mesa_d", (.26, .16, .2), (1.02 * math.cos(a), .02, 1.02 * math.sin(a)), (0, k * 40, 0), seed=k)
    return [p]


@model("aj_boards")
def _():
    """Four boards nailed over it, not straight."""
    p = Part("Boards", sharp=40)
    for i, (z, r) in enumerate(((-.6, 4), (-.2, -3), (.22, 2), (.62, -5))):
        p.box("wood" if i % 2 else "wood_l", (2.05, .07, .36), (0, .27, z), (0, r, 0), bevel=.02)
    for s in (-1, 1):
        p.box("wood_d", (.16, .06, 1.7), (s * .72, .335, 0), (0, s * 3, 0), bevel=.02)
    return [p]


@model("aj_pail")
def _():
    """A tin pail with a heart on it. Somepony's feed was in it."""
    p = Part("Pail", sharp=50)
    p.lathe("gun_l", [(.0, .0), (.13, .0), (.18, .3), (.195, .31), (.185, .32), (.17, .3), (.12, .03), (.0, .03)], 18)
    p.ring("gun", .17, .012, (0, .22, 0), seg=18)
    p.tube("gun", [(-.185, .29, 0), (-.13, .47, .02), (0, .53, .03), (.13, .47, .02), (.185, .29, 0)], .014, 7)
    h = [(.0, -.06), (.06, .0), (.062, .035), (.035, .055), (.0, .035), (-.035, .055), (-.062, .035), (-.06, .0)]
    p.plate("red", h, .02, (0, .15, .158), (-9, 0, 0), bevel=.005)
    return [p]


@model("aj_hat")
def _():
    """Her hat, or one just like it: brim curled at the sides, .62 across. It stands on y = 0."""
    p = Part("Hat", sharp=60)
    n, rings = 28, ((.0, .035), (.17, .035), (.24, .03), (.31, .03))
    M = xf((0, 0, 0), (0, 0, 0), (1, 1, 1.1))
    v, f = [], []
    for y0 in (.0, .022):
        for r, y in rings[1:]:
            for k in range(n):
                a = math.tau * k / n
                up = max(0, (r - .17) / .14) ** 1.6 * .12 * abs(math.cos(a)) ** 2
                v.append((r * math.cos(a), y + y0 + up, r * math.sin(a)))
    R = len(rings) - 1
    for t in range(2):
        for i in range(R - 1):
            for k in range(n):
                q = [t * R * n + i * n + k, t * R * n + i * n + (k + 1) % n, t * R * n + (i + 1) * n + (k + 1) % n, t * R * n + (i + 1) * n + k]
                f.append(q[::-1] if t else q)
    for k in range(n):
        a, b = (R - 1) * n + k, (R - 1) * n + (k + 1) % n
        f.append([a, b, b + R * n, a + R * n])
    p.add(v, f, "crust", M)
    p.lathe("crust", [(.0, .03), (.175, .03), (.165, .16), (.14, .25), (.08, .27), (.03, .225), (.0, .22)], 22, M=M)
    p.lathe("crust_d", [(.179, .05), (.181, .06), (.176, .1), (.17, .1)], 22, M=M)
    return [p]


@model("aj_post")
def _():
    """A fence post to hang a hat on, .95 high."""
    p = Part("Post", sharp=45)
    p.beam("wood_d", (0, -.2, 0), (.03, .95, 0), .13, .13, bevel=.03)
    return [p]
