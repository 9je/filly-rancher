#!/usr/bin/env python3
"""WHERE A FRAME'S DRAWS COME FROM: adds up what game/scenes/test/draw_book.gd --names wrote.
usage: tools/draw_table.py <view>_<time>.json [--by=root|mesh|mat] [--top=30]
A solid surface with an ink line is a draw in the picture and one for its line; each square of the sun's shadow it
stands in is another. (The depth pass draws every solid surface once more; the engine does not count it.)"""
import collections, json, re, sys

args = [a for a in sys.argv[1:] if not a.startswith("--")]
opt = dict(a[2:].split("=") for a in sys.argv[1:] if a.startswith("--") and "=" in a)
by, top = opt.get("by", "root"), int(opt.get("top", 30))


def root_of(path):
    p = path.split("/")
    p = p[1:] if len(p) > 1 else p
    name = [re.sub(r"[@\d]+", "#", x) for x in p]
    if name[0] in ("Rnl", "ValleyFrame", "Buildings", "Plots", "Strip", "People"):
        return "/".join(name[:3 if name[0] == "Rnl" else 2])
    return name[0]


for f in args:
    rows = json.load(open(f))
    tot = collections.defaultdict(lambda: [0, 0, 0, 0, 0])
    for r in rows:
        key = root_of(r["n"]) if by == "root" else re.sub(r"[@\d]+", "#", r["n"].split("/")[-1])
        t = tot[key]
        t[0] += 1
        if 0 in r["p"]:
            t[1] += r["s"] + r["o"]
            t[4] += r["t"] * r["k"] * (1 + (r["o"] > 0))
        t[2] += r["s"] * len([p for p in r["p"] if p > 0])
        t[3] += r["s"]
    print(f, "seen", sum(t[1] for t in tot.values()), "shadow", sum(t[2] for t in tot.values()))
    for k, t in sorted(tot.items(), key=lambda e: -(e[1][1] + e[1][2]))[:top]:
        print("  %-46s things %4d  seen %4d  shadow %4d  tris %6dk" % (k[:46], t[0], t[1], t[2], t[4] / 1000))
