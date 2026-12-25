"""THE RIM OF A CLEARING, DRESSED. A big glade (RnlLayout.GLADES) is a circle the map's trees were left out of, and
its rim was a cut: bare lawn, then forest. Low bushes in twos and threes, flowers at their feet. Nothing on a path,
in the water or in another thing. With GLADE=<file> it writes rows for world/rnl_world.gd _dress."""
import json, os, re
import numpy as np
from .world import Rays
BIG = 7.0
BUSH = [("rnl_ponyville_bush3_big", .0105), ("rnl_ponyville_bush4_big", .0115), ("rnl_ponyville_bush5_big", .0100), ("rnl_ponyville_bush3_small", .0120)]
FLOWER = [("rnl_ponyville_flower_cluster_01_medium", .0100), ("rnl_ponyville_flower_cluster_01_small", .0150), ("rnl_ponyville_flower_cluster_01_medium", .0080)]


def report(w, place):
    if place != "valley":
        return []
    text = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/world/rnl_layout.gd")).read()
    text = text[text.index("const GLADES:"):]
    glades = [tuple(map(float, v)) for v in re.findall(r"Vector3\((.*?), (.*?), (.*?)\)", text[:text.index("\n]")])]
    rng = np.random.default_rng(11); rows = []
    for x, z, r in glades:
        if r < BIG:
            continue
        lo, hi = np.array([x - r - 5, -20, z - r - 5]), np.array([x + r + 5, 40, z + r + 5])
        G, _, _, M, _ = w.drawn(place, lambda t: "/Rnl/Ground" in t["path"], (lo, hi))
        O, *_ = w.drawn(place, lambda t: "/Rnl/Ground" not in t["path"] and "ValleyFrame" not in t["path"], (lo, hi))
        RG, RO = Rays(G), Rays(O); had = len(rows); a = rng.uniform(0, 1)
        while a < 2 * np.pi:
            lot = [(BUSH, r + rng.uniform(.9, 1.7), a), (FLOWER, r + rng.uniform(.1, .7), a + rng.uniform(-.09, .09))]
            if rng.random() < .55:
                lot.append((BUSH, r + rng.uniform(1.3, 2.4), a + 1.9 / r))
            if rng.random() < .5:
                lot.append((FLOWER, r + rng.uniform(.3, 1.2), a + 1.3 / r))
            for kind, far, at in lot:
                p = np.array([[x + np.cos(at) * far, 0, z + np.sin(at) * far]])
                h, t = RG.hits(p + [0, 40, 0], np.array([0, -60., 0]), 1)
                if h[0, 0] < 0:
                    continue
                name = w.mats[M[h[0, 0]]]["name"].lower(); y = 40 - 60 * t[0, 0]
                free = all(RO.hits(p + [0, y + up, 0], np.array([np.cos(q), 0, np.sin(q)]) * .75, 1)[0][0, 0] < 0
                           for q in np.arange(8) * np.pi / 4 for up in (.15, .5))
                if "grass" not in name or not free:
                    continue
                key, size = kind[rng.integers(len(kind))]
                # On a slope: down to the lowest ground under its rim (seat.py says why), by 0.35 at most.
                ring = p + np.array([[np.cos(q), 0, np.sin(q)] for q in np.arange(8) * np.pi / 4]) * (1.1 if kind is BUSH else .4)
                hr, tr = RG.hits(ring + [0, 40, 0], np.array([0, -60., 0]), 1)
                down = float(np.clip(y - np.sort(np.where(hr[:, 0] >= 0, 40 - 60 * tr[:, 0], y))[1], 0, .35 if kind is BUSH else .08))
                rows.append([key, round(float(p[0, 0]), 2), round(float(p[0, 2]), 2), round(-0.03 - down, 2), round(float(rng.uniform(0, 6.28)), 2), round(size * rng.uniform(.9, 1.15), 5)])
            a += rng.uniform(2.6, 5.2) / r
        print("GLADE %.0f,%.0f r=%.0f things=%d" % (x, z, r, len(rows) - had))
    if os.environ.get("GLADE"):
        json.dump(rows, open(os.environ["GLADE"], "w"), separators=(",", ":"))
    return rows
