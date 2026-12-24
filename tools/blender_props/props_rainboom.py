"""The Sonic Rainboom (game/world/rainboom_day.gd, rainboom_play.gd; docs/SHOW_MOMENTS.md 5).
Run by build_game_props.py, in its namespace. +z is toward whoever looks."""

BOW = ("red", "orange", "sun", "leaf", "sky", "violet")


@model("rb_crown")
def _():
    """The Best Young Flyer's crown: gold, .42 across, a wing up either side and a bolt in front. On y 0."""
    p = Part("Crown", sharp=46)
    p.lathe("gold", [(.185, 0), (.205, .012), (.21, .1), (.195, .112), (.18, .1), (.175, .012)], 28)
    p.ring("gold_l", .205, .014, (0, .018, 0), seg=28, rs=6)
    p.ring("gold_l", .206, .012, (0, .1, 0), seg=28, rs=6)
    for s in (-1, 1):
        # Three feathers, the long one hindmost, swept up and back.
        for k in range(3):
            p.leaf("gold_l" if k == 1 else "gold", .3 - .06 * k, .1, (s * .185, .07, .02 + .055 * k - .05), (-24 + 13 * k, 0, -s * (34 + 17 * k)), bend=.05, fold=.18)
    p.plate("gold", [(-.045, -.1), (.03, .01), (.0, .015), (.055, .12), (-.03, .02), (.0, .012)], .03, (0, .15, .2), (-8, 0, 8), .006)
    p.ball("sky", (.032, .032, .02), (0, .056, .212), seg=12, rings=7)
    for s in (-1, 1):
        p.ball("pink_d", (.018, .018, .012), (s * .085, .056, .193), seg=8, rings=5)
    return [p]


@model("rb_goggles")
def _():
    """A Wonderbolt's goggles, made to the show heads' own eyes (at x .2, 45 degrees round, .32 high): two amber lenses in
    dark rims, a bridge over the muzzle, the strap back round the head. Origin level with the eyes between them, +z out."""
    p = Part("Goggles", sharp=50)
    for s in (-1, 1):
        M = Matrix.Translation((s * .215, 0, .03)) @ Euler((0, math.radians(s * 47), 0)).to_matrix().to_4x4() @ Euler((math.radians(90), 0, 0)).to_matrix().to_4x4() @ Matrix.Diagonal((.82, 1.0, 1.0, 1.0))
        p.lathe("black", [(.185, -.05), (.205, -.02), (.2, .03), (.168, .045)], 24, M=M)
        p.lathe("sun", [(.172, .02), (.16, .046), (.1, .064), (0, .072)], 24, M=M, keys=["sun_d", "sun", "sun_l"])
        p.tube("black", [(s * .32, .0, -.06), (s * .362, .0, -.16), (s * .372, .01, -.3), (s * .33, .02, -.46)], .032, 7, 3)
    p.tube("black", [(-.11, .02, .14), (-.05, .035, .225), (0, .04, .24), (.05, .035, .225), (.11, .02, .14)], .022, 6, 3)
    return [p]


@model("rb_feather")
def _():
    """One feather, .5 long, curled (tint)."""
    p = Part("Feather", sharp=60)
    p.leaf("tint", .46, .15, (0, -.23, 0), bend=.24, fold=.12)
    p.tube("tint_d", [(0, -.29, -.005), (0, -.1, .0), (0, .05, .03), (0, .2, .095)], (.012, .004), 5, 2)
    return [p]


@model("rb_fan")
def _():
    """Somepony in the stands, a long way off: a sitting pegasus with a hoof up, 1.2 high (coat tint)."""
    p = Part("Fan", sharp=60)
    p.ball("tint", (.2, .3, .22), (0, .32, 0), seg=9, rings=6)
    p.ball("tint", (.22, .2, .21), (0, .8, .06), seg=9, rings=6)
    p.ball("tint_l", (.11, .08, .1), (0, .74, .23), seg=7, rings=5)
    for s in (-1, 1):
        p.lathe("tint_d", [(.05, 0), (0, .15)], 5, (s * .13, .94, .02), (0, 0, -s * 14))
        p.ball("black", (.03, .05, .02), (s * .09, .83, .245), seg=6, rings=4)
        p.leaf("tint_d", .4, .2, (s * .14, .4, -.08), (-10, 0, -s * 62), rows=3)
    p.tube("tint", [(.12, .42, .12), (.24, .66, .2), (.28, .95, .18)], .055, 5, 2)
    p.tube("tint", [(-.12, .4, .12), (-.14, .15, .2), (-.13, .02, .18)], .055, 5, 2)
    p.puffs("tint_d", [((0, .98, -.02), (.13, .12, .16)), ((0, .78, -.17), (.11, .2, .1))], 7, 5)
    return [p]


@model("rb_lip")
def _():
    """What it left on the pump's face (props_pump.py): cheeks like apples, and six colors on its upper lip. In the pump's
    own measure: its belly's pivot, the face r 1 round (0, 2.3, .8)."""
    p = Part("Lip", (0, 1.9, 0), sharp=60)
    F = Vector((0, 2.3, .8))

    def on(x, y, up=0.0):
        return F + Vector((x, y, math.sqrt(max(0, (1 + up) ** 2 - x * x - y * y))))
    for s in (-1, 1):
        p.ball("pink", (.2, .15, .035), on(s * .6, -.08, .004), (5, s * 36, 0), 14, 7)
        p.ball("pink_l", (.05, .035, .02), on(s * .6 - .05, -.02, .035), (5, s * 34, 0), 8, 5)
    for k, key in enumerate(BOW):
        # An arc over the mouth, the way milk does it: red highest, lowest at the corners.
        r = .3 - .021 * k
        p.tube(key, [on(math.sin(a) * r * 1.25, -.52 + math.cos(a) * r, .016) for a in [math.radians(-66 + 132 * i / 10) for i in range(11)]], [.004] + [.014] * 9 + [.004], 5, 2)
    # And a drop that got away.
    p.ball("sky", (.026, .045, .02), on(.37, -.5, .02), (20, 20, 0), 7, 5)
    return [p]


@model("rb_flower")
def _():
    """A daisy that has had the ring go over it, .42 high (petals tint), on y 0; it leans to +z."""
    p = Part("Flower", sharp=60)
    p.tube("leaf", [(0, -.03, 0), (.01, .14, .02), (0, .3, .09)], .012, 5, 2)
    p.leaf("leaf_l", .15, .06, (0, .04, 0), (18, 60, 34), rows=3)
    M = Matrix.Translation((0, .31, .1)) @ Euler((math.radians(48), 0, 0)).to_matrix().to_4x4()
    for k in range(8):
        a = math.tau * k / 8
        p.leaf("tint" if k % 2 else "tint_l", .11, .062, M=M @ Euler((0, a, 0)).to_matrix().to_4x4() @ Matrix.Translation((0, 0, .02)) @ Euler((math.radians(80), 0, 0)).to_matrix().to_4x4(), bend=-.1, fold=.1, rows=3)
    p.ball("sun", (.036, .024, .036), M @ Vector((0, .008, 0)), (48, 0, 0), 8, 5)
    return [p]
