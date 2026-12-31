# THE HERD (game/world/apple_herd.gd), from the pictures of "Over a Barrel" (mlp.fandom.com, looked at 2026-12-30): a buffalo
# is one big round shaggy ball, higher over the shoulders, its coat standing up in points along the back; a small dark face
# carried low in front, gray horns curved up, a band round the brow with black-tipped feathers in it, short legs on dark
# hooves. The Chief is half as big again in a white bonnet down both sides of him. Little Strongheart is a calf: orange,
# slim, a curled mop, two feathers. And Tank ("Tanks for the Memories"): green, goggles on his brow, a propeller on his back.
# Run by build_game_props.py, in its names. Front toward +z. Parts: Body, Head (turns at the neck), Jaw, Tongue, four legs.
from mathutils.bvhtree import BVHTree  # noqa: E402


def _skin(balls, cell, smooth, tris):
    bm = bmesh.new()
    for c, r in balls:
        bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=14, radius=1.0, matrix=Matrix.Translation(c) @ Matrix.Diagonal((*r, 1.0)))
    me = bpy.data.meshes.new("skin")
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new("skin", me)
    bpy.context.scene.collection.objects.link(o)
    m = o.modifiers.new("a", "REMESH")
    m.mode, m.voxel_size = "VOXEL", cell
    m = o.modifiers.new("b", "SMOOTH")
    m.factor, m.iterations = .5, smooth
    n = len(o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data.polygons) * 2
    m = o.modifiers.new("c", "DECIMATE")
    m.ratio = min(1.0, tris / n)
    out = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    return [v.co.copy() for v in out.vertices], [list(p.vertices) for p in out.polygons]


def _tuft(p, key, at, way, out, L, w):
    """A lock of coat: a flat point along `way`, its broad side to `out`."""
    way, out = Vector(way).normalized(), Vector(out).normalized()
    x = way.cross(out).normalized()
    a = Vector(at)
    v = [a - x * w - out * .02, a + x * w - out * .02, a + out * w * .55, a + way * L * .55 + x * w * .62 + out * w * .1,
         a + way * L * .55 - x * w * .62 + out * w * .1, a + way * L * .5 + out * w * .5, a + way * L]
    p.add(v, [[0, 2, 5, 4], [2, 1, 3, 5], [4, 5, 6], [5, 3, 6], [1, 0, 4, 3], [3, 4, 6]], key)


def _feather(p, at, rot, L=.62, tip="black", key="white"):
    q = Part("t")
    q.plate(key, [(-.035, 0), (.035, 0), (.10, L * .34), (.10, L * .62), (-.08, L * .62), (-.09, L * .3)], .03, bevel=.008)
    q.plate(tip, [(-.08, L * .62), (.10, L * .62), (.05, L * .9), (0, L), (-.05, L * .86)], .03, bevel=.008)
    p.add(q.v, q.f, [q.mats[m] for m in q.m], xf(at, rot))


def _buffalo(coat, dark, light, band, chief=False):
    b = Part("Body", pivot=(0, 1.3, 0), sharp=60)
    balls = [((0, 1.82, .38), (1.02, 1.04, 1.02)), ((0, 1.62, -.62), (.95, .92, 1.02)), ((0, 1.35, .75), (.82, .82, .72)), ((0, 1.5, -1.2), (.72, .74, .62))]
    V, F = _skin(balls, .10, 8, 900)
    tree = BVHTree.FromPolygons(V, F)
    b.add(V, F, coat)
    rng = random.Random(5)
    # The coat's points: along the back and over the shoulders, all lying toward the tail.
    for row, (n, th0, th1) in enumerate(((7, -20, 20), (9, 30, 62), (9, -62, -30), (7, 72, 100), (7, -100, -72))):
        for i in range(n):
            th = math.radians(rng.uniform(th0, th1))
            z = 1.05 - 2.75 * (i + rng.random() * .6) / n
            o = Vector((math.sin(th), math.cos(th), .10))
            hit = tree.ray_cast(Vector((0, 1.6, z)) + o * 4.0, -o)
            if hit[0] is None:
                continue
            up = hit[1] if hit[1].dot(o) > 0 else -hit[1]
            _tuft(b, [coat, dark, coat, light][rng.randrange(4)], hit[0] - up * .05, Vector((0, .1, -1)) + up * .30, up, rng.uniform(.34, .55), rng.uniform(.12, .19))
    # A skirt of it over the legs in front, and a tail.
    for i in range(12):
        a = math.radians(-105 + 210 * i / 11)
        _tuft(b, dark if i % 2 else coat, (math.sin(a) * .80, 1.02, .62 + math.cos(a) * .55), (math.sin(a) * .25, -1, -.25), (math.sin(a), .1, math.cos(a)), .5, .2)
    b.tube(coat, [(0, 1.75, -1.72), (0, 1.62, -2.0), (0, 1.3, -2.08)], .06, 6, 2)
    _tuft(b, dark, (0, 1.36, -2.08), (0, -1, -.1), (0, 0, -1), .42, .13)
    # The face.
    h = Part("Head", pivot=(0, 1.55, .95), sharp=55)
    h.ball(dark, (.60, .60, .56), (0, 1.36, 1.38), seg=16, rings=10)
    h.ball("soil_d", (.40, .32, .40), (0, 1.12, 1.80), seg=14, rings=8)
    h.ball("black_l", (.24, .15, .12), (0, 1.22, 2.12), seg=10, rings=6)
    for s in (-1, 1):
        h.ball("black", (.045, .05, .03), (.10 * s, 1.21, 2.235), seg=7, rings=5)
        h.ball("white", (.145, .17, .075), (.235 * s, 1.50, 1.845), (-12, 14 * s, 0), seg=12, rings=8)
        h.ball("black", (.062, .085, .03), (.205 * s, 1.48, 1.915), (-12, 14 * s, 0), seg=9, rings=6)
        h.ball("white", (.02, .025, .012), (.225 * s, 1.52, 1.942), seg=6, rings=4)
        # The brow, cross.
        h.beam("black", (.09 * s, 1.60, 1.93), (.40 * s, 1.76, 1.83), .075, .07, .02)
        h.tube("stone_d", [(.44 * s, 1.62, 1.34), (.74 * s, 1.66, 1.40), (.86 * s, 1.90, 1.46)], .115, 8, 3)
        h.tube("stone_l", [(.86 * s, 1.88, 1.455), (.88 * s, 2.04, 1.49), (.82 * s, 2.20, 1.50)], .07, 8, 3)
        h.leaf(coat, .36, .22, (.50 * s, 1.42, 1.28), (0, 0, -100 * s))
        for k in range(3):
            _tuft(h, dark, (.42 * s, 1.18 - .1 * k, 1.42 + .1 * k), (.45 * s, -.8, -.1), (s, 0, .3), .34, .13)
    for k in range(5):
        x = (k - 2) * .15
        _tuft(h, [dark, coat, dark, coat, dark][k], (x, 1.86 - abs(x) * .25, 1.60), (x * .8, .35, .9), (0, 1, .1), .30, .12)
    # The band, and what is in it.
    h.lathe(band, [(.575, -.07), (.625, -.06), (.625, .06), (.575, .07)], 20, M=xf((0, 1.72, 1.37), (6, 0, 0), (1.0, 1, .97)))
    for i in range(7):
        a = math.radians(-66 + 22 * i)
        h.plate("white" if band != "white" else "red", [(-.05, -.045), (.05, -.045), (0, .05)], .03, (math.sin(a) * .632, 1.72 - math.cos(a) * .06, 1.37 + math.cos(a) * .615), (6, math.degrees(a), 0), bevel=.004)
    if chief:
        for i in range(17):
            a = math.radians(-128 + 16 * i)
            _feather(h, (math.sin(a) * .60, 1.78 + math.cos(a) * .42, 1.20), (-20, 0, -math.degrees(a)), .92, "red" if i % 2 else "black")
        for s in (-1, 1):
            for k in range(7):
                _feather(h, (.66 * s, 1.48 - .17 * k, 1.05 - .07 * k), (0, 0, -(104 + 4 * k) * s), .62, "black" if k % 2 else "red")
            h.ball("teal", .1, (.62 * s, 1.72, 1.52), seg=8, rings=6)
    else:
        for s, r in ((-1, -24), (0, 2), (1, 26)):
            _feather(h, (.12 * s - .1, 1.92, 1.10), (-52, 0, -r), .66)
    j = Part("Jaw", pivot=(0, 1.06, 1.55), sharp=55)
    j.ball("soil_d", (.31, .15, .36), (0, .93, 1.78), seg=12, rings=7)
    j.ball("rose", (.22, .05, .24), (0, 1.055, 1.80), seg=10, rings=5)
    for k in range(3):
        _tuft(j, dark, ((k - 1) * .12, .84, 1.72), ((k - 1) * .2, -1, -.1), (0, 0, 1), .34, .13)
    t = Part("Tongue", pivot=(0, 1.08, 1.92), sharp=60)
    t.tube("pink_d", [(0, 1.08, 1.92), (0, 1.09, 2.16), (0, 1.16, 2.30), (0, 1.32, 2.33)], (.085, .035), 8, 3)
    out = [b, h, j, t]
    for n, x, z in (("LegFL", .46, .62), ("LegFR", -.46, .62), ("LegBL", .44, -.95), ("LegBR", -.44, -.95)):
        l = Part(n, pivot=(x, 1.0, z), sharp=50)
        l.lathe(coat, [(0, 1.1), (.27, 1.05), (.29, .8), (.19, .42), (.19, .18)][::-1], 10, M=xf((x, 0, z)))
        l.lathe("black_l", [(0, 0), (.21, 0), (.235, .05), (.20, .21), (0, .22)], 10, M=xf((x, 0, z)))
        out.append(l)
    return out


for _n, _a in {"bf_bark": ("bark", "bark_d", "wood_d", "red"), "bf_soil": ("bark_d", "soil_d", "bark", "teal"), "bf_brick": ("brick", "mahog", "mesa_d", "white")}.items():
    model(_n)(lambda a=_a: _buffalo(*a))
model("bf_chief")(lambda: _buffalo("soil_d", "bark_d", "bark", "red", True))


@model("bf_heart")
def _():
    """Little Strongheart, as tall as a pony: light, all leg, and quicker than anything you can throw."""
    b = Part("Body", pivot=(0, 1.0, 0), sharp=60)
    V, F = _skin([((0, 1.02, .30), (.34, .38, .42)), ((0, 1.02, -.28), (.32, .33, .42)), ((0, 1.32, .60), (.19, .34, .20))], .055, 7, 620)
    b.add(V, F, "carrot")
    b.tube("carrot", [(0, 1.14, -.62), (0, 1.2, -.84), (0, 1.06, -.98)], .035, 6, 2)
    _tuft(b, "orange_d", (0, 1.1, -.96), (0, -.7, -.6), (0, 0, -1), .26, .08)
    h = Part("Head", pivot=(0, 1.5, .62), sharp=60)
    V, F = _skin([((0, 1.74, .78), (.36, .34, .34)), ((0, 1.62, 1.04), (.20, .16, .20))], .05, 6, 520)
    h.add(V, F, "carrot")
    h.ball("orange_d", (.08, .05, .03), (0, 1.66, 1.235), seg=8, rings=5)
    for s in (-1, 1):
        h.ball("white", (.10, .15, .05), (.17 * s, 1.80, 1.055), (-8, 22 * s, 0), seg=12, rings=8)
        h.ball("bark_d", (.058, .095, .028), (.155 * s, 1.79, 1.095), (-8, 22 * s, 0), seg=10, rings=6)
        h.ball("white", (.02, .03, .01), (.17 * s, 1.835, 1.122), seg=6, rings=4)
        h.beam("orange_d", (.08 * s, 1.93, 1.10), (.27 * s, 1.99, 1.01), .035, .035, .01)
        h.leaf("carrot", .32, .17, (.30 * s, 1.80, .70), (0, 0, -78 * s))
    for i, (x, y, z, r) in enumerate(((0, 2.10, .92, .19), (.17, 2.06, .86, .16), (-.17, 2.08, .84, .17), (.06, 2.12, .68, .18), (-.12, 2.02, .58, .17), (.13, 1.98, .56, .16), (0, 1.86, .47, .17))):
        h.ball("crust" if i % 2 else "crust_l", (r, r * .86, r), (x, y, z), seg=10, rings=7)
    h.lathe("violet", [(.35, -.045), (.38, -.04), (.38, .04), (.35, .045)], 18, M=xf((0, 1.955, .80), (-14, 0, 0)))
    for i in range(7):
        a = math.radians(-60 + 20 * i)
        h.plate("white", [(-.035, -.03), (.035, -.03), (0, .035)], .02, (math.sin(a) * .384, 1.955 + math.cos(a) * .09, .80 + math.cos(a) * .37), (-14, math.degrees(a), 0), bevel=.003)
    _feather(h, (-.10, 2.02, .50), (-58, 0, 14), .5)
    _feather(h, (.06, 2.02, .48), (-64, 0, -10), .5)
    out = [b, h]
    for n, x, z in (("LegFL", .19, .42), ("LegFR", -.19, .42), ("LegBL", .19, -.46), ("LegBR", -.19, -.46)):
        l = Part(n, pivot=(x, .95, z), sharp=50)
        l.lathe("carrot", [(.075, .14), (.075, .4), (.11, .75), (.13, .95), (0, 1.0)], 8, M=xf((x, 0, z)))
        l.lathe("black_l", [(0, 0), (.09, 0), (.095, .03), (.08, .15), (0, .16)], 8, M=xf((x, 0, z)))
        out.append(l)
    return out


@model("tank_pet")
def _():
    """Tank, .95 long: a green dome in plates, a sleepy face, Rainbow Dash's goggles on his brow, the propeller she had put on
    him. "Prop" turns; "Lids" come down when he sleeps (turn them from -70 to 0 round x)."""
    b = Part("Body", sharp=45)
    b.lathe("olive_d", [(0, .10), (.40, .10), (.47, .17), (.46, .23), (.41, .25)], 20, M=xf(scale=(1, 1, 1.12)))
    b.lathe("cactus_d", [(.42, .22), (.39, .36), (.28, .50), (.13, .57), (0, .585)], 20, M=xf(scale=(1, 1, 1.12)))
    for i in range(6):
        a = math.radians(60 * i)
        b.ball("cactus", (.135, .035, .115), (math.sin(a) * .30, .435, math.cos(a) * .335), (58, math.degrees(a), 0), seg=6, rings=4)
    b.ball("cactus", (.14, .03, .15), (0, .578, 0), seg=6, rings=4)
    for x, z in ((.30, .34), (-.30, .34), (.30, -.36), (-.30, -.36)):
        b.lathe("leaf_l", [(0, 0), (.12, 0), (.125, .06), (.10, .2), (0, .22)], 10, M=xf((x, 0, z)))
    _tuft(b, "leaf_l", (0, .16, -.48), (0, -.2, -1), (0, 1, 0), .2, .06)
    b.tube("pink_d", [(-.44, .24, .02), (-.30, .52, .02), (0, .62, .02), (.30, .52, .02), (.44, .24, .02)], (.03, .05), 8, 3)
    b.lathe("steel", [(0, .60), (.05, .60), (.045, .80), (0, .81)], 10)
    h = Part("Head", pivot=(0, .30, .42), sharp=60)
    V, F = _skin([((0, .30, .48), (.11, .11, .16)), ((0, .42, .68), (.18, .17, .17)), ((0, .37, .80), (.14, .10, .11))], .035, 5, 420)
    h.add(V, F, "leaf_l")
    for s in (-1, 1):
        h.ball("white", (.062, .075, .035), (.088 * s, .46, .815), (0, 14 * s, 0), seg=10, rings=7)
        h.ball("violet_d", (.03, .042, .016), (.085 * s, .455, .846), (0, 14 * s, 0), seg=8, rings=6)
        h.ring("gold", .075, .02, (.085 * s, .575, .735), (52, 0, 0), 14, 6)
        h.ball("water_l", (.066, .02, .066), (.085 * s, .58, .738), (52, 0, 0), seg=12, rings=5)
    h.lathe("mahog", [(.165, -.02), (.185, -.02), (.185, .02), (.165, .02)], 16, M=xf((0, .53, .67), (-20, 0, 0)))
    h.tube("leaf_d", [(-.07, .335, .895), (0, .32, .91), (.07, .335, .895)], .008, 5, 2)
    l = Part("Lids", pivot=(0, .47, .80), sharp=60)
    for s in (-1, 1):
        l.ball("leaf_l", (.068, .08, .042), (.088 * s, .462, .818), (0, 14 * s, 0), seg=10, rings=7)
    r = Part("Prop", pivot=(0, .82, 0), sharp=40)
    r.ball("gold", (.06, .045, .06), (0, .82, 0), seg=10, rings=6)
    for k in range(3):
        r.leaf("pink", .46, .13, (0, .82, 0), (90, 120 * k, 0), .05, .1)
    return [b, h, l, r]


@model("bf_bale")
def _():
    """A bale as Appleloosa stacks them (picture 23 of the town's gallery): olive hay, two rust straps. 1.9 x .95 x 1.0."""
    p = Part("Bale", sharp=40)
    p.box("straw_d", (1.86, .92, .96), (0, .47, 0), bevel=.10, seg=2)
    rng = random.Random(3)
    for k in range(54):
        s = rng.randrange(6)
        x, y, z = rng.uniform(-.85, .85), rng.uniform(.1, .86), rng.uniform(-.42, .42)
        q, d = [((x, .925, z), (1, .16, rng.uniform(-.6, .6))), ((x, y, .475), (1, rng.uniform(-.5, .5), .16)), ((x, y, -.475), (1, rng.uniform(-.5, .5), -.16)),
                ((.925, y, z), (.2, rng.uniform(-.4, .4), 1)), ((-.925, y, z), (-.2, rng.uniform(-.4, .4), 1)), ((x, .925, z), (-1, .2, rng.uniform(-.6, .6)))][s]
        d = Vector(d).normalized() * rng.uniform(.14, .3)
        p.beam(["straw", "gold_l", "olive", "straw"][k % 4], Vector(q) - d * .5, Vector(q) + d, .045, .02, 0)
    for x in (-.48, .48):
        p.box("brick", (.09, .97, 1.01), (x, .47, 0), bevel=.03)
    return [p]


@model("bf_triangle")
def _():
    """The dinner bell: an iron triangle on a crooked post, its beater on a string. 2 high, "Tri" swings."""
    p = Part("Post", sharp=40)
    p.beam("wood", (0, 0, 0), (.04, 2.05, 0), .15, .15, .03)
    p.beam("wood_d", (.0, 1.9, 0), (.72, 1.98, 0), .11, .11, .02)
    p.beam("wood_d", (.03, 1.45, 0), (.40, 1.92, 0), .08, .08, .02)
    p.rock("stone", (.5, .22, .45), (0, .08, 0), seed=4)
    t = Part("Tri", pivot=(.58, 1.9, 0), sharp=60)
    t.tube("rope", [(.58, 1.92, 0), (.58, 1.76, 0)], .015, 5, 1) if "rope" in PAL else t.tube("straw_d", [(.58, 1.92, 0), (.58, 1.76, 0)], .015, 5, 1)
    t.tube("iron", [(.62, 1.24, 0), (.86, 1.26, 0), (.58, 1.76, 0), (.30, 1.26, 0), (.52, 1.24, 0)], .032, 7, 1)
    t.beam("steel", (.58, 1.52, .05), (.70, 1.14, .05), .03, .03, .008)
    return [p, t]
