# Metrics

Per-milestone numbers from real bot runs (tools/run_bot.sh, logs summarised by tools/session_summary.py). Runs at 1600x900, 60 fps fixed, on the headless GPU compositor.

## M1 baseline (2026-12-13, before M2 fixes unless noted)

| run | play min | day | caught | delivered (named) | lines read/skipped | stuck (s) | errors | ending |
|---|---|---|---|---|---|---|---|---|
| chaos_1 | 8.1 | 1 | 0 | 0 (0) | 2/3 | 2 (170.4) | 0 | - |
| naive_1 | 7.1 | 1 | 12 | 0 (0) | 25/0 | 1 (94.1) | 0 | - |
| skipper_1 | 6.6 | 1 | 3 | 4 (0) | 0/32 | 2 (205.0) | 0 | - |
| optimizer_1 | 16.5 | 1 | 12 | 0 (0) | 0/11 | 2 (296.7) | 1 | - |

Notes:
- optimizer_1 died at 16.5 min when the test compositor dropped (not the game); re-run alone as optimizer_2.
- skipper_1 "4" deliveries were 2 real ones, each counted twice (fixed in 53ec25a).
- naive and skipper ran 12 min of wall time each (about 8 min of play).
- Economy sim (tools/econ_sim.py, current rules): optimizer meets the fixed quota by day 2 in 99.8% of runs; hoarding ends day 7 with 64.2k bits. Draft M3 rules (tools/econ_sim_v2.py): every strategy reaches day 7.
