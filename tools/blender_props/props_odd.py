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


@model("odd_smarty")
def _():
    """Smarty Pants, Twilight's old doll ("Lesson Zero", the wiki's pictures): .72 high, sitting, front +z, origin on
    the ground. Mauve gray cloth, seams with big black stitches, a mane of dark yarn, two buttons that do not match
    for eyes, blue drawers with white dots, a patch. Her head hangs a little to one side."""
    p = Part("Smarty", sharp=70)
    def stitch(a, b, n=4, w=.022):
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        c = d.cross(Vector((0, 0, 1)))
        c = c.normalized() if c.length > .1 else Vector((1, 0, 0))
        for k in range(n):
            q = a.lerp(b, (k + .5) / n)
            p.beam("black", q - c * w, q + c * w, .007, .007, .001)
    # Body and drawers.
    p.lathe("doll", [(0, .02), (.12, .03), (.155, .12), (.14, .22), (.1, .32), (.07, .37), (0, .38)], 18)
    p.lathe("blue", [(.0, .008), (.13, .02), (.167, .11), (.16, .185), (.15, .2)], 18)
    for k in range(11):
        a, y = k * 2.4, .06 + .11 * ((k * 5) % 11) / 11
        r = .163 if y > .08 else .152
        p.ball("white", (.018, .018, .006), (math.sin(a) * r, y, math.cos(a) * r), (0, math.degrees(a), 0), 8, 4)
    # Legs straight out, arms hanging; blunt ends.
    for s in (-1, 1):
        p.tube("doll", [(.08 * s, .08, .06), (.115 * s, .06, .2), (.13 * s, .062, .31)], [.062, .055, .064], 10, 3)
        p.ball("doll_d", (.06, .062, .026), (.133 * s, .064, .325), seg=12, rings=6)
        p.tube("blue", [(.075 * s, .085, .05), (.1 * s, .068, .14)], [.069, .066], 10, 2)
        p.tube("doll", [(.07 * s, .32, .02), (.17 * s, .24, .05), (.19 * s, .13, .11)], [.042, .042, .052], 9, 3)
        p.ball("doll_d", (.045, .03, .045), (.192 * s, .1, .12), seg=10, rings=5)
        stitch((.12 * s, .118, .16), (.135 * s, .125, .27), 3, .016)
    stitch((0, .22, .142), (0, .33, .1), 4)
    p.plate("pink_d", round_rect(.075, .07, .012), .012, (-.075, .275, .112), (-22, -34, 0), .003)
    # Head: a big soft muzzle, over to one side.
    H = xf((0, .37, .01), (6, -8, 13))
    q = lambda x, y, z: tuple(H @ Vector((x, y, z)))
    p.puffs("doll", [((0, .13, 0), (.135, .135, .125)), ((0, .085, .1), (.098, .08, .1))], 18, 11, M=H)
    for s in (-1, 1):
        p.leaf("doll", .15, .1, M=H @ aim((.085 * s, .235, -.01), (.17 * s, .37, -.02)), bend=.1, fold=.5, rows=4)
        p.ball("black", .008, q(.03 * s, .1, .198), seg=6, rings=4)
    p.tube("black", [q(-.055, .05, .186), q(0, .035, .2), q(.06, .055, .184)], .006, 5, 3)
    stitch(q(0, .262, .06), q(0, .2, .115), 3)
    stitch(q(.09, .09, .13), q(.115, .16, .075), 3, .016)
    # The buttons.
    for x, r, k, h in ((-.062, .036, "violet_d", "white"), (.064, .028, "black_l", "red")):
        M = H @ aim((x, .158, .112), (x * 1.9, .175, .3))
        p.lathe(k, [(0, 0), (r, 0), (r, .012), (r * .8, .016), (r * .7, .011), (0, .011)], 14, M=M)
        for a in (45, 135):
            c, n = math.cos(math.radians(a)) * r * .42, math.sin(math.radians(a)) * r * .42
            p.beam(h, M @ Vector((-c, .013, -n)), M @ Vector((c, .013, n)), .007, .006, .001)
    # Yarn: down over the brow, and down one side of her neck.
    for k in range(7):
        x = -.05 + .016 * k
        p.tube("yarn", [q(x * .4, .27, -.02), q(x, .275, .06), q(x * 1.5 - .02, .21 - .008 * (k % 3), .125)], [.014, .016, .009], 6, 3)
    for k in range(9):
        z = -.03 - .012 * k
        p.tube("yarn", [q(0, .268 - .016 * k, z), q(-.1, .23 - .018 * k, z - .02), q(-.15, .1 - .02 * k + .015 * (k % 3), z + .03)], [.014, .016, .01], 6, 3)
    for k in range(5):
        p.tube("yarn", [(0, .11, -.14), (.05 + .02 * k, .09, -.21), (.1 + .025 * k, .02, -.2 - .02 * (k % 2))], [.016, .016, .009], 6, 3)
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


@model("odd_ball")
def _():
    """One of Pinkie's balls, .44 across, kept in trees all over town "in case of ball emergency" ("It's About
    Time", the wiki's pictures: yellow with orange bands). Origin at its middle."""
    p = Part("Ball", sharp=60)
    r, n = .22, 12
    prof = [(math.sin(math.pi * i / n) * r, -math.cos(math.pi * i / n) * r) for i in range(n + 1)]
    prof[0], prof[-1] = (0, -r), (0, r)
    p.lathe("gold_l", prof, 18, keys=["carrot", "gold_l", "gold_l", "carrot", "gold_l", "pink", "pink", "gold_l", "carrot", "gold_l", "gold_l", "carrot"])
    return [p]


@model("odd_ball_note")
def _():
    """A hollow in a tree, .7 wide, with a pink note on a nail under it. Foot of the hollow at the origin, front +z:
    to be set into a trunk."""
    p = Part("Hollow", sharp=50)
    p.lathe("bark_d", [(0, 0), (.3, 0), (.3, .05), (0, .05)], 16, M=xf((0, .34, -.02), (90, 0, 0), (1, 1, 1.15)))
    p.ring("bark", .3, .075, (0, .34, .03), (90, 0, 0), 16, 6)
    p.box("pink_l", (.36, .26, .015), (.02, -.2, .07), (-4, 0, -5), bevel=.004)
    p.ball("gold", .02, (.02, -.095, .085), seg=6, rings=4)
    # (A ball, an exclamation mark.)
    p.disc("carrot", .06, .01, (-.05, -.21, .078), (86, 0, 0), 12, 0)
    p.box("wood_dd", (.03, .1, .008), (.09, -.18, .084), (-4, 0, -5), bevel=0)
    p.ball("wood_dd", (.018, .018, .008), (.085, -.262, .084), seg=6, rings=4)
    return [p]


@model("odd_cotton")
def _():
    """One of Discord's clouds ("The Return of Harmony", the wiki's pictures: small, cotton-candy pink, and what it
    rains is chocolate milk), 1.7 across. Origin at its middle. Three pieces, to be eaten one at a time: Puff0 to Puff2."""
    out = []
    for k, balls in enumerate((
        [((-.5, 0, 0), (.42, .34, .36)), ((-.72, -.08, .05), (.24, .2, .22)), ((-.3, .2, -.04), (.3, .26, .28))],
        [((.5, -.02, .02), (.44, .32, .36)), ((.76, -.1, -.04), (.22, .18, .2)), ((.34, .2, .06), (.3, .25, .28))],
        [((0, .04, .05), (.42, .4, .4)), ((.04, .32, 0), (.26, .22, .24)), ((0, -.12, .2), (.3, .2, .24))])):
        p = Part("Puff%d" % k, sharp=80)
        p.puffs("pink_l", balls[:2])
        p.puffs("pink", balls[2:])
        out.append(p)
    return out


@model("odd_pin")
def _():
    """A bowling pin, .52 high, white with two red bands ("The Cutie Pox", the wiki's pictures). Origin at its foot."""
    p = Part("Pin", sharp=70)
    p.lathe("white", [(0, 0), (.055, 0), (.075, .06), (.095, .16), (.085, .25), (.05, .335), (.045, .36), (.045, .385), (.058, .43), (.05, .49), (.02, .52), (0, .522)], 14,
            keys=["white", "white", "white", "white", "white", "red", "white", "red", "white", "white", "white"])
    return [p]


@model("odd_pin_sun")
def _():
    """The one that will not fall: like the others, and it smiles."""
    p = BUILDERS["odd_pin"]()[0]
    for s in (-1, 1):
        p.ball("wood_dd", (.011, .017, .008), (s * .024, .19, .092), seg=6, rings=4)
    p.tube("wood_dd", [(math.sin(a) * .045, .155 - math.cos(a) * .035 + .02, .094) for a in [math.radians(x) for x in (-60, -30, 0, 30, 60)]], .006, 5, 2)
    return [p]


@model("odd_bowl")
def _():
    """Apple Bloom's bowling ball, red with a white swirl and three holes, .42 across. Origin at its middle."""
    p = Part("Bowl", sharp=60)
    p.ball("red", .21, seg=18, rings=12)
    p.tube("white", [(math.sin(a) * .211 * math.cos(b), .211 * math.sin(b), math.cos(a) * .211 * math.cos(b)) for a, b in [(k * .55, .75 * math.sin(k * 1.1)) for k in range(12)]], .016, 5, 2, close=False)
    for x, y in ((-.05, .1), (.05, .1), (0, .02)):
        z = math.sqrt(.21 ** 2 - x * x - y * y)
        p.ball("red_d", (.022, .022, .01), (x, y, z), seg=8, rings=4)
    return [p]


@model("odd_lane")
def _():
    """A bowling lane somepony laid in the grass: boards, 1.5 wide, 7.4 along -z from the origin, a gutter each side."""
    p = Part("Lane", sharp=40)
    for k in range(6):
        p.box("wood_l" if k % 2 else "straw", (.24, .08, 7.4), ((k - 2.5) * .25, .02, -3.7), bevel=.01)
    for s in (-1, 1):
        p.box("wood_dd", (.16, .05, 7.4), (s * .86, .02, -3.7), bevel=.01)
        p.box("wood", (.06, .14, 7.4), (s * .97, .05, -3.7), bevel=.015)
    p.box("red", (1.5, .085, .06), (0, .022, -.9), bevel=0)
    for k in range(3):
        p.plate("red_d", [(-.05, -.12), (.05, -.12), (0, .1)], .01, ((k - 1) * .4, .063, -2.4 + .3 * abs(k - 1)), (-90, 0, 0), bevel=0)
    return [p]
