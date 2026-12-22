#!/usr/bin/env python3
"""Install the best take of every generated line.

    python3 tools/voice_pick.py <out dir> <pony> [key ...]     e.g. .../home/out/trixie_cab trixie

scores.tsv rows: key, file, word match 0..1, seconds, what was heard. A take under 0.75 is never
installed (it says something else): the line stays silent and is printed as MISSING. Among the good
ones: the mood that came out right most often, then the middle length (neither rushed nor dragged).
"""
import collections
import re
import subprocess
import sys

out, pony, only = sys.argv[1], sys.argv[2], sys.argv[3:]
rows = collections.OrderedDict()
for line in open(out + "/scores.tsv"):
    key, name, score, secs = line.rstrip("\n").split("\t")[:4]
    rows.setdefault(key, []).append((float(score), float(secs), name))
for key, takes in rows.items():
    if only and key not in only:
        continue
    top = max(t[0] for t in takes)
    good = [t for t in takes if t[0] >= max(0.75, top - 0.01)]
    if not good:
        print("MISSING", pony, key, "best", top)
        continue
    mood = lambda t: re.sub(r"\d+_\d+\.wav$", "", t[2])
    counts = collections.Counter(map(mood, good))
    best = max(counts.values())
    pick = sorted((t for t in good if counts[mood(t)] == best and mood(t) == next(m for m in map(mood, good) if counts[m] == best)), key=lambda t: t[1])
    subprocess.run(["bash", "tools/voice_take.sh", "%s/%s" % (out, pick[len(pick) // 2][2]), "%s/%s" % (pony, key)], check=True)
