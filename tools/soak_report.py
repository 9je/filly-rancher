#!/usr/bin/env python3
"""WHAT THE SOAK BOTS FOUND (tools/soak.sh), on one screen.
   tools/soak_report.py [--hours 12] [--build 01f20825] [--all] [log ...]
Hours played, starts, crashes and freezes with where to look, every WATCH_BAD, SOAK_BAD and script error as rule + what, worst first,
how much of the game the bots got to, and what memory did. --all: no line left out."""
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
ERR = re.compile(r"^(?:SCRIPT ERROR|USER ERROR|USER SCRIPT ERROR|ERROR|Unhandled exception|handle_crash|malloc|free\(\)|corrupted|double free)", re.I)
HEADLESS = ("texture_2d_get", "Parameter \"t\" is null", "mode_get", "servers/rendering/dummy", "Not supported by this display server")


def js(line):
    try:
        return json.loads(line[line.index("{"):])
    except ValueError:
        return {}


ends, starts, secs = collections.Counter(), 0, collections.Counter()
game_s, found, broke, seen, builds = 0.0, {}, [], collections.Counter(), collections.Counter()
talked, growth, peak, sums, running, days = collections.Counter(), [], 0, collections.Counter(), 0, set()


def note(rank, rule, what, log, seed, line, sample=""):
    k = (rule, what)
    if k not in found:
        found[k] = {"rank": rank, "n": 0, "runs": set(), "seed": seed, "t": line.get("t"), "day": line.get("day"), "where": line.get("where"),
                    "doing": line.get("doing", ""), "log": os.path.basename(log), "more": sample or json.dumps(line.get("more", {}))[:150], "menu": line.get("menu", ""), "scene": line.get("scene")}
    found[k]["n"] += 1
    found[k]["runs"].add(log)


for log in sorted(logs):
    lines = open(log, errors="replace").read().split("\n")
    run = next((l for l in lines if l.startswith("SOAK_RUN")), "")
    build = run.split(" build ")[-1].strip() if run else "?"
    if a.build and not build.startswith(a.build):
        continue
    seed, os_ = "?", " wine" if " wine bot" in run else ""
    m = re.search(r" seed (\d+)", run)
    seed = (m.group(1) if m else "?") + os_
    part, mem, last_min, done, pend = [], [], {}, [], False
    for i, l in enumerate(lines):
        l = l.rstrip("\r")
        if l.startswith("SOAK_START"):
            part, mem, last_min, done, pend = [], [], {}, [], True
            starts += 1
        elif l.startswith("SOAK_DID"):
            done.append(l[9:])
        elif l.startswith("SOAK_MIN"):
            last_min = js(l)
            days.add(last_min.get("day", 0))
        elif l.startswith("SOAK_RSS"):
            w = l.split()
            if len(w) == 3 and w[2].isdigit():
                mem.append((int(w[1]), int(w[2])))
                peak = max(peak, int(w[2]))
        elif l.startswith("SOAK_SEEN"):
            d = js(l)
            game_s += d.get("game_s", 0)
            last_min["counted"] = True
            for k, v in d.items():
                if isinstance(v, (int, float)) and k not in ("real", "game_s"):
                    seen[k] += v
            for k, v in d.get("talked", {}).items():
                talked[k] += v
        elif l.startswith("WATCH_BAD"):
            d = js(l)
            note(1 if d.get("rule") in ("stuck", "pause", "scene") else 2, d.get("rule", "?"), d.get("what", l[:80]), log, seed, d)
        elif l.startswith("SOAK_BAD"):
            d = js(l)
            note(1, "soak", d.get("what", l[:80]), log, seed, d)
        elif l.startswith("WATCH_SUM"):
            sums["seconds"] += js(l).get("seconds", 0)
        elif ERR.match(l) and "SOAK" not in l and not any(h in l + (lines[i + 1] if i + 1 < len(lines) else "") for h in HEADLESS):
            at = lines[i + 1].strip()[:90] if i + 1 < len(lines) else ""
            script = "SCRIPT" in l
            ctx = dict(last_min, doing=done[-1] if done else "")
            note(1 if script else 3, "script error" if script else "engine", re.sub(r"0x[0-9a-f]+|\b\d{4,}\b", "#", l)[:110], log, seed, ctx, at)
        elif l.startswith("SOAK_END"):
            d, pend = js(l), False
            how = d.get("how", "?")
            ends[how] += 1
            secs[d.get("os", "?")] += d.get("secs", 0)
            builds[d.get("build", "?")] += 1
            if not last_min.get("counted"):
                game_s += last_min.get("t", 0)
            if how != "ok":
                tail = [x.strip() for x in lines[max(0, i - 60):i] if re.search(r"handle_crash|signal|SOAK_THREAD|exception|corrupted|\.gd:\d+|free\(\)|ERROR", x)]
                broke.append((how, seed, d, last_min, done[-3:], tail[:4], log))
            # (From the tenth minute on: before it, the valley is still filling.)
            late = [x for x in mem if x[0] >= 10]
            if len(late) >= 10:
                n = len(late); mx = sum(x for x, _ in late) / n; my = sum(y for _, y in late) / n
                growth.append((60 * sum((x - mx) * (y - my) for x, y in late) / max(1e-9, sum((x - mx) ** 2 for x, _ in late)), n, seed))
    if pend:
        running += 1
        game_s += last_min.get("t", 0) if not last_min.get("counted") else 0

print("SOAK  %s h played (%s), %.1f h of the valley's own time, %d starts, builds %s" % (
    round(sum(secs.values()) / 3600, 1), ", ".join("%s %.1f h" % (k, v / 3600) for k, v in secs.items()) or "none ended", game_s / 3600, starts, " ".join(builds) or "-"))
print("ends  " + (", ".join("%s %d" % kv for kv in ends.most_common()) or "none") + (", %d still going (or cut off)" % running if running else ""))
if game_s and not sums["seconds"]:
    print("WARNING: no WATCH_SUM anywhere: the game was not watching itself")
for how, seed, d, m, did, tail, log in broke[:None if a.all else 8]:
    print("\n%s  seed %s, code %s %s after %s s, day %s at %s %s, from %s\n   last: %s\n   %s\n   %s" % (how.upper(), seed, d.get("code"), d.get("signal"), d.get("secs"),
          m.get("day"), m.get("where"), m.get("place", ""), d.get("from"), " | ".join(did), " / ".join(tail)[:300], os.path.basename(log)))
rows = sorted(found.items(), key=lambda kv: (kv[1]["rank"], -len(kv[1]["runs"]), -kv[1]["n"]))
print("\n%d kinds of trouble%s" % (len(rows), ":" if rows else ""))
for (rule, what), f in rows[:None if a.all else 22]:
    print("%4dx in %d runs  [%s] %s\n        first: seed %s t %s day %s at %s, %s%s%s  %s" % (f["n"], len(f["runs"]), rule, what, f["seed"], f["t"], f["day"], f["where"], f["doing"][:60],
          ", menu " + f["menu"] if f["menu"] else "", ", in a scene" if f["scene"] is True else "", f["more"] if f["more"] != "{}" else ""))
if not a.all and len(rows) > 22:
    print("  ... and %d more kinds (--all)" % (len(rows) - 22))
if seen:
    s = lambda pre: sum(v for k, v in seen.items() if k.startswith(pre))
    print("\ngot to: %d talks with %d ponies, %d games (%s), %d scenes, %d pauses, %d menus, %d nights, %d loads, places %s, days %s" % (seen["talks"], len(talked), sum(v for k, v in seen.items() if k.startswith("games ") and k != "games won"),
          ", ".join("%s %d" % (k[6:], v) for k, v in seen.most_common() if k.startswith("games ") and k != "games won") + "; won %d" % seen["games won"], s("scenes "), s("pause over"), s("menu "), seen["nights"], seen["loads"] + s("left by a load"),
          " ".join("%s %d" % (k[6:], v) for k, v in seen.items() if k.startswith("place ")) or "none", "%d-%d" % (min(days), max(days)) if days else "-"))
if peak:
    growth.sort(reverse=True)
    print("memory: peak %d MB%s" % (peak, "; growth an hour, from the tenth minute: " + ", ".join("%+.0f MB (seed %s, %d min)" % (g, sd, n) for g, n, sd in growth[:4]) if growth else ""))
