"""The Crusaders camping out, and what is about at night (game/world/crusader_camp.gd, night_small.gd): from the wiki's pictures of
"Sleepless in Ponyville". A green tent, seven dark stones, half a log. Run by build_game_props.py, in its namespace. Only
colors the palette has already."""


@model("camp_tent")
def _():
    """The tent, its ridge along x: 3.4 long, 2.7 wide, 2.0 high. It is open at +x, one flap folded back. Its +z side is flat and
    empty: the shadows go there (a sheet of its own, laid on by the game)."""
    p = Part("Tent", sharp=30)
    ang = math.degrees(math.atan2(2.0, 1.35))
    for s in (1, -1):
        p.box("pine", (3.4, .035, 2.42), (0, 1.0, s * .675), (s * ang, 0, 0), bevel=.012)
        # Hems, and a patch.
        p.box("pine_d", (3.44, .05, .13), (0, .1, s * 1.285), (s * ang, 0, 0), bevel=.015)
        for x in (-1.68, 1.68):
            p.box("pine_d", (.1, .055, 2.42), (x, 1.0, s * .675), (s * ang, 0, 0), bevel=.015)
    p.tube("pine_d", [(-1.76, 2.02, 0), (0, 1.985, 0), (1.76, 2.02, 0)], .045, 7, 3)
    # The back wall, and a flap at the mouth turned round on itself.
    p.plate("pine_d", [(-1.3, .02), (1.3, .02), (0, 1.96)], .03, (-1.64, 0, 0), (0, 90, 0), bevel=.008)
    p.plate("pine", [(0, 0), (.52, .02), (.12, 1.5), (0, 1.9)], .03, (1.7, .02, -1.22), (0, 62, 0), bevel=.008)
    p.box("pine_d", (3.2, .03, 2.4), (0, .025, 0), bevel=.01)
    # What they brought: a quilt, a pillow too many.
    p.box("pink", (1.7, .1, .62), (-.4, .1, -.45), (0, 4, 0), bevel=.04, seg=2)
    p.box("violet_l", (1.7, .1, .62), (-.35, .1, .3), (0, -5, 0), bevel=.04, seg=2)
    p.box("cream", (.36, .13, .5), (-1.15, .17, -.42), (0, 8, 4), bevel=.05, seg=2)
    p.box("white", (.36, .13, .5), (-1.15, .17, .3), (0, -12, 4), bevel=.05, seg=2)
    # Poles, pegs and the lines to them.
    for x in (-1.72, 1.72):
        p.tube("wood_l", [(x, -.05, 0), (x, 2.12, 0)], .035, 7, 1)
        q = 1 if x > 0 else -1
        p.tube("straw_d", [(x, 2.05, 0), (x + q * .95, .06, 0)], .011, 4, 1)
        p.tube("wood_d", [(x + q * 1.0, -.08, 0), (x + q * .92, .14, 0)], .026, 5, 1)
    for x in (-1.5, 0, 1.5):
        for s in (1, -1):
            p.tube("wood_d", [(x, -.08, s * 1.5), (x, .1, s * 1.42)], .022, 5, 1)
            p.tube("straw_d", [(x, .09, s * 1.42), (x, .14, s * 1.28)], .01, 4, 1)
    return [p]


@model("camp_fire")
def _():
    """Seven stones in a ring, .75 across, crossed sticks burned black in the middle. Glow: the embers under them."""
    p, g = Part("Ring", sharp=46), Part("Glow")
    for i in range(7):
        a = math.tau * i / 7
        p.rock(["stone_d", "stone_dd"][i % 2], (.44, .27, .34), (math.sin(a) * .72, .08, math.cos(a) * .72), (0, -math.degrees(a) + 90, 0), seed=i + 11, n=11, bevel=.05)
    for k in range(6):
        a = math.tau * k / 6 + .3
        r = .5 + .08 * (k % 3)
        p.tube(["wood_dd", "bark_d", "bark"][k % 3], [(math.sin(a) * r, .05, math.cos(a) * r), (-math.sin(a) * .12, .28 + .03 * (k % 2), -math.cos(a) * .12)], (.06, .042), 7, 1)
    for k, (x, z, s) in enumerate(((0, 0, .15), (.17, .1, .1), (-.15, .09, .11), (.05, -.18, .1), (-.1, -.12, .08), (.22, -.06, .07))):
        g.rock("lamp", (s * 2, s * 1.2, s * 2), (x, .07, z), seed=k + 2, n=9, bevel=.03)
    return [p, g]


@model("camp_log")
def _():
    """Half a tree trunk to sit on: 1.7 long, .52 high, along x. Bark, pale ends with rings, a stub."""
    p = Part("Log", sharp=40)
    p.lathe("bark", [(0, -.85), (.25, -.85), (.275, -.8), (.26, -.3), (.285, .2), (.265, .8), (.25, .85), (0, .85)], 13, (0, .25, 0), (0, 0, 90), wave=.018, waves=5)
    for s in (-1, 1):
        for k, r in enumerate((.235, .165, .09)):
            p.disc(["plank_l", "plank", "plank_d"][k], r, .012 + .006 * k, (s * .852, .25, 0), (0, 0, 90), 14, .003)
    p.tube("bark_d", [(.3, .42, .1), (.38, .6, .2)], (.06, .045), 7, 1)
    p.disc("plank_l", .043, .012, (.383, .605, .204), (35, 0, -20), 8, .002)
    for x, z in ((-.4, .16), (.05, .2), (.55, .12)):
        p.ball("leaf", (.12, .03, .07), (x, .47 - abs(z) * .3, z), (20, 30 * x, 0), 8, 5)
    return [p]


@model("camp_stick")
def _():
    """A twig, 1.5 long along +z from the hoof, and a marshmallow on the end of it (the part Mallow: the game browns it)."""
    p, m = Part("Twig"), Part("Mallow", (0, .0, 1.46), sharp=60)
    p.tube("bark", [(0, 0, 0), (.02, .02, .5), (-.01, .0, 1.0), (0, .0, 1.62)], (.022, .012), 6, 3)
    p.tube("bark", [(.015, .02, .55), (.1, .07, .7)], (.012, .007), 5, 1)
    m.lathe("tint", [(0, -.09), (.055, -.09), (.08, -.065), (.082, .05), (.06, .085), (0, .088)], 14, (0, 0, 1.46), (90, 0, 0))
    return [p, m]


@model("camp_bin")
def _():
    """A bin of the town's: ribbed, dented, 1.0 high. Its lid is a part of its own. A fish's bones hang out of it."""
    p, l = Part("Bin", sharp=40), Part("Lid", (0, .98, -.3), sharp=40)
    p.lathe("iron", [(0, .02), (.29, .02), (.3, .05), (.31, .3), (.33, .33), (.315, .36), (.33, .7), (.35, .73), (.335, .76), (.35, .95), (.375, .98), (.34, .985), (.33, .9), (0, .5)], 18)
    for s in (-1, 1):
        p.tube("iron_d", [(s * .34, .62, -.1), (s * .43, .6, 0), (s * .34, .62, .1)], .02, 5, 3)
    l.lathe("iron", [(0, 1.11), (.16, 1.1), (.33, 1.03), (.385, 1.0), (.385, .97), (.35, .98), (0, 1.05)][::-1], 18)
    l.tube("iron_d", [(-.09, 1.09, 0), (-.06, 1.17, 0), (.06, 1.17, 0), (.09, 1.09, 0)], .02, 5, 3)
    return [p, l]


@model("camp_coon")
def _():
    """A raccoon, .5 long and .42 high, facing +z: gray, a black mask, white brows, a ringed tail that is a part of its own."""
    p, t = Part("Coon", sharp=60), Part("Tail", (0, .17, -.2), sharp=60)
    p.ball("gun_l", (.15, .14, .21), (0, .2, -.04), seg=16, rings=10)
    p.ball("cloud_gl", (.11, .1, .15), (0, .16, .04), seg=14, rings=8)
    p.ball("gun_l", (.135, .115, .12), (0, .36, .16), seg=16, rings=10)
    for s in (-1, 1):
        p.ball("white", (.06, .022, .03), (s * .055, .418, .246), (0, 0, s * -12), 10, 6)
        p.ball("black", (.062, .036, .034), (s * .062, .375, .25), (0, 0, s * -16), 10, 7)
        p.ball("white", (.016, .017, .01), (s * .056, .38, .283), seg=8, rings=6)
        p.ball("black", (.009, .011, .006), (s * .054, .38, .292), seg=6, rings=5)
        p.lathe("gun", [(.04, 0), (.036, .04), (0, .07)], 8, M=aim((s * .085, .44, .13), (s * .115, .52, .12)))
        p.ball("white", (.05, .035, .04), (s * .04, .325, .255), seg=9, rings=6)
        for z in (-.13, .1):
            p.tube("black", [(s * .085, .13, z), (s * .09, .02, z + .02)], (.036, .03), 7, 1)
    p.ball("black", (.02, .016, .014), (0, .345, .296), seg=8, rings=5)
    pts = [(0, .17, -.2), (0, .2, -.32), (0, .28, -.42), (0, .4, -.47), (0, .52, -.45)]
    for k in range(4):
        for h in range(2):
            a, b = Vector(pts[k]), Vector(pts[k + 1])
            q = a.lerp(b, .25 + h * .5)
            r = [.05, .064, .072, .076, .074, .066, .054, .036][k * 2 + h]
            t.ball("black" if h else "cloud_g", (r, r * .82, r), tuple(q), (-30 - 25 * k, 0, 0), 10, 7)
    return [p, t]
