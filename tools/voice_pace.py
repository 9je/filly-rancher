#!/usr/bin/env python3
"""WHO SAYS WHAT WHEN, IN EVERY SCENE (game/scenes/test/voice_book.gd writes it down as the game plays).
  tools/voice_pace.py run <outdir> [name ...]   play the scenes headless, one at a time (the runs of tools/stage_watch.py)
  tools/voice_pace.py list <outdir> [name ...]  every line, with the silence before it
  tools/voice_pace.py cuts <outdir> [name ...]  how long each camera stands, the busiest film first
  tools/voice_pace.py odd <outdir> [name ...]   only what a person would call odd, and the totals
"""
import collections, glob, json, math, os, re, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stage_watch import RUNS, OPEN, ROOT
RUNS = dict(RUNS, first_minutes=("first_minutes", "--secs=420 --sent=2 --derpy", "", 900))
LONG = 2.6  # silence between two lines of one film that nothing accounts for


def run(out, name):
    probe, args, _, secs = RUNS[name]
    d = os.path.join(os.path.abspath(out), name)
    if os.path.exists(d + "/done"):
        return
    os.makedirs(d + "/pics", exist_ok=True)
    env = dict(os.environ, XDG_DATA_HOME=d + "/sb", FILLY_VOICE_BOOK=d + "/v.jsonl",
               FILLY_OPEN=next((v for k, v in OPEN.items() if name.startswith(k)), ""))
    env.pop("FILLY_STAGE_WATCH", None)
    with open(d + "/out.txt", "w") as f:
        code = subprocess.call(["nice", "-n10", "timeout", str(secs * 2), ROOT + "/tools/bin/godot", "--headless", "--audio-driver", "Dummy", "--fixed-fps", "30",
                                "--path", ROOT + "/game", "--log-file", d + "/g.log", "-s", f"res://scenes/test/{probe}.gd", "--", "--out=" + d + "/pics"] + args.split(),
                               env=env, stdin=subprocess.DEVNULL, stdout=f, stderr=subprocess.STDOUT)
    subprocess.call(["rm", "-rf", d + "/sb", d + "/pics"])
    open(d + "/done", "w").write(str(code))
    print(name, "exit", code, "voices", sum('"voice"' in l for l in open(d + "/v.jsonl")) if os.path.exists(d + "/v.jsonl") else "NONE", flush=True)


def reads(text):
    """How long it takes to read, at an easy pace."""
    return max(1.0, 0.45 + 0.055 * len(text))


def book(path):
    """[line, ...] and [film, ...]: line = {who, take or text, at, end, voiced, film, shot, short, gap...}"""
    ev = [json.loads(l) for l in open(path) if l.startswith("{") and l.rstrip().endswith("}")]
    lines, films, film, shot = [], [], None, None
    cap = None
    for e in ev:
        k, t = e["e"], e["t"]
        if k == "scene":
            film = {"by": e["by"], "at": t, "end": None, "shots": [], "lines": []}; films.append(film); shot = None
        elif k == "shot" and film:
            shot = [t, e["time"], e["until"]]; film["shots"].append(shot)
        elif k == "lens" and film:
            film.setdefault("lens", []).append((t, e["at"], e["p"], e["f"], e["fov"], len(film["shots"]) - 1))
        elif k == "end" and film:
            film["end"] = t; film["skipped"] = e["skipped"]; film = None
        elif k == "voice":
            if any(l.get("take") == e["take"] and abs(t - l["at"] - l["len"]) < 0.3 for l in lines[-3:]): continue  # (the sound keeps real time and is still going)
            l = {"take": e["take"], "who": e["take"].split("/")[0], "at": t, "len": e["len"], "end": t + e["len"], "voiced": True, "film": film, "far": e["far"], "short": 0.0,
                 "text": "", "shot": len(film["shots"]) - 1 if film else -1, "game": bool(shot and shot[2])}
            lines.append(l)
            if film: film["lines"].append(l)
        elif k == "hush":
            for l in reversed(lines):
                if l.get("take") == e["take"]:
                    l["short"] = e["short"]; l["end"] = t if e["short"] else l["end"]; break
        elif k == "mouth":
            for l in reversed(lines):
                if l["voiced"] and "mouth" not in l: l["mouth"] = e["after"]; break
        elif k in ("cap", "bub"):
            near = [l for l in lines[-4:] if l["voiced"] and not l["text"] and abs(l["at"] - t) < 0.3]
            if near:
                near[-1]["text"] = e["text"]; near[-1]["shown"] = t; near[-1]["kind"] = k
            else:
                l = {"who": "", "at": t, "end": None, "text": e["text"], "voiced": False, "film": film, "far": e.get("far", -1), "short": 0.0, "shown": t, "kind": k,
                     "shot": len(film["shots"]) - 1 if film else -1, "game": bool(shot and shot[2])}
                lines.append(l)
                if film: film["lines"].append(l)
        elif k in ("capoff", "buboff"):
            for l in reversed(lines):
                if l["text"] == e["text"] and "off" not in l:
                    l["off"] = t
                    if not l["voiced"]: l["end"] = t
                    break
    # A caption that comes a moment before its voice is one line, and so is a voice whose words came later.
    for a in list(lines):
        if a["voiced"] and not a["text"]:
            say = re.sub("[^a-z0-9]", "", a["take"].split("/")[1].replace("say_", ""))
            for b in lines:
                if not b["voiced"] and abs(b["at"] - a["at"]) < 1.0 and re.sub("[^a-z0-9]", "", b["text"].lower()) == say:
                    a.update(text=b["text"], shown=b["shown"], off=b.get("off"), kind=b["kind"]); lines.remove(b)
                    if b["film"]: b["film"]["lines"].remove(b)
                    break
    return lines, films


def cuts(film):
    """[when, how far round (degrees), how far apart (m), was it needed] of every real cut: a new shot whose camera goes on from where the last one stood is none."""
    o, L = [], film.get("lens", [])
    for a, b in zip(L, L[1:]):
        if a[1] == "end" and b[1] == "start" and b[5] == a[5] + 1:
            d = math.dist(a[2], b[2]); turn = math.degrees(math.acos(max(-1, min(1, sum(x * y for x, y in zip(a[3], b[3]))))))
            if d > 0.6 or turn > 12: o.append((film["shots"][b[5]][0], turn, d, b[5]))
    return o


def camera(out, names):
    """How long each camera stands, and the films that cut the most in any six seconds."""
    best = {}
    for p in sorted(glob.glob(out + "/*/v.jsonl")):
        if names and p.split("/")[-2] not in names: continue
        for f in book(p)[1]:
            if f["end"] is None or f.get("skipped") or not f.get("lens"): continue
            if f["by"] not in best or len(best[f["by"]]["shots"]) < len(f["shots"]): best[f["by"]] = f
    rows, stands, jumps = [], [], 0
    for by, f in best.items():
        c = cuts(f); at = [f["at"]] + [x[0] for x in c] + [f["end"]]; st = [b - a for a, b in zip(at, at[1:])]
        stands += st; jumps += sum(1 for x in c if x[1] < 30 and x[2] < 2.5)
        six = max([sum(1 for b in at[1:-1] if a <= b < a + 6) for a in at[1:-1]] or [0]); five = max([sum(1 for b in at[1:-1] if a <= b < a + 5) for a in at[1:-1]] or [0])
        rows.append((six, five, sum(s < 2.5 for s in st), len(c) / max(1, f["end"] - f["at"]) * 60, by, f["end"] - f["at"], st, sum(1 for x in c if x[1] < 30 and x[2] < 2.5)))
    rows.sort(reverse=True)
    for r in rows: print(f"{r[0]} in 6 s, {r[1]} in 5 s, {r[2]} short, {r[7]} jumps, {r[3]:4.1f} a minute  {r[4]:38} {r[5]:5.1f} s  stands " + " ".join(f"{s:.1f}" for s in r[6]))
    stands.sort(); n = len(stands)
    print(f"FILMS {len(rows)}, {sum(r[5] for r in rows):.0f} s, cuts {n - len(rows)}; a camera stands: median {stands[n // 2] if n else 0:.1f} s, under 2.5 s {sum(s < 2.5 for s in stands)}; jump cuts {jumps}; films with 3+ cuts in 6 s: {sum(r[0] >= 3 for r in rows)}, in 5 s: {sum(r[1] >= 3 for r in rows)}")


def faults(lines, films):
    o = []
    for i, l in enumerate(lines):
        name = l.get("take") or "[%s]" % l["text"]
        prev = [p for p in lines[:i] if p["voiced"] and l["voiced"]]
        for p in prev[-3:]:
            if p["end"] - l["at"] > 0.05:
                o.append(("overlap", l, f"{name} starts {p['end'] - l['at']:.2f} s before {p['take']} is over"))
        if l["short"] > 0.12:
            o.append(("cut", l, f"{name} stops {l['short']:.2f} s before its end"))
        if l["voiced"]:
            if "off" in l and l["off"] is not None and l["text"] and l["kind"] == "cap":
                if l["off"] < l["end"] - 0.15 and not l["short"]: o.append(("words gone early", l, f"{name}: the words go {l['end'] - l['off']:.2f} s before the voice is through"))
                if l["off"] > l["end"] + 1.0 and l["off"] - l["shown"] > reads(l["text"]) + 0.8: o.append(("words stay", l, f"{name}: the words stay {l['off'] - l['end']:.2f} s after the voice"))
            if l.get("kind") == "bub" and l.get("off") is not None:
                if l["off"] < l["end"] - 0.15 and not l["short"]: o.append(("words gone early", l, f"{name}: the bubble goes {l['end'] - l['off']:.2f} s before the voice is through"))
                if l["off"] > l["end"] + 1.0 and l["off"] - l["shown"] > reads(l["text"]) + 0.8: o.append(("words stay", l, f"{name}: the bubble stays {l['off'] - l['end']:.2f} s after the voice"))
            if not l["text"]: o.append(("no words", l, f"{name}: heard, not written"))
            if l.get("mouth") and l["mouth"] > 0.1: o.append(("mouth late", l, f"{name}: a mouth moves {l['mouth']:.2f} s after"))
        elif l["end"] is not None and l["text"].strip(".* "):
            up = l["end"] - l["at"]; need = reads(l["text"])
            if up < need - 0.45: o.append(("too short to read", l, f"{name}: {up:.2f} s, wants {need:.2f}"))
            if up > need * 1.6 + 1.2 and not l["game"]: o.append(("words stay", l, f"{name}: {up:.2f} s, wants {need:.2f}"))
    for f in films:
        ls = sorted(f["lines"], key=lambda l: l["at"])
        if not ls or f.get("skipped"): continue
        for a, b in zip(ls, ls[1:]):
            if a["end"] is None or a["game"] or b["game"]: continue
            # (Words with no voice are over when they are read, however long they hang there.)
            over = a["end"] if a["voiced"] else min(a["end"], a["at"] + reads(a["text"]))
            gap = b["at"] - over
            b["gap"] = gap
            if gap > LONG: o.append(("long silence", b, f"{gap:.2f} s of nothing before {b.get('take') or b['text']} (after {a.get('take') or a['text']})"))
            elif gap < 0.1 and gap > -0.05 and a["voiced"] and b["voiced"]: o.append(("on the heels", b, f"{b['take']} {gap:.2f} s after {a['take']}"))
        last = ls[-1]
        if f["end"] is not None and last["voiced"] and last["end"] > f["end"] - 0.1 and not last["game"]:
            o.append(("over the end", last, f"{last['take']} is over {last['end'] - f['end']:.2f} s after the film"))
    return o


def show(out, names, odd):
    kinds, gaps, leads, n, seen = collections.Counter(), [], [], 0, set()
    mouth, after = [], []
    for p in sorted(glob.glob(out + "/*/v.jsonl")):
        name = p.split("/")[-2]
        if names and name not in names: continue
        lines, films = book(p); bad = faults(lines, films); n += sum(l["voiced"] for l in lines)
        if not odd:
            print(f"== {name}")
            film = 0
            for l in lines:
                if l["film"] is not film:
                    film = l["film"]; print(f"  -- {film['by'] if film else 'in play'}" + (f"  {film['end'] - film['at']:.1f} s, cuts at " + " ".join(f"{s[0] - film['at']:.1f}" for s in film["shots"]) if film and film["end"] else ""))
                at = l["at"] - (film["at"] if film else 0)
                off = f"words {l['shown'] - l['at']:+.2f}..{(l['off'] - l['end'] if l['voiced'] else l['off'] - l['at']):+.2f}" if l.get("off") and l.get("shown") else ""
                print(f"  {at:7.2f} {'gap %5.2f' % l['gap'] if 'gap' in l else ' ' * 9} {(l.get('take') or '(no voice)')[:44]:44} {l.get('len', 0):5.2f} s  {off}  mouth {l.get('mouth', '-')}  [{l['text'][:60]}]")
        got = [b for b in bad if (b[2],) not in seen]
        for b in got: seen.add((b[2],))
        if got and odd: print(f"== {name}")
        for k, l, w in got:
            kinds[k] += 1
            if odd: print(f"  {k:18} {(l['film'] or {'by': 'in play'})['by']:32} {w}")
            else: print("   !!", k, w)
        gaps += [l["gap"] for l in lines if "gap" in l and l["voiced"]]
        after += [f["end"] - max(l["end"] for l in f["lines"]) for f in films if f["end"] and f["lines"] and all(l["end"] is not None for l in f["lines"])]
        mouth += [l.get("mouth") for l in lines if l["voiced"] and "mouth" in l]
    gaps.sort(); after.sort()
    q = lambda a, x: a[int(x * (len(a) - 1))] if a else 0
    print(f"TOTAL {n} voices; silence before a line in a film, seconds: n {len(gaps)} 10% {q(gaps,.1):.2f} median {q(gaps,.5):.2f} 90% {q(gaps,.9):.2f} longest {q(gaps,1):.2f}; under 0.1: {sum(g < .1 for g in gaps)}, 0.1 to 0.6: {sum(.1 <= g <= .6 for g in gaps)}, 0.6 to 1.5: {sum(.6 < g <= 1.5 for g in gaps)}, over 1.5: {sum(g > 1.5 for g in gaps)}")
    print(f"      after the last line of a film: median {q(after,.5):.2f} 90% {q(after,.9):.2f}; no mouth moved for {sum(m is None for m in mouth)} of {len(mouth)}")
    print("      " + ", ".join(f"{k} {v}" for k, v in kinds.most_common()))


if __name__ == "__main__":
    a = sys.argv
    if a[1] == "cuts":
        camera(a[2], a[3:])
    elif a[1] == "run":
        for n in a[3:] or RUNS: run(a[2], n)
    else:
        show(a[2], a[3:], a[1] == "odd")
