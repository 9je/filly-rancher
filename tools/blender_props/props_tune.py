"""Octavia tunes the valley (game/world/sour_note.gd). Run by build_game_props.py, in its namespace."""


@model("tune_vane")
def _():
    """A weather hen on a post, a crank at the side of it. She looks along -z; Vane turns about the post, Crank about x."""
    p = Part("Post")
    p.beam("wood_d", (0, 0, 0), (.02, 1.75, 0), .15, .15)
    p.box("wood_dd", (.46, .1, .46), (0, .05, 0), bevel=.03)
    for a in (0, 90, 180, 270):
        p.box("wood", (.07, .3, .1), (.12 * math.cos(math.radians(a)), .2, .12 * math.sin(math.radians(a))), (0, -a, 0), bevel=.015)
    p.lathe("gold_d", [(.0, 1.74), (.12, 1.74), (.1, 1.84), (.04, 1.9), (.03, 2.02), (.0, 2.02)], 14)
    c = Part("Crank", (.1, 1.05, 0))
    c.tube("stone_d", [(.06, 1.05, 0), (.22, 1.05, 0), (.24, 1.05, 0), (.24, .82, 0), (.24, .8, 0), (.4, .8, 0)], .026, 8, smooth=1)
    c.ball("red", (.09, .055, .055), (.4, .8, 0), seg=12, rings=8)
    v = Part("Vane", (0, 2.0, 0))
    v.tube("gold_d", [(0, 2.05, .62), (0, 2.05, -.66)], .024, 8, smooth=1)
    # Her arrow, and its feathers.
    T = (0, 90, 0)
    v.plate("gold", [(.0, .13), (.0, -.13), (.24, 0)], .04, (0, 2.05, -.62), T, bevel=.01)
    v.plate("gold", [(-.12, .13), (.1, .05), (.1, -.05), (-.12, -.13), (-.04, 0)], .035, (0, 2.05, .62), T, bevel=.01)
    # The hen: round, cross, and proud of it.
    v.ball("gold", (.1, .23, .29), (0, 2.38, .02), (8, 0, 0), seg=18, rings=12)
    v.ball("gold", (.075, .15, .12), (0, 2.6, -.2), (-14, 0, 0), seg=14, rings=10)
    v.ball("gold", (.07, .11, .115), (0, 2.72, -.24), seg=14, rings=10)
    for i, (y, z, r) in enumerate(((2.58, .26, 30), (2.5, .34, 55), (2.4, .36, 80))):
        v.ball("gold_d", (.035, .19, .06), (0, y, z), (r, 0, 0), seg=10, rings=7)
    for z, y in ((-.29, 2.83), (-.23, 2.86), (-.17, 2.83)):
        v.ball("red", (.028, .055, .035), (0, y, z), seg=10, rings=6)
    v.ball("red", (.022, .05, .028), (0, 2.63, -.33), seg=10, rings=6)
    v.lathe("orange", [(.035, 0), (.0, .09)], 8, at=(0, 2.71, -.34), rot=(-90, 0, 0))
    for s in (-1, 1):
        v.ball("black", .016, (s * .065, 2.745, -.27), seg=8, rings=6)
        v.ball("gold_d", (.03, .12, .17), (s * .09, 2.39, .05), (10, 0, 0), seg=12, rings=8)
        v.tube("gold_d", [(s * .04, 2.2, 0), (s * .04, 2.06, 0)], .014, 6, smooth=1)
    return [p, c, v]


@model("jug_bench")
def _():
    """A low bench for four jugs, its top at .5, 2.5 long."""
    p = Part("Bench")
    for i, z in enumerate((-.15, .0, .15)):
        p.box(("wood", "wood_l", "wood")[i], (2.5 + .04 * (i % 2), .07, .145), (.01 * i, .465, z), (0, 0, (.4, -.3, .2)[i]), bevel=.018)
    for x in (-1.0, 1.0):
        p.box("wood_d", (.1, .43, .4), (x, .215, 0), (0, 0, 4 * (1 if x > 0 else -1)), bevel=.02)
    p.box("wood_d", (2.0, .09, .06), (0, .27, 0), bevel=.015)
    return [p]


@model("tune_jug")
def _():
    """A round glass jug, .5 high, a cork ring at its neck. What is in it: jug_water, from .03 to .33."""
    p = Part("Jug")
    p.lathe("glass", [(0, .012), (.13, .012), (.165, .04), (.17, .25), (.15, .33), (.07, .4), (.06, .47), (.075, .49)], 22)
    p.ring("tint", .068, .016, (0, .41, 0), seg=16)
    p.tube("glass", [(.06, .45, 0), (.17, .45, 0), (.2, .36, 0), (.15, .29, 0)], .017, 8)
    return [p]


@model("jug_water")
def _():
    """Water, 1 high and a jug wide: scaled up as it fills."""
    p = Part("Water")
    p.lathe("tint", [(0, 0), (.12, 0), (.152, .06), (.156, .97), (.15, 1.0), (.0, 1.0)], 22)
    return [p]


@model("moved_sign")
def _():
    """What Sunny Acres leaves on a step: a stake, a cheerful board .5 wide, a sun over two hills, an arrow. No words. It faces -z."""
    p = Part("Sign")
    p.beam("wood_l", (0, 0, .03), (.01, .62, .03), .055, .055)
    p.plate("violet", round_rect(.6, .44, .09), .035, (0, .72, .0), (0, 0, 3), bevel=.012)
    p.plate("sky", round_rect(.52, .36, .07), .04, (0, .72, -.008), (0, 0, 3), bevel=.01)
    M = (0, 0, 3)
    p.disc("sun", .085, .02, (.0, .745, -.035), (90, 0, 0), seg=18)
    for k in range(9):
        a = math.radians(-10 + 25 * k)
        p.box("sun", (.05, .018, .012), (.0 + .125 * math.cos(a), .745 + .125 * math.sin(a), -.034), (0, 0, math.degrees(a)), bevel=.003)
    p.plate("leaf_l", [(-.25, -.13), (.05, -.13), (.02, -.03), (-.08, .0), (-.18, -.02)], .02, (0, .71, -.04), M, bevel=.006)
    p.plate("leaf", [(-.02, -.14), (.25, -.13), (.24, -.05), (.13, .0), (.03, -.05)], .02, (0, .71, -.05), M, bevel=.006)
    p.plate("red", [(-.17, .03), (.05, .03), (.05, .08), (.17, .0), (.05, -.08), (.05, -.03), (-.17, -.03)], .03, (0, .42, .0), (0, 0, -4), bevel=.008)
    return [p]
