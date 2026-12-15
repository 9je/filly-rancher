"""Convert the RnL Ponyville Blender map into game assets (core-loop branch, 2026-12-15).

Run with Blender 5.x (the map is saved by Blender 5.0; our pinned 4.2 cannot read it):
  flatpak run --filesystem=home org.blender.Blender -b --disable-autoexec \
    "assets-inbox/rnl-ponyville/blender/RNL PONYVILLE DAYTIME SFM.blend" \
    --python tools/convert_rnl.py -- game/assets/converted/rnl

Writes, into the out dir:
  ground.glb       the walkable map brushes (worldspawn, func_detail), world space
  backdrop.glb     the skybox-scale scenery (Everfree canopy mass, mountains, cloud cards)
  props_lib.glb    one node per unique prop mesh, at the origin, named by its key
  placements.json  key -> list of world matrices (Blender Z-up, metres) and its local AABB
  height.bin       float32 ground heights on a grid (Blender Z), row-major in Y then X
  height.json      the grid's origin, step and size

Source: RnL Ponyville by Rhineeheart, Snazzy_summary, LESSMAN and Suroguner (ponysfm.com).
"""
import bpy, bmesh, json, math, os, struct, sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree

OUT = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
os.makedirs(OUT, exist_ok=True)
UNDERGROUND_Z = -20.0  # the museum ballroom and Zecora's hideout sit far below the valley
HEIGHT_STEP = 1.0


def log(*a):
    print("RNL", *a, flush=True)


NOT_COLOUR = ("mask", "noise", "normal", "_n.", "detail", "exponent", "spec", "bump")


def _feeds(node, target, seen=None):
    """True if `node`'s output reaches `target` through any chain of links."""
    seen = seen or set()
    if node == target:
        return True
    if node.name in seen:
        return False
    seen.add(node.name)
    return any(_feeds(l.to_node, target, seen) for out in node.outputs for l in out.links)


def _colour_texture(nt, bsdf):
    """The image that colours the surface: not a blend mask, noise or normal map, and preferably
    one wired (through the mix) into Base Color."""
    imgs = [n for n in nt.nodes if n.type == "TEX_IMAGE" and n.image]
    good = [n for n in imgs if not any(k in n.image.name.lower() for k in NOT_COLOUR)]
    for n in good:
        for l in n.outputs["Color"].links:
            if _feeds(l.to_node, bsdf) and l.to_node != bsdf or l.to_socket == bsdf.inputs["Base Color"]:
                return n
    return good[0] if good else (imgs[0] if imgs else None)


# --- materials: wire the texture straight into the shader (the exporter ignores the tint mix)
BLENDS = {}


def _vertex_blend(m, bsdf):
    """A Source blend brush: two textures into a Mix whose Factor is the vertex colour. Returns
    (texture A, texture B) or None."""
    nt = m.node_tree
    for mix in (n for n in nt.nodes if n.type == "MIX"):
        fac = mix.inputs.get("Factor")
        if fac is None or not fac.links:
            continue
        src = fac.links[0].from_node
        crisp = False
        if src.type == "MAP_RANGE":
            if not any(i.links and i.links[0].from_node.type in ("VERTEX_COLOR", "ATTRIBUTE") for i in src.inputs):
                continue
            crisp = True
        elif src.type not in ("VERTEX_COLOR", "ATTRIBUTE"):
            continue
        sock = {i.name: i for i in mix.inputs if i.links}
        a = next((i.links[0].from_node for i in mix.inputs if i.name == "A" and i.links and
                  i.links[0].from_node.type == "TEX_IMAGE"), None)
        b = next((i.links[0].from_node for i in mix.inputs if i.name == "B" and i.links and
                  i.links[0].from_node.type == "TEX_IMAGE"), None)
        if a is not None and b is not None and a.image and b.image:
            return a, b, crisp
    return None


def normalise_materials():
    os.makedirs(os.path.join(OUT, "blend"), exist_ok=True)
    for m in bpy.data.materials:
        if not m.use_nodes:
            continue
        nt = m.node_tree
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        pair = _vertex_blend(m, bsdf) if bsdf is not None else None
        if pair is not None:
            a, b, crisp = pair
            fname = "".join(ch if ch.isalnum() else "_" for ch in b.image.name) + ".png"
            img = b.image.copy()
            img.filepath_raw = os.path.join(OUT, "blend", fname)
            img.file_format = "PNG"
            img.save()
            BLENDS[m.name] = {"b": fname, "crisp": crisp}
            for l in list(bsdf.inputs["Base Color"].links):
                nt.links.remove(l)
            nt.links.new(a.outputs["Color"], bsdf.inputs["Base Color"])
            continue
        tex = _colour_texture(nt, bsdf)
        if bsdf is None or tex is None:
            continue
        for l in list(bsdf.inputs["Base Color"].links):
            nt.links.remove(l)
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        uses_alpha = bool(bsdf.inputs["Alpha"].links) or m.surface_render_method == "DITHERED" and \
            m.blend_method in ("HASHED", "CLIP", "BLEND")
        for l in list(bsdf.inputs["Alpha"].links):
            nt.links.remove(l)
        if uses_alpha:
            nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
            m.blend_method = "CLIP"
        bsdf.inputs["Roughness"].default_value = 1.0
        if "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.0
        bsdf.inputs["Metallic"].default_value = 0.0


def world_aabb(o):
    ws = [o.matrix_world @ Vector(c) for c in o.bound_box]
    return (Vector([min(w[i] for w in ws) for i in range(3)]),
            Vector([max(w[i] for w in ws) for i in range(3)]))


def classify():
    ground, backdrop, props, skipped = [], [], [], 0
    for o in bpy.data.objects:
        if o.type != "MESH" or o.name == "Cube" or o.name.startswith("overlay"):
            skipped += 1
            continue
        lo, hi = world_aabb(o)
        if hi.z < UNDERGROUND_Z:
            skipped += 1
            continue
        key = o.data.name.lower()
        if "skybox" in key:
            backdrop.append(o)
        elif o.name.startswith(("worldspawn", "func_detail")):
            ground.append(o)
        else:
            props.append(o)
    log("classified ground", len(ground), "backdrop", len(backdrop), "props", len(props), "skipped", skipped)
    return ground, backdrop, props


def export(objs, path):
    bpy.ops.object.select_all(action="DESELECT")
    vl = bpy.context.view_layer
    objs = [o for o in objs if vl.objects.get(o.name) is not None]
    for o in objs:
        o.hide_set(False)
        o.hide_viewport = False
        o.select_set(True)
    vl.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB",
        export_apply=True, export_lights=False, export_cameras=False, export_animations=False,
        export_skins=False, export_morph=False, export_image_format="AUTO",
        export_vertex_color="ACTIVE")
    log("wrote", path, os.path.getsize(path) // 1024, "KB")


def prop_key(o):
    k = o.data.name.split("/")[-1]
    for suf in (".SMD", ".smd"):
        k = k.replace(suf, "")
    return "".join(ch if ch.isalnum() or ch in "_-" else "_" for ch in k)[:60]


def export_props(props):
    by_mesh = {}
    for o in props:
        by_mesh.setdefault(o.data.name, []).append(o)
    lib_objs, placements, used = [], {}, set()
    for mesh_name, objs in by_mesh.items():
        key = prop_key(objs[0])
        while key in used:
            key += "_b"
        used.add(key)
        lib = bpy.data.objects.new(key, objs[0].data)
        bpy.context.scene.collection.objects.link(lib)
        lib_objs.append(lib)
        lo = Vector([min(c[i] for c in objs[0].bound_box) for i in range(3)])
        hi = Vector([max(c[i] for c in objs[0].bound_box) for i in range(3)])
        placements[key] = {
            "aabb": [list(lo), list(hi)],
            "polys": len(objs[0].data.polygons),
            "xf": [[list(r) for r in o.matrix_world] for o in objs],
        }
    export(lib_objs, os.path.join(OUT, "props_lib.glb"))
    with open(os.path.join(OUT, "placements.json"), "w") as f:
        json.dump(placements, f)
    log("props", len(placements), "unique,", sum(len(p["xf"]) for p in placements.values()), "placed")


def bake_heights(ground):
    deps = bpy.context.evaluated_depsgraph_get()
    bm = bmesh.new()
    for o in ground:
        me = o.evaluated_get(deps).to_mesh()
        me.transform(o.matrix_world)
        bm.from_mesh(me)
        o.evaluated_get(deps).to_mesh_clear()
    tree = BVHTree.FromBMesh(bm)
    lo = Vector((min(world_aabb(o)[0].x for o in ground), min(world_aabb(o)[0].y for o in ground)))
    hi = Vector((max(world_aabb(o)[1].x for o in ground), max(world_aabb(o)[1].y for o in ground)))
    # The playable valley: clamp to a sane window around the town (the far brushes are backdrop).
    lo.x, lo.y = max(lo.x, -400.0), max(lo.y, -420.0)
    hi.x, hi.y = min(hi.x, 400.0), min(hi.y, 380.0)
    nx = int((hi.x - lo.x) / HEIGHT_STEP) + 1
    ny = int((hi.y - lo.y) / HEIGHT_STEP) + 1
    data = bytearray()
    misses = 0
    for j in range(ny):
        y = lo.y + j * HEIGHT_STEP
        for i in range(nx):
            x = lo.x + i * HEIGHT_STEP
            hit = tree.ray_cast(Vector((x, y, 600.0)), Vector((0, 0, -1)), 2000.0)
            if hit[0] is None or hit[0].z < UNDERGROUND_Z:
                misses += 1
                z = -50.0
            else:
                z = hit[0].z
            data += struct.pack("<f", z)
    with open(os.path.join(OUT, "height.bin"), "wb") as f:
        f.write(data)
    with open(os.path.join(OUT, "height.json"), "w") as f:
        json.dump({"origin": [lo.x, lo.y], "step": HEIGHT_STEP, "nx": nx, "ny": ny,
                   "axes": "blender x, blender y; value is blender z"}, f)
    log("heights", nx, "x", ny, "misses", misses)
    bm.free()


normalise_materials()
with open(os.path.join(OUT, "blends.json"), "w") as f:
    json.dump(BLENDS, f)
log("blend materials", len(BLENDS))
ground, backdrop, props = classify()
bake_heights(ground)
export(ground, os.path.join(OUT, "ground.glb"))
export(backdrop, os.path.join(OUT, "backdrop.glb"))
export_props(props)
log("DONE")
