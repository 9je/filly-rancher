#!/usr/bin/env python3
"""LARGE FLAT FACES ARE LIT BY THEIR OWN WAY (2026-12-25). A box whose corner normals were averaged over its three sides is
shaded on a slant, and where two such lie in one plane the picture jumps from one shading to the other with every step
(tools/twin_faces.py finds them, scenes/test/turn_props.gd shows them). Where the paint is on flat boxes only, the shader
does it (own_face, world/rnl_world.gd OWN_FACES). This is for a model that is round elsewhere in the same paint: every
triangle square to an axis, over `least` of the model's size squared, and lit askew gets corners and normals of its own.
usage: flat_faces.py <file.glb> [least=0.0002]   (in place; import again after)"""
import json, struct, sys
import numpy as np

path = sys.argv[1]; least = float(sys.argv[2]) if len(sys.argv) > 2 else 0.0002
d = open(path, "rb").read(); n = struct.unpack("<I", d[12:16])[0]; j = json.loads(d[20:20+n]); b = bytearray(d[20+n+8:])
KIND = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}; MANY = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def read(k):
    a = j["accessors"][k]; v = j["bufferViews"][a["bufferView"]]; o = v.get("byteOffset", 0)+a.get("byteOffset", 0)
    c = MANY[a["type"]]; assert "byteStride" not in v or v["byteStride"] == c*np.dtype(KIND[a["componentType"]]).itemsize
    return np.frombuffer(bytes(b), KIND[a["componentType"]], a["count"]*c, o).reshape(-1, c)


def write(k, arr, target):
    """The same accessor, its numbers at the end of the file's own."""
    a = j["accessors"][k]
    while len(b) % 4: b.append(0)
    j["bufferViews"].append({"buffer": 0, "byteOffset": len(b), "byteLength": arr.nbytes, "target": target})
    b.extend(arr.tobytes()); new = dict(a, bufferView=len(j["bufferViews"])-1, count=len(arr)); new.pop("byteOffset", None)
    if "min" in a: new["min"], new["max"] = arr.min(0).tolist(), arr.max(0).tolist()
    j["accessors"].append(new); return len(j["accessors"])-1


everything = [read(p["attributes"]["POSITION"]) for m in j["meshes"] for p in m["primitives"]]
size = max(np.ptp(np.concatenate(everything), axis=0))
for m in j["meshes"]:
    for p in m["primitives"]:
        at = {k: read(v) for k, v in p["attributes"].items()}; I = read(p["indices"]).reshape(-1, 3).astype(np.int64)
        P = at["POSITION"].astype(float); f = np.cross(P[I[:, 1]]-P[I[:, 0]], P[I[:, 2]]-P[I[:, 0]]); l = np.linalg.norm(f, axis=1)
        f = f/np.maximum(l, 1e-12)[:, None]; dot = np.einsum("ij,ikj->ik", f, at["NORMAL"][I].astype(float)).min(1)
        pick = (np.abs(f).max(1) > 0.9995) & (l/2 > least*size*size) & (dot < 0.98)
        if not pick.any(): continue
        old = I[pick].ravel(); first = len(P)
        for k in at: at[k] = np.concatenate([at[k], at[k][old]])
        at["NORMAL"] = at["NORMAL"].copy(); at["NORMAL"][first:] = np.repeat(f[pick], 3, axis=0)
        I = I.copy(); I[pick] = first+np.arange(len(old)).reshape(-1, 3)
        p["attributes"] = {k: write(p["attributes"][k], at[k].astype(at[k].dtype), 34962) for k in at}
        a = dict(j["accessors"][p["indices"]], componentType=5125); a.pop("min", None); a.pop("max", None); j["accessors"].append(a)
        p["indices"] = write(len(j["accessors"])-1, I.astype("<u4").reshape(-1, 1), 34963)
        print("%s %s: %d of %d faces, %.1f of %.1f m2" % (m["name"], j["materials"][p["material"]]["name"], pick.sum(), len(I), l[pick].sum()/2, l.sum()/2))
# What nobody reads any more goes.
used = {j["accessors"][k]["bufferView"] for m in j["meshes"] for p in m["primitives"] for k in [*p["attributes"].values(), p["indices"]]}
keep = sorted({k for m in j["meshes"] for p in m["primitives"] for k in [*p["attributes"].values(), p["indices"]]})
assert not j.get("skins") and not j.get("animations") and not any("targets" in p for m in j["meshes"] for p in m["primitives"])
used = sorted(used | {i["bufferView"] for i in j.get("images", []) if "bufferView" in i}); out = bytearray(); views = []
for u in used:
    v = dict(j["bufferViews"][u]); o = v.get("byteOffset", 0)
    while len(out) % 4: out.append(0)
    v["byteOffset"] = len(out); out.extend(b[o:o+v["byteLength"]]); views.append(v)
j["accessors"] = [dict(j["accessors"][k], bufferView=used.index(j["accessors"][k]["bufferView"])) for k in keep]
for m in j["meshes"]:
    for p in m["primitives"]:
        p["attributes"] = {k: keep.index(v) for k, v in p["attributes"].items()}; p["indices"] = keep.index(p["indices"])
for i in j.get("images", []):
    if "bufferView" in i: i["bufferView"] = used.index(i["bufferView"])
j["bufferViews"] = views; b = out
while len(b) % 4: b.append(0)
j["buffers"][0]["byteLength"] = len(b); s = json.dumps(j, separators=(",", ":")).encode(); s += b" "*(-len(s) % 4)
open(path, "wb").write(b"glTF"+struct.pack("<II", 2, 28+len(s)+len(b))+struct.pack("<II", len(s), 0x4E4F534A)+s+struct.pack("<II", len(b), 0x004E4942)+bytes(b))
