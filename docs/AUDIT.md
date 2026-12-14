# Audit (OVERHAUL M1), 2026-12-13

Evidence lives in playtest/2026-12-13/ (bot runs, visual QA shots), build/econ_baseline.json (economy sim), and docs/audit_story_notes.md (the line-by-line story findings, with file:line). The older /AUDIT.md is the v1 audit.

## 1. Why duplicate ponies happen

Measured with game/scenes/test/dup_probe.gd (random seeds) and game/scenes/test/dup_reload_probe.gd (a new game saved, then loaded in a new process), and read in world/spawner.gd.

1. **Nothing remembers who was ever generated.** There is no registry. A Drifter's look and name are pure functions of an RNG draw, so two different draws can give the same pony.
2. **The look space is small.** 24 coats, a mane drawn from the 5 best-scoring of 22 for that coat, 14 eyes, a donor body per race. In 400 random Drifters, **19 share body + coat + mane with an earlier one (5%)**; in 200, 6.
3. **The name space is smaller.** 40 x 40 first/second words: **51 of 400 names repeat (13%)**. A player who has caught "Butter Breeze" and meets another "Butter Breeze" sees the same pony.
4. Checked and ruled out: a reload re-rolling the same crowd. The crowd's stream mixes in engine instance ids, and the reload probe found 0 shared looks between a game and its reload, in one process and across two (3 shared names in one process: cause 3).

**Fixed (M2, systems/pony_uniqueness.gd):** every Drifter's look now comes from a per-save registry with a saved counter. A look whose appearance key (body, race, foal, variant, coat/mane/tail to 1/16) or whose name was ever generated in this save is thrown away and drawn again. An old save registers the ponies it owns. Tests: test_pony_uniqueness (600 draws share no look and no name; a reload draws none from before). Reload probe with the fix: 0 shared looks, 0 shared names.

## 2. Dominant strategies and exploits

From tools/econ_sim.py (2000 runs per strategy; GAME_BIBLE "The economy") and the code:

1. **Hoard the named, feed the Factory Drifters.** The quota counts any coloured pony and is fixed at 2 per 3 days. Bloomed Drifters meet it, so named ponies never have to go. The hoarder ends the week richest (64k bits) with 12 named ponies kept. The game's moral question never has to be answered.
2. **Sleep is a free skip.** One press at the door from any hour jumps to dawn; pens eat, make gems and Bloom through it. Bloom needs 180 s of care and a night is ~700 s+, so **every penned, fed Drifter Blooms overnight**. Catch 2, sleep, deliver: quota done on day 2 in 97-100% of runs.
3. **The story runs on counts, not days.** The invitation needs 6 deliveries + 2 Blooms; Color Day is the next dawn. With sleep-skipping, the reveal is reachable on day 2-3, and the whole game in well under an hour (the friends' 20 minute speedrun joke is plausible).
4. **Money has no pressure.** Food is 1 bit a portion; a common pony makes ~240 bits a day while you sleep. By day 7 every strategy except random sits on 20k-64k bits, more than the debt. Nothing worth buying competes for it except decor.
5. **No punishment touches ponies.** The collector ladder revokes permits, padlocks a pen, recalls the beam, and gives everything back once the balance is under the ceiling. Missing the quota costs 500 bits once.
6. **Blank Drifters are a free 30 bits each** for players who do not care about the quota (no quota credit, no cost).

## 3. Where a new player gets lost

Full list with file:line in docs/audit_story_notes.md (b). The ones that matter most:

- **New-game soft-lock (CONFIRMED, FIXED 747d993):** Tumble's intro needed met_fennel and Fennel's pen tutorial needed tumble_joined (act1.txt:30 and :48, since bc03ec2 in November). On a new game neither could ever start: no pen tutorial, no treat pouch, no Tumble or her sightings, no Bloom hint. test_dialogue_reachable now checks every conversation can start in some game.
- **What to do next after the tutorial** lives in dialogue and letters; the objective card goes quiet between beats.
- **The Rescue path's main task (cutting pylons) has no guide trail**, and what each ending needs is only told after you get a lesser ending.
- **"Sleep at home till Color Day"** is the only thing that tells you time matters.
- (Naive and skipper bot findings: section 6, pending.)

Also fixed in M2 (2e8778d): Rescue-path players were sent the Company's promotion letters (the chapter check treated the two Act Three paths as a ladder); the Gray Gold letter named a region that does not exist.

## 4. The tone shift is told, not shown

docs/audit_story_notes.md (a) lists each line. In short:
- STORY.md's planned visual clues (night carts, dye names on the shelf, Tumble refusing the Depot) were never built; they exist only as dialogue lines.
- Letters name the horror outright ("processed", "spectral yield", "Placement Lottery").
- The dread dial only grades the colour a little (Act Two caps at 0.22). Act One's world, music and ponies never change.
- Every ending is the same camera orbit with a different tint and letter.
- Postcards (a key clue) come only from delivering BLANK Drifters, which the quota steers players away from.

## 5. Visual QA (playtest/2026-12-13/visual_qa)

15 outdoor areas at dawn, day, dusk and night, plus frozen-frame flicker bursts (tools/flicker_diff.py).

- **Night is not night.** It is a teal tint over the same scene, bright enough to play as day (sheet: every area at night). It does not read as danger or as a different time.
- **A talk box with no speaker (minor).** With the speaker off screen the box sits at the top centre (by design). The QA probe teleported mid-talk, which made it look like a bug in every shot. In play it only happens if you walk away mid-conversation.
- **The Strip** shows a large flat purple slab (the casino side wall) with no detail: the cheapest-looking thing in the set.
- **Pen plots:** "Cannot build, step outside the markers" shows when the player merely walks over a plot.
- **Flicker, camera held still:** the first pass flagged 6 areas, all of them eye blinks and the bobbing "!" (real-time animation, not rendering). With the tree paused too, **0 flickering pixels in all 15 areas**. So nothing shimmers with the camera still. Z-fighting and sorting flicker show up as the camera MOVES, which a held camera cannot catch: next is a micro-orbit burst (the camera turned 0.02 degrees a frame, clustered diffs above an edge threshold).
- Not covered yet: interiors (Factory, palace, casino rooms) and cutscenes.

## 6. Bot runs (real input only)

**Chaos, seed 1** (playtest/2026-12-13/chaos_1): 15 min wall, 8 min play: 148 random walks, 97 taps, 16 pause pokes, 4 saves, 3 loads, 18 resizes, 10 focus drops. 0 game errors, 0 soft-locks, 0 falls, 0 stuck menus. Min fps 14 while two other GPU jobs ran (not a clean measure). Its 2 "stuck" stretches are the monkey not doing the objective, not a game fault.

Pending: naive, skipper, optimizer, speedrunner. Each writes playtest/<date>/<bot>_<seed>/session.jsonl; tools/session_summary.py turns them into the metrics.

Environment note: on the headless test compositor every pointer capture logs `Parameter "ss" is null` (wayland_thread.cpp, no pointer seat). It is the test display, not the game; the summary counts it apart.

## 7. Honest take

**Fun now:** catching (the weave, the Scoop's feel), the creator, the casino (deep, well tuned, but a side room), Hoof Hop, the reveal's Window and walkway stealth (the one set piece with tension).

**Filler:** the 7-day frame (nothing happens on days), gems (passive income with nothing to spend it on), most shop gear (percentage buffs), decor as a money sink, the collector ladder (never bites).

**Missing:**
- A reason to keep any pony alive beyond gems; ponies with personality, history and abilities.
- Quotas that ask for something you care about.
- Scarcity of any kind.
- A night that matters.
- Act One rot, felt rather than told.
- Distinct endings on screen.
- A middle game: between the tutorial and the reveal there is no new verb, just more of the same loop, so the game is short because there is little to do, not because it is fast.

## 8. Owner notes, 2026-12-13 (from the friends' session)

| Note | Cause | Status |
|---|---|---|
| "we never got introduced to tumble, they just appear and follow you" | Tumble followed from the Scoop on; her intro waited for an E on her, and on a new game could never start (circular flags) | FIXED 747d993 + 76818f3: she waits by the gate and walks up to introduce herself after Fennel. Tests pass; not yet seen in a real run |
| "they hated tumble cuz we kept accidentally talking to them" | A following companion took E whenever she was in the aim | FIXED 76818f3: E goes to her only when she has news and is in the aim |
| "tumble said they dont like the box like day 2 ... before she was selected" | tumble_depot unlocked at 2 deliveries | FIXED 76818f3: after the Lottery draws her, before the reveal. The wider "cracks too early and too loud" problem is M4/M6 work |
| "i thought we had a derpy cutscene but i never saw it" | The crash is a random sky show after 6-9 min of clear daytime (a coin flip with the Rainboom, reset on load); the Derpy mail toast is at minute 57 of play | Partly FIXED 76818f3: Derpy is the first show, after 2.5-4 min. In M4 every happening gets tied to a day so each playthrough sees them |

## 9. Naive and skipper bots (12 min each, seed 1, playtest/2026-12-13/naive_1, skipper_1)

- Naive: reached the build and pen steps, 12 catches. Stuck twice under "Somepony has news" (94 s, 69 s). FIXED f82beae: the card names who.
- Skipper: 9 story steps up to "Deliver ponies 1/6", and after all 11 skipped talks the card still had words. Stuck 132 s finding the Market, 77 s on "Catch Drifters for your pens", 124 s on "Deliver ponies 1/6".
- Each delivery fired the "delivered" event twice (FIXED: emitted once).
- FIXED: the card now says "Build a free Paddock pen" (it said "pen", and the free build is the Paddock). "Read mail (no new mail)" re-reading the old letter is by design (P9 item 44).
- FIXED: the card flipped between news and the pen/sell lesson; the lesson in hand now comes first (guide.gd).
- Open for M2: the legal build spot is narrow.

## 10. Fresh-eyes review (M1 gate, screenshots only, 33 images)

Verdict: "Not yet. The town and the menus would pass on a store page, but the hero pony, the camera and companions blocking the view, the generic objective, and the placeholder nature areas would make any trailer or screenshot read as an early-access prototype."

| # | Problem | Evidence | Plan |
|---|---|---|---|
| 1 | The player pony reads as a grey body under a black helmet of mane | barn/day, north_meadow/day | The QA player is a random creator pony; M7 checks the creator's defaults and the hair |
| 2 | Companions and NPCs walk into the player and stack | naive_1 t08_30, skipper_1 t04_00 | FIXED: every townspony is pushed out to 1.4 m from the player (npc.gd _player_keep_out, test_npc_keep_out); Tumble walks up to talking distance |
| 3 | The card said "Somepony has news" for 8 min while the real job was in the bottom tip | naive_1 stdout | FIXED f82beae and 8270932; "Deliver 1/6" against "1/2 by Day 4" goes away with M3's daily quota |
| 4 | Marigold's welcome box hung over every area | everfree/night, lake/night | CHECKED 2026-12-14: a talk is a blocking menu (ranch.gd _no_menu_but returns "talk"), so the player cannot walk off mid-talk; the box over other areas was the QA probe teleporting, and the cut text a typing frame |
| 5 | The camera clips into the head and tree canopies; see-through trunks cover a third of the frame | orchard/day, west_hollow/day | 2026-12-14: measured (vqa5): the arm meets real trunks; canopies already stop the lens. Per-tree fade for batched trees moved to M7 (DECISIONS) |
| 6 | Placeholder scenery: Everfree logs, night-meadow stones, Strip wall, flat apples | everfree/day, nightmeadow/day, strip/day | M7 asset pass |
| 7 | Clashing styles: outlined houses, clay trees, low-poly grass, smooth ponies | pens/day | M7 |
| 8 | Clipping and floating: the pen rail, a caught pony in a canopy, the cutie-mark scroll | pens/day, naive_1 t02_30 | M2 |
| 9 | Night is a blue-tinted day; the HUD vanishes at night | north_meadow/night | CHECKED 2026-12-14: the HUD stays up at night and the scene reads as night (playtest/2026-12-14/m6_rot4/day4_night_player.png) |
| 10 | Two UI styles: parchment letters, a plain purple upgrade panel | skipper_1 t07_00 | M7 |

Good already: the town buildings, the letters and mailbox, the HUD.
- naive_2, after the fixes (7.4 min of play): Fennel's pen talk at 5:57, then **Tumble introduced herself at 6:32**. That is the owner's note verified in a real run. The run then stood 6 min under "Old Fennel has news" because a repeatable talk stayed "news" for good. FIXED: news means unheard (talk_library.gd; test in test_people).

## 11. Owner note 2026-12-13: "idk what you're supposed to do when you fill your pens and have no money except sleep ... every day until we were rich and had max pens, then farmed money; it's just pass time"

- The trail made it worse: with the bag and the pens full it pointed back at the pens. FIXED: full up, the trail and the card send her to the Depot ("Pens full: deliver for bits"). A delivery pays now and counts toward tonight's Requisition (test_guide).
- Sleeping until rich: gems now pay about a fifth as much (M3 scarcity), and full pens owe the Requisition every dawn. Short, and the Collectors take your best.
- Still open (M3/M4): daytime money besides waiting (paid favours and errands), and night with a purpose. Both are needed so that a full pen and an empty purse always leave something to do now.
