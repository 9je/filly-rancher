"""BUSHES THAT HANG. A bush three to seven meters wide stands level on a slope or a crest, and its flat underside is in
the air on the low side: near the lens it was a slab of lawn with daylight under it. Each is let down until its rim
meets the ground, by 0.45 of its height at most (the tall narrow ones carry their leaves off the ground: left alone). With SEAT=1 it lets them down
in world/data (valley_sizes, valley_dressing, valley_edge): once for each dump.   SEAT <place> down= hang= at="""
import collections, json, os
import numpy as np
from .world import Rays, mat34
WHAT = ("_bush", "haypile", "hay_pile")


def report(w, place):
    if place != "valley":
        return []
    G, W, _, M, _ = w.drawn(place, lambda t: "/Rnl/Ground" in t["path"], (np.array([-150., -30, -150]), np.array([160., 60, 140])))
    wet = np.array(["water" in m["name"].lower() for m in w.mats])[M]
    R = Rays(G[~wet]); rows = []
    for t in w.things:
        name = " ".join([t["path"]] + [w.mats[m]["name"] for m in t["mats"]])
        if t["place"] != place or "/Rnl/Props" not in t["path"] or not any(k in name for k in WHAT):
            continue
        V = np.concatenate([w.raw(at, n * 3).reshape(-1, 3) for at, n, _ in w.meshes[t["mesh"]]["parts"] if n]).astype(float)
        for x in t["xf"]:
            b, o = mat34(x); P = V @ b + o; y0, tall = P[:, 1].min(), np.ptp(P[:, 1])
            c = (P.min(0) + P.max(0)) / 2; rim = []
            # Its rim, a direction at a time: how low the leaves come there.
            a = np.arctan2(P[:, 2] - c[2], P[:, 0] - c[0]); far = np.hypot(P[:, 0] - c[0], P[:, 2] - c[2])
            for k in range(16):
                q = np.abs((a - k * np.pi / 8 + np.pi) % (2 * np.pi) - np.pi) < np.pi / 14
                if q.any():
                    q = np.nonzero(q)[0]; q = q[far[q] > far[q].max() * .72]; rim.append(P[q[P[q, 1].argmin()]])
            if far.max() * 2 < tall * 1.5 or len(rim) < 6:
                continue
            rim = np.array(rim); h, u = R.hits(rim + [0, 1.5, 0], np.array([0, -12., 0]), 1)
            gap = np.where(h[:, 0] >= 0, 12 * u[:, 0] - 1.5, 0)
            hang = np.sort(gap)[-3]
            if hang > .12:
                rows.append((min(hang, tall * .45), hang, o.round(3), name.split(" ")[0].split("/")[-1], tall))
    rows.sort(key=lambda r: -r[1])
    for d, hang, o, n, tall in rows:
        print("SEAT %s down=%.2f hang=%.2f tall=%.1f at=%.1f,%.1f,%.1f %s" % (place, d, hang, tall, *o, n))
    if os.environ.get("SEAT"):
        root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/")
        P = json.load(open(root + "assets/converted/rnl/placements.json")); S = json.load(open(root + "world/data/valley_sizes.json"))
        left = {tuple(np.round(o, 1)): d for d, _, o, *_ in rows}; done = 0

        def find(x, y, z):
            for k, d in left.items():
                if abs(k[0] - x) < .12 and abs(k[2] - z) < .12 and (y is None or abs(k[1] - y) < .3):
                    return left.pop(k)
        for key in P:
            if not any(k in key for k in WHAT):
                continue
            for i, m in enumerate(P[key]["xf"]):
                r = S["rows"].get(key, {}).get(str(i)) or [m[0][3], -m[1][3], m[2][3], 1.0]
                d = None if i in S["drop"].get(key, []) else find(r[0], r[2], r[1])
                if d is not None:
                    S["rows"].setdefault(key, {})[str(i)] = [r[0], r[1], round(float(r[2] - d), 3)] + list(r[3:]); done += 1
        json.dump(S, open(root + "world/data/valley_sizes.json", "w"), separators=(",", ":"))
        for f in ("valley_dressing", "valley_edge"):
            D = json.load(open(root + "world/data/%s.json" % f))
            for r in D:
                d = find(r[1], None, r[2]) if any(k in r[0] for k in WHAT) else None
                if d is not None:
                    r[3] = round(float(r[3] - d), 3); done += 1
            json.dump(D, open(root + "world/data/%s.json" % f, "w"), separators=(",", ":"))
        print("SEATED %d, not found %d" % (done, len(left)))
    return rows
