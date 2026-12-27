#!/usr/bin/env python3
"""Adds what tools/looks_note.sh found to game/data/std_looks.json (none twice). usage: tools/looks_note.py <dir>"""
import glob, json, os, sys
book = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../game/data/std_looks.json")
key = lambda l: json.dumps(l, sort_keys=True, separators=(",", ":")).replace(".0", "")
all_ = json.load(open(book)); had = {key(l) for l in all_}; n = len(all_)
for f in sorted(glob.glob(sys.argv[1] + "/*/looks.json")):
    for l in json.load(open(f)):
        if key(l) not in had:
            had.add(key(l)); all_.append(l)
open(book, "w").write("[\n" + ",\n".join("\t" + json.dumps(l, sort_keys=True, separators=(",", ":")) for l in all_) + "\n]\n")
print("LOOKS %d -> %d" % (n, len(all_)))
