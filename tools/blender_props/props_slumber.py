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
