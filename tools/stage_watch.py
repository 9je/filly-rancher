#!/usr/bin/env python3
"""EVERY SCENE'S STAGING, MEASURED AND RANKED (game/scenes/test/stage_watch.gd does the measuring).
  tools/stage_watch.py run <outdir> [name ...]   play the scenes headless through the probes that start them (JOBS=2)
  tools/stage_watch.py rank <outdir> [--shots]   the ranked list; --shots says what is wrong shot by shot
  tools/stage_watch.py skip <outdir> [name ...]  the same, every scene skipped: early, in the middle, in its last shot; lists what broke
  tools/stage_watch.py broke <outdir>            that list again
  tools/stage_watch.py diff <before> <after>     the two lists side by side
"""
import json, os, re, subprocess, sys, glob, collections, concurrent.futures as cf
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# name: (probe, args, scenes that must be seen whole, seconds it may take)
RUNS = {
    "intro": ("intro_probe", "--tour", "mayor_intro,ranch", 200),
    "market": ("intro_probe", "--market", "derpy,sky,ranch", 200),
    "arrival": ("cine_ingame", "", "", 600),
    "canon2": ("cine_ingame", "--day=6", "", 600), "octavia": ("cine_ingame", "--only=octavia --day=3", "", 200),
    "applemov": ("visit_ingame", "--only=applemov", "applejack_", 500), "visits": ("visit_ingame", "", "maud_,applejack_,fluttershy_", 500),
    "aj": ("kept_probe", "--who=aj", "aj_", 300), "rarity": ("kept_probe", "--who=rarity", "rarity_", 300),
    "maud": ("kept_probe", "--who=maud", "maud_", 300), "twilight": ("kept_probe", "--who=twilight", "twilight_", 300),
    "dash_kite": ("kept_probe", "--who=dash", "dash_", 300),
    "twitchy": ("twitchy_probe", "--from=1", "twitchy", 300), "trixie_show": ("trixie_show_probe", "", "trixie_show", 400),
    "sour_note": ("sour_note_probe", "", "sour", 400), "dead_letters": ("dead_letters_probe", "", "dead", 400),
    "sick_barn": ("sick_barn_probe", "", "sick", 400), "last_one": ("last_one_probe", "--films", "last_one", 300),
    "last_night": ("last_night_probe", "--films", "last_night", 300), "heist_night": ("heist_night_probe", "", "night_heist,heist", 300),
    "tumble": ("tumble_tag_probe", "", "tumble", 200), "runaway": ("runaway_probe", "--how=chase", "", 200),
    "tea": ("tea_probe", "", "tea", 300), "invited": ("sight_ways_probe", "--way=invited --fps=0", "sight", 400),
    "broke_in": ("sight_ways_probe", "--way=broke_in --fps=0", "sight", 400),
    "first_sight": ("first_sight_probe", "", "first", 300), "first_walk": ("first_sight_walk", "--end=out", "first", 300),
    "first_sit": ("first_sight_walk", "--end=sit", "first", 300),
    "cab1": ("cabinet_film", "--part=one", "vanish", 300), "cab2": ("cabinet_film", "--part=two", "vanish", 300),
    "cab_late": ("cabinet_film", "--part=late", "vanish", 300), "cab_after": ("cabinet_film", "--part=after", "vanish", 200),
    "rec_hello": ("recital_film", "--part=hello", "recital", 200), "rec_hens": ("recital_film", "--part=hens", "recital", 300),
    "rec_show": ("recital_film", "--part=show", "recital", 300), "rec_few": ("recital_film", "--part=few", "recital", 300),
    "hoard_hello": ("hoard_film", "--part=hello", "spike", 200), "hoard_stuck": ("hoard_film", "--part=stuck", "spike", 200),
    "hoard_pull": ("hoard_film", "--part=pull", "spike", 200),
    "mail_hello": ("mail_film", "--part=hello", "mail", 200), "mail_round": ("mail_film", "--part=round", "mail", 400),
    "mail_last": ("mail_film", "--part=last", "mail", 300),
    "run_hello": ("dash_film", "--part=hello", "rainbow_run", 200), "run_race": ("dash_film", "--part=race", "rainbow_run", 300),
    "run_climb": ("dash_film", "--part=climb", "rainbow_run", 300),
    "str_see": ("strays_film", "--part=find", "strays", 300), "str_three": ("strays_film", "--part=three", "strays", 300),
    "str_told": ("strays_film", "--part=told", "strays", 300), "str_lead": ("strays_film", "--part=lead", "strays", 300),
    "str_knock": ("strays_film", "--part=knock", "strays", 300),
    "apple": ("apple_play", "", "apple", 900), "beach": ("beach_play", "", "beach", 900), "cloud": ("cloud_play", "", "cloud", 900),
    "job_cloud": ("cloud_probe", "", "job", 300), "job_hole": ("hole_probe", "", "job", 400), "job_lantern": ("lantern_probe", "", "job", 300),
    "job_cake": ("cake_probe", "", "job", 300), "job_cello": ("cello_probe", "", "job", 300), "job_key": ("key_probe", "", "job", 400),
    "everfree": ("everfree_story_probe", "", "everfree", 500), "everfree_go": ("everfree_follow", "", "everfree", 600),
    "caves": ("caves_follow", "--mouth", "caves", 900), "open_house": ("open_house_probe", "", "open", 200),
    "heist": ("heist_probe", "", "heist", 300), "late_road": ("late_cart_film", "--part=road", "late", 300),
    "late_gray": ("late_cart_film", "--part=gray", "gray", 300), "gold": ("gold_probe", "", "gold", 200),
    "sendoff": ("sendoff_film", "--who=fluttershy,trixie", "send", 200), "statue": ("statue_moment_probe", "", "statue", 200),
    "twist": ("twist_shot", "", "ranch", 200), "calls": ("stage_calls", "", "", 500),
    "imp_ball": ("improve_probe", "--job=ball --first", "", 500), "imp_stack": ("improve_probe", "--job=stack --did=ball", "", 500),
    "imp_water": ("improve_probe", "--job=water --did=ball,stack", "", 500),
    "imp_press": ("improve_probe", "--job=press --did=ball,stack,water", "", 500),
    "imp_carpet": ("improve_probe", "--job=carpet --did=ball,stack,water,press", "", 500),
    "imp_saw": ("improve_probe", "--job=saw --did=ball,stack,water,press,carpet", "", 500),
    "pump": ("pump_probe", "", "", 900),
    "cab_one": ("cabinet_film", "--part=one", "", 400), "cab_two": ("cabinet_film", "--part=two", "", 400), "cab_alone": ("cabinet_film", "--part=alone", "", 400),
    "cab_after": ("cabinet_film", "--part=after", "", 400), "beach_after": ("beach_after_probe", "--parts=hello,choice,valley,lanterns,bottle", "", 900),
    "sight": ("first_sight_probe", "", "", 500), "swarm": ("swarm_probe", "", "", 900), "wind": ("hurricane_probe", "", "", 900),
    "rainboom": ("rainboom_probe", "", "", 900), "pinkies": ("pinkies_probe", "", "", 1200), "pinkies_go": ("pinkies_probe", "--end=go --sent=6", "", 1200),
    "cider": ("cider_probe", "", "", 1200), "ursa": ("ursa_probe", "--part=all", "", 1200),
    "glass": ("caves_glass_probe", "", "", 900), "statue2": ("statue_moment_probe", "", "", 200),
    "road": ("our_town_probe", "", "", 900), "road_after": ("our_town_probe", "--after", "", 300), "road_turn": ("our_town_probe", "--after --turn", "", 300),
    "end_fall": ("ending_probe", "--films --stages=fall", "the_fall", 400), "end_more": ("ending_probe", "--films --stages=more", "more_acres", 300),
    "end_after": ("ending_probe", "--films --stages=after", "last_one,more_acres", 400),
    "gala": ("gala_play", "--n=3 --sunset --knot", "gala", 900), "gala_jar": ("gala_play", "--from=box --to=home --jar", "gala", 400),
    "gala_dark": ("gala_play", "--from=again --to=again --n=3", "gala", 600), "gala_sit": ("gala_play", "--from=sitting --to=sitting", "gala", 600),
}


# Whose day it has to be for them to come (scenes/test/ps_boot.gd, FILLY_OPEN), by the start of the run's name.
OPEN = {"run_": "rainbow_run", "cloud": "rainbow_run,cloudsdale", "everfree": "deep_everfree", "str_": "strays", "cab_": "vanishing_cabinet", "beach": "tide_beach",
    "apple": "appleloosa", "gala": "canterlot", "vegas": "las_pegasus", "mail": "mail_round", "dead": "mail_round"}


def run_one(out, name, skip=""):
    probe, args, whole, secs = RUNS[name]
    d = os.path.join(out, name + ("." + skip if skip else ""))
    os.makedirs(d + "/pics", exist_ok=True)
    js = d + "/w.jsonl"
    if os.path.exists(js):
        return
    env = dict(os.environ, XDG_DATA_HOME=d + "/sb", FILLY_STAGE_WATCH=js, FILLY_STAGE_WHOLE=whole, FILLY_STAGE_SKIP=skip,
               FILLY_OPEN=next((v for k, v in OPEN.items() if name.startswith(k)), ""))
    cmd = ["nice", "-n10", "timeout", str(min(secs, int(os.environ.get("STAGE_CAP", "170"))) if skip else secs * 2), ROOT + "/tools/bin/godot", "--headless", "--audio-driver", "Dummy", "--fixed-fps", "30", "--path",
           ROOT + "/game", "--log-file", d + "/g.log", "-s", f"res://scenes/test/{probe}.gd", "--", "--out=" + d + "/pics"] + args.split()
    # Never the player's own folder: without this in the environment the game would write there.
    assert env["XDG_DATA_HOME"].startswith(d) and "env=env" in open(__file__).read()
    with open(d + "/out.txt", "w") as f:
        code = subprocess.call(cmd, env=env, stdin=subprocess.DEVNULL, stdout=f, stderr=subprocess.STDOUT)
    names = [s for s in map(json.loads, open(js)) if "shots" in s] if os.path.exists(js) else []
    subprocess.call(["rm", "-rf", d + "/sb", d + "/pics"])
    print(f"{os.path.basename(d)}: exit {code}, " + (", ".join(s["scene"] + ("(skipped)" if s.get("skipped", True) else "") for s in names) or "NO SCENES"), flush=True)


BROKEN = re.compile(r"SCRIPT ERROR|Lambda capture|previously freed|null instance|on a null value|already freed|p_ptr|is_inside_tree\(\)|SEGV|signal 11|Program crashed")


def broke(out):
    """What went wrong in runs that were skipped, by the scene it came after (cuts "STAGE_SKIP when scene")."""
    clean, bad = collections.defaultdict(set), collections.defaultdict(collections.Counter)
    for f in sorted(glob.glob(out + "/*/out.txt")):
        now = ("", "before any")
        lines = open(f, errors="replace").read().split("\n")
        for i, l in enumerate(lines):
            if l.startswith("STAGE_SKIP "):
                now = tuple(l.split(" ", 2)[1:])
                clean[now[1]].add(now[0])
            elif l.startswith("STAGE_SCENE "):
                now = ("", l.split(" ")[1])
            elif BROKEN.search(l):
                at = next((x.strip() for x in lines[i + 1:i + 8] if "res://" in x), "")
                bad[now[1]][f"[{os.path.basename(os.path.dirname(f))}] {l.strip()[:170]} {at[:150]}"] += 1
    for k, c in bad.items():
        print("BROKE", k)
        for t, n in c.most_common(8):
            print(f"   x{n} {t}")
    print("CLEAN", ", ".join(f"{k} ({'/'.join(sorted(v))})" for k, v in sorted(clean.items()) if k not in bad))


def load(out):
    best = {}
    for f in sorted(glob.glob(out + "/*/w.jsonl")):
        for l in open(f):
            s = json.loads(l)
            if "shots" not in s:
                continue
            s["run"] = f.split("/")[-2]
            s.setdefault("skipped", True)  # the run ended in the middle of it
            n = sum(x["n"] for x in s["shots"])
            k = s["scene"]
            if k not in best or (best[k]["skipped"], -best[k]["n"]) > (s["skipped"], -n):
                s["n"] = n
                best[k] = s
    return best


# WHAT LOOKS LIKE A FAULT AND IS MEANT, looked up in the pictures, the same for a run before and a run after:
# seen through the slot the shot is about; a card held up to the lens; somepony who is hiding and only happens to be
# behind the one the shot is of.
MEANT_IN_THE_WAY = ("mail_slot/", "home_tag/Card", "sight_ticket/", "Appleloosa/Train/")
HIDING = {"tea_morning": ("mayor",), "last_night:_she_comes": ("mayor",), "recital:_recital": ("octavia",), "job_key:_bow": ("mayor", "trixie")}  # scene: whom its shots are of
# Poses whose hooves are not under them: lying, sitting, up at the cello, in the air.
POSED = {"octavia", "fluttershy", "rainbowdash"}


def faults(s):
    """[(points, words, shot)]"""
    o = []
    # (Shots you play in: whoever is in them goes where the game sends her.)
    played = {x["i"] for x in s["shots"] if x.get("ends_itself")}
    for x in s["shots"]:
        n = max(1, x["n"])
        i = x["i"]
        secs = n / 10.0
        top = lambda d: ", ".join(f"{k}" for k, v in sorted(d.items(), key=lambda t: -t[1])[:2])
        hid = max(x["face_hid"], x["chest_hid"] * 0.6) / n
        whose = max(x["subject"], key=x["subject"].get) if x.get("subject") else ""
        real = [k for k in x["by"] if not any(m in k for m in MEANT_IN_THE_WAY)]
        cast = next((v for k, v in HIDING.items() if s["scene"].startswith(k)), None)
        if cast and whose not in cast and not whose == "you":
            real = []
        if hid > 0.12 and real:
            o.append((min(12, 4 * hid * min(secs, 4)), f"blocked {hid:.0%} by {top(x['by'])}", i))
        if x["lens_in"] / n > 0.05:
            o.append((8 * x["lens_in"] / n + 1, f"lens inside {top(x['lens_by'])}", i))
        if x["lens_graze"] / n > 0.1 and any("mail_slot/" not in k for k in x["lens_by"]):
            o.append((6 * x["lens_graze"] / n, f"lens grazes {top(x['lens_by'])}", i))
        if x["under"] / n > 0.1:
            o.append((8, "lens under the ground", i))
        for k, v in x["overlap"].items():
            if v / n > 0.1:
                o.append((5 * min(1, v / n) + 1, f"through each other: {k} {v/10:.1f}s", i))
        for k, v in x["prop_through"].items():
            if v / n > 0.15:
                o.append((4 * min(1, v / n) + 1, f"{k} {v/10:.1f}s", i))
        for w, r in x["who"].items():
            g = [a for a in r["gap"] if abs(a) < 0.6]
            if g:
                g.sort()
                mid = g[len(g) // 2]
                # (Clouds are drawn many at a time, and headless those are not where they are: no floor to measure from.)
                if abs(mid) > 0.07 and mid > -0.4 and not s["scene"].startswith(("cloud_shift", "job_cloud", "appleloosa:_ride")) and w.lstrip("~") not in POSED:  # (the drawn boards and what the game stands her on differ by 5 or 6 cm)
                    o.append((min(5, abs(mid) * 40), f"{w} {'floats' if mid > 0 else 'sinks'} {abs(mid)*100:.0f}cm", i))
            if r["snaps"]:
                o.append((min(8, 3 + r["snaps"]), f"{w} jumps in place x{r['snaps']} {r['snap_at'][0]}", i))
            if not s["scene"].startswith("appleloosa:_ride") and r["down"] > 60 and r["slip"] > 0.15:
                o.append((min(6, 8 * r["slip"]), f"{w} hooves slide {r['slip']*100:.0f}cm/s ({top(r['clips'])})", i))
            if r["still"] > 0.7:
                o.append((min(5, r["still"] * 1.5), f"{w} frozen {r['still']:.1f}s", i))
        for k, v in x.get("parts", {}).items():
            # (An eye that is shut has neither white nor iris.)
            if v > 1 and not ("eyes: " in k and ("clear" in k or "not visible" in k)):
                o.append((12, f"MISSING {k} {v/10:.1f}s", i))
        for k, (t, seen) in x.get("says", {}).items():
            if t > 5 and seen < 0.35 * t:
                o.append((3, f"{k} speaks {t/10:.1f}s, seen {seen/10:.1f}s of it", i))
        for k, v in x.get("cut_off", {}).items():
            if v > 4:
                o.append((4, f"bubble cut off: '{k}' {v/10:.1f}s", i))
        for k, v in x.get("near", {}).items():
            if v / n > 0.15:
                o.append((6 * min(1, v / n) + 1, f"{k} {v/10:.1f}s", i))
        for k, v in x.get("twice", {}).items():
            if v > 2:
                o.append((9, f"TWO of {k} {v/10:.1f}s", i))
        for k, v in x.get("sent", {}).items():
            o.append((2, f"{k} was sent away {v/10:.1f}s", i))
        for k, v in x["step"].items():
            o.append((min(3, v), f"in step: {k} {v}s", i))
    for w, v in s.get("snaps_in", {}).items():
        if v[1] > 0.8:
            o.append((min(5, 1 + v[1] * 0.5), f"{w} was {v[1]}m away before it, turned {v[2]:.0f}", v[0]))
    last = max([x["i"] for x in s["shots"]], default=0)
    for w, v in s.get("snaps_out", {}).items():
        # Not in the last shot: the cut hid most of it.
        if v[0] < last and 0 <= v[1]:
            v = [v[0], round(v[1] * 0.4, 2), v[2]]
        if v[1] > 0.5:
            o.append((min(6, 2 + v[1] * 0.6), f"{w} is {v[1]}m off after it, turned {v[2]:.0f}", v[0]))
        elif v[1] < 0:
            o.append((4, f"{w} is gone after it", v[0]))
        elif v[2] > 40:
            o.append((1.5, f"{w} turned {v[2]:.0f} after it", v[0]))
    o = [f for f in o if f[2] not in played or any(w in f[1] for w in ("MISSING", "TWO of", "lens inside", "lens grazes"))]
    if s.get("you_moved", [0])[0] > 1.0:
        o.append((1, f"you are {s['you_moved'][0]}m from where you were", 99))
    if s.get("back", ["", ""])[1]:
        o.append((3, f"your own lens looks into {s['back'][1]} after it", 99))
    return o


def rank(out, shots=False, quiet=False):
    rows = []
    for k, s in load(out).items():
        f = faults(s)
        secs = s["n"] / 10
        rows.append((sum(p for p, _, _ in f), k, s, f, secs))
    rows.sort(key=lambda r: -r[0])
    if not quiet:
        for i, (p, k, s, f, secs) in enumerate(rows):
            kinds = collections.Counter(w.split(" ")[0] if w.split(" ")[0] in ("blocked", "lens", "through", "in") else " ".join(w.split(" ")[1:3]) for _, w, _ in f)
            print(f"{i+1:3} {p:6.1f}  {k:38} {len(s['shots'])} shots {secs:4.0f}s {'SKIPPED ' if s['skipped'] else ''}[{s['run']}]")
            for q, w, sh in sorted(f, key=lambda t: (t[2], -t[0]) if shots else -t[0])[:60 if shots else 4]:
                print(f"        {q:4.1f} shot {sh}: {w}")
    return {r[1]: r[0] for r in rows}


if __name__ == "__main__":
    a = sys.argv
    if a[1] == "run":
        os.makedirs(a[2], exist_ok=True)
        with cf.ThreadPoolExecutor(int(os.environ.get("JOBS", "2"))) as ex:
            list(ex.map(lambda n: run_one(os.path.abspath(a[2]), n), a[3:] or sorted(RUNS, key=lambda n: RUNS[n][3])))
    elif a[1] == "skip":
        os.makedirs(a[2], exist_ok=True)
        todo = [(n, m) for n in a[3:] or sorted(RUNS, key=lambda n: RUNS[n][3]) for m in ("early", "middle", "last")]
        with cf.ThreadPoolExecutor(int(os.environ.get("JOBS", "2"))) as ex:
            list(ex.map(lambda t: run_one(os.path.abspath(a[2]), *t), todo))
        broke(a[2])
    elif a[1] == "broke":
        broke(a[2])
    elif a[1] == "rank":
        rank(a[2], "--shots" in a)
    else:
        b, c = rank(a[2], quiet=True), rank(a[3], quiet=True)
        for k in sorted(set(b) | set(c), key=lambda k: -b.get(k, 0)):
            print(f"{b.get(k, float('nan')):7.1f} -> {c.get(k, float('nan')):7.1f}  {k}")
        both = set(b) & set(c)
        print(f"both seen {len(both)}: {sum(b[k] for k in both):.0f} -> {sum(c[k] for k in both):.0f}")
