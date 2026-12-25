"""The cider day (game/world/cider_race.gd): the Apple family's press, and what the Flim Flam brothers have on. From the
show's own pictures (The Super Speedy Cider Squeezy 6000): two cream unicorns with red and white manes, a flat straw hat
with a blue band each, a vest of blue and white stripes, a black bow tie; one of them has a red mustache.
Run by build_game_props.py, in its namespace (sheet() and over_back() are props_gala.py's)."""


@model("cr_boater")
def _():
    """A flat straw hat, blue band. The crown of his head at the origin."""
    p = Part("Hat", sharp=50)
    p.lathe("sun_l", [(0, .19), (.21, .185), (.235, .165), (.24, .0), (.40, -.005), (.41, -.02), (.40, -.035), (0, -.035)], 28)
    p.lathe("blue", [(.236, .005), (.252, .01), (.250, .085), (.238, .09)], 28)
    for r in (.29, .35):
        p.ring("sun_d", r, .006, (0, -.003, 0), seg=28, rs=4)
    return [p]


@model("cr_vest")
def _():
    """Blue and white stripes, and a black bow tie."""
    p = Part("Vest", sharp=60)
    n = 7
    for s in (-1, 1):
        fn = over_back(-.34, .20, 1.14, .02, .0)(s)
        for i in range(n):
            a, b = i / n, (i + 1) / n
            sheet(p, "blue" if i % 2 else "white", (lambda f, s, a, b: (lambda u, v: f(a + (b - a) * (u if s > 0 else 1 - u), v)))(fn, s, a, b), 2, 10, .02, "blue_d")
    M = xf((0, 1.17, -.38), (-34, 0, 0))
    p.lathe("white", [(.26, -.07), (.30, -.04), (.30, .02), (.24, .06)], 18, M=M)
    for s in (-1, 1):
        p.ball("black", (.085, .06, .03), (s * .085, 1.03, -.70), rot=(-20, 0, s * 8), seg=10, rings=6)
    p.ball("black", (.035, .035, .035), (0, 1.03, -.715), seg=8, rings=5)
    return [p]


@model("cr_mustache")
def _():
    """Flam's: red, and combed."""
    p = Part("Mustache", sharp=60)
    for s in (-1, 1):
        p.tube("red", [(0, .01, 0), (s * .07, .025, -.012), (s * .15, -.02, .0), (s * .20, -.055, .03)], [.03, .045, .034, .008], 8, 4)
    return [p]


@model("cr_press")
def _():
    """The family's own press: a hopper on top to throw apples in, a tub under a screw, a spout. Front +z. 2.6 high.
    "Screw" turns about y (and goes down a little)."""
    p = Part("Press", sharp=45)
    for x in (-.72, .72):
        for z in (-.42, .42):
            p.box("wood_d", (.16, 2.1, .16), (x, 1.05, z), bevel=.02)
        p.box("wood", (.13, .16, 1.0), (x, .42, 0), bevel=.02)
        p.box("wood", (.13, .16, 1.0), (x, 1.95, 0), bevel=.02)
    p.box("wood_l", (1.62, .12, 1.04), (0, .54, 0), bevel=.02)
    p.box("wood", (1.62, .18, .3), (0, 2.02, 0), bevel=.03)
    p.staves(["wood_l", "wood", "wood_l", "plank"], [(.52, .6), (.56, .85), (.56, 1.1), (.52, 1.32), (.46, 1.32), (.47, 1.2)], 16, .02, .08)
    for y in (.72, 1.18):
        p.lathe("iron", [(.535, y - .04), (.575, y - .035), (.575, y + .035), (.535, y + .04)], 22)
    p.lathe("red_d", [(0, 1.19), (.47, 1.18)][::-1], 18)
    p.lathe("wood_dd", [(.05, .74), (.1, .74), (.1, .66), (.05, .66)], 10, M=xf((0, 0, .5), (0, 0, 0)))
    p.tube("wood_d", [(0, .70, .5), (0, .68, .72), (0, .60, .80)], .075, 10, 3)
    for i in range(9):
        a = math.tau * i / 9
        p.ball("red" if i % 3 else "leaf", (.115,) * 3, (math.sin(a) * .30, 1.27, math.cos(a) * .30), seg=8, rings=6)
    q = Part("Screw", pivot=(0, 1.9, 0), sharp=50)
    q.tube("iron", [(0, 1.36, 0), (0, 2.42, 0)], .055, 10, 1)
    for i in range(7):
        q.ring("iron", .065, .016, (0, 1.46 + .1 * i, 0), seg=12, rs=5)
    q.lathe("wood_d", [(0, 1.46), (.40, 1.44), (.42, 1.36), (.40, 1.32), (0, 1.32)], 18)
    q.tube("wood_l", [(-.62, 2.42, 0), (.62, 2.42, 0)], .05, 9, 1)
    for s in (-1, 1):
        q.ball("red", (.08, .08, .08), (s * .64, 2.42, 0), seg=10, rings=6)
    return [p, q]
