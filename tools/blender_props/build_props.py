"""Model the game's original props in Blender and export each as .glb.

    tools/bin/blender/blender -b -P tools/blender_props/build_props.py -- [--only a,b] [--out DIR]

Every prop is built from code, so it is reproducible and reviewable: chunky rounded forms
(bevels and a subdivision pass, the show's soft cartoon shapes), flat colors that the
game's toon shader bands (game/shaders/toon.gdshader), UVs unwrapped with smart project.
Default output: game/assets/models/<name>.glb (committed: these are original works).

Scale: 1 unit = 1 m. Ponies stand about 1.3 m at the withers in game.
"""
import argparse
import math
import os
import sys

import bpy
import bmesh
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ap = argparse.ArgumentParser()
ap.add_argument("--only", default="")
ap.add_argument("--out", default=os.path.join(ROOT, "game", "assets", "models"))
args = ap.parse_args(argv)

PALETTE = {
    "wood": (0.72, 0.47, 0.28), "wood_dark": (0.48, 0.3, 0.18), "straw": (0.96, 0.84, 0.46),
    "straw_dark": (0.82, 0.64, 0.3), "red": (0.86, 0.3, 0.32), "cream": (0.99, 0.95, 0.85),
    "brightsky": (0.36, 0.66, 0.98), "brightsky_dark": (0.2, 0.42, 0.78), "gold": (0.98, 0.78, 0.3),
    "white": (0.97, 0.97, 0.99), "leaf": (0.42, 0.76, 0.34), "leaf_light": (0.58, 0.86, 0.42),
    "leaf_dark": (0.3, 0.6, 0.3), "bark": (0.55, 0.38, 0.26), "metal": (0.62, 0.66, 0.72),
    "metal_dark": (0.36, 0.38, 0.44), "iron": (0.28, 0.29, 0.33), "glass": (0.75, 0.9, 0.98),
    "pink": (0.97, 0.62, 0.74), "teal": (0.2, 0.68, 0.66), "lilac": (0.74, 0.62, 0.94),
    "leather": (0.6, 0.38, 0.24), "black": (0.12, 0.11, 0.13), "grey": (0.56, 0.58, 0.62),
    "rose": (0.96, 0.42, 0.52), "stone": (0.74, 0.72, 0.68), "stone_dark": (0.56, 0.55, 0.52),
    "spike_purple": (0.36, 0.13, 0.58), "spike_belly": (0.5, 0.8, 0.28), "spike_green": (0.08, 0.6, 0.12),
    "eye_green": (0.04, 0.45, 0.1), "eye_white": (1.0, 1.0, 1.0), "pupil": (0.01, 0.02, 0.01),
    "palace_purple": (0.24, 0.08, 0.36), "palace_pink": (0.85, 0.2, 0.55), "palace_red": (0.6, 0.06, 0.12),
    "palace_dark": (0.08, 0.03, 0.12), "bulb": (1.0, 0.92, 0.55),
    # lit_*: dull by day, lit warm by night_glow after dark (toon_styler.gd window_mask).
    "lit_pane": (0.96, 0.58, 0.16), "lit_bulb": (1.0, 0.78, 0.34),
    "company": (0.62, 0.64, 0.68), "company_dark": (0.32, 0.34, 0.4),
    "cloud": (0.98, 0.98, 1.0), "cloud_shade": (0.86, 0.88, 0.96), "cream": (0.99, 0.95, 0.86),
    # The Spectra Palace's hall (pc_*): the facade's own purple, pink and gold carried indoors,
    # deepened for a room lit by lamps rather than by the sun.
    "plum": (0.30, 0.10, 0.36), "plum_dark": (0.17, 0.05, 0.22), "wine": (0.46, 0.08, 0.26),
    "velvet": (0.34, 0.05, 0.18), "magenta": (0.62, 0.07, 0.31), "orchid": (0.30, 0.12, 0.60),
    "felt": (0.012, 0.12, 0.045), "felt_dark": (0.006, 0.06, 0.022), "parquet": (0.70, 0.42, 0.24),
    # The wheel's pockets, in game/ui/casino_paint.gd's own colours so the wheel on the stage and
    # the wheel on the screen are one wheel: the house pocket, then the six runs of four. These
    # are LINEAR (what a glTF base colour is); casino_paint.gd's are sRGB, converted here, and
    # the felt likewise.
    "w_house": (0.604, 0.674, 0.787), "w_red": (0.694, 0.047, 0.055), "w_orange": (0.846, 0.263, 0.033),
    "w_yellow": (0.888, 0.638, 0.064), "w_green": (0.089, 0.420, 0.107), "w_blue": (0.060, 0.235, 0.708),
    "w_violet": (0.319, 0.119, 0.638),
    "parquet_dark": (0.50, 0.27, 0.15), "carpet": (0.06, 0.02, 0.11), "carpet_pink": (0.78, 0.22, 0.52),
    "wall_plum": (0.09, 0.025, 0.13), "panel_ruby": (0.20, 0.02, 0.08), "runner_red": (0.62, 0.07, 0.16),
    "wainscot": (0.36, 0.18, 0.12),
    "marble": (0.93, 0.88, 0.94), "brass": (0.86, 0.66, 0.26), "sky": (0.30, 0.74, 0.96),
    "mint": (0.42, 0.88, 0.66), "ink": (0.06, 0.03, 0.09),
    # GLOWING. mat() gives every key that starts with "glow_" an emission of its own colour,
    # which ToonStyler carries into the toon shader's own emission (game/systems/toon_styler.gd).
    "glow_bulb": (1.0, 0.86, 0.5), "glow_pink": (1.0, 0.22, 0.62), "glow_cyan": (0.2, 0.86, 1.0),
    "glow_gold": (1.0, 0.76, 0.25), "glow_warm": (1.0, 0.80, 0.52), "glow_mint": (0.3, 1.0, 0.6),
    "glow_red": (1.0, 0.2, 0.25), "glow_violet": (0.7, 0.4, 1.0), "glow_crystal": (0.85, 0.95, 1.0),
}

# How bright each glowing key is, as an emission strength (glTF KHR_materials_emissive_strength,
# which Godot imports as the material's emission energy).
GLOW = {"glow_bulb": 2.6, "glow_pink": 3.2, "glow_cyan": 3.2, "glow_gold": 2.4, "glow_warm": 1.8,
        "glow_mint": 2.6, "glow_red": 2.6, "glow_violet": 3.0, "glow_crystal": 1.6}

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
        if key in GLOW:
            bsdf.inputs["Emission Color"].default_value = (c[0], c[1], c[2], 1.0)
            bsdf.inputs["Emission Strength"].default_value = GLOW[key]
        m.diffuse_color = (c[0], c[1], c[2], 1.0)
    return m


def finish(obj, color, bevel=0.0, subdiv=0, smooth=True):
    """Material, optional rounded edges (bevel) and softening (subsurf), applied."""
    obj.data.materials.clear()
    obj.data.materials.append(mat(color))
    bpy.context.view_layer.objects.active = obj
    if bevel > 0.0:
        m = obj.modifiers.new("bevel", "BEVEL")
        m.width = bevel
        m.segments = 3
        m.limit_method = "ANGLE"
    if subdiv > 0:
        m = obj.modifiers.new("sub", "SUBSURF")
        m.levels = subdiv
        m.render_levels = subdiv
    for mod in list(obj.modifiers):
        bpy.ops.object.modifier_apply(modifier=mod.name)
    if smooth:
        bpy.ops.object.shade_smooth()
    return obj


def box(name, size, loc, color, bevel=0.02, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    return finish(o, color, bevel=bevel, smooth=False)


def cyl(name, r, h, loc, color, verts=24, bevel=0.0, rot=(0, 0, 0), r2=None):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=h, location=loc, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=h, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    return finish(o, color, bevel=bevel)


def ball(name, r, loc, color, scale=(1, 1, 1), subdiv=2):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=r, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    return finish(o, color)


def torus(name, R, r, loc, color, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, location=loc, rotation=rot,
                                     major_segments=32, minor_segments=12)
    o = bpy.context.active_object
    o.name = name
    return finish(o, color)


def blob(name, r, loc, color, seed=1, lumps=0.18, scale=(1, 1, 1)):
    """A soft, lumpy cartoon mass (tree canopies, clouds, bushes)."""
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=r, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    import random
    rnd = random.Random(seed)
    centers = [Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.3, 1))).normalized() for _ in range(7)]
    for v in o.data.vertices:
        d = v.co.normalized()
        bump = sum(max(0.0, d.dot(c)) ** 6 for c in centers)
        v.co *= 1.0 + lumps * bump
    return finish(o, color, subdiv=1)


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.active_object
    o.name = name
    return o


def unwrap_all():
    for o in bpy.context.scene.objects:
        if o.type != "MESH":
            continue
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
        bpy.ops.object.mode_set(mode="OBJECT")


def export(name):
    unwrap_all()
    os.makedirs(args.out, exist_ok=True)
    path = os.path.join(args.out, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True,
                              export_yup=True, export_materials="EXPORT")
    tris = sum(len(o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH")
    print("PROP_OK %s faces=%d -> %s" % (name, tris, path))


# --- props -------------------------------------------------------------------------------

@prop("depot_crate")
def depot_crate():
    """The Brightsky Depot crate: a big friendly slatted box on a pallet, the company's sky
    blue with gold trim, its lid hinged open a crack. Scratches inside the lid (clue 16)."""
    parts = [box("pallet", (1.9, 1.5, 0.16), (0, 0, 0.08), "wood_dark", bevel=0.02)]
    for i, x in enumerate((-0.7, 0.0, 0.7)):
        parts.append(box("skid%d" % i, (0.18, 1.5, 0.12), (x, 0, 0.02), "wood_dark", bevel=0.015))
    parts.append(box("body", (1.7, 1.3, 1.2), (0, 0, 0.78), "brightsky", bevel=0.06))
    for z in (0.42, 0.78, 1.14):
        parts.append(box("slat%.2f" % z, (1.74, 1.34, 0.08), (0, 0, z), "brightsky_dark", bevel=0.02))
    for x in (-0.85, 0.85):
        for y in (-0.65, 0.65):
            parts.append(box("post", (0.12, 0.12, 1.24), (x, y, 0.8), "gold", bevel=0.03))
    lid = box("lid", (1.78, 1.38, 0.12), (0, 0, 0), "brightsky", bevel=0.04)
    for k in range(5):
        s = box("scratch%d" % k, (0.5, 0.02, 0.01), (-0.3 + 0.12 * k, 0.2 - 0.07 * k, -0.065), "wood_dark", bevel=0.0,
                rot=(0, 0, math.radians(30 + 8 * k)))
        parts.append(s)
    lid_all = join([lid] + parts[-5:], "lid")
    parts = parts[:-5]
    lid_all.location = (0, -0.69, 1.42)
    lid_all.rotation_euler = (math.radians(-14), 0, 0)
    sun = cyl("emblem", 0.28, 0.04, (0, -0.66, 0.8), "gold", rot=(math.radians(90), 0, 0))
    ring = torus("emblem_ring", 0.34, 0.035, (0, -0.665, 0.8), "white", rot=(math.radians(90), 0, 0))
    join(parts + [sun, ring], "crate")
    export("depot_crate")


@prop("postbox")
def postbox():
    """The ranch mailbox: a rounded red box on a wooden post with a flag."""
    post = box("post", (0.14, 0.14, 1.1), (0, 0, 0.55), "wood", bevel=0.02)
    body = box("body", (0.38, 0.62, 0.34), (0, 0, 1.23), "red", bevel=0.05)
    top = cyl("top", 0.19, 0.62, (0, 0, 1.4), "red", rot=(math.radians(90), 0, 0))
    door = box("door", (0.36, 0.02, 0.44), (0, -0.32, 1.28), "rose", bevel=0.01)
    flag_post = box("flagpole", (0.03, 0.03, 0.34), (0.22, 0.1, 1.45), "metal", bevel=0.0)
    flag = box("flag", (0.02, 0.16, 0.1), (0.22, 0.18, 1.58), "gold", bevel=0.005)
    join([post, body, top, door, flag_post, flag], "postbox")
    export("postbox")


def _tree(name, seed, height, canopy, color, extra_color, fruit=False):
    """The show's soft round tree: a chunky, slightly curved trunk under a cloud of lumpy
    leaf puffs, a darker puff tucked under for depth (the show paints its trees that way)."""
    import random
    rnd = random.Random(seed)
    trunk = cyl("trunk", 0.36, height, (0, 0, height / 2), "bark", r2=0.22, verts=12)
    for v in trunk.data.vertices:
        v.co.x += 0.12 * math.sin(v.co.z / height * math.pi)
    root = cyl("root", 0.55, 0.35, (0, 0, 0.17), "bark", r2=0.36, verts=12)
    puffs = [blob("c0", canopy, (0, 0, height + canopy * 0.55), color, seed=seed, lumps=0.32)]
    puffs.append(blob("under", canopy * 0.85, (0, 0, height + canopy * 0.15), "leaf_dark", seed=seed + 9, lumps=0.25,
                      scale=(1.1, 1.1, 0.6)))
    for k in range(4):
        a = k / 4 * math.tau + rnd.uniform(-0.3, 0.3)
        puffs.append(blob("c%d" % (k + 1), canopy * rnd.uniform(0.55, 0.72),
                          (math.cos(a) * canopy * 0.62, math.sin(a) * canopy * 0.62, height + canopy * rnd.uniform(0.25, 0.7)),
                          extra_color if k % 2 else color, seed=seed + k + 1, lumps=0.3))
    extras = []
    if fruit:
        for i in range(16):
            a = rnd.uniform(0, math.tau)
            el = rnd.uniform(-0.2, 0.9)
            r = canopy * 1.32
            p = Vector((math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el))) * r
            extras.append(ball("apple%d" % i, 0.15, (p.x, p.y, height + canopy * 0.55 + p.z), "red", subdiv=1))
    join([trunk, root] + puffs + extras, name)
    export(name)


@prop("tree_round")
def tree_round():
    _tree("tree_round", 11, 1.8, 1.5, "leaf", "leaf_light")


@prop("tree_tall")
def tree_tall():
    _tree("tree_tall", 23, 2.6, 1.25, "leaf_dark", "leaf")


@prop("tree_apple")
def tree_apple():
    _tree("tree_apple", 31, 1.7, 1.45, "leaf", "leaf_light", fruit=True)


@prop("bush")
def bush():
    join([blob("b0", 0.7, (0, 0, 0.45), "leaf", seed=41, scale=(1.3, 1.0, 0.8)),
          blob("b1", 0.5, (0.6, 0.2, 0.35), "leaf_light", seed=42)], "bush")
    export("bush")


@prop("straw_hat")
def straw_hat():
    """Old Fennel's straw hat: wide floppy brim, a red band. Sized for a pony's head."""
    brim = cyl("brim", 0.42, 0.03, (0, 0, 0), "straw", verts=32)
    for v in brim.data.vertices:
        r = math.hypot(v.co.x, v.co.y)
        v.co.z -= 0.08 * max(0.0, r - 0.2) ** 1.5 * 3.0
    crown = cyl("crown", 0.2, 0.2, (0, 0, 0.1), "straw", r2=0.16, verts=24, bevel=0.03)
    band = cyl("band", 0.205, 0.05, (0, 0, 0.04), "red", verts=24)
    join([brim, crown, band], "straw_hat")
    export("straw_hat")


@prop("satchel")
def satchel():
    """Pip's mail satchel: a rounded leather bag on a strap, with a gold envelope badge."""
    bag = box("bag", (0.36, 0.14, 0.28), (0, 0, 0), "leather", bevel=0.05)
    flap = box("flap", (0.37, 0.15, 0.12), (0, -0.005, 0.1), "wood_dark", bevel=0.04)
    badge = box("badge", (0.1, 0.01, 0.07), (0, -0.08, 0.08), "gold", bevel=0.01)
    strap = torus("strap", 0.36, 0.02, (0, 0.02, 0.34), "leather", rot=(math.radians(90), 0, 0))
    join([bag, flap, badge, strap], "satchel")
    export("satchel")


@prop("sash")
def sash():
    """Marigold's Brightsky sash: a sky blue band with a gold sun badge."""
    band = torus("band", 0.42, 0.045, (0, 0, 0), "brightsky", rot=(0, math.radians(35), 0))
    band.scale = (1.0, 0.75, 1.0)
    bpy.ops.object.transform_apply(scale=True)
    badge = cyl("badge", 0.07, 0.02, (0.33, -0.3, 0.2), "gold", rot=(math.radians(90), 0, 0))
    join([band, badge], "sash")
    export("sash")


@prop("goggles")
def goggles():
    """A Collector's goggles: two round brass-rimmed dark lenses on a strap."""
    lens = [torus("rimL", 0.075, 0.02, (-0.085, 0, 0), "metal_dark", rot=(math.radians(90), 0, 0)),
            torus("rimR", 0.075, 0.02, (0.085, 0, 0), "metal_dark", rot=(math.radians(90), 0, 0)),
            cyl("glassL", 0.07, 0.015, (-0.085, 0, 0), "iron", rot=(math.radians(90), 0, 0)),
            cyl("glassR", 0.07, 0.015, (0.085, 0, 0), "iron", rot=(math.radians(90), 0, 0)),
            torus("strap", 0.2, 0.015, (0, 0.18, 0), "black")]
    join(lens, "goggles")
    export("goggles")


@prop("hair_bow")
def hair_bow():
    """A wearable hair bow (PS7 item 6): two rounded loops and a knot, ribbon tails below."""
    knot = ball("knot", 0.06, (0, 0, 0), "magenta", scale=(1.0, 0.8, 1.0))
    loops = [ball("loopL", 0.12, (-0.13, 0, 0.02), "magenta", scale=(1.2, 0.45, 0.8)),
             ball("loopR", 0.12, (0.13, 0, 0.02), "magenta", scale=(1.2, 0.45, 0.8))]
    tails = [box("tailL", (0.06, 0.02, 0.18), (-0.05, 0, -0.12), "magenta", bevel=0.01, rot=(0, math.radians(-18), 0)),
             box("tailR", (0.06, 0.02, 0.18), (0.05, 0, -0.12), "magenta", bevel=0.01, rot=(0, math.radians(18), 0))]
    join([knot] + loops + tails, "hair_bow")
    export("hair_bow")


@prop("scarf")
def scarf():
    """A wearable knitted scarf (PS7 item 6): a soft ring for the neck and one tail hanging in
    front (Blender +Y is the game's -Z, her face)."""
    ring = torus("ring", 0.3, 0.075, (0, 0, 0), "brightsky_dark")
    ring.scale = (1.0, 0.85, 1.0)
    bpy.ops.object.transform_apply(scale=True)
    tail = box("tail", (0.14, 0.05, 0.36), (0.12, 0.27, -0.16), "brightsky_dark", bevel=0.025, rot=(math.radians(-12), 0, 0))
    stripe = box("stripe", (0.145, 0.055, 0.04), (0.12, 0.275, -0.26), "cream", bevel=0.01, rot=(math.radians(-12), 0, 0))
    join([ring, tail, stripe], "scarf")
    export("scarf")


@prop("pony_sash")
def pony_sash():
    """A wearable sash for the player (PS7 item 6): a flat band round a pony's barrel (0.27 wide,
    0.38 tall, just over her coat), its axis along her length, a gold rosette on one side."""
    band = torus("band", 0.3, 0.03, (0, 0, 0), "wine", rot=(math.radians(90), 0, 0))
    # Turn first, then stretch in the world's axes (a scale on a turned object stretches its own).
    bpy.ops.object.transform_apply(rotation=True)
    band.scale = (0.92, 2.4, 1.27)
    bpy.ops.object.transform_apply(scale=True)
    rosette = cyl("rosette", 0.07, 0.03, (0.285, 0, 0.12), "gold", verts=16, rot=(0, math.radians(90), 0))
    join([band, rosette], "pony_sash")
    export("pony_sash")


def drape(strap):
    """Over the back only, as the show's hang: the half under the belly hung in a loop at a gallop."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(strap.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -0.04], context="VERTS")
    bm.to_mesh(strap.data)
    bm.free()


@prop("saddlebags")
def saddlebags():
    """Wearable saddlebags (PS7 item 6): a bag on each flank on a girth strap round a pony's barrel."""
    parts = []
    for side in (-1, 1):
        parts.append(box("bag%d" % side, (0.09, 0.28, 0.22), (side * 0.31, 0, -0.06), "leather", bevel=0.035))
        parts.append(box("flap%d" % side, (0.1, 0.29, 0.08), (side * 0.315, 0, 0.03), "wood_dark", bevel=0.025))
        parts.append(box("buckle%d" % side, (0.02, 0.06, 0.05), (side * 0.37, 0, 0.0), "gold", bevel=0.008))
    strap = torus("strap", 0.3, 0.02, (0, 0, 0), "leather", rot=(math.radians(90), 0, 0))
    bpy.ops.object.transform_apply(rotation=True)
    strap.scale = (0.92, 2.0, 1.15)
    bpy.ops.object.transform_apply(scale=True)
    drape(strap)
    join(parts + [strap], "saddlebags")
    export("saddlebags")


@prop("saddlebags_big")
def saddlebags_big():
    """The shop's Bigger Saddlebag, worn: the same strap, a fuller bag a side with a pocket on it and a rolled cloth on top."""
    parts = []
    for side in (-1, 1):
        parts.append(box("bag%d" % side, (0.14, 0.38, 0.31), (side * 0.335, 0.02, -0.1), "leather", bevel=0.05))
        parts.append(box("flap%d" % side, (0.15, 0.39, 0.1), (side * 0.34, 0.02, 0.035), "wood_dark", bevel=0.035))
        parts.append(box("pocket%d" % side, (0.05, 0.2, 0.13), (side * 0.41, 0.02, -0.15), "leather", bevel=0.022))
        parts.append(box("pocketflap%d" % side, (0.055, 0.21, 0.045), (side * 0.412, 0.02, -0.095), "wood_dark", bevel=0.015))
        for at in (-0.09, 0.13):
            parts.append(box("buckle%d%d" % (side, at > 0), (0.02, 0.05, 0.06), (side * 0.418, at, 0.0), "gold", bevel=0.008))
    strap = torus("strap", 0.3, 0.02, (0, 0, 0), "leather", rot=(math.radians(90), 0, 0))
    bpy.ops.object.transform_apply(rotation=True)
    strap.scale = (0.92, 2.0, 1.15)
    bpy.ops.object.transform_apply(scale=True)
    drape(strap)
    join(parts + [strap], "saddlebags_big")
    export("saddlebags_big")


@prop("pony_goggles")
def pony_goggles():
    """Wearable goggles for the player (PS7 item 6), in a pony's own units: two brass-rimmed lenses
    0.34 apart looking forward (Blender +Y, the game's -Z) and a strap round her head behind them.
    Every turn is applied before the parts are joined, so the file carries no turn of its own."""
    parts = []
    for side in (-1, 1):
        rim = torus("rim%d" % side, 0.1, 0.025, (side * 0.17, 0, 0), "brass", rot=(math.radians(90), 0, 0))
        glass = cyl("glass%d" % side, 0.095, 0.02, (side * 0.17, 0, 0), "brightsky_dark", rot=(math.radians(90), 0, 0))
        parts += [rim, glass]
    bridge = box("bridge", (0.1, 0.03, 0.03), (0, 0, 0), "brass", bevel=0.008)
    strap = torus("strap", 0.38, 0.022, (0, -0.38, 0), "leather")
    parts += [bridge, strap]
    for o in parts:
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    join(parts, "pony_goggles")
    export("pony_goggles")


@prop("collector_coat")
def collector_coat():
    """The Collector's grey coat (PS8 item 56a), in a pony's own units round her barrel (the model's
    origin is the barrel's middle): a shell over her back and flanks, open underneath, from the
    withers to the rump, with a turned-up collar at the neck."""
    import bmesh
    bpy.ops.mesh.primitive_cylinder_add(vertices=40, radius=1.0, depth=1.0, location=(0, 0, 0),
                                        rotation=(math.radians(90), 0, 0))
    shell = bpy.context.active_object
    shell.name = "shell"
    bpy.ops.object.transform_apply(rotation=True)
    shell.scale = (0.285, 0.98, 0.385)
    bpy.ops.object.transform_apply(scale=True)
    bm = bmesh.new()
    bm.from_mesh(shell.data)
    caps = [f for f in bm.faces if abs(f.normal.y) > 0.9]
    bmesh.ops.delete(bm, geom=caps, context="FACES_ONLY")
    low = [v for v in bm.verts if v.co.z < -0.3]
    bmesh.ops.delete(bm, geom=low, context="VERTS")
    bm.to_mesh(shell.data)
    bm.free()
    mod = shell.modifiers.new("thick", "SOLIDIFY")
    mod.thickness = 0.025
    bpy.ops.object.modifier_apply(modifier="thick")
    shell = finish(shell, "company_dark")
    collar = torus("collar", 0.21, 0.06, (0, 0.42, 0.3), "iron", rot=(math.radians(-55), 0, 0))
    belt = box("belt", (0.6, 0.06, 0.05), (0, 0.05, -0.27), "black", bevel=0.01)
    buttons = [ball("button%d" % i, 0.02, (0.29, 0.25 - i * 0.16, 0.0), "metal") for i in range(3)]
    join([shell, collar, belt] + buttons, "collector_coat")
    export("collector_coat")


@prop("clipboard")
def clipboard():
    """The Collector's clipboard (PS8 item 56a): a board, a sheet and a steel clip, held flat
    against the shoulder."""
    board = box("board", (0.22, 0.02, 0.3), (0, 0, 0), "wood_dark", bevel=0.008)
    sheet = box("sheet", (0.18, 0.01, 0.24), (0, -0.012, -0.02), "white", bevel=0.002)
    clip = box("clip", (0.09, 0.03, 0.04), (0, -0.01, 0.14), "metal", bevel=0.008)
    join([board, sheet, clip], "clipboard")
    export("clipboard")


@prop("patch")
def patch():
    """Static's Brightsky flank patch: a rounded badge that hides her mark."""
    p = cyl("patch", 0.16, 0.012, (0, 0, 0), "brightsky", verts=32, bevel=0.004)
    s = cyl("sun", 0.08, 0.016, (0, 0, 0.002), "gold", verts=24)
    join([p, s], "patch")
    export("patch")


@prop("scoop")
def scoop():
    """The Brightsky Scoop: a friendly lantern-like device worn at the side. A brass body,
    a glass bulb that glows when it works, a gauge, the company's blue."""
    body = cyl("body", 0.1, 0.32, (0, 0, 0), "brightsky", rot=(0, math.radians(90), 0), bevel=0.02)
    nozzle = cyl("nozzle", 0.11, 0.12, (0.21, 0, 0), "gold", r2=0.15, rot=(0, math.radians(90), 0))
    bulb = ball("bulb", 0.085, (0.3, 0, 0), "glass")
    cap = cyl("cap", 0.1, 0.06, (-0.18, 0, 0), "gold", rot=(0, math.radians(90), 0), bevel=0.01)
    gauge = cyl("gauge", 0.05, 0.02, (-0.02, -0.105, 0.03), "white", rot=(math.radians(90), 0, 0))
    strap = torus("strap", 0.13, 0.018, (-0.05, 0, 0), "leather", rot=(0, math.radians(90), 0))
    join([body, nozzle, bulb, cap, gauge, strap], "scoop")
    export("scoop")


@prop("valley_rim")
def valley_rim():
    """The soft green hills that ring Haybrook Vale, outside the playable 220 m square: big
    rounded humps in two rows, the far row taller and bluer (aerial perspective is painted
    in, as the show's backgrounds do), with clumps of round trees on the near slopes."""
    import random
    rnd = random.Random(7)
    parts = []
    for row, (r_min, r_max, h_min, h_max, color) in enumerate(
            [(150, 175, 18, 34, "leaf"), (205, 240, 40, 72, "leaf_dark")]):
        count = 20 if row == 0 else 16
        for i in range(count):
            a = (i + rnd.uniform(-0.3, 0.3)) / count * math.tau
            r = rnd.uniform(r_min, r_max)
            h = rnd.uniform(h_min, h_max)
            w = rnd.uniform(45, 70) if row == 0 else rnd.uniform(70, 100)
            hump = blob("hill%d_%d" % (row, i), 1.0, (math.cos(a) * r, math.sin(a) * r, 0), color,
                        seed=100 + i + row * 50, lumps=0.12, scale=(w, w * 0.8, h))
            parts.append(hump)
    for i in range(26):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(140, 162)
        x, y = math.cos(a) * r, math.sin(a) * r
        for k in range(3):
            ox, oy = rnd.uniform(-6, 6), rnd.uniform(-6, 6)
            s = rnd.uniform(4.5, 7.0)
            parts.append(cyl("trunk%d_%d" % (i, k), 0.5, s * 0.9, (x + ox, y + oy, 6 + s * 0.45), "bark", verts=8))
            parts.append(blob("crown%d_%d" % (i, k), s * 0.55, (x + ox, y + oy, 6 + s * 1.15),
                              "leaf_light" if k % 2 else "leaf", seed=300 + i * 3 + k, lumps=0.2))
    join(parts, "valley_rim")
    export("valley_rim")


@prop("prism_works")
def prism_works():
    """The Prism Works: Brightsky's palace on a bank of cloud above the northern ridge.
    White towers with gold domes, a great round window, and the spout the Haybrook Rainbow
    pours from. Seen from the valley it is lovely; nothing about it is wrong at a distance."""
    import random
    rnd = random.Random(3)
    parts = []
    for i in range(14):
        a = i / 14 * math.tau
        r = rnd.uniform(18, 34)
        parts.append(blob("cloud%d" % i, rnd.uniform(9, 15), (math.cos(a) * r, math.sin(a) * r * 0.6, rnd.uniform(-3, 2)),
                          "cloud" if i % 3 else "cloud_shade", seed=500 + i, lumps=0.25, scale=(1.3, 1.0, 0.7)))
    parts.append(blob("cloud_core", 22, (0, 0, -2), "cloud", seed=499, lumps=0.2, scale=(1.4, 0.9, 0.6)))
    parts.append(cyl("keep", 11, 26, (0, 0, 16), "white", verts=32))
    parts.append(cyl("keep_dome", 11.5, 10, (0, 0, 34), "gold", r2=1.5, verts=32))
    parts.append(torus("keep_band", 11.2, 0.8, (0, 0, 27), "brightsky"))
    for i, (x, y, h) in enumerate([(-16, 4, 30), (16, 4, 30), (-9, -8, 22), (9, -8, 22), (0, 10, 38)]):
        parts.append(cyl("tower%d" % i, 3.2, h, (x, y, 4 + h / 2), "white", verts=20))
        parts.append(cyl("cap%d" % i, 3.8, 7, (x, y, 4 + h + 3.5), "gold", r2=0.2, verts=20))
        parts.append(torus("ring%d" % i, 3.3, 0.35, (x, y, 4 + h - 2), "brightsky"))
    parts.append(cyl("window", 6.5, 0.8, (0, -11.2, 20), "glass", verts=32, rot=(math.radians(90), 0, 0)))
    parts.append(torus("window_rim", 6.7, 0.7, (0, -11.4, 20), "gold", rot=(math.radians(90), 0, 0)))
    parts.append(cyl("spout", 4.5, 14, (12, -10, 30), "gold", r2=6.5, verts=24, rot=(math.radians(-55), 0, math.radians(20))))
    join(parts, "prism_works")
    export("prism_works")


@prop("cloud_lift")
def cloud_lift():
    """The lift up to the Rainbow Factory: a cart of crates on a fluffy cloud platform under
    a gold-ringed canopy. It rises from the Depot at night (clue 10)."""
    deck = blob("deck", 2.2, (0, 0, 0), "cloud", seed=600, lumps=0.25, scale=(1.4, 1.0, 0.35))
    rail = torus("rail", 1.9, 0.08, (0, 0, 0.75), "gold")
    posts = [cyl("post%d" % i, 0.07, 1.6, (math.cos(a) * 1.9, math.sin(a) * 1.9, 0.6), "gold", verts=10)
             for i, a in enumerate([k * math.tau / 6 for k in range(6)])]
    canopy = blob("canopy", 1.6, (0, 0, 2.1), "cloud_shade", seed=601, lumps=0.2, scale=(1.4, 1.4, 0.45))
    crates = [box("crate%d" % i, (0.7, 0.6, 0.6), (x, y, 0.55), "brightsky", bevel=0.04)
              for i, (x, y) in enumerate([(-0.5, -0.3), (0.45, -0.2), (0.0, 0.45)])]
    join([deck, rail, canopy] + posts + crates, "cloud_lift")
    export("cloud_lift")


@prop("weather_pylon")
def weather_pylon():
    """A weather pylon: a slim sky-blue mast with gold bands, a cloud-catcher dish and a
    glowing core the Rescue path holds the Scoop on to cut (STORY.md section 5)."""
    base = cyl("base", 0.9, 0.5, (0, 0, 0.25), "stone", verts=16, bevel=0.05)
    mast = cyl("mast", 0.28, 7.5, (0, 0, 4.0), "brightsky", r2=0.18, verts=16)
    bands = [torus("band%d" % i, 0.3 - i * 0.02, 0.06, (0, 0, 1.5 + i * 1.8), "gold") for i in range(4)]
    dish = cyl("dish", 1.4, 0.25, (0, 0, 7.8), "white", r2=0.5, verts=24)
    core = ball("core", 0.45, (0, 0, 8.4), "glass")
    vanes = [box("vane%d" % i, (0.06, 1.0, 0.25), (0, 0, 6.6), "gold", bevel=0.01, rot=(0, 0, i * math.pi / 3))
             for i in range(3)]
    join([base, mast, dish, core] + bands + vanes, "weather_pylon")
    export("weather_pylon")


@prop("intake_corral")
def intake_corral():
    """A Company intake corral: tidy white fence panels in a ring, a gate with a
    cloud-blue sign, and a lamp post at the gate (patrol light)."""
    parts = []
    n = 14
    for i in range(n):
        a = i / n * math.tau
        if i == 0:
            continue
        x, y = math.cos(a) * 5.0, math.sin(a) * 5.0
        parts.append(box("post%d" % i, (0.16, 0.16, 1.3), (x, y, 0.65), "white", bevel=0.03))
        a2 = (i + 0.5) / n * math.tau
        rx, ry = math.cos(a2) * 5.0, math.sin(a2) * 5.0
        for z in (0.5, 1.0):
            parts.append(box("rail%d_%.1f" % (i, z), (0.08, 2.3, 0.1), (rx, ry, z), "white", bevel=0.02,
                             rot=(0, 0, a2)))
    parts.append(box("sign", (1.4, 0.08, 0.6), (5.6, 0.0, 1.7), "brightsky", bevel=0.04, rot=(0, 0, math.pi / 2)))
    parts.append(cyl("signpost", 0.07, 1.6, (5.6, 0.0, 0.8), "white", verts=8))
    parts.append(cyl("lamppost", 0.09, 3.0, (5.8, 1.2, 1.5), "metal_dark", verts=10))
    parts.append(ball("lamp", 0.28, (5.8, 1.2, 3.1), "gold"))
    join(parts, "intake_corral")
    export("intake_corral")


@prop("lantern_gate")
def lantern_gate():
    """The Lantern Line's gate in the Everfree: two mossy stone pillars, a vine arch, and
    paper lanterns strung across it."""
    import random
    rnd = random.Random(9)
    parts = []
    for x in (-1.6, 1.6):
        parts.append(cyl("pillar", 0.45, 3.0, (x, 0, 1.5), "stone", verts=10, bevel=0.06))
        parts.append(blob("moss", 0.5, (x, 0, 3.0), "leaf_dark", seed=int(x * 10) + 700, lumps=0.3))
    # The vine arch: beads of leaf along a true semicircle from pillar top to pillar top.
    for k in range(19):
        a = math.pi * k / 18.0
        parts.append(blob("vine%d" % k, 0.24, (-math.cos(a) * 1.6, 0, 3.0 + math.sin(a) * 1.2),
                          "leaf" if k % 2 else "leaf_dark", seed=720 + k, lumps=0.3))
    for i in range(5):
        t = (i + 1) / 6.0
        x = -1.6 + 3.2 * t
        z = 2.9 - 0.35 * math.sin(t * math.pi)
        parts.append(ball("lantern%d" % i, 0.18, (x, 0, z), rnd.choice(["gold", "rose", "red"]), scale=(1, 1, 1.3), subdiv=1))
    join(parts, "lantern_gate")
    export("lantern_gate")


@prop("dye_vat")
def dye_vat():
    """Bramble's cellar dye vat: a round copper-banded wooden tub of swirling color with a
    paddle and a rack of little bottles. The customizer, used to hide a pony."""
    tub = cyl("tub", 0.8, 0.9, (0, 0, 0.45), "wood", verts=24, bevel=0.03)
    bands = [torus("hoop%d" % i, 0.81, 0.04, (0, 0, z), "gold") for i, z in enumerate((0.2, 0.7))]
    dye = cyl("dye", 0.72, 0.05, (0, 0, 0.93), "pink", verts=24)
    paddle = box("paddle", (0.08, 0.08, 1.3), (0.3, 0.1, 1.2), "wood_dark", bevel=0.02, rot=(0, math.radians(25), 0))
    rack = box("rack", (0.9, 0.3, 0.06), (0, 1.1, 0.9), "wood_dark", bevel=0.02)
    bottles = [cyl("bottle%d" % i, 0.07, 0.24, (-0.32 + i * 0.16, 1.1, 1.05), c, verts=10)
               for i, c in enumerate(["red", "gold", "leaf", "brightsky", "lilac"])]
    legs = [box("leg%d" % i, (0.06, 0.06, 0.9), (x, 1.1, 0.45), "wood_dark", bevel=0.01) for i, x in enumerate((-0.4, 0.4))]
    join([tub, dye, paddle, rack] + bands + bottles + legs, "dye_vat")
    export("dye_vat")


@prop("calm_lamp")
def calm_lamp():
    """The Calm Lamp, a Factory-path pen upgrade: an elegant gold post with a soft sky-blue
    bulb. Ponies under it never flee and never Bloom."""
    base = cyl("base", 0.3, 0.12, (0, 0, 0.06), "gold", verts=16)
    post = cyl("post", 0.06, 2.4, (0, 0, 1.3), "gold", verts=10)
    arm = box("arm", (0.5, 0.05, 0.05), (0.22, 0, 2.45), "gold", bevel=0.01)
    bulb = ball("bulb", 0.2, (0.45, 0, 2.3), "glass")
    shade = cyl("shade", 0.28, 0.16, (0.45, 0, 2.48), "brightsky", r2=0.08, verts=16)
    join([base, post, arm, bulb, shade], "calm_lamp")
    export("calm_lamp")


@prop("lure_post")
def lure_post():
    """A Factory-path Lure Post: a candy-striped pole with a sugar-cube feeder and a little
    music box on top. Drifters gather round it at night."""
    pole = cyl("pole", 0.08, 1.6, (0, 0, 0.8), "white", verts=12)
    stripes = [torus("stripe%d" % i, 0.085, 0.03, (0, 0, 0.2 + i * 0.25), "rose") for i in range(6)]
    tray = cyl("tray", 0.35, 0.06, (0, 0, 1.62), "brightsky", verts=20)
    cubes = [box("cube%d" % i, (0.1, 0.1, 0.1), (math.cos(i) * 0.15, math.sin(i) * 0.15, 1.7), "white", bevel=0.01)
             for i in range(5)]
    musicbox = box("musicbox", (0.22, 0.16, 0.14), (0, 0, 1.82), "gold", bevel=0.03)
    join([pole, tray, musicbox] + stripes + cubes, "lure_post")
    export("lure_post")


# --- the Rainbow Factory interior kit (assembled in game/world/factory_interior.gd) ------
# Every wall piece is 4 m wide, 6 m tall and 0.4 m thick, standing on the origin and facing
# -Y; floors are 4 x 4 m tiles at z = 0. Cloud-white and gold for the public rooms, grey
# metal for the parts nopony is shown.

def _wall(name, color, trim):
    w = box("panel", (4.0, 0.4, 6.0), (0, 0, 3.0), color, bevel=0.03)
    base = box("base", (4.02, 0.5, 0.35), (0, -0.02, 0.18), trim, bevel=0.03)
    crown = box("crown", (4.02, 0.5, 0.3), (0, -0.02, 5.85), trim, bevel=0.03)
    return [w, base, crown]


@prop("fx_wall")
def fx_wall():
    join(_wall("fx_wall", "white", "gold") + [box("pilaster", (0.35, 0.55, 5.4), (-1.83, -0.05, 3.0), "cloud_shade", bevel=0.05)], "fx_wall")
    export("fx_wall")


@prop("fx_wall_metal")
def fx_wall_metal():
    parts = _wall("fx_wall_metal", "metal", "metal_dark")
    for x in (-1.5, -0.5, 0.5, 1.5):
        for z in (0.8, 3.0, 5.2):
            parts.append(ball("rivet", 0.06, (x, -0.21, z), "metal_dark", subdiv=1))
    parts.append(box("seam", (4.0, 0.42, 0.05), (0, 0, 2.0), "metal_dark", bevel=0.0))
    parts.append(box("seam2", (4.0, 0.42, 0.05), (0, 0, 4.0), "metal_dark", bevel=0.0))
    join(parts, "fx_wall_metal")
    export("fx_wall_metal")


@prop("fx_arch")
def fx_arch():
    """A wall with a round-topped doorway 2.2 m wide, 3.6 m tall."""
    parts = [box("left", (0.9, 0.4, 6.0), (-1.55, 0, 3.0), "white", bevel=0.03),
             box("right", (0.9, 0.4, 6.0), (1.55, 0, 3.0), "white", bevel=0.03),
             box("lintel", (4.0, 0.4, 1.8), (0, 0, 5.1), "white", bevel=0.03)]
    for k in range(9):
        a = math.pi * k / 8
        parts.append(box("arc%d" % k, (0.42, 0.42, 0.25), (-math.cos(a) * 1.1, 0, 3.6 + math.sin(a) * 0.6 - 0.1), "gold",
                         bevel=0.02, rot=(0, -a + math.pi / 2, 0)))
    parts.append(box("base", (4.02, 0.5, 0.35), (0, -0.02, 0.18), "gold", bevel=0.03))
    join(parts, "fx_arch")
    export("fx_arch")


@prop("fx_window_wall")
def fx_window_wall():
    """The long gallery window over the processing floor: a metal wall with a wide frosted
    pane (the frosting is a material in game; this is the frame and the glass slab)."""
    parts = [box("low", (4.0, 0.4, 1.4), (0, 0, 0.7), "metal", bevel=0.03),
             box("high", (4.0, 0.4, 1.2), (0, 0, 5.4), "metal", bevel=0.03),
             box("sill", (4.1, 0.7, 0.15), (0, -0.15, 1.45), "metal_dark", bevel=0.02),
             box("mullion", (0.18, 0.45, 3.4), (-1.95, 0, 3.1), "metal_dark", bevel=0.02),
             box("mullion2", (0.18, 0.45, 3.4), (1.95, 0, 3.1), "metal_dark", bevel=0.02)]
    join(parts, "fx_window_wall")
    export("fx_window_wall")


@prop("fx_floor")
def fx_floor():
    t = box("tile", (4.0, 4.0, 0.2), (0, 0, -0.1), "cream", bevel=0.02)
    inlay = box("inlay", (3.6, 3.6, 0.02), (0, 0, 0.005), "cloud_shade", bevel=0.0)
    join([t, inlay], "fx_floor")
    export("fx_floor")


@prop("fx_floor_grate")
def fx_floor_grate():
    parts = [box("frame", (4.0, 4.0, 0.15), (0, 0, -0.08), "metal_dark", bevel=0.01)]
    for i in range(9):
        parts.append(box("bar%d" % i, (0.08, 3.8, 0.05), (-1.8 + i * 0.45, 0, 0.0), "metal", bevel=0.0))
    join(parts, "fx_floor_grate")
    export("fx_floor_grate")


@prop("fx_column")
def fx_column():
    join([cyl("shaft", 0.35, 5.4, (0, 0, 3.0), "white", verts=16),
          cyl("foot", 0.55, 0.3, (0, 0, 0.15), "gold", verts=16, bevel=0.03),
          cyl("cap", 0.55, 0.3, (0, 0, 5.85), "gold", verts=16, bevel=0.03)], "fx_column")
    export("fx_column")


@prop("fx_pipe")
def fx_pipe():
    """A 4 m glass spectrum pipe on gold collars, lying along X at 4 m up. Its colour is a
    spectral material in game (the only saturated thing left in the dread grade)."""
    join([cyl("glass", 0.35, 4.0, (0, 0, 0), "glass", verts=16, rot=(0, math.radians(90), 0)),
          cyl("collarA", 0.45, 0.25, (-1.9, 0, 0), "gold", verts=16, rot=(0, math.radians(90), 0)),
          cyl("collarB", 0.45, 0.25, (1.9, 0, 0), "gold", verts=16, rot=(0, math.radians(90), 0))], "fx_pipe")
    export("fx_pipe")


@prop("fx_catwalk")
def fx_catwalk():
    """A 4 m walkway, 1.6 m wide, with railings both sides (the reveal's stealth route)."""
    parts = [box("deck", (4.0, 1.6, 0.12), (0, 0, 0), "metal_dark", bevel=0.01)]
    for y in (-0.78, 0.78):
        parts.append(box("rail", (4.0, 0.06, 0.06), (0, y, 1.0), "metal", bevel=0.0))
        parts.append(box("rail2", (4.0, 0.05, 0.05), (0, y, 0.5), "metal", bevel=0.0))
        for x in (-1.9, 0.0, 1.9):
            parts.append(box("post", (0.06, 0.06, 1.0), (x, y, 0.5), "metal", bevel=0.0))
    join(parts, "fx_catwalk")
    export("fx_catwalk")


@prop("fx_ring")
def fx_ring():
    """The processing ring: a broad glowing hoop on a pedestal with a glass column rising
    from it into the pipes. A pony steps into the light; nothing more is ever shown."""
    join([cyl("plinth", 1.8, 0.4, (0, 0, 0.2), "metal_dark", verts=32, bevel=0.03),
          torus("ring", 1.6, 0.22, (0, 0, 1.9), "gold", rot=(math.radians(90), 0, 0)),
          torus("halo", 1.6, 0.08, (0, 0, 1.9), "glass", rot=(math.radians(90), 0, 0)),
          cyl("column", 0.4, 6.0, (0, 0, 6.5), "glass", verts=16),
          cyl("cap", 0.7, 0.5, (0, 0, 9.6), "gold", verts=16)], "fx_ring")
    export("fx_ring")


@prop("fx_stall")
def fx_stall():
    """A holding stall: a low pen of bars with a tag board (long-term holding)."""
    parts = [box("floor", (2.0, 2.0, 0.1), (0, 0, 0.05), "metal_dark", bevel=0.01)]
    for i in range(7):
        parts.append(cyl("bar%d" % i, 0.04, 1.8, (-0.9 + i * 0.3, -1.0, 0.9), "metal", verts=8))
    parts.append(box("top", (2.0, 0.08, 0.1), (0, -1.0, 1.8), "metal", bevel=0.0))
    parts.append(box("tag", (0.5, 0.04, 0.3), (0.6, -1.05, 1.5), "white", bevel=0.01))
    join(parts, "fx_stall")
    export("fx_stall")


@prop("fx_lever")
def fx_lever():
    """The control console. The lever itself is fx_lever_handle, so it can be pulled."""
    join([box("desk", (2.4, 1.0, 1.0), (0, 0, 0.5), "metal_dark", bevel=0.05),
          box("panel", (2.2, 0.1, 0.8), (0, -0.25, 1.3), "metal", bevel=0.03, rot=(math.radians(-25), 0, 0)),
          ball("lampR", 0.08, (-0.7, -0.35, 1.4), "red", subdiv=1),
          ball("lampG", 0.08, (-0.45, -0.35, 1.4), "leaf", subdiv=1),
          ball("lampB", 0.08, (-0.2, -0.35, 1.4), "brightsky", subdiv=1),
          cyl("socket", 0.15, 0.2, (0.6, 0, 1.05), "gold", verts=12)], "fx_lever")
    export("fx_lever")


@prop("fx_lever_handle")
def fx_lever_handle():
    join([cyl("stick", 0.05, 0.9, (0, 0, 0.45), "metal", verts=10), ball("knob", 0.13, (0, 0, 0.95), "red")], "fx_lever_handle")
    export("fx_lever_handle")


@prop("fx_counter")
def fx_counter():
    """The gift shop counter with a shelf of Rainbow Dye bottles."""
    parts = [box("counter", (3.0, 0.8, 1.0), (0, 0, 0.5), "white", bevel=0.05),
             box("top", (3.1, 0.9, 0.08), (0, 0, 1.02), "gold", bevel=0.02),
             box("shelf", (3.0, 0.4, 0.06), (0, 0.9, 1.6), "wood", bevel=0.01),
             box("shelf2", (3.0, 0.4, 0.06), (0, 0.9, 2.2), "wood", bevel=0.01)]
    cols = ["red", "gold", "straw", "leaf", "brightsky", "lilac", "pink"]
    for row, z in enumerate((1.75, 2.35)):
        for i in range(9):
            parts.append(cyl("b%d_%d" % (row, i), 0.08, 0.26, (-1.3 + i * 0.32, 0.9, z), cols[(i + row) % 7], verts=10))
    join(parts, "fx_counter")
    export("fx_counter")


@prop("fx_poster")
def fx_poster():
    """A framed poster board (the image is a texture made in game)."""
    join([box("frame", (1.6, 0.08, 2.2), (0, 0, 0), "gold", bevel=0.03),
          box("board", (1.4, 0.1, 2.0), (0, -0.02, 0), "cream", bevel=0.0)], "fx_poster")
    export("fx_poster")


@prop("creator_stage")
def creator_stage():
    """The character creator's stage: a round grassy hillock with daisies and a scrap of
    fence, the pony standing on its crown. Wide enough that the turntable's edge never shows."""
    import random
    rnd = random.Random(12)
    mound = blob("mound", 1.0, (0, 0, -0.55), "leaf", seed=900, lumps=0.05, scale=(3.4, 3.4, 0.6))
    rim = blob("rim", 1.0, (0, 0, -0.75), "leaf_dark", seed=901, lumps=0.06, scale=(3.7, 3.7, 0.55))
    parts = [mound, rim]
    for i in range(22):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(1.2, 3.0)
        x, y = math.cos(a) * r, math.sin(a) * r
        z = 0.02 - (r / 3.4) ** 2 * 0.5
        parts.append(cyl("stem%d" % i, 0.015, 0.12, (x, y, z + 0.06), "leaf_dark", verts=6))
        parts.append(ball("petal%d" % i, 0.06, (x, y, z + 0.14), rnd.choice(["white", "pink", "gold"]),
                          scale=(1, 1, 0.5), subdiv=1))
    for k in range(3):
        x = -2.4 + k * 0.7
        parts.append(box("fpost%d" % k, (0.08, 0.08, 0.6), (x, 2.1, -0.15), "wood", bevel=0.01))
    parts.append(box("frail", (1.6, 0.05, 0.07), (-1.7, 2.1, 0.05), "wood", bevel=0.01))
    join(parts, "creator_stage")
    export("creator_stage")


@prop("fx_ceiling")
def fx_ceiling():
    """A 4 x 4 m ceiling tile, cloud-soft underneath, at z 6 (the wall height)."""
    join([box("slab", (4.0, 4.0, 0.3), (0, 0, 6.15), "cloud_shade", bevel=0.02),
          blob("puff", 1.0, (0, 0, 5.95), "cloud", seed=950, lumps=0.2, scale=(1.7, 1.7, 0.3))], "fx_ceiling")
    export("fx_ceiling")


@prop("fx_ceiling_metal")
def fx_ceiling_metal():
    parts = [box("slab", (4.0, 4.0, 0.3), (0, 0, 6.15), "metal_dark", bevel=0.01)]
    for y in (-1.2, 1.2):
        parts.append(cyl("duct%d" % int(y), 0.25, 4.0, (0, y, 5.7), "metal", verts=12, rot=(0, math.radians(90), 0)))
    join(parts, "fx_ceiling_metal")
    export("fx_ceiling_metal")


@prop("fx_skylight")
def fx_skylight():
    join([box("frame", (4.0, 4.0, 0.3), (0, 0, 6.15), "gold", bevel=0.02),
          box("pane", (3.2, 3.2, 0.06), (0, 0, 6.0), "glass", bevel=0.0)], "fx_skylight")
    export("fx_skylight")


@prop("fx_banner")
def fx_banner():
    """A tall hanging banner in rainbow stripes with a gold rod and a swallowtail hem."""
    cols = ["red", "gold", "straw", "leaf", "brightsky", "lilac"]
    parts = [cyl("rod", 0.05, 1.5, (0, 0, 0), "gold", verts=10, rot=(0, math.radians(90), 0))]
    for i, c in enumerate(cols):
        parts.append(box("stripe%d" % i, (1.3, 0.04, 0.42), (0, 0, -0.25 - i * 0.42), c, bevel=0.0))
    for x in (-0.33, 0.33):
        parts.append(box("tail", (0.64, 0.04, 0.5), (x, 0, -2.75), "lilac", bevel=0.0, rot=(0, math.radians(18 if x < 0 else -18), 0)))
    join(parts, "fx_banner")
    export("fx_banner")


@prop("fx_runner")
def fx_runner():
    """A 4 m carpet runner in rainbow stripes down the middle of a public room."""
    cols = ["red", "gold", "leaf", "brightsky", "lilac"]
    parts = [box("edge", (1.8, 4.0, 0.03), (0, 0, 0.015), "gold", bevel=0.0)]
    for i, c in enumerate(cols):
        parts.append(box("band%d" % i, (0.3, 4.0, 0.04), (-0.6 + i * 0.3, 0, 0.02), c, bevel=0.0))
    join(parts, "fx_runner")
    export("fx_runner")


@prop("fx_planter")
def fx_planter():
    """A gold pot with a cloud-shaped topiary: the public rooms' cheer."""
    join([cyl("pot", 0.45, 0.6, (0, 0, 0.3), "gold", r2=0.35, verts=16, bevel=0.03),
          blob("cloud", 0.55, (0, 0, 1.15), "cloud", seed=960, lumps=0.3, scale=(1.2, 1.2, 0.9)),
          blob("cloud2", 0.35, (0.3, 0.1, 1.55), "cloud_shade", seed=961, lumps=0.3)], "fx_planter")
    export("fx_planter")


@prop("fx_lamp_hanging")
def fx_lamp_hanging():
    join([cyl("cord", 0.02, 1.4, (0, 0, 5.3), "metal_dark", verts=6),
          cyl("shade", 0.5, 0.35, (0, 0, 4.5), "metal", r2=0.15, verts=16),
          ball("bulb", 0.14, (0, 0, 4.3), "glass", subdiv=1)], "fx_lamp_hanging")
    export("fx_lamp_hanging")


@prop("fx_tank")
def fx_tank():
    """A tall glass tank of distilled spectrum: rainbow bands of colour inside, gold collars,
    pipes off the top. The thing the Works makes, standing in rows where you can see it."""
    cols = ["red", "gold", "leaf", "brightsky", "lilac"]
    parts = [cyl("base", 0.95, 0.4, (0, 0, 0.2), "metal_dark", verts=24, bevel=0.04),
             cyl("cap", 0.95, 0.35, (0, 0, 3.45), "metal_dark", verts=24, bevel=0.04),
             cyl("collarA", 1.0, 0.12, (0, 0, 0.45), "gold", verts=24),
             cyl("collarB", 1.0, 0.12, (0, 0, 3.22), "gold", verts=24)]
    for i, c in enumerate(cols):
        parts.append(cyl("band%d" % i, 0.78, 0.5, (0, 0, 0.75 + i * 0.5), c, verts=24))
    # The glass is open struts, not a solid pane: the toon shader draws opaque, and the
    # colour inside is the point.
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        parts.append(cyl("strut%d" % k, 0.06, 2.8, (math.cos(a) * 0.86, math.sin(a) * 0.86, 1.85), "metal", verts=8))
    parts.append(cyl("pipe", 0.16, 1.6, (0, 0, 4.3), "metal", verts=12))
    parts.append(cyl("valve", 0.32, 0.14, (0, 0, 3.9), "gold", verts=16))
    join(parts, "fx_tank")
    export("fx_tank")


@prop("fx_console")
def fx_console():
    """A control desk: a sloped panel of dials and coloured buttons, a little gauge screen."""
    parts = [box("desk", (2.2, 0.9, 1.0), (0, 0, 0.5), "metal_dark", bevel=0.04),
             box("panel", (2.2, 0.75, 0.12), (0, -0.1, 1.08), "metal", bevel=0.02, rot=(math.radians(-28), 0, 0)),
             box("screen", (0.8, 0.08, 0.55), (0, 0.32, 1.45), "iron", bevel=0.02),
             box("glow", (0.66, 0.02, 0.4), (0, 0.27, 1.45), "teal", bevel=0.0)]
    cols = ["red", "gold", "leaf", "brightsky", "lilac", "pink"]
    for i, c in enumerate(cols):
        parts.append(cyl("btn%d" % i, 0.07, 0.06, (-0.75 + i * 0.3, -0.18, 1.12), c, verts=12,
                         rot=(math.radians(-28), 0, 0)))
    for k in range(2):
        parts.append(cyl("dial%d" % k, 0.13, 0.05, (-0.75 + k * 1.5, 0.05, 1.22), "cream", verts=16,
                         rot=(math.radians(-28), 0, 0)))
    join(parts, "fx_console")
    export("fx_console")


@prop("fx_canisters")
def fx_canisters():
    """A metal rack of small spectrum canisters, one colour to a shelf: the Works' output,
    crated for Cloudsdale."""
    cols = ["red", "gold", "leaf", "brightsky"]
    parts = [box("post%d" % i, (0.08, 0.08, 2.2), (x, y, 1.1), "metal_dark", bevel=0.0)
             for i, (x, y) in enumerate([(-1.0, -0.3), (1.0, -0.3), (-1.0, 0.3), (1.0, 0.3)])]
    for k, c in enumerate(cols):
        z = 0.25 + k * 0.55
        parts.append(box("shelf%d" % k, (2.1, 0.7, 0.05), (0, 0, z), "metal", bevel=0.0))
        for j in range(5):
            parts.append(cyl("can%d_%d" % (k, j), 0.13, 0.36, (-0.8 + j * 0.4, 0, z + 0.21), c, verts=12, bevel=0.01))
    join(parts, "fx_canisters")
    export("fx_canisters")


@prop("fx_crates")
def fx_crates():
    """Three stacked shipping crates stencilled with the Corporation's cloud mark."""
    parts = []
    for i, (x, y, z, w) in enumerate([(0, 0, 0.45, 0.9), (1.0, 0.1, 0.45, 0.9), (0.5, 0.05, 1.35, 0.9)]):
        parts.append(box("crate%d" % i, (w, w, w), (x, y, z), "metal", bevel=0.03))
        parts.append(box("band%d" % i, (w + 0.02, w + 0.02, 0.1), (x, y, z), "metal_dark", bevel=0.0))
        parts.append(box("mark%d" % i, (0.35, 0.02, 0.22), (x, y - w / 2 - 0.01, z + 0.2), "gold", bevel=0.0))
    join(parts, "fx_crates")
    export("fx_crates")


@prop("spike")
def spike():
    """Spike the baby dragon (for Damon): a big round head and snout, a pear of a body with a
    pale green belly, stubby arms and legs, a long curling tail with a spade tip, green spines
    down his head and back, green ear frills, big green eyes. Faces -Y (the front view)."""
    P, B, G = "spike_purple", "spike_belly", "spike_green"
    parts = [
        ball("head", 0.27, (0, 0, 0.8), P, scale=(1.0, 1.0, 0.95), subdiv=3),
        ball("snout", 0.17, (0, -0.21, 0.73), P, scale=(1.05, 1.0, 0.78), subdiv=3),
        ball("jaw", 0.13, (0, -0.17, 0.64), B, scale=(1.1, 0.9, 0.55), subdiv=2),
        ball("body", 0.22, (0, 0.02, 0.42), P, scale=(1.0, 0.9, 1.25), subdiv=3),
        ball("belly", 0.18, (0, -0.08, 0.4), B, scale=(0.9, 0.62, 1.15), subdiv=3),
    ]
    for sx in (-1, 1):
        parts += [
            ball("thigh%d" % sx, 0.11, (0.12 * sx, 0.0, 0.2), P, subdiv=2),
            ball("foot%d" % sx, 0.09, (0.14 * sx, -0.07, 0.05), P, scale=(1.0, 1.55, 0.6), subdiv=2),
            ball("arm%d" % sx, 0.06, (0.2 * sx, -0.05, 0.47), P, scale=(1.0, 1.0, 1.8), subdiv=2),
            ball("hand%d" % sx, 0.055, (0.22 * sx, -0.1, 0.36), P, subdiv=2),
            # Ear frills: green fins swept back from the sides of the head.
            cyl("frill%d" % sx, 0.09, 0.22, (0.27 * sx, 0.06, 0.88), G, verts=10, r2=0.0,
                rot=(math.radians(-20), math.radians(70 * sx), 0)),
            # Eyes: a tall white, a green iris, a black pupil, a highlight.
            ball("eye%d" % sx, 0.1, (0.11 * sx, -0.215, 0.85), "eye_white", scale=(0.85, 0.45, 1.2), subdiv=2),
            ball("iris%d" % sx, 0.068, (0.115 * sx, -0.262, 0.84), "eye_green", scale=(0.9, 0.35, 1.15), subdiv=2),
            ball("pupil%d" % sx, 0.04, (0.118 * sx, -0.286, 0.835), "pupil", scale=(0.9, 0.3, 1.2), subdiv=1),
            ball("glint%d" % sx, 0.017, (0.138 * sx, -0.3, 0.87), "eye_white", subdiv=1),
        ]
    # Spines: down the head and the back, biggest at the crown.
    for k, (y, z, r, tilt) in enumerate([(0.05, 1.06, 0.07, -10), (0.18, 1.0, 0.065, 20), (0.26, 0.88, 0.055, 45),
                                         (0.24, 0.62, 0.05, 70), (0.24, 0.47, 0.045, 80), (0.22, 0.33, 0.04, 85)]):
        parts.append(cyl("spine%d" % k, r, r * 2.6, (0, y, z), G, verts=8, r2=0.0, rot=(math.radians(tilt), 0, 0)))
    # The tail: a curl of shrinking beads out behind him, a spade at the tip.
    pts = [(0.0, 0.2, 0.24, 0.085), (0.04, 0.32, 0.17, 0.07), (0.1, 0.43, 0.13, 0.06), (0.17, 0.52, 0.13, 0.05),
           (0.23, 0.58, 0.17, 0.042), (0.27, 0.6, 0.23, 0.035)]
    for k, (x, y, z, r) in enumerate(pts):
        parts.append(ball("tail%d" % k, r, (x, y, z), P, subdiv=2))
    parts.append(cyl("spade", 0.07, 0.12, (0.29, 0.6, 0.31), G, verts=4, r2=0.0, rot=(0, 0, math.radians(45))))
    join(parts, "spike")
    export("spike")


def text_mesh(name, body, size, loc, color, depth=0.06, rot=(math.radians(90), 0, 0)):
    bpy.ops.object.text_add(location=loc, rotation=rot)
    o = bpy.context.active_object
    o.data.body = body
    o.data.size = size
    o.data.extrude = depth
    o.data.align_x = "CENTER"
    o.data.align_y = "CENTER"
    bpy.ops.object.convert(target="MESH")
    o = bpy.context.active_object
    o.name = name
    return finish(o, color, smooth=False)


@prop("spectra_palace")
def spectra_palace():
    """The Spectra Palace on the Strip, Las Pegasus by way of Ponyville: a purple hall banded in
    gold, four towers with gold onion domes, a pink dome with a star on top, a columned
    portico, and an arched marquee lit with bulbs. 14 m by 9 m to match its Building shell;
    the doorway (3.2 m by 3 m, front, -Y) is left open and recessed. Faces -Y."""
    W, D = 11.6, 7.2
    parts = [
        box("hall", (W, D, 4.4), (0, 0, 2.2), "palace_purple", bevel=0.12),
        box("plinthband", (W + 0.3, D + 0.3, 0.45), (0, 0, 0.22), "gold", bevel=0.05),
        box("cornice", (W + 0.4, D + 0.4, 0.35), (0, 0, 4.55), "gold", bevel=0.05),
        box("roof", (W - 0.6, D - 0.6, 0.5), (0, 0, 4.95), "palace_purple", bevel=0.1),
        ball("dome", 2.4, (0, 0.4, 5.2), "palace_pink", scale=(1, 1, 0.85), subdiv=3),
        cyl("domering", 2.45, 0.25, (0, 0.4, 5.25), "gold", verts=32),
        cyl("spire", 0.18, 1.2, (0, 0.4, 7.6), "gold", verts=12),
        ball("finial", 0.32, (0, 0.4, 8.3), "gold", subdiv=2),
    ]
    # Towers at the four corners, each with an onion dome.
    for x in (-W / 2, W / 2):
        for y in (-D / 2, D / 2):
            parts += [
                cyl("tower", 0.95, 5.6, (x, y, 2.8), "palace_purple", verts=20, bevel=0.03),
                cyl("tband", 1.02, 0.3, (x, y, 4.6), "gold", verts=20),
                cyl("tband2", 1.02, 0.25, (x, y, 0.4), "gold", verts=20),
                ball("onion", 1.0, (x, y, 6.2), "gold", scale=(1, 1, 1.15), subdiv=3),
                cyl("tip", 0.3, 0.9, (x, y, 7.4), "gold", r2=0.0, verts=10),
            ]
    # The doorway: a recess, gold-framed, with the red carpet running out of it.
    front = -D / 2
    parts += [
        box("recess", (3.4, 0.6, 3.2), (0, front - 0.02, 1.6), "palace_dark", bevel=0.0),
        box("doorframeL", (0.3, 0.4, 3.4), (-1.85, front - 0.15, 1.7), "gold", bevel=0.03),
        box("doorframeR", (0.3, 0.4, 3.4), (1.85, front - 0.15, 1.7), "gold", bevel=0.03),
        box("carpet", (2.6, 1.6, 0.05), (0, front - 0.75, 0.03), "palace_red", bevel=0.0),
    ]
    # The portico: four white columns, a gold pediment over them.
    for x in (-3.4, -2.2, 2.2, 3.4):
        parts += [cyl("column", 0.28, 3.9, (x, front - 0.75, 1.95), "white", verts=16),
                  cyl("capital", 0.4, 0.25, (x, front - 0.75, 3.95), "gold", verts=16),
                  cyl("base", 0.4, 0.2, (x, front - 0.75, 0.1), "gold", verts=16)]
    parts += [box("architrave", (7.8, 1.0, 0.45), (0, front - 0.75, 4.2), "gold", bevel=0.04)]
    # The marquee: an arched pink sign with the name in gold, ringed with bulbs.
    parts.append(box("marquee", (6.4, 0.3, 1.5), (0, front - 1.05, 5.1), "palace_pink", bevel=0.1))
    parts.append(cyl("arch", 3.2, 0.3, (0, front - 1.05, 5.8), "palace_pink", verts=32, rot=(math.radians(90), 0, 0)))
    parts.append(text_mesh("name", "SPECTRA PALACE", 0.72, (0, front - 1.25, 5.25), "gold"))
    for k in range(18):
        a = math.pi * k / 17.0
        parts.append(ball("bulb%d" % k, 0.09, (math.cos(a) * 3.3, front - 1.23, 5.8 + math.sin(a) * 1.2 - 0.05), "lit_bulb", subdiv=1))
    for k in range(9):
        parts.append(ball("lbulb%d" % k, 0.08, (-3.1 + k * 0.775, front - 1.23, 4.42), "lit_bulb", subdiv=1))
    # THE SIDES AND BACK (2026-12-22: from the track they were three blank purple slabs):
    # arched windows lit gold inside a gold frame, a scalloped pink awning over each, gold
    # pilasters between them, a string of bulbs under the cornice.
    def wall(px, py, yaw, spots, posts, half):
        c, sn = math.cos(yaw), math.sin(yaw)

        def put(u, out):  # u along the wall, out from it
            return px + u * c + out * sn, py + u * sn - out * c

        flat = (math.radians(90), 0, yaw)
        for u in spots:
            for (w, h, out, col) in ((1.24, 1.75, 0.04, "gold"), (1.0, 1.6, 0.08, "lit_pane")):
                x, y = put(u, out)
                parts.append(box("win", (w, 0.1, h), (x, y, 1.05 + h / 2 - (0.12 if col == "gold" else 0.0)), col, bevel=0.0, rot=(0, 0, yaw)))
                parts.append(cyl("winarch", w / 2, 0.1, (x, y, 2.65), col, verts=24, rot=flat))
            x, y = put(u, 0.14)
            parts.append(box("mullion", (0.07, 0.06, 2.0), (x, y, 2.05), "gold", bevel=0.0, rot=(0, 0, yaw)))
            parts.append(box("transom", (1.0, 0.06, 0.07), (x, y, 2.1), "gold", bevel=0.0, rot=(0, 0, yaw)))
            x, y = put(u, 0.2)
            parts.append(box("sill", (1.5, 0.4, 0.14), (x, y, 0.95), "gold", bevel=0.03, rot=(0, 0, yaw)))
            for k in range(5):
                x, y = put(u - 0.68 + k * 0.34, 0.3)
                parts.append(ball("scallop", 0.2, (x, y, 3.32), "palace_pink" if k % 2 == 0 else "white", scale=(1, 1, 0.8), subdiv=2))
            x, y = put(u, 0.2)
            parts.append(box("awning", (1.75, 0.42, 0.2), (x, y, 3.45), "palace_pink", bevel=0.06, rot=(0, 0, yaw)))
        for u in posts:
            x, y = put(u, 0.05)
            parts.append(box("pilaster", (0.34, 0.24, 3.9), (x, y, 2.3), "gold", bevel=0.04, rot=(0, 0, yaw)))
            x, y = put(u, 0.1)
            parts.append(box("pilcap", (0.54, 0.4, 0.22), (x, y, 4.2), "gold", bevel=0.04, rot=(0, 0, yaw)))
        n = int(half * 2 / 0.6)
        for k in range(n + 1):
            x, y = put(-half + k * half * 2 / n, 0.24)
            parts.append(ball("sbulb", 0.08, (x, y, 4.3), "lit_bulb", subdiv=1))

    wall(W / 2, 0, math.radians(90), (-1.3, 1.3), (0.0,), 2.5)
    wall(-W / 2, 0, math.radians(-90), (-1.3, 1.3), (0.0,), 2.5)
    wall(0, D / 2, math.radians(180), (-3.6, -1.2, 1.2, 3.6), (-2.4, 0.0, 2.4), 4.6)
    # Gold stars on the facade either side of the door.
    for x in (-5.0, 5.0):
        parts.append(cyl("star", 0.55, 0.12, (x, front - 0.08, 3.0), "gold", verts=5, rot=(math.radians(90), 0, 0)))
        parts.append(cyl("star2", 0.55, 0.12, (x, front - 0.1, 3.0), "gold", verts=5,
                         rot=(math.radians(90), math.radians(36), 0)))
    join(parts, "spectra_palace")  # (then tools/flat_faces.py on the file: its large flat faces are lit by their own way)
    export("spectra_palace")


@prop("mailbox")
def mailbox():
    """The Company's mailbox by the ranch door (game/world/mailbox.gd), without its flag: the
    flag is the game's own node so it can stand up when post is waiting. Sized to the
    script's numbers: a 1.05 m post, a 0.34 m by 0.52 m box with a rounded top whose lid
    stands about 1.31 m. Faces -Y (the door), flag side +X."""
    parts = [
        box("post", (0.10, 0.10, 1.05), (0, 0, 0.525), "wood", bevel=0.015),
        box("foot", (0.24, 0.24, 0.06), (0, 0, 0.03), "wood", bevel=0.01),
        box("brace", (0.06, 0.30, 0.06), (0, 0, 1.0), "wood", bevel=0.01),
        box("body", (0.34, 0.52, 0.14), (0, 0, 1.12), "company", bevel=0.02),
        cyl("top", 0.17, 0.52, (0, 0, 1.19), "company", verts=24, rot=(math.radians(90), 0, 0)),
        box("door", (0.30, 0.02, 0.26), (0, -0.265, 1.17), "company_dark", bevel=0.01),
        cyl("handle", 0.025, 0.04, (0, -0.285, 1.22), "gold", rot=(math.radians(90), 0, 0)),
        cyl("emblem", 0.07, 0.015, (0.172, 0.0, 1.2), "gold", rot=(0, math.radians(90), 0)),
        cyl("pivot", 0.025, 0.03, (0.18, 0.12, 1.21), "metal", rot=(0, math.radians(90), 0)),
    ]
    join(parts, "mailbox")
    export("mailbox")


# --- the Spectra Palace, inside (game/world/palace_interior.gd) ----------------------------
# THE HALL YOU WALK INTO (owner playtest 2026-10-25: "spectra palace not real yet?"). Every
# piece faces -Y like the rest of this file, so in Godot (glTF, +Y up) each one faces +Z and
# palace_interior.gd turns it into place. The hall's own numbers are palace_interior.gd's:
# 24 m by 32 m inside, 7.5 m to the ceiling, the door in the -Y wall.

PC_HW, PC_HD, PC_H = 12.0, 16.0, 7.5


def cut(obj, co, no):
    """Keep the half of `obj` on the far side of the plane (point `co`, normal `no`) from the
    normal, and cap the cut. Location is applied first so the plane is in world metres."""
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    res = bmesh.ops.bisect_plane(bm, geom=geom, plane_co=co, plane_no=no, clear_outer=True)
    edges = [e for e in res["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
    if edges:
        bmesh.ops.holes_fill(bm, edges=edges, sides=0)
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()
    return obj


def sector(name, r0, r1, a0, a1, y0, y1, color, seg=4):
    """An annular slice of a disc in the XZ plane (a wheel pocket), from angle a0 to a1."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rings = []
    for k in range(seg + 1):
        a = a0 + (a1 - a0) * k / seg
        c, s = math.cos(a), math.sin(a)
        rings.append([bm.verts.new((r * c, y, r * s)) for (r, y) in ((r0, y0), (r1, y0), (r1, y1), (r0, y1))])
    for k in range(seg):
        A, B = rings[k], rings[k + 1]
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((A[i], A[j], B[j], B[i]))
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    return finish(obj, color, smooth=False)


def rod(name, a, b, r, color, verts=10):
    """A cylinder from point a to point b (neon tubes, ropes, bars)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_euler()
    return cyl(name, r, d.length, tuple((a + b) * 0.5), color, verts=verts, rot=tuple(rot))


def tube(name, pts, r, color, closed=False):
    """A tube along a polyline, a ball at every joint so the bends read as one bent tube."""
    parts = []
    seq = list(pts) + ([pts[0]] if closed else [])
    for i in range(len(seq) - 1):
        parts.append(rod(name, seq[i], seq[i + 1], r, color))
    for p in pts:
        parts.append(ball(name + "_j", r, p, color, subdiv=1))
    return parts


def bulbs_rect(cx, y, cz, w, h, n_w, n_h, r=0.035):
    out = []
    for i in range(n_w):
        x = cx - w / 2 + w * i / (n_w - 1)
        out.append(ball("bulb", r, (x, y, cz + h / 2), "glow_bulb", subdiv=1))
        out.append(ball("bulb", r, (x, y, cz - h / 2), "glow_bulb", subdiv=1))
    for k in range(1, n_h - 1):
        z = cz - h / 2 + h * k / (n_h - 1)
        out.append(ball("bulb", r, (cx - w / 2, y, z), "glow_bulb", subdiv=1))
        out.append(ball("bulb", r, (cx + w / 2, y, z), "glow_bulb", subdiv=1))
    return out


@prop("pc_hall")
def pc_hall():
    """The hall itself: a parquet floor under a patterned carpet, plum walls with a wine
    wainscot, velvet pilasters with gold capitals and lit sconces, gold framed panels, a neon
    band, and a coffered ceiling scattered with tiny lights. Inside faces at x = +-12, y = +-16."""
    hw, hd, H = PC_HW, PC_HD, PC_H
    p = [box("slab", (hw * 2 + 0.8, hd * 2 + 0.8, 0.3), (0, 0, -0.15), "parquet", bevel=0.0)]
    # Parquet seams round the border band, every 0.6 m.
    k = -hw + 0.3
    while k < hw:
        for y in (-hd + 1.1, hd - 1.1):
            p.append(box("seam", (0.03, 2.1, 0.006), (k, y, 0.003), "parquet_dark", bevel=0.0))
        k += 0.6
    k = -hd + 0.3
    while k < hd:
        for x in (-hw + 1.1, hw - 1.1):
            p.append(box("seam", (2.1, 0.03, 0.006), (x, k, 0.003), "parquet_dark", bevel=0.0))
        k += 0.6
    # The carpet, its two borders, and its diamonds.
    cw, cd = hw * 2 - 4.4, hd * 2 - 4.4
    p.append(box("carpet", (cw, cd, 0.04), (0, 0, 0.02), "carpet", bevel=0.0))
    for inset, wdt, col in ((0.3, 0.14, "gold"), (0.65, 0.22, "carpet_pink")):
        p.append(box("bx", (cw - inset * 2, wdt, 0.012), (0, cd / 2 - inset, 0.045), col, bevel=0.0))
        p.append(box("bx", (cw - inset * 2, wdt, 0.012), (0, -cd / 2 + inset, 0.045), col, bevel=0.0))
        p.append(box("by", (wdt, cd - inset * 2, 0.012), (cw / 2 - inset, 0, 0.045), col, bevel=0.0))
        p.append(box("by", (wdt, cd - inset * 2, 0.012), (-cw / 2 + inset, 0, 0.045), col, bevel=0.0))
    step = 2.2
    nx, ny = int((cw - 2.4) / step), int((cd - 2.4) / step)
    for i in range(nx + 1):
        for j in range(ny + 1):
            x = -(nx * step) / 2 + i * step
            y = -(ny * step) / 2 + j * step
            if abs(x) < 2.0:
                continue
            p.append(box("dia", (0.9, 0.9, 0.012), (x, y, 0.046), "carpet_pink", bevel=0.0, rot=(0, 0, math.radians(45))))
            p.append(box("dot", (0.28, 0.28, 0.014), (x, y, 0.05), "gold", bevel=0.0, rot=(0, 0, math.radians(45))))
            if i < nx and j < ny:
                p.append(box("pip", (0.16, 0.16, 0.012), (x + step / 2, y + step / 2, 0.046), "orchid", bevel=0.0,
                             rot=(0, 0, math.radians(45))))
    # The runner, door to wheel stage, gold edged.
    p.append(box("runner", (3.0, hd + 8.4, 0.016), (0, (-hd + 8.4) / 2, 0.05), "runner_red", bevel=0.0))
    for x in (-1.5, 1.5):
        p.append(box("runner_edge", (0.12, hd + 8.4, 0.018), (x, (-hd + 8.4) / 2, 0.052), "gold", bevel=0.0))
    for j in range(9):
        y = -hd + 1.6 + j * 2.6
        p.append(box("runner_star", (0.5, 0.5, 0.018), (0, y, 0.054), "gold", bevel=0.0, rot=(0, 0, math.radians(45))))
    # Walls: the shells, then the dressing on each inside face. `faces` is (centre, inward
    # normal, length along the wall).
    p.append(box("wall_w", (0.4, hd * 2 + 0.8, H), (-hw - 0.2, 0, H / 2), "wall_plum", bevel=0.0))
    p.append(box("wall_e", (0.4, hd * 2 + 0.8, H), (hw + 0.2, 0, H / 2), "wall_plum", bevel=0.0))
    p.append(box("wall_n", (hw * 2 + 0.8, 0.4, H), (0, hd + 0.2, H / 2), "wall_plum", bevel=0.0))
    p.append(box("wall_s", (hw * 2 + 0.8, 0.4, H), (0, -hd - 0.2, H / 2), "wall_plum", bevel=0.0))
    faces = [((-hw, 0), (1, 0), hd * 2), ((hw, 0), (-1, 0), hd * 2), ((0, hd), (0, -1), hw * 2), ((0, -hd), (0, 1), hw * 2)]
    for (cx, cy), (nx_, ny_), length in faces:
        along_x = nx_ == 0

        def slab(name, depth, height, z, col, off=0.0, ln=None):
            ln = length if ln is None else ln
            size = (ln, depth, height) if along_x else (depth, ln, height)
            loc = (cx + nx_ * (depth / 2 + off), cy + ny_ * (depth / 2 + off), z)
            return box(name, size, loc, col, bevel=0.0)

        p.append(slab("wainscot", 0.05, 1.3, 0.65, "wainscot"))
        p.append(slab("rail", 0.12, 0.1, 1.35, "gold"))
        p.append(slab("skirting", 0.09, 0.22, 0.11, "plum_dark"))
        p.append(slab("crown", 0.3, 0.36, H - 0.18, "gold"))
        p.append(slab("crown2", 0.16, 0.12, H - 0.5, "wine"))
        for z, col in ((6.0, "glow_pink"), (5.78, "glow_cyan")):
            a = (cx + nx_ * 0.12 - (length / 2 - 0.3) * (1 if along_x else 0), cy + ny_ * 0.12 - (length / 2 - 0.3) * (0 if along_x else 1), z)
            b = (cx + nx_ * 0.12 + (length / 2 - 0.3) * (1 if along_x else 0), cy + ny_ * 0.12 + (length / 2 - 0.3) * (0 if along_x else 1), z)
            p.append(rod("neon", a, b, 0.045, col, verts=8))
        # Pilasters every 4 m, panels between them.
        n = int(length / 4)
        for i in range(n + 1):
            t = -length / 2 + i * 4.0
            # The end walls keep their middles clear: the doors in the south one, the wheel
            # against the north one.
            if abs(t) > length / 2 - 0.2 or (along_x and abs(t) < 0.5):
                continue
            # The east wall's two ends are the cage and the racing booth, which stand flush
            # against it: no pilaster or sconce pokes through their backs.
            if cx > 0 and not along_x and abs(t) > 6.4:
                continue
            px, py = (cx + t, cy) if along_x else (cx, cy + t)
            w = (0.7, 0.22) if along_x else (0.22, 0.7)
            p.append(box("pilaster", (w[0], w[1], H - 0.9), (px + nx_ * 0.11, py + ny_ * 0.11, (H - 0.9) / 2 + 0.2), "velvet", bevel=0.02))
            wc = (0.86, 0.32) if along_x else (0.32, 0.86)
            p.append(box("capital", (wc[0], wc[1], 0.34), (px + nx_ * 0.16, py + ny_ * 0.16, H - 0.8), "gold", bevel=0.03))
            p.append(box("pbase", (wc[0], wc[1], 0.4), (px + nx_ * 0.16, py + ny_ * 0.16, 0.2), "gold", bevel=0.03))
            # A sconce: a gold cup and a lit bulb, standing off the pilaster's face.
            sx, sy = px + nx_ * 0.38, py + ny_ * 0.38
            p.append(cyl("sconce_arm", 0.04, 0.3, (px + nx_ * 0.3, py + ny_ * 0.3, 3.35), "gold", verts=8,
                         rot=(math.radians(90), 0, 0) if along_x else (0, math.radians(90), 0)))
            p.append(cyl("sconce", 0.2, 0.22, (sx, sy, 3.45), "gold", verts=16, r2=0.12, rot=(math.radians(180), 0, 0)))
            p.append(ball("sconce_bulb", 0.13, (sx, sy, 3.66), "glow_bulb", subdiv=2))
        for i in range(n):
            t = -length / 2 + i * 4.0 + 2.0
            if abs(t) > length / 2 - 1.0 or (along_x and abs(t) < 3.0):
                continue
            px, py = (cx + t, cy) if along_x else (cx, cy + t)
            fw, fh, fz = 2.7, 3.1, 3.45
            panel = (fw, 0.04, fh) if along_x else (0.04, fw, fh)
            p.append(box("panel", panel, (px + nx_ * 0.04, py + ny_ * 0.04, fz), "panel_ruby", bevel=0.0))
            for dz in (-fh / 2, fh / 2):
                sz = (fw + 0.1, 0.06, 0.07) if along_x else (0.06, fw + 0.1, 0.07)
                p.append(box("frame", sz, (px + nx_ * 0.07, py + ny_ * 0.07, fz + dz), "gold", bevel=0.0))
            for dt in (-fw / 2, fw / 2):
                sz = (0.07, 0.06, fh) if along_x else (0.06, 0.07, fh)
                qx, qy = (px + dt, py) if along_x else (px, py + dt)
                p.append(box("frame", sz, (qx + nx_ * 0.07, qy + ny_ * 0.07, fz), "gold", bevel=0.0))
            # A diamond medallion in every panel.
            rot = (0, math.radians(45), 0) if along_x else (math.radians(45), 0, 0)
            md = (0.5, 0.05, 0.5) if along_x else (0.05, 0.5, 0.5)
            p.append(box("medallion", md, (px + nx_ * 0.08, py + ny_ * 0.08, fz), "orchid", bevel=0.0, rot=rot))
            md2 = (0.24, 0.06, 0.24) if along_x else (0.06, 0.24, 0.24)
            p.append(box("medallion2", md2, (px + nx_ * 0.1, py + ny_ * 0.1, fz), "gold", bevel=0.0, rot=rot))
    # The ceiling: a slab, a grid of wine beams with gold soffits, a scatter of tiny lights.
    p.append(box("ceiling", (hw * 2 + 0.8, hd * 2 + 0.8, 0.4), (0, 0, H + 0.2), "ink", bevel=0.0))
    for k in range(-2, 3):
        p.append(box("beam_x", (hw * 2, 0.4, 0.42), (0, k * 6.4, H - 0.21), "plum", bevel=0.0))
        p.append(box("soffit_x", (hw * 2, 0.12, 0.03), (0, k * 6.4, H - 0.43), "gold", bevel=0.0))
    for k in range(-2, 3):
        p.append(box("beam_y", (0.4, hd * 2, 0.42), (k * 6.0, 0, H - 0.21), "plum", bevel=0.0))
        p.append(box("soffit_y", (0.12, hd * 2, 0.03), (k * 6.0, 0, H - 0.43), "gold", bevel=0.0))
    import random
    rnd = random.Random(7)
    for _ in range(260):
        x, y = rnd.uniform(-hw + 0.4, hw - 0.4), rnd.uniform(-hd + 0.4, hd - 0.4)
        p.append(ball("star", rnd.uniform(0.025, 0.05), (x, y, H - 0.01), "glow_crystal", subdiv=1))
    for y in (-8.0, 0.0, 7.0):
        p.append(cyl("rosette", 0.9, 0.06, (0, y, H - 0.44), "gold", verts=24))
        p.append(cyl("rosette2", 0.6, 0.08, (0, y, H - 0.48), "wine", verts=24))
    join(p, "pc_hall")
    export("pc_hall")


@prop("pc_column")
def pc_column():
    """A white column banded in gold, like the portico's out front, floor to ceiling."""
    H = PC_H
    p = [box("plinth", (1.2, 1.2, 0.35), (0, 0, 0.175), "plum_dark", bevel=0.04),
         cyl("base", 0.62, 0.3, (0, 0, 0.5), "gold", verts=24, bevel=0.03),
         cyl("shaft", 0.44, H - 1.4, (0, 0, 0.65 + (H - 1.4) / 2), "white", verts=24),
         cyl("band", 0.47, 0.12, (0, 0, 1.4), "gold", verts=24),
         cyl("band2", 0.47, 0.12, (0, 0, H - 1.6), "gold", verts=24),
         cyl("neck", 0.5, 0.22, (0, 0, H - 0.65), "gold", verts=24, bevel=0.02),
         box("abacus", (1.1, 1.1, 0.3), (0, 0, H - 0.4), "gold", bevel=0.04),
         box("abacus2", (1.2, 1.2, 0.15), (0, 0, H - 0.17), "wine", bevel=0.02)]
    for k in range(12):
        a = 2 * math.pi * k / 12
        p.append(cyl("flute", 0.05, H - 3.2, (math.cos(a) * 0.43, math.sin(a) * 0.43, 0.65 + (H - 1.4) / 2), "cloud_shade", verts=6))
    join(p, "pc_column")
    export("pc_column")


def _slot(name, body, glow, sign):
    p = [box("plinth", (0.92, 0.82, 0.3), (0, 0, 0.15), "plum_dark", bevel=0.03),
         box("body", (0.86, 0.6, 1.08), (0, 0.08, 0.84), body, bevel=0.05)]
    for x in (-0.445, 0.445):
        p.append(box("trim", (0.05, 0.64, 1.12), (x, 0.08, 0.84), "gold", bevel=0.015))
    # The reel window: three reels in a gold-and-ink frame, a symbol on each.
    for i, x in enumerate((-0.22, 0.0, 0.22)):
        p.append(cyl("reel%d" % i, 0.15, 0.19, (x, -0.3, 1.1), "cream", verts=24, rot=(0, math.radians(90), 0)))
    p.append(box("backing", (0.7, 0.04, 0.5), (0, -0.2, 1.1), "ink", bevel=0.0))
    for z in (1.1 + 0.25, 1.1 - 0.25):
        p.append(box("bezel", (0.78, 0.07, 0.08), (0, -0.46, z), "gold", bevel=0.02))
    for x in (-0.355, 0.355):
        p.append(box("bezel", (0.08, 0.07, 0.5), (x, -0.46, 1.1), "gold", bevel=0.02))
    for x in (-0.11, 0.11):
        p.append(box("divider", (0.02, 0.32, 0.42), (x, -0.32, 1.1), "ink", bevel=0.0))
    p.append(ball("apple", 0.06, (-0.22, -0.455, 1.1), "red", subdiv=2))
    p.append(ball("leaf", 0.025, (-0.205, -0.45, 1.17), "leaf", scale=(1.4, 0.6, 0.8), subdiv=1))
    p.append(cyl("star", 0.08, 0.03, (0.0, -0.455, 1.1), "gold", verts=5, rot=(math.radians(90), 0, 0)))
    p.append(cyl("star2", 0.08, 0.03, (0.0, -0.457, 1.1), "gold", verts=5, rot=(math.radians(90), math.radians(36), 0)))
    p.append(ball("gem", 0.06, (0.22, -0.455, 1.1), "glow_cyan", scale=(0.8, 0.6, 1.2), subdiv=1))
    p.append(box("payline", (0.68, 0.01, 0.015), (0, -0.47, 1.1), "glow_red", bevel=0.0))
    for z in (1.39, 0.81):
        p.append(box("strip", (0.7, 0.03, 0.03), (0, -0.47, z), glow, bevel=0.0))
    # The deck, the buttons, the coin tray, the lower panel.
    p.append(box("deck", (0.84, 0.32, 0.07), (0, -0.36, 0.76), "plum", bevel=0.02, rot=(math.radians(-14), 0, 0)))
    for x, col in ((-0.24, "glow_pink"), (0.0, "glow_cyan"), (0.24, "glow_gold")):
        p.append(cyl("button", 0.05, 0.05, (x, -0.38, 0.81), col, verts=16))
    p.append(box("tray", (0.56, 0.18, 0.1), (0, -0.33, 0.44), "gold", bevel=0.02))
    p.append(box("tray_well", (0.48, 0.12, 0.05), (0, -0.35, 0.475), "ink", bevel=0.0))
    p.append(box("panel", (0.66, 0.03, 0.26), (0, -0.225, 0.58), "velvet", bevel=0.01))
    p.append(box("panel_dia", (0.16, 0.03, 0.16), (0, -0.24, 0.58), "gold", bevel=0.0, rot=(0, math.radians(45), 0)))
    # The topper: a lit sign with a star on it, ringed with bulbs, a half moon crown on top.
    p.append(box("topper", (0.84, 0.5, 0.42), (0, 0.06, 1.6), "plum", bevel=0.05))
    p.append(box("sign", (0.68, 0.04, 0.28), (0, -0.2, 1.6), sign, bevel=0.01))
    p.append(cyl("sign_star", 0.11, 0.03, (0, -0.225, 1.6), "glow_gold", verts=5, rot=(math.radians(90), 0, 0)))
    p.append(cyl("sign_star2", 0.11, 0.03, (0, -0.227, 1.6), "glow_gold", verts=5, rot=(math.radians(90), math.radians(36), 0)))
    p += bulbs_rect(0, -0.23, 1.6, 0.76, 0.36, 7, 4, r=0.03)
    crown = cyl("crown", 0.32, 0.4, (0, 0.06, 1.81), body, verts=32, rot=(math.radians(90), 0, 0))
    p.append(cut(crown, (0, 0, 1.81), (0, 0, -1)))
    p.append(ball("finial", 0.07, (0, 0.06, 2.15), "glow_gold", subdiv=2))
    # The lever, on her right.
    p.append(cyl("pivot", 0.07, 0.08, (0.47, 0.05, 1.02), "gold", verts=16, rot=(0, math.radians(90), 0)))
    p.append(cyl("rod", 0.022, 0.48, (0.5, 0.05, 1.27), "brass", verts=10))
    p.append(ball("knob", 0.075, (0.5, 0.05, 1.53), "red", subdiv=2))
    join(p, name)
    export(name)


@prop("pc_slot")
def pc_slot():
    """A slot machine for a pony: a pink cabinet, three reels (an apple, a star, a gem) behind a
    gold bezel, lit buttons, a coin tray, a lit topper with a star, and the lever."""
    _slot("pc_slot", "magenta", "glow_pink", "glow_violet")


@prop("pc_slot_b")
def pc_slot_b():
    """The slot machine's sister cabinet, in orchid and cyan, so a row reads as a row of
    machines rather than one machine repeated."""
    _slot("pc_slot_b", "orchid", "glow_cyan", "glow_pink")


@prop("pc_wheel")
def pc_wheel():
    """The prize wheel's face, centred on its own hub so the game can turn it: the house pocket
    and the six colour runs of four, numbered, gold pegs and a rim of bulbs."""
    R0, R1 = 0.36, 1.8
    cols = ["w_red", "w_orange", "w_yellow", "w_green", "w_blue", "w_violet"]
    p = []
    n = 25
    for k in range(n):
        a0 = math.pi / 2 - 2 * math.pi * (k - 0.5) / n
        a1 = math.pi / 2 - 2 * math.pi * (k + 0.5) / n
        col = "w_house" if k == 0 else cols[(k - 1) // 4]
        p.append(sector("pocket%d" % k, R0, R1, a0, a1, -0.08, 0.08, col, seg=3))
        am = (a0 + a1) / 2
        label = "*" if k == 0 else str(k)
        t = text_mesh("num%d" % k, label, 0.2 if k else 0.3, (math.cos(am) * 1.48, -0.1, math.sin(am) * 1.48),
                      "white" if k else "gold", depth=0.02,
                      rot=(math.radians(90), -(am - math.pi / 2), 0))
        p.append(t)
        ae = a0
        p.append(rod("divider", (math.cos(ae) * R0, -0.09, math.sin(ae) * R0),
                     (math.cos(ae) * R1, -0.09, math.sin(ae) * R1), 0.018, "gold", verts=6))
        p.append(cyl("peg", 0.035, 0.16, (math.cos(ae) * 1.86, -0.08, math.sin(ae) * 1.86), "gold", verts=8,
                     rot=(math.radians(90), 0, 0)))
    p.append(torus("rim", 1.93, 0.09, (0, 0, 0), "gold", rot=(math.radians(90), 0, 0)))
    for k in range(30):
        a = 2 * math.pi * k / 30
        p.append(ball("bulb", 0.05, (math.cos(a) * 1.93, -0.1, math.sin(a) * 1.93), "glow_bulb", subdiv=1))
    p.append(cyl("hub", 0.36, 0.24, (0, 0, 0), "gold", verts=32, rot=(math.radians(90), 0, 0)))
    p.append(cyl("hub_star", 0.24, 0.04, (0, -0.13, 0), "glow_pink", verts=5, rot=(math.radians(90), 0, 0)))
    p.append(cyl("hub_star2", 0.24, 0.04, (0, -0.135, 0), "glow_pink", verts=5, rot=(math.radians(90), math.radians(36), 0)))
    join(p, "pc_wheel")
    export("pc_wheel")


@prop("pc_wheel_stand")
def pc_wheel_stand():
    """What the wheel hangs on: two gold-trimmed plum legs, a cross brace, the axle boss, and
    the clapper at the top that says which pocket she won. The hub sits 2.7 m up, 0.2 m in
    front of the stand's own plane."""
    hub = 2.7
    p = []
    for x in (-1.15, 1.15):
        leg = box("leg", (0.28, 0.32, hub + 0.4), (x * 0.8, 0.3, (hub + 0.4) / 2), "plum", bevel=0.04,
                  rot=(0, math.radians(-12 if x > 0 else 12), 0))
        p.append(leg)
        p.append(box("leg_trim", (0.08, 0.34, hub + 0.3), (x * 0.8, 0.3, (hub + 0.3) / 2), "gold", bevel=0.01,
                     rot=(0, math.radians(-12 if x > 0 else 12), 0)))
        p.append(box("foot", (0.9, 1.0, 0.2), (x * 1.15, 0.3, 0.1), "gold", bevel=0.04))
    p.append(box("brace", (2.0, 0.24, 0.24), (0, 0.3, 1.0), "plum", bevel=0.03))
    p.append(cyl("boss", 0.3, 0.4, (0, 0.2, hub), "gold", verts=24, rot=(math.radians(90), 0, 0)))
    p.append(cyl("axle", 0.1, 0.5, (0, 0.0, hub), "brass", verts=12, rot=(math.radians(90), 0, 0)))
    # The clapper: a gold arrow pointing down at the top of the rim, on a little crown.
    top = hub + 2.08
    p.append(box("clapper_mount", (0.5, 0.3, 0.3), (0, 0.3, top + 0.15), "plum", bevel=0.04))
    arrow = cyl("clapper", 0.22, 0.42, (0, -0.15, top - 0.05), "gold", verts=3, r2=0.0, rot=(math.radians(180), 0, 0))
    p.append(arrow)
    p.append(ball("clapper_gem", 0.09, (0, -0.2, top + 0.1), "glow_pink", subdiv=2))
    p.append(rod("arch", (-1.2, 0.3, hub + 1.6), (0, 0.3, top + 0.3), 0.07, "gold", verts=8))
    p.append(rod("arch", (1.2, 0.3, hub + 1.6), (0, 0.3, top + 0.3), 0.07, "gold", verts=8))
    p.append(rod("arch_post", (-1.2, 0.3, hub + 1.6), (-1.3, 0.3, hub - 0.5), 0.07, "gold", verts=8))
    p.append(rod("arch_post", (1.2, 0.3, hub + 1.6), (1.3, 0.3, hub - 0.5), 0.07, "gold", verts=8))
    join(p, "pc_wheel_stand")
    export("pc_wheel_stand")


@prop("pc_stage")
def pc_stage():
    """A low round stage for the wheel, plum with a gold lip and a lit edge."""
    p = [cyl("stage", 3.2, 0.26, (0, 0, 0.13), "plum", verts=48, bevel=0.03),
         cyl("top", 3.0, 0.03, (0, 0, 0.27), "wine", verts=48),
         torus("lip", 3.2, 0.06, (0, 0, 0.26), "gold"),
         torus("glow", 3.24, 0.035, (0, 0, 0.1), "glow_pink")]
    for k in range(10):
        a = 2 * math.pi * k / 10
        p.append(box("ray", (2.4, 0.16, 0.01), (math.cos(a) * 1.5, math.sin(a) * 1.5, 0.29), "gold", bevel=0.0,
                     rot=(0, 0, a)))
    p.append(cyl("medal", 0.5, 0.02, (0, 0, 0.3), "gold", verts=24))
    join(p, "pc_stage")
    export("pc_stage")


@prop("pc_blackjack")
def pc_blackjack():
    """A blackjack table, the house's half moon: green felt in the screen's own colour, a
    padded rail round the curve, five card spots with a hand dealt, a chip tray and a shoe on
    the dealer's straight edge (+Y). Top at 0.95 m."""
    top = 0.95
    R = 1.7
    p = []
    ped = cyl("pedestal", 0.45, top - 0.2, (0, -0.6, (top - 0.2) / 2 + 0.1), "plum", verts=24)
    p.append(ped)
    p.append(cyl("foot", 0.8, 0.12, (0, -0.6, 0.06), "gold", verts=24, bevel=0.02))
    skirt = cyl("skirt", R - 0.05, 0.26, (0, 0, top - 0.16), "wine", verts=48)
    p.append(cut(skirt, (0, 0.0, 0), (0, 1, 0)))
    felt = cyl("felt", R, 0.08, (0, 0, top - 0.04), "felt", verts=48)
    p.append(cut(felt, (0, 0.0, 0), (0, 1, 0)))
    rail = torus("rail", R, 0.12, (0, 0, top), "leather")
    p.append(cut(rail, (0, 0.0, 0), (0, 1, 0)))
    trim = torus("trim", R - 0.12, 0.025, (0, 0, top - 0.05), "gold")
    p.append(cut(trim, (0, 0.0, 0), (0, 1, 0)))
    p.append(box("edge", (R * 2 + 0.2, 0.3, 0.16), (0, 0.12, top - 0.06), "gold", bevel=0.03))
    arc = torus("arc", 1.0, 0.012, (0, 0, top + 0.002), "gold")
    arc.scale = (1, 1, 0.2)
    p.append(cut(arc, (0, -0.1, 0), (0, 1, 0)))
    # Five spots, each with a card or two.
    for k in range(5):
        a = math.radians(-160 + k * 35)
        x, y = math.cos(a) * 1.25, math.sin(a) * 1.25
        p.append(box("spot", (0.22, 0.3, 0.004), (x, y, top + 0.002), "felt_dark", bevel=0.0, rot=(0, 0, a + math.pi / 2)))
        if k % 2 == 0:
            p.append(box("card", (0.15, 0.21, 0.006), (x, y, top + 0.006), "cream", bevel=0.0, rot=(0, 0, a + math.pi / 2 + 0.1)))
            p.append(box("card", (0.15, 0.21, 0.006), (x + 0.04, y + 0.02, top + 0.012), "cream", bevel=0.0, rot=(0, 0, a + math.pi / 2 - 0.15)))
            p.append(box("pip", (0.05, 0.05, 0.004), (x + 0.04, y + 0.02, top + 0.016), "red", bevel=0.0, rot=(0, 0, math.radians(45))))
    # The dealer's side: the chip tray, the shoe, two dealt cards.
    p.append(box("tray", (0.9, 0.24, 0.06), (0, -0.15, top + 0.02), "ink", bevel=0.01))
    chip_cols = ["red", "cream", "felt", "ink", "magenta", "gold", "sky"]
    for i in range(7):
        p.append(cyl("chips", 0.045, 0.06, (-0.36 + i * 0.12, -0.15, top + 0.06), chip_cols[i], verts=12))
    p.append(box("shoe", (0.22, 0.34, 0.16), (0.95, -0.18, top + 0.07), "red", bevel=0.03, rot=(0, 0, math.radians(-20))))
    p.append(box("card", (0.15, 0.21, 0.006), (-0.25, -0.42, top + 0.004), "cream", bevel=0.0))
    p.append(box("card_back", (0.15, 0.21, 0.006), (-0.06, -0.42, top + 0.004), "wine", bevel=0.0))
    for i in range(3):
        p.append(cyl("bet", 0.05, 0.03 + 0.02 * i, (math.cos(math.radians(-90 + (i - 1) * 35)) * 0.95,
                                                    math.sin(math.radians(-90 + (i - 1) * 35)) * 0.95, top + 0.02 + 0.01 * i),
                     chip_cols[i * 2], verts=12))
    join(p, "pc_blackjack")
    export("pc_blackjack")


def _booth_counter(p, w, front, color):
    """A counter `w` wide whose front face is at y = front, 1.05 m high, marble topped."""
    p.append(box("counter", (w, 0.7, 1.0), (0, front + 0.35, 0.5), color, bevel=0.03))
    p.append(box("counter_top", (w + 0.1, 0.8, 0.08), (0, front + 0.38, 1.04), "marble", bevel=0.02))
    p.append(box("kick", (w, 0.06, 0.18), (0, front - 0.02, 0.09), "gold", bevel=0.0))
    for k in range(int(w / 1.0)):
        x = -w / 2 + 0.5 + k * 1.0
        p.append(box("panel", (0.76, 0.03, 0.6), (x, front - 0.015, 0.55), "wine", bevel=0.01))
        p.append(box("panel_dia", (0.18, 0.03, 0.18), (x, front - 0.03, 0.55), "gold", bevel=0.0, rot=(0, math.radians(45), 0)))


def _grille(p, w, y, z0, z1, windows):
    """Brass bars from z0 to z1 across `w`, with an arched window cut at each x in `windows`."""
    x = -w / 2 + 0.06
    while x < w / 2:
        clear = any(abs(x - wx) < 0.48 for wx in windows)
        if not clear:
            p.append(cyl("bar", 0.022, z1 - z0, (x, y, (z0 + z1) / 2), "brass", verts=8))
        x += 0.14
    p.append(box("bar_top", (w, 0.08, 0.1), (0, y, z1), "gold", bevel=0.02))
    p.append(box("bar_base", (w, 0.1, 0.08), (0, y, z0), "gold", bevel=0.02))
    for wx in windows:
        arch = torus("arch", 0.48, 0.05, (wx, y, z1 - 0.62), "gold", rot=(math.radians(90), 0, 0))
        p.append(cut(arch, (wx, y, z1 - 0.62), (0, 0, -1)))
        for sx in (-0.48, 0.48):
            p.append(cyl("jamb", 0.05, z1 - 0.62 - z0, (wx + sx, y, (z0 + z1 - 0.62) / 2), "gold", verts=10))


@prop("pc_cage")
def pc_cage():
    """The cashier's cage, where bits become chips and chips become bits again: a marble topped
    counter, brass bars with two arched windows, shelves of chip racks behind, and a lit board
    with a stack of chips on it. 5 m wide; the back wall's front face is at y = 0, the counter's
    front at y = -2.6, so a pony stands between them."""
    w = 5.0
    p = [box("back", (w + 0.4, 0.3, 4.3), (0, 0.15, 2.15), "wine", bevel=0.03)]
    for x in (-w / 2 - 0.1, w / 2 + 0.1):
        p.append(box("side", (0.3, 2.9, 3.6), (x, -1.3, 1.8), "plum", bevel=0.03))
        p.append(box("side_trim", (0.34, 0.1, 3.6), (x, -2.75, 1.8), "gold", bevel=0.02))
    p.append(box("roof", (w + 0.6, 3.0, 0.24), (0, -1.3, 3.6), "plum", bevel=0.04))
    p.append(box("roof_trim", (w + 0.66, 0.12, 0.3), (0, -2.8, 3.6), "gold", bevel=0.02))
    _booth_counter(p, w, -2.6, "plum")
    _grille(p, w, -2.3, 1.1, 3.45, [-1.25, 1.25])
    # Behind the bars: shelves of chips in every colour.
    chip_cols = ["red", "cream", "felt", "ink", "magenta", "gold", "sky", "orchid"]
    for z in (1.3, 2.1):
        p.append(box("shelf", (w - 0.4, 0.4, 0.06), (0, -0.2, z), "wood_dark", bevel=0.01))
        for i in range(16):
            x = -w / 2 + 0.5 + i * 0.27
            p.append(cyl("rack", 0.08, 0.3, (x, -0.2, z + 0.18), chip_cols[(i + int(z * 3)) % len(chip_cols)], verts=12))
    # The board above: a big gold chip and two stacks, lit round the edge.
    p.append(box("board", (3.6, 0.12, 1.0), (0, -2.9, 4.35), "ink", bevel=0.03))
    p += bulbs_rect(0, -2.97, 4.35, 3.7, 1.08, 13, 4, r=0.04)
    p.append(cyl("chip", 0.38, 0.08, (0, -2.98, 4.35), "glow_gold", verts=24, rot=(math.radians(90), 0, 0)))
    p.append(cyl("chip_in", 0.26, 0.09, (0, -2.985, 4.35), "wine", verts=24, rot=(math.radians(90), 0, 0)))
    for k in range(8):
        a = 2 * math.pi * k / 8
        p.append(box("chip_notch", (0.1, 0.1, 0.06), (math.cos(a) * 0.32, -3.0, 4.35 + math.sin(a) * 0.32), "cream", bevel=0.0,
                     rot=(0, -a, 0)))
    for sx, col in ((-1.1, "glow_pink"), (1.1, "glow_cyan")):
        for i in range(4):
            p.append(cyl("stack", 0.2, 0.07, (sx, -2.98, 4.05 + i * 0.09), col if i % 2 == 0 else "cream", verts=20))
    # A banker's lamp on the counter.
    p.append(cyl("lamp_base", 0.1, 0.05, (1.9, -2.2, 1.1), "brass", verts=12))
    p.append(cyl("lamp_stem", 0.02, 0.3, (1.9, -2.2, 1.25), "brass", verts=8))
    shade = cyl("lamp_shade", 0.16, 0.3, (1.9, -2.2, 1.42), "glow_mint", verts=16, rot=(0, math.radians(90), 0))
    p.append(cut(shade, (1.9, -2.2, 1.42), (0, 0, -1)))
    join(p, "pc_cage")
    export("pc_cage")


@prop("pc_race_booth")
def pc_race_booth():
    """The racing window: a betting counter behind brass bars, and over it the tote board, six
    lit lanes with their numbers, a chequered finish, and a gold horseshoe on top. Same frame
    as the cage: back wall front at y = 0, counter front at y = -2.6."""
    w = 4.6
    lanes = ["w_red", "w_orange", "w_yellow", "w_green", "w_blue", "w_violet"]
    p = [box("back", (w + 0.4, 0.3, 4.9), (0, 0.15, 2.45), "plum", bevel=0.03)]
    for x in (-w / 2 - 0.1, w / 2 + 0.1):
        p.append(box("side", (0.3, 2.9, 2.6), (x, -1.3, 1.3), "wine", bevel=0.03))
        p.append(box("side_trim", (0.34, 0.1, 2.6), (x, -2.75, 1.3), "gold", bevel=0.02))
    p.append(box("roof", (w + 0.6, 3.0, 0.2), (0, -1.3, 2.6), "wine", bevel=0.04))
    p.append(box("roof_trim", (w + 0.66, 0.12, 0.26), (0, -2.8, 2.6), "gold", bevel=0.02))
    _booth_counter(p, w, -2.6, "wine")
    _grille(p, w, -2.3, 1.1, 2.45, [0.0])
    # The tote board, on the back wall above the roof, leaning out over the counter.
    bz, bw, bh = 3.6, 4.2, 1.8
    p.append(box("board", (bw, 0.14, bh), (0, -0.1, bz), "ink", bevel=0.04))
    p += bulbs_rect(0, -0.19, bz, bw + 0.1, bh + 0.1, 15, 7, r=0.04)
    for i, col in enumerate(lanes):
        z = bz + bh / 2 - 0.2 - i * 0.27
        p.append(box("lane", (3.2, 0.02, 0.2), (0.15, -0.18, z), col, bevel=0.0))
        p.append(cyl("badge", 0.12, 0.03, (-1.75, -0.19, z), "cream", verts=16, rot=(math.radians(90), 0, 0)))
        p.append(text_mesh("lane%d" % (i + 1), str(i + 1), 0.17, (-1.75, -0.215, z), "ink", depth=0.01))
        for c in range(2):
            p.append(box("check", (0.1, 0.02, 0.1), (1.88 + c * 0.1, -0.19, z + (0.05 if c else -0.05)),
                         "white" if (c + i) % 2 == 0 else "black", bevel=0.0))
            p.append(box("check", (0.1, 0.02, 0.1), (1.88 + c * 0.1, -0.19, z + (-0.05 if c else 0.05)),
                         "black" if (c + i) % 2 == 0 else "white", bevel=0.0))
    shoe = torus("horseshoe", 0.34, 0.08, (0, -0.1, bz + bh / 2 + 0.4), "gold", rot=(math.radians(90), 0, 0))
    p.append(cut(shoe, (0, 0, bz + bh / 2 + 0.26), (0, 0, -1)))
    for k in range(5):
        a = math.radians(20 + k * 35)
        p.append(ball("nail", 0.04, (math.cos(a) * 0.34, -0.2, bz + bh / 2 + 0.4 + math.sin(a) * 0.34), "glow_bulb", subdiv=1))
    join(p, "pc_race_booth")
    export("pc_race_booth")


@prop("pc_chandelier")
def pc_chandelier():
    """A gold chandelier, hung from its own origin: a chain, two rings of lit candles, crystal
    drops, a bowl, a finial. 2.3 m from the ceiling to the lowest drop."""
    p = [cyl("chain", 0.04, 0.9, (0, 0, -0.45), "gold", verts=8),
         cyl("canopy", 0.3, 0.12, (0, 0, -0.06), "gold", verts=16),
         ball("bowl", 0.36, (0, 0, -1.75), "gold", scale=(1, 1, 0.6), subdiv=3),
         ball("finial", 0.14, (0, 0, -2.08), "glow_crystal", scale=(1, 1, 1.6), subdiv=2)]
    for R, z, n in ((1.15, -1.55, 12), (0.72, -1.15, 8)):
        p.append(torus("ring", R, 0.05, (0, 0, z), "gold"))
        for k in range(n):
            a = 2 * math.pi * k / n
            x, y = math.cos(a) * R, math.sin(a) * R
            p.append(cyl("cup", 0.08, 0.06, (x, y, z + 0.04), "gold", verts=10))
            p.append(cyl("candle", 0.035, 0.16, (x, y, z + 0.15), "cream", verts=8))
            p.append(ball("flame", 0.06, (x, y, z + 0.28), "glow_bulb", scale=(1, 1, 1.4), subdiv=1))
            p.append(ball("drop", 0.05, (x, y, z - 0.14), "glow_crystal", scale=(1, 1, 1.8), subdiv=1))
        for k in range(4):
            a = 2 * math.pi * (k + 0.5) / 4
            p.append(rod("spoke", (0, 0, -1.6), (math.cos(a) * R, math.sin(a) * R, z), 0.03, "gold", verts=6))
    for k in range(8):
        a = 2 * math.pi * k / 8
        p.append(rod("swag", (math.cos(a) * 0.72, math.sin(a) * 0.72, -1.15), (math.cos(a) * 1.15, math.sin(a) * 1.15, -1.55),
                     0.015, "glow_crystal", verts=5))
    join(p, "pc_chandelier")
    export("pc_chandelier")


def _doors(p, w, h, y, glass):
    """Two padded leaves `w` across and `h` tall, faces at y, studded in gold, round portholes
    of `glass`, gold push plates, and a lit seam between them."""
    leaf = w / 2 - 0.03
    for sx in (-1, 1):
        cx = sx * (leaf / 2 + 0.03)
        p.append(box("leaf", (leaf, 0.14, h), (cx, y + 0.07, h / 2), "velvet", bevel=0.04))
        for i in range(3):
            for j in range(5):
                zx = cx - leaf / 2 + leaf * (i + 0.5) / 3
                zz = 0.35 + (h - 1.2) * j / 4
                if j >= 3 and i == 1:
                    continue
                p.append(ball("stud", 0.03, (zx, y - 0.005, zz), "gold", subdiv=1))
        p.append(cyl("porthole_rim", 0.24, 0.06, (cx, y - 0.01, h - 0.62), "gold", verts=24, rot=(math.radians(90), 0, 0)))
        p.append(cyl("porthole", 0.19, 0.07, (cx, y - 0.015, h - 0.62), glass, verts=24, rot=(math.radians(90), 0, 0)))
        p.append(box("push", (0.08, 0.05, 0.5), (sx * 0.16, y - 0.02, 1.1), "gold", bevel=0.02))
    p.append(box("seam", (0.04, 0.1, h - 0.1), (0, y + 0.05, h / 2), glass, bevel=0.0))


@prop("pc_exit_door")
def pc_exit_door():
    """The way back out, inside the hall: velvet doors in a gold arch, a sunburst fanlight over
    them, warm daylight in the portholes, and a lit star on the keystone. The opening is 2.6 m
    by 3.4 m; faces -Y."""
    w, h = 2.6, 3.4
    p = []
    _doors(p, w, h, -0.12, "glow_warm")
    for sx in (-1, 1):
        p.append(box("jamb", (0.42, 0.34, h + 0.2), (sx * (w / 2 + 0.21), -0.05, (h + 0.2) / 2), "gold", bevel=0.04))
        p.append(box("jamb_in", (0.2, 0.36, h), (sx * (w / 2 + 0.21), -0.06, h / 2), "wine", bevel=0.02))
    fan = cyl("fan", w / 2, 0.1, (0, -0.04, h + 0.1), "glow_warm", verts=32, rot=(math.radians(90), 0, 0))
    p.append(cut(fan, (0, 0, h + 0.1), (0, 0, -1)))
    for k in range(7):
        a = math.pi * (k + 0.5) / 7
        p.append(rod("ray", (0, -0.1, h + 0.1), (math.cos(a) * (w / 2 - 0.05), -0.1, h + 0.1 + math.sin(a) * (w / 2 - 0.05)),
                     0.025, "gold", verts=6))
    arch = torus("arch", w / 2 + 0.2, 0.2, (0, -0.06, h + 0.1), "gold", rot=(math.radians(90), 0, 0))
    p.append(cut(arch, (0, 0, h + 0.1), (0, 0, -1)))
    p.append(box("lintel", (w + 0.8, 0.36, 0.22), (0, -0.05, h + 0.11), "gold", bevel=0.03))
    p.append(cyl("key_star", 0.22, 0.06, (0, -0.28, h + w / 2 + 0.35), "glow_gold", verts=5, rot=(math.radians(90), 0, 0)))
    p.append(cyl("key_star2", 0.22, 0.06, (0, -0.285, h + w / 2 + 0.35), "glow_gold", verts=5, rot=(math.radians(90), math.radians(36), 0)))
    p.append(box("mat", (w + 0.4, 1.2, 0.02), (0, -0.8, 0.01), "palace_red", bevel=0.0))
    join(p, "pc_exit_door")
    export("pc_exit_door")


@prop("pc_palace_doors")
def pc_palace_doors():
    """The Palace's own front doors, out on the Strip, for the doorway the facade always had:
    velvet leaves, gold studs, portholes that glow when the house is open. 3.1 m by 2.9 m;
    faces -Y."""
    p = []
    _doors(p, 3.1, 2.9, 0.0, "glow_warm")
    p.append(box("header", (3.3, 0.2, 0.16), (0, 0.06, 2.98), "gold", bevel=0.03))
    join(p, "pc_palace_doors")
    export("pc_palace_doors")


@prop("pc_rope")
def pc_rope():
    """A velvet rope between two gold posts, 2.6 m apart along X, for the queue at the door."""
    p = []
    for x in (-1.3, 1.3):
        p += [cyl("foot", 0.18, 0.05, (x, 0, 0.025), "gold", verts=16, bevel=0.01),
              cyl("post", 0.035, 0.92, (x, 0, 0.5), "gold", verts=10),
              ball("top", 0.07, (x, 0, 0.99), "gold", subdiv=2)]
    pts = []
    for k in range(9):
        t = k / 8
        pts.append((-1.25 + 2.5 * t, 0, 0.88 - 0.28 * math.sin(math.pi * t)))
    p += tube("rope", pts, 0.035, "palace_red")
    join(p, "pc_rope")
    export("pc_rope")


@prop("pc_palm")
def pc_palm():
    """A potted palm, because every casino has one: a gold urn, a ringed trunk, eight fronds."""
    p = [cyl("urn", 0.4, 0.6, (0, 0, 0.3), "gold", verts=20, r2=0.3, bevel=0.03),
         torus("urn_lip", 0.42, 0.05, (0, 0, 0.6), "gold"),
         cyl("soil", 0.38, 0.04, (0, 0, 0.6), "wood_dark", verts=20)]
    for i in range(6):
        p.append(cyl("trunk", 0.12 - i * 0.008, 0.24, (0.02 * i, 0, 0.72 + i * 0.22), "bark", verts=10, bevel=0.02))
    top = (0.12, 0, 1.85)
    for k in range(8):
        a = 2 * math.pi * k / 8
        tip = (top[0] + math.cos(a) * 1.0, math.sin(a) * 1.0, top[2] - 0.35 - 0.15 * (k % 2))
        mid = ((top[0] + tip[0]) / 2, (top[1] + tip[1]) / 2, top[2] + 0.08)
        f = ball("frond", 0.55, mid, "leaf" if k % 2 else "leaf_dark", scale=(1.0, 0.25, 0.08), subdiv=2)
        f.rotation_euler = (0, math.radians(14), a)
        p.append(f)
    p.append(ball("crown", 0.16, top, "leaf_dark", subdiv=2))
    join(p, "pc_palm")
    export("pc_palm")


def _star_points(cx, cz, ro, ri, n=5):
    pts = []
    for k in range(n * 2):
        a = math.pi / 2 + math.pi * k / n
        r = ro if k % 2 == 0 else ri
        pts.append((cx + math.cos(a) * r, 0, cz + math.sin(a) * r))
    return pts


@prop("pc_neon_star")
def pc_neon_star():
    """A neon star for the wall: a pink outline round a cyan one, on a thin plum back plate."""
    p = [box("plate", (2.4, 0.06, 2.3), (0, 0.05, 0), "plum_dark", bevel=0.02)]
    p += tube("outer", _star_points(0, -0.05, 1.05, 0.45), 0.04, "glow_pink", closed=True)
    p += tube("inner", _star_points(0, -0.05, 0.72, 0.3), 0.035, "glow_cyan", closed=True)
    for k in range(5):
        a = math.pi / 2 + 2 * math.pi * k / 5
        p.append(ball("tip", 0.06, (math.cos(a) * 1.05, -0.02, -0.05 + math.sin(a) * 1.05), "glow_bulb", subdiv=1))
    join(p, "pc_neon_star")
    export("pc_neon_star")


@prop("pc_neon_shoe")
def pc_neon_shoe():
    """A lucky horseshoe in neon for the side walls, gold tube inside pink."""
    p = [box("plate", (2.0, 0.06, 2.0), (0, 0.05, 0), "plum_dark", bevel=0.02)]
    for R, r, col in ((0.8, 0.045, "glow_pink"), (0.6, 0.04, "glow_gold")):
        pts = []
        for k in range(15):
            a = math.radians(-50 + k * (280 / 14))
            pts.append((math.cos(a) * R, 0, 0.05 + math.sin(a) * R))
        p += tube("shoe", pts, r, col)
    for k in range(6):
        a = math.radians(-30 + k * 48)
        p.append(ball("nail", 0.05, (math.cos(a) * 0.7, -0.03, 0.05 + math.sin(a) * 0.7), "glow_bulb", subdiv=1))
    join(p, "pc_neon_shoe")
    export("pc_neon_shoe")


# --- the Palace prize counter (plan 2026-12-08 C2) ---------------------------------------------

def _apply_turns(parts):
    for o in parts:
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


@prop("top_hat")
def top_hat():
    """The Palace's top hat, a prize to wear: a small dapper hat that perches on the dome of her
    head between her ears (the ears stand clear behind it). A plum crown with a slight flare, a
    magenta band with a gold star on the front (Blender +Y, the game's -Z, her face), a violet
    brim, lighter than the crown so it reads against her mane, with a fine gold edge and barely
    curled at the sides. The origin is the brim's middle, where it rests."""
    brim = cyl("brim", 0.22, 0.04, (0, 0, 0), "orchid", verts=40, bevel=0.01)
    for v in brim.data.vertices:
        v.co.z += 0.025 * (v.co.x / 0.22) ** 2
    edge = torus("edge", 0.218, 0.011, (0, 0, -0.008), "gold")
    for v in edge.data.vertices:
        v.co.z += 0.025 * (v.co.x / 0.22) ** 2
    crown = cyl("crown", 0.14, 0.27, (0, 0, 0.155), "plum", r2=0.155, verts=32, bevel=0.015)
    lid = cyl("lid", 0.155, 0.025, (0, 0, 0.295), "orchid", verts=32, bevel=0.008)
    band = cyl("band", 0.144, 0.06, (0, 0, 0.055), "magenta", verts=32)
    star = cyl("star", 0.045, 0.025, (0, 0.148, 0.055), "glow_gold", verts=5, rot=(math.radians(90), 0, 0))
    star2 = cyl("star2", 0.045, 0.025, (0, 0.15, 0.055), "glow_gold", verts=5, rot=(math.radians(90), math.radians(36), 0))
    parts = [brim, edge, crown, lid, band, star, star2]
    _apply_turns(parts)
    join(parts, "top_hat")
    export("top_hat")


@prop("dealer_visor")
def dealer_visor():
    """A dealer's visor, a prize to wear: a snug band round her head at the brow (an oval, wider
    than deep, like a pony's head) and a short translucent-green bill out over her eyes (Blender
    +Y, her face), tipped down, gold piping on its edge and a gold chip badge on the band. The
    origin is the middle of the band."""
    HW, HD = 0.29, 0.19
    band = torus("band", 0.27, 0.032, (0, 0, 0), "mint")
    band.scale = (HW / 0.27, HD / 0.27, 1.6)
    p = [band]
    # The bill: the front of a flat ring, out of Blender's XZ into XY, the arc on +Y (her face),
    # then stretched sideways to the band's oval.
    p.append(sector("bill", 0.16, 0.46, math.radians(22), math.radians(158), -0.012, 0.012, "teal", seg=14))
    bill = p[-1]
    bill.rotation_euler = (math.radians(-90), 0, 0)
    bpy.ops.object.select_all(action="DESELECT")
    bill.select_set(True)
    bpy.context.view_layer.objects.active = bill
    bpy.ops.object.transform_apply(rotation=True)
    for v in bill.data.vertices:
        r = math.hypot(v.co.x, v.co.y)
        v.co.z -= 0.25 * max(0.0, r - HD)
        v.co.x *= 0.75
    pts = []
    for k in range(13):
        a = math.radians(22 + k * (136 / 12))
        pts.append((math.cos(a) * 0.46 * 0.75, math.sin(a) * 0.46, -0.25 * (0.46 - HD)))
    p += tube("piping", pts, 0.013, "gold")
    p.append(cyl("badge", 0.045, 0.02, (0, HD + 0.035, 0.02), "gold", verts=20, rot=(math.radians(90), 0, 0)))
    p.append(cyl("badge_in", 0.028, 0.022, (0, HD + 0.037, 0.02), "magenta", verts=20, rot=(math.radians(90), 0, 0)))
    _apply_turns(p)
    join(p, "dealer_visor")
    export("dealer_visor")


@prop("prize_horseshoe")
def prize_horseshoe():
    """The lucky charm: a gold horseshoe, open end up, gold nails, a four-leaf clover tied on with
    a pink bow. Stands on its own for the prize shelf."""
    pts = []
    # Open end up: the arc runs from 140 degrees round the bottom to 40.
    for k in range(17):
        a = math.radians(140 + k * (260 / 16))
        pts.append((math.cos(a) * 0.3, 0, 0.34 + math.sin(a) * 0.3))
    p = tube("shoe", pts, 0.06, "gold")
    for k in range(6):
        a = math.radians(160 + k * 44)
        p.append(ball("nail", 0.028, (math.cos(a) * 0.3, -0.055, 0.34 + math.sin(a) * 0.3), "brass", subdiv=1))
    for k in range(4):
        a = math.radians(45 + 90 * k)
        p.append(ball("leaf", 0.07, (math.cos(a) * 0.07, -0.09, 0.08 + math.sin(a) * 0.07), "leaf_light",
                      scale=(1.0, 0.35, 1.0), subdiv=2))
    p.append(ball("bow", 0.04, (0, -0.1, 0.08), "pink", subdiv=1))
    join(p, "prize_horseshoe")
    export("prize_horseshoe")


@prop("prize_neon_star")
def prize_neon_star():
    """The Palace's neon star for the ranch: the hall's wall star stood on a gold post in a plum
    planter base, lit pink round cyan, the face toward +Z in game (Blender -Y)."""
    p = [cyl("base", 0.45, 0.3, (0, 0, 0.15), "plum", verts=24, bevel=0.03),
         torus("base_lip", 0.45, 0.04, (0, 0, 0.3), "gold"),
         cyl("post", 0.07, 1.5, (0, 0, 1.0), "gold", verts=12),
         box("plate", (1.7, 0.06, 1.62), (0, 0.06, 2.35), "plum_dark", bevel=0.02)]
    star = []
    for (x, y, z) in _star_points(0, 2.33, 0.74, 0.32):
        star.append((x, -0.02, z))
    p += tube("outer", star, 0.035, "glow_pink", closed=True)
    inner = [(x, -0.04, z) for (x, y, z) in _star_points(0, 2.33, 0.5, 0.21)]
    p += tube("inner", inner, 0.03, "glow_cyan", closed=True)
    for k in range(5):
        a = math.pi / 2 + 2 * math.pi * k / 5
        p.append(ball("tip", 0.05, (math.cos(a) * 0.74, -0.03, 2.33 + math.sin(a) * 0.74), "glow_bulb", subdiv=1))
    p += bulbs_rect(0, -0.0, 2.35, 1.6, 1.52, 8, 8, r=0.03)
    join(p, "prize_neon_star")
    export("prize_neon_star")


@prop("prize_wheel")
def prize_wheel():
    """A little prize wheel for the ranch: twelve pockets in the hall wheel's own six colours and
    a gold star pocket, on a plum A-frame with a gold clapper. 1.9 m to the top. Faces +Z in game
    (Blender -Y)."""
    hub = 1.1
    R0, R1 = 0.12, 0.66
    cols = ["w_red", "w_orange", "w_yellow", "w_green", "w_blue", "w_violet"]
    w = []
    n = 12
    for k in range(n):
        a0 = math.pi / 2 - 2 * math.pi * (k - 0.5) / n
        a1 = math.pi / 2 - 2 * math.pi * (k + 0.5) / n
        w.append(sector("pocket%d" % k, R0, R1, a0, a1, -0.05, 0.05, cols[k % 6], seg=3))
        w.append(rod("divider", (math.cos(a0) * R0, -0.055, math.sin(a0) * R0),
                     (math.cos(a0) * R1, -0.055, math.sin(a0) * R1), 0.012, "gold", verts=6))
    w.append(torus("rim", 0.7, 0.05, (0, 0, 0), "gold", rot=(math.radians(90), 0, 0)))
    for k in range(16):
        a = 2 * math.pi * k / 16
        w.append(ball("bulb", 0.03, (math.cos(a) * 0.7, -0.06, math.sin(a) * 0.7), "glow_bulb", subdiv=1))
    w.append(cyl("hub", 0.13, 0.14, (0, 0, 0), "gold", verts=24, rot=(math.radians(90), 0, 0)))
    w.append(cyl("hub_star", 0.09, 0.03, (0, -0.08, 0), "glow_pink", verts=5, rot=(math.radians(90), 0, 0)))
    for o in w:
        o.location.z += hub
    p = list(w)
    for x in (-1, 1):
        p.append(box("leg", (0.12, 0.16, hub + 0.2), (x * 0.42, 0.18, (hub + 0.2) / 2), "plum", bevel=0.02,
                     rot=(0, math.radians(-14 * x), 0)))
        p.append(box("foot", (0.36, 0.5, 0.1), (x * 0.58, 0.18, 0.05), "gold", bevel=0.02))
    p.append(cyl("axle", 0.05, 0.3, (0, 0.1, hub), "brass", verts=12, rot=(math.radians(90), 0, 0)))
    top = hub + 0.76
    p.append(cyl("clapper", 0.09, 0.2, (0, -0.07, top - 0.02), "gold", verts=3, r2=0.0, rot=(math.radians(180), 0, 0)))
    p.append(ball("clapper_gem", 0.05, (0, -0.08, top + 0.1), "glow_pink", subdiv=2))
    p.append(box("clapper_mount", (0.22, 0.16, 0.14), (0, 0.1, top + 0.08), "plum", bevel=0.02))
    p.append(rod("post", (0, 0.18, hub), (0, 0.18, top + 0.06), 0.03, "gold", verts=8))
    _apply_turns(p)
    join(p, "prize_wheel")
    export("prize_wheel")


def main():
    wanted = [n for n in args.only.split(",") if n] or list(BUILDERS)
    for name in wanted:
        reset()
        BUILDERS[name]()
    print("PROPS_DONE", len(wanted))


main()
