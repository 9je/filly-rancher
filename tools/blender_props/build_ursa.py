"""THE URSA MINOR (docs/SHOW_MOMENTS.md 1; game/world/ursa_bear.gd). A baby, as tall as the houses.

    nice -n 19 tools/bin/blender/blender -b -P tools/blender_props/build_ursa.py

Soft balls grown into one skin (as Cloudsdale's clouds are: props_cloud.py), thinned out, and a skeleton of
twenty-four bones with their weights worked out from how near each is. No clips in the file: the game puts every
paw where there is room for it (ursa_bear.gd), which no clip could know.

GODOT'S AXES here too: x right, y up, HER FRONT TOWARD +z, metres as she stands in the game.
Materials: m_ursa (the skin: shaders/ursa.gdshader), m_star (the stars on her and her brow), and flat ones for
eyes, nose, mouth and claws. Vertex colors on the skin: r how shut in it is (the creases), g how high up.
"""
import math
import os
import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "game", "assets", "models", "ursa", "ursa_minor.glb")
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
    "Tail": ("Hips", (0, 5.9, -4.1), (0, 6.4, -5.4)),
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
    ((0, 5.5, 2.0), (2.75, 2.55, 2.5)), ((0, 4.95, 0.1), (3.05, 2.65, 2.8)), ((0, 5.2, -2.1), (2.85, 2.6, 2.6)),
    ((0, 6.7, 3.6), (1.95, 1.8, 1.7)), ((0, 8.0, 5.6), (2.5, 2.2, 2.15)), ((0, 7.1, 6.5), (1.75, 1.3, 1.6)),
    ((0, 7.3, 7.7), (1.12, 0.85, 1.05)), ((0, 5.95, -4.6), (0.75, 0.75, 0.75)),
]
for s in (-1, 1):
    balls += [
        ((1.65 * s, 9.75, 5.3), (0.82, 0.9, 0.42)),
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
me.materials.append(mat("m_ursa", "4a3fa8", True))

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
    return part(name, bone, "m_star", "fff6d8", vs, fs, False)


from mathutils.bvhtree import BVHTree  # noqa: E402
tree = BVHTree.FromPolygons([v.co.copy() for v in me.vertices], [tuple(p.vertices) for p in me.polygons])

for s, k in ((-1, "R"), (1, "L")):
    look = Matrix.Rotation(math.radians(9) * s, 3, "Y")
    e = Vector((1.0 * s, 8.3, 7.15))
    ball("Eye" + k, "Head", "m_eye", "fff7dc", e, (0.60, 0.70, 0.42), rot=look)
    ball("Pupil" + k, "Head", "m_dark", "241a4e", e + look @ Vector((-0.08 * s, -0.04, 0.27)), (0.36, 0.47, 0.2), rot=look)
    ball("Glint" + k, "Head", "m_star", "fff6d8", e + look @ Vector((0.07, 0.17, 0.46)), (0.12, 0.13, 0.05), 8, 5, rot=look)
    # The lid turns about the eye's own middle: at rest it is up, inside her brow.
    ball("Lid" + k, "Lid" + k, "m_lid", "5a4bbd", e, (0.69, 0.80, 0.56), 16, 12, 6, rot=look @ Matrix.Rotation(math.radians(-62), 3, "X"))
    for c in (-0.62, 0.0, 0.62):
        ball("Claw", "Hand" + k, "m_claw", "cfc6ff", (2.15 * s + c, 0.42, 4.62 - 0.12 * abs(c)), (0.17, 0.2, 0.4), 8, 5)
        ball("Claw", "Foot" + k, "m_claw", "cfc6ff", (2.15 * s + c, 0.40, -0.66 - 0.12 * abs(c)), (0.16, 0.18, 0.34), 8, 5)
    # The inside of an ear.
    ball("EarIn" + k, "Ear" + k, "m_in", "8d6fe0", (1.67 * s, 9.78, 5.62), (0.48, 0.55, 0.18), 12, 7)
    star("StarArm" + k, "ArmA" + k, (1.6 * s, 4.9, 2.4), (s, 0.25, 0.2), 0.62)
    star("StarLeg" + k, "LegA" + k, (1.6 * s, 4.3, -2.4), (s, 0.15, -0.1), 0.7)
    star("StarHand" + k, "Hand" + k, (2.15 * s, 0.9, 3.2), (0, 1, 0.9), 0.34, 4, 0.34)
    star("StarSide" + k, "Chest", (0, 5.4, 0.1), (s, 0.45, 0), 0.4, 4, 0.34)
ball("Nose", "Head", "m_dark", "241a4e", (0, 7.72, 8.62), (0.44, 0.31, 0.26), 14, 8)
star("StarBrow", "Head", (0, 8.9, 5.8), (0, 0.42, 1), 0.86, 5, 0.44)
star("StarBack", "Hips", (0, 5.2, -1.6), (0.1, 1, 0), 0.75)
star("StarBelly", "Chest", (0, 5.0, 0.6), (0.0, -1, 0.1), 0.95, up=(0, 0, 1))
star("StarTail", "Tail", (0, 5.95, -4.6), (0, 0.8, -1), 0.3, 4, 0.34)
# The mouth: dark inside a jaw that drops, and two milk teeth.
ball("Jaw", "Jaw", "m_ursa_plain", "5548b4", (0, 6.62, 7.25), (0.92, 0.42, 1.12), 16, 9)
ball("Mouth", "Jaw", "m_mouth", "6d1f5c", (0, 6.86, 7.42), (0.72, 0.26, 0.92), 14, 7)
ball("Tongue", "Jaw", "m_tongue", "ff8fb8", (0, 7.0, 7.5), (0.42, 0.18, 0.66), 12, 6)
for s in (-1, 1):
    ball("Tooth", "Head", "m_claw", "cfc6ff", (0.36 * s, 6.78, 8.32), (0.15, 0.27, 0.12), 8, 5)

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
