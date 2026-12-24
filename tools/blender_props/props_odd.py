"""Odd things hidden in the valley (world/odd_things.gd). Run by build_game_props.py, in its namespace."""


@model("odd_door")
def _():
    """A front door for something no taller than a hoof, .5 wide and .62 high, to lean on a stump: origin on
    the ground, front +z. Leaf: the door itself, hinged at its left. Behind it: warm light, and a wall."""
    p = Part("Frame", sharp=45)
    p.plate("sun", [(-.2, .05), (.2, .05), (.2, .4)] + [(.2 * math.cos(math.pi * i / 10), .4 + .17 * math.sin(math.pi * i / 10)) for i in range(1, 10)] + [(-.2, .4)], .03, M=xf((0, 0, .02)), bevel=.004)
    p.tube("wood_d", [(-.23, .02, .06), (-.23, .4, .06)] + [(-.23 * math.cos(math.pi * i / 10), .4 + .2 * math.sin(math.pi * i / 10), .06) for i in range(1, 10)] + [(.23, .4, .06), (.23, .02, .06)], .035, 7, 1)
    p.box("stone", (.56, .07, .26), (0, .03, .16), bevel=.025)
    p.box("red", (.3, .02, .14), (0, .072, .2), bevel=.006)
    p.tube("wood_d", [(.33, .06, .1), (.33, .36, .1)], .014, 6, 1)
    p.box("cream", (.15, .1, .1), (.33, .4, .11), bevel=.02)
    q = Part("Leaf", pivot=(-.2, 0, .07), sharp=45)
    pts = [(-.195, .07), (.195, .07), (.195, .4)] + [(.195 * math.cos(math.pi * i / 10), .4 + .165 * math.sin(math.pi * i / 10)) for i in range(1, 10)] + [(-.195, .4)]
    q.plate("teal", pts, .045, M=xf((0, 0, .07)), bevel=.01)
    for y in (.17, .32):
        q.box("teal_d", (.27, .1, .02), (0, y, .095), bevel=.008)
    q.ball("gold", (.02, .02, .02), (.14, .27, .11))
    q.ball("gold", (.034, .034, .014), (0, .44, .1))
    return [p, q]


@model("odd_sprite")
def _():
    """A small round thing with large eyes and four wings, .34 across, tint. It is hungry. Origin at its
    middle, front +z. WingL, WingR flap about x -.1 and .1."""
    p = Part("Body", sharp=80)
    p.ball("tint", (.165, .155, .16), (0, 0, 0), seg=18, rings=12)
    p.ball("tint_l", (.11, .085, .05), (0, -.06, .115), seg=14, rings=8)
    for s in (-1, 1):
        p.ball("white", (.06, .072, .035), (.066 * s, .035, .125), seg=14, rings=8)
        p.ball("night_d", (.03, .04, .02), (.056 * s, .032, .152), seg=10, rings=6)
        p.ball("white", (.01, .012, .008), (.066 * s, .05, .169), seg=6, rings=4)
        p.ball("tint_d", (.03, .02, .035), (.06 * s, -.145, .04), seg=8, rings=5)
        p.tube("tint_d", [(.03 * s, .14, .02), (.055 * s, .21, .03), (.085 * s, .225, .05)], .008, 5, 3)
        p.ball("tint_d", (.018, .018, .018), (.088 * s, .228, .052), seg=8, rings=5)
    p.tube("night_d", [(-.03, -.045, .163), (0, -.056, .166), (.03, -.045, .163)], .006, 5, 3)
    out = [p]
    for s, n in ((-1, "WingL"), (1, "WingR")):
        w = Part(n, pivot=(.1 * s, .06, -.06), sharp=60)
        w.ball("white", (.13, .012, .07), (.21 * s, .12, -.08), seg=12, rings=5, rot=(0, 0, 28 * s))
        w.ball("white", (.09, .01, .05), (.19 * s, .03, -.1), seg=12, rings=5, rot=(0, 0, -4 * s))
        out.append(w)
    return out


@model("odd_gnome")
def _():
    """A garden gnome, .72 high, front +z, origin on the ground. He smiles. He has always been smiling. On
    his belt buckle: the smiling sun."""
    p = Part("Gnome", sharp=70)
    p.lathe("leaf_d", [(0, 0), (.17, 0), (.18, .04), (.15, .07), (0, .07)], 16)
    for s in (-1, 1):
        p.ball("bark", (.07, .05, .1), (.075 * s, .1, .05), seg=12, rings=7)
    p.lathe("sky", [(0, .1), (.13, .1), (.165, .19), (.15, .31), (.1, .39), (0, .4)], 18)
    p.ring("bark", .163, .017, (0, .21, 0), seg=20, rs=6)
    p.ball("gold", (.045, .045, .018), (0, .21, .165), seg=14, rings=7)
    for k in range(8):
        a = math.tau * k / 8
        p.ball("gold", (.012, .012, .01), (.055 * math.cos(a), .21 + .055 * math.sin(a), .163), seg=6, rings=4)
    for s in (-1, 1):
        p.tube("sky", [(.13 * s, .33, .02), (.19 * s, .25, .06), (.12 * s, .2, .15)], .036, 8, 3)
        p.ball("mesa_c", (.035, .035, .035), (.11 * s, .2, .165), seg=10, rings=6)
    p.ball("mesa_c", (.105, .1, .1), (0, .44, .01), seg=16, rings=10)
    p.ball("white", (.11, .13, .07), (0, .36, .075), seg=14, rings=9)
    p.ball("white", (.06, .035, .035), (-.045, .418, .112), seg=10, rings=6, rot=(0, 0, 16))
    p.ball("white", (.06, .035, .035), (.045, .418, .112), seg=10, rings=6, rot=(0, 0, -16))
    p.ball("pink", (.03, .028, .03), (0, .446, .118), seg=10, rings=6)
    for s in (-1, 1):
        p.ball("night_d", (.013, .02, .01), (.042 * s, .478, .102), seg=8, rings=5)
        p.ball("pink", (.022, .015, .012), (.075 * s, .445, .088), seg=8, rings=5)
    p.tube("red_d", [(-.03, .395, .148), (0, .384, .152), (.03, .395, .148)], .007, 5, 3)
    p.lathe("red", [(.125, .49), (.13, .51), (.1, .56), (.055, .66), (.018, .74), (0, .76)], 16)
    return [p]


@model("odd_scope")
def _():
    """A periscope out of a lid in the grass. Lid: a round green hatch .7 across, hinged at the back. Scope:
    the pipe, 1.0 high with its eye to +z, from y 0 (slide it down 1.1 to hide it). Origin on the ground."""
    p = Part("Rim", sharp=45)
    p.ring("stone", .34, .035, (0, .01, 0), seg=22, rs=7)
    p.lathe("night_d", [(.33, .015), (0, .015)], 20)
    l = Part("Lid", pivot=(0, .04, -.34), sharp=45)
    l.lathe("leaf_d", [(0, .035), (.33, .035), (.35, .06), (.33, .085), (0, .1)], 22)
    for k in range(7):
        a = k * 2.4
        l.ball("leaf", (.05, .05, .05), (.2 * math.cos(a), .1, .2 * math.sin(a)), seg=8, rings=5)
    s = Part("Scope", sharp=45)
    s.tube("violet_l", [(0, 0, 0), (0, .9, 0)], .055, 12, 1)
    s.box("violet_l", (.17, .17, .24), (0, .94, .05), bevel=.045)
    s.ball("night_d", (.062, .062, .02), (0, .94, .172), seg=14, rings=7)
    s.ball("sky", (.045, .045, .02), (0, .94, .18), seg=12, rings=6)
    s.ball("white", (.014, .014, .01), (.018, .958, .198), seg=6, rings=4)
    return [p, l, s]
