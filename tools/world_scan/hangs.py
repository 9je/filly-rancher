"""WHAT HANGS IN THE AIR: a small thing whose foot is on nothing (a crate stacked on two that were moved apart), and what is
sunk to its middle. Under the lowest part of each copy, how far down is the next thing drawn, and does it bear its middle.
  HANG <place> <thing>#<copy> gap= h= at=     the nearest thing under any of its feet is this far down
  TIPS <place> ...                           something is under a corner of it and nothing under the most of it"""
import numpy as np
from .world import Rays

AIR = ("cloud", "balloon", "bird", "leaf", "petal", "flag", "banner", "sun", "moon", "rim", "ridge", "backdrop", "sky", "light", "lamp", "glow", "smoke", "bubble", "butterfl", "sign", "rail", "mote", "halo", "npc", "pony", "tree", "bush", "flower", "rose", "bat", "gull", "text", "marker", "ring", "cap", "ground")


def report(w, place, most=7.0):
    T, W, C, M, _ = w.drawn(place)
    R = Rays(T); rows = []
    for i, t in enumerate(w.things):
        name = (t["path"] + " ".join(w.mats[m]["name"] for m in t["mats"])).lower()
        if t["place"] != place or any(k in name for k in AIR):
            continue
        v = [w.raw(a, k * 3).reshape(-1, 3) for a, k, u in w.meshes[t["mesh"]]["parts"] if k]
        if not v:
            continue
        v = np.concatenate(v); v = v[::max(1, len(v) // 6000)]
        for c, m in enumerate(t["xf"]):
            m = np.array(m); p = v @ m[:9].reshape(3, 3) + m[9:]; lo, hi = p.min(0), p.max(0); s = hi - lo
            if max(s[0], s[2]) > most or max(s) < 0.3 or s[1] < 0.15:
                continue
            foot = p[p[:, 1] < lo[1] + 0.06 * s[1] + 0.02]
            foot = foot[:: max(1, len(foot) // 40)]
            o = foot + [0, 0.06, 0]
            h, d = R.hits(o, np.array([0, -4.0, 0]), 24)
            own = (h >= 0) & (W[h.clip(0)] == i) & (C[h.clip(0)] == c)
            g = np.where((h >= 0) & ~own, d * 4.0 - 0.06, np.inf).min(1)
            if g.min() > 0.12:
                rows.append(("HANG", g.min(), t["path"][-60:] + ("[%s]" % w.mats[t["mats"][0]]["name"].split("/")[-1] if "@" in t["path"][-26:] else ""), c, s[1], lo + s / 2))
            elif (g > 0.15).mean() > 0.6 and np.median(g) > 0.2:
                rows.append(("TIPS", np.median(g), t["path"][-60:] + ("[%s]" % w.mats[t["mats"][0]]["name"].split("/")[-1] if "@" in t["path"][-26:] else ""), c, s[1], lo + s / 2))
    for kd, g, nm, c, h, at in sorted(rows, key=lambda q: (q[0], -q[1])):
        print("%s %-13s %s#%d gap=%.2f h=%.2f at=%.1f,%.1f,%.1f" % (kd, place, nm, c, g, h, *at))
    return rows
