#!/usr/bin/env python3
"""THE FIRST TIME A THING HAPPENS IN A PONY'S GAME, best of three (lag 1A). Every game, both turns, played to its last bow by
games_left_probe.gd --how=first --as-seen, a new engine for every six games, so nothing is warm that would not be.

  tools/quiet.sh python3 tools/first_ticks.py [ponies,comma | all] [--runs=3] [--over=8] [--out=<dir>]

A thing that is slow only once in three runs was the PC, not the game: what is told is the n-th dearest tick of each run, and
the least of those three, with what the engine says it was made of. (Who exactly: tools/frame_profile.py round the same probe.)
"""
import os, re, subprocess, sys, tempfile, glob
from concurrent.futures import ThreadPoolExecutor
here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
opt = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--"))
names = [a for a in sys.argv[1:] if not a.startswith("--")]
runs, over = int(opt.get("runs", 3)), float(opt.get("over", 8))
out = opt.get("out") or tempfile.mkdtemp(prefix="first_")
os.makedirs(out, exist_ok=True)
skip = {"char_game", "registry", "tumble_helper", "kerfuffle", "pinkamena"}
if names and names[0] != "all":
    ids = names[0].split(",")
else:
    ids = sorted(os.path.basename(f)[:-3] for f in glob.glob(here + "/game/char_games/*.gd") if os.path.basename(f)[:-3] not in skip)
sets = [ids[i:i + 6] for i in range(0, len(ids), 6)]

def go(job):
    r, k = job
    box = tempfile.mkdtemp(prefix="first_sb_")
    f = f"{out}/r{r}_{k}.out"
    with open(f, "w") as o:
        subprocess.run([here + "/tools/bin/godot", "--headless", "--audio-driver", "Dummy", "--fixed-fps", "60", "--log-file", box + "/g.log",
            "--path", "game", "-s", "res://scenes/test/games_left_probe.gd", "--", "--as-seen", "--how=first", "--over=4", "--ponies=" + ",".join(sets[k])],
            cwd=here, env=dict(os.environ, XDG_DATA_HOME=box), stdin=subprocess.DEVNULL, stdout=o, stderr=subprocess.STDOUT, timeout=2400)
    return f

with ThreadPoolExecutor(int(opt.get("jobs", 2))) as ex:
    list(ex.map(go, [(r, k) for r in range(runs) for k in range(len(sets))]))
seen, notes = {}, set()
for r in range(runs):
    for f in glob.glob(f"{out}/r{r}_*.out"):
        for l in open(f, errors="replace"):
            m = re.match(r"FIRST (\S+) (\d) ([\d.]+) at ([\d.]+) (.*)", l)
            if m:
                seen.setdefault((m[1], m[2]), {}).setdefault(r, []).append((float(m[3]), m[4], m[5]))
            if l.startswith("FIRST_WORST") and " won" not in l.replace("not won", ""):
                notes.add(l.strip())
            if "SCRIPT ERROR" in l:
                notes.add(l.strip())
rows = []
for who, by in seen.items():
    lists = [sorted(by.get(r, []), reverse=True) for r in range(runs)]
    for n in range(min(map(len, lists))):
        best = min((l[n] for l in lists), key=lambda x: x[0])
        if best[0] >= over:
            rows.append((best[0], *who, best[1], best[2]))
for ms, who, turn, at, what in sorted(rows, reverse=True):
    print(f"{ms:6.1f} ms  {who} {turn}  at {at} s  {what}")
print(f"{len(rows)} ticks over {over:g} ms in {len(ids)} games, best of {runs}. Lines: {out}")
for n in sorted(notes):
    print("NOTE", n)
