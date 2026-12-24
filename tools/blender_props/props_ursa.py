# THE NIGHT OF THE URSA (docs/SHOW_MOMENTS.md 1, game/world/ursa_night.gd). Run by build_game_props.py, in its names.


def _tank(p, dent=False):
    """The town's water tank, 3.4 high from its own floor, which is the origin. With its red cap on it is the
    shape of a baby's bottle, and nopony in town has ever said so."""
    p.staves(["wood", "wood_l", "wood", "wood_d"], [(1.72, .02), (1.84, .9), (1.84, 1.9), (1.7, 2.7), (1.6, 2.7)], 20, .05, .06)
    p.lathe("wood_dd", [(0, 0), (1.72, .02)], 20)
    for y in (.3, 1.3, 2.35):
        r = 1.76 + .1 * math.sin(math.pi * min(1, y / 2.6))
        p.lathe("iron", [(r - .03, y - .09), (r + .05, y - .08), (r + .05, y + .08), (r - .03, y + .09)], 24)
    p.lathe("red", [(1.7, 2.62), (2.06, 2.64), (2.08, 2.78), (1.3, 3.26), (.62, 3.62), (.44, 3.9), (.46, 4.16), (.3, 4.36), (0, 4.4)], 22,
            keys=["red_d", "red_d", "red", "red", "red", "cream", "cream", "cream"])
    # The drop on it: water, till tonight.
    p.lathe("sky", [(0, -.5), (.26, -.4), (.37, -.1), (.27, .24), (.09, .54), (0, .66)], 14, M=xf((0, 1.4, 1.84), scale=(1, 1, .3)))
    if dent:
        hug = []
        for v in p.v:
            w = math.exp(-((v.y - 1.5) / .75) ** 2)
            a = abs(v.x) / max(1e-6, math.hypot(v.x, v.z))
            k = 1 - .30 * w * a ** 3
            hug.append(Vector((v.x * k, v.y + (.12 * v.x / 1.8), v.z * (1 + .05 * w))))
        p.v = hug
    return p


@model("ursa_tower")
def _():
    """The town's water tower: legs and a deck 5 m up ("Legs"), the tank on it ("Tank", its floor its pivot), the
    glass on its side with the milk in it ("Milk", 1 m high from its foot: scale it), the pipe and its valve
    ("Valve", turns about z), and the lift the barrels go up on ("Lift", its floor its pivot). The front is +z."""
    p = Part("Legs")
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.beam("wood_d", (1.75 * sx, 0, 1.75 * sz), (1.25 * sx, 4.86, 1.25 * sz), .3)
            p.box("stone", (.7, .3, .7), (1.75 * sx, .1, 1.75 * sz), bevel=.06)
    for y0, y1 in ((.7, 2.7), (2.7, 4.6)):
        for s in range(4):
            if s == 0:
                continue  # the front is open: the lift, and you
            a, b = [(-1, 1), (1, 1), (1, -1), (-1, -1)][s], [(1, 1), (1, -1), (-1, -1), (-1, 1)][s]
            f0, f1 = 1.75 - .5 * y0 / 4.86, 1.75 - .5 * y1 / 4.86
            p.beam("wood", (a[0] * f0, y0, a[1] * f0), (b[0] * f1, y1, b[1] * f1), .15, .1)
            p.beam("wood", (a[0] * f1, y1, a[1] * f1), (b[0] * f1, y1, b[1] * f1), .15, .1)
    for k in range(9):
        p.box("wood_l" if k % 2 else "wood", (4.3, .14, .46), (0, 4.93, -1.9 + .475 * k), bevel=.03)
    # The arm the lift hangs from.
    p.beam("wood_d", (0, 4.9, 1.9), (0, 7.9, 2.15), .2)
    p.beam("wood_d", (0, 7.8, 1.9), (0, 7.8, 3.0), .18)
    p.disc("iron", .24, .14, (-.07, 7.55, 2.85), (0, 0, -90), 14)
    for sx in (-.3, .3):
        p.beam("wood_l", (1.9, 0, sx), (1.62, 7.5, sx), .09)
    for k in range(15):
        y = .5 + k * .48
        p.beam("wood_l", (1.9 - .28 * y / 7.5, y, -.34), (1.9 - .28 * y / 7.5, y, .34), .08)
    t = _tank(Part("Tank", pivot=(0, 5.0, 0)))
    t.v = [v + Vector((0, 5.0, 0)) for v in t.v]
    # A glass up the side of it, so that you can see how much is in.
    g = Part("Glass")
    g.box("iron_d", (.62, .12, .2), (-.95, 5.28, 1.66), bevel=.03)
    g.box("iron_d", (.62, .12, .2), (-.95, 7.42, 1.66), bevel=.03)
    g.box("night_d", (.5, 2.04, .1), (-.95, 6.35, 1.66), bevel=.02)
    m = Part("Milk", pivot=(-.95, 5.36, 1.74))
    m.box("cream", (.38, 1.0, .1), (-.95, 5.86, 1.74), bevel=.02)
    v = Part("Valve", pivot=(.75, 1.25, 2.0))
    v.ring("red", .42, .07, (.75, 1.25, 2.0), (90, 0, 0), 18, 7)
    for a in (0, 60, 120):
        c, s = math.cos(math.radians(a)) * .42, math.sin(math.radians(a)) * .42
        v.beam("red_d", (.75 - c, 1.25 - s, 2.0), (.75 + c, 1.25 + s, 2.0), .07)
    v.ball("gold", .11, (.75, 1.25, 2.04), seg=9, rings=6)
    w = Part("Pipe")
    w.tube("iron", [(.75, 4.9, 1.3), (.75, 3.0, 1.72), (.75, 1.25, 1.86), (.75, .8, 1.9)], .13, 9, 3)
    w.disc("iron_d", .2, .2, (.75, 1.15, 1.86), (90, 0, 0), 12)
    l = Part("Lift", pivot=(0, .1, 2.85))
    for k in range(5):
        l.box("wood_l" if k % 2 else "wood", (1.7, .1, .28), (0, .1, 2.27 + .29 * k), bevel=.02)
    for sx in (-.8, .8):
        l.tube("straw_d", [(sx, .12, 2.3), (sx * .5, 1.5, 2.6), (0, 2.1, 2.85)], .035, 6, 2)
        l.tube("straw_d", [(sx, .12, 3.4), (sx * .5, 1.5, 3.1), (0, 2.1, 2.85)], .035, 6, 2)
    return [p, t, g, m, v, w, l]


@model("ursa_tank")
def _():
    """The tank by itself, for a baby to hold. Its floor is the origin, the cap up."""
    return [_tank(Part("Tank"))]


@model("ursa_tank_hugged")
def _():
    """The same tank afterwards."""
    return [_tank(Part("Tank"), True)]


@model("ursa_barrel")
def _():
    """A barrel of milk, lying down, to roll: its middle the origin, its axle x. White bands, a bottle on each end."""
    p = Part("Barrel")
    p.staves(["wood_l", "wood", "wood_l", "wood_d"], [(.5, -.7), (.62, -.3), (.64, 0), (.62, .3), (.5, .7)], 14, .03, .08, rot=(0, 0, 90))
    for x in (-.42, .42):
        p.lathe("white", [(.56, -.09), (.64, -.08), (.64, .08), (.56, .09)], 20, (x, 0, 0), (0, 0, 90))
    for s in (-1, 1):
        p.disc("wood", .49, .05, (.64 * s, 0, 0), (0, 0, -90 * s), 16)
        M = xf((.71 * s, 0, 0), (0, 90 * s, 0))
        p.plate("white", [(-.13, -.28), (.13, -.28), (.15, .04), (.07, .14), (.07, .24), (-.07, .24), (-.07, .14), (-.15, .04)], .05, bevel=.012, M=M)
        p.plate("red", [(-.09, .24), (.09, .24), (.06, .32), (-.06, .32)], .06, bevel=.012, M=M)
    return [p]


@model("ursa_print")
def _():
    """One paw of hers in the ground, 3.9 across and 4.4 long, its toes toward +z: pressed soil and a rim of it."""
    p = Part("Print", sharp=60)

    def pit(c, rx, rz, seg=22):
        prof = [(1.0, .02), (1.13, .13), (1.02, .15), (.9, .05), (.55, .03), (0, .025)]
        p.lathe("soil", prof[::1], seg, M=xf((c[0], 0, c[1]), scale=(rx, 1, rz)), keys=["soil_l", "soil_l", "soil", "soil_d", "soil_d"])
    pit((0, -.55), 1.36, 1.12)
    for x, z, r in ((-1.38, .72, .42), (-.52, 1.32, .47), (.52, 1.32, .47), (1.38, .72, .42)):
        pit((x, z), r, r * 1.14, 14)
    for x, z in ((-1.62, 1.52), (-.6, 2.16), (.6, 2.16), (1.62, 1.52)):
        pit((x, z), .13, .24, 8)
    return [p]


@model("ursa_tag")
def _():
    """A bit of town fence and, over its posts, a Sunny Acres tag with a cord that would go round a neck three metres
    thick. The sun is on it; the line for a name is empty. The fence runs along x, its face +z."""
    p = Part("Fence")
    for x in (-2.1, 0, 2.1):
        p.box("white", (.2, 1.5, .2), (x, .72, 0), bevel=.03)
        p.lathe("white", [(.15, 0), (.17, .03), (0, .2)], 8, (x, 1.46, 0))
    for y in (.45, 1.05):
        p.box("cream", (4.5, .16, .1), (0, y, 0), bevel=.03)
    c = Part("Card", sharp=50)
    M = xf((.35, .78, .26), (-7, 0, -4))
    card = [(-.62, -.74), (-.5, -.86), (.5, -.86), (.62, -.74), (.62, .48), (.34, .86), (-.34, .86), (-.62, .48)]
    c.plate("gold", card, .08, bevel=.02, M=M)
    c.plate("paper", [(x * .9, y * .92) for x, y in card], .1, bevel=.014, M=M)
    q = Part("t")
    small_sun(q, (0, .1, .055), .42, (0, 0, 0))
    c.add(q.v, q.f, [q.mats[m] for m in q.m], M)
    c.box("stone_dd", (.8, .025, .02), (0, 0, 0), bevel=0)
    for i in range(len(c.v) - 8, len(c.v)):
        c.v[i] = M @ (c.v[i] + Vector((0, -.6, .056)))
    c.ring("gold_d", .1, .035, tuple(M @ Vector((0, .68, .06))), (83, 0, -4), 14, 6)
    # The cord: up over one post, a long way down behind the fence, and back over the other.
    a = tuple(M @ Vector((0, .68, .08)))
    c.tube("red", [a, (-.2, 1.5, .24), (-1.2, 1.62, .1), (-2.1, 1.74, .0), (-2.6, .9, -.2), (-2.3, .12, -.7), (-.6, .06, -1.25), (1.2, .06, -1.3), (2.5, .1, -.8),
                   (2.7, .8, -.25), (2.1, 1.74, 0), (1.5, 1.6, .12), (.8, 1.56, .22), a], .05, 7, 4)
    return [p, c]


@model("ursa_tape")
def _():
    """The Mayor's measuring tape along x, 4.4 long from its middle, and the reel at its end; a tick each quarter metre."""
    p = Part("Tape")
    p.box("gold_l", (4.4, .02, .16), (0, .0, 0), bevel=0)
    for k in range(17):
        p.box("red_d" if k % 4 == 0 else "black_l", (.025, .025, .15 if k % 4 == 0 else .08), (-2.0 + .25 * k, .003, -.0 if k % 4 == 0 else .035), bevel=0)
    p.disc("teal", .2, .12, (2.3, .16, -.06), (90, 0, 0), 16)
    p.disc("gold", .08, .15, (2.3, .16, -.075), (90, 0, 0), 10)
    return [p]


@model("ursa_poster")
def _():
    """What Trixie puts on her easel that evening: herself, small, and a bear made of stars, not small, on its back.
    1.5 wide, 1.05 high, its middle the origin, its face +z."""
    p = Part("Poster", sharp=50)
    p.box("gold_d", (1.56, 1.12, .05), bevel=.02)
    p.box("night_d", (1.46, 1.02, .06), bevel=.01)
    z = .034
    M = xf((-.2, .1, z), scale=(1, 1, .16))
    for c, r in (((0, 0, 0), (.36, .24, .06)), ((.38, .1, 0), (.2, .18, .06)), ((.28, .27, 0), (.07, .07, .05)), ((.48, .26, 0), (.07, .07, .05)),
                 ((-.26, .26, 0), (.08, .17, .06)), ((-.06, .3, 0), (.08, .17, .06)), ((.55, .06, 0), (.08, .06, .06)), ((.16, .28, 0), (.07, .14, .06))):
        p.ball("violet_l", r, tuple(M @ Vector(c)), seg=16, rings=6)
    for x, y, r in ((-.32, .12, .09), (-.05, .04, .06), (.2, .2, .11), (-.62, .4, .04), (.62, .42, .05), (.6, -.1, .03), (-.6, -.12, .035)):
        p.plate("gold_l", star_pts(r, r * .45), .03, (x, y, z + .035), bevel=0)
    # Her hat, on top of all of it.
    p.plate("violet", [(-.22, 0), (.22, 0), (.05, .1), (.02, .34), (-.09, .1)], .05, (-.24, .5, z + .02), (0, 0, 6), .01)
    p.box("sky", (.1, .22, .05), (-.24, -.3, z), bevel=.03)
    p.ball("sky", (.11, .1, .05), (-.2, -.16, z), seg=12, rings=6)
    p.plate("violet", [(-.13, 0), (.13, 0), (.03, .05), (.0, .2), (-.05, .05)], .05, (-.2, -.09, z + .03), (0, 0, -8), .008)
    p.box("gold", (1.1, .07, .05), (0, -.44, z), bevel=.02)
    return [p]


@model("ursa_hay")
def _():
    """A hay pile you can be batted into: 3 across, 1.25 high."""
    p = Part("Hay", sharp=60)
    rng = random.Random(5)
    p.lathe("straw", [(1.5, 0), (1.42, .22), (1.12, .62), (.7, 1.0), (.3, 1.2), (0, 1.25)], 15, wave=.06, waves=5, keys=["straw_d", "straw", "straw", "gold_l", "gold_l"])
    for k in range(46):
        a = rng.uniform(0, math.tau)
        h = rng.random() ** .8
        r = 1.45 * (1 - h) ** .75
        q = Vector((math.sin(a) * r, .08 + h * 1.12, math.cos(a) * r))
        d = Vector((math.sin(a) + rng.uniform(-.7, .7), rng.uniform(-.1, .9), math.cos(a) + rng.uniform(-.7, .7))).normalized()
        p.beam(["gold_l", "straw_d", "straw"][k % 3], q - d * .12, q + d * rng.uniform(.18, .42), .03, .012, 0)
    return [p]


@model("ursa_rail")
def _():
    """What is left of a market table, across your way: 5 wide along x, .62 high. Hop it."""
    p = Part("Rail")
    for x, r in ((-2.0, .05), (.1, -.08), (2.05, .1)):
        p.box("wood", (.7, .42, .55), (x, .21, 0), (0, r * 300, 0), .03)
        for y in (.09, .33):
            p.box("wood_l", (.74, .09, .59), (x, y, 0), (0, r * 300, 0), .02)
    p.box("wood_l", (5.0, .1, .5), (0, .49, 0), (0, 0, 1.2), .02)
    p.box("red", (1.5, .035, .56), (-1.3, .52, 0), (0, 0, 1.2), .01)
    p.box("cream", (.5, .04, .57), (-1.3, .523, 0), (0, 0, 1.2), .01)
    return [p]
