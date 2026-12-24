"""WHERE SHE CAN STAND, from everything solid: half metre cells, several floors deep, walked from where she comes in.
  FALL <place> m2= at=   she can step there and nothing is under her
  OUT  <place> m2= at=   she can get past the wall that holds the edge (valley)"""
import os, pickle
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import breadth_first_order
from .world import Rays, normals
from .ground import spots

CELL = 0.5
BODY = 0.42
HOP = 1.0  # a standing jump is 0.9 m
LEVELS = 5


def grid(w, place):
    if place == "valley":
        return -130.0, -134.0, 140.0, 122.0
    T, _ = w.solid(place, 3)
    v = T.reshape(-1, 3); x, _, z = w.starts[place]
    lo, hi = np.percentile(v[:, [0, 2]], 0.5, 0), np.percentile(v[:, [0, 2]], 99.5, 0)
    return max(lo[0] - 4, x - 220), max(lo[1] - 4, z - 220), min(hi[0] + 4, x + 220), min(hi[1] + 4, z + 220)


def walk(w, place, locked=False):
    f = os.path.join(w.dir, "reach_%s.pkl" % place)
    if os.path.exists(f):
        return pickle.load(open(f, "rb"))
    # A little off the round numbers: the ground is cut along them, and a ray down a cut finds neither side.
    x0, z0, x1, z1 = np.add(grid(w, place), 0.0137)
    nx, nz = int((x1 - x0) / CELL), int((z1 - z0) / CELL)
    S, SW = w.solid(place, 3, None if locked else lambda s: "Fence_" not in s["path"])
    n, _ = normals(S); both = np.array([bool(s["both"]) for s in w.solids])
    R = Rays(S)
    X, Z = np.meshgrid(x0 + (np.arange(nx) + 0.5) * CELL, z0 + (np.arange(nz) + 0.5) * CELL)
    o = np.stack([X.ravel(), np.full(X.size, 70.0 if place == "valley" else S[:, :, 1].max() + 1), Z.ravel()], 1)
    lim = float(S[:, :, 1].min()) - 2; deep = o[0, 1] - lim
    h, t = R.hits(o, np.array([0, -deep, 0]), 40)
    y = np.where(h >= 0, o[0, 1] - t * deep, -np.inf); ny = np.where(h >= 0, n[h.clip(0), 1], 0)
    # Steep ground (over 45 degrees) counts too: she can only slide down it.
    ny = np.where(both[SW[h.clip(0)]], np.abs(ny), ny)
    up = (ny > 0.05) & (h >= 0)
    q = np.argsort(np.where(up, -y, np.inf), 1)[:, :LEVELS]
    F = np.take_along_axis(np.where(up, y, -np.inf), q, 1); by = np.take_along_axis(SW[h.clip(0)], q, 1); flat = np.take_along_axis(ny, q, 1) > 0.70
    ok = np.isfinite(F)
    c, l = np.nonzero(ok); fy = F[c, l]; fb = by[c, l]; st = ~flat[c, l]
    p = np.stack([o[c, 0], fy + 0.62, o[c, 2]], 1)
    clear = np.ones(len(c), bool)
    head, _ = R.hits(p - [0, .25, 0], np.array([0, 0.95, 0.0]), 1); clear &= head[:, 0] < 0
    for a in range(8):
        d = np.array([np.cos(a * np.pi / 4), 0, np.sin(a * np.pi / 4)]) * BODY
        hh, _ = R.hits(p, d, 1); clear &= hh[:, 0] < 0
    clear |= st
    A = np.where(ok, F, -np.inf)
    c, l, fy, fb, st = c[clear], l[clear], fy[clear], fb[clear], st[clear]
    num = np.full((nx * nz, LEVELS), -1); num[c, l] = np.arange(len(c)); H = np.full((nx * nz, LEVELS), -np.inf); H[c, l] = fy
    a_, b_ = [], []; fall = np.zeros(len(c), bool)
    cx, cz = c % nx, c // nx
    for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        x, z = cx + dx, cz + dz; ins = (x >= 0) & (x < nx) & (z >= 0) & (z < nz)
        m = np.nonzero(ins)[0]; to = z[m] * nx + x[m]
        # Onto the highest floor she can hop to, or the next one down; if there is no room on it, not at all.
        hh = np.where(A[to] <= fy[m][:, None] + HOP, A[to], -np.inf); k = hh.argmax(1); good = np.isfinite(hh[np.arange(len(m)), k]); tn = num[to, k]; up_ = H[to, k] - fy[m]
        good &= (tn >= 0) & ~((st[m] | st[tn]) & (up_ > 0.05))
        # And nothing upright between here and there.
        gi = np.nonzero(good)[0]; i = m[gi]; top = np.maximum(fy[i], fy[tn[gi]]) + 0.35
        wall, _ = R.hits(np.stack([o[c[i], 0], top, o[c[i], 2]], 1), np.array([dx, 0, dz]) * CELL, 1); good[gi[wall[:, 0] >= 0]] = False
        a_.append(m[good]); b_.append(num[to[good], k[good]])
        none = ~ok[to].any(1)
        if none.any():
            i = m[none]; pp = np.stack([o[c[i], 0], fy[i] + 0.62, o[c[i], 2]], 1)
            hh, _ = R.hits(pp, np.array([dx, 0, dz]) * (CELL + BODY), 1); fall[i[hh[:, 0] < 0]] = True
    G = coo_matrix((np.ones(sum(map(len, a_))), (np.concatenate(a_), np.concatenate(b_))), (len(c), len(c))).tocsr()
    sx, sy, sz = w.starts[place]; s = np.argmin((o[c, 0] - sx) ** 2 + (o[c, 2] - sz) ** 2 + (fy - sy) ** 2 + 99 * st)
    got = np.zeros(len(c), bool); order, back = breadth_first_order(G, s, True, True); got[order] = True
    r = dict(nx=nx, nz=nz, x0=x0, z0=z0, cell=c, level=l, y=fy, by=fb, got=got, fall=fall & got, steep=st, xz=o[:, [0, 2]], back=back)
    pickle.dump(r, open(f, "wb"))
    return r


def way(r, i, most=400):
    """How she got to node i: the places on the way, last first."""
    out = []
    while i >= 0 and len(out) < most:
        out.append((r["xz"][r["cell"][i], 0], r["y"][i], r["xz"][r["cell"][i], 1])); i = r["back"][i]
    return np.array(out)


def stand(r):
    """The places she can be, (n, 3)."""
    g = r["got"] & ~r["steep"]
    return np.stack([r["xz"][r["cell"][g], 0], r["y"][g], r["xz"][r["cell"][g], 1]], 1)


def report(w, place):
    r = walk(w, place); g = r["got"]
    print("REACH %s cells=%d of %d (%.0f m2)" % (place, g.sum(), len(g), len(np.unique(r["cell"][g])) * CELL * CELL))
    out = []
    m = np.zeros(r["nx"] * r["nz"], bool); m[r["cell"][r["fall"]]] = True
    m = m.reshape(r["nz"], r["nx"])
    for a, k in spots(m, 0.0)[:40]:
        q = np.argwhere(k)[k.sum() // 2]; i = q[0] * r["nx"] + q[1]; y = r["y"][(r["cell"] == i) & r["fall"]]
        out.append(1); print("FALL %s cells=%d at=%.1f,%.1f,%.1f" % (place, k.sum(), r["xz"][i, 0], y[0], r["xz"][i, 1]))
        if os.environ.get("WAY"):
            print(way(r, np.nonzero((r["cell"] == i) & r["fall"])[0][0], 60).round(1).tolist())
    return out
