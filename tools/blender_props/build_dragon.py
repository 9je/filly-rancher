"""THE DRAGON OF "DRAGONSHY" (docs/SHOW_MOMENTS.md 17; game/world/dragon.gd). As long as a street.

    nice -n 19 tools/bin/blender/blender -b -P tools/blender_props/build_dragon.py [-- look DIR]

HIS LOOKS ARE THE SHOW'S (mlp.fandom.com/wiki/Dragonshy/Gallery, pictures 326 to 420, looked at 2026-12-31, for looking only):
  one brick red all over, the line round him a darker red; a cream gold belly from his chin to under his tail, thin lines across it;
  a long flat snout with a hump at the nostrils and a beak that hooks down over the lower jaw; from the front it is narrow in the
  middle and wide at the nose; little squiggles for wrinkles over it. Salmon pink: a heavy ridge over each eye, cut in four, its outer
  end round and high; long thorns from the crown of his head down all of his back, the longest first, webbed at the root. Pale yellow eyes with
  an orange half and a slit in it. Fins of cream gold with red ribs where ears would be. White teeth, one row, crooked; a wine
  dark mouth, a pink tongue. Thin arms, big soft haunches, four fingers, the claws the same red. Wings red, gold inside.
  His eye is as high as a pony.

GODOT'S AXES: x right, y up, HIS FRONT TOWARD +z, metres. HE IS LAID OUT STRAIGHT, his back a line along z at y 0, the back of his skull at z 0:
the game bends that line (dragon.gd spine()), and every bone is its own, with no parent. Colors: swatches of the props' palette.png, one material.
"""
import math
import os
import random
import sys
import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "game", "assets", "models", "dragon", "dragon.glb")
src = open(os.path.join(ROOT, "tools", "blender_props", "build_game_props.py")).read()
ns = {}
exec(src[src.index("PAL = {"):src.index("BUILDERS = {}")], ns)
PAL = ns["PAL"]
KEYS = list(PAL)
RED, DARK, PINK, GOLD, LINE = "mesa_d", "red_d", "rose", "crust_l", "crust"
bpy.ops.wm.read_factory_settings(use_empty=True)


def B(p):
    return Vector((p[0], -p[2], p[1]))


def uv_of(key):
    i = KEYS.index(key)
    return ((i % 16 + 0.5) / 16, 1.0 - (i // 16 + 0.5) / 8)


# --- the bones: name -> where ----------------------------------------------------------------------------------------
TAIL = [-32.0 + 1.875 * i for i in range(8)]           # Tail0 (tip) .. Tail7
TORSO = [-17.0, -14.8, -12.6, -10.4]
NECK = [-8.4, -7.2, -6.0, -4.8, -3.6, -2.4, -1.2]
LINE_Z = TAIL + TORSO + NECK + [0.0]
SPINE = ["Tail%d" % i for i in range(8)] + ["Back%d" % i for i in range(4)] + ["Neck%d" % i for i in range(7)] + ["Head"]
BONES = {n: (0, 0, z) for n, z in zip(SPINE, LINE_Z)}
EYE = Vector((0.74, 0.44, 1.92))
EYE_R = 0.66
OUTWARD = Vector((0.66, 0.10, 0.74)).normalized()
BONES["Jaw"] = (0, -0.52, 0.75)
# (They go up into the gum when his mouth is shut: at rest you see none.)
BONES["TeethU"] = (0, 0, 3.0)
BONES["TeethD"] = (0, -0.6, 3.0)
for s, n in ((-1, "R"), (1, "L")):
    BONES["Eye" + n] = BONES["Lid" + n] = BONES["Low" + n] = (EYE.x * s, EYE.y, EYE.z)
    BONES["Brow" + n] = (0.8 * s, 1.0, 1.9)
    BONES["Ear" + n] = (1.05 * s, -0.05, 0.35)
    BONES["ArmA" + n] = (1.35 * s, -0.7, -9.6)
    BONES["ArmB" + n] = (3.0 * s, -3.1, -9.9)
    BONES["Hand" + n] = (3.2 * s, -5.6, -8.6)
    BONES["Grip" + n] = (3.2 * s, -6.2, -8.1)
    BONES["LegA" + n] = (1.7 * s, -0.7, -15.6)
    BONES["LegB" + n] = (3.0 * s, -3.4, -13.6)
    BONES["Foot" + n] = (2.9 * s, -5.6, -15.4)
    BONES["WingA" + n] = (0.8 * s, 1.35, -11.0)
    BONES["WingB" + n] = (4.4 * s, 3.4, -12.2)
    for k in range(3):
        BONES["Fin%d%s" % (k, n)] = (9.4 * s, 4.6, -11.4)

verts, faces, keys, weights, sharp = [], [], [], [], []


def add(vs, fs, key, w):
    """w: a bone's name, a dict of weights for all, or a function of the point."""
    b = len(verts)
    for v in vs:
        v = Vector(v)
        verts.append(v)
        weights.append({w: 1.0} if isinstance(w, str) else (w if isinstance(w, dict) else w(v)))
    for i, f in enumerate(fs):
        faces.append([b + k for k in f])
        keys.append(key if isinstance(key, str) else key[i])


def along(v):
    z = v.z
    if z >= 0:
        return {"Head": 1.0}
    for i in range(len(LINE_Z) - 1):
        if z <= LINE_Z[i + 1]:
            k = min(max((z - LINE_Z[i]) / (LINE_Z[i + 1] - LINE_Z[i]), 0), 1)
            return {SPINE[i]: 1 - k, SPINE[i + 1]: k}
    return {"Head": 1.0}


def smooth(table, z):
    """A value between rows (z, a, b, ..) with soft corners."""
    n = len(table)
    if z <= table[0][0]:
        return table[0][1:]
    if z >= table[-1][0]:
        return table[-1][1:]
    for i in range(n - 1):
        if z <= table[i + 1][0]:
            t = (z - table[i][0]) / (table[i + 1][0] - table[i][0])
            p0, p1, p2, p3 = table[max(i - 1, 0)], table[i], table[i + 1], table[min(i + 2, n - 1)]
            h = p2[0] - p1[0]
            out = []
            for k in range(1, len(p1)):
                m1 = (p2[k] - p0[k]) / max(p2[0] - p0[0], 1e-6) * h
                m2 = (p3[k] - p1[k]) / max(p3[0] - p1[0], 1e-6) * h
                out.append((2 * t ** 3 - 3 * t * t + 1) * p1[k] + (t ** 3 - 2 * t * t + t) * m1 + (3 * t * t - 2 * t ** 3) * p2[k] + (t ** 3 - t * t) * m2)
            return out


def loft(zs, ring, key, w, close=(True, True)):
    """ring(z) -> points; key(j, i) -> its color."""
    vs = []
    for z in zs:
        vs += ring(z)
    m = len(vs) // len(zs)
    fs, ks = [], []
    for j in range(len(zs) - 1):
        for i in range(m):
            k = (i + 1) % m
            fs.append((j * m + i, j * m + k, (j + 1) * m + k, (j + 1) * m + i))
            ks.append(key(j, i) if callable(key) else key)
    if close[0]:
        fs.append(tuple(range(m))[::-1])
        ks.append(ks[0])
    if close[1]:
        fs.append(tuple((len(zs) - 1) * m + i for i in range(m)))
        ks.append(ks[-1])
    add(vs, fs, ks, w)


def tube(key, pts, r, w, seg=8, steps=4, flat=1.0, up=(0, 1, 0)):
    """A bar through pts, r a list a point; flat: how thick it is the other way."""
    P = [Vector(p) for p in pts]
    n = len(P)
    Q, R = [], []
    for i in range(n - 1):
        p0, p1, p2, p3 = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, n - 1)]
        for s in range(steps):
            t = s / steps
            Q.append(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
            R.append(r[i] + (r[i + 1] - r[i]) * t)
    Q.append(P[-1])
    R.append(r[-1])
    vs, fs = [], []
    for i, q in enumerate(Q):
        d = (Q[min(i + 1, len(Q) - 1)] - Q[max(i - 1, 0)]).normalized()
        a = d.cross(Vector(up))
        a = a.normalized() if a.length > 1e-4 else Vector((1, 0, 0))
        b = a.cross(d)
        for k in range(seg):
            an = math.tau * k / seg
            vs.append(q + (a * math.cos(an) * flat + b * math.sin(an)) * R[i])
    for i in range(len(Q) - 1):
        for k in range(seg):
            m = (k + 1) % seg
            fs.append((i * seg + k, i * seg + m, (i + 1) * seg + m, (i + 1) * seg + k))
    fs.append(tuple(range(seg))[::-1])
    fs.append(tuple((len(Q) - 1) * seg + k for k in range(seg)))
    add(vs, fs, key, w)


def ball(key, c, r, w, seg=18, rings=10, turn=None, keep=None):
    """keep(v): which part of a unit ball is made."""
    r = (r,) * 3 if isinstance(r, (int, float)) else r
    vs, fs, u = [], [], []
    for j in range(rings + 1):
        th = math.pi * j / rings
        for i in range(seg):
            ph = math.tau * i / seg
            q = Vector((math.sin(th) * math.cos(ph), math.cos(th), math.sin(th) * math.sin(ph)))
            u.append(q)
            q = Vector((q.x * r[0], q.y * r[1], q.z * r[2]))
            vs.append(Vector(c) + (turn @ q if turn else q))
    for j in range(rings):
        for i in range(seg):
            k = (i + 1) % seg
            f = (j * seg + i, j * seg + k, (j + 1) * seg + k, (j + 1) * seg + i)
            if keep is None or keep(sum((u[a] for a in f), Vector()) / 4):
                fs.append(f)
    add(vs, fs, key, w)


def cap(key, c, r, look, angle, w, seg=20, rings=3, squash=(1.0, 1.0), shift=(0.0, 0.0)):
    """A round patch on a ball, `angle` wide."""
    f = Vector(look).normalized()
    x = Vector((0, 1, 0)).cross(f).normalized()
    y = f.cross(x)
    vs, fs = [], []
    for j in range(rings + 1):
        for i in range(seg):
            a = math.tau * i / seg
            t = angle * j / rings
            px, py = math.sin(a) * t * squash[0] + shift[0], math.cos(a) * t * squash[1] + shift[1]
            q = (f + x * math.tan(px) + y * math.tan(py)).normalized()
            vs.append(Vector(c) + q * r)
    for j in range(rings):
        for i in range(seg):
            k = (i + 1) % seg
            fs.append((j * seg + i, (j + 1) * seg + i, (j + 1) * seg + k, j * seg + k))
    add(vs, fs, key, w)


# --- all of him that is one tube: tail, belly, neck ---------------------------------------------------------------------
#      z,    half wide, up, down
GIRTH = [(-32.4, .03, .03, .03), (-30, .24, .24, .24), (-26, .55, .55, .52), (-22, .98, 1.0, .92), (-19, 1.75, 1.75, 1.7), (-16.4, 2.75, 2.35, 2.7), (-14, 2.85, 2.2, 2.75),
         (-11.6, 2.3, 1.85, 2.25), (-9.8, 1.65, 1.5, 1.7), (-8.2, 1.18, 1.2, 1.25), (-5.5, .98, 1.02, 1.0), (-2.5, .88, .95, .88), (-.6, .92, 1.0, .86), (.5, 1.0, 1.05, .8)]
ANG = [0, 20, 40, 58, 63, 78, 94, 112, 130, 150, 165, 180]
ANG = ANG + [360 - a for a in ANG[-2:0:-1]]   # from straight down, round


def body_ring(z):
    w, u, d = smooth(GIRTH, z)
    out = []
    for a in ANG:
        t = math.radians(a)
        x, y = math.sin(t), -math.cos(t)
        out.append(Vector((x * w, y * (u if y > 0 else d), z)))
    return out


zs, bands = [], []
z = -32.4
while z < 0.5:
    step = 0.55 if z > -24 else 0.8
    zs += [z, z + step - 0.07]
    bands += [0, 1]
    z += step
zs.append(0.5)
m = len(ANG)


def belly(j, i):
    mid = min(i + 0.5, m - i - 0.5)
    lo = zs[j]
    if lo < -23.5 or mid > 4:
        return RED
    if mid > 3:
        return LINE
    return LINE if j % 2 and lo < -.8 else GOLD


loft(zs, body_ring, belly, along)

# --- his head ------------------------------------------------------------------------------------------------------------
#      z,   wide, top,  under, how square
SKULL = [(-.35, .95, .98, -.70), (.3, 1.22, 1.12, -.78), (1.0, 1.36, 1.20, -.74), (1.7, 1.22, 1.10, -.60), (2.4, .98, .82, -.48), (3.2, .80, .60, -.40), (4.0, .86, .62, -.36), (4.7, .96, .72, -.40),
         (5.2, .84, .56, -.60), (5.55, .56, .20, -.92), (5.80, .28, -.30, -1.22), (5.92, .05, -.92, -1.30)]
N = 26


def egg(z, table, sq):
    w, top, un = smooth(table, z)
    mid = un + (top - un) * 0.42
    out = []
    for i in range(N):
        a = math.tau * i / N
        c, s_ = math.sin(a), -math.cos(a)
        e = 2.0 / sq
        x = math.copysign(abs(c) ** e, c) * w
        y = mid + math.copysign(abs(s_) ** e, s_) * ((top - mid) if s_ > 0 else (mid - un))
        out.append(Vector((x, y, z)))
    return out


hz = [-.35 + 6.27 * i / 34 for i in range(35)]


def under(j, i):
    mid = min(i + 0.5, N - i - 0.5)
    return "blood_d" if mid < 4 and 1.0 < hz[j] < 4.9 else RED


loft(hz, lambda q: egg(q, SKULL, 2.35), under, "Head")
JAW = [(.45, .92, -.45, -1.02), (1.1, 1.16, -.58, -1.24), (1.9, 1.02, -.56, -1.22), (2.8, .74, -.46, -1.06), (3.7, .66, -.42, -.96), (4.5, .60, -.44, -.90), (4.95, .40, -.52, -.80), (5.12, .08, -.62, -.70)]
jz = [.45 + 4.67 * i / 22 for i in range(23)]


def floor(j, i):
    mid = min(i + 0.5, N - i - 0.5)
    if mid > N / 2 - 4 and jz[j] > 1.0:
        return "blood"
    return RED


loft(jz, lambda q: egg(q, JAW, 2.5), floor, "Jaw")
# The corner of it, soft, and a tongue with a groove.
for s in (-1, 1):
    ball(RED, (s * .92, -.62, .85), (.36, .52, .52), {"Head": .5, "Jaw": .5}, 14, 9)
tube("pink_d", [(0, -.52, 1.4), (0, -.36, 2.4), (0, -.34, 3.4), (0, -.42, 4.1)], [.42, .44, .40, .16], "Jaw", 12, 4, 1.0, (0, 1, 0))
tube("blood", [(0, -.02, 2.0), (0, .05, 2.8), (0, .01, 3.8)], [.06, .05, .03], "Jaw", 6, 3)


def tooth(at, tip, r, w):
    a, b = Vector(at), Vector(tip)
    tube("white", [a, a.lerp(b, .5) + Vector((0, 0, .03)), b], [r, r * .72, .012], w, 8, 2, 1.0, (0, 0, 1))


rng = random.Random(4)
for s in (-1, 1):
    for k in range(9):
        z = 1.75 + k * .40
        w, top, un = smooth(SKULL, z)
        big = (.34, .42, .34, .46, .36, .44, .34, .40, .30)[k]
        tooth((s * w * .80, un + .14, z), (s * w * .80 + s * rng.uniform(-.03, .05), un - big, z + rng.uniform(-.06, .10)), .135 + .05 * (k % 2), "TeethU")
    for k in range(8):
        z = 1.95 + k * .38
        w, top, un = smooth(JAW, z)
        big = (.30, .38, .30, .40, .32, .40, .34, .42)[k]
        tooth((s * w * .78, top - .12, z), (s * w * .74, top + big, z + rng.uniform(-.08, .06)), .12 + .04 * (k % 2), "TeethD")
    # Nostrils: a rim that stands up, and black.
    tube(RED, [(s * .50, .46, 4.30), (s * .66, .55, 4.66), (s * .74, .34, 5.06)], [.12, .23, .10], "Head", 10, 4)
    ball("black", (s * .80, .40, 4.92), (.13, .10, .17), "Head", 12, 7)
    # Wrinkles.
    for k in range(3):
        tube(DARK, [(s * .04, .72 - .035 * k + .05, 2.95 + .22 * k), (s * .20, .70 - .035 * k, 2.86 + .22 * k), (s * .34, .60 - .03 * k, 3.0 + .22 * k)], [.012, .036, .012], "Head", 5, 3)
    tube(DARK, [(s * 1.08, -.05, 2.75), (s * .98, -.02, 3.05), (s * .90, .10, 3.2), (s * .86, .02, 3.45)], [.012, .04, .04, .012], "Head", 5, 3)
    # The eye: pale, orange to one side of it, and the slit.
    side = "L" if s > 0 else "R"
    c = Vector((EYE.x * s, EYE.y, EYE.z))
    out = Vector((OUTWARD.x * s, OUTWARD.y, OUTWARD.z))
    x0 = Vector((0, 1, 0)).cross(out).normalized()
    M0 = Matrix((x0, out.cross(x0), out)).transposed()
    ball("gold_l", c, EYE_R, "Eye" + side, 26, 16)
    for key, r, ang in (("sun", .006, .60), ("gold", .012, .52), ("carrot", .018, .40)):
        cap(key, c, EYE_R + r, out, ang, "Eye" + side, 24, 3, (.86, 1.12))
    cap("night_d", c, EYE_R + .026, out, .46, "Eye" + side, 18, 3, (.30, 1.05))
    # The bowl it sits in.
    tube(RED, [c + (M0 @ Vector((math.sin(q) * .60, math.cos(q) * .64, .16 - .10 * math.cos(2 * q)))) for q in [math.tau * i / 14 for i in range(15)]], [.13] * 15, "Head", 8, 2, 1.0, out)
    # Its lids: each turns about the line across the eye. Made up out of the way.
    f = out
    x = Vector((0, 1, 0)).cross(f).normalized()
    y = f.cross(x)
    M = Matrix((x, y, f)).transposed()
    ball(RED, c, EYE_R + .055, "Lid" + side, 26, 18, M @ Matrix.Rotation(math.radians(-62), 3, "X"), lambda v: v.y > .04)
    ball(DARK, c, EYE_R + .065, "Lid" + side, 26, 40, M @ Matrix.Rotation(math.radians(-62), 3, "X"), lambda v: .0 < v.y < .085)
    ball(RED, c, EYE_R + .045, "Low" + side, 26, 18, M @ Matrix.Rotation(math.radians(56), 3, "X"), lambda v: v.y < -.04)
    # The ridge over it.
    P = [(s * .30, .84, 2.86), (s * .52, 1.02, 2.44), (s * .92, 1.24, 1.92), (s * 1.24, 1.42, 1.32), (s * 1.34, 1.56, .92), (s * 1.36, 1.62, .70)]
    tube(PINK, P, [.04, .20, .30, .35, .27, .06], "Brow" + side, 14, 5, 1.0)
    for k, r in ((1, .212), (2, .312), (3, .358)):
        q = Vector(P[k])
        d = (Vector(P[k + 1]) - Vector(P[k - 1])).normalized()
        tube(RED, [q - d * .035, q + d * .035], [r, r], "Brow" + side, 14, 1)
    # A fin for an ear: three ribs, gold between them.
    root = Vector((s * 1.02, -.02, .30))
    tips = [Vector((s * 2.55, .62, -.55)), Vector((s * 2.45, -.25, -1.15)), Vector((s * 1.75, -1.15, -1.15))]
    foot = [root + Vector((0, .34, .16)), root, root + Vector((s * -.02, -.52, .02))]
    for a, b in zip(foot, tips):
        tube(RED, [a, a.lerp(b, .5) + Vector((s * .06, .08, 0)), b], [.12, .085, .02], "Ear" + side, 7, 3)
    for k in range(2):
        rows = []
        for i in range(6):
            u = i / 5
            p, q = foot[k].lerp(foot[k + 1], u), tips[k].lerp(tips[k + 1], u)
            sag = 1.0 - .34 * math.sin(math.pi * u)
            rows.append([p.lerp(q, sag * t / 4) for t in range(5)])
        th = (tips[0] - foot[0]).cross(tips[2] - foot[2]).normalized() * .03
        vs = [p + th for r in rows for p in r] + [p - th for r in rows for p in r]
        fs = []
        for i in range(5):
            for t in range(4):
                a = i * 5 + t
                fs += [(a, a + 1, a + 6, a + 5), (30 + a, 30 + a + 5, 30 + a + 6, 30 + a + 1)]
            a = i * 5 + 4
            fs.append((a, a + 30, a + 35, a + 5))
        add(vs, fs, GOLD, "Ear" + side)


# --- thorns, from the crown of his head to the tip of his tail --------------------------------------------------------------
RAYS = []


def thorn(z, y, long, lean, bone, wide, side=0.0):
    """A long ray, swept back, its tip bent up a little; the skin between it and the next is laid by webs()."""
    a = Vector((side * .5, y - .25, z))
    d = Vector((side, math.cos(lean), -math.sin(lean)))
    b = a + d * long
    bow = Vector((0, .20 * long, .02 * long))
    p = [a, a.lerp(b, .33) + bow, a.lerp(b, .7) + bow * .8, b]
    tube(PINK, p, [wide, wide * .62, wide * .34, .02], bone, 9, 4, .42, (0, 0, 1))
    RAYS.append((p, bone))


def webs():
    for (p, u), (q, v) in zip(RAYS, RAYS[1:]):
        if (p[0] - q[0]).length > 1.75:
            continue
        one, two = [p[0], p[0].lerp(p[1], .75), p[1].lerp(p[2], .45)], [q[0], q[0].lerp(q[1], .75), q[1].lerp(q[2], .45)]
        vs = one + [one[2].lerp(two[2], .5).lerp(one[0].lerp(two[0], .5), .30)] + two
        fs = [(0, 4, 5, 1), (1, 5, 6, 3, 2)]
        mix = dict(u if isinstance(u, dict) else {u: 1.0})
        add(vs, fs, "rose", mix)
        add(vs, [f[::-1] for f in fs], "rose", mix)


thorn(1.25, 1.18, 3.3, .80, "Head", .40)
thorn(.45, 1.12, 4.1, 1.00, "Head", .44)
thorn(-.40, 1.0, 3.9, 1.10, "Head", .44)
for i, z in enumerate([-1.45, -2.55, -3.75, -5.0, -6.3, -7.55, -8.9, -10.4, -12.0, -13.6, -15.2, -16.8, -18.4, -20.0, -21.6, -23.2, -24.8, -26.4, -28.0, -29.4]):
    long = 3.4 - .19 * i if i < 7 else max(2.0 - .13 * (i - 7), .42)
    thorn(z, smooth(GIRTH, z)[1], long, 1.08, along(Vector((0, 0, z))), max(.44 - .017 * i, .14))
webs()

# The squiggles.
for i in range(46):
    z = rng.uniform(-20.5, -1.2)
    a = math.radians(rng.uniform(75, 150)) * rng.choice((-1, 1))
    w, u, d = smooth(GIRTH, z)
    pts = []
    for k in range(5):
        aa, zz = a + (.07 * k - .14) / max(w * .6, .5), z + (0, .15, .03, .17, .02)[k]
        x, y = math.sin(aa), -math.cos(aa)
        pts.append(Vector((x * (w + .005), y * ((u if y > 0 else d) + .005), zz)))
    tube(DARK, pts, [.014, .035, .02, .035, .014], along, 5, 2)


# --- arms, legs --------------------------------------------------------------------------------------------------------------
def limb(names, pts, rs, knots):
    """One skin through its joints: weights go over at each."""
    P = [Vector(p) for p in pts]
    n0 = len(verts)
    tube(RED, P, rs, names[0], 14, 6, 1.0, (0, 0, 1))
    J = [Vector(BONES[b]) for b in names]
    for i in range(n0, len(verts)):
        v = verts[i]
        best = None
        for k in range(len(J) - 1):
            d = J[k + 1] - J[k]
            t = min(max((v - J[k]).dot(d) / d.dot(d), 0), 1)
            far = (v - J[k] - d * t).length
            if best is None or far < best[0]:
                best = (far, k, t)
        _, k, t = best
        soft = .16
        if t > 1 - soft and k + 1 < len(names) - (0 if len(J) > 2 else 1):
            q = (t - 1 + soft) / soft * .5
            weights[i] = {names[k]: 1 - q, names[k + 1]: q}
        elif t < soft and k > 0:
            q = .5 + t / soft * .5
            weights[i] = {names[k - 1]: 1 - q, names[k]: q}
        else:
            weights[i] = {names[k]: 1.0}


for s in (-1, 1):
    n = "L" if s > 0 else "R"
    S, E, H, G = (Vector(BONES[k + n]) for k in ("ArmA", "ArmB", "Hand", "Grip"))
    limb(["ArmA" + n, "ArmB" + n, "Hand" + n], [S + Vector((-.5 * s, .3, 0)), S, S.lerp(E, .5) + Vector((.06 * s, .05, 0)), E, E.lerp(H, .4), H], [.72, .74, .52, .46, .44, .34], None)
    ball(RED, H.lerp(G, .5), (.46, .50, .34), "Hand" + n, 14, 9)
    tube(PINK, [E + Vector((.05 * s, .1, -.2)), E + Vector((.2 * s, .35, -.75)), E + Vector((.25 * s, .8, -1.15))], [.26, .15, .02], "ArmB" + n, 8, 3, .4)
    for k in range(4):
        o = Vector((s * (.36 - .24 * k), 0, .10)) if k < 3 else Vector((-.44 * s, .30, .02))
        a = G + o
        w = "Grip" + n if k < 3 else "Hand" + n
        tube(RED, [a + Vector((0, .25, -.08)), a + Vector((o.x * .5, -.35, .16)), a + Vector((o.x * .8, -.95, .10)), a + Vector((o.x * .8, -1.45, -.22))], [.20, .19, .15, .015], w, 9, 4)
    S, E, H = (Vector(BONES[k + n]) for k in ("LegA", "LegB", "Foot"))
    limb(["LegA" + n, "LegB" + n, "Foot" + n], [S + Vector((-.8 * s, .5, 0)), S + Vector((.1 * s, -.1, .1)), S.lerp(E, .45), E, E.lerp(H, .5), H], [1.5, 1.95, 1.62, 1.0, .68, .56], None)
    ball(RED, H + Vector((0, -.35, .3)), (.78, .52, 1.0), "Foot" + n, 16, 9)
    tube(PINK, [H + Vector((0, .3, -.4)), H + Vector((0, .5, -.95)), H + Vector((0, .95, -1.35))], [.28, .16, .02], "Foot" + n, 8, 3, .4)
    for k in range(3):
        a = H + Vector((s * (.46 - .46 * k), -.42, .9))
        q = Vector((s * (.24 - .24 * k), 0, 1)).normalized()
        tube(RED, [a - q * .4, a + q * .6 + Vector((0, .10, 0)), a + q * 1.3 + Vector((0, .02, 0)), a + q * 1.95 + Vector((0, -.22, 0))], [.32, .31, .25, .015], "Foot" + n, 10, 4)

    # --- a wing, held wide: an arm, a forearm, three long fingers, and skin.
    A, F, W = (Vector(BONES[k + n]) for k in ("WingA", "WingB", "Fin0"))
    tube(RED, [A + Vector((-.4 * s, -.3, 0)), A, A.lerp(F, .5) + Vector((0, .15, 0)), F], [.55, .50, .38, .36], "WingA" + n, 10, 4)
    tube(RED, [F, F.lerp(W, .5) + Vector((0, .1, 0)), W], [.36, .27, .25], "WingB" + n, 10, 4)
    tube(PINK, [W, W + Vector((.3 * s, .7, .3)), W + Vector((.2 * s, 1.35, .2))], [.22, .13, .02], "Fin0" + n, 8, 3, .5)
    TIPS = [Vector((17.0 * s, 4.4, -13.4)), Vector((14.8 * s, 2.6, -18.6)), Vector((9.8 * s, 1.2, -20.4))]
    for k in range(3):
        tube(RED, [W, W.lerp(TIPS[k], .5) + Vector((0, .35, 0)), TIPS[k]], [.24, .15, .02], "Fin%d%s" % (k, n), 8, 5)
    hem = Vector((1.6 * s, 1.0, -16.0))
    #   a panel: from these two points (with bones) to those two.
    panels = [((W, "Fin0" + n), (W, "Fin1" + n), (TIPS[0], "Fin0" + n), (TIPS[1], "Fin1" + n)), ((W, "Fin1" + n), (W, "Fin2" + n), (TIPS[1], "Fin1" + n), (TIPS[2], "Fin2" + n)),
              ((W, "Fin2" + n), (F, "WingB" + n), (TIPS[2], "Fin2" + n), (Vector((5.4 * s, 1.3, -18.4)), "WingB" + n)),
              ((F, "WingB" + n), (A, "WingA" + n), (Vector((5.4 * s, 1.3, -18.4)), "WingB" + n), (hem, "WingA" + n))]
    for (a, wa), (b, wb), (c, _), (d, _) in panels:
        nu, nt = 6, 6
        rows, ws = [], []
        for i in range(nu + 1):
            u = i / nu
            p, q = a.lerp(b, u), c.lerp(d, u)
            sag = 1.0 - .20 * math.sin(math.pi * u)
            for t in range(nt + 1):
                v = p.lerp(q, sag * t / nt)
                v.y -= .35 * math.sin(math.pi * u) * t / nt
                rows.append(v)
                ws.append({wa: 1 - u, wb: u} if wa != wb and 0 < u < 1 else {(wa if u == 0 else wb): 1.0})
        for up, key in ((.03, RED), (-.03, GOLD)):
            base = len(verts)
            for v, w in zip(rows, ws):
                verts.append(v + Vector((0, up, 0)))
                weights.append(w)
            for i in range(nu):
                for t in range(nt):
                    q = [base + i * (nt + 1) + t, base + i * (nt + 1) + t + 1, base + (i + 1) * (nt + 1) + t + 1, base + (i + 1) * (nt + 1) + t]
                    nrm = (verts[q[1]] - verts[q[0]]).cross(verts[q[3]] - verts[q[0]])
                    if nrm.length < 1e-6:
                        nrm = (verts[q[2]] - verts[q[1]]).cross(verts[q[3]] - verts[q[1]])
                    faces.append(q if (nrm.y > 0) == (up > 0) else q[::-1])
                    keys.append(key)

# --- into one mesh ------------------------------------------------------------------------------------------------------------
me = bpy.data.meshes.new("Dragon")
me.from_pydata([B(v) for v in verts], [], faces)
print("DRAGON verts", len(verts), "faces", len(faces), len(me.polygons))
mat = bpy.data.materials.new("m_pal")
mat.use_nodes = True
me.materials.append(mat)
uv = me.uv_layers.new(name="UVMap")
for p in me.polygons:
    for li in p.loop_indices:
        uv.data[li].uv = uv_of(keys[p.index])
o = bpy.data.objects.new("Dragon", me)
bpy.context.scene.collection.objects.link(o)
groups = {b: o.vertex_groups.new(name=b) for b in BONES}
for i, w in enumerate(weights):
    for b, k in w.items():
        if k > .001:
            groups[b].add([i], k, "REPLACE")
bm = bmesh.new()
bm.from_mesh(me)
# (Wings are two sheets with their own fronts; all else is closed, and turned out.)
wing = {groups[b].index for b in BONES if b.startswith(("Wing", "Fin"))}
dl = bm.verts.layers.deform.verify()
bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces if not any(k in wing for v in f.verts for k in v[dl].keys())])
bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
bm.to_mesh(me)
bm.free()
me.shade_smooth()
me.set_sharp_from_angle(angle=math.radians(66))
arm = bpy.data.armatures.new("Bones")
rig = bpy.data.objects.new("Rig", arm)
bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
for b, p in BONES.items():
    e = arm.edit_bones.new(b)
    e.head, e.tail = B(p), B(Vector(p) + Vector((0, .5, 0)))
bpy.ops.object.mode_set(mode="OBJECT")
o.parent = rig
o.modifiers.new("Armature", "ARMATURE").object = rig
os.makedirs(os.path.dirname(OUT), exist_ok=True)
if "look" not in sys.argv:
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_apply=False, export_animations=False, export_skins=True, export_materials="EXPORT", export_normals=True)
    print("DRAGON_OK", OUT, os.path.getsize(OUT))
else:
    d = sys.argv[sys.argv.index("look") + 1]
    img = bpy.data.images.load(os.path.join(ROOT, "game", "assets", "models", "games", "palette.png"))
    t = mat.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = img
    t.interpolation = "Closest"
    mat.node_tree.links.new(t.outputs[0], mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 12
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = 800, 560
    w = bpy.data.worlds.new("W")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.55, .72, .78, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = .8
    sun = bpy.data.objects.new("S", bpy.data.lights.new("S", "SUN"))
    sun.data.energy = 2.2
    sun.rotation_euler = (.7, .3, .5)
    sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("C", bpy.data.cameras.new("C"))
    sc.collection.objects.link(cam)
    sc.camera = cam

    def turn(names, deg):
        for b in names:
            pb = rig.pose.bones[b]
            pb.rotation_mode = "QUATERNION"
            # about his x, through the bone's own place
            M = Matrix.Translation(B(BONES[b])) @ Matrix.Rotation(math.radians(deg), 4, "X") @ Matrix.Translation(-B(BONES[b]))
            pb.matrix = M @ pb.bone.matrix_local
    for name, at, to, lens, jaw, lid in (("side", (8.2, 1.4, 4.6), (0, .3, 2.2), 32, 0, 0), ("front", (0, 5.2, 15), (0, .3, 1), 62, 0, 0), ("roar", (8, 1.6, 8.5), (0, .0, 2.2), 38, 34, 0), ("all", (24, 14, 14), (0, -1, -13), 30, 0, 0)):
        turn(["Jaw"], jaw)
        cam.location = B(at)
        cam.rotation_euler = (B(to) - B(at)).to_track_quat("-Z", "Y").to_euler()
        cam.data.lens = lens
        sc.render.filepath = os.path.join(d, "dr_%s.png" % name)
        bpy.ops.render.render(write_still=True)
