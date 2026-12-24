"""THE GROUND SHE STANDS ON AGAINST THE GROUND SHE SEES. Straight down on a fine grid over everywhere solid ground is.
  HOLE  <place> m2= at=   solid, and nothing drawn there: you see through the earth
  UNDER <place> m2= at=   the drawn ground is this far under the solid one (she floats), by=<what is solid>
  OVER  <place> m2= at=   or over it (she wades in the floor), by=<what is drawn>"""
import numpy as np
from scipy import ndimage
from .world import normals, Rays

CELL = 0.25


def spots(mask, least):
    lab, n = ndimage.label(mask, np.ones((3, 3)))
    if n == 0:
        return []
    size = ndimage.sum_labels(mask, lab, np.arange(1, n + 1))
    out = [(size[i] * CELL * CELL, lab == i + 1) for i in np.argsort(-size) if size[i] * CELL * CELL >= least]
    return out


def bounds(w, place):
    if place == "valley":
        return -128.0, -132.0, 138.0, 120.0
    T, _ = w.solid(place, 1)
    lo, hi = T.reshape(-1, 3).min(0), T.reshape(-1, 3).max(0)
    # A sea floor or a far desert goes on for ever: keep to 400 m.
    c = (lo + hi) / 2
    return max(lo[0], c[0] - 200), max(lo[2], c[2] - 200), min(hi[0], c[0] + 200), min(hi[2], c[2] + 200)


def table(w, place, jitter=0.0):
    x0, z0, x1, z1 = bounds(w, place)
    nx, nz = int((x1 - x0) / CELL), int((z1 - z0) / CELL)
    X, Z = np.meshgrid(x0 + (np.arange(nx) + 0.5) * CELL, z0 + (np.arange(nz) + 0.5) * CELL)
    o = np.stack([X.ravel(), np.zeros(X.size), Z.ravel()], 1)
    if jitter:
        o[:, [0, 2]] += np.random.default_rng(3).uniform(-CELL / 2, CELL / 2, (len(o), 2))
    box = (np.array([x0 - 1, -400, z0 - 1]), np.array([x1 + 1, 900, z1 + 1]))
    S, SW = w.solid(place, 1, lambda s: s["kind"] == "ConcavePolygon" or (s["kind"] != "WorldBoundary" and "Boundary" not in s["node"] and "Foot" not in s["node"]))
    D, DW, _, DM, _ = w.drawn(place, box=box)
    return (nx, nz, o, S, SW, D, DW, DM)


def column(R, N, o, top, deep, facing=None, most=24):
    p = o.copy(); p[:, 1] = top
    h, t = R.hits(p, np.array([0, -deep, 0.0]), most)
    y = np.where(h >= 0, top - t * deep, -np.inf)
    ny = np.where(h >= 0, N[h.clip(0), 1], 0)
    return h, y, ny


def scan(w, place, jitter=0.0):
    nx, nz, o, S, SW, D, DW, DM = table(w, place, jitter)
    sn, _ = normals(S); dn, _ = normals(D)
    top = float(min(S[:, :, 1].max(), 500)) + 1
    top = min(top, 60.0) if place == "valley" else top
    deep = top - float(S[:, :, 1].min()) + 3
    sh, sy, sny = column(Rays(S), sn, o, top, deep)
    # The floor: the topmost solid face that looks up and is not steep.
    floor = np.where(sny > 0.55, sy, -np.inf)
    k = floor.argmax(1); fy = floor[np.arange(len(o)), k]; by = SW[sh[np.arange(len(o)), k].clip(0)]
    dh, dy, dny = column(Rays(D), dn, o, top + 1, deep + 1, most=40)
    cull = np.array([{"back": 0, "none": 1, "front": 2}[m["cull"]] for m in w.mats])
    c = cull[DM[dh.clip(0)]]
    seen = (dh >= 0) & ((dny > 0.05) & (c != 2) | (c == 1) & (np.abs(dny) > 0.05))
    gap = np.where(seen, dy - fy[:, None], np.inf)
    j = np.abs(gap).argmin(1); g = gap[np.arange(len(o)), j]; what = DW[dh[np.arange(len(o)), j].clip(0)]
    ok = np.isfinite(fy)
    sh2 = (nz, nx)
    return dict(ok=ok.reshape(sh2), floor=fy.reshape(sh2), gap=g.reshape(sh2), by=by.reshape(sh2), what=what.reshape(sh2), o=o.reshape(nz, nx, 3), steep=None)


def report(w, place):
    r = scan(w, place)
    rows = []
    def tell(tag, mask, least, of):
        for m2, m in spots(mask, least)[:60]:
            q = np.argwhere(m); mid = q[np.abs(q - q.mean(0)).sum(1).argmin()]
            x, _, z = r["o"][tuple(mid)]
            rows.append(tag)
            ids, n = np.unique(r[of][m], return_counts=True); i = ids[n.argmax()]
            name = (w.solids[i]["path"] + "/" + w.solids[i]["node"]) if of == "by" else w.things[i]["path"]
            g = np.median(r["gap"][m])
            print("%s %-14s m2=%.1f at=%.1f,%.1f,%.1f gap=%.2f %s=%s" % (tag, place, m2, x, r["floor"][tuple(mid)], z, g, of, name[-70:]))
    ok, g = r["ok"], r["gap"]
    tell("HOLE", ok & (np.abs(g) > 1.5), 0.12, "by")
    tell("UNDER", ok & (g < -0.15) & (g >= -1.5), 0.5, "by")
    tell("OVER", ok & (g > 0.15) & (g <= 1.5), 0.5, "what")
    return rows
