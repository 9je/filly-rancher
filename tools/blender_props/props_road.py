"""A straighter road (game/world/our_town.gd, game/world/improve_road.gd). Run by build_game_props.py, in its
namespace. What the show's Our Town looks like, from the gallery of "The Cutie Map - Part 1" (looked at, not
kept): two dead straight rows of the same small plain cottage, tan plaster and a brown thatch, a dusty road
between them, and every pony there with the same smile, a little too wide."""


def _road_face(put, r):
    """The smiling sun as lines on a surface: put(u, v, up) gives a point. Yields (kind, points, radius)."""
    ring = [put(math.sin(a) * r * .72, math.cos(a) * r * .72, 0) for a in [math.tau * i / 28 for i in range(28)]]
    out = [("ring", ring, r * .05)]
    for i in range(13):
        a = math.tau * i / 13
        out.append(("ray", [put(math.sin(a) * r * .84, math.cos(a) * r * .84, 0), put(math.sin(a) * r * 1.0, math.cos(a) * r * 1.0, 0)], r * .05))
    for s in (-1, 1):
        out.append(("eye", [put(s * r * .25, r * (.12 + .05 * k), 0) for k in range(4)], r * .085))
    m = []
    for k in range(11):
        a = math.radians(-66 + 13.2 * k)
        m.append(put(math.sin(a) * r * .46, -math.cos(a) * r * .46 + r * .04, 0))
    out.append(("mouth", m, r * .06))
    return out


ROAD_R, ROAD_W = 1.7, 6.2


@model("rd_roller")
def _():
    """The Mayor's road roller, nose to -z: a drum 6.2 wide and 3.4 high with the smiling sun raised on it, twice
    round, a seat a little too high up, and five gold whistles. "Drum" turns about its own middle; "Wheels" too."""
    d = Part("Drum", pivot=(0, ROAD_R, -2.7), sharp=30)
    M = xf((0, ROAD_R, -2.7), (0, 0, 90))
    h = ROAD_W / 2
    d.lathe("gun_l", [(0, -h + .12), (ROAD_R - .22, -h + .12), (ROAD_R - .1, -h), (ROAD_R, -h + .07), (ROAD_R, h - .07), (ROAD_R - .1, h), (ROAD_R - .22, h - .12), (0, h - .12)], 40, M=M,
            keys=["gun_d", "gun_d", "gold", "gun_l", "gold", "gun_d", "gun_d"])
    for half in (0, 1):
        def on(u, v, up, half=half):
            a = v / ROAD_R + math.pi * half
            q = ROAD_R + .015 + up
            return (u, ROAD_R + math.cos(a) * q, -2.7 + math.sin(a) * q)
        for kind, pts, r in _road_face(on, 2.2):
            d.tube("sun_d" if kind in ("ring", "ray") else "sun", pts, r, 6, 1, close=kind == "ring")
    # The sun again, on both its ends.
    for s in (-1, 1):
        _sunny(d, 1.25, M=xf((s * (h - .95), ROAD_R, -2.7), (0, 90 * s, 0)))
        d.lathe("sun", [(0, 0), (1.18, 0), (1.18, .16), (.9, .28), (0, .32)], 26, M=xf((s * (h - .14), ROAD_R, -2.7), (0, 0, -90 * s)))
    p = Part("Body", sharp=40)
    # The yoke round the drum.
    for s in (-1, 1):
        x = s * (h + .2)
        p.beam("red", (x, ROAD_R, -2.75), (x, ROAD_R + .35, .3), .2, .42, .04)
        p.disc("gold", .3, .3, (x - .15 * s, ROAD_R, -2.7), (0, 0, -90 * s), 12)
        p.beam("red", (x, ROAD_R + .28, .2), (s * .9, 1.75, .9), .22, .4, .04)
    p.box("red", (ROAD_W + .6, .3, .34), (0, ROAD_R + .32, -.55), bevel=.05)
    for k in range(9):
        p.box("cream" if k % 2 else "red_d", (.68, .34, .06), ((k - 4) * .72, ROAD_R + .32, -.74), bevel=.01)
    # The boiler, on its side, and a stack.
    M = xf((0, 2.2, -.45), (90, 0, 0))
    p.lathe("teal", [(0, 0), (.6, 0), (.78, .1), (.8, .3), (.8, 2.5), (.7, 2.7), (0, 2.7)], 20, M=M, keys=["gold", "gold", "teal", "teal", "teal", "gold"])
    for y in (.45, 1.4, 2.35):
        p.lathe("gold", [(.79, y - .06), (.84, y - .05), (.84, y + .05), (.79, y + .06)], 20, M=M)
    p.lathe("gun", [(.17, 0), (.17, 1.0), (.16, 1.35), (.34, 1.6), (.36, 1.72), (.2, 1.72), (.2, 1.4), (0, 1.4)], 12, (0, 2.85, -.05), keys=["gun", "gun", "gold", "gold", "gun_d", "gun_d", "gun_d"])
    # Five whistles on a rail: what it plays.
    p.box("gold_d", (1.9, .1, .16), (0, 3.02, .62), bevel=.02)
    for k in range(5):
        L = .34 + .13 * k
        p.lathe("gold", [(.07, 0), (.085, .05), (.085, L), (.1, L + .03), (.04, L + .1), (0, L + .12)], 9, ((k - 2) * .38, 3.05, .62))
        p.box("wood_dd", (.09, .05, .03), ((k - 2) * .38, 3.05 + L * .6, .54), bevel=0)
    # Deck, seat, wheel.
    p.box("wood", (2.3, .16, 2.1), (0, 1.62, 2.55), bevel=.03)
    for k in range(6):
        p.box("wood_l", (.34, .03, 2.0), ((k - 2.5) * .375, 1.71, 2.55), bevel=.008)
    p.box("wood_dd", (.8, .5, .7), (0, 1.95, 2.7), bevel=.05)
    p.box("violet", (1.0, .2, .9), (0, 2.27, 2.7), bevel=.08, seg=2)
    p.box("violet_d", (1.0, .8, .18), (0, 2.65, 3.15), (12, 0, 0), bevel=.08, seg=2)
    p.beam("gun", (0, 1.7, 1.75), (0, 2.75, 2.0), .09, .09)
    p.ring("wood_dd", .36, .045, (0, 2.78, 2.02), (-62, 0, 0), 16, 6)
    # Their own flag.
    p.tube("cream", [(1.0, 1.7, 3.45), (1.0, 4.6, 3.5)], .035, 6, 1)
    sheet(p, "sun", lambda u, v: (1.0, 3.7 + .8 * v, 3.55 + 1.2 * u + .0), 6, 3, .02)
    w = Part("Wheels", pivot=(0, 1.05, 2.6), sharp=35)
    for s in (-1, 1):
        q = Part("t")
        q.lathe("rubber", [(.62, -.42), (.98, -.42), (1.05, -.3), (1.05, .3), (.98, .42), (.62, .42), (.62, -.42)], 22)
        q.disc("red", .64, .7, (0, -.35, 0), seg=16)
        q.disc("gold", .2, .92, (0, -.46, 0), seg=10)
        for k in range(7):
            a = math.tau * k / 7
            q.box("cream", (.12, .74, .3), (math.sin(a) * .42, 0, math.cos(a) * .42), (0, math.degrees(a), 0), bevel=.02)
        w.add(q.v, q.f, [q.mats[m] for m in q.m], xf((s * 1.62, 1.05, 2.6), (0, 0, 90)))
    return [p, d, w]


@model("rd_print")
def _():
    """What the drum leaves: the smiling sun, 4.4 across, lying on the road, its chin to +z."""
    p = Part("Print", sharp=50)
    for kind, pts, r in _road_face(lambda u, v, up: (u, .0, -v), 2.2):
        p.tube("sun_d" if kind in ("ring", "ray") else "wood_dd", pts, r * 1.25, 6, 1, close=kind == "ring")
    for v in p.v:
        v.y *= .1
    return [p]


@model("rd_slab")
def _():
    """A meter of the straighter road, 6.2 wide along x, its top at 0: smooth, a gold line down each side."""
    p = Part("Slab", sharp=40)
    p.box("cream", (5.5, .3, 1.03), (0, -.15, 0), bevel=0)
    for s in (-1, 1):
        p.box("sun", (.35, .34, 1.03), (s * 2.92, -.15, 0), bevel=0)
    return [p]


@model("rd_front")
def _():
    """One of ten just alike: the front of a small plain cottage, 4.1 wide, 4.5 to the peak, face to +z, foot at the
    origin. Tan plaster, brown thatch, a door hole 1.5 by 2.35. Behind it there is nothing but boards, two props
    and somepony's sun."""
    p = Part("Front", sharp=40)
    W, H, PK, D = 2.05, 2.75, 4.2, .75
    T = "wood_dd"
    for s in (-1, 1):
        p.box("rose", (W - D, H, .12), (s * (W + D) / 2, H / 2, 0), bevel=0)
        p.box("plank_d", (W - D - .04, H, .05), (s * (W + D) / 2, H / 2, -.085), bevel=0)
        p.box(T, (.15, H, .1), (s * (W - .07), H / 2, .08), bevel=0)
        p.box(T, (.13, 2.42, .12), (s * (D + .05), 1.21, .08), bevel=.01)
        # A window with its shutters shut.
        cx = s * 1.4
        p.box("plank", (.62, .72, .06), (cx, 1.5, .09), bevel=.01)
        p.box(T, (.05, .72, .04), (cx, 1.5, .13), bevel=0)
        for y in (1.1, 1.9):
            p.box(T, (.74, .08, .1), (cx, y, .1), bevel=.01)
        p.beam("wood_d", (s * 1.5, 2.5, -.1), (s * 1.5, .0, -1.5), .12, .12)
        p.beam("wood_d", (s * 1.5, .7, -.1), (s * 1.5, .1, -1.45), .09, .09)
    p.box("rose", (2 * D, H - 2.35, .12), (0, (H + 2.35) / 2, 0), bevel=0)
    p.box("plank_d", (2 * D, H - 2.35, .05), (0, (H + 2.35) / 2, -.085), bevel=0)
    p.box(T, (2 * D + .3, .14, .13), (0, 2.42, .08), bevel=.01)
    p.plate("rose", [(-W, H), (W, H), (0, PK)], .12, bevel=0)
    p.plate("plank_d", [(-W, H), (W, H), (0, PK - .02)], .05, (0, 0, -.085), bevel=0)
    p.box(T, (2 * W, .14, .12), (0, H, .08), bevel=.01)
    line = [(-2.5, 2.5), (-1.7, 3.08), (-.85, 3.72), (0, 4.3), (.85, 3.72), (1.7, 3.08), (2.5, 2.5)]
    p.tube("bark", [(x, y, .06) for x, y in line], [.13, .2, .22, .24, .22, .2, .13], 7, 2)
    p.tube("wood", [(x, y + .1, .08) for x, y in line], [.11, .17, .19, .21, .19, .17, .11], 7, 2)
    # The same small sun over every door.
    p.lathe("sun", [(0, 0), (.27, 0), (.27, .05), (0, .07)], 16, (0, 3.2, .06), (90, 0, 0))
    q = [(math.sin(a) * .15, 3.2 - math.cos(a) * .15 + .02, .14) for a in [math.radians(x) for x in (-60, -30, 0, 30, 60)]]
    p.tube(T, q, .018, 5, 1)
    for s in (-1, 1):
        p.ball(T, (.025, .04, .02), (s * .08, 3.27, .135), seg=6, rings=4)
    return [p]


@model("rd_bell")
def _():
    """The Mayor's bell, .5 high, by its handle: rung, it is somepony's day."""
    p = Part("Bell", sharp=50)
    p.lathe("gold", [(.2, 0), (.21, .03), (.15, .1), (.12, .22), (.06, .28), (0, .29)], 16, keys=["gold_d", "gold", "gold", "gold", "gold_l"])
    p.ball("gun_d", .05, (0, .01, 0), seg=8, rings=5)
    p.lathe("wood_dd", [(.03, .28), (.045, .34), (.035, .44), (.05, .5), (0, .53)], 10)
    return [p]


@model("rd_ribbon")
def _():
    """A ribbon to be driven through, 1.5 up, between two posts 7.4 apart along x. "L" and "R" are its halves, each
    hinged at its post."""
    p = Part("Posts")
    for s in (-1, 1):
        p.lathe("gold", [(.22, 0), (.2, .06), (.05, .1), (.045, 1.5), (0, 1.5)], 12, (s * 3.7, 0, 0), keys=["gold_d", "gold", "gold", "gold"])
        p.ball("gold_l", .1, (s * 3.7, 1.58, 0), seg=10, rings=6)
    out = [p]
    for s, n in ((-1, "L"), (1, "R")):
        q = Part(n, pivot=(s * 3.7, 1.35, 0))
        sheet(q, "red", lambda u, v, s=s: (s * 3.7 * (1 - u), 1.24 + .24 * v - .16 * math.sin(math.pi * .5 * u), .03 * math.sin(u * 9)), 10, 1, .015)
        out.append(q)
    q = out[2]
    for k in range(2):
        q.tube("red_d", [(0, 1.2, .03), ((k - .5) * .7, 1.42, .1), ((k - .5) * .62, 1.12, .1), (0, 1.2, .03)], .06, 6, 3, flat=.6)
    return out
