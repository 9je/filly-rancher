"""The pump (game/world/pump.gd; docs/PUMP.md): Sunny Acres' own, by its north wall. It drinks the valley's color.
Run by build_game_props.py, in its namespace. The front (the face) is +z, the crank at +x, the funnel's place is
turned to the house by the game. The lawn is y 0."""

PUMP_LEGS = (-40, 40, 180)


def _pump_face(p, at, kind):
    """What is on the sun's face, r 1 round `at`. smile, polite, open, woozy, bliss."""
    M = xf(at)

    def on(x, y, up=0.0):
        return Vector(at) + Vector((x, y, math.sqrt(max(0, (1 + up) ** 2 - x * x - y * y))))
    if kind in ("smile", "polite"):
        _sunny(p, 1.0, mood=1 if kind == "smile" else 0, M=M)
        return
    for s in (-1, 1):
        p.ball("pink", (.13, .09, .03), on(s * .58, -.06, -.005), (5, s * 34, 0), 10, 6)
        if kind == "open":
            # Wide, and looking up at what is coming.
            p.ball("white", (.15, .19, .05), on(s * .32, .24), (-14, s * 19, 0), 12, 7)
            p.ball("wood_dd", (.085, .11, .05), on(s * .31, .31, .035), (-16, s * 18, 0), 10, 6)
            p.ball("white", (.03, .04, .02), on(s * .31 + .03, .37, .075), seg=6, rings=4)
        elif kind == "woozy":
            c = on(s * .32, .22, .02)
            for a in (-1, 1):
                p.beam("wood_dd", c + Vector((-.11, -.11 * a, -.01)), c + Vector((.11, .11 * a, -.01)), .055, .05)
        else:
            p.tube("wood_dd", [on(s * .32 + .15 * k / 3, .17 + .11 * (1 - (k / 3) ** 2), .012) for k in range(-3, 4)], [.015, .035, .04, .04, .04, .035, .015], 6, 2)
    if kind == "open":
        p.ball("maroon_d", (.27, .25, .05), on(0, -.4, -.012), (24, 0, 0), 18, 8)
        p.ball("red_d", (.17, .1, .04), on(0, -.5, .012), (30, 0, 0), 12, 6)
        p.tube("sun_d", [on(math.sin(a) * .28, -.4 + math.cos(a) * .26, .01) for a in [math.tau * k / 14 for k in range(14)]], .045, 6, 1, close=True)
    elif kind == "woozy":
        p.tube("wood_dd", [on(-.4 + .8 * k / 8, -.38 + (.06 if k % 2 else -.06), .012) for k in range(9)], [.02] + [.042] * 7 + [.02], 6, 3)
        # A tongue, out of the corner of it.
        p.ball("pink_d", (.09, .13, .04), on(.2, -.5, .02), (30, 12, 8), 10, 6)
    else:
        pts = [on(k / 4 * .46, -.46 + .24 * (k / 4) ** 2, .012) for k in range(-4, 5)]
        p.tube("wood_dd", pts, [.02] + [.05] * 7 + [.02], 6, 2)


@model("pump")
def _():
    """9.6 high. Parts: Legs (three pipes into the lawn, 2.5 out), Belly (it swallows: pivot (0, 1.9, 0)), Smile, Polite,
    Open, Woozy, Bliss (faces, same pivot), Funnel (turn it about y; its mouth is at (0, 4.15, 1.75)), Neck, Tank (glass),
    Fill (what is in it, y 3.8 to 8.0), Straps, Lid (pivot (0, 8.15, 0)), Wheel (pivot (2.2, 1.75, 0), about z),
    Plug (pivot (0, .86, 1.78), out along +z)."""
    legs = Part("Legs", sharp=40)
    for k, (deg, key) in enumerate(zip(PUMP_LEGS, ("red", "water", "sun"))):
        a = math.radians(deg)
        s, c = math.sin(a), math.cos(a)

        def w(r, y):
            return (s * r, y, c * r)
        legs.tube(key, [w(.7, 1.5), w(1.25, 1.72), w(1.9, 1.8), w(2.35, 1.5), w(2.5, .9), w(2.5, -.4)], .25, 14, 4)
        legs.lathe("gun_d", [(.27, 0), (.48, 0), (.48, .1), (.27, .16)], 16, w(2.5, .08))
        for n in range(6):
            b = math.tau * n / 6
            _bolt(legs, (s * 2.5 + math.sin(b) * .38, .18, c * 2.5 + math.cos(b) * .38), .045, (0, 0, 0))
        legs.box("stone", (1.25, .2, 1.25), w(2.5, .0), (0, deg, 0), .06)
        for y in (.45, .95):
            legs.lathe("gold_d", [(.26, -.05), (.32, -.05), (.32, .05), (.26, .05)], 14, w(2.5, y))
        # A white stripe round it, like a sweet.
        legs.lathe("white", [(.255, -.12), (.268, -.12), (.268, .12), (.255, .12)], 14, w(2.5, .7))
    legs.box("wood_d", (.5, .12, .5), (0, .05, 0), bevel=.03)
    legs.lathe("wood", [(.16, 0), (.16, 1.2)], 10)

    b = Part("Belly", (0, 1.9, 0), sharp=44)
    b.lathe("violet", [(0, .95), (.55, .98), (1.05, 1.22), (1.36, 1.68), (1.44, 2.15), (1.44, 2.35), (1.34, 2.85), (1.02, 3.28), (.62, 3.5), (.6, 3.62), (0, 3.62)], 28,
            keys=["violet_d", "violet_d", "violet", "violet", "cream", "cream", "violet_l", "violet_l", "gold_d", "gold_d"])
    for y, r in ((1.68, 1.37), (2.85, 1.35)):
        b.ring("gold", r, .06, (0, y, 0), seg=28, rs=6)
    # The heart that is on everything of theirs, behind, for whoever looks.
    b.plate("sun", heart_pts(.8, 20), .06, (0, 2.25, -1.45), bevel=.02)
    F = (0, 2.3, .8)
    b.ball("sun", 1.0, F, seg=26, rings=16)
    for k in range(14):
        a = math.tau * k / 14 + .11
        d = Vector((math.sin(a), math.cos(a), 0))
        q = Vector(F) + Vector((0, 0, .1))
        b.lathe("sun_d", [(.22, 0), (.15, .16), (0, .42)], 8, M=aim(q + d * .93, q + d * 2.0))
    # The gearbox the wheel is on.
    b.box("gun_l", (.6, .5, .5), (1.55, 1.75, -.3), bevel=.07)
    b.lathe("gun_d", [(.1, 0), (.1, .75)], 10, (1.5, 1.75, -.3), (0, 0, -90))
    b.lathe("gun_d", [(.09, -.3), (.09, .1)], 10, (2.2, 1.75, 0), (90, 0, 0))
    # The drain, under its chin, and the chain of its plug.
    b.tube("gun", [(0, 1.35, .9), (0, 1.12, 1.35), (0, .92, 1.62), (0, .86, 1.8)], .23, 14, 3)
    b.lathe("gold_d", [(.22, 0), (.31, 0), (.31, .09), (.22, .09)], 16, (0, .86, 1.72), (90, 0, 0))
    pts = [(.3, 1.62, 1.32), (.42, 1.2, 1.7), (.34, .72, 2.0), (.1, .68, 2.08)]
    b.tube("steel", pts, .022, 6, 4)

    F2 = F
    faces = []
    for name, kind in (("Smile", "smile"), ("Polite", "polite"), ("Open", "open"), ("Woozy", "woozy"), ("Bliss", "bliss")):
        q = Part(name, (0, 1.9, 0), sharp=60)
        _pump_face(q, F2, kind)
        faces.append(q)

    f = Part("Funnel", (0, 0, 0), sharp=60)
    f.tube("violet_l", [(0, 2.95, .95), (0, 3.1, 1.35), (0, 3.4, 1.65), (0, 3.72, 1.75)], .15, 12, 3)
    f.lathe("violet", [(.15, 0), (.2, .12), (.34, .3), (.58, .42), (.62, .42), (.36, .24), (.2, .02)], 20, (0, 3.7, 1.75), wave=.04, waves=8)
    f.ring("gold", .6, .035, (0, 4.13, 1.75), seg=22, rs=6)
    f.beam("wood_d", (0, 3.45, .7), (0, 3.95, 1.5), .08)

    n = Part("Neck", sharp=40)
    n.lathe("gold_d", [(.62, 3.58), (1.0, 3.66), (1.12, 3.7), (1.12, 3.84), (0, 3.84)], 28)
    n.lathe("gold", [(1.12, 3.7), (1.18, 3.72), (1.18, 3.82), (1.12, 3.84)], 28)
    t = Part("Tank", sharp=60)
    t.lathe("glass", [(1.02, 3.84), (1.02, 8.12)], 32)
    i = Part("Fill", sharp=70)
    i.lathe("tint", [(0, 3.85), (.94, 3.86)] + [(.94, 3.86 + 4.14 * k / 12) for k in range(1, 13)] + [(0, 8.0)], 28)
    s = Part("Straps", sharp=40)
    for k in range(5):
        y = 3.98 + 1.0 * k
        s.ring("gold", 1.04, .04, (0, y, 0), seg=28, rs=6)
        # How much: a notch and a pip for each.
        s.box("red", (.3, .07, .05), (0, y, 1.08), bevel=.015)
    for deg in (90, 210, 330):
        a = math.radians(deg)
        s.beam("gold_d", (math.sin(a) * 1.05, 3.8, math.cos(a) * 1.05), (math.sin(a) * 1.05, 8.15, math.cos(a) * 1.05), .1, .05)
    li = Part("Lid", (0, 8.15, 0), sharp=44)
    li.lathe("red", [(0, 8.1), (1.12, 8.1), (1.2, 8.14), (1.2, 8.26), (1.0, 8.5), (.62, 8.76), (.2, 8.88), (0, 8.9)], 28,
             keys=["gold_d", "gold_d", "gold", "red", "white", "red", "red"])
    li.lathe("gold_d", [(.06, 8.85), (.05, 9.2)], 8)
    li.plate("sun", star_pts(.36, .17), .1, (0, 9.4, 0), bevel=.03)

    wh = Part("Wheel", (2.2, 1.75, 0), sharp=50)
    wh.ring("red", .66, .065, (2.2, 1.75, 0), (90, 0, 0), 24, 8)
    for k in range(4):
        a = math.tau * k / 4 + .4
        wh.beam("red_d", (2.2, 1.75, 0), (2.2 + math.cos(a) * .64, 1.75 + math.sin(a) * .64, 0), .07)
    wh.ball("gold", .13, (2.2, 1.75, .04), seg=12, rings=7)
    for a in (.4, .4 + math.pi):
        at = (2.2 + math.cos(a) * .66, 1.75 + math.sin(a) * .66, .06)
        wh.lathe("wood_l", [(0, 0), (.075, 0), (.09, .16), (.07, .3), (0, .32)], 10, at, (90, 0, 0))

    pl = Part("Plug", (0, .86, 1.78), sharp=50)
    pl.lathe("red", [(0, -.12), (.19, -.1), (.24, .05), (.34, .06), (.36, .12), (.3, .2), (0, .22)], 18, (0, .86, 1.78), (90, 0, 0))
    pl.ring("steel", .13, .028, (0, .8, 2.06), (90, 0, 0), 14, 6)
    pl.ball("steel", .05, (0, .92, 2.0), seg=8, rings=5)
    return [legs, b] + faces + [f, n, t, i, s, li, wh, pl]


@model("pump_rail")
def _():
    """What the jars come down: from a hatch in the wall at the origin (the wall's face is x 0) to x 5.2, .35 lower, on two
    trestles that go 5.2 down. Parts: Rail, Flap (pivot (.1, .72, 0), it lifts about z)."""
    p = Part("Rail", sharp=40)
    # (Deep: it comes out of the wall at a slant.)
    p.box("violet_d", (.95, 1.1, 1.0), (-.36, .28, 0), bevel=.03)
    p.box("black", (.06, .72, .66), (.12, .3, 0), bevel=0)
    p.plate("sun", heart_pts(.42, 18), .06, (.1, 1.02, 0), (0, 90, 0), bevel=.02)

    def y(x):
        return -.35 * (x / 5.2)
    for s in (-1, 1):
        p.beam("wood_l", (.05, y(0) - .05, s * .19), (5.2, y(5.2) - .05, s * .19), .07, .06)
        p.beam("wood_l", (.05, y(0) + .1, s * .27), (5.2, y(5.2) + .1, s * .27), .05, .05)
    for k in range(9):
        x = .3 + .58 * k
        p.box("wood_d" if k % 2 else "wood", (.1, .05, .62), (x, y(x) - .1, 0), (0, 0, -3.8), .012)
    # It stops here, and tips.
    p.box("red", (.07, .2, .5), (5.2, y(5.2) - .02, 0), bevel=.02)
    for x in (1.9, 4.3):
        for s in (-1, 1):
            p.beam("white", (x, y(x) - .1, s * .22), (x, -5.4, s * .75), .11)
            for k in range(5):
                u = .1 + .2 * k
                a = Vector((x, y(x) - .1, s * .22)).lerp(Vector((x, -5.4, s * .75)), u)
                q = Vector((x, y(x) - .1, s * .22)).lerp(Vector((x, -5.4, s * .75)), u + .09)
                p.beam("red", a, q, .118)
        p.beam("wood_d", (x, -1.9, -.42), (x, -1.9, .42), .08)
        p.beam("wood_d", (x, -3.7, -.6), (x, -3.7, .6), .08)
    f = Part("Flap", (.18, .7, 0), sharp=40)
    f.box("violet", (.06, .76, .7), (.18, .32, 0), bevel=.02)
    f.ring("gold", .08, .018, (.24, .16, 0), (0, 0, 90), 12, 5)
    return [p, f]


@model("pump_crate")
def _():
    """What it comes in: a crate on its side, open to +z, straw, and the sun looking out over the last board. 2.6 wide."""
    p = Part("Crate", sharp=36)
    for y in (.06, 2.44):
        p.box("wood", (2.6, .12, 1.7), (0, y, 0), bevel=.02)
    for s in (-1, 1):
        for k in range(4):
            p.box(["wood_l", "wood"][k % 2], (.1, .54, 1.6), (s * 1.25, .4 + .56 * k, 0), bevel=.02)
        p.box("wood_d", (.14, 2.5, .16), (s * 1.25, 1.25, .8), bevel=.02)
    p.box("wood_d", (2.5, 2.4, .08), (0, 1.25, -.8), bevel=.01)
    p.box("wood_l", (2.7, .42, .09), (0, .34, .88), (0, 0, 1.5), .02)
    p.box("wood_l", (2.7, .36, .09), (0, 2.2, .88), (0, 0, -4), .02)
    rng = random.Random(5)
    for k in range(26):
        x = rng.uniform(-1.2, 1.2)
        z = rng.uniform(.2, 1.25)
        p.tube("straw" if k % 3 else "straw_d", [(x, .15 + .45 * rng.random(), z), (x + rng.uniform(-.3, .3), .5 + .2 * rng.random(), z + .1), (x + rng.uniform(-.5, .5), .1, z + .35)], .022, 5, 2)
    p.ball("sun", 1.0, (0, 1.2, -.1), seg=24, rings=14)
    for k in range(14):
        a = math.tau * k / 14 + .11
        d = Vector((math.sin(a), math.cos(a), 0))
        q = Vector((0, 1.2, -.05))
        if abs(d.x) < .75:
            p.lathe("sun_d", [(.2, 0), (.13, .12), (0, .26)], 8, M=aim(q + d * .93, q + d * 2.0))
    # The lid, leaning, with where it is from.
    p.box("wood_l", (1.5, 2.0, .09), (2.15, .96, .35), (-14, -18, 0), .02)
    p.plate("violet", heart_pts(.9, 20), .03, (2.14, 1.05, .42), (-14, -18, 0), bevel=0)
    q = Part("Smile", (0, 1.2, 0), sharp=60)
    _pump_face(q, (0, 1.2, -.1), "smile")
    o = Part("Open", (0, 1.2, 0), sharp=60)
    _pump_face(o, (0, 1.2, -.1), "open")
    return [p, q, o]


@model("pump_daisy")
def _():
    """A daisy by its foot, .5 high; the petals are the tint."""
    p = Part("Daisy", sharp=60)
    p.tube("leaf", [(0, 0, 0), (.02, .22, .02), (0, .44, .05)], .018, 6, 2)
    p.leaf("leaf_l", .22, .1, (0, .05, 0), (30, 40, 0), rows=3)
    p.leaf("leaf", .2, .09, (0, .1, 0), (34, 210, 0), rows=3)
    t = Part("Petals", (0, .44, .05), sharp=60)
    for k in range(9):
        a = math.tau * k / 9
        t.ball("tint", (.045, .012, .085), (math.sin(a) * .1, .45, .05 + math.cos(a) * .1), (0, math.degrees(a), 0), 8, 5)
    p.ball("gold", (.06, .04, .06), (0, .46, .05), seg=10, rings=6)
    return [p, t]


@model("pump_sign")
def _():
    """A little board on a stake, .95 high; the words go on its face at (0, .72, .05)."""
    p = Part("Sign", sharp=40)
    p.beam("wood_d", (0, -.1, 0), (0, .8, 0), .09)
    p.box("cream", (1.1, .46, .07), (0, .72, .01), (0, 0, -2.5), .03)
    for s in (-1, 1):
        _bolt(p, (s * .46, .72 - s * .02, .045), .03, (90, 0, 0), "red")
    return [p]


@model("pump_lid")
def _():
    """A saucepan's lid over the drain, tied on with a bow. Its middle at the origin, out along +z."""
    p = Part("Lid", sharp=50)
    p.lathe("steel", [(0, .02), (.46, .0), (.5, .04), (.46, .09), (.26, .2), (.08, .24), (0, .24)], 24, rot=(90, 0, 0))
    p.lathe("red", [(.0, .22), (.05, .24), (.05, .3), (.1, .34), (.08, .42), (0, .43)], 12, rot=(90, 0, 0))
    for s in (-1, 1):
        p.ball("pink", (.19, .13, .06), (s * .2, .0, .36), (0, s * -20, s * 14), 10, 6)
        p.tube("pink_d", [(s * .03, -.03, .35), (s * .14, -.2, .33), (s * .2, -.34, .28)], [.03, .035, .02], 6, 2)
        p.tube("pink_d", [(s * .1, 0, .3), (s * .5, .05, .0), (s * .42, .2, -.35)], .025, 6, 3)
    p.ball("pink_d", .065, (0, 0, .37), seg=8, rings=5)
    return [p]


@model("pump_pillow")
def _():
    """For whoever is on watch. .8 wide."""
    p = Part("Pillow", sharp=80)
    p.ball("cream", (.42, .13, .3), (0, .12, 0), seg=16, rings=8)
    for x, z in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        p.ball("violet_l", (.06, .05, .06), (x * .31, .11, z * .22), seg=8, rings=5)
    p.plate("sun", heart_pts(.26, 14), .02, (0, .25, 0), (-90, 0, 0), bevel=0)
    return [p]
