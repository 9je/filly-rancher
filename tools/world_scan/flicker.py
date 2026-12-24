"""TWO SURFACES IN ONE PLACE. Drawn faces that lie in one plane, closer than the depth buffer can tell apart
(1 mm at any distance the game shows, measured by scenes/test/depth_probe.gd), where somepony could see them.
  FLICKER <place> <kind> m2= at= <mesh/material> ~ <mesh/material> [n places]
kinds: same    both face you, two looks: they take turns as you move
       twin    the same thing drawn twice in one spot
       line    back to back, and one has an ink line that is not drawn a little behind (all of ours are)
       clear   see-through sheets in one plane, sorting can swap them"""
import collections, json, os
import numpy as np
from .world import Rays, normals

GAP = 0.001


def name(w, i, m):
    th = w.things[i]
    p = [q for q in th["path"].split("/") if q and not q.startswith("@")]
    return "%s:%s" % ("/".join(p[-2:]), w.mats[m]["name"].split("/")[-1] or w.mats[m]["shader"])


def exact(a, b):
    a, b = a[np.lexsort(a.T)], b[np.lexsort(b.T)]
    return bool(np.abs(a - b).max() < 1e-6)


def scan(w, place, least=0.03, seed=1, box=None):
    T, W, C, M, K = w.drawn(place, box=box)
    n, a = normals(T)
    rng = np.random.default_rng(seed)
    many = np.clip(a / 0.03, 0, 40)
    cnt = np.floor(many + rng.random(len(a))).astype(int)
    i = np.repeat(np.arange(len(T)), cnt)
    each = (a / np.maximum(many, 1e-9))[i]
    u = rng.random((len(i), 2)); flip = u.sum(1) > 1; u[flip] = 1 - u[flip]
    u = 0.03 + u * 0.91
    t = T[i].astype(np.float64)
    p = t[:, 0] + (t[:, 1] - t[:, 0]) * u[:, :1] + (t[:, 2] - t[:, 0]) * u[:, 1:]
    N = n[i]
    R = Rays(T)
    hit, at = R.hits(p - N * GAP, N * 2 * GAP, 12)
    # What is drawn from behind only faces the other way.
    n = np.where(np.array([m["cull"] == "front" for m in w.mats])[M][:, None], -n, n)
    rows = collections.defaultdict(lambda: [0.0, [], 0, []])
    r, c = np.nonzero((hit >= 0) & (hit != i[:, None]))
    j = hit[r, c]; k = i[r]
    dot = (n[j] * n[k]).sum(1)
    ok = (np.abs(dot) > 0.9998) & (a[j] > 1e-6) & (np.abs(w.line[j] - w.line[k]) < 3e-6)
    r, j, k, dot = r[ok], j[ok], k[ok], dot[ok]
    if len(r) == 0:
        return []
    mats = w.mats
    cull = np.array([{"back": 0, "none": 1, "front": 2}[m["cull"]] for m in mats])
    line = np.array([m["outline"] and not m.get("ink_behind") for m in mats]); blend = np.array([m["blend"] for m in mats])
    twin = (W[j] == W[k]) & (C[j] != C[k]) | (W[j] != W[k]) & (M[j] == M[k]) & (dot > 0)
    same = dot > 0
    kind = np.full(len(r), "", object)
    kind[same & twin] = "twin"
    kind[same & ~twin & (M[j] != M[k])] = "same"
    kind[same & ~twin & (M[j] == M[k]) & (W[j] == W[k])] = "self"
    back = ~same & (line[M[j]] | line[M[k]])
    kind[back] = "line"
    kind[~same & ~back & ((cull[M[j]] == 1) | (cull[M[k]] == 1))] = "same"
    kind[(blend[M[j]] & blend[M[k]]) & (kind != "")] = "clear"
    kind[(blend[M[j]] ^ blend[M[k]]) & (kind == "same")] = "clear"
    keep = kind != ""
    r, j, k, kind = r[keep], j[keep], k[keep], kind[keep]
    # Is it seen at all: some line out of the front, up to 2.5 m, is free.
    s = N[r]; up = np.where(np.abs(s[:, 1:2]) > 0.9, np.array([[1., 0, 0]]), np.array([[0, 1., 0]]))
    x = np.cross(s, up); x /= np.linalg.norm(x, axis=1)[:, None]; y = np.cross(s, x)
    free = np.zeros(len(r), bool)
    for q in range(6):
        d = s * 0.6 + (np.cos(q * 1.047) * x + np.sin(q * 1.047) * y) * 0.8
        h, _ = R.hits(p[r] + s * 0.02, d * 2.5, 1)
        free |= h[:, 0] < 0
    for q in np.nonzero(free)[0]:
        A = (W[k[q]], M[k[q]]); B = (W[j[q]], M[j[q]])
        na, nb = sorted([name(w, *A), name(w, *B)])
        # One mesh with the very same three corners twice gives the very same depth twice: no fight.
        if kind[q] == "self" and exact(T[j[q]], T[k[q]]):
            continue
        f = rows[(kind[q], na, nb)]
        f[3].append(s[q])
        f[0] += each[r[q]]; f[1].append(p[r[q]]); f[2] += each[r[q]] * float(np.abs(K[j[q]] - K[k[q]]).max())
    out = []
    for (kd, na, nb), (area, pts, dc, ns) in rows.items():
        dc /= area
        if area < least or (kd != "line" and dc < 0.05):
            continue
        pts = np.array(pts)
        spots = len(np.unique(np.round(pts / 6), axis=0))
        out.append((kd, area, dc, pts[len(pts) // 2], na, nb, spots, pts, ns))
    return sorted(out, key=lambda q: -q[1])


def report(w, place, **kw):
    rows = scan(w, place, **kw)
    for kd, area, dc, at, na, nb, spots, _, _ in rows:
        print("FLICKER %-14s %-5s m2=%.2f dcol=%.2f at=%.1f,%.1f,%.1f %s ~ %s [%d]" % (place, kd, area, dc, *at, na, nb, spots))
    # What scenes/test/flicker_look.gd goes and looks at.
    if os.environ.get("SPOTS"):
        f = os.environ["SPOTS"]
        had = json.load(open(f)) if os.path.exists(f) else []
        for kd, area, dc, _, na, nb, spots, pts, ns in rows:
            for q in ([0, len(pts) // 2] if spots > 1 and area > 1 else [len(pts) // 2]):
                had.append({"place": place, "kind": kd, "m2": round(area, 2), "at": [float(v) for v in pts[q]], "n": [float(v) for v in ns[q]], "who": na + " ~ " + nb})
        json.dump(had, open(f, "w"))
    return rows
