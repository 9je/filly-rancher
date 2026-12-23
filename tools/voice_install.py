#!/usr/bin/env python3
"""Put the best judged take of every line into this checkout's game.

    python3 tools/voice_install.py <takes dir> <pony> <tag> [key=take ...]     (any checkout)

Reads <takes dir>/<pony>/judge.tsv. A line whose best take has a word match under 0.9 is not
installed: it is printed as WEAK, and the old take stays. key=take overrides one pick by ear.
"""
import subprocess, sys, os
D, pony, tag = sys.argv[1:4]; force = dict(a.split("=", 1) for a in sys.argv[4:])
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
seen = {}
for l in open(f"{D}/{pony}/judge.tsv"):
    c = l.rstrip("\n").split("\t")
    if c[1].split("@")[1] == tag or c[1] == force.get(c[0]): seen.setdefault(c[0], []).append(c)
n = 0
for key, rows in seen.items():
    best = next((r for r in rows if r[1] == force.get(key)), None) or next((r for r in rows if float(r[5]) >= 0.9), None)
    if best is None: print("WEAK", pony, key, rows[0][5], rows[0][-1]); continue
    subprocess.run(["bash", root + "/tools/voice_take.sh", os.path.abspath(f"{D}/{pony}/{best[1]}"), f"{pony}/{key}"], check=True, stdout=subprocess.DEVNULL); n += 1
    print("\t".join(["IN", pony] + best))
# A hair under the ceiling (tools/audio_audit.py): -1 dBFS left some at -0.8 between the samples.
print("INSTALLED", pony, tag, n, "of", len(seen))
