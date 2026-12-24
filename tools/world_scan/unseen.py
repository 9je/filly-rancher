"""WALLS NOPONY SEES. From everywhere she can stand: something solid stops her, and nothing drawn is there.
  UNSEEN <place> touch=<how much of it, half metres> gap=<metres of air she is kept off by, middle> at= <the solid thing> [near=<what is drawn nearest>]
  THROUGH <place> touch= at= <what is drawn>   the other way round: drawn at her chest, and she walks through it"""
import collections
import numpy as np
from .world import Rays, normals
from .reach import walk, stand

GAP = 0.25
SOFT = ("leaf", "leaves", "flower", "grass", "bush", "petal", "water", "cloud", "Flag", "banner", "Trail", "Veil", "fern", "plant", "vine", "rose", "string", "wheat", "corn")


def report(w, place):
    r = walk(w, place); P = stand(r)
    lo, hi = P.min(0) - 6, P.max(0) + 6
    S, SW = w.solid(place, 3, lambda s: "Fence_" not in s["path"])
    D, DW, _, DM, _ = w.drawn(place, box=(lo, hi))
    blend = np.array([m["blend"] for m in w.mats])
    RS, RD = Rays(S), Rays(D)
    cs = np.array([{"back": 0, "none": 1, "front": 2}[m["cull"]] for m in w.mats])
    dn, _ = normals(D)
    touch = collections.defaultdict(list); ghost = collections.defaultdict(list)
    for a in range(12):
        d = np.array([np.cos(a * np.pi / 6), 0, np.sin(a * np.pi / 6)])
        q = P + [0, 0.62, 0]
        h, t = RS.hits(q, d * 1.1, 12)
        k = t.argmin(1); t0 = t[np.arange(len(q)), k] * 1.1
        m = np.isfinite(t0)
        near = np.full(m.sum(), np.inf)
        for y in (0.2, 0.62, 1.05, 1.5):
            for side in (-0.2, 0.0, 0.2):
                o = P[m] + [d[2] * side, y, -d[0] * side]
                hh, tt = RD.hits(o, d * 4.0, 24)
                tt = np.where(hh >= 0, tt * 4.0, np.inf)
                near = np.minimum(near, tt.min(1))
        gap = near - t0[m]
        bad = gap > GAP
        for i, g, p in zip(SW[h[m, k[m]]][bad], gap[bad], (q[m] + d * t0[m][:, None])[bad]):
            touch[i].append((g, *p))
        # Drawn, and nothing solid within a body of it.
        hh, tt = RD.hits(q, d * 0.5, 8)
        front = (hh >= 0) & ~blend[DM[hh.clip(0)]]
        tt = np.where(front, tt, np.inf); j = tt.argmin(1); g = np.isfinite(tt[np.arange(len(q)), j])
        far, _ = RS.hits(q, d * 1.0, 1)
        g &= far[:, 0] < 0
        for i, p in zip(hh[np.arange(len(q)), j][g], q[g]):
            ghost[(DW[i], DM[i])].append(p)
    rows = []
    for i, v in touch.items():
        v = np.array(v); s = w.solids[i]
        spots = len(np.unique(np.round(v[:, 1:] / 0.5), axis=0))
        rows.append((spots, np.median(np.minimum(v[:, 0], 9.9)), v[len(v) // 2, 1:], s))
    rows.sort(key=lambda q: -q[0])
    rows = [q for q in rows if q[0] >= 2]
    for n, g, p, s in rows:
        sz = "x".join("%.1f" % v for v in s.get("size", []))
        print("UNSEEN %-13s touch=%d gap=%.2f at=%.1f,%.1f,%.1f %s/%s %s %s" % (place, n, g, *p, s["path"][-50:], s["node"][-24:], s["kind"], sz))
    g2 = collections.defaultdict(list)
    for (i, m), v in ghost.items():
        nm = w.mats[m]["name"].split("/")[-1]; th = w.things[i]["path"]
        if any(q.lower() in (nm + th).lower() for q in SOFT):
            continue
        g2[(th.split("@")[0][-60:], nm)] += v
    for (th, nm), v in sorted(g2.items(), key=lambda q: -len(q[1])):
        v = np.array(v); n = len(np.unique(np.round(v), axis=0))
        if n >= 3:
            print("THROUGH %-12s touch=%d at=%.1f,%.1f,%.1f %s:%s" % (place, n, *v[len(v) // 2], th, nm)); rows.append(None)
    return rows
