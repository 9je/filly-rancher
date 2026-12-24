"""THE URSA MINOR (docs/SHOW_MOMENTS.md 1; game/world/ursa_bear.gd). A baby, as tall as the houses.

    nice -n 19 tools/bin/blender/blender -b -P tools/blender_props/build_ursa.py

Soft balls grown into one skin (as Cloudsdale's clouds are: props_cloud.py), thinned out, and a skeleton of
twenty-four bones with their weights worked out from how near each is. No clips in the file: the game puts every
paw where there is room for it (ursa_bear.gd), which no clip could know.

HER LOOKS ARE THE SHOW'S (season 1, "Boast Busters"; the pictures: mlp.fandom.com/wiki/Boast_Busters/Gallery): blue you
can see through with a glowing line round it, a white burst on her brow, orange eyes with a small red middle under
heavy black brows, a big black nose, shaggy cheeks and shoulders, ivory claws, fangs, a long thin tail with lights in
it. No cartoon stars: soft round lights, a few big ones on her haunch, as in a constellation.
With "major" after --: her mother, dark purple with a pink line: longer in the snout, saber teeth, yellow claws.

GODOT'S AXES here too: x right, y up, HER FRONT TOWARD +z, metres as she stands in the game.
Materials: m_ursa (the skin: shaders/ursa.gdshader), m_star (the stars on her and her brow), and flat ones for
eyes, nose, mouth and claws. Vertex colors on the skin: r how shut in it is (the creases), g how high up.
"""
import math
import os
import sys
import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MAJOR = "major" in sys.argv
OUT = os.path.join(ROOT, "game", "assets", "models", "ursa", "ursa_major.glb" if MAJOR else "ursa_minor.glb")
EYE, IRIS, NOSE, CLAW, LINE, BURST = ("f2d64a", "b0204a", "c23a86", "f0d768", "e07cf0", "55c4e8") if MAJOR else (
    "ffa53a", "e8301c", "10131c", "fff0cc", "7fd0ff", "ffffff")
bpy.ops.wm.read_factory_settings(use_empty=True)


def B(p):
    """Godot's axes to Blender's."""
    return Vector((p[0], -p[2], p[1]))


# bone: (parent, where it turns, where it points)
BONES = {
    "Root": (None, (0, 0, 0), (0, 1, 0)),
    "Hips": ("Root", (0, 5.0, -1.6), (0, 5.2, -3.6)),
    "Chest": ("Root", (0, 5.4, 0.2), (0, 5.8, 3.0)),
    "Neck": ("Chest", (0, 6.6, 3.1), (0, 7.4, 4.4)),
    "Head": ("Neck", (0, 7.5, 4.5), (0, 8.2, 7.0)),
    "Jaw": ("Head", (0, 6.75, 6.0), (0, 6.2, 8.3)),
    "Tail": ("Hips", (0, 5.9, -4.1), (0, 7.9, -7.6)),
}
for s, n in ((-1, "R"), (1, "L")):
    BONES["Ear" + n] = ("Head", (1.65 * s, 9.35, 5.4), (2.1 * s, 10.5, 5.3))
    BONES["Lid" + n] = ("Head", (1.0 * s, 8.3, 7.15), (1.0 * s, 8.3, 8.2))
    BONES["ArmA" + n] = ("Chest", (1.95 * s, 5.0, 2.5), (2.15 * s, 2.9, 2.2))
    BONES["ArmB" + n] = ("ArmA" + n, (2.15 * s, 2.9, 2.2), (2.15 * s, 0.95, 2.75))
    BONES["Hand" + n] = ("ArmB" + n, (2.15 * s, 0.95, 2.75), (2.15 * s, 0.5, 4.3))
    BONES["LegA" + n] = ("Hips", (1.95 * s, 4.6, -2.6), (2.15 * s, 2.7, -2.0))
    BONES["LegB" + n] = ("LegA" + n, (2.15 * s, 2.7, -2.0), (2.15 * s, 0.95, -2.75))
    BONES["Foot" + n] = ("LegB" + n, (2.15 * s, 0.95, -2.75), (2.15 * s, 0.5, -1.2))

balls = [  # middle, (rx, ry, rz)
    ((0, 5.6, 2.0), (3.0, 2.75, 2.6)), ((0, 5.25, 0.0), (3.45, 3.25, 3.0)), ((0, 5.5, -2.0), (3.35, 3.1, 2.9)),
    ((0, 6.8, 3.3), (2.35, 2.1, 2.0)), ((0, 8.05, 5.5), (2.15, 1.95, 2.0)), ((0, 7.0, 6.1), (2.0, 1.2, 1.6)),
    ((0, 7.35, 7.7), (1.08, 0.80, 1.35)), ((0, 7.5, 8.4), (0.86, 0.60, 0.75)),
    # The hump of her shoulders, and the tail.
    ((0, 7.0, 1.6), (2.2, 1.7, 2.0)),
    ((0, 5.95, -4.4), (0.62, 0.62, 0.62)), ((0, 6.15, -4.95), (0.46, 0.46, 0.5)), ((0, 6.45, -5.5), (0.42, 0.42, 0.5)),
    ((0, 6.8, -6.05), (0.40, 0.42, 0.48)), ((0, 7.2, -6.6), (0.38, 0.42, 0.46)), ((0, 7.65, -7.1), (0.36, 0.44, 0.42)),
    ((0, 8.05, -7.5), (0.34, 0.42, 0.38)),
]
for s in (-1, 1):
    balls += [
        ((1.62 * s, 9.75, 5.3), (0.74, 0.95, 0.40)),
        ((1.9 * s, 4.7, 2.45), (1.5, 1.7, 1.55)), ((2.1 * s, 3.1, 2.3), (1.22, 1.6, 1.3)), ((2.15 * s, 1.6, 2.6), (1.18, 1.3, 1.25)),
        ((2.15 * s, 0.78, 3.2), (1.38, 0.78, 1.62)),
        ((1.95 * s, 4.2, -2.4), (1.65, 1.8, 1.7)), ((2.1 * s, 2.7, -2.1), (1.3, 1.5, 1.35)), ((2.15 * s, 1.5, -2.5), (1.18, 1.2, 1.2)),
        ((2.15 * s, 0.75, -2.1), (1.38, 0.75, 1.62)),
    ]


def skin(name, bs, cell, smooth, tris):
    bm = bmesh.new()
    for c, r in bs:
        M = Matrix.Translation(B(c)) @ Matrix.Diagonal((r[0], r[2], r[1], 1.0))
        bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=16, radius=1.0, matrix=M)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    m = o.modifiers.new("skin", "REMESH")
    m.mode, m.voxel_size = "VOXEL", cell
    m = o.modifiers.new("soft", "SMOOTH")
    m.factor, m.iterations = 0.5, smooth
    dg = bpy.context.evaluated_depsgraph_get()
    n = len(o.evaluated_get(dg).data.polygons) * 2
    m = o.modifiers.new("thin", "DECIMATE")
    m.ratio = min(1.0, tris / n)
    m.use_symmetry, m.symmetry_axis = True, "X"
    out = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    o.modifiers.clear()
    o.data = out
    out.shade_smooth()
    return o


bear = skin("Bear", balls, 0.17, 9, 5200)
me = bear.data
n = len(me.vertices)
V = np.array([v.co for v in me.vertices])
N = np.array([v.normal for v in me.vertices])
P = np.stack([V[:, 0], V[:, 2], -V[:, 1]], 1)
Q = np.stack([N[:, 0], N[:, 2], -N[:, 1]], 1)
C = np.array([b[0] for b in balls], float)
R = np.array([b[1] for b in balls], float)


def inside(p):
    out = np.zeros(len(p), bool)
    for c, r in zip(C, R):
        out |= (((p - c) / r) ** 2).sum(1) < 1.0
    return out


rng = np.random.default_rng(4)
D = rng.normal(size=(26, 3))
D /= np.linalg.norm(D, axis=1)[:, None]
occ = np.zeros(n)
for d in D:
    s = np.sign((Q * d).sum(1))[:, None]
    for L in (0.7, 1.7):
        occ += inside(P + d * s * L + Q * 0.2)
ao = 1.0 - occ / (len(D) * 2)
a = me.color_attributes.new("Col", "BYTE_COLOR", "POINT")
col = np.ones(n * 4)
col[0::4] = np.clip(ao, 0, 1)
col[1::4] = np.clip(P[:, 1] / 10.6, 0, 1)
col[2::4] = 0.0
a.data.foreach_set("color", col)
me.color_attributes.active_color = a
me.color_attributes.render_color_index = 0


def mat(name, hexa, vc=False):
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        c = [int(hexa[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
        c = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*c, 1.0)
        b.inputs["Roughness"].default_value = 1.0
        if vc:
            v = m.node_tree.nodes.new("ShaderNodeVertexColor")
            v.layer_name = "Col"
            m.node_tree.links.new(v.outputs[0], b.inputs["Base Color"])
    return m


me.materials.clear()
me.materials.append(mat("m_ursa", "2f5fd0", True))

# --- the bones -----------------------------------------------------------------------------------
arm = bpy.data.armatures.new("Bones")
rig = bpy.data.objects.new("Ursa", arm)
bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
for name, (par, h, t) in BONES.items():
    e = arm.edit_bones.new(name)
    e.head, e.tail = B(h), B(t)
    if par:
        e.parent = arm.edit_bones[par]
bpy.ops.object.mode_set(mode="OBJECT")

# How far each point is from each bone's line, less how thick she is there.
THICK = {"Hips": 2.5, "Chest": 2.6, "Neck": 1.6, "Head": 2.2, "Jaw": 0.0, "Tail": 0.7, "Ear": 0.6, "ArmA": 1.25, "ArmB": 1.1, "Hand": 1.0, "LegA": 1.35, "LegB": 1.1, "Foot": 1.0}
use = [b for b in BONES if b not in ("Root", "LidL", "LidR", "Jaw")]
W = np.zeros((n, len(use)))
for k, b in enumerate(use):
    _, h, t = BONES[b]
    h, t = np.array(h, float), np.array(t, float)
    if b == "Hips":
        h = np.array((0, 5.2, -0.6))
    d = t - h
    u = np.clip(((P - h) @ d) / (d @ d), 0, 1)
    r = np.linalg.norm(P - h - u[:, None] * d, axis=1) - THICK[b.rstrip("LR") if b[:-1] in THICK and b not in THICK else b]
    W[:, k] = np.exp(-np.maximum(r, -0.6) * (4.4 if b[:3] in ('Arm', 'Leg') else 2.6))
    if b[-1] in "LR" and b not in ("Tail",) and b[:-1] in THICK:
        side = 1 if b[-1] == "L" else -1
        W[:, k] *= np.clip(0.5 + P[:, 0] * side * 1.2, 0, 1)
# The head keeps itself to itself; so does an ear.
hz = np.clip((P[:, 2] - 4.2) / 1.2, 0, 1) * np.clip((P[:, 1] - 5.6) / 0.8, 0, 1)
for k, b in enumerate(use):
    if b not in ("Head", "Neck", "EarL", "EarR"):
        W[:, k] *= 1 - hz
    if b.startswith("Ear"):
        W[:, k] *= np.clip((P[:, 1] - 9.0) / 0.7, 0, 1)
    if b.startswith(("ArmB", "Hand", "LegB", "Foot")):
        W[:, k] *= np.clip((4.4 - P[:, 1]) / 1.0, 0, 1)
W[W < 0.02 * W.max(1)[:, None]] = 0
order = np.argsort(-W, 1)
for i in range(n):
    W[i, order[i, 4:]] = 0
W /= np.maximum(W.sum(1), 1e-9)[:, None]
for k, b in enumerate(use):
    g = bear.vertex_groups.new(name=b)
    for i in np.nonzero(W[:, k])[0]:
        g.add([int(i)], float(W[i, k]), "REPLACE")

# --- what is on her ------------------------------------------------------------------------------
parts = []


def part(name, bone, key, hexa, verts, faces, smooth=True):
    m = bpy.data.meshes.new(name)
    m.from_pydata([B(v) for v in verts], [], faces)
    bm = bmesh.new()
    bm.from_mesh(m)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(m)
    bm.free()
    if smooth:
        m.shade_smooth()
    m.materials.append(mat(key, hexa))
    if key.startswith("m_ursa"):
        a = m.color_attributes.new("Col", "BYTE_COLOR", "POINT")
        a.data.foreach_set("color", [x for v in verts for x in (0.95, min(max(v[1] / 10.6, 0), 1), 0.0, 1.0)])
        m.color_attributes.active_color = a
    o = bpy.data.objects.new(name, m)
    bpy.context.scene.collection.objects.link(o)
    o.vertex_groups.new(name=bone).add(list(range(len(verts))), 1.0, "REPLACE")
    parts.append(o)
    return o


def ball(name, bone, key, hexa, c, r, seg=16, rings=9, half=None, rot=None):
    vs, fs = [], []
    top = rings if half is None else half
    for j in range(top + 1):
        th = math.pi * j / rings
        for i in range(seg):
            ph = 2 * math.pi * i / seg
            v = Vector((math.sin(th) * math.cos(ph) * r[0], math.cos(th) * r[1], math.sin(th) * math.sin(ph) * r[2]))
            if rot is not None:
                v = rot @ v
            vs.append((c[0] + v.x, c[1] + v.y, c[2] + v.z))
    for j in range(top):
        for i in range(seg):
            k = (i + 1) % seg
            fs.append((j * seg + i, j * seg + k, (j + 1) * seg + k, (j + 1) * seg + i))
    return part(name, bone, key, hexa, vs, fs)


def star(name, bone, at, out, size, points=5, inner=0.46, up=(0, 1, 0), thick=0.05):
    """A flat star on the skin where the line from `at` along `out` leaves her."""
    o = Vector(out).normalized()
    hit = tree.ray_cast(B(Vector(at) + o * 6.0), B(-o))
    p = hit[0]
    nrm = hit[1]
    p = Vector((p.x, p.z, -p.y))
    nn = Vector((nrm.x, nrm.z, -nrm.y)).normalized()
    if nn.dot(o) < 0:
        nn = -nn
    x = Vector(up).cross(nn).normalized()
    y = nn.cross(x)
    vs = [tuple(p + nn * (0.10 + thick * size))]
    for i in range(points * 2):
        r = size * (1.0 if i % 2 == 0 else inner)
        an = math.pi * i / points
        q = p + x * math.sin(an) * r + y * math.cos(an) * r
        # It lies down on her, point by point.
        h = tree.ray_cast(B(q + nn * 2.0), B(-nn))
        if h[0] is not None:
            q = Vector((h[0].x, h[0].z, -h[0].y))
        vs.append(tuple(q + nn * 0.035))
    fs = [(0, 1 + i, 1 + (i + 1) % (points * 2)) for i in range(points * 2)]
    return part(name, bone, "m_burst" if name == "StarBrow" else "m_star", BURST if name == "StarBrow" else LINE, vs, fs, False)


from mathutils.bvhtree import BVHTree  # noqa: E402
tree = BVHTree.FromPolygons([v.co.copy() for v in me.vertices], [tuple(p.vertices) for p in me.polygons])



def spike(name, bone, key, hexa, root, tip, wide, thick=None, bend=(0, 0, 0), seg=7, rows=4):
    """A horn of something from `root` to `tip`: a claw, a tooth, a lock of fur (`thick` less than `wide`)."""
    a, b = Vector(root), Vector(tip)
    along = (b - a)
    out = Vector((a.x, a.y - 6.5, a.z - 3.0)) if thick else Vector((0, 0, 1))
    x = along.cross(out)
    if x.length < 1e-3:
        x = along.cross(Vector((0, 1, 0.01)))
    x.normalize()
    y = along.cross(x).normalized()
    t2 = thick or wide
    vs, fs = [], []
    for j in range(rows):
        u = j / rows
        w = (1 - u) ** 0.75
        c = a + along * u + Vector(bend) * math.sin(math.pi * u * 0.9)
        for i in range(seg):
            an = math.tau * i / seg
            vs.append(tuple(c + x * math.cos(an) * wide * w + y * math.sin(an) * t2 * w))
    vs.append(tuple(b))
    for j in range(rows - 1):
        for i in range(seg):
            k = (i + 1) % seg
            fs.append((j * seg + i, j * seg + k, (j + 1) * seg + k, (j + 1) * seg + i))
    top = (rows - 1) * seg
    for i in range(seg):
        fs.append((top + i, top + (i + 1) % seg, len(vs) - 1))
    return part(name, bone, key, hexa, vs, fs)


def skin_at(p, out):
    """Where the line from `p` along `out` leaves her."""
    o = Vector(out).normalized()
    h = tree.ray_cast(B(Vector(p) + o * 6.0), B(-o))[0]
    return Vector((h.x, h.z, -h.y)) if h is not None else Vector(p)


def fur(bone, p, out, way, long, wide):
    """A lock of her coat, lying the way `way` goes."""
    a = skin_at(p, out)
    o = Vector(out).normalized()
    w = Vector(way).normalized()
    # (Its own surface of the same skin: the line round her runs round it too.)
    spike("Fur", bone, "m_ursa_fur", "2f5fd0", a - o * 0.30 - w * 0.35, a + w * long * 0.86 + o * long * 0.16, wide * 1.5, wide * 0.62, bend=o * 0.16)


def light(bone, p, out, size):
    """One of the stars she is made of: round, soft."""
    star("Light", bone, p, out, size, 7, 1.0, thick=0.02)


for s, k in ((-1, "R"), (1, "L")):
    look = Matrix.Rotation(math.radians(13) * s, 3, "Y")
    e = Vector((0.98 * s, 8.3, 7.12))
    ball("Eye" + k, "Head", "m_eye", EYE, e, (0.56, 0.52, 0.36), 28, 14, rot=look)
    ball("Ink" + k, "Head", "m_dark", "10131c", e - look @ Vector((0, 0, 0.07)), (0.64, 0.60, 0.36), 28, 14, rot=look)
    ball("Pupil" + k, "Head", "m_red", IRIS, e + look @ Vector((-0.12 * s, 0.02, 0.28)), (0.17, 0.18, 0.10), 10, 6, rot=look)
    # The lid turns about the eye's own middle: at rest it is up, inside her brow, and her brow is on its edge.
    ball("Lid" + k, "Lid" + k, "m_lid", "3a6ee0" if not MAJOR else "5c2f86", e, (0.67, 0.64, 0.50), 16, 12, 6, rot=look @ Matrix.Rotation(math.radians(-58), 3, "X"))
    brow = []
    for t, y, z, w in ((-0.74, 0.18, 0.30, 0.12), (-0.40, 0.34, 0.36, 0.23), (0.0, 0.52, 0.30, 0.25), (0.40, 0.70, 0.16, 0.20), (0.82, 0.90, -0.12, 0.07)):
        brow.append((e + look @ Vector((t * s, y, z)), w))
    vs, fs = [], []
    for c, w in brow:
        for i in range(8):
            an = math.tau * i / 8
            vs.append(tuple(c + look @ Vector((0, math.cos(an) * w, math.sin(an) * w * 0.62))))
    for j in range(len(brow) - 1):
        for i in range(8):
            fs.append((j * 8 + i, j * 8 + (i + 1) % 8, (j + 1) * 8 + (i + 1) % 8, (j + 1) * 8 + i))
    fs += [tuple(range(8)), tuple(range(len(vs) - 8, len(vs)))]
    part("Brow" + k, "Lid" + k, "m_dark", "10131c", vs, fs)
    for c in (-0.78, -0.26, 0.26, 0.78):
        x = 2.15 * s + c
        far = 0.16 * abs(c)
        spike("Claw", "Hand" + k, "m_claw", CLAW, (x, 0.52, 4.42 - far), (x, 0.06, 5.45 - far), 0.19, bend=(0, 0.22, 0))
        spike("Claw", "Foot" + k, "m_claw", CLAW, (x, 0.48, -0.86 - far), (x, 0.06, 0.02 - far), 0.18, bend=(0, 0.18, 0))
    # The inside of an ear.
    ball("EarIn" + k, "Ear" + k, "m_in", "2447a8" if not MAJOR else "3c1d5c", (1.63 * s, 9.78, 5.58), (0.42, 0.58, 0.16), 12, 7)
    # Her shaggy cheeks, down and out; the crown; her elbows and shoulders.
    for y, z, up, L in ((8.5, 5.0, -0.15, 0.85), (8.0, 5.2, -0.4, 1.05), (7.5, 5.4, -0.6, 1.15), (7.0, 5.6, -0.85, 1.1), (6.5, 5.9, -1.2, 0.9)):
        fur("Head", (0, y, z), (s, 0.0 if y > 7 else -0.45, -0.05), (s * 0.75, up, -0.45), L, 0.36)
    fur("Head", (0.5 * s, 9.2, 4.6), (0.35 * s, 1, -0.3), (0.3 * s, 0.7, -0.8), 0.7, 0.26)
    for y, z, L in ((7.4, 1.9, 1.0), (6.7, 2.4, 1.1), (5.9, 2.9, 1.0)):
        fur("Chest", (0, y, z), (s, 0.15, 0.1), (s * 0.55, -0.7, -0.5), L, 0.40)
    fur("ArmA" + k, (2.1 * s, 3.3, 2.2), (0.75 * s, 0, -1), (0.4 * s, -0.7, -0.8), 0.95, 0.34)
    fur("LegA" + k, (2.0 * s, 3.4, -2.6), (0.6 * s, 0, -1), (0.4 * s, -0.8, -0.7), 0.95, 0.36)
    # The big lights: down her haunch, one at the shoulder.
    for p, o, z in (((0, 6.0, -2.9), (s, 0.55, -0.2), 0.20), ((0, 5.3, -1.7), (s, 0.35, 0), 0.24), ((0, 5.0, -3.0), (s, 0.1, -0.3), 0.16), ((0, 6.3, -0.9), (s, 0.7, 0), 0.15)):
        light("Hips", p, o, z)
    light("Chest", (0, 6.6, 1.4), (s, 0.6, 0), 0.2)
    light("ArmA" + k, (1.9 * s, 4.7, 2.4), (s, 0.2, 0.3), 0.17)
    light("Tail", (0, 6.45, -5.5), (s, 0.2, 0), 0.15)
    light("Tail", (0, 7.2, -6.6), (s, 0.2, 0), 0.15)
    light("Tail", (0, 7.95, -7.4), (s, 0.2, 0), 0.13)
fur("Head", (0, 9.6, 5.0), (0, 1, -0.2), (0, 0.8, -0.7), 0.8, 0.28)
fur("Neck", (0, 6.0, 4.4), (0, -0.7, 1), (0, -0.9, 0.35), 1.0, 0.42)
ball("Nose", "Head", "m_nose", NOSE, (0, 7.92, 8.98), (0.60, 0.36, 0.36), 16, 9)
star("StarBrow", "Head", (0, 8.9, 5.8), (0, 0.42, 1), 0.88, 8, 0.36)
# The mouth: dark inside a jaw that drops, and her teeth.
ball("Jaw", "Jaw", "m_ursa_plain", "2f5fd0", (0, 6.62, 7.35), (0.96, 0.40, 1.30), 16, 9)
ball("Mouth", "Jaw", "m_mouth", "a80f52", (0, 6.82, 7.5), (0.78, 0.26, 1.12), 14, 7)
ball("Tongue", "Jaw", "m_tongue", "ff7a26", (0, 6.96, 7.5), (0.44, 0.18, 0.86), 12, 6)
long = 2.3 if MAJOR else 1.0
for s in (-1, 1):
    spike("Tooth", "Head", "m_tooth", "ffffff" if not MAJOR else CLAW, (0.56 * s, 7.02, 8.42), (0.58 * s, 7.02 - 0.66 * long, 8.56), 0.17 * (1.3 if MAJOR else 1))
    spike("Tooth", "Head", "m_tooth", "ffffff" if not MAJOR else CLAW, (0.80 * s, 6.98, 7.6), (0.80 * s, 6.55, 7.66), 0.14)
    spike("Tooth", "Jaw", "m_tooth", "ffffff" if not MAJOR else CLAW, (0.52 * s, 6.72, 8.28), (0.54 * s, 7.16, 8.40), 0.13)
    spike("Tooth", "Jaw", "m_tooth", "ffffff" if not MAJOR else CLAW, (0.72 * s, 6.74, 7.5), (0.74 * s, 7.10, 7.54), 0.12)

bpy.ops.object.select_all(action="DESELECT")
for o in parts + [bear]:
    o.select_set(True)
bpy.context.view_layer.objects.active = bear
bpy.ops.object.join()
bear.parent = rig
m = bear.modifiers.new("Ursa", "ARMATURE")
m.object = rig
tri = sum(len(p.vertices) - 2 for p in bear.data.polygons)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_apply=False, export_animations=False,
                          export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_skins=True)
print("URSA_OK %d tris %d bones %d materials" % (tri, len(BONES), len(bear.data.materials)))
