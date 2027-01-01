"""Model every prop the ponies' catching games lay out (game/char_games/*.gd) as small .glb files.

    tools/bin/blender/blender -b -P tools/blender_props/build_game_props.py -- [--only a,b] [--out DIR]

Playtest 2026-12-21, N25 (owner): "Mini games with rudimentary shapes piss me off, use real
graphics, a circle red isn't an apple". These replace char_game.gd's prop() boxes and balls.
char_game.gd model(&"apple", at, size) stands one and dresses it in the toon shader.

AUTHORED IN GODOT'S AXES: x right, y up, the front toward +z; pick() turns that into
Blender's when a part is made. 1 unit = 1 m; a pony is about 2 m tall to her ears.

COLOURS are flat. A few materials have a job:
  m_tint, m_tint_l, m_tint_d   the part a game recolours (char_game.gd tint()), and its
                               lighter and darker shades
  m_glass                      see-through (the game gives it one shared glass material)
  m_lamp, m_neon, m_neon_pink  glow by themselves
Every other colour is a swatch of palette.png (written here too) under ONE material, m_pal: the
game gives all props the same toon material wearing it, so a whole prop is one draw call.
A model with moving parts has one named object per part, its origin at its pivot.
"""
import argparse
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ap = argparse.ArgumentParser()
ap.add_argument("--only", default="")
ap.add_argument("--out", default=os.path.join(ROOT, "game", "assets", "models", "games"))
args = ap.parse_args(argv)

# sRGB hex. "name": colour, or (colour, glow strength).
PAL = {
    "tint": "f4f1ea", "tint_l": "ffffff", "tint_d": "c9c4ba", "glass": "cfeaff",
    "bark": "7d5234", "bark_d": "5b3a26", "leaf": "5fae3c", "leaf_l": "8bcf4f", "leaf_d": "3f8738",
    "wood": "c08a52", "wood_l": "d9a768", "wood_d": "8f5f38", "wood_dd": "5f3d28",
    "iron": "5b5d6e", "iron_d": "3b3d4c", "steel": "c3cad6",
    "red": "e23b3b", "red_d": "a92536", "white": "fbf8f1", "cream": "fff0cf",
    "gold": "f7c23c", "gold_d": "cf8f22", "gold_l": "ffe07a",
    "grape": "7d35a8", "grape_l": "a45ad0", "grape_d": "5a2280", "juice": "a02a96",
    "pink": "ff8fbf", "pink_l": "ffc4dc", "pink_d": "e05a97",
    "cactus": "5aa84e", "cactus_d": "3f8142", "sand": "ecc98a", "sand_d": "cfa566",
    "soil": "7b4d30", "soil_d": "5c3824", "soil_l": "96623d",
    "carrot": "ff8a24", "carrot_d": "dc6a14",
    "straw": "e2b765", "straw_d": "b98843",
    "board": "2f6b54", "chalk": "f6f6ee",
    "sky": "7fd0f5", "blue": "3f7fe0", "blue_d": "2a55a8",
    "paper": "fdf5de", "paper_d": "e4d3ac",
    "stone": "a5a2ab", "stone_l": "c4c1c9", "stone_d": "7d7a88", "stone_dd": "5f5c6c",
    "lime": "a9a79a", "lime_l": "cbc9b8", "lime_d": "7f7d78",
    "slab": "ded6c3", "slab_l": "f1ead9", "slab_d": "b9ae98",
    "teal": "63cfc0", "teal_d": "3c9f98", "teal_l": "a6ebdf",
    "water": "4fb4ea", "water_l": "86d3f5", "water_ll": "c5ecfb",
    "violet": "8a5fd0", "violet_d": "5e3da0", "violet_l": "b596ea",
    "night": "373a86", "night_l": "565ab4", "night_d": "262860",
    "crust": "e9a94e", "crust_l": "f6c876", "crust_d": "c07f30", "cherry": "c3203f",
    "orange": "ff7a22", "orange_d": "d4570f", "rubber": "33323f", "rubber_l": "55546a",
    "black": "22222e", "black_l": "3a3a4c",
    "lamp": ("ffdf8a", 1.6), "neon": ("55d6ff", 1.6), "neon_pink": ("ff5fae", 1.4),
    # Only ever add at the END: a color's place in this list is its place in palette.png.
    # The Rainbow Factory (props_factory.py).
    "cloud_g": "93979e", "cloud_gd": "6b6f77", "cloud_gl": "bdc1c6", "gun": "525861", "gun_d": "30343c", "gun_l": "777d87",
    "maroon": "8a2740", "maroon_d": "571a2e", "blood": "8e0f1f", "blood_d": "5c0916",
    "sun": "ffd75e", "sun_l": "ffeaa2", "sun_d": "e8b23a", "tile": "9fc3cc", "tile_d": "7ba2b0", "tile_l": "c3dee2",
    "pine": "2a6a5c", "pine_d": "1b4a43", "mahog": "7a3829", "mahog_d": "50231d", "lamp_red": ("ff3a2e", 2.2),
    # Appleloosa (props_apple.py): red dirt, mesa bands, sun-bleached boards; Sunny Acres' yellow is the factory's.
    "dirt": "d9834a", "dirt_d": "b9643a", "mesa": "d86a3c", "mesa_l": "f0a060", "mesa_d": "a94632",
    "mesa_c": "f3c58a", "plank": "d8b48a", "plank_l": "ecd3ac", "plank_d": "a98560",
    "mint": "8fd3b0", "mint_d": "5aa587",
    "brick": "b5523c", "denim": "4c6fa8", "rose": "e79a92",
    # Canterlot (props_gala.py): white stone with a lavender shade side, lit panes.
    "pearl": "efe9f7", "pearl_d": "d3c6e8", "pearl_s": "b3a2d6",
    "pane": ("ffce86", 0.9), "pane_v": ("a98af0", 0.45),
    # The Squeezy's cone; a timberwolf's brow.
    "olive": "b7bf2c", "olive_d": "4c5a3c",
    # Smarty Pants (props_odd.py).
    "doll": "a8949c", "doll_d": "86727c", "yarn": "54303a",
}

BUILDERS = {}
OWN = [k for k, e in PAL.items() if k.startswith("tint") or k == "glass" or not isinstance(e, str)]
SWATCHES = list(PAL)
COLS, ROWS_, PX = 16, 8, 4
assert len(SWATCHES) <= COLS * ROWS_, "palette.png is full: a color past its end comes out white"


def swatch_uv(key):
    i = SWATCHES.index(key)
    return ((i % COLS + 0.5) / COLS, 1.0 - (i // COLS + 0.5) / ROWS_)


def write_palette(path):
    import struct
    import zlib
    rows = b""
    for y in range(ROWS_ * PX):
        rows += b"\0"
        for x in range(COLS * PX):
            i = (y // PX) * COLS + x // PX
            e = PAL[SWATCHES[i]] if i < len(SWATCHES) else "ffffff"
            rows += bytes.fromhex(e if isinstance(e, str) else e[0])

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", COLS * PX, ROWS_ * PX, 8, 2, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))


def model(name):
    def wrap(fn):
        BUILDERS[name] = fn
        return fn
    return wrap


# --- the kit -----------------------------------------------------------------------------

def srgb(h):
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255.0
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return out


def mat(key):
    name = "m_" + key
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        e = PAL.get(key, "ffffff")
        c = srgb(e if isinstance(e, str) else e[0])
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (c[0], c[1], c[2], 1.0)
        b.inputs["Roughness"].default_value = 1.0
        if not isinstance(e, str):
            b.inputs["Emission Color"].default_value = (c[0], c[1], c[2], 1.0)
            b.inputs["Emission Strength"].default_value = e[1]
    return m


def xf(at=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    """Euler degrees, x then y then z about fixed axes."""
    r = Euler([math.radians(a) for a in rot], "XYZ").to_matrix().to_4x4()
    if isinstance(scale, (int, float)):
        scale = (scale,) * 3
    return Matrix.Translation(at) @ r @ Matrix.Diagonal((*scale, 1.0))


def aim(a, b):
    """A frame at `a` whose +y points at `b`."""
    d = Vector(b) - Vector(a)
    return Matrix.Translation(a) @ d.to_track_quat("Y", "Z").to_matrix().to_4x4()


class Part:
    def __init__(self, name, pivot=(0, 0, 0), sharp=38.0):
        self.name = name
        self.pivot = Vector(pivot)
        self.sharp = sharp
        self.v, self.f, self.m = [], [], []
        self.mats = []

    def _mi(self, key):
        if key not in self.mats:
            self.mats.append(key)
        return self.mats.index(key)

    def add(self, verts, faces, key, M=None):
        """faces: lists of indices; key: one material, or one per face."""
        base = len(self.v)
        for p in verts:
            q = Vector(p)
            self.v.append(M @ q if M is not None else q)
        for i, f in enumerate(faces):
            self.f.append([base + k for k in f])
            self.m.append(self._mi(key if isinstance(key, str) else key[i]))
        return self

    def add_bm(self, bm, key, M=None):
        bm.verts.ensure_lookup_table()
        for i, v in enumerate(bm.verts):
            v.index = i
        self.add([v.co.copy() for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], key, M)
        bm.free()
        return self

    def box(self, key, size, at=(0, 0, 0), rot=(0, 0, 0), bevel=0.02, taper=1.0, seg=1):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            k = taper if v.co.y > 0 else 1.0
            v.co = Vector((v.co.x * size[0] * k, v.co.y * size[1], v.co.z * size[2] * k))
        if bevel > 0:
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bevel, min(size) * 0.45), segments=seg,
                            profile=0.6, affect="EDGES", clamp_overlap=True)
        return self.add_bm(bm, key, xf(at, rot))

    def beam(self, key, a, b, w, d=None, bevel=0.015):
        """A squared timber from a to b."""
        L = (Vector(b) - Vector(a)).length
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        d = d or w
        for v in bm.verts:
            v.co = Vector((v.co.x * w, (v.co.y + 0.5) * L, v.co.z * d))
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bevel, w * 0.3, d * 0.3), segments=1, affect="EDGES")
        return self.add_bm(bm, key, aim(a, b))

    def lathe(self, key, prof, seg=14, at=(0, 0, 0), rot=(0, 0, 0), M=None, wave=0.0, waves=0, keys=None):
        """Spin (r, y) points, bottom to top. keys: a material per band. wave: scallops."""
        verts, faces, ks, rings = [], [], [], []
        for r, y in prof:
            if r <= 1e-5:
                rings.append([len(verts)])
                verts.append((0, y, 0))
            else:
                ring = []
                for i in range(seg):
                    a = math.tau * i / seg
                    rr = r * (1.0 + wave * math.cos(a * waves)) if waves else r
                    ring.append(len(verts))
                    verts.append((math.sin(a) * rr, y, math.cos(a) * rr))
                rings.append(ring)
        for j in range(len(rings) - 1):
            a, b = rings[j], rings[j + 1]
            k = keys[j] if keys else key
            for i in range(seg):
                n = (i + 1) % seg
                if len(a) == 1 and len(b) == 1:
                    break
                if len(a) == 1:
                    faces.append([a[0], b[n], b[i]])
                elif len(b) == 1:
                    faces.append([a[i], a[n], b[0]])
                else:
                    faces.append([a[i], a[n], b[n], b[i]])
                ks.append(k)
        return self.add(verts, faces, ks, M if M is not None else xf(at, rot))

    def disc(self, key, r, h, at=(0, 0, 0), rot=(0, 0, 0), seg=14, bevel=0.02, r2=None, M=None):
        """A drum: base at y 0, top at h, softened rims."""
        t = r2 if r2 is not None else r
        b = min(bevel, h * 0.45)
        return self.lathe(key, [(0, 0), (r - b, 0), (r, b), (t, h - b), (t - b, h), (0, h)], seg, at, rot, M)

    def ball(self, key, rad, at=(0, 0, 0), rot=(0, 0, 0), seg=12, rings=7):
        if isinstance(rad, (int, float)):
            rad = (rad,) * 3
        prof = [(math.sin(math.pi * i / rings), -math.cos(math.pi * i / rings)) for i in range(rings + 1)]
        prof[0], prof[-1] = (0, -1), (0, 1)
        return self.lathe(key, prof, seg, M=xf(at, rot, rad))

    def tube(self, key, pts, r, seg=7, smooth=3, flat=1.0, close=False):
        """A round bar through pts (a curve through them); r: one radius or (first, last) or a
        list per point. flat < 1 squashes it into a ribbon."""
        P = [Vector(p) for p in pts]
        if isinstance(r, (int, float)):
            R = [r] * len(P)
        elif len(r) == 2 and len(P) != 2:
            R = [r[0] + (r[1] - r[0]) * i / (len(P) - 1) for i in range(len(P))]
        else:
            R = list(r)
        if smooth > 1 and (len(P) > 2):
            Q, S = [], []
            n = len(P)
            for i in range(n if close else n - 1):
                g = (lambda k: P[k % n]) if close else (lambda k: P[max(0, min(n - 1, k))])
                p0, p1, p2, p3 = g(i - 1), g(i), g(i + 1), g(i + 2)
                for s in range(smooth):
                    t = s / smooth
                    Q.append(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                                    + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
                    S.append(R[i] + (R[(i + 1) % n] - R[i]) * t)
            if not close:
                Q.append(P[-1])
                S.append(R[-1])
            P, R = Q, S
        n = len(P)
        verts, faces = [], []
        up = None
        for i in range(n):
            if close:
                d = (P[(i + 1) % n] - P[i - 1]).normalized()
            else:
                d = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized()
            if up is None:
                up = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))
            up = (up - d * up.dot(d)).normalized()
            side = d.cross(up)
            for k in range(seg):
                a = math.tau * k / seg
                verts.append(P[i] + (side * math.cos(a) + up * math.sin(a) * flat) * R[i])
        for i in range(n if close else n - 1):
            j = (i + 1) % n
            for k in range(seg):
                m = (k + 1) % seg
                faces.append([i * seg + k, j * seg + k, j * seg + m, i * seg + m])
        if not close:
            faces.append(list(range(seg)))
            faces.append([(n - 1) * seg + k for k in range(seg)][::-1])
        return self.add(verts, faces, key)

    def ring(self, key, R, r, at=(0, 0, 0), rot=(0, 0, 0), seg=16, rs=6, squash=1.0):
        """A torus lying flat round +y."""
        verts, faces = [], []
        for i in range(seg):
            a = math.tau * i / seg
            for k in range(rs):
                b = math.tau * k / rs
                q = R + r * math.cos(b)
                verts.append((math.sin(a) * q, r * squash * math.sin(b), math.cos(a) * q))
        for i in range(seg):
            j = (i + 1) % seg
            for k in range(rs):
                m = (k + 1) % rs
                faces.append([i * rs + k, j * rs + k, j * rs + m, i * rs + m])
        return self.add(verts, faces, key, xf(at, rot))

    def plate(self, key, outline, depth, at=(0, 0, 0), rot=(0, 0, 0), bevel=0.02, scale=1.0, M=None):
        """An (x, y) outline (counter-clockwise), `depth` thick in z, its rims softened."""
        n = len(outline)
        area = sum(outline[i][0] * outline[(i + 1) % n][1] - outline[(i + 1) % n][0] * outline[i][1] for i in range(n))
        O = [Vector((p[0] * scale, p[1] * scale)) for p in (outline if area > 0 else outline[::-1])]
        b = min(bevel, depth * 0.45)
        inner = []
        for i in range(n):
            e1 = (O[i] - O[i - 1]).normalized()
            e2 = (O[(i + 1) % n] - O[i]).normalized()
            n1, n2 = Vector((-e1.y, e1.x)), Vector((-e2.y, e2.x))
            s = n1 + n2
            s = s.normalized() if s.length > 1e-4 else n1
            inner.append(O[i] + s * b / max(0.5, s.dot(n1)))
        h = depth / 2
        verts = [(p.x, p.y, -h) for p in inner] + [(p.x, p.y, -h + b) for p in O] \
            + [(p.x, p.y, h - b) for p in O] + [(p.x, p.y, h) for p in inner]
        faces = [list(range(n))[::-1], [3 * n + i for i in range(n)]]
        for L in range(3):
            for i in range(n):
                j = (i + 1) % n
                faces.append([L * n + i, L * n + j, (L + 1) * n + j, (L + 1) * n + i])
        return self.add(verts, faces, key, M if M is not None else xf(at, rot))

    def leaf(self, key, L, W, at=(0, 0, 0), rot=(0, 0, 0), bend=0.25, fold=0.25, M=None, rows=5):
        """A pointed leaf growing along +y from its stalk, bending toward +z. rows=3: a cheap one
        (16 triangles) for a bush's worth of them."""
        verts, faces = [], []
        for side in (0, 1):
            for i in range(rows):
                t = i / (rows - 1)
                w = W * 0.5 * math.sin(math.pi * (t ** 0.75)) if 0 < i < rows - 1 else 0.004
                z = bend * L * t * t - side * 0.03 * L * (0.3 + math.sin(math.pi * t))
                verts += [(-w, t * L, z + fold * w), (0, t * L, z), (w, t * L, z + fold * w)]
        off = rows * 3
        for i in range(rows - 1):
            for k in range(2):
                a = i * 3 + k
                faces.append([a, a + 1, a + 4, a + 3])
                faces.append([off + a, off + a + 3, off + a + 4, off + a + 1])
            if rows < 4:
                continue
            a = i * 3
            faces.append([a, a + 3, off + a + 3, off + a])
            faces.append([a + 2, off + a + 2, off + a + 5, a + 5])
        return self.add(verts, faces, key, M if M is not None else xf(at, rot))

    def rock(self, key, size, at=(0, 0, 0), rot=(0, 0, 0), seed=1, n=16, top=None, flat=False, bevel=0.05):
        """A chunky stone: the hull of a few points on an egg, edges worn. top: the material of
        its upward faces (sun-bleached, mossy)."""
        rng = random.Random(seed)
        bm = bmesh.new()
        for i in range(n):
            y = 1 - 2 * (i + 0.5) / n
            a = i * 2.39996 + rng.uniform(-0.3, 0.3)
            r = math.sqrt(max(0.0, 1 - y * y))
            q = rng.uniform(0.86, 1.08)
            bm.verts.new((math.cos(a) * r * q * size[0] / 2, max(-0.8, y * q) * size[1] / 2 * (1 if not flat else 1),
                          math.sin(a) * r * q * size[2] / 2))
        res = bmesh.ops.convex_hull(bm, input=bm.verts[:])
        bmesh.ops.delete(bm, geom=[g for g in res["geom_interior"] if isinstance(g, bmesh.types.BMVert)], context="VERTS")
        bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(14), verts=bm.verts[:], edges=bm.edges[:])
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel * min(size), segments=1, affect="EDGES", clamp_overlap=True)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        M = xf(at, rot)
        R = M.to_3x3()
        bm.normal_update()
        keys = [top if (top and (R @ f.normal).y > 0.55) else key for f in bm.faces]
        return self.add_bm(bm, keys, M)

    def puffs(self, key, balls, seg=14, rings=9, M=None):
        """Overlapping round puffs (a cloud, a head of leaves): each keeps its own round edge, the
        way the show draws them. balls: (centre, radius or (rx, ry, rz))."""
        for c, r in balls:
            r = (r,) * 3 if isinstance(r, (int, float)) else r
            q = xf(c, (0, 0, 0), r)
            prof = [(math.sin(math.pi * i / rings), -math.cos(math.pi * i / rings)) for i in range(rings + 1)]
            prof[0], prof[-1] = (0, -1), (0, 1)
            self.lathe(key, prof, seg, M=(M @ q) if M is not None else q)
        return self

    def staves(self, keys, prof, n=12, groove=0.03, gap=0.09, at=(0, 0, 0), rot=(0, 0, 0)):
        """A coopered wall (barrel, tub, water tank): n boards round +y, a groove between each.
        Also a cactus's ribs (a deep groove)."""
        verts, faces, ks = [], [], []
        m = len(prof)
        for s in range(n):
            a0 = math.tau * s / n
            w = math.tau / n
            base = len(verts)
            for r, y in prof:
                for off, dr in ((0.0, -groove), (gap, 0.0), (1 - gap, 0.0), (1.0, -groove)):
                    a = a0 + w * off
                    q = max(0.001, r + dr)
                    verts.append((math.sin(a) * q, y, math.cos(a) * q))
            for j in range(m - 1):
                for k in range(3):
                    a = base + j * 4 + k
                    faces.append([a, a + 1, a + 5, a + 4])
                    ks.append(keys[s % len(keys)])
        return self.add(verts, faces, ks, xf(at, rot))

    def weave(self, ka, kb, r0, r1, h, rows=6, cols=18, bulge=0.018, at=(0, 0, 0)):
        verts, faces, ks = [], [], []
        for j in range(rows):
            for i in range(cols):
                out = (i + j) % 2 == 0
                base = len(verts)
                for y in (0.04, 0.5, 0.96):
                    t = (j + y) / rows
                    r = r0 + (r1 - r0) * math.sin(t * math.pi * 0.5)
                    for x in (0.03, 0.5, 0.97):
                        a = math.tau * (i + x) / cols
                        q = r + (bulge if (x == 0.5 and out) or (y == 0.5 and x == 0.5) else 0.0)
                        verts.append((math.sin(a) * q, t * h, math.cos(a) * q))
                for y in range(2):
                    for x in range(2):
                        k = base + y * 3 + x
                        faces.append([k, k + 1, k + 4, k + 3])
                        ks.append(ka if out else kb)
        self.lathe(kb, [(0, 0.0), (r0 - 0.01, 0.0), (r1 - 0.012, h * 0.6), (r1 - 0.012, h), (r1 - 0.06, h), (r0 - 0.05, 0.06), (0, 0.06)], cols, at)
        return self.add(verts, faces, ks, xf(at))


def commit(p):
    """The part as a Blender object (Godot axes turned into Blender's)."""
    me = bpy.data.meshes.new(p.name)
    turn = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
    me.from_pydata([turn @ (v - p.pivot) for v in p.v], [], p.f)
    slots = []
    for k in p.mats:
        k = k if k in OWN else "pal"
        if k not in slots:
            slots.append(k)
            me.materials.append(mat(k))
    me.validate()
    if len(me.polygons) == len(p.m):
        uv = me.uv_layers.new(name="UVMap")
        for i, poly in enumerate(me.polygons):
            k = p.mats[p.m[i]]
            poly.material_index = slots.index(k if k in OWN else "pal")
            for li in poly.loop_indices:
                uv.data[li].uv = swatch_uv(k)
    else:
        print("BUILD_FAIL face count changed in", p.name)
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


def star_pts(r1, r2, n=5):
    return [(math.sin(math.pi * i / n) * (r1 if i % 2 == 0 else r2), math.cos(math.pi * i / n) * (r1 if i % 2 == 0 else r2))
            for i in range(2 * n)]


def round_rect(w, h, r, k=3):
    out = []
    for cx, cy, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for i in range(k + 1):
            a = math.radians(a0 + 90 * i / k)
            out.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return out


def heart_pts(s, n=18):
    return [(s * 0.0625 * 16 * math.sin(t) ** 3 * 0.5,
             s * 0.03125 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)))
            for t in [math.tau * i / n for i in range(n)]]


def apple(p, at, r=0.18, key="red", rot=(0, 0, 0), lod=0, leaf=True):
    s = r / 0.185
    seg = 18 if lod == 0 else 10
    prof = [(0, -.13), (.06, -.155), (.115, -.145), (.165, -.075), (.185, .03), (.168, .105), (.12, .15), (.055, .143), (0, .1)]
    if lod:
        prof = [(0, -.14), (.1, -.15), (.18, -.02), (.165, .11), (.08, .15), (0, .1)]
    M = xf(at, rot, s)
    p.lathe(key, prof, seg, M=M)
    e = (0, .1, 0), (.01, .19, 0), (.035, .245, .005)
    p.tube("bark_d", [M @ Vector(q) for q in e], (.014 * s, .02 * s), 5, 1)
    if leaf:
        p.leaf("leaf", .17 * s, .09 * s, M=M @ xf((.01, .18, 0), (-20, 0, -62)) @ Matrix.Diagonal((1 / 1, 1, 1, 1)))
    return p


def grass_tuft(p, at, h=0.25, n=5, seed=0, key="leaf"):
    rng = random.Random(seed)
    for i in range(n):
        a = 360 * i / n + rng.uniform(-20, 20)
        p.leaf(key, h * rng.uniform(.75, 1.1), h * .22, at, (rng.uniform(12, 30), a, 0), .3)


# --- fruit, food, farm --------------------------------------------------------------------

@model("apple")
def _():
    p = Part("Apple")
    apple(p, (0, 0, 0), .185, "tint")
    # The show's highlight: one pale lick of light on the shoulder.
    p.ball("tint_l", (.026, .046, .012), (-.1, .072, .13), (-28, -38, 0), 12, 5)
    return [p]


@model("bough")
def _():
    """A leafy apple bough reaching out from a trunk at the origin along +z, 2.7 m: a forked
    limb wrapped in leaves the whole way, so it is foliage first and branch second."""
    p = Part("Bough")
    p.tube("bark", [(0, 0, -.15), (.04, .1, .6), (-.05, .14, 1.3), (.03, .28, 1.95), (0, .34, 2.4)], (.15, .05), 8, 3)
    p.tube("bark", [(-.02, .13, 1.0), (.35, .3, 1.5), (.62, .34, 1.85)], (.075, .03), 6, 2)
    p.tube("bark", [(0, .15, 1.4), (-.35, .35, 1.8), (-.6, .42, 2.1)], (.07, .03), 6, 2)
    for i, (c, r, k) in enumerate([((.02, .4, 2.35), .42, "leaf"), ((.62, .42, 1.85), .36, "leaf_l"), ((-.6, .5, 2.05), .38, "leaf"),
                                   ((.05, .42, 1.35), .34, "leaf_d"), ((-.1, .3, .75), .26, "leaf_d")]):
        rng = random.Random(i + 3)
        p.puffs("leaf_d", [(c, (r * .8, r * .5, r * .8))], 10, 6)
        # Shingled in leaves, ring over ring, so the clump's edge is leaf points.
        for ring_, (tilt, up, n) in enumerate(((112, -.1, 10), (84, .16, 9), (52, .36, 7), (20, .48, 4))):
            for j in range(n):
                a = 360 * (j + .5 * (ring_ % 2)) / n + rng.uniform(-8, 8)
                A = math.radians(a)
                out = r * (.62, .55, .34, .1)[ring_]
                key = k if (j + ring_) % 3 else ("leaf_l" if k != "leaf_l" else "leaf")
                p.leaf(key, r * .82, r * .46, (c[0] + math.sin(A) * out, c[1] + r * up, c[2] + math.cos(A) * out),
                       (tilt + rng.uniform(-8, 8), a, 0), .2, rows=3)
    for at in ((.42, .2, 2.25), (-.42, .22, 1.7)):
        apple(p, at, .13, "red", lod=1)
    return [p]


def bow_shape(p, main="tint", dark="tint_d", light="tint_l", s=1.0, tails=True, z=0.0):
    """A flat ribbon bow: two folded loops (outline like a butterfly's wing, the fold's dark
    inside showing), a buckled knot and two notched tails."""
    loop = [(.05, .05), (.16, .15), (.32, .23), (.44, .22), (.47, .1), (.455, -.05), (.4, -.15), (.27, -.13), (.14, -.07), (.05, -.05)]
    inner = [(.2, .06), (.32, .135), (.395, .12), (.4, .03), (.375, -.06), (.28, -.05), (.2, -.0)]
    for sg in (-1, 1):
        M = Matrix.Translation((0, 0, z)) @ Matrix.Diagonal((s, s, s, 1))
        p.plate(main, [(x * sg, y) for x, y in loop], .13, bevel=.045, M=M @ xf((0, 0, 0), (0, -14 * sg, 0)))
        p.plate(dark, [(x * sg, y) for x, y in inner], .05, bevel=.015, M=M @ xf((0, 0, .052), (0, -14 * sg, 0)))
        if tails:
            tail = [(-.02, .02), (.07, -.01), (.2, -.2), (.29, -.44), (.19, -.4), (.11, -.47), (.05, -.22)]
            p.plate(main, [(x * sg, y) for x, y in tail], .06, bevel=.02, M=M @ xf((0, 0, -.04), (-8, 6 * sg, 0)))
    M = Matrix.Translation((0, 0, z)) @ Matrix.Diagonal((s, s, s, 1))
    p.plate(main, round_rect(.15, .17, .05), .19, bevel=.05, M=M @ xf((0, 0, .02)))
    for x in (-.025, .03):
        p.box(dark, (.012 * s, .1 * s, .02 * s), (x * s, 0, z + .115 * s), bevel=.004)


@model("ribbon_bow")
def _():
    p = Part("Bow")
    bow_shape(p)
    return [p]


@model("crate")
def _():
    """0.95 x 0.8 x 0.95, centred: planked sides in a corner-post frame, a brace each side."""
    p = Part("Crate")
    p.box("wood_dd", (.84, .7, .84), bevel=0)
    for s in range(4):
        R = xf(rot=(0, 90 * s, 0))
        for k in range(3):
            q = Part("t")
            q.box("wood_l" if (k + s) % 3 == 0 else "wood", (.8, .215, .05), (0, -.24 + .24 * k, .43), bevel=.014)
            p.add(q.v, q.f, [q.mats[m] for m in q.m], R)
        q = Part("t")
        q.beam("wood_d", (-.34, -.28, .468), (.34, .28, .468), .1, .035)
        q.box("wood_d", (.95, .09, .05), (0, .355, .45), bevel=.014)
        q.box("wood_d", (.95, .09, .05), (0, -.355, .45), bevel=.014)
        q.box("wood_d", (.1, .8, .1), (.425, 0, .425), bevel=.02)
        for y in (.355, -.355):
            q.ball("iron", (.018, .018, .012), (.33, y, .478), seg=6, rings=4)
        p.add(q.v, q.f, [q.mats[m] for m in q.m], R)
    for k in range(4):
        p.box("wood_l" if k % 2 else "wood", (.8, .04, .19), (0, .375, -.3 + .2 * k), bevel=.012)
    return [p]


@model("grape_tub")
def _():
    """A stomping tub, 1.75 across, 0.6 high: coopered, two hoops, heaped with grapes."""
    p = Part("Tub")
    p.staves(["wood", "wood_l", "wood"], [(.78, 0), (.83, .28), (.87, .56), (.86, .6), (.79, .6), (.77, .5)], 16, .025, .07)
    for y, r in ((.14, .815), (.43, .862)):
        p.lathe("iron", [(r - .01, y - .045), (r + .02, y - .04), (r + .02, y + .04), (r - .01, y + .045)], 20)
    p.lathe("juice", [(.8, .5), (0, .53)], 16)
    rng = random.Random(4)
    spots = [(0, .12), (.27, .1), (.3, .1), (.28, .1), (.3, .1), (.28, .1)]
    for i in range(6):
        a = i * 1.257 + .2
        r = 0 if i == 0 else .3
        p.ball("grape_l" if i % 2 else "grape", .15, (math.cos(a) * r, .62, math.sin(a) * r), seg=8, rings=5)
    for i in range(12):
        a = i * math.tau / 12
        r = .58 + .05 * (i % 2)
        p.ball(["grape", "grape_d", "grape_l"][i % 3], .14, (math.cos(a) * r, .555, math.sin(a) * r), seg=8, rings=5)
    p.leaf("leaf", .4, .32, (.2, .72, .1), (75, 40, 0), .15)
    p.leaf("leaf_l", .34, .27, (-.35, .66, -.2), (80, 200, 0), .15)
    return [p]


@model("juice_jug")
def _():
    """A round glass pitcher 0.95 high (the juice is its own model, juice_fill)."""
    p = Part("Jug")
    p.lathe("glass", [(.24, .03), (.31, .12), (.33, .4), (.29, .66), (.23, .8), (.25, .92)], 16)
    p.lathe("sky", [(0, 0), (.22, 0), (.26, .025), (.25, .055), (0, .055)], 16)
    p.ring("sky", .255, .022, (0, .92, 0), seg=16, rs=5)
    p.tube("sky", [(0, .82, -.23), (0, .88, -.4), (0, .7, -.52), (0, .42, -.46), (0, .3, -.32)], .035, 7, 3)
    p.tube("sky", [(-.1, .91, .22), (0, .93, .34), (.1, .91, .22)], .022, 5, 3)
    return [p]


@model("juice_fill")
def _():
    """0.8 high, centred: scaled up in y as the jug fills (berrypunch.gd _fill)."""
    p = Part("Juice")
    p.lathe("juice", [(0, -.4), (.2, -.4), (.27, -.31), (.285, 0), (.25, .3), (.2, .4), (0, .4)], 16,
            keys=["juice"] * 5 + ["grape_l"])
    return [p]


@model("carrot")
def _():
    """Body: 0.6 long, centred, so a game sinks it by moving it. Greens: from the crown up."""
    b = Part("Body")
    b.lathe("tint", [(0, -.31), (.025, -.29), (.06, -.17), (.085, -.16), (.095, -.04), (.115, -.03), (.13, .1), (.142, .11), (.15, .24),
                     (.12, .3), (0, .29)], 11)
    g = Part("Greens")
    for i in range(6):
        a = i * 60 + 15
        tilt = 30 if i % 2 else 11
        k = 1.0 if i % 2 else 1.2
        M = xf((0, .27, 0), (tilt, a, 0), (k, k, k))
        g.tube("leaf_d", [M @ Vector(q) for q in ((0, 0, .02), (0, .2, .03), (0, .4, .08))], (.02, .009), 5, 1)
        for y, s in ((.14, .09), (.23, .12), (.32, .11)):
            for sg in (-1, 1):
                g.leaf("leaf" if i % 2 else "leaf_l", s, s * .5, M=M @ xf((0, y, .03 + y * .08), (0, 0, -52 * sg)), rows=3)
        g.leaf("leaf_l", .14, .07, M=M @ xf((0, .38, .07)), rows=3)
    return [b, g]


@model("veg_bed")
def _():
    """A raised carrot bed 6.2 x 1.4: turned soil in three furrows, a rail of split logs."""
    p = Part("Bed", sharp=30)
    n = 24
    rng = random.Random(2)
    verts, faces, ks = [], [], []
    prof = [(-.62, .02), (-.5, .11), (-.36, .13), (-.24, .05), (-.12, .13), (.06, .14), (.2, .06), (.32, .13), (.48, .12), (.62, .02)]
    m = len(prof)
    for i in range(n + 1):
        x = -3.0 + 6.0 * i / n
        for z, y in prof:
            verts.append((x, y * rng.uniform(.8, 1.15), z + rng.uniform(-.03, .03)))
    for i in range(n):
        for j in range(m - 1):
            a = i * m + j
            faces.append([a, a + 1, a + m + 1, a + m])
            ks.append("soil_d" if prof[j][1] + prof[j + 1][1] < .2 else ("soil_l" if (i + j) % 7 == 0 else "soil"))
    p.add(verts, faces, ks)
    for z in (-.68, .68):
        for k in range(3):
            x = -2.06 + 2.06 * k
            p.tube("wood" if k % 2 else "wood_l", [(x - 1.0, .07, z), (x + 1.0, .075, z)], .085, 8, 1)
    for x in (-3.08, 3.08):
        p.tube("wood", [(x, .07, -.66), (x, .07, .66)], .085, 8, 1)
        for z in (-.72, .72):
            p.disc("wood_d", .08, .26, (x, 0, z), seg=8)
    for i in range(16):
        p.rock("soil_l", (.13, .09, .12), (rng.uniform(-2.8, 2.8), .12, rng.uniform(-.5, .5)), (0, rng.uniform(0, 360), 0), i, 8)
    return [p]


@model("basket")
def _():
    p = Part("Basket")
    p.weave("straw", "straw_d", .36, .46, .5)
    p.ring("straw", .455, .04, (0, .51, 0), seg=18, rs=6)
    p.tube("straw_d", [(-.45, .5, 0), (-.42, .85, 0), (0, 1.02, 0), (.42, .85, 0), (.45, .5, 0)], .032, 7, 3)
    p.lathe("wood_dd", [(.42, .4), (0, .42)], 14)
    p.plate("pink", [(-.2, .0), (.2, .0), (.17, -.2), (0, -.24), (-.17, -.2)], .03, (0, .53, .475), (-8, 0, 0), .01)
    return [p]


@model("leaf")
def _():
    p = Part("Leaf")
    p.leaf("tint", .24, .13, (0, -.12, 0))
    return [p]


# --- Appleloosa ---------------------------------------------------------------------------

@model("cactus")
def _():
    p = Part("Cactus", sharp=50)
    p.rock("sand", (1.5, .3, 1.3), (0, .03, 0), seed=3, n=18, bevel=.12)
    for a, s in ((.62, .22), (-.6, .28), (.2, .18)):
        p.rock("sand_d", (s, s * .7, s), (a, .1, .4 - abs(a) * .2), seed=int(s * 100), n=10)

    def rib(prof, at, rot, n=8, g=.045):
        q = Part("t")
        q.staves(["cactus"], prof, n, g, .22)
        p.add(q.v, q.f, "cactus", xf(at, rot))
    rib([(.2, 0), (.25, .3), (.27, .9), (.26, 1.5), (.2, 1.85), (.1, 2.02), (0.045, 2.05)], (0, .05, 0), (0, 0, 0))
    p.ball("cactus_d", (.1, .05, .1), (0, 2.06, 0), seg=8, rings=4)
    for sg, y, h in ((1, .85, .75), (-1, 1.15, .55)):
        p.tube("cactus", [(.12 * sg, y, 0), (.42 * sg, y - .02, 0), (.56 * sg, y + .14, 0), (.57 * sg, y + .3, 0)], .15, 9, 3)
        rib([(.13, 0), (.165, .12), (.165, h * .7), (.11, h), (.04, h + .04)], (.57 * sg, y + .22, 0), (0, 20, 0), 7, .03)
        p.ball("cactus_d", (.06, .03, .06), (.57 * sg, y + .26 + h, 0), seg=7, rings=4)
    rng = random.Random(8)
    for i in range(26):
        a = math.tau * ((i % 8) + .5) / 8
        y = .35 + 1.45 * i / 26
        M = xf((math.sin(a) * .262, y, math.cos(a) * .262), (0, math.degrees(a), 0)) @ xf(rot=(70, 0, 0))
        p.lathe("cream", [(.014, 0), (0, .07)], 4, M=M)
    for k in range(6):
        p.leaf("pink", .19, .12, (0, 2.08, 0), (52, k * 60, 0), .25)
        p.leaf("pink_l", .12, .08, (.57, y * 0 + 1.86, 0), (45, k * 60, 0), .2)
    p.ball("gold", (.05, .05, .05), (0, 2.12, 0), seg=7, rings=4)
    p.ball("gold", (.035, .035, .035), (.57, 1.88, 0), seg=6, rings=4)
    return [p]


@model("water_tower")
def _():
    p = Part("Tower")
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.beam("wood_d", (.72 * sx, 0, .72 * sz), (.5 * sx, 1.95, .5 * sz), .13)
    for y0, y1 in ((.35, 1.15), (1.15, 1.8)):
        for s in range(4):
            a, b = [(-1, 1), (1, 1), (1, -1), (-1, -1)][s], [(1, 1), (1, -1), (-1, -1), (-1, 1)][s]
            f0, f1 = .72 - .22 * y0 / 1.95, .72 - .22 * y1 / 1.95
            p.beam("wood", (a[0] * f0, y0, a[1] * f0), (b[0] * f1, y1, b[1] * f1), .07, .05)
    for k in range(6):
        p.box("wood_l" if k % 2 else "wood", (1.7, .07, .26), (0, 1.98, -.7 + .28 * k), bevel=.015)
    p.staves(["wood", "wood_l", "wood", "wood_d"], [(.68, 2.02), (.72, 2.5), (.7, 3.05), (.62, 3.05)], 16, .025, .07)
    for y in (2.16, 2.55, 2.92):
        p.lathe("iron", [(.71, y - .035), (.745, y - .03), (.745, y + .03), (.71, y + .035)], 18)
    p.lathe("red", [(.86, 3.02), (.88, 3.07), (.44, 3.36), (.06, 3.62), (0, 3.62)], 14, keys=["red_d", "red", "red", "red_d"])
    p.lathe("red_d", [(.7, 3.02), (.86, 3.02)], 14)
    p.ball("gold", .08, (0, 3.68, 0), seg=8, rings=5)
    p.tube("iron", [(0, 2.12, .68), (0, 2.1, .95), (0, 1.85, 1.05), (0, 1.62, 1.05)], .07, 8, 3)
    p.lathe("iron_d", [(.09, 1.56), (.1, 1.58), (.08, 1.66)], 8, (0, 0, 1.05))
    for sx in (-.16, .16):
        p.beam("wood_l", (.95, 0, sx), (.74, 2.6, sx), .05)
    for k in range(7):
        y = .3 + k * .34
        p.beam("wood_l", (.95 - .21 * y / 2.6, y, -.2), (.95 - .21 * y / 2.6, y, .2), .045)
    # A blue drop on the tank, so it says water.
    p.lathe("sky", [(0, -.17), (.09, -.13), (.125, -.03), (.09, .08), (.03, .18), (0, .22)], 10, M=xf((0, 2.55, .72), scale=(1, 1.25, .35)))
    return [p]


def cart_wheel(p, at, r=.36, w=.07, key="red", hub="gold", spokes=8):
    R = xf(at, (90, 0, 0))
    q = Part("t")
    q.lathe(key, [(r - .07, -w / 2), (r, -w / 2), (r, w / 2), (r - .07, w / 2), (r - .07, -w / 2)], 18)
    q.lathe("iron_d", [(r, -w / 2 - .006), (r + .02, -w / 2 - .006), (r + .02, w / 2 + .006), (r, w / 2 + .006)], 18)
    for k in range(spokes):
        a = math.tau * k / spokes
        q.beam(key, (math.sin(a) * .04, 0, math.cos(a) * .04), (math.sin(a) * (r - .05), 0, math.cos(a) * (r - .05)), .05, .045, .008)
    q.disc(hub, .085, w + .07, (0, -w / 2 - .035, 0), seg=10)
    p.add(q.v, q.f, [q.mats[m] for m in q.m], R)


@model("apple_cart")
def _():
    """1.7 long: a market barrow heaped with apples under a striped awning."""
    p = Part("Cart")
    for k in range(4):
        p.box("wood" if k % 2 else "wood_l", (1.6, .06, .22), (0, .58, -.33 + .22 * k), bevel=.014)
    for z in (-.45, .45):
        for k in range(2):
            p.box("wood_l" if k else "wood", (1.7, .15, .05), (0, .68 + .165 * k, z), bevel=.014)
        for x in (-.8, 0, .8):
            p.box("wood_d", (.07, .42, .06), (x, .72, z * 1.07), bevel=.014)
    for x in (-.83, .83):
        for k in range(2):
            p.box("wood", (.05, .15, .88), (x, .68 + .165 * k, 0), bevel=.014)
    p.tube("iron", [(-.4, .38, -.6), (-.4, .38, .6)], .03, 6, 1)
    for z in (-.56, .56):
        cart_wheel(p, (-.4, .38, z))
    for z in (-.3, .3):
        p.beam("wood_d", (.7, .56, z), (.76, 0, z), .08)
        p.tube("wood_d", [(-.8, .62, z), (-1.15, .66, z), (-1.32, .78, z)], .035, 6, 2)
    p.tube("wood_l", [(-1.32, .78, -.36), (-1.32, .78, .36)], .035, 6, 1)
    p.box("straw", (1.58, .1, .84), (0, .74, 0), bevel=.03)
    rng = random.Random(5)
    for i in range(10):
        x = -.62 + (i % 5) * .31
        z = -.2 + .4 * (i // 5) + rng.uniform(-.03, .03)
        apple(p, (x, .9, z), .17, "leaf_l" if i in (3, 5) else "red", rot=(rng.uniform(-25, 25), rng.uniform(0, 360), 0), lod=1, leaf=i % 2 == 0)
    for i in range(4):
        apple(p, (-.45 + i * .3, 1.08, .02), .17, "red", rot=(10, i * 80, 0), lod=1, leaf=i % 2 == 0)
    for x in (-.78, .78):
        p.beam("wood_d", (x, .85, -.42), (x, 1.95, -.42), .06)
        p.beam("wood_d", (x, .85, .42), (x, 1.72, .42), .06)
    n = 8
    for i in range(n):
        x0 = -.92 + 1.84 * i / n
        w = 1.84 / n
        pts = [(-.55, 2.0), (-.05, 2.04), (.55, 1.76), (.62, 1.6), (.62, 1.56)]
        verts = []
        for x in (x0, x0 + w):
            for z, y in pts:
                verts.append((x, y, z))
            for z, y in pts:
                verts.append((x, y - .035, z - .01))
        m = len(pts)
        faces = []
        for j in range(m - 1):
            faces += [[j, j + 1, 2 * m + j + 1, 2 * m + j], [m + j, 3 * m + j, 3 * m + j + 1, m + j + 1]]
        faces += [[m - 1, 2 * m - 1, 4 * m - 1, 3 * m - 1], [0, 2 * m, 3 * m, m]]
        key = "red" if i % 2 else "white"
        p.add(verts, faces, key)
        p.plate(key, [(math.cos(math.radians(a)) * w / 2, math.sin(math.radians(a)) * .1) for a in range(180, 361, 30)], .03,
                (x0 + w / 2, 1.57, .612), bevel=.005)
    return [p]


@model("town_sign")
def _():
    """A frontier welcome board: an apple and two horseshoes, no words."""
    p = Part("Sign")
    for x in (-.85, .85):
        p.beam("wood_d", (x, 0, 0), (x, 2.25, 0), .15, bevel=.03)
        p.lathe("wood_dd", [(.13, 2.24), (.13, 2.29), (0, 2.42)], 4, (x, 0, 0), (0, 45, 0))
        p.rock("sand_d", (.4, .24, .36), (x + .1, .06, .1), seed=int(x * 10) + 20, n=10)
    p.box("wood_d", (2.1, .13, .13), (0, 2.05, 0), bevel=.025)
    for x in (-.55, .55):
        p.ring("iron", .05, .014, (x, 1.93, 0), (90, 0, 0), 8, 4)
    board = [(-.72, -.36), (.72, -.36), (.8, -.24), (.74, 0), (.8, .24), (.72, .36), (-.72, .36), (-.8, .24), (-.74, 0), (-.8, -.24)]
    p.plate("wood_l", board, .09, (0, 1.5, .02), bevel=.02)
    p.plate("wood", board, .1, (0, 1.5, -.005), bevel=.02, scale=1.07)
    for y in (-.12, .12):
        p.box("wood", (1.42, .014, .01), (0, 1.5 + y, .066), bevel=0)
    M = xf((0, 1.47, .08), (0, 0, 0), (1.5, 1.5, .5))
    q = Part("t")
    apple(q, (0, 0, 0), .185, "red")
    p.add(q.v, q.f, [q.mats[m] for m in q.m], M)
    for sg in (-1, 1):
        pts = [(.52 * sg + math.sin(math.radians(a)) * .13, 1.5 - math.cos(math.radians(a)) * .15, .08) for a in range(-145, 146, 29)]
        p.tube("iron", pts, .03, 6, 1, .6)
    return [p]


# --- Cheerilee ----------------------------------------------------------------------------

@model("chalkboard")
def _():
    """2.3 wide, the slate's middle 1.9 up, its face at z 0.05."""
    p = Part("Board")
    p.box("board", (2.02, 1.62, .06), (0, 1.9, .01), bevel=.01)
    for y in (1.05, 2.75):
        p.box("wood", (2.34, .14, .13), (0, y, 0), bevel=.03)
    for x in (-1.08, 1.08):
        p.box("wood", (.14, 1.8, .12), (x, 1.9, 0), bevel=.03)
    p.plate("wood", [(-.5, 0), (.5, 0), (.36, .12), (.14, .2), (-.14, .2), (-.36, .12)], .1, (0, 2.8, 0), bevel=.03)
    p.plate("pink", heart_pts(.2), .05, (0, 2.9, .06), bevel=.02)
    p.box("wood_l", (2.1, .05, .17), (0, 1.12, .12), bevel=.015)
    for x, k in ((-.6, "chalk"), (-.42, "pink_l"), (-.28, "sky")):
        p.tube(k, [(x, 1.165, .13), (x + .12, 1.165, .15)], .018, 6, 1)
    p.box("wood_d", (.2, .06, .08), (.6, 1.175, .13), bevel=.015)
    p.box("cream", (.2, .03, .08), (.6, 1.15, .13), bevel=.008)
    for x in (-.8, .8):
        p.beam("wood_d", (x * 1.06, 0, .28), (x, 1.1, 0), .1, bevel=.02)
        p.beam("wood_d", (x * 1.06, 0, -.45), (x, 1.5, -.05), .09, bevel=.02)
    p.box("wood_d", (1.7, .08, .06), (0, .45, .17), bevel=.02)
    # A chalk doodle in two corners: hills and a sun, the way a schoolroom board has.
    for pts in ([(-.95, 1.25, .045), (-.8, 1.34, .045), (-.65, 1.25, .045)], [(-.72, 1.27, .045), (-.56, 1.38, .045), (-.4, 1.25, .045)]):
        p.tube("chalk", pts, .009, 4, 4, .4)
    return [p]


@model("stool")
def _():
    """A turned three-legged stand, 0.7 high."""
    p = Part("Stool")
    p.disc("wood_l", .27, .07, (0, .63, 0), seg=16, bevel=.025)
    p.lathe("wood_d", [(.16, .57), (.2, .6), (.2, .64)], 12)
    for k in range(3):
        a = math.tau * k / 3
        s, c = math.sin(a), math.cos(a)
        p.tube("wood", [(s * .13, .62, c * .13), (s * .19, .34, c * .19), (s * .26, 0, c * .26)], [.035, .045, .03], 7, 2)
    p.ring("wood_d", .185, .018, (0, .3, 0), seg=12, rs=5)
    return [p]


@model("star")
def _():
    """A fat gold star, 0.5 across, facing +z."""
    p = Part("Star", sharp=10)
    pts = star_pts(.27, .135)
    n = len(pts)
    verts = [(x, y, 0) for x, y in pts] + [(0, 0, .1), (0, 0, -.1)]
    faces, ks = [], []
    for i in range(n):
        j = (i + 1) % n
        faces += [[j, i, n], [i, j, n + 1]]
        ks += ["tint_l" if i % 2 else "tint", "tint"]
    p.add(verts, faces, ks)
    return [p]


@model("cloud")
def _():
    """A small white show cloud, 0.8 wide, with a curl on it."""
    p = Part("Cloud", sharp=60)
    p.puffs("tint", [((-.26, -.05, 0), .15), ((-.09, .1, 0), .21), ((.14, .05, .02), .18), ((.31, -.07, 0), .12), ((.02, -.08, .04), (.32, .11, .17))])
    p.tube("tint_d", [(-.12, .02, .2), (.0, .06, .205), (-.03, .18, .19), (-.14, .16, .2), (-.12, .09, .21)], (.016, .007), 5, 3)
    p.tube("tint_d", [(.13, -.0, .195), (.22, .04, .185), (.17, .11, .19)], (.014, .006), 5, 3)
    return [p]


@model("flower")
def _():
    """A six-petal flower facing +z on a leafy stem; centred on its face, 0.65 across."""
    p = Part("Flower")
    pet = [(.0, .02), (.07, .08), (.115, .19), (.09, .29), (0, .32), (-.09, .29), (-.115, .19), (-.07, .08)]
    for k in range(6):
        p.plate("tint" if k % 2 else "tint_l", pet, .045, (0, 0, .01 * (k % 2)), (0, 0, 60 * k), .018)
    p.lathe("gold", [(.11, 0), (.1, .04), (.05, .075), (0, .08)], 12, (0, 0, .015), (90, 0, 0))
    p.tube("leaf", [(0, 0, -.03), (.02, -.3, -.04), (-.02, -.58, 0)], .024, 6, 2)
    p.leaf("leaf_l", .24, .12, (0, -.42, -.02), (0, 0, -55))
    p.leaf("leaf_l", .2, .1, (0, -.34, -.02), (0, 0, 55))
    return [p]


# --- picnic, weather, letters -------------------------------------------------------------

@model("picnic_blanket")
def _():
    """2.5 m square gingham, softly rumpled, a scalloped white hem."""
    p = Part("Blanket", sharp=60)
    n = 10
    L = 2.4

    def h(x, z):
        return .045 + .014 * math.sin(x * 4.1 + z * 1.7) + .012 * math.sin(z * 5.3 - x * 1.1)
    verts, faces, ks = [], [], []
    for i in range(n + 1):
        for j in range(n + 1):
            x, z = -L / 2 + L * i / n, -L / 2 + L * j / n
            verts.append((x, h(x, z), z))
    for i in range(n):
        for j in range(n):
            a = i * (n + 1) + j
            faces.append([a, a + 1, a + n + 2, a + n + 1])
            ks.append("red" if i % 2 and j % 2 else ("white" if not (i % 2 or j % 2) else "pink_l"))
    p.add(verts, faces, ks)
    # The hem.
    edge = []
    k = 24
    for s in range(4):
        for i in range(k):
            t = -1 + 2 * i / k
            q = [(t, 1), (1, -t), (-t, -1), (-1, t)][s]
            edge.append((q[0] * L / 2, q[1] * L / 2, .07 * abs(math.sin(i * math.pi / 3))))
    m = len(edge)
    verts = []
    for x, z, o in edge:
        r = math.hypot(x, z)
        verts += [(x, h(x, z) + .004, z), (x + x / r * (.06 + o), .012, z + z / r * (.06 + o))]
    p.add(verts, [[2 * i, 2 * i + 1, (2 * i + 3) % (2 * m), (2 * i + 2) % (2 * m)] for i in range(m)], "white")
    return [p]


@model("cake")
def _():
    """A two-tier strawberry cake on a stand, 0.62 high."""
    p = Part("Cake")
    p.lathe("sky", [(0, 0), (.17, 0), (.15, .03), (.05, .06), (.05, .1), (.33, .12), (.35, .145), (.33, .15), (0, .15)], 16)
    for r, y, h, k in ((.28, .15, .18, "cream"), (.19, .35, .13, "pink_l")):
        p.disc(k, r, h, (0, y, 0), seg=18, bevel=.03)
        # Icing over the top, dripping in tongues.
        verts, faces = [(0, y + h + .025, 0)], []
        n = 24
        for i in range(n):
            a = math.tau * i / n
            drop = [.02, .075, .03][i % 3] + (.03 if i % 6 == 1 else 0)
            s, c = math.sin(a), math.cos(a)
            verts += [(s * (r - .02), y + h + .022, c * (r - .02)), (s * (r + .022), y + h - .01, c * (r + .022)),
                      (s * (r + .022), y + h - .01 - drop, c * (r + .022)), (s * (r - .01), y + h - .025 - drop, c * (r - .01))]
        for i in range(n):
            a, b = 1 + 4 * i, 1 + 4 * ((i + 1) % n)
            faces.append([0, a, b])
            for t in range(3):
                faces.append([a + t, a + t + 1, b + t + 1, b + t])
        p.add(verts, faces, "pink")
    for k in range(8):
        a = math.tau * k / 8
        p.ball("white", (.035, .03, .035), (math.sin(a) * .245, .365, math.cos(a) * .245), seg=7, rings=4)
    p.ball("cherry", .06, (0, .55, 0), seg=10, rings=6)
    p.tube("leaf_d", [(0, .59, 0), (.02, .66, 0), (.06, .7, 0)], .008, 4, 2)
    return [p]


@model("raincloud")
def _():
    """A sulky little rain cloud 1.7 wide, a curl on its brow; tinted as it cheers up."""
    p = Part("Cloud", sharp=60)
    p.puffs("tint", [((.02, .14, 0), .4), ((.45, .02, .06), .29), ((-.46, .02, -.02), .31), ((.2, .36, -.04), .26), ((-.24, .34, 0), .27),
                     ((0, -.12, .06), (.72, .17, .34)), ((.72, -.07, 0), .17), ((-.74, -.07, 0), .18)], 16, 10)
    p.tube("tint_d", [(-.12, .02, .4), (.08, .08, .405), (.06, .27, .385), (-.12, .28, .385), (-.13, .16, .4), (-.03, .15, .415)], (.03, .012), 6, 3)
    p.tube("tint_d", [(.4, -.06, .35), (.55, .02, .34), (.46, .14, .335)], (.024, .01), 6, 3)
    p.tube("tint_d", [(-.6, -.04, .26), (-.44, .0, .3), (-.52, .13, .27)], (.024, .01), 6, 3)
    return [p]


@model("drop")
def _():
    """A teardrop, 0.26 high, centred."""
    p = Part("Drop")
    p.lathe("tint", [(0, -.12), (.045, -.105), (.066, -.06), (.055, 0), (.025, .08), (0, .14)], 8)
    return [p]


@model("scarf_seg")
def _():
    """One 0.5 x 0.5 length of ribbed knit; cocopommel.gd strings five along z."""
    p = Part("Seg", sharp=60)
    verts, faces, ks = [], [], []
    cols = 10
    for side in (1, -1):
        base = len(verts)
        for z in (-.255, .255):
            for i in range(cols * 2 + 1):
                x = -.25 + .5 * i / (cols * 2)
                edge = i in (0, cols * 2)
                verts.append((x, side * (0.012 if edge else (.045 if i % 2 else .026)), z))
        n = cols * 2 + 1
        for i in range(n - 1):
            f = [base + i, base + n + i, base + n + i + 1, base + i + 1]
            faces.append(f if side > 0 else f[::-1])
            ks.append("tint_d" if (i // 2) in (1, cols - 2) else "tint")
    n = cols * 2 + 1
    for r in (0, 1):
        for i in range(n - 1):
            a, b = r * n + i, 2 * n + r * n + i
            f = [a, a + 1, b + 1, b]
            faces.append(f if r == 0 else f[::-1])
            ks.append("tint")
    for i in (0, n - 1):
        faces.append([i, 2 * n + i, 3 * n + i, n + i] if i else [i, n + i, 3 * n + i, 2 * n + i])
        ks.append("tint_d")
    p.add(verts, faces, ks)
    return [p]


@model("scarf_worn")
def _():
    """The scarf wound round a neck: the neck runs up +y through the origin, her chest is +z.
    Two fat turns of knit, a knot at the front, one long pink-tipped tail and one short."""
    p = Part("Worn", sharp=60)
    for y, R, tilt, k in ((-.045, .275, 7, "tint"), (.055, .25, -6, "tint_l")):
        pts = [(math.sin(a) * R, y + math.sin(math.radians(tilt)) * math.cos(a) * R, math.cos(a) * R)
               for a in [math.tau * i / 14 for i in range(14)]]
        p.tube(k, pts, .072, 8, 1, close=True)
        for i in range(0, 14, 1):
            a = math.tau * (i + .5) / 14
            c = (math.sin(a) * (R + .058), y + math.sin(math.radians(tilt)) * math.cos(a) * R, math.cos(a) * (R + .058))
            p.ball("tint_d", .02, c, seg=6, rings=4)
    p.ball("tint", (.085, .08, .07), (.05, -.05, .32), seg=10, rings=7)
    for x, L, s in ((.1, .46, 10), (-.02, .3, -9)):
        M = xf((x, -.08, .335), (10, 0, s))
        q = [M @ Vector((0, -L * t, .03 * math.sin(t * 3))) for t in (0, .35, .7)]
        p.tube("tint", q, .05, 8, 2)
        e = [M @ Vector((0, -L * t, .03 * math.sin(t * 3))) for t in (.68, 1)]
        p.tube("pink", e, .054, 8, 1)
        for f in (-.034, 0, .034):
            p.tube("pink_d", [M @ Vector((f, -L * .98, .01)), M @ Vector((f * 1.5, -L - .1, .015))], (.018, .008), 5, 1)
    return [p]


@model("scarf_fringe")
def _():
    """The tassels on a scarf's end, hanging out along +z from the origin."""
    p = Part("Fringe")
    for i in range(7):
        x = -.21 + .07 * i
        p.tube("tint", [(x, 0, 0), (x * 1.04, .01, .08), (x * 1.1, -.015, .19)], [.022, .026, .012], 5, 2)
        p.ball("tint_d", .024, (x, 0, .035), seg=6, rings=4)
    return [p]


@model("wind_curl")
def _():
    """A swoosh of wind 1.6 long down z, curling over at its head (-z)."""
    p = Part("Wind")
    p.tube("tint", [(0, 0, .8), (0, .05, .3), (0, 0, -.2), (0, .05, -.6), (0, .22, -.72), (0, .3, -.55), (0, .2, -.45), (0, .15, -.53)],
           [.003, .016, .024, .026, .022, .016, .01, .003], 5, 3)
    return [p]


@model("letter")
def _():
    """An envelope lying flat (0.48 x 0.34, up +y): flap, heart seal, a stamp on its back."""
    p = Part("Letter")
    F = xf(rot=(-90, 0, 0))
    p.plate("paper", round_rect(.48, .34, .02, 1), .035, bevel=.01, M=F)
    p.plate("white", [(-.215, .155), (0, -.04), (.215, .155)], .012, bevel=.003, M=xf((0, .021, 0)) @ F)
    p.tube("wood_l", [(-.225, .021, -.155), (0, .021, .048), (.225, .021, -.155)], .008, 5, 1)
    for x in (-1, 1):
        p.tube("paper_d", [(.225 * x, .018, .155), (.06 * x, .018, .01)], .005, 4, 1)
    p.plate("red", heart_pts(.12), .03, bevel=.012, M=xf((0, .03, .035)) @ F)
    p.plate("sky", round_rect(.08, .1, .008, 1), .01, bevel=.002, M=xf((.16, -.02, -.08)) @ F)
    return [p]


# --- Dr Hooves ----------------------------------------------------------------------------

@model("hourglass")
def _():
    """The frame and glass: middle at the origin, 1.24 high (drwhooves.gd puts the sand in)."""
    p = Part("Glass")
    for sg in (-1, 1):
        prof = [(0, .52), (.36, .52), (.42, .55), (.42, .6), (.35, .635), (.12, .645), (0, .645)]
        p.lathe("gold", [(r, y * sg) for r, y in (prof if sg > 0 else prof[::-1])], 16,
                keys=(["gold_d", "gold", "gold", "gold", "gold_l", "gold_l"] if sg > 0 else ["gold_l", "gold_l", "gold", "gold", "gold", "gold_d"]))
    for k in range(3):
        a = math.tau * k / 3
        x, z = math.sin(a) * .36, math.cos(a) * .36
        p.lathe("gold_d", [(.02, -.53), (.032, -.46), (.02, -.38), (.022, -.1), (.042, 0), (.022, .1), (.02, .38), (.032, .46), (.02, .53)], 7, (x, 0, z))
    p.lathe("glass", [(.27, -.52), (.3, -.42), (.27, -.24), (.12, -.08), (.045, 0), (.12, .08), (.27, .24), (.3, .42), (.27, .52)], 16)
    p.ring("gold", .055, .016, (0, 0, 0), seg=10, rs=5)
    return [p]


@model("sand_top")
def _():
    """The sand above the neck, its point at the origin, 0.46 high."""
    p = Part("Sand")
    p.lathe("tint", [(0, 0), (.09, .09), (.23, .24), (.265, .4), (.16, .42), (0, .36)], 14, keys=["tint"] * 3 + ["tint_l", "tint_d"])
    return [p]


@model("sand_bottom")
def _():
    """The heap below, its base at the origin, 0.42 high at the peak."""
    p = Part("Sand")
    p.lathe("tint", [(0, 0), (.25, 0), (.275, .09), (.24, .2), (.1, .37), (0, .42)], 14, keys=["tint_d", "tint", "tint", "tint", "tint_l"])
    return [p]


@model("pedestal")
def _():
    """A turned stone post 1.0 high, 0.6 across the cap."""
    p = Part("Post")
    p.lathe("stone_l", [(0, 0), (.3, 0), (.31, .08), (.25, .13), (.2, .2), (.16, .5), (.17, .76), (.24, .84), (.31, .9), (.31, .98), (.28, 1.0), (0, 1.0)], 12,
            keys=["stone", "stone", "stone_l", "stone_d", "stone_l", "stone_l", "stone_d", "stone_l", "stone_l", "stone_l", "stone_l"])
    p.tube("leaf", [(.2, .02, .16), (.2, .25, .05), (.06, .42, .17), (-.12, .55, .13), (-.17, .72, -.02)], (.018, .008), 5, 3)
    for at, a in (((.21, .2, .08), 60), ((.08, .4, .17), 10), ((-.1, .53, .15), -40), ((-.17, .68, .02), -80)):
        p.leaf("leaf_l", .12, .08, at, (50, a, 0))
    return [p]


# --- rocks, stones, the pond --------------------------------------------------------------

def _rock(name, parts):
    def fn():
        p = Part("Rock", sharp=28)
        for size, at, seed, k, top in parts:
            p.rock(k, size, at, (0, seed * 37, 0), seed, 15, top)
        return [p]
    BUILDERS[name] = fn


# Three field rocks about 0.85 across, and a tall one for a wall. Bases a little under ground.
_rock("rock_a", [((.85, .62, .78), (0, .2, 0), 11, "stone", "stone_l"), ((.34, .26, .32), (.36, .07, .26), 5, "stone_d", "stone")])
_rock("rock_b", [((.62, .74, .58), (-.1, .26, 0), 7, "stone", "stone_l"), ((.5, .4, .52), (.26, .12, .1), 3, "stone_d", "stone_l")])
_rock("rock_c", [((.92, .42, .7), (0, .12, 0), 23, "stone_d", "stone"), ((.6, .3, .5), (-.04, .36, -.02), 9, "stone", "stone_l")])
_rock("rock_tall", [((.88, 1.25, .8), (0, .42, 0), 14, "stone_d", "stone_l"), ((.5, .55, .46), (.34, .15, .24), 6, "stone", "stone_l"),
                    ((.4, .34, .4), (-.36, .07, .2), 8, "stone_d", "stone")])


@model("boulder")
def _():
    """Marble's hiding place: a stack of big slabs 2.5 wide, 2.0 high, a seam of quartz."""
    p = Part("Boulder", sharp=28)
    p.rock("stone_d", (2.5, 1.1, 1.9), (0, .3, 0), (0, 20, 0), 12, 20, "stone_l", bevel=.05)
    p.rock("stone", (2.0, 1.0, 1.55), (-.12, .95, -.04), (4, 70, 5), 31, 18, "stone_l", bevel=.05)
    p.rock("stone", (1.25, .75, 1.05), (.12, 1.55, 0), (0, 10, -6), 17, 16, "stone_l", bevel=.06)
    p.rock("stone_d", (1.15, .85, .95), (-1.25, .22, .3), (0, 40, 0), 41, 15, "stone_l", bevel=.06)
    p.rock("stone_d", (.6, .45, .5), (1.2, .1, .55), (0, 10, 0), 6, 12, "stone", bevel=.06)
    for at, r, s in (((.5, .98, .75), (30, 25, -20), .3), ((.68, .9, .68), (40, 40, -35), .22), ((.36, .92, .82), (45, 5, 15), .2)):
        p.lathe("violet_l", [(s * .28, 0), (s * .3, s * .8), (0, s * 1.25)], 6, at, r)
    grass_tuft(p, (.65, .02, .95), .32, 6, 2)
    grass_tuft(p, (-.8, .02, .95), .26, 5, 3, "leaf_l")
    return [p]


@model("skip_stone")
def _():
    """A flat river stone 0.3 across, a pale vein round it."""
    p = Part("Stone")
    p.lathe("stone_d", [(0, -.05), (.1, -.048), (.15, -.012), (.153, .012), (.125, .045), (0, .062)], 11, M=xf(scale=(1.05, 1, .88)),
            keys=["stone_d", "stone_d", "stone_l", "stone_d", "stone"])
    return [p]


@model("step_stone")
def _():
    """A flat paving stone 0.75 across, tinted; a carved ripple in its face."""
    p = Part("Slab")
    rng = random.Random(6)
    pts = [(math.cos(a) * r, math.sin(a) * r) for a, r in [(math.tau * i / 9, .37 * rng.uniform(.88, 1.06)) for i in range(9)]]
    p.plate("tint", pts, .1, (0, .02, 0), (-90, 0, 0), .025)
    for r in (.24, .15):
        p.ring("tint_d", r, .012, (0, .068, 0), seg=16, rs=4, squash=.6)
    p.ball("tint_d", (.045, .02, .045), (0, .068, 0), seg=8, rings=4)
    return [p]


@model("spa_bench")
def _():
    """1.7 x 0.5 x 0.65: a slatted spa bench, its cushion teal, a lotus on the front."""
    p = Part("Bench")
    for x in (-.68, .68):
        for z in (-.22, .22):
            p.lathe("wood", [(.05, 0), (.065, .05), (.045, .12), (.06, .24)], 8, (x, 0, z))
    p.box("wood_l", (1.66, .1, .62), (0, .28, 0), bevel=.03)
    p.box("teal", (1.6, .16, .58), (0, .4, 0), bevel=.06, seg=2)
    for z in (-.3, .3):
        p.tube("teal_l", [(-.76, .41, z * .97), (.76, .41, z * .97)], .014, 5, 1)
    for x in (-.8, .8):
        p.tube("teal_d", [(x, .5, -.27), (x, .5, .27)], .085, 10, 1)
        for z in (-.28, .28):
            p.ball("gold", (.045, .045, .02), (x, .5, z), seg=8, rings=4)
    for k, a in enumerate((-60, -30, 0, 30, 60)):
        p.leaf("pink_l" if k % 2 else "pink", .13, .07, (0, .2, .315), (0, 0, -a), .1)
    return [p]


@model("towel")
def _():
    """A thick folded towel 0.6 x 0.17 x 0.45, centred, tinted, its fold toward +z."""
    p = Part("Towel")
    # The fold seen from the side: three layers wrapped round one end.
    out = [(-.22, -.08), (.17, -.08), (.215, -.05), (.225, 0), (.215, .05), (.17, .08), (-.22, .08),
           (-.225, .036), (.13, .034), (.13, .022), (-.22, .02), (-.222, -.02), (.13, -.022), (.13, -.034), (-.225, -.036)]
    p.plate("tint", out, .58, rot=(0, -90, 0), bevel=.018)
    for x in (-.2, .2):
        for y in (.083, -.083):
            p.box("tint_d", (.035, .008, .36), (x, y, -.02), bevel=.002)
        p.tube("tint_d", [(x, .081, .16), (x, .055, .215), (x, 0, .229), (x, -.055, .215), (x, -.081, .16)], .012, 4, 2)
    return [p]


@model("pond")
def _():
    """A pond 7 wide, 10 long (z): a sandy lip, two depths of water, lilies, reeds, stones."""
    p = Part("Pond", sharp=30)
    n = 32

    def rim(k, y, bump=1.0):
        out = []
        for i in range(n):
            a = math.tau * i / n
            w = 1 + bump * (.045 * math.sin(a * 3 + .6) + .03 * math.sin(a * 5 + 2))
            c, s = math.cos(a), math.sin(a)
            # A squared-off oval, so it fills its 7 x 10.
            q = (abs(c) ** 3 + abs(s) ** 3) ** (-1 / 3)
            out.append((c * q * 3.5 * k * w, y, s * q * 5.0 * k * w))
        return out
    rings = [rim(1.1, .0), rim(1.04, .07), rim(.98, .08), rim(.95, .045), rim(.86, .05), rim(.66, .05)]
    verts = [v for r in rings for v in r] + [(0, .05, 0)]
    faces, ks = [], []
    for j, k in enumerate(("sand_d", "sand", "sand_d", "water_ll", "water_l")):
        for i in range(n):
            m = (i + 1) % n
            faces.append([j * n + i, (j + 1) * n + i, (j + 1) * n + m, j * n + m])
            ks.append(k)
    for i in range(n):
        faces.append([5 * n + i, len(verts) - 1, 5 * n + (i + 1) % n])
        ks.append("water")
    p.add(verts, faces, ks)
    rng = random.Random(12)
    for i in range(18):
        a = math.tau * i / 18 + rng.uniform(-.1, .1)
        if abs(math.sin(a) - 1) < .12:
            continue
        c, s = math.cos(a), math.sin(a)
        q = (abs(c) ** 3 + abs(s) ** 3) ** (-1 / 3)
        z = rng.uniform(.28, .62)
        p.rock("stone" if i % 3 else "stone_d", (z, z * .6, z * .85), (c * q * 3.62, .08, s * q * 5.15), (0, i * 50, 0), i + 2, 11, "stone_l")
    for x, z, r in ((-2.1, 1.6, .36), (-1.6, 2.1, .26), (2.3, -2.4, .4), (1.8, -3.0, .28), (-2.2, -2.6, .33)):
        pts = [(0, 0)] + [(math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r) for a in range(20, 341, 32)]
        p.plate("leaf", pts, .035, (x, .075, z), (-90, x * 90, 0), .01)
    for x, z in ((-2.1, 1.6), (2.3, -2.4)):
        for k in range(12):
            p.leaf("pink_l" if k < 6 else "pink", .2 if k < 6 else .14, .1, (x, .1, z), (62 if k < 6 else 28, k * 60 + (30 if k > 5 else 0), 0), .2)
        p.ball("gold", .035, (x, .15, z), seg=6, rings=4)
    for x, z, m in ((-3.3, -3.6, 5), (3.35, 2.6, 4), (3.2, -4.2, 4)):
        for i in range(m):
            dx, dz = rng.uniform(-.3, .3), rng.uniform(-.3, .3)
            hh = rng.uniform(.9, 1.4)
            lean = rng.uniform(-.1, .1)
            p.tube("leaf_d", [(x + dx, 0, z + dz), (x + dx + lean, hh, z + dz)], (.022, .014), 5, 1)
            p.tube("wood_dd", [(x + dx + lean, hh - .02, z + dz), (x + dx + lean * 1.2, hh + .26, z + dz)], .05, 7, 1)
            p.leaf("leaf", hh * .85, .1, (x + dx, 0, z + dz), (12, rng.uniform(0, 360), 0), .25)
    return [p]


@model("gauge")
def _():
    """Maud's throwing gauge, 2.2 high: a turned pole on a cairn, a notch each tenth."""
    p = Part("Gauge")
    p.tube("wood_d", [(0, 0, 0), (0, 2.2, 0)], .075, 10, 1)
    for k in range(1, 10):
        p.lathe("wood_l" if k % 5 else "gold", [(.075, .22 * k - .016), (.1, .22 * k - .012), (.1, .22 * k + .012), (.075, .22 * k + .016)], 10)
    p.lathe("wood_l", [(.08, 2.16), (.14, 2.19), (.15, 2.25), (.08, 2.32), (0, 2.34)], 10)
    for i in range(5):
        a = i * math.tau / 5
        p.rock("stone" if i % 2 else "stone_d", (.34, .26, .3), (math.sin(a) * .2, .07, math.cos(a) * .2), (0, i * 60, 0), i + 30, 11, "stone_l")
    return [p]


@model("gauge_band")
def _():
    """The sweet part of the pole: a sleeve one metre high, centred, stretched by the game."""
    p = Part("Band")
    p.lathe("tint", [(.1, -.5), (.145, -.47), (.145, .47), (.1, .5)], 14, keys=["tint_l", "tint", "tint_l"])
    return [p]


@model("gauge_stone")
def _():
    """A stone ring that rides the pole."""
    p = Part("Stone", sharp=30)
    p.lathe("stone", [(.1, -.09), (.22, -.1), (.29, -.03), (.28, .05), (.2, .1), (.1, .09), (.1, -.09)], 9,
            keys=["stone_d", "stone_d", "stone", "stone_l", "stone_l", "stone_d"])
    return [p]


# --- Lyra ---------------------------------------------------------------------------------

@model("lyre")
def _():
    """A gold lyre on a turned stand, 1.75 high, its strings facing +z."""
    p = Part("Lyre")
    for k in range(3):
        a = math.tau * k / 3
        p.tube("wood_d", [(0, .32, 0), (math.sin(a) * .16, .18, math.cos(a) * .16), (math.sin(a) * .3, .03, math.cos(a) * .3)], (.04, .03), 7, 3)
    p.lathe("wood", [(.05, .22), (.06, .32), (.035, .4), (.045, .56), (.03, .62), (.09, .68), (.11, .72)], 10)
    # The sound box: a shell, a heart set in it.
    p.plate("gold", [(-.2, .02), (-.12, -.08), (.12, -.08), (.2, .02), (.27, .16), (.2, .25), (0, .28), (-.2, .25), (-.27, .16)], .15, (0, .78, 0), bevel=.045)
    p.plate("teal", heart_pts(.2), .06, (0, .87, .07), bevel=.025)
    for sg in (-1, 1):
        p.tube("gold", [(.2 * sg, .94, 0), (.4 * sg, 1.1, 0), (.42 * sg, 1.32, 0), (.29 * sg, 1.52, 0), (.31 * sg, 1.68, 0), (.44 * sg, 1.72, 0), (.47 * sg, 1.62, 0), (.4 * sg, 1.59, 0)],
               [.06, .055, .048, .042, .04, .034, .028, .018], 8, 3)
        p.ball("teal", .045, (.415 * sg, 1.645, .0), seg=8, rings=5)
    p.tube("gold_d", [(-.36, 1.52, 0), (.36, 1.52, 0)], .032, 8, 1)
    for k in range(5):
        x = -.16 + .08 * k
        p.tube("white", [(x, 1.02, .075), (x, 1.52, .035)], .008, 4, 1)
        p.ball("gold_l", .02, (x, 1.545, .02), seg=6, rings=4)
    p.box("gold_d", (.42, .035, .05), (0, 1.03, .07), bevel=.012)
    return [p]


@model("reed")
def _():
    """A singing reed's stalk, 1.55 high, with long blades (its bell is reed_bell)."""
    p = Part("Reed")
    p.tube("leaf", [(0, 0, 0), (.04, .5, .02), (-.03, 1.0, 0), (0, 1.55, 0)], (.055, .035), 7, 3)
    for a, L, r in ((0, 1.05, 14), (130, .85, 20), (235, 1.2, 10), (300, .6, 32)):
        p.leaf("leaf_l" if L < 1 else "leaf", L, .17, (0, 0, 0), (r, a, 0), .35)
    p.tube("leaf_l", [(0, 1.1, 0), (.14, 1.22, .03), (.2, 1.4, .05), (.12, 1.46, .05), (.1, 1.37, .05)], (.018, .008), 5, 3)
    return [p]


@model("reed_bell")
def _():
    """The bell it sings with: a flared six-lobed bloom, 0.55 high, centred, tinted."""
    p = Part("Bell", sharp=70)
    p.lathe("leaf", [(.03, -.29), (.09, -.25), (.12, -.17)], 12)
    p.lathe("tint", [(.02, -.26), (.12, -.2), (.155, -.05), (.14, .08), (.17, .18), (.27, .27), (.24, .275), (.13, .14), (.1, -.02), (0, -.08)], 18,
            wave=.07, waves=6, keys=["tint", "tint", "tint", "tint", "tint_l", "tint_l", "tint_d", "tint_d", "tint_d"])
    for k in range(3):
        a = math.tau * k / 3
        p.tube("gold", [(0, -.06, 0), (math.sin(a) * .03, .12, math.cos(a) * .03), (math.sin(a) * .06, .27, math.cos(a) * .06)], .011, 4, 2)
        p.ball("gold_l", .026, (math.sin(a) * .06, .28, math.cos(a) * .06), seg=6, rings=4)
    return [p]


@model("note")
def _():
    """A quaver facing +z, 0.62 high; its head is at the origin."""
    p = Part("Note")
    p.ball("tint", (.155, .115, .07), (0, 0, 0), (0, 0, 24), 12, 7)
    p.tube("tint", [(.128, .04, 0), (.128, .5, 0)], .024, 6, 1)
    p.tube("tint", [(.125, .5, 0), (.2, .38, 0), (.3, .28, 0), (.27, .12, 0)], [.045, .05, .035, .008], 6, 3, .55)
    p.ball("tint_l", (.045, .025, .02), (-.05, .05, .058), (0, 0, 24), 7, 4)
    return [p]


# --- the evening street, the stage --------------------------------------------------------

@model("flagstones")
def _():
    """A 1.6 x 0.95 step of fitted flags, 0.06 high."""
    p = Part("Flags")
    for pts, k in (([(-.8, -.45), (-.25, -.46), (-.3, .05), (-.36, .46), (-.79, .45)], "slab"),
                   ([(-.21, -.46), (.4, -.45), (.34, -.02), (-.26, .02)], "slab_l"),
                   ([(-.26, .06), (.34, .02), (.42, .46), (-.32, .46)], "slab_d"),
                   ([(.44, -.45), (.8, -.44), (.79, .45), (.46, .46), (.38, 0)], "slab")):
        p.plate(k, pts, .08, (0, .02, 0), (-90, 0, 0), .02)
    return [p]


@model("lamp_post")
def _():
    """A Canterlot street lamp, 3.5 high, lit."""
    p = Part("Lamp")
    p.lathe("iron_d", [(0, 0), (.24, 0), (.24, .1), (.17, .16), (.15, .32), (.1, .4), (.07, .5), (.055, 1.6), (.09, 1.65), (.055, 1.7), (.05, 2.7), (.1, 2.78), (.2, 2.86), (.2, 2.9), (0, 2.9)], 10,
            keys=["iron_d"] * 3 + ["iron"] * 9 + ["iron_d"] * 2)
    p.lathe("lamp", [(.15, 2.9), (.24, 3.25), (0, 3.25)], 6)
    for k in range(6):
        a = math.tau * k / 6
        s, c = math.sin(a), math.cos(a)
        p.tube("iron_d", [(s * .155, 2.88, c * .155), (s * .25, 3.27, c * .25)], .018, 5, 1)
    p.lathe("iron_d", [(.3, 3.24), (.31, 3.28), (.2, 3.4), (.08, 3.47), (.05, 3.52), (0, 3.52)], 6)
    p.lathe("iron_d", [(0, 3.24), (.3, 3.24)][::1], 6)
    p.ball("gold", .055, (0, 3.56, 0), seg=8, rings=5)
    for sg in (-1, 1):
        p.tube("iron", [(0, 2.3, 0), (.2 * sg, 2.42, 0), (.3 * sg, 2.6, 0), (.2 * sg, 2.68, 0), (.16 * sg, 2.58, 0)], (.028, .012), 6, 3)
    return [p]


@model("lantern")
def _():
    """The lantern you light Minuette home with: 0.75 high, hung from its ring at the origin's top."""
    p = Part("Lantern")
    p.lathe("gold_d", [(0, 0), (.2, 0), (.22, .04), (.18, .09), (0, .09)], 8)
    p.lathe("lamp", [(.13, .09), (.17, .22), (.13, .42), (0, .42)], 8)
    for k in range(4):
        a = math.tau * (k + .5) / 4
        s, c = math.sin(a), math.cos(a)
        p.tube("gold", [(s * .17, .06, c * .17), (s * .205, .24, c * .205), (s * .17, .44, c * .17)], .018, 5, 3)
    p.lathe("gold", [(.21, .42), (.22, .46), (.12, .56), (.05, .6), (.04, .63), (0, .63)], 8)
    ring = [(math.sin(math.tau * k / 10) * .075, .7 + math.cos(math.tau * k / 10) * .075, 0) for k in range(11)]
    p.tube("gold_d", ring, .014, 5, 1)
    return [p]


@model("chaise")
def _():
    """Rarity's fainting couch: 2.1 long down z, the seat's top at 0.42, the scroll arm at -z."""
    p = Part("Chaise")
    # The seat: a plump cushion on a gold rail.
    p.box("gold", (.9, .07, 2.02), (0, .22, 0), bevel=.03)
    p.box("violet", (.88, .17, 2.0), (0, .325, 0), bevel=.075, seg=3)
    p.box("violet_l", (.8, .06, 1.7), (0, .4, .1), bevel=.028, seg=2)
    # Piping round the cushion.
    e = [(x, .385, z) for x, z in round_rect(.86, 1.98, .1, 3)]
    p.tube("gold", e, .014, 5, 1, close=True)
    # Buttons in two rows.
    for k in range(4):
        for x in (-.2, .2):
            p.ball("gold", (.025, .014, .025), (x, .432, -.4 + .36 * k), seg=8, rings=4)
    # The scroll arm: a bolster with a swirl and a gem on each end.
    p.lathe("violet", [(0, -.45), (.13, -.45), (.175, -.4), (.185, 0), (.175, .4), (.13, .45), (0, .45)], 16, (0, .54, -.92), (0, 0, 90))
    for s in (-1, 1):
        sw = [(s * .462, .54 + math.cos(a) * r, -.92 + math.sin(a) * r) for a, r in
              [(math.tau * k / 10, .15 - .0068 * k) for k in range(16)]]
        p.tube("gold", sw, .016, 5, 1)
        p.lathe("sky", [(0, -.03), (.045, 0), (0, .03)], 6, (s * .47, .54, -.92), (0, 0, 90))
        p.tube("gold", [(s * .43, .24, -.98), (s * .45, .34, -1.05), (s * .45, .46, -1.1), (s * .44, .6, -1.1)], .022, 6, 2)
    # Curled legs.
    for x in (-1, 1):
        for z in (-1, 1):
            p.tube("gold", [(x * .36, .22, z * .86), (x * .42, .15, z * .93), (x * .39, .07, z * .9), (x * .42, .02, z * .96), (x * .45, .035, z * 1.0)],
                   [.05, .042, .026, .026, .018], 7, 3)
    return [p]


@model("fabric_cart")
def _():
    """A dressmaker's hand cart 1.0 long down x, 0.6 deep: the bed's top at 0.42."""
    p = Part("Cart")
    p.box("white", (1.0, .07, .6), (0, .38, 0), bevel=.02)
    for z in (-.28, .28):
        for k in range(5):
            p.lathe("violet_l", [(0, 0), (.022, 0), (.03, .05), (.016, .1), (.03, .15), (0, .15)], 7, (-.42 + .21 * k, .41, z))
        p.tube("violet", [(-.5, .57, z), (.5, .57, z)], .024, 6, 1)
    for x in (-.5, .5):
        p.tube("violet", [(x, .57, -.28), (x, .57, .28)], .024, 6, 1)
        p.lathe("gold", [(0, -.035), (.04, 0), (0, .035)], 6, (x, .61, .28))
        p.lathe("gold", [(0, -.035), (.04, 0), (0, .035)], 6, (x, .61, -.28))
    for z in (-.36, .36):
        cart_wheel(p, (-.18, .25, z), .25, .05, "violet", "gold", 7)
    p.tube("iron", [(-.18, .25, -.34), (-.18, .25, .34)], .02, 6, 1)
    p.tube("violet", [(.32, .36, .0), (.34, .15, .0), (.34, .0, .0)], [.035, .03, .02], 6, 2)
    for z in (-.18, .18):
        p.tube("violet", [(.48, .36, z), (.75, .42, z), (.98, .58, z)], .022, 6, 2)
    p.tube("gold", [(.98, .58, -.2), (.98, .58, .2)], .026, 6, 1)
    return [p]


@model("cloth_bolt")
def _():
    """A bolt of cloth 0.72 long down x, centred, tinted: rolled on its tube, the loose end waving
    off behind it (-z)."""
    p = Part("Bolt")
    p.lathe("tint", [(0, -.3), (.115, -.3), (.125, -.28), (.125, .28), (.115, .3), (0, .3)], 14, rot=(0, 0, 90))
    for s in (-1, 1):
        p.lathe("tint_d", [(.05, 0), (.105, 0), (.105, .008), (.05, .008), (.05, 0)], 14, (s * .302, 0, 0), (0, 0, -90 * s))
        p.lathe("paper_d", [(0, 0), (.045, 0), (.045, .06), (.03, .06), (0, .05)], 10, (s * .3, 0, 0), (0, 0, -90 * s))
    # The loose end: a waving sheet, both sides.
    n = 9
    pts = [(-.02 - .62 * (k / n) * 1.0, .122 - .05 * k / n + math.sin(k * 1.15) * .05 * min(1, k / 3)) for k in range(n + 1)]
    v, f = [], []
    for off in (.007, -.007):
        for z, y in pts:
            v += [(-.27, y + off, z), (.27, y + off, z)]
    m = 2 * (n + 1)
    for k in range(n):
        a = 2 * k
        f += [[a, a + 1, a + 3, a + 2], [m + a, m + a + 2, m + a + 3, m + a + 1],
              [a, a + 2, m + a + 2, m + a], [a + 1, m + a + 1, m + a + 3, a + 3]]
    f += [[2 * n, 2 * n + 1, m + 2 * n + 1, m + 2 * n]]
    p.add(v, f, "tint_l")
    return [p]


@model("statue_plinth")
def _():
    """What a statue stands on: 1.6 x 2.6, its top at 0.72, the plaque on its -z end."""
    p = Part("Plinth")
    p.box("slab_d", (1.9, .16, 2.9), (0, .08, 0), bevel=.04, seg=2)
    p.box("slab", (1.68, .12, 2.68), (0, .21, 0), bevel=.03, seg=2)
    p.box("slab_l", (1.46, .4, 2.46), (0, .44, 0), bevel=.03, seg=2)
    p.box("gold", (1.52, .04, 2.52), (0, .285, 0), bevel=.014)
    p.box("slab", (1.64, .1, 2.64), (0, .67, 0), bevel=.035, seg=2)
    p.box("gold", (1.52, .035, 2.52), (0, .605, 0), bevel=.012)
    p.plate("gold_d", round_rect(.8, .25, .05), .03, (0, .445, -1.24), (0, 180, 0), bevel=.01)
    p.plate("gold_l", star_pts(.1, .045), .03, (0, .445, -1.262), (0, 180, 0), bevel=.01)
    for s in (-1, 1):
        for k, h in ((.24, .06), (.33, .035)):
            p.plate("gold_l", [(math.sin(math.tau * i / 8) * h * .5, math.cos(math.tau * i / 8) * h * .5) for i in range(8)], .02,
                    (s * k, .445, -1.262), (0, 180, 0), bevel=.005)
    return [p]


@model("staff")
def _():
    """Octavia's three-line stave, 7.0 wide, centred: gold ribbons, a clef at the left."""
    p = Part("Staff")
    for k in range(3):
        y = -.3 + .3 * k
        p.tube("gold", [(-3.7, y + .06, 0), (-3.45, y, 0), (3.35, y, 0), (3.6, y + .05, 0), (3.72, y + .16, 0), (3.62, y + .2, 0)],
               [.008, .024, .024, .022, .016, .008], 6, 2, .7)
    p.tube("violet", [(-3.32, -.62, .03), (-3.12, -.66, .03), (-3.08, -.45, .03), (-3.16, .35, .03), (-3.06, .72, .03), (-2.93, .6, .03), (-3.0, .32, .03),
                      (-3.33, .06, .03), (-3.38, -.2, .03), (-3.12, -.34, .03), (-2.9, -.16, .03), (-3.02, .02, .03), (-3.2, -.06, .03)],
           [.05, .045, .035, .035, .04, .045, .05, .055, .05, .045, .045, .04, .02], 7, 4, .6)
    return [p]


@model("staff_head")
def _():
    """The baton that sweeps the stave: 1.5 high, centred, tinted."""
    p = Part("Baton")
    p.lathe("tint", [(0, -.72), (.03, -.68), (.018, -.3), (.018, .3), (.03, .68), (0, .72)], 7)
    for y in (-.75, .75):
        p.lathe("tint_l", [(0, -.09), (.07, 0), (0, .09)], 4, (0, y, 0))
    return [p]


@model("barrel")
def _():
    """A cider barrel 1.2 high."""
    p = Part("Barrel")
    p.staves(["wood", "wood_l", "wood", "wood_d"], [(.44, 0), (.53, .3), (.56, .6), (.53, .9), (.45, 1.2), (.39, 1.2), (.4, 1.12)], 14, .025, .08)
    for y, r in ((.14, .49), (.4, .545), (.8, .545), (1.06, .49)):
        t = .012 if y < .6 else -.012
        p.lathe("iron", [(r - .02, y - .045), (r + .012 - t, y - .04), (r + .012 + t, y + .04), (r - .02, y + .045)], 20)
    p.lathe("wood_d", [(.42, 1.12), (0, 1.13)], 14)
    p.lathe("wood_dd", [(0, .02), (.44, 0)], 14)
    p.disc("wood_dd", .06, .1, (0, .6, .52), (90, 0, 0), 8)
    return [p]


@model("present")
def _():
    """A party present 1.1 square, 1.0 to the lid, a big ribbon bow."""
    p = Part("Present")
    p.box("tint", (1.04, .84, 1.04), (0, .42, 0), bevel=.03)
    p.box("tint_l", (1.14, .2, 1.14), (0, .9, 0), bevel=.035)
    for s in (0, 90):
        p.box("gold", (.2, .85, 1.07), (0, .42, 0), (0, s, 0), .008)
        p.box("gold", (.21, .21, 1.17), (0, .9, 0), (0, s, 0), .008)
    q = Part("t")
    bow_shape(q, "gold", "gold_d", "gold_l", .95, True)
    p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((0, 1.12, .06), (-22, 20, 0)))
    for x, y in ((-.34, .22), (.34, .3), (-.3, .6), (.32, .66), (.36, .08)):
        for s in range(4):
            q = Part("t")
            q.lathe("tint_l", [(.065, 0), (.06, .012), (0, .014)], 9, (x, y, .518), (90, 0, 0))
            p.add(q.v, q.f, "tint_l", xf(rot=(0, 90 * s, 0)))
    return [p]


@model("confetti")
def _():
    """One curl of paper, 0.14 long, tinted."""
    p = Part("Bit")
    verts, faces = [], []
    n = 5
    for i in range(n):
        a = -1.1 + 2.2 * i / (n - 1)
        for x in (-.03, .03):
            verts.append((x + .02 * math.sin(a), math.sin(a) * .07, math.cos(a) * .07 - .05))
            verts.append((x + .02 * math.sin(a), math.sin(a) * .062, math.cos(a) * .062 - .05))
    for i in range(n - 1):
        a = i * 4
        faces += [[a, a + 2, a + 6, a + 4], [a + 1, a + 5, a + 7, a + 3], [a, a + 4, a + 5, a + 1], [a + 2, a + 3, a + 7, a + 6]]
    faces += [[0, 1, 3, 2], [16, 18, 19, 17]]
    p.add(verts, faces, "tint")
    return [p]


@model("finish_arch")
def _():
    """Dash's finish: two barber-striped posts on cloud feet 3.2 apart, a checkered banner, a
    rainbow over it and her bolt. The runner comes through along z."""
    p = Part("Arch", sharp=50)
    for sg in (-1, 1):
        x = 1.6 * sg
        p.puffs("white", [((x, .12, 0), (.3, .26, .3)), ((x + .3, .06, .08), .19), ((x - .29, .07, -.04), .2), ((x + .04, .06, .28), .2), ((x - .06, .06, -.28), .18)], 12, 7)
        seg, rows, h = 10, 22, 3.15
        verts, faces, ks = [], [], []
        for j in range(rows + 1):
            for i in range(seg):
                a = math.tau * (i / seg) + j * .32 * sg
                verts.append((x + math.sin(a) * .11, .15 + (h - .15) * j / rows, math.cos(a) * .11))
        for j in range(rows):
            for i in range(seg):
                a, b = j * seg + i, j * seg + (i + 1) % seg
                faces.append([a, b, b + seg, a + seg])
                ks.append("blue" if i % 5 < 2 else "white")
        p.add(verts, faces, ks)
        p.ball("gold", .17, (x, h + .1, 0), seg=10, rings=6)
        p.plate("gold", [(sg * a, b) for a, b in ((.12, 0), (.6, .2), (.55, .06), (.45, .06), (.42, -.06), (.3, -.05), (.28, -.15), (.12, -.12))], .07, (x + .04 * sg, h - .15, 0), bevel=.02)
    n, m = 16, 3
    for i in range(n):
        for j in range(m):
            t0, t1 = -1 + 2 * i / n, -1 + 2 * (i + 1) / n
            f = lambda t: 3.12 - .2 * (1 - t * t)
            y0 = lambda t, q: f(t) - .17 * q
            v = []
            for z in (.045, -.045):
                v += [(t0 * 1.52, y0(t0, j + 1), z), (t1 * 1.52, y0(t1, j + 1), z), (t1 * 1.52, y0(t1, j), z), (t0 * 1.52, y0(t0, j), z)]
            p.add(v, [[0, 1, 2, 3], [5, 4, 7, 6], [1, 0, 4, 5], [3, 2, 6, 7]], "white" if (i + j) % 2 else "black")
    cols = ["red", "orange", "gold", "leaf_l", "sky", "violet"]
    N = 20
    for k, c in enumerate(cols):
        R0, R1 = 1.5 - .085 * k, 1.5 - .085 * (k + 1)
        v, fs = [], []
        for i in range(N + 1):
            a = math.pi * i / N
            for r in (R0, R1):
                for z in (.05, -.05):
                    v.append((math.cos(a) * r, 3.12 + math.sin(a) * r * .72, z))
        for i in range(N):
            a = i * 4
            fs += [[a, a + 4, a + 6, a + 2], [a + 1, a + 3, a + 7, a + 5]]
            if k == 0:
                fs.append([a, a + 1, a + 5, a + 4])
            if k == len(cols) - 1:
                fs.append([a + 2, a + 6, a + 7, a + 3])
        p.add(v, fs, c)
    bolt = [(.02, .3), (-.17, -.02), (-.03, -.02), (-.1, -.32), (.17, .06), (.03, .06), (.13, .3)]
    p.plate("white", [(x * 1.35, y * 1.28) for x, y in bolt], .12, (0, 3.5, 0), bevel=.03)
    p.plate("gold", bolt, .16, (0, 3.5, 0), bevel=.03)
    return [p]


# --- Rarity's gems ------------------------------------------------------------------------

def gem_faces(p, rings, seg, M=None, twist=()):
    """Flat-cut facets: rings of (r, y), each facet its own shade (light, plain or dark), so the
    cut reads even in shadow."""
    verts, R = [], []
    for j, (r, y) in enumerate(rings):
        if r <= 1e-5:
            R.append([len(verts)])
            verts.append((0, y, 0))
            continue
        o = .5 if j in twist else 0
        R.append([len(verts) + i for i in range(seg)])
        verts += [(math.sin(math.tau * (i + o) / seg) * r, y, math.cos(math.tau * (i + o) / seg) * r) for i in range(seg)]
    faces, ks = [], []
    shade = ["tint", "tint_l", "tint", "tint_d"]
    for j in range(len(R) - 1):
        a, b = R[j], R[j + 1]
        up = (j in twist)
        same = (j in twist) == ((j + 1) in twist)
        for i in range(seg):
            n = (i + 1) % seg
            if len(a) == 1:
                f = [[a[0], b[n], b[i]]]
            elif len(b) == 1:
                f = [[a[i], a[n], b[0]]]
            elif same:
                f = [[a[i], a[n], b[n], b[i]]]
            elif up:
                f = [[a[i], b[n], b[i]], [a[i], a[n], b[n]]]
            else:
                f = [[a[i], a[n], b[i]], [a[n], b[n], b[i]]]
            for t, q in enumerate(f):
                faces.append(q)
                ks.append("tint_l" if len(b) == 1 and abs(rings[j][1] - rings[j + 1][1]) < 1e-4 else shade[(i + j * 2 + t) % 4])
    p.add(verts, faces, ks, M)


@model("gem_round")
def _():
    """A brilliant cut, 0.44 wide, standing on its point, centred."""
    p = Part("Gem", sharp=5)
    gem_faces(p, [(0, -.24), (.13, -.1), (.22, .06), (.22, .085), (.17, .15), (.11, .19), (0, .19)], 8, twist=(1, 4))
    return [p]


@model("gem_long")
def _():
    """A tall hexagonal crystal, 0.54 high, centred."""
    p = Part("Gem", sharp=5)
    gem_faces(p, [(0, -.27), (.14, -.13), (.155, .1), (.09, .22), (0, .27)], 6)
    return [p]


@model("gem_heart")
def _():
    """A heart cut, 0.46 wide, facing +z, centred."""
    p = Part("Gem", sharp=5)
    half = [(.075, .185), (.16, .2), (.225, .13), (.225, .02), (.14, -.12)]
    h = [(0, .115)] + half + [(0, -.25)] + [(-x, y) for x, y in half[::-1]]
    n = len(h)
    inner = [(0, .06)] + [(x * .6, y * .6 + .005) for x, y in h[1:]]
    verts = [(x, y, 0) for x, y in h] + [(x, y, .1) for x, y in inner] + [(x, y, -.1) for x, y in inner] + [(0, .0, .108), (0, .0, -.108)]
    faces, ks = [], []
    s = ["tint", "tint_l", "tint", "tint_d"]
    # The outline runs clockwise.
    for i in range(n):
        j = (i + 1) % n
        faces += [[j, i, n + i, n + j], [i, j, 2 * n + j, 2 * n + i], [n + j, n + i, 3 * n], [2 * n + i, 2 * n + j, 3 * n + 1]]
        ks += [s[i % 4], s[(i + 1) % 4], "tint_l", "tint_l"]
    p.add(verts, faces, ks)
    return [p]


# --- Redheart ------------------------------------------------------------------------------

@model("bandage")
def _():
    """A roll of bandage, a loose tail and a heart; centred, 0.42 wide."""
    p = Part("Bandage")
    p.lathe("white", [(.05, -.13), (.15, -.13), (.165, -.11), (.165, .11), (.15, .13), (.05, .13), (.05, -.13)], 16, rot=(0, 0, 90))
    for sg in (-1, 1):
        for r in (.085, .12):
            p.ring("paper_d", r, .007, (.131 * sg, 0, 0), (0, 0, 90), 14, 4)
    v = []
    for y, z in ((-.05, .16), (-.12, .175), (-.15, .23), (-.145, .34), (-.15, .38)):
        for x in (-.11, .11):
            v += [(x, y, z), (x, y - .018, z - .006)]
    f = []
    for i in range(4):
        a = i * 4
        f += [[a, a + 4, a + 6, a + 2], [a + 1, a + 3, a + 7, a + 5], [a, a + 1, a + 5, a + 4], [a + 2, a + 6, a + 7, a + 3]]
    f.append([16, 17, 19, 18])
    p.add(v, f, "white")
    p.box("red", (.12, .012, .04), (0, .167, 0), bevel=.004)
    p.box("red", (.04, .012, .12), (0, .168, 0), bevel=.004)
    return [p]


@model("medicine")
def _():
    """A corked blue bottle with a heart label, 0.44 high, centred."""
    p = Part("Bottle")
    p.lathe("blue", [(0, -.2), (.1, -.2), (.13, -.17), (.135, .02), (.1, .09), (.05, .12), (.05, .17), (.07, .175), (.07, .2), (0, .2)], 14,
            keys=["blue_d", "blue", "blue", "blue", "blue", "blue", "sky", "sky", "sky"])
    p.lathe("wood_l", [(.042, .19), (.048, .26), (0, .265)], 9)
    p.lathe("white", [(.134, -.13), (.139, -.128), (.139, -.0), (.134, 0)], 14)
    p.plate("red", heart_pts(.1), .02, (0, -.06, .14), bevel=.006)
    p.ball("sky", (.012, .05, .01), (-.075, -.05, .112), (0, -30, 0), 6, 4)
    return [p]


@model("splint")
def _():
    """Two slats bound with bandage, 0.72 long, centred."""
    p = Part("Splint")
    for z in (-.055, .055):
        p.plate("wood_l", round_rect(.74, .08, .038, 3), .03, (0, 0, z), (0, 0, 0), .01)
    for x in (-.22, .22):
        for k in (-.035, .035):
            p.box("white", (.062, .105, .155), (x + k, 0, 0), (0, 0, 7), .02)
        p.box("white", (.05, .02, .12), (x, .06, .03), (0, 25, 0), .008)
    return [p]


@model("nurse_cart")
def _():
    """A hospital trolley 2.4 long, its top at 0.7."""
    p = Part("Cart")
    p.box("white", (2.4, .06, .84), (0, .67, 0), bevel=.025)
    p.box("teal_l", (2.26, .02, .7), (0, .7, 0), bevel=.008)
    p.box("white", (2.2, .05, .74), (0, .26, 0), bevel=.02)
    for x in (-1.12, 1.12):
        for z in (-.36, .36):
            p.tube("steel", [(x, .12, z), (x, .66, z)], .032, 7, 1)
            p.lathe("rubber", [(.03, -.025), (.075, -.03), (.09, 0), (.075, .03), (.03, .025)], 10, (x, .09, z), (0, 0, 90))
        p.tube("steel", [(x * 1.05, .62, -.3), (x * 1.13, .74, -.3), (x * 1.13, .74, .3), (x * 1.05, .62, .3)], .026, 6, 2)
    # A cloth skirt with the heart and cross.
    p.box("white", (1.5, .34, .03), (0, .5, .41), bevel=.012)
    p.plate("pink", heart_pts(.3), .03, (0, .49, .43), bevel=.01)
    p.box("white", (.13, .04, .02), (0, .5, .448), bevel=.006)
    p.box("white", (.04, .13, .02), (0, .5, .449), bevel=.006)
    for x in (-.6, -.3, .4):
        p.tube("tint_l", [(x, .33, -.2), (x, .33, .2)], .07, 9, 1)
    return [p]


# --- Scootaloo ----------------------------------------------------------------------------

@model("ramp_deck")
def _():
    """A plank deck 1.4 wide, 2.7 long down z, centred; its top is y 0.05."""
    p = Part("Deck")
    n = 7
    L = 2.7
    for k in range(n):
        p.box(["wood", "wood_l", "wood"][k % 3], (1.4, .07, L / n - .02), (0, .01, -L / 2 + L / n * (k + .5)), bevel=.016)
    for x in (-.52, .52):
        p.box("wood_d", (.1, .09, L), (x, -.06, 0), bevel=.015)
    for x in (-.69, .69):
        p.box("violet", (.07, .13, L + .04), (x, .02, 0), bevel=.02)
    for k in range(3):
        z = .75 - .7 * k
        arrow = [(-.34, -.14), (0, .14), (.34, -.14), (.34, .02), (0, .3), (-.34, .02)]
        p.plate("orange", arrow, .012, (0, .049, z), (-90, 0, 0), .003)
    return [p]


@model("ramp_leg")
def _():
    """The trestle under the ramp's lip: 1.3 wide, 0.7 high, feet at the origin."""
    p = Part("Legs")
    for x in (-.58, .58):
        p.beam("wood_d", (x, 0, .1), (x, .66, 0), .1)
    p.beam("wood", (-.58, .12, .1), (.58, .56, .03), .08, .05)
    p.beam("wood", (.58, .12, .04), (-.58, .56, -.03), .08, .05)
    return [p]


@model("scooter")
def _():
    """Scootaloo's scooter: rolls toward -z, wheels on the ground at y 0."""
    p = Part("Scooter")
    out = [(-.12, -.42), (.12, -.42), (.13, .3), (.08, .46), (-.08, .46), (-.13, .3)]
    p.plate("blue", out, .05, (0, .17, 0), (-90, 0, 0), .015)
    p.box("rubber", (.18, .012, .55), (0, .2, .1), bevel=.004)
    for z in (-.5, .46):
        q = Part("t")
        q.lathe("rubber", [(.06, -.035), (.1, -.035), (.115, -.015), (.115, .015), (.1, .035), (.06, .035)], 14)
        q.lathe("orange", [(0, -.04), (.055, -.04), (.07, -.02), (.07, .02), (.055, .04), (0, .04)], 10)
        p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((0, .115, z), (0, 0, 90)))
    for x in (-.055, .055):
        p.tube("steel", [(x, .115, -.5), (x, .27, -.48)], .016, 5, 1)
    p.box("steel", (.14, .04, .09), (0, .28, -.475), bevel=.012)
    p.tube("red", [(0, .28, -.475), (0, .98, -.36)], .03, 8, 1)
    p.tube("red", [(-.27, 1.0, -.31), (-.12, .99, -.36), (.12, .99, -.36), (.27, 1.0, -.31)], .026, 7, 2)
    for sg in (-1, 1):
        p.tube("rubber", [(.17 * sg, 1.0, -.34), (.3 * sg, 1.01, -.3)], .036, 7, 1)
    p.tube("pink_d", [(-.08, .17, .5), (0, .24, .56), (.08, .17, .5)], .02, 5, 2)
    return [p]


# --- Soarin -------------------------------------------------------------------------------

@model("pie_stand")
def _():
    """A pie stall 2.4 wide: the counter's top at 1.05, a scalloped awning at 2.6."""
    p = Part("Stand")
    for k in range(8):
        p.box("wood_l" if k % 2 else "wood", (.27, .9, .06), (-.98 + .28 * k, .5, .4), bevel=.018)
    for x in (-1.08, 1.08):
        for k in range(2):
            p.box("wood", (.06, .9, .38), (x, .5, .2 - .4 * k), bevel=.018)
        p.box("wood_d", (.13, 2.55, .13), (x, 1.27, -.36), bevel=.025)
        p.box("wood_d", (.12, 1.0, .12), (x, .5, .42), bevel=.025)
        p.beam("wood_d", (x, 2.02, -.32), (x, 2.42, .2), .08)
    p.box("wood_d", (2.3, .1, .1), (0, .1, .42), bevel=.02)
    p.box("wood_l", (2.42, .09, 1.06), (0, 1.0, .02), bevel=.03)
    p.box("wood_d", (2.2, .1, .1), (0, 2.5, -.36), bevel=.02)
    q = Part("t")
    pie_shape(q, "crust", "crust_l", "crust_d", "cherry", 10)
    p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((0, .52, .45), (68, 0, 0), .8))
    n = 9
    W = 2.7
    for i in range(n):
        w = W / n
        x0 = -W / 2 + w * i
        key = "red" if i % 2 == 0 else "white"
        pts = [(-.62, 2.62), (.1, 2.62), (.68, 2.42), (.8, 2.2)]
        m = len(pts)
        v = []
        for x in (x0, x0 + w):
            v += [(x, y, z) for z, y in pts] + [(x, y - .05, z - .02) for z, y in pts]
        f = []
        for j in range(m - 1):
            f += [[j, j + 1, 2 * m + j + 1, 2 * m + j], [m + j, 3 * m + j, 3 * m + j + 1, m + j + 1]]
        f += [[0, 2 * m, 3 * m, m], [m - 1, 2 * m - 1, 4 * m - 1, 3 * m - 1]]
        if i == 0:
            f += [[j, m + j, m + j + 1, j + 1] for j in range(m - 1)]
        if i == n - 1:
            f += [[2 * m + j, 2 * m + j + 1, 3 * m + j + 1, 3 * m + j] for j in range(m - 1)]
        p.add(v, f, key)
        p.plate(key, [(math.cos(math.radians(a)) * w / 2, math.sin(math.radians(a)) * .13) for a in range(180, 361, 30)], .045,
                (x0 + w / 2, 2.2, .785), bevel=.012)
    return [p]


def pie_shape(p, crust, light, dark, fill, seg=16):
    """0.66 across, 0.2 high, base at the origin."""
    p.lathe("steel", [(0, 0), (.2, 0), (.27, .1), (.3, .1)], seg)
    p.lathe(crust, [(.26, .09), (.3, .12), (.27, .16), (.25, .15)], seg)
    p.lathe(fill, [(.28, .14), (.15, .165), (0, .17)], seg)
    # The crimped rim.
    n = seg + 4
    for i in range(n):
        a = math.tau * i / n
        p.ball(light if i % 2 else crust, (.055, .035, .036), (math.sin(a) * .287, .15, math.cos(a) * .287), (0, math.degrees(a) + 25, 0), 6, 4)
    # A woven top.
    for k in (-.15, -.05, .05, .15):
        L = math.sqrt(max(0, .27 ** 2 - k * k))
        p.box(light, (.052, .024, L * 2), (k, .186, 0), bevel=.008)
        p.box(crust, (L * 2, .024, .052), (0, .176, k), bevel=.008)


@model("pie")
def _():
    p = Part("Pie")
    pie_shape(p, "tint", "tint_l", "tint_d", "cherry")
    return [p]


# --- Spitfire, Sunset, Trixie, Twilight ---------------------------------------------------

@model("cone")
def _():
    """A flight-course cone 0.75 high, a gold socket on top for its lamp."""
    p = Part("Cone")
    p.plate("orange_d", round_rect(.56, .56, .1), .06, (0, .03, 0), (-90, 0, 0), .02)
    p.lathe("orange", [(.215, .05), (.22, .08), (.172, .24), (.168, .25), (.122, .4), (.118, .41), (.06, .62), (.05, .68)], 14,
            keys=["orange_d", "orange", "white", "white", "orange", "orange", "orange"])
    p.lathe("blue", [(.04, .66), (.085, .7), (.085, .73), (0, .74)], 10)
    return [p]


@model("cone_lamp")
def _():
    """The winged bolt lamp on a cone, 0.3 high, centred, tinted when lit."""
    p = Part("Lamp")
    p.lathe("tint", [(0, -.11), (.06, -.09), (.1, 0), (.07, .09), (0, .13)], 10)
    for sg in (-1, 1):
        p.plate("tint_l", [(sg * a, b) for a, b in ((.06, .02), (.26, .16), (.23, .06), (.18, .05), (.17, -.01), (.12, -.02), (.06, -.05))], .035, bevel=.01)
    return [p]


@model("mirror")
def _():
    """The portal mirror's frame, 2.6 high, 1.7 wide, face toward +z, base at the origin. The
    glass is mirror_glass (one tint per mirror)."""
    p = Part("Frame", sharp=45)

    def arch(w, y0, y1, n=14):
        r = w / 2
        out = [(-r, y0)]
        out += [(-math.cos(math.pi * i / n) * r, y1 + math.sin(math.pi * i / n) * r) for i in range(n + 1)]
        return out + [(r, y0)]
    a = arch(1.56, .18, 1.6)
    p.tube("violet", [(x, y, 0) for x, y in a], .115, 8, 1, 1.0)
    p.tube("gold", [(x * .87, .28 + (y - .18) * .945, .05) for x, y in a], .04, 6, 1)
    p.box("violet_d", (2.0, .2, .62), (0, .1, 0), bevel=.05)
    p.box("violet", (1.7, .12, .46), (0, .25, 0), bevel=.035)
    p.box("gold", (1.3, .04, .04), (0, .3, .22), bevel=.012)
    for i in range(7):
        t = math.pi * (i + .5) / 7
        x, y = -math.cos(t) * .8, 1.6 + math.sin(t) * .8
        p.lathe("pink" if i % 2 else "sky", [(.06, 0), (.045, .03), (0, .04)], 8, (x, y, .1), (90, 0, 0))
    for sg in (-1, 1):
        for y in (.75, 1.25):
            p.lathe("gold", [(.05, 0), (.04, .03), (0, .035)], 8, (.78 * sg, y, .1), (90, 0, 0))
        p.tube("gold", [(.75 * sg, .3, .06), (.95 * sg, .42, .06), (1.0 * sg, .6, .06), (.9 * sg, .66, .06), (.86 * sg, .57, .06)], (.045, .018), 6, 3)
    # The horseshoe crest.
    pts = [(math.sin(math.radians(q)) * .17, 2.52 + math.cos(math.radians(q)) * .19, .04) for q in range(-140, 141, 28)]
    p.tube("gold", pts, .05, 7, 1, .7)
    p.lathe("red", [(0, -.05), (.1, -.03), (.12, .0), (.07, .04), (0, .05)], 6, (0, 2.53, .06), (90, 0, 0))
    # A dark back so the glass never shows the field behind it.
    p.plate("violet_d", arch(1.4, .28, 1.6), .05, (0, 0, -.05), bevel=.01)
    return [p]


@model("mirror_glass")
def _():
    """The glass, in the mirror's own frame of reference, two slanted glints on it."""
    p = Part("Glass")
    r = .68
    n = 16
    o = [(-r, .3)] + [(-math.cos(math.pi * i / n) * r, 1.6 + math.sin(math.pi * i / n) * r) for i in range(n + 1)] + [(r, .3)]
    p.plate("tint", o, .05, (0, 0, .005), bevel=.01)
    for x, w in ((-.28, .11), (-.07, .05)):
        p.plate("tint_l", [(x, 1.15), (x + w, 1.15), (x + w + .34, 1.95), (x + .34, 1.95)], .01, (0, 0, .034), bevel=.002)
    return [p]


@model("collar_bow")
def _():
    """A white shirt collar with a bow tie at the front (Octavia's pink one; tint() for others').
    The ring's middle at the origin, the front toward +z. Neck radius .22."""
    p = Part("Collar", sharp=50)
    p.lathe("white", [(.222, -.05), (.262, -.055), (.268, -.04), (.25, .03), (.236, .05), (.222, .045), (.222, -.05)], seg=20)
    for sg in (-1, 1):
        p.plate("white", [(0, .06), (.15 * sg, .045), (.12 * sg, -.09)], .022, bevel=.006,
                M=xf((.015 * sg, -.005, .262), (-10, 14 * sg, 0)))
    b = Part("Bow")
    bow_shape(b, s=.42, tails=False)
    q = Matrix.Translation((0, -.02, .315))
    b.v = [q @ v for v in b.v]
    return [p, b]


@model("wizard_hat")
def _():
    """The Great and Powerful hat: a crumpled cone 1.25 high on a wide wavy brim, gold and
    pale stars, a gem on the band. Hollow side down, the brim at y 0."""
    p = Part("Hat", sharp=60)
    seg = 18
    # brim: wavy annulus with thickness
    rings = [(.40, .05, 0), (.62, .045, .025), (.64, .025, .025), (.6, .012, .02), (.36, .012, 0)]
    v, f, ks = [], [], []
    for r, y, w in rings:
        for i in range(seg):
            a = math.tau * i / seg
            v.append((math.sin(a) * r, y + w * (1 + math.cos(a * 3)), math.cos(a) * r))
    for j in range(len(rings) - 1):
        for i in range(seg):
            n = (i + 1) % seg
            f.append([(j + 1) * seg + i, (j + 1) * seg + n, j * seg + n, j * seg + i])
            ks.append("night_l" if j == 0 else "night_d")
    p.add(v, f, ks)
    # the crown: leaning, with two tucks
    prof = [(.42, .04, 0), (.41, .16, 0), (.37, .3, .0), (.29, .48, .02), (.30, .52, .03), (.2, .74, .08), (.205, .78, .09), (.12, .98, .2), (.06, 1.1, .32), (0.0, 1.13, .42)]
    v, f = [], []
    for r, y, dx in prof[:-1]:
        for i in range(seg):
            a = math.tau * i / seg
            v.append((math.sin(a) * r + dx, y, math.cos(a) * r))
    v.append((prof[-1][2], prof[-1][1], 0))
    m = len(prof) - 1
    for j in range(m - 1):
        for i in range(seg):
            n = (i + 1) % seg
            f.append([j * seg + i, j * seg + n, (j + 1) * seg + n, (j + 1) * seg + i])
    f += [[(m - 1) * seg + i, (m - 1) * seg + (i + 1) % seg, len(v) - 1] for i in range(seg)]
    p.add(v, f, "night")
    p.lathe("night_d", [(.425, .05), (.43, .06), (.425, .15), (.41, .16)], seg)
    p.lathe("gold", [(.09, 0), (.08, .035), (0, .04)], 10, (0, .11, .42), (90, 0, 0))
    p.lathe("sky", [(.06, 0), (.04, .035), (0, .04)], 6, (0, .11, .45), (90, 0, 0))
    for a, y, s, k in ((30, .3, .1, "gold"), (-38, .38, .08, "white"), (100, .34, .1, "gold"), (165, .3, .09, "white"), (225, .36, .11, "gold"),
                       (60, .6, .07, "white"), (-10, .62, .09, "gold"), (180, .64, .08, "gold"), (270, .3, .07, "white"), (290, .62, .06, "white")):
        r = .42 - (y - .1) * .36
        dx = 0 if y < .48 else .05
        A = math.radians(a)
        p.plate(k, star_pts(s, s * .5), .03, (math.sin(A) * (r + .012) + dx, y, math.cos(A) * (r + .012)), (-20, a, 12), .006)
    return [p]


@model("magic_ball")
def _():
    """What she hides under a hat: a star in a glowing ball, 0.4 across, centred, tinted."""
    p = Part("Ball")
    p.ball("tint", .185, seg=16, rings=10)
    for s in range(3):
        a = 120 * s
        A = math.radians(a)
        p.plate("gold", star_pts(.1, .05), .025, (math.sin(A) * .178, .02, math.cos(A) * .178), (0, a, 0), .008)
    p.ball("tint_l", (.045, .03, .012), (-.075, .13, .11), (-45, -30, 20), 8, 4)
    return [p]


@model("magic_cloth")
def _():
    """A stage cloth 6.7 x 1.8, night blue, gold hem and tassels, a sprinkle of stars."""
    p = Part("Cloth")
    p.plate("night", round_rect(6.6, 1.7, .12, 2), .04, (0, .02, 0), (-90, 0, 0), .012)
    for z in (-.78, .78):
        p.box("gold", (6.4, .012, .05), (0, .044, z), bevel=.003)
    for x in (-3.2, 3.2):
        p.box("gold", (.05, .012, 1.5), (x, .044, 0), bevel=.003)
        for k in range(8):
            z = -.75 + 1.5 * k / 7
            sg = 1 if x > 0 else -1
            p.tube("gold_d", [(x + .1 * sg, .035, z), (x + .27 * sg, .02, z)], (.028, .036), 5, 1)
    rng = random.Random(21)
    for i in range(15):
        x = -2.9 + 5.8 * (i + .5) / 15
        z = rng.uniform(-.62, .62)
        s = rng.uniform(.06, .13)
        p.plate(["gold", "violet_l", "white"][i % 3], star_pts(s, s * .48), .012, (x, .046, z), (-90, rng.uniform(0, 70), 0), .003)
    return [p]


@model("telescope")
def _():
    """Twilight's telescope: a brass-ringed tube tipped 40 degrees up toward +z on a tripod."""
    p = Part("Scope")
    for k in range(3):
        a = math.tau * k / 3 + math.pi
        p.beam("wood", (math.sin(a) * .07, 1.02, math.cos(a) * .07), (math.sin(a) * .42, 0, math.cos(a) * .42), .06)
        p.ball("gold", .035, (math.sin(a) * .42, .03, math.cos(a) * .42), seg=7, rings=4)
    p.ring("gold", .2, .014, (0, .55, 0), seg=12, rs=5)
    p.lathe("gold", [(.09, .98), (.1, 1.02), (.06, 1.08), (.05, 1.16), (0, 1.16)], 10)
    M = xf((0, 1.28, 0), (50, 0, 0))
    p.lathe("violet", [(0, -.66), (.05, -.66), (.06, -.62), (.045, -.6), (.045, -.48), (.085, -.46), (.085, -.02), (.115, 0), (.115, .5), (.15, .52), (.16, .62), (.125, .62), (.12, .56), (0, .56)], 14, M=M,
            keys=["iron_d", "gold", "gold", "iron_d", "gold", "violet", "gold", "violet", "gold", "gold", "gold", "gold_d", "sky"])
    for y in (.06, .44):
        p.lathe("gold", [(.115, y - .025), (.128, y - .02), (.128, y + .02), (.115, y + .025)], 14, M=M)
    for k in range(3):
        p.plate("pink", star_pts(.05, .024, 6), .02, M=M @ xf((math.sin(k * 2.1) * .118, .25, math.cos(k * 2.1) * .118), (0, math.degrees(k * 2.1), 0)), bevel=.005)
    return [p]


@model("beam")
def _():
    """A thread of starlight one metre long down z, centred, thickest in its middle; tinted."""
    p = Part("Beam")
    q = Part("t")
    q.lathe("tint", [(0, -.5), (.09, -.44), (.17, -.2), (.2, 0), (.17, .2), (.09, .44), (0, .5)], 6)
    p.add(q.v, q.f, "tint", xf(rot=(90, 0, 0)))
    return [p]


# --- Vinyl --------------------------------------------------------------------------------

@model("dj_desk")
def _():
    """The booth 2.6 wide, 0.97 high, an equaliser glowing on its front (+z)."""
    p = Part("Desk")
    p.box("black_l", (2.6, .86, .8), (0, .46, 0), bevel=.05)
    p.box("violet_d", (2.72, .1, .92), (0, .92, 0), bevel=.03)
    p.box("black", (2.3, .56, .03), (0, .46, .405), bevel=.02)
    hs = [.12, .22, .34, .44, .3, .2, .36, .46, .34, .24, .4, .28, .16]
    for i, h in enumerate(hs):
        p.box("neon" if i % 2 else "neon_pink", (.1, h, .02), (-.96 + .16 * i, .22 + h / 2, .428), bevel=.008)
    p.box("black", (.42, .05, .55), (0, .985, 0), bevel=.015)
    for i in range(4):
        p.box("steel", (.05, .03, .09), (-.13 + .087 * i, 1.02, .08 - .07 * (i % 3)), bevel=.008)
        p.disc("neon_pink" if i % 2 else "neon", .024, .03, (-.13 + .087 * i, 1.01, -.18), seg=8, bevel=.006)
    for x in (-1.26, 1.26):
        p.box("steel", (.1, .92, .1), (x, .46, .36), bevel=.025)
    return [p]


@model("turntable")
def _():
    """A record on its platter, 0.72 across, spun by the game about y; base at the origin."""
    p = Part("Deck")
    p.lathe("steel", [(0, 0), (.36, 0), (.365, .025), (.33, .035)], 22)
    p.lathe("black", [(.335, .034), (.33, .046), (.23, .048), (.225, .044), (.215, .048), (.13, .05)], 22, keys=["black", "black_l", "black", "black_l", "black"])
    p.lathe("neon", [(.13, .05), (.0, .053)], 14)
    p.plate("white", [(.03, -.1), (.075, -.03), (.03, .05), (-.02, .0)], .006, (.03, .055, 0), (-90, 0, 0), .001)
    p.ball("steel", (.02, .03, .02), (0, .06, 0), seg=6, rings=4)
    return [p]


@model("tonearm")
def _():
    p = Part("Arm")
    p.disc("steel", .06, .05, (.36, 0, -.3), seg=10)
    p.tube("steel", [(.36, .08, -.3), (.36, .1, -.05), (.26, .08, .12)], .016, 6, 2)
    p.box("neon_pink", (.05, .035, .09), (.24, .07, .15), (0, -35, 0), .01)
    return [p]


@model("speaker")
def _():
    """A stack 0.95 wide, 1.9 high, face at z 0.42 (its woofer cone is speaker_cone)."""
    p = Part("Speaker")
    p.box("black_l", (.94, 1.86, .8), (0, .95, 0), bevel=.05)
    p.box("black", (.8, 1.7, .03), (0, .95, .4), bevel=.02)
    p.ring("neon", .33, .03, (0, 1.0 - .28, .42), (90, 0, 0), 22, 6)
    p.lathe("violet", [(.2, 0), (.19, .03), (.12, -.02), (.05, .0), (0, .02)][::1], 14, (0, 1.42, .42), (90, 0, 0), keys=["violet_l", "violet_d", "violet_d", "violet_l"])
    for x in (-.36, .36):
        for y in (.16, 1.74):
            p.ball("steel", (.03, .03, .02), (x, y, .42), seg=7, rings=4)
        for y in (.05, 1.85):
            p.box("steel", (.24, .1, .84), (x, y, 0), bevel=.03)
    return [p]


@model("speaker_cone")
def _():
    """The woofer that thumps, 0.6 across, facing +z, centred."""
    p = Part("Cone")
    p.lathe("rubber", [(.31, 0), (.285, .035), (.25, .01), (.14, -.05), (.12, -.045), (.1, .0), (0, .03)], 20, rot=(90, 0, 0),
            keys=["rubber_l", "rubber_l", "violet_d", "violet_d", "violet_l", "violet_l"])
    return [p]


@model("dance_floor")
def _():
    """The frame round nine 2 m tiles: 6.5 square, a chrome lip and bulbs at the corners."""
    p = Part("Floor")
    p.box("black", (6.4, .05, 6.4), (0, .025, 0), bevel=.012)
    for s in range(4):
        q = Part("t")
        q.box("violet_d", (6.62, .12, .16), (0, .05, 3.23), bevel=.035)
        q.tube("neon", [(-3.0, .115, 3.23), (3.0, .115, 3.23)], .022, 5, 1)
        q.lathe("steel", [(.17, 0), (.17, .13), (.1, .17), (0, .17)], 10, (3.23, 0, 3.23))
        q.ball("neon_pink", (.08, .06, .08), (3.23, .19, 3.23), seg=8, rings=5)
        p.add(q.v, q.f, [q.mats[m] for m in q.m], xf(rot=(0, 90 * s, 0)))
    return [p]


@model("dance_tile")
def _():
    """One lit tile 1.88 square, centred, tinted: a pale rounded pane in a darker rim."""
    p = Part("Tile")
    p.plate("tint_d", round_rect(1.88, 1.88, .1, 2), .07, (0, 0, 0), (-90, 0, 0), .02)
    p.plate("tint", round_rect(1.66, 1.66, .16, 3), .05, (0, .025, 0), (-90, 0, 0), .02)
    p.plate("tint_l", star_pts(.42, .2), .012, (0, .052, 0), (-90, 0, 0), .003)
    return [p]


# --- wild food (game/world/forage.gd) and the spa -------------------------------------------

@model("daisy")
def _():
    """A daisy head facing up, 0.3 across, on a 0.6 stalk; its face's middle is the origin."""
    p = Part("Daisy")
    for k in range(9):
        p.leaf("white", .15, .075, (0, 0, 0), (82, k * 40, 0), .12, .1)
    p.lathe("gold", [(.055, -.005), (.05, .025), (0, .04)], 9)
    p.tube("leaf_d", [(0, -.01, 0), (.02, -.3, 0), (0, -.62, 0)], .014, 5, 2)
    return [p]


@model("daffodil")
def _():
    """A daffodil head facing up, 0.32 across: six pale petals, a frilled trumpet."""
    p = Part("Daffodil")
    for k in range(6):
        p.leaf("gold_l", .16, .11, (0, 0, 0), (76, k * 60, 0), .1, .15)
    p.lathe("orange", [(.03, 0), (.045, .04), (.045, .08), (.075, .12), (.06, .11), (.03, .04), (0, .03)], 12, wave=.08, waves=6,
            keys=["gold"] * 3 + ["orange"] * 3)
    p.tube("leaf_d", [(0, -.01, 0), (.02, -.3, 0), (0, -.62, 0)], .016, 5, 2)
    return [p]


@model("wild_bush")
def _():
    """A round bush all in leaves, 2.1 wide, 1.25 high: rings of leaves over a dark heart."""
    p = Part("Bush")
    rng = random.Random(9)
    lumps = [((0, .5, 0), .72), ((.55, .34, .1), .5), ((-.56, .36, -.05), .52), ((.08, .32, .45), .48), ((-.1, .3, -.42), .46)]
    p.puffs("leaf_d", [(c, (r * .86, r * .82, r * .86)) for c, r in lumps], 9, 5)
    for i, (c, r) in enumerate(lumps):
        for tilt, up, out, n in ((128, .0, .84, 9), (100, .38, .74, 8), (66, .66, .5, 6), (24, .8, .18, 4)):
            for j in range(n):
                a = 360 * (j + rng.random() * .5) / n
                A = math.radians(a)
                q = (c[0] + math.sin(A) * r * out, c[1] + r * up, c[2] + math.cos(A) * r * out)
                # Not the ones buried in a neighbour.
                if any(k != i and (Vector(q) - Vector(d)).length < e * .7 for k, (d, e) in enumerate(lumps)):
                    continue
                key = ["leaf", "leaf_l", "leaf", "leaf_d"][(j + i) % 4] if tilt > 30 else "leaf_l"
                p.leaf(key, .36, .2, q, (tilt + rng.uniform(-10, 10), a, 0), .25, .2, rows=3)
    return [p]


@model("apple_tree")
def _():
    """An orchard tree 4.7 m tall, its crown from 2 m up and 1.9 m out: a flared, forked trunk
    and six heads of leaves, leaf points all round their edges."""
    p = Part("Tree", sharp=50)
    p.tube("bark", [(0, -.1, 0), (.03, .5, 0), (-.04, 1.3, .02), (.02, 2.3, 0), (0, 3.0, 0)], [.36, .25, .21, .2, .12], 10, 3)
    for a in (20, 140, 255):
        A = math.radians(a)
        x, z = math.sin(A), math.cos(A)
        p.tube("bark", [(x * .1, .4, z * .1), (x * .36, .1, z * .36), (x * .62, -.05, z * .62)], [.14, .12, .05], 7, 2)
        p.tube("bark", [(x * .05, 1.75, z * .05), (x * .5, 2.35, z * .5), (x * .95, 2.75, z * .95)], [.14, .11, .07], 7, 2)
    for y, a in ((.8, 10), (1.35, 60), (1.1, -50)):
        A = math.radians(a)
        p.tube("bark_d", [(math.sin(A - .3) * .235, y, math.cos(A - .3) * .235), (math.sin(A) * .25, y + .03, math.cos(A) * .25), (math.sin(A + .3) * .235, y, math.cos(A + .3) * .235)], (.018, .012), 5, 2)
    lumps = [((0, 3.75, 0), 1.0)]
    for i in range(5):
        A = math.tau * i / 5 + .3
        lumps.append(((math.sin(A) * .98, 2.95 + .16 * (i % 2), math.cos(A) * .98), .86))
    p.puffs("leaf", [(c, (r, r * .86, r)) for c, r in lumps], 16, 9)
    rng = random.Random(3)
    for i, (c, r) in enumerate(lumps):
        for j in range(46):
            y = 1 - 2 * (j + .5) / 46
            a = j * 2.39996 + rng.uniform(-.2, .2)
            q = math.sqrt(1 - y * y)
            n = Vector((math.sin(a) * q, y, math.cos(a) * q))
            at = Vector(c) + Vector((n.x * r, n.y * r * .86, n.z * r)) * .97
            if any(k != i and (at - Vector(d)).length < e * .95 for k, (d, e) in enumerate(lumps)):
                continue
            key = "leaf_l" if y > .25 and j % 3 else ("leaf_d" if y < -.1 else "leaf")
            # Lying on the crown, points down and out like roof tiles.
            tilt = math.degrees(math.acos(max(-1, min(1, y)))) + 62
            p.leaf(key, .46, .27, at, (tilt, math.degrees(a), 0), .12, .2, rows=3)
    return [p]


@model("wild_mound")
def _():
    """A wild patch of soil 1.7 across with grass at its edge (carrots grow in it)."""
    p = Part("Mound", sharp=50)
    p.lathe("soil", [(.86, -.06), (.8, .05), (.6, .13), (.3, .17), (0, .18)], 16, keys=["soil_d", "soil", "soil", "soil_l"], wave=.06, waves=5)
    for i in range(9):
        a = math.tau * i / 9 + .2
        if i % 3 == 2:
            p.rock("stone", (.2, .14, .17), (math.sin(a) * .8, .04, math.cos(a) * .8), (0, i * 40, 0), i + 3, 10, "stone_l")
        else:
            grass_tuft(p, (math.sin(a) * .8, .0, math.cos(a) * .8), .34, 5, i, "leaf" if i % 2 else "leaf_l")
    return [p]


@model("wild_tuft")
def _():
    """A clump of blades 1.4 across, 0.6 high (daisies and daffodils stand in it)."""
    p = Part("Tuft")
    rng = random.Random(4)
    for ring_, (n, L, tilt) in enumerate(((13, .62, 58), (11, .6, 38), (7, .55, 16))):
        for j in range(n):
            a = 360 * (j + .5 * (ring_ % 2)) / n + rng.uniform(-9, 9)
            A = math.radians(a)
            q = .22 - .07 * ring_
            p.leaf(["leaf_d", "leaf", "leaf_l"][(ring_ + j % 2) % 3], L * rng.uniform(.85, 1.1), .13, (math.sin(A) * q, -.03, math.cos(A) * q),
                   (tilt + rng.uniform(-6, 6), a, 0), .35, rows=4)
    return [p]


@model("spa_stones")
def _():
    """A ring of warm basalt stones 2.6 across with steam vents, open toward +z."""
    p = Part("Stones", sharp=30)
    for i in range(14):
        a = math.tau * i / 14
        z = .34 + .07 * ((i * 5) % 3)
        p.rock(["stone_dd", "stone_d", "stone_dd"][i % 3], (z, z * .5, z * .85), (math.sin(a) * 1.5, .07, math.cos(a) * 1.5), (0, i * 47, 0), i + 50, 12, "stone_d")
    for i in range(3):
        a = math.tau * (i + .5) / 3 + .5
        x, z = math.sin(a) * 1.5, math.cos(a) * 1.5
        for y, s in ((.2, .26), (.31, .2), (.4, .14)):
            p.lathe("stone_dd" if s != .2 else "stone_l", [(0, -.05), (s * .8, -.05), (s, 0), (s * .8, .05), (0, .055)], 10, (x, y, z))
        for k in range(5):
            p.leaf("pink_l", .1, .07, (x, .45, z), (55, k * 72, 0), .2)
    return [p]


@model("balloon")
def _():
    """A party balloon about .9 tall, its middle at the origin, the knot below."""
    p = Part("Balloon", sharp=70)
    prof = [(0, -.47), (.05, -.45), (.17, -.36), (.29, -.2), (.355, -.02), (.37, .1), (.34, .24), (.26, .36), (.14, .44), (0, .47)]
    p.lathe("tint", prof, 20)
    p.lathe("tint_d", [(0, -.45), (.035, -.46), (.075, -.54), (.05, -.53), (0, -.5)], 10)
    # The shine: a long one and a dot, sitting on the skin up and to her left.
    p.ball("white", (.05, .1, .02), (-.2, .22, .235), rot=(-28, -40, 20), seg=10, rings=6)
    p.ball("white", .026, (-.235, .07, .27), seg=8, rings=5)
    return [p]


@model("balloon_string")
def _():
    """A curly ribbon 1 long, hanging down from the origin (scale y to the ground)."""
    p = Part("String")
    p.tube("tint_d", [(.03 * math.sin(k * 1.9), -k / 12, .03 * math.cos(k * 1.9) - .03) for k in range(13)], .011, 5, 2)
    return [p]


@model("balloon_weight")
def _():
    """The little wrapped weight a balloon is tied to, standing on y = 0."""
    p = Part("Weight")
    p.lathe("tint", [(0, 0), (.13, 0), (.15, .05), (.13, .15), (.05, .18), (0, .18)], 12)
    p.lathe("tint_l", [(.04, .16), (.12, .27), (.1, .26), (.02, .18)], 10, wave=.18, waves=5)
    return [p]


def small_sun(p, at, r, rot=(0, 0, 0)):
    """The sun of Sunny Acres small enough for a tag: as thin as it is small."""
    q = Part("t")
    sunface(q, (0, 0, 0), 1.0)
    p.add(q.v, q.f, [q.mats[i] for i in q.m], xf(at, rot, (r, r, r * 1.3)))


@model("home_tag")
def _():
    """The sunny card Sunny Acres ties on every pony it places: a luggage label with a heart on it
    and a red cord up round her neck. Its middle is the origin, its face +z."""
    p = Part("Card", sharp=50)
    card = [(-.17, -.2), (-.13, -.235), (.13, -.235), (.17, -.2), (.17, .13), (.09, .235), (-.09, .235), (-.17, .13)]
    p.plate("gold", card, .034, bevel=.01)
    p.plate("paper", [(x * .86, y * .88) for x, y in card], .04, bevel=.006)
    for z, turn in ((.024, 0), (-.024, 180)):
        # The sun that is on everything of theirs (owner 2026-12-24: nopony knew whose sun it was).
        small_sun(p, (0, -.05, z), .135, (0, turn, 0))
    p.ring("gold_d", .032, .011, (0, .165, .024), (90, 0, 0), 12, 5)
    for sx in (-1, 1):
        p.tube("red", [(0, .165, .028), (sx * .05, .27, .02), (sx * .14, .44, -.05), (sx * .2, .56, -.16)], .012, 6, 3)
    return [p]


def sun_label(p, at, k):
    """The card of Sunny Acres: a rounded label, gold round the edge, their sun on both sides, a brass eyelet at the top.
    .26 wide and .32 high at k = 1, its middle at `at`, its face +z."""
    def rim(w, h, r, top):
        pts = []
        for cx, cy, a0, rr in ((w - r, -h + r, -90, r), (w - top, h - top, 0, top), (-w + top, h - top, 90, top), (-w + r, -h + r, 180, r)):
            for i in range(7):
                a = math.radians(a0 + 15 * i)
                pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
        return pts
    q = Part("t", sharp=50)
    q.plate("gold", rim(.13, .16, .04, .085), .03, bevel=.009)
    q.plate("paper", rim(.104, .134, .026, .063), .036, bevel=.004)
    for z, turn in ((.0215, 0), (-.0215, 180)):
        small_sun(q, (0, -.032, z), .092, (0, turn, 0))
    for sg in (-1, 1):
        q.ring("gold_d", .02, .0075, (0, .115, sg * .019), (90, 0, 0), 14, 6)
        q.disc("gold_dd" if "gold_dd" in PAL else "wood_dd", .014, .002, (0, .115, sg * .0185), (90, 0, 0), 12, .0005)
    p.add(q.v, q.f, [q.mats[i] for i in q.m], xf(at, (0, 0, 0), (k, k, k)))


@model("sun_card")
def _():
    """Their card as a pony wears it (world/worn_tag.gd): it hangs from the origin, which is the knot in the cord round
    her neck; its face +z."""
    p = Part("Card", sharp=50)
    sun_label(p, (0, -.185, 0), 1.0)
    # From the knot through the eyelet and up again behind.
    p.tube("red", [(0, -.004, .004), (.006, -.035, .022), (0, -.068, .026), (-.002, -.074, 0), (0, -.068, -.026), (-.006, -.035, -.016), (0, -.004, 0)], .0085, 6, 3)
    p.ball("red", (.024, .021, .022), (0, 0, .004), seg=10, rings=7)
    p.tube("red_d", [(-.012, -.006, .01), (-.034, -.03, .022), (-.04, -.062, .024)], .0075, 5, 2)
    p.tube("red_d", [(.012, -.006, .01), (.032, -.026, .022), (.044, -.05, .026)], .0075, 5, 2)
    return [p]


@model("sun_tag")
def _():
    """The same card with nopony in it: its cord is a whole loop, tied. The card's middle is the origin, its face +z, a
    quarter bigger than it is worn (the scenes were built round the old home_tag)."""
    p = Part("Card", sharp=50)
    sun_label(p, (0, 0, 0), 1.25)
    e = .115 * 1.25
    p.tube("red", [(0, e, .028), (.012, e + .05, .02), (.075, .3, .012), (.105, .42, -.01), (.07, .52, -.035), (0, .555, -.045), (-.07, .52, -.035),
                   (-.105, .42, -.01), (-.075, .3, .012), (-.012, e + .05, .02), (0, e, .028)], .0115, 5, 2)
    p.ball("red", (.022, .02, .02), (0, e + .045, .022), seg=10, rings=7)
    p.tube("red", [(0, e + .04, .02), (.004, e + .015, .034), (0, e - .004, .034), (0, e - .008, 0), (0, e + .01, -.034), (0, e + .04, .01)], .0105, 5, 2)
    return [p]


@model("house_tag")
def _():
    """The tag on Fluttershy's strays (world/strays.gd): a gold-edged card .5 wide and .6 high on a
    red loop, and on it a picture of home: a yellow roof, a purple door, a heart. It is the same
    cottage as home_front, drawn small. Its middle is the origin, its face +z; a heart on the back."""
    p = Part("Card", sharp=50)
    card = [(-.25, -.24), (-.19, -.3), (.19, -.3), (.25, -.24), (.25, .2), (.14, .32), (-.14, .32), (-.25, .2)]
    p.plate("gold", card, .034, bevel=.01)
    p.plate("paper", [(x * .9, y * .92) for x, y in card], .042, bevel=.006)

    def on(key, pts, z, d=.012):
        p.plate(key, pts, d, (0, 0, z), bevel=0.0)
    on("leaf", [(-.2, -.25), (.2, -.25), (.2, -.19), (.08, -.165), (-.08, -.165), (-.2, -.19)], .024)
    on("wood_dd", [(-.158, -.2), (.158, -.2), (.158, .05), (-.158, .05)], .026)
    on("cream", [(-.14, -.2), (.14, -.2), (.14, .06), (0, .17), (-.14, .06)], .031)
    on("wood_dd", [(-.222, .0), (-.19, -.035), (0, .125), (.19, -.035), (.222, .0), (0, .235)], .036)
    on("gold", [(-.205, .003), (-.187, -.012), (0, .148), (.187, -.012), (.205, .003), (0, .212)], .042)
    arch = [(.062 * math.cos(math.radians(a)), -.085 + .062 * math.sin(math.radians(a))) for a in range(0, 181, 20)]
    on("wood_dd", [(x * 1.25, (y + .085) * 1.25 - .085) for x, y in arch] + [(-.078, -.2), (.078, -.2)], .037)
    on("grape", arch + [(-.062, -.2), (.062, -.2)], .042)
    for sx in (-1, 1):
        on("grape_l", [(sx * .108 - .024, -.12), (sx * .108 + .024, -.12), (sx * .108 + .024, -.055), (sx * .108 - .024, -.055)], .037)
        on("water_l", [(sx * .108 - .014, -.11), (sx * .108 + .014, -.11), (sx * .108 + .014, -.065), (sx * .108 - .014, -.065)], .041)
    p.plate("red", heart_pts(.085), .016, (0, .045, .04), bevel=0.0)
    p.plate("red", heart_pts(.2), .012, (0, -.03, -.024), (0, 180, 0), bevel=0.0)
    p.ring("gold_d", .03, .012, (0, .27, .026), (90, 0, 0), 12, 5)
    for sx in (-1, 1):
        p.tube("red", [(0, .27, .034), (sx * .03, .33, .022), (sx * .012, .39, .0)], .013, 6, 2)
    return [p]


@model("bunny_ribbon")
def _():
    """The red ribbon round a stray's neck, for critter_bunny.glb at its own size (front -z): a band
    under the chin, and a bow at the back of the neck. It stays on when the tag comes off."""
    p = Part("Ribbon", sharp=60)
    pts = [(math.cos(math.radians(a)) * .098, .2 - .02 * math.sin(math.radians(a)) * -1, math.sin(math.radians(a)) * .1 - .035) for a in range(0, 360, 24)]
    p.tube("red", pts, .016, 6, 1, close=True)
    for sx in (-1, 1):
        p.leaf("red", .1, .075, (0, .215, .068), (-20, 0, -sx * 68), .1, .15, rows=4)
        p.leaf("red_d", .1, .045, (0, .21, .07), (-24, 0, -sx * 150), .1, .1, rows=3)
    p.ball("red_d", .02, (0, .213, .076), seg=8, rings=5)
    return [p]


@model("clover_patch")
def _():
    """A fat patch of clover 1.5 across, .3 high: three-leaved stalks and pink-white pompoms. What a
    bunny leaves the path for."""
    p = Part("Clover", sharp=60)
    rng = random.Random(12)
    for i in range(34):
        a, r = i * 2.4, .72 * math.sqrt((i + .5) / 34)
        x, z, h = math.cos(a) * r, math.sin(a) * r, rng.uniform(.12, .22)
        for k in range(3):
            p.leaf(("leaf", "leaf_l", "leaf_d")[i % 3], .13, .13, (x, h, z), (72, k * 120 + i * 37, 0), .15, .1, rows=3)
        if i % 4 == 1:
            p.tube("leaf_d", [(x, 0, z), (x, h + .1, z)], .009, 4, 1)
            p.ball("pink_l", .05, (x, h + .13, z), seg=7, rings=5)
            p.ball("white", .034, (x, h + .165, z), seg=6, rings=4)
    return [p]


# --- the Strip's race track (world/race_track.gd) ------------------------------------------

@model("track_rail")
def _():
    """Four metres of racing rail along x: a fat round white rail on goose-neck posts that lean in
    from the grass side (-z), as real ones do, and a low board. Its middle is the origin."""
    p = Part("Rail")
    p.tube("white", [(-2.02, 1.02, 0), (0, 1.02, 0), (2.02, 1.02, 0)], .075, 9, 2)
    p.tube("cream", [(-2.0, .5, -.16), (2.0, .5, -.16)], .045, 7, 1)
    for x in (-1, 1):
        p.tube("white", [(x, 0, -.34), (x, .5, -.33), (x, .84, -.22), (x, 1.0, -.02)], .05, 7, 3)
        p.lathe("steel", [(.11, 0), (.11, .05), (.06, .09), (0, .09)], 9, (x, 0, -.34))
        p.ball("gold", .062, (x, 1.1, 0), seg=8, rings=5)
    return [p]


@model("track_gate")
def _():
    """One starting stall, 2.2 wide, she runs out along +z: padded pillars, a rounded hood in the
    lane's silks (tint) with a white star, and its two little doors swung open."""
    p = Part("Stall", sharp=45)
    for sg in (-1, 1):
        x = 1.02 * sg
        p.box("white", (.16, 2.2, .3), (x, 1.1, .75), bevel=.04)
        p.box("white", (.12, 1.9, .24), (x, .95, -.75), bevel=.04)
        p.box("tint", (.13, .75, 1.3), (x, .62, 0), bevel=.05)
        p.beam("white", (x, 1.25, -.75), (x, 1.25, .75), .1)
        p.box("tint_d", (.22, .14, .4), (x, .07, .75), bevel=.03)
        # The doors, open.
        p.box("tint_l", (.07, .8, .82), (x - .13 * sg, .95, 1.26), (0, 14 * sg, 0), bevel=.03)
        p.box("white", (.085, .1, .7), (x - .13 * sg, .95, 1.26), (0, 14 * sg, 0), bevel=.02)
    hood = [(-1.12, 0)] + [(math.cos(math.pi - math.pi * i / 10) * 1.12, .12 + math.sin(math.pi * i / 10) * .5) for i in range(11)] + [(1.12, 0)]
    hood = hood[::-1]
    p.plate("tint", hood, .2, (0, 2.1, .75), bevel=.03)
    star = [(math.sin(math.pi * k / 5) * (.2 if k % 2 == 0 else .09), math.cos(math.pi * k / 5) * (.2 if k % 2 == 0 else .09)) for k in range(10)][::-1]
    p.plate("white", star, .05, (0, 2.4, .87), bevel=.012)
    p.beam("white", (-1.02, 1.88, -.75), (1.02, 1.88, -.75), .12)
    return [p]


@model("track_finish")
def _():
    """The finish: two tall barber posts 16 apart (along x) with gold balls, a deep checkered
    banner that sags between them, a rosette in the middle and pennants off its foot."""
    p = Part("Finish", sharp=50)
    W, H = 8.0, 5.0
    for sg in (-1, 1):
        x = W * sg
        p.lathe("slab_d", [(.0, 0), (.5, 0), (.5, .22), (.36, .34), (.24, .4), (0, .4)], 14, (x, 0, 0))
        seg, rows = 12, 26
        verts, faces, ks = [], [], []
        for j in range(rows + 1):
            for i in range(seg):
                a = math.tau * (i / seg) + j * .3 * sg
                verts.append((x + math.sin(a) * .17, .38 + (H - .1) * j / rows, math.cos(a) * .17))
        for j in range(rows):
            for i in range(seg):
                a, b = j * seg + i, j * seg + (i + 1) % seg
                faces.append([a, b, b + seg, a + seg])
                ks.append("grape_l" if i % 6 < 3 else "white")
        p.add(verts, faces, ks)
        p.ball("gold", .3, (x, H + .5, 0), seg=12, rings=8)
        p.ring("gold", .22, .05, (x, H - .9, 0), seg=14, rs=6)
        # A long pennant off the top.
        p.plate("gold", [(sg * a, b) for a, b in (((0, 0), (0, .5), (1.3, .2)) if sg < 0 else ((0, 0), (1.3, .2), (0, .5)))], .04, (x + .1 * sg, H + .75, 0), bevel=.01)
        p.tube("steel", [(x, H + .7, 0), (x, H + 1.35, 0)], .035, 6, 1)
    n, m = 44, 3
    f = lambda t: H + .1 - .55 * (1 - t * t)
    for i in range(n):
        for j in range(m):
            t0, t1 = -1 + 2 * i / n, -1 + 2 * (i + 1) / n
            y0 = lambda t, q: f(t) - .34 * q
            v = []
            for z in (.05, -.05):
                v += [(t0 * (W - .15), y0(t0, j + 1), z), (t1 * (W - .15), y0(t1, j + 1), z), (t1 * (W - .15), y0(t1, j), z), (t0 * (W - .15), y0(t0, j), z)]
            p.add(v, [[0, 1, 2, 3], [5, 4, 7, 6], [1, 0, 4, 5], [3, 2, 6, 7]], "white" if (i + j) % 2 else "black")
    for q in (0, 3):
        p.tube("gold", [(t * (W - .15), f(t) - .34 * q, 0) for t in [-1 + 2 * i / 16 for i in range(17)]], .07, 7, 1)
    cols = ["red", "gold", "leaf_l", "sky", "violet", "pink"]
    for i in range(24):
        t = -1 + 2 * (i + .5) / 24
        x, y = t * (W - .3), f(t) - 1.06
        p.plate(cols[i % 6], [(-.2, 0), (0, -.42), (.2, 0)], .03, (x, y, 0), bevel=.006)
    for z, turn in ((.12, 0), (-.12, 180)):
        for k in range(12):
            p.plate("grape_l" if k % 2 else "pink", [(-.13, .3), (.13, .3), (.17, .72), (0, .78), (-.17, .72)], .05, (0, f(0) - .5, z), (0, turn, 30 * k), bevel=.012)
        p.plate("gold", [(math.cos(math.tau * k / 16) * .42, math.sin(math.tau * k / 16) * .42) for k in range(16)], .1, (0, f(0) - .5, z * 1.4), (0, turn, 0), bevel=.03)
        p.plate("white", heart_pts(.26), .06, (0, f(0) - .56, z * 2.0), (0, turn, 0), bevel=.02)
    return [p]


@model("track_stand")
def _():
    """A little grandstand, 6 wide, facing +z: three stepped benches on a painted plinth, posts and
    a scalloped awning in stripes."""
    p = Part("Stand", sharp=45)
    for r in range(3):
        z, y = 1.0 - r * .95, .42 + r * .5
        p.box("grape_l" if r % 2 == 0 else "violet_l", (6.0, y, .95), (0, y / 2, z), bevel=.03)
        p.box("wood_l", (5.8, .1, .5), (0, y + .05, z - .12), bevel=.03)
        p.box("white", (6.04, .08, .06), (0, y - .02, z + .48), bevel=.015)
    for sg in (-1, 1):
        p.lathe("white", [(.09, 0), (.09, 3.3), (0, 3.3)], 10, (2.95 * sg, 0, 1.35))
        p.lathe("white", [(.09, 0), (.09, 4.0), (0, 4.0)], 10, (2.95 * sg, 0, -1.35))
        p.ball("gold", .15, (2.95 * sg, 3.42, 1.35), seg=9, rings=6)
        p.ball("gold", .15, (2.95 * sg, 4.12, -1.35), seg=9, rings=6)
    n = 12
    for i in range(n):
        x0, x1 = -3.3 + 6.6 * i / n, -3.3 + 6.6 * (i + 1) / n
        key = "white" if i % 2 else "pink_d"
        top = []
        for z, y in ((-1.7, 4.05), (-.6, 3.92), (.5, 3.66), (1.6, 3.28)):
            top += [(x0, y, z), (x1, y, z), (x1, y - .06, z), (x0, y - .06, z)]
        faces = []
        for k in range(3):
            a, b = k * 4, k * 4 + 4
            faces += [[a, b, b + 1, a + 1], [a + 3, a + 2, b + 2, b + 3]]
        p.add(top, faces, key)
        # The scallop.
        w = (x1 - x0) / 2
        sc = [(-w, 0)] + [(-w * math.cos(math.pi * q / 6), -.16 - .16 * math.sin(math.pi * q / 6)) for q in range(7)] + [(w, 0)]
        p.plate(key, sc, .04, ((x0 + x1) / 2, 3.28, 1.6), bevel=.008)
    p.tube("gold", [(-3.3, 3.28, 1.62), (3.3, 3.28, 1.62)], .045, 7, 1)
    return [p]


@model("track_flag")
def _():
    """A pennant on a tall white pole; the cloth is the tint."""
    p = Part("Flag")
    p.lathe("slab_d", [(0, 0), (.2, 0), (.18, .12), (.07, .18), (0, .18)], 10)
    p.lathe("white", [(.05, .1), (.035, 3.4), (0, 3.4)], 8)
    p.ball("gold", .09, (0, 3.46, 0), seg=8, rings=5)
    v = []
    L = 7
    for i in range(L + 1):
        t = i / L
        x, z = .04 + 1.25 * t, math.sin(t * 5.2) * .13 * t
        h = .36 * (1 - t) + .02
        for dz in (.018, -.018):
            v += [(x, 3.05 + h, z + dz), (x, 3.05 - h, z + dz)]
    f = []
    for i in range(L):
        a, b = i * 4, i * 4 + 4
        f += [[a, a + 1, b + 1, b], [a + 2, b + 2, b + 3, a + 3], [a, b, b + 2, a + 2], [a + 1, a + 3, b + 3, b + 1]]
    p.add(v, f, "tint")


# --- apple rain, bubble bath, rock smashing (2026-12-22) ------------------------------------

@model("back_basket")
def _():
    """A picking basket worn on a pony's back: 0.5 high, its floor at y 0, straps down both sides."""
    p = Part("Basket")
    p.weave("straw", "straw_d", .25, .37, .36, rows=5, cols=16)
    p.ring("wood_l", .365, .042, (0, .37, 0), seg=18, rs=6)
    p.ring("red", .325, .024, (0, .18, 0), seg=18, rs=5)
    for sx in (-1, 1):
        p.tube("red_d", [(sx * .31, .18, .05), (sx * .32, .02, .05), (sx * .335, -.18, .05), (sx * .3, -.36, .05), (sx * .16, -.5, .05), (0, -.55, .05)], .035, 6, 3, flat=.6)
        p.ball("gold", (.05, .05, .03), (sx * .35, -.06, .06), (0, 90, 0), 8, 5)
    return [p]


@model("rotten_apple")
def _():
    """A bad apple: brown, sunken, a wormhole with somebody home."""
    p = Part("Rotten")
    apple(p, (0, 0, 0), .19, "soil", leaf=False)
    for at, s in (((.12, .05, .11), .07), ((-.13, -.04, .08), .08), ((.02, -.06, -.16), .09), ((-.06, .1, -.1), .06)):
        p.ball("grape_d", (s, s, s * .45), at, (0, math.degrees(math.atan2(at[0], at[2])), 0), 8, 5)
    p.tube("leaf_l", [(.05, .04, .15), (.07, .07, .22), (.05, .13, .25), (.08, .19, .25)], (.034, .03), 7, 3)
    p.ball("leaf_l", .042, (.085, .205, .255), seg=8, rings=6)
    for sx in (-.017, .017):
        p.ball("black", .011, (.085 + sx, .218, .293), seg=6, rings=4)
    p.leaf("soil_d", .17, .09, (.01, .18, 0), (-20, 0, -72), .5)
    return [p]


@model("spa_tub")
def _():
    """The spa's big round bath, water 3.6 out from the middle at y .24, a rolled tile rim to 4.1
    at y .36; its skirt goes well under the ground so it can stand on a gentle slope."""
    p = Part("Tub", sharp=42)
    n = 56
    prof = [(4.2, -1.0), (4.2, .06), (4.12, .08), (4.12, .26), (4.02, .35), (3.76, .35), (3.66, .27), (3.62, .1)]
    verts, faces, ks = [], [], []
    for r, y in prof:
        for i in range(n):
            a = math.tau * i / n
            verts.append((math.sin(a) * r, y, math.cos(a) * r))
    tile = ("teal", "white", "teal_l", "white", "pink", "white", "teal_l", "white")
    for j in range(len(prof) - 1):
        for i in range(n):
            m = (i + 1) % n
            faces.append([j * n + i, j * n + m, (j + 1) * n + m, (j + 1) * n + i])
            ks.append("slab_d" if j < 1 else ("gold" if j == 1 else ("teal_d" if j == 6 else tile[i % 8] if j in (3, 4, 5) else ("teal" if i % 2 else "teal_d"))))
    p.add(verts, faces, ks)
    w = Part("Water", sharp=60)
    verts, faces, ks = [], [], []
    rings = [(3.66, .22, 0), (3.34, .24, .05), (3.1, .245, .08), (2.2, .24, .1), (1.95, .24, .12), (0, .24, 0)]
    for r, y, wob in rings[:-1]:
        for i in range(n):
            a = math.tau * i / n
            q = r + wob * math.sin(a * 7 + r * 3) + wob * .6 * math.sin(a * 4)
            verts.append((math.sin(a) * q, y, math.cos(a) * q))
    verts.append((0, .24, 0))
    for j, k in enumerate(("water_ll", "water_l", "water", "water_l")):
        for i in range(n):
            m = (i + 1) % n
            faces.append([j * n + i, j * n + m, (j + 1) * n + m, (j + 1) * n + i])
            ks.append(k)
    for i in range(n):
        faces.append([4 * n + i, 4 * n + (i + 1) % n, len(verts) - 1])
        ks.append("water")
    w.add(verts, faces, ks)
    return [p, w]


@model("lotus")
def _():
    """A lotus candle for the bath's rim, 0.55 across; the petals are tinted when it lights."""
    p = Part("Lotus")
    p.lathe("leaf", [(0, 0), (.27, .0), (.3, .03), (.1, .05), (0, .05)], 12, wave=.05, waves=4)
    for k in range(8):
        p.leaf("tint_d", .27, .15, (0, .05, 0), (64, k * 45, 0), .35)
    for k in range(7):
        p.leaf("tint", .25, .13, (0, .06, 0), (38, k * 51.4 + 20, 0), .25)
    for k in range(5):
        p.leaf("tint_l", .2, .1, (0, .07, 0), (14, k * 72 + 8, 0), .15)
    p.ball("gold", (.06, .05, .06), (0, .11, 0), seg=9, rings=5)
    return [p]


@model("suds")
def _():
    """A soft heap of bath foam 1.5 across, 0.7 high, standing on y 0: a few big round puffs, a
    couple of bubbles on top."""
    p = Part("Suds", sharp=89)
    p.puffs("white", [((0, .2, 0), (.56, .46, .56)), ((.42, .1, .2), (.36, .32, .36)), ((-.36, .12, .28), (.38, .34, .38)), ((.04, .1, -.44), (.36, .32, .36)),
                      ((-.42, .08, -.2), (.32, .28, .32))], 16, 10)
    for at, r, k in (((.2, .55, .2), .15, "white"), ((-.2, .54, .06), .12, "water_ll"), ((.3, .4, -.14), .11, "pink_l"), ((-.3, .4, .34), .1, "white")):
        p.ball(k, r, at, seg=12, rings=8)
    return [p]


@model("spout")
def _():
    """A jet of bath water: a fluted Column 1 high with white swirls round it (its y scale is how
    high it blows) and a frothy mushroom Head that rides on top of it, its origin at the neck."""
    p = Part("Column", sharp=89)
    p.lathe("water_l", [(.6, 0), (.44, .05), (.34, .16), (.29, .4), (.27, .75), (.3, 1.0)], 40, wave=.05, waves=8,
            keys=["white", "water_ll", "water_l", "water_l", "water_l"])
    for k in range(4):
        a0 = math.tau * k / 4
        p.tube("white" if k % 2 else "water_ll", [(math.sin(a0 + t * 2.6) * (.31 + .16 * (1 - t) ** 3), .03 + t * .95, math.cos(a0 + t * 2.6) * (.31 + .16 * (1 - t) ** 3)) for t in [i / 7 for i in range(8)]],
               (.05, .03), 6, 3)
    h = Part("Head", sharp=89)
    h.lathe("water_ll", [(.27, -.1), (.36, .02), (.6, .1), (.66, .02), (.7, .04), (.62, .2), (.34, .32), (0, .36)], 32, wave=.06, waves=8,
            keys=["water_l", "water_l", "water_ll", "white", "white", "water_ll", "white"])
    for k in range(7):
        a = math.tau * k / 7
        h.ball("white", .15 + .03 * (k % 2), (math.sin(a) * .54, .15, math.cos(a) * .54), seg=12, rings=8)
    for k in range(3):
        a = math.tau * k / 3 + .4
        h.ball("white", .17, (math.sin(a) * .2, .33, math.cos(a) * .2), seg=12, rings=8)
    return [p, h]


@model("no_fly_frame")
def _():
    """Two posts and a crossbar 3.75 up for the NO FLYING board (world/no_fly_sign.gd)."""
    p = Part("Frame")
    for x in (-1.75, 1.75):
        p.beam("wood_d", (x, -.3, 0), (x, 4.05, 0), .2, bevel=.035)
        p.lathe("wood_dd", [(.17, 4.04), (.17, 4.1), (0, 4.28)], 4, (x, 0, 0), (0, 45, 0))
        p.beam("wood", (x, 3.05, 0), (x * .66, 3.72, 0), .11, bevel=.02)
        for k in range(3):
            p.rock("sand_d", (.34, .24, .3), (x + (-.17, .14, .02)[k], .05, (.1, .12, -.18)[k]), seed=int(x * 10) + 31 + k, n=9)
    p.box("wood_d", (4.1, .2, .19), (0, 3.78, 0), bevel=.035)
    for x in (-.8, .8):
        p.ring("iron", .07, .02, (x, 3.67, 0), (90, 0, 0), 10, 5)
    return [p]


def _links(p, x, y0, n):
    for k in range(n):
        p.ring("iron", .062, .018, (x, y0 - .095 * k, 0), (90, 90 * (k % 2), 0), 10, 5, 1.0)


@model("no_fly_chain")
def _():
    """One chain of the NO FLYING board, hanging .4 from its top."""
    p = Part("Chain")
    _links(p, 0, -.05, 5)
    return [p]


@model("no_fly_board")
def _():
    """NO FLYING: a wing struck through, no words. 2.3 by 1.7, y 0 is the hook line; its right
    chain is on it, its left one is no_fly_chain (it snaps)."""
    p = Part("Board")
    _links(p, .8, -.05, 5)
    for x in (-.8, .8):
        p.ring("iron", .06, .02, (x, -.47, 0), (90, 0, 0), 10, 5)
    out = [(-1.05, -.85), (1.05, -.85), (1.15, -.72), (1.15, .72), (1.05, .85), (-1.05, .85), (-1.15, .72), (-1.15, -.72)]
    c = (0, -1.35, 0)
    p.plate("wood", out, .12, c, bevel=.03)
    p.plate("cream", [(x * .9, y * .87) for x, y in out], .15, c, bevel=.015)
    # A pegasus wing: a rounded shoulder, three feathers.
    wing = [(-.42, .2), (-.3, .36), (-.08, .4), (.2, .34), (.5, .3), (.46, .16), (.3, .1), (.38, .04), (.33, -.08), (.14, -.1),
            (.2, -.17), (.12, -.28), (-.08, -.26), (-.28, -.14), (-.4, .02)]
    for sg in (1, -1):
        z = .085 * sg
        w = [(x * 1.12, y * 1.12 - .04) for x, y in wing]
        p.plate("sky", w[::-1], .03, (0, -1.35, z), bevel=.008)
        p.ring("red", .6, .06, (0, -1.35, z * 1.1), (90, 0, 0), 30, 6, .5)
        p.box("red", (1.14, .12, .035), (0, -1.35, z * 1.3), (0, 0, -38 if sg > 0 else -38), bevel=.01)
    return [p]


@model("bubble")
def _():
    """A soap bubble 1 across, centred: see-through, a lick of light on its shoulder."""
    p = Part("Bubble", sharp=80)
    p.ball("glass", .5, seg=18, rings=11)
    p.ball("white", (.1, .05, .02), (-.2, .3, .33), (-38, -30, 24), 9, 5)
    p.ball("white", .032, (-.3, .16, .36), seg=7, rings=5)
    p.ball("pink_l", (.12, .035, .015), (.2, -.3, .34), (40, 28, 20), 9, 5)
    return [p]


@model("ram_boulder")
def _():
    """The boulder you ram, 1.4 across, centred: dark and near round, two veins of gold right round it,
    so you can see it roll."""
    p = Part("Boulder", sharp=26)
    p.rock("stone_dd", (1.42, 1.42, 1.42), (0, 0, 0), (12, 30, 8), 44, 44, bevel=.035)
    for rot in ((0, 0, 24), (78, 20, 0)):
        verts, faces = [], []
        n = 26
        rng = random.Random(int(rot[2]) + 3)
        for i in range(n):
            a = math.tau * i / n
            w = .05 + .035 * rng.random()
            off = .05 * math.sin(a * 3)
            for y, r in ((off - w, .655), (off - w * .4, .705), (off + w * .4, .705), (off + w, .655)):
                verts.append((math.sin(a) * r, y, math.cos(a) * r))
        for i in range(n):
            j = (i + 1) % n
            for k in range(3):
                faces.append([i * 4 + k, j * 4 + k, j * 4 + k + 1, i * 4 + k + 1])
        p.add(verts, faces, "gold" if rot[0] == 0 else "gold_l", xf(rot=rot))
    return [p]


@model("holders_boulder")
def _():
    """HOLDER'S BOULDER: a great smooth egg of a stone 2.3 high in a nest of small ones, a rope
    fence round it 1.35 out. Nopony touches it."""
    p = Part("Egg", sharp=60)
    p.lathe("stone", [(0, -.1), (.5, -.05), (.82, .3), (.94, .8), (.9, 1.3), (.72, 1.8), (.42, 2.16), (0, 2.3)], 22, wave=.025, waves=3,
            keys=["stone_d"] * 7)
    # Sun-bleached on its crown, with a wavy edge.
    p.lathe("stone", [(.735, 1.8), (.6, 2.0), (.435, 2.17), (.2, 2.28), (0, 2.32)], 22, wave=.03, waves=3)
    for a, y, s in ((10, 1.25, .13), (32, .85, .09), (-28, .7, .12), (120, 1.1, .14), (150, .6, .1), (215, 1.35, .12), (250, .8, .13), (300, 1.5, .09)):
        A = math.radians(a)
        r = .93 if y < 1.3 else .86
        p.ball("stone_dd", (s, s * .8, .03), (math.sin(A) * r, y, math.cos(A) * r), (0, a, 0), 10, 5)
    q = Part("Fence", sharp=34)
    for i in range(10):
        a = math.tau * i / 10
        q.rock("stone_d" if i % 2 else "stone", (.42, .3, .36), (math.sin(a) * .85, .06, math.cos(a) * .85), (0, i * 41, 0), i + 21, 11, "stone_l")
    m = 7
    at = [(math.sin(math.tau * i / m) * 1.35, math.cos(math.tau * i / m) * 1.35) for i in range(m)]
    for i, (x, z) in enumerate(at):
        q.tube("wood", [(x, -.15, z), (x * 1.01, .62, z * 1.01)], (.065, .055), 8, 1)
        q.ball("gold", .075, (x * 1.01, .66, z * 1.01), seg=9, rings=6)
        u, v = at[(i + 1) % m]
        q.tube("red", [(x, .54, z), ((x + u) * .5, .38, (z + v) * .5), (u, .54, v)], .032, 6, 5)
    return [p, q]


@model("earth_bank")
def _():
    """A 2.0 long bit of the low earth bank round a rock farm's field, 0.32 high, along x."""
    p = Part("Bank", sharp=60)
    n = 9
    rng = random.Random(6)
    prof = [(-.55, -.25), (-.42, .06), (-.2, .27), (.02, .32), (.22, .25), (.42, .05), (.55, -.25)]
    m = len(prof)
    verts, faces, ks = [], [], []
    for i in range(n + 1):
        u = 2 * i / n - 1
        k = 1 - .35 * abs(u) ** 3
        for z, y in prof:
            verts.append((u * 1.08, y * k * rng.uniform(.88, 1.1) if y > 0 else y, z * k))
    for i in range(n):
        for j in range(m - 1):
            a = i * m + j
            faces.append([a, a + 1, a + m + 1, a + m])
            ks.append("soil" if j in (0, m - 2) else ("leaf_l" if rng.random() < .3 else "leaf"))
    p.add(verts, faces, ks)
    for i in range(5):
        grass_tuft(p, (-.85 + i * .42, .2, rng.uniform(-.12, .16)), .3, 5, i, "leaf_l" if i % 2 else "leaf")
    return [p]


def _cairn(name, size, seed, key, top):
    def fn():
        p = Part("Stone", sharp=28)
        p.rock(key, size, (0, 0, 0), (0, seed * 31, 0), seed, 18, top, bevel=.07)
        return [p]
    BUILDERS[name] = fn


# One of Limestone's stacks, a stone at a time (they fly apart), each centred.
_cairn("cairn_a", (1.0, .52, .92), 13, "stone_d", "stone")
_cairn("cairn_b", (.76, .46, .7), 27, "lime_d", "lime_l")
_cairn("cairn_c", (.54, .4, .5), 8, "stone", "stone_l")


@model("geode")
def _():
    """The crystal on top of a stack: a spray of points 0.6 high, tinted, base at y 0."""
    p = Part("Geode", sharp=20)
    for i, (rot, r, h) in enumerate((((0, 0, 0), .12, .6), ((34, 10, 0), .085, .4), ((36, 130, 0), .09, .44), ((38, 250, 0), .08, .38), ((58, 70, 0), .06, .28), ((60, 190, 0), .06, .28))):
        p.lathe("tint", [(r * .7, -.04), (r, h * .55), (0, h)], 6, M=xf((0, .02, 0), rot), keys=["tint_d" if i % 2 else "tint", "tint_l"])
    p.rock("stone_d", (.42, .18, .4), (0, 0, 0), (0, 20, 0), 5, 12, "stone_l")
    return [p]


# --- the cutscenes' own sets (game/encounters/scenes) ---------------------------------------

def leafy(p, lumps, n, L, W, squash=.86, seed=3, floor=None, body="leaf", soft=False):
    """Heads of leaves: each lump a round heart shingled in leaf points, none where a neighbour
    covers them, none below `floor`. soft: round, broad leaves lying close, in deeper greens (for
    a close-up)."""
    rng = random.Random(seed)
    p.puffs(body, [(c, (r, r * squash, r)) for c, r in lumps], 16, 9)
    for i, (c, r) in enumerate(lumps):
        for j in range(n):
            y = 1 - 2 * (j + .5) / n
            a = j * 2.39996 + rng.uniform(-.2, .2)
            q = math.sqrt(1 - y * y)
            at = Vector(c) + Vector((math.sin(a) * q * r, y * r * squash, math.cos(a) * q * r)) * .97
            if floor is not None and at.y < floor:
                continue
            if any(k != i and Vector((at.x - d[0], (at.y - d[1]) / squash, at.z - d[2])).length < e * .93 for k, (d, e) in enumerate(lumps)):
                continue
            key = "leaf_l" if y > .25 and j % 3 else ("leaf_d" if y < -.1 else "leaf")
            tilt = math.degrees(math.acos(max(-1, min(1, y)))) + 62
            if soft:
                key = ("leaf", "leaf", "leaf_l", "leaf")[j % 4] if y > .1 else ("leaf_d", "leaf")[j % 2]
                p.leaf(key, L * rng.uniform(.85, 1.1), W, at, (tilt + 14 + rng.uniform(-6, 6), math.degrees(a) + rng.uniform(-25, 25), 0), .3, .12, rows=6)
            else:
                p.leaf(key, L * rng.uniform(.85, 1.1), W, at, (tilt, math.degrees(a), 0), .12, .2, rows=3)


@model("show_hedge")
def _():
    """The bush Fluttershy hides behind: 3.1 wide, 1.45 high, .95 deep, its foot 0.35 below the
    origin so it stands IN a slope. White blossoms on top. Its foot is set back on the -z side,
    where she stands with her tail to it."""
    p = Part("Hedge", sharp=50)
    # Built round, then pressed to its depth: she stands close on both sides of it.
    q = Part("t")
    lumps = [((-1.02, .5, 0), .62), ((0, .62, 0), .74), ((1.02, .5, 0), .62), ((-.52, 1.0, 0), .46), ((.55, 1.03, 0), .48),
             ((-1.35, .12, .1), .45), ((-.5, .1, .24), .52), ((.5, .1, .24), .52), ((1.35, .12, .1), .45)]
    leafy(q, lumps, 64, .27, .21, .9, 5, -.3, "leaf_d", True)
    p.add(q.v, q.f, [q.mats[m] for m in q.m], xf(scale=(1, 1, .7)))
    rng = random.Random(4)
    for x, y, z in ((-.62, 1.4, .1), (.3, 1.42, -.12), (.78, 1.42, .08), (-1.2, 1.02, .16), (1.3, .98, -.16), (-1.0, .75, -.42), (.9, .8, -.44), (.62, .7, .46), (-.7, .62, .45)):
        d = Vector((x * .15, y - .6, z)).normalized()
        M = aim((x, y, z), Vector((x, y, z)) + d) @ xf(rot=(0, rng.uniform(0, 72), 0))
        for k in range(5):
            p.leaf("white", .085, .075, M=M @ xf((0, .015, 0), (68, k * 72, 0)), bend=.1, fold=.1, rows=3)
        p.ball("gold", (.022, .016, .022), M @ Vector((0, .025, 0)), seg=6, rings=4)
    return [p]


@model("buck_tree")
def _():
    """The tree Applejack bucks: a slim trunk (hooves reach it at 0.16), and a Crown that shakes."""
    t = Part("Trunk", sharp=50)
    t.tube("bark", [(0, -.25, 0), (.01, .1, 0), (-.01, .9, .01), (.01, 1.6, 0), (0, 2.3, 0)], [.25, .185, .15, .145, .1], 10, 3)
    for a in (30, 150, 265):
        A = math.radians(a)
        x, z = math.sin(A), math.cos(A)
        t.tube("bark", [(x * .06, .22, z * .06), (x * .22, .03, z * .22), (x * .38, -.12, z * .38)], [.09, .075, .03], 7, 2)
        t.tube("bark", [(x * .03, 1.45, z * .03), (x * .3, 1.85, z * .3), (x * .5, 2.15, z * .5)], [.09, .07, .05], 7, 2)
    for y, a in ((.55, 200), (.95, 40), (1.25, 130)):
        A = math.radians(a)
        t.tube("bark_d", [(math.sin(A - .35) * .158, y, math.cos(A - .35) * .158), (math.sin(A) * .168, y + .025, math.cos(A) * .168), (math.sin(A + .35) * .158, y, math.cos(A + .35) * .158)], (.013, .008), 5, 2)
    c = Part("Crown", (0, 1.9, 0), sharp=50)
    lumps = [((0, 2.75, 0), .82)]
    for i in range(4):
        A = math.tau * i / 4 + .4
        lumps.append(((math.sin(A) * .72, 2.3 + .1 * (i % 2), math.cos(A) * .72), .62))
    leafy(c, lumps, 44, .36, .22)
    return [t, c]


@model("show_stage")
def _():
    """Trixie's stage, 2.6 x 1.8, its boards' top at .45: planks, a purple cloth swagged round
    it with gold trim and stars, gold knobs on the corners. Front +z."""
    p = Part("Stage")
    H = .45
    for i in range(9):
        p.box(("wood", "wood_l", "wood")[i % 3], (.28, .07, 1.8), (-1.16 + i * .29, H - .035, 0), bevel=.012)
    p.box("wood_dd", (2.5, .1, 1.7), (0, H - .11, 0), bevel=.01)
    # The cloth: folds hanging from the edge down into the grass.
    def cloth(w, M):
        n = int(w / .05)
        verts, faces, ks = [], [], []
        for i in range(n + 1):
            x = -w / 2 + w * i / n
            f = math.sin(x * 21.0)
            for y, out, amp in ((H - .06, .0, .008), (H - .2, .012, .02), (.05, .035, .034), (-.25, .04, .036)):
                verts.append((x, y, out + amp * f))
        for i in range(n):
            for k in range(3):
                a = i * 4 + k
                faces.append([a, a + 1, a + 5, a + 4])
                ks.append("violet_d" if math.sin((-w / 2 + w * (i + .5) / n) * 21.0) < -.35 else "violet")
        p.add(verts, faces, ks, M)
        # Swags along the top with a gold edge, a star at each join.
        m = max(2, round(w / .62))
        s = w / m
        for i in range(m):
            cx = -w / 2 + s * (i + .5)
            top, bot = [], []
            for k in range(9):
                t = -1 + k / 4
                top.append((cx + t * s / 2, H - .02))
                bot.append((cx + t * s / 2, H - .07 - .13 * (1 - t * t)))
            q = Part("t")
            q.plate("violet_l", bot + top[::-1], .03, (0, 0, .065), bevel=.008)
            p.add(q.v, q.f, "violet_l", M)
            p.tube("gold", [M @ Vector((x, y, .075)) for x, y in bot], .014, 6, 1)
        for i in range(m + 1):
            q = Part("t")
            q.plate("gold", star_pts(.085, .04), .03, (-w / 2 + s * i, H - .09, .095), bevel=.008)
            p.add(q.v, q.f, "gold", M)
    cloth(2.56, xf((0, 0, .87)))
    cloth(2.56, xf((0, 0, -.87), (0, 180, 0)))
    cloth(1.74, xf((1.27, 0, 0), (0, 90, 0)))
    cloth(1.74, xf((-1.27, 0, 0), (0, -90, 0)))
    for x in (-.55, .55):
        p.plate("gold_l", star_pts(.15, .07), .035, (x, .15, .955), (0, 0, 8 if x < 0 else -8), .012)
    p.plate("sky", [(math.cos(math.radians(a)) * .15, math.sin(math.radians(a)) * .15) for a in range(60, 301, 24)]
            + [(math.cos(math.radians(a)) * .12 + .055, math.sin(math.radians(a)) * .12) for a in range(290, 69, -22)], .035, (0, .15, .955), (0, 0, 20), .008)
    for x in (-1.24, 1.24):
        for z in (-.84, .84):
            p.disc("gold_d", .06, .04, (x, H, z), seg=10)
            p.ball("gold", .06, (x, H + .085, z), seg=10, rings=6)
    return [p]


@model("nap_cloud")
def _():
    """Rainbow Dash's bed: 3.3 wide, a flat-bottomed bank of round puffs with curls, a dip
    along the middle (at y .36) and a roll of fluff along the front (+x is along her)."""
    p = Part("Cloud", sharp=60)
    p.puffs("tint", [((0, -.1, 0), (1.25, .34, .62)), ((-.72, .02, 0), (.6, .44, .56)), ((.02, .06, 0), (.72, .42, .62)), ((.76, 0, .05), (.6, .42, .56)),
                     ((1.25, -.1, 0), (.42, .3, .4)), ((-1.27, -.1, 0), (.44, .31, .42)), ((-.3, .02, .46), (.5, .36, .42)), ((.38, .0, .44), (.48, .34, .4)),
                     ((-.35, .02, -.46), (.5, .36, .42)), ((.35, .04, -.44), (.5, .36, .42))], 22, 13)
    p.puffs("tint", [((-.5 + .25 * k, .44, .31), (.22 if k % 2 else .25, .17, .19)) for k in range(5)]
            + [((-.5 + .25 * k, .44, -.31), (.22 if k % 2 == 0 else .25, .17, .19)) for k in range(5)], 14, 9)
    for s in (1, -1):
        for x, y, z, r in ((-.72, .05, .6, .15), (.72, .0, .62, .13), (.05, -.08, .86, .12)):
            p.tube("tint_d", [(x + math.cos(a) * r * k, y + math.sin(a) * r * k, (z + .02 - abs(math.sin(a)) * .02) * s)
                              for a, k in ((3.3, 1.25), (2.4, 1.1), (1.5, 1.0), (.5, .85), (-.6, .7), (-1.7, .55), (-2.8, .42))], (.022, .008), 6, 3)
    return [p]


@model("party_mailbox")
def _():
    """Pinkie's mailbox, front +z: a Post, a round-topped Box striped like candy (it hops), its
    Door hinged at the bottom (it opens toward +z), a red flag."""
    o = Part("Post")
    o.box("wood", (.1, 1.2, .1), (0, .35, 0), bevel=.02)
    o.box("wood_d", (.22, .05, .3), (0, .925, 0), bevel=.015)
    o.beam("wood_d", (0, .72, .04), (0, .93, .17), .05)
    grass_tuft(o, (.08, -.02, .06), .2, 5, 2)
    grass_tuft(o, (-.09, -.02, -.02), .16, 4, 6, "leaf_l")
    p = Part("Box", (0, .95, 0))
    def arch(w, h, k=9):
        r = w / 2
        return [(-r, 0), (r, 0)] + [(math.cos(math.pi * i / k) * r, h - r + math.sin(math.pi * i / k) * r) for i in range(k + 1)]
    for i in range(5):
        p.plate("pink" if i % 2 else "pink_l", arch(.3, .33), .1, (0, .95, -.2 + i * .1), bevel=.006)
    p.plate("violet_d", arch(.25, .28), .012, (0, .97, .252), bevel=.003)
    for z in (-.25, .24):
        rim = [(x * 1.06, y * 1.03) for x, y in arch(.3, .33)]
        p.tube("gold", [(x, .95 + y, z) for x, y in rim], .014, 6, 1, close=True)
    d = Part("Door", (0, .95, .262))
    d.plate("pink", arch(.31, .335), .022, (0, .95, .272), bevel=.008)
    d.plate("gold", star_pts(.06, .028), .014, (0, 1.09, .288), bevel=.004)
    d.ball("gold", .016, (0, 1.235, .292), seg=8, rings=5)
    p.ball("gold", .022, (.165, 1.05, .05), seg=8, rings=5)
    p.box("red", (.016, .2, .025), (.17, 1.15, .05), bevel=.004)
    p.box("red", (.016, .08, .12), (.17, 1.22, .1), bevel=.006)
    return [o, p, d]


@model("music_stand")
def _():
    """A concert stand, 1.3 high, its desk (tilted back 20 degrees) facing +z: three curled
    feet, a brass collar and thumbscrew, a scrolled back."""
    p = Part("Stand")
    for a in (0, 120, 240):
        A = math.radians(a)
        x, z = math.sin(A), math.cos(A)
        p.tube("black_l", [(0, .2, 0), (x * .12, .15, z * .12), (x * .24, .03, z * .24), (x * .3, .015, z * .3), (x * .31, .045, z * .31)], (.014, .011), 6, 3)
    p.tube("black_l", [(0, .12, 0), (0, .62, 0)], .017, 8, 1)
    p.tube("black", [(0, .6, 0), (0, 1.12, -.02)], .011, 8, 1)
    p.disc("gold", .026, .05, (0, .58, 0), seg=10, bevel=.008)
    p.ball("gold", (.016, .016, .01), (.045, .605, 0), seg=8, rings=5)
    M = xf((0, 1.15, 0), (-20, 0, 0))
    q = Part("t")
    outline = [(-.27, -.18), (.27, -.18), (.27, .13), (.2, .18), (.1, .19), (0, .22), (-.1, .19), (-.2, .18), (-.27, .13)]
    q.plate("black_l", outline, .018, bevel=.006)
    q.box("black", (.54, .02, .06), (0, -.185, .03), bevel=.006)
    q.box("black", (.54, .03, .012), (0, -.172, .058), bevel=.004)
    q.tube("gold", [(x * .96, y * .94, .011) for x, y in outline], .004, 5, 1, close=True)
    q.disc("gold", .03, .04, (0, 0, -.045), (90, 0, 0), 10, .008)
    p.add(q.v, q.f, [q.mats[m] for m in q.m], M)
    return [p]


@model("heap_apple")
def _():
    """A small apple for heaps of them, .17 across, on its middle: one shared red."""
    p = Part("Apple", sharp=60)
    apple(p, (0, 0, 0), .085, "red", lod=1)
    return [p]


@model("cupcake")
def _():
    """A cupcake .17 across and .22 high on its foot: a pleated paper, a piped swirl (tinted),
    sprinkles, a cherry."""
    p = Part("Cupcake", sharp=50)
    p.lathe("paper", [(0, 0), (.056, 0), (.077, .08), (.07, .084), (0, .084)], 28, wave=.045, waves=14)
    pts, rad = [], []
    for i in range(34):
        t = i / 33
        a = t * math.tau * 3.1
        r = .058 * (1 - t) ** .8
        pts.append((math.sin(a) * r, .092 + .085 * t, math.cos(a) * r))
        rad.append(.027 - .013 * t)
    p.tube("tint", pts, rad, 8, 1)
    p.ball("tint", (.058, .04, .058), (0, .1, 0), seg=14, rings=7)
    rng = random.Random(8)
    for i in range(16):
        a, y = rng.uniform(0, math.tau), rng.uniform(.095, .14)
        r = .087 - (y - .095) * .75
        p.box(("gold", "sky", "white", "teal")[i % 4], (.014, .005, .005), (math.sin(a) * r, y, math.cos(a) * r), (0, rng.uniform(0, 180), rng.uniform(-40, 40)), .001)
    p.ball("cherry", .019, (0, .19, 0), seg=10, rings=7)
    p.tube("leaf_d", [(0, .205, 0), (.008, .225, 0), (.022, .238, 0)], .0028, 4, 2)
    return [p]


@model("snack_crate")
def _():
    """Pinkie's snack crate, .64 x .47 x .52, a checked cloth draped over its top (top at .47)."""
    p = Part("Crate")
    for z in (-.24, .24):
        for k in range(3):
            p.box("wood" if k % 2 else "wood_l", (.6, .135, .025), (0, .08 + k * .15, z), bevel=.008)
    for x in (-.295, .295):
        for k in range(3):
            p.box("wood_l" if k % 2 else "wood", (.025, .135, .46), (x, .08 + k * .15, 0), bevel=.008)
        for z in (-.245, .245):
            p.box("wood_d", (.055, .42, .055), (x, .21, z), bevel=.01)
    p.box("wood_dd", (.57, .03, .46), (0, .02, 0), bevel=.004)
    # The cloth: a grid over the top, its edges hanging in soft points.
    n, m, w, d = 14, 12, .8, .7
    verts, faces, ks = [], [], []
    for j in range(m + 1):
        for i in range(n + 1):
            x, z = -w / 2 + w * i / n, -d / 2 + d * j / m
            ox, oz = max(0, abs(x) - .325), max(0, abs(z) - .275)
            drop = ox + oz
            y = .472 - drop * 1.35 - .012 * (1 if drop else 0) * math.sin((x + z) * 30)
            verts.append((math.copysign(min(abs(x), .325 + ox * .22), x), y, math.copysign(min(abs(z), .275 + oz * .22), z)))
    for j in range(m):
        for i in range(n):
            a = j * (n + 1) + i
            faces.append([a, a + n + 1, a + n + 2, a + 1])
            ks.append(("pink", "pink_l", "white")[(i % 2) + (j % 2)])
    p.add(verts, faces, ks)
    p.add([(x, y - .008, z) for x, y, z in verts], [f[::-1] for f in faces], ks)
    return [p]


@model("pet_rock")
def _():
    """THE rock (Maud brings it to Pinkie): .24 across, on its middle. Unremarkable."""
    p = Part("Rock", sharp=30)
    p.rock("stone_dd", (.25, .18, .22), seed=12, n=22, top="stone_d", bevel=.06)
    return [p]


@model("flower_tub")
def _():
    """A half-barrel of flowers, .95 wide and 1.1 high, for either side of a door."""
    p = Part("Tub", sharp=50)
    p.staves(["wood", "wood_l", "wood"], [(.33, 0), (.4, .22), (.42, .5)], 14, .012, .07)
    for r, y in ((.365, .1), (.42, .4)):
        p.ring("iron", r, .018, (0, y, 0), seg=20, rs=5, squash=1.5)
    p.lathe("soil", [(.4, .44), (0, .49)], 14)
    rng = random.Random(21)
    leafy(p, [((0, .58, 0), .3), ((.22, .52, .1), .2), ((-.2, .53, -.1), .21), ((-.08, .52, .22), .19), ((.08, .53, -.22), .19)], 26, .2, .11, .8, 6, .46)
    heads = [(0, 1.02, 0), (.2, .93, .14), (-.2, .95, .08), (.06, .9, -.24), (-.12, .86, .27), (.33, .78, -.08), (-.34, .77, -.12), (.2, .75, .33), (-.33, .72, .2), (.17, .74, -.33)]
    for i, (x, y, z) in enumerate(heads):
        d = Vector((x * 1.1, .45, z * 1.1 + .12)).normalized()
        c = Vector((x, y, z))
        p.tube("leaf_d", [(x * .5, .55, z * .5), (x * .85, y - .12, z * .85), tuple(c - d * .01)], .009, 5, 2)
        M = aim(c, c + d) @ xf(rot=(0, rng.uniform(0, 72), 0))
        a, b = (("pink", "pink_l"), ("gold", "gold_l"), ("white", "cream"), ("violet_l", "violet"))[i % 4]
        for k in range(7):
            p.leaf(a if k % 2 else b, .1, .062, M=M @ xf((0, .008, 0), (72, k * 360 / 7, 0)), bend=.12, fold=.15, rows=3)
        p.ball("orange" if i % 4 == 1 else "gold", (.028, .02, .028), M @ Vector((0, .018, 0)), seg=8, rings=5)
    return [p]


# --- the late cart (game/world/late_cart.gd) -------------------------------------------------

@model("late_cart")
def _():
    """The Company's night cart: a plain gray-brown bed under a tied-down canvas, round lids
    showing through it. Front (shafts) +z, bed 2.4 long, 1.5 wide, floor at .8. Its four wheels
    are their own parts, so they turn (about x)."""
    p = Part("Cart", sharp=40)
    for x in (-.5, .5):
        p.box("wood_dd", (.13, .13, 2.6), (x, .69, 0), bevel=.015)
    for i in range(6):
        p.box("bark" if i % 2 else "wood_d", (.24, .06, 2.4), (-.625 + i * .25, .78, 0), bevel=.01)
    for s in (-1, 1):
        for k in range(2):
            p.box("wood_d", (.06, .17, 2.4), (.75 * s, .9 + k * .2, 0), bevel=.012)
        for z in (-1.12, -.38, .38, 1.12):
            p.box("wood_dd", (.09, .6, .09), (.79 * s, .98, z), bevel=.012)
            p.box("iron", (.11, .05, .11), (.79 * s, 1.29, z), bevel=.01)
        p.box("wood_d", (1.44, .37, .06), (0, 1.0, 1.18 * s), bevel=.012)
    for z in (-.82, .82):
        p.tube("iron", [(-.98, .46, z), (.98, .46, z)], .038, 8, 1)
        for x in (-.5, .5):
            p.box("wood_dd", (.12, .24, .16), (x, .56, z), bevel=.01)
    for x in (-.46, .46):
        p.tube("wood_d", [(x, .72, 1.2), (x * .98, .82, 2.1), (x * .9, .9, 3.1)], (.05, .036), 8, 3)
        p.ring("iron", .045, .014, (x * .91, .895, 2.95), (90, 0, 0), 10, 5)
    p.tube("wood_dd", [(-.46, .73, 1.36), (.46, .73, 1.36)], .04, 8, 1)
    # The canvas: taut over what stands under it, sagging between, its hem over the sides.
    lids = [(x, z) for z in (-.84, -.28, .28, .84) for x in (-.45, 0, .45)]
    n, m, w, d = 26, 40, 2.0, 2.86
    verts, faces, ks = [], [], []
    for j in range(m + 1):
        for i in range(n + 1):
            x, z = -w / 2 + w * i / n, -d / 2 + d * j / m
            near = min(math.hypot(x - a, z - b) for a, b in lids)
            y = 1.34 + .085 * (1 - min(1, max(0, near - .13) / .16) ** 2 * (3 - 2 * min(1, max(0, near - .13) / .16)))
            ox, oz = max(0, abs(x) - .8), max(0, abs(z) - 1.22)
            o = max(ox, oz)
            y -= o * 1.9 + (.02 * math.sin((x + z) * 16) if o > .03 else 0)
            verts.append((math.copysign(min(abs(x), .82 + ox * .3), x), y, math.copysign(min(abs(z), 1.24 + oz * .3), z)))
    for j in range(m):
        for i in range(n):
            a = j * (n + 1) + i
            faces.append([a, a + n + 1, a + n + 2, a + 1])
            ks.append("lime_d")
    p.add(verts, faces, ks)
    p.add([(x * .99, y - .012, z * .99) for x, y, z in verts], [f[::-1] for f in faces], "stone_dd")
    for z in (-.56, 0, .56):
        p.tube("straw_d", [(-.88, 1.05, z), (-.83, 1.37, z), (-.4, 1.405, z), (0, 1.4, z), (.4, 1.405, z), (.83, 1.37, z), (.88, 1.05, z)], .016, 6, 3)
    out = [p]
    for i, (x, z) in enumerate(((-.9, .82), (.9, .82), (-.9, -.82), (.9, -.82))):
        q = Part("Wheel%d" % i, (x, .46, z))
        q.ring("wood_dd", .405, .045, (x, .46, z), (0, 0, 90), 24, 6)
        q.ring("iron", .445, .02, (x, .46, z), (0, 0, 90), 24, 5, 1.6)
        q.tube("iron", [(x - .09, .46, z), (x + .09, .46, z)], .06, 10, 1)
        for k in range(8):
            a = math.tau * k / 8
            q.tube("wood_d", [(x, .46 + math.cos(a) * .05, z + math.sin(a) * .05), (x, .46 + math.cos(a) * .39, z + math.sin(a) * .39)], .024, 6, 1)
        out.append(q)
    return out


@model("color_jar")
def _():
    """A jar of somepony's color, .46 high, on its foot: glass, a cork under a waxed cloth tied
    with string, a plain label with nothing on it but a number. Swirl is what is in it."""
    p = Part("Jar", sharp=60)
    p.lathe("glass", [(0, 0), (.13, 0), (.158, .03), (.16, .24), (.14, .31), (.1, .345), (.1, .375)], 20)
    p.lathe("wood_l", [(0, .33), (.094, .33), (.1, .4), (0, .41)], 16)
    p.lathe("cream", [(.128, .345), (.112, .375), (.112, .415), (.09, .43), (0, .435)], 24, wave=.05, waves=9)
    p.ring("straw_d", .115, .01, (0, .378, 0), seg=18, rs=5)
    q = Part("t")
    q.plate("paper", round_rect(.15, .11, .015), .006, (0, .15, .163), bevel=.002)
    for k in range(3):
        q.box("black_l", (.012, .04, .004), (-.03 + k * .03, .15, .168), (0, 0, 8 * k), .001)
    p.add(q.v, q.f, [q.mats[i] for i in q.m])
    s = Part("Swirl", (0, .015, 0), sharp=80)
    s.lathe("tint", [(0, .015), (.12, .02), (.145, .045), (.146, .22), (.125, .27), (0, .28)], 20)
    for k in range(3):
        pts = []
        for i in range(12):
            t = i / 11
            a = math.tau * (k / 3 + t * .85)
            pts.append((math.sin(a) * .143, .04 + t * .2, math.cos(a) * .143))
        s.tube("tint_l", pts, [.004 + .016 * math.sin(math.pi * i / 11) for i in range(12)], 6, 1)
    return [p, s]


@model("jar_tag")
def _():
    """The home_tag on a color_jar (world/sight_press.gd her_jar): a red cord round the neck under the cloth, a
    knot, and the card hanging from it a little askew down the front. Same origin as the jar."""
    p = Part("Card", sharp=50)
    p.ring("red", .112, .0085, (0, .335, 0), seg=22, rs=6)
    p.ball("red", (.017, .014, .013), (.045, .33, .108), seg=10, rings=6)
    p.tube("red", [(.045, .33, .112), (.052, .30, .15), (.055, .272, .172)], .0065, 6, 3)
    p.tube("red", [(.045, .33, .112), (.075, .315, .125), (.085, .285, .15)], .006, 6, 3)
    q = Part("t")
    card = [(-.17, -.2), (-.13, -.235), (.13, -.235), (.17, -.2), (.17, .13), (.09, .235), (-.09, .235), (-.17, .13)]
    k = .42
    q.plate("gold", [(x * k, y * k) for x, y in card], .016, bevel=.004)
    q.plate("paper", [(x * k * .86, y * k * .88) for x, y in card], .019, bevel=.003)
    small_sun(q, (0, -.05 * k, .010), .135 * k)
    q.ring("gold_d", .014, .005, (0, .165 * k, .011), (90, 0, 0), 12, 5)
    M = Matrix.Translation(Vector((.055, .195, .176))) @ Matrix.Rotation(math.radians(-7), 4, "Z")
    p.add(q.v, q.f, [q.mats[i] for i in q.m], M)
    return [p]


# --- Trixie's vanishing cabinet (game/world/vanishing_cabinet.gd) ----------------------------

def drape(p, key, dark, x0, x1, top, foot, z, amp=.03, folds=4, waist=None):
    """A hanging curtain from x0 to x1, folds in it, both sides; waist (y, k): tied back there to k
    of its width, toward x0."""
    n, m = folds * 6, 10
    V, F, K = [], [], []
    for j in range(m + 1):
        y = top + (foot - top) * j / m
        k = 1.0
        if waist:
            t = (y - waist[0]) / ((top - waist[0]) if y > waist[0] else (waist[0] - foot) * 1.6)
            k = waist[1] + (1 - waist[1]) * min(1.0, abs(t)) ** 1.5
        for i in range(n + 1):
            u = i / n
            V.append((x0 + (x1 - x0) * u * k, y, z + amp * math.sin(u * folds * math.tau) * (.6 + .4 * j / m)))
    for j in range(m):
        for i in range(n):
            q = [j * (n + 1) + i, (j + 1) * (n + 1) + i, (j + 1) * (n + 1) + i + 1, j * (n + 1) + i + 1]
            c = dark if math.sin((i + .5) / n * folds * math.tau) < -.3 else key
            F += [q, q[::-1]]
            K += [c, c]
    # Two skins, so each side is lit as itself.
    W = V + [(x, y, zz - .004) for x, y, zz in V]
    p.add(W, [f if k % 2 == 0 else [i + len(V) for i in f] for k, f in enumerate(F)], K)


@model("magic_cabinet")
def _():
    """A stage magician's vanishing cabinet, 1.7 wide, 1.36 deep, 3.2 to the star on its crown. A
    showpiece from the front and the good side: turned posts, a swagged pelmet, a round-shouldered
    crown with a moon window, paneled doors with a night-sky glass in each, brass everywhere. It is
    a plain gray crate that somepony dressed. Front +z. Parts: Body; DoorL, DoorR (hinged, they open
    outward about y); Latch (swings about z); Star; and the painted planks nailed over the gray on
    its -x side and its back, Board0..Board7, that come off when it is hit. Under them: the sunny
    card with the heart."""
    p = Part("Body", sharp=40)
    W, D, H = .8, .62, 2.02
    # The plinth: a stage step with a brass lip, on four fat casters.
    p.box("violet_d", (1.74, .1, 1.38), (0, .115, 0), bevel=.03)
    p.box("gold", (1.8, .035, 1.44), (0, .165, 0), bevel=.014)
    p.box("night", (1.62, .05, 1.26), (0, .075, 0), bevel=.01)
    for x in (-.74, .74):
        for z in (-.56, .56):
            p.disc("iron_d", .075, .06, (x - .03, .075, z), (0, 0, -90), 14, .015)
            p.disc("gold", .04, .075, (x - .0375, .075, z), (0, 0, -90), 10, .01)
    # The gray crate: upright boards on three sides, inside and out.
    for i in range(7):
        x = -.69 + i * .23
        p.box(("lime_d", "stone_d")[i % 2], (.222, H, .06), (x, .14 + H / 2, -D), bevel=.012)
    for i in range(5):
        z = -.5 + i * .25
        p.box(("lime_d", "stone_d")[i % 2], (.06, H, .242), (-W, .14 + H / 2, z), bevel=.012)
        p.box("violet_d", (.06, H, .25), (W, .14 + H / 2, z), bevel=0)
    for y in (.3, 1.98):
        p.box("stone_dd", (.05, .1, 1.24), (-W - .045, y, 0), bevel=.012)
    # The good side: two raised panels in brass, over and under the shelf; the paint stops short.
    for y0, y1 in ((.66, 1.42), (1.9, 2.06)):
        p.box("gold", (.03, y1 - y0, 1.0), (W + .035, (y0 + y1) / 2, 0), bevel=.012)
        p.box("violet", (.04, y1 - y0 - .07, .93), (W + .037, (y0 + y1) / 2, 0), bevel=.014)
    p.plate("gold_l", star_pts(.13, .06), .02, (W + .062, 1.17, 0), (0, 90, 0), .006)
    for z, r in ((-.3, .06), (.31, .05)):
        p.plate("gold_l", star_pts(r, r * .45), .016, (W + .06, 1.0, z), (0, 90, z * 60), .004)
    for i in range(5):
        p.box("lime_d", (.066, .1 + .05 * ((i * 7) % 3), .236), (W + .002, .22, -.5 + i * .25), bevel=.01)
    # Stencilled on the crate: the sunny card with the heart (the home_tag every placed pony wears).
    card = [(-.17, -.2), (-.13, -.235), (.13, -.235), (.17, -.2), (.17, .13), (.09, .235), (-.09, .235), (-.17, .13)]
    for at, turn in (((-W - .036, 1.2, 0), -90), ((0, 1.2, -D - .036), 180)):
        p.plate("gold", [(x * 1.9, y * 1.9) for x, y in card], .012, at, (0, turn, 0), bevel=.002)
        out = (-.008, 0, 0) if turn == -90 else (0, 0, -.008)
        a2 = tuple(a + b for a, b in zip(at, out))
        p.plate("paper", [(x * 1.62, y * 1.66) for x, y in card], .012, a2, (0, turn, 0), bevel=.002)
        a3 = tuple(a + b * 2 for a, b in zip(at, out))
        p.plate("red", heart_pts(.2), .012, (a3[0], a3[1] - .07, a3[2]), (0, turn, 0), bevel=.002)
    # Inside, the night: one arch of sky within another, darker as they go, so it looks a long way in.
    p.box("night_d", (1.5, H - .02, .02), (0, .14 + H / 2, -D + .045), bevel=0)
    for sg in (-1, 1):
        p.box("night_d", (.02, H - .02, 1.18), (sg * (W - .045), .14 + H / 2, 0), bevel=0)
    p.box("night", (1.54, .02, 1.2), (0, .19, 0), bevel=0)
    p.box("night_d", (1.54, .02, 1.2), (0, 2.13, 0), bevel=0)

    def arch(w, h, foot=.2, n=12):
        return [(w, foot)] + [(w * math.cos(math.pi * i / n), h - w * .8 + w * .8 * math.sin(math.pi * i / n)) for i in range(n + 1)] + [(-w, foot)]
    for key, w, h, z, w2, h2 in (("violet_d", .75, 2.12, .1, .64, 1.98), ("night_l", .75, 2.12, -.15, .55, 1.84), ("night", .75, 2.12, -.38, .45, 1.68)):
        o, i2 = arch(w, h), arch(w2, h2)
        o = [(w, .2)] + [(max(-w, min(w, x * 1.6)), h if 0 < k < len(o) - 1 else y) for k, (x, y) in enumerate(o)][1:-1] + [(-w, .2)]
        for k in range(len(o) - 1):
            p.plate(key, [i2[k], o[k], o[k + 1], i2[k + 1]], .02, (0, 0, z), bevel=0.0)
        p.tube("gold" if z > 0 else "gold_d", [(x, y, z + .016) for x, y in i2], .011, 5, 1)
    rng = random.Random(4)
    p.plate("cream", crescent(.17, .145, .075), .02, (-.13, 1.28, -D + .07), (0, 0, 118), .005)
    for i in range(26):
        r = rng.uniform(.018, .05)
        p.plate("gold_l" if i % 3 else "white", star_pts(r, r * .42, 4 if i % 2 else 5), .01, (rng.uniform(-.4, .4), rng.uniform(.4, 1.6), -D + .062), (0, 0, rng.uniform(0, 70)), .002)
    for x, y, z, r in ((-.33, 1.5, -.3, .06), (.3, 1.25, -.28, .075), (.12, 1.62, -.08, .055), (-.46, 1.02, -.05, .06), (.44, 1.72, .02, .05)):
        p.tube("gold_d", [(x, 2.1, z), (x, y, z)], .004, 4, 1)
        p.plate("gold_l", star_pts(r, r * .45), .018, (x, y, z), (0, 0, x * 40), .005)
    # Velvet, tied back at each side just within the doors.
    for sg in (-1, 1):
        drape(p, "grape_l", "grape", sg * .73, sg * .3, 2.12, .22, .4, .028, 3, (1.0, .34))
        p.ring("gold", .085, .018, (sg * .66, 1.0, .4), (0, 0, 0), 14, 6, .7)
        p.lathe("gold_d", [(0, 0), (.03, .01), (.022, .1), (.03, .13), (0, .15)], 8, (sg * .6, .83, .45))
    # The front frame, and turned posts at its corners.
    post = [(.085, 0), (.085, .1), (.055, .14), (.07, .2), (.05, .27), (.046, .9), (.066, .96), (.066, 1.02), (.046, 1.08), (.05, 1.72), (.07, 1.79), (.055, 1.85), (.09, 1.93), (.09, 2.0)]
    keys = ["gold_d", "gold", "gold", "gold", "violet_l", "gold", "gold_l", "gold", "violet_l", "gold", "gold", "gold", "gold_d"]
    for sg in (-1, 1):
        p.box("violet_d", (.12, H, .1), (sg * .79, .14 + H / 2, D), bevel=.02)
        p.lathe("gold", post, 12, (sg * .82, .18, D + .07), keys=keys)
        for lo in (.27, 1.08):
            for k in range(2):
                p.tube("gold_l", [(sg * .82 + math.cos(k * math.pi + t * 5.6) * .049, .18 + lo + .63 * t, D + .07 + math.sin(k * math.pi + t * 5.6) * .049) for t in [i / 14 for i in range(15)]], .009, 4, 1)
    p.lathe("gold", post, 12, (.8, .18, -D - .02), keys=keys)
    # The cornice, and the crown on it: round shoulders, a moon window, two finials.
    p.box("violet_d", (1.76, .14, 1.42), (0, 2.22, 0), bevel=.03)
    p.box("gold", (1.88, .05, 1.56), (0, 2.305, 0), bevel=.018)
    p.box("gold_l", (1.8, .025, 1.48), (0, 2.34, 0), bevel=.01)
    ST = [(1.0, 0), (.95, .07), (.8, .15), (.6, .22), (.45, .32), (.36, .42), (.32, .5)]
    for i in range(len(ST) - 1):
        (k0, y0), (k1, y1) = ST[i], ST[i + 1]
        q = [(-.82, -.64), (.82, -.64), (.82, .64), (-.82, .64)]
        lo, hi = [(x * k0, 2.35 + y0, z * k0) for x, z in q], [(x * k1, 2.35 + y1, z * k1) for x, z in q]
        p.add(lo + hi, [[(c + 1) % 4, c, c + 4, (c + 1) % 4 + 4] for c in range(4)], "night_l" if i < 3 else "night")
    p.box("gold", (.6, .05, .48), (0, 2.86, 0), bevel=.016)
    for x in (-.41, .41):
        for t in (-1, 1):
            p.tube("gold", [(x * 2 * k, 2.36 + y, t * .64 * k) for k, y in ST], .018, 5, 1)
    crown = [(-.88, 0), (.88, 0), (.88, .1), (.74, .14), (.6, .2), (.5, .32), (.36, .45), (.18, .53), (0, .56), (-.18, .53), (-.36, .45), (-.5, .32), (-.6, .2), (-.74, .14), (-.88, .1)]
    p.plate("gold", crown, .07, (0, 2.33, D + .12), bevel=.022)
    p.plate("violet_d", [(x * .92, .035 + y * .86) for x, y in crown], .09, (0, 2.33, D + .12), bevel=.02)
    p.disc("gold", .2, .03, (0, 2.6, D + .155), (90, 0, 0), 24, .012)
    p.disc("night_d", .165, .02, (0, 2.6, D + .175), (90, 0, 0), 24, .004)
    p.plate("cream", crescent(.125, .1066, .0551), .02, (-.01, 2.6, D + .2), (0, 0, 118), .0035)
    p.plate("gold_l", star_pts(.05, .022), .02, (.055, 2.61, D + .2), (0, 0, 10), .004)
    for sg in (-1, 1):
        p.plate("gold_l", star_pts(.065, .03), .02, (sg * .4, 2.5, D + .17), (0, 0, sg * 12), .005)
        p.plate("gold_l", star_pts(.04, .018), .02, (sg * .62, 2.42, D + .17), (0, 0, sg * -20), .004)
        p.lathe("gold", [(.05, 0), (.07, .03), (.03, .07), (.03, .1), (.075, .16), (.08, .2), (.05, .26), (.015, .3), (.012, .36), (0, .38)], 12, (sg * .84, 2.34, D + .08),
                keys=["gold_d", "gold", "gold", "gold", "gold_l", "gold_l", "gold", "gold", "gold"])
    # The pelmet: three velvet swags with a gold hem, a tail and a tassel between.
    for i in range(3):
        cx, hw = -.52 + i * .52, .27
        for r, key in ((1.0, "gold"), (.88, "grape_l"), (.64, "grape"), (.42, "grape_l")):
            pts = [(cx - hw, 2.2), *[(cx + hw * math.cos(math.radians(a)), 2.2 + .22 * r * math.sin(math.radians(a))) for a in range(195, 346, 15)], (cx + hw, 2.2)]
            p.plate(key, pts, .03, (0, 0, D + .1 + (1 - r) * .035), bevel=.008)
    for x in (-.78, -.26, .26, .78):
        p.lathe("gold", [(0, 0), (.036, .012), (.026, .11), (.034, .14), (.03, .17), (0, .19)], 10, (x, 1.98, D + .15), keys=["gold_d", "gold", "gold_l", "gold", "gold"])
        p.ball("gold_l", .042, (x, 2.2, D + .14), seg=10, rings=6)
    # The part nopony is shown: a pipe out of the good side, and a rack for what comes down it.
    p.tube("iron", [(W, 1.78, -.1), (W + .16, 1.8, -.1), (W + .24, 1.72, -.1), (W + .24, 1.6, -.1)], .05, 9, 3)
    p.ring("steel", .062, .018, (W + .035, 1.78, -.1), (0, 0, 90), 12, 5)
    p.tube("iron", [(W + .24, 1.62, -.42), (W + .24, 1.62, .42)], .04, 9, 1)
    for z in (-.36, 0, .36):
        p.tube("iron", [(W + .24, 1.63, z), (W + .24, 1.5, z)], (.032, .045), 8, 1)
    p.box("stone_d", (.5, .05, 1.14), (W + .28, .5, 0), bevel=.012)
    for z in (-.45, .45):
        p.tube("iron", [(W + .03, .2, z), (W + .42, .47, z)], .022, 6, 1)
    out = [p]
    for sg, name in ((-1, "DoorL"), (1, "DoorR")):
        d = Part(name, (sg * .73, 0, D + .02), sharp=40)
        cx = sg * .37
        d.box("violet_d", (.715, 1.86, .05), (cx, 1.13, D + .02), bevel=.014)
        # Stiles and rails, proud, with brass between them and the panels.
        for x in (cx - .315, cx + .315):
            d.box("violet", (.085, 1.86, .03), (x, 1.13, D + .055), bevel=.01)
        for y, h in ((.25, .1), (.79, .08), (2.01, .1)):
            d.box("violet", (.56, h, .03), (cx, y, D + .055), bevel=.01)
        # The glass: an arch of night in a brass frame, a star falling through it.
        g = [(cx + x, y) for x, y in [(.225, .9), *[(.225 * math.cos(math.pi * i / 12), 1.68 + .225 * math.sin(math.pi * i / 12)) for i in range(13)], (-.225, .9)]]
        d.plate("night", g, .02, (0, 0, D + .05), bevel=0.0)
        d.plate("night_l", [(cx - .2, 1.02), (cx + .2, 1.42), (cx + .2, 1.6), (cx - .2, 1.2)], .006, (0, 0, D + .062), bevel=0.0)
        d.tube("gold", [(x, y, D + .062) for x, y in g], .023, 6, 1, close=True)
        d.plate("gold_l", star_pts(.15, .068), .03, (cx, 1.56, D + .072), (0, 0, sg * 10), .01)
        for x, y, r in ((-.11, 1.24, .05), (.1, 1.12, .038), (.03, 1.36, .03), (-.08, 1.02, .03)):
            d.plate("white" if r < .035 else "gold_l", star_pts(r, r * .44), .016, (cx + x * -sg, y, D + .07), (0, 0, x * 200), .004)
        # Below it, a panel with a diamond, tufted with a brass stud.
        d.box("grape", (.5, .4, .03), (cx, .52, D + .045), bevel=.014)
        d.tube("gold", [(cx + x * .235, .52 + y * .185, D + .064) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))], .012, 5, 1, close=True)
        d.plate("violet_l", [(cx, .37), (cx + .15, .52), (cx, .67), (cx - .15, .52)], .03, (0, 0, D + .068), bevel=.012)
        d.ball("gold", .03, (cx, .52, D + .088), seg=10, rings=6)
        # Hinges, a pull ring, and the inside of it.
        for y in (.42, 1.13, 1.86):
            d.tube("gold_d", [(sg * .725, y - .07, D + .06), (sg * .725, y + .07, D + .06)], .022, 8, 1)
        d.ring("gold", .045, .012, (sg * .06, 1.0, D + .085), (90, 0, 0), 14, 6)
        d.ball("gold_d", .02, (sg * .06, 1.045, D + .08), seg=8, rings=5)
        d.box("night_l", (.6, 1.72, .012), (cx, 1.13, D - .008), bevel=0)
        for x, y, r in ((-.15, 1.7, .06), (.14, 1.4, .045), (-.08, .95, .05), (.16, .6, .06), (-.17, .42, .035)):
            d.plate("gold_l", star_pts(r, r * .45), .012, (cx + x, y, D - .018), (0, 180, x * 100), .003)
        out.append(d)
    q = Part("Latch", (-.2, 1.08, D + .09))
    q.box("iron", (.46, .075, .035), (.03, 1.08, D + .11), bevel=.012)
    q.ball("iron_d", .05, (-.2, 1.08, D + .12), seg=10, rings=6)
    out.append(q)
    st = Part("Star", (0, 2.86, 0))
    st.lathe("gold", [(.09, 0), (.05, .04), (.03, .08), (.045, .11), (0, .14)], 12, (0, 2.86, 0))
    st.plate("gold", star_pts(.26, .125), .07, (0, 3.2, 0), bevel=.022)
    st.plate("gold_l", star_pts(.17, .08), .1, (0, 3.2, 0), bevel=.022)
    out.append(st)
    for i in range(4):
        z = -.465 + i * .31
        b = Part("Board%d" % i, (-W - .07, 1.12, z))
        b.box(("violet", "violet_d")[i % 2], (.045, 1.96, .3), (-W - .07, 1.12, z), bevel=.012)
        for y in (.24, 2.0):
            b.box("gold", (.02, .06, .3), (-W - .096, y, z), bevel=.006)
        b.plate("gold", star_pts(.1, .045), .02, (-W - .1, (1.5, .9, 1.7, 1.1)[i], z), (0, -90, 0), .006)
        for y in (.24, 2.0):
            b.ball("iron", .02, (-W - .108, y, z), seg=6, rings=4)
        out.append(b)
    for i in range(4):
        x = -.57 + i * .38
        b = Part("Board%d" % (4 + i), (x, 1.12, -D - .07))
        b.box(("violet_d", "violet")[i % 2], (.37, 1.96, .045), (x, 1.12, -D - .07), bevel=.012)
        for y in (.24, 2.0):
            b.box("gold", (.37, .06, .02), (x, y, -D - .096), bevel=.006)
        b.plate("gold", star_pts(.11, .05), .02, (x, (1.0, 1.65, .8, 1.45)[i], -D - .1), (0, 180, 0), .006)
        for y in (.24, 2.0):
            b.ball("iron", .02, (x, y, -D - .108), seg=6, rings=4)
        out.append(b)
    return out


@model("show_easel")
def _():
    """The bill outside Trixie's show, 1.45 high: her hat and stars on a purple card, on an easel.
    No words. Front +z."""
    p = Part("Easel", sharp=40)
    for s in (-1, 1):
        p.beam("wood_d", (s * .42, 0, .1), (s * .2, 1.42, -.08), .055)
    p.beam("wood_dd", (0, 0, -.5), (0, 1.3, -.1), .05)
    p.beam("wood_d", (-.4, .42, .1), (.4, .42, .1), .06)
    M = xf((0, .92, .04), (-7, 0, 0))

    def on(key, pts, z, scale=1.0, at=(0, 0), turn=0):
        q = Part("t")
        q.plate(key, pts, .02, (at[0], at[1], z), (0, 0, turn), .006, scale)
        p.add(q.v, q.f, key, M)
    on("gold", round_rect(.8, 1.0, .08), 0)
    on("violet_d", round_rect(.72, .92, .06), .012)
    on("night_l", [(-.2, -.1), (.2, -.1), (.09, .16), (.13, .33), (-.01, .22), (-.1, .1)], .026, 1.0, (0, .05))
    on("night", [(math.cos(math.radians(a)) * .3, math.sin(math.radians(a)) * .07) for a in range(0, 360, 20)], .03, 1.0, (0, -.06))
    on("gold", star_pts(.07, .032), .04, 1.0, (-.03, .06), 10)
    for x, y, r in ((-.25, .32, .06), (.26, .26, .05), (-.26, -.26, .05), (.23, -.3, .07), (0, -.32, .05)):
        on("gold_l", star_pts(r, r * .45), .026, 1.0, (x, y), x * 60)
    return [p]


# --- dragonflies, strawberry milk, the moon swing (2026-12-22) -------------------------------

@model("dragonfly")
def _():
    """Flitter's mark come alive: a fat little dragonfly 0.75 long, nose to -z, centred on her
    shoulders. WingL and WingR flap about their roots."""
    p = Part("Body", sharp=80)
    for i in range(6):
        t = i / 5
        p.ball("teal_d" if i % 2 else "teal_l", (.062 - .022 * t, .058 - .02 * t, .07), (0, .02 * math.sin(t * 3), .1 + .085 * i), seg=9, rings=6)
    p.ball("teal", (.085, .085, .11), (0, 0, 0), seg=10, rings=7)
    p.ball("teal_d", .085, (0, .015, -.14), seg=10, rings=7)
    for s in (-1, 1):
        p.ball("white", (.06, .07, .06), (s * .055, .05, -.175), seg=10, rings=7)
        p.ball("black", (.032, .042, .03), (s * .06, .055, -.212), seg=8, rings=6)
    out = [p]
    pet = [(0, .0), (.045, .07), (.085, .2), (.08, .33), (.035, .42), (-.03, .4), (-.065, .28), (-.05, .12)]
    for s, name in ((1, "WingL"), (-1, "WingR")):
        w = Part(name, (s * .03, .07, 0), sharp=60)
        for yaw, k in ((78, 1.0), (112, .86)):
            w.plate("white", pet, .018, (s * .03, .07, -.03 if k == 1.0 else .05), (90, s * yaw + 180, 0), .006, k)
            w.plate("water_ll", pet, .02, (s * .045, .072, -.03 if k == 1.0 else .05), (90, s * yaw + 180, 0), .006, k * .6)
        out.append(w)
    return out


@model("cattail")
def _():
    """A clump of cattails 1.3 high: long blades and four brown velvet heads to sit on."""
    p = Part("Cattail", sharp=60)
    for a, r, L in ((10, 6, 1.0), (95, 13, .82), (190, 8, 1.12), (285, 15, .74)):
        M = xf((0, 0, 0), (0, a, 0)) @ xf((.07, 0, 0), (0, 0, -r))
        p.lathe("leaf", [(.022, 0), (.018, L)], 6, M=M)
        p.lathe("bark", [(0, L - .02), (.05, L), (.062, L + .05), (.062, L + .2), (.045, L + .25), (0, L + .27)], 10, M=M)
        p.lathe("straw", [(.012, L + .24), (.004, L + .36), (0, L + .37)], 5, M=M)
    for k in range(9):
        p.leaf("leaf_l" if k % 3 == 0 else "leaf" if k % 3 == 1 else "leaf_d", .7 + .13 * (k % 4), .1, (0, 0, 0), (12 + 7 * (k % 4), k * 40, 0), .4)
    return [p]


@model("milk_bottle")
def _():
    """A great fat milk bottle on its side, 2.5 long down x, 0.75 round, centred: rolls about x.
    The milk inside is the tint; a cream label, a gold cap, two stubby white wings on the label."""
    p = Part("Bottle", sharp=50)
    side = (0, 0, -90)
    prof = [(0, -1.12), (.6, -1.12), (.72, -1.05), (.75, -.92), (.75, .28), (.71, .46), (.56, .66), (.36, .82), (.31, .92), (.31, 1.02)]
    p.lathe("tint", prof, 28, rot=side, keys=["tint_d", "tint_d", "tint_l"] + ["tint"] * 6)
    p.lathe("water_l", [(.31, 1.0), (.38, 1.0), (.4, 1.06), (.38, 1.12), (.31, 1.12)], 20, rot=side)
    p.lathe("gold", [(.35, 1.1), (.37, 1.14), (.37, 1.27), (.33, 1.33), (0, 1.34)], 20, rot=side, keys=["gold_d", "gold", "gold_l", "gold_l"])
    for x in (-.84, .2):
        p.lathe("water_l", [(.745, x - .045), (.775, x - .03), (.775, x + .03), (.745, x + .045)], 28, rot=side)
    # On four sides, so it shows the way it rolls.
    for k in range(4):
        a = k * 90
        M = xf((0, 0, 0), (a, 0, 0)) @ xf((-.32, 0, .755), (0, 0, 0))
        p.plate("pink_d" if k % 2 == 0 else "blue", heart_pts(.42) if k % 2 == 0 else star_pts(.26, .13), .05, M=M, bevel=.015)
        if k % 2 == 0:
            for s in (-1, 1):
                for j in range(3):
                    p.leaf("water_ll", .3 - .05 * j, .12, M=M @ xf((s * .2, .06 - .09 * j, .0), (0, 0, -s * (62 + 16 * j))), bend=0.0, rows=3)
    return [p]


@model("strawberry")
def _():
    """A big ripe strawberry 0.62 high standing on its point, gold seeds, a leafy cap."""
    p = Part("Berry", sharp=80)
    prof = [(0, 0), (.09, .02), (.17, .11), (.24, .25), (.27, .38), (.24, .48), (.13, .53), (0, .53)]
    p.lathe("red", prof, 18)
    for row, (r, y, n) in enumerate(((.145, .1, 5), (.22, .22, 7), (.262, .34, 8), (.258, .44, 8))):
        for k in range(n):
            a = math.tau * (k + .5 * (row % 2)) / n
            p.ball("gold_l", (.014, .026, .012), (math.sin(a) * r, y, math.cos(a) * r), (0, math.degrees(a), 0), seg=6, rings=4)
    for k in range(7):
        p.leaf("leaf" if k % 2 else "leaf_l", .24, .12, (0, .52, 0), (78, k * 51.4, 0), -.25)
    p.tube("leaf_d", [(0, .5, 0), (.02, .6, 0), (.06, .68, .02)], (.028, .02), 6, 2)
    return [p]


def crescent(r, inner, off, n=16):
    """An (x, y) crescent, its horns up: the disc `r`, less a disc `inner` raised by `off`."""
    y = (r * r - inner * inner + off * off) / (2 * off)
    x = math.sqrt(max(0.0, r * r - y * y))
    a0, a1 = math.atan2(y, x), math.atan2(y, -x)
    lo = [(math.cos(a0 - t * (math.tau - (a1 - a0)) / n) * r, math.sin(a0 - t * (math.tau - (a1 - a0)) / n) * r) for t in range(n + 1)]
    b0, b1 = math.atan2(y - off, -x), math.atan2(y - off, x)
    b0 = b0 - math.tau if b0 > 0 else b0
    b1 = b1 if b1 > b0 else b1 + math.tau
    hi = [(math.cos(b0 + t * (b1 - b0) / n) * inner, off + math.sin(b0 + t * (b1 - b0) / n) * inner) for t in range(1, n)]
    return lo + hi


@model("moon_swing")
def _():
    """Night Light's swing: a crescent moon 3 across, horns up, hung on two silver threads from
    y 0. The seat (the inside of the crescent) is at y -5.2; it swings toward z, a horn to each side."""
    m = Part("Moon", sharp=40)
    base = -5.2 + 1.02
    pts = [(x, y + base) for x, y in crescent(1.5, 1.32, .46)]
    m.plate("tint", pts, 1.6, bevel=.13)  # a pony is 1.5 long: at .9 her hooves hung out behind
    for x, y, r in ((-.75, -1.0, .15), (.1, -1.32 + .08, .1), (.85, -.98, .12)):
        for s in (-1, 1):
            m.disc("tint_d", r, .04, (x, y + base, s * .78), (s * 90, 0, 0), 14, .015)
    t = Part("Threads")
    for s in (-1, 1):
        a, b = (s * 1.42, base + .52, 0), (s * .08, 0, 0)
        t.tube("tint_l", [a, b], .022, 6, 1)
        for k in range(1, 5):
            q = k / 5
            t.plate("gold_l", star_pts(.11, .05), .05, (a[0] + (b[0] - a[0]) * q, a[1] + (b[1] - a[1]) * q, 0), (0, 0, 20 * k), .012)
    return [m, t]


# --- Pinkamena's tea party ("Party of One"): four guests who never blink, her table, a chair ---

def stare(p, z, y, dx=.075, r=.052, tilt=0.0, pupil=.021):
    """Two round white eyes with pinprick pupils, looking +z."""
    for s in (-1, 1):
        k = r * (1.12 if s > 0 else .94)
        p.ball("white", (k, k * 1.1, k * .5), (s * dx, y + s * tilt, z), seg=14, rings=9)
        p.ball("black", (pupil, pupil, pupil * .6), (s * dx * .93, y + s * tilt, z + k * .47), seg=10, rings=6)


def party_hat(p, at, h=.24, r=.095, rot=(0, 0, 0), a="pink", b="gold"):
    M = xf(at, rot)
    for i in range(4):
        q0, q1 = i / 4, (i + 1) / 4
        p.lathe(a if i % 2 == 0 else b, [(r * (1 - q0) + .004, h * q0), (max(r * (1 - q1), .012) + .004, h * q1)], 14, M=M)
    p.ball("white", .034, tuple(M @ Vector((0, h + .012, 0))), seg=10, rings=6)
    p.lathe("white", [(r + .002, -.012), (r + .02, 0), (r + .002, .014)], 14, M=M)


@model("guest_flour")
def _():
    """Madame le Flour: a sack of flour .72 high, slumped, tied at the neck, lipstick on."""
    p = Part("Sack", sharp=60)
    p.lathe("paper", [(0, 0), (.2, 0), (.235, .04), (.245, .16), (.225, .32), (.19, .42), (.12, .485), (.085, .51)], 24, wave=.035, waves=5)
    p.lathe("paper_d", [(.085, .51), (.075, .53), (.13, .6), (.15, .615), (.12, .6), (.03, .54)], 24, wave=.12, waves=7)
    p.ring("red_d", .088, .017, (0, .517, 0), seg=16, rs=6)
    p.plate("pink_l", round_rect(.27, .13, .03), .02, (0, .13, .236), (-3, 0, 0), .006)
    p.plate("pink_d", heart_pts(.042), .02, (0, .13, .25), (-3, 0, 0), .005)
    stare(p, .213, .335, .075, .05, .006)
    for s in (-1, 1):
        for k in range(3):
            a = math.radians(20 + 30 * k)
            x, y = s * (.075 + math.sin(a) * .05), .345 + math.cos(a) * .055
            p.tube("black", [(x, y, .222), (x + s * math.sin(a) * .035, y + .03, .235)], .0055, 5, 1)
    p.tube("red", [(-.034, .247, .236), (0, .236, .246), (.034, .247, .236)], [.008, .016, .008], 8, 2)
    p.tube("red", [(-.03, .255, .236), (-.012, .262, .243), (0, .256, .245), (.012, .262, .243), (.03, .255, .236)], .009, 8, 2)
    party_hat(p, (.05, .57, 0), rot=(0, 0, -14))
    return [p]


@model("guest_lint")
def _():
    """Sir Lintsalot, tan lint as in the show: a ball .5 across with a bow tie. Bits of what he was are still in him."""
    p = Part("Lint", sharp=70)
    c = Vector((0, .25, 0))
    p.puffs("slab_d", [(tuple(c), .2)], 18, 11)
    rng = random.Random(31)
    for i in range(120):
        y = 1 - 2 * (i + .5) / 120
        a = i * 2.39996
        r = math.sqrt(1 - y * y)
        d = Vector((math.cos(a) * r, y, math.sin(a) * r))
        if d.y < -.8 or (d.z > .72 and d.y > -.25):
            continue
        q = c + d * .185
        s = Vector((rng.uniform(-.6, .6), rng.uniform(-.6, .6), rng.uniform(-.6, .6)))
        e = q + (d + s * .8).normalized() * rng.uniform(.05, .085)
        p.tube(("sand_d", "slab_d", "slab", "straw_d")[i % 4], [tuple(q), tuple(q.lerp(e, .6) + d * .02), tuple(e)], [.026, .02, .004], 5, 1)
    p.ring("teal", .05, .007, (.15, .37, .09), (50, 30, 20), seg=12, rs=5)
    p.disc("red", .026, .012, (-.16, .15, .13), (70, -40, 0), 10, .004)
    stare(p, .185, .29, .068, .056, -.008)
    for s in (-1, 1):
        p.plate("red", [(0, 0), (s * .085, .048), (s * .085, -.048)], .03, (0, .13, .2), bevel=.01)
    p.ball("red_d", .02, (0, .13, .215), seg=10, rings=6)
    party_hat(p, (-.04, .43, 0), rot=(0, 0, 12), a="teal", b="white")
    return [p]


@model("guest_rocks")
def _():
    """Rocky: three rocks, .62 high. He has heard worse."""
    p = Part("Rocks", sharp=30)
    p.rock("stone", (.5, .27, .42), (0, .125, 0), seed=5, n=20, top="stone_l", bevel=.04)
    p.rock("stone_d", (.4, .25, .35), (.02, .335, 0), (0, 40, 4), seed=9, n=20, top="stone", bevel=.04)
    p.rock("stone", (.28, .19, .26), (-.01, .51, 0), (0, 100, -6), seed=14, n=18, top="stone_l", bevel=.03)
    stare(p, .17, .365, .068, .05, .012)
    p.tube("stone_dd", [(-.055, .272, .172), (.055, .266, .172)], .009, 6, 1)
    party_hat(p, (-.01, .585, 0), rot=(-6, 0, 8), a="grape_l", b="gold")
    return [p]


@model("guest_turnips")
def _():
    """Mr. Turnip: a pail of turnips .68 high; the one in front does the looking."""
    p = Part("Pail", sharp=45)
    p.staves(["steel", "steel"], [(.17, 0), (.225, .27)], 14, .004, .03)
    for r, y in ((.18, .03), (.228, .265)):
        p.ring("iron", r, .013, (0, y, 0), seg=20, rs=5)
    p.lathe("soil", [(.21, .22), (0, .235)], 14)
    p.tube("iron", [(-.23, .25, 0), (-.2, .4, -.16), (0, .45, -.22), (.2, .4, -.16), (.23, .25, 0)], .011, 6, 3)
    def turnip(at, r, rot=(0, 0, 0), n=4):
        M = xf(at, rot)
        p.lathe("cream", [(0, -r * 1.25), (r * .2, -r * .95), (r * .75, -r * .5), (r, 0)], 16, M=M)
        p.lathe("grape_l", [(r, 0), (r * .97, r * .3), (r * .7, r * .68), (r * .22, r * .82), (0, r * .78)], 16, M=M)
        for k in range(n):
            a = 360 * k / n + 20
            p.leaf(["leaf", "leaf_l"][k % 2], r * 1.9, r * .8, rot=(16, a, 0), bend=.25, rows=5, M=M @ xf((0, r * .72, 0)))
    turnip((0, .37, .09), .15, (6, 0, 0), 5)
    turnip((-.13, .3, -.08), .1, (-10, 0, 20))
    turnip((.13, .3, -.08), .105, (-10, 40, -20))
    stare(p, .222, .395, .06, .046, -.01)
    p.tube("grape_d", [(-.035, .318, .222), (0, .306, .23), (.035, .318, .222)], .007, 6, 2)
    party_hat(p, (.05, .47, .04), .21, .08, (8, 0, -16), "sky", "white")
    return [p]


@model("tea_table")
def _():
    """A round table 1.9 across and .56 high under a cloth to the ground: a teapot, six cups."""
    p = Part("Cloth", sharp=60)
    p.lathe("pink_l", [(.99, .015), (.95, .2), (.9, .42), (.88, .53), (.85, .555), (0, .56)], 48, wave=.03, waves=12)
    p.lathe("white", [(1.0, .012), (.985, .05), (.975, .09)], 48, wave=.03, waves=12)
    p.disc("white", .62, .008, (0, .557, 0), seg=30, bevel=.003)
    q = Part("Tea", sharp=50)
    pot = xf((.3, .565, -.28), (0, 35, 0))
    q.lathe("teal_l", [(0, 0), (.07, 0), (.12, .04), (.135, .1), (.11, .16), (.055, .185)], 18, M=pot)
    q.lathe("teal", [(.06, .185), (.045, .205), (.012, .215), (.022, .232), (0, .245)], 14, M=pot)
    q.tube("teal", [tuple(pot @ Vector(v)) for v in ((.12, .07, 0), (.18, .09, 0), (.2, .15, 0), (.235, .175, 0))], [.03, .024, .017, .015], 8, 3)
    q.tube("teal", [tuple(pot @ Vector(v)) for v in ((-.12, .14, 0), (-.2, .14, 0), (-.2, .06, 0), (-.125, .05, 0))], .013, 7, 3)
    for k in range(6):
        a = math.tau * k / 6
        x, z = math.sin(a) * .72, math.cos(a) * .72
        q.disc("white", .078, .012, (x, .558, z), seg=16, bevel=.005)
        q.lathe("teal_l" if k % 2 else "pink", [(0, .57), (.028, .57), (.048, .605), (.052, .63), (.046, .628), (0, .612)], 14, (x, 0, z))
        q.ring("white", .017, .005, (x + .06, .605, z), (90, 0, 0), seg=10, rs=5)
    return [p, q]


@model("tea_chair")
def _():
    """A little chair, seat at .34, facing +z, a heart cut in its back."""
    p = Part("Chair", sharp=40)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.tube("wood_l", [(sx * .16, .31, sz * .16), (sx * .175, .16, sz * .175), (sx * .19, 0, sz * .19)], [.026, .032, .02], 8, 2)
        p.tube("wood_l", [(sx * .16, .32, -.17), (sx * .165, .55, -.2), (sx * .15, .74, -.235)], .024, 8, 2)
        p.ball("gold", .032, (sx * .15, .76, -.237), seg=10, rings=6)
    p.plate("wood", round_rect(.44, .44, .08), .045, (0, .31, 0), (90, 0, 0), .014)
    p.puffs("pink", [((0, .335, .005), (.19, .04, .19))], 18, 9)
    p.plate("wood_l", round_rect(.31, .2, .06), .03, (0, .62, -.213), (-8, 0, 0), .01)
    p.plate("pink_d", heart_pts(.075), .016, (0, .625, -.193), (-8, 0, 0), .005)
    return [p]


# --- Fluttershy's strays (world/strays.gd) ---------------------------------------------------

@model("home_front")
def _():
    """A sweet little Ponyville cottage, 7 wide, 6.6 to the peak, that is only its front: painted
    plaster and timber toward +z, bare boards, braces and a stencil behind. The door hole is 2.1 by
    3.05: a wall that falls forward goes round two ponies stood in it. Its foot is the origin.
    Parts: Front, Door (hinged at its left), WinL and WinR (painted boards that pop out), StrutL
    and StrutR (what holds it up; pivot on the ground behind)."""
    W, H, PK = 3.5, 3.9, 6.15
    DW, DA, DH = 1.05, 2.0, 3.05
    wx0, wx1, wy0, wy1 = 1.78, 2.86, 1.3, 2.6
    p = Part("Front", sharp=40)

    def rect(key, x0, y0, x1, y1, z, d, bevel=0.0):
        p.box(key, (x1 - x0, y1 - y0, d), ((x0 + x1) / 2, (y0 + y1) / 2, z), bevel=bevel)
    for s in (-1, 1):
        a = lambda x0, x1: (x0, x1) if s > 0 else (-x1, -x0)
        for x0, x1, y0, y1 in ((wx1, W, 0, H), (wx0, wx1, 0, wy0), (wx0, wx1, wy1, H), (DW, wx0, 0, H)):
            q = a(x0, x1)
            rect("tint", q[0], y0, q[1], y1, 0, .1)
    arch = [(DW * math.cos(math.radians(t)), DA + (DH - DA) * math.sin(math.radians(t))) for t in range(0, 181, 15)]
    # Over the door, a slice at a time (no hollow polygons).
    for i in range(len(arch) - 1):
        (x0, y0), (x1, y1) = arch[i], arch[i + 1]
        if x0 - x1 > 1e-3:
            p.plate("tint", [(x1, y1), (x0, y0), (x0, H), (x1, H)], .1, bevel=0.0)
    p.plate("tint", [(-W, H), (W, H), (2.2, 4.75), (0, PK), (-2.2, 4.75)], .1, bevel=0.0)
    # Timber, proud of the plaster.
    T = "wood_dd"
    for s in (-1, 1):
        p.box(T, (.2, H, .1), (s * (W - .1), H / 2, .07), bevel=0.0)
        p.box(T, (.17, H, .1), (s * (DW + .28), H / 2, .07), bevel=0.0)
        p.box(T, (W - DW - .2, .2, .1), (s * (W + DW + .2) / 2, .1, .07), bevel=0.0)
        p.beam(T, (s * (DW + .36), 2.9, .07), (s * (W - .18), 3.72, .07), .13, .08)
        p.beam(T, (s * .12, 4.05, .07), (s * 1.75, 4.95, .07), .13, .08)
    p.box(T, (2 * W + .12, .22, .13), (0, H, .08), bevel=.025)
    p.box(T, (.16, 2.0, .1), (0, H + 1.0, .07), bevel=0.0)
    # The door's frame.
    p.tube(T, [(DW + .06, 0, .06), (DW + .06, 1.0, .06), (DW + .06, DA, .06)] + [((DW + .06) * math.cos(math.radians(t)), DA + (DH - DA + .06) * math.sin(math.radians(t)), .06) for t in range(15, 180, 15)]
           + [(-DW - .06, DA, .06), (-DW - .06, 1.0, .06), (-DW - .06, 0, .06)], .1, 8, 2)
    # Thatch along the gable, swept up at the eaves, a row of cut ends below it. Only this deep.
    line = [(-4.2, 3.62), (-3.3, 4.02), (-2.2, 4.86), (-1.1, 5.72), (0, 6.32), (1.1, 5.72), (2.2, 4.86), (3.3, 4.02), (4.2, 3.62)]
    p.tube("gold_d", [(x, y, .05) for x, y in line], [.17, .26, .3, .32, .34, .32, .3, .26, .17], 7, 2, flat=1.0)
    p.tube("straw", [(x, y + .1, .07) for x, y in line], [.15, .24, .28, .3, .32, .3, .28, .24, .15], 8, 2)
    for i in range(len(line) - 1):
        for k in range(2):
            t = (k + .5) / 2
            x, y = line[i][0] + (line[i + 1][0] - line[i][0]) * t, line[i][1] + (line[i + 1][1] - line[i][1]) * t
            p.ball("straw_d" if k % 2 else "gold_d", (.25, .16, .1), (x, y - .2, .22), seg=8, rings=4)
    # The gable's round window, painted on. The sunny card over the door.
    p.disc("sky", .4, .05, (0, 4.85, .11), (90, 0, 0), 18, 0.0)
    p.disc("pink_l", .13, .02, (-.17, 4.72, .155), (90, 0, 0), 12, 0.0)
    p.disc("pink_l", .1, .02, (.2, 4.66, .155), (90, 0, 0), 12, 0.0)
    p.ring(T, .42, .065, (0, 4.85, .15), (90, 0, 0), 22, 6)
    p.box(T, (.055, .8, .04), (0, 4.85, .17), bevel=0.0)
    p.box(T, (.8, .055, .04), (0, 4.85, .17), bevel=0.0)
    p.plate("gold", round_rect(1.0, .62, .14), .08, (0, 3.5, .17), bevel=0.0)
    p.plate("paper", round_rect(.88, .5, .1), .1, (0, 3.5, .17), bevel=0.0)
    p.plate("red", heart_pts(.36), .05, (0, 3.5, .24), bevel=0.0)
    # Shutters and window boxes.
    rng = random.Random(5)
    for s in (-1, 1):
        cx = s * (wx0 + wx1) / 2
        for t in (-1, 1):
            p.box("grape_l", (.24, wy1 - wy0 + .1, .07), (cx + t * .66, (wy0 + wy1) / 2, .1), bevel=0.0)
            p.plate("grape", heart_pts(.13, 10), .02, (cx + t * .66, 2.1, .145), bevel=0.0)
            p.box(T, (.09, wy1 - wy0 + .16, .1), (cx + t * .53, (wy0 + wy1) / 2, .06), bevel=0.0)
        for y in (wy0, wy1):
            p.box(T, (1.2, .1, .12), (cx, y, .07), bevel=0.0)
        p.box("wood_d", (1.25, .24, .26), (cx, wy0 - .2, .2), bevel=.03)
        for k in range(9):
            x = cx - .52 + .13 * k
            p.leaf("leaf" if k % 2 else "leaf_l", .3, .15, (x, wy0 - .12, .24), (30, rng.uniform(-40, 40), rng.uniform(-30, 30)), .4, rows=4)
            if k % 2 == 0:
                c = ("pink", "gold_l", "white", "pink_d", "gold_l")[k // 2]
                for j in range(5):
                    b = math.tau * j / 5
                    p.ball(c, (.045, .045, .02), (x + math.cos(b) * .055, wy0 + .06 + math.sin(b) * .055, .36), seg=6, rings=3)
                p.ball("gold", .03, (x, wy0 + .06, .375), seg=6, rings=3)
        # A painted hedge along the foot: cut out of board, like the rest.
        for k, (x, r, key) in enumerate(((1.62, .3, "leaf"), (2.05, .4, "leaf_d"), (2.5, .34, "leaf"), (2.95, .44, "leaf_d"), (3.38, .33, "leaf"))):
            p.disc(key, r, .05, (s * x, .24, .15 + .03 * (k % 2)), (90, 0, 0), 14, 0.0)
            for j in range(2):
                b = rng.uniform(.3, 2.8)
                p.disc(("pink", "white", "gold_l")[(k + j) % 3], .06, .03, (s * x + math.cos(b) * r * .55, .28 + math.sin(b) * r * .5, .2 + .03 * (k % 2)), (90, 0, 0), 7, 0.0)
    # The back: bare planks, battens, braces, and the same heart, stenciled.
    def top(x):
        x = abs(x)
        return 4.75 + (PK - 4.75) * (2.2 - x) / 2.2 if x < 2.2 else H + (4.75 - H) * (W - x) / (W - 2.2)
    n = 20
    for i in range(n):
        x0, x1 = -W + 2 * W * i / n, -W + 2 * W * (i + 1) / n
        x = (x0 + x1) / 2
        spans = [[0, top(x) - .03]]
        if abs(x) < DW:
            spans = [[DA + (DH - DA) * math.sqrt(max(0, 1 - (x / DW) ** 2)) + .02, top(x) - .03]]
        elif wx0 < abs(x) < wx1:
            spans = [[0, wy0], [wy1, top(x) - .03]]
        for y0, y1 in spans:
            p.box(("wood_l", "wood", "wood_l", "straw_d")[(i * 7) % 4], (x1 - x0 - .025, y1 - y0, .05), (x, (y0 + y1) / 2, -.075), bevel=0.0)
    for s in (-1, 1):
        p.box("wood_d", (W - DW - .25, .17, .07), (s * (W + DW + .1) / 2, .55, -.13), bevel=0.0)
        p.beam("wood_d", (s * 1.35, 2.72, -.13), (s * 3.3, 3.38, -.13), .15, .06)
        p.beam("wood_d", (s * 1.35, 1.15, -.13), (s * 3.3, .62, -.13), .15, .06)
        for y in (.55, 3.45):
            for x in (1.45, 3.2):
                p.ball("iron", (.035, .035, .02), (s * x, y, -.17), seg=6, rings=3)
    p.box("wood_d", (2 * W - .2, .18, .07), (0, 3.45, -.13), bevel=0.0)
    p.box("wood_d", (2.2, .16, .07), (0, 5.42, -.13), bevel=0.0)
    # Who built it: Sunny Acres' mark, the house with the heart, stenciled big on the bare back.
    for key, pts in (("red_d", [(-.98, .86), (-.98, .66), (0, 1.5), (.98, .66), (.98, .86), (0, 1.74)]),
                     ("red_d", [(-.74, 0), (-.6, 0), (-.6, .92), (-.74, .8)]), ("red_d", [(.6, 0), (.74, 0), (.74, .8), (.6, .92)]),
                     ("red_d", [(-.6, 0), (.6, 0), (.6, .14), (-.6, .14)])):
        p.plate(key, pts, .012, (0, 3.6, -.109), (0, 180, 0), bevel=0.0)
    p.plate("red_d", heart_pts(.66), .012, (0, 4.16, -.109), (0, 180, 0), bevel=0.0)
    # The door: arched boards, a heart cut in it, a gold knob.
    d = Part("Door", pivot=(-DW, 0, 0), sharp=40)
    d.plate("grape", [(-DW + .03, .03), (DW - .03, .03), (DW - .03, DA)] + [((DW - .03) * math.cos(math.radians(t)), DA + (DH - DA - .03) * math.sin(math.radians(t))) for t in range(15, 180, 15)] + [(-DW + .03, DA)], .07, bevel=0.0)
    for x in (-.62, -.2, .2, .62):
        h = DA + (DH - DA) * math.sqrt(1 - (x / DW) ** 2) - .08
        d.box("grape_l", (.36, h - .1, .03), (x, .1 + (h - .1) / 2, .045), bevel=0.0)
        d.box("wood_l", (.36, h - .1, .03), (x, .1 + (h - .1) / 2, -.045), bevel=0.0)
    for y in (.55, 2.0):
        d.box("gold_d", (1.3, .09, .03), (-.35, y, .07), bevel=0.0)
    d.plate("gold_l", heart_pts(.42), .03, (0, 1.62, .07), bevel=0.0)
    d.ball("gold", .08, (.78, 1.15, .11), seg=12, rings=8)
    d.ball("gold", .06, (.78, 1.15, -.09), seg=12, rings=8)
    out = [p, d]
    # The windows: glass, curtains and a pot of flowers, all paint.
    for s, nm in ((-1, "WinL"), (1, "WinR")):
        cx, cy = s * (wx0 + wx1) / 2, (wy0 + wy1) / 2
        w = Part(nm, pivot=(cx, cy, 0), sharp=40)
        w.box("wood_l", (wx1 - wx0, wy1 - wy0, .04), (cx, cy, -.03), bevel=0.0)
        w.box("sky", (wx1 - wx0 - .02, wy1 - wy0 - .02, .03), (cx, cy, 0), bevel=0.0)
        for t in (-1, 1):
            w.plate("pink_l", [(cx + t * .52, wy0 + .1), (cx + t * .52, wy1 - .02), (cx + t * .04, wy1 - .02), (cx + t * .2, wy1 - .35), (cx + t * .4, wy1 - .7)], .02, (0, 0, .025), bevel=0.0)
        w.plate("carrot_d", [(cx - .13, wy0 + .06), (cx + .13, wy0 + .06), (cx + .17, wy0 + .3), (cx - .17, wy0 + .3)], .02, (0, 0, .03), bevel=0.0)
        for j, (x, y) in enumerate(((-.16, .55), (0, .66), (.16, .53))):
            w.beam("leaf_d", (cx + x * .3, wy0 + .3, .025), (cx + x, wy0 + y, .025), .025, .01)
            for k in range(5):
                b = math.tau * k / 5
                w.disc(("red", "gold", "pink_d")[j], .05, .012, (cx + x + math.cos(b) * .055, wy0 + y + math.sin(b) * .055, .028), (90, 0, 0), 6, 0.0)
            w.disc("cream", .035, .02, (cx + x, wy0 + y, .032), (90, 0, 0), 6, 0.0)
        w.box(T, (.045, wy1 - wy0, .03), (cx, cy, .045), bevel=0.0)
        w.box(T, (wx1 - wx0, .045, .03), (cx, cy + .12, .045), bevel=0.0)
        out.append(w)
    for s, nm in ((-1, "StrutL"), (1, "StrutR")):
        q = Part(nm, pivot=(s * 2.45, 0, -2.3), sharp=40)
        q.beam("wood_d", (s * 2.45, .04, -2.3), (s * 2.45, 3.4, -.2), .15, .12)
        q.beam("wood", (s * 2.45, .07, -2.45), (s * 2.45, .07, -.22), .12, .1)
        q.beam("wood_d", (s * 2.45, .1, -1.2), (s * 2.45, 1.7, -1.22), .1, .08)
        q.rock("stone", (.55, .34, .42), (s * 2.45, .2, -2.3), seed=4 + s, n=14)
        out.append(q)
    return out


@model("tag_line")
def _():
    """A washing line, 3.4 long down x: two forked sticks, a red cord slung between them at 1.75
    sagging to 1.5. What hangs on it is hung by the game."""
    p = Part("Line", sharp=50)
    for s in (-1, 1):
        p.tube("bark", [(s * 1.72, -.1, 0), (s * 1.7, .8, .02), (s * 1.71, 1.6, 0)], [.06, .05, .045], 8, 3)
        for t in (-1, 1):
            p.tube("bark", [(s * 1.71, 1.55, 0), (s * 1.71 + t * .09, 1.72, .01), (s * 1.71 + t * .12, 1.88, .0)], [.04, .034, .02], 7, 2)
        p.rock("stone", (.3, .2, .26), (s * 1.72, .03, .05), seed=7 + s, n=12)
        p.ring("red", .062, .018, (s * 1.71, 1.6, 0), seg=10, rs=5)
    p.tube("red", [(1.71 * k / 6, 1.5 + .25 * (k / 6) ** 2, 0) for k in range(-6, 7)], .016, 6, 1)
    return [p]


# --- Octavia's recital (world/recital.gd) ----------------------------------------------------

@model("band_shell")
def _():
    """A little bandstand, 6.2 wide and 4 deep: a round deck .4 high with a step at the front, and a
    scallop shell of painted boards behind it, 3.5 to its lip. Front +z, origin on the grass under
    the middle of the deck."""
    p = Part("Shell", sharp=34)
    H = .4
    n = 24
    rim = [(3.05 * math.cos(math.tau * k / n), 1.95 * math.sin(math.tau * k / n)) for k in range(n)]
    # Deck boards, cut to the round, on a floor that is round.
    p.add([(x, H - .02, z) for x, z in rim], [list(range(n))[::-1]], "wood")
    m = 15
    for i in range(m):
        x0, x1 = -3.05 + 6.1 * i / m, -3.05 + 6.1 * (i + 1) / m
        x = max(abs(x0), abs(x1)) if (x0 + x1) else x1
        d = 1.95 * math.sqrt(max(.0, 1 - (max(abs(x0), abs(x1)) / 3.05) ** 2))
        if d < .1:
            continue
        p.box(("wood", "wood_l", "wood", "straw_d")[(i * 3) % 4], (x1 - x0 - .02, .07, 2 * d), ((x0 + x1) / 2, H - .035, 0), bevel=0.0)
    # The skirt round it, in folds, with a gold edge.
    N = 96
    verts, faces, ks = [], [], []
    for k in range(N + 1):
        a = math.tau * k / N
        w = 1 + .012 * math.sin(k * math.tau / 4)
        for y, r in ((H - .01, 1.0), (.0, 1.0), (-.25, 1.0)):
            verts.append((3.08 * r * w * math.cos(a), y, 1.98 * r * w * math.sin(a)))
    for k in range(N):
        for q in range(2):
            a = k * 3 + q
            faces.append([a, a + 3, a + 4, a + 1])
            ks.append("grape" if k % 4 < 2 else "grape_d")
    p.add(verts, faces, ks)
    p.tube("gold", [(x * 1.02, H, z * 1.02) for x, z in rim], .05, 6, 1, close=True)
    # A step.
    p.box("wood_d", (1.7, .2, .5), (0, .1, 2.15), bevel=.02)
    p.box("wood_l", (1.76, .05, .56), (0, .215, 2.15), bevel=.015)
    # The shell: eleven flutes fanned out of the back of the deck, leaning over her.
    F, V = 11, 7
    R = 3.0

    def at(u, v, bulge=0.0, back=0.0):
        a = math.pi * (-.06 + 1.12 * u)
        r = R * v * (1.0 + .05 * abs(math.sin(math.pi * u * F)))
        z = -1.35 - 1.0 * math.sin(math.pi * min(v, .86) * .62) + 1.55 * v ** 3 - bulge - back
        return (r * math.cos(a), H + .02 + max(-.02, r * math.sin(a) * 1.02), z)
    for side in (0, 1):
        for i in range(F):
            verts, faces, ks = [], [], []
            for k in range(5):
                u = (i + k / 4) / F
                b = .16 * math.sin(math.pi * k / 4)
                for q in range(V + 1):
                    v = .1 + .9 * q / V
                    verts.append(at(u, v, b * v, .09 * side))
            for k in range(4):
                for q in range(V):
                    a = k * (V + 1) + q
                    fc = [a, a + 1, a + V + 2, a + V + 1]
                    faces.append(fc if side else fc[::-1])
                    ks.append("wood_d" if side and i % 2 else "wood" if side else ("cream" if i % 2 else "pink_l"))
            p.add(verts, faces, ks)
    for i in range(F + 1):
        p.tube("gold_d", [at(i / F, .1 + .9 * q / 5, -.02) for q in range(6)], [.03, .035, .04, .045, .05, .055], 5, 1)
    lip = []
    for i in range(F):
        for k in range(4):
            u = (i + k / 4) / F
            lip.append(at(u, 1.0, .16 * math.sin(math.pi * k / 4) - .02))
    lip.append(at(1.0, 1.0))
    p.tube("gold", lip, .085, 7, 1)
    for i in range(F + 1):
        x, y, z = at(i / F, 1.0)
        p.ball("gold_l", .15, (x, y, z), seg=10, rings=7)
    p.ball("gold", (.42, .3, .2), (0, H + .16, -1.62), seg=14, rings=8)
    return [p]


@model("recital_chair")
def _():
    """A white garden chair, .58 wide, its seat .46 up and its back 1.12, a heart in the back. Front
    +z. Parts: Chair, Cushion (tint) and Bow (tint): a wide ribbon tied over the top rail, the same
    from both sides."""
    p = Part("Chair", sharp=40)
    W = "white"
    p.disc(W, .3, .05, (0, .43, 0), seg=16, bevel=.012)
    for x, z in ((-.2, .18), (.2, .18), (-.2, -.2), (.2, -.2)):
        p.tube(W, [(x, .42, z), (x * 1.12, .2, z * 1.12), (x * 1.35, 0, z * 1.35)], (.026, .02), 6, 2)
    p.ring(W, .22, .014, (0, .2, 0), seg=14, rs=5)
    p.tube(W, [(-.24, .43, -.2), (-.29, .75, -.26), (-.24, 1.02, -.31), (0, 1.12, -.335), (.24, 1.02, -.31), (.29, .75, -.26), (.24, .43, -.2)], .027, 7, 3)
    h = [(x * .34, y * .34) for x, y in heart_pts(1.0, 14)]
    p.tube(W, [(x, .76 + y, -.262 - .16 * (y + .1)) for x, y in h], .017, 5, 1, close=True)
    c = Part("Cushion", sharp=60)
    c.disc("tint", .27, .1, (0, .495, .01), seg=16, bevel=.04)
    c.ball("tint_d", .03, (0, .545, .01), seg=8, rings=4)
    b = Part("Bow", pivot=(0, 1.08, -.32), sharp=50)
    for yaw in (0, 180):
        q = Part("t")
        bow_shape(q, s=.62, z=.03)
        M = xf((0, 1.08, -.33), (0, yaw, 0))
        for f0, k0 in ((fc, q.mats[q.m[i]]) for i, fc in enumerate(q.f)):
            b.add([q.v[v] for v in f0], [list(range(len(f0)))], k0, M)
    return [p, c, b]


@model("score_page")
def _():
    """A page of her music, .52 x .7, standing, bent by the wind, printed on both sides. Centered on
    the origin, front +z."""
    p = Part("Page", sharp=60)
    WD, HT = .52, .7

    def bend(x, y, off=0.0):
        z = .05 * math.sin(y * 7.5 + x * 2.0) + .03 * math.sin(x * 9.0)
        return (x, y, z + off)
    nx, ny = 6, 9
    for side in (1, -1):
        verts = [bend(-WD / 2 + WD * i / nx, -HT / 2 + HT * j / ny, .004 * side) for i in range(nx + 1) for j in range(ny + 1)]
        faces = []
        for i in range(nx):
            for j in range(ny):
                a = i * (ny + 1) + j
                f = [a, a + ny + 1, a + ny + 2, a + 1]
                faces.append(f if side > 0 else f[::-1])
        p.add(verts, faces, "paper")

        def strip(x0, y0, x1, y1, w, key):
            k = 6 if abs(x1 - x0) > .2 else 1
            vv, ff = [], []
            for i in range(k + 1):
                x, y = x0 + (x1 - x0) * i / k, y0 + (y1 - y0) * i / k
                dx, dy = (0, w / 2) if abs(x1 - x0) > abs(y1 - y0) else (w / 2, 0)
                vv += [bend(x - dx, y - dy, .007 * side), bend(x + dx, y + dy, .007 * side)]
            for i in range(k):
                a = i * 2
                f = [a, a + 2, a + 3, a + 1]
                up = (Vector(vv[f[1]]) - Vector(vv[f[0]])).cross(Vector(vv[f[2]]) - Vector(vv[f[0]])).z
                ff.append(f if up * side > 0 else f[::-1])
            p.add(vv, ff, key)
        rng = random.Random(4)
        for row in range(3):
            y = .22 - row * .21
            for li in range(5):
                strip(-.22, y - li * .02, .22, y - li * .02, .004, "black_l")
            for k in range(7):
                x = -.17 + k * .058
                ny_ = y - .08 + .02 * rng.randint(0, 6) * .5
                r = .0155
                vv = [bend(x + r * 1.25 * math.cos(math.tau * q / 8), ny_ + r * math.sin(math.tau * q / 8), .01 * side) for q in range(8)]
                p.add(vv, [list(range(8)) if side > 0 else list(range(8))[::-1]], "black")
                strip(x + .017, ny_, x + .017, ny_ + .07, .006, "black")
    return [p]


# --- Derpy's round (world/mail_round.gd) ------------------------------------------------------

@model("mail_slot")
def _():
    """A brass letter slot for a wall: a plate .74 x .34, a dark mouth, and its Flap, hinged along
    the top, which swings in. Front +z, the wall at z 0, its middle the origin. The mouth stands out of the
    wall with a rubber roller in it, so there is something in there; over it a striped awning."""
    p = Part("Plate", sharp=50)
    p.plate("gold_d", round_rect(.78, .38, .05), .03, (0, 0, .012), bevel=.012)
    p.plate("gold", round_rect(.74, .34, .045), .03, (0, 0, .026), bevel=.012)
    p.plate("black", round_rect(.56, .15, .02), .012, (0, -.01, .038), bevel=.002)
    for k in (-1, 1):
        p.box("gold_d", (.64, .034, .12), (0, -.01 + .094 * k, .095), bevel=.012)
        p.box("gold_d", (.034, .2, .12), (.303 * k, -.01, .095), bevel=.012)
        p.tube("gold_l", [(-.3, -.01 + .094 * k, .156), (.3, -.01 + .094 * k, .156)], .011, 8, 1)
        p.tube("gold_l", [(.303 * k, -.1, .156), (.303 * k, .08, .156)], .011, 8, 1)
        for y in (-.115, .115):
            p.ball("gold_l", (.02, .02, .013), (.345 * k, y, .042), seg=10, rings=6)
    p.tube("maroon", [(-.28, -.07, .1), (.28, -.07, .1)], .02, 12, 1)
    for i in range(6):
        p.tube("gun", [(-.23 + .092 * i - .012, -.07, .1), (-.23 + .092 * i + .012, -.07, .1)], .024, 12, 1)
    n = 9
    for i in range(n):
        x0, x1 = -.45 + .9 * i / n, -.45 + .9 * (i + 1) / n
        sw = "red" if i % 2 == 0 else "cream"
        c = (x0 + x1) / 2
        p.beam(sw, (c, .365, .02), (c, .27, .24), .9 / n, .02)
        p.plate(sw, [(-.05 * math.cos(math.pi * q / 8), -.05 * math.sin(math.pi * q / 8)) for q in range(9)], .018, (c, .272, .243), bevel=.003)
    p.tube("gold_l", [(-.46, .372, .02), (.46, .372, .02)], .016, 8, 1)
    for k in (-1, 1):
        p.tube("gold_d", [(.43 * k, .2, .015), (.43 * k, .225, .14), (.43 * k, .272, .225)], .01, 6, 3)
    f = Part("Flap", (0, .066, .145), sharp=50)
    f.plate("gold", round_rect(.55, .145, .016), .014, (0, -.008, .147), bevel=.005)
    f.plate("red", heart_pts(.1), .014, (0, -.008, .155), bevel=.005)
    return [p, f]


@model("mail_sack")
def _():
    """A post sack as big as the pony who carries it, 1.0 high, slumped open with letters in the
    mouth of it, a red horseshoe on the front. Front +z, origin on the ground."""
    p = Part("Sack", sharp=70)
    p.lathe("straw", [(0, 0), (.36, .0), (.5, .08), (.56, .28), (.52, .5), (.4, .7), (.3, .8), (.34, .9), (.38, .94), (.33, .93), (.27, .82), (0, .78)], 18,
            wave=.035, waves=6, keys=["straw_d", "straw_d", "straw", "straw", "straw", "straw", "straw", "straw", "straw_d", "straw_d", "straw_d"])
    p.ring("red", .315, .03, (0, .79, 0), seg=16, rs=6)
    p.tube("red", [(.3, .79, .1), (.42, .7, .16), (.44, .58, .2)], .022, 6, 3)
    shoe = [(.13 * math.cos(a), .02 + .15 * math.sin(a), 0) for a in [math.radians(-50 + 28 * i) for i in range(11)]]
    p.tube("red", [(x, .34 + y, .565 - .5 * (x * x) - .1 * abs(y)) for x, y, _z in shoe], .03, 6, 1)
    rng = random.Random(3)
    for k in range(7):
        a = math.tau * k / 7
        r = .13 if k else 0
        M = xf((r * math.cos(a), .93 + .05 * (k % 3), r * math.sin(a)), (rng.uniform(-22, 22), rng.uniform(0, 180), rng.uniform(-25, 25)))
        p.plate("paper" if k % 2 else "white", round_rect(.36, .26, .015, 1), .016, bevel=.004, M=M)
        p.plate("red", heart_pts(.08), .024, M=M @ xf((0, .01, 0)), bevel=.004)
    return [p]


@model("street_box")
def _():
    """A letter box on a post as they stand in town, 1.35 high, front +z: Post, a round-topped teal
    Box, its Door hinged at the bottom, and the red Flag, hinged at its foot (up as built)."""
    o = Part("Post")
    o.box("wood", (.11, 1.0, .11), (0, .5, 0), bevel=.02)
    o.box("wood_d", (.26, .05, .36), (0, .985, 0), bevel=.015)
    o.beam("wood_d", (0, .75, .05), (0, .97, .2), .055)
    grass_tuft(o, (.09, -.02, .07), .22, 5, 2)
    grass_tuft(o, (-.1, -.02, -.03), .18, 4, 6, "leaf_l")

    def arch(w, h, k=9):
        r = w / 2
        return [(-r, 0), (r, 0)] + [(math.cos(math.pi * i / k) * r, h - r + math.sin(math.pi * i / k) * r) for i in range(k + 1)]
    p = Part("Box", (0, 1.01, 0))
    p.plate("teal", arch(.36, .38), .56, (0, 1.01, 0), bevel=.012)
    p.plate("night_d", arch(.29, .32), .012, (0, 1.03, .281), bevel=.002)
    for z in (-.27, .27):
        p.tube("white", [(x * 1.05, 1.005 + y * 1.03, z) for x, y in arch(.36, .38)], .016, 6, 1, close=True)
    d = Part("Door", (0, 1.01, .292))
    d.plate("teal_l", arch(.36, .385), .022, (0, 1.01, .302), bevel=.008)
    d.plate("red", heart_pts(.13), .014, (0, 1.2, .318), bevel=.004)
    d.ball("gold", .02, (0, 1.345, .322), seg=8, rings=5)
    f = Part("Flag", (.2, 1.14, .06))
    f.ball("gold", .028, (.2, 1.14, .06), seg=8, rings=5)
    f.box("red", (.02, .3, .03), (.2, 1.29, .06), bevel=.004)
    f.box("red", (.02, .11, .17), (.2, 1.39, .125), bevel=.008)
    return [o, p, d, f]


def pony_splat():
    """A pony flat against a wall, legs and wings out, as (x, y) outlines round her middle."""
    def oval(cx, cy, rx, ry, turn=0.0, n=14):
        t = math.radians(turn)
        return [(cx + rx * math.cos(a) * math.cos(t) - ry * math.sin(a) * math.sin(t), cy + rx * math.cos(a) * math.sin(t) + ry * math.sin(a) * math.cos(t))
                for a in [math.tau * i / n for i in range(n)]]
    out = [oval(0, -.1, .25, .32), oval(0, .34, .27, .25)]
    for s in (-1, 1):
        out += [oval(.19 * s, .6, .065, .15, -22 * s, 10), oval(.33 * s, .02, .24, .085, 32 * s), oval(.28 * s, -.42, .22, .09, -52 * s)]
        for k, (L, a) in enumerate(((.33, 38), (.3, 18), (.24, -2))):
            c, d = math.cos(math.radians(a)), math.sin(math.radians(a))
            out.append(oval((.2 + L * c) * s, .08 + L * d, L, .075, a * s, 14))
    out.append(oval(.12, .57, .17, .1, 30))
    out.append(oval(-.13, -.5, .09, .22, -25))
    return out


@model("derpy_dent")
def _():
    """The mark a pegasus leaves in plaster, 1.3 x 1.4: a cracked white rim and the lath-dark
    inside. Front +z, the wall at z 0, her middle the origin."""
    p = Part("Dent", sharp=50)
    shapes = pony_splat()
    for i, o in enumerate(shapes):
        cx, cy = sum(x for x, y in o) / len(o), sum(y for x, y in o) / len(o)
        big = [(x + .035 * (x - cx) / max(.01, math.hypot(x - cx, y - cy)), y + .035 * (y - cy) / max(.01, math.hypot(x - cx, y - cy))) for x, y in o]
        p.plate("white", big, .02, (0, 0, .006 + .0004 * i), bevel=.004)
        p.plate("stone_d", o, .02, (0, 0, .013 + .0004 * i), bevel=0.0)
    rng = random.Random(8)
    for k in range(9):
        a = math.tau * k / 9 + rng.uniform(-.2, .2)
        r, q, pts = .52, a, []
        for j in range(4):
            pts.append((r * math.cos(q), r * math.sin(q) * .95, .012))
            r += rng.uniform(.06, .11)
            q += rng.uniform(-.14, .14)
        p.tube("stone_d", pts, (.014, .003), 5, 1)
    return [p]


@model("derpy_bump")
def _():
    """The same pony from the other side of the wall: the plaster (tint) pushed out toward +z in the
    shape of her, cracked round the edge."""
    p = Part("Bump", sharp=60)
    for i, o in enumerate(pony_splat()):
        cx, cy = sum(x for x, y in o) / len(o), sum(y for x, y in o) / len(o)
        verts, faces = [], []
        n = len(o)
        H = (.17, .2)[i] if i < 2 else .075
        for j, (f, h) in enumerate(((1.0, 0.0), (.93, .4), (.74, .75), (.42, .96))):
            verts += [(cx + (x - cx) * f, cy + (y - cy) * f, H * h) for x, y in o]
        verts.append((cx, cy, H))
        for j in range(3):
            for k in range(n):
                a, b = j * n + k, j * n + (k + 1) % n
                faces.append([a, b, b + n, a + n])
        for k in range(n):
            faces.append([3 * n + k, 3 * n + (k + 1) % n, 4 * n])
        p.add(verts, faces, "tint")
    rng = random.Random(5)
    for k in range(11):
        a = math.tau * k / 11 + rng.uniform(-.2, .2)
        r, q, pts = .5, a, []
        for j in range(4):
            pts.append((r * math.cos(q), r * math.sin(q) * .95, .01))
            r += rng.uniform(.06, .1)
            q += rng.uniform(-.14, .14)
        p.tube("stone_d", pts, (.014, .003), 5, 1)
    return [p]


@model("muffin")
def _():
    """A blueberry muffin, .2 high, one bite gone."""
    p = Part("Muffin", sharp=60)
    p.lathe("pink", [(0, 0), (.065, 0), (.09, .1), (.075, .1), (0, .09)], 14, wave=.06, waves=14)
    p.ball("crust", (.115, .07, .115), (0, .125, 0), seg=14, rings=8)
    p.ball("crust_l", (.05, .045, .035), (.045, .15, .085), seg=9, rings=5)
    for x, y, z in ((.03, .19, 0), (-.05, .18, .03), (-.02, .175, -.06), (.07, .165, -.03), (-.08, .15, -.03), (-.03, .16, .085)):
        p.ball("night", .017, (x, y, z), seg=7, rings=4)
    return [p]


# --- Spike's hiccups (world/spike_hoard.gd) ----------------------------------------------------

@model("stove_pipe")
def _():
    """Sunny Acres' stove pipe, 5.4 high: a brick foot that goes down into the thatch, a crooked tin
    pipe with a patch on it, and a tin hat. Smoke comes out at (.42, 5.0, 0)."""
    b = Part("Foot", sharp=40)
    b.box("stone_d", (1.1, 2.4, 1.1), (0, 1.2, 0), bevel=.05)
    for r in range(6):
        for k in range(4):
            a = math.pi / 2 * k
            for j in (-1, 0, 1):
                x = j * .36 + (.18 if r % 2 else 0)
                if abs(x) > .45:
                    continue
                b.box("cherry" if (r + j + k) % 3 else "red_d", (.32, .3, .1), (x * math.cos(a) + .54 * math.sin(a), .55 + r * .34, -x * math.sin(a) + .54 * math.cos(a)), rot=(0, math.degrees(a), 0), bevel=.03)
    b.box("stone_l", (1.34, .2, 1.34), (0, 2.5, 0), bevel=.05)
    p = Part("Pipe", sharp=50)
    p.tube("iron", [(0, 2.5, 0), (0, 3.25, 0), (.1, 3.6, 0), (.36, 3.95, 0), (.42, 4.3, 0), (.42, 4.75, 0)], .27, 12, 3)
    for y, x in ((2.72, 0), (3.2, 0), (4.3, .41), (4.72, .42)):
        p.ring("iron_d", .28, .045, (x, y, 0), seg=14, rs=5)
    p.box("steel", (.3, .34, .03), (-.02, 2.98, .272), rot=(0, 0, 9), bevel=.012)
    for x, y in ((-.13, 2.86), (.1, 2.85), (-.13, 3.1), (.1, 3.11)):
        p.ball("iron_d", .022, (x, y, .292), seg=6, rings=4)
    for k in range(3):
        a = math.tau * k / 3
        p.tube("iron_d", [(.42 + .24 * math.cos(a), 4.7, .24 * math.sin(a)), (.42 + .26 * math.cos(a), 5.12, .26 * math.sin(a))], .025, 5, 1)
    p.lathe("iron_d", [(0, 5.36), (.2, 5.27), (.5, 5.08), (.48, 5.05), (.18, 5.18), (0, 5.22)], 14, at=(.42, 0, 0))
    return [b, p]


@model("show_stand")
def _():
    """The Pony Show's winners' stand (ranch.gd _stand_show_stand; it was three bare boxes): three
    planked steps under one white lip, a medal on each with its stars, bunting along the foot, two
    turned posts for the banner. A cup waits on the first step. 3.6 wide, the front toward +z."""
    p = Part("stand")
    steps = [(0.0, .85, "gold", "gold_d", "gold_l", 1), (-1.15, .58, "steel", "stone", "white", 2),
             (1.15, .40, "orange_d", "crust_d", "orange", 3)]
    for x, h, k, kd, kl, stars in steps:
        p.box("wood_d", (1.06, h - .06, .92), (x, (h - .06) / 2, 0), bevel=.03)
        for i in range(4):
            p.box(("wood", "wood_l")[i % 2], (.24, h - .1, .05), (x - .39 + .26 * i, (h - .1) / 2 + .02, .47), bevel=.015)
        for sx in (-1, 1):
            p.box("wood_l", (.07, h - .04, .98), (x + sx * .52, (h - .04) / 2, .01), bevel=.02)
        p.box("cream", (1.18, .09, 1.08), (x, h - .045, .01), bevel=.035, seg=2)
        p.box("red", (.86, .025, .84), (x, h + .008, .0), bevel=.012)
        r = min(.2, h * .33)
        y = (h - .08) / 2 + .02
        for sx in (-1, 1):
            p.plate("red" if sx < 0 else "red_d", [(-.05, 0), (.05, 0), (.06, -r * 1.35), (0, -r * 1.1), (-.06, -r * 1.35)], .02,
                    (x + sx * .06, y - .04, .505), (0, 0, sx * 14), bevel=.006)
        p.disc(kd, r, .045, (x, y, .5), (90, 0, 0), seg=20, bevel=.015)
        p.disc(k, r * .84, .03, (x, y, .535), (90, 0, 0), seg=20, bevel=.01)
        for i in range(stars):
            q = (i - (stars - 1) / 2) * r * .5
            p.plate(kl, star_pts(r * (.5, .3, .25)[stars - 1], r * (.22, .13, .11)[stars - 1]), .025, (x + q, y, .572), bevel=.006)
    # Bunting along the foot.
    cols = ["pink", "gold", "teal", "violet_l", "white"]
    for i in range(13):
        x = -1.68 + i * .28
        p.plate(cols[i % 5], [(-.12, .0), (.12, .0), (0, -.17)], .018, (x, .2 - .02 * (i % 2), .56), (8, 0, 0), bevel=.005)
    p.tube("red_d", [(-1.84, .21, .55), (-.9, .19, .57), (0, .2, .57), (.9, .19, .57), (1.84, .21, .55)], .014, seg=5)
    # The posts the banner hangs between.
    for sx in (-1, 1):
        p.lathe("wood", [(.16, 0), (.16, .16), (.1, .24), (.075, .5), (.09, 1.2), (.07, 2.7), (.11, 2.84), (.11, 2.92), (.0, 2.94)],
                12, (sx * 1.78, 0, -.75))
        p.ring("gold", .095, .03, (sx * 1.78, 2.8, -.75), seg=14)
        p.ball("gold", .13, (sx * 1.78, 3.04, -.75), seg=12, rings=8)
    # The cup.
    c = (0.0, .87, -.22)
    p.disc("black_l", .13, .1, c, seg=14, bevel=.02)
    p.lathe("gold", [(.09, 0), (.08, .03), (.03, .08), (.03, .15), (.08, .2), (.16, .3), (.18, .44), (.19, .46), (.16, .45), (.0, .3)],
            16, (c[0], c[1] + .1, c[2]))
    for sx in (-1, 1):
        p.tube("gold_d", [(sx * .15, c[1] + .5, c[2]), (sx * .28, c[1] + .5, c[2]), (sx * .27, c[1] + .36, c[2]), (sx * .1, c[1] + .32, c[2])],
               .02, seg=6)
    return [p]


@model("cord_loop")
def _():
    """The far end of the line out of Spike: a loop knotted in the cord, just wide enough for a hoof,
    lying flat, .5 long down -z from the knot at the origin, black and frayed at the tip."""
    p = Part("Loop", sharp=60)
    pts = [(.17 * math.sin(math.tau * i / 16), .03, -.24 + .21 * math.cos(math.tau * i / 16)) for i in range(17)]
    p.tube("red", pts, .026, 7, 2)
    p.ball("red_d", (.055, .045, .05), (0, .035, 0), seg=9, rings=6)
    p.tube("red", [(0, .035, 0), (.09, .04, .02), (.16, .025, .09)], .026, 7, 2)
    p.tube("black", [(.15, .028, .075), (.19, .025, .13)], (.03, .02), 7, 1)
    for k in range(4):
        p.tube("black", [(.185, .025, .125), (.19 + .03 * math.cos(k * 1.4), .03 + .012 * k, .17 + .01 * k)], .008, 4, 1)
    return [p]


# The areas' own models, one file each.
for extra in ("props_everfree.py", "props_factory.py", "props_sight.py", "props_heist.py", "props_show.py", "props_tune.py", "props_apple.py", "props_twitch.py", "props_caves.py", "props_rope.py", "props_kept.py", "props_cloud.py", "props_beach.py", "props_maud.py", "props_octavia.py", "props_odd.py", "props_improve.py", "props_station.py", "props_gala.py", "props_pump.py", "props_ursa.py", "props_swarm.py", "props_rainboom.py", "props_wind.py", "props_cider.py", "props_pinkies.py", "props_road.py", "props_zero.py", "props_crusade.py", "props_camp.py", "props_tag.py", "props_late.py", "props_finds.py", "props_buck.py", "props_dogs.py", "props_post.py", "props_pies.py", "props_mane.py", "props_gorge.py", "props_vegas.py", "props_fun.py", "props_fun2.py", "props_fun3.py", "props_valley.py", "props_zap.py", "props_boat.py", "props_wild.py", "props_herd.py", "props_slumber.py", "props_duel.py", "props_dragon.py", "props_smash.py", "props_areas.py"):
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), extra)
    exec(compile(open(path).read(), path, "exec"))



# --- the games' second halves (2026-12-22, round three) -----------------------------------

@model("trick_tail")
def _():
    """A pony's tail and nothing else, hanging out of the back of a hat: 1.0 long, its root at the
    origin, falling along +z and down."""
    p = Part("Tail", sharp=70)
    for x, r, k, drop in ((0, .17, "tint", 0), (-.09, .11, "tint_l", .05), (.1, .12, "tint_d", -.04)):
        p.tube(k, [(x * .3, 0, -.05), (x, .1, .2), (x * 1.5, -.02 - drop, .48), (x * 1.3, -.26 - drop, .68), (x * 1.6, -.4 - drop, .8), (x * 2.2, -.36 - drop, .98)],
               [r * .55, r * .9, r, r * .85, r * .5, .01], 8, 3, .75)
    return [p]


@model("party_cannon")
def _():
    """Pinkie's party cannon, 1.5 high to the lip. "Barrel" turns about its trunnions at (0, .75, 0)
    and points along +z; "Carriage" stands on two wheels."""
    c = Part("Carriage")
    for sg in (-1, 1):
        q = Part("t")
        cart_wheel(q, (0, 0, 0), .5, .1, "pink_d", "gold", 8)
        c.add(q.v, q.f, [q.mats[m] for m in q.m], xf((.62 * sg, .5, 0), (0, 90, 0)))
        c.beam("violet", (.4 * sg, .74, .1), (.34 * sg, .16, -1.15), .14, .2, .03)
    c.tube("violet_d", [(-.62, .5, 0), (.62, .5, 0)], .07, 8, 1)
    c.box("violet_d", (.8, .12, .2), (0, .2, -1.1), bevel=.03)
    b = Part("Barrel", pivot=(0, .75, 0), sharp=50)
    M = xf((0, .75, 0), (90, 0, 0))
    b.lathe("blue", [(0, -.72), (.2, -.68), (.36, -.52), (.42, -.2), (.4, .3), (.4, .7), (.5, 1.0), (.55, 1.06), (.47, 1.06), (.36, .8), (.34, .1), (0, .08)], 18, M=M,
            keys=["blue", "blue", "sky", "blue", "sky", "blue", "gold", "gold_l", "blue_d", "black", "black"])
    for y, r in ((-.2, .43), (.32, .415), (.7, .415)):
        b.lathe("pink", [(r - .02, y - .05), (r + .025, y - .045), (r + .025, y + .045), (r - .02, y + .05)], 18, M=M)
    b.ball("gold", .11, (0, .75, -.8), seg=9, rings=6)
    for k in range(5):
        a = math.tau * k / 5
        b.ball(["pink", "gold_l", "pink_l", "teal", "gold_l"][k], (.06, .06, .06), (math.sin(a) * .42, .75 + math.cos(a) * .42, .52), seg=8, rings=5)
    return [c, b]


@model("tug_vine")
def _():
    """A carrot top pulled long: a plaited green stalk 1 m along +z from the origin, for a game to
    stretch between the ground and your teeth; "Tuft" is the leaves at your end."""
    p = Part("Vine")
    for k in range(3):
        a = math.tau * k / 3
        p.tube("leaf_d" if k == 0 else ("leaf" if k == 1 else "leaf_l"),
               [(.05 * math.sin(a + t * 6.28 / 4), .05 * math.cos(a + t * 6.28 / 4), t / 8) for t in range(9)], .042, 6, 2)
    return [p]


@model("hen_brow")
def _():
    """One cross black eyebrow, .2 wide, thick end out at +x, for a hen in a temper."""
    p = Part("Brow")
    p.plate("black", [(-.1, -.02), (.1, .0), (.11, .06), (.02, .035), (-.1, .012)], .05, bevel=.012)
    return [p]


# --- run ----------------------------------------------------------------------------------

def main():
    only = [s for s in args.only.split(",") if s]
    os.makedirs(args.out, exist_ok=True)
    write_palette(os.path.join(args.out, "palette.png"))
    total = 0
    for name, fn in BUILDERS.items():
        if only and name not in only:
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        obs = [commit(p) for p in fn()]
        tris = sum(sum(len(f.vertices) - 2 for f in o.data.polygons) for o in obs)
        bpy.ops.export_scene.gltf(filepath=os.path.join(args.out, name + ".glb"), export_format="GLB", export_apply=True,
                                  export_yup=True, export_materials="EXPORT", export_texcoords=True, export_animations=False)
        total += 1
        print("BUILT %s tris=%d mats=%d parts=%d" % (name, tris, len({m.name for o in obs for m in o.data.materials}), len(obs)))
    print("BUILD_GAME_PROPS_DONE %d" % total)


main()
