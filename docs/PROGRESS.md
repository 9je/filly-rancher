# Overhaul progress (OVERHAUL.md)

Read OVERHAUL.md first, then this file. Branch: `overhaul` (from v1-overhaul 36c44db). Decisions: docs/DECISIONS.md.

## NEEDS JORDAN
(nothing yet)

## Current milestone: M1 -- audit and harness
- [ ] docs/GAME_BIBLE.md (story, endings, mechanics, economy numbers, day/quota code, area map, dialogue word counts, cutscenes)
- [ ] docs/AUDIT.md (bugs/warnings from real runs, duplicate-pony cause, exploits, lost spots, told-not-shown tone, fun/filler/missing)
- [ ] Economy simulation (headless, thousands of 7-day runs, 5 strategies)
- [ ] Bots on real input: naive, skipper, optimizer, chaos, speedrunner
- [ ] Visual QA capture + flicker diff to playtest/<date>/<area>/
- [ ] Opt-in session logger in the game
- [ ] Baseline docs/METRICS.md
- [ ] Fresh-eyes review of the baseline
- [ ] Tag overhaul-m1

## Existing tooling to build on (already in the repo)
- GUT suite: tools/suite_snapshot.sh (about 85 min), focused: tools/focused_tests.sh <files>, parse: tools/parse_sweep.sh
- Real input: game/test_input/real_input.gd (Input.parse_input_event only) and playthrough_input.gd / scenes/test/human_bot.gd (navmesh bot)
- GPU renders through a headless weston: scratchpad/gpu_run.sh (real Radeon driver, not llvmpipe)

## Next 3 steps
1. Finish GAME_BIBLE.md and AUDIT.md
2. Economy sim from the real numbers
3. Bots
