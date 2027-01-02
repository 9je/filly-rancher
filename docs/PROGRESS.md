# Overhaul progress (OVERHAUL.md)

Read OVERHAUL.md first, then this file. Branch: `overhaul` (from v1-overhaul 36c44db), pushed daily to master (fast-forward). Decisions: docs/DECISIONS.md.

## RESUME HERE (2026-12-31, 11:42) -- THE OWNER'S NEW WORK RULES
Read docs/WORK_RULES.md (the owner's words) and docs/AGENT_BRIEF.md first, at the start of each work block. docs/REPEATS.md is the nightly checklist.
**Order today:** the watch (systems/watch) and the soak bot first, beside the open 12-24 notes; then the rest of today's list. Feature freeze at the end of Jan 1.
Films are cut: those not needed lie in scratchpad/gpu_queue/held, the lag runs in scratchpad/gpu_queue/alone (measured with nobody else running: SLOT_ALONE=1).

**Who owns what right now** (base d38ead75; the lead is the only one in shared code, and merges into wt-ground2 one branch at a time, suite after each)
| Agent | Worktree, branch | Its files |
|---|---|---|
| lead | ground2, wt-ground2 | shared code (list in AGENT_BRIEF.md), docs, tools/slot.sh, watch.gd, the beach |
| soak: MERGED 16:40 with all it found (ba23207c); worktree gone | -- | -- |
| ponies (rules 2, 8): all MERGED 19:20 after its third review (left behind after a stop: open 0 of 30, doorway 0 of 30; the lake's gate 5 of 25, was 9; one leaving the line no longer sets two on one place). Known: they walk more when you shuffle in 1 m steps | nobody | |
| tumble + game spots (3, 6): all MERGED (17:43: she brakes at your side, steps back to 1.85 m when a talk begins too close, stands beside a taken spot); reviewed by the lead; worktree gone. Known: 84 of 932 placements still with a fault, 68 where a pony has no room and offers no game; Tumble's head shakes at a trot; Night Light's swing sets off "upside down" | -- | -- |
| scenes, stuck, pause (5, 7, 11): MERGED at 84183931 (12:20); quit in the middle of a film MERGED 14:50 (a36d5499; 4 of ~11 real runs done); goes on with the rest and days 6, 8, 10, 12 | life, wt30-life | rule_scene, rule_stuck, rule_pause; systems/cinematic, bark.gd, pause_menu, stage_actor, heist_board, human_days, story timers | PAUSED (three helpers at most): left are the con, the mail wall, cider, days 8 and 12
| frames, low preset, friend log (4): MERGED 15:20 (b91690dd). Not seen on a screen yet: Lowest and back to High. NO autoload above Updater, ever | films, wt31-low | rule_frame, frame_notes; auto_quality, friend_log, perf_log, render_budget, settings |
| words (1): round 4 MERGED 16:36 (the last five games, the fall at the Strip); worktree gone. A new stranger has still to judge those five | -- | -- |
| barrels, the kick (encounters/smash_pose.gd: play_once(&"buck"/"kick"/"dig")), eight rude replies: MERGED 14:40, worktree gone | -- | -- |
| dragon, Cloudsdale, Appleloosa: MERGED af8d9aa6; its next part has the pause checks of the Appleloosa and Cloudsdale games (41793a2a). That merge conflicts in salt_bar.gd and twitchy_tail.gd: keep the pause checks of BOTH sides | games, wt30-dragon | world/dragon*, magic_duel, cloudsdale*, cloud_*, appleloosa*, apple_*, salt_bar, swarm, dash_kite, twitchy_tail |

| Tumble again (shakes, running backward, swinging after a talk, pacing, stop and go): reviewed twice, MERGED 15:34 on 01-01 (be6951db). Left: passes through you for a moment when you double back at 8 m/s; stays in a talk's shot on a bridge under 2.4 m wide. Not seen on a screen or in an exported build yet: tonight's soak | gone | none |
| scenes again (led_out, want_it, mayor_intro over name entry, scenes without an end): REVIEWED, MERGED 14:48 on 01-01 (327af5ac); worktree removed | gone | none |
| areas (the stand of the Elements, the eyes and the bouquet, Steven Magnet on vacation, the last little room): MERGED 15:10 on 01-01 (e46d7580), cold runs without a freeze; worktree removed | gone | none |

**Presets on the owner's PC, 1080p:** graphics work per frame High 1.9 ms, Medium 1.16, Low 0.82, Lowest 0.73. Video memory hardly falls (2330, 2166, 2099, 2089 MB): pictures 1408 to 1218 MB, meshes 640. A card with 4 GB or more has room. One with 2 GB is full on every preset: KNOWN LIMIT, left (it would take every picture in two sizes).

**Dragon's clips and gaits: MERGED 16:06 on 01-01 (d4c03c86), reviewed; worktree gone. No helper has files now.** One mistake the review found, mended (76f8f221): on a screen faster than 60 Hz a pony moved in the physics step slid along standing (`pony_life.gd` `_still`; test_steps). Not seen on film.
**Pushed 01-02 01:16:** 17adf462 (suite tw71, 491 of 491). Tonight: night.sh as soon as the owner is off the PC (films 02-04 in gpu_queue first). Tests that only wait use `test/faster.gd` (19 minutes of the suite less).
**Since then (01-01):** casino guests go round one another; Sunny Acres' front walls and floor closed (9 holes, every soak run that went in fell through); Lyra's first game began 19 s after the first E, because each further press turned her round on her way: 5 s on film now (ask_first9), and no button over a pony who has heard you; SPACE and C stand in the lines of Lyra's and Fluttershy's games; a pen's and a region's gate has uprights and a brace (not seen on a picture yet: gpu_queue/03_gates.job).
**Owner, 01-02 02:31:** "be productive and i want an artifact to review in the morning to see progress since last playtest and any decisions i need to make like tumble voice dont stop work just continue building". The page: artifact 499a4149-4721-4e0b-812c-2635d561c5c8 ("Filly Rancher morning review"; source in the job tmp, pg/site). Their taps are in its database, collection `picks` (tumble, taskline, eased, water, twilight): read them before asking anything. Its "Last night's run" still needs the soak's and the lag's results.
**Night of 01-02:** soak of c3538f65 since 03:01, six hours (linux, debug, wine), then the lag jobs alone. Both endings played whole, with a quit and load inside (`ending_probe.gd`): one fault, the evil ending's door stayed shut after a load while a pony's game was on beside you. Mended a32feb06 (`last_opened`), played again: clean. The other stories that wait for a quiet moment come as soon as you leave the game; nothing of them is lost. Hints over a pony with news, a sighting, a new mark: six words at most (c3538f65). The watch no longer tells of the Flutterbat hanging and Night Light on his back (2883b0de). "Pushes every way" at (-30.5, -32.5): a house wall, she walks out 7 ways of 8. Long save (seed 11): days 1 and 2 clean, stopped after Day 2 to let the night build have its turn, goes on from that save.
**Three more of repeat issue 2 and one of the shakes (01-02, 04:05), each played before and after, not in tonight's soak build:** (1) a loaded game gave no quiet: a pony's game was on you at 0.0 s, now 14 s like a morning (bc73daea, `room_probe.gd`). (2) The world's surprises (happenings.gd) did not keep the pause after the last thing (01b1b8c9). (3) Nearly every pony shook 21 to 25 degrees as you won her and walked off: `Pony.turn_to()` (b2504344, `her_shakes.gd --off=1`: 34 turns back to 3, 26 to 6). Left from the same list, rare: a pony in your line shaking at a walk (Cheerilee, 3.7 s, once; Sweetie Belle), Tumble by 2 to 4 degrees.
**Looked into and left (04:55):** the gray pony's meeting 1 s after a game (the bot had put itself down there by hand), rainbow_run 4 s after a talk (walked onto that story's own ground: meant), the tour's beat after 17.7 s of 20 (came for it: meant). A pony shaking in your line: six in the night so far, all by the pens; not seen in 2 x 283 s of leading two and five there (`line_shakes.gd`), so UNVERIFIED and nothing changed.
**Helper notesp merged (05:30, d4cc76dc), its folder removed:** ten rows of Dec 24 played: P79, P105 and one of P138 fixed, the rest in docs/UNVERIFIED.md. Found on the way, open: from day 17 an ignored Dragonshy keeps its cast by the stage all day (Applejack's rope and Dash's kite wait as long); "You: on her side" on the wolf is a false alarm (`player.carried_lean`).
**The Windows bot stood from 04:19 to 04:54** behind tests and helpers for a place: the bots have two of their own now (tools/slot.sh). Helper notesq hands in by 06:45. Suite tw74 runs in .worktrees/suite (remove after the last one).
**Helper notesq merged (05:48, afba7312), its folder removed:** eleven rows of Dec 26 played, docs/UNVERIFIED.md. The Crusaders' endless shouting and a call in the very frame a scene ends: fixed after it (49a1d27f). (Fluttershy "is not there" in strays:_told is her voice over the four tags: meant, marked.) Open from it: Caramel has no room at a new game's start (6.1 m of 6.8). No helper runs now. Suite tw76 on 49a1d27f: 492 of 492. PUSHED 4c960293 (06:40), .worktrees/suite removed; the page (artifact 499a4149) is updated but for the night's numbers.
**A new save from Day 1 on the pushed code (06:41 to 07:22, days 1 to 3, seed 12):** 0 errors; it found three more of repeat issue 2, each now fixed and NOT in the night's soak build: (1) nopony sets her game out in the pen yard (spawner.gd `pen_yard`; Berry Punch's was on there eight times in a day; 4f70690b); (2) the ponies shaking by the pens: gone ahead to wait they were pushed to and fro half a meter from their place (pony.gd follow_point `stands`; `line_shakes.gd --home`: 5 shakes before, 0 after; 6b0a5816); (3) the empty yard keeps the pause. Dragonshy holding the lawn from day 17: meant, left. Suite tw77: 492 of 492. PUSHED 8652bc5c (08:10). **Jan 2, morning:** soak 16.8 h in 41 starts, no crash (report: scratchpad/soak/night_report.txt; leftovers in UNVERIFIED). Lag, 28 runs: all 42 games measured, the swarm, the hurricane and the duel at 60 a second; the single hitches of 0.1 s are the probe putting a pony down, not the game. 18 lag jobs wait in gpu_queue/alone for tonight. Appleloosa's games that hold you say how to walk away, and Unstuck ends them (b922122a, suite tw78 492 of 492). NEXT: a local 0.1.13 test build, `winvm run` with scratch win/update.ps1 (0.1.12 to 0.1.13 in the game, on real Windows).
**Turns:** the three bots hold three of the four places of tools/slot.sh all night; the lead's own runs use SLOTS=5 or 6 (memory guard stays; the lag job waits for all six).
**Helpers, 01-02 02:40, both stop by 08:30:** notesq (wt31-notesq: Dec 26 rows nobody had played: crystal_caves, encounters, happenings, char_game, calls_you, coming_over, apple_station), notesp (wt31-notesp: Dec 24 rows: char_games of the ponies named, the crystal puzzle, the deep wood's monsters).
**More of last night's finds, no faults (01-02):** "two of collector_visit" (a trade, not a name; left out now), Twilight under the ground in want_it (she comes up out of the bush), "the clock runs under the pause menu" (mended before), the 39 falls in the Factory (before its floor was closed), "pushes every way" at (-72.9, 39.5), (-50.5, 23.1), (-95.1, 21.2), (-34.5, 32.3): with the keys she walks out of each (scenes/test/pocket_probe.gd --at=x,y,z).
**Tumble on ponies' backs (01-01, 23:45):** landed on one as a talk began, she stood up there all through it (test_off_a_back.gd: 200 ticks and more on the old code, 61 now); `Steps.off_a_back()` in npc.gd. Ponies were not seen to do it, so pony.gd has no such thing.
**Last night's finds gone through (01-01, 17:00):** meant, and the watch knows it now: you on top of the rolling fight (want_it), the basket of the balloon, Trixie in her cabinet, Night Light on his swing, Dash flying over her line, the eel's somersaults. Mended after that build, to be seen tonight: pen ponies in the air, Tumble's shaking, the Mayor over the name entry. Your tail's jumps (700 or so) were mostly you whipping round under it; the rule leaves the turn out since. OPEN: derpyhooves and vinylscratch a little off the ground, sweetiebelle in the party cannon.
**Holes, `scenes/test/holes_probe.gd --place=X [--deep=1: from every stretch of it]`, all ten places searched (01-01):** none in the Palace, Rainbow Factory, TideBeach (first 150,000 spots), GhastlyGorge, Appleloosa, Canterlot, Deep Everfree (--deep). Found and closed: Las Pegasus 4 m open on each side of the forecourt (37), its stage's boards 1.4 m short of the walls (6), the Crystal Caves' third mirror, round its far end (2). Caught by the place itself: Cloudsdale's edges, the caves' split (8 at the bottom of it), the gorge's gap. The heist's pens and vent none (big_night_probe.gd --holes=1); of its presses only the 177 spots before the first shut press. A fall anywhere is caught 20 m down (was 45).
**From last night's soak, mended on 01-01 (each has a test that failed before; tonight's soak has to come back without them):**
- "octavia / trixie / pinkiepie floats" in a pen, 1 to 6 m up, for good: every E at the pen starts a little hop, and a hop begun in the middle of another took that height for the ground. `systems/stands_at.gd` keeps the ground; hops and the things in `pen_habits.gd` go through it. v0.1.12 has the fault.
- The big night, ponies in one another 11 times in one play: before a shut press they all went up to its edge, and let out together they all ran to one spot (`night_line.gd`: her place is behind the one before her, standing or not); on the grate two looked at the same point (`night_vent.gd`). Played again: 1 brush, 0.36 m, the same 29 s, all six out.
- "two of ..." (440 lines): no fault of the game. 0 of 10 runs from a real new game had one. Carrot Top and the others came from the bot's own "start on day N" (mended that morning, tools/gate/soak.gd), Rainbow Dash from the old save of Dec 7 that has two of her, the Mayor from debug jumps into one story while another waited.
- "scootaloo: sunk": the Crusaders' wagon stood where she waits for the mind readers (`crusade_jobs.gd`).
- "ranch:_tour_beat begins while a pony's game is on": the tour waits (`_tour_tick`). Test on the source only.
- No faults: Tumble on the tour and Trixie in her cabinet are heard and not seen on purpose (`told_over` in the shot).
- Left as it is: "no room for her game near her" (235 in 25 h, 98 of them right at the start): she has no game there and is moved at the next part of the day (`spawner.gd` `_cramped`).
- No fault: "every pony spawned" at 7 boots of late saves. The check counts those you keep now.

**Pushed:** 05:15 on 01-01, 7fab1596: two crashes of release builds (the slumber party's thrown pillow, seen twice by the soak bots; a pony's mouth put away before a scene, seen in a test, also in v0.1.12) and some 50 places of the same kind. tw66: all 483 files pass in one run on that code. Since then only the watch's rules and the soak bot (own tests pass).

**What a release build dies of and a debug one only says:** `gone as T`, `gone is T` (hangs), a typed list's append/has/find/erase with a freed thing, `for n: Node in [gone]`. is_instance_valid comes FIRST. tools/freed_check.py (in parse_sweep) looks for it.
**Tonight:** `setsid nohup bash scratchpad/night.sh 8` once Tumble is merged and the full tests are through, by about 21:00 at the latest without it: builds the pack, three bots for 8 hours, then puts the 29 lag runs in the queue one at a time. Log scratchpad/night.log, report scratchpad/soak/night_report.txt.
**No size cap any more** (owner, 11:30): efficient, and no lingering files. A worktree goes once its branch is merged and its films are taken.

## 2026-12-31, 14:25 -- first minutes shown to two strangers (18 stills): 12 sure, 6 guessing
Fixed: the coin task that never ticked is now "Find a pony a home"; the goal names the heart; the bag shows pony heads; "Pantry 0" gone, "Food" when there is some; Sunny Acres is its sun on the compass; "You get 50"; signs peppered with dots (Godot's own distance fade, 0 to 10 m, on every board not yet walked past; the cut was not the cause). A third stranger (15 stills): 7 sure, 4 guessing, 4 to watch. After that one: the letter's goal names the mailbox, one sun on the compass, "You have 50 bits", price boards say Plot. Filmed again: signs clean at full size. A fourth stranger after 16:00. Not changed: price boards far off, the letter's "why", who sponsors the Pony Show (on purpose).

## 2026-12-31, 07:45 -- newest (later than any "RESUME HERE" below)
- Live: v0.1.12. NO BUILD until the owner says yes. Pushed: 09483d27 (tw52: the usual three only).
- Pushed since 05:45: the half-second stop of a fresh install (Winsome Falls on the loading tour), 1432 hill trees set on the ground, the caves' mirror exact, quilts on the ponies in the pens, unseen ponies rest.
- On wt30-all, not tested as a whole yet: no word of the gala's dance where the arrows fly, the ink line in the first picture after a cut, docs/LAG.md.
- Helpers: wt30-dragon (.worktrees/games: Dragonshy, three camera shots left after dragon_c), wt30-life (.worktrees/life: the slumber party's shots through a head, the masks, the lantern), wt30-lag (.worktrees/wild).
- 12-24 notes: what is left wants ears or a play, but P24, P34, P51 (films in the queue) and P3 (measure).
- Before a release: scenes/test/bake_valley.gd (rnl.res is stale), tools/looks_note.sh.

## 2026-12-31, 05:45
- Live: v0.1.12. NO BUILD until the owner says yes. Pushed: all of wt30-all, tests clean (tw49: the usual three; Octavia's test fixed after it and run alone).
- In since 03:50: "Magic Duel" (Day 16, world/magic_duel.gd), the slumber party with the yard to itself (world/ slumber party, its last films still to be seen), a second day in the wood, crab day, the round one felt all the way, the camera in rooms below ground.
- Helpers: wt30-lag (.worktrees/wild: every frame's cost; unseen ponies posed in full are the largest part), wt30-life (.worktrees/life), wt30-games (.worktrees/games: second rounds for Marble Pie and Milky Way).
- Long life, seed 311, one save: six days, no script errors, nodes 7850 to 7950 after every load. Stopped for memory; its save is kept and can go on.
- Films wait for 12 GB of free memory: one large headless probe at a time.
- Next: films of the open 12-24 notes (07_45_*), lag on the GPU (08_5x_*), then beach, Cloudsdale, Appleloosa, caves. Jan 2 and 3: no new features.

## FRIENDS BUILD 2026-12-18 (branch core-loop; owner decisions in docs/DECISIONS.md, roster in docs/ROSTER_GAMES.md)
- [x] Char game kit + harness (tools/char_game_test.sh <pony>); open_spot/arena so layouts avoid trees.
- [x] All 34 games merged (A 12, B 10, C 12), every one CHAR_GAME_OK in the main checkout; contact sheets looked at.
- [x] Real map (bigfind_probe): all 9 big finds play scene -> game -> win -> follow -> pen at the gate -> Depot places -> paid.
- [x] Real input (naive_13): a char game won in 13 s. Lotus was too strict on the hill path (naive_12): widened.
- [x] Fences hold (fence_walk_probe 0/24); starter pen; Windows export boots on real Windows (winvm RANCH_OK).
- [x] Drifters out (spawner DRIFTERS=false); 9 ponies cut (25% cap); Bloom out of Days 1-3.
- [x] Opening: no long cutscene; Marigold barks; Derpy crash scene moved to a Day 2+ find by the Market.
- [x] Big finds by day (CanonSpots.DAYS); scene then her own game (bigfind_probe: Rarity scene -> game at 0.7 s).
- [x] Twist: Day 4 dawn cart behind the Depot, grey first pony with your tag + unsent letters (twist4 renders).
- [x] Stale text: H card, loading tips, Spike tips, welcome letter; Act One mail from Sunny Acres Homes.
- [x] --day/--spot/--open-all/--no-text; bookmarks first_view, yard, day3.
- [x] Day 1-3 playthrough (scenes/test/playthrough_d13.gd): GPU Linux run D13_OK with the twist cart and the
      end card (playtest/2026-12-18/d13_linux5); the shipped FillyRancher.exe on real Windows (winvm, headless,
      override.cfg makes the script the main loop) D13_OK: 6 won and placed, 3 permits, Day 4 dawn
      (playtest/2026-12-18/d13_winvm). Fixed on the way: a big find stood back at her spot after being placed.
- [x] Zip: build/friends-2026-12-19-final/FillyRancher-windows.zip (the exe tested above + README).
- [x] 2026-12-19 (owner: "we never played", hours more before tonight's play):
      - A big find waited on Marigold's welcome (the Scoop flag) and said nothing: Applejack did not
        start for a steward Marigold had not caught (GPU diag: every other trigger condition true).
        Now reaching a big find completes the welcome (ranch.finish_arrival). Headless run with no
        welcome at all: Applejack won and placed.
      - --no-text really hides every word (scenes/test/no_text.gd); all 32 roster games won in the
        harness with text hidden (playtest/2026-12-19/notext_games, frame strips).
      - The dark lumps past the orchard are RnL's zap-apple trees (rnl_zaptree, dark canopy with
        lightning, as in the show): canon, not a bug (naive_31 t03_45 up close).
      - naive_31 (real input, 15 min): no crash; the bot stalls because systems/objective.gd still
        names the Drifter loop ("Catch and pen a Drifter"). The card is not on the friends HUD, so
        a player never sees it; the bot follows it. Gems are still live (pens make them, the Market
        buys), so "Market, sell gems" is true, not stale.
- [ ] Known: the playthrough bot cannot reach Pinkie Pie / Rainbow Dash after their scenes, but bigfind_probe
      on 904d2aa wins and places both (scene -> game 0.7 s -> won 4-6 s -> +300): a bot gap, not the game. Old saves
      do not load cleanly (test_old_save_loads, pre-existing); Proton on this PC cannot run the Windows exe
      on the GPU (vkd3d aborts, the 16:20 RC too). Full suite timed out at 50 min under load: not run green.

## NEEDS JORDAN
(nothing)

## M1 -- audit and harness: DONE (tag overhaul-m1)

## M3 economy: rules in, proof done (tag pending the end-of-M3 gate)
- [x] Yield, daily Requisition in colour, Collectors take your best, upkeep cut, gem pay cut (f4a1754 and on).
- [x] optimizer_7: the first full week on real input, day 7, Color Day, reveal, Jubilee; late days bite (METRICS.md).
- [x] f5624b6: a pony not kept a night counts half (early days no longer met in minutes).
- [x] ae910bf: Lights Out weighs the week (no more than 4 named ponies given).
- [x] optimizer_8 under the half-colour rule: day 4 took 15 min, against 9 before (METRICS.md).
- [x] Race abilities at level 3: done in M5.
- [ ] End-of-M3 gate, done together with M4's (both milestones touch the same week).

## Current milestone: M4 story and structure
- [x] docs/STORY_STRUCTURE.md written first: acts by day, beat sheet, endings, dialogue cuts, voices.
- [x] 0dc2eb6: Act Two at Day 3's dawn; invitation Day 5; Color Day Day 7.
- [x] Dialogue and letters cut 3,347 to 1,805 words; no run past 3 boxes; originals in _archive/dialogue_m4/ (502aa92, 075cd05).
- [x] World clues: the cable and night carts to the Works from Day 4; Tumble will not enter the Depot yard from Day 4; the gift shop's dye jars are your delivered ponies by name; an ignored Survey answers itself with your best pony.
- [x] The climax card shows the better ending's counts before the lever.
- [x] Carts rendered and looked at (playtest/2026-12-14/m4_carts, c5dbff3). [ ] Dye shelf render.
- [x] Skipper gate called at skipper_9 (no stall over 5 min in 3 days; six guidance fixes); full week in M8.
- [x] GAME_BIBLE word counts refreshed (5ac78ef).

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

## M5 depth (started, design in docs/DEPTH.md)
- [x] Race knacks at level 3: Green Hoof (earth eats slower), Cloud Catcher (pegasus: every 4th gem doubled), Spark (happy unicorn lifts her pen); sparkles over the pony.
- [x] Wild food: bushes in the meadows ripen at dawn, walk through to pick (owner's "broke with full pens").
- [x] Favours pay 3 apples as well as bits.
- [x] Pony Show (265e362): a podium in the square, Coat / Spirit / Speed by day, three rivals rising with the day, purse and a bond bump; renders scratchpad/show_wt looked at.
- [x] The Bloom wait shows its lever: "Play again in 12 s (Bloom 45%)" (59e0d32).
- [ ] Naive first playthrough at 3+ hours: the clock caps the week near 1.5-2.5 h (DECISIONS); measure, then lengthen.

## M6 the rot (started, plan in docs/ROT.md)
- [x] Grey by day (dread 0 on Days 1-2, to 0.22 on Color Day); morning card cools; HUD says "yield" from Day 6.
- [x] Meadows thin from Day 4; the town faces the Works at night from Day 5; a far-off thud at night from Day 5; ponies hop less and idle longer.
- [ ] Renders across days 1, 4, 6 for the fresh-eyes "describe the arc" test.

## M4 skipper gate (in progress, 2026-12-14)
| run | game min | day | catches | delivered | stall cause found | fix |
|---|---|---|---|---|---|---|
| skipper_4 | ~6 | 1 | - | 2 | walked into its own new pen | bot re-bakes its map (6bdf134) |
| skipper_5 | 34 | 3 | 13 | 3 | Depot with nothing to ship; "follow the sparkles" | catch card; "catch her!" (4c84723) |
| skipper_6 | 35 | 3 | 11 | 2 | Depot with a pony in the bag (pens only) | pen-first card (99a627b) |
| skipper_7 | 37 | 3 | 10 | 6 | sightings hid the main goal 5-10 min | sighting leads 90 s (8c7ffa5) |
| skipper_8 | 37 | 3 | 10 | 6 | colour goal had no trail; blank Palace card | trail + card (cdcbe95, 514bc37) |
| skipper_9 | 35 | 3 | 19 | 14 | none over 5 min; waits are for a Bloom (M5) | gate called; full week in M8 |

## M6 blind review (2026-12-14, m6_blind, renders m6_rot3)
- A fresh Opus reviewer, given 16 shuffled shots, named the arc unprompted: "the colour drains out of a cheerful town until it is a still, moonlit husk". It placed Day 1 first, but could not tell Days 4, 6 and 7 apart by day, and judged Day 1's night the most drained (night grading louder than the week). Fixed: unease ends at 0.85 saturation; the player's view (m6_rot4) now steps Day 1 -> 4 -> 6/7, looked at.
- Its other finds, for M7: hard moonlight shadow stripes at night; Cloudsdale reads as a flat grey cut-out once greyed; ponies lying on their sides read as ragdolls; in the player view the Drifter banner overlaps the player pony, the signpost is huge and cropped, "owed" is low-contrast pink, Spike's fins read as flat wings.

## M8 ship (early checks)
- [x] Linux and Windows exports build (2026-12-14).
- [ ] Build size 1.3 GB (BC7 textures since cdc2a89): cut for colour maps, drop probe assets; re-measure video memory.

## Next 3 steps
1. Skipper gate (skipper_5 running after the Depot-door guide fix and the bot's nav re-bake).
2. Full suite result; then the end-of-M3/M4 gate: bots, visual QA, fresh-eyes review, METRICS, tags.
3. M6 renders by day for a fresh-eyes reviewer; M5 pony shows.

## CORE_LOOP overnight, branch core-loop (2026-12-15; temp branch, never to master unasked)
- [x] Hunt: trust catch, temperaments, followers as the bag (hunt-catch, merged 667754a).
- [x] The RnL Ponyville valley is the world (df31d9e converter + loader; ac1935a layout; 595a56c spawn, mesh colliders for hills/fences, edge walls, orchard in the apple rows). `--old-world` boots the old map.
- [x] Drifters cut to 1-2 a zone, respawn 300 s (ac1935a). Focused tests: spawner 30, region_registry 10, pacing_tuning 2, race_card 22, trust_rules 21, race_parts 2, race_runner 7, ranch_world 21, pen_gate 14 -- all pass.
- [x] Sunny Acres Homes (Act One rewrite): merged 48a99e3; valley renders playtest/2026-12-15/sunny_valley; family yard in town (480ec47). Focused tests ranch_world 21, hud 47, letters 9, depot_menu 33, ranch_creation 11, ranch_days 8, objective 18 pass on the merge.
- [ ] Review artifact: tools/review_page.py + playtest/2026-12-15/review_spec.json -> playtest/2026-12-15/review/.
- [x] Valley load time: ~3 s (S3TC textures). Level pads under the clearings; buildings collide as meshes (5b386f8).
- Known: bots and beam-catch tests broken by the hunt; the night meadow spot is bland; Act Two and Phase 4 not built.

## Overnight 2026-12-15 -> 16 (cinema scaling)
Owner (going to bed): Derpy + Maud took too long for the size of the roster; plan more work.
1. Finish Derpy + Maud: reviewer notes, final render, second independent check, review page with voice options, commit.
2. Instant replay stage: boot once, replay a scene on demand (target ~1 min a take, measured).
3. Scene gate on every take: path vs collision, wall depth, hooves on land, sight lines, flicker, faces in frame.
4. Encounter blocks: arrive (fly/walk), close line, insert, reveal, two-shot, exit, with auto cameras.
5. Third pony from blocks (Fluttershy), timed end to end.
6. Voice research (no GPU): better pipeline options than IndexTTS-2/Ponybook.
Morning: review page with clips, voice options, Fluttershy, time per scene.
Done 2026-12-16 ~00:15 (df4525e on core-loop; page https://claude.ai/artifact/8iApVnqA4KqrLzmJoCmWDT v 1797397865-7cf0):
- 1 done: Derpy v4, Maud v4 after two independent frame reviews (r3, r4); still rough: Derpy lands in a heap not a flat splat, no mailbag; Maud's offered rock looks like Boulder.
- 2 done: replay stage, ~2 min a take (Derpy 92-111 s, Maud 166-248 s, Fluttershy 112-150 s).
- 3 done: gate on every take (PATH_CLEAR, WALL_DEPTH, SIGHT_HIDE, FACE_CROP/FACE_OK). Todo: let insert shots declare no face so FACE_CROP skips them.
- 4 done: encounters/staging.gd blocks. Todo: close-up distance should scale with rig size (ReVAmped rigs are bigger); mane side picks the camera side.
- 5 done: Fluttershy "Um... hi." in ~1 h, 9 takes (two were rig fixes the next ReVAmped pony gets free). Not independently reviewed yet.
- 6 done: docs/research/voice_options_2026-12.md; top pick per-pony GPT-SoVITS fine-tune on PPP clips + show-clip reuse; needs ~5 GB disk (14 GB free) and owner's go.

## 2026-12-16 day (owner at work)
- Review r5 (independent, frames only) found problems in all three scenes; all fixed and re-checked by frame:
  Derpy's pancake splat and look at the letters, Maud's hidden Boulder and bow, Fluttershy's single peeks, visible
  smile and walk behind the hedge. Commits e805563, c0b35c2.
- Rainbow Dash's first scene (rainbow_hi): nap on a cloud, rainbow-trail loop, "Bet you can't beat me to the castle."
  First take to usable in about 1.5 h, mostly on her rig's missing wing mesh and eyelids.
- Voice: GPT-SoVITS installed (venv-sovits, 14 GB with ROCm torch), Fluttershy's dataset built and preprocessing run;
  training queued behind the renders.
- Trixie's first scene (trixie_hi): smoke-puff entrance, horn wind-up that fizzles, "...challenges anypony to a magic
  duel!" 6 test takes. Octavia's (octavia_hi): the lost bow, deadpan, "...Help." 3 test takes. Finals on the page.
- Derpy's mailbag (c473aef). Spike: no model on disk (data/ponies has none), so no scene yet.
- Voice: Fluttershy trained (SoVITS 8 epochs, GPT 15, about 1 h on the GPU). 18 samples on the page; all long lines
  transcribe word for word, pitch in her range (median 321 Hz real, 253-395 by mood). Her line is in her scene.
  Rainbow Dash training started.
- Rainbow Dash's voice trained (same recipe). 18 samples on the page; her dare ("happy a", the one take recognition
  hears exactly) is in her scene (rainbow_v2). Some takes blur "Bet" into "But" and "keep up" into one word.

## 2026-12-16 evening: cinema take 5
- Derpy D1-D5 fixed (flush splat, two-stage get-up, mipmapped stamps, eye lighting, softer faces).
- Fluttershy F1-F6: wider hedge and shallower hide, slower duck, trimmed lower lashes, smooth curved walk (FlightPath.walk), player grounded by raycast (Staging.floor_at), critters (encounters/critters.gd): bird burst, bunnies, butterflies, synthesized chirps.
- Octavia: cello, stand facing her (moved out of her close-ups), Smells Like Teen Spirit sheet (owner's easter egg); the bow-in-mane reveal was cut (it would solve her bow-trail quest).
- Subtitles: the owner's pick, white text with the speaker's mane-color outline, centered in the bottom letterbox bar, sized at 5% of screen height.
- Rainbow Dash voice retrained as rainbowdash2 on all 1655 clean clips; ASR 15/18 exact (old model often heard "But"/"Kiba").
- Review page take 5: playtest/2026-12-16/take5 (six finals + RD old-vs-new voice takes).

## 2026-12-17 overnight (stopped at usage limit, ~03:30)
- Take-6 page created: https://claude.ai/artifact/TYsRdzME6m1teCEKVbTW3v (6 clips at 1080p, trimmed to the cutscene).
- Rainbow Dash face (lips, real lids) via --face-map; Octavia/Trixie painted blink now shows a closed-eye arc in coat color.
  Finals: octavia_v7, trixie_v8 (checked). rainbow_v10 is WRONG (head shape key dropped); re-render rainbow_v11 next.
- New scenes pinkie_hi, applejack_hi, rarity_hi: stage takes n3_pinkie_hi, n2_applejack_hi, n3_rarity_hi look right;
  not yet final-rendered, flicker-checked or on a page. Pinkie reconverted with face flexes.
- Next: finals rainbow_v11 + three new scenes, checkclip each, add a "new scenes" section to the take-6 page.

## 2026-12-18 friends build, day run (night 1 was lost: I stopped instead of starting)
Plan: docs/FRIENDS_BUILD_PLAN.md, first hour: docs/FIRST_HOUR.md. Usage checked with `claude -p "/usage"`.
- [x] d179184 race / seek / buck encounters committed (were uncommitted WIP; parse OK, tests pass).
- [x] 032d49c "To be continued" card at Day 4's dawn (ui/preview_end_card.gd), first-hour script.
- [ ] Map audit and fix: helper on branch fb-map (worktree ../fr-wt-map), docs/MAP_AUDIT.md.
- [x] Dialogue and sound pass merged (c2feba5): area ambience beds, footsteps by ground material (every valley step was wood), UI/market/gate/mail sounds, first-meeting talks cut to 3 boxes.
- [ ] Cutscenes in the game: helper on branch fb-cine (../fr-wt-cine).
- [x] Encounters merged (fb-enc): race arch, seek, buck + new creep (skittish), tiptoe (sleepyhead), flower (loner); a happy beat before every catch.
- [x] Naive real-input runs (seeds 1-3) found and fixed: no hint after a spook; first pony could need a treat with an empty pouch (first pony now easy); a townspony falling through the valley (compass 118 km, 4 min stall). Bot now wins ponies by the hints (beam catch is gone).
- [ ] Known: camera through buildings in some clips; a won pony vanishes ~2 s after the catch (teleports home); North Meadow untextured; toast queue delays how-to lines.
## 2026-12-18: canon cutscenes in the game (branch fb-cine)
- Eight canon ponies pinned at valley spots from Day 1 (game/encounters/canon_spots.gd); walk up facing her and her scene plays (game/actors/player/canon_scenes.gd); she is won over after; played-once is story flag cine_<id>; hold Esc/Space/E to skip.
- Derpy's opening plays after the arrival flyover on a new game.
- Harness game/scenes/test/cine_ingame.gd: real-input walk-ups, CHECK lines for control/HUD/leftovers, spot search, stills, ray and ASCII probes. Clips: playtest/2026-12-18/cine_ingame/.

### 2026-12-18 afternoon: export check
- Trial exports (Windows and Linux) failed the boot checks: `height.bin` was not in the export (only .json/.glb are packed by default), so exported valleys had no level pads and the homestead sat on a slope. Fixed by adding `height.bin` and the voice takes to `include_filter` (4b78eba). Proton smoke: RANCH_OK, PASS.
- Boot checks no longer count canon ponies at their scene spots as wild-crowd ponies (5bccb40).
- Hunt: the first pony is never an encounter scene (90634bc).
- [x] Take 9 merged (c2e6cb3): Trixie toon smoke + working trick, Fluttershy tail clear of the hedge, AJ redo (no leg/tear/APPLE.MOV), Rarity gust insert, Maud boulder, Rainbow fluff blanket, Pinkie cartoon sounds + captions. Owner page: https://claude.ai/artifact/PxwpzDbTHHqrkYb4AFccse
- [x] Won pony no longer vanishes beside the player: she trots 30 m before the yard set-down (6b1e728, test_won_pony_stays).
- [x] Ranch track dips 12 dB under every cutscene (fef57d2).
- [x] Map round 2 merged (fb-map2): painted grass on every meadow (was washed pale), North Meadow fixed (old rim + pastel skybox hills), south-bank canopy cut, skybox houses/trees given colliders (camera and player went through them), Night Meadow fence follows the hill, perf measured (73-219 fps, dressing ~0.1-0.4 ms). Open: M16 pale teal sheet at the north edge, a thin blue seam near (-50,-110). Details docs/MAP_AUDIT.md.
- [x] F9 tuning menu merged (fb-tune): 17 bounded sliders (player, camera, wild-pony trust/spook, encounters, day clock, Drifter wait, music/ambience trim), saved to user://tuning.cfg, defaults = old constants (test_tuning).
- [x] Later visits merged (fb-visit, 55fd9d6): Fluttershy's bunnies, Maud+Pinkie "Flock of Seagulls", AJ APPLE.MOV; clips playtest/2026-12-18/visits, on the owner page.
- [x] Compass skips locked regions (4f3288d); pen build while standing on the plot steps her off (1b2ea74). Naive seed 6: 3 catches + first delivery by 9:26 game time.
- [x] Windows VM (Server 2022, real Windows): the 13:21 export boots headless to RANCH_OK, exit 0 (winvm run). Final build gets the same check plus a windowed pass.
- [x] Map round 3 merged (fb-map3, 7a96d33): see-through tube so trees never hide the player, Night Meadow shards gone (underlay), M16 teal fixed, edge tufts/shadows softened, wide signs step aside, toned trunks/hay. Left: plain rim slopes at the west/SW edges, Depot lawn shadow line, rough skybox houses up close, dusk NPC brightness. Details docs/MAP_AUDIT.md Round 3.
- [x] Release candidate from 7a96d33: build/friends-2026-12-19/ (FillyRancher.exe, FillyRancher.x86_64, README.txt). Linux export boots to RANCH_OK; Windows export boots to RANCH_OK on the real Windows VM (exit 0). FillyRancher-windows.zip (552 MB) zipped.
- [x] 20-minute chaos run (seed 7, 372 actions incl. 6 loads, 3 saves, 11 resizes): no crash; its one 'softlock' was the new-game flyover + Derpy opening running past its 30 s limit (it never holds a skip key). 137 'ss is null' errors are the headless compositor having no pointer seat (cursor capture), not a game bug.

### 2026-12-18 evening
- [x] Day 3's first crack (05d91cf): the family yard stands empty from Day 3; the first walk-by holds the camera on it (music dipped, no words). Render: playtest/2026-12-18/yard3/sunny_yard_day3_empty.png (beat letterbox visible).
- [ ] Running: every personality gets a game (fb-enc2: Night Owl stargazing, Social bring-a-friend, Sparkler catch sparks, Glutton treat fallback, Sleepy anywhere); map round 4 (fb-map4: edge tree lines, dusk lighting, lamps); cutscene polish (fb-polish).
- [ ] Morning gate for the owner: a recorded real-input 20-minute playthrough with sound (run_bot.sh MOVIE=), then the owner plays 20 min before deciding to show friends. Fallback: show the cutscene reel.


## 2026-12-27 03:25 -- RESUME HERE (the owner is asleep: "go crazy"; plan at the top of PLAN.md)
- Live: v0.1.12. NO BUILD goes out until the owner says so; next playtest about Jan 4-5, build ready Jan 3.
- On wt-ground2 (.worktrees/ground2): places open sooner, pacing (stretches over 45 s with nothing: 51% of the time -> 24%, longest 162 -> 103 s), the gray pony, ponies passing by, dreams of tomorrow, the Twinkling Balloon, what ponies do in their pens, **Ghastly Gorge** (merged, Day 6 card, on foot from Day 1), **Las Pegasus** (merged, Day 10), **once more** (world/rematch.gd: a pony you keep asks for the hard round, for stars; rematch_probe.gd).
- Helpers: wt-valley (.worktrees/gala: landmarks, side paths, views), wt-games (.worktrees/games: four minigames). Neither may bring scratch_g/ or commit c50adc82 along.
- The calendar probe (22 days, sends and keeps) was clean before the two new places; it knows them now and has to be run again.
- Suite tw25 on the merge of both places: three known ones, and two that were real and are fixed (pen_habits.gd read a file past systems/reader.gd; two sounds too loud).
- To look at: frame times in the gorge and round the Las Pegasus balloon on a quiet PC (place_hitch.gd --place=gorge), 160 ms when the Twinkling Balloon takes off, 173 to 314 ms when a passing pony first shows (both spread out since, not measured again); looks not yet noted for the warm-up; the solids' book and the valley bake with the new places; captions without voices in both (docs/AREA_GORGE.md, docs/AREA_LASPEGASUS.md).

## 2026-12-25 05:15 -- earlier handoff (the owner is asleep: "keep going no test tonight, use subagents")
- Live: v0.1.11. NO BUILD until the owner asks. Everything since is on wt-wind (.worktrees/hurricane), the tree where all is merged; core-loop and master get it after a clean suite, pushed before midnight 12-25.
- Merged since v0.1.11: cutscene passes 1 and 2 (skips are safe: tools/stage_watch.py skip), 107 voice lines, two rounds on the ponies' games, Day 4 (the doll, want_it.gd) and Day 7 (the see-saw, see_saw.gd); the calendar ends on Day 21 and takes old saves.
- Suite tw3 clean but for the three known (buildings_solid, spawner, town_layout: pending tests); tw4 runs on b96e1549.
- Helpers at work: wt-stage2 (the ending on both paths, docs/ENDING.md), wt-feel (single slow frames; frame book probe), wt-voices (the doll's and the see-saw's lines), wt-evil (Days 1 to 10 played by somebody who wanders).
- Then: merge each, import, parse sweep, suite, stage_watch skip; look at the films of the ending; rebake the valley and the open ground if solid things moved.
- Not seen or not done: Braeburn with solid landmarks not filmed; Flitter's hop cue seen and good; Berry Punch 11 s and Starlight 9 s of waiting; Derpy (6) and Maud (4.5) still hard on the hard level; Cloudsdale never skipped in the skip pass.
- Disk: 18 GB free. Ask the owner before removing old worktrees (crash3 was asked about, no answer).

## 2026-12-20 -- Lag pass (commit 4a3c2ac)
- Owner + friend played the preview to "To be continued"; laggy on the friend's PC, worst with
  full pens; some pony games hard to read (more feedback coming).
- Triangles from the pens 9.7 M -> 3.0 M (prop/ridge chunking, draw distance, LODs); GPU
  3.1 -> 2.1 ms on the RX 9070. Auto quality preset (systems/auto_quality.gd).
- Checks: focused tests ok (settings, settings_menu, import_settings, objective); GPU d13 run
  D13_OK twist=true (playtest/2026-12-20/d13_lag); LOD pairs in playtest/2026-12-20/lod_pairs.

## 2026-12-21 afternoon: Lag 1A continued (paused at 90% weekly usage)
- Casino: racing 38 -> 93 fps, wheel 69 -> 107 fps, Plinko 46 -> 184 fps (d745d25a, 6fab0b4e).
- Derpy opening left its star ring and wing-flap loop running after it ended (ad1e47e8).
- Day lag: Low/Medium shadow presets never reached the dawn sun, so new games ran four shadow splits all day; fixed, Low daylight -28% draws, -37% triangles (ad58c228). Render checked (Low, daylight).
- Checked, not reproduced: full pen, post-casino ranch, five minutes standing.
- Next: the owner's perf CSV from the 15 fps machine (F3 / %APPDATA%\Godot\app_userdata\Filly Rancher\perf\) decides whether GPU (shadows, triangles) or CPU is the wall there.

## 2026-12-21 night: earlier handoff (superseded below)
Owner: "continue dev overnight until you hit usage limit". Weekly usage: do not pause early; work until the limit actually stops you. Lag is issue 1A. No builds unless asked. Playtest notes N1-N69 (docs/playtest-2026-12-21.md) are log-only.

Done tonight (all pushed to core-loop and master, last 855c2005):
- Installer cuter, no sound (322f8477): pony renders via game/scenes/test/installer_portraits.gd + tools/installer/make_art.py. Compiled and silently install-tested in winvm (ALL_OK); the page layouts have NOT been seen on Windows yet. Copy: build/installer-preview/.
- In-game updater (24e69de6): game/systems/updater.gd (first autoload), ui/update_card.gd, title_screen hook, game/build_info.json (0.1.3/0.1.3), tools/release_update.sh (base | patch --upload). Proven end to end on an exported Linux build. Nothing uploaded yet; tf2sex.com/fillyrancher/latest.json does not exist (the check is quiet on 404). v0.1.3 full release = first self-updating build; needs the owner's go.
- Dawn freeze 309 -> 78 ms (664e1d79, b64bcf8b).
- Pony-game start stall 125-616 -> 42 ms (855c2005): systems/shader_warmup.gd keeps its materials alive (Godot freed the warmed shaders with them).

NEXT (in order):
1. Pony arrival first frame. scenes/test/perf_pony_build.gd (GPU runner) shows: twilight frame1=2385 ms (!), pinkiepie lod=120 ms frame1=178 ms, every guest_frame1 22-56 ms. Was about to rerun with `--verbose` (bash scratchpad/gpu_run.sh ppbv "<expect>" --verbose -s res://scenes/test/perf_pony_build.gd) to see "Shader cache miss" lines after each BUILD line. Suspect a shader variant compile (Twilight: dress/horn/wings? eye shader state?) and for Pinkie a stale or missing baked LOD (check the PonyLod "stale bake" warning; re-run bake_pony_lods.gd if her bake is stale).
2. Remaining unexplained draw spikes (~126 ms, no compile logged) -- maybe the shared GPU; check only if they repeat.
3. Main-thread CPU ~13-17 ms a frame on Low (perf_daycycle CYCLE lines) -- the next big lever after hitches.
Tools: perf_hitch.gd now prints HITCH_SPLIT (phys/proc/draw), HITCH_TICKS (scripts vs engine), HITCH_TAIL; shader_miss_hunt.gd (--verbose) names a material that compiles. Port 8765 on this PC is someone else's server: use 18931 for local test servers.

## 2026-12-22 morning: RESUME HERE

NEWEST, 2026-12-22 18:45 (trust this first):
- **Owner is playing a game on this PC** (since 18:15): no renders, no helpers, one low-priority job at a time (`nice -n19 ionice -c3`) until they say "done playing". Then at most two helpers at once; five made their terminal lag and filled the video memory.
- Helpers were STOPPED mid-work, files on disk, nothing merged. Resume with SendMessage or a new helper, in `.worktrees/<name>`: apple (docs/AREA_APPLELOOSA.md, playable to the train's end, unreviewed), caves (docs/AREA_CAVES.md, place stands), factory (sounds, back wall, frame rate), ways (break-in works, framing and light faults listed by its last sheets), voice (community voices). Worktrees now live inside the repo.
- Built since 17:10: first sight of the factory, the gray valley, the heist board, Trixie's key (job_key.gd), Maud's hole (job_hole.gd). **Maud's hole has never been seen rendered**: run `hole_probe.gd` with a screen first. Both jobs also play to the end with the pony sent away (headless), those endings unseen.
- Playing headless: set `BootIntent.bot` true or the ranch does not tick (hole_probe.gd, key_probe.gd do).
- The voices page: artifact d562a10b-eec7-4e02-b4d4-40739e034cb5, `db_list` collection `answers` (docs/notes-voice.md says what A, B, C are and what to do next).
- The owner's picks page: artifact 9c330f0c-744e-49bb-aac4-f83baaeb53f6, `db_list` collection `answers` (ids: cloudsdale, canterlot, beach, gates, tunnel, night, save, boss, bits, run, end, shy, friend, casino, see-*). Read it before building any of those.
- All six heist jobs are written (docs/HEIST.md has the table); five have never been seen rendered: run hole, lantern, cake, cello and cloud probes with a screen first thing.
- Next: look at those, the night, what the Steward's bits buy.

Earlier, 2026-12-22 17:10:
- Pushed at e4cba084. The owner answered the whole review page; their words are in DECISIONS.md and docs/REVEAL.md. Focus: map design, then the reveal. Goal: five hours of play (docs/FIVE_HOURS.md). No build until they ask.
- **The deep Everfree is playable start to finish** (docs/AREA_EVERFREE.md; world/deep_everfree.gd the place, everfree_story.gd the story, timber_wolf.gd). It opens by story the morning after Fluttershy's house falls; Angel fetches you. Probes: everfree_probe.gd (stills), everfree_story_probe.gd (`--hall`), everfree_follow.gd (a bot from home to the hall; `--wood` starts at the roots). Never played by a person: difficulty of the leaves, the bog's pads and the bridge run is a guess. A bot that knows the way takes 95 s from roots to hall, 2 min from home, scenes apart: far short of the 15 to 25 minutes wanted. Missing: her six lines voiced (DECISIONS.md), night sounds of the wood, what you can do there after she is found, real community models in place of the stand-ins (assets_raw/incoming is empty, waiting on the owner's downloads: docs/MODEL_SOURCES.md).
- Merged today after it: strays and cabinet (wt-story), eight ponies' games (wt-games2), seagulls and APPLE.MOV (wt-scenes), sizes and floating things (wt-size; docs/SIZES.md; any change there needs scenes/test/bake_valley.gd).
- Helpers at work: wt-factory (the Rainbow Factory place, docs/REVEAL.md step 1), wt-apple (Appleloosa by train), wt-scenes (flaws in the two reworked scenes), wt-voice (community voices in place of ours).
- Waiting on the owner: gate style for locked areas (arch, overgrown, hedge); model downloads; rotate the vast.ai key; `claude auth login` before 12-25.
- Known: test_ranch_penning has one failure, a bone warning ("Bone index -1") that was there before today's merges.

2026-12-22 14:45:
- Pushed at 427c38d1: gates that open where they stand (E pays), one catching game at a time, wt-lag3 merged (dusk, dawn, after casino), Spike's hiccups (Day 6, world/spike_hoard.gd), sunlit mornings from the south (sky_rig.gd, dawn_probe.gd photographs any spot and hour: --only=asis --hills=1 --t=<elapsed s> --spot=x,z,yaw;... and --ray=px,py names the mesh under a pixel), painted hillsides, no seams, no green slab mountain, a modelled Pony Show stand.
- Helpers in worktrees: wt-games2 (games round 3 and the layout cost), wt-story (Rainbow Dash's story, Day 7+), wt-flow (days 2 to 5 dead ends). After merging one that adds models: run `--import` or tests and probes fail on null models.
- Voices: tools/voice/vast/ds.sh trains Derpy (done) and Spike and makes Derpy's mail lines. Then to make: tools/voice/vast/derpybarks.tsv, spike.tsv, rainbow_story.tsv (when it comes).

2026-12-22 14:00:
- Pushed at e742db60: games polish round 1, loading 48 -> 22 s, Octavia's recital, the opening rebuilt (first_minutes.gd plays it: welcome, tour with Tumble, Carrot Top placed as the first pony, two ponies sent home), the goodbye at Sunny Acres (sendoff_film.gd), her face over the question, the Mayor's and Tumble's voices.
- Helpers in their own worktrees: wt-games2 (games round 2), wt-lag3 (dusk, dawn and after-casino stutter), wt-story (Derpy's mail thread). Review, merge from the main checkout, test, push. The owner wants hard work with subagents until Wednesday 2026-12-23 20:00 EST.
- Waiting on the owner: a verdict by ear on the voices; the vast.ai key should be rotated; `claude auth login` before 12-25.
- Look: dusk is a golden hour, night has ink-dark outlines and amber windows, foam where a pony wades, no bloom haze by day (sky_rig.gd, glow_probe.gd).
- Voices: nine ponies have trained voices. New lines: tools/voice_say.py, then tools/voice_pick.py, then --import. tools/voice_missing.py lists what is missing. After wt-games2 merges: Applejack's "Yee-haw!" becomes "Now that's how it's done!", Pinkie's "Found me!" becomes "You found me!" (both takes exist). Clips with sound were sent to the owner 12-22 for a verdict by ear; none yet.
- Recording with sound: --write-movie (see scenes/test/strays_film.gd and visit_ingame.gd). A slow recording lets the automatic preset drop to Low mid-film.

On core-loop, all committed. New behavior for the owner to judge: end of DECISIONS.md. Evidence: docs/playtest-2026-12-21.md.

Done since the section below: the late cart and the gray pony's color (N62), cutscene props modelled (N25), Maud's caption (N66), games for Flitter, Milky Way and Night Light, Tumble keeps up (N38), and the automatic quality step's freeze (lag: read the 2026-12-22 06:05 line in the ledger before touching apply_graphics).

NEW 2026-12-22 late morning: EXPRESSIONS. 37 of 43 pony models had been exported without face shapes, so every express() call on Trixie, Octavia, Fluttershy and Pinkamena did nothing. All are re-exported (`tools/convert_roster.sh --force`, two at a time, 25-120 s each; NEVER edit that script while it runs). Full set on the cutscene ponies, a light set (--morphs-lite) on the rest. pony.gd _field_face(): within 9 m of you a pony wears a real face from her mood, or from show_face(name, seconds). Trixie has a cape (tools/pony_cape.py, in her model) and hat; Octavia and the Doctor a bow tie (PonyVisuals.OWN_CLOTHES). Trixie's cutscene is filmed from her other side (her curl covered her eye). MODELS ARE NOT IN GIT: the old ones are in _archive/ponies_pre_faces_2026-12-22. After an install: fix_stale_imports.py, --import, show_pupils.py, --import. THEN RE-BAKE the distance meshes (scenes/test/bake_pony_lods.gd through gpu_run.sh, 30 s): a stale one is refused and the arrival stutter comes back. Look with scenes/test/pony_look.gd (--pony=all) and face_closeup.gd --faces=all.

ARRIVAL STUTTER 2026-12-22 (arrive_probe.gd, one run each): nightfall + dawn frames over 35 ms 12 -> 5, worst 129 -> 58 ms. Sad Pinkie is built once (spawn_guest body), absent townsfolk's models load ahead (people.gd _fetch_ahead), story ponies wait for the herd's newcomers. Left: 36-45 ms for each wild pony's first frame.

OPEN, in order:
0. DONE 2026-12-22, owner's idea: PINKIE IS MET SAD. Flat-haired at her spot from Day 2 (canon_scenes.gd SAD, pony.wear_body); her tea party wins her; a close-up across the table, her hair poofs, she grins, "You came!", and she is Pinkie from then on (flag cine_pinkiepie). Filmed through the real game (scenes/test/sad_pinkie.gd, a bot plays it); no person has played it. Pinkamena and Kerfuffle are hidden records now, so the book is 41 and can be filled. Left: the seagulls bit with its new last line is not re-filmed; pinkie_hi.gd (mailbox scene) and _balloons() are unused now.
1. Lag: dusk, dawn and the minute after the casino were gone through frame by frame 2026-12-22 (wt-lag3, phase_lag.gd; what was found is in docs/playtest-2026-12-21.md). Left: a pony game laying itself out, 11-26 ms (char_game.gd arena()). Loading is 16 s on the dev PC, 41 s on a simulated first start (title_boot.gd; next biggest: valley_frame.gd _paint_rim 1.1 s and _split_rim 0.7 s, rnl_world props 4 s, the shader tour 3 s warm).
2. Every pony but kerfuffle now has a game. New 12-22, filmed and botted, never played by a person: pinkamena.gd (tea party), mane_allgood.gd (a timberwolf since 12-24, was the bushbeast; the bot, walking a straight line, catches on a wall at spawn (3,-92)). Film a game with real_game.gd `--beside=1`: it starts you next to it.
3. Unseen in motion: N35 (halved again 12-22, _give_up_wander in pony.gd; measured only) and Aloe's steam. N8, N16, N17 were filmed 12-22 (notes_film.gd). A straw hat clips Rarity's curl.
4. Bots win 39 of 40 ponies' games at a real spot (`tools/valley_games.sh 1`, 2026-12-22 after wading); scootaloo (-21,-100) is the bot caught on a tree. The old losses at limestonepie, soarin and bonbon were the test starting indoors, a pie stand across the Lake's fence, and Bon Bon's route. valley_dress_bake.gd:43 still has the old Night Meadow belt.
   Bon Bon (2026-12-22 evening): she could wait for ever with you right behind her (a bank between you), stand for ever on her last leg, and never let a spotting go if there was no way round her. All three fixed; 6 of 6 at her own spots, 3 of 6 round (40, -42), where the losses are the bot walking into a trunk (`valley_games.gd -- --ponies=bonbon --at=40,-42 --spots=6`).
5. N62 wants still more gameplay and story.

New tools: parse_sweep.sh now takes 25 s (one engine). step_probe.gd and pipe_probe.gd count shader rebuilds. cine_ingame.gd and visit_ingame.gd --only=<id> --every=12 film one scene. late_cart_film.gd --part=road|gray.

## 2026-12-21 late night (older)

Work is on core-loop. Statuses with evidence: docs/playtest-2026-12-21.md. New behavior: end of DECISIONS.md.

Since then (23:00-23:30): N53 Shining Armor's shield, N27 Rarity's chaise, N56 statue scene, N3 cutie marks, casino branch merged (N1 N7 N21 N36 N48 N50 N58-N61 N63 N64).

OPEN, in order:
1. Lag: scenes/test/perf_hold.gd + Linux perf (/usr/lib/linux-tools/6.8.0-137-generic/perf) shows the main thread by library; re-measure the cold hitch at 3 s.
2. The creator's stage washed picked colors out (spotlight on her): stage_light_probe.gd measures it.
3. Branch ov-hair (worktree fr-wt-casino2): Mane Six and Crusader hair for the creator (N2). Merge after looking at its renders.
4. Ponies still without a game of their own: flitter, lightningdust, mane_allgood, milkyway, nightlight, pinkamena, pokeypierce.
5. N62 more gameplay and story; N66 Maud render check; Everfree gate and Aloe's steam renders; N17 N38 N8 N35 unseen in motion.

Tools: tools/valley_games.sh [spots] (PONIES=), tools/char_game_modes.sh, lip_probe.gd (low ledges), ghost_probe.gd. Probes boot with ps_boot.gd, which skips the welcome, tour and Derpy.

Lag, measured 2026-12-21 23:30 (perf_hold.gd, daylight Day 1, 18 ponies, default quality): main thread 9.7 ms a frame (was 13-17). 80% inside the engine, 13% in the driver; about a third is GDScript, a third is rendering setup (2,000 draw calls), and no 256-byte block is over 2%: nothing single left to remove. To go lower: fewer ticking scripts, fewer draw calls.

Lag, 2026-12-22 04:45 (perf_hide.gd, vsync off, median frame): 6 to 7 ms a frame at home on Day 1. Props 1-1.5 ms, Buildings 0.4-1.2, Backdrop 0.6-0.8, People 0.5. TRIED AND REVERTED: grouping the backdrop's 132 repeated trees into MultiMeshes changed nothing (Godot already batches identical trees); do not try it again. What is left is stutter (first-time work), not frame rate.

### Voices (2026-12-22, owner offered about $8 of vast.ai credit)
- Plan: train Trixie, Pinkie, Applejack, Rarity, Twilight and Maud with the recipe that gave Fluttershy and Rainbow Dash theirs, then make their cutscene lines (tools/voice/vast/: clips.tsv, lines.tsv, extract.py, setup.sh, all.sh, gen.py; gitignored).
- Done the same morning on ONE rental (label `voice`, destroyed 11:38, about $1 used, $6.94 left). A second rental needs a new yes. Trained: Maud, Trixie, Pinkie, Applejack, Octavia, Rarity, Twilight; Fluttershy and Rainbow Dash before. All weights are in tools/voice/src/GPT-SoVITS.
- Takes: tools/voice/vast/home/out/<pony>*; `python3 tools/voice_pick.py <dir> <pony> [keys]` installs the best by Whisper word match. Nobody has judged them by ear yet: ask the owner. Cries ("Aww", "Eep", "Yee-haw", "Ta-da, another") do not come out; write words instead.
- New lines on this PC: copy weights into tools/voice/src/GPT-SoVITS and run gen.py there.
- Rainbow Factory, the place (docs/REVEAL.md step 1, branch wt-factory, 2026-12-22): built and walkable end to end, wired to all three ways in. `ranch.rainbow_factory().enter()` / `leave()`; pictures and film: scenes/test/factory_place_probe.gd. It has its own sounds now, half the primitives or less, and a back wall in the valley (sunny_back_probe.gd).

FULL SUITE 2026-12-22 evening (scratchpad/suite_slow.sh, one file at a time): nine files failed. Seven had one cause, the ranch's own startup check not knowing that shut gates lost their ring and that the barn's doorway is on the pen-gate layer; fixed. test_player_steps and test_sound_library fixed (water is the sixth surface; the woods bed is louder in its file now). Left failing: test_audio_audit, 272 files, 175 of them voice lines (noise floor); look again once the owner has picked voices. test_wild_no_merge and test_pen_spread need more than four minutes.

NIGHT 2026-12-22 (evening, light work): the factory visit walked end to end, both exits; Bon Bon's three freezes; the heist night's press room (docs/HEIST.md). All on core-loop. NEXT once the owner says "done playing": render and LOOK at hole, lantern, cake, cello, cloud, the wall under the office stairs, and night_probe (`--out=`). When merging wt-factory, keep `order` in rainbow_factory.gd (both sides touch `_process` and `_slam`).
Apple Bloom, Scootaloo and Sweetie Belle are filly-sized now (pony_visuals.gd FILLIES, 0.78, the generated foals' size). To look at once rendering is allowed: their own scenes and games, whose cameras were set up for a grown body.

### NIGHT 2026-12-22, later: the heist night is whole
Owner: "i actually dont wanna make decisions justcontinue": all picks are taken (DECISIONS.md, 2026-12-22, late). The night plays from the barn's board to the barn (docs/HEIST.md, "The night runs end to end"). Next: look at it rendered once the owner is done playing (`GPU_ROOT=<worktree>`, pens_probe --out=, heist_night_probe), then the machine's own end (the morning after and the chimney are built, both unseen); new voices with the engines picked in DECISIONS.md.

INVITED and BROKE IN are merged (branch wt-ways), and the old Color Day reveal is retired (DECISIONS.md, "ONE REVEAL"). Both ways are played headless to the Mayor's office (sight_ways_probe.gd; `scratchpad/swp.sh <tag> --way=invited|broke_in`), which found the Mayor standing unseen but solid on her own stairs: nopony could have got past her. Fixed. Neither has been seen rendered.

2026-12-23 00:20: THE HEIST ROUTE HAS ITS END (docs/HEIST.md, "The last night"; `scratchpad/lnp.sh <tag> [--slow] [--sent=..] [--films]`, about a minute). Everything from the first sight to the end can be played headless; none of it has been seen. NEXT without a GPU: the Steward's route (gold ranch, runaways, only Spike left).

2026-12-23 00:15: THE STEWARD'S ROUTE IS WHOLE TOO (docs/REVEAL.md 3). Both routes play headless from first sight to end. Everything since 2026-12-22 evening is unseen and unheard: LOOK AT IT FIRST once the GPU is free.

2026-12-23 00:30: OPEN HOUSE, the days after the heist (docs/HEIST.md); wt-factory merged. The full suite was re-run on 5b29cb0b (scratchpad/suite_slow.txt).

2026-12-23 01:00: THE SICK BARN (docs/FIVE_HOURS.md, "Built for point 3"). Next of the kept favorites, in this order: Trixie, Octavia, Derpy.

2026-12-23 02:00: ALL OF IT IS BEING LOOKED AT (the owner is asleep, the GPU is ours). `scratchpad/look.sh <tag> <probe> <DONE> <every s> <args>` makes pictures. Seen and fixed: the presses, the pens, both endings, the open house, gold paint, Tumble's tag, the sick barn, Trixie's shows (new). Not seen yet: the Mayor's tea, both other ways in, the jobs hole, lantern, cake, cello and cloud. Three helpers build caves (wt-caves), Appleloosa (wt-apple) and the beach (wt-beach); review and merge each. Voices: scratchpad/vl/batch.log and batch2.log, then `tools/voice_install.py`.

2026-12-23 03:40: APPLELOOSA AND THE CAVES ARE MERGED (docs/AREA_*.md); Pinkie's story is world/twitchy_tail.gd (`scratchpad/twp.sh <tag> [--from=0..2] [--only] [--miss]`). Beach (wt-beach) and Cloudsdale (wt-cloud) are being built by helpers; Canterlot (crash the gala) is the last area. Next kept-pony stories: Applejack, Rarity, Twilight, Maud. The far map: Everfree x>500 z -400..400, Appleloosa x 500..1500 z<-500, caves x~2490, beach z>400; Cloudsdale told x 3600+.
GitHub sign-in on this PC has expired (gh: token invalid): commits are local on core-loop since ef9bf743. The owner has to run `gh auth login -h github.com`; then push core-loop and core-loop:master.

2026-12-23 04:30: FOUR MORE KEPT PONIES + DASH (docs/FIVE_HOURS.md, point 3): Applejack, Rarity, Maud, Twilight and Rainbow Dash (world/dash_kite.gd) on one base, world/kept_story.gd; `scratchpad/ksp.sh <tag> --who=aj|rarity|maud|twilight|dash`. One new story a morning and one an evening (world/kept_turns.gd). The one jar you may take home on the heist night: world/night_jar.gd. RENDER FROM THE MAIN CHECKOUT (scratchpad/look.sh does; LOOK_ROOT=$PWD for this one): editing a worktree while it renders breaks the pictures. Full suite on a still copy: scratchpad/suite_still.sh <part> <of> in .worktrees/still. Helpers: wt-beach, wt-cloud, wt-gala.

## 2026-12-23 evening -- v0.1.3 for friends
- Merged on core-loop: Cloudsdale, the beach, the kept pony stories (Dash's kite, Twilight's ink, Rarity). The heist guards show their light only.
- Build: build/v0.1.3/ (gitignored). The pack grew from 2.6 to 3.6 GB, mostly the ponies' face shapes and their distance models (assets/converted/pony_lods, 550 MB). Making that smaller is worth a look: the 7z went from 0.46 to 1.07 GB.
- Looked at in renders after the merge: the heist pens, the beach's first visit, Cloudsdale's field. Not looked at: Cloudsdale's morning after, with the valley shown; Twilight's and Rarity's edits.
- Headless runs never make the townsfolk, so story clocks do not tick there: a story that "does not finish" headless is not proof of a bug (Sunset does come home).
- A walking bot stuck twice at the toll arch near (130.6, -10.2), and once on a geyser in Cloudsdale's wind yard on a repeat day. Taken for bot steering, not proven.
- Next: Canterlot's gala with Moondancer alive (.worktrees/gala, uncommitted), Scootaloo's color (she looks yellow in Appleloosa), the voices once the owner has audio.

## 2026-12-23 20:00 -- v0.1.4 (polish)
- Freezes: places built several pieces in one slow frame, and Fluttershy, Trixie, Octavia, Derpy, Maud and Dash were read on the main thread. Before/after in scenes/test/place_hitch.gd runs: Cloudsdale's approach 138 ms worst to none over 45 ms. Left: the day change still has one frame over 100 ms (112 to 249); next fix is spreading ranch.gd `_v1_tick`'s ticks over frames. Not measured: a slower PC, cold shader caches.
- Filmed and looked at: the first minutes, Twilight's, Rarity's and Dash's stories, Appleloosa from the train on, the beach's end, the caves, the Everfree's bridge, the Day 4 cart.
- Fixed: Angel missing at the Everfree bridge left that story stuck if she found the tunnel without him.
- The arch at the beach does not trap her (scenes/test/arch_lanes_probe.gd); the old "stuck" was the bot. Cloudsdale's geyser is still only assumed to be the bot.
- Update proven: the exported v0.1.3 Linux build took 0.1.4 from a local server and restarted into it. Its restart drops --headless and opens a real window: kill it after a test.

## 2026-12-23 22:15 -- v0.1.5 (the new-day hitch)
- Three causes, all measured. (1) About 30 story ticks ran in one frame of `_v1_tick`: they now take turns, 3 ms a drawn frame (`_story_turns`). (2) Materials only one or two story sets use (the tunnel's inside, the letters) had their shaders compiled the dawn they first stood up: shader_warmup.gd `_odd_ones` draws them behind the loading screen. (3) Octavia and Derpy were built on the spot if you were beside their stage on its first morning: they are waited for (`StageActor.may_stand`).
- place_hitch.gd `--place=apple`, the day change: 200 ms on v0.1.4's code, then no frame over 45 ms. phase_lag.gd `--part=dawns` (new: the dawns of days 3 to 8 lived through; `--short` for three): worst dawn frame of days 4 and 5 was 75 and 78 ms, then 31.
- Left: one frame of about 30 ms at each dawn (the gray pony is rebuilt, the depot's sign changes). Not measured: a slower PC.
- A new StandardMaterial3D look in a story belongs in `_odd_ones` too.
- Suite 329 of 329. The exported v0.1.3 Linux build took 0.1.5 from a local server and loaded the ranch patched. Octavia and Derpy still arrive on their first day (cast_wait_probe.gd). Gala: whole on wt-gala, merges clean, not shipped yet.

## 2026-12-24 23:30 (night)
- LIVE: v0.1.11 (gate, first start, six cold starts on real Windows, all closed clean): the straighter road (evil path), three more odd things, the games for a clumsy player, more voices.
- Running: wt-stage (every cutscene measured: who stands where, what is in the way, the missing Pinkie body), wt-voices.
- Still open from the games pass: Derpy, Mane Allgood, Cheerilee and Shining Armor are hardest for somepony new; Twilight's game was not measured; dead time with Maud (22 s) and Trixie (15 s).

## 2026-12-24 22:10 (night)
- LIVE: v0.1.10 (gate, first start, six cold starts on real Windows, all closed clean). New: Too Many Pinkies (D18), the cider race (D19), the concerns pass (4 boxes ticked in OVERNIGHT_2026-12-24.md), the map pass, Rainbow Dash and Fluttershy's voices in the hurricane and the Rainboom.
- Running, for v0.1.11: wt-voices (the other ponies' lines), wt-evil (a set piece for the evil path and Easter eggs), wt-feel (the ponies' games played by a clumsy player).
- Not solved: single slow frames (about 0.2 s with the PC busy) where the race changes from one part to the next.

## 2026-12-24 20:30 (night)
- LIVE: v0.1.9 (release gate on the shipped build, six cold first starts on real Windows, all closed clean). New in it: the Ursa, the parade, the hurricane, the Rainboom, the gala's third evening, both bears in Twilight's stars.
- For v0.1.10, branch wt-gala: the Squeezy, the timberwolf and Smarty Pants from the wiki; the cider race (Day 19, world/cider_race.gd; played headless three ways). Helpers: concerns, pinkies (Day 18), ground2, worktrees of the same names.
- The queue for the GPU is not first come first served: tell the helpers to hold off when a release waits.

## 2026-12-24 05:00 -- v0.1.7 being gathered (the owner's live playtest on 0.1.6)
- Every note of the night is in the code; the calls are the 2026-12-24 lines of DECISIONS.md. Rule for all "too hard" notes: clearer and less jank, never easier.
- Games made over: Bon Bon, Fluttershy, Octavia, Maud (fetch with Boulder), Trixie's view. 43 games won by the harness after the shared camera change. No human has played them.
- The object limit (65536 -> 262144 instance uniforms) was Spike's "floating eyes". Trixie's missing body was her show's camera inside the parked train.
- Not checked: new sounds by ear, mouse and gamepad in the caves, the last pane's scene, the full Trixie show, the catch card's cost on the owner's PC, Windows closing the old window on an update.
- A render that dies at boot with "Wayland client error code 32" is the headless screen dropping out, not the game (scratchpad/crash_*.out keeps such logs now).
- Next after 0.1.7: docs/AREA_DEPTH.md, Everfree first; unload areas when left; the gala (wt-gala).

## 2026-12-24 17:15 RESUME HERE -- v0.1.8 IS OUT
- v0.1.8 is live (update server and GitHub). It has the fix for the freeze on a first start (systems/reader.gd). Checked: suite, release gate, first start, six first starts on real Windows with empty caches.
- NEXT UPDATE, all on branch wt-wind (.worktrees/hurricane), which holds wt-rainboom, wt-swarm and core-loop: the parasprite parade (Day 14), the Ursa (Day 12), Hurricane Fluttershy (Day 16), the Sonic Rainboom (Day 17). Still to do: film the parade, the Ursa and the hurricane on the GPU and fix what shows; the Rainboom's films with Dash or Rarity gone; voices for all of them.

## 2026-12-24 13:20
- Live: v0.1.7. core-loop holds v0.1.8 (local, not pushed; push before midnight 12-25). The owner plays Roblox: everything through tools/quiet.sh, no GPU. What waits for the GPU, in order, with commands: scratchpad/WHEN_FREE.md.
- Merged since 11:00: the pump (docs/PUMP.md), canon (timberwolf, Cider Squeezy, docs/CANON_AUDIT.md), the endless wait for a pony's body, Fluttershy's bunnies.
- Whole suite on that tree: 359 pass; 3 failed and are fixed and pass by themselves (gala_story put ponies away the old way; the pump's burp too loud; a test player who never walked up to Trixie).
- NOT merged: wt-gait (walk and run; wants a film first), wt-swarm (the parasprite parade Day 14 AND the Ursa Minor Day 12, for the update after 0.1.8).
- Known: last_night_probe.gd has been broken since before d169d79b. test_body_ordered_ahead froze once, cause not proven (the wait has an end now).

## 2026-12-24 11:00
- Live: v0.1.7. Everything below is local on core-loop for v0.1.8 (push core-loop and master before midnight 12-25).
- THE OWNER IS PLAYING ROBLOX ON THIS PC: no GPU, light niced work only, till they say they are done. What waits for the GPU, in order: scratchpad/WHEN_FREE.md.
- Merged since 09:52: depth_beach, depth_apple, depth_forest, depth_caves, the gala (Day 15; four of its films and its last draw cut NOT SEEN). Whole suite not run on the merged tree.
- The owner's comments on the notes page, done in code, not seen: clearings sized to their games (26 things removed, was 67); ponies stand apart and a game begins from 7 m, nearest pony only, no 8 s clock; "part 1 of 3" for side stories; a ride gone quiet lets you down after 1.5 s (player.gd CARRY_SECONDS).
- human_games.gd after that, headless: 82 of 82 won, 3 stuck, 93 misses (--spots=2 --skills=usual).
- The owner's rules: creatures and machines come from the show; more iconic scenes you play (docs/SHOW_MOMENTS.md).
- Helpers at work (docs/helpers/RULES.md), worktrees of the same names: gait (walk and run like the show), pump (why the valley goes gray), canon (Mane Allgood's timberwolf, the Cider Squeezy, the audit), ursa, swarm. Ursa and swarm need not be in v0.1.8.
- STALE until redone on the GPU: game/data/open_ground.bytes and the valley bake.

## 2026-12-24 09:52
- Live: v0.1.7. All below is local on core-loop for v0.1.8 (not pushed; push before midnight 12-25).
- Merged since 08:15: feel (games judged by a player who only sees the screen), beach part two, crash (THE CLOSING CRASH: 0.1.3 to 0.1.7 all crash when they are closed; fixed, release_gate.sh now fails a bad close), stage (cutscenes).
- Fixed: trunks solid only where drawn (scan d6), furniture solid, small cards start on Medium, the easel and the barn no longer call for nothing. The 22-day calendar has no empty day on any of four kinds of player.
- Still working: gala, depth_forest, depth_apple, depth_caves (worktrees of the same names). Merge from the main checkout, import, parse sweep, tests.
- Pictures waiting: scratchpad/mine/list_all3.txt and list_all4.txt (results in scratchpad/mine/<name>/pics).
- Before the release: rebake the valley after the last map change, whole suite on a still tree, release gate, close the game on Windows (winvm) and see it end cleanly.

## 2026-12-24 08:15 -- the long session, RESUME HERE (checklist: docs/OVERNIGHT_2026-12-24.md)
- v0.1.7 is out. Everything since is local on core-loop, for v0.1.8. Not in players' hands yet: say so.
- THE CRASH ON THE SOUND THREAD is found: a Godot 4.7.2 bug (godotengine/godot#124217). systems/audio_safety.gd takes the audio lock once a frame. Under gdb with the mixer slowed, the real ranch died 6 of 6 without it, 0 of 6 with it. Whether it is the crash the players had is not known; not tested on Windows.
- Merged: story (one new thing a day, Tumble goes, gentler Collectors), feel (43 pony games played like a person), stage (scenes staged and alive), evil (six improvements on the Steward's route), ground (scans and fixes so far), depth_forest, depth_apple. Helpers still at work on their branches: stage, feel, evil, ground, depth_apple, depth_forest, depth_caves, depth_beach, crash (the crash while closing).
- Mine: Neighbors (saved_homes.gd, seen), the odd things (odd_things.gd, seen), Cloudsdale's vat (cloud_vat.gd, played headless, not seen), the sheet asks every morning from nine days after you sat down, neighbors visit after the good ending (not seen).
- The objective card is hidden in play (owner 2026-12-18). Steps are said once a day as toasts (ranch.gd `_say_step`).
- Several probes in one turn of the GPU queue: scratchpad/mine/wrap.sh with GPU_WRAP and MINE="name:probe:fps:args|...".
- Memory of the far places: scenes/test/places_mem.gd. 40 to 70 MB of RAM each headless; video memory not measured yet. Freeing one and letting ranch.gd build it again works headless.

## 2026-12-25 10:20 -- RESUME HERE
Integration tree: .worktrees/hurricane (wt-wind). Suite tw7 on 43e18ffa: 375 of 378, the three known. In: the last stretch mended from the discovery to both ends, voices (Mayor, Spike, doll, see-saw), wanderer fixes, 8 odd things, cheaper drawing.
Next to merge: wt-feel cda603e6 (wall flicker cured, ponies in fewer pieces; import needed for ga_bridge.glb). Running: wt-feel (late shadows, dusk, Low), wt-stage2 (films after fixes, road to Our Town), wt-evil (Cutie Mark Crusaders), wt-voices (Spike's board).
Not done: valley bake and open_ground.bytes not remade; no 1060-class measurement; nobody has listened to the new voices. No build until the owner asks.

## 2026-12-25 13:45 -- RESUME HERE
Integration tree: .worktrees/hurricane (wt-wind). Suite tw10 clean (379 of 382, the three known) before the last merges; tw11 running on: grass that stands (wt-ground2), horn magic (wt-gait), camp nights (wt-evil), the river bank closed.
Running: wt-stage2 (last night's films). Next: her saddlebags worn and seen; evenings from Day 8 on are still half empty; "Your line is full" stays up too long; the fire should be seen on a dry night.
Not done: no 1060-class measurement; over a hundred new voice lines nobody has heard. No build until the owner asks.

## 2026-12-25 19:15 -- RESUME HERE
Pushed: core-loop and master at 1d97b3a8 (suite tw15: 387 pass, the three known; the letter test it found is mended). Integration tree: .worktrees/hurricane (wt-wind).
In since 13:45: the camera that climbs over walls, shut tunnels, the fall rescue, the last night, the story of Days 3 to 14, the late shift (cards, flowers, sign), scenes that hand on without breaking each other. All 60 skip runs of the long scenes get through.
Running: wt-feel (first-use stutters). Next: Berry Punch's and Starlight's waiting, Derpy and Maud on hard; Easter eggs and iconic scenes; skip tests for str_lead, cab_after, road_after, road_turn, sick_barn, runaway, which show no scene yet; bits run low without sending.
Not done: evenings are no fuller by the meter (69 to 71 %); no 1060-class measurement; nobody has listened to the new voices or played the new content. No build until the owner asks.

## RESUME HERE (2026-12-25, 22:20)
- **The list of the last playtest is docs/playtest-2026-12-24.md** (144 points, the owner's words). It did not exist till tonight; the owner found the worn tags untouched. An independent checker fills it in (wt-wind). No build while it has points nobody told the owner about.
- In wt-ground2, not on core-loop yet: every look drawn at load (wt-feel), a dragged mane or tail color 70 -> 7 ms, "Bloomed" out of the goal card and the Depot, Applejack's pigs step aside for Fluttershy's little ones (aj_rope.gd ASIDE; not filmed), tools/long_gate.sh.
- P90 "skipping rocks through a building" was the old Maud game; it is gone.
- Working: catching games wt-gait (Applejack, Rarity in; Derpy, Soarin) and wt-stage2 (Dash, Fluttershy, Pinkie, Starlight); worn tags wt-evil; the checker; **a new area, Las Pegasus, wt-vegas in .worktrees/gala** (docs/AREA_LASPEGASUS.md).
- Then: Scootaloo's seat on the train (P65), what the checker lists, whole suite, long gate on all 20 days (v0.1.11 as the before), Windows. A build only when the owner asks.



## RESUME HERE (2026-12-25, 23:36)
- **v0.1.12** built from 745fe9a6 (main checkout, build/patches/0.1.12). Checks: release gate, first start, long gate (all 20 days in four parts), the whole suite (tw19), Windows six times. Upload and GitHub release when all pass.
- After it, waiting to merge: wt-stage2 (Starlight, d3331b37 + 51a0f61b), wt-feel (Braeburn 5e891466, the stairs' green boxes, the beach arch hole, crowns without trunks, the panes, Trixie's third show).
- Las Pegasus: .worktrees/gala, wt-vegas, stopped at 23:00 in the middle of slice 2, uncommitted work there.
- The checked playtest list: docs/playtest-2026-12-24.md. About 70 points are right in the code and nobody has looked.
- Not looked at: the tags in the night scenes, Starlight's gray streak, half of each new game's turns of events.

**00:20, v0.1.12 is LIVE** (updater + GitHub release, cedcd01d). Passed on the shipped files: release gate, first start, all 20 days, Windows 6 of 6. Suite on the tree after it (tw20): 395 pass, 3 with only pending tests, test_game_sizes (Braeburn's room, fixed since).
- Merged for v0.1.13, NOT released: Starlight, Braeburn's chase, Trixie's crowd, stairs, beach arch and trees (72624d2f), Tumble in the factory, the caves load from further out. Left out: a0a46b89 (the rim of the hill solid all round; nobody has walked it).
- Before v0.1.13: import, sweep, suite, long gate, Windows. winvm needs the PC nearly to itself (it starves beside a suite) and 10 GB of disk.
- Not while the owner plays. scratchpad/OWNER_PLAYING is set: remove it when they are done.
- **Small updates (01:05)**: see DECISIONS. Before each release: `tools/test_small_update.sh <last> <new>`. The bake in game/assets/converted is new (unpacked, from ground2's code).

## RESUME HERE (2026-12-26, 03:35)

v0.1.12 is live and the owner plays it at a friend's. Their notes, word for word, with what became of each: docs/playtest-2026-12-26.md
(Q1 to Q43). **Nothing goes out till they say so.**
- Merged into wt-ground2: gait, casino, stage2, aj, rarity, bat, evil. Still to do of the notes: Q1 (they pick Tumble's voice, a, b or c),
  Q20 (the clearing for the strawberry game, below), Q38 (which pony it was).
- The checker of cutscenes (tools/stage_watch.py) now counts the lens inside the very pony a shot is of, her whole head: it flags the old
  Octavia shot and not the new one. Every scene is to be run through it before the next version.
- Q20: a glade at (-37.1, -19.5), 1.2 m, in RnlLayout.GLADES; then bake_valley.gd, ground_dump.gd, tools/open_ground.py, and the tests of
  games, finds and walks. Not while anything else reads the bake.
- For v0.1.13: the whole suite, the long gate, Windows with a small update; warm-up looks for the new sparkle (shader_warmup).

### 2026-12-26, later: after the 03:35 note
- Q20: Milky Way's own boulders are out of her game; more berries run (playtest/2026-12-26/games/milkyway.jpg).
- The parked train stood on Dash's racecourse and in her cloud stairs: it waits in the tunnel for both. The ground map now has the station in it.
- You were hidden in the carriage on your own train ride (taken for "in the way"): `with_you` on those shots (games/train_ride.jpg). The tunnel shot was filmed from inside a tree.
- Full suite on f91932cf (all of the above in it): 404 of 407 files pass, the other three only pending. suite13.sh stops if its tree is stale (a run before was on code 67 commits old).
- Every scene replayed with `CIN_WITHOUT_YOU` lines: you were also missing over Cloudsdale, at the tour stops and at Spike's door; fixed and filmed (playtest/2026-12-26/you/).
- The tour lens could start inside a house (7 of 17 ways up to the Market): `_tour_eye` picks an open spot; scenes/test/tour_eyes.gd checks every side.
- Not done for v0.1.13: long gate, Windows with a small update, the owner's go-ahead. Waiting on the owner: Tumble's voice, where Q38's pony was, compressed downloads.

## 2026-12-27, Las Pegasus (branch wt-vegas, in .worktrees/gala; wt-ground2 is merged into it)
- Las Pegasus after the second merge of wt-ground2 (2026-12-27): opens on Day 10; whole route played headless, films vegas_a, b, c, e looked at. To do: two rough frames where the coaster breaks off (a green lamp and a beam pass the lens); frames of 36 to 54 ms on a busy PC while it is built in the valley.

Playable from the balloon by your house to the balloon home, both endings, the last night backwards and the Gladmane contest.
What it is, its rules and every line in it: docs/AREA_LASPEGASUS.md. Calls made: DECISIONS.md, 2026-12-27.
- See it: `scenes/test/vegas_probe.gd`, `--do=ride,hello,cups,show,yonder,con,office,back,home,again,contest` (any part alone), `--dark`
  pulls the switch, `--bad` plays badly, `--front` goes the hard way in the whispers. Films: scratchpad/look/vegas_*.
- `--do=ride,...,home` ends with VEGAS LEFT: what is different in the valley from before. Only the sky is, by the hour.
- Models: tools/blender_props/props_vegas.py. After `tools/fix_stale_imports.py`, check out the palettes' .import files again
  (cloud, overture, vegas): it makes compressed textures of them, and the colors run into each other.
- Not done: voices (captions only).

## RESUME HERE (2026-12-27, 09:40)
- wt-ground2 86ea93f4 has everything: the four last remade games, the checker's 43 rows, placement by the measured map, passers at night. Suite tw28 clean on ead91dfd; tw29 and the calendar run on 86ea93f4. Then merge ff, push.
- FOUND: fourteen stories did not begin while anypony waved, or had a game you walked out of, within 24 m of you (ranch.gd _free_for_the_end). Mended; tools/stage_watch.py plays rec_*, mail_*, cab*, run_hello, str_see again (the films had 6 s of patience; the pace gives you 20).
- Open rows of docs/playtest-2026-12-24.md: P20 P24 P32 P34 P51 P58 P72 P82 P100 P101 P104 P108 P116 P119 P122 P125 P126 P133 P143. Mended, not yet seen: Sunset in the lens, the salt bar's camera, the pin shot, the jail's roof, tumbleweeds, dust.
- Not measured with a quiet PC: balloon, Las Pegasus, valley places, remade games, the passers' first showing (a star 74 ms before it was made ahead).
- Nothing is released. v0.1.13 waits for the owner's yes.

## Before that (2026-12-27, 06:45)
- In wt-ground2 since the push of 2df28599: SWARM and four kinds of cabinet in the Las Pegasus arcade; the valley's second look (the Running is a race with numbers, Steven whole, the pond); grass goes flat under new things at once; valley chores off the card in another place. Not pushed yet, suite not run on it yet.
- human_days --pace, worst wait: day 1 72 s, day 3 96 s, day 6 77 s. Days 9 and 12 of that run do NOT count: she rode to Cloudsdale and stood there; run again in the valley (she no longer takes rides).
- Dead E presses in human_days are menus opened and closed again, and ponies who answer in a bubble it does not see; it prints DEADKEY with the reason.
- Running: .worktrees/games (wt-games: Vinyl, Lyra, Cloudchaser, Lotus Blossom), .worktrees/proof (wt-proof: the rows of docs/playtest-2026-12-24.md that only code vouched for).
- Then: merge both, suite tw28, calendar, push; frame times (tools/hitch_run.sh) with the PC quiet, the Running first (38 to 53 ms where the rope slips); Jan 2-3 long gate and Windows.
- Nothing is released. v0.1.13 waits for the owner's yes.

## Before that (2026-12-27, 04:45)
- In wt-ground2 since the push of 52b784b5: rematches, pen habits, dreams, passing ponies, the balloon, Las Pegasus, Ghastly Gorge, four games made over (Minuette, Doctor Hooves, Flitter, Night Light), eight places between the places (docs/VALLEY_PLACES.md). Nothing is released.
- Found by scenes/test/human_days.gd (a player who wanders): E after Las Pegasus in ranch.gd's line ended in an error; a game walked out of kept every scene waiting 45 s and then 20 more; Spike's hammering waited with you at the board. All three mended, Trixie's third show plays again.
- Running: .worktrees/games (Vinyl, Lyra, Cloudchaser, Lotus Blossom, wt-games), .worktrees/gala (second pass over the eight places, wt-valley), .worktrees/proof (wt-proof: films the 74 rows of docs/playtest-2026-12-24.md that only code vouched for).
- Then: suite tw28, calendar, human_days with --pace on days 1, 3, 6, 9, 12; frame times (tools/hitch_run.sh) with the PC quiet; Jan 2-3 long gate and Windows.

## THE CHECKER, 2026-12-27 (wt-proof): the list of the last playtest, played and filmed by somepony who did not do the work
- docs/playtest-2026-12-24.md has the state of every row; pictures in playtest/2026-12-27/. Still to film: P24, P51, P72, P82, P100, P101, P104, P108, P116, P119, P122, P125, P126, P133, P143, and the rest of P20, P32, P34, P58.
- Mended and not yet seen on film: the salt bar's camera, the shot of the pin on the train roof, the jail's roof and the tumbleweeds in Appleloosa, dust near the lens (char_game.gd puff), Sunset coming up beside you on the beach.
- tools/stage_watch.py: cab1, cab2, rec_hello, rec_show, mail_hello, run_hello and str_see did not get to their scenes here. The cabinet's reason: the probe is in a pony's game beside the stage. The others were not looked into.

## RESUME HERE (2026-12-27, afternoon)
- Owner is at the desk: heavy work only through tools/quiet.sh, no GPU films (scratchpad/OWNER_PLAYING). The installer is settled; do not bring it up.
- Done: ponies come over (world/coming_over.gd), card and trail with full pens (ranch.gd pen_way), 20 more looks in the warm-up. human_days.gd walks a full line home and does what the card says (PACE_LINE, PACE_OVER lines).
- Not seen on film: the coming over, the new cards. Not measured on a quiet PC: hitches in the new places after the 20 looks.
- Lived with the new player: days 2, 6 and 9, a pony's game every minute or two. Every place and game is through tools/looks_note.sh.
- Days 4, 12 and 14 lived through too (DECISIONS.md). Next: films when the owner is away (P72, P101, P126, P133, coach roof).

**2026-12-27, evening: why it was slow between ponies (Q44), three causes, all fixed.** (1) A pony who joined by a story kept her
own game waiting, and as the nearest she kept every other's from beginning. (2) Nopony came to the third pen's gate: 22 m from the
yard they wait in. (3) Old Fennel stood in that yard and they ran into her for good. Replays of days 5, 7 and 11: 5, 5, 5 games
before, 8, 8, 6 after; no LINE_STUCK left; one gap of 55 s, else less. First game of the morning 3 to 34 s after waking.
Probes: yard_probe.gd, human_days.gd --pace (PACE_STUCK, PACE_LEFT). Not seen on film; not played by a person.

## RESUME HERE (2026-12-30, 00:30)
- A shift until the week's usage resets (Dec 30, 8 PM EST; stop at 99 % weekly by `claude -p "/usage"`). From about 5 PM nothing new: merge, suite, push, a short list to the owner. Plan: PLAN.md.
- Owner may be at the desk: scratchpad/OWNER_PLAYING exists, so only tools/quiet.sh, no films, no windows, no sound.
- **In wt-ground2 since 12-29:** ponies in the pens do things together (pen_moments.gd); they walk round what a story puts down (pony_nav.gd); ponies come over after dark; zap apples (everfree_zap.gd) and the cart run (caves_run.gd); two bug hunts (get unstuck, sent and taken ponies everywhere, skipped films, pay after a load, both big rides whole again); the lag pass.
- **Suite tw37 at 72154d8a:** 426 of 431. Three are the old "nothing failed, some pending". test_pen_moments: the test paced by the PC's clock and was raced; now it walks. test_audio_audit ran into the 10 minute limit; it now remembers what it measured (tools/audio_audit.py, --fresh).
- **Replays** (human_days --pace): days 2, 5, 7, 9, 10, 12 through; day 14 cut by the clock at 808 s without an error. Worst wait 40 to 61 s, one of 77 s (day 5). One LINE_STUCK left, day 10, by the recital chairs; the net caught her.
- **Not seen on film: anything of this list.** scratchpad/night_films.sh and scratchpad/night_lag.sh are ready for when the PC is free. Rainbow Dash's rope slip (38 to 53 ms) is not script time: GPU.
- Running: wt-beach2 (.worktrees/home, a reason to return to the beach), wt-reload (.worktrees/holes, a real quit and load inside every story).
- Not done for v0.1.13: long gate, Windows with the small update, the owner's yes.

**2026-12-30, 03:15.** Merged since: the boat trip (beach_boat.gd), quit and load inside every story (reload_probe.gd), fresh eyes on the new games, day_pay.gd, slower pens (docs/ECONOMY.md), the Mayor's side played through, ponies from afar and more rematches late on. Suite tw38 at ba09ad9e: 429 of 432, nothing failed; tw39 runs on all of it. One save lived days 4 to 14 (scratchpad/long_life.sh): no error, nothing lost over a load, nodes steady at about 8,000 after each load.
Left: every film (night_films.sh), lag on the GPU (night_lag.sh), the calendar stories and the late cart on the Mayor's side, both endings at full length.

**2026-12-30, 06:40.** Suite tw40 at 0fe6e2d2: 430 of 433, nothing failed. Since: the Mayor's side from Day 8 to both endings, the ground of ten more stories kept from ponies' games, faces that were none, the boat says what to fish out, and scenes/test/starts_probe.gd: every story walked up to from 35 m off, on two or three sides, with the ponies standing about. All of it headless.
Left besides the films: Last One and Spike's hoard not walked up to; the Everfree's mouth can wait 16 s after a film.

## RESUME HERE (2026-12-31, 08:45)
Pushed 3242391f (full suite tw53: 446 files, the usual three with nothing failed). Not released: v0.1.13 waits for the owner's yes.
In wt30-all since, full suite tw54 running on a910b6ef:
- **Dragonshy** (Day 17): smoke over the valley, the climb, the dragon. Filmed whole. Not checked: a running player's lens in the fight.
- **Twilight's ink** (P24) and **the Collector** (P51): done, filmed. E at a kept pony's story is hers.
- **The beach** filmed from the toll to the spring tide: good. On the wreck she waited 43 s for the case; now about 18 (not filmed again).
- **The pony creator**: a color let go no longer stops the game.
- **The hills**: whole triangles went dark (P133). Soft normals: good by day; at dusk bright wedges at the foot, second fix being filmed (d31_slab3).
  After it: run scenes/test/bake_valley.gd again (rim.res) before a release.
- Slumber party's shots (wt30-life) and clips cut off, things never drawn (wt30-dragon): merged; the party's new films (06_life_p3_*) are running.
Next: films of Cloudsdale, Appleloosa, the caves (07_5*, in halves: a film stops at 15 minutes), the bank (P34), lag (08_5x), then the sky, days, games.

## Before that (2026-12-31, 03:50)
Pushed: life at home (strips, lamps, Pass It On, hay, gem heap), the slumber party's first form, places to sleep, the manticore and the
hydra where they can be seen, pony games' first-time stutters (452 ticks over 6 ms to 23, headless), Spitfire's line clear of the wheel,
no spoken line out of the picture. Full suite tw46 (442 files): the usual three with only pending tests, and two shaders missing from the
warm-up, since added; after the last merges only the 22 files around them were run.
In work: "Magic Duel" (wt30-games: lens nearer, the dome to be seen), slumber party films and quieter-evening numbers (wt30-life), the
Everfree's last films (wt30-wild). Films next: 07_45_* (open notes of 12-24), then 08_5x_lag_*.
Not done: evenings at home still too quiet when last measured (day 2: 40 to 50 %).

## Before that (2026-12-31, 02:00)

The push before the next playtest (days Dec 30 to Jan 5). Nothing is released until the owner says yes (v0.1.13).
- **In:** Las Pegasus nights and the gala, the gorge and the places between the places, the sky, the wild places round one, the pony games' second turns (two rounds). Suite tw44 at a56535fa: 435 of 438, nothing failed (the three always marked).
- **Seen on film and good:** the gala's whole evening, the Smooze, Gladmane's chase, the contest, "What eel?", the frogs' moving day, the digging, Winsome Falls, the Running of the Leaves. **Not seen yet:** most pony games' second turns, the sky (09_sky_*), the wild places (09w_*); they are in scratchpad/gpu_queue.
- **Lag on the GPU:** the whole gorge, entered cold: 9759 frames, 7 with over 25 ms of work, none over 50.
- **Being built:** wt30-games (first-time stutters), wt30-wild (start frames, empty stretches), wt30-life (home: the knotted rail, lamps out, an evening out of the show).
- **Trial copy:** .worktrees/hurricane (wt30-all): helpers merge there first, then it comes here.
