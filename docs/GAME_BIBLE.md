# Filly Rancher: Game Bible (story, endings, words, cutscenes, areas)

Written from the code on branch `overhaul` (2026-12-13), not from GDD.md / STORY.md / PACING.md. Where those docs disagree with the code, it says so. The economy, mechanics and day/quota sections are written separately.

Paths are relative to `game/` unless they start with `docs/` or `tools/`. world/ranch.gd was being edited in parallel while this was written, so its line numbers may drift by a few lines; search for the quoted function name. Dialogue ids point at `data/dialogue_src/<file>.txt` (compiled to `data/dialogue/<id>.tres` by `tools/make_dialogue.py`).

---

## Story, beat by beat

### How the story is wired

- **State.** `systems/story.gd` holds a chapter, a flag set, a `vars` dict and four counters (`deliveries`, `named_deliveries`, `collection_days`, survey days). `systems/story_v1.gd` adds the path, tallies and the dread dial on top.
- **Chapters (acts).** `enum Chapter { SUNNY, WEATHER, CONTACT, COMPANY, RESISTANCE }` (systems/story.gd:50). Meanings per systems/story_v1.gd:8-10: SUNNY = Act One, WEATHER = Act Two, COMPANY = Factory path, RESISTANCE = Rescue path.
  - SUNNY -> WEATHER: the only ladder rung, at **3 deliveries** (systems/story.gd:64, :68-70).
  - WEATHER -> COMPANY or RESISTANCE: the window choice in the Factory (`StoryV1.choose_path`, systems/story_v1.gd:27-32, called from world/factory_run.gd:772).
  - **CONTACT is never set** anywhere outside tests. "Color Day" is the `invited` + `color_day` flags, not a chapter.
- **Three channels deliver beats:**
  1. **Talks.** A character offers her highest-priority matching conversation (`when` gates on chapter, flags, path and counts; systems/dialogue.gd, ranch.gd `_talk_context` world/ranch.gd:9364). Only Marigold's arrival opens by itself (world/ranch.gd:9947); everything else needs the player to walk up and press E (a gold "!" bubble marks news, world/people.gd:70-74).
  2. **Letters.** `data/story/*.tres` StoryBeats post when their chapter is reached and their counter meets the threshold (systems/story_library.gd:112-130), checked at boot, every phase change, after deliveries and after collection days (world/ranch.gd:4510). Plus hard-coded letters in systems/letters.gd (welcome, receipts, collection notice, collector visit).
  3. **Happenings.** World events on the play clock (world/happenings.gd:81-100) and random sky shows (world/sky_events.gd:43-55), each with a toast.
- **The dread dial** (0 cozy to 1 worst) drives world grading (`StoryV1.dread`, systems/story_v1.gd:71-85): 0 in Act One; Act Two 0.05 + 0.015 per delivery, capped 0.22; Factory path 0.35 + 0.04 per post-reveal delivery, capped 0.9; Rescue path 0.5 minus 0.1 per pylon and 0.01 per rescue, floor 0.05. The rainbow also brightens 6% per delivery (world/valley_frame.gd:328-329), fed by a coat-coloured sparkle from the Depot (world/ranch.gd:9800-9802).

### Opening (new game)

| # | Beat | Trigger | Where |
|---|---|---|---|
| 0.1 | Character creator | New game (no save) | world/ranch.gd:2821 |
| 0.2 | **Welcome letter** opens full screen: the four-step loop (catch, pen, bloom, deliver), balance, quota | Creator confirmed | world/ranch.gd:2838-2846, systems/letters.gd:52-75 |
| 0.3 | Flyover cinematic "Welcome to the valley" | First `_arrival` tick, flag `arrival_flyover` | world/ranch.gd:9957 |
| 0.4 | `sunny_mailbox` letter is already waiting | Boot `advance_story()` (SUNNY, CHAPTER 0) | world/ranch.gd:1226, data/story/sunny_mailbox.tres |

### Act One: Sunny Acres (chapter SUNNY)

| # | Beat | Trigger (code) | Source |
|---|---|---|---|
| 1.1 | **Marigold's arrival** (6 boxes, 1 choice). Gives the Scoop; flag `has_scoop` | Auto-opens when in reach; `chapters [0]`, no `has_scoop` | act1.txt:5-23 |
| 1.2 | **Tumble meets you** ("You can't scoop me"), flag `tumble_joined` | `has_scoop` AND `met_fennel`, not `tumble_joined` | act1.txt:25-43 |
| 1.3 | **Fennel's first pen**: pens, favourite foods, gives Treat Pouch; flag `met_fennel` | `tumble_joined`, not `met_fennel` | act1.txt:45-62 |
| | **Likely bug:** 1.2 needs `met_fennel`, 1.3 needs `tumble_joined`. Nothing else sets either on a new game (only the old-save migration, world/ranch.gd:9909). On a fresh save neither talk can ever be offered. Needs a real run to confirm. | | |
| 1.4 | Bramble's first sale (3 boxes) | Any time, not `met_bramble` | act1.txt:83-93 |
| 1.5 | Pip's first letter (3 boxes), event `first_mail` posts due mail. Says "There's a postcard in it, too!", but no postcard exists yet | `chapters [0]`, not `met_pip` | act1.txt:95-106 |
| 1.6 | Fennel's Bloom hint | `met_fennel`, 1+ pen, 0 blooms | act1.txt:64-71 |
| 1.7 | **Marigold explains the Depot** (5 boxes, 1 choice). Only Bloomed ponies count for quota; blank ones pay 30 bits. Flag `depot_explained` | 1+ pen AND 3+ catches | act1.txt:108-126 |
| 1.8 | First Bloom: ceremony on every Bloom; camera moment once (`first_bloom_seen`) if within 14 m | A penned Drifter Blooms | world/ranch.gd:9565-9595, world/bloom_ceremony.gd |
| 1.9 | Fennel after the Bloom ("best thing that can happen to a pony") | 1+ blooms | act1.txt:73-81 |
| 1.10 | Marigold thanks first Placement ("the rainbow got a teeny bit brighter") | `depot_explained`, 1+ deliveries | act1.txt:142-147 |
| 1.11 | Letters: `sunny_first_receipt` (1 delivery), `sunny_named_thanks` (1 named delivery), `sunny_quota_note` (1 collection day) | Story counters | data/story/sunny_*.tres |
| 1.12 | Postcard ("Having a wonderful time... Card printed and posted by Intake"), one card a dawn | Dawn after delivering a **blank** Drifter only | world/ranch.gd:9810-9818, :9873-9887, data/story/postcard.tres |
| 1.13 | Debt cleared: "Paid in full." cinematic, then Marigold's `marigold_paid_up` ("It runs on ponies, not bits") | Collection day clears the balance | world/ranch.gd:3189-3213, act1.txt:128-140 |
| 1.14 | Tumble dislikes the crate ("Not good rain. The gray kind.") | `depot_explained`, 2+ deliveries (any chapter) | act2.txt:51-63 |

**Happenings (play-clock, any act, one at a time, 75 s apart, paused while idle 60 s; world/happenings.gd:81-100, :126-128):**

| Play min | Event | Extra condition |
|---|---|---|
| 9 | Sun shower: 3 pegasus Drifters | 2+ catches |
| 13+ | Tumble sighting of a rare canon pony (repeats, max per day via RareGate) | pony available now |
| 17 | **Palace flyer: the Strip's casino opens** (flag `palace_open`) | none |
| 26 | Pip's newsletter photo ("Steward of the Week: N ponies placed") | none |
| 30 | Race day | `palace_open` |
| 35 | Pip's lost foal (150 bits) | open spot found |
| 40 | **Collector walk-by**: grey coat, clipboard, stops at the fence, no words | none |
| 45 | Two starry Drifters | none |
| 52 | Sonic Rainboom toast + Rainbow Dash lands | none |
| 57 | Derpy's mail mix-up (+3 apples) | none |
| 63 | Trixie on the Strip | `palace_open` |

Separately, world/sky_events.gd plays Derpy's crash and a Sonic Rainboom as cinematics, alternating, every 8 to 13 min of clear daytime (first after 6 to 9 min; :26-27).

### Act Two: Small Wrong Details (chapter WEATHER, from 3 deliveries)

| # | Beat | Trigger | Source |
|---|---|---|---|
| 2.1 | **Employee Appreciation Survey** letter: pick your most special pony (50 bits + 3 hay) | Reaching WEATHER | data/story/weather_survey.tres |
| 2.2 | Fennel's postcard wall: Clover, six years, same card (5 boxes, 1 choice) | `chapters [1]` | act2.txt:4-21 |
| 2.3 | Pip: Academy mail is always dry; cloud line is staff only | `chapters [1]` | act2.txt:23-37 |
| 2.4 | Bramble's Rainbow Dye: "some of the names sound like ponies" | `chapters [1]`, 3+ deliveries | act2.txt:39-49 |
| 2.5 | Marigold: "especially keen on bright ponies" | `chapters [1]` | act2.txt:65-73 |
| 2.6 | Letters: `weather_colour_receipt` (2 named), `weather_top_partner` (3 named; the cropped photo with a hoof), `weather_quota_notice` (3 collection days; "processed: 3"), `weather_wellbeing` (4 collection days), `weather_yield` (5 deliveries) | Story counters | data/story/weather_*.tres |
| 2.7 | **Priority Requisition** letter, then at a later dawn an associate walks the surveyed pony to the Depot (toast "Most efficient!") | 2 collection days after answering; served only if she is penned | data/story/weather_requisition.tres, world/ranch.gd:4555-4561, :4597-4642 |
| 2.8 | Barks change: Fennel "Another card from Clover", Pip "night carts were busy", Tumble "The rainbow's really bright today" | `chapters [1]` | act2.txt:106-144 |
| 2.9 | **The invitation**: Color Day Open House at the Rainbow Factory; Tumble drawn in the Placement Lottery (4 boxes). Flag `invited` | `chapters [1]`, **6+ deliveries AND 2+ blooms** | act2.txt:75-89, systems/objective.gd:21-22 |
| 2.10 | Tumble hides: "Hoof-shake promise" (3 boxes) | `invited` | act2.txt:91-102 |
| 2.11 | Tumble's Lottery barks ("Is it tomorrow already?") | `invited`, not `reveal_done` | act2.txt:150-164 |

None of 2.1 to 2.8 is required. The invitation gates only on counts, so a fast player can reach it having seen none of the Act Two clue talks.

### Color Day and the Reveal

| # | Beat | Trigger | Source |
|---|---|---|---|
| R.0 | Objective "Sleep at home till Color Day" | `invited`, not `color_day` | systems/objective.gd:144-145 |
| R.1 | **Color Day** toast; flag `color_day`; town barks ("Heavy going up. Light coming down.") | First DAWN after `invited` | world/ranch.gd:1957-1964, act2.txt:170-192 |
| R.2 | Marigold at the Depot: "Let's go" / "Give me a minute" (repeatable) | `invited` + `color_day` | act2.txt:196-210 |
| R.3 | Ride-up cinematic, save, loading screen, scene change to world/factory.tscn | Event `ride_lift` | world/ranch.gd:10629-10654 |
| R.4 | Establishing shot "The Rainbow Factory"; Marigold's welcome (2 boxes) | Factory loads, mode `reveal` | world/factory_run.gd:361-377, :425-433 |
| R.5 | Tour: Welcome Hall (1 box), Classroom (2; Tumble led away, event `tumble_taken`), Gift Shop (2; Marigold leaves, "That door is staff only") | Player walks into each room trigger | world/factory_run.gd:378-392, reveal.txt:13-38 |
| R.6 | Walkway stealth: 2 Collector patrols; being seen = buzzer + reset to walkway entry | Player enters walkway | world/factory_run.gd:436-468 |
| R.7 | **The Window**: 5 silhouettes processed in light, Tumble's shape last in line; toast "Sparkle... Spectral yield" | Player reaches gallery | world/factory_run.gd:471-490, world/factory_window.gd |
| R.8 | **Marigold's offer** (4 boxes, then the choice) | After the window | reveal.txt:47-66 |
| R.9a | **Sign**: path Factory, rank Senior Steward, stipend x2, white fade, home | Choice 1 | world/factory_run.gd:507-512, :772-780 |
| R.9b | **Refuse**: hold 3 s at the hatch to scoop Tumble out, alarm, run back to the lift past a third patrol; path Rescue | Choice 2 | world/factory_run.gd:516-557 |
| R.10 | Back at the ranch, one toast: Factory "Tumble is home, and she will not look at you." / Rescue "Tumble is safe, under the porch." | First tick after reveal | world/ranch.gd:9495-9508 |

STORY.md disagreements: STORY.md 1.6 says Bloomed ponies are **refused** at the Depot; the code requires Bloomed ponies for quota and pays them 10x (act1.txt:124, systems/letters.gd:66). STORY.md 2.5 says a Bloomed requisitioned pony is spared; `serve_requisition` never checks marks (world/ranch.gd:4597-4625). STORY.md 2.11 says 8 deliveries / 3 blooms; code is 6 / 2. STORY clues 2.2 (Fennel's cottage interior), 2.3 (dye names matching delivered ponies), 2.7 (night carts), 2.8 (Tumble avoiding the Depot) have no code; they survive only as dialogue lines.

### Act Three, Factory path (chapter COMPANY)

| Beat | Trigger | Source |
|---|---|---|
| `company_promotion` letter ("Thank you for your report. The irregular employee has been processed") | Reaching COMPANY | data/story/company_promotion.tres |
| Marigold: Supply Desk gear (Calm Lamps, Yield Lens), contracts on the board | path factory, once | act3.txt:185-193 |
| Contracts: any 3, pastel 4, vivid 3, any 6, ... bonus 400 + 300 per done | Post-reveal deliveries | systems/path_rules.gd:48-54 |
| Rank-ups: Supervisor at 2 contracts, Regional Director at 4; toast "The letter is very warm, and it mentions the yield." | Contract met | systems/path_rules.gd:17, world/ranch.gd:10679-10680 |
| Letters `company_grade_two` (12 total deliveries), `company_grade_three` (20), `company_tour_invite` (30) | Story deliveries (counts pre-reveal too) | data/story/company_*.tres |
| Tumble on the porch: "It's quieter if I watch." | path factory | act3.txt:209-216 |
| Pip silent ("Your mail.") | rank 2+ | act3.txt:218-225 |
| Bramble becomes Cloudsdale Provisions | rank 3+ | act3.txt:227-232 |
| Fennel stops appearing | 3+ post-reveal deliveries | world/ranch.gd:9410-9413 |
| Express Chute toast at dawn ("took %d in the night") | Owns gear | world/ranch.gd:10722-10738 |
| **Jubilee order**: 6 ponies, 2 vivid (coat saturation >= 0.37) | Rank Director | systems/path_rules.gd:19-27, :66-70 |
| Marigold: "Take me up" (repeatable) -> lift, mode `jubilee` | `jubilee_ready` | act3.txt:195-207 |
| **Jubilee**: party in every room, Marigold's 2 + 2 boxes, hold 2 s on the lever, rooms light up in rainbow, white fade, `climax_done` | Lift | world/factory_run.gd:596-622 |
| Ending plays on the next ranch tick | `climax_done`, no ending yet | world/ranch.gd:10896-10902 |

### Act Three, Rescue path (chapter RESISTANCE)

| Beat | Trigger | Source |
|---|---|---|
| Static at the road (4 boxes): pylons feed the rainbow; cut four | path rescue, not `static_met` | act3.txt:110-124 |
| Pylons, corrals, Lantern gate, Dye Vat built in the world; Heat gauge on HUD | path rescue | world/ranch.gd:10913-10955, world/act3_world.gd:56-76 |
| Heat explained once in a toast | First Heat > 0 | world/ranch.gd:10974-10979 |
| **Cut a pylon** (hold 4 s, dusk/night): -15 Heat, a rainbow band gone | One per region | world/act3_world.gd:20, :233-240, systems/path_rules.gd:219-229 |
| **Raid a corral** (hold 2.5 s, night): 5 Drifters into the bag, +7 Heat each; first full raid drops the intake ledger page | One per region, guard patrols | world/act3_world.gd:260-294 |
| Dye Vat: repaint a bagged pony, -6 Heat | E at the vat | world/act3_world.gd:248-255 |
| Lantern Line: every marked penned pony walks out, +2 Heat each, counts as rescued | E at the gate (-92, -68) | world/act3_world.gd:243-247, world/ranch.gd:10988 |
| Allies: Pip after 1 raid; Bramble after 1 dye; Fennel after the ledger page ("Clover... Holding, long term.") | Conditions in systems/path_rules.gd:260-270 | act3.txt:149-181 |
| Collection days: Heat 40+ fine 200; 65+ padlock a pen; 85+ a Collector takes an unmarked pony; **100 = Placement ending**; no delivery that period = +10 | Each collection day | systems/path_rules.gd:153-165, :239-256, world/ranch.gd:10742-10767 |
| Static ready: "Take us up" (repeatable) -> lift, mode `lights_out` | 4 pylons, not `climax_done` | act3.txt:133-147 |
| **Lights Out**: Static (2 boxes), walkway, hold 3 s to beam the line out (6 rescues), Clover in holding only if Fennel is an ally (hold 2 s, 2 boxes), hold 3 s on the lever, lights fail room by room, black fade | Lift | world/factory_run.gd:626-692 |

STORY.md disagreements: Static is "waiting at your fence that night"; code stands her at (16, 14) whenever the path is Rescue (world/ranch.gd:9407-9408, world/people.gd:39), though the objective says "Find Static at night" (systems/objective.gd:55). STORY.md says rescued ponies' postcards arrive "each in different words"; the toast promises it (world/act3_world.gd:246) but no code posts them. STORY.md says Rescue letters turn "concerned" then "legal"; there are no RESISTANCE letters, and the COMPANY letters (including the promotion) post on the Rescue path too, because `due()` admits any beat whose chapter index is at or below the story's (systems/story_library.gd:123; RESISTANCE = 4 > COMPANY = 3).

---

## The five endings

All five are chosen by one pure function, `Endings.select` (systems/endings.gd:39-56), fed by `StoryV1.ending_input` (systems/story_v1.gd:55-64). "rescued" = Blooms after the reveal + Lantern Line sends + the line freed in Lights Out, each pony once (systems/path_rules.gd:185-212, world/factory_run.gd:666). "delivered" = ponies delivered after the reveal.

| # | Ending | Exact condition | Code |
|---|---|---|---|
| 1 | **The Brightest Rainbow** | Factory path, Jubilee lever pulled, rescued < 5 | systems/endings.gd:48 (`GRAY_GOLD if rescued >= GRAY_GOLD_RESCUES else BRIGHTEST_RAINBOW`), :26 |
| 2 | **Gray Gold** | Factory path, Jubilee lever pulled, rescued >= 5 (Blooms after signing; Calm Lamps stop Blooms) | systems/endings.gd:48, :26 |
| 3 | **Lights Out** | Rescue path, lever pulled, rescued minus delivered >= 20, all 3 allies, Clover rescued | systems/endings.gd:52-54: `if net >= LIGHTS_OUT_RESCUES and int(s.get("allies", 0)) >= 3 and bool(s.get("clover", false))` |
| 4 | **Half Light** | Rescue path, lever pulled, anything short of Lights Out | systems/endings.gd:55 |
| 5 | **Placement** | Rescue path and Heat >= 100 at a collection day (checked before the climax test) | systems/endings.gd:41-42; flag set at systems/path_rules.gd:246-249; played from world/ranch.gd:10750-10752 |

Hidden gates: the climaxes themselves need 4 pylons (Rescue, act3.txt:138) or rank Director plus the Jubilee order (Factory). Clover needs Fennel as an ally (world/factory_run.gd:674), which needs a fully raided corral (world/act3_world.gd:283-293).

**What the player sees** (world/ranch.gd:10790-10850, ui/epilogue.gd):

- Every ending: HUD hidden, game paused, a camera orbiting the valley at 70 m radius, 34 m up (ui/epilogue.gd:139-144), a veil over it, then four click-through cards (minimum 2.5 s each, ui/epilogue.gd:33): title + "The End - Ending N of 5", the closing letter, a results card, scrolling credits. Afterwards the save continues (post-game). Music and final grade from `Endings.tone` (systems/endings.gd:65-77).
- The orbit is the same for all five; only the veil colour, grade and letter differ. Nothing ending-specific (Tumble on the porch, the town in the square) is staged in 3D.

| Ending | Before the epilogue | Veil / music / dread | Closing letter (ui/epilogue.gd:263-286) | Results card |
|---|---|---|---|---|
| Brightest Rainbow | Jubilee: rooms flood with rainbow light and sparkles, white fade | dark / ending_sad / 0.85 | Regional Director pension; "Tumble sits on the porch and faces the Works." | Shows what Gray Gold needs (save 5) |
| Gray Gold | Same Jubilee | dark / ending_sad / 0.65 | Audit Office: "%d ponies ... never delivered"; "In the Thornwood, something with a cutie mark is eating clover." (no Thornwood exists; regions are Everfree Edge, Lake, Night Meadow, Orchard, Strip) | none |
| Lights Out | Lights fail room by room, black fade | warm / ending_hope / 0.0, `ending_free` | From Pip: "The sky is only sky this morning" | "The brightest ending there is." |
| Half Light | Same as Lights Out | warm / ending_hope / 0.25, `ending_free` | From Static: "You saved %d"; names of up to 8 post-reveal deliveries | Shows what Lights Out needs (20, 3 friends, Clover) |
| Placement | Nothing: it fires at a collection-day dawn | white / ending_sad / 1.0 | "Dear Tumble, I am having a wonderful time at the Factory!" signed by the player | none; then the morning before that collection day is restored (world/ranch.gd:10855-10885) |

---

## Dialogue word count

Re-run with `python3 -I tools/dialogue_wordcount.py` (add `--detail` to list every counted string). Conversations and letters are exact; GDScript-sourced text (toasts, captions, prompts) is pulled by pattern and is approximate.

**Total player-visible text: about 5,350 words** (2,199 in conversations, 845 in Company letters, about 2,300 in everything else).

### Conversations by source file

| Source | Conversations | Words |
|---|---:|---:|
| act1.txt | 10 | 808 |
| act1.txt (barks) | 8 | 76 |
| act2.txt | 8 | 506 |
| act2.txt (barks) | 10 | 123 |
| act3.txt | 11 | 368 |
| reveal.txt | 10 | 318 |
| **Total** | **57** | **2,199** |

### Conversations by speaker

| Speaker | Lines | Words |
|---|---:|---:|
| Marigold | 53 | 878 |
| Fennel | 23 | 377 |
| Tumble | 20 | 225 |
| Pip | 15 | 215 |
| Bramble | 12 | 200 |
| Static | 11 | 159 |
| Player (choices) | 28 | 124 |
| Clover | 2 | 21 |

### Letters and everything else

| Source | Items | Words |
|---|---:|---:|
| Company letters, SUNNY (incl. postcard) | 5 | 273 |
| Company letters, WEATHER | 7 | 358 |
| Company letters, COMPANY | 4 | 214 |
| Stub letters (systems/letters.gd; welcome letter alone is about 120) | 6 | 292 |
| Ending letters (ui/epilogue.gd) | 5 | 184 |
| Ending titles and results card (systems/endings.gd) | 5 | 63 |
| Toasts, world/ranch.gd | 70 | 604 |
| Toasts, world/happenings.gd | 12 | 194 |
| Toasts, ranch_tools / prize_desk / factory_run | 15 | 89 |
| Cinematic captions (all files) | 15 | 66 |
| Objective card and explainers | 35 | 184 |
| Onboarding tips | 8 | 70 |
| Spike's tips | 28 | 126 |
| Rescue-path site prompts (act3_world.gd) | 19 | 221 |
| Request board and Pony Book wording (story_wording.gd) | 35 | 211 |

### Longest runs without player control

Talk boxes in a row with no choice in between (from the script):

| Conversation | Run | Longest path | Note |
|---|---:|---:|---|
| factory_window | 4 | 6 | Follows the 40 s window scene directly |
| fennel_recruit | 4 | 4 | |
| static_first | 4 | 4 | |
| marigold_arrival | 3 | 6 | Auto-opens right after the welcome letter and flyover |
| fennel_first_pen, fennel_postcards, marigold_depot, tumble_meets | 3 | 5 | |

Scripted sequences that chain text without play:

- **New game:** creator -> welcome letter (18 lines, one panel) -> 6.6 s flyover -> Marigold's 6 boxes. About 250 words before the first catch.
- **Color Day:** Color Day toast -> Marigold 3 boxes -> 4.8 s ride cinematic -> loading -> 3.2 s establishing shot -> Marigold 2 boxes.
- **The reveal's end:** about 40 s window (watch only) -> Marigold 4 boxes + choice + 2 boxes (Refuse) -> fade -> ranch toast.
- **Every ending:** title, letter, results, credits: 4 click-through cards.

---

## Cutscenes

Every camera-taking scene goes through `Cinematic` (systems/cinematic.gd): letterboxed, one caption card, freezes the player, and is **skippable by holding Esc / Jump / Interact for 0.6 s** (systems/cinematic.gd:29-32, :160) unless a caller passes `skippable: false` (none does). Lengths are the sum of shot times.

### Camera cutscenes (12)

| # | Name | Trigger | Length | Camera | Trying to communicate | Skip |
|---|---|---|---|---|---|---|
| 1 | Arrival flyover "Welcome to the valley" | First arrival tick, once | 6.6 s | 2 moves: low sweep over town, then down behind the player | The valley is pretty and yours | Hold |
| 2 | First Bloom witness "X found her mark: talent!" | First Bloom within 14 m, once | 4.4 s | 2 moves round to her flank, picks a clear side | Blooming is the big reward | Hold |
| 3 | "Paid in full." | Debt cleared at a collection day, once | 4.8 s | 2 slow push-ins on Marigold's face | Her smile held too long; bits are not what they want | Hold |
| 4 | Depot cart "The Depot cart called at dawn: names" | Every dawn the Depot Cart takes ponies (gear) | 5.6 s, **every time** | 2 shots on the emptied pen, lingering | The gap where ponies were | Hold |
| 5 | Rare sighting "Tumble: Look! It's X!" | Every Rare+ sighting | 3.4 s, repeats | 2 moves from the player's shoulder toward her | Where the rare pony is | Hold |
| 6 | Derpy's crash | Random, clear day, alternates with 7, every 8 to 13 min | 7.7 s, repeats | 4 shots: telephoto fall, impact with shake, close-up, hold | Comic relief, show flavour | Hold |
| 7 | Sonic Rainboom | Same timer as 6 | 5.5 s, repeats | 3 shots: telephoto streak, flash + shake boom, wide | Spectacle, show flavour | Hold |
| 8 | Race "And they're off! Your pick: X" | Every race bet | race time + 3.4 s (about 15 s) | 3 shots: gate, tracking alongside her, the wire | Which runner is yours | Hold |
| 9 | Spike's bong "...Don't tell the Princess." | First time asking Spike after dark, once | 13.8 s | 7 linked moves, one continuous glide | A joke for the friends | Hold |
| 10 | Ride up "Up to the Rainbow Factory" | Color Day lift only (not the climaxes) | 4.8 s + loading | 2 moves: rise past rooftops toward the rainbow | Going up | Hold |
| 11 | Factory establishing "The Rainbow Factory" | Reveal only | 3.2 s | 1 move down the landing | Bright, festive arrival | Hold |
| 12 | Ending epilogue | Any ending | Player-paced, 4 cards at 2.5 s min + credits | 1 slow orbit, same for every ending | Which ending, what it cost | Click per card (no hold-skip) |

Sources: 1 world/ranch.gd:9957; 2 world/ranch.gd:9589; 3 world/ranch.gd:3203; 4 world/ranch.gd:10489-10500; 5 world/happenings.gd:296-324; 6 world/sky_events.gd:130-204; 7 world/sky_events.gd:303-345; 8 world/race_cinematic.gd:16-56; 9 world/ranch.gd:10064-10107; 10 world/ranch.gd:10644-10651; 11 world/factory_run.gd:425-433; 12 ui/epilogue.gd.

### Scripted in-world moments (no camera control, not skippable)

| Name | Trigger | Length | What it shows | Source |
|---|---|---|---|---|
| Bloom ceremony | Every Bloom | about 1.6 s | Rear, sparkles in her mane colours, squash | world/bloom_ceremony.gd |
| Collector walk-by | 40 play-min, once | about 45 s of walking | Grey coat, clipboard, stops at the fence, nods, leaves. No words | world/happenings.gd:406-442 |
| Tumble taken | Classroom talk event | up to 6 s | Tumble scared, walks out a door, gone | world/factory_run.gd:560-571 |
| **The Window** | Reaching the gallery | about 40 s (5 ponies at about 8 s) | Silhouettes step into a ring, light takes her colour, white, rainbow up the pipe, gone; Tumble's shape last | world/factory_window.gd:80-117 |
| Jubilee lever | Lever held 2 s | about 6 s + 2 s white fade | Room lights go rainbow one by one, sparkles | world/factory_run.gd:702-737 |
| Lights Out lever | Lever held 3 s | about 6 s + 2 s black fade | Room lights fail from the far end back | world/factory_run.gd:702-737 |
| Rainboom ring (happening) | 52 play-min, once | 2.2 s | Ring of particles in the sky, Dash lands | world/happenings.gd:511-525 |

Notes: the two climaxes (the "most beautiful thing in the game" per STORY.md) have no camera work at all; they play at the follow camera. The Window is not skippable. Derpy and the Rainboom each exist twice (a toast happening and a repeating cinematic).

---

## Areas and travel

The whole game outside the Factory is **one scene** (world/ranch.tscn), a square valley about 190 m across (spawn bounds +-95 m, world/happenings.gd:188). The Palace hall is inside the same scene, 60 m underground. The Factory is a separate scene.

```
                 +z (north)
   Night Meadow (-61,69)        The Strip (0,74): Palace (-10,62), race track
   permit 805                   always open; Palace door opens at 17 play-min
                         Town row: houses, paved street to the Strip
                                                         Orchard (72,40)
   Lantern gate (-92,-68)*     PLAZA                      permit 175
                               Depot (-12,-3)  Market (18,-3), Bramble
   Everfree Edge (-74,-49)     Board (-4.5,-14.5)  Mailbox (8,7) + Spike
   permit 1380                 Dye Vat (11,8.5)*  Static (16,14)*
                               Pens + Fennel (-16,7.5)
                               Barn (-19,-33)  Farmhouse (1.5,-35.5)      Lake (60,-62)
                                                                          permit 345
                 * Rescue path only. Each of the 4 permit regions also gets a
                   pylon and an Intake Corral on the Rescue path.
```

Coordinates: buildings world/ranch.tscn:133-241; NPC spots world/people.gd:26-41; regions data/regions/*.tres; Rescue sites world/act3_world.gd:24-32.

| Area | What is there | How you get in | What unlocks it |
|---|---|---|---|
| Homestead / plaza | Farmhouse (sleep, E at door), barn, pen plots, Depot crate, Market, Board, Mailbox, Spike | Start here, walk | Always |
| Town row | Houses, yards, street to the Strip | Walk | Always |
| The Strip | Lamps, marquee, race track | Walk (permit cost 0) | Always |
| Spectra Palace hall | Prize cage, slots, Rainbow Rush, wheel, blackjack, racing window, Rainboom, Cloud Drop | E at the door: fade to black, teleport 60 m down; E at the doors to leave (world/ranch.gd:6582-6630, world/palace_interior.gd) | Flag `palace_open` from the 17-minute flyer (world/ranch.gd:2225-2228, world/happenings.gd:347-351) |
| The Orchard / Lake / Night Meadow / Everfree Edge | Region-specific ponies; Rescue path pylon + corral each | Walk through a fence gate; shut gate is solid to the player (world/region_fence.gd:3-14) | Permit bought at the Market: 175 / 345 / 805 / 1380 (data/shop/permit_*.tres) |
| Lantern Line gate | Send marked ponies away | Walk, past the Everfree | Rescue path |
| Dye Vat | Repaint a bagged pony | Walk, behind Bramble's stall | Rescue path |
| **Rainbow Factory** (separate scene, 8 rooms in a straight line: landing, welcome, classroom, giftshop, walkway, gallery, holding, control; world/factory_interior.gd:5-14) | Tour, stealth, Window, lever | Talk to Marigold (Color Day, Jubilee) or Static (Lights Out) -> save -> loading screen -> scene change; back down the same way (world/ranch.gd:10629-10654, world/factory_run.gd:783-792) | Color Day once; then one climax per save (world/ranch.gd:10632) |

Travel is walking only (gallop shoes are gear). No fast travel, mounts or map screen. A trail of motes and a compass icon point at the current objective (systems/guide.gd:3-6), except where the objective goal is empty (the pylons, the wait for Color Day; systems/objective.gd:58, :145). Fennel's "cottage" (act2.txt:9 "Come in out of the drizzle") has no interior; the talk happens by the pens.

---

## Mechanics and systems (how deep each one is)

| System | What it does | Depth today | Code |
|---|---|---|---|
| Catching (the Scoop) | Hold the beam on a wild pony; rarer ponies weave; a common needs 2 s on the crosshair; shy ponies flee from 16.5 m | Shallow: one verb, no failure state beyond "she ran" | actors/player/magic_beam.gd |
| Bag | Carries caught ponies (saddlebag upgrade raises the cap) | Logistics only | systems/storage.gd |
| Pens | 3 sizes (3/6/8 ponies); pantry; crowding slows Bloom past capacity-2 | Light: placement + size | world/pen.gd, data/plots |
| Needs | Hunger 0 to 1 over 600 s, hungry at 0.5; happiness decays when hungry; favourite food +0.25 | Light: a pantry stocked with hay covers everyone | systems/needs.gd |
| Gems (production) | One gem per 20 s at full happiness, per pony, day and night; value by rarity 4/10/26/85 | Passive income, no decisions | systems/production.gd, systems/economy.gd |
| Bloom | A blank Drifter finds her mark after 180 s of good care; play at the pen, favourite food and a friend speed it | The one growth system; trivial because one sleep covers 180 s | systems/bloom.gd |
| Depot | Deliver ponies: blank Drifter 30 bits fee (no quota), Bloomed Drifter 300 credit, named pony unit x 40 (200 to 4000); handler gets 25% in bits; repeat kind in one cycle 100/70/50/35% | The moral hinge, but nothing asks for a specific pony | world/ranch.gd deliver_pony, systems/ledger.gd |
| Ledger (debt + quota) | 25,000 bit sponsorship; collection day every 3 cycles adds upkeep 1800 + 350/plot + 450/permit and 4% service charge; quota 2 coloured ponies per period; collector ladder fee 500 -> permit revoked -> pen padlocked -> beam recalled | The quota never grows (STARTING_QUOTA 2, no code raises it); punishments never take a pony | systems/ledger.gd |
| Market / shop | Food sacks (hay 20 bits for 20 portions), gear (saddlebag, shoes, long beam, lure, whistle, lens, chutes), permits 175 to 1380, decor 230 to 23,000 | Wide, shallow: most gear is a percentage buff | data/shop, ui/market |
| Regions / permits | Orchard, Lake, Everfree, Night Meadow (4 to 8 Drifters each, respawn one per 90 s), rare variant 6% (pearl, starry, ember) | Variety of location, same loop | data/regions, world/spawner.gd |
| Named ponies | 43 canon ponies (16 common, 13 uncommon, 11 rare, 3 legendary), one each, sighted by Tumble | Collectible; their only use is gems and delivery value | data/ponies |
| Casino (the Strip) | Wheel, slots + jackpot, blackjack, racing, Rainboom crash, Cloud Drop, prize counter; ~3% edges | Deep for a side activity; disconnected from the loop | systems/casino*.gd, cloud_drop.gd |
| Rescue path verbs | Cut 4 pylons at night, raid corrals, Lantern Line sends, Heat meter (100 = Placement ending) | The only night gameplay | systems/path_rules.gd, world/act3_world.gd |
| Factory path verbs | Rank ladder to Director, Jubilee lever | Mostly deliver more | systems/path_rules.gd |
| Hoof Hop | Air-strafe speed build | Movement toy | actors/player/player.gd |
| Creator | Colours, manes/tails from 32 models, body sliders, 128 px mark editor | Deep | ui/creation_screen.gd |

## The economy, with numbers

All numbers are read from code by tools/econ_sim.py (it parses the constants, so this table and the sim cannot drift).

**Sources of bits**
- Gems: 1 per 20 s per penned pony at full happiness (1 per 200 s neglected), sold at 4/10/26/85 by rarity. A fed common pony makes ~60 gems = 240 bits per 1200 s day, while she sleeps too.
- Deliveries: handler share 25% of credit (Bloomed Drifter 300 -> 75 bits; named 200-4000 -> 50-1000 bits) plus any credit past a zero balance; blank Drifter 30 bits.
- Requests board rewards, the survey (50 bits), casino winnings.

**Sinks**
- Food: hay 1 bit a portion (sacks of 20 for 20); a pony eats every ~300 s, so ~4 bits a day.
- Pens 0/175/550; permits 175/345/805/1380; gear 125-1035; decor 230-23,000 (pure sink).
- Debt: upkeep 1800+ and 4% interest every 3 days, paid down by deliveries or bits.
- Collector fee 500 on a missed quota.

**What the baseline sim says** (python3 tools/econ_sim.py, 2000 runs a strategy, 7 days; build/econ_baseline.json)

| Strategy | Quota met in period 1 | Median day met | Purse day 7 | Debt day 7 | Ponies kept | Named delivered |
|---|---|---|---|---|---|---|
| optimizer (8 min awake a day) | 100% | day 2 | 30,594 | 16,396 | 14 | 4 |
| hoarder (keeps every named pony) | 99.7% | day 2 | 64,193 | 6,963 | 34 | 0 |
| sacrifice everything | 100% | day 2 | 35,715 | 0 | 23 | 12 |
| save everyone (delivers nothing) | 0% | -- | 41,199 | 33,815 | 37 | 0 |
| random | 55.5% | day 2 | 20,772 | 25,725 | 12 | 2 |

Reading: the quota is met by day 2 whatever you do, money piles up with nothing worth buying, and **the hoarder ends richest**: keeping every named pony and feeding the Factory only Drifters is the dominant strategy and costs nothing morally. The save-everyone player is not squeezed either: 41k in the purse is more than the whole debt.

## Day and night, the quota and "day 7" in code

- **The clock** (systems/world_state.gd): one cycle is 1200 s of play: Dawn 120, Day 540, Dusk 120, Night 420. Weather is drawn per phase from the world seed (clear 55, rain 20, fog 15, storm 10).
- **Sleep** (world/ranch.gd sleep_till_dawn, _pass_time): at the farmhouse door, at any hour, one press skips to the next dawn; pens tick through the skipped time (they eat, make gems and Bloom), the game saves, and a morning card lists who Bloomed. By day while the story wants night (pylons) it rests till nightfall instead. Sleep has no cost and no risk: it is a skip button.
- **Collection day** (systems/ledger.gd run_collection_day): every 3rd cycle (cycles 3, 6, 9 ...). The HUD says "0/2 by Day N". Upkeep and interest are added; quota met and balance under 40,000 lowers the collector tier, otherwise the ladder climbs. The account closes only on a collection day with balance 0 and the quota met.
- **Day 7 means nothing in code.** No system reads day 7; the quota never escalates; the story is gated by delivery and Bloom COUNTS (Act Two at 3 deliveries, the invitation at 6 deliveries + 2 Blooms, Color Day the next dawn), never by the day. A player who sleeps every few minutes reaches Color Day on day 2 or 3.
- **Night** changes: the sky and lighting grade toward teal (bright enough to play as day), lamps light, Night Meadow's starry variant, rescue-path pylon cutting, Collector patrols on the Rescue path, nocturnal gem multiplier for some traits. In Act One nothing at night is dangerous or exclusive.
