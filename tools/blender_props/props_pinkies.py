"""Too many Pinkies (game/world/pinkie_day.gd): the free fun tent, and what is in it. Run by build_game_props.py, in its
namespace. The tent is Sunny Acres' own, yellow and white. So is the paint."""


def _tilt(a, b, c):
    """The way a flat piece through three corners faces."""
    return (Vector(b) - Vector(a)).cross(Vector(c) - Vector(a)).normalized()


def _cloth(p, keys, quads, thick=.05):
    """Flat cloth, seen from both sides."""
    for k, q in zip(keys, quads):
        n = _tilt(*q[:3]) * thick
        vs = [Vector(v) for v in q] + [Vector(v) - n for v in q]
        m = len(q)
        p.add(vs, [list(range(m)), [m + i for i in range(m)][::-1]] + [[i, i + m, (i + 1) % m + m, (i + 1) % m] for i in range(m)], k)


def _scallops(p, a, b, n, drop, keys):
    """A hem of little half rounds from a to b."""
    A, B = Vector(a), Vector(b)
    for i in range(n):
        u, w = A.lerp(B, i / n), A.lerp(B, (i + 1) / n)
        pts = [u, w] + [u.lerp(w, .5 + .5 * math.cos(math.pi * k / 6)) + Vector((0, -drop * math.sin(math.pi * k / 6), 0)) for k in range(1, 6)]
        _cloth(p, [keys[i % len(keys)]], [pts], .04)


def _flag(p, at, key, h=.9):
    p.beam("wood_d", at, (at[0], at[1] + h, at[2]), .05)
    p.ball("gold", .06, (at[0], at[1] + h, at[2]), seg=8, rings=5)
    p.plate(key, [(.02, h - .08), (.62, h - .26), (.02, h - .46)], .03, at, bevel=.008)


@model("pk_tent")
def _():
    """The free fun tent: 7.6 wide, 7 deep, 6.2 high; its mouth (3.4 wide) is +z. Yellow and white, a sun over the door."""
    p = Part("Tent", sharp=30)
    W, D, H, T = 3.8, 3.5, 2.7, 5.2
    n = 6
    cols = ["sun", "cream"]
    for k in range(n):
        a, b = -W + 2 * W * k / n, -W + 2 * W * (k + 1) / n
        ta, tb = -.9 + 1.8 * k / n, -.9 + 1.8 * (k + 1) / n
        c = cols[k % 2]
        # Behind, and the roof before and behind.
        _cloth(p, [c], [[(b, 0, -D), (a, 0, -D), (a, H, -D), (b, H, -D)]])
        _cloth(p, [c], [[(b, H, -D), (a, H, -D), (ta, T, 0), (tb, T, 0)]])
        _cloth(p, [c], [[(a, H, D), (b, H, D), (tb, T, 0), (ta, T, 0)]])
        a, b = -D + 2 * D * k / n, -D + 2 * D * (k + 1) / n
        for s in (-1, 1):
            q = [(s * W, 0, b), (s * W, 0, a), (s * W, H, a), (s * W, H, b)]
            r = [(s * W, H, b), (s * W, H, a), (s * .9, T, 0)]
            _cloth(p, [c, c], [q if s < 0 else q[::-1], r if s < 0 else r[::-1]])
    for s in (-1, 1):
        # The front, either side of the way in, tied back.
        _cloth(p, ["sun"], [[(s * W, 0, D), (s * 2.3, 0, D), (s * 1.75, 1.1, D), (s * 1.0, H, D), (s * W, H, D)][::s]])
        p.ring("red", .1, .05, (s * 1.8, 1.15, D + .04), (90, 0, 0), 10, 5)
        p.beam("wood", (s * W, 0, D), (s * W, H + .25, D), .14)
        p.beam("wood", (s * W, 0, -D), (s * W, H + .25, -D), .14)
        p.tube("straw_d", [(s * W, H + .1, D), (s * (W + 1.0), 0, D + .7)], .03, 5, 1)
        p.box("wood_d", (.1, .4, .1), (s * (W + 1.0), .1, D + .7), (0, 0, s * 14), .02)
        _flag(p, (s * W, H + .2, D), ("teal", "pink")[s > 0])
    _scallops(p, (-W, H, D + .06), (W, H, D + .06), 12, .34, ["red", "cream"])
    for s in (-1, 1):
        _scallops(p, (s * (W + .06), H, -s * D), (s * (W + .06), H, s * D), 11, .3, ["red", "cream"])
    p.beam("wood", (0, 0, -.2), (0, T + .1, -.2), .16)
    _flag(p, (0, T, 0), "red", 1.2)
    s = Part("Sun", (0, H + .55, D - .5), sharp=60)
    F = (0, H + .6, D - .3)
    s.ball("sun", .52, F, seg=20, rings=12)
    for k in range(12):
        a = math.tau * k / 12
        d = Vector((math.sin(a), math.cos(a), 0))
        q = Vector(F)
        s.lathe("sun_d", [(.12, 0), (.08, .1), (0, .24)], 6, M=aim(q + d * .47, q + d))
    _sunny(s, .52, M=xf(F))
    return [p, s]


@model("pk_room")
def _():
    """The inside of it, bigger than the outside: x -7.5 to 7.5, z -6 (the stage) to 7 (the way in), 6 high. "Roof" by itself."""
    f = Part("Floor", sharp=30)
    for k in range(20):
        z = -6 + .65 * k + .325
        f.box(["wood", "wood_l", "wood", "wood_d"][k % 4], (15, .12, .62), (0, -.06, z), bevel=.015)
    # The stage, with a round front.
    f.box("wood_l", (11, .5, 2.6), (0, .19, -4.9), bevel=.04)
    f.box("red_d", (11.04, .34, .06), (0, .18, -3.58), bevel=.01)
    for k in range(9):
        f.ball("lamp", .07, (-4.8 + 1.2 * k, .5, -3.6), seg=8, rings=5)
    w = Part("Walls", sharp=30)
    cols = ["sun", "cream"]
    for k in range(12):
        a, b = -7.5 + 1.25 * k, -7.5 + 1.25 * (k + 1)
        w.box(cols[k % 2], (1.25, 4.4, .06), ((a + b) / 2, 2.2, -6), bevel=0)
        if b <= -1.2 or a >= 1.2:
            w.box(cols[k % 2], (1.25, 4.4, .06), ((a + b) / 2, 2.2, 7), bevel=0)
        else:
            w.box(cols[k % 2], (1.25, 1.5, .06), ((a + b) / 2, 3.65, 7), bevel=0)
    for k in range(10):
        z = -6 + 1.3 * k + .65
        for s in (-1, 1):
            w.box(cols[k % 2], (.06, 4.4, 1.3), (s * 7.5, 2.2, z), bevel=0)
    # Curtains either side of the wall that is drying.
    for s in (-1, 1):
        w.lathe("red_d", [(.55, .4), (.5, 1.6), (.32, 2.2), (.5, 2.8), (.62, 4.3)], 12, (s * 4.6, 0, -5.4), wave=.14, waves=6)
        w.ring("gold", .36, .06, (s * 4.6, 2.2, -5.4), seg=14, rs=6)
    _scallops(w, (-7.4, 4.35, -5.3), (7.4, 4.35, -5.3), 16, .5, ["red", "red_d"])
    for s in (-1, 1):
        for z in (-2.2, 3.2):
            w.beam("wood", (s * 5.6, 0, z), (s * 5.6, 4.9, z), .2)
            w.lathe("red", [(.13, 0), (.15, .1), (.15, .5), (.13, .6)], 10, (s * 5.6, 1.2, z))
    # Bunting, low enough to be seen.
    keys = ["pink", "teal", "gold_l", "red", "sky"]
    for z in (.8, 4.6):
        for k in range(13):
            u = k / 13
            x0, x1 = -5.6 + 11.2 * u, -5.6 + 11.2 * (k + 1) / 13

            def y(q):
                return 4.4 - .7 * math.sin(math.pi * q)
            w.plate(keys[k % 5], [(x0 + .1, y(u)), ((x0 + x1) / 2, y(u + .04) - .52), (x1 - .1, y(u + 1 / 13))], .02, (0, 0, z), bevel=.004)
        w.tube("straw_d", [(-5.6 + 11.2 * k / 8, 4.4 - .7 * math.sin(math.pi * k / 8), z) for k in range(9)], .02, 5, 2)
    # The way in: what light there is outside.
    w.box("water_ll", (2.6, 3.0, .04), (0, 1.5, 7.1), bevel=0)
    w.box("leaf_l", (2.6, .7, .04), (0, .35, 7.06), bevel=0)
    r = Part("Roof", sharp=30)
    for k in range(12):
        a, b = -7.5 + 1.25 * k, -7.5 + 1.25 * (k + 1)
        for z0, z1 in ((-6, .5), (7, .5)):
            q = [(a, 4.4, z0), (b, 4.4, z0), (b * .1, 6.6, z1), (a * .1, 6.6, z1)]
            _cloth(r, [cols[k % 2]], [q])
    for s in (-1, 1):
        for k in range(10):
            z0, z1 = -6 + 1.3 * k, -6 + 1.3 * (k + 1)
            _cloth(r, [cols[k % 2]], [[(s * 7.5, 4.4, z0), (s * 7.5, 4.4, z1), (s * .75, 6.6, .5)]])
    # Over the door, watching. It is always glad.
    u = Part("Sun", (0, 3.7, 6.8), sharp=60)
    F = (0, 3.7, 6.75)
    u.ball("sun", .8, F, seg=24, rings=14)
    for k in range(14):
        a = math.tau * k / 14
        d = Vector((math.sin(a), math.cos(a), 0))
        u.lathe("sun_d", [(.18, 0), (.12, .14), (0, .34)], 7, M=aim(Vector(F) + d * .72, Vector(F) + d * 2))
    _sunny(u, .8, M=xf(F, (0, 180, 0)))
    return [f, w, r, u]


@model("pk_bench")
def _():
    """A long low bench, 1.15 a seat: one seat of it, x -.575 to .575."""
    p = Part("Bench")
    p.box("wood_l", (1.15, .08, .5), (0, .3, 0), bevel=.02)
    p.box("wood_d", (.1, .28, .4), (-.4, .14, 0), bevel=.02)
    p.box("wood_d", (.1, .28, .4), (.4, .14, 0), bevel=.02)
    return [p]


@model("pk_wall")
def _():
    """A wall by itself, to be painted: boards 5.4 by 3, on two feet, facing +z. The paint is the game's (a sheet at z .1)."""
    p = Part("Wall")
    for k in range(9):
        p.box(["cream", "paper", "slab_l"][k % 3], (.6, 3.0, .1), (-2.4 + .6 * k, 1.72, 0), bevel=.012)
    for y in (.16, 3.28):
        p.box("wood_d", (5.7, .16, .2), (0, y, 0), bevel=.03)
    for s in (-1, 1):
        p.box("wood_d", (.18, 3.3, .22), (s * 2.78, 1.7, 0), bevel=.03)
        p.box("wood_d", (.2, .16, 1.4), (s * 2.3, .08, 0), bevel=.03)
        p.beam("wood_d", (s * 2.3, .1, -.62), (s * 2.3, 1.5, -.06), .1)
    return [p]


@model("pk_tin")
def _():
    """A tin of paint, .46 high, its lid off, a sun on the label (+z). "Paint" is what is in it, and down its side."""
    p = Part("Tin", sharp=40)
    p.lathe("steel", [(0, 0), (.19, 0), (.19, .44), (.21, .45), (.21, .48), (.17, .48), (.17, .40)], 18)
    p.lathe("cream", [(.194, .06), (.194, .4)], 18)
    p.ball("sun", (.1, .1, .03), (0, .23, .185), seg=14, rings=7)
    _sunny(p, .1, M=xf((0, .23, .13), (0, 0, 0)))
    p.tube("iron", [(-.2, .42, 0), (-.17, .56, .1), (0, .62, .16), (.17, .56, .1), (.2, .42, 0)], .012, 5, 3)
    q = Part("Paint", sharp=60)
    q.lathe("tint", [(0, .43), (.18, .43)], 18)
    for a, l in ((40, .2), (62, .3), (80, .14), (-70, .24)):
        q.ball("tint", (.035, l * .6, .02), (math.sin(math.radians(a)) * .2, .47 - l * .5, math.cos(math.radians(a)) * .2), (0, a, 0), 8, 6)
    return [p, q]


@model("pk_brush")
def _():
    """A broad brush .5 long, wet, lying along x."""
    p = Part("Brush")
    p.box("wood_l", (.26, .05, .07), (-.12, .05, 0), bevel=.02)
    p.box("steel", (.07, .06, .17), (.05, .05, 0), bevel=.01)
    p.box("straw", (.12, .05, .16), (.14, .05, 0), bevel=.015)
    q = Part("Paint")
    q.box("tint", (.09, .055, .17), (.22, .05, 0), bevel=.02)
    return [p, q]


@model("pk_stall")
def _():
    """A market stall, 2.3 wide, 2.6 high, front +z: goes over in one piece. "Goods" on it by themselves."""
    p = Part("Stall")
    p.box("wood_l", (2.3, .1, 1.0), (0, .95, 0), bevel=.03)
    p.box("wood", (2.2, .8, .08), (0, .5, .44), bevel=.02)
    for s in (-1, 1):
        for z in (-.42, .42):
            p.beam("wood_d", (s * 1.05, 0, z), (s * 1.05, 2.2 + (.25 if z < 0 else 0), z), .09)
    n = 8
    for k in range(n):
        a, b = -1.3 + 2.6 * k / n, -1.3 + 2.6 * (k + 1) / n
        key = ["tint", "white"][k % 2]
        _cloth(p, [key], [[(a, 2.1, .8), (b, 2.1, .8), (b, 2.55, -.6), (a, 2.55, -.6)]])
    _scallops(p, (-1.3, 2.1, .82), (1.3, 2.1, .82), 8, .2, ["tint", "white"])
    q = Part("Goods")
    rng = random.Random(4)
    for k in range(3):
        x = -.72 + .72 * k
        q.box("wood_d", (.6, .16, .6), (x, 1.06, .02), (12, 0, 0), .02)
        for i in range(7):
            q.ball([["cherry", "red"], ["orange", "gold"], ["pink", "pink_l"]][k][i % 2], .1, (x - .18 + .18 * (i % 3), 1.2 + rng.uniform(0, .03), -.16 + .17 * (i // 3)), seg=8, rings=5)
    return [p, q]


@model("pk_rail")
def _():
    """A hitching rail with hooks for balloons, 3.6 long: rope swags and a sun on each post. Front +z."""
    p = Part("Rail")
    for s in (-1, 1):
        p.lathe("wood_l", [(0, 0), (.12, 0), (.1, .2), (.08, 1.3), (.1, 1.36), (0, 1.4)], 10, (s * 1.7, 0, 0))
        p.ball("sun", .2, (s * 1.7, 1.56, 0), seg=16, rings=10)
        _sunny(p, .2, M=xf((s * 1.7, 1.56, 0)))
    p.tube("gold", [(-1.7, 1.15, 0), (1.7, 1.15, 0)], .045, 8, 1)
    for k in range(6):
        p.tube("steel", [(-1.4 + .56 * k, 1.12, 0), (-1.4 + .56 * k, .98, .02), (-1.36 + .56 * k, .95, .06), (-1.32 + .56 * k, 1.0, .06)], .014, 5, 2)
    return [p]


@model("pk_tag")
def _():
    """One Sunny Acres tag on a red ribbon, .2 high, hanging from its origin."""
    p = Part("Tag")
    p.tube("red", [(0, 0, 0), (.012, -.08, .01), (0, -.16, 0)], .008, 5, 2)
    p.plate("tint", [(-.07, -.17), (-.09, -.2), (-.09, -.38), (.09, -.38), (.09, -.2), (.07, -.17)], .014, bevel=.004)
    p.plate("sun_d", heart_pts(.075, 14), .008, (0, -.3, .01), bevel=.002)
    return [p]


@model("pk_party")
def _():
    """A party horn, .5 long, its bell at +z."""
    p = Part("Horn", sharp=50)
    p.lathe("gold", [(.03, 0), (.035, .2), (.06, .32), (.15, .46), (.13, .46), (.03, .3)], 14, rot=(90, 0, 0))
    p.ball("red", (.09, .09, .11), (0, 0, -.08), seg=12, rings=8)
    return [p]
