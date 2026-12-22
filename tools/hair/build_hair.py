"""The Mane Six's own hair as parts any pony in the creator can wear (playtest note N2).

    tools/bin/blender/blender -b -P tools/hair/build_hair.py -- [twilight rarity ...]

The Mane Six stand on another rig and a slightly different head from the 38 donor bodies
(docs/pipeline.md 5b), so PartGraft cannot take their hair as it is. For each pony this:
  1. learns how the Mane Six's body maps onto a donor's (both are the same show pony, a few
     centimetres apart): a smooth warp fitted skin to skin, never by hand;
  2. carries her forelock, mane and tail through it, and lifts any strand that lay outside
     her own skin back outside the donor's;
  3. carries her hair bones through too, hung from the donor rig's Head and Pelvis, so the
     springs (scripts/pony_rig.gd) swing it as they do on her;
  4. thins it, gives it the four materials DonorTable.part_row names (mane, mane2, tail,
     tail2) and writes game/assets/models/hair/<id>.glb.
Every donor shares one body template and one core skeleton, so one fit serves them all.
"""
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PONIES = os.path.join(ROOT, "game", "assets", "converted", "ponies")
OUT = os.path.join(ROOT, "game", "assets", "models", "hair")
FIT_BODY = "trixie"
# Her materials that take the second hair color, as (mane, tail); every other one takes the
# first. Rainbow Dash's stripes alternate, and her warm forelock meets her cool mane in step at
# the crown, so any two colors still read as stripes.
SECOND = {
    "twilight": ({"Hair_Purple", "Hair_Pink"}, {"Hair_Purple", "Hair_Pink"}),
    "rainbowdash": ({"Hair_O", "Hair_B"}, {"Hair_O", "Hair_G", "Hair_P"}),
    "fluttershy": (set(), set()),
    "rarity": (set(), set()),
    "applejack": ({"AJ_Band"}, {"AJ_Band"}),
}
# Triangles kept, forelock and mane / tail.
BUDGET = (8000, 4500)
# Tail bones kept in a row. The run's tail carriage (actors/pony/tail_carry.gd) lifts every
# bone a little more than the last, so Fluttershy's ten stood her tail's tip on end.
TAIL_BONES = 7
# How far off the donor's skin a strand that was off hers must stay.
CLEAR = 0.012
RIG = {"DEF_Head": "Head", "DEF_Neck1": "Neck", "DEF_Neck2": "Neck", "DEF_Hip": "Pelvis"}
# Whose crown is bare behind the forelock, on her own model too: seldom seen on her, but the
# game's camera follows the player from exactly there. They get a cap of hair on the scalp.
CAPPED = {"rarity", "fluttershy"}
KEEP = ["Head", "Neck", "Chest2", "Pelvis"]
# How much of a mane lying on the neck moves with the skin under it (the rest is her springs):
# hung from the head alone, it stood off the nape whenever the neck stretched into a gallop.
HOLD = 0.85


def load(pid):
    """Import a pony at rest; returns (armature, meshes)."""
    before = set(bpy.data.objects)
    try:
        bpy.ops.import_scene.gltf(filepath=os.path.join(PONIES, pid + ".glb"))
    except RuntimeError:
        pass  # the importer trips on two files' clips, after the geometry is in
    new = [o for o in bpy.data.objects if o not in before]
    arm = next(o for o in new if o.type == "ARMATURE")
    arm.animation_data_clear()
    arm.data.pose_position = "REST"
    bpy.context.view_layer.update()
    return arm, [o for o in new if o.type == "MESH"]


def skin(meshes, wanted):
    """The triangles of `wanted` {name fragment: materials} as (points, normals, BVH)."""
    pts, nor, tris = [], [], []
    for o in meshes:
        mats = next((m for k, m in wanted.items() if k in o.name), None)
        if mats is None:
            continue
        me = o.data
        me.calc_loop_triangles()
        used, remap = [], {}
        for t in me.loop_triangles:
            if me.materials[t.material_index].name.split(".")[0] not in mats:
                continue
            for v in t.vertices:
                if v not in remap:
                    remap[v] = len(pts) + len(used)
                    used.append(v)
            tris.append([remap[v] for v in t.vertices])
        rot = o.matrix_world.to_3x3()
        pts += [o.matrix_world @ me.vertices[v].co for v in used]
        nor += [(rot @ me.vertices[v].normal).normalized() for v in used]
    return np.array(pts), np.array(nor), BVHTree.FromPolygons(pts, tris)


def signed(bvh, p):
    """(distance off the surface, negative inside; outward normal there)."""
    co, n, _, d = bvh.find_nearest(Vector(p))
    return (d if (Vector(p) - co).dot(n) >= 0.0 else -d), n


class Warp:
    """Her skin to the donor's: matched points and how far each one moves."""

    def __init__(self, src, src_n, dst_bvh, count=3000):
        keep = src[:, 2] > 0.6
        src, src_n = src[keep], src_n[keep]
        pick = np.random.default_rng(1).permutation(len(src))[:count]
        self.p, n = src[pick], src_n[pick]
        d2 = ((self.p[:, None] - self.p[None]) ** 2).sum(2)
        q = self.p + np.array([0.0, 0.1, 0.03])
        for sigma in np.geomspace(0.4, 0.05, 40):
            step, ok = np.zeros_like(q), np.zeros(len(q))
            for i in range(len(q)):
                co, tn, _, d = dst_bvh.find_nearest(Vector(q[i]))
                if d < 0.15 and tn.dot(Vector(n[i])) > 0.4:
                    step[i], ok[i] = np.array(co) - q[i], 1.0
            w = np.exp(-d2 / (2 * sigma * sigma)) * ok[None]
            q = q + (w @ step) / np.maximum(w.sum(1), 1e-6)[:, None]
        self.d = q - self.p
        off = [abs(signed(dst_bvh, x)[0]) for x in q]
        print("FIT median=%.4f p90=%.4f" % (np.median(off), np.percentile(off, 90)))

    def __call__(self, x):
        """Move points: beside the skin with the skin, far from it with the whole region."""
        x = np.atleast_2d(np.asarray(x, dtype=float))
        out = np.empty_like(x)
        for a in range(0, len(x), 2000):
            c = x[a:a + 2000]
            d2 = ((c[:, None] - self.p[None]) ** 2).sum(2)
            near = d2.min(1)
            s = 0.05 + 0.6 * np.sqrt(near)
            w = np.exp(-(d2 - near[:, None]) / (2 * (s ** 2))[:, None])
            out[a:a + 2000] = c + (w @ self.d) / w.sum(1)[:, None]
        return out


def split(hair):
    """{'mane': [...], 'tail': [...]}: her hair meshes cut into loose locks, sorted by place."""
    parts = {"mane": [], "tail": []}
    for o in hair:
        bpy.ops.object.select_all(action="DESELECT")
        mw = o.matrix_world.copy()
        o.parent = None
        o.data.transform(mw)
        o.matrix_world.identity()
        o.modifiers.clear()
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
        bpy.ops.mesh.remove_doubles(threshold=1e-5)
        bpy.ops.mesh.separate(type="LOOSE")
        bpy.ops.object.mode_set(mode="OBJECT")
        for piece in bpy.context.selected_objects:
            y = np.mean([v.co.y for v in piece.data.vertices])
            parts["tail" if y < -0.25 else "mane"].append(piece)
    return parts


def lift(me, before, src_bvh, dst_bvh):
    """Raise strands that sank into the donor's skin but lay outside hers."""
    want = np.array([max(0.0, min(CLEAR, signed(src_bvh, p)[0])) for p in before])
    edges = np.array([e.vertices[:] for e in me.edges])
    co = np.array([v.co for v in me.vertices])
    count = 0
    for _ in range(8):
        push = np.zeros_like(co)
        for i in range(len(co)):
            if want[i] <= 0.0:
                continue
            d, n = signed(dst_bvh, co[i])
            if d < want[i]:
                push[i] = np.array(n) * (want[i] - d)
                count += 1
        if not push.any():
            break
        # Neighbors come along, or a single raised vertex reads as a spike.
        size = np.linalg.norm(push, axis=1)
        for _ in range(3):
            for a, b in ((0, 1), (1, 0)):
                half = push[edges[:, a]] * 0.7
                grow = np.linalg.norm(half, axis=1) > size[edges[:, b]]
                push[edges[grow, b]] = half[grow]
                size = np.linalg.norm(push, axis=1)
        co += push
    for v, p in zip(me.vertices, co):
        v.co = p
    return count


def skin_weights(meshes):
    """(tree, [(head, neck, chest) shares]) of the donor's skin, by vertex."""
    pts, shares = [], []
    for o in meshes:
        if not any(k in o.name for k in ("/bodies/", "/heads/", "/ears/")):
            continue
        names = [g.name for g in o.vertex_groups]
        for v in o.data.vertices:
            w = [0.0, 0.0, 0.0]
            for g in v.groups:
                n = names[g.group]
                w[1 if n == "Neck" else 2 if ("Chest" in n or "Should" in n or "Pelvis" in n
                    or "arm" in n) else 0] += g.weight
            pts.append(o.matrix_world @ v.co)
            shares.append(np.array(w) / max(sum(w), 1e-6))
    tree = KDTree(len(pts))
    for i, p in enumerate(pts):
        tree.insert(p, i)
    tree.balance()
    return tree, shares


def hold(o, dst_bvh, under):
    """Give each vertex of a neck mane its share of the skin it lies on, less with distance."""
    me = o.data
    tree, shares = under
    d = np.array([max(0.0, signed(dst_bvh, v.co)[0]) for v in me.vertices])
    t = np.clip((d - 0.05) / 0.17, 0.0, 1.0)
    share = HOLD * (1.0 - t * t * (3.0 - 2.0 * t))
    e = np.array([x.vertices[:] for x in me.edges])
    n = np.maximum(np.bincount(e.ravel(), minlength=len(d)), 1)
    for _ in range(12):  # evened out along the hair, so no lock tears at the edge
        share = 0.5 * share + 0.5 * (np.bincount(e[:, 0], share[e[:, 1]], len(d))
                                     + np.bincount(e[:, 1], share[e[:, 0]], len(d))) / n
    groups = [o.vertex_groups.get(b) or o.vertex_groups.new(name=b) for b in KEEP[:3]]
    for v in me.vertices:
        for g in v.groups:
            g.weight *= 1.0 - share[v.index]
        near = tree.find_n(v.co, 12)
        k = np.array([1.0 / (x[2] + 0.01) for x in near])
        w = (k[:, None] * np.array([shares[x[1]] for x in near])).sum(0) / k.sum()
        for g, x in zip(groups, w):
            if x * share[v.index] > 1e-3:
                g.add([v.index], float(x * share[v.index]), "ADD")


def crown(meshes):
    """A thin pad of hair over the donor's scalp, from the mane to her right ear, its rim tucked
    under the skin so it has no edge."""
    bm = bmesh.new()
    for o in meshes:
        if "/ears/" not in o.name and "/heads/" not in o.name:
            continue
        one = o.data.copy()
        skin_slots = {i for i, m in enumerate(one.materials) if m.name.split(".")[0] == "body"}
        one.transform(o.matrix_world)
        part = bmesh.new()
        part.from_mesh(one)
        bmesh.ops.delete(part, geom=[f for f in part.faces if f.material_index not in skin_slots],
                         context="FACES")
        part.to_mesh(one)
        part.free()
        bm.from_mesh(one)
        bpy.data.meshes.remove(one)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    # Each plane as (a point on it, the way out): between the lock and the ear, forelock to nape.
    sides = [(Vector(at), Vector(out).normalized()) for at, out in (
        ((0.2, 0.3, 0), (1, -0.55, 0)), ((-0.07, 0, 0), (-1, 0, 0)), ((0, 0.64, 0), (0, 1, 0)),
        ((0, 0, 1.55), (1.15, 0, -1)))]
    for at, out in sides:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-5,
                               plane_co=at, plane_no=out, clear_outer=True)
    bm.normal_update()
    # The scalp only: the ear's own cup and the skull's inside go.
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().y < 0.1
                               or f.normal.z < -0.2], context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.normal_update()
    while bm.verts.layers.deform:  # the scalp's own weights, by another object's group numbers
        bm.verts.layers.deform.remove(bm.verts.layers.deform[0])
    # Rising from under the skin at the edge, so its hairline is a smooth curve on her scalp.
    for v, n in [(v, v.normal.copy()) for v in bm.verts]:
        t = min(max(min((at - v.co).dot(out) for at, out in sides) / 0.05, 0.0), 1.0)
        v.co += n * (0.02 * t * (2.0 - t) - 0.006)
    me = bpy.data.meshes.new("cap")
    bm.to_mesh(me)
    bm.free()
    me.materials.clear()
    me.materials.append(material("cap"))
    for p in me.polygons:
        p.material_index = 0
    o = bpy.data.objects.new("cap", me)
    bpy.context.collection.objects.link(o)
    o.vertex_groups.new(name="Head").add(list(range(len(me.vertices))), 1.0, "REPLACE")
    print("CAP", len(me.polygons))
    return o


def used(o):
    """The names of the groups that hold any of `o`'s vertices."""
    return {o.vertex_groups[g.group].name for v in o.data.vertices for g in v.groups
            if g.weight > 0.01}


def rename(o, kind, clean, folded):
    """Her chains keep their weights; her head, neck and hip become the donor's."""
    for g in list(o.vertex_groups):
        new = clean.get(g.name) or folded.get(g.name) or RIG.get(g.name, "Pelvis" if kind == "tail" else "Head")
        if new == g.name:
            continue
        into = o.vertex_groups.get(new)
        if into is None:
            g.name = new
            continue
        for v in o.data.vertices:
            w = next((x.weight for x in v.groups if x.group == g.index), 0.0)
            if w > 0.0:
                into.add([v.index], w, "ADD")
        o.vertex_groups.remove(g)


def material(name):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    return m


def finish(pid, kind, pieces, budget):
    """Join, recolor, thin and smooth one part."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in pieces:
        o.select_set(True)
    o = pieces[0]
    bpy.context.view_layer.objects.active = o
    if len(pieces) > 1:
        bpy.ops.object.join()
    me = o.data
    names = SECOND[pid][0 if kind == "mane" else 1]
    second = [m.name.split(".")[0] in names for m in me.materials]
    slots = [second[p.material_index] for p in me.polygons]
    me.materials.clear()
    for n in ([kind] + ([kind + "2"] if any(slots) else [])):
        me.materials.append(material(n))
    for p, s in zip(me.polygons, slots):
        p.material_index = int(s)
        p.use_smooth = True
    while me.uv_layers:
        me.uv_layers.remove(me.uv_layers[0])
    while me.color_attributes:
        me.color_attributes.remove(me.color_attributes[0])
    me.calc_loop_triangles()
    tris = len(me.loop_triangles)
    if tris > budget:
        # Where two colors meet stays as modeled: a stripe's edge thinned with the rest is ragged.
        sides = [set() for _ in me.vertices]
        for p in me.polygons:
            for v in p.vertices:
                sides[v].add(p.material_index)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_mode(type="VERT")
        bpy.ops.mesh.select_all(action="DESELECT")
        bpy.ops.object.mode_set(mode="OBJECT")
        for v, at in zip(me.vertices, sides):
            v.select = len(at) == 1
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.decimate(ratio=budget / tris)
        bpy.ops.mesh.quads_convert_to_tris()
        bpy.ops.object.mode_set(mode="OBJECT")
    o.name = "%ss/%s_%s" % (kind, kind, pid)
    me.name = o.name
    return o


def build(pid):
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    for blk in (bpy.data.meshes, bpy.data.armatures, bpy.data.materials, bpy.data.actions,
                bpy.data.images):
        for x in list(blk):
            blk.remove(x)
    rig, dst_meshes = load(FIT_BODY)
    _, _, dst_fit = skin(dst_meshes, {"/bodies/": {"body"}, "/heads/": {"body"}, "/ears/": {"body"}})
    _, _, dst_all = skin(dst_meshes, {"/bodies/": {"body"}, "/ears/": {"body"},
                                      "/heads/": {"body", "eyeball_l", "eyeball_r"}})
    under = skin_weights(dst_meshes)
    cap = crown(dst_meshes) if pid in CAPPED else None
    for o in dst_meshes:
        bpy.data.objects.remove(o)
    for m in [m for m in bpy.data.materials if m.name != "cap"]:  # the donor's own "tail" would answer for ours
        bpy.data.materials.remove(m)
    arm, meshes = load(pid)
    src, src_n, src_bvh = skin(meshes, {"Base_Body": {"Base_Body", "Base_Outline"}})
    warp = Warp(src, src_n, dst_fit)
    hair = [o for o in meshes if o.name.split(".")[0].split("_")[-1] in ("Hair", "Tail")]
    parts = split(hair)

    # The tail moves as one piece, with the skin round its root: nothing else holds it.
    roots = np.array([v.co for o in parts["tail"] for v in o.data.vertices])
    roots = roots[roots[:, 1] > roots[:, 1].max() - 0.06]
    tail_by = (warp(roots) - roots).mean(0)
    move = {"mane": warp, "tail": lambda x: np.atleast_2d(np.asarray(x, dtype=float)) + tail_by}
    print("TAIL_BY", pid, tail_by.round(3))

    # Her hair bones, on the donor's rig.
    bones, folded = [], {}
    for b in arm.data.bones:
        if b.name.startswith("DEF_") and any(k in b.name for k in ("Mane", "Hair", "Tail")):
            rank = b.name.split("-")[-1]
            if b.name.startswith("DEF_Tail1-") and int(rank) > TAIL_BONES:
                folded[b.name] = "DEF_Tail1_%d" % TAIL_BONES
                continue
            m = move["tail" if "Tail" in b.name else "mane"]
            h, t = arm.matrix_world @ b.head_local, arm.matrix_world @ b.tail_local
            ends = m([h, t])
            z = (arm.matrix_world.to_3x3() @ b.matrix_local.to_3x3()).col[2].copy()
            bones.append((b.name, b.parent.name, ends, z))
    inv = rig.matrix_world.inverted()
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    eb = rig.data.edit_bones
    keep = set()
    for n in KEEP:
        b = eb[n]
        while b is not None:
            keep.add(b.name)
            b = b.parent
    for b in list(eb):
        if b.name not in keep:
            eb.remove(b)
    clean = {n: n.replace(".", "_").replace("-", "_") for n, _, _, _ in bones}
    for n, _, ends, z in bones:
        b = eb.new(clean[n])
        b.head, b.tail = inv @ Vector(ends[0]), inv @ Vector(ends[1])
        b.align_roll(inv.to_3x3() @ z)
    for n, p, _, _ in bones:
        eb[clean[n]].parent = eb[clean.get(p) or RIG.get(p, "Head")]
    bpy.ops.object.mode_set(mode="OBJECT")

    done = []
    for kind, budget in zip(("mane", "tail"), BUDGET):
        for o in parts[kind]:
            before = np.array([v.co for v in o.data.vertices])
            for v, p in zip(o.data.vertices, move[kind](before)):
                v.co = p
                if kind == "tail":
                    v.co.z = max(v.co.z, 0.015)  # off the ground
            n = lift(o.data, before, src_bvh, dst_all) if kind == "mane" else 0
            print("LOCK", pid, kind, len(before), "lifted", n)
            on_neck = any("Mane" in g.name for g in o.vertex_groups if g.name in used(o))
            rename(o, kind, clean, folded)
            if on_neck:
                hold(o, dst_all, under)
        if kind == "mane" and cap is not None:
            parts[kind].append(cap)
        o = finish(pid, kind, parts[kind], budget)
        o.data.transform(inv)
        o.parent = rig
        o.matrix_parent_inverse.identity()
        o.matrix_basis.identity()
        o.modifiers.new("Armature", "ARMATURE").object = rig
        done.append(o)

    for o in list(bpy.data.objects):
        if o is not rig and o not in done:
            bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action="SELECT")
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, pid + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_animations=False, export_morph=False, export_texcoords=False,
                              export_skins=True, export_influence_nb=4, export_yup=True)
    print("HAIR_OK %s %d KB %s" % (pid, os.path.getsize(path) // 1024,
          [(o.name, len(o.data.polygons)) for o in done]))


if __name__ == "__main__":
    ids = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for one in ids or list(SECOND):
        build(one)
