#!/usr/bin/env python3
"""WHAT THE SOAK BOTS FOUND (tools/soak.sh), to be read by the owner.
   tools/soak_report.py [--hours 14] [--build 45ef6fab] [--all] [log ...]
Hours by platform, how the runs ended, every fault ONCE (how often, where and when it came first, and the line that plays that run again),
the places reached, the ponies' games won and lost, and memory from runs of over 20 minutes only. --all: no list cut short."""
import argparse, collections, glob, json, os, re, time

RUNS = "/home/admin/Documents/filly-rancher/scratchpad/soak/runs"
p = argparse.ArgumentParser()
p.add_argument("logs", nargs="*")
p.add_argument("--hours", type=float, default=14.0, help="logs written to in the last so many hours")
p.add_argument("--build", default="")
p.add_argument("--all", action="store_true")
a = p.parse_args()
logs = a.logs or [f for f in glob.glob(RUNS + "/*.log") if time.time() - os.path.getmtime(f) < a.hours * 3600]

# Lines the engine or the game says on the way: errors, but not the ones that only having no screen makes.
ERR = re.compile(r"^(?:SCRIPT ERROR|USER ERROR|USER SCRIPT ERROR|ERROR|Unhandled exception|malloc|free\(\)|corrupted|double free)", re.I)
HEADLESS = ("texture_2d_get", "Parameter \"t\" is null", "mode_get", "servers/rendering/dummy", "Not supported by this display server")
NAMES = {"linux": "Linux", "wine": "Windows (under Proton)", "debug": "Linux, debug (names script errors)"}
PLACES = ["Palace", "Cloudsdale", "Appleloosa", "CrystalCaves", "DeepEverfree", "TideBeach", "GhastlyGorge", "LasPegasus", "Canterlot", "RainbowFactory"]
# (Growth is measured from the tenth minute on, before it the valley is still filling; and only in runs this long.)
MEM_MIN, MEM_FROM = 20, 10


def js(line):
    try:
        return json.loads(line[line.index("{"):])
    except ValueError:
        return {}


class Run:
    def __init__(self, log, lines):
        self.log = log
        head = next((l for l in lines if l.startswith("SOAK_RUN")), "")
        m = re.search(r"SOAK_RUN \S+ \S+ (\w+) bot (\d+) seed (\d+) secs (\d+) from (.+?) build (\S+)(?: jumps (\d))?(?: args (.*))?$", head)
        self.os, self.bot, self.seed, self.secs, self.start, self.build, self.jumps, self.args = m.groups() if m else ("?", "?", "?", "1200", "new", "?", "0", "")
        # A save it went on from lies beside the log; the one it came from may be gone by now.
        save = log[:-4] + ".save.json"
        if os.path.exists(save):
            self.start = os.path.abspath(save)

    def again(self):
        out = "SOAK_SEED=%s SOAK_SECS=%s SOAK_JUMPS=%s SOAK_FROM=%s" % (self.seed, self.secs, self.jumps or 0, self.start)
        if self.args:
            out += ' SOAK_ARGS="%s"' % self.args
        return out + " tools/soak.sh 2 1 debug"


ends, secs, seen, builds, talked, days = (collections.Counter() for _ in range(6))
won, lost, landed, missed, entered = (collections.Counter() for _ in range(5))
found, growth, short, peak, game_s, watched, running, starts, jumpers, tried, read = {}, [], 0, (0, ""), 0.0, 0.0, 0, 0, 0, 0, 0


def clock(day, hour):
    return "" if day in (None, "") else "day %s, %d:%02d into it" % (day, int(hour or 0) // 60, int(hour or 0) % 60)


def note(rank, rule, what, run, line, scene, did, jump, more=""):
    f = found.setdefault((rule, what), {"rank": rank, "n": 0, "runs": set(), "run": run, "line": line, "scene": scene, "did": did, "jump": jump, "more": more})
    f["n"] += 1
    f["runs"].add(run.log)


for log in sorted(logs):
    try:
        lines = [l.rstrip("\r") for l in open(log, errors="replace").read().split("\n")]
    except OSError:
        continue
    run = Run(log, lines)
    if a.build and not run.build.startswith(a.build):
        continue
    # (Broken on purpose, to try the watch itself: only when asked for by name.)
    if not a.logs and any("breaks on purpose" in l for l in lines):
        tried += 1
        continue
    read += 1
    jumpers += run.jumps == "1"
    mem, last_min, did, scene, jump, pend, counted, playing = [], {}, "", "", "", False, False, ""
    for i, l in enumerate(lines):
        if l.startswith("SOAK_START"):
            mem, last_min, did, scene, jump, pend, counted, playing = [], {}, "", "", "", True, False, ""
            starts += 1
        elif l.startswith("SOAK_DID"):
            w = l.split(" ", 2)
            did = w[2] if len(w) > 2 else ""
            if did[:3] == "in " and did[3:] in PLACES:
                entered[did[3:]] += 1
            m = re.match(r"(?:watches|skips|mashes) a scene \((.*)\)", did)
            scene = m.group(1) if m else ("" if not did.startswith(("holds Escape", "presses pause in")) else scene)
            m = re.match(r"(?:plays|quits midway|mashes at|stands about in) (\S+)'s game", did)
            if m:
                playing = m.group(1)
            elif did.startswith("won "):
                won[did[4:]] += 1
                playing = ""
            elif re.match(r"leaves (\S+)'s game", did):
                lost[re.match(r"leaves (\S+)'s game", did).group(1)] += 1
                playing = ""
        elif l.startswith("SOAK_JUMPED"):
            w = l.split()
            (landed if w[4] == "ok" else missed)[w[2] + " " + w[3]] += 1
        elif l.startswith("SOAK_JUMP "):
            jump = " ".join(l.split()[2:4])
        elif l.startswith("SOAK_MIN"):
            last_min = js(l)
            if "day" in last_min:
                days[last_min["day"]] += 1
        elif l.startswith("SOAK_RSS"):
            w = l.split()
            if len(w) == 3 and w[2].isdigit():
                mem.append((int(w[1]), int(w[2])))
                peak = max(peak, (int(w[2]), run.seed))
        elif l.startswith("SOAK_SEEN"):
            d = js(l)
            game_s += d.get("game_s", 0)
            counted = True
            for k, v in d.items():
                if isinstance(v, (int, float)) and k not in ("real", "game_s"):
                    seen[k] += v
            for k, v in d.get("talked", {}).items():
                talked[k] += v
        elif l.startswith("WATCH_BAD"):
            d = js(l)
            note(1, d.get("rule", "?"), d.get("what", l[:80]), run, d, scene, did, jump, json.dumps(d["more"]) if d.get("more") else "")
        elif l.startswith("SOAK_BAD"):
            d = js(l)
            note(1, "the bot", d.get("what", l[:80]), run, d, scene, did, jump, json.dumps(d["more"]) if d.get("more") else "")
        elif l.startswith("WATCH_SUM"):
            watched += js(l).get("seconds", 0)
        elif ERR.match(l) and "SOAK" not in l and not any(h in l + (lines[i + 1] if i + 1 < len(lines) else "") for h in HEADLESS):
            script = "SCRIPT" in l
            own = []
            for x in lines[i + 1:i + 14]:
                if re.match(r"[A-Z]", x):
                    break
                own.append(x)
            at = next((m.group(1) for x in own for m in [re.search(r"((?:res://|/)[^\s():]+\.gd:\d+)", x)] if m), lines[i + 1].strip()[:90] if i + 1 < len(lines) else "")
            # (The engine names no time: the last minute's line and the last thing done do.)
            note(1 if script else 3, "script error" if script else "engine", re.sub(r"0x[0-9a-f]+|\b\d{4,}\b" if script else r"0x[0-9a-f]+|\d+", "#", l)[:140] + "  " + at, run, dict(last_min, about=True), scene, did, jump)
        elif l.startswith("SOAK_END"):
            d, pend = js(l), False
            how = d.get("how", "?")
            ends[how] += 1
            secs[d.get("os", "?")] += d.get("secs", 0)
            builds[d.get("build", "?")] += 1
            if not counted:
                game_s += last_min.get("t", 0)
            if how != "ok":
                # (What the engine wrote as it went down: from handle_crash on, the script's own lines of it.)
                last = lines[max(0, i - 120):i]
                down = next((k for k, x in enumerate(last) if x.startswith(("handle_crash", "SOAK_FROZEN"))), None)
                last = last[down:] if down is not None else last[-20:]
                tail = [x.strip() for x in last if re.match(r"handle_crash|SOAK_FROZEN|Unhandled|malloc|free\(\)|corrupted|double free", x) or re.search(r"\.gd:\d+", x)]
                tail += [x.strip() for x in last if "SOAK_THREAD" in x][:4]
                note(0, how.upper(), "code %s %s" % (d.get("code"), d.get("signal")), run, dict(last_min, about=True, secs=d.get("secs")), scene, did, jump, " / ".join(tail[:6]))
            if d.get("secs", 0) <= MEM_MIN * 60:
                short += 1
            else:
                late = [x for x in mem if x[0] >= MEM_FROM]
                if len(late) >= 8:
                    n = len(late); mx = sum(x for x, _ in late) / n; my = sum(y for _, y in late) / n
                    growth.append((60 * sum((x - mx) * (y - my) for x, y in late) / max(1e-9, sum((x - mx) ** 2 for x, _ in late)), late[0][1], late[-1][1], d["secs"] // 60, run))
    if pend:
        running += 1
        if not counted:
            game_s += last_min.get("t", 0)

total = sum(secs.values())
print("SOAK: random players in the built game, build %s" % (" ".join(builds) or "-"))
print("\nPLAYED %.1f hours in %d starts" % (total / 3600, starts))
for k, v in secs.most_common():
    print("  %5.1f h  %s" % (v / 3600, NAMES.get(k, k)))
print("  ended: %s%s%s" % (", ".join("%d %s" % (v, "as it should" if k == "ok" else k) for k, v in ends.most_common()) or "none",
      "; %d still going, or cut off" % running if running else "", "; %d of %d runs jump about" % (jumpers, read) if jumpers else ""))
if tried:
    print("  (%d runs broken on purpose, to try the watch, are left out)" % tried)
if game_s > 60 and not watched:
    print("  WARNING: the game was not watching itself in any of these (no WATCH_SUM)")

rows = sorted(found.items(), key=lambda kv: (kv[1]["rank"], -len(kv[1]["runs"]), -kv[1]["n"]))
print("\n%s" % ("FAULTS: %d different" % len(rows) if rows else "FAULTS: none"))
cut = None if a.all else 25
for n, ((rule, what), f) in enumerate(rows[:cut], 1):
    d, run = f["line"], f["run"]
    print("\n%d. [%s] %s" % (n, rule, what))
    print("   %d time%s in %d run%s" % (f["n"], "s" * (f["n"] != 1), len(f["runs"]), "s" * (len(f["runs"]) != 1)))
    where = d.get("where")
    about = "in the minute after " if d.get("about") else ""
    at = [x for x in ["%s%s s into the run" % (about, d.get("t")) if d.get("t") is not None else ("%s s into the run" % d["secs"] if d.get("secs") else "in its first minute"),
          clock(d.get("day"), d.get("hour")), "at " + ", ".join("%g" % v for v in where) if isinstance(where, list) else "", "in " + d["place"] if d.get("place") else ""] if x]
    print("   first: seed %s, %s" % (run.seed, "; ".join(at)))
    said = d["scene"] if isinstance(d.get("scene"), str) and d["scene"] else (f["scene"] if d.get("scene") is True or not d.get("scene") and d.get("about") else "")
    print("   scene: %s; the bot: %s%s%s" % (said or "none", f["did"][:90], "; menu " + d["menu"] if d.get("menu") else "", "; it had jumped to the %s" % f["jump"] if f["jump"] else ""))
    if f["more"]:
        print("   more: %s" % f["more"][:420])
    print("   again: %s" % run.again())
    print("   log: %s" % os.path.basename(run.log))
if cut and len(rows) > cut:
    print("\n... and %d more (--all)" % (len(rows) - cut))

if starts:
    s = lambda pre: sum(v for k, v in seen.items() if k.startswith(pre))
    print("\nPLACES reached")
    for x in PLACES:
        j = landed["place " + x]
        n = max(j, entered[x])
        print("  %-15s %s" % (x, "%d time%s%s" % (n, "s" * (n > 1), ", %d by a jump" % j if j else "") if n else "NEVER"))
    other = sorted(k[6:] for k in seen if k.startswith("place ") and k[6:] not in PLACES)
    if other:
        print("  also " + ", ".join(other))
    g = lambda c: ", ".join("%s%s" % (k, " %d" % v if v > 1 else "") for k, v in c.most_common()) or "none"
    print("\nGAMES with ponies: %d won, %d lost or left" % (sum(won.values()), sum(lost.values())))
    print("  won:  %s\n  left: %s" % (g(won), g(lost)))
    if landed or missed:
        print("\nJUMPS: %d landed (%d stories, %d games, %d places)%s" % (sum(landed.values()), *(sum(v for k, v in landed.items() if k.startswith(w)) for w in ("story", "game", "place")),
              "; did not land: " + g(missed) if missed else ""))
    print("\nALSO: %d talks with %d ponies, %d scenes, %d pauses, %d menus, %d nights slept, %d loads, days %s" % (seen["talks"], len(talked), s("scenes "), s("pause over"), s("menu "),
          seen["nights"], seen["loads"] + s("left by a load"), "%d to %d" % (min(days), max(days)) if days else "-"))
if peak[0]:
    print("\nMEMORY: at most %d MB (seed %s)" % peak)
    growth.sort(key=lambda x: -x[0])
    for g_, b, e, m, run in growth[:cut and 6]:
        print("  %+5.0f MB an hour: %d to %d MB, a run of %d min on %s, seed %s" % (g_, b, e, m, run.os, run.seed))
    if growth:
        print("  (a slope from the tenth minute on; in a run of under 40 minutes the valley may still be filling)")
    if not growth:
        print("  growth: no run of over %d minutes yet" % MEM_MIN)
    elif short:
        print("  (%d runs of %d minutes or less are not counted for growth.)" % (short, MEM_MIN))
