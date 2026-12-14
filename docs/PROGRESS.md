# Overhaul progress (OVERHAUL.md)

Read OVERHAUL.md first, then this file. Branch: `overhaul` (from v1-overhaul 36c44db), pushed daily to master (fast-forward). Decisions: docs/DECISIONS.md.

## NEEDS JORDAN
(nothing)

## M1 -- audit and harness: DONE (tag overhaul-m1)

## M3 economy: rules in, proof done (tag pending the end-of-M3 gate)
- [x] Yield, daily Requisition in colour, Collectors take your best, upkeep cut, gem pay cut (f4a1754 and on).
- [x] optimizer_7: the first full week on real input, day 7, Color Day, reveal, Jubilee; late days bite (METRICS.md).
- [x] f5624b6: a pony not kept a night counts half (early days no longer met in minutes).
- [x] ae910bf: Lights Out weighs the week (no more than 4 named ponies given).
- [ ] optimizer_8 under the half-colour rule (running).
- [ ] Race abilities at level 3: moved to M5 (DECISIONS.md).
- [ ] End-of-M3 gate, done together with M4's (both milestones touch the same week).

## Current milestone: M4 story and structure
- [x] docs/STORY_STRUCTURE.md written first: acts by day, beat sheet, endings, dialogue cuts, voices.
- [x] 0dc2eb6: Act Two at Day 3's dawn; invitation Day 5; Color Day Day 7.
- [x] Dialogue and letters cut 3,347 to 1,805 words; no run past 3 boxes; originals in _archive/dialogue_m4/ (502aa92, 075cd05).
- [x] World clues: the cable and night carts to the Works from Day 4; Tumble will not enter the Depot yard from Day 4; the gift shop's dye jars are your delivered ponies by name; an ignored Survey answers itself with your best pony.
- [x] The climax card shows the better ending's counts before the lever.
- [ ] Renders of the carts and the dye shelf (probe scenes/test/night_carts_shot.gd).
- [ ] Skipper bot (all text skipped) still finishes knowing where to go: the M4 gate.
- [ ] GAME_BIBLE word counts refreshed.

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
1. Render the night carts and the dye shelf and look at them.
2. Skipper bot run through Color Day (M4 gate), then the end-of-M3/M4 gate: bots, visual QA, fresh-eyes review, METRICS, tags.
3. M5 depth: race abilities at level 3, daytime things to do when broke with full pens.
