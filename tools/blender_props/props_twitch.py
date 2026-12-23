"""What falls when Pinkie's tail twitches (game/world/twitchy_tail.gd). Run by build_game_props.py, in its namespace."""


@model("tw_anvil")
def _():
    """An anvil, a fat one: .9 long. Stands on y = 0, its horn along +x."""
    p = Part("Anvil", sharp=40)
    p.box("gun_d", (.62, .12, .44), (0, .06, 0), bevel=.03, taper=.86)
    p.box("gun_d", (.4, .16, .28), (0, .19, 0), bevel=.03, taper=.8)
    p.box("gun", (.66, .2, .34), (-.02, .37, 0), bevel=.035)
    p.box("gun_l", (.64, .025, .32), (-.02, .475, 0), bevel=.01)
    p.lathe("gun", [(.0, .0), (.145, .0), (.13, .12), (.09, .26), (.035, .38), (.0, .4)], 16, at=(.28, .4, 0), rot=(0, 0, -86))
    p.box("gun", (.2, .09, .3), (-.4, .42, 0), bevel=.025)
    return [p]


@model("tw_piano")
def _():
    """A small upright piano, 1.5 wide, candlesticks and all. Keys to +z. It has not been tuned."""
    p = Part("Piano", sharp=45)
    p.box("mahog", (1.5, 1.16, .5), (0, .66, -.1), bevel=.035)
    p.box("mahog_d", (1.6, .08, .6), (0, 1.27, -.1), bevel=.025)
    p.box("mahog_d", (1.56, .14, .6), (0, .07, -.08), bevel=.025)
    p.box("mahog", (1.5, .1, .36), (0, .66, .26), bevel=.025)
    for s in (-1, 1):
        p.lathe("mahog_d", [(.0, .0), (.07, .0), (.045, .1), (.06, .3), (.04, .5), (.06, .62), (.0, .62)], 12, at=(s * .68, .02, .38))
        p.box("mahog_d", (.08, .18, .36), (s * .73, .78, .26), bevel=.025)
        p.lathe("gold", [(.0, .0), (.07, .0), (.025, .03), (.02, .1), (.045, .12), (.0, .12)], 12, at=(s * .55, 1.31, -.02))
        p.lathe("cream", [(.0, .0), (.022, .0), (.02, .16), (.0, .17)], 10, at=(s * .55, 1.42, -.02))
        p.ball("lamp", (.018, .04, .018), (s * .55, 1.63, -.02), seg=8, rings=6)
        p.plate("mahog_l" if "mahog_l" in PAL else "crust_d", round_rect(.44, .4, .05), .03, (s * .42, 1.0, .16), bevel=.012)
    p.box("white", (1.36, .035, .26), (0, .728, .29), bevel=.008)
    for i in range(18):
        p.box("cloud_g", (.006, .037, .26), (-.68 + .0756 * i, .729, .29), bevel=0)
    for i in range(17):
        if i % 7 in (2, 6):
            continue
        p.box("black", (.038, .04, .15), (-.68 + .0756 * (i + 1), .757, .235), bevel=.008)
    p.box("cream", (.5, .34, .015), (0, 1.02, .175), (-10, 0, 0), bevel=.004)
    for k in range(4):
        p.box("black_l", (.4, .008, .004), (0, .92 + .06 * k, .195 - .0105 * k), (-10, 0, 0), bevel=0)
    return [p]


@model("tw_mattress")
def _():
    """Her best mattress, on a tea trolley: 2.2 by 2.2, striped, buttoned. The handle is at +z; the top is at .78."""
    p = Part("Bed", sharp=60)
    n = 9
    for i in range(n):
        x = -1.0 + 2.0 * i / (n - 1)
        r = .135 if i % 2 else .15
        p.tube("pink_l" if i % 2 else "white", [(x, .6, -1.0), (x, .66, -.6), (x, .67, 0), (x, .66, .6), (x, .6, 1.0)], [.1, r, r + .012, r, .1], 12, 3)
    for sz in (-1, 1):
        p.tube("pink", [(-1.06, .62, sz * 1.03), (0, .64, sz * 1.08), (1.06, .62, sz * 1.03)], .06, 10, 3)
    for sx in (-1, 1):
        p.tube("pink", [(sx * 1.1, .62, -1.0), (sx * 1.14, .64, 0), (sx * 1.1, .62, 1.0)], .06, 10, 3)
    for x in (-.5, 0, .5):
        for z in (-.5, 0, .5):
            p.ball("violet", (.05, .025, .05), (x, .815, z), seg=10, rings=6)
    q = Part("Cart", sharp=45)
    q.box("wood", (1.9, .07, 1.9), (0, .43, 0), bevel=.02)
    for sx in (-1, 1):
        for sz in (-1, 1):
            q.ring("gold_d", .15, .035, (sx * .82, .19, sz * .82), (0, 90, 0), seg=16)
            q.disc("sun", .1, .04, (sx * .82, .19, sz * .82), (0, 0, 90), seg=12)
            q.box("wood_d", (.08, .26, .08), (sx * .72, .32, sz * .82), bevel=.015)
        q.tube("wood_d", [(sx * .6, .42, .9), (sx * .6, .75, 1.32), (sx * .55, 1.0, 1.5)], .035, 9)
    q.tube("red", [(-.58, 1.0, 1.5), (0, 1.02, 1.52), (.58, 1.0, 1.5)], .05, 10)
    return [p, q]


@model("tw_pillow")
def _():
    """A fat pillow, .9 wide, corners up. Tint it. It lies flat, its middle at .16."""
    p = Part("Pillow", sharp=70)
    p.ball("tint", (.42, .15, .32), (0, .16, 0), seg=22, rings=12)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.ball("tint", (.15, .055, .12), (sx * .33, .17, sz * .24), (0, -sx * sz * 38, sx * 8), seg=12, rings=8)
    p.tube("white", [(-.4, .165, .17), (0, .175, .315), (.4, .165, .17)], .014, 6)
    p.tube("white", [(-.4, .165, -.17), (0, .175, -.315), (.4, .165, -.17)], .014, 6)
    p.ball("tint_d", (.03, .018, .03), (0, .305, 0), seg=8, rings=5)
    return [p]


@model("tw_teapot")
def _():
    """Somepony's good teapot, .6 across."""
    p = Part("Pot", sharp=60)
    p.lathe("sky", [(.0, .0), (.14, .0), (.15, .03), (.27, .16), (.29, .27), (.24, .39), (.13, .46), (.0, .46)], 22)
    p.lathe("white", [(.0, .45), (.15, .45), (.13, .49), (.05, .52), (.0, .52)], 20)
    p.ball("gold", .038, (0, .55, 0), seg=10, rings=7)
    p.tube("sky", [(.24, .2, 0), (.38, .24, 0), (.42, .38, 0), (.5, .43, 0)], [.06, .045, .035, .032], 10)
    p.tube("white", [(-.25, .35, 0), (-.42, .38, 0), (-.44, .2, 0), (-.26, .14, 0)], .03, 10)
    for k in range(6):
        a = math.tau * k / 6 + .3
        p.ball("pink", (.04, .04, .018), (.283 * math.cos(a), .27, .283 * math.sin(a)), (0, 90 - math.degrees(a), 0), seg=8, rings=5)
    return [p]


@model("tw_fish")
def _():
    """A goldfish in his bowl. He is as surprised as you are."""
    p = Part("Bowl")
    p.lathe("glass", [(.0, .0), (.16, .0), (.29, .13), (.31, .27), (.24, .42), (.2, .46), (.23, .48)], 22)
    p.lathe("sky", [(.0, .03), (.15, .03), (.265, .14), (.285, .27), (.25, .34), (.0, .34)], 22)
    p.ball("orange", (.1, .07, .05), (0, .37, .02), (0, 20, 14), seg=14, rings=9)
    p.plate("orange_d", [(.0, .0), (-.11, .08), (-.08, .0), (-.11, -.08)], .02, (-.08, .355, .05), (0, 20, 14), bevel=.006)
    for s in (-1, 1):
        p.ball("white", .024, (.065, .39, .02 + s * .035), seg=8, rings=6)
        p.ball("black", .013, (.082, .392, .02 + s * .042), seg=8, rings=6)
    return [p]


@model("tw_tub")
def _():
    """A bathtub on four gold feet, 1.3 long, somepony's bath still in it."""
    p = Part("Tub", sharp=60)
    M = xf((0, .16, 0), (0, 0, 0), (1.55, 1.0, 1.0))
    p.lathe("white", [(.0, .0), (.27, .0), (.38, .14), (.41, .44), (.45, .47), (.43, .5), (.37, .46), (.34, .2), (.0, .1)], 26, M=M)
    p.lathe("sky_l" if "sky_l" in PAL else "sky", [(.0, .4), (.37, .4)], 26, M=M)
    rng = random.Random(4)
    for k in range(11):
        a = rng.random() * math.tau
        r = rng.random() ** .5
        p.ball("white", .06 + .06 * rng.random(), (.42 * r * math.cos(a), .59, .24 * r * math.sin(a)), seg=10, rings=7)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.tube("gold", [(sx * .4, .2, sz * .22), (sx * .5, .12, sz * .28), (sx * .52, .03, sz * .3)], [.045, .03, .045], 8)
    p.tube("gold", [(.62, .6, 0), (.62, .78, 0), (.52, .82, 0), (.48, .74, 0)], .026, 8)
    p.ball("sun", (.09, .07, .07), (-.1, .66, .1), seg=12, rings=8)
    p.ball("sun", .05, (-.03, .74, .1), seg=10, rings=7)
    p.ball("orange", (.03, .012, .022), (.025, .735, .1), seg=8, rings=5)
    return [p]
