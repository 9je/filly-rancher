#!/usr/bin/env python3
"""What scenes/test/gait_probe.gd saw, as numbers and stick figures.
  tools/gait_report.py now.json [--was before.json] [--strip out.png --rows player:sprint,wild_lyra:wander]
skid   how fast a hoof on the ground goes over it, as a share of her speed (0 planted, 1 a sledge); cm = per footfall
rate   strides a second; down = share of a stride a hoof is on the ground; air = share with none down
reach  how far a hoof goes to and fro under her (cm); lift = how high; bob = her body up and down (cm)
pitch / nod  her body's and her head's rocking (degrees, end to end); pop = the largest turn of any joint in one frame"""
import json, sys
import numpy as np

DT = 1 / 60


def runs(mask):
    out, s = [], None
    for i, m in enumerate(mask):
        if m and s is None:
            s = i
        if not m and s is not None:
            out.append((s, i)); s = None
    if s is not None:
        out.append((s, len(mask)))
    return out


def ground(at, x100):
    return np.maximum(0, -at[..., 2] * 0.26) if x100 else np.zeros(at.shape[:-1])


def measure(fr):
    legs = np.array([f["legs"] for f in fr])            # frame, leg, joint, xyz
    at = np.array([f["at"] for f in fr]); fwd = np.array([f["fwd"] for f in fr])
    line = np.array([f["line"] for f in fr]); q = np.array([f["q"] for f in fr])
    size = fr[0]["size"]
    n = len(fr); t = n * DT
    hill = at[0, 0] > 60
    v = np.linalg.norm(np.diff(at[:, [0, 2]], axis=0), axis=1) / DT
    speed = float(np.median(v)) if n > 1 else 0
    sole = legs[:, :, 3]
    h = sole[..., 1] - ground(sole, hill)
    sv = np.linalg.norm(np.diff(sole[..., [0, 2]], axis=0), axis=2) / DT
    down = h < 0.022 * size
    both = down[1:] & down[:-1]
    skid = float(sv[both].mean() / speed) if both.any() and speed > .2 else float("nan")
    falls = [r for l in range(4) for r in runs(down[:, l]) if r[0] > 0 and r[1] < n and r[1] - r[0] > 1]
    cm = [100 * np.linalg.norm((sole[b - 1, l] - sole[a, l])[[0, 2]]) for l in range(4) for a, b in runs(down[:, l]) if a > 0 and b < n and b - a > 1]
    td = [r[0] for r in runs(down[:, 0]) if r[0] > 0]
    rate = (len(td) - 1) / ((td[-1] - td[0]) * DT) if len(td) > 2 else float("nan")
    rel = ((sole - at[:, None]) * fwd[:, None]).sum(2)
    body = line[:, 0, 1] - ground(at, hill)
    dq = 2 * np.degrees(np.arccos(np.clip(np.abs((q[1:] * q[:-1]).sum(2)), 0, 1))) if n > 1 else np.zeros((1, 1))
    clips = {}
    for f in fr: clips[f["clip"] or "-"] = clips.get(f["clip"] or "-", 0) + 1
    order, last = [], None
    for f in fr:
        if f["clip"] != last: order.append(f["clip"] or "-"); last = f["clip"]
    return dict(speed=speed, rate=rate, skid=skid, cm=float(np.mean(cm)) if cm else float("nan"), down=float(down.mean()),
                air=float((~down.any(1)).mean()), reach=100 * float(np.ptp(rel, axis=0).mean()), lift=100 * float(h.max(0).mean()),
                low=100 * float(h.min()), bob=100 * float(np.ptp(body)), pitch=float(np.ptp([f["pitch"] for f in fr])),
                nod=float(np.ptp([f["head"] for f in fr])), pop=float(dq.max()),
                scale=float(np.median([f["scale"] for f in fr])), clips="/".join(order[:7]))


COLS = ["speed", "scale", "rate", "skid", "cm", "down", "air", "reach", "lift", "low", "bob", "pitch", "nod", "pop"]


def table(d):
    out = {}
    for key, fr in d.items():
        ph = []
        for f in fr:
            if f["ph"] not in ph: ph.append(f["ph"])
        for p in ph:
            out[key + ":" + p] = measure([f for f in fr if f["ph"] == p])
    return out


def strip(d, rows, path, count=12):
    from PIL import Image, ImageDraw
    W, H, S = 150, 190, 78
    img = Image.new("RGB", (W * count + 90, H * len(rows)), "white"); dr = ImageDraw.Draw(img)
    cols = ["#1f5fbf", "#9cc3f5", "#c0392b", "#f2aaa2"]
    for ri, row in enumerate(rows):
        name, _, opt = row.partition("@")
        key, ph = name.split(":")
        fr = [f for f in d[key] if f["ph"] == ph]
        # One stride from the middle, or `@from+step` frames.
        if opt:
            a, step = opt.split("+"); a, step = int(a), float(step)
        else:
            m = measure(fr); rate = m["rate"] if m["rate"] == m["rate"] else 1.5
            a = len(fr) // 2; step = 60 / rate / count
        dr.text((4, ri * H + 8), row.replace(":", "\n"), fill="black")
        for c in range(count):
            f = fr[min(len(fr) - 1, int(round(a + c * step)))]
            at, fw = np.array(f["at"]), np.array(f["fwd"]); s = S / f["size"]
            def pt(p):
                p = np.array(p) - at
                return (90 + c * W + W * .45 + float(p @ fw) * s, ri * H + H - 22 - float(p[1]) * s)
            y0 = ri * H + H - 22
            dr.line([(90 + c * W, y0), (90 + (c + 1) * W - 6, y0)], fill="#bbbbbb")
            for l in (1, 3, 0, 2):
                pts = [pt(p) for p in f["legs"][l]]
                hipj = pt(f["line"][1] if l < 2 else f["line"][0])
                dr.line([hipj] + pts, fill=cols[l], width=5 if l in (0, 2) else 4, joint="curve")
            ln = [pt(p) for p in f["line"]]
            dr.line(ln, fill="black", width=5, joint="curve")
            x, y = ln[3]; nx, ny = ln[4]
            dr.ellipse([x - 20, y - 38, x + 20, y + 2], outline="black", width=2); dr.line([(x, y - 14), (nx, ny)], fill="black", width=3)
            if f["tail"]: dr.line([ln[0]] + [pt(p) for p in f["tail"][:5]], fill="#8e44ad", width=3)
            dr.text((94 + c * W, ri * H + 4), "%s %.2f" % (f["clip"], f["pos"]), fill="#666666")
    img.save(path)


if __name__ == "__main__":
    a = sys.argv[1:]
    opt = lambda k: a[a.index(k) + 1] if k in a else None
    d = json.load(open(a[0]))
    now = table(d); was = table(json.load(open(opt("--was")))) if opt("--was") else {}
    if opt("--strip"):
        strip(d, opt("--rows").split(","), opt("--strip")); sys.exit()
    print("%-26s" % "" + "".join("%7s" % c for c in COLS) + "  clips")
    for k, m in now.items():
        for tag, r in (("was ", was.get(k)), ("", m)):
            if r: print("%-26s" % (tag + k) + "".join("%7.2f" % r[c] for c in COLS) + "  " + r["clips"])
