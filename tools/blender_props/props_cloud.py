# CLOUDSDALE (docs/AREA_CLOUDSDALE.md, game/world/cloudsdale.gd). Run by build_game_props.py, in its names.
# Two kinds of thing, both written to game/assets/models/cloud/ (not games/: nothing of the city is read
# at a start):
#   Cloud    round puffs grown into ONE soft skin, with the creases between them darkened into its vertex
#            colors. material m_cloud: game/shaders/cloud.gdshader (soft underhoof, lavender below).
#   Stone    what pegasi build out of packed cloud: a Part with its own small palette, material m_cloudpal,
#            so a pillar is one draw call.
import numpy as np  # noqa: E402

CLOUD_DIR = "../cloud/"
CPAL = {
    "w": "efeefa", "wl": "fbfaff", "wd": "cfcdec", "wdd": "aaa7dc", "gold": "f7c23c", "gold_d": "cf8f22", "gold_l": "ffe07a",
    "r": "f0525a", "o": "ff9a3c", "y": "ffe05a", "g": "6fd06a", "b": "4fa8f0", "v": "9a6be0",
    "iron": "6b6d86", "iron_d": "43455c", "rope": "d9b27a", "rope_d": "a97f4a", "wood": "c08a52", "wood_d": "8f5f38", "wood_l": "d9a768",
    "navy": "3c3f8a", "navy_l": "5a5fb8", "ice": "c9ecff", "ice_d": "86c8f0", "bolt": "ffe34a", "black": "2b2536", "pink": "ff8fbf", "pink_l": "ffc4dc",
    "sky": "8fd8f7", "sky_d": "57b2e4", "sun": "ffd75e", "sun_l": "ffeaa2", "sun_d": "e8b23a", "paper": "fdf5de", "cream": "fff0cf", "red_d": "a92536",
}
CKEYS = list(CPAL)


def cmodel(name):
    return model(CLOUD_DIR + name)


class Stone(Part):
    pass


class Cloud:
    """balls: (centre, (rx, ry, rz)) in Godot's axes. cell: the skin's own grain."""
    def __init__(self, name, balls, cell=0.12, smooth=6, floor=None, flat=0.0):
        # flat: nothing of it stands above y 0 nearer the middle than this (what is walked on is flat).
        self.flat = flat
        self.name, self.balls, self.cell, self.smooth, self.floor = name, balls, cell, smooth, floor


def _inside(P, C, R):
    """Which points are in any ball."""
    out = np.zeros(len(P), bool)
    for c, r in zip(C, R):
        out |= (((P - c) / r) ** 2).sum(1) < 1.0
    return out


def commit_cloud(c):
    C = np.array([b[0] for b in c.balls], float)
    R = np.array([(b[1],) * 3 if isinstance(b[1], (int, float)) else b[1] for b in c.balls], float)
    bm = bmesh.new()
    for ce, r in zip(C, R):
        k = max(8, min(28, int(max(r) / c.cell)))
        M = Matrix.Translation((ce[0], -ce[2], ce[1])) @ Matrix.Diagonal((r[0], r[2], r[1], 1.0))
        bmesh.ops.create_uvsphere(bm, u_segments=k + k % 2, v_segments=max(6, k // 2 + 1), radius=1.0, matrix=M)
    me = bpy.data.meshes.new(c.name + "_raw")
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(c.name, me)
    bpy.context.scene.collection.objects.link(o)
    m = o.modifiers.new("skin", "REMESH")
    m.mode = "VOXEL"
    m.voxel_size = c.cell
    m = o.modifiers.new("soft", "SMOOTH")
    m.factor, m.iterations = 0.5, c.smooth
    ev = o.evaluated_get(bpy.context.evaluated_depsgraph_get())
    out = bpy.data.meshes.new_from_object(ev)
    o.modifiers.clear()
    o.data = out
    n = len(out.vertices)
    V = np.empty(n * 3)
    out.vertices.foreach_get("co", V)
    V = V.reshape(-1, 3)
    if c.flat:
        over = np.clip((np.hypot(V[:, 0], V[:, 1]) - c.flat) / 2.0, 0, 1)
        V[:, 2] = np.where(V[:, 2] > 0, V[:, 2] * (.02 + .98 * over), V[:, 2])
        out.vertices.foreach_set("co", V.ravel())
        out.update()
    N = np.empty(n * 3)
    out.vertices.foreach_get("normal", N)
    N = N.reshape(-1, 3)
    P = np.stack([V[:, 0], V[:, 2], -V[:, 1]], 1)
    N = np.stack([N[:, 0], N[:, 2], -N[:, 1]], 1)
    # How shut in it is: rays of two lengths out of the skin, how many end in cloud.
    rng = np.random.default_rng(4)
    D = rng.normal(size=(22, 3))
    D /= np.linalg.norm(D, axis=1)[:, None]
    size = float(np.median(R.min(1)))
    occ = np.zeros(n)
    for d in D:
        s = np.sign((N * d).sum(1))[:, None]
        for L in (0.35, 0.8):
            occ += _inside(P + d * s * size * L + N * size * 0.08, C, R)
    ao = 1.0 - occ / (len(D) * 2)
    lo, hi = P[:, 1].min(), P[:, 1].max()
    tall = (P[:, 1] - lo) / max(hi - lo, 1e-6)
    a = out.color_attributes.new("Col", "BYTE_COLOR", "POINT")
    col = np.ones(n * 4)
    # Linear in, as it is read: r the creases, g how high up the cloud.
    col[0::4] = np.clip(ao, 0, 1)
    col[1::4] = tall
    a.data.foreach_set("color", col)
    out.color_attributes.active_color = a
    out.color_attributes.render_color_index = 0
    out.materials.clear()
    mt = bpy.data.materials.get("m_cloud") or bpy.data.materials.new("m_cloud")
    mt.use_nodes = True
    vc = mt.node_tree.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    mt.node_tree.links.new(vc.outputs[0], mt.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    out.materials.append(mt)
    out.shade_smooth()
    return o


class Ground:
    """What you stand on of the cloud before it in the list: its top skin on a coarse grid ("Hit", never drawn)."""
    def __init__(self, R, step=.7):
        self.R, self.step = R, step


def commit_ground(g):
    from mathutils.bvhtree import BVHTree
    src = [o for o in bpy.context.scene.collection.objects if o.name.startswith("Cloud")][-1]
    me = src.data
    tree = BVHTree.FromPolygons([v.co for v in me.vertices], [p.vertices for p in me.polygons])
    n = int(g.R / g.step) + 1
    at, verts, faces = {}, [], []
    for i in range(-n, n + 1):
        for j in range(-n, n + 1):
            x, z = i * g.step, j * g.step
            hit = tree.ray_cast(Vector((x, -z, 30)), Vector((0, 0, -1)))
            if hit[0] is not None and hit[0].z > -1.6 and math.hypot(x, z) < g.R:
                at[i, j] = len(verts)
                verts.append(hit[0].copy())
    for (i, j), a in at.items():
        b, c, d = at.get((i + 1, j)), at.get((i + 1, j + 1)), at.get((i, j + 1))
        if b is not None and c is not None:
            faces.append((a, c, b))
        if c is not None and d is not None:
            faces.append((a, d, c))
    m = bpy.data.meshes.new("Hit")
    m.from_pydata(verts, [], faces)
    o = bpy.data.objects.new("Hit", m)
    bpy.context.scene.collection.objects.link(o)
    return o


def commit_stone(p):
    global SWATCHES
    was, SWATCHES = SWATCHES, CKEYS
    own = list(OWN)
    OWN.clear()
    o = commit_part(p)
    OWN.extend(own)
    SWATCHES = was
    m = bpy.data.materials.get("m_cloudpal") or bpy.data.materials.new("m_cloudpal")
    o.data.materials.clear()
    o.data.materials.append(m)
    return o


commit_part = commit


def commit(p):  # noqa: F811
    return commit_cloud(p) if isinstance(p, Cloud) else commit_ground(p) if isinstance(p, Ground) else commit_stone(p) if isinstance(p, Stone) else commit_part(p)


def write_cloud_palette():
    global PAL, SWATCHES
    was = PAL, SWATCHES
    PAL, SWATCHES = CPAL, CKEYS
    os.makedirs(os.path.join(args.out, CLOUD_DIR), exist_ok=True)
    write_palette(os.path.join(args.out, CLOUD_DIR, "cloud_palette.png"))
    PAL, SWATCHES = was


write_cloud_palette()


# --- clouds ------------------------------------------------------------------------------------------

def floor_balls(R, seed, doors=(), rim=1.0, deep=1.0, lump=0.16):
    """A cloud to stand on, its top at y 0: low swells underhoof, a billowing edge that is down where the
    doors are (degrees, 0 = +z, 90 = +x), and a great soft belly."""
    rng = random.Random(seed)
    out = []
    step = 2.6
    k = int(R / step) + 1
    for i in range(-k, k + 1):
        for j in range(-k, k + 1):
            x = (i + .5 * (j % 2)) * step
            z = j * step * .87
            if math.hypot(x, z) > R - 1.4:
                continue
            h = 1.5
            out.append(((x + rng.uniform(-.3, .3), -h - rng.uniform(0, lump), z + rng.uniform(-.3, .3)), (3.4, h, 3.4)))
    n = max(9, int(math.tau * R / 2.5))
    for i in range(n):
        a = 360 * (i + rng.uniform(-.25, .25)) / n
        near = min([abs((a - d + 180) % 360 - 180) for d in doors] or [999])
        gap = math.degrees(3.4 / R)
        r = rng.uniform(1.15, 1.9) * rim
        y = -.35 + rng.uniform(-.35, .35) if near > gap else -r * 1.0 - .12
        A = math.radians(a)
        q = R + rng.uniform(-.5, .4)
        out.append(((math.sin(A) * q, y, math.cos(A) * q), (r * 1.15, r, r * 1.15)))
        if i % 2 == 0:
            r2 = r * rng.uniform(1.0, 1.5)
            out.append(((math.sin(A) * (q - .3), -r2 - 1.0, math.cos(A) * (q - .3)), r2))
    for i in range(int(6 + R * 1.1)):
        a = rng.uniform(0, math.tau)
        q = R * .82 * math.sqrt(rng.random())
        r = rng.uniform(.2, .34) * R * .62 + 1.0
        drop = (1 - q / R) * R * .34 * deep
        out.append(((math.sin(a) * q, -1.4 - drop * rng.uniform(.5, 1), math.cos(a) * q), (r, r * .82, r)))
    return out


@cmodel("cl_dock")
def _():
    return [Cloud("Cloud", floor_balls(9, 3, (180, 0)), .33, 7), Ground(12)]


@cmodel("cl_plaza")
def _():
    return [Cloud("Cloud", floor_balls(17, 5, (0, 90, 270, 180)), .42, 7), Ground(20)]


@cmodel("cl_yard")
def _():
    return [Cloud("Cloud", floor_balls(12, 8, (90, 180)), .36, 7), Ground(15)]


@cmodel("cl_pen")
def _():
    return [Cloud("Cloud", floor_balls(17, 11, (270,), rim=1.25), .42, 7), Ground(20.5)]


@cmodel("cl_step")
def _():
    """One to bounce on, 5 m across: a big soft cushion, plump in the middle."""
    b = [((0, -.95, 0), (2.5, .95, 2.5)), ((0, -1.2, 0), (1.9, 1.35, 1.9))]
    for i in range(8):
        a = math.tau * i / 8
        r = (.95, .8, 1.05, .85)[i % 4]
        b.append(((math.sin(a) * 2.0, -r - .08, math.cos(a) * 2.0), (r * 1.1, r, r * 1.1)))
    for i in range(4):
        a = math.tau * (i + .4) / 4
        b.append(((math.sin(a) * .9, -1.9, math.cos(a) * .9), (1.1, .9, 1.1)))
    return [Cloud("Cloud", b, .17, 7), Ground(3.2, .4)]


@cmodel("cl_loose_a")
def _():
    """A loose one, about 3 across and 1.6 high, its middle at the origin: the ones you push about."""
    return [Cloud("Cloud", [((0, .05, 0), (1.0, .78, .95)), ((-.85, -.12, .1), (.72, .58, .7)), ((.9, -.08, -.05), (.7, .6, .68)), ((.35, .3, -.2), (.7, .55, .62)),
                            ((-.35, -.1, .55), (.62, .5, .5)), ((.4, -.16, .52), (.6, .46, .48)), ((-.3, -.12, -.6), (.66, .5, .5)), ((-.45, .28, -.05), (.55, .45, .5)), ((0, -.35, 0), (1.25, .38, .85))], .085, 6)]


@cmodel("cl_loose_b")
def _():
    return [Cloud("Cloud", [((-.15, .12, 0), (.95, .8, .9)), ((.75, .0, .1), (.8, .66, .75)), ((-.95, -.15, -.1), (.62, .5, .6)), ((.2, .05, .6), (.7, .5, .46)),
                            ((.1, .0, -.62), (.74, .56, .5)), ((1.3, -.22, 0), (.42, .36, .42)), ((-.3, .45, .05), (.55, .42, .5)), ((.1, -.36, 0), (1.3, .36, .82))], .085, 6)]


@cmodel("cl_small")
def _():
    """A scrap of cloud, .9 across."""
    return [Cloud("Cloud", [((0, .02, 0), (.3, .25, .28)), ((-.26, -.04, .03), (.2, .16, .19)), ((.27, -.03, -.02), (.21, .17, .2)), ((.06, .12, -.05), (.2, .16, .18)), ((0, -.1, .03), (.38, .1, .24))], .04, 5)]


def bank(seed, W, H, D, n=26):
    rng = random.Random(seed)
    b = [((0, -.1 * H, 0), (W * .5, H * .22, D * .5))]
    for i in range(n):
        t = rng.uniform(-1, 1)
        peak = math.exp(-((t - rng.choice((-.35, .2, .05))) / .42) ** 2)
        r = H * rng.uniform(.13, .24)
        b.append(((t * W * .46, rng.uniform(0, 1) ** .7 * peak * H * .72, rng.uniform(-.32, .32) * D), (r * 1.15, r, r * 1.1)))
    return b


@cmodel("cl_bank_a")
def _():
    return [Cloud("Cloud", bank(2, 60, 34, 26, 34), 1.0, 5)]


@cmodel("cl_bank_b")
def _():
    return [Cloud("Cloud", bank(9, 44, 22, 24, 26), .85, 5)]


@cmodel("cl_bank_c")
def _():
    """Long and low: the sea of them under the city."""
    return [Cloud("Cloud", bank(21, 90, 14, 44, 40), 1.3, 5)]


@cmodel("cl_fluff")
def _():
    """A bit of trim: what gathers round the foot of a wall, 3 long."""
    b = [((-1.1, .1, 0), (.55, .42, .5)), ((-.35, .18, .1), (.62, .5, .55)), ((.45, .1, .05), (.55, .45, .5)), ((1.1, .06, 0), (.48, .36, .44)), ((.1, .0, .3), (.8, .3, .4))]
    return [Cloud("Cloud", b, .075, 5)]


# --- what is built of it --------------------------------------------------------------------------------

BOW = ["r", "o", "y", "g", "b", "v"]


def swirl(p, key, at, s, M=None, hand=1):
    """The curl the show draws on a cloud."""
    pts = [(hand * s * r * math.cos(a), s * r * math.sin(a), 0) for r, a in [(1.0, -.6), (1.0, .5), (.86, 1.6), (.66, 2.8), (.48, 4.0), (.3, 5.3)]]
    pts = [Vector(q) + Vector(at) for q in pts]
    p.tube(key, [M @ q for q in pts] if M is not None else pts, (.05 * s, .085 * s, .09 * s, .085 * s, .075 * s, .05 * s), 6, 3)


@cmodel("cl_pillar")
def _():
    """8 m to the top of its capital, fluted, a gold collar, its foot in a cushion."""
    p = Stone("Pillar", sharp=42)
    n = 12
    p.lathe("wd", [(0, 0), (1.05, 0), (1.12, .14), (1.05, .3), (.86, .36), (.9, .5), (.82, .62), (.66, .66)], 20)
    p.staves(["w", "w"], [(.62, .62), (.66, 2.4), (.62, 4.6), (.55, 6.7)], n, .055, .16)
    p.lathe("gold", [(.55, 6.6), (.66, 6.64), (.66, 6.86), (.55, 6.9)], 18)
    p.lathe("w", [(.55, 6.86), (.62, 7.05), (.9, 7.3), (.98, 7.42), (.95, 7.5)], 18)
    p.box("wl", (2.0, .3, 2.0), (0, 7.66, 0), bevel=.08)
    for sx in (-1, 1):
        for sz in (-1, 1):
            swirl(p, "wd", (sx * .82, 7.28, sz * .93), .26, hand=sx)
            swirl(p, "wd", (0, 0, 0), .26, xf((sx * .93, 7.28, sz * .82), (0, 90, 0)), hand=sz)
    p.box("wd", (1.7, .22, 1.7), (0, 7.9, 0), bevel=.06)
    return [p]


def arch_pts(w, h, n=14):
    return [(math.cos(math.pi * i / n) * w, h + math.sin(math.pi * i / n) * w) for i in range(n + 1)]


@cmodel("cl_arch")
def _():
    """An arch 7 m wide inside and 9.5 high, a rainbow let into its face and a gold cloud on its crown."""
    p = Stone("Arch", sharp=42)
    for s in (-1, 1):
        x = s * 4.2
        p.box("wd", (1.9, .5, 1.9), (x, .25, 0), bevel=.1)
        p.staves(["w"], [(.66, .5), (.68, 2.2), (.62, 4.6)], 12, .05, .16, (x, 0, 0))
        p.lathe("gold", [(.6, 4.5), (.74, 4.55), (.74, 4.75), (.6, 4.8)], 16, (x, 0, 0))
        p.box("wl", (1.9, .34, 1.7), (x, 4.96, 0), bevel=.09)
        swirl(p, "wd", (x - s * .62, 4.72, .88), .22, hand=s)
        swirl(p, "wd", (x + s * .62, 4.72, .88), .22, hand=-s)
    r = 3.5
    for k, key in enumerate(["wd"] + BOW + ["wl"]):
        t = [.16] + [.13] * 6 + [.42]
        a = r + sum(t[:k])
        b = a + t[k]
        d = 1.3 if k in (0, 7) else 1.16
        o = [(q[0] * b / 1.0, q[1]) for q in [(math.cos(math.pi * i / 20), 5.1 + math.sin(math.pi * i / 20) * b) for i in range(21)]]
        i_ = [(math.cos(math.pi * i / 20) * a, 5.1 + math.sin(math.pi * i / 20) * a) for i in range(21)]
        verts, faces = [], []
        for z in (-d / 2, d / 2):
            verts += [(x, y, z) for x, y in o] + [(x, y, z) for x, y in i_]
        for i in range(20):
            faces += [[42 + i, 42 + 21 + i, 42 + 22 + i, 43 + i], [i, i + 1, 22 + i, 21 + i], [i, 42 + i, 43 + i, i + 1], [21 + i, 22 + i, 64 + i, 63 + i]]
        p.add(verts, [f[::-1] for f in faces], key)
    # Its crown.
    for x, y, q in ((0, 10.0, .62), (-.7, 9.8, .45), (.72, 9.78, .48), (.1, 9.75, .6)):
        p.ball("gold", (q, q * .85, q * .8), (x, y, 0), seg=14, rings=9)
    swirl(p, "gold_d", (0, 9.95, .52), .3)
    return [p]


@cmodel("cl_house")
def _():
    """A pegasus' house, 9 m: a drum of packed cloud with a round door, windows, a rainbow running down
    its side and a blue shingled cap."""
    p = Stone("House", sharp=42)
    p.lathe("w", [(0, 0), (3.5, 0), (3.62, .5), (3.4, .9), (3.3, 4.2), (3.55, 4.5), (3.55, 4.85), (3.2, 5.0)], 26, keys=["wd", "wd", "wd", "w", "gold", "wl", "wl"])
    p.lathe("sky", [(3.75, 4.8), (3.5, 5.3), (2.5, 6.6), (1.2, 7.7), (.35, 8.3), (0, 8.4)], 26, keys=["sky_d", "sky", "sky", "sky", "sky"], wave=.03, waves=13)
    p.lathe("gold", [(0, 8.2), (.3, 8.3), (.14, 8.6), (.34, 8.9), (.2, 9.2), (0, 9.7)], 12)
    p.disc("gold", 1.32, .2, (0, 1.7, 3.2), (90, 0, 0), 22)
    p.disc("navy_l", 1.12, .3, (0, 1.7, 3.2), (90, 0, 0), 22)
    p.box("wd", (2.5, .3, 1.5), (0, .12, 3.9), bevel=.12)
    p.ball("gold_l", .12, (.55, 1.65, 3.56))
    for a in (62, -62, 118, -118, 180):
        A = math.radians(a)
        M = xf((math.sin(A) * 3.22, 2.9, math.cos(A) * 3.22), (90, 0, 0)) if False else Matrix.Translation((math.sin(A) * 3.24, 2.9, math.cos(A) * 3.24)) @ Euler((math.radians(90), 0, 0)).to_matrix().to_4x4()
        M = Matrix.Translation((math.sin(A) * 3.2, 2.9, math.cos(A) * 3.2)) @ Matrix.Rotation(A, 4, "Y") @ Matrix.Rotation(math.pi / 2, 4, "X")
        p.disc("gold", .7, .16, seg=18, M=M)
        p.disc("sun_l", .54, .2, seg=18, M=M)
    return [p]


@cmodel("cl_tower")
def _():
    """A weather tower, 17 m: three drums, each with its ring of cushions, a gold vane that is a bolt."""
    p = Stone("Tower", sharp=42)
    y, r = 0.0, 2.6
    for k in range(3):
        h = 4.6 - k * .5
        p.lathe("w", [(r + .3, y), (r + .36, y + .3), (r, y + .5), (r * .94, y + h - .5), (r + .25, y + h - .2), (r + .25, y + h), (r * .6, y + h + .05)], 22, keys=["wd", "wd", "w", "gold", "wl", "wl"])
        for i in range(8):
            a = math.tau * (i + .5) / 8
            M = Matrix.Translation((math.sin(a) * r * .95, y + h * .52, math.cos(a) * r * .95)) @ Matrix.Rotation(a, 4, "Y")
            p.plate("navy_l" if (i + k) % 3 else "sun_l", round_rect(.7, 1.5, .34, 4), .2, M=M, bevel=.04)
        y += h
        r *= .8
    p.lathe("sky", [(r + .55, y - .02), (r + .2, y + .5), (r * .5, y + 1.7), (0, y + 2.7)], 20, keys=["sky_d", "sky", "sky"])
    p.tube("gold", [(0, y + 2.4, 0), (0, y + 3.6, 0)], .07, 8, 1)
    p.plate("bolt", bolt_pts(1.0), .16, (0, y + 4.2, 0), bevel=.04)
    return [p]


def bolt_pts(s):
    return [(s * x, s * y) for x, y in [(-.05, .75), (.42, .75), (.16, .16), (.46, .16), (-.22, -.8), (-.02, -.08), (-.36, -.08)]]


@cmodel("cl_bolt")
def _():
    """A bolt of lightning, 1.5 m, drawn the way it is on Dash's flank."""
    p = Stone("Bolt", sharp=30)
    p.plate("bolt", bolt_pts(1.0), .22, bevel=.06)
    return [p]


@cmodel("cl_room")
def _():
    """THE RAINBOW ROOM: a rotunda 13 m across under a dome, columns round it, one shut door toward +z.
    Nothing to see in at. The dome's ribs are the six colors."""
    p = Stone("Room", sharp=42)
    p.lathe("wd", [(0, 0), (7.4, 0), (7.5, .3), (7.1, .5), (6.9, .5), (6.9, .8), (6.5, .9)], 36)
    p.lathe("w", [(5.6, .8), (5.6, 6.2)], 36)
    p.lathe("wl", [(5.6, 6.1), (7.0, 6.3), (7.2, 6.6), (7.2, 7.1), (6.6, 7.3), (6.0, 7.4)], 36, keys=["wd", "gold", "wl", "wl", "wd"])
    for i in range(12):
        a = math.tau * (i + .5) / 12
        at = (math.sin(a) * 6.45, .85, math.cos(a) * 6.45)
        p.staves(["wl"], [(.36, 0), (.38, 1.6), (.33, 5.0)], 10, .03, .16, at)
        p.lathe("gold", [(.34, 4.9), (.46, 5.0), (.5, 5.4)], 14, at)
    prof = [(math.cos(math.radians(t)) * 6.0, 7.3 + math.sin(math.radians(t)) * 5.0) for t in range(0, 91, 10)]
    prof[-1] = (0, prof[-1][1])
    p.lathe("wl", prof, 36)
    for i in range(12):
        a = math.tau * i / 12
        pts = [(math.sin(a) * (math.cos(math.radians(t)) * 6.0 + .03), 7.3 + math.sin(math.radians(t)) * 5.03, math.cos(a) * (math.cos(math.radians(t)) * 6.0 + .03)) for t in range(0, 86, 12)]
        p.tube(BOW[i % 6], pts, .17, 7, 2)
    p.lathe("gold", [(.9, 12.1), (1.0, 12.4), (.7, 12.6), (.3, 12.9), (.42, 13.3), (0, 13.9)], 16)
    # The door: tall, blue, two leaves, no handle on this side.
    p.plate("gold", [(-1.75, .85)] + [(1.75, .85)] + [(1.75 * math.cos(math.pi * i / 12), 4.0 + 1.75 * math.sin(math.pi * i / 12)) for i in range(13)][0:], .5, (0, 0, 5.65), bevel=.08)
    for s in (-1, 1):
        q = [(s * .03, .95), (s * 1.5, .95), (s * 1.5, 4.0)] + [(s * 1.5 * math.cos(math.radians(t)), 4.0 + 1.5 * math.sin(math.radians(t))) for t in (20, 40, 60, 80, 88)]
        p.plate("navy_l", q, .3, (0, 0, 5.84), bevel=.05)
        for y in (1.6, 2.9):
            p.plate("navy", [(s * .3, y - .42), (s * 1.2, y - .42), (s * 1.2, y + .42), (s * .3, y + .42)], .08, (0, 0, 5.99), bevel=.03)
    p.box("wd", (4.6, .28, 1.8), (0, .62, 7.0), bevel=.1)
    p.box("wd", (5.4, .28, 1.6), (0, .34, 8.0), bevel=.1)
    return [p]


@cmodel("cl_hatch")
def _():
    """In the cloud by the Rainbow Room: a gold-rimmed well, 3.4 across, two lids folded back. Hollow."""
    p = Stone("Hatch", sharp=42)
    p.lathe("gold", [(1.72, -.6), (1.72, .16), (1.86, .3), (2.12, .3), (2.24, .14), (2.24, -.3)], 30, keys=["wdd", "gold_l", "gold", "gold_d", "wd"])
    p.lathe("wdd", [(1.7, .1), (1.7, -.55)][::-1], 30)
    for i in range(10):
        a = math.tau * (i + .5) / 10
        p.ball("gold_l", .09, (math.sin(a) * 2.0, .31, math.cos(a) * 2.0), seg=8, rings=5)
    return [p]


@cmodel("cl_winch")
def _():
    """What brings it up: two posts, a drum of rope over the hatch. "Drum" turns about its own x."""
    p = Stone("Winch", sharp=40)
    for s in (-1, 1):
        for z in (-1, 1):
            p.beam("w", (s * 2.75, 0, z * 1.15), (s * 2.75, 4.6, z * .16), .36, .3, .06)
        p.box("gold", (.52, .5, .7), (s * 2.75, 4.7, 0), bevel=.08)
        p.box("wd", (.7, .3, 3.1), (s * 2.75, .1, 0), bevel=.08)
        p.beam("wd", (s * 2.75, 1.7, -.75), (s * 2.75, 1.7, .75), .2, .2, .03)
    d = Stone("Drum", (0, 4.7, 0), sharp=40)
    d.tube("iron", [(-2.75, 4.7, 0), (2.75, 4.7, 0)], .13, 10, 1)
    M = xf((-1.1, 4.7, 0), (0, 0, -90))
    d.lathe("wood", [(0, 0), (.85, 0), (.85, .16), (.5, .18), (.5, 2.02), (.85, 2.04), (.85, 2.2), (0, 2.2)], 18, M=M, keys=["wood_d", "wood_l", "wood_d", "rope_d", "wood_d", "wood_l", "wood_d"])
    for i in range(9):
        d.ring("rope" if i % 2 else "rope_d", .56, .1, (-.86 + i * .215, 4.7, 0), (0, 0, 90), 16, 6)
    for i in range(6):
        a = math.tau * i / 6
        d.tube("wood_l", [(2.05, 4.7, 0), (2.05, 4.7 + math.sin(a) * 1.15, math.cos(a) * 1.15)], .075, 7, 1)
        d.ball("gold", .13, (2.05, 4.7 + math.sin(a) * 1.18, math.cos(a) * 1.18), seg=8, rings=5)
    return [p, d]


@cmodel("cl_rope")
def _():
    """A metre of rope, down from the origin."""
    p = Stone("Rope")
    for k in range(3):
        a = math.tau * k / 3
        p.tube("rope" if k else "rope_d", [(.045 * math.sin(a + t * math.tau / 6), -t / 6, .045 * math.cos(a + t * math.tau / 6)) for t in range(7)], .05, 6, 1)
    return [p]


SUN_RAYS = 12


def smiling_sun(p, at, s, M=None):
    """The one on everything from Sunny Acres: round, rayed, shut eyes, a smile."""
    base = (M or Matrix.Identity(4)) @ xf(at, (0, 0, 0), s)
    ray = []
    for i in range(SUN_RAYS * 2):
        a = math.pi * i / SUN_RAYS
        r = 1.0 if i % 2 == 0 else .74
        ray.append((math.sin(a) * r, math.cos(a) * r))
    p.plate("sun_d", ray, .1, M=base, bevel=.03)
    p.lathe("sun", [(.7, .0), (.68, .1), (.4, .2), (0, .24)], 24, M=base @ xf((0, 0, 0), (90, 0, 0)))
    for sx in (-1, 1):
        p.tube("gold_d", [base @ Vector((sx * (.26 + .13 * math.cos(t)), .1 + .1 * math.sin(t), .23 - .05 * abs(math.cos(t)))) for t in [math.pi * k / 5 for k in range(6)]], .035 * s, 6, 2)
        p.ball("pink", (.09, .06, .03), (0, 0, 0), M=None) if False else None
        p.lathe("pink", [(.1, 0), (.08, .02), (0, .03)], 10, M=base @ xf((sx * .42, -.08, .16), (90, 0, 0)))
    p.tube("gold_d", [base @ Vector((.3 * math.sin(t), -.06 - .22 * math.cos(t), .23 - .04 * abs(math.sin(t)))) for t in [-1.25, -.7, 0, .7, 1.25]], .036 * s, 6, 3)


@cmodel("cl_vat")
def _():
    """THE VAT, 2.3 high, 2.9 across: painted Sunny Acres yellow, riveted hoops, three hooks for the rope.
    "Lid" lifts off, a small smiling sun on it. "Inside" is what is on the lid's other side, for a hoof
    or several. What is in it is drawn by the game (world/cloud_room.gd)."""
    p = Stone("Vat", sharp=40)
    p.lathe("sun", [(0, 0), (1.05, 0), (1.18, .12), (1.38, .9), (1.45, 1.7), (1.42, 2.1), (1.5, 2.16), (1.5, 2.32), (1.3, 2.32), (1.28, 1.9), (0, 1.85)], 28,
            keys=["sun_d", "sun_d", "sun", "sun", "sun", "gold_d", "gold", "gold_l", "gold_d", "black"])
    for y, r in ((.42, 1.29), (1.32, 1.44)):
        p.lathe("iron", [(r - .02, y - .1), (r + .05, y - .08), (r + .05, y + .08), (r - .02, y + .1)], 28)
        for i in range(12):
            a = math.tau * i / 12
            p.ball("iron_d", .045, (math.sin(a) * (r + .05), y, math.cos(a) * (r + .05)), seg=6, rings=4)
    for i in range(3):
        a = math.tau * i / 3 + math.pi / 6
        p.ring("iron", .16, .05, (math.sin(a) * 1.58, 2.2, math.cos(a) * 1.58), (90, math.degrees(a), 0), 12, 6)
    lid = Stone("Lid", (0, 2.32, 0), sharp=40)
    lid.lathe("sun", [(0, 2.3), (1.44, 2.3), (1.5, 2.36), (1.42, 2.48), (1.1, 2.6), (.6, 2.68), (0, 2.7)], 28, keys=["sun_l", "gold_d", "gold", "sun", "sun", "sun"])
    smiling_sun(lid, (0, 0, 0), .62, xf((0, 2.63, 0), (-90, 0, 0)))
    return [p, lid]


@cmodel("cl_print")
def _():
    """A little hoof's print, .3 high, facing +z: a horseshoe with a soft middle."""
    p = Stone("Print", sharp=60)
    out = [(math.sin(t) * .13, .02 + math.cos(t) * .15) for t in [math.radians(a) for a in range(-140, 141, 20)]]
    inn = [(math.sin(t) * .07, .02 + math.cos(t) * .085) for t in [math.radians(a) for a in range(140, -141, -20)]]
    v = [(x, y, 0) for x, y in out + inn]
    n = len(out)
    p.add(v, [[i, i + 1, 2 * n - 2 - i, 2 * n - 1 - i][::-1] for i in range(n - 1)], "wl")
    return [p]


@cmodel("cl_press")
def _():
    """THE FLAKE PRESS: five cushions round a gold frame, and the frame the flake grows in, 5 m, on a
    stand. "Ring" turns. The cushions are laid by the game."""
    p = Stone("Stand", sharp=42)
    p.box("wd", (4.6, .5, 1.6), (0, .25, 0), bevel=.14)
    p.box("w", (3.6, .4, 1.3), (0, .66, 0), bevel=.12)
    for s in (-1, 1):
        p.beam("w", (s * 1.5, .7, 0), (s * 1.0, 1.5, 0), .5, .5, .08)
        swirl(p, "gold", (s * 2.0, 1.0, .5), .32, hand=s)
    r = Stone("Ring", (0, 3.9, 0), sharp=42)
    r.ring("gold", 2.75, .2, (0, 3.9, 0), (90, 0, 0), 40, 10)
    r.ring("wl", 2.45, .1, (0, 3.9, 0), (90, 0, 0), 40, 8)
    for i in range(6):
        a = math.tau * i / 6
        r.ball("ice_d", .24, (math.sin(a) * 2.75, 3.9 + math.cos(a) * 2.75, .12), seg=10, rings=7)
        r.ball("gold_l", .1, (math.sin(a + .52) * 2.75, 3.9 + math.cos(a + .52) * 2.75, .2), seg=8, rings=5)
    return [p, r]


def flake_piece(kind):
    """What one bounce adds: a piece about .5 tall pointing up its arm, flat, facing +z."""
    p = Stone("Piece", sharp=30)
    if kind == 0:      # a diamond
        p.plate("ice", [(0, .3), (.13, 0), (0, -.24), (-.13, 0)], .1, bevel=.03)
        p.plate("wl", [(0, .16), (.06, 0), (0, -.13), (-.06, 0)], .14, bevel=.03)
    elif kind == 1:    # a fern
        p.beam("ice", (0, -.28, 0), (0, .32, 0), .07, .09, .02)
        for y, L in ((-.12, .2), (.06, .24), (.22, .14)):
            for s in (-1, 1):
                p.beam("ice", (0, y, 0), (s * L, y + L * .75, 0), .055, .08, .02)
    elif kind == 2:    # a star
        p.plate("ice", star_pts(.27, .11, 6), .1, bevel=.03)
        p.ball("wl", (.07, .07, .07), (0, 0, .04), seg=8, rings=5)
    elif kind == 3:    # beads
        for y, r in ((-.2, .07), (0, .1), (.21, .075)):
            p.ball("ice", (r, r, .06), (0, y, 0), seg=12, rings=7)
            p.ball("wl", (r * .4, r * .4, .03), (-r * .25, y + r * .25, .05), seg=8, rings=5)
    else:              # a plate with a hole
        o = [(math.sin(math.tau * i / 6) * .26, math.cos(math.tau * i / 6) * .26) for i in range(6)]
        for i in range(6):
            a, b = o[i], o[(i + 1) % 6]
            p.beam("ice", (a[0], a[1], 0), (b[0], b[1], 0), .075, .09, .02)
        p.ball("wl", .06, (0, 0, 0), seg=8, rings=5)
    return [p]


for _k in range(5):
    BUILDERS[CLOUD_DIR + "cl_piece_%d" % _k] = (lambda k: lambda: flake_piece(k))(_k)


@cmodel("cl_core")
def _():
    """What every flake starts as."""
    p = Stone("Core", sharp=30)
    p.plate("wl", [(math.sin(math.tau * i / 6) * .22, math.cos(math.tau * i / 6) * .22) for i in range(6)], .14, bevel=.04)
    for i in range(6):
        a = math.tau * i / 6
        p.beam("ice", (0, 0, 0), (math.sin(a) * .5, math.cos(a) * .5, 0), .07, .08, .02)
    return [p]


@cmodel("cl_gate")
def _():
    """The gate for a herd of clouds, 12 wide and 8 high: two posts that are wind socks' poles, a gold
    beam with bells, a painted board."""
    p = Stone("Gate", sharp=42)
    for s in (-1, 1):
        x = s * 6.4
        p.lathe("wd", [(0, -.2), (1.1, -.2), (1.15, .2), (.7, .5)], 18, (x, 0, 0))
        p.staves(["w", "w"], [(.5, .3), (.46, 4.0), (.4, 8.0)], 10, .04, .16, (x, 0, 0))
        for k in range(3):
            p.lathe(BOW[k * 2], [(.44, 0), (.56, .04), (.56, .3), (.44, .34)], 16, (x, 1.6 + 2.0 * k, 0))
        p.ball("gold", .5, (x, 8.4, 0), seg=16, rings=10)
        p.ball("gold_l", .16, (x - .2, 8.6, .36), seg=8, rings=5)
    p.tube("gold", [(-6.4, 7.6, 0), (-3, 8.5, 0), (0, 8.8, 0), (3, 8.5, 0), (6.4, 7.6, 0)], .2, 9, 4)
    p.plate("w", round_rect(4.6, 1.5, .5, 5), .3, (0, 8.9, 0), bevel=.07)
    p.plate("sky", round_rect(4.2, 1.1, .38, 5), .36, (0, 8.9, 0), bevel=.04)
    for x, w in ((-1.2, 1), (0, 1), (1.2, 1)):
        for k in (-1, 0, 1):
            pass
        p.tube("wl", [(x - .42, 8.76, .22), (x - .1, 8.8, .22), (x + .24, 8.86, .22), (x + .38, 9.06, .22), (x + .2, 9.22, .22), (x + .04, 9.08, .22)], .06, 6, 3)
    return [p]


@cmodel("cl_sock")
def _():
    """A wind sock 2.6 long, blowing along +x from its ring."""
    p = Stone("Sock", sharp=42)
    p.ring("gold", .5, .06, (0, 0, 0), (0, 0, 90), 18, 6)
    y, x, r = 0.0, 0.0, .48
    for k in range(6):
        x2, r2, y2 = x + .44, r * .87, y - .02 * k
        M = Matrix.Identity(4)
        verts, faces = [], []
        for i in range(14):
            a = math.tau * i / 14
            verts += [(x, y + math.sin(a) * r, math.cos(a) * r), (x2, y2 + math.sin(a) * r2, math.cos(a) * r2)]
        for i in range(14):
            j = (i + 1) % 14
            faces.append([2 * i, 2 * i + 1, 2 * j + 1, 2 * j])
        p.add(verts, faces, BOW[k])
        p.add(verts, [f[::-1] for f in faces], BOW[k])
        x, r, y = x2, r2, y2
    return [p]


@cmodel("cl_shoe")
def _():
    """A loan cloud shoe: a cushion with a gold strap, .34 across, its sole at y 0."""
    p = Stone("Shoe", sharp=50)
    for i in range(7):
        a = math.tau * i / 7
        p.ball("wl", (.085, .07, .085), (math.sin(a) * .115, .06, math.cos(a) * .115), seg=9, rings=6)
    p.lathe("sky", [(.12, .06), (.145, .1), (.135, .2), (.12, .2)], 14)
    p.lathe("gold", [(.14, .13), (.155, .135), (.155, .17), (.14, .175)], 14)
    return [p]


@cmodel("cl_board")
def _():
    """The shift board, 3 m: three painted pictures (a flake, a bolt, a gust), each with a gold ring where
    its tick goes. The game hangs "cl_tick" on them."""
    p = Stone("Board", sharp=38)
    for s in (-1, 1):
        p.beam("wd", (s * 1.75, 0, -.1), (s * 1.6, 3.2, -.1), .22, .2, .05)
    p.plate("w", round_rect(4.4, 1.9, .3, 4), .2, (0, 2.15, 0), bevel=.06)
    p.plate("navy", round_rect(4.05, 1.55, .2, 4), .26, (0, 2.15, 0), bevel=.03)
    for k, x in enumerate((-1.32, 0, 1.32)):
        p.ring("gold", .52, .045, (x, 2.15, .14), (90, 0, 0), 24, 6)
    for i in range(6):
        a = math.tau * i / 6
        p.beam("ice", (-1.32, 2.15, .16), (-1.32 + math.sin(a) * .36, 2.15 + math.cos(a) * .36, .16), .06, .06, .01)
        c = Vector((-1.32 + math.sin(a) * .24, 2.15 + math.cos(a) * .24, .17))
        for s in (-1, 1):
            p.beam("ice", c, c + Vector((math.sin(a + s * .8), math.cos(a + s * .8), 0)) * .14, .045, .05, .01)
    p.plate("bolt", bolt_pts(.42), .1, (0, 2.15, .17), bevel=.02)
    for dy, L in ((.16, .3), (-.02, .34), (-.2, .24)):
        y = 2.15 + dy
        p.tube("wl", [(1.32 - .34, y, .17), (1.32 + .02, y, .17), (1.32 + L * .7, y + .03, .17), (1.32 + L * .8, y + .14, .17), (1.32 + L * .4, y + .15, .17)], .035, 6, 3)
    return [p]


@cmodel("cl_tick")
def _():
    p = Stone("Tick", sharp=38)
    p.disc("gold", .3, .08, (0, 0, 0), (90, 0, 0), 20)
    p.plate("wl", [(-.17, .0), (-.1, .07), (-.03, 0), (.13, .17), (.2, .1), (-.03, -.13)], .06, (0, 0, .1), bevel=.015)
    return [p]


@cmodel("cl_flag")
def _():
    """A long banner on a gold pole, 6 m: sky blue, a white cloud and a bolt on it."""
    p = Stone("Flag", sharp=40)
    p.lathe("wd", [(0, 0), (.5, 0), (.5, .2), (.2, .34)], 14)
    p.tube("gold", [(0, 0, 0), (0, 6.2, 0)], .08, 8, 1)
    p.ball("gold_l", .2, (0, 6.3, 0), seg=12, rings=8)
    p.tube("gold", [(-.05, 5.75, 0), (1.5, 5.75, 0)], .05, 7, 1)
    verts, faces, ks = [], [], []
    for j in range(9):
        y = 5.72 - j * .45
        z = .12 * math.sin(j * .9)
        for x in (.12, .8, 1.48):
            yy = y + (.3 if j == 8 and x != .8 else 0)
            verts.append((x, yy, z + .05 * math.sin(j + x * 3)))
    for j in range(8):
        for i in range(2):
            a = j * 3 + i
            faces.append([a, a + 3, a + 4, a + 1])
            ks.append("sky_d" if j in (0, 7) else "sky")
    p.add(verts, faces, ks)
    p.add([(x, y, z - .05) for x, y, z in verts], [f[::-1] for f in faces], ks)
    for s in (-1, 1):
        for x, y, r in ((.62, 4.2, .2), (.86, 4.32, .26), (1.1, 4.18, .18), (.86, 4.12, .3)):
            p.ball("wl", (r, r * .72, .03), (x, y, .13 * s + .05), seg=12, rings=6)
        p.plate("bolt", bolt_pts(.42), .05, (.86, 3.55, .1 * s + .05), bevel=.01)
    return [p]


@cmodel("cl_chute")
def _():
    """Over the edge, where tomorrow goes down: a gold hoop 5.4 across lying in the air in three brackets."""
    p = Stone("Chute", sharp=42)
    p.ring("gold", 2.7, .2, (0, 0, 0), (0, 0, 0), 40, 10)
    p.ring("wl", 3.0, .13, (0, .08, 0), (0, 0, 0), 40, 8)
    for i in range(12):
        a = math.tau * i / 12
        p.box(BOW[i % 6], (.34, .3, .5), (math.sin(a) * 2.98, .1, math.cos(a) * 2.98), (0, math.degrees(a), 0), bevel=.06)
    for a in (150, 180, 210):
        A = math.radians(a)
        p.tube("w", [(math.sin(A) * 3.0, 0, math.cos(A) * 3.0), (math.sin(A) * 4.0, -.3, math.cos(A) * 4.0), (math.sin(A) * 5.2, -1.2, math.cos(A) * 5.2)], (.2, .34), 9, 3)
    return [p]


@cmodel("cl_bed")
def _():
    """A cushion for a cloud to wait on, 3.4 across: a round plinth with a gold lip."""
    p = Stone("Bed", sharp=42)
    p.lathe("w", [(0, 0), (1.5, 0), (1.7, .12), (1.55, .42), (1.62, .5), (1.62, .62), (1.4, .66), (0, .58)], 26, keys=["wd", "wd", "w", "gold", "gold", "gold_l", "wd"])
    return [p]


@cmodel("cl_flake")
def _():
    """One of the ones pressed today, in a frame of its own to hang: .7."""
    p = Stone("Flake", sharp=30)
    for i in range(6):
        a = math.tau * i / 6
        d = Vector((math.sin(a), math.cos(a), 0))
        p.beam("ice", (0, 0, 0), d * .34, .05, .06, .01)
        for s in (-1, 1):
            e = Vector((math.sin(a + s * .8), math.cos(a + s * .8), 0))
            p.beam("ice", d * .17, d * .17 + e * .12, .04, .05, .01)
    return [p]


@cmodel("cl_ball")
def _():
    """The snowball ("Tanks for the Memories": lumpy, packed, wide as a street before it is done), radius 1 round the origin."""
    rng = random.Random(8)
    b = [((0, 0, 0), (.93, .93, .93))]
    for i in range(46):
        y = 1 - 2 * (i + .5) / 46
        a = i * 2.39996
        s = math.sqrt(1 - y * y)
        r = rng.uniform(.17, .34)
        k = 1.03 - r * .86
        b.append(((s * math.cos(a) * k, y * k, s * math.sin(a) * k), (r, r, r)))
    return [Cloud("Ball", b, .075, 5)]


@cmodel("cl_arena")
def _():
    """The Cloudiseum, where the Best Young Flyer was judged (mlp.fandom.com, Cloudsdale's gallery, picture 21, looked at
    2026-12-30: a bowl of three cloud tiers one over the other, pink pillars between them, and over the gate at its back a gold
    sun and a white pony with its wings up). Open toward +z; 40 m across. Seen from the square, never walked in."""
    p = Stone("Arena", sharp=42)
    puffs = []
    rng = random.Random(21)
    tiers = [(17.0, 3.0), (18.6, 8.0), (20.2, 13.0)]

    def on(a, r, y):
        return (math.sin(math.radians(a)) * r, y, math.cos(math.radians(a)) * r)
    for t, (r, y) in enumerate(tiers):
        a = 62.0
        while a <= 298.0:
            if t == 2 or abs(a - 180) > 13:
                puffs.append((on(a, r, y), (1.9, 1.05, 1.9)))
                if rng.random() < .55:
                    puffs.append((on(a + 3, r + 1.1, y + .75), (1.2, .8, 1.2)))
            a += 5.4
        # The lip of it, in ice, and the pillars up to the next.
        for s in (-1, 1):
            pts = [on(180 + s * (16 + i * 10), r - 1.75, y + .55) for i in range(11)]
            p.tube("ice_d", pts, .2, 6)
        if t < 2:
            for i in range(8):
                for s in (-1, 1):
                    q = on(180 + s * (20 + i * 13.5), r + .6, y + .6)
                    p.lathe("pink_l", [(.55, 0), (.55, .3), (.36, .5), (.33, 3.4), (.55, 3.7), (.55, 4.0)], 9, at=q)
    # Two tall ones at the ends of the bowl.
    for s in (-1, 1):
        q = on(180 + s * 121, 18.6, 1.6)
        p.lathe("pink_l", [(1.3, 0), (1.3, .5), (.9, .9), (.8, 14.6), (1.3, 15.2), (1.4, 15.9)], 12, at=q)
        p.lathe("gold", [(.86, 13.4), (.98, 13.5), (.98, 14.0), (.86, 14.1)], 12, at=q)
    # The gate at the back, its sun, and who stands over it.
    z = -17.4
    for s in (-1, 1):
        p.lathe("w", [(1.0, 0), (1.0, .5), (.7, .8), (.65, 8.2), (1.0, 8.6), (1.0, 9.1)], 12, at=(s * 3.1, 2.4, z))
    p.box("w", (8.6, 1.0, 2.2), (0, 11.9, z), bevel=.12)
    p.box("navy_l", (5.0, 8.2, .4), (0, 6.6, z - .5), bevel=.05)
    p.lathe("gold", [(0, -.25), (1.7, -.25), (1.9, 0), (1.7, .25), (0, .25)], 20, at=(0, 14.6, z + .6), rot=(90, 0, 0))
    for i in range(12):
        a = math.tau * i / 12
        p.lathe("gold_l", [(.36, 0), (0, 1.15)], 4, at=(math.cos(a) * 1.95, 14.6 + math.sin(a) * 1.95, z + .6), rot=(0, 0, math.degrees(a) - 90))
    p.ball("wl", (.75, 1.25, .75), (0, 18.0, z), seg=10, rings=8)
    p.ball("wl", (.62, .62, .7), (0, 19.6, z + .25), seg=10, rings=8)
    p.lathe("wl", [(1.6, 0), (1.1, .4), (.5, .9)], 12, at=(0, 16.4, z))
    for s in (-1, 1):
        for k in range(5):
            a = .25 + k * .24
            ln = 3.9 - k * .42
            root = (s * .5, 18.3, z - .15)
            p.tube("wl", [root, (s * (.5 + ln * .5 * math.cos(a)), 18.3 + ln * .62 * math.sin(a) + .5, z - .3), (s * (.5 + ln * math.cos(a)), 18.3 + ln * math.sin(a), z - .3)], (.42, .1), 6, flat=.5)
    # What it all stands on.
    for i in range(20):
        a = 18.0 * i
        puffs.append((on(a, rng.uniform(13.5, 17), rng.uniform(-.6, .8)), (4.6, rng.uniform(2.0, 2.8), 4.6)))
    puffs.append(((0, -.6, 0), (15, 1.7, 15)))
    return [p, Cloud("Bowl", puffs, .85, 2)]
