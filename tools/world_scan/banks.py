"""WHERE THE GROUND IS TORN. The valley's ground is many sheets, and past the old map's edge some hang in the air
beside the next: she saw under the lawn, and could walk in there. Every open edge of a drawn ground sheet is
walked; where the next ground outside it lies lower with nothing between, that is a tear.
  TEAR <place> m=<length> drop=<most> at=
With BANKS=<file> it writes the slopes that close them, which world/rnl_world.gd _banks lays."""
import collections, json, os
import numpy as np
from .world import Rays, normals

LEAST = 0.05
EACH = 1.0


def edges(T):
    """Open edges (n, 2, 3) of a pile of triangles, with the way out of each (level)."""
    q = np.round(T * 200).astype(np.int64)
    _, idv = np.unique(q.reshape(-1, 3), axis=0, return_inverse=True)
    v = idv.reshape(-1, 3)
    a = np.concatenate([v[:, [0, 1]], v[:, [1, 2]], v[:, [2, 0]]]); tri = np.tile(np.arange(len(T)), 3); side = np.repeat([0, 1, 2], len(T))
    k = np.sort(a, 1); u, inv, cnt = np.unique(k, axis=0, return_inverse=True, return_counts=True)
    one = cnt[inv.ravel()] == 1
    t, s = tri[one], side[one]
    A, B, C = T[t, s], T[t, (s + 1) % 3], T[t, (s + 2) % 3]
    d = B - A; d[:, 1] = 0; d /= np.maximum(np.linalg.norm(d, axis=1), 1e-9)[:, None]
    m = (A - C); m[:, 1] = 0; out = m - (m * d).sum(1)[:, None] * d
    ln = np.linalg.norm(out, axis=1); good = ln > 0.02
    return A[good], B[good], (out / np.maximum(ln, 1e-9)[:, None])[good], t[good]


def scan(w, place="valley"):
    box = (np.array([-150., -30, -150.]), np.array([160., 40, 145.]))
    T, W, C, M, _ = w.drawn(place, lambda t: "/Rnl/Ground" in t["path"], box)
    wet = np.array(["water" in m["name"].lower() for m in w.mats])[M]
    n, a = normals(T)
    Tw = T[wet]
    T, W, M, n = [q[~wet & (a > 1e-4)] for q in (T, W, M, n)]
    floor = n[:, 1] > 0.3
    lawn = np.array(["grass" in m["name"].lower() or "dirt" in m["name"].lower() for m in w.mats])[M]
    floor &= lawn
    A, B, out, tri = edges(T[floor]); tri = np.nonzero(floor)[0][tri]
    R = Rays(T)
    rows = []
    L = np.linalg.norm(B - A, axis=1); many = np.maximum(1, np.ceil(L / EACH)).astype(int)
    e = np.repeat(np.arange(len(A)), many); k = np.concatenate([np.arange(m) for m in many])
    f0, f1 = k / many[e], (k + 1) / many[e]; mid = (f0 + f1) / 2
    P = A[e] + (B - A)[e] * mid[:, None]
    q = P + out[e] * 0.06
    up, _ = R.hits(q + [0, .02, 0], np.array([0, 0.6, 0.]), 4)
    h, t = R.hits(q + [0, LEAST / 2, 0], np.array([0, -40., 0]), 1)
    low = np.where(h[:, 0] >= 0, q[:, 1] + LEAST / 2 - 40 * t[:, 0], np.nan)
    near = Rays(T)
    # Something upright already closes it: level, just under the lip, there is a face at once.
    s, _ = near.hits(q - [0, 0.03, 0] + out[e] * 0.0, -out[e] * 0.12, 1)
    drop = P[:, 1] - low
    bad = (np.isnan(drop) | (drop > LEAST)) & (s[:, 0] < 0) & (up < 0).all(1)
    # The water reaches the lip: nothing to close.
    h, t = Rays(Tw).hits(P + out[e] * 0.1 + [0, 0.3, 0], np.array([0, -1.0, 0]), 1)
    bad &= ~((h[:, 0] >= 0) & (t[:, 0] < 0.75))
    bad &= (np.abs(P[:, 0] - 5) < 150) & (np.abs(P[:, 2] + 6) < 146)
    return A[e] + (B - A)[e] * f0[:, None], A[e] + (B - A)[e] * f1[:, None], out[e], low, bad, tri[e], (T, M, n), R, drop


def foot(R, p, out):
    """Where the slope from a lip comes down: as far out as it is high, and a third more."""
    f = p.copy(); reach = np.zeros(len(p))
    for k in range(4):
        h, t = R.hits(p + out * (0.06 + reach)[:, None] + [0, 0.03, 0], np.array([0, -40., 0]), 1)
        y = np.where(h[:, 0] >= 0, p[:, 1] + 0.03 - 40 * t[:, 0], p[:, 1] - 3.0)
        reach = np.clip((p[:, 1] - y) * 1.3, 0.05, 7.0) * (h[:, 0] >= 0)
    f = p + out * (0.06 + reach)[:, None]; f[:, 1] = np.minimum(y - 0.15, p[:, 1] - 0.1)
    return f


def weld(by, lips, near=0.12):
    """Two slopes side by side whose feet came down a few centimeters apart left a slit from lip to foot, and the
    water below everything shone through it: such feet are one foot. What lies on a sheet's own edge stays."""
    from scipy.spatial import cKDTree
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    P = np.concatenate([np.array(v, float).reshape(-1, 3) for v in by.values()])
    free = np.nonzero(cKDTree(lips).query(P)[0] > 0.015)[0]
    pairs = cKDTree(P[free]).query_pairs(near, output_type="ndarray")
    n, of = connected_components(coo_matrix((np.ones(len(pairs)), (pairs[:, 0], pairs[:, 1])), (len(free), len(free))), False)
    mean = np.stack([np.bincount(of, P[free][:, k], n) / np.bincount(of, minlength=n) for k in range(3)], 1)
    moved = np.linalg.norm(mean[of] - P[free], axis=1); P[free] = mean[of]
    o = 0
    for name in by:
        m = len(by[name]) // 3
        by[name] = [round(float(x), 3) for x in P[o:o + m].ravel()]; o += m
    print("WELD feet=%d moved=%d most=%.2f" % (n, (moved > 1e-3).sum(), moved.max()))


def report(w, place):
    a, b, out, low, bad, tri, (T, M, n), R, drop = scan(w, place)
    i = np.nonzero(bad)[0]
    c = collections.defaultdict(list)
    for q in i:
        c[tuple(np.round(a[q, [0, 2]] / 24))].append(q)
    rows = sorted(c.values(), key=lambda v: -np.nansum(np.minimum(drop[v], 9)))
    for v in rows:
        d = np.nan_to_num(drop[v], nan=0); j = v[int(np.argmax(d))]
        print("TEAR %s m=%.0f drop=%.2f at=%.1f,%.1f,%.1f %s" % (place, np.linalg.norm(a[v] - b[v], axis=1).sum(), d.max(), *a[j], w.mats[M[tri[j]]]["name"].split("/")[-1]))
    if os.environ.get("BANKS"):
        fa, fb = foot(R, a[i], out[i]), foot(R, b[i], out[i]); by = collections.defaultdict(list); ends = collections.defaultdict(list)

        def lay(u, seen_from, name):
            """Four corners, wound so that they are seen from there."""
            if np.cross(u[1] - u[0], u[2] - u[0]) @ seen_from > 0:
                u = u[[0, 3, 2, 1]]
            by[name].extend(round(float(x), 2) for x in u.ravel())

        for k, q in enumerate(i):
            name = w.mats[M[tri[q]]]["name"].split("/")[-1]
            lay(np.stack([a[q], b[q], fb[k], fa[k]]), out[q] + [0, .5, 0], name)
            along = b[q] - a[q]
            ends[tuple(np.round(a[q] * 20))].append((a[q], fa[k], -along, name)); ends[tuple(np.round(b[q] * 20))].append((b[q], fb[k], along, name))
        # A slope that ends has a side, and two that part round a corner have a wedge between them:
        # without those she walked in under the slope from its end.
        for v in ends.values():
            p, f, side, name = v[0]
            if len(v) == 1 and p[1] - f[1] > 0.3:
                under = np.array([p[0], f[1], p[2]])
                lay(np.stack([p, f, (f + under) / 2, under]), side, name)
            for (p, f, _, name), (_, g, _, _) in zip(v, v[1:]):
                if np.linalg.norm(f - g) > 0.1:
                    lay(np.stack([p, f, (f + g) / 2 + [0, 0.001, 0], g]), np.array([0, 1.0, 0]), name)
        weld(by, np.concatenate([a, b]))
        json.dump(by, open(os.environ["BANKS"], "w"), separators=(",", ":"))
        print("BANKS %d slopes" % (sum(map(len, by.values())) // 12))
    return rows
