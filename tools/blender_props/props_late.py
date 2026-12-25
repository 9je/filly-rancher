"""The late shift (game/world/late_shift.gd) and the Crusaders' roof over their fire (crusader_camp.gd). Run by
build_game_props.py, in its namespace. Only colors the palette has already."""

SAYS = "SUNNY ACRES"
FACE = "/usr/share/fonts/truetype/roboto-slab/RobotoSlab-Bold.ttf"


@model("late_sign")
def _():
    """A board by the road, 7 wide, its foot at the origin, facing +z. L0..L9 are its letters, the tint: lit one by one by the
    game. The box with the cable is on the right-hand post."""
    p = Part("Board", sharp=40)
    for x in (-2.7, 2.7):
        p.beam("wood_d", (x, -.3, -.12), (x, 3.75, -.12), .2, .2)
        p.beam("wood_d", (x, .05, -1.35), (x, 2.4, -.16), .12, .12)
    p.box("mahog", (7.0, 1.42, .1), (0, 2.75, 0), bevel=.03)
    p.box("maroon_d", (6.72, 1.14, .06), (0, 2.75, .05), bevel=.02)
    for y in (2.07, 3.43):
        p.box("gold_d", (7.1, .1, .2), (0, y, .04), bevel=.03)
    for x in (-3.52, 3.52):
        p.box("gold_d", (.1, 1.46, .2), (x, 2.75, .04), bevel=.03)
    for k in range(15):
        for y in (2.07, 3.43):
            if y > 3 and 5 <= k <= 9:
                continue
            p.ball("gold_l", .045, (-3.36 + k * .48, y, .16), seg=7, rings=5)
    # Theirs, looking over the top of it.
    q = Part("t")
    sunface(q, (0, 0, 0), .78)
    p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((0, 3.86, -.02)))
    # The cable, the box, and a dent where somepony kicks it.
    p.tube("iron_d", [(2.86, 2.1, -.1), (3.0, 1.7, -.06), (2.84, 1.35, -.02)], .03, 6, 3)
    p.box("gun_l", (.42, .56, .22), (2.7, 1.08, .08), bevel=.03)
    p.box("gun", (.34, .47, .03), (2.7, 1.08, .195), (0, 0, 3), bevel=.02)
    p.ball("gun_d", (.09, .07, .02), (2.74, .98, .206), (0, 0, 20), 9, 6)
    p.ball("lamp_red", .03, (2.6, 1.24, .215), seg=8, rings=5)
    out = [p]
    n = 0
    for i, ch in enumerate(SAYS):
        if ch == " ":
            continue
        x = (i - 5) * .6
        l = Part("L%d" % n, (x, 2.75, .1), sharp=40)
        cu = bpy.data.curves.new("t", "FONT")
        cu.body = ch
        cu.font = bpy.data.fonts.load(FACE, check_existing=True)
        cu.size = 1.02
        cu.align_x, cu.align_y = "CENTER", "CENTER"
        cu.extrude = .05
        cu.resolution_u = 2
        o = bpy.data.objects.new("t", cu)
        bpy.context.scene.collection.objects.link(o)
        me = bpy.data.meshes.new_from_object(o)
        bpy.data.objects.remove(o)
        xs = [v.co.x for v in me.vertices]
        k = min(1.0, .54 / (max(xs) - min(xs)))
        l.add([(v.co.x * k, v.co.y, v.co.z) for v in me.vertices], [list(f.vertices) for f in me.polygons], "tint", xf((x, 2.75, .13)))
        out.append(l)
        n += 1
    return out


@model("late_desk")
def _():
    """A folding table 1.7 wide and .82 high, its front at +z: cards in two heaps, an ink pot, a lamp on a hook. Stamp is what he
    brings down on them."""
    p, s = Part("Desk", sharp=40), Part("Stamp", (.5, .95, .1), sharp=50)
    p.box("wood_l", (1.7, .06, .8), (0, .82, 0), bevel=.015)
    p.box("wood_d", (1.62, .09, .72), (0, .765, 0), bevel=.01)
    for x in (-.7, .7):
        p.beam("wood_d", (x, 0, -.36), (x, .76, .3), .06, .05)
        p.beam("wood_d", (x, 0, .36), (x, .76, -.3), .06, .05)
    # Their cloth over the front, and who they are.
    p.box("gold", (1.0, .6, .02), (0, .55, .41), (3, 0, 0), bevel=.008)
    p.box("cream", (1.0, .07, .024), (0, .29, .424), (3, 0, 0), bevel=.004)
    q = Part("t")
    sunface(q, (0, 0, 0), .2)
    p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((0, .57, .42), (3, 0, 0)))
    rng = random.Random(4)
    for x, n in ((-.52, 15), (-.12, 6)):
        for k in range(n):
            p.box(["paper", "paper_d"][k % 2], (.34, .016, .24), (x + rng.uniform(-.015, .015), .86 + k * .017, .02 + rng.uniform(-.015, .015)), (0, rng.uniform(-7, 7), 0), bevel=.002)
    # The picture on the top one: a sky, a hill, a sun.
    y = .86 + 6 * .017
    p.box("water_l", (.3, .006, .2), (-.12, y, .02), bevel=0)
    p.box("leaf_l", (.3, .007, .07), (-.12, y + .001, .085), bevel=0)
    p.disc("gold", .04, .004, (-.05, y + .003, -.03), seg=12, bevel=.001)
    p.lathe("night", [(0, 0), (.055, 0), (.06, .05), (.03, .075), (.03, .1), (0, .1)], 12, (.24, .85, -.2))
    p.tube("white", [(.245, .92, -.2), (.3, 1.12, -.26), (.38, 1.28, -.36)], (.008, .03), 6, 3, flat=.35)
    # A pole at the back corner; the game hangs a light where the lamp is.
    p.tube("iron_d", [(.8, .0, -.44), (.8, 1.75, -.44), (.7, 1.88, -.44), (.56, 1.8, -.44)], .025, 6, 3)
    p.lathe("gun_d", [(.0, 1.8), (.07, 1.76), (.11, 1.66), (.09, 1.66), (0, 1.7)], 12, (.56, 0, -.44))
    p.ball("lamp", .06, (.56, 1.65, -.44), seg=10, rings=7)
    s.lathe("wood_dd", [(0, .2), (.05, .19), (.045, .13), (.025, .08), (.03, .05)], 12, (.5, .86, .1))
    s.box("mahog", (.15, .06, .1), (.5, .885, .1), bevel=.012)
    return [p, s]


@model("late_frog")
def _():
    """A frog sitting up, .3 high, facing +z: the tint, so that it can be gray, and then not."""
    p = Part("Frog", sharp=60)
    p.ball("tint", (.13, .12, .12), (0, .13, -.02), seg=16, rings=10)
    p.ball("tint_l", (.1, .09, .06), (0, .11, .07), seg=12, rings=8)
    p.ball("tint", (.12, .075, .1), (0, .23, .03), seg=16, rings=9)
    for s in (-1, 1):
        p.ball("tint", (.045, .045, .045), (s * .065, .295, .03), seg=10, rings=7)
        p.ball("white", (.031, .034, .02), (s * .069, .3, .06), seg=10, rings=6)
        p.ball("black", (.015, .02, .01), (s * .069, .3, .077), seg=8, rings=5)
        p.ball("tint_d", (.06, .045, .1), (s * .12, .05, -.02), (0, s * 24, 0), 10, 7)
        p.tube("tint", [(s * .08, .12, .07), (s * .1, .03, .12)], (.028, .022), 6, 1)
        p.ball("tint_d", (.045, .014, .05), (s * .105, .014, .145), seg=9, rings=5)
    p.tube("tint_d", [(-.08, .21, .118), (0, .2, .13), (.08, .21, .118)], .006, 5, 2)
    return [p]


@model("camp_awning")
def _():
    """What the Crusaders put up over their fire when it rains: somepony's sheet on four crooked poles, 2.5 across, 2.9 high at the
    back and lower toward the tent, sagging. It is somepony's: there is a sun on it."""
    p, c = Part("Poles", sharp=50), Part("Sheet", sharp=60)
    W, N = 1.28, 8
    high = {(-1, -1): 2.62, (1, -1): 2.5, (-1, 1): 3.05, (1, 1): 3.16}

    def lie(u, v):
        """u, v from -1 to 1: how high the sheet is there."""
        a, b = (u + 1) / 2, (v + 1) / 2
        y = (high[-1, -1] * (1 - a) + high[1, -1] * a) * (1 - b) + (high[-1, 1] * (1 - a) + high[1, 1] * a) * b
        return y - .3 * (1 - u * u) * (1 - v * v) - .07 * (1 - u * u) * abs(v) - .07 * (1 - v * v) * abs(u)

    for (sx, sz), y in high.items():
        p.tube("bark", [(sx * (W + .14), -.1, sz * (W + .12)), (sx * (W + .02), y * .55, sz * (W + .08)), (sx * W, y + .14, sz * W)], (.05, .036), 7, 3)
        p.tube("straw_d", [(sx * W, y, sz * W), (sx * (W + .55), .05, sz * (W + .5))], .011, 4, 1)
        p.ring("straw_d", .045, .014, (sx * W, y + .02, sz * W), seg=9, rs=5)
    for t, k0, k1 in ((.012, "gold", "gold_l"), (-.012, "gold_d", "gold")):
        for i in range(N):
            for j in range(N):
                q = [(-1 + 2 * (i + a) / N, -1 + 2 * (j + b) / N) for a, b in ((0, 0), (0, 1), (1, 1), (1, 0))]
                f = [0, 1, 2, 3] if t > 0 else [3, 2, 1, 0]
                c.add([(u * W, lie(u, v) + t, v * W) for u, v in q], [f], k1 if i % 2 else k0)
    # Their sun on it, seen from below as well; and a patch.
    for t in (.03, -.03):
        q = Part("t")
        sunface(q, (0, 0, 0), .62)
        M = xf((0, 0, 0), (-90 if t > 0 else 90, 0, 0))
        vs = [M @ Vector(v) for v in q.v]
        c.add([(v.x, lie(v.x / W, v.z / W) + t + v.y * .4, v.z) for v in vs], q.f, [q.mats[m] for m in q.m])
    q = Part("t")
    q.box("pink", (.42, .012, .36), (0, 0, 0), bevel=0)
    c.add([(v[0] + .8, lie((v[0] + .8) / W, (v[2] + .7) / W) + .03, v[2] + .7) for v in q.v], q.f, "pink")
    return [p, c]
