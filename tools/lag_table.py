#!/usr/bin/env python3
"""HOW LONG EVERY FRAME TAKES, IN ONE TABLE (owner 2026-12-31): each scene, minigame and big day, cold (nothing met in play is
compiled yet: a first time) and warm (a second time), from the runs of tools/hitch_run.sh. "not measured" where there is none.

  tools/lag_table.py [runs folder] [--missing] [--md]

The numbers are the time from one picture to the next in ms: middle / 99th of 100 / worst. 60 a second is 16.7, and the runs are
held there, so a middle of 16.6 is as good as it gets. Then the main thread's own work in the middle: how much of the 16.7 it uses.
Only runs made alone count (SLOT_ALONE=1 tools/slot.sh, scratchpad/gpu_queue/alone); this cannot see whether they were."""
import os, re, sys, time

HERE = os.path.dirname(os.path.dirname(os.path.realpath(__file__)))
GAME = os.path.join(HERE, "game")
RUNS = "/home/admin/Documents/filly-rancher/scratchpad/lag30/runs"
ROW = re.compile(r"^BOOK (?P<where>.*?)\s+(?P<n>\d+) frames  work (?P<work>[\d./]+)\s+gpu (?P<gpu>[\d./]+)\s+frame (?P<frame>[\d./]+)")
# Not a pony's game, though it lies with them.
NO_GAME = {"char_game", "registry", "tumble_helper"}
# Older runs name their parts themselves: which run is of what.
OLD = {"gorge": "place Ghastly Gorge", "beach": "place the beach", "balloon": "place the balloon", "vegas": "place Las Pegasus", "leaves": "game the running of the leaves",
       "dawns": "place dawn, day after day", "visits": "scene the pen visits", "pass": "scene passing ponies",
      
       "swarm": "story the parasprite swarm", "hurricane": "story the hurricane", "duel": "story the magic duel", "slumber": "story the slumber party",
       "boot": "place the first minute"}
# (came.., fix.., ..looks: every new thing in the lens was written down as they ran, --looks. Up to three times too slow.)
SKIP = re.compile(r"^came|^fix|looks$")


def read(path):
    """[(where, frames, (middle, 95, 99, worst) of the frame, of the work)] and whether the run came to its end."""
    out, whole = [], False
    for line in open(path, errors="replace"):
        m = ROW.match(line)
        if m:
            four = lambda k: [float(x) for x in m[k].split("/")]
            out.append((m["where"].strip(), int(m["n"]), four("frame"), four("work")))
        whole = whole or line.startswith("BOOK closes")
    return out, whole


def together(rows):
    """Several stretches as one: the middle by how many frames each has, 99th and worst the worst of them (never better than it was)."""
    n = sum(r[0] for r in rows)
    return {"n": n, "mid": sum(r[0] * r[1][0] for r in rows) / n, "p99": max(r[1][2] for r in rows), "worst": max(r[1][3] for r in rows),
            "work": sum(r[0] * r[2][0] for r in rows) / n}


def name_of(tag, where):
    """What the table calls it, or None for what the probe did itself (it jumps, it waits)."""
    if "PROBE" in where:
        return None
    if where == "scene":
        return "scene that was on at the start"
    if re.match(r"(game|story|scene|place|menu) ", where):
        # (The ride itself is played under a scene's lens.)
        if where == "scene hurricane:_play":
            return "story the hurricane"
        # "scene file:function" is one scene a file.
        return where.split(":")[0]
    if tag in OLD:
        return OLD[tag]
    return "other %s" % tag


def all_there_is():
    """Every one the game has, whether anybody measured it or not."""
    games = sorted(f[:-3] for f in os.listdir(GAME + "/char_games") if f.endswith(".gd") and f[:-3] not in NO_GAME)
    out = ["game " + g for g in games] + ["game the running of the leaves"]
    notes = open(GAME + "/systems/frame_notes.gd").read()
    days = notes[notes.index("const DAYS"):notes.index("## Probes that read")]
    out += ["story " + d for d in re.findall(r': \[?"([^"]+)"', days)]
    for top in ("world", "encounters", "actors", "ui"):
        for d, _, files in os.walk(os.path.join(GAME, top)):
            for f in sorted(files):
                if not f.endswith(".gd") or f.startswith("_") or f in ("ranch.gd", "staging.gd", "visit_set.gd", "visit_kit.gd", "scene_sound.gd", "camera_rig.gd"):
                    continue
                text = open(os.path.join(d, f)).read()
                if d.endswith(("/scenes", "/visits")) and "play(" in text or re.search(r"\.film\(|\.play\(\[|[Cc]inematic\w*\.play\(|\bcine\w*\.play\(|Cinematic\.shared\([^)]*\)\.play\(", text):
                    out.append("scene " + f[:-3])
    return out


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    runs = args[0] if args else RUNS
    got, broken, of = {}, [], {}
    # (The oldest first: a newer run of the same thing takes its place.)
    for f in sorted(os.listdir(runs), key=lambda f: os.path.getmtime(os.path.join(runs, f))):
        tag, _, how = f.rpartition(".")
        if how not in ("cold", "warm") or SKIP.search(tag):
            continue
        rows, whole = read(os.path.join(runs, f))
        if not whole or not rows:
            broken.append(f)
            continue
        new = {}
        for where, n, frame, work in rows:
            name = name_of(tag, where)
            if name and n >= 5:
                new.setdefault(name, []).append((n, frame, work))
        for name, stretches in new.items():
            got.setdefault(name, {})[how] = stretches
            of.setdefault(name, {})[how] = "%s %s" % (tag, time.strftime("%m-%d %H:%M", time.localtime(os.path.getmtime(os.path.join(runs, f)))))
    names = all_there_is()
    names += sorted(k for k in got if k not in names)
    cell = lambda t: "%5.1f / %5.1f / %6.1f  %4.1f" % (t["mid"], t["p99"], t["worst"], t["work"]) if t else "not measured"
    md = "--md" in sys.argv
    if md:
        print("| What | Cold: middle / 99th / worst, work | Warm: middle / 99th / worst, work | Runs |\n|---|---|---|---|")
    else:
        print("%-44s %-32s %-32s" % ("ms from picture to picture", "cold: middle / 99th / worst  work", "warm: middle / 99th / worst  work"))
    measured = 0
    for n in names:
        both = {how: together(got[n][how]) for how in got.get(n, {})}
        measured += bool(both)
        if "--missing" in sys.argv and len(both) == 2:
            continue
        c, w = cell(both.get("cold")), cell(both.get("warm"))
        which = ", ".join("%s %s" % (how, of[n][how]) for how in sorted(of.get(n, {})))
        print("| %s | %s | %s | %s |" % (n, " ".join(c.split()), " ".join(w.split()), which) if md else ("%-44s %-32s %-32s %s" % (n, c, w, which)).rstrip())
    print("\n%d of %d measured at least once." % (measured, len(names)))
    if broken:
        print("Runs that did not come to their end, and count for nothing: " + ", ".join(broken))


if __name__ == "__main__":
    main()
