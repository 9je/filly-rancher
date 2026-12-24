"""LAWN TOO STEEP TO BE A HILL: grass or dirt over 55 degrees, 1.5 m high or more, where she can come within 6 m.
  CLIFF <place> m2= rise= at= <the ground's name>"""
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree
from .world import normals
from .reach import walk, stand


def report(w, place):
    P = stand(walk(w, place))
    T, W, C, M, _ = w.drawn(place, lambda t: "/Ground" in t["path"] or "Sand" in t["path"], (P.min(0) - 8, P.max(0) + 8))
    n, a = normals(T)
    lawn = np.array([any(k in m["name"].lower() for k in ("grass", "dirt", "sand", "ground")) for m in w.mats])[M] | np.array(["Banks" in t["path"] for t in w.things])[W]
    s = lawn & (np.abs(n[:, 1]) < 0.57) & (a > 0.02)
    T, W, M, a = T[s], W[s], M[s], a[s]
    c = T.mean(1); d, _ = cKDTree(P).query(c, distance_upper_bound=6.0); k = np.isfinite(d)
    T, W, M, a, c = T[k], W[k], M[k], a[k], c[k]
    if not len(T):
        return []
    cell = np.floor((c - c.min(0)) / 2.0).astype(int); box = np.zeros(cell.max(0) + 1, bool); box[tuple(cell.T)] = True
    lab, _ = ndimage.label(box, np.ones((3, 3, 3))); of = lab[tuple(cell.T)]
    rows = []
    for i in np.unique(of):
        q = of == i; v = T[q].reshape(-1, 3); rise = v[:, 1].max() - v[:, 1].min()
        if rise >= 1.5 and a[q].sum() >= 3:
            j = np.nonzero(q)[0][a[q].argmax()]
            rows.append((a[q].sum(), rise, c[j], w.mats[M[j]]["name"].split("/")[-1] or w.things[W[j]]["path"][-20:]))
    for m2, rise, p, name in sorted(rows, key=lambda r: -r[0]):
        print("CLIFF %s m2=%.0f rise=%.1f at=%.0f,%.1f,%.0f %s" % (place, m2, rise, *p, name))
    return rows
