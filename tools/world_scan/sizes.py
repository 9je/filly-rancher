"""HOW BIG THINGS ARE against a grown pony (2.02 m to her ears, docs/SIZES.md).
  SIZE <place> <thing> n= h=<least>..<most> ponies=<at the median> foot=<x>x<z> at=<the first>   everything over 0.4 m
  ODD  the same line, when one copy of a thing is over 2.2 times another, or a known thing is off its aim"""
import collections, re
import numpy as np

PONY = 2.02
# What stands in docs/SIZES.md, in ponies: name part, least, most.
AIM = [("lamppost", 2.0, 3.0), ("picnictable", 0.3, 0.6), ("lyrasbench", 0.4, 0.6), ("sweetapple_well", 0.9, 1.5), ("wagon", 0.4, 0.8),
       ("haybale", 0.18, 0.5), ("mailbox", 0.5, 1.0), ("barrel", 0.2, 0.7), ("crate", 0.25, 0.8), ("pool_table_chair", 0.25, 0.5)]
GROWS = ("tree", "Tree", "Gem", "rock", "Rock", "boulder", "Trunk", "bush", "Bush", "Cloud", "cloud", "grass", "flower", "Mesa", "Halo", "Floor", "plant", "Foot", "palette", "m_", "")


def report(w, place):
    of = collections.defaultdict(list)
    for t in w.things:
        if t["place"] != place:
            continue
        v = [w.raw(a, k * 3).reshape(-1, 3) for a, k, u in w.meshes[t["mesh"]]["parts"] if k]
        if not v:
            continue
        v = np.concatenate(v); size = v.max(0) - v.min(0)
        name = re.sub(r"(_-?\d+_-?\d+|_dressing|-\d+)$", "", t["path"].split("/")[-1].split("@")[0])
        for x in t["xf"]:
            m = np.array(x).reshape(4, 3)
            of[name].append((*(size * np.linalg.norm(m[:3], axis=1)), *m[3]))
    odd = 0
    for name, q in sorted(of.items(), key=lambda e: -max(p[1] for p in e[1])):
        a = np.array(q); h = a[:, 1]
        if h.max() < 0.4 or name.startswith("prop_static"):
            continue
        mid = np.median(h) / PONY
        off = any(k in name and not lo <= p <= hi for k, lo, hi in AIM for p in (h.min() / PONY, h.max() / PONY))
        off |= h.max() > 2.2 * h.min() and not any(k and k in name for k in GROWS) and name != ""
        odd += off
        print("%s %s %s n=%d h=%.2f..%.2f ponies=%.2f foot=%.1fx%.1f at=%.0f,%.0f" % ("ODD " if off else "SIZE", place, name or "(no name)", len(a), h.min(), h.max(), mid, np.median(a[:, 0]), np.median(a[:, 2]), a[0, 3], a[0, 5]))
    return [None] * odd
