#!/usr/bin/env python3
"""Summarise session logs (game/systems/session_log.gd) into the OVERHAUL.md 4f metrics:
time per area, day reached, stuck stretches, dialogue shown vs skipped, ponies caught /
delivered, money, errors. Works on bot runs and on a friend's real session log alike.

    python3 tools/session_summary.py playtest/2026-12-13/*/session.jsonl
    python3 tools/session_summary.py --markdown playtest/2026-12-13/*/session.jsonl

Errors from the headless test compositor (no pointer seat: wayland pointer constraints)
are counted apart as env_noise; they cannot happen on a player's desktop.
"""
import json
import sys
from collections import Counter
from pathlib import Path

ENV_NOISE = ("wayland_thread.cpp",)


def summarise(path: Path) -> dict:
    ev = []
    for line in path.read_text().splitlines():
        try:
            ev.append(json.loads(line))
        except json.JSONDecodeError:
            pass
    samples = [e for e in ev if e.get("ev") == "sample"]
    errors = [e for e in ev if e.get("ev") == "error" and not any(n in e.get("at", "") for n in ENV_NOISE)]
    noise = [e for e in ev if e.get("ev") == "error" and any(n in e.get("at", "") for n in ENV_NOISE)]
    warnings = [e for e in ev if e.get("ev") == "warning"]
    lines = [e for e in ev if e.get("ev") == "line"]
    stuck = [e for e in ev if e.get("ev") == "stuck"]
    unstuck = [e for e in ev if e.get("ev") == "unstuck"]
    areas = Counter()
    for a, b in zip(samples, samples[1:]):
        areas[a.get("area", "?")] += b["t"] - a["t"]
    last = samples[-1] if samples else {}
    out = {
        "run": path.parent.name,
        "play_min": round((ev[-1]["t"] if ev else 0) / 60.0, 1),
        "day_reached": max((s.get("day", 0) for s in samples), default=0),
        "bits_end": last.get("bits"),
        "debt_end": last.get("debt"),
        "caught": sum(1 for e in ev if e.get("ev") == "caught"),
        "delivered": sum(1 for e in ev if e.get("ev") == "delivered"),
        "delivered_named": sum(1 for e in ev if e.get("ev") == "delivered" and e.get("named")),
        "bloomed": sum(1 for e in ev if e.get("ev") == "bloomed"),
        "lines": len(lines),
        "lines_skipped": sum(1 for e in lines if e.get("skipped")),
        "words": sum(e.get("words", 0) for e in lines),
        "stuck_stretches": len(stuck),
        "stuck_seconds": round(sum(e.get("after_s", 0) for e in unstuck), 1),
        "stuck_where": Counter(f'{e.get("area")}: {e.get("objective")}' for e in stuck).most_common(5),
        "errors": len(errors),
        "error_kinds": Counter(e.get("text", "")[:90] for e in errors).most_common(8),
        "warnings": len(warnings),
        "env_noise": len(noise),
        "area_min": {k: round(v / 60.0, 1) for k, v in areas.most_common()},
        "cutscenes": sum(1 for e in ev if e.get("ev") == "cutscene" and e.get("on")),
        "ending": next((e.get("ending") for e in ev if e.get("ev") == "ending"), ""),
        "min_fps": min((s.get("fps", 0) for s in samples), default=0),
    }
    return out


def main() -> int:
    args = sys.argv[1:]
    md = "--markdown" in args
    paths = [Path(a) for a in args if not a.startswith("--")]
    rows = [summarise(p) for p in paths]
    if md:
        print("| run | play min | day | caught | delivered (named) | lines read/skipped | stuck (s) | errors | ending |")
        print("|---|---|---|---|---|---|---|---|---|")
        for r in rows:
            print(f"| {r['run']} | {r['play_min']} | {r['day_reached']} | {r['caught']} | {r['delivered']} ({r['delivered_named']}) | "
                  f"{r['lines'] - r['lines_skipped']}/{r['lines_skipped']} | {r['stuck_stretches']} ({r['stuck_seconds']}) | {r['errors']} | {r['ending'] or '-'} |")
    else:
        for r in rows:
            print(json.dumps(r, indent=1))
    return 0


if __name__ == "__main__":
    sys.exit(main())
