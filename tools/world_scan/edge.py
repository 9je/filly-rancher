"""THE EDGE OF THE VALLEY, SEEN. Where she can walk up to a wall that only holds the world's edge and nothing is
drawn there, a hedge stands along it (in the water, rocks). Prints one line; with EDGE=<file> writes the rows
world/rnl_world.gd _dress plants: [prop, x, z, up, turn, size]."""
import json, os
import numpy as np
from .world import Rays, normals
from .reach import walk, stand

HEDGE = [("rnl_ponyville_bush4_big", .0205), ("rnl_ponyville_bush3_big", .0195), ("rnl_ponyville_bush5_big", .0185)]
ROCK = [("rnl_ponyville_boulder_medium", .0125), ("rnl_ponyville_boulder_large", .0100)]
EACH = 1.9


def report(w, place):
    P = stand(walk(w, place))
    S, SW = w.solid(place, 3, lambda s: "Fence_" not in s["path"])
    edge = np.array(["/Boundary" in s["path"] + "/" + s["node"] or "/NorthEastFoot" in s["path"] + "/" + s["node"] for s in w.solids])
    T, W, C, M, _ = w.drawn(place, lambda t: "EdgeHedge" not in t["path"], (P.min(0) - 5, P.max(0) + 5))
    wet = np.array(["water" in m["name"].lower() for m in w.mats])[M]
    RS, RD, RW = Rays(S), Rays(T[~wet]), Rays(T[wet])
    rng = np.random.default_rng(4); spots = {}
    for d in ([1, 0, 0], [-1, 0, 0], [0, 0, 1], [0, 0, -1]):
        d = np.array(d, float); q = P + [0, 0.62, 0]
        h, t = RS.hits(q, d * 1.2, 12); k = t.argmin(1); i = h[np.arange(len(q)), k]; t0 = t[np.arange(len(q)), k] * 1.2
        m = np.isfinite(t0) & edge[SW[i.clip(0)]]
        near = np.full(m.sum(), np.inf)
        for y in (0.3, 0.8, 1.2):
            _, tt = RD.hits(P[m] + [0, y, 0], d * 3.0, 1); near = np.minimum(near, tt.min(1) * 3.0)
        for p, g in zip((P[m] + d * t0[m][:, None]), near - t0[m]):
            if g > 0.6:
                side = np.array([d[2], 0, d[0]]); a = p @ np.abs(side); key = (tuple(d), round(p @ np.abs(d)), int(a // EACH))
                spots.setdefault(key, p - d * 0.35)
    rows = []
    for (d, _, _), p in sorted(spots.items()):
        h, t = RW.hits(p[None] + [0, 2.5, 0], np.array([0, -3.2, 0]), 1)
        h2, t2 = RD.hits(p[None] + [0, 2.5, 0], np.array([0, -3.2, 0]), 1)
        kind = ROCK if h[0, 0] >= 0 and not (h2[0, 0] >= 0 and t2[0, 0] < t[0, 0]) else HEDGE
        key, size = kind[rng.integers(len(kind))]
        turn = (np.pi / 2 if abs(d[0]) > 0.5 else 0.0) + rng.normal(0, 0.18) + np.pi * rng.integers(2)
        rows.append([key, round(float(p[0]), 2), round(float(p[2]), 2), 0.0 if kind is HEDGE else -0.1, round(float(turn), 2), round(size * rng.uniform(0.9, 1.15), 5)])
    if rows:
        print("EDGE %s %.0f m of wall with nothing there" % (place, len(rows) * EACH))
    if os.environ.get("EDGE"):
        json.dump(rows, open(os.environ["EDGE"], "w"), separators=(",", ":"))
    return rows
