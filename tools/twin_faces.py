#!/usr/bin/env python3
"""FACES OF ONE PAINT LAID OVER EACH OTHER in one plane, but lit differently (corner normals averaged over a box): which of
the two is seen changes with every step, and the wall jumps between light and shade. The place in line (ahead.gdshaderinc)
cannot part them, for it goes by material.   usage: twin_faces.py [--paint] <file.glb> ...
--paint: two swatches of the palette (UVs) in one plane, instead of two ways of being lit. Says : mesh, material, m2 of such faces (file units)."""
import json, struct, sys
import numpy as np


def clip_area(a, b):
    """Area shared by two triangles in 2D."""
    poly = [tuple(p) for p in a]
    s = np.sign((b[1][0]-b[0][0])*(b[2][1]-b[0][1])-(b[1][1]-b[0][1])*(b[2][0]-b[0][0])) or 1
    for i in range(3):
        p, q = b[i], b[(i+1) % 3]
        side = lambda r: s*((q[0]-p[0])*(r[1]-p[1])-(q[1]-p[1])*(r[0]-p[0]))
        out = []
        for k in range(len(poly)):
            c, d = poly[k], poly[(k+1) % len(poly)]
            sc, sd = side(c), side(d)
            if sc >= 0: out.append(c)
            if (sc > 0) != (sd > 0) and sc != sd:
                t = sc/(sc-sd); out.append((c[0]+t*(d[0]-c[0]), c[1]+t*(d[1]-c[1])))
        poly = out
        if len(poly) < 3: return 0.0
    x = np.array(poly); return abs(np.dot(x[:, 0], np.roll(x[:, 1], 1))-np.dot(x[:, 1], np.roll(x[:, 0], 1)))/2


PAINT = "--paint" in sys.argv
for path in [a for a in sys.argv[1:] if a != "--paint"]:
    d = open(path, "rb").read(); n = struct.unpack("<I", d[12:16])[0]; j = json.loads(d[20:20+n]); b = d[20+n+8:]

    def acc(k):
        a = j["accessors"][k]; v = j["bufferViews"][a["bufferView"]]; o = v.get("byteOffset", 0)+a.get("byteOffset", 0)
        t = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[a["componentType"]]; c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(b, t, a["count"]*c, o).reshape(-1, c)
    rows = []
    for m in j["meshes"]:
        for pr in m["primitives"]:
            if "NORMAL" not in pr["attributes"]: continue
            P = acc(pr["attributes"]["POSITION"]).astype(float); N = acc(pr["attributes"]["NORMAL"]).astype(float)
            I = acc(pr["indices"]).reshape(-1, 3).astype(int)
            size = np.ptp(P, axis=0).max()
            nn = np.cross(P[I[:, 1]]-P[I[:, 0]], P[I[:, 2]]-P[I[:, 0]]); l = np.linalg.norm(nn, axis=1); ok = l > size*size*1e-6
            I = I[ok]; nn = nn[ok]/l[ok, None]; area = l[ok]/2
            if not len(I): continue
            off = np.einsum("ij,ikj->ik", nn, N[I]).min(1) < 0.94
            if PAINT:
                if "TEXCOORD_0" not in pr["attributes"]: continue
                U = acc(pr["attributes"]["TEXCOORD_0"]).astype(float)[I].mean(1)
                off[:] = True
            planes = {}
            for i in range(len(I)):
                if PAINT and nn[i][1] < -0.98: continue  # (nobody sees what it stands on)
                key = tuple(np.round(nn[i], 2)+0.0)+(round(float(nn[i] @ P[I[i, 0]])/(0.001 if PAINT else size*2e-4)),)
                planes.setdefault(key, []).append(i)
            tot = 0.0
            for ids in planes.values():
                if len(ids) < 2 or len(ids) > 400 or not off[ids].any(): continue
                k = int(np.abs(nn[ids[0]]).argmax()); ax = [x for x in range(3) if x != k]; cs = abs(nn[ids[0]][k])
                T = P[I[ids]][:, :, ax]; lo = T.min(1); hi = T.max(1); seen = set()
                for p in range(len(ids)):
                    for q in range(p+1, len(ids)):
                        if PAINT and np.abs(U[ids[p]]-U[ids[q]]).max() < 0.004: continue
                        if (lo[p] < hi[q]).all() and (lo[q] < hi[p]).all():
                            A = clip_area(T[p], T[q])/cs
                            if A > 0.02*min(area[ids[p]], area[ids[q]]):
                                # The very same face twice is lit alike.
                                if set(map(tuple, T[p].round(4))) != set(map(tuple, T[q].round(4))): tot += A
            if tot > 0: rows.append((tot/area.sum(), tot, m["name"], j["materials"][pr["material"]]["name"] if "material" in pr else "-", len(I), off.mean()))
    rows.sort(reverse=True)
    if rows or not PAINT: print(path, len(rows), "surfaces")
    for r in rows: print("  %5.1f%%  %10.3f  %s  %s  %d faces, %.0f%% lit askew" % (r[0]*100, r[1], r[2], r[3], r[4], r[5]*100))
