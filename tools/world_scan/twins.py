"""TWO COPIES OF ONE THING AT ONE SPOT: the same mesh within 6 cm, or two copies of a prop most of whose bodies are in each other.
  TWIN <place> <thing> dist= at=   of=<how far across it is>"""
import re
import numpy as np
from scipy.spatial import cKDTree


def report(w, place):
    P, who, big, mesh = [], [], [], []
    for t in w.things:
        if t["place"] != place:
            continue
        v = [w.raw(a, k * 3).reshape(-1, 3) for a, k, u in w.meshes[t["mesh"]]["parts"] if k]
        if not v:
            continue
        v = np.concatenate(v); lo, hi = v.min(0), v.max(0); shape = (sum(len(q) for q in [v]), tuple(np.round(hi - lo, 2)))
        for x in t["xf"]:
            m = np.array(x).reshape(4, 3); s = np.linalg.norm(m[:3], axis=1)
            P.append((lo + hi) / 2 @ m[:3] + m[3]); who.append(t["path"]); big.append(((hi - lo) * s)); mesh.append(shape)
    if not P:
        return []
    P = np.array(P); big = np.array(big); rows = []
    for i, j in cKDTree(P).query_pairs(1.0):
        d = np.linalg.norm(P[i] - P[j]); size = min(np.median(big[i]), np.median(big[j]))
        if mesh[i] == mesh[j] and size > 0.08 and (d < 0.06 or d < 0.25 * size):
            rows.append((size, d, i, j))
    rows.sort(key=lambda r: -r[0])
    for size, d, i, j in rows:
        print("TWIN %s %s dist=%.2f of=%.1f at=%.1f,%.1f,%.1f" % (place, re.sub(r"@\w*@", "@", who[i])[-60:], d, size, *P[i]))
    return rows
