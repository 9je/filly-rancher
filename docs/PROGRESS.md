# Overhaul progress (OVERHAUL.md)

Read OVERHAUL.md first, then this file. Branch: `overhaul` (from v1-overhaul 36c44db), pushed daily to master (fast-forward). Decisions: docs/DECISIONS.md.

## NEEDS JORDAN
(nothing)

## Current milestone: M1 -- audit and harness (M2 fixes started alongside)

Done, with evidence:
- [x] docs/GAME_BIBLE.md: story, endings, word count (~5,350 words), cutscenes (12 + 7 scripted), areas, mechanics, economy numbers, the day/quota code.
- [x] docs/AUDIT.md: duplicate causes (measured), exploits (simulated), lost spots, told-not-shown (docs/audit_story_notes.md), visual QA, fun/filler/missing.
- [x] Economy sim: tools/econ_sim.py (reads the game's constants; baseline in build/econ_baseline.json). Draft M3 rules: tools/econ_sim_v2.py, docs/ECONOMY.md.
- [x] Session log (opt-in setting "Session log", or --session-log=): game/systems/session_log.gd; summaries with tools/session_summary.py.
- [x] Visual QA: game/scenes/test/visual_qa.gd (15 areas x 4 phases, frozen and micro-orbit bursts) + tools/flicker_diff.py. Shots in playtest/2026-12-13/visual_qa (local, not in git).
- [x] Chaos bot (game/bots/chaos_bot.gd): seed 1, 15 min, 0 game errors (playtest/2026-12-13/chaos_1).
- [ ] Optimizer/speedrunner (game/bots/informed_bot.gd): seed 1 died at 16.5 min of play when the test compositor dropped (environment, see DECISIONS); 12 caught, 0 delivered, 2 stuck stretches on "Catch a Drifter". Re-run alone.
- [ ] Naive/skipper (game/bots/naive_bot.gd): being built by a subagent.
- [ ] Baseline docs/METRICS.md from all five bots.
- [ ] Fresh-eyes review of the baseline (screenshots + logs only).
- [ ] Tag overhaul-m1.

M2 fixes already in (each with a test):
- 2d15191: every Drifter one of a kind per save (systems/pony_uniqueness.gd; test_pony_uniqueness; dup_reload_probe).
- 747d993: new-game soft-lock: Fennel's tutorial and Tumble waited on each other (test_dialogue_reachable).
- 2e8778d: Rescue players got Company letters; Gray Gold named a non-existent region (test_letters_by_path).

Known, not yet fixed:
- Distant flicker (playtest 2026-11-10 item 61): not reproduced. Dithered prop fade at 78-90 m suspected (world/props.gd FADE_*). The probe (scenes/test/fade_probe.gd) framed badly; left for the M7 visual pass.
- Night reads as a teal tint, not night (M3 day/night work).
- The Strip's flat purple casino wall (M7).

## How to run things
- Bots: `tools/run_bot.sh <chaos|naive|skipper|optimizer|speedrunner> <minutes> [seed]`. The GPU runs through the headless weston (scratchpad/weston_up.sh). Output goes to playtest/<date>/<bot>_<seed>/.
- Visual QA: `bash scratchpad/gpu_run.sh vqa "<abs>/west_hollow/orbit_7.png" -s res://scenes/test/visual_qa.gd -- --out=<abs dir>`, then `python3 tools/flicker_diff.py <dir>`.
- Sims: `python3 tools/econ_sim.py`, `python3 tools/econ_sim_v2.py`.
- Tests: `tools/focused_tests.sh test_x.gd ...` (bare file names). Full suite: `tools/suite_snapshot.sh` (about 85 min).
- After adding a class_name: `tools/bin/godot --headless --path game --import` once, or the tests can't see the class.

## Next 3 steps
1. Collect the optimizer, naive and skipper results, then write docs/METRICS.md and the AUDIT's bot section.
2. Fresh-eyes review (a subagent given only screenshots and logs), then tag overhaul-m1.
3. M2: longer chaos runs (seeds 2, 3), then fix what they and the naive bot find. Then M3: put the docs/ECONOMY.md rules in the game, proven with the sim and the optimizer.
