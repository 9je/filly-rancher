"""Model the game's little animals (and the chicken coop) in Blender and export each as .glb.

    tools/bin/blender/blender -b -P tools/blender_props/build_critters.py -- [--only a,b] [--out DIR]

Playtest 2026-12-20, G11 (owner): "chickens ... were literally 2 spheres and 2 rectangles",
"those bird models are rudimentary", "the bunny was a terrible model". These replace the
runtime-primitive critters in game/encounters/critters.gd and game/char_games/caramel.gd.

THE LOOK: the show's toon animals. Soft fused shapes (metaballs, so a head grows out of a body
instead of a ball sitting on a ball), big dark oval eyes with a white glint, flat colours the
game's toon shader bands (game/systems/toon_styler.gd), no textures.

THE RIG IS THE NODE TREE. Every moving part is its own top-level object with its origin at
its pivot and NO rest rotation, so game code can set rotation absolutely and zero means rest:
  chicken: Body, Head (neck pivot), Tail, WingL, WingR (shoulders), LegL, LegR (hips)
  bird:    Body, Head (neck pivot), Tail (rump pivot), WingL, WingR (shoulders)
  bunny:   Body, Head (neck pivot; LidsHalf, LidsShut under it, hidden in game), EarL, EarR (ear roots), FootR (heel)
Every critter faces Blender +Y (Godot -Z) with its feet at the origin.

Colour roles are material names (m_<role>); critters.gd retints m_body / m_belly / m_wing /
m_tail per instance (a blue bird, a yellow bird, a brown hen).

Scale: 1 unit = 1 m. A pony stands about 1.3 m at the withers in game.
"""
import argparse
import math
import os
import sys

import bpy
import bmesh
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ap = argparse.ArgumentParser()
ap.add_argument("--only", default="")
ap.add_argument("--out", default=os.path.join(ROOT, "game", "assets", "models"))
args = ap.parse_args(argv)

# Linear colours (what a glTF base colour is).
PALETTE = {
    "body": (0.92, 0.88, 0.8), "belly": (1.0, 0.97, 0.9), "wing": (0.78, 0.7, 0.58),
    "tail": (0.84, 0.76, 0.62),
    "comb": (0.85, 0.06, 0.06), "beak": (1.0, 0.62, 0.08), "leg": (1.0, 0.55, 0.08),
    "eye": (0.02, 0.02, 0.05), "glint": (1.0, 1.0, 1.0),
    "fur": (0.92, 0.92, 0.95), "fur_shade": (0.9, 0.9, 0.95), "pink": (1.0, 0.5, 0.62),
    "nose": (1.0, 0.36, 0.5), "iris": (0.03, 0.26, 0.34), "fur_tip": (0.42, 0.36, 0.36), "tooth": (1.0, 1.0, 1.0),
    # The coop.
    "coop_red": (0.62, 0.1, 0.07), "coop_red_dark": (0.42, 0.06, 0.05), "trim": (0.95, 0.93, 0.86),
    "roof": (0.36, 0.22, 0.14), "roof_dark": (0.24, 0.14, 0.09), "wood": (0.55, 0.34, 0.18),
    "straw": (0.93, 0.74, 0.3), "straw_dark": (0.74, 0.52, 0.18), "stone": (0.6, 0.58, 0.55),
    "dark": (0.05, 0.03, 0.03), "egg": (0.98, 0.9, 0.78),
    # The butterfly.
    "fly_wing": (1.0, 0.45, 0.7), "fly_edge": (0.08, 0.04, 0.1), "fly_spot": (1.0, 1.0, 1.0),
    "fly_body": (0.1, 0.06, 0.08),
    # Octavia's cello and bow.
    "cello_wood": (0.5, 0.17, 0.035), "cello_rim": (0.3, 0.08, 0.02), "ebony": (0.03, 0.025, 0.025),
    "maple": (0.85, 0.62, 0.32), "string": (0.85, 0.85, 0.8), "bow_hair": (0.95, 0.93, 0.85),
    "silver": (0.75, 0.75, 0.78),
    # The Company cart: unpainted grey-brown boards, dark iron.
    "cart_wood": (0.28, 0.2, 0.16), "cart_wood_dark": (0.2, 0.14, 0.11), "cart_iron": (0.16, 0.16, 0.18),
}

BUILDERS = {}


def prop(name):
    def wrap(fn):
        BUILDERS[name] = fn
        return fn
    return wrap


# --- helpers -----------------------------------------------------------------------------

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(key):
    name = "m_" + key
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        c = PALETTE[key]
        m.use_nodes = True
        bsdf = m.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (c[0], c[1], c[2], 1.0)
        bsdf.inputs["Roughness"].default_value = 1.0
        m.diffuse_color = (c[0], c[1], c[2], 1.0)
    return m


def activate(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def paint(o, key):
    o.data.materials.clear()
    o.data.materials.append(mat(key))
    return o


def smooth(o):
    activate(o)
    bpy.ops.object.shade_smooth()
    return o


_META_N = 0


def meta(name, elems, color, res=0.012, faces=1400, zones=None):
    """A soft fused form: `elems` are (co, radius) or (co, radius, (sx, sy, sz)) or with a
    fourth item, a rotation (Euler radians) for an ellipsoid. Converted to a mesh."""
    # Every metaball gets a unique family name: Blender fuses metaball objects whose names
    # share a stem ("inner", "inner.001") and polygonizes them only through the first.
    global _META_N
    _META_N += 1
    mb = bpy.data.metaballs.new("mb%d" % _META_N)
    mb.resolution = res
    mb.render_resolution = res
    mb.threshold = 0.6
    ob = bpy.data.objects.new("mb%d" % _META_N, mb)
    bpy.context.collection.objects.link(ob)
    for e in elems:
        co, r = e[0], e[1]
        el = mb.elements.new()
        el.co = co
        # A lone element's surface sits at 0.575 of its radius (threshold 0.6, stiffness 2):
        # scaled, so `r` is the radius you see (a little more where two fuse).
        el.radius = r / 0.575
        if len(e) > 2 and e[2] is not None:
            el.type = "ELLIPSOID"
            el.size_x, el.size_y, el.size_z = e[2]
        if len(e) > 3:
            from mathutils import Euler
            el.rotation = Euler(e[3]).to_quaternion()
    activate(ob)
    bpy.ops.object.convert(target="MESH")
    o = bpy.context.active_object
    o.name = name
    paint(o, color)
    # Colour zones on the fine mesh, before the collapse, so a breast's edge stays a curve
    # rather than the sawtooth of big decimated triangles.
    if zones is not None:
        zone(o, zones[0], zones[1])
    # Down to a game budget: a fine polygonize keeps the curves true, the collapse keeps the
    # count low (ten bunnies on screen at once in Fluttershy's visit).
    if len(o.data.polygons) > faces:
        activate(o)
        m = o.modifiers.new("dec", "DECIMATE")
        m.ratio = faces / len(o.data.polygons)
        bpy.ops.object.modifier_apply(modifier=m.name)
    smooth(o)
    return o


def ball(name, r, loc, color, scale=(1, 1, 1), rot=(0, 0, 0), subdiv=3):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=int(12 * subdiv), ring_count=int(6 * subdiv), radius=r, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    paint(o, color)
    return smooth(o)


def box(name, size, loc, color, bevel=0.01, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    paint(o, color)
    if bevel > 0.0:
        m = o.modifiers.new("bevel", "BEVEL")
        m.width = bevel
        m.segments = 2
        m.limit_method = "ANGLE"
        activate(o)
        bpy.ops.object.modifier_apply(modifier=m.name)
    return o


def cone(name, r1, r2, h, loc, color, rot=(0, 0, 0), verts=16):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=h, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    paint(o, color)
    return smooth(o)


def rod(name, a, b, r, color, verts=10, r2=None):
    """A tapered rod from a to b."""
    a, b = Vector(a), Vector(b)
    d = b - a
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r if r2 is None else r2, depth=d.length,
                                    location=(a + b) * 0.5)
    o = bpy.context.active_object
    o.name = name
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    paint(o, color)
    return smooth(o)


def oriented(o, normal, up=(0, 0, 1)):
    """Turn `o` (built around its own origin, its face along local +Y) to face `normal`."""
    n = Vector(normal).normalized()
    x = n.cross(Vector(up))
    if x.length < 1e-4:
        x = Vector((1, 0, 0))
    x.normalize()
    z = x.cross(n).normalized()
    m = Matrix((x, n, z)).transposed().to_4x4()
    o.matrix_world = Matrix.Translation(o.location) @ m
    activate(o)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    return o


def on_surface(surf, centre, direction):
    """Where a ray out from `centre` along `direction` leaves the mesh `surf` (at the origin,
    no transform), and the surface normal there."""
    d = Vector(direction).normalized()
    start = Vector(centre) + d * 1.0
    ok, loc, nrm, _ = surf.ray_cast(start, -d)
    if not ok:
        raise RuntimeError("no surface along %s" % (tuple(direction),))
    return loc, nrm.normalized()


def eye(name, surf, centre, direction, w, h, iris=None, glint=True, depth=0.35):
    """THE SHOW'S CRITTER EYE: a tall dark oval set into the face, a white glint up and to the
    outside. A ray from `centre` along `direction` finds the spot on the head mesh `surf`; the
    eye sits on it, facing out along the surface there (half its own depth sunk in).
    Returns the parts."""
    hit, nrm = on_surface(surf, centre, direction)
    # Between the surface normal and the look direction: on a cheek bulge the normal alone
    # turns the eye sideways.
    n = (nrm + Vector(direction).normalized()).normalized()
    at = hit - n * (w * depth * 0.25)
    parts = []
    e = ball(name, 1.0, at, iris or "eye", scale=(w, w * depth, h), subdiv=1.5)
    parts.append(oriented(e, n))
    if iris is not None:
        # A dark pupil on a coloured iris, a little forward of it.
        p = ball(name + "_pupil", 1.0, at + n * (w * depth * 0.45), "eye", scale=(w * 0.74, w * depth * 0.6, h * 0.76), subdiv=1.5)
        parts.append(oriented(p, n))
    if glint:
        side = n.cross(Vector((0, 0, 1)))
        side = side.normalized() if side.length > 1e-4 else Vector((1, 0, 0))
        if side.dot(n) < 0:
            side = -side
        # Up and toward the outer side of the face.
        outer = side if side.x * n.x >= 0 else -side
        g = ball(name + "_glint", 1.0, at + n * (w * depth * 0.62) + Vector((0, 0, h * 0.42)) + outer * (w * 0.3),
                 "glint", scale=(w * 0.32, w * depth * 0.4, w * 0.36), subdiv=1)
        parts.append(oriented(g, n))
    return parts


def gable(name, half, z0, z1, y, thick, color):
    """A triangular gable end: base from -half to half at height z0, apex at z1."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    vs = []
    for dy in (-thick / 2, thick / 2):
        vs.append([bm.verts.new((-half, y + dy, z0)), bm.verts.new((half, y + dy, z0)), bm.verts.new((0, y + dy, z1))])
    bm.faces.new(vs[0][::-1])
    bm.faces.new(vs[1])
    for i in range(3):
        j = (i + 1) % 3
        bm.faces.new((vs[0][i], vs[0][j], vs[1][j], vs[1][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return paint(o, color)


def join(objs, name):
    objs = [o for o in objs if o is not None]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    # Bake every part's own transform first, so the joined object sits at the origin with
    # no rotation (pivot() and the rig rely on that).
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(objs) > 1:
        bpy.ops.object.join()
    o = bpy.context.active_object
    o.name = name
    o.data.name = name
    return o


def place(o, rot, loc):
    """Turn a part built round the origin about its own centre, then move it to `loc`."""
    o.rotation_euler = rot
    activate(o)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    o.location = loc
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)
    return o


def pivot(o, at):
    """Move the object's origin to `at` without moving its mesh (the rig pivot)."""
    at = Vector(at)
    o.data.transform(Matrix.Translation(-(at - o.location)))
    o.location = at
    return o


def zone(o, keys, pick):
    """Re-colour faces: `pick(centre, normal)` returns a key from `keys` or None (keep)."""
    for k in keys:
        if o.data.materials.find("m_" + k) < 0:
            o.data.materials.append(mat(k))
    idx = {k: o.data.materials.find("m_" + k) for k in keys}
    mw = o.matrix_world
    for f in o.data.polygons:
        c = mw @ f.center
        n = (mw.to_3x3() @ f.normal).normalized()
        k = pick(c, n)
        if k is not None:
            f.material_index = idx[k]


def mirror_x(o, name):
    """A copy of `o` mirrored across x (its pivot mirrored too)."""
    c = o.copy()
    c.data = o.data.copy()
    bpy.context.collection.objects.link(c)
    c.name = name
    c.data.transform(Matrix.Scale(-1, 4, (1, 0, 0)))
    c.data.flip_normals()
    c.location = (-o.location.x, o.location.y, o.location.z)
    return c


def bend(o, angle, axis="X", origin=None):
    """Curl a mesh (a feather, an ear) along its length."""
    m = o.modifiers.new("bend", "SIMPLE_DEFORM")
    m.deform_method = "BEND"
    m.angle = angle
    m.deform_axis = axis
    activate(o)
    bpy.ops.object.modifier_apply(modifier=m.name)
    return o


def feather(name, root, length, width, color, yaw=0.0, pitch=0.0, curl=0.5, thick=0.35):
    """One rounded feather blade from `root`, pointing along +Z then turned: pitch tips it
    back (toward -Y), yaw fans it sideways. Curled toward -Y."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=1.0)
    o = bpy.context.active_object
    o.name = name
    o.scale = (width, width * thick, length * 0.5)
    bpy.ops.object.transform_apply(scale=True)
    # Fatter toward the tip, the way a tail feather is.
    for v in o.data.vertices:
        t = (v.co.z / (length * 0.5) + 1.0) * 0.5
        v.co.x *= 0.55 + 0.6 * t
        v.co.z += length * 0.5
    paint(o, color)
    smooth(o)
    if curl:
        bend(o, curl, axis="X")
    o.rotation_euler = (pitch, 0.0, yaw)
    o.location = root
    activate(o)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    return o


def export(name, keep_names=True):
    os.makedirs(args.out, exist_ok=True)
    # No stray rest rotation anywhere: game code drives these absolutely.
    for o in bpy.context.scene.objects:
        if o.type == "MESH" and o.parent is None:
            activate(o)
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    path = os.path.join(args.out, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True,
                              export_yup=True, export_materials="EXPORT", export_texcoords=False)
    faces = sum(len(o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH")
    names = ",".join(sorted(o.name for o in bpy.context.scene.objects))
    for o in bpy.context.scene.objects:
        if o.type == "MESH":
            ws = [o.matrix_world @ v.co for v in o.data.vertices]
            print("  DIM %s x[%.3f,%.3f] y[%.3f,%.3f] z[%.3f,%.3f] faces=%d" % (o.name, min(w.x for w in ws), max(w.x for w in ws),
                  min(w.y for w in ws), max(w.y for w in ws), min(w.z for w in ws), max(w.z for w in ws), len(o.data.polygons)))
    print("PROP_OK %s faces=%d nodes=%s -> %s" % (name, faces, names, path))


# --- the chicken ---------------------------------------------------------------------------

@prop("critter_chicken")
def chicken():
    """A plump show hen: a round breast, a back that rises into an upright fan of tail
    feathers, a separate head on a short neck with a three-lobed red comb, a yellow beak and a
    red wattle, big dark eyes; folded scalloped wings; orange legs with three toes forward."""
    # Body: breast low and forward, back rising toward the tail, a feathered "skirt" over the hips.
    body = meta("Body", [
        ((0, 0.0, 0.25), 0.15, (1.0, 1.25, 0.95)),
        ((0, 0.08, 0.27), 0.12, (1.0, 1.0, 1.05)),     # breast
        ((0, -0.12, 0.31), 0.1, (0.95, 1.0, 1.0)),     # back rising
        ((0, -0.17, 0.37), 0.07, (0.85, 1.0, 1.15)),   # rump into the tail
        ((0, 0.05, 0.34), 0.08),                       # neck root
        ((0, -0.02, 0.14), 0.09, (1.0, 1.0, 0.8)),     # fluffy underside
    ], "body", res=0.008, faces=2200, zones=(["belly"], lambda c, n: "belly" if (n.y > 0.35 and c.z < 0.34) or n.z < -0.5 else None))
    # Tail: an upright fan of rounded feathers, tipped back.
    tail = []
    for i, yaw in enumerate((-0.75, -0.5, -0.25, 0.0, 0.25, 0.5, 0.75)):
        tail.append(feather("tf%d" % i, (yaw * 0.07, -0.2, 0.36), 0.25 - abs(yaw) * 0.08, 0.05, "tail",
                            yaw=yaw * 0.6, pitch=-0.45 - abs(yaw) * 0.25, curl=-0.6))
    tail = join(tail, "Tail")
    pivot(tail, (0, -0.19, 0.36))
    # Head on its neck: pivot at the neck root so a peck swings it down.
    hc, hr = Vector((0, 0.1, 0.47)), 0.085
    head = meta("Head_skin", [
        (tuple(hc), hr),
        ((0, 0.07, 0.38), 0.075),          # neck
        ((0, 0.05, 0.33), 0.07),
        ((0, 0.12, 0.44), 0.06),           # cheek fullness
    ], "body", res=0.01)
    comb = meta("comb", [
        ((0, 0.155, 0.55), 0.035, (0.45, 1.0, 1.0)),
        ((0, 0.11, 0.575), 0.042, (0.45, 1.0, 1.1)),
        ((0, 0.06, 0.56), 0.036, (0.45, 1.0, 1.0)),
        ((0, 0.11, 0.535), 0.04, (0.5, 1.6, 0.7)),
    ], "comb", res=0.006, faces=500)
    beak = cone("beak", 0.03, 0.002, 0.07, (0, 0.205, 0.46), "beak", rot=(math.radians(-100), 0, 0))
    beak.scale = (0.8, 1.0, 1.0)
    activate(beak)
    bpy.ops.object.transform_apply(scale=True)
    wattle = meta("wattle", [((0, 0.175, 0.405), 0.03, (0.55, 0.8, 1.3)),
                             ((0, 0.17, 0.38), 0.022, (0.55, 0.8, 1.0))], "comb", res=0.005, faces=240)
    eyes = []
    for s in (-1, 1):
        eyes += eye("eye%d" % s, head, hc, (s * 0.62, 0.62, 0.28), 0.026, 0.036)
    head = join([head, comb, beak, wattle] + eyes, "Head")
    pivot(head, (0, 0.05, 0.36))
    # Wings: folded along the sides, scalloped trailing edge, tips back over the hips.
    wing = meta("WingR", [
        ((0.0, 0.0, 0.0), 0.075, (0.35, 1.25, 0.95)),
        ((0.0, -0.08, -0.02), 0.06, (0.32, 1.1, 0.8)),
        ((0.0, -0.13, -0.035), 0.045, (0.3, 1.0, 0.7)),
        ((0.0, -0.035, -0.055), 0.04, (0.3, 1.0, 0.7)),
        ((0.0, -0.1, -0.06), 0.035, (0.3, 1.0, 0.7)),
    ], "wing", res=0.007, faces=800)
    place(wing, (math.radians(-12), math.radians(-4), 0), (0.142, -0.01, 0.27))
    pivot(wing, (0.135, 0.06, 0.29))
    mirror_x(wing, "WingL")
    # Legs: orange shanks with three toes forward and one back. Pivot at the hip.
    for s, nm in ((1, "LegR"), (-1, "LegL")):
        x = s * 0.055
        parts = [rod("shank", (x, 0.0, 0.15), (x, 0.01, 0.015), 0.016, "leg", r2=0.013)]
        for k, yaw in enumerate((-0.45, 0.0, 0.45)):
            tip = (x + math.sin(yaw) * 0.065, 0.01 + math.cos(yaw) * 0.065, 0.006)
            parts.append(rod("toe%d" % k, (x, 0.01, 0.012), tip, 0.01, "leg", r2=0.006))
        parts.append(rod("heel", (x, 0.01, 0.012), (x, -0.035, 0.006), 0.009, "leg", r2=0.005))
        leg = join(parts, nm)
        pivot(leg, (x, 0.0, 0.15))
    export("critter_chicken")


# --- the songbird --------------------------------------------------------------------------

@prop("critter_bird")
def bird():
    """A round little songbird, the kind that lands on Fluttershy: one soft egg of a body with
    a pale breast, a big round head (separate, it tilts), big dark eyes with a glint, a small
    pointed beak, folded wings with three feather scallops, a fanned tail, twig legs."""
    # Its own default colours (a bluebird); critters.gd retints every instance anyway.
    PALETTE.update({"body": (0.12, 0.36, 0.9), "belly": (0.75, 0.86, 1.0), "wing": (0.06, 0.2, 0.6),
                    "tail": (0.06, 0.2, 0.6)})
    body = meta("Body", [
        ((0, -0.005, 0.07), 0.055, (1.0, 1.2, 0.95)),
        ((0, 0.02, 0.075), 0.05),                   # breast
        ((0, -0.05, 0.08), 0.035),                  # rump
    ], "body", res=0.0025, faces=1400, zones=(["belly"], lambda c, n: "belly" if n.y > 0.2 and c.z < 0.1 or n.z < -0.6 else None))
    # Legs fixed to the body: perched birds rarely move them.
    for s in (-1, 1):
        x = s * 0.018
        parts = [rod("leg", (x, 0.0, 0.035), (x, 0.004, 0.003), 0.0042, "leg")]
        for k, yaw in enumerate((-0.4, 0.0, 0.4)):
            parts.append(rod("toe", (x, 0.004, 0.003), (x + math.sin(yaw) * 0.018, 0.004 + math.cos(yaw) * 0.018, 0.001),
                             0.003, "leg", r2=0.0018, verts=6))
        parts.append(rod("heel", (x, 0.004, 0.003), (x, -0.012, 0.001), 0.003, "leg", r2=0.0018, verts=6))
        body = join([body] + parts, "Body")
    hc, hr = Vector((0, 0.035, 0.125)), 0.043
    head = meta("Head_skin", [(tuple(hc), hr), ((0, 0.02, 0.1), 0.035)], "body", res=0.0025, faces=1200,
                zones=(["belly"], lambda c, n: "belly" if n.y > 0.55 and c.z < hc.z - 0.005 else None))
    beak = cone("beak", 0.011, 0.001, 0.026, (0, hc.y + hr + 0.006, hc.z - 0.006), "beak",
                rot=(math.radians(-96), 0, 0), verts=12)
    eyes = []
    for s in (-1, 1):
        eyes += eye("eye%d" % s, head, hc, (s * 0.55, 0.7, 0.18), 0.014, 0.019)
    head = join([head, beak] + eyes, "Head")
    pivot(head, (0, 0.02, 0.1))
    # Tail: three feathers fanned, pointing back and a little up.
    tail = []
    # Cocked up a little and fanned, so it reads as a tail from behind too.
    for i, yaw in enumerate((-0.5, -0.25, 0.0, 0.25, 0.5)):
        tail.append(feather("tf%d" % i, (0, -0.045, 0.078), 0.075 - abs(yaw) * 0.02, 0.016, "tail",
                            yaw=math.pi + yaw * 0.9, pitch=math.radians(-48), curl=0.25, thick=0.3))
    tail = join(tail, "Tail")
    pivot(tail, (0, -0.05, 0.078))
    wing = meta("WingR", [
        ((0, 0.0, 0.0), 0.034, (0.33, 1.2, 0.9)),
        ((0, -0.035, -0.006), 0.026, (0.3, 1.1, 0.75)),
        ((0, -0.062, -0.01), 0.02, (0.28, 1.0, 0.6)),
        ((0, -0.02, -0.022), 0.018, (0.28, 1.0, 0.6)),
    ], "wing", res=0.0035, faces=500)
    place(wing, (math.radians(-15), math.radians(-12), 0), (0.052, -0.004, 0.078))
    pivot(wing, (0.046, 0.02, 0.095))
    mirror_x(wing, "WingL")
    export("critter_bird")


# --- the gull ------------------------------------------------------------------------------

@prop("critter_gull")
def gull():
    """A herring gull in the show's style (owner 2026-12-24: the old one was two boards on a ball). Feet at
    the origin, .62 long, 1.75 across. Parts: Body, Head, Tail, ArmL/R (shoulder to wrist), HandL/R (wrist
    to tip: world/gull.gd hangs each on its arm), FoldL/R (the shut wing, for standing), LegL, LegR."""
    PALETTE.update({"body": (0.95, 0.95, 0.96), "belly": (1.0, 1.0, 1.0), "wing": (0.20, 0.25, 0.33), "tail": (0.95, 0.95, 0.96),
                    "tip": (0.035, 0.035, 0.05), "beak": (1.0, 0.60, 0.05), "spot": (0.85, 0.08, 0.05), "leg": (0.95, 0.42, 0.42)})
    body = meta("Body", [
        ((0, 0.03, 0.27), 0.125, (0.92, 1.35, 0.95)),
        ((0, 0.11, 0.285), 0.105),
        ((0, -0.13, 0.285), 0.085, (0.9, 1.5, 0.8)),
        ((0, 0.16, 0.35), 0.075),
    ], "body", res=0.006, faces=900, zones=(["wing"], lambda c, n: "wing" if n.z > 0.45 and -0.2 < c.y < 0.1 else None))
    hc, hr = Vector((0, 0.2, 0.455)), 0.098
    head = meta("Head_skin", [(tuple(hc), hr, (0.95, 1.06, 1.0)), ((0, 0.17, 0.37), 0.07)], "body", res=0.005, faces=700)
    tip = hc.y + hr
    bill = [cone("b1", 0.031, 0.024, 0.085, (0, tip + 0.028, hc.z - 0.018), "beak", rot=(math.radians(-92), 0, 0), verts=14),
            cone("b2", 0.0245, 0.004, 0.05, (0, tip + 0.09, hc.z - 0.027), "beak", rot=(math.radians(-112), 0, 0), verts=14),
            ball("b3", 0.0125, (0, tip + 0.062, hc.z - 0.040), "spot", scale=(1.3, 1, 0.7), subdiv=1)]
    eyes = []
    for sd in (-1, 1):
        eyes += eye("eye%d" % sd, head, hc, (sd * 0.72, 0.66, 0.2), 0.021, 0.029)
    head = join([head] + bill + eyes, "Head")
    pivot(head, (0, 0.14, 0.34))
    tail = join([feather("tf%d" % i, (0, -0.2, 0.295), 0.19 - abs(yaw) * 0.05, 0.034, "tail", yaw=yaw * 0.8, pitch=math.radians(88), curl=0.0, thick=0.18)
                 for i, yaw in enumerate((-0.55, -0.28, 0.0, 0.28, 0.55))], "Tail")
    pivot(tail, (0, -0.2, 0.295))
    # Wings, right side (+x here): along the span x, the front edge, the back edge, height, thickness.
    def blade(name, rows, spans, keyf):
        me = bpy.data.meshes.new(name); bm = bmesh.new(); rings = []
        N = 7
        for x in spans:
            k = next(i for i in range(len(rows) - 1) if x <= rows[i + 1][0] + 1e-6)
            a, b = rows[k], rows[k + 1]
            t = (x - a[0]) / (b[0] - a[0]); t = t * t * (3 - 2 * t)
            _, le, te, z, th = [a[i] + (b[i] - a[i]) * t for i in range(5)]
            ring = []
            for side in (1, -1):
                for i in range(N) if side > 0 else range(N - 2, 0, -1):
                    u = i / (N - 1)
                    y = le + (te - le) * u
                    prof = th * (4 * u * (1 - u)) ** 0.5 * (1.0 - 0.55 * u)
                    camber = 0.10 * (le - te) * (4 * u * (1 - u)) * 0.6
                    ring.append(bm.verts.new((x, y, z + camber + side * prof)))
            rings.append(ring)
        n = len(rings[0])
        for a, b in zip(rings, rings[1:]):
            for i in range(n):
                bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
        bm.faces.new(rings[0]); bm.faces.new(rings[-1][::-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
        paint(o, "wing"); zone(o, ["belly", "tip"], keyf); return smooth(o)
    Z = 0.335
    top = lambda c, n: "belly" if n.z < 0.05 or c.y < -0.105 else None
    arm = blade("ArmR", [(0.05, 0.115, -0.125, Z, .026), (0.18, 0.15, -0.135, Z + .012, .024), (0.42, 0.185, -0.10, Z + .02, .019)],
                [0.05 + 0.37 * i / 8 for i in range(9)], top)
    pivot(arm, (0.085, 0.04, Z))
    def hand_key(c, n):
        if c.x > 0.70:
            return "belly" if 0.775 < c.x < 0.80 and c.y > -0.12 else "tip"
        return "belly" if n.z < 0.05 or c.y < -0.095 + (c.x - .42) * -.1 else None
    hand = blade("HandR", [(0.40, 0.183, -0.102, Z + .02, .019), (0.56, 0.165, -0.115, Z + .02, .015), (0.72, 0.06, -0.165, Z + .014, .010), (0.83, -0.06, -0.20, Z + .006, .006), (0.885, -0.16, -0.205, Z, .003)],
                 [0.40 + 0.485 * i / 20 for i in range(21)], hand_key)
    pivot(hand, (0.41, 0.06, Z + .02))
    fold = meta("FoldR", [((0, 0.0, 0.0), 0.085, (0.3, 1.35, 0.85)), ((0, -0.1, 0.0), 0.075, (0.28, 1.5, 0.7)), ((0.0, -0.2, 0.012), 0.045, (0.28, 1.6, 0.6))],
                "wing", res=0.006, faces=260, zones=(["belly", "tip"], lambda c, n: "tip" if c.y < -0.185 else None))
    tipf = [feather("pf%d" % i, (0, -0.19 - i * 0.012, 0.014 - i * 0.012), 0.17 - i * 0.03, 0.022, "tip", pitch=math.radians(86), curl=0.0, thick=0.2) for i in range(2)]
    fold = join([fold] + tipf, "FoldR")
    place(fold, (math.radians(-4), math.radians(-14), math.radians(4)), (0.108, 0.045, 0.315))
    pivot(fold, (0.1, 0.05, 0.33))
    x = 0.05
    leg = [rod("shin", (x, 0.02, 0.19), (x, 0.015, 0.012), 0.0125, "leg", r2=0.0095)]
    web = bpy.data.meshes.new("web"); bm = bmesh.new()
    v = [bm.verts.new(p) for p in ((x, 0.0, 0.016), (x - 0.045, 0.085, 0.006), (x, 0.105, 0.006), (x + 0.045, 0.085, 0.006))]
    lo = [bm.verts.new((p.co.x, p.co.y, 0.0)) for p in v]
    bm.faces.new(v); bm.faces.new(lo[::-1])
    for i in range(4):
        bm.faces.new((v[i], lo[i], lo[(i + 1) % 4], v[(i + 1) % 4]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(web)
    wo = bpy.data.objects.new("web", web); bpy.context.collection.objects.link(wo); paint(wo, "leg")
    leg = join(leg + [wo], "LegR")
    pivot(leg, (x, 0.02, 0.185))
    for o, nm in ((arm, "ArmL"), (hand, "HandL"), (fold, "FoldL"), (leg, "LegL")):
        mirror_x(o, nm)
    export("critter_gull")


# --- the bunny -----------------------------------------------------------------------------

def _soft_union(elems, k):
    """Distance to a soft union of ellipsoids [(centre, radii)], blended over `k` meters."""
    def dist(p):
        d = None
        for c, r in elems:
            q = Vector(((p.x - c[0]) / r[0], (p.y - c[1]) / r[1], (p.z - c[2]) / r[2]))
            g = Vector((q.x / r[0], q.y / r[1], q.z / r[2])).length
            l = q.length
            e = l * (l - 1.0) / g if g > 1e-9 else -min(r)
            if d is None:
                d = e
            else:
                h = max(k - abs(d - e), 0.0) / k
                d = min(d, e) - h * h * k * 0.25
        return d
    return dist


def _skin(dist, centre, direction, reach=0.4):
    """The outermost point of the form along a ray from `centre`, and the normal there."""
    c, d = Vector(centre), Vector(direction).normalized()
    a, b = 0.0, reach
    n = 48
    for i in range(n, -1, -1):
        if dist(c + d * (reach * i / n)) < 0.0:
            a, b = reach * i / n, reach * (i + 1) / n
            break
    for _ in range(22):
        m = (a + b) * 0.5
        if dist(c + d * m) < 0.0:
            a = m
        else:
            b = m
    p = c + d * a
    h = 0.0015
    nrm = Vector((dist(p + Vector((h, 0, 0))) - dist(p - Vector((h, 0, 0))),
                  dist(p + Vector((0, h, 0))) - dist(p - Vector((0, h, 0))),
                  dist(p + Vector((0, 0, h))) - dist(p - Vector((0, 0, h)))))
    return p, nrm.normalized()


def _mesh(name, verts, faces, keys, face_keys):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    for k in keys:
        me.materials.append(mat(k))
    for f, k in zip(me.polygons, face_keys):
        f.material_index = keys.index(k)
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return smooth(o)


def form(name, elems, color, centre, segs=24, rings=14, k=0.05, tip=None):
    """ONE CLEAN SKIN over a soft union of ellipsoids: a globe's grid drawn in onto it from
    `centre`, so the shading runs smooth over cheeks and haunches (metaballs decimated to a game
    budget left lumps and facets). `tip`: (key, z) recolors what is above z."""
    dist = _soft_union(elems, k)
    verts = [_skin(dist, centre, (0, 0, 1))[0]]
    for i in range(1, rings):
        th = math.pi * i / rings
        for j in range(segs):
            ph = 2 * math.pi * j / segs
            verts.append(_skin(dist, centre, (math.sin(th) * math.sin(ph), math.sin(th) * math.cos(ph), math.cos(th)))[0])
    verts.append(_skin(dist, centre, (0, 0, -1))[0])
    faces = []
    for j in range(segs):
        n = (j + 1) % segs
        faces.append((0, 1 + n, 1 + j))
        for i in range(rings - 2):
            a, b = 1 + i * segs, 1 + (i + 1) * segs
            faces.append((a + j, a + n, b + n, b + j))
        a = 1 + (rings - 2) * segs
        faces.append((len(verts) - 1, a + j, a + n))
    keys = [color] + ([tip[0]] if tip else [])
    fk = [tip[0] if tip and sum(verts[v].z for v in f) / len(f) > tip[1] else color for f in faces]
    return _mesh(name, verts, faces, keys, fk)


def decal(name, dist, centre, az, el, w, h, rows, lift=0.0008, dome=0.0, segs=20, cut=None, tilt=0.0):
    """AN OVAL LAID ON THE SKIN: rings from its middle out, each vertex on the skin itself and
    lifted `lift` (and `dome` more in the middle). `rows`: [(ring radius 0..1, color inside it)].
    An eye is ONE of these, its pupil and iris rings of the same mesh, so no part of it can cut
    through or hide another from any side (owner 2026-12-24: "one pupil is ... missing"). `w`, `h`: half
    sizes as angles from `centre` (radians). `cut`: only the part above this height (-1..1), a lid."""
    def at(x, y):
        x, y = x * math.cos(tilt) - y * math.sin(tilt), x * math.sin(tilt) + y * math.cos(tilt)
        a, e = az + x * w, el + y * h
        p, n = _skin(dist, centre, (math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e)))
        return p + n * (lift + dome * max(0.0, 1.0 - x * x - y * y))
    verts, faces, fk = [], [], []
    if cut is None:
        verts.append(at(0, 0))
        for i, (r, key) in enumerate(rows):
            for j in range(segs):
                t = 2 * math.pi * j / segs
                verts.append(at(math.sin(t) * r, math.cos(t) * r))
            for j in range(segs):
                n = (j + 1) % segs
                if i == 0:
                    faces.append((0, 1 + j, 1 + n))
                else:
                    a, b = 1 + (i - 1) * segs, 1 + i * segs
                    faces.append((a + j, b + j, b + n, a + n))
                fk.append(key)
    else:
        # A lid: rows of points from its lower edge up to the oval's top.
        m = 5
        for i in range(m + 1):
            y = cut + (1.0 - cut) * i / m
            half = math.sqrt(max(0.0, 1.0 - y * y))
            for j in range(segs + 1):
                verts.append(at(half * (2.0 * j / segs - 1.0), y))
        for i in range(m):
            for j in range(segs):
                a, b = i * (segs + 1) + j, (i + 1) * (segs + 1) + j
                faces.append((a, a + 1, b + 1, b))
                fk.append(rows[0][1] if i > 0 else rows[-1][1])
    keys = list(dict.fromkeys(fk))
    o = _mesh(name, verts, faces, keys, fk)
    # Facing out of the head.
    o.data.update()
    s = sum((f.normal.dot(f.center - Vector(centre)) for f in o.data.polygons))
    if s < 0:
        o.data.flip_normals()
    return o


@prop("critter_bunny")
def bunny():
    """The valley's bunny, a design of our own: a pear of a body with full haunches, a wide round
    head with low cheeks, big blue-green eyes (rim, iris, pupil, two lights), a small nose and
    mouth, long ears darker at the tips with pink insides, a cotton tail. One hind foot is its
    own part (it taps), and the head carries two hidden sets of lids: Head/LidsHalf (a flat,
    unimpressed look) and Head/LidsShut (a blink). Role `fur_tip` is the ear tips."""
    body = form("Body", [
        ((0, -0.045, 0.095), (0.108, 0.115, 0.095)),    # haunches
        ((0, 0.02, 0.17), (0.08, 0.078, 0.1)),          # chest
        ((0, 0.015, 0.245), (0.062, 0.06, 0.05)),       # neck
        ((0.082, -0.02, 0.075), (0.045, 0.075, 0.068)),  # thighs
        ((-0.082, -0.02, 0.075), (0.045, 0.075, 0.068)),
    ], "fur", (0, -0.02, 0.13), segs=28, rings=16, k=0.045)
    parts = [body]
    for s in (-1, 1):
        # Front legs, straight down from the chest to round paws.
        parts.append(form("fore%d" % s, [((s * 0.036, 0.078, 0.1), (0.024, 0.024, 0.07)), ((s * 0.037, 0.098, 0.024), (0.027, 0.036, 0.023))],
                          "fur", (s * 0.036, 0.086, 0.05), segs=12, rings=9, k=0.03))
    foot = [((0.086, 0.035, 0.024), (0.033, 0.07, 0.023)), ((0.086, 0.078, 0.028), (0.033, 0.032, 0.026))]
    parts.append(form("footl", [((-c[0], c[1], c[2]), r) for c, r in foot], "fur", (-0.086, 0.045, 0.025), segs=14, rings=8, k=0.02))
    # A cotton puff: one ball with four soft lobes.
    parts.append(form("cottontail", [((0, -0.168, 0.105), (0.04, 0.038, 0.04)), ((0.022, -0.182, 0.118), (0.026, 0.024, 0.026)),
                                     ((-0.022, -0.182, 0.114), (0.026, 0.024, 0.026)), ((0, -0.188, 0.092), (0.026, 0.024, 0.026)),
                                     ((0, -0.172, 0.138), (0.024, 0.024, 0.022))], "fur", (0, -0.17, 0.11), segs=16, rings=9, k=0.01))
    join(parts, "Body")
    fr = form("FootR", foot, "fur", (0.086, 0.045, 0.025), segs=14, rings=8, k=0.02)
    pivot(fr, (0.086, -0.02, 0.012))

    hc = (0, 0.045, 0.335)
    skull = [
        (hc, (0.118, 0.102, 0.098)),
        ((0.056, 0.075, 0.296), (0.062, 0.056, 0.05)),   # cheeks
        ((-0.056, 0.075, 0.296), (0.062, 0.056, 0.05)),
        ((0, 0.122, 0.302), (0.04, 0.036, 0.03)),        # muzzle
    ]
    hd = _soft_union(skull, 0.05)
    parts = [form("Head_skin", skull, "fur", hc, segs=30, rings=18, k=0.05)]
    lids_half, lids_shut = [], []
    for s in (-1, 1):
        az, el = s * 0.53, 0.13
        parts.append(decal("eye%d" % s, hd, hc, az, el, 0.27, 0.4,
                           [(0.34, "eye"), (0.6, "eye"), (0.88, "iris"), (1.0, "eye")], lift=0.0012, dome=0.007, segs=22))
        # Lights: a big one up and to the same side on both eyes (one sun), a small one low.
        for dx, dy, r in ((0.07, 0.16, 0.36), (-0.09, -0.17, 0.17)):
            parts.append(decal("light%d" % s, hd, hc, az + dx, el + dy, 0.27 * r, 0.33 * r, [(1.0, "glint")], lift=0.0092 if r > 0.3 else 0.0085, segs=12))
        lids_half.append(decal("lh%d" % s, hd, hc, az, el, 0.31, 0.44, [(1, "fur"), (1, "eye")], lift=0.0115, dome=0.0015, segs=12, cut=0.12))
        lids_shut.append(decal("ls%d" % s, hd, hc, az, el, 0.31, 0.44, [(1, "fur"), (1, "eye")], lift=0.0115, dome=0.0015, segs=12, cut=-0.62))
    # A soft triangle of a nose, and a small mouth under it: a stem and two curves.
    nose_at, nn = _skin(hd, hc, (0, 0.95, -0.21))
    parts.append(form("nose", [(tuple(nose_at + Vector((0, 0.001, 0.003))), (0.0145, 0.009, 0.0075)), (tuple(nose_at + Vector((0, 0.001, -0.004))), (0.007, 0.008, 0.007))],
                      "nose", tuple(nose_at), segs=12, rings=7, k=0.008))
    for s in (-1, 1):
        pts = []
        for i in range(7):
            t = i / 6
            a = s * 0.19 * t
            e = -0.36 - 0.075 * math.sin(math.pi * (0.15 + 0.75 * t)) + 0.02
            p, n = _skin(hd, hc, (math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e)))
            pts.append((p, n))
        vs, fs = [], []
        for i, (p, n) in enumerate(pts):
            wide = 0.0019 * (1.0 - 0.55 * i / 6)
            vs += [p + n * 0.001 + Vector((0, 0, wide)), p + n * 0.001 - Vector((0, 0, wide))]
            if i:
                b = 2 * i
                f = (b - 2, b - 1, b + 1, b)
                fs.append(f if s > 0 else f[::-1])
        parts.append(_mesh("mouth%d" % s, vs, fs, ["eye"], ["eye"] * len(fs)))
    head = join(parts, "Head")
    neck = (0, 0.02, 0.26)
    pivot(head, neck)
    for nm, ls in (("LidsHalf", lids_half), ("LidsShut", lids_shut)):
        l = join(ls, nm)
        pivot(l, neck)
        l.parent = head
        l.matrix_parent_inverse = head.matrix_world.inverted()
        l.location = neck

    # Ears: long and spoon-shaped, a pink hollow laid on the front, darker at the tip.
    for s, nm in ((1, "EarR"), (-1, "EarL")):
        shell = [((0, 0, 0.03), (0.021, 0.015, 0.05)), ((0, -0.002, 0.1), (0.034, 0.014, 0.075)),
                 ((0, -0.006, 0.165), (0.025, 0.011, 0.055))]
        outer = form(nm, shell, "fur", (0, -0.002, 0.1), segs=16, rings=16, k=0.03, tip=("fur_tip", 0.163))
        ed = _soft_union(shell, 0.03)
        vs, fs = [], []
        rows, cols = 9, 6
        for i in range(rows + 1):
            z = 0.03 + 0.125 * i / rows
            half = 0.0225 * math.sin(math.pi * (0.1 + 0.84 * i / rows)) ** 0.6
            for j in range(cols + 1):
                x = half * (2.0 * j / cols - 1.0)
                y = 0.04
                while ed(Vector((x, y, z))) > 0.0 and y > -0.04:
                    y -= 0.0004
                vs.append(Vector((x, y + 0.0014, z)))
        for i in range(rows):
            for j in range(cols):
                a, b = i * (cols + 1) + j, (i + 1) * (cols + 1) + j
                fs.append((a + 1, a, b, b + 1))
        ear = join([outer, _mesh("inner", vs, fs, ["pink"], ["pink"] * len(fs))], nm)
        ear.rotation_euler = (math.radians(-8), math.radians(s * 13), math.radians(-s * 14))
        activate(ear)
        bpy.ops.object.transform_apply(rotation=True)
        ear.location = (s * 0.046, 0.025, 0.41)
    export("critter_bunny")


# --- the chicken coop ----------------------------------------------------------------------

@prop("critter_coop")
def coop():
    """Caramel's hen house: a red plank house with white corner trim, a shingled gable roof
    with an overhang, a round window in the gable, a wide open front (the hens are herded in
    through it, and seen inside), straw on the floor, two nest boxes with an egg, a little
    ramp. Front faces Blender -Y (Godot +Z). Footprint 2.2 x 2.0 m, ridge 2.0 m."""
    W, D, H = 2.2, 2.0, 1.3
    parts = []
    # Plank walls: back, sides, and front piers either side of a 1.0 m opening.
    def planks(x0, x1, y, h, along_x=True, thick=0.08, n=None):
        out = []
        L = abs(x1 - x0)
        n = n or max(2, int(L / 0.22))
        w = L / n
        for i in range(n):
            c = min(x0, x1) + w * (i + 0.5)
            col = "coop_red" if i % 2 == 0 else "coop_red_dark"
            if along_x:
                out.append(box("plank", (w * 0.97, thick, h), (c, y, h * 0.5), col, bevel=0.012))
            else:
                out.append(box("plank", (thick, w * 0.97, h), (y, c, h * 0.5), col, bevel=0.012))
        return out
    parts += planks(-W / 2, W / 2, D / 2, H)                       # back (+Y)
    parts += planks(-D / 2, D / 2, -W / 2, H, along_x=False)        # left
    parts += planks(-D / 2, D / 2, W / 2, H, along_x=False)         # right
    parts += planks(-W / 2, -0.5, -D / 2, H, n=3)                   # front piers
    parts += planks(0.5, W / 2, -D / 2, H, n=3)
    # A lintel over the opening, the gable ends (triangles of plank).
    parts.append(box("lintel", (1.1, 0.1, 0.16), (0, -D / 2, H - 0.08), "trim", bevel=0.015))
    ridge_h = 0.72
    for y in (-D / 2, D / 2):
        parts.append(gable("gable", W / 2, H, H + ridge_h, y, 0.08, "coop_red"))
    # Round window in the front gable, trimmed white, dark inside.
    parts.append(rod("win_trim", (0, -D / 2 - 0.06, H + 0.28), (0, -D / 2 + 0.02, H + 0.28), 0.17, "trim", verts=24))
    parts.append(rod("win", (0, -D / 2 - 0.07, H + 0.28), (0, -D / 2 - 0.05, H + 0.28), 0.125, "dark", verts=24))
    # Corner posts and a skirt board, white.
    for x in (-W / 2, W / 2):
        for y in (-D / 2, D / 2):
            parts.append(box("post", (0.12, 0.12, H + 0.04), (x, y, (H + 0.04) / 2), "trim", bevel=0.02))
    for x in (-0.5, 0.5):
        parts.append(box("jamb", (0.1, 0.12, H - 0.1), (x, -D / 2, (H - 0.1) / 2), "trim", bevel=0.015))
    # The roof: two slabs from the ridge, overhanging, with shingle rows.
    ridge, eave_out, pitch = H + ridge_h, 0.22, math.atan2(ridge_h, W / 2)
    slope = math.hypot(W / 2 + eave_out, (W / 2 + eave_out) * math.tan(pitch))
    for s in (-1, 1):
        cx = s * (W / 2 + eave_out) / 2
        cz = ridge - (W / 2 + eave_out) / 2 * math.tan(pitch)
        parts.append(box("roof", (slope + 0.06, D + 0.5, 0.07), (cx, 0, cz + 0.02), "roof",
                         bevel=0.02, rot=(0, s * pitch, 0)))
        rows = 5
        for k in range(rows):
            t = (k + 0.5) / rows
            px = s * (W / 2 + eave_out) * t
            pz = ridge - (W / 2 + eave_out) * t * math.tan(pitch) + 0.07
            parts.append(box("shingle", (slope / rows * 1.08, D + 0.52, 0.04), (px, 0, pz), "roof_dark" if k % 2 else "roof",
                             bevel=0.015, rot=(0, s * pitch, 0)))
    parts.append(rod("ridge", (0, -D / 2 - 0.28, ridge + 0.07), (0, D / 2 + 0.28, ridge + 0.07), 0.07, "trim", verts=12))
    # Inside: straw floor, two nest boxes on the back wall with straw and an egg.
    parts.append(box("floor", (W - 0.12, D - 0.12, 0.05), (0, 0, 0.025), "straw_dark", bevel=0.0))
    for i in range(14):
        a = i * 2.39996
        r = 0.25 + 0.06 * (i % 5)
        parts.append(ball("tuft", 0.12, (math.cos(a) * r * 2.2, 0.2 + math.sin(a) * r * 1.2, 0.04), "straw",
                          scale=(1.4, 1.0, 0.35), subdiv=1))
    for x in (-0.55, 0.55):
        parts.append(box("nest", (0.62, 0.45, 0.36), (x, D / 2 - 0.3, 0.62), "wood", bevel=0.02))
        parts.append(ball("nest_straw", 0.24, (x, D / 2 - 0.32, 0.8), "straw", scale=(1.1, 0.8, 0.35), subdiv=2))
    parts.append(ball("egg", 0.05, (0.5, D / 2 - 0.36, 0.84), "egg", scale=(0.85, 0.85, 1.1), subdiv=2))
    # A step stone at the door.
    parts.append(ball("step", 0.3, (0, -D / 2 - 0.32, 0.0), "stone", scale=(1.3, 0.9, 0.25), subdiv=2))
    join(parts, "Coop")
    export("critter_coop")


# --- the butterfly -------------------------------------------------------------------------

def wing_shape(name, pts, color, edge, spot=None, inset=0.006, thick=0.0025):
    """A flat wing from a 2D outline (x out from the body, y forward) in the XY plane, a dark
    border inset round it, an optional pale spot, a little thickness so the toon outline has
    something to draw round."""
    # Chaikin corner cutting: a soft outline from a few points.
    for _ in range(3):
        nxt = []
        for i in range(len(pts)):
            (ax, ay), (bx, by) = pts[i], pts[(i + 1) % len(pts)]
            nxt += [(ax * 0.75 + bx * 0.25, ay * 0.75 + by * 0.25), (ax * 0.25 + bx * 0.75, ay * 0.25 + by * 0.75)]
        pts = nxt
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    vs = [bm.verts.new((x, y, 0.0)) for x, y in pts]
    f = bm.faces.new(vs)
    res = bmesh.ops.inset_individual(bm, faces=[f], thickness=inset, depth=0.0)
    for bf in res["faces"]:
        bf.material_index = 1
    bm.to_mesh(me)
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(mat(color))
    o.data.materials.append(mat(edge))
    m = o.modifiers.new("solid", "SOLIDIFY")
    m.thickness = thick
    m.offset = 0.0
    activate(o)
    bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.quads_convert_to_tris()
    bpy.ops.object.mode_set(mode="OBJECT")
    parts = [o]
    if spot is not None:
        sx, sy, sr = spot
        parts.append(ball(name + "_spot", 1.0, (sx, sy, 0.0), "fly_spot", scale=(sr, sr, thick * 0.9), subdiv=1))
    return join(parts, name)


@prop("critter_butterfly")
def butterfly():
    """A show butterfly: a slim dark body, two antennae with clubbed tips, and on each side a
    rounded forewing and a smaller hindwing in one colour (retinted per butterfly) with a dark
    border and a white spot. Wings spread flat, pivoting at the body (WingL / WingR)."""
    body = meta("Body", [((0, 0.006, 0), 0.0045), ((0, -0.006, 0), 0.004), ((0, -0.016, -0.0005), 0.0032),
                         ((0, 0.013, 0.0005), 0.004)], "fly_body", res=0.0012, faces=400)
    for s in (-1, 1):
        body = join([body, rod("ant", (s * 0.002, 0.015, 0.002), (s * 0.009, 0.03, 0.008), 0.0007, "fly_body", verts=6),
                     ball("club", 0.0016, (s * 0.009, 0.03, 0.008), "fly_body", subdiv=1)], "Body")
    fore = [(0.002, 0.008), (0.012, 0.02), (0.026, 0.03), (0.04, 0.03), (0.046, 0.022), (0.042, 0.008),
            (0.03, -0.002), (0.014, -0.002), (0.003, 0.0)]
    hind = [(0.002, -0.002), (0.014, -0.004), (0.028, -0.012), (0.032, -0.024), (0.024, -0.034),
            (0.012, -0.032), (0.004, -0.018)]
    w = join([wing_shape("fw", fore, "fly_wing", "fly_edge", spot=(0.034, 0.022, 0.0045)),
              wing_shape("hw", hind, "fly_wing", "fly_edge", spot=(0.02, -0.022, 0.0035))], "WingR")
    # Tipped up a touch (a dihedral), so a flat-on view still shows a wing, not a line.
    place(w, (0, math.radians(-12), 0), (0, 0, 0))
    pivot(w, (0.0015, 0, 0))
    mirror_x(w, "WingL")
    # A third bigger than life: it flutters round a pony's head and must read from a camera
    # a few metres off.
    for o in bpy.context.scene.objects:
        o.matrix_world = Matrix.Scale(1.3, 4) @ o.matrix_world
        activate(o)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    export("critter_butterfly")


# --- Octavia's cello -----------------------------------------------------------------------

def outline_solid(name, half, depth, color, bevel=0.02, y0=0.0):
    """A flat shape from the right half of a symmetric outline (x >= 0, z up), mirrored,
    smoothed, extruded `depth` along +Y from y0 and its rim rounded."""
    pts = half + [(-x, z) for x, z in reversed(half)]
    for _ in range(3):
        nxt = []
        for i in range(len(pts)):
            (ax, az), (bx, bz) = pts[i], pts[(i + 1) % len(pts)]
            nxt += [(ax * 0.75 + bx * 0.25, az * 0.75 + bz * 0.25), (ax * 0.25 + bx * 0.75, az * 0.25 + bz * 0.75)]
        pts = nxt
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    f = bm.faces.new([bm.verts.new((x, y0, z)) for x, z in pts])
    ext = bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in ext["geom"]:
        if isinstance(v, bmesh.types.BMVert):
            v.co.y += depth
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    paint(o, color)
    if bevel > 0:
        m = o.modifiers.new("bevel", "BEVEL")
        m.width = bevel
        m.segments = 4
        m.limit_method = "ANGLE"
        activate(o)
        bpy.ops.object.modifier_apply(modifier=m.name)
    return smooth(o)


@prop("cello")
def cello():
    """A show cello, 1.4 m on a long endpin: a waisted, rounded-rimmed body in warm orange-brown,
    a black fingerboard and tailpiece, a pale bridge, f-holes, four strings, the neck up to a
    pegbox with four pegs and a curled scroll. Its front faces Blender -Y (Godot +Z)."""
    body_half = [(0.0, 0.08), (0.12, 0.09), (0.21, 0.15), (0.235, 0.25), (0.2, 0.36), (0.14, 0.42),
                 (0.13, 0.47), (0.16, 0.54), (0.185, 0.62), (0.16, 0.71), (0.09, 0.77), (0.0, 0.785)]
    parts = [outline_solid("body", body_half, 0.13, "cello_wood", bevel=0.035, y0=-0.065)]
    # A darker rim line round the front plate.
    rim = outline_solid("rim", [(x * 1.012, z) for x, z in body_half], 0.012, "cello_rim", bevel=0.004, y0=-0.07)
    parts.append(rim)
    # Just under the strings all the way (2026-12-24: it stood proud of them, so they went into it and
    # there was nothing between it and the bridge for her bow to lie on).
    fb = box("fingerboard", (0.06, 0.024, 0.6), (0, -0.0915, 0.785), "ebony", bevel=0.008)
    fb.data.transform(Matrix.Rotation(math.radians(-1.64), 4, "X"))
    parts.append(fb)
    parts.append(box("neck", (0.055, 0.06, 0.3), (0, -0.045, 0.92), "cello_wood", bevel=0.015))
    parts.append(box("pegbox", (0.055, 0.07, 0.13), (0, -0.05, 1.12), "cello_wood", bevel=0.012))
    for k, z in enumerate((1.08, 1.11, 1.14, 1.17)):
        sgn = 1 if k % 2 == 0 else -1
        parts.append(rod("peg", (0, -0.05, z), (sgn * 0.075, -0.05, z), 0.009, "ebony", verts=8))
        parts.append(ball("peghead", 0.016, (sgn * 0.08, -0.05, z), "ebony", scale=(0.5, 1.0, 1.0), subdiv=1.5))
    bpy.ops.mesh.primitive_torus_add(major_radius=0.035, minor_radius=0.014, location=(0, -0.06, 1.215),
                                     rotation=(0, math.radians(90), 0), major_segments=20, minor_segments=8)
    scroll = bpy.context.active_object
    paint(scroll, "cello_wood")
    parts.append(smooth(scroll))
    parts.append(ball("scroll_eye", 0.02, (0, -0.06, 1.215), "cello_rim", scale=(1.3, 1.0, 1.0), subdiv=1.5))
    parts.append(box("tailpiece", (0.075, 0.02, 0.2), (0, -0.075, 0.2), "ebony", bevel=0.012))
    # The bridge stands on the plate and holds the strings well off it: from the tailpiece up over
    # it, then a straight run to the nut. world/cello_play.gd knows this line (STRING_A, STRING_B).
    parts.append(box("bridge", (0.1, 0.054, 0.012), (0, -0.0925, 0.37), "maple", bevel=0.003))
    parts.append(box("nut", (0.05, 0.03, 0.012), (0, -0.087, 1.074), "maple", bevel=0.002))
    for x in (-0.027, -0.009, 0.009, 0.027):
        parts.append(rod("string", (x * 0.8, -0.086, 0.29), (x, -0.12, 0.37), 0.0024, "string", verts=6))
        parts.append(rod("string", (x, -0.12, 0.37), (x * 0.7, -0.1, 1.07), 0.0024, "string", verts=6))
    for sgn in (-1, 1):
        fh = ball("fhole", 1.0, (sgn * 0.085, -0.067, 0.4), "ebony", scale=(0.008, 0.006, 0.075), subdiv=1.5)
        fh.data.transform(Matrix.Rotation(sgn * math.radians(-8), 4, "Y"))
        parts.append(fh)
    parts.append(cone("endcap", 0.022, 0.014, 0.03, (0, 0, 0.095), "ebony", verts=12))
    parts.append(rod("endpin", (0, 0, 0.1), (0, 0, -0.12), 0.008, "silver", verts=8, r2=0.003))
    c = join(parts, "Cello")
    # Up on its endpin: the origin is the floor.
    c.data.transform(Matrix.Translation((0, 0, 0.12) if c.location.length < 1e-6 else c.location + Vector((0, 0, 0.12))))
    c.location = (0, 0, 0)
    export("cello")


@prop("cello_bow")
def cello_bow():
    """Her bow, 0.75 m along +X: a thin dark stick with a silver-tipped frog and a pale ribbon
    of hair below it, slightly bowed."""
    parts = [rod("stick", (-0.36, 0, 0.02), (0.38, 0, 0.012), 0.006, "cello_rim", verts=8, r2=0.004)]
    parts.append(box("hair", (0.7, 0.012, 0.004), (0.01, 0, -0.004), "bow_hair", bevel=0.0015))
    parts.append(box("frog", (0.05, 0.016, 0.03), (-0.33, 0, 0.0), "ebony", bevel=0.005))
    parts.append(ball("button", 0.008, (-0.375, 0, 0.02), "silver", scale=(1.6, 1, 1), subdiv=1.5))
    parts.append(box("tip", (0.02, 0.012, 0.03), (0.375, 0, 0.004), "maple", bevel=0.004))
    join(parts, "Bow")
    export("cello_bow")


# --- the Company cart ----------------------------------------------------------------------

def wheel(name, centre, r, color, rim_color, spokes=10, width=0.1):
    """A spoked cart wheel in the XZ plane (axle along Y): an iron-shod rim, a hub, spokes."""
    cx, cy, cz = centre
    bpy.ops.mesh.primitive_torus_add(major_radius=r - 0.04, minor_radius=0.045, location=centre,
                                     rotation=(math.radians(90), 0, 0), major_segments=32, minor_segments=8)
    rim = smooth(paint(bpy.context.active_object, color))
    rim.scale = (1, 1, width / 0.09)
    activate(rim)
    bpy.ops.object.transform_apply(scale=True)
    bpy.ops.mesh.primitive_torus_add(major_radius=r - 0.005, minor_radius=0.022, location=centre,
                                     rotation=(math.radians(90), 0, 0), major_segments=32, minor_segments=6)
    tyre = smooth(paint(bpy.context.active_object, rim_color))
    tyre.scale = (1, 1, 1.9)
    activate(tyre)
    bpy.ops.object.transform_apply(scale=True)
    parts = [rim, tyre]
    parts.append(rod("hub", (cx, cy - width * 0.9, cz), (cx, cy + width * 0.9, cz), 0.09, color, verts=12))
    parts.append(rod("cap", (cx, cy - width * 1.0, cz), (cx, cy + width * 1.0, cz), 0.05, rim_color, verts=12))
    for k in range(spokes):
        a = k * math.tau / spokes
        parts.append(rod("spoke", (cx, cy, cz), (cx + math.cos(a) * (r - 0.06), cy, cz + math.sin(a) * (r - 0.06)),
                         0.022, color, verts=6, r2=0.016))
    return join(parts, name)


@prop("company_cart")
def company_cart():
    """The Company's cart for the twist (world/twist_cart.gd): a plain, unpainted grey-brown
    farm cart. Plank bed on two beams, slatted sides held by stakes with iron caps, a low
    tailboard, four spoked iron-shod wheels, two shafts out front, iron straps. Length along
    +X (shafts at +X), 2.6 m bed, the bed floor 0.81 m up. No paint, no flowers."""
    W, D = 2.6, 1.7
    parts = []
    # Beams and the plank floor (gaps between planks).
    for y in (-0.55, 0.55):
        parts.append(box("beam", (W + 0.2, 0.12, 0.14), (0.05, y, 0.68), "cart_wood_dark", bevel=0.015))
    n = 7
    for i in range(n):
        y = -D / 2 + D / n * (i + 0.5)
        parts.append(box("plank", (W, D / n - 0.015, 0.06), (0, y, 0.78), "cart_wood" if i % 2 else "cart_wood_dark",
                         bevel=0.01))
    # Long sides: four horizontal slats each, stakes through them.
    for y in (-0.8, 0.8):
        for k in range(4):
            parts.append(box("slat", (W, 0.06, 0.12), (0, y, 0.9 + k * 0.22), "cart_wood", bevel=0.012))
        for x in (-1.25, -0.42, 0.42, 1.25):
            parts.append(box("stake", (0.09, 0.09, 1.0), (x, y * 1.04, 1.12), "cart_wood_dark", bevel=0.015))
            parts.append(box("cap", (0.11, 0.11, 0.05), (x, y * 1.04, 1.63), "cart_iron", bevel=0.01))
    # Ends: a tailboard at the back, a front board, both slatted.
    for x in (-1.25, 1.25):
        for k in range(3):
            parts.append(box("endslat", (0.06, D - 0.1, 0.12), (x, 0, 0.9 + k * 0.22), "cart_wood", bevel=0.012))
    # Iron straps round the bed's corners.
    for x in (-1.0, 1.0):
        for y in (-0.82, 0.82):
            parts.append(box("strap", (0.16, 0.02, 0.5), (x, y * 1.01, 1.0), "cart_iron", bevel=0.004))
    # Axles and the four wheels.
    for x in (-0.9, 0.9):
        parts.append(rod("axle", (x, -1.0, 0.42), (x, 1.0, 0.42), 0.04, "cart_iron", verts=10))
        for y in (-0.92, 0.92):
            parts.append(wheel("wheel", (x, y, 0.42), 0.42, "cart_wood_dark", "cart_iron"))
    # The shafts, out front, tipped down a touch toward the ground.
    for y in (-0.45, 0.45):
        parts.append(rod("shaft", (1.2, y, 0.68), (3.0, y * 0.95, 0.6), 0.045, "cart_wood", verts=10, r2=0.035))
        parts.append(box("shaft_ring", (0.05, 0.11, 0.11), (2.85, y * 0.95, 0.61), "cart_iron", bevel=0.01))
    parts.append(rod("crossbar", (1.35, -0.47, 0.67), (1.35, 0.47, 0.67), 0.04, "cart_wood_dark", verts=10))
    join(parts, "Cart")
    export("company_cart")


def main():
    only = [s for s in args.only.split(",") if s]
    for name, fn in BUILDERS.items():
        if only and name not in only:
            continue
        reset()
        fn()
    print("BUILD_CRITTERS_DONE")


main()
