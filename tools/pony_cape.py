"""TRIXIE'S CAPE (2026-12-22): cut from her own body mesh, so it bends with every clip.

export_blend.py --cape calls add_cape() on the finished rig, before the clips are baked: the
body's back and flanks are copied with their bone weights, pushed off the skin, flared to a hem,
given a standing collar and thickness, and painted violet with stars (her show cape, S1 "Boast
Busters")."""
import bmesh
import bpy
import math
import random
from mathutils import Vector


def _star(px, w, h, cx, cy, r, col, turn):
    for y in range(int(cy - r) - 1, int(cy + r) + 2):
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            dx, dy = x - cx, y - cy
            d = math.hypot(dx, dy)
            a = (math.atan2(dy, dx) + turn) % (2 * math.pi / 5)
            k = abs(a - math.pi / 5) / (math.pi / 5)          # 1 at a point, 0 between two
            edge = r * (0.42 + 0.58 * k ** 1.7)
            if d <= edge:
                i = ((y % h) * w + (x % w)) * 4
                px[i:i + 4] = [*col, 1.0]


def _cloth():
    w = h = 512
    base = (0.40, 0.30, 0.66)
    px = [*base, 1.0] * (w * h)
    rng = random.Random(5)
    cols = [(0.98, 0.86, 0.42), (0.62, 0.84, 0.98), (0.96, 0.95, 1.0)]
    n = 0
    for gy in range(4):
        for gx in range(4):
            _star(px, w, h, (gx + 0.5 + 0.5 * (gy % 2)) * 128 + rng.uniform(-14, 14),
                  (gy + 0.5) * 128 + rng.uniform(-14, 14), rng.choice((22, 30, 38)), cols[n % 3], rng.uniform(0, 6))
            n += 1
    img = bpy.data.images.new("cape", w, h)
    img.pixels = px
    img.pack()
    return img


def _material(name, image=None, color=(1, 1, 1, 1)):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.9
    if image is not None:
        t = m.node_tree.nodes.new("ShaderNodeTexImage")
        t.image = image
        m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
    else:
        b.inputs["Base Color"].default_value = color
    return m


def add_cape(objects):
    arm = next(o for o in objects if o.type == "ARMATURE")
    body = next(o for o in objects if o.type == "MESH" and "feral/bodies" in (o.name + o.data.name))
    head = lambda n: arm.matrix_world @ arm.data.bones[n].head_local
    hip, chest = head("Pelvis"), head("Chest2")
    fwd = chest - hip
    fwd.z = 0
    span = fwd.length                                # 0.44 on the game's scale: every size hangs off it
    fwd.normalize()
    side = Vector((0, 0, 1)).cross(fwd)
    u = span / 0.44
    cape = body.copy()
    cape.data = body.data.copy()
    cape.name = cape.data.name = "Cape"
    body.users_collection[0].objects.link(cape)
    if cape.data.shape_keys:
        cape.shape_key_clear()
    mw = cape.matrix_world
    inv = mw.inverted()
    bm = bmesh.new()
    bm.from_mesh(cape.data)
    bm.transform(mw)
    # (Her body is two halves, split down the back.)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.002 * u)
    s = lambda p: (p - hip).dot(fwd) / u
    planes = [(hip + fwd * (-0.20 * u), -fwd), (chest + fwd * (0.10 * u) + Vector((0, 0, 0.06 * u)), (fwd * 0.8 + Vector((0, 0, 0.6))).normalized()),
              (hip + Vector((0, 0, -0.25 * u)), Vector((0, 0, -1)))]
    for co, no in planes:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no, clear_outer=True)
    # The hem rises toward the chest, so the forelegs stay clear.
    hem_n = (Vector((0, 0, -1)) + fwd * 0.36).normalized()
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:],
                           plane_co=hip + fwd * (0.16 * u) + Vector((0, 0, -0.25 * u)), plane_no=hem_n, clear_outer=True)
    # Keep the biggest piece (the inside of a leg can survive the cuts on its own).
    left, best = set(bm.verts), []
    while left:
        todo, isle = [left.pop()], []
        while todo:
            v = todo.pop()
            isle.append(v)
            for e in v.link_edges:
                o = e.other_vert(v)
                if o in left:
                    left.discard(o)
                    todo.append(o)
        if len(isle) > len(best):
            best = isle
    keep = set(best)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v not in keep], context="VERTS")
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1, use_grid_fill=True)
    bm.normal_update()
    top = max(v.co.z for v in bm.verts)
    for v in bm.verts:
        fall = min(1.0, max(0.0, (top - v.co.z) / (0.34 * u)))
        out = side * (1 if (v.co - hip).dot(side) > 0 else -1)
        wave = 0.012 * u * math.sin(s(v.co) * 38.0) * fall * fall
        v.co += v.normal * (0.022 * u) + out * (0.055 * u * fall * fall + wave)
    bm.normal_update()
    # The collar: the front edge, stood up and out.
    front = [e for e in bm.edges if e.is_boundary and all(s(v.co) > 0.34 for v in e.verts)
             and all(v.co.z > hip.z - 0.02 * u for v in e.verts)]
    ext = bmesh.ops.extrude_edge_only(bm, edges=front)
    collar = [g for g in ext["geom"] if isinstance(g, bmesh.types.BMVert)]
    mid = chest + Vector((0, 0, 0.05 * u))
    for v in collar:
        r = v.co - mid
        r -= fwd * r.dot(fwd)
        v.co += r.normalized() * (0.045 * u) + fwd * (0.035 * u) + Vector((0, 0, 0.02 * u))
    collar_f = {f for v in collar for f in v.link_faces}
    uv = bm.loops.layers.uv.verify()
    cape.data.materials.clear()
    cape.data.materials.append(_material("cape", _cloth()))
    cape.data.materials.append(_material("cape_lining", color=(0.56, 0.78, 0.95, 1)))
    for f in bm.faces:
        f.smooth = True
        f.material_index = 1 if f in collar_f else 0
        for l in f.loops:
            p = l.vert.co
            across = (p - hip).dot(side)
            girth = math.copysign(abs(across) + (top - p.z), across)       # laid flat over the back
            l[uv].uv = (s(p) * 1.9, girth / u * 1.9)
    bm.transform(inv)
    bm.to_mesh(cape.data)
    bm.free()
    sol = cape.modifiers.new("Thick", "SOLIDIFY")
    sol.thickness = 0.008 * u / max(mw.to_scale().x, 1e-6)
    sol.offset = -1
    sol.material_offset = 1
    cape.modifiers.move(len(cape.modifiers) - 1, 0)
    print(f"CAPE verts={len(cape.data.vertices)} span={span:.3f}")
    return cape
