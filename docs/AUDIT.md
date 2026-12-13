# Audit (OVERHAUL M1), 2026-12-13

Evidence lives in playtest/2026-12-13/ (bot runs, visual QA shots), build/econ_baseline.json (economy sim), and docs/audit_story_notes.md (the line-by-line story findings, with file:line). The older /AUDIT.md is the v1 audit.

## 1. Why duplicate ponies happen

Measured with game/scenes/test/dup_probe.gd and read in world/spawner.gd. Three causes stack:

1. **The crowd is re-rolled from the same seeds after every load.** `_fill_stock_paced` seeds each region's stream from `spawn_seed * 131 + marker.get_instance_id() % 100003` (world/spawner.gd ~764), and the restock counter `_next_slot` is not saved, so after a reload the slots count up from the same start. The same world seed + the same markers + the same slots = the same Drifters standing in the same fields. A pony you caught and penned is generated again in the field next session. The code comment even says the crowd "MAY reshuffle across boots; that is fine for anonymous stock". The brief says it is not fine.
2. **Nothing remembers who was ever generated.** There is no registry. A Drifter's look is a pure function of an RNG draw; two different seeds can give the same pony.
3. **The look space is small.** 24 coats, mane drawn from the 5 best-scoring of 22 for that coat, 14 eyes, a donor body per race. The probe: out of 400 random Drifters, **19 share body + coat + mane with an earlier one (5%)**; at 200, 6. Names are worse: 40 x 40 first/second words, **51 of 400 names repeat (13%)**.

Fix (M2): a persistent per-save registry of every generated pony (seed + appearance hash + name); the spawner draws seeds from a saved counter and rejects any look or name already in the registry; the restock counter is saved.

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

- **Possible new-game soft-lock:** Tumble's intro and Fennel's pen tutorial each require a flag the other one sets (data/dialogue_src act1.txt:30 and :48). To confirm with the naive bot.
- **What to do next after the tutorial** lives in dialogue and letters; the objective card goes quiet between beats.
- **The Rescue path's main task (cutting pylons) has no guide trail**, and what each ending needs is only told after you get a lesser ending.
- **"Sleep at home till Color Day"** is the only thing that tells you time matters.
- (Naive and skipper bot findings: section 6, pending.)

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
- **A talk box with no speaker.** Marigold's opening line stays up and follows the player across the whole map as a box in mid-air when she is off screen.
- **The Strip** shows a large flat purple slab (the casino side wall) with no detail: the cheapest-looking thing in the set.
- **Pen plots:** "Cannot build, step outside the markers" shows when the player merely walks over a plot.
- **Flicker:** the first pass flagged 6 areas. Most of that was eye blinks and the bobbing "!" (they run on real time and ignore the freeze), so the tool now pauses the tree as well; second pass results: pending.
- Not covered yet: interiors (Factory, palace, casino rooms) and cutscenes.

## 6. Bot runs (real input only)

Pending: chaos, naive, skipper, optimizer, speedrunner. Each writes playtest/<date>/<bot>_<seed>/session.jsonl; tools/session_summary.py turns them into the metrics.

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
