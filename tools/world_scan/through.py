"""SEEING THROUGH THE EARTH. Lines of sight out of her eyes, level and down, from everywhere she can stand. The
first thing on each should be the front of something.
  THROUGH <place> back|none n=<lines> from= at= <what is seen from behind, or what is under the gap>
back: the back of a sheet nopony draws from behind (she sees into the hill); none: down, and nothing there."""
import collections
import numpy as np
from .world import Rays, normals
from .reach import walk, stand

STEP = 3


def scan(w, place, seed=2):
    P = stand(walk(w, place)); rng = np.random.default_rng(seed)
    P = P[rng.permutation(len(P))[: max(len(P) // STEP ** 2, min(len(P), 4000))]]
    T, W, C, M, _ = w.drawn(place)
    n, _ = normals(T)
    cull = np.array([{"back": 0, "none": 1, "front": 2}[m["cull"]] for m in w.mats])[M]
    keep = cull != 2
    T, W, M, n, cull = T[keep], W[keep], M[keep], n[keep], cull[keep]
    R = Rays(T); found = collections.defaultdict(list)
    eye = P + [0, 1.5, 0]
    for pitch in (-3, -12, -28, -50):
        for a in range(12):
            t = np.radians(a * 30 + rng.random(len(P)) * 30); q = np.radians(pitch)
            d = np.stack([np.cos(t) * np.cos(q), np.full(len(P), np.sin(q)), np.sin(t) * np.cos(q)], 1)
            L = 400.0
            h, u = R.hits(eye, d * L, 6)
            seen = np.where(h >= 0, u, np.inf); order = np.argsort(seen, 1)
            i0 = h[np.arange(len(P)), order[:, 0]]
            for r in np.nonzero(i0 >= 0)[0]:
                i = i0[r]
                if cull[i] == 0 and (n[i] * d[r]).sum() > 0.02:
                    found[("back", W[i], M[i])].append((*P[r], *(eye[r] + d[r] * L * seen[r, order[r, 0]])))
            if pitch < -10:
                for r in np.nonzero(i0 < 0)[0]:
                    found[("none", -1, -1)].append((*P[r], *(eye[r] + d[r] * (1.5 / np.sin(-q)))))
    return found


def report(w, place):
    out = []
    for (kind, i, m), v in scan(w, place).items():
        v = np.array(v); cell = np.round(v[:, [3, 5]] / 8)
        u, inv, cnt = np.unique(cell, axis=0, return_inverse=True, return_counts=True)
        for k in range(len(u)):
            if cnt[k] < 3:
                continue
            q = v[inv.ravel() == k]; q = q[len(q) // 2]
            nm = "" if i < 0 else w.things[i]["path"][-46:] + ":" + w.mats[m]["name"].split("/")[-1]
            out.append((cnt[k], kind, q, nm))
    out.sort(key=lambda q: -q[0])
    for c, kind, q, nm in out:
        print("THROUGH %-13s %s n=%d from=%.1f,%.1f,%.1f at=%.1f,%.1f,%.1f %s" % (place, kind, c, *q, nm))
    return out
