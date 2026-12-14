# Metrics

Per-milestone numbers from real bot runs (tools/run_bot.sh, logs summarised by tools/session_summary.py). Runs at 1600x900, 60 fps fixed, on the headless GPU compositor.

## M1 baseline (2026-12-13, before M2 fixes unless noted)

| run | play min | day | caught | delivered (named) | lines read/skipped | stuck (s) | errors | ending |
|---|---|---|---|---|---|---|---|---|
| chaos_1 | 8.1 | 1 | 0 | 0 (0) | 2/3 | 2 (170.4) | 0 | - |
| naive_1 | 7.1 | 1 | 12 | 0 (0) | 25/0 | 1 (94.1) | 0 | - |
| skipper_1 | 6.6 | 1 | 3 | 4 (0) | 0/32 | 2 (205.0) | 0 | - |
| optimizer_2 | 36.0 | 2 | 26 | 18 (0) | 5/54 | 5 (367.2) | 34 | - |
| optimizer_1 | 16.5 | 1 | 12 | 0 (0) | 0/11 | 2 (296.7) | 1 | - |

Notes:
- optimizer_1 died at 16.5 min when the test compositor dropped (not the game); re-run alone as optimizer_2.
- skipper_1 "4" deliveries were 2 real ones, each counted twice (fixed in 53ec25a).
- naive and skipper ran 12 min of wall time each (about 8 min of play).
- Economy sim (tools/econ_sim.py, current rules): optimizer meets the fixed quota by day 2 in 99.8% of runs; hoarding ends day 7 with 64.2k bits. Draft M3 rules (tools/econ_sim_v2.py): every strategy reaches day 7.
- optimizer_2 (alone on the GPU, 45 min wall): reached the Factory reveal at 19:39 of play, on day 2, with 18 deliveries (1 Bloom). All 34 errors are the bot harness touching a freed node after the lift's scene change; 0 game errors. This is the "too fast" problem in numbers: the whole first arc in 20 minutes. M3 and M5 target day 7 and 3-5 hours.

## M3, first rules in (2026-12-13)

- optimizer_3 (60 min wall, before the scarcity change): 43.4 min of play, reached day 3. 63 deliveries, all blank Drifters: 21 on day 1, 30 on day 2, 12 on day 3 (one catch about every 35 s, as the sim assumes). No invitation before Day 4, so no reveal on day 2 (optimizer_2 reached it at 19:39). The Collectors took nobody: days 2-3 ask 12 and 30. Blanks top out near 30 colour a day, so day 5's 90 and day 6's 140 need kept, levelled ponies, which is what the design intends. Not yet proven on real input; optimizer_4 sleeps once the day's Requisition is met, to reach day 7.
- optimizer_5 (2 h wall, sleeps once the day's Requisition is met): 78.3 min of play, day 6. Deliveries by day: 9, 14, 22, 7, 2, 6, all blank Drifters. It met day 2 (12) and missed day 3 (30); the Collectors came from then on. Invitation on Day 4 at 44:18. 0 game errors; the 259 navigation errors are the bot's own path queries in one 13 s burst. Finding: the bot (and likely a player) never learned that a Bloomed pony counts 4 and a blank 1, and idled under "Meet today's Requisition". Fixed: the card reads "Colour 12/30: Bloomed ponies count more", and the bot delivers coloured ponies when short.
- optimizer_6 (delivers coloured ponies when short): met days 2, 3 and 4 (12, 30, 55) by giving Bloomed and named ponies (5 named delivered by day 4), sleeping after each. It reached day 5 at 26:24 of play with its pens empty. Then the morning card stayed up for the remaining 80 minutes: ranch.blocking_menu() did not report it, so the bot read "no menu". Not a player soft-lock (a player clicks "Start the day"), but every bot and the chaos bot were blind to it. Fixed: blocking_menu reports the card, and the bots close it.
- The shape so far: giving loved ponies meets the early days fast, and the pens are bare by day 5. Day 5 asks 90 and day 6 asks 140, so a player who gave everyone away early has nothing left. That's the trade-off the design wants; it still needs proof on days 5-7.
- **optimizer_7: the first full week on real input.** 97.8 min of play, day 7 reached, Color Day at 1:02:07, the reveal, the Factory path, up the lift for the Jubilee at 1:20:20. 0 game errors (the 11 others are the bot touching freed nodes after a scene change; 169 are the test display's cursor noise).
  - Deliveries by day: 9 / 4 / 4 / 19 / 37 / 43 / 28 (16 named in all).
  - Days 2-4 were met in minutes by giving named and Bloomed ponies (days 2 and 3 lasted 0.4 and 2 min before it slept).
  - Day 5 (90) was missed, and the Collectors came. Days 6-7 needed 36 and 19 blank Drifters on top of the named ones.
  - Verdict: the week now runs its seven days and the late Requisitions bite. Early days are still trivial for a player who gives away loved ponies at once: the "coasting" moved from money to sacrifice. Tuning to come: early Requisitions should ask for Blooms (not any colour), and the named-pony sacrifice should cost more in the ending (rule 8).
- **optimizer_8 (fresh ponies count half; stopped on day 5 at 44 min of play to free the GPU):** days 2 and 3 still met in under 4 min (it keeps ponies overnight, so they count in full by morning -- the intended play); day 4 took 15 min (9 in optimizer_7); day 5 at 26/90 after 14 min. The days now stretch as the Requisition climbs.
