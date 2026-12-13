# Overhaul progress (OVERHAUL.md)

Read OVERHAUL.md first, then this file. Branch: `overhaul` (from v1-overhaul 36c44db), pushed daily to master (fast-forward). Decisions: docs/DECISIONS.md.

## NEEDS JORDAN
(nothing)

## M1 -- audit and harness: DONE (tag overhaul-m1)

## Current milestone: M3 economy (M2 fixes continue alongside)

M3 done so far (each with tests):
- [x] f4a1754: Yield per pony (systems/pony_yield.gd), growing each fed night; the daily Requisition in colour (0, 12, 30, 55, 90, 140, 220); short, the Collectors take your highest-Yield ponies; Depot tiles show each pony's colour; Pay tab, HUD, Marigold and the welcome letter reworded (renders: playtest/2026-12-13/depot_m3).
- [x] fa5a462: the invitation waits for Day 4; Color Day is Day 7.
- [ ] Optimizer on real input under the new rules (optimizer_3 running).
- [ ] Scarcity: gems in the game pay far more per day than the sim assumed; tune food, gems and upkeep so "money, food, sleep" is not safe by day 2.
- [ ] Levels unlock race abilities (rule 4); the Factory names one of yours from day 5 (rule 1).
- [ ] Endings judged on the week (rule 8).


Done, with evidence:
- [x] docs/GAME_BIBLE.md: story, endings, word count (~5,350 words), cutscenes (12 + 7 scripted), areas, mechanics, economy numbers, the day/quota code.
- [x] docs/AUDIT.md: duplicate causes (measured), exploits (simulated), lost spots, told-not-shown (docs/audit_story_notes.md), visual QA, fun/filler/missing.
- [x] Economy sim: tools/econ_sim.py (reads the game's constants; baseline in build/econ_baseline.json). Draft M3 rules: tools/econ_sim_v2.py, docs/ECONOMY.md.
- [x] Session log (opt-in setting "Session log", or --session-log=): game/systems/session_log.gd; summaries with tools/session_summary.py.
- [x] Visual QA: game/scenes/test/visual_qa.gd (15 areas x 4 phases, frozen and micro-orbit bursts) + tools/flicker_diff.py. Shots in playtest/2026-12-13/visual_qa (local, not in git).
- [x] Chaos bot (game/bots/chaos_bot.gd): seed 1, 15 min, 0 game errors (playtest/2026-12-13/chaos_1).
- [x] Optimizer (informed_bot): optimizer_2 reached the Factory reveal at 19:39 of play, day 2, 0 game errors. Speedrunner mode not run separately: the optimizer already shows the 20-minute arc.
- [x] Naive/skipper (game/bots/naive_bot.gd): 12 min each, findings in AUDIT section 9.
- [x] Baseline docs/METRICS.md.
- [x] Fresh-eyes review: AUDIT section 10.
- [x] Tag overhaul-m1.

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
1. Read optimizer_3: did it coast, did the Collectors take anyone, what day did it reach? Tune from that.
2. Scarcity pass: calibrate tools/econ_sim.py to the new rules and game numbers, then tune gems, food and upkeep.
3. M2 left: camera collision (head, canopies), floating things, longer chaos runs.
