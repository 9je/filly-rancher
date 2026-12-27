"""Las Pegasus (docs/AREA_LASPEGASUS.md, game/world/las_pegasus.gd). Run by build_game_props.py, in its namespace, after
props_cloud.py (Cloud, Ground) and props_gala.py (arch_pts, arch_frame, wall_hole, sheet, sun_disc, merge).

All of it is written to game/assets/models/vegas/ with a palette of its own. A color with an @ is A LIT BULB OR TUBE: the
second material, m_vegasbulb (game/shaders/vegas_bulb.gdshader), the same picture, and where across its swatch a face
sits says when it lights: "@gold:2" is third of four in the chase, "@gold" burns all the time. "glass" is the glass.
Walls stand on z 0 with the room before them at +z. A part named Hit is what you bump into or stand on, never drawn."""

VEGAS_DIR = "../vegas/"
VPAL = {
    "cream": "fff3d6", "cream_d": "ecd3a2", "tan": "e9bf86", "tan_l": "f6dcae", "tan_d": "cc9a62", "brown": "7a4630", "brown_d": "54301f",
    "terra": "d56a43", "terra_d": "b04f34", "red": "d8323f", "red_d": "9c1f36", "red_dd": "6c1730", "wine": "831d3c",
    "gold": "f8c53e", "gold_l": "ffe486", "gold_d": "cf9022", "teal": "4cc6bd", "teal_l": "a2ebdf", "teal_d": "2b908f", "teal_dd": "1f5f66",
    "lime": "b9e04c", "lime_l": "dcf28a", "lime_d": "86b235", "green": "3fbf6a", "green_d": "2a8a52", "leaf": "56b84a", "leaf_d": "38893f", "trunk": "b98350", "trunk_d": "8c5e38",
    "blue": "3f86e8", "blue_l": "7fc0ff", "blue_d": "2a58b4", "navy": "293073", "navy_d": "1b1f4d", "sky": "a6e4f6",
    "purple": "7d4cc4", "purple_l": "ab84ea", "purple_d": "4e2c8c", "plum": "2e1c58", "plum_l": "47307e",
    "mag": "ea4a9c", "mag_l": "ff93c6", "mag_d": "b42c78", "pink": "ffb0d2", "pink_l": "ffd8e8", "pink_d": "e583b2",
    "orange": "ff8f3a", "orange_d": "da6420", "yellow": "ffe04e", "white": "fdfbff", "white_d": "d9d6ee", "white_dd": "b0abd4",
    "gray": "9a97ab", "gray_l": "c5c3d0", "gray_d": "6b6880", "iron": "4b4a60", "iron_d": "32304a", "steel": "cdd4e0", "black": "231f33",
    "olive": "8f8c62", "olive_d": "66643f", "wood": "9c5f38", "wood_d": "6f3f26", "wood_l": "c98a52", "plank": "d1a06a", "plank_d": "a97a4a",
    "sun": "ffd75e", "sun_l": "ffeaa2", "sun_d": "e8b23a", "violet": "9a5ae8", "stage": "2f7a72", "stage_d": "1f5752",
    "rb0": "f24650", "rb1": "ff9438", "rb2": "ffe64d", "rb3": "5cd666", "rb4": "4d9efa", "rb5": "a05ae0",
    "bulb": "ffe6a8", "ice": "d9f4ff", "paper": "fff8e4", "ink": "4a3a6a", "dog": "ff5fae", "dog_l": "ffb4d8", "dog_d": "d63a8a", "cloth": "f4f1ea",
    # The resort's own red, brown in it; the whale on the stage and his sea; the carpet's swirls.
    "brick": "6c2c30", "brick_d": "522029", "brick_l": "8a3c37", "brick_dd": "3c1520",
    "whale": "5a56c8", "whale_d": "40399c", "whale_l": "9a98ec", "aqua": "3cc8d8", "aqua_l": "8eeaf0", "aqua_d": "2293b4",
    "hill": "3f9a58", "hill_d": "2b7448", "rug": "6a3b34", "rug_l": "7f4a3a",
}
VKEYS = list(VPAL)
assert len(VKEYS) <= COLS * ROWS_
BOW = ["rb0", "rb1", "rb2", "rb3", "rb4", "rb5"]


def vmodel(name):
    return model(VEGAS_DIR + name)


class Neon(Part):
    pass


def vegas_uv(key):
    lit = key.startswith("@")
    name, _, step = key.lstrip("@").partition(":")
    i = VKEYS.index(name)
    across = .5 if not lit else (.95 if step == "" else .1 + .2 * int(step))
    return ((i % COLS + across) / COLS, 1.0 - (i // COLS + 0.5) / ROWS_)


def commit_neon(p):
    me = bpy.data.meshes.new(p.name)
    turn = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
    me.from_pydata([turn @ (v - p.pivot) for v in p.v], [], p.f)
    kinds = ["m_glass" if k == "glass" else "m_vegasbulb" if k.startswith("@") else "m_vegaspal" for k in p.mats]
    slots = sorted(set(kinds), reverse=True)
    for s in slots:
        me.materials.append(bpy.data.materials.get(s) or bpy.data.materials.new(s))
    me.validate()
    if len(me.polygons) != len(p.m):
        print("BUILD_FAIL face count changed in", p.name)
    else:
        uv = me.uv_layers.new(name="UVMap")
        for i, poly in enumerate(me.polygons):
            k = p.mats[p.m[i]]
            poly.material_index = slots.index(kinds[p.m[i]])
            at = (.5, .5) if k == "glass" else vegas_uv(k)
            for li in poly.loop_indices:
                uv.data[li].uv = at
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    bm.to_mesh(me)
    bm.free()
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(p.sharp))
    o = bpy.data.objects.new(p.name, me)
    bpy.context.scene.collection.objects.link(o)
    o.location = turn @ p.pivot
    return o


commit_before_vegas = commit


def commit(p):  # noqa: F811
    return commit_neon(p) if isinstance(p, Neon) else commit_before_vegas(p)


def write_vegas_palette():
    global PAL, SWATCHES
    was = PAL, SWATCHES
    PAL, SWATCHES = VPAL, VKEYS
    os.makedirs(os.path.join(args.out, VEGAS_DIR), exist_ok=True)
    write_palette(os.path.join(args.out, VEGAS_DIR, "vegas_palette.png"))
    PAL, SWATCHES = was


write_vegas_palette()


# --- the kit ---------------------------------------------------------------------------------------

def bulbs(p, pts, key="bulb", r=.12, chase=True):
    """A row of round bulbs, each a step on in the chase from the last."""
    for i, q in enumerate(pts):
        p.lathe("@%s%s" % (key, ":%d" % (i % 4) if chase else ""), [(0, -r), (r * .87, -r * .5), (r * .87, r * .5), (0, r)] if r < .055 else [(0, -r), (r * .7, -r * .72), (r, 0), (r * .7, r * .72), (0, r)], 6 if r < .055 else 8, q)


def round_bulbs(p, R, y, n, key="bulb", r=.12, a0=0.0, a1=360.0, at=(0, 0)):
    full = abs(a1 - a0) >= 359.9
    pts = []
    for i in range(n):
        a = math.radians(a0 + (a1 - a0) * i / (n if full else n - 1))
        pts.append((at[0] + math.sin(a) * R, y, at[1] + math.cos(a) * R))
    bulbs(p, pts, key, r)


def arch_bulbs(p, w, y0, y1, z, n, key="bulb", r=.12, grow=0.0):
    """Bulbs up one side of an arch and down the other."""
    R = w / 2 + grow
    side, bow = y1 - w / 2 - y0, math.pi * R
    L = 2 * side + bow
    pts = []
    for i in range(n):
        s = L * i / (n - 1)
        if s < side:
            pts.append((R, y0 + s, z))
        elif s < side + bow:
            a = (s - side) / R
            pts.append((math.cos(a) * R, y1 - w / 2 + math.sin(a) * R, z))
        else:
            pts.append((-R, y1 - w / 2 - (s - side - bow), z))
    bulbs(p, pts, key, r)


def both(p, v, f, key):
    """Thin cloth: the same faces from either side."""
    n = len(v)
    p.add(list(v) + list(v), f + [[n + i for i in g[::-1]] for g in f], key)


def neon(p, key, pts, r=.07, smooth=3, close=False):
    """A glass tube, lit, bent through pts."""
    p.tube("@" + key, pts, r, 6, smooth, 1.0, close)


def ribbon(p, key, pts, w, y=.012):
    """A flat stripe on a floor through (x, z) points; w: its width at each."""
    v, f = [], []
    for i, (x, z) in enumerate(pts):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
        dx, dz = b[0] - a[0], b[1] - a[1]
        L = math.hypot(dx, dz) or 1
        k = (w[i] if isinstance(w, list) else w) / 2
        v += [(x - dz / L * k, y, z + dx / L * k), (x + dz / L * k, y, z - dx / L * k)]
    for i in range(len(pts) - 1):
        f.append([i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1])
    # Whichever way it winds, its face is up.
    a, b, c = (Vector(v[k]) for k in f[0][:3])
    if (b - a).cross(c - a).y < 0:
        f = [g[::-1] for g in f]
    p.add(v, f, key)


def heart(p, key, s, at, rot=(0, 0, 0), depth=.1):
    p.plate(key, heart_pts(s), depth, at, rot, bevel=depth * .3)


def windows(p, R, y, n, w, h, key="green", frame="gold_d", lit=True, a0=0.0, a1=360.0, skip=(), lean=0.0):
    for i in range(n):
        a = a0 + (a1 - a0) * i / n
        if any(abs((a - s + 180) % 360 - 180) < 14 for s in skip):
            continue
        A = math.radians(a)
        c = (math.sin(A) * R, y, math.cos(A) * R)
        M = xf(c, (lean, a, 0))
        p.plate(frame, arch_pts(w + .3, -.15, h + .15, 6), .12, M=M, bevel=.03)
        p.plate(("@" if lit else "") + key, arch_pts(w, 0, h, 6), .2, M=M, bevel=.02)


# --- the port --------------------------------------------------------------------------------------------

@vmodel("vg_port")
def _():
    """The balloon port: a round lime deck of 13 with two steps under it, its rim in stripes. Top at y 0, open at -z
    (the bridge) and marked where a balloon stands."""
    p = Neon("Port", sharp=34)
    p.lathe("lime", [(0, -.5), (12.6, -.5), (12.8, -.06), (12.6, 0), (0, 0)], 48, keys=["lime_d", "lime_d", "lime_l", "lime"])
    for k in range(3):
        y = -.5 - k * .62
        R = 13.6 + k * .55
        n = 48
        for i in range(n):
            a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
            key = BOW[i % 6] if k == 1 else ("blue" if i % 2 else "white") if k == 0 else ("red" if i % 2 else "yellow")
            v = [(math.sin(a) * r, yy, math.cos(a) * r) for a in (a0, a1) for r, yy in ((R - .9, y), (R, y - .06), (R, y - .62), (R - 1.2, y - .62))]
            p.add(v, [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6]], key)
    p.lathe("lime_d", [(0, -7.5), (5.0, -6.0), (9.5, -3.6), (13.2, -2.3), (0, -2.3)][::1], 32)
    p.ring("white", 6.2, .10, (0, .0, 0), seg=48, rs=6, squash=.3)
    p.ring("yellow", 3.4, .10, (0, .0, 0), seg=36, rs=6, squash=.3)
    heart(p, "mag", 3.2, (0, .0, 0), (-90, 0, 0), .06)
    posts = [a for a in range(30, 331, 20) if abs(a - 180) > 25]
    for a in posts:
        A = math.radians(a)
        x, z = math.sin(A) * 12.1, math.cos(A) * 12.1
        p.disc("blue_d", .24, .14, (x, 0, z), seg=12)
        p.disc("white", .11, 1.15, (x, 0, z), seg=10)
        p.ball("gold", .19, (x, 1.24, z), seg=10, rings=6)
    for a, b in zip(posts, posts[1:]):
        if b - a > 21:
            continue
        P = []
        for t in range(7):
            A = math.radians(a + (b - a) * t / 6)
            P.append((math.sin(A) * 12.1, .98 - .34 * math.sin(math.pi * t / 6), math.cos(A) * 12.1))
        p.tube("mag", P, .055, 6, 1)
    round_bulbs(p, 13.05, -.42, 60, "bulb", .11)
    return [p]


@vmodel("vg_arch")
def _():
    """A rainbow over the way, its feet in clouds 7 apart, a purple cloud on top. Front +z, 6.6 high."""
    p = Neon("Arch", sharp=50)
    for i, k in enumerate(BOW):
        R = 4.35 - i * .24
        P = [(math.cos(math.pi * t / 20) * R, .6 + math.sin(math.pi * t / 20) * R * 1.12, 0) for t in range(21)]
        p.tube(k, [(P[0][0], 0, 0)] + P + [(P[-1][0], 0, 0)], .15, 8, 1)
    for s in (-1, 1):
        p.puffs("white", [((s * 3.7, .35, .1), (.95, .62, .75)), ((s * 4.5, .25, -.2), (.7, .5, .6)), ((s * 3.0, .2, -.1), (.55, .4, .5))], 14, 8)
    p.puffs("purple_l", [((0, 5.9, .15), (1.3, .72, .5)), ((-1.1, 5.7, .1), (.8, .55, .45)), ((1.1, 5.7, .1), (.8, .55, .45)), ((0, 6.4, .05), (.75, .5, .4))], 16, 9)
    p.plate("@yellow", star_pts(.5, .22), .16, (0, 5.95, .66), bevel=.04)
    bulbs(p, [(math.cos(math.pi * t / 22) * 4.6, .6 + math.sin(math.pi * t / 22) * 5.12, .0) for t in range(1, 22)], "bulb", .10)
    return [p]


def balloon_body(p, main, light, mark, mark_key):
    """A hot-air balloon 11 high, its basket on the ground at the origin, open toward +z."""
    prof = [(.75, 4.2), (1.2, 4.7), (2.3, 5.9), (3.05, 7.3), (3.25, 8.6), (2.95, 9.8), (2.2, 10.7), (1.1, 11.25), (0, 11.4)]
    n = 24
    v, f, ks = [], [], []
    for j, (r, y) in enumerate(prof):
        for i in range(n):
            a = math.tau * (i + .5) / n
            q = r * (1.0 if i % 2 else 1.035)
            v.append((math.sin(a) * q, y, math.cos(a) * q))
    for j in range(len(prof) - 1):
        for i in range(n):
            f.append([j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i])
            ks.append(main if (i // 2) % 2 else light)
    p.add(v, f, ks)
    p.lathe("gold", [(.70, 4.1), (.82, 4.1), (.84, 4.32), (.72, 4.32)], 20)
    for a in (0, 90, 180, 270):
        A = math.radians(a)
        M = xf((math.sin(A) * 3.32, 8.4, math.cos(A) * 3.32), (0, a, 0))
        if mark == "heart":
            p.plate(mark_key, heart_pts(2.6), .16, M=M, bevel=.05)
        else:
            p.plate(mark_key, star_pts(1.3, .58), .16, M=M, bevel=.05)
    for i in range(12):
        a, b = math.tau * i / 12, math.tau * (i + 1) / 12
        P = [(math.sin(a + (b - a) * t / 5) * 1.28, 4.75 - .3 * math.sin(math.pi * t / 5), math.cos(a + (b - a) * t / 5) * 1.28) for t in range(6)]
        p.tube("gold_l", P, .05, 5, 1)
    # The basket: woven, a red rim, its door on the +z side.
    w, d, h = 2.0, 1.7, .95
    for x0, x1, z0, z1 in ((-w / 2, w / 2, -d / 2, -d / 2), (-w / 2, -w / 2, -d / 2, d / 2), (w / 2, w / 2, -d / 2, d / 2), (-w / 2, -.5, d / 2, d / 2), (.5, w / 2, d / 2, d / 2)):
        for k in range(6):
            y = .16 + k * .15
            p.beam("wood_l" if k % 2 else "plank_d", (x0, y, z0), (x1, y, z1), .15, .13, .03)
    p.box("wood_d", (w + .1, .12, d + .1), (0, .06, 0), bevel=.03)
    for x0, x1, z0, z1 in ((-w / 2, w / 2, -d / 2, -d / 2), (-w / 2, -w / 2, -d / 2, d / 2), (w / 2, w / 2, -d / 2, d / 2), (-w / 2, -.5, d / 2, d / 2), (.5, w / 2, d / 2, d / 2)):
        p.beam("red", (x0 * 1.03, h + .08, z0 * 1.03), (x1 * 1.03, h + .08, z1 * 1.03), .16, .2, .05)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.tube("wood_d", [(sx * w / 2, .1, sz * d / 2), (sx * w / 2, 1.15, sz * d / 2), (sx * .62, 4.2, sz * .45)], .04, 6, 1)
            p.ball("tan", (.17, .22, .17), (sx * (w / 2 + .16), .62, sz * .45), seg=9, rings=6)
    p.disc("steel", .22, .3, (0, 3.2, 0), seg=12)
    for s in (-1, 1):
        p.tube("iron", [(s * .62, 3.75, 0), (s * .2, 3.35, 0)], .03, 5, 1)
    f_ = Neon("Flame", pivot=(0, 3.5, 0), sharp=70)
    f_.lathe("@orange", [(0, 3.5), (.16, 3.62), (.12, 3.9), (0, 4.25)], 8)
    f_.lathe("@yellow", [(0, 3.5), (.19, 3.56), (.18, 3.68), (0, 3.95)], 8)
    return [p, f_]


@vmodel("vg_balloon")
def _():
    return balloon_body(Neon("Balloon", sharp=44), "mag", "mag_l", "heart", "white")


@vmodel("vg_balloon_star")
def _():
    return balloon_body(Neon("Balloon", sharp=44), "lime", "lime_l", "star", "purple")


@vmodel("vg_balloon_blue")
def _():
    return balloon_body(Neon("Balloon", sharp=44), "blue", "sky", "star", "yellow")


BRIDGE, RISE = 48.0, 2.6


@vmodel("vg_bridge")
def _():
    """Cream, 48 long down -z from z 0, 6 wide, over a hump of 2.6; yellow-green rails, lamps. Hit is its deck and rails."""
    p, q = Neon("Bridge", sharp=40), Neon("Hit")
    n = 32

    def y(t):
        return RISE * math.sin(math.pi * t) ** 2
    for i in range(n):
        a, b = i / n, (i + 1) / n
        z0, z1, y0, y1 = -a * BRIDGE, -b * BRIDGE, y(a), y(b)
        k = "cream" if i % 2 else "cream_d"
        p.add([(-3, y0, z0), (3, y0, z0), (3, y1, z1), (-3, y1, z1)], [[0, 1, 2, 3]], k)
        q.add([(-3.4, y0, z0), (3.4, y0, z0), (3.4, y1, z1), (-3.4, y1, z1)], [[0, 1, 2, 3]], "cream")
        for s in (-1, 1):
            v = [(s * 3.0, y0, z0), (s * 3.0, y1, z1), (s * 3.45, y0 + .1, z0), (s * 3.45, y1 + .1, z1), (s * 3.45, y0 - .7, z0), (s * 3.45, y1 - .7, z1), (s * 1.6, y0 - 1.5, z0), (s * 1.6, y1 - 1.5, z1)]
            f = [[0, 1, 3, 2], [2, 3, 5, 4], [4, 5, 7, 6]]
            p.add(v, f if s < 0 else [g[::-1] for g in f], ["lime_l", "gold", "cream_d"])
            w = [(s * 3.2, y0, z0), (s * 3.2, y1, z1), (s * 3.2, y1 + 2.5, z1), (s * 3.2, y0 + 2.5, z0)]
            q.add(w + w, [[0, 1, 2, 3], [7, 6, 5, 4]], "cream")
        p.add([(-1.6, y0 - 1.5, z0), (1.6, y0 - 1.5, z0), (1.6, y1 - 1.5, z1), (-1.6, y1 - 1.5, z1)], [[3, 2, 1, 0]], "tan_d")
    for s in (-1, 1):
        p.tube("lime", [(s * 3.25, y(i / 24) + 1.12, -i / 24 * BRIDGE) for i in range(25)], .11, 8, 1)
        p.tube("lime_d", [(s * 3.25, y(i / 24) + .60, -i / 24 * BRIDGE) for i in range(25)], .06, 6, 1)
        for i in range(33):
            t = i / 32
            p.disc("lime_l", .07, 1.1, (s * 3.25, y(t), -t * BRIDGE), seg=7)
        for i in range(5):
            t = (i + .5) / 5
            Y = y(t)
            z = -t * BRIDGE
            p.disc("gold_d", .13, 2.5, (s * 3.42, Y - .3, z), seg=9)
            p.ball("@bulb", .27, (s * 3.42, Y + 2.45, z), seg=10, rings=7)
            p.lathe("gold", [(.3, 2.66), (.12, 2.86), (0, 2.95)], 10, (s * 3.42, Y, z))
    return [p, q]


@vmodel("vg_palm")
def _():
    p = Neon("Palm", sharp=50)
    P = [(.0, 0, 0), (.12, 1.2, 0), (.38, 2.5, .05), (.8, 3.8, .1)]
    for i in range(8):
        t = i / 7
        x, y = .8 * t ** 1.8, 3.8 * t
        p.lathe("trunk" if i % 2 else "trunk_d", [(.27 - .11 * t, 0), (.30 - .11 * t, .5), (.2 - .08 * t, .56)], 10, (x, y, .1 * t), (0, 0, -8 - 10 * t))
    top = Vector((.92, 4.35, .1))
    for i in range(9):
        a = math.tau * i / 9 + .2
        L = 2.0 + .3 * (i % 2)

        def fn(u, v, a=a, L=L):
            w = .42 * math.sin(math.pi * min(1, v * .92 + .06)) * (1 - .15 * v)
            o = v * L
            d = .55 * math.sin(v * 1.9) - 1.25 * v * v
            c = (u - .5) * 2
            return tuple(top + Vector((math.sin(a) * o + math.cos(a) * w * c, d - .13 * abs(c), math.cos(a) * o - math.sin(a) * w * c)))
        sheet(p, "leaf" if i % 2 else "leaf_d", fn, 4, 6, .02)
    for i in range(3):
        a = math.tau * i / 3
        p.ball("trunk_d", .17, tuple(top + Vector((math.sin(a) * .2, -.15, math.cos(a) * .2))), seg=9, rings=6)
    return [p]


@vmodel("vg_wands")
def _():
    """What the pony at the port waves: an orange wand, held at the origin, up."""
    p = Neon("Wand", sharp=50)
    p.disc("black", .05, .22, (0, -.1, 0), seg=8)
    p.lathe("@orange", [(.05, .12), (.075, .2), (.075, .62), (0, .7)], 10)
    return [p]


# --- the city round it --------------------------------------------------------------------------------------

@vmodel("vg_sky_castle")
def _():
    """The pink one with gold onions, 34 high."""
    p = Neon("Castle", sharp=40)
    p.box("pink", (16, 12, 12), (0, 6, 0), bevel=.5)
    p.box("pink_d", (17, 1.2, 13), (0, 12, 0), bevel=.3)
    for x, z, h, r in ((-8, 4, 17, 2.6), (8, 4, 17, 2.6), (-4, -4, 22, 2.8), (4.5, -4, 24, 2.8), (0, 3, 20, 4.0)):
        p.disc("pink_l", r, h, (x, 0, z), seg=16, bevel=.2)
        p.lathe("pink_d", [(r, h - 1), (r + .5, h - .6), (r + .5, h), (r - .4, h + .2)], 16, (x, 0, z))
        p.lathe("gold", [(r * .7, h), (r * 1.25, h + r * .7), (r * 1.1, h + r * 1.5), (r * .35, h + r * 2.3), (.1, h + r * 3.2), (0, h + r * 3.3)], 16, (x, 0, z), keys=["gold", "gold_l", "gold", "gold", "gold_d"])
        round_bulbs(p, r + .6, h - .3, 14, "bulb", .26, at=(x, z))
        for a in (-40, 0, 40):
            A = math.radians(a)
            p.plate("@mag", arch_pts(.9, 0, 2.0, 5), .2, (x + math.sin(A) * r, h * .6, z + math.cos(A) * r), (0, a, 0), bevel=.03)
    p.plate("wine", arch_pts(4, 0, 6.5, 8), .3, (0, 0, 7.05), bevel=.05)
    arch_bulbs(p, 4, 0, 6.5, 7.2, 22, "bulb", .22, .4)
    return [p]


@vmodel("vg_sky_pagoda")
def _():
    p = Neon("Pagoda", sharp=32)
    y = 0.0
    for i in range(5):
        w = 11 - i * 1.7
        p.box("orange" if i % 2 == 0 else "orange_d", (w, 4.2, w), (0, y + 2.1, 0), bevel=.2)
        for s in (-1, 1):
            for t in (-1, 0, 1):
                p.plate("@yellow", round_rect(w * .16, 1.7, .2), .2, (t * w * .28, y + 2.2, s * (w / 2 + .02)), bevel=.03)
                p.plate("@yellow", round_rect(w * .16, 1.7, .2), .2, (s * (w / 2 + .02), y + 2.2, t * w * .28), (0, 90, 0), bevel=.03)
        W = w / 2 + 1.7
        v = [(-W, y + 4.9, -W), (W, y + 4.9, -W), (W, y + 4.9, W), (-W, y + 4.9, W)]
        u = [(q[0] * .62, y + 5.7, q[2] * .62) for q in v]
        m = [(0, y + 4.15, -W * .96), (W * .96, y + 4.15, 0), (0, y + 4.15, W * .96), (-W * .96, y + 4.15, 0)]
        V = v + u + m
        f, k = [], []
        for a in range(4):
            b = (a + 1) % 4
            f += [[a, 8 + a, 4 + a], [8 + a, b, 4 + b], [8 + a, 4 + b, 4 + a], [a, b, 8 + a][::1]]
            k += ["red", "red", "red_d", "red_dd"]
        p.add(V, [g[::-1] for g in f], k)
        p.add([(q[0] * .8, y + 4.2, q[2] * .8) for q in v], [[0, 1, 2, 3]], "red_dd")
        bulbs(p, [(q[0] + (r[0] - q[0]) * t / 5, y + 4.9 - .75 * math.sin(math.pi * t / 5) - .1, q[2] + (r[2] - q[2]) * t / 5) for q, r in zip(v, v[1:] + v[:1]) for t in range(5)], "bulb", .22)
        y += 5.0
    p.lathe("gold", [(.8, y), (.3, y + 1.4), (.5, y + 2), (.1, y + 4), (0, y + 4.2)], 10)
    return [p]


def ferris(R, n, rim, spoke, cabin, hub, z=1.1):
    """A big wheel about z: "Wheel" turns, "Cabin_i" hang from it (each one's pivot is where it hangs)."""
    w = Neon("Wheel", sharp=50)
    for s in (-1, 1):
        w.tube(rim, [(math.sin(math.tau * i / 40) * R, math.cos(math.tau * i / 40) * R, s * z) for i in range(40)], .02 * R + .08, 7, 1, 1.0, True)
        w.tube(spoke, [(math.sin(math.tau * i / 30) * R * .55, math.cos(math.tau * i / 30) * R * .55, s * z) for i in range(30)], .012 * R + .05, 6, 1, 1.0, True)
        for i in range(n):
            a = math.tau * i / n
            w.tube(spoke, [(0, 0, s * z * .7), (math.sin(a) * R, math.cos(a) * R, s * z)], .010 * R + .05, 6, 1)
        w.plate("@" + hub, star_pts(R * .2, R * .09), .25, (0, 0, s * (z + .1)), (0, 0 if s > 0 else 180, 0), bevel=.05)
        bulbs(w, [(math.sin(math.tau * i / (n * 4)) * R, math.cos(math.tau * i / (n * 4)) * R, s * (z + .1 + .02 * R)) for i in range(n * 4)], "bulb", .012 * R + .06)
    w.tube("iron", [(0, 0, -z - .4), (0, 0, z + .4)], .03 * R + .1, 10, 1)
    for i in range(n):
        a = math.tau * i / n
        w.tube("iron", [(math.sin(a) * R, math.cos(a) * R, -z), (math.sin(a) * R, math.cos(a) * R, z)], .05, 5, 1)
    c = Neon("Cabin", sharp=50)
    r = z * .82
    k = cabin
    c.lathe(k[0], [(r * .25, -r * 1.9), (r * .6, -r * 1.5), (r * .95, -r * .9), (r * .8, -r * .3), (0, 0)], 12, keys=[k[0], k[1], k[0], k[1]])
    c.lathe("gold", [(0, -r * 2.8), (r * .5, -r * 2.8), (r * .62, -r * 2.2), (r * .55, -r * 2.2)], 10)
    for s in (-1, 1):
        c.tube("gold_d", [(s * r * .5, -r * 2.2, 0), (s * r * .3, -r * 1.7, 0)], .03, 5, 1)
    return [w, c]


@vmodel("vg_sky_wheel")
def _():
    """The blue Ferris wheel over the city, 40 high; its axle 21 up. Wheel and one Cabin (the game hangs twelve)."""
    out = ferris(18, 12, "blue", "blue_l", ("purple_l", "white"), "yellow", 2.0)
    s = Neon("Stand", pivot=(0, -21, 0), sharp=40)
    for z in (-3.2, 3.2):
        for x in (-9, 9):
            s.tube("blue_d", [(0, 0, z), (x, -21, z * 1.5)], .7, 9, 1)
        s.tube("blue_d", [(-4.4, -10, z * 1.24), (4.4, -10, z * 1.24)], .4, 8, 1)
    return out + [s]


@vmodel("vg_wheel")
def _():
    """The little one in the hall: 3.2 to its rim."""
    out = ferris(3.2, 8, "teal", "white", ("purple", "blue_l"), "yellow", .62)
    s = Neon("Stand", pivot=(0, -4.6, 0), sharp=40)
    for z in (-1.0, 1.0):
        for x in (-1.7, 1.7):
            s.tube("gold", [(0, 0, z), (x, -4.6, z)], .13, 8, 1)
    s.disc("terra_d", 2.6, .3, (0, -4.6, 0), seg=24)
    round_bulbs(s, 2.62, -4.42, 26, "bulb", .08)
    return out + [s]


@vmodel("vg_sky_fort")
def _():
    p = Neon("Fort", sharp=35)
    p.box("gray", (15, 9, 11), (0, 4.5, 0), bevel=.3)
    for x, z, h, r in ((-7.5, 5, 15, 2.4), (7.5, 5, 15, 2.4), (-7, -5, 20, 2.6), (6, -5, 25, 3.0), (0, 0, 18, 3.6)):
        p.disc("gray_l", r, h, (x, 0, z), seg=14, bevel=.2)
        p.lathe("gray_d", [(r, h - 1.2), (r + .6, h - .6), (r + .6, h + .5), (r, h + .5)], 14, (x, 0, z))
        p.lathe("purple", [(r + .8, h + .4), (.1, h + r * 2.4), (0, h + r * 2.4)], 14, (x, 0, z))
        round_bulbs(p, r + .75, h - .1, 12, "ice", .24, at=(x, z))
        p.plate("@bulb", arch_pts(1.0, 0, 2.2, 5), .2, (x, h * .6, z + r), bevel=.03)
    p.plate("iron_d", arch_pts(4, 0, 5.5, 8), .3, (0, 0, 5.6), bevel=.05)
    return [p]


@vmodel("vg_sky_dome")
def _():
    p = Neon("Theater", sharp=40)
    p.disc("purple", 10, 9, seg=28, bevel=.3)
    p.lathe("purple_l", [(10.6, 8.6), (10.8, 9.6), (10, 9.8), (9.2, 13), (6.5, 16.5), (3, 18.4), (0, 19)], 28, keys=["gold", "gold", "purple_l", "purple", "purple_l", "purple"])
    p.lathe("gold", [(1.4, 18.6), (1.6, 20.5), (.3, 23), (0, 23.4)], 12)
    round_bulbs(p, 10.95, 9.1, 40, "bulb", .28)
    windows(p, 10.02, 2.2, 14, 1.7, 4.2, "mag", "gold")
    for k in range(8):
        a = math.tau * k / 8
        neon(p, "mag", [(math.sin(a) * r, y, math.cos(a) * r) for r, y in ((9.9, 10.1), (9.3, 13.1), (6.6, 16.7), (3.1, 18.6))], .16, 3)
    return [p]


@vmodel("vg_sky_tower")
def _():
    p = Neon("Tower", sharp=40)
    for i in range(6):
        r, y = 4.6 - i * .45, i * 6.5
        p.lathe("teal" if i % 2 else "teal_d", [(r, y), (r - .5, y + 6.2)], 12)
        p.lathe("teal_l", [(r - .5, y + 5.9), (r + .5, y + 6.0), (r + .5, y + 6.5), (r - .5, y + 6.6)], 12)
        round_bulbs(p, r + .55, y + 6.25, 14, "teal_l", .24)
        windows(p, r - .2, y + 1.6, 6, 1.1, 2.8, "yellow", "teal_l")
    p.lathe("teal_l", [(3.2, 39), (5.2, 41), (5.2, 42.6), (2.4, 45), (.4, 47), (.15, 54), (0, 54)], 16, keys=["teal_l", "teal_d", "teal", "teal", "gold", "gold"])
    round_bulbs(p, 5.3, 41.8, 22, "mag", .3)
    p.ball("@red", .6, (0, 54.2, 0), seg=10, rings=7)
    return [p]


@vmodel("vg_sky_gem")
def _():
    """The magenta crystal, 38 high."""
    p = Neon("Gem", sharp=8)
    p.lathe("mag", [(3.5, 0), (8.5, 15), (6.5, 26), (0, 38)], 6, keys=["mag_d", "mag", "mag_l"])
    p.lathe("purple", [(2.0, 0), (4.8, 8), (3.4, 14), (0, 21)], 6, (8, 0, 3), (0, 20, -10), keys=["purple_d", "purple", "purple_l"])
    p.lathe("mag", [(1.8, 0), (4.0, 7), (2.8, 12), (0, 18)], 6, (-8, 0, 2), (0, 50, 9), keys=["mag_d", "mag", "mag_l"])
    for i in range(6):
        a = math.tau * i / 6
        neon(p, "mag_l", [(math.sin(a) * r, y, math.cos(a) * r) for r, y in ((3.5, 0), (8.55, 15), (6.55, 26), (.1, 38))], .16, 1)
    return [p]


@vmodel("vg_float")
def _():
    """A sign on nothing: a cloud with a coin in it."""
    p = Neon("Float", sharp=50)
    p.puffs("lime_l", [((0, 0, 0), (2.6, 1.6, .9)), ((-2.2, -.4, 0), (1.7, 1.1, .8)), ((2.2, -.4, 0), (1.7, 1.1, .8)), ((.6, 1.0, 0), (1.5, 1.1, .8))], 14, 8)
    p.disc("@yellow", 1.15, .3, (0, .1, .8), (90, 0, 0), 24, .06)
    p.plate("gold_d", star_pts(.7, .3), .3, (0, .1, 1.1), bevel=.05)
    return [p]


# --- the resort from outside -----------------------------------------------------------------------------------

@vmodel("vg_resort")
def _():
    """Dark red round tiers, one on another and none of them straight, bulbs round every rim; 47 high. Front +z: its door
    at z 24.6, 4.4 by 6.4, with gold leaves."""
    p = Neon("Resort", sharp=36)
    x = z = y = 0.0
    tiers = [(24, 9.0, 0, 0), (21, 6, .6, -1.5), (17.5, 6, 1.5, -2.2), (19.5, 5, 1.0, -1.6), (14, 6, 2.4, -2.6), (15.5, 4.5, 1.6, -2.0), (9.5, 7, 2.6, -3.0)]
    for i, (R, h, dx, dz) in enumerate(tiers):
        c = (dx, dz)
        p.lathe("brick_d" if i % 2 else "brick", [(R - .7, y), (R, y + h - 1.0)], 40, (dx, 0, dz))
        p.lathe("red", [(R, y + h - 1.0), (R + 1.1, y + h - .8), (R + 1.1, y + h), (R - 3, y + h + .5), (0, y + h + .6)], 40, (dx, 0, dz), keys=["gold_d", "brick_l", "brick_d", "brick_dd"])
        round_bulbs(p, R + 1.2, y + h - .4, int(R * 2.6), "bulb", .27, at=c)
        q = Neon("t")
        windows(q, R - .7 + .7 * (2.2 if i else 2.6) / (h - 1), y + (2.2 if i else 2.6), int(R * .8) if i else 18, 1.8, min(3.4, h - 2.9), "lime", "gold_d", skip=(0,) if i == 0 else (), lean=math.degrees(math.atan(.7 / (h - 1))))
        p.add(q.v, q.f, [q.mats[k] for k in q.m], xf((dx, 0, dz)))
        y += h
    p.lathe("gold", [(9, y), (7, y + 2.2), (2, y + 3.4), (0, y + 3.5)], 24, (2.6, 0, -3.0))
    # The door.
    p.box("brick_d", (9.4, 8.2, 3.4), (0, 4.1, 23.2), bevel=.25)
    p.box("gold", (10.2, .7, 4.0), (0, 8.4, 23.2), bevel=.15)
    arch_frame(p, "gold", 4.4, 0, 6.4, .5, .5, 24.8, True)
    p.plate("wine", arch_pts(4.4, 0, 6.4, 10), .3, (0, 0, 24.72), bevel=.02)
    for s in (-1, 1):
        half = [(0, .05), (2.1, .05)] + [(2.1 * math.cos(math.pi * t / 16), 4.25 + 2.1 * math.sin(math.pi * t / 16)) for t in range(9)]
        p.plate("gold", [(s * (a + .04), b) for a, b in half], .2, (0, 0, 24.98), bevel=.05)
        p.plate("gold_d", [(s * (a * .78 + .25), b * .9 + .3) for a, b in half], .1, (0, 0, 25.1), bevel=.03)
        p.ball("gold_l", .16, (s * .32, 2.6, 25.25), seg=9, rings=6)
        p.lathe("olive", [(.62, 0), (.55, .5), (.45, .7), (.45, 6.2), (.6, 6.6), (.7, 7.4)], 14, (s * 3.7, 0, 25.4))
    arch_bulbs(p, 4.4, .4, 6.4, 25.45, 26, "bulb", .19, .3)
    p.add([(-2.6, .03, 25.2), (2.6, .03, 25.2), (2.6, .03, 36), (-2.6, .03, 36)], [[0, 3, 2, 1][::-1]], "red")
    for s in (-1, 1):
        p.add([(s * 2.6, .035, 25.2), (s * 2.9, .035, 25.2), (s * 2.9, .035, 36), (s * 2.6, .035, 36)], [[0, 1, 2, 3] if s < 0 else [3, 2, 1, 0]][0:1], "gold")
    return [p]


@vmodel("vg_sign_head")
def _():
    """His hair in lights, and what is under it: a pompadour, sideburns, a grin, a bow tie. 8 high, facing +z."""
    p = Neon("Sign", sharp=50)
    pomp = [(-2.4, 3.6, 0), (-3.1, 4.8, 0), (-2.7, 6.3, 0), (-1.0, 7.4, 0), (1.3, 7.6, 0), (3.0, 6.7, 0), (3.3, 5.4, 0), (2.4, 4.6, 0), (.8, 4.6, 0), (-.6, 5.1, 0), (-1.7, 4.6, 0)]
    neon(p, "purple_l", pomp, .15, 4, True)
    neon(p, "pink", [(-1.9, 5.4, .05), (-1.2, 6.5, .05), (.5, 6.9, .05), (2.1, 6.3, .05), (2.4, 5.6, .05)], .11, 4)
    neon(p, "pink", [(-1.0, 5.7, .05), (.3, 6.1, .05), (1.5, 5.6, .05)], .09, 4)
    for s in (-1, 1):
        neon(p, "purple_l", [(s * 2.0, 4.2, 0), (s * 2.35, 3.0, 0), (s * 1.9, 2.0, 0), (s * 1.6, 2.7, 0), (s * 1.7, 3.8, 0)], .11, 3, True)
        neon(p, "green", [(s * 1.2, 3.55, 0), (s * .75, 3.85, 0), (s * .35, 3.5, 0)], .11, 3)
        neon(p, "orange", [(s * .15, .75, 0), (s * 1.5, 1.35, 0), (s * 1.5, .1, 0)], .13, 1, True)
    neon(p, "white", [(-.9, 2.5, 0), (-.2, 2.1, 0), (.7, 2.3, 0), (1.1, 2.8, 0)], .12, 4)
    neon(p, "gold", [(-1.1, 2.55, 0), (-1.6, 1.9, 0)], .02, 1)
    for x, y0, y1 in ((-2, .2, 6), (2, .2, 6), (0, 0, 7)):
        p.tube("iron_d", [(x, y0 - .4, -.35), (x, y1, -.35)], .07, 5, 1)
    p.tube("iron_d", [(-3, 4.4, -.35), (3, 4.4, -.35)], .07, 5, 1)
    return [p]


# --- the hall ------------------------------------------------------------------------------------------------------

HALL, HBAY, HTALL = 21.0, 11.27, 13.0


def wave_wall(p, hole=None):
    if hole:
        wall_hole(p, "tan", HBAY, HTALL, hole, 0)
    else:
        p.add([(-HBAY / 2, 0, 0), (HBAY / 2, 0, 0), (HBAY / 2, HTALL, 0), (-HBAY / 2, HTALL, 0)], [[0, 1, 2, 3]], "tan")
    # Sand, wave on wave, clear of the opening.
    for y0, k in ((1.5, "tan_l"), (8.6, "tan_l"), (9.6, "tan_d"), (10.4, "tan_l")):
        for s in (-1, 1) if y0 < 8 else (0,):
            x0, x1 = (-HBAY / 2, HBAY / 2) if s == 0 else ((-HBAY / 2, -3.4) if s < 0 else (3.4, HBAY / 2))
            n = 20 if s == 0 else 6
            v, f = [], []
            for i in range(n + 1):
                x = x0 + (x1 - x0) * i / n
                w = .16 * math.sin(x * 2.23)
                v += [(x, y0 + w, .03), (x, y0 + .42 + w * 1.5, .03)]
            for i in range(n):
                f.append([i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1])
            p.add(v, f, k)
    # The skirting, and not across a door.
    w = hole[0] / 2 if hole and hole[1] == 0 else 0
    if w:
        for s in (-1, 1):
            p.box("brown", (HBAY / 2 - w, .9, .16), (s * (HBAY / 2 + w) / 2, .45, .06), bevel=.04)
    else:
        p.box("brown", (HBAY, .9, .16), (0, .45, .06), bevel=.04)
    for s in (-1, 1):
        x = s * HBAY / 2
        p.box("brown", (1.1, HTALL - 1.6, .7), (x, HTALL / 2, .1), bevel=.08)
        p.box("brown_d", (1.4, 1.2, .95), (x, .6, .1), bevel=.08)
        p.box("gold", (1.5, .35, 1.0), (x, HTALL - 2.1, .1), bevel=.08)
        p.box("gold_d", (1.25, .16, .85), (x, 1.3, .1), bevel=.05)
    p.box("terra", (HBAY + .4, .8, .9), (0, HTALL - 1.3, .3), bevel=.08)
    p.box("red", (HBAY + .4, .7, 1.4), (0, HTALL - .5, .5), bevel=.08)
    p.box("gold", (HBAY + .4, .16, 1.0), (0, HTALL - 1.78, .3), bevel=.04)
    bulbs(p, [(-HBAY / 2 + HBAY * (i + .5) / 12, HTALL - .95, 1.12) for i in range(12)], "bulb", .13)


@vmodel("vg_bay")
def _():
    """A twelfth of the hall's wall, a tall window in it with the evening behind."""
    p = Neon("Bay", sharp=36)
    wave_wall(p, (4.2, 1.6, 8.2))
    arch_frame(p, "brown_d", 4.2, 1.6, 8.2, .35, .35, .0)
    for x in (-.7, .7):
        p.box("brown", (.12, 6.0, .14), (x, 4.7, -.1), bevel=.02)
    for y in (3.5, 5.4):
        p.box("brown", (4.2, .12, .14), (0, y, -.1), bevel=.02)
    p.box("terra_d", (5.4, .25, .7), (0, 1.45, .3), bevel=.06)
    return [p]


@vmodel("vg_bay_sky")
def _():
    """What is behind that window: sky and cloud. The game darkens it with the evening."""
    p = Neon("Sky", sharp=36)
    p.plate("sky", arch_pts(4.2, 1.6, 8.2, 10), .06, (0, 0, -.35), bevel=.0)
    for i, (x, y, r) in enumerate(((-1.2, 2.3, .8), (.2, 2.0, 1.0), (1.5, 2.4, .7))):
        p.ball("white", (r, r * .6, .1), (x, y, -.3), seg=12, rings=6)
    return [p]


@vmodel("vg_bay_door")
def _():
    """And one with a way out in it: a horseshoe of bulbs round red curtains, dark beyond. 4.4 by 6.4, and 2.4 deep."""
    p = Neon("Bay", sharp=36)
    wave_wall(p, (4.4, 0, 6.4))
    for i, k in enumerate(("gold", "red_d", "gold")):
        arch_frame(p, k, 4.4 + i * .55, 0, 6.4 + i * .28, .28, .42 - i * .1, 0, True)
    arch_bulbs(p, 4.4, .3, 6.4, .5, 25, "bulb", .16, .42)
    v = [(-2.2, 0, 0), (-2.2, 0, -2.4), (-2.2, 6.4, -2.4), (-2.2, 6.4, 0)]
    p.add(v, [[0, 1, 2, 3][::-1]], "red_dd")
    p.add([(-q[0], q[1], q[2]) for q in v], [[0, 1, 2, 3]], "red_dd")
    p.add([(-2.2, 0, -2.4), (2.2, 0, -2.4), (2.2, 6.4, -2.4), (-2.2, 6.4, -2.4)], [[0, 1, 2, 3]], "plum")
    p.add([(-2.2, .02, 0), (2.2, .02, 0), (2.2, .02, -2.4), (-2.2, .02, -2.4)], [[0, 1, 2, 3]], "wine")
    p.add([(-2.2, 6.4, 0), (2.2, 6.4, 0), (2.2, 6.4, -2.4), (-2.2, 6.4, -2.4)], [[3, 2, 1, 0]], "plum")
    for s in (-1, 1):
        def fn(u, v, s=s):
            pull = .55 * math.exp(-((v - .6) / .18) ** 2)
            return (s * (2.15 - u * (1.05 - pull)), 6.2 - v * 6.1, -.45 + .12 * math.cos(u * 14.0))
        sheet(p, "red", fn, 12, 10, .02, "gold")
        p.ring("gold", .22, .06, (s * 1.86, 2.55, -.4), seg=10, rs=5)
    return [p]


@vmodel("vg_door")
def _():
    """The same door for any other wall: it stands on z 0 and nothing of it is behind that. 4.4 by 6.4."""
    p = Neon("Door", sharp=36)
    p.plate("plum", arch_pts(4.4, 0, 6.4, 10), .04, (0, 0, .04), bevel=.0)
    for i, k in enumerate(("gold", "red_d", "gold")):
        arch_frame(p, k, 4.4 + i * .55, 0, 6.4 + i * .28, .28, .62 - i * .1, 0, True)
    arch_bulbs(p, 4.4, .3, 6.4, .7, 25, "bulb", .16, .42)
    for s in (-1, 1):
        def fn(u, v, s=s):
            pull = .55 * math.exp(-((v - .6) / .18) ** 2)
            return (s * (2.15 - u * (1.05 - pull)), 6.2 - v * 6.1, .30 + .10 * math.cos(u * 14.0))
        sheet(p, "red", fn, 12, 10, .02, "gold")
        p.ring("gold", .22, .06, (s * 1.86, 2.55, .34), seg=10, rs=5)
    return [p]


def icon(name):
    def wrap(fn):
        @vmodel(name)
        def _():
            p = Neon("Icon", sharp=50)
            p.puffs("plum_l", [((0, 0, -.25), (1.5, .95, .22)), ((-1.2, -.15, -.25), (.9, .65, .2)), ((1.2, -.15, -.25), (.9, .65, .2)), ((0, .6, -.25), (.9, .6, .2))], 14, 8)
            fn(p)
            return [p]
        return _
    return wrap


@icon("vg_icon_show")
def _(p):
    """Over the stage's door: a star, and a prairie dog's two ears."""
    neon(p, "yellow", [(x, y, 0) for x, y in star_pts(.85, .38)], .07, 1, True)


@icon("vg_icon_arcade")
def _(p):
    neon(p, "blue_l", [(-.55, -.45, 0), (-.75, .2, 0), (-.4, .75, 0), (0, .88, 0), (.4, .75, 0), (.75, .2, 0), (.55, -.45, 0)], .09, 3)
    bulbs(p, [(-.62, .1, .1), (-.3, .68, .1), (.3, .68, .1), (.62, .1, .1)], "white", .07, False)


@icon("vg_icon_yonder")
def _(p):
    neon(p, "sky", [(-1.3, -.5, 0), (-.5, -.45, 0), (.35, -.1, 0), (.5, .5, 0), (0, .8, 0), (-.5, .5, 0), (-.35, -.1, 0), (.5, -.45, .08), (1.3, -.5, .08)], .08, 4)
    p.plate("@yellow", star_pts(.24, .13, 8), .1, (0, .32, 0), bevel=.02)


@icon("vg_icon_balloon")
def _(p):
    neon(p, "mag", [(-.22, -.35, 0), (-.7, .3, 0), (-.45, .85, 0), (0, 1.0, 0), (.45, .85, 0), (.7, .3, 0), (.22, -.35, 0)], .08, 3, True)
    neon(p, "gold", [(-.2, -.55, 0), (.2, -.55, 0), (.15, -.85, 0), (-.15, -.85, 0)], .06, 1, True)


@vmodel("vg_floor")
def _():
    """The hall's floor, 21.6 round: terracotta and cream, a sunburst in the middle."""
    p = Neon("Floor", sharp=30)
    n = 48
    rings = [(4.5, 9.6, lambda i: "cream" if i % 4 < 2 else "terra"), (9.6, 10.2, lambda i: "gold_d"), (10.2, 15.2, lambda i: "tan_l" if (i // 2) % 2 else "cream"),
             (15.2, 15.7, lambda i: "terra_d"), (15.7, 21.8, lambda i: "terra" if (i // 2) % 2 else "terra_d")]
    p.lathe("gold", [(4.5, 0), (0, 0)], n)
    for r0, r1, key in rings:
        v, f, k = [], [], []
        for i in range(n):
            a = math.tau * i / n
            v += [(math.sin(a) * r0, 0, math.cos(a) * r0), (math.sin(a) * r1, 0, math.cos(a) * r1)]
        for i in range(n):
            j = (i + 1) % n
            f.append([i * 2, i * 2 + 1, j * 2 + 1, j * 2])
            k.append(key(i))
        p.add(v, f, k)
    return [p]


@vmodel("vg_ceiling")
def _():
    """What is over it: a shallow dome of panels, rings of bulbs, clouds hung in it. From y 0 (the walls' top) up 6."""
    p = Neon("Ceiling", sharp=30)
    n = 24
    prof = [(21.8, 0), (17.5, 2.6), (11.5, 4.7), (5, 5.8), (0, 6)]
    v, f, k = [], [], []
    for r, y in prof[:-1]:
        for i in range(n):
            a = math.tau * i / n
            v.append((math.sin(a) * r, y, math.cos(a) * r))
    v.append((0, 6, 0))
    for j in range(3):
        for i in range(n):
            m = (i + 1) % n
            f.append([j * n + i, (j + 1) * n + i, (j + 1) * n + m, j * n + m][::-1])
            k.append(("teal_dd", "navy")[(i // 2 + j) % 2])
    for i in range(n):
        f.append([3 * n + i, len(v) - 1, 3 * n + (i + 1) % n][::-1])
        k.append("gold_d" if i % 2 else "gold")
    p.add(v, [g[::-1] for g in f] if False else f, k)
    for (r, y), c in zip(prof[1:4], ("bulb", "mag_l", "bulb")):
        p.ring("gold", r, .16, (0, y - .12, 0), seg=48, rs=6)
        round_bulbs(p, r, y - .34, int(r * 3), c, .15)
    rng = random.Random(3)
    for i in range(9):
        a = math.tau * i / 9 + .3
        r = rng.uniform(8, 15)
        x, z, y = math.sin(a) * r, math.cos(a) * r, rng.uniform(-1.2, .4)
        p.puffs("white", [((x, y, z), (1.6, .7, 1.0)), ((x + 1.2, y - .15, z + .2), (1.0, .5, .8)), ((x - 1.2, y - .1, z - .2), (1.1, .55, .8)), ((x + .2, y + .4, z), (.9, .5, .7))], 12, 7)
    return [p]


@vmodel("vg_fountain")
def _():
    """Teal tiers in a brown basin, 4 to the rim; the statue stands on its top, 3.1 up. "Water" is the falling part."""
    p = Neon("Fountain", sharp=36)
    p.lathe("brown", [(4.1, 0), (4.3, .1), (4.3, .75), (4.45, .85), (4.3, 1.0), (3.85, 1.0), (3.8, .5), (0, .45)], 36, keys=["brown_d", "brown", "gold_d", "gold", "gold", "brown", "teal"])
    p.lathe("teal", [(2.5, .4), (2.6, 1.35), (2.9, 1.45), (2.9, 1.7), (2.5, 1.72), (2.45, 1.55), (1.4, 1.5), (1.5, 2.2), (1.75, 2.3), (1.75, 2.55), (1.35, 2.56), (1.3, 2.45), (.85, 2.45), (.9, 3.0), (1.1, 3.1), (0, 3.12)], 28,
            keys=["teal_d", "teal", "teal_l", "teal", "teal_l", "teal", "teal_d", "teal", "teal_l", "teal", "teal_l", "teal", "teal_d", "gold", "gold_l"])
    round_bulbs(p, 4.48, .52, 40, "bulb", .1)
    round_bulbs(p, 2.95, 1.57, 24, "teal_l", .08)
    w = Neon("Water", sharp=80)
    w.lathe("teal_l", [(3.8, .66), (0, .67)], 28)
    w.lathe("sky", [(2.42, 1.62), (1.4, 1.63)], 24)
    for k, (R, y0, y1, n) in enumerate(((1.75, 2.5, 1.6, 10), (2.9, 1.66, .66, 16))):
        for i in range(n):
            a = math.tau * i / n
            P = [(math.sin(a) * (R + .32 * t), y0 + .12 * math.sin(math.pi * t) - (y0 - y1) * t * t, math.cos(a) * (R + .32 * t)) for t in (0, .33, .66, 1)]
            w.tube("sky" if i % 2 else "teal_l", P, [.10, .13, .12, .15], 6, 2, .5)
    return [p, w]


@vmodel("vg_podium")
def _():
    """A barker's stand, dark wood, 1.9 high with a red cloth and a star in bulbs. Front +z; he stands behind it."""
    p = Neon("Podium", sharp=36)
    p.box("wood_d", (2.3, 1.2, 1.1), (0, .6, 0), bevel=.06, taper=.94)
    p.box("wood", (2.6, .2, 1.4), (0, 1.3, 0), bevel=.06)
    p.box("gold_d", (2.4, .1, 1.2), (0, .12, 0), bevel=.03)
    for x in (-.78, 0, .78):
        p.box("wood", (.62, .84, .06), (x, .66, .53), bevel=.03)
    p.plate("@yellow", star_pts(.30, .13), .06, (0, .68, .6), bevel=.015)
    bulbs(p, [(-1.2 + 2.4 * i / 11, 1.3, .74) for i in range(12)], "bulb", .07)
    for s in (-1, 1):
        p.tube("gold", [(s * 1.15, 1.4, -.5), (s * 1.15, 3.3, -.5)], .05, 7, 1)
    n = 8
    for i in range(n):
        x0, x1 = -1.35 + 2.7 * i / n, -1.35 + 2.7 * (i + 1) / n
        both(p, [(x0, 3.75, -.75), (x1, 3.75, -.75), (x1, 3.3, .35), (x0, 3.3, .35), ((x0 + x1) / 2, 3.0, .38)], [[0, 3, 2, 1], [3, 4, 2]], "red" if i % 2 else "white")
    return [p]


@vmodel("vg_carousel")
def _():
    """The swings: "Stand" and "Turn" (a ring of bulbs, eight teal bowls on purple ropes, hung as at rest). 7 high."""
    s = Neon("Stand", sharp=40)
    s.disc("terra_d", 3.0, .3, seg=28)
    s.lathe("gold", [(.7, .3), (.4, .9), (.28, 2.2), (.28, 6.2), (.5, 6.5)], 16, keys=["gold", "red", "red", "gold"])
    round_bulbs(s, 3.02, .16, 30, "bulb", .08)
    t = Neon("Turn", pivot=(0, 6.5, 0), sharp=40)
    t.lathe("purple_d", [(.4, 5.9), (3.0, 6.3), (3.1, 6.6), (1.4, 7.4), (0, 7.8)], 24, keys=["purple_d", "gold", "purple", "purple_l"])
    round_bulbs(t, 3.14, 6.45, 28, "bulb", .1)
    t.ball("@mag", .3, (0, 7.95, 0), seg=10, rings=7)
    for i in range(8):
        a = math.tau * i / 8
        x, z = math.sin(a) * 2.75, math.cos(a) * 2.75
        for d in (-.32, .32):
            t.tube("purple_l", [(x, 6.35, z), (x * 1.18 + math.cos(a) * d, 2.4, z * 1.18 - math.sin(a) * d)], .03, 5, 1)
        t.lathe("teal", [(0, 1.7), (.42, 1.78), (.55, 2.15), (.5, 2.42), (.42, 2.42), (.4, 2.0), (0, 1.95)], 12, (x * 1.18, 0, z * 1.18), keys=["teal_d", "teal", "teal", "teal_l", "teal_l", "purple"])
    return [s, t]


@vmodel("vg_ceilrail")
def _():
    """The little coaster under the ceiling: a ring of 13, up and down, blue rails and rainbow pieces. Middle at the origin."""
    p = Neon("Rail", sharp=50)
    n = 72

    def at(i, dr=0.0):
        a = math.tau * i / n
        return (math.sin(a) * (13 + dr), 1.1 * math.sin(a * 3), math.cos(a) * (13 + dr))
    for d in (-.45, .45):
        p.tube("blue", [at(i, d) for i in range(n)], .09, 6, 1, 1.0, True)
    for i in range(0, n):
        k = BOW[i % 6] if (i // 12) % 2 else "blue_l"
        p.beam(k, at(i, -.5), at(i, .5), .16, .1, .02)
    for i in range(0, n, 6):
        x, y, z = at(i)
        p.tube("iron", [(x, y, z), (x, 5.0, z)], .035, 5, 1)
    return [p]


@vmodel("vg_minicar")
def _():
    p = Neon("Car", sharp=60)
    p.puffs("white", [((0, .28, 0), (.6, .36, .8)), ((-.25, .22, .6), (.38, .28, .36)), ((.25, .22, .6), (.38, .28, .36)), ((0, .25, -.7), (.42, .32, .34))], 12, 7)
    return [p]


@vmodel("vg_poster")
def _():
    """A gold frame with a hat, a rabbit's ears and a star in it. 2 by 2.8, flat on z 0."""
    p = Neon("Poster", sharp=36)
    p.box("gold", (2.1, 2.9, .12), (0, 1.45, .06), bevel=.05)
    p.box("purple_d", (1.8, 2.6, .06), (0, 1.45, .13), bevel=.02)
    p.lathe("mag_d", [(.34, 0), (.36, .55), (0, .56)], 14, M=xf((0, .75, .17), (0, 0, 0), (1, 1, .12)))
    p.box("mag_d", (1.05, .08, .05), (0, 1.30, .18), bevel=.02)
    for s in (-1, 1):
        p.ball("gray_l", (.09, .33, .03), (s * .13, 1.66, .18), (0, 0, -s * 9), seg=10, rings=7)
    p.plate("yellow", star_pts(.26, .11), .05, (.5, 2.3, .18), bevel=.01)
    return [p]


@vmodel("vg_office")
def _():
    """His office, hung on the wall over the hall: a round floor of 5.2 with its top at y 0, gold bars, six pale arches,
    a ribbed white dome. The wall is at z 0, the hall at +z, its middle at z 3.4. Desk and carpet in it."""
    p = Neon("Office", sharp=36)
    c = (0, 0, 3.4)
    p.lathe("cream", [(0, -2.6), (1.5, -2.2), (4.4, -.9), (5.6, -.6), (5.6, -.02), (5.4, 0), (0, 0)], 32, c, keys=["gold_d", "gold", "red_d", "gold", "gold_l", "cream"])
    p.lathe("red", [(4.4, .015), (0, .02)], 32, c)
    p.lathe("wine", [(3.4, .025), (3.0, .026)], 32, c)
    for i in range(8):
        a = math.tau * i / 8
        p.tube("wine", [(c[0] + math.sin(a + .5 * t) * (1.2 + .55 * t), .03, c[2] + math.cos(a + .5 * t) * (1.2 + .55 * t)) for t in [j / 4 for j in range(13)]], .05, 5, 2, .15)
    round_bulbs(p, 5.7, -.32, 34, "bulb", .11, -112, 112, (0, 3.4))
    arcs = [-112 + 32 * i for i in range(8)]
    for a in arcs:
        A = math.radians(a)
        x, z = math.sin(A) * 5.2, 3.4 + math.cos(A) * 5.2
        p.lathe("cream", [(.26, 0), (.2, .3), (.17, .5), (.17, 3.6), (.28, 3.9)], 10, (x, 0, z), keys=["gold", "gold_d", "cream", "gold"])
    for a, b in zip(arcs, arcs[1:]):
        P = []
        for t in range(9):
            A = math.radians(a + (b - a) * t / 8)
            P.append((math.sin(A) * 5.2, 3.7 + .75 * math.sin(math.pi * t / 8), 3.4 + math.cos(A) * 5.2))
        p.tube("cream_d", P, .13, 7, 1)
        for y in (.5, .95):
            p.tube("gold", [(math.sin(math.radians(a + (b - a) * t / 4)) * 5.2, y, 3.4 + math.cos(math.radians(a + (b - a) * t / 4)) * 5.2) for t in range(5)], .05, 6, 1)
    p.lathe("cream", [(5.6, 4.3), (5.7, 4.7), (5.2, 4.9)], 32, c, keys=["gold", "gold_l"])
    n = 32
    for i in range(n):
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
        k = "white" if i % 2 else "white_d"
        for (r0, y0), (r1, y1) in (((5.3, 4.8), (4.3, 6.4)), ((4.3, 6.4), (2.4, 7.4)), ((2.4, 7.4), (0.01, 7.7))):
            v = [(math.sin(a) * r, y, 3.4 + math.cos(a) * r) for a, r, y in ((a0, r0, y0), (a1, r0, y0), (a1, r1, y1), (a0, r1, y1))]
            p.add(v + v, [[0, 1, 2, 3], [7, 6, 5, 4]], k)
    p.ball("gold", .4, (0, 7.9, 3.4), seg=12, rings=8)
    p.add([(-4.2, 0, .05), (4.2, 0, .05), (4.2, 5, .05), (-4.2, 5, .05)], [[0, 1, 2, 3]], "cream")
    return [p]


@vmodel("vg_desk")
def _():
    """His desk, 3.4 wide, dark; a banker's lamp at its left end. Its front (where you stand) is +z, he sits at -z."""
    p = Neon("Desk", sharp=36)
    p.box("wood_d", (3.4, .9, 1.3), (0, .45, 0), bevel=.06)
    p.box("brown_d", (3.8, .18, 1.7), (0, .98, 0), bevel=.06)
    p.box("green_d", (1.6, .03, 1.0), (0, 1.085, 0), bevel=.01)
    for x in (-1.1, 0, 1.1):
        p.box("wood", (.95, .62, .05), (x, .46, .66), bevel=.03)
        p.plate("gold", heart_pts(.0001) if False else round_rect(.3, .12, .05), .06, (x, .46, .7), bevel=.015)
    p.disc("gold_d", .2, .06, (-1.45, 1.07, -.1), seg=14)
    p.tube("gold", [(-1.45, 1.1, -.1), (-1.45, 1.5, -.16), (-1.45, 1.68, -.05)], .035, 7, 3)
    p.lathe("green_d", [(.07, -.27), (.12, -.25), (.12, .25), (.07, .27)], 14, (-1.45, 1.66, .04), (0, 0, 90))
    p.box("paper", (.5, .03, .7), (1.3, 1.09, .15), (0, 14, 0), .01)
    p.box("paper", (.5, .03, .7), (1.38, 1.12, .1), (0, -6, 0), .01)
    return [p]


@vmodel("vg_box")
def _():
    """THE BOX: olive-gray, a grille on its front (+z), and "Button" on top, red, down when a hoof is on it. .8 wide."""
    p = Neon("Box", sharp=36)
    p.box("olive", (.8, .5, .56), (0, .25, 0), bevel=.06)
    p.box("olive_d", (.86, .07, .62), (0, .04, 0), bevel=.02)
    for i in range(5):
        p.box("black", (.52, .028, .03), (0, .15 + i * .055, .285), bevel=.008)
    p.disc("gold_d", .17, .04, (0, .5, 0), seg=16)
    p.tube("black", [(-.38, .1, -.2), (-.8, .04, -.3), (-1.2, .03, -.6)], .025, 5, 3)
    p.ball("@red", .045, (.3, .44, .27), seg=8, rings=6)
    b = Neon("Button", pivot=(0, .52, 0), sharp=36)
    b.disc("red", .125, .10, (0, .52, 0), seg=16, bevel=.03)
    return [p, b]


@vmodel("vg_mic")
def _():
    """His microphone: chrome, on a cord that comes down from above. The head at the origin, facing +z."""
    p = Neon("Mic", sharp=40)
    p.box("steel", (.30, .40, .24), (0, 0, 0), bevel=.10, seg=2)
    for i in range(4):
        p.box("iron", (.25, .03, .02), (0, -.11 + .07 * i, .122), bevel=.005)
    p.box("iron", (.05, .34, .26), (0, 0, 0), bevel=.02)
    p.disc("steel", .06, .3, (0, -.48, 0), seg=10)
    p.tube("black", [(0, .2, 0), (0, 3, 0), (0, 9, 0)], .02, 5, 1)
    return [p]


@vmodel("vg_plan")
def _():
    """The plan of the city on an easel: blue, white lines, and his face on every house. 2.4 wide, front +z."""
    p = Neon("Plan", sharp=36)
    for s in (-1, 1):
        p.beam("wood", (s * .9, 0, .1), (s * .35, 2.7, -.1), .09)
    p.beam("wood", (0, 0, -.8), (0, 2.5, -.12), .09)
    M = xf((0, 1.55, .08), (-5, 0, 0))
    p.plate("blue_d", round_rect(2.4, 1.7, .04), .05, M=M, bevel=.01)
    rng = random.Random(5)
    for i in range(7):
        x, w, h = -1.0 + i * .33, .22, rng.uniform(.4, 1.2)
        p.plate("sky", [(-w / 2, 0), (w / 2, 0), (w / 2, h), (-w / 2, h)], .012, M=M @ xf((x, -.75, .03)), bevel=.002)
        f = M @ xf((x, -.75 + h * .62, .045))
        p.disc("purple_l", .115, .012, M=f @ xf((0, 0, 0), (90, 0, 0)), seg=14, bevel=.002)
        p.plate("white", [(-.10, .02), (.10, .02), (.13, .12), (.0, .17), (-.13, .12)], .012, M=f @ xf((0, 0, .014)), bevel=.002)
        for s in (-1, 1):
            p.disc("black", .013, .006, M=f @ xf((s * .035, -.01, .014), (90, 0, 0)), seg=6, bevel=.001)
    return [p]


# --- the arcade -----------------------------------------------------------------------------------------------------

@vmodel("vg_arc_bay")
def _():
    """Its wall, 6 wide, 7 high: purple dark with stars, a band of light."""
    p = Neon("Bay", sharp=36)
    p.add([(-3, 0, 0), (3, 0, 0), (3, 7, 0), (-3, 7, 0)], [[0, 1, 2, 3]], "plum")
    p.box("purple_d", (6, .8, .2), (0, .4, .08), bevel=.04)
    p.box("purple_d", (6, .5, .5), (0, 6.75, .2), bevel=.05)
    neon(p, "mag", [(-3, 6.3, .16), (3, 6.3, .16)], .06, 1)
    neon(p, "blue_l", [(-3, 1.1, .1), (3, 1.1, .1)], .045, 1)
    rng = random.Random(9)
    for i in range(9):
        x, y, s = -2.6 + 5.2 * ((i * .618) % 1), 1.7 + 4.2 * ((i * .414 + .1) % 1), rng.uniform(.14, .34)
        p.plate("yellow" if i % 3 else "green", star_pts(s, s * .42), .05, (x, y, .04), (0, 0, rng.uniform(-20, 20)), .01)
    return [p]


@vmodel("vg_arc_floor")
def _():
    """Brown carpet, 30 by 24, swirls on it."""
    p = Neon("Floor", sharp=30)
    p.add([(-15, 0, -12), (15, 0, -12), (15, 0, 12), (-15, 0, 12)], [[3, 2, 1, 0]], "rug")
    rng = random.Random(2)
    for i in range(8):
        for j in range(6):
            x, z = -13.2 + i * 3.7 + (j % 2) * 1.2, -10.2 + j * 4.0
            a0, s = rng.uniform(0, 6), rng.choice((-1, 1))
            n = 18
            q = [(x + math.sin(a0 + s * t * .42) * (.12 + .075 * t), z + math.cos(a0 + s * t * .42) * (.12 + .075 * t)) for t in range(n)]
            ribbon(p, ("rug_l", "brown_d", "purple_d")[(i + j) % 3], q, [.10 + .22 * math.sin(math.pi * t / (n - 1)) for t in range(n)])
    return [p]


@vmodel("vg_arc_neon")
def _():
    """What burns under its ceiling, 30 by 24, at the origin's height: long curls of tube, cyan, pink and violet."""
    p = Neon("Tubes", sharp=60)
    for j, (z0, k, a, w, ph) in enumerate(((-9.0, "blue_l", 1.5, .62, 0), (-4.6, "mag_l", 1.1, .9, 1.2), (.2, "violet", 1.7, .55, 2.0), (4.8, "blue_l", 1.0, .95, .4), (9.2, "mag_l", 1.4, .66, 2.8))):
        # A wave that goes back over itself: a curl at every turn.
        pts = [(-14.4 + 28.8 * t / 120 + 1.1 * math.sin(w * t * .55 + ph), .22 * math.sin(t * .31 + j), z0 + a * math.cos(w * t * .55 + ph)) for t in range(121)]
        p.tube("@" + k, pts, .075, 6, 1)
    for i in range(7):
        p.plate("@yellow" if i % 2 else "@green", star_pts(.42, .18), .06, (-12.4 + i * 4.1, -.25, (-6.8, 2.4, 7.0)[i % 3]), (90, 0, i * 25), .01)
    return [p]


@vmodel("vg_lane")
def _():
    """One ramp-ball lane: 1.7 wide, 4.6 long, rising to rings and a lime score board 3.3 up. You stand at +z."""
    p = Neon("Lane", sharp=36)
    p.box("purple_d", (1.7, .7, 3.2), (0, .35, .7), bevel=.05)
    p.box("purple", (1.3, .06, 3.1), (0, .73, .7), bevel=.02)
    p.beam("purple", (0, .72, -.8), (0, 1.25, -1.5), 1.3, .08)
    p.box("purple_d", (1.7, 1.5, 1.0), (0, .75, -1.7), bevel=.05)
    M = xf((0, 1.85, -1.55), (-28, 0, 0))
    p.plate("plum_l", round_rect(1.5, 1.5, .2), .1, M=M, bevel=.02)
    for y, r, k in ((-.22, .46, "mag_l"), (-.1, .28, "yellow"), (.4, .16, "white")):
        p.ring(k, r, .035, at=tuple(M @ Vector((0, y, .09))), rot=(62, 0, 0), seg=18, rs=6)
        p.disc("black", r * .5, .02, tuple(M @ Vector((0, y - .06, .06))), (62, 0, 0), seg=12, bevel=.004)
    for s in (-1, 1):
        p.box("purple_l", (.12, .26, 3.3), (s * .8, .82, .65), bevel=.03)
        p.box("purple_d", (.14, 2.5, .9), (s * .82, 2.0, -1.7), bevel=.04)
    p.box("purple_d", (1.8, .95, .5), (0, 3.0, -1.8), bevel=.07)
    p.plate("@lime", round_rect(1.4, .62, .06), .04, (0, 3.0, -1.53), bevel=.01)
    for i in range(3):
        p.plate("green_d", [(-.13, -.2), (.13, -.2), (.13, .2), (-.13, .2)], .02, (-.42 + .42 * i, 3.0, -1.50), bevel=.004)
        p.plate("@lime", [(-.06, -.12), (.06, -.12), (.06, .12), (-.06, .12)], .02, (-.42 + .42 * i, 3.0, -1.485), bevel=.003)
    bulbs(p, [(-.8 + 1.6 * i / 7, 3.52, -1.6) for i in range(8)], "bulb", .055)
    for i in range(4):
        p.ball(("teal", "orange", "mag", "yellow")[i], .11, (-.45 + .3 * i, .82, 2.1), seg=10, rings=7)
    return [p]


@vmodel("vg_isle_games")
def _():
    """Four machines back to back, for the middle of the floor: 2.6 square, 2.5 high, a star on a pole over them."""
    p = Neon("Island", sharp=36)
    p.disc("purple_d", 2.0, .16, seg=24)
    round_bulbs(p, 2.02, .1, 26, "mag_l", .07)
    side = [(-.1, .1), (.95, .1), (.95, 1.0), (1.15, 1.12), (1.1, 1.26), (.7, 1.36), (.5, 2.0), (.72, 2.1), (.72, 2.4), (-.1, 2.4)]
    for i, (k, l) in enumerate((("red", "lime"), ("teal_d", "mag_l"), ("orange_d", "blue_l"), ("blue_d", "yellow"))):
        q = Neon("t")
        q.plate(k, side, .95, rot=(0, -90, 0), bevel=.04)
        q.plate("@" + l, round_rect(.76, .6, .06), .03, (0, 1.68, .64), (-17, 0, 0), .01)
        q.plate("@" + ("yellow", "white", "yellow", "mag")[i], round_rect(.85, .22, .04), .04, (0, 2.25, .74), bevel=.01)
        q.ball("red", .06, (-.22, 1.44, .92), seg=7, rings=5)
        for x in (.05, .2, .35):
            q.disc("yellow", .045, .04, (x, 1.32, .92), seg=8)
        merge(p, q, xf((0, 0, 0), (0, 90 * i, 0)))
    p.disc("gold", .06, 1.5, (0, 2.3, 0), seg=8)
    p.plate("@yellow", star_pts(.55, .24), .12, (0, 4.1, 0), bevel=.02)
    return [p]


@vmodel("vg_claw")
def _():
    """The green claw machine, full of bears; "Claw" hangs in it. 1.8 wide, 3.2 high."""
    p = Neon("Machine", sharp=36)
    p.box("green", (1.8, 1.1, 1.6), (0, .55, 0), bevel=.08)
    p.box("green_d", (1.9, .6, 1.7), (0, 2.95, 0), bevel=.1)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.box("green", (.12, 1.7, .12), (sx * .84, 1.9, sz * .74), bevel=.03)
    rng = random.Random(4)
    for i in range(16):
        x, z = rng.uniform(-.62, .62), rng.uniform(-.52, .52)
        k = rng.choice(["mag_l", "blue_l", "yellow", "wood_l", "purple_l"])
        y = 1.2 + rng.uniform(0, .22)
        p.ball(k, (.17, .16, .15), (x, y, z), seg=9, rings=6)
        for s in (-1, 1):
            p.ball(k, .06, (x + s * .11, y + .14, z), seg=6, rings=4)
            p.ball("black", .018, (x + s * .05, y + .04, z + .15), seg=5, rings=3)
    p.box("glass", (1.66, 1.6, 1.46), (0, 1.9, 0), bevel=0)
    p.plate("gold", star_pts(.3, .13), .08, (0, 2.95, .88), bevel=.02)
    p.box("gray_l", (.7, .3, .3), (.35, .95, .86), bevel=.04)
    p.ball("red", .07, (.35, 1.2, .9), seg=8, rings=5)
    p.box("black", (.5, .4, .06), (-.45, .45, .8), bevel=.02)
    bulbs(p, [(-.8 + 1.6 * i / 7, 2.68, .87) for i in range(8)], "bulb", .05)
    c = Neon("Claw", pivot=(0, 2.6, 0), sharp=40)
    c.tube("steel", [(0, 2.6, 0), (0, 2.2, 0)], .03, 6, 1)
    c.ball("steel", .09, (0, 2.18, 0), seg=8, rings=5)
    for i in range(3):
        a = math.tau * i / 3
        c.tube("steel", [(0, 2.16, 0), (math.sin(a) * .16, 2.05, math.cos(a) * .16), (math.sin(a) * .08, 1.9, math.cos(a) * .08)], .025, 5, 2)
    return [p, c]


def cabinet(body, top, game):
    """A game you put a bit in. The screen glows with a game of its own. 1.1 wide, 2.4 high, front +z."""
    p = Neon("Cabinet", sharp=36)
    side = [(-.55, 0), (.5, 0), (.5, .95), (.75, 1.1), (.72, 1.25), (.22, 1.35), (.0, 2.1), (.35, 2.2), (.35, 2.5), (-.55, 2.5)]
    p.plate(body, side, 1.0, rot=(0, -90, 0), bevel=.04)
    p.plate("black", round_rect(.86, .70, .06), .02, (0, 1.72, .165), (-17, 0, 0), .01)
    p.plate("@" + top, round_rect(.9, .24, .04), .04, (0, 2.35, .37), bevel=.01)
    p.ball("red", .06, (-.22, 1.44, .5), seg=7, rings=5)
    for k, x in zip(("yellow", "green", "mag"), (.05, .2, .35)):
        p.disc(k, .045, .04, (x, 1.31, .5), seg=8)
    p.plate(top, star_pts(.24, .1), .03, (0, .55, .52), bevel=.005)
    tilt = math.radians(17)

    def on(x, y, up=.03):
        """Screen place (x -.4...4, y -.32...32) -> where on the tilted glass."""
        return (x, 1.72 + y * math.cos(tilt) + up * math.sin(tilt), .175 - y * math.sin(tilt) + up * math.cos(tilt))

    def bit(key, x, y, w, h, up=.03):
        p.plate("@" + key, [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], .012, on(x, y, up), (-17, 0, 0), 0)
    game(p, bit, on)
    return [p]


def _game_swarm(p, bit, on):
    """Rows of round parasprites come down; a tuba shoots back (Swarm of the Century)."""
    bit("blue_l", 0, 0, .80, .64, .012)
    for r, k in enumerate(("mag", "yellow", "green")):
        for i in range(5):
            x, y = -.28 + i * .14 + (.03 if r % 2 else -.03), .22 - r * .13
            p.ball("@" + k, (.042, .042, .012), on(x, y), seg=8, rings=5)
            for s in (-1, 1):
                p.ball("@white", (.022, .014, .008), on(x + s * .05, y + .025), seg=6, rings=4)
            p.ball("black", (.012, .016, .008), on(x, y, .045), seg=6, rings=4)
    bit("bulb", .03, -.13, .015, .06)
    bit("yellow", .03, -.26, .14, .04)
    bit("yellow", .03, -.22, .04, .06)


def _game_race(p, bit, on):
    """The road, and a cart on it."""
    bit("sky", 0, .16, .80, .32, .012)
    bit("green", 0, -.16, .80, .32, .012)
    p.plate("iron_d", [(-.30, -.32), (.30, -.32), (.05, .0), (-.05, .0)], .012, on(0, 0, .02), (-17, 0, 0), .002)
    for y, w in ((-.27, .035), (-.16, .025), (-.07, .015)):
        bit("white", 0, y, w, w * 1.8, .036)
    p.disc("@yellow", .07, .01, on(.22, .20), (73, 0, 0), 14)
    bit("red", -.10, -.22, .15, .06, .045)
    bit("mag", -.10, -.17, .08, .05, .045)


def _game_bricks(p, bit, on):
    """Six rows in the colors of a rainbow, and a cloud to bounce the ball."""
    bit("purple_l", 0, 0, .80, .64, .012)
    for r, k in enumerate(("red", "orange", "yellow", "green", "blue_l", "mag")):
        for i in range(6):
            if (r, i) not in ((5, 2), (5, 3), (4, 3), (3, 3)):
                bit(k, -.325 + i * .13, .27 - r * .05, .115, .038)
    p.ball("@white", (.02, .02, .01), on(.06, -.08), seg=8, rings=5)
    for x, w in ((-.09, .05), (0, .065), (.09, .05)):
        p.ball("@white", (w, w * .7, .012), on(.04 + x, -.25), seg=9, rings=5)


def _game_maze(p, bit, on):
    """A maze with apples in it, and a pig after them."""
    bit("teal_l", 0, 0, .80, .64, .012)
    for x, y, w, h in ((0, .29, .76, .03), (0, -.29, .76, .03), (-.37, 0, .03, .6), (.37, 0, .03, .6), (-.17, .12, .22, .03), (.17, .12, .22, .03),
                       (-.17, -.10, .22, .03), (.17, -.10, .22, .03), (0, 0, .03, .14)):
        bit("blue", x, y, w, h)
    for x, y in ((-.28, .20), (-.16, .20), (.10, .20), (.28, .20), (-.28, .01), (.28, .01), (.16, .01), (-.28, -.2), (.04, -.2), (.28, -.2)):
        p.ball("@red", (.02, .02, .01), on(x, y), seg=7, rings=4)
    p.ball("@mag_l", (.055, .045, .014), on(-.12, -.2), seg=10, rings=6)
    p.ball("@mag", (.02, .016, .012), on(-.07, -.2, .04), seg=7, rings=4)


@vmodel("vg_cabinet")
def _():
    return cabinet("blue_d", "mag", _game_swarm)


@vmodel("vg_cabinet_b")
def _():
    return cabinet("red_d", "yellow", _game_race)


@vmodel("vg_cabinet_c")
def _():
    return cabinet("purple_d", "teal_l", _game_bricks)


@vmodel("vg_cabinet_d")
def _():
    return cabinet("teal_d", "red", _game_maze)


@vmodel("vg_dance")
def _():
    """The dance machine: magenta top, arrows underhoof, a purple pony's head on the board."""
    p = Neon("Dance", sharp=36)
    p.box("purple_d", (2.4, .25, 2.2), (0, .125, .7), bevel=.05)
    for x, z, r, k in ((0, .2, 0, "blue_l"), (0, 1.2, 180, "mag"), (-.65, .7, 90, "yellow"), (.65, .7, -90, "green")):
        p.plate("@" + k, [(-.25, -.05), (-.1, -.05), (-.1, -.25), (.1, -.25), (.1, -.05), (.25, -.05), (0, .25)], .03, (x, .26, z), (-90, r, 0), .005)
    p.box("purple", (2.2, 2.6, .5), (0, 1.3, -.6), bevel=.08)
    p.plate("@teal_l", round_rect(1.5, 1.0, .1), .05, (0, 1.75, -.33), bevel=.02)
    p.box("mag", (2.6, .7, .8), (0, 2.9, -.55), bevel=.12)
    p.ball("purple_l", (.26, .28, .1), (0, 2.95, -.12), seg=12, rings=8)
    for s in (-1, 1):
        p.ball("purple_l", (.07, .13, .05), (s * .17, 3.22, -.12), seg=8, rings=5)
        p.ball("black", (.03, .05, .02), (s * .09, 2.97, -.02), seg=6, rings=4)
        p.box("black", (.4, .4, .1), (s * .85, .8, -.33), bevel=.03)
    bulbs(p, [(-1.2 + 2.4 * i / 9, 2.62, -.12) for i in range(10)], "bulb", .06)
    return [p]


@vmodel("vg_photo")
def _():
    """The photo booth: 2.2 wide, a blue curtain half drawn, open at +z; a flash over it."""
    p = Neon("Booth", sharp=36)
    p.box("teal", (2.4, .2, 1.7), (0, .1, 0), bevel=.04)
    p.box("teal", (2.4, .5, 1.7), (0, 2.75, 0), bevel=.08)
    p.box("teal_d", (2.4, 2.4, .12), (0, 1.35, -.8), bevel=.03)
    p.box("teal", (.7, 2.4, 1.7), (.85, 1.35, 0), bevel=.05)
    p.box("teal_d", (.12, 2.4, 1.6), (-1.14, 1.35, 0), bevel=.03)

    def fn(u, v):
        return (-1.05 + u * .55, 2.5 - v * 1.7, .78 + .05 * math.cos(u * 16))
    sheet(p, "blue", fn, 10, 4, .015, "gold")
    p.tube("gold", [(-1.1, 2.5, .78), (.5, 2.5, .78)], .03, 6, 1)
    p.plate("@white", round_rect(.5, .3, .05), .05, (0, 2.78, .86), bevel=.01)
    for i in range(4):
        p.plate("paper", round_rect(.36, .3, .02), .02, (.85, 1.0 + i * .36, .87), bevel=.004)
        p.ball(("mag_l", "teal_l", "yellow", "sky")[i], (.08, .09, .01), (.85, 1.0 + i * .36, .885), seg=8, rings=5)
    return [p]


@vmodel("vg_table")
def _():
    """Flim's table for the hats: 5 wide, 1.1 high, green cloth, a gold edge with bulbs. He stands at -z, you at +z."""
    p = Neon("Table", sharp=36)
    p.box("wood_d", (4.8, .9, 1.4), (0, .45, 0), bevel=.06, taper=.96)
    p.box("green_d", (5.0, .16, 1.7), (0, .98, 0), bevel=.05)
    p.box("green", (4.7, .02, 1.4), (0, 1.07, 0), bevel=.0)
    for s in (-1, 1):
        p.box("gold", (5.1, .12, .08), (0, .98, s * .86), bevel=.02)
    bulbs(p, [(-2.4 + 4.8 * i / 19, .98, .93) for i in range(20)], "bulb", .055)

    def fn(u, v):
        return (-2.4 + 4.8 * u, .9 - v * (.45 + .14 * abs(math.sin(u * math.pi * 6))), .74 + .02 * math.cos(u * 60))
    sheet(p, "red", fn, 48, 3, .015, "gold")
    return [p]


@vmodel("vg_hat")
def _():
    """A top hat upside right, over something the size of a pea: purple, .5 across its brim. The origin under it."""
    p = Neon("Hat", sharp=40)
    p.lathe("purple", [(.36, 0), (.38, .03), (.25, .06), (.22, .1), (.25, .52), (.22, .56), (0, .56)], 24, keys=["purple_d", "purple_l", "purple", "purple", "purple_l", "purple_d"])
    p.lathe("yellow", [(.228, .09), (.243, .1), (.246, .19), (.232, .2)], 24)
    return [p]


@vmodel("vg_pea")
def _():
    p = Neon("Pea", sharp=70)
    p.ball("lime", .10, (0, .10, 0), seg=14, rings=9)
    return [p]


@vmodel("vg_half")
def _():
    """Half a gold pass: a star on a card torn down the middle ("Left", "Right"; together they are the whole). 1 wide."""
    out = []
    tear = [(.02, -.32), (-.05, -.2), (.06, -.08), (-.04, .06), (.05, .18), (-.03, .32)]
    star = star_pts(.2, .09)
    for name, s in (("Left", -1), ("Right", 1)):
        p = Neon(name, sharp=36)
        o = [(s * .5, -.32)] + tear + [(s * .5, .32)]
        p.plate("gold", o, .05, bevel=.012)
        p.plate("gold_d", [(x * .86 + s * .04, y * .8) for x, y in o], .06, bevel=.004)
        p.plate("@gold_l", [(min(0, x) if s < 0 else max(0, x), y) for x, y in star if (x <= 0 if s < 0 else x >= 0) or abs(x) < .01] or star, .075, bevel=.004)
        out.append(p)
    return out


# --- the stage ----------------------------------------------------------------------------------------------------------

@vmodel("vg_stage")
def _():
    """A stage 44 wide (x) and 12 deep, its boards at y 1.2, the front edge at z 0 (the house at +z), the back wall at
    z -12, 15 high: teal-green wall, painted waves, the ropes. Curtains drawn to both sides under blue swags."""
    p = Neon("Stage", sharp=36)
    for i in range(22):
        x = -21 + i * 2
        p.box("plank" if i % 2 else "plank_d", (1.98, .2, 12), (x, 1.1, -6), bevel=.02)
    p.box("red_d", (44, 1.0, .3), (0, .5, -.12), bevel=.05)
    p.box("gold", (44, .18, .4), (0, 1.12, .0), bevel=.05)
    bulbs(p, [(-21.5 + 43 * i / 43, .75, .1) for i in range(44)], "bulb", .13)
    p.add([(-22, 1, -12), (22, 1, -12), (22, 15, -12), (-22, 15, -12)], [[0, 1, 2, 3]], "stage_d")
    # The wings and the loft, dark: nothing of the evening shows over the scenery.
    p.add([(-22.6, 1, 0), (-22.6, 1, -12), (-22.6, 16, -12), (-22.6, 16, 0)], [[0, 1, 2, 3]], "teal_dd")
    p.add([(22.6, 1, 0), (22.6, 1, -12), (22.6, 16, -12), (22.6, 16, 0)], [[3, 2, 1, 0]], "teal_dd")
    p.add([(-23, 15, 0), (23, 15, 0), (23, 15, -12.1), (-23, 15, -12.1)], [[0, 3, 2, 1]], "navy_d")
    for z in (-2.6, -5.4, -8.2):
        p.box("iron_d", (44, .14, .14), (0, 14.4, z), bevel=.02)
        for i in range(9):
            p.lathe("iron", [(.1, .5), (.24, .4), (.28, 0), (.2, 0)], 9, (-18 + i * 4.5 + z * .2, 13.75, z))
    # Painted: two hills, a red sun, a whale, and a sea with teeth.
    for y, w, x0, key, z in ((3.4, 4.6, -15, "hill_d", -11.8), (2.6, 5.4, -8.5, "hill", -11.7), (3.0, 5.0, 17.5, "hill_d", -11.8)):
        p.plate(key, [(x0 + w * math.cos(math.pi * t / 14), 3.2 + y * math.sin(math.pi * t / 14)) for t in range(15)], .1, (0, 0, z), bevel=.02)
    p.disc("rb0", 1.7, .1, (-13.4, 9.6, -11.95), (90, 0, 0), 30, .03)
    for i in range(12):
        a = math.tau * i / 12
        p.plate("orange", [(-.24, 1.9), (.24, 1.9), (0, 2.75)], .06, (-13.4, 9.6, -11.93), (0, 0, math.degrees(a)), .01)
    W = [(-6.2, 1.2), (-6.45, 2.8), (-5.7, 4.6), (-4.4, 5.6), (-2.6, 6.2), (-.6, 6.2), (1.4, 5.6), (3.2, 4.5), (4.8, 3.7), (6.0, 3.8), (6.6, 4.6), (6.5, 5.6), (5.2, 6.1), (4.4, 7.2), (5.4, 7.7), (6.6, 7.3), (7.3, 6.6),
         (8.3, 7.2), (9.6, 7.1), (10.2, 6.2), (9.0, 5.7), (8.0, 5.3), (7.7, 4.0), (7.0, 2.6), (5.4, 1.2), (2.4, .3), (-3.6, .1)]
    at = (5.4, 3.4, -11.6)
    p.plate("whale", W, .22, at, bevel=.05)
    p.plate("whale_l", [(-6.2, 1.3), (-5.2, 2.0), (-2.4, 2.1), (1.4, 1.6), (4.2, 1.6), (5.0, 1.0), (2.0, .2), (-3.6, .1)], .1, (at[0], at[1], at[2] + .2), bevel=.02)
    for k in range(4):
        p.tube("whale", [(at[0] - 5.4 + k * 1.5, at[1] + 1.8, at[2] + .33), (at[0] - 4.6 + k * 1.5, at[1] + .35, at[2] + .33)], .05, 5, 1)
    p.ball("white", (.62, .72, .06), (at[0] - 3.9, at[1] + 3.5, at[2] + .2), seg=18, rings=8)
    p.ball("black", (.30, .40, .06), (at[0] - 4.05, at[1] + 3.45, at[2] + .27), seg=14, rings=8)
    p.ball("white", (.10, .12, .04), (at[0] - 3.95, at[1] + 3.65, at[2] + .34), seg=8, rings=5)
    p.tube("whale_d", [(at[0] - 6.1, at[1] + 2.5, at[2] + .3), (at[0] - 4.9, at[1] + 2.0, at[2] + .32), (at[0] - 3.6, at[1] + 2.5, at[2] + .3)], .07, 6, 4)
    p.plate("whale_d", [(0, 0), (1.9, -.4), (2.4, -1.4), (.8, -1.2)], .14, (at[0] - 1.6, at[1] + 2.0, at[2] + .26), bevel=.02)
    for s in (-1, 0, 1):
        p.tube("aqua_l", [(at[0] - 1.2, at[1] + 6.2, at[2] + .1), (at[0] - 1.2 + s * .5, at[1] + 7.5, at[2] + .1), (at[0] - 1.2 + s * 1.5, at[1] + 7.9 - abs(s) * .3, at[2] + .1), (at[0] - 1.2 + s * 1.7, at[1] + 7.1, at[2] + .1)], [.16, .2, .2, .06], 7, 4, .5)
    for k, (y, key, tip, z, w) in enumerate(((4.6, "aqua_d", "aqua", -11.25, 2.2), (3.6, "aqua", "aqua_l", -10.95, 1.9), (2.6, "aqua_d", "aqua_l", -9.4, 1.7))):
        n = int(44 / w)
        for i in range(n):
            x = -22 + 44 * i / n + (k % 2) * .0
            d = 44 / n
            o = [(x, 1.2), (x + d, 1.2), (x + d, y - .55), (x + d * .86, y - .1), (x + d * .92, y + .75), (x + d * .45, y + .35), (x + d * .12, y - .35), (x, y - .55)]
            p.plate(key, o, .08, (0, 0, z), bevel=.012)
            p.plate(tip, [(x + d * .92, y + .72), (x + d * .45, y + .33), (x + d * .3, y + .02), (x + d * .62, y + .2)], .05, (0, 0, z + .06), bevel=.008)
    rng = random.Random(8)
    for i in range(16):
        x = rng.uniform(-21, 21)
        if abs(x - 5) > 8 and abs(x + 13.4) > 3.4:
            p.plate("@bulb", star_pts(.18, .08), .04, (x, rng.uniform(9.5, 14), -11.9), bevel=.005)
    for s in (-1, 1):
        def fn(u, v, s=s):
            pull = .62 * math.exp(-((v - .66) / .15) ** 2)
            return (s * (22.4 - u * 4.6 * (1 - .75 * pull)), 14.6 - v * 13.4, -.7 + .3 * math.cos(u * 26.0) * (1 - .4 * pull))
        sheet(p, "olive", fn, 26, 14, .04, "gold")
        for z in (-3.5, -7):
            def fn3(u, v, s=s, z=z):
                return (s * (22.4 - u * 2.6), 14.6 - v * 13.4, z + .22 * math.cos(u * 20.0))
            sheet(p, "olive_d", fn3, 14, 6, .04)
        p.lathe("gold", [(1.1, 0), (1.0, .9), (.75, 1.3), (.7, 13), (1.0, 13.6), (1.2, 14.8)], 18, (s * 23.2, 0, .4), keys=["gold_d", "gold", "gold_l", "gold", "gold_d"])
    for i in range(6):
        x0 = -22.6 + i * 45.2 / 6

        def fn2(u, v, x0=x0):
            return (x0 + u * 45.2 / 6, 15.2 - v * (.7 + 1.9 * math.sin(math.pi * u)), .1 + .3 * math.sin(math.pi * v))
        sheet(p, "blue", fn2, 14, 6, .03, "gold")
    p.box("gold", (47, .8, 1.0), (0, 15.4, .2), bevel=.12)
    bulbs(p, [(-22.5 + 45 * i / 44, 15.4, .82) for i in range(45)], "bulb", .15)
    return [p]


@vmodel("vg_house")
def _():
    """The house: its floor, 47 by 15 from z 0 to +15, red walls 16 high on three sides with gold lamps, and the aisle."""
    p = Neon("House", sharp=36)
    p.add([(-23.5, 0, 0), (23.5, 0, 0), (23.5, 0, 15), (-23.5, 0, 15)], [[3, 2, 1, 0]], "wine")
    p.add([(-23.6, 16, 0), (23.6, 16, 0), (23.6, 16, 15.1), (-23.6, 16, 15.1)], [[0, 1, 2, 3]], "red_dd")
    p.box("red_dd", (47.2, 1.4, .4), (0, 15.6, .1), bevel=.02)
    for i in range(5):
        x = -18.8 + 9.4 * i
        p.box("gold_d", (.35, .3, 15), (x + 4.7, 15.9, 7.5), bevel=.04)
        p.ring("gold", 1.7, .12, (x, 15.75, 7.5), seg=28, rs=6)
        round_bulbs(p, 1.7, 15.6, 18, "bulb", .11, at=(x, 7.5))
        p.ball("@bulb", (.55, .4, .55), (x, 15.6, 7.5), seg=14, rings=8)
    p.add([(-23.5, .01, 11.5), (23.5, .01, 11.5), (23.5, .01, 14.6), (-23.5, .01, 14.6)], [[3, 2, 1, 0]], "red")
    for a, x, z, w in ((180, 0, 15, 47), (90, -23.5, 7.5, 15), (-90, 23.5, 7.5, 15)):
        M = xf((x, 0, z), (0, a, 0))
        p.add([(-w / 2, 0, 0), (w / 2, 0, 0), (w / 2, 16, 0), (-w / 2, 16, 0)], [[0, 1, 2, 3]], "red_dd", M)
        q = Neon("t")
        q.box("gold_d", (w, .3, .3), (0, 1.6, .1), bevel=.05)
        q.box("gold", (w, .6, .7), (0, 15.6, .2), bevel=.1)
        n = int(w // 5)
        for i in range(n):
            u = -w / 2 + w * (i + .5) / n
            q.box("red_d", (3.4, 9, .16), (u, 7.4, .05), bevel=.05)
            q.ball("@bulb", .28, (u, 6.6, .5), seg=9, rings=6)
            q.lathe("gold", [(0, 5.7), (.18, 5.9), (.3, 6.35), (.2, 6.4)], 10, (u, 0, .5))
        merge(p, q, M)
    return [p]


@vmodel("vg_seat")
def _():
    p = Neon("Seat", sharp=40)
    p.box("red", (1.15, .28, 1.0), (0, .5, 0), bevel=.1)
    p.box("red", (1.15, 1.1, .26), (0, 1.0, .48), (8, 0, 0), bevel=.1)
    for s in (-1, 1):
        p.box("gold_d", (.12, .8, .9), (s * .6, .4, .02), bevel=.04)
    return [p]


@vmodel("vg_trapeze")
def _():
    """A bar on two ropes 5.5 long, hung from the origin; the bar 2.2 wide along z. "Glow" is a ring of light round it."""
    p = Neon("Trapeze", sharp=50)
    for s in (-1, 1):
        p.tube("cream", [(0, 0, s * .9), (0, -5.5, s * .9)], .045, 6, 1)
        p.ball("gold", .12, (0, -5.5, s * .98), seg=8, rings=6)
        p.box("mag", (.14, .5, .14), (0, -4.9, s * .9), bevel=.04)
    p.tube("gold", [(0, -5.5, -1.0), (0, -5.5, 1.0)], .075, 9, 1)
    g = Neon("Glow", pivot=(0, -5.5, 0), sharp=60)
    g.ring("@yellow", .62, .05, (0, -5.5, 0), (90, 0, 0), 24, 6)
    bulbs(g, [(math.sin(math.tau * i / 12) * .62, -5.5 + math.cos(math.tau * i / 12) * .62, 0) for i in range(12)], "bulb", .09)
    return [p, g]


@vmodel("vg_perch")
def _():
    """A platform on a pole, its top 7.6 up; 2.2 across; a ladder. Stands on the boards."""
    p = Neon("Perch", sharp=40)
    p.disc("red", 1.15, .25, (0, 7.35, 0), seg=22)
    p.disc("gold", 1.22, .12, (0, 7.3, 0), seg=22)
    p.lathe("white", [(.2, 0), (.2, 7.3)], 12)
    for i in range(7):
        p.lathe("red", [(.21, i * 1.05), (.21, i * 1.05 + .5)], 12)
    round_bulbs(p, 1.25, 7.36, 16, "bulb", .07)
    for s in (-1, 1):
        p.tube("steel", [(-.75, 0, s * .28), (-.75, 7.35, s * .28)], .035, 6, 1)
    for i in range(15):
        p.tube("steel", [(-.75, .3 + i * .48, -.28), (-.75, .3 + i * .48, .28)], .028, 5, 1)
    return [p]


@vmodel("vg_tank")
def _():
    """Big Bucks and Jack Pot's: a glass tank 3.4 across and 3 high in a gold frame on wheels, water in it to 2.6; "Lid"
    beside it."""
    p = Neon("Tank", sharp=40)
    for y, h in ((.35, .3), (3.2, .22)):
        p.lathe("gold", [(1.6, y), (1.85, y), (1.85, y + h), (1.6, y + h)], 28)
    for i in range(6):
        a = math.tau * (i + .5) / 6
        p.box("gold_d", (.14, 2.7, .14), (math.sin(a) * 1.74, 1.9, math.cos(a) * 1.74), (0, math.degrees(a), 0), .03)
    p.disc("purple_d", 1.8, .3, (0, .3, 0), seg=28)
    p.lathe("teal_l", [(1.62, .6), (1.62, 2.75)], 28)
    p.lathe("sky", [(1.62, 2.75), (0, 2.76)], 28)
    p.lathe("glass", [(1.7, .6), (1.7, 3.2)], 28)
    for i in range(5):
        p.ball("white", .06 + .02 * (i % 3), (math.sin(i * 2.2) * 1.63, 1.0 + .33 * i, math.cos(i * 2.2) * 1.63), seg=7, rings=5)
    for i in range(4):
        a = math.tau * (i + .5) / 4
        p.disc("black", .3, .14, (math.sin(a) * 1.4 + .07, .3, math.cos(a) * 1.4), (0, 0, 90), 12, .03)
    round_bulbs(p, 1.88, 3.31, 22, "bulb", .07)
    p.plate("@mag", star_pts(.4, .17), .08, (0, .46, 1.88), bevel=.01)
    return [p]


@vmodel("vg_hoop")
def _():
    """A hoop on fire, but only with paper: 1.7 to the middle, about x (you go through along x)."""
    p = Neon("Hoop", sharp=60)
    p.ring("red", 1.7, .11, (0, 0, 0), (0, 0, 90), 30, 7)
    for i in range(20):
        a = math.tau * i / 20
        p.leaf("@orange" if i % 2 else "@yellow", .55, .3, (0, math.cos(a) * 1.75, math.sin(a) * 1.75), (math.degrees(a), 0, 0), 0, .1, rows=3)
    return [p]


@vmodel("vg_pdog")
def _():
    """A Flying Prairino: a hot pink prairie dog, .8 tall, sitting up, arms out, face +z, a little cape. From the show."""
    p = Neon("Dog", sharp=60)
    p.lathe("dog", [(0, 0), (.17, .02), (.23, .14), (.21, .34), (.15, .5), (0, .54)], 16)
    p.ball("dog_l", (.14, .19, .08), (0, .24, .15), seg=12, rings=8)
    p.ball("dog", (.17, .155, .16), (0, .6, .02), seg=14, rings=9)
    p.ball("dog_l", (.10, .075, .08), (0, .56, .15), seg=10, rings=6)
    p.ball("black", (.032, .024, .02), (0, .59, .225), seg=7, rings=5)
    p.box("white", (.045, .05, .012), (0, .515, .215), bevel=.005)
    for s in (-1, 1):
        p.ball("dog_d", (.045, .055, .03), (s * .125, .72, .0), seg=8, rings=5)
        p.ball("white", (.036, .046, .02), (s * .07, .635, .155), seg=8, rings=6)
        p.ball("black", (.02, .03, .012), (s * .068, .635, .172), seg=7, rings=5)
        p.tube("dog", [(s * .15, .42, .02), (s * .27, .47, .06), (s * .36, .56, .06)], [.055, .045, .035], 7, 3)
        p.ball("dog_d", (.075, .04, .11), (s * .11, .03, .1), seg=9, rings=5)
    p.tube("dog_d", [(0, .08, -.18), (0, .1, -.32), (0, .2, -.40)], [.06, .06, .03], 7, 3)

    def fn(u, v):
        return ((u - .5) * (.24 + .3 * v), .47 - v * .36, -.13 - .13 * v + .02 * math.cos(u * 12))
    sheet(p, "teal", fn, 8, 5, .012, "gold")
    return [p]


@vmodel("vg_shell")
def _():
    """The pink shell throne, backstage. 3 high, open +z."""
    p = Neon("Shell", sharp=50)
    n = 9
    for i in range(n):
        a = math.radians(-64 + 128 * i / (n - 1))
        P = [(0, .3, -.1), (math.sin(a) * 1.1, .4 + math.cos(a) * 1.2, -.42), (math.sin(a) * 1.75, .4 + math.cos(a) * 2.35, -.3)]
        p.tube("mag_l" if i % 2 else "pink", P, [.13, .28, .30], 9, 4, .7)
        p.ball("pink_l", .17, (math.sin(a) * 1.8, .42 + math.cos(a) * 2.45, -.28), seg=9, rings=6)
    p.ball("mag", (1.0, .34, .75), (0, .42, .2), seg=18, rings=9)
    p.puffs("pink_l", [((-.8, .15, .55), .22), ((.8, .15, .55), .22), ((0, .12, .8), .2)], 9, 6)
    return [p]


@vmodel("vg_ship")
def _():
    """A flat ship out of some other show: 6 wide, painted boards on a stand."""
    p = Neon("Ship", sharp=36)
    p.plate("wood", [(-2.8, 1.6), (-2.2, .3), (2.0, .3), (2.9, 1.9), (2.1, 1.6)], .12, bevel=.03)
    p.plate("wood_l", [(-2.6, 1.5), (-2.5, 1.2), (2.4, 1.2), (2.6, 1.55)], .16, bevel=.02)
    p.tube("wood_d", [(-.2, 1.5, 0), (-.2, 5.0, 0)], .07, 7, 1)
    p.plate("cream", [(-.1, 1.9), (1.9, 2.2), (1.6, 3.6), (-.1, 4.6)], .08, bevel=.02)
    p.plate("red", [(-.3, 4.6), (-1.3, 4.9), (-.3, 5.2)], .06, bevel=.01)
    for i in range(3):
        p.disc("gold", .22, .1, (-1.4 + i * 1.3, .85, .05), (90, 0, 0), 14)
    for x in (-2, 2):
        p.box("wood_d", (.12, .4, 1.0), (x, .2, 0), bevel=.02)
    return [p]


# --- the Wild Blue Yonder ---------------------------------------------------------------------------------------------------

@vmodel("vg_gate")
def _():
    """The way in: a rainbow arch 9 across, a cloud lit from within, and a gold sun over it. Front +z."""
    p = Neon("Gate", sharp=50)
    for i, k in enumerate(BOW):
        R = 4.9 - i * .26
        P = [(math.cos(math.pi * t / 22) * R, 1.2 + math.sin(math.pi * t / 22) * R, 0) for t in range(23)]
        p.tube(k, [(P[0][0], 0, 0)] + P + [(P[-1][0], 0, 0)], .17, 8, 1)
    for s in (-1, 1):
        p.puffs("white", [((s * 4.2, .4, .1), (1.1, .7, .9)), ((s * 5.1, .3, -.2), (.8, .55, .7)), ((s * 3.4, .25, .1), (.6, .42, .6))], 14, 8)
    p.puffs("@ice", [((0, 6.6, .1), (1.5, .8, .5)), ((-1.3, 6.35, .1), (.9, .6, .45)), ((1.3, 6.35, .1), (.9, .6, .45))], 14, 8)
    sun_disc(p, (0, 7.9, .0), 1.35, rays=14, face="@sun_l", ray="sun")
    bulbs(p, [(math.cos(math.pi * t / 26) * 5.16, 1.2 + math.sin(math.pi * t / 26) * 5.16, 0) for t in range(27)], "ice", .11)
    return [p]


@vmodel("vg_station")
def _():
    """Its platform: 14 along x, 7 deep, top at y 1.4, stripes in two blues, steps at +z in the middle, a scalloped roof on
    posts. The rails run along x behind it, at z -5.2."""
    p = Neon("Station", sharp=36)
    for i in range(14):
        p.box("blue" if i % 2 else "blue_l", (1.0, 1.4, 7), (-6.5 + i, .7, 0), bevel=.03)
    p.box("teal", (14.3, .16, .3), (0, 1.38, 3.5), bevel=.04)
    p.box("yellow", (14.0, .03, .35), (0, 1.41, -3.2), bevel=.0)
    for k in range(3):
        p.box("white_d" if k % 2 else "white", (4, .47 * (3 - k) - .05, .5), (0, (.47 * (3 - k) - .05) / 2, 3.8 + k * .5), bevel=.04)
    for x in (-6.4, -2.6, 2.6, 6.4):
        for z in (-2.2, 3.0):
            p.disc("white", .13, 4.2, (x, 1.4, z), seg=10)
            p.ball("gold", .2, (x, 5.6, z), seg=9, rings=6)
    n = 14
    for i in range(n):
        x0, x1 = -7 + i, -6 + i
        k = "blue" if i % 2 else "white"
        for s in (-1, 1):
            z0, z1 = .4, .4 + s * 3.6
            v = [(x0, 6.9, z0), (x1, 6.9, z0), (x1, 5.5, z1), (x0, 5.5, z1), ((x0 + x1) / 2, 5.05, z1)]
            both(p, v, [[0, 1, 2, 3], [3, 2, 4]], k)
    bulbs(p, [(-7 + 14 * i / 27, 5.45, 4.05) for i in range(28)], "ice", .09)
    return [p]


@vmodel("vg_car")
def _():
    """A car: a white cloud with two seats side by side, facing -z; 2.3 wide, 2.9 long, the rails under it at y 0. "Bar" is the
    lap bar (turns about x at its back)."""
    p = Neon("Car", sharp=60)
    p.puffs("white", [((-.62, .52, -.95), (.62, .42, .55)), ((.62, .52, -.95), (.62, .42, .55)), ((0, .62, -1.2), (.55, .42, .4)),
                      ((-1.0, .5, -.1), (.42, .42, .8)), ((1.0, .5, -.1), (.42, .42, .8)), ((-1.0, .56, .8), (.45, .46, .6)), ((1.0, .56, .8), (.45, .46, .6)),
                      ((-.5, .62, 1.25), (.6, .55, .42)), ((.5, .62, 1.25), (.6, .55, .42))], 16, 9)
    p.box("white_d", (1.9, .4, 2.2), (0, .3, 0), bevel=.08)
    for s in (-1, 1):
        p.box("blue_d", (.82, .18, .9), (s * .44, .55, .42), bevel=.06)
        p.box("blue_d", (.82, .95, .2), (s * .44, .98, .92), (12, 0, 0), bevel=.07)
        for z in (-.8, .8):
            p.disc("iron", .16, .1, (s * .62 + .05, .02, z), (0, 0, 90), 10, .02)
    b = Neon("Bar", pivot=(0, .75, .1), sharp=50)
    b.tube("cream", [(-.9, .75, .1), (-.88, 1.0, -.22), (-.75, 1.06, -.32), (.75, 1.06, -.32), (.88, 1.0, -.22), (.9, .75, .1)], .07, 8, 3)
    return [p, b]


@vmodel("vg_tie")
def _():
    """What holds the rails 1.24 apart: a cross-bar and its hoop underneath, teal; every meter of track has one."""
    p = Neon("Tie", sharp=50)
    p.beam("teal", (-.72, -.12, 0), (.72, -.12, 0), .12, .1, .02)
    p.tube("teal_d", [(-.62, -.14, 0), (0, -.62, 0), (.62, -.14, 0)], .06, 6, 2)
    return [p]


@vmodel("vg_loose")
def _():
    """What comes loose on the way: a round party balloon as big as a cow, a star on it, a string."""
    p = Neon("Balloon", sharp=70)
    p.lathe("mag", [(0, -1.5), (.10, -1.5), (.14, -1.38), (.7, -.95), (1.2, -.1), (1.15, .7), (.7, 1.25), (0, 1.4)], 20)
    p.ball("mag_l", (.2, .34, .1), (-.5, .75, .75), (0, -30, 20), seg=8, rings=6)
    p.plate("yellow", star_pts(.55, .24), .1, (0, .1, 1.17), bevel=.02)
    p.tube("white", [(0, -1.5, 0), (.15, -2.2, 0), (-.1, -3.0, 0), (.1, -3.8, 0)], .03, 5, 3)
    return [p]


@vmodel("vg_switch")
def _():
    """The points: a blue arm on a post with a round disc, green one side and red the other ("Arm", about z). 3 high."""
    p = Neon("Post", sharp=40)
    p.disc("iron", .3, .2, seg=12)
    p.disc("white", .1, 2.6, (0, .2, 0), seg=9)
    a = Neon("Arm", pivot=(0, 2.7, 0), sharp=40)
    a.beam("blue", (0, 2.7, 0), (0, 4.3, 0), .2, .12)
    a.disc("@green", .45, .1, (0, 4.5, .0), (90, 0, 0), 18)
    a.disc("@red", .45, .1, (0, 4.5, -.1), (90, 0, 0), 18)
    return [p, a]


@vmodel("vg_picture")
def _():
    """The photo they sell you after: a frame 3 by 2.2 on a stand with bulbs; its picture is the game's (a quad .02 before
    z 0). """
    p = Neon("Frame", sharp=36)
    p.box("blue", (3.4, 2.6, .16), (0, 2.2, -.1), bevel=.06)
    p.box("black", (3.02, 2.22, .04), (0, 2.2, .0), bevel=.01)
    for s in (-1, 1):
        p.disc("white", .1, 1.0, (s * 1.3, 0, -.1), seg=9)
        p.disc("blue_d", .35, .12, (s * 1.3, 0, -.1), seg=12)
    bulbs(p, [(-1.6 + 3.2 * i / 11, 3.5, .02) for i in range(12)], "bulb", .08)
    bulbs(p, [(-1.6 + 3.2 * i / 11, .92, .02) for i in range(12)], "bulb", .08)
    return [p]


# --- the back rooms -------------------------------------------------------------------------------------------------------------

@vmodel("vg_back_bay")
def _():
    """The wall down there, 6 wide, 8 high: nothing painted for anypony to see. Gray boards, a pipe, one bulb on a wire."""
    p = Neon("Bay", sharp=36)
    p.add([(-3, 0, 0), (3, 0, 0), (3, 8, 0), (-3, 8, 0)], [[0, 1, 2, 3]], "gray_d")
    for i in range(6):
        p.box("gray_d" if i % 2 else "iron", (.94, 8, .1), (-2.5 + i, 4, .02), bevel=.03)
    p.tube("steel", [(-3, 6.8, .35), (3, 6.8, .35)], .22, 10, 1)
    for x in (-1.5, 1.5):
        p.ring("iron_d", .23, .05, (x, 6.8, .35), (0, 0, 90), 12, 5)
    return [p]


@vmodel("vg_back_floor")
def _():
    """Its floor, 36 by 22: dark slabs, some of them mended; a yellow way painted from the door to the switch; that sun, a long
    way across, worn; cables."""
    p = Neon("Floor", sharp=30)
    rng = random.Random(12)
    for i in range(12):
        for j in range(8):
            x, z = -18 + i * 3, -11 + j * 2.75
            p.add([(x, 0, z), (x + 3, 0, z), (x + 3, 0, z + 2.75), (x, 0, z + 2.75)], [[3, 2, 1, 0]], rng.choice(("iron_d", "iron_d", "navy_d", "iron")))
    for x in (-2.0, 2.0):
        for j in range(9):
            if j % 5 != 3:
                p.add([(x - .09, .008, 9.6 - j * 2.1), (x + .09, .008, 9.6 - j * 2.1), (x + .09, .008, 8.0 - j * 2.1), (x - .09, .008, 8.0 - j * 2.1)], [[0, 1, 2, 3]], "gold_d")
    # The sun, looking up at whoever comes in.
    n = 32
    p.add([(0, .012, 1)] + [(math.sin(math.tau * i / n) * 1.9, .012, 1 + math.cos(math.tau * i / n) * 1.9) for i in range(n)], [[0, 1 + i, 1 + (i + 1) % n] for i in range(n)], "gold_d")
    for i in range(14):
        a = math.tau * i / 14
        s, c = math.sin(a), math.cos(a)
        p.add([(s * 2.15 - c * .3, .012, 1 + c * 2.15 + s * .3), (s * 2.15 + c * .3, .012, 1 + c * 2.15 - s * .3), (s * 3.0, .012, 1 + c * 3.0)], [[0, 1, 2]], "gold_d")
    for s in (-1, 1):
        ribbon(p, "iron_d", [(s * .62 + .22 * math.sin(math.tau * t / 12), .55 + .32 * math.cos(math.tau * t / 12)) for t in range(13)], .2, .016)
    ribbon(p, "iron_d", [(-1.05 + 2.1 * t / 12, 1.5 + .75 * math.sin(math.pi * t / 12)) for t in range(13)], .2, .016)
    for x0, z0, x1, z1 in ((-16.4, 4.0, -1.0, -9.6), (16.4, 4.0, 1.0, -9.6), (-16.4, -2.0, -1.3, -10.0), (16.4, -2.0, 1.3, -10.0)):
        P = [(x0 + (x1 - x0) * t / 8 + .5 * math.sin(t * 2.1 + x0), .07, z0 + (z1 - z0) * t / 8 + .5 * math.cos(t * 1.7 + z0)) for t in range(9)]
        p.tube("black", P, .08, 6, 3)
    return [p]


@vmodel("vg_shelf")
def _():
    """A rack for thirty jars: 5.6 wide, 5.2 high, five boards 1.0 apart from y .45; wires from each up into one cable.
    The jars are the game's (.7 apart from x -2.45, z .25)."""
    p = Neon("Shelf", sharp=36)
    for s in (-1, 1):
        for z in (-.1, .6):
            p.box("iron_d", (.12, 5.4, .12), (s * 2.8, 2.7, z), bevel=.02)
    for k in range(5):
        y = .45 + k
        p.box("iron", (5.7, .09, .85), (0, y - .05, .25), bevel=.02)
        for i in range(8):
            x = -2.45 + .7 * i
            p.disc("gold_d", .09, .06, (x, y + .62, .25), seg=8)
            p.tube("black", [(x, y + .66, .25), (x + .08, y + .78, .1), (x, y + .8, -.12)], .018, 4, 2)
        p.tube("black", [(-2.7, y + .8, -.12), (2.7, y + .8, -.12)], .03, 5, 1)
    p.tube("black", [(2.7, 1.2, -.12), (2.72, 5.5, -.1), (2.6, 6.7, .2)], .06, 6, 2)
    return [p]


@vmodel("vg_breaker")
def _():
    """THE SWITCH: a cabinet 2.6 high with a glass eye, six cables into it, a smiling sun on its door, and "Lever", 1.1 long,
    about x at (.0,1.5,.42): up is on."""
    p = Neon("Cabinet", sharp=36)
    p.box("iron", (2.0, 2.6, .7), (0, 1.3, 0), bevel=.07)
    p.box("steel", (1.7, 2.3, .06), (0, 1.3, .36), bevel=.03)
    sun_disc(p, (0, 2.05, .40), .34, rays=12, face="sun_l", ray="sun")
    for s in (-1, 1):
        p.ball("black", (.028, .04, .015), (s * .075, 2.09, .50), seg=6, rings=5)
    p.tube("black", [(-.10, 2.01, .49), (-.05, 1.955, .50), (.05, 1.955, .50), (.10, 2.01, .49)], .016, 5, 3)
    p.box("iron_d", (.5, 1.0, .1), (0, 1.15, .40), bevel=.03)
    a = Neon("Lever", pivot=(0, 1.15, .42), sharp=40)
    a.beam("red", (0, 1.15, .42), (0, 1.95, .86), .12, .12)
    a.ball("red", .16, (0, 2.0, .89), seg=12, rings=8)
    return [p, a]


@vmodel("vg_mains")
def _():
    """What all of it hangs on: a pipe from every rack along under the ceiling and down into the switch. Every pipe has
    panes in it, and in them what is on its way: a color, a step at a time, one way only. The switch at the origin."""
    p = Neon("Mains", sharp=50)
    runs = [([(-13.0, 5.4, .1), (-13.0, 6.5, .9), (-9.0, 6.6, 1.2), (-1.1, 6.6, 1.2), (-.95, 5.6, .5), (-.75, 2.6, .1)], "rb0"),
            ([(-7.2, 5.4, .1), (-7.2, 6.0, .7), (-4.0, 6.05, .8), (-.7, 6.0, .8), (-.6, 5.0, .4), (-.45, 2.6, .1)], "rb1"),
            ([(-17.0, 5.4, 9.0), (-16.2, 7.0, 8.4), (-9.0, 7.1, 6.0), (-.5, 7.1, 2.0), (-.3, 6.2, .8), (-.15, 2.6, .1)], "rb2"),
            ([(17.0, 5.4, 9.0), (16.2, 7.0, 8.4), (9.0, 7.1, 6.0), (.5, 7.1, 2.0), (.3, 6.2, .8), (.15, 2.6, .1)], "rb3"),
            ([(7.2, 5.4, .1), (7.2, 6.0, .7), (4.0, 6.05, .8), (.7, 6.0, .8), (.6, 5.0, .4), (.45, 2.6, .1)], "rb4"),
            ([(13.0, 5.4, .1), (13.0, 6.5, .9), (9.0, 6.6, 1.2), (1.1, 6.6, 1.2), (.95, 5.6, .5), (.75, 2.6, .1)], "rb5")]
    for P, k in runs:
        V = [Vector(q) for q in P]
        legs = [(b - a).length for a, b in zip(V, V[1:])]
        L = sum(legs)

        def at(s):
            for a, b, d in zip(V, V[1:], legs):
                if s <= d:
                    return a + (b - a) * (s / d)
                s -= d
            return V[-1]
        p.tube("iron", P, .15, 8, 1)
        for q in V[1:-1]:
            p.ball("iron_d", .22, q, seg=10, rings=7)
        n = int(L / .95)
        for i in range(n):
            a, b = at(L * (i + .2) / n), at(L * (i + .75) / n)
            if (b - a).length < L * .5 / n:
                continue  # round a corner
            p.tube("@%s:%d" % (k, (i) % 4), [a, b], .175, 8, 1)
            for q in (a, b):
                d = (b - a).normalized() * .05
                p.tube("steel", [q - d, q + d], .2, 8, 1)
    return [p]


@vmodel("vg_crate")
def _():
    """A crate with straw and that sun on it. 1.3 wide."""
    p = Neon("Crate", sharp=32)
    p.box("plank", (1.3, 1.0, 1.0), (0, .5, 0), bevel=.03)
    for y in (.12, .88):
        for z in (-.51, .51):
            p.box("plank_d", (1.36, .16, .06), (0, y, z), bevel=.015)
        for x in (-.66, .66):
            p.box("plank_d", (.06, .16, 1.04), (x, y, 0), bevel=.015)
    sun_disc(p, (0, .5, .53), .28, rays=12, face="sun_l", ray="sun")
    for s in (-1, 1):
        p.ball("black", (.022, .032, .012), (s * .06, .53, .605), seg=6, rings=5)
    p.tube("black", [(-.08, .47, .60), (-.04, .425, .605), (.04, .425, .605), (.08, .47, .60)], .013, 5, 3)
    p.puffs("gold_l", [((-.3, 1.0, .1), (.3, .12, .3)), ((.25, 1.0, -.1), (.34, .13, .3))], 9, 6)
    return [p]


@vmodel("vg_lost")
def _():
    """The lost and found: a box with a brown hat on top, one shoe, a yellow scarf."""
    p = Neon("Lost", sharp=40)
    p.box("wood_l", (1.5, .8, 1.0), (0, .4, 0), bevel=.04)
    p.lathe("trunk", [(0, .30), (.17, .28), (.22, .02), (.42, .02), (.46, .07), (.44, .0), (0, 0)][::-1], 20, (-.2, .84, .05), (8, 0, -6))
    p.lathe("red", [(.225, .03), (.235, .03), (.225, .09)], 20, (-.2, .84, .05), (8, 0, -6))
    p.tube("yellow", [(.3, .85, .5), (.45, .9, .2), (.6, .6, .56), (.55, .2, .56)], .08, 7, 3, .5)
    return [p]


@vmodel("vg_buffet")
def _():
    """The buffet: 6 wide, tiles, a stack of teal cups, cakes; a nacho hill at one end, a pot of carrot soup at the other."""
    p = Neon("Buffet", sharp=36)
    p.box("terra_d", (6, 1.0, 1.4), (0, .5, 0), bevel=.05)
    p.box("cream", (6.3, .14, 1.7), (0, 1.07, 0), bevel=.04)
    for i in range(12):
        p.box("orange" if i % 2 else "terra", (.48, .7, .05), (-2.75 + i * .5, .5, .71), bevel=.02)
    p.disc("steel", .55, .08, (-2.2, 1.14, .1), seg=18)
    rng = random.Random(6)
    for i in range(26):
        a, r = rng.uniform(0, 6.3), rng.uniform(0, .42)
        p.plate("yellow" if i % 3 else "orange", [(-.12, -.08), (.12, -.08), (0, .13)], .02, (-2.2 + math.sin(a) * r, 1.24 + (.42 - r) * .9, .1 + math.cos(a) * r), (rng.uniform(-60, 60), rng.uniform(0, 180), 0), .004)
    p.disc("steel", .42, .5, (2.2, 1.14, .1), seg=18)
    p.lathe("orange", [(.38, 1.6), (0, 1.61)], 18, (2.2, 0, .1))
    for x in range(3):
        for y in range(3 - x):
            p.lathe("teal", [(.10, 0), (.14, .2), (.12, .2)], 10, (.9 + x * .28 + y * .14, 1.14 + y * .2, .2))
    for i in range(2):
        x = -1.0 + i * .95
        p.disc(("mag_l", "cream")[i], .32, .22, (x, 1.14, .1), seg=18, bevel=.05)
        p.disc(("white", "wood")[i], .22, .18, (x, 1.36, .1), seg=18, bevel=.05)
        p.ball("red", .06, (x, 1.58, .1), seg=8, rings=5)
    return [p]


# --- the ground, in cloud -----------------------------------------------------------------------------------------------------------

@vmodel("vg_isle")
def _():
    """The cloud the resort stands on, 38 round, flat."""
    return [Cloud("Cloud", floor_balls(37, 21, (0,), rim=1.7, deep=.55, lump=.03), 1.15, 6, flat=35.0)]


@vmodel("vg_bank")
def _():
    """A bank of cloud for the channels and the city's feet: 20 across."""
    rng = random.Random(12)
    b = [((rng.uniform(-8, 8), rng.uniform(-1.5, .6), rng.uniform(-6, 6)), (rng.uniform(3, 5), rng.uniform(1.8, 3), rng.uniform(3, 4.6))) for i in range(13)]
    return [Cloud("Cloud", b, .5, 6)]


# --- what they have on (in games/: gala_folk.gd puts them on, in the game's own palette) ------------------------------------------------

@model("vg_pomp")
def _():
    """Gladmane's hair: a great pale lavender wave forward and up, rolled at the front, sideburns down his cheeks. The crown of
    his head at the origin, he faces -z."""
    p = Part("Pomp", sharp=80)
    # One wave, high in the middle and falling away to the sides (it was as wide at the top as at the foot: a cook's hat).
    for s in (-1, 0, 1):
        w, h = (.17, .62) if s else (.23, 1.0)
        P = [(s * .19, -.08, .30), (s * .21, .12 * h, .22), (s * .20, .34 * h, .04), (s * .17, .46 * h, -.20), (s * .13, .40 * h, -.42), (s * .08, .20 * h, -.50), (s * .05, .10 * h, -.36)]
        p.tube("pearl" if s else "white", P, [.12, w * .9, w, w * 1.0, w * .85, w * .6, .05], 12, 4, .9)
    for x, h in ((-.10, .60), (.11, .57)):
        p.tube("pearl_d", [(x, h - .02, .06), (x * .9, h + .06, -.20), (x * .6, h - .02, -.47), (x * .4, h - .22, -.62)], [.015, .05, .045, .012], 8, 4, .5)
    p.tube("pearl", [(0, -.02, .28), (0, -.22, .36), (0, -.48, .34), (0, -.62, .26)], [.16, .20, .15, .02], 10, 4, .8)
    for s in (-1, 1):
        p.tube("pearl", [(s * .29, .02, .05), (s * .335, -.16, .02), (s * .335, -.33, -.05), (s * .30, -.42, -.14)], [.07, .085, .10, .015], 8, 4, .6)
    return [p]


@model("vg_suit")
def _():
    """His jacket: teal down the back with spangles on it, navy sleeves, sparkling lapels, gold epaulets, a cream shirt
    and an orange bow tie."""
    p = Part("Suit", sharp=60)
    rng = random.Random(77)
    for s in (-1, 1):
        def flip(fn, s=s):
            return lambda u, v: fn(u if s > 0 else 1 - u, v)
        fn = over_back(-.36, .28, 1.17, .04, .02)(s)
        sheet(p, "teal_d", flip(fn), 8, 10, .025, "gold")
        # Spangles.
        for i in range(64):
            u, v = rng.uniform(.06, .94), rng.uniform(.04, .9)
            x, y, z = fn(u, v)
            p.ball(rng.choice(("teal", "teal_l", "teal_l", "white", "gold_l")), rng.uniform(.013, .022), (x + s * .014, y + .014, z), seg=5, rings=3)
        fn = over_back(-.45, -.31, 1.20, .05, .0)(s)
        sheet(p, "teal", flip(fn), 3, 10, .024, "gold")
        for i in range(14):
            x, y, z = fn(rng.uniform(.1, .9), .06 + .9 * i / 14)
            p.ball("teal_l" if i % 2 else "white", .016, (x + s * .016, y + .014, z - .006), seg=5, rings=3)
        # His shoulders: navy, a gold board on each.
        p.ball("night_d", (.15, .19, .19), (s * .235, .93, -.30), (0, 0, s * 12), seg=14, rings=9)
        p.ball("gold", (.13, .035, .12), (s * .30, 1.085, -.22), (0, 0, -s * 24), seg=14, rings=7)
        for i in range(7):
            a = math.radians(-70 + 23 * i)
            p.tube("gold_d", [(s * (.30 + .12 * math.cos(a)), 1.06 - .05 * math.cos(a), -.22 + .12 * math.sin(a)), (s * (.315 + .13 * math.cos(a)), .965 - .05 * math.cos(a), -.22 + .13 * math.sin(a))], .017, 5, 1)
    M = xf((0, 1.17, -.38), (-34, 0, 0))
    # The collar stands up; the shirt is under it.
    p.lathe("night", [(.235, -.05), (.265, -.03), (.30, .11), (.275, .12), (.235, .02)], 20, M=M, keys=["night_d", "night", "gold", "night_d"])
    p.lathe("cream", [(.24, -.14), (.27, -.10), (.265, -.03), (.23, .01)], 18, M=M)
    p.ball("cream", (.15, .20, .07), (0, .915, -.60), (-16, 0, 0), seg=16, rings=9)
    for k in range(3):
        p.ball("gold", .016, (0, .97 - .075 * k, -.672 + .018 * k), seg=7, rings=5)
    # The tie, and it glitters.
    B = xf((0, 1.055, -.70), (-24, 0, 0))
    for s in (-1, 1):
        o = [(s * x, y) for x, y in ((.02, .03), (.10, .075), (.175, .08), (.19, .0), (.175, -.08), (.10, -.07), (.02, -.03))]
        p.plate("orange", o, .055, M=B, bevel=.018)
        for i in range(5):
            p.ball("gold_l", .010, tuple(B @ Vector((s * (.06 + .026 * i), .035 * math.sin(i * 2.3), .034))), seg=5, rings=3)
    p.plate("orange_d", round_rect(.07, .085, .025), .08, M=B, bevel=.02)
    return [p]


# --- the ponies who come here to lose -----------------------------------------------------------------------------------

@model("vg_visor")
def _():
    """A visor for the machines: a band round her head and a long green peak. The crown at the origin, forward is -z."""
    p = Part("Visor", sharp=50)
    p.lathe("white", [(.335, -.04), (.35, -.03), (.35, .055), (.335, .065)], 26, (0, -.02, .04), (10, 0, 0))
    v = []
    for i in range(13):
        a = math.radians(-78 + 13 * i)
        for k, (r, y) in enumerate(((.34, .0), (.60, -.07))):
            v.append((math.sin(a) * r * (1 if k == 0 else .86), y - .02, .04 - math.cos(a) * r))
    f = []
    for i in range(12):
        f.append([i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
    p.add(v + [(x, y - .022, z) for x, y, z in v], f + [[26 + j for j in g[::-1]] for g in f], "tint")
    p.tube("tint_d", [(math.sin(math.radians(-78 + 13 * i)) * .515, -.098, .04 - math.cos(math.radians(-78 + 13 * i)) * .60) for i in range(13)], .016, 6, 1)
    return [p]


@model("vg_cap")
def _():
    """A tourist's cap, a size too small: a tinted dome with a button, a peak, a white front."""
    p = Part("Cap", sharp=60)
    M = xf((0, -.02, .05), (8, 0, 0))
    p.lathe("tint", [(.335, -.03), (.35, .0), (.335, .12), (.26, .23), (.13, .29), (0, .305)], 24, M=M, keys=["tint_d", "tint", "tint", "tint", "tint"])
    p.ball("tint_d", .032, tuple(M @ Vector((0, .31, 0))), seg=9, rings=6)
    p.ball("white", (.17, .11, .05), tuple(M @ Vector((0, .115, -.305))), (18, 0, 0), seg=16, rings=8)
    p.plate("red", heart_pts(.07) if "heart_pts" in globals() else star_pts(.07, .03), .03, tuple(M @ Vector((0, .115, -.352))), (18, 180, 0), .006)
    v = []
    for i in range(11):
        a = math.radians(-60 + 12 * i)
        for r, y in ((.335, .0), (.59, -.055)):
            v.append((math.sin(a) * r * .92, y, -math.cos(a) * r))
    f = [[i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2] for i in range(10)]
    p.add(v + [(x, y - .025, z) for x, y, z in v], f + [[22 + j for j in g[::-1]] for g in f], "tint_d", M)
    return [p]


@model("vg_camera")
def _():
    """A camera on a strap. (Round her neck.)"""
    p = Part("Camera", sharp=50)
    M = xf((0, 1.17, -.38), (-34, 0, 0))
    p.ring("black", .26, .022, (0, 1.17, -.38), (-34, 0, 0), 26, 6, .7)
    for s in (-1, 1):
        p.tube("black", [(s * .16, 1.06, -.60), (s * .13, .95, -.70), (s * .11, .90, -.72)], .016, 5, 2)
    C = xf((0, .83, -.735), (-14, 180, 0))
    p.plate("rubber", round_rect(.30, .19, .03), .12, M=C, bevel=.02)
    p.plate("steel", round_rect(.31, .06, .02), .13, M=C @ xf((0, .095, 0)), bevel=.012)
    p.lathe("black_l", [(.0, .15), (.05, .15), (.075, .14), (.075, 0)][::-1], 16, M=C @ xf((0, -.01, .05), (90, 0, 0)))
    p.lathe("sky", [(.052, 0), (0, .01)], 14, M=C @ xf((0, -.01, .205), (90, 0, 0)))
    p.box("white", (.07, .05, .04), tuple(C @ Vector((.10, .11, .05))), bevel=.01)
    return [p]


@model("vg_shirt")
def _():
    """A shirt with flowers on it, worn on holiday and nowhere else; tinted."""
    p = Part("Shirt", sharp=70)
    rng = random.Random(31)
    for s in (-1, 1):
        def flip(fn, s=s):
            return lambda u, v: fn(u if s > 0 else 1 - u, v)
        fn = over_back(-.37, .24, 1.165, .05, .07, .02, 5)(s)
        sheet(p, "tint", flip(fn), 8, 10, .024, "tint_d")
        for i in range(9):
            u, v = .12 + .76 * ((i * .618 + (s > 0) * .3) % 1), .14 + .74 * ((i * .414 + .2) % 1)
            q = Vector(fn(u, v))
            e = Vector(fn(u + .03, v)) - q
            g = Vector(fn(u, v + .03)) - q
            e, g = e.normalized(), g.normalized()
            nn = Vector((q.x, q.y - .82, 0)).normalized()
            r = rng.uniform(.036, .05)
            k = ("white", "sun_l", "pink_l")[i % 3]
            for j in range(5):
                a = math.tau * j / 5
                p.ball(k, r * .62, tuple(q + nn * .016 + (e * math.cos(a) + g * math.sin(a)) * r), seg=6, rings=4)
            p.ball("sun_d", r * .5, tuple(q + nn * .03), seg=6, rings=4)
    M = xf((0, 1.17, -.38), (-34, 0, 0))
    p.lathe("tint_l", [(.24, -.12), (.285, -.10), (.315, -.02), (.29, .0), (.24, -.04)], 20, M=M)
    return [p]


@model("vg_lei")
def _():
    """Paper flowers on a string, given to everypony at the door. The bill comes later."""
    p = Part("Lei", sharp=70)
    n = 17
    for i in range(n):
        a = math.tau * i / n
        x, y, z = math.sin(a) * .295, 1.13 + .115 * math.cos(a) - .02, -.40 + math.cos(a) * .27
        k = ("pink", "sun", "violet_l", "white", "orange")[i % 5]
        p.ball(k, (.072, .06, .072), (x, y, z), (0, math.degrees(a), 0), seg=8, rings=5)
        p.ball("sun_l", .03, (x * 1.13, y + .02, z - (.05 if math.cos(a) < 0 else -.03)), seg=6, rings=4)
    return [p]


@model("vg_specs")
def _():
    """Sunglasses, indoors. The bridge at the origin."""
    p = Part("Specs", sharp=60)
    for s in (-1, 1):
        o = [(s * x, y) for x, y in ((.02, .10), (.02, -.04), (.08, -.13), (.22, -.15), (.33, -.05), (.35, .11))]
        p.plate("tint", o, .05, (0, 0, .015), (0, -s * 14, 0), .018)
        p.plate("night_d", [(s * .18 + (x - s * .18) * .78, y * .78 - .004) for x, y in o], .066, (0, 0, .015), (0, -s * 14, 0), .01)
        p.plate("sky", [(s * .11, .045), (s * .15, .055), (s * .21, -.04), (s * .17, -.05)], .074, (0, 0, .015), (0, -s * 14, 0), .004)
        p.tube("tint_d", [(s * .335, .05, .07), (s * .40, .06, .28)], .02, 5, 1)
    p.tube("tint", [(-.05, .07, -.01), (0, .085, -.02), (.05, .07, -.01)], .024, 6, 2)
    return [p]


@model("vg_bellhat")
def _():
    """A bellhop's: a red drum, gold round it."""
    p = Part("Hat", sharp=50)
    M = xf((.05, .05, .0), (4, 0, -9))
    p.lathe("red", [(.23, -.03), (.235, .0), (.225, .17), (.20, .19), (0, .20)], 24, M=M)
    p.lathe("gold", [(.24, .0), (.25, .01), (.247, .05), (.236, .055)], 24, M=M)
    p.lathe("gold", [(.226, .14), (.236, .15), (.232, .18), (.215, .185)], 24, M=M)
    p.ball("gold", .03, tuple(M @ Vector((0, .21, 0))), seg=9, rings=6)
    return [p]


@model("vg_belljacket")
def _():
    """And his jacket: red, two rows of buttons."""
    p = Part("Jacket", sharp=60)
    for s in (-1, 1):
        fn = over_back(-.37, .16, 1.165, .03, .02)(s)
        sheet(p, "red", (lambda f, s: (lambda u, v: f(u if s > 0 else 1 - u, v)))(fn, s), 8, 10, .024, "gold")
        p.ball("gold", (.11, .03, .11), (s * .29, 1.075, -.24), (0, 0, -s * 24), seg=12, rings=6)
    M = xf((0, 1.17, -.38), (-34, 0, 0))
    p.lathe("red_d", [(.235, -.09), (.265, -.06), (.265, .04), (.235, .05)], 18, M=M, keys=["gold", "red_d", "gold"])
    p.ball("red", (.15, .20, .06), (0, .915, -.575), (-16, 0, 0), seg=16, rings=9)
    for s in (-1, 1):
        for k in range(3):
            p.ball("gold_l", .024, (s * .07, .99 - .08 * k, -.642 + .02 * k), seg=8, rings=5)
    return [p]


@model("vg_wig")
def _():
    """Impossibly Rich: green hair built up as high as it goes, a curl at each side."""
    p = Part("Wig", sharp=80)
    for k, (y, r) in enumerate(((.02, .34), (.24, .33), (.46, .29), (.66, .23), (.83, .15))):
        p.ring("leaf" if k % 2 else "leaf_l", r * .55, r * .52, (0, y, .06 + .02 * k), (6, 20 * k, 0), 18, 10, .7)
    p.ball("leaf_l", (.10, .10, .10), (0, .97, .15), seg=12, rings=8)
    for s in (-1, 1):
        for k in range(4):
            p.ring("leaf_l" if k % 2 else "leaf", .055, .05, (s * .33, -.06 - k * .10, -.02 + .01 * k), (0, 0, 0), 10, 7)
    for i in range(7):
        a = math.tau * i / 7
        p.ball("pink", .035, (math.sin(a) * .335, .34, .08 + math.cos(a) * .335), seg=7, rings=5)
    return [p]


@model("vg_shades")
def _():
    """And her glasses: purple, winged, a row of jewels."""
    p = Part("Shades", sharp=60)
    for s in (-1, 1):
        o = [(s * x, y) for x, y in ((.02, .06), (.03, -.10), (.13, -.15), (.24, -.10), (.28, .04), (.40, .19), (.22, .14), (.10, .11))]
        p.plate("grape", o, .05, (0, 0, .0), (0, -s * 14, 0), .015)
        p.plate("night_d", [(s * .15 + (x - s * .15) * .7, y * .7 - .005) for x, y in o], .065, (0, 0, .0), (0, -s * 14, 0), .01)
        for t in range(4):
            p.ball("neon_pink" if False else "gold_l", .018, (s * (.12 + .075 * t), .125 + .018 * t, -.03 + .02 * t), seg=6, rings=4)
        p.beam("grape_d", (s * .30, .03, .06), (s * .33, .03, .42), .03, .04)
    return [p]
