"""Derpy's round (game/char_games/derpyhooves.gd): three letter boxes and their letters, told apart by color and by what is
drawn on them (an apple, a balloon, a diamond: Applejack's, Pinkie Pie's, Rarity's marks), the black thundercloud's bolt and
the parcel she can not see past ("The Last Roundup", "The Point of No Return"). Run by build_game_props.py, in its namespace."""

POST = {"a": ("leaf", "leaf_d", "leaf_l"), "b": ("pink", "pink_d", "pink_l"), "c": ("blue", "blue_d", "sky")}


def emblem(p, which, s, at, rot=(0, 0, 0), d=.03):
    """Whose it is, `s` metres high, facing +z."""
    q = Part("t")
    if which == "a":
        pts = [(math.sin(a) * .46 * (1 + .12 * math.cos(2 * a)), math.cos(a) * .44 * (.98 if math.cos(a) < .75 else .8) - .06) for a in [math.tau * i / 20 for i in range(20)]]
        q.plate("red", pts, d / s, bevel=.02)
        q.tube("bark_d", [(0, .26, .02), (.03, .4, .03), (.08, .5, .03)], .03, 6, 2)
        q.leaf("leaf", .28, .15, (.05, .36, .03), (0, 0, -62), .1, rows=3)
    elif which == "b":
        q.ball("sun", (.32, .38, .1), (0, .12, 0), seg=16, rings=9)
        q.plate("sun_d", [(-.06, -.32), (.06, -.32), (0, -.23)], d / s, bevel=.004)
        q.tube("blue", [(0, -.3, .01), (.05, -.38, .01), (-.04, -.46, .01), (.02, -.54, .01)], .022, 5, 3)
        q.ball("sun_l", (.07, .1, .03), (-.13, .25, .085), (0, 0, -24), 8, 5)
    else:
        q.plate("sky", [(0, .5), (-.32, 0), (0, -.5), (.32, 0)], d / s, bevel=.02)
        q.plate("water_ll", [(0, .5), (-.32, 0), (0, -.06)], .02, (0, 0, d / s * .5 + .004), bevel=.004)
        q.plate("blue", [(0, -.5), (.32, 0), (0, -.06)], .02, (0, 0, d / s * .5 + .004), bevel=.004)
    p.add(q.v, q.f, [q.mats[m] for m in q.m], xf(at, rot, (s, s, s)))


def letter_box(which):
    main, dark, light = POST[which]
    p = Part("Box", sharp=44)
    p.tube("wood_d", [(0, -.4, 0), (.012, .4, 0), (-.01, .98, 0)], [.085, .075, .07], 8, 3)
    for a in (40, 170, 290):
        A = math.radians(a)
        grass_tuft(p, (math.sin(A) * .1, 0, math.cos(A) * .1), .2, 4, a)
    p.beam("wood_dd", (0, .74, .02), (0, .97, .27), .055)
    p.box("wood", (.46, .05, .78), (0, 1.0, 0), bevel=.012)
    # A loaf of a box, a rounded top; deep enough for a parcel.
    def arch(w, h, n=9):
        return [(-w, 0)] + [(-w * math.cos(math.pi * i / n), h - w + w * math.sin(math.pi * i / n)) for i in range(n + 1)] + [(w, 0)]
    pts = list(reversed(arch(.27, .58)))
    n = len(pts)
    v = [(x, 1.03 + y, z) for z in (-.42, .4) for (x, y) in pts]
    p.add(v, [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)], main)
    p.add([(x, 1.03 + y, -.42) for (x, y) in pts], [list(reversed(range(n)))], dark)
    p.add([(x * .92, 1.045 + y * .95, .3) for (x, y) in pts], [list(range(n))], "black")
    for z, k in ((-.42, light), (-.06, light), (.385, light)):
        p.tube(k, [(x * 1.03, 1.03 + y * 1.015, z) for (x, y) in arch(.27, .58)], .026, 6, 1)
    for s in (-1, 1):
        q = Part("t")
        emblem(q, which, .3, (0, 0, 0))
        p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((s * .275, 1.27, -.2), (0, 90 * s, 0)))
    # The door, hung from its foot; the plate on it with whose box it is.
    d = Part("Door", (0, 1.04, .41), sharp=44)
    d.plate(main, arch(.265, .565), .035, (0, 1.035, .415), bevel=.01)
    d.disc("white", .205, .02, (0, 1.3, .43), (90, 0, 0), 24, .006)
    emblem(d, which, .33, (0, 1.3, .455))
    d.ball("gold", .028, (0, 1.565, .45), seg=8, rings=5)
    f = Part("Flag", (.3, 1.2, .1), sharp=40)
    f.disc("gold_d", .035, .03, (.285, 1.2, .1), (0, 0, -90), 10, .006)
    f.box("red", (.022, .4, .045), (.31, 1.36, .1), bevel=.006)
    f.box("red", (.024, .16, .22), (.31, 1.5, .2), bevel=.012)
    return [p, d, f]


for _w in "abc":
    model("pm_box_" + _w)(lambda w=_w: letter_box(w))


def big_letter(which):
    """.9 x .62, .05 thick, standing on nothing, centred, its face to +z: a bold edge in the box's color, the mark in the middle
    of both sides."""
    main, dark, light = POST[which]
    p = Part("Letter", sharp=40)
    p.plate(main, round_rect(.9, .62, .06), .04, bevel=.012)
    for s in (0, 180):
        q = Part("t")
        q.plate("paper", round_rect(.78, .5, .03), .014, (0, 0, .024), bevel=.004)
        q.tube("paper_d", [(-.37, .23, .034), (0, -.02, .036), (.37, .23, .034)], .009, 4, 1)
        q.disc("white", .175, .012, (0, 0, .03), (90, 0, 0), 20, .004)
        emblem(q, which, .3, (0, 0, .048), d=.02)
        p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((0, 0, 0), (0, s, 0)))
    return [p]


for _w in "abc":
    model("pm_let_" + _w)(lambda w=_w: big_letter(w))


@model("pm_bolt")
def _():
    """A stroke of lightning 5 high, foot at y 0: a jagged ribbon, a white heart in a yellow edge, two forks."""
    p = Part("Bolt", sharp=20)
    def zig(pts, w, k, z):
        for i in range(len(pts) - 1):
            (x0, y0), (x1, y1) = pts[i], pts[i + 1]
            w0, w1 = w * (.35 + .65 * y0 / 5), w * (.35 + .65 * y1 / 5)
            for f in (1, -1):
                v = [(x0 - w0, y0, z * f), (x0 + w0, y0, z * f), (x1 + w1, y1, z * f), (x1 - w1, y1, z * f)]
                p.add(v, [[0, 1, 2, 3] if f > 0 else [3, 2, 1, 0]], k)
            v = [(x0, y0, -w0), (x0, y0, w0), (x1, y1, w1), (x1, y1, -w1)]
            for q in ([0, 1, 2, 3], [3, 2, 1, 0]):
                p.add(v, [q], k)
    main = [(0, 0), (.22, .8), (-.12, .95), (.2, 1.9), (-.2, 2.1), (.12, 3.1), (-.22, 3.3), (.06, 4.3), (-.1, 5.0)]
    zig(main, .24, "tint", .012)
    zig(main, .12, "tint_l", .022)
    zig([(.75, 1.2), (.5, 1.7), (.62, 1.8), (.15, 2.4)], .15, "tint", .012)
    zig([(-.8, 2.3), (-.5, 2.8), (-.6, 2.95), (-.1, 3.5)], .15, "tint", .012)
    return [p]


@model("pm_parcel")
def _():
    """A parcel far too big for her, 1.5 x 1.2 x 1.3, foot at y 0: brown paper, string, stamps, a big arrow for which way is
    up on two sides, and it points down."""
    p = Part("Parcel", sharp=40)
    p.box("wood_l", (1.5, 1.2, 1.3), (0, .6, 0), bevel=.05, seg=2)
    for w, at, rot in (((1.53, .07, .02), (0, .6, .66), (0, 0, 0)), ((1.53, .07, .02), (0, .6, -.66), (0, 0, 0)), ((.07, 1.22, .02), (-.3, .6, .66), (0, 0, 0)),
                       ((.07, 1.22, .02), (-.3, .6, -.66), (0, 0, 0)), ((.07, .02, 1.34), (-.3, 1.205, 0), (0, 0, 0)), ((.02, .07, 1.34), (.757, .6, 0), (0, 0, 0)), ((.02, .07, 1.34), (-.757, .6, 0), (0, 0, 0))):
        p.box("red", w, at, rot, bevel=.004)
    for s in (0, 180):
        q = Part("t")
        q.plate("red_d", [(0, -.24), (.2, 0), (.08, 0), (.08, .22), (-.08, .22), (-.08, 0), (-.2, 0)], .02, (.33, .92 - .06, .655), bevel=.004)
        q.box("white", (.3, .34, .015), (-.52, .3, .655), (0, 0, 4), bevel=.004)
        emblem(q, "b", .22, (-.52, .32, .675), (0, 0, 4))
        q.box("paper", (.44, .24, .012), (.34, .3, .655), (0, 0, -3), bevel=.004)
        for y in (.34, .28):
            q.box("black_l", (.3, .022, .012), (.34, y, .665), (0, 0, -3), bevel=.002)
        p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((0, 0, 0), (0, s, 0)))
    q = Part("t")
    bow_shape(q, "red", "red_d", "red", .75, False)
    p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((-.3, 1.24, 0), (-90, 0, 0)))
    return [p]


@model("pm_bag")
def _():
    """The mail pony's bag, over a back (its top at y 0): a blue pouch either side with a gold muffin on the flap."""
    p = Part("Bag", sharp=46)
    for s in (-1, 1):
        q = Part("t")
        q.box("blue", (.17, .4, .52), (0, -.24, 0), bevel=.05, seg=2)
        q.box("blue_d", (.2, .22, .56), (.005, -.12, 0), bevel=.04, seg=2)
        q.box("gold", (.02, .035, .56), (.105, -.235, 0), bevel=.006)
        m = Part("t")
        m.plate("gold_l", [(-.06, -.09), (.06, -.09), (.08, 0), (-.08, 0)], .02, bevel=.004)
        m.plate("gold", [(math.cos(math.radians(a)) * .105, math.sin(math.radians(a)) * .09) for a in range(0, 181, 20)], .025, bevel=.006)
        q.add(m.v, m.f, [m.mats[i] for i in m.m], xf((.115, -.12, 0), (0, 90, 0)))
        p.add(q.v, q.f, [q.mats[i] for i in q.m], xf((s * .42, 0, 0), (0, 0 if s > 0 else 180, s * 6)))
    for z in (-.14, .14):
        p.tube("blue_d", [(-.4, -.06, z), (-.26, .03, z), (0, .06, z), (.26, .03, z), (.4, -.06, z)], .035, 6, 3, flat=.45)
    return [p]
