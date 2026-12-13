# Audit notes: story, tone, guidance, text walls

Input for docs/AUDIT.md. Read from code on branch `overhaul`, 2026-12-13. Paths are relative to `game/`. Dialogue ids are in `data/dialogue_src/*.txt`; letters are `data/story/*.tres` (body is one line in each file). world/ranch.gd line numbers may drift a few lines (it was being edited in parallel).

---

## (a) The dark turn told in words instead of shown

The game does show some of it well: the coat-coloured sparkle into a brightening rainbow on every delivery (world/ranch.gd:9800-9802, world/valley_frame.gd:328-334), the Collector's silent walk-by (world/happenings.gd:406-442, "NO NARRATION"), the cart cinematic lingering on an emptied pen (world/ranch.gd:10489-10500), the dread grading (systems/story_v1.gd:71-85), the Window (world/factory_window.gd). Everything below says the dark part out loud instead.

### Clues STORY.md planned as visual that exist only as dialogue

| Planned visual (STORY.md) | In code | What is said instead |
|---|---|---|
| 2.2 Fennel's cottage wall of identical cards | No interior; talk by the pens | act2.txt:21 "Six years of the same card. Funny. She used to write me whole novels." |
| 2.3 Dye shades named after your delivered ponies | `PonyGenerator` shade names (systems/pony_generator.gd:100) are never shown anywhere | act2.txt:49 "Funny, some of the names sound like ponies." |
| 2.7 Night carts rocking up the lift | Not built | act2.txt:120 "The night carts were busy again. Up and down the lift till morning." |
| 2.8 Tumble refuses to go near the Depot | Not built (no Depot logic in npc.gd / people.gd) | act2.txt:59 "It smells like rain. Not good rain. The gray kind." |
| 2.6 The Scoop's gauge relabels in front of you | A toast | world/factory_run.gd:485 `"Sparkle... Spectral yield"` |
| Ending tableaux (Tumble on the porch, the town in the square) | One generic orbit for all five endings (ui/epilogue.gd:139-144) | ui/epilogue.gd:269 "The valley is very quiet now. Tumble sits on the porch and faces the Works." |

### Dialogue that names the horror

| Where | Line |
|---|---|
| act1.txt:62 | "A pony who's happy long enough... well. You'll see that too." |
| act1.txt:120 | "They'll write to you. Everypony always writes." |
| act1.txt:139 | "Oh, the program! It runs on ponies, not bits." |
| act2.txt:37 | "nopony's ever come back down to say. They're having too much fun, I suppose." |
| act2.txt:73 | "The happier they are when they go up, the better they do!" |
| act2.txt:136 | "The rainbow's really bright today. It wasn't this bright before." |
| act2.txt:192 | "Lift's been running since before dawn. Heavy going up. Light coming down." |
| reveal.txt:25 | "The real lessons happen further in, where it's quiet." |
| reveal.txt:35 | "Rainbow Dye, every shade named for a pony who's helped." |
| reveal.txt:54 | "Weather needs color, and a Drifter's color was only ever on loan." (explains the Window right after showing it) |
| reveal.txt:56 | "It doesn't hurt. Nopony has ever said it hurts." |
| act3.txt:232 | "Rainbow Dye, every shade named for a pony who's helped." (repeated from the gift shop) |

### Letters that give it away

| Letter | Line |
|---|---|
| data/story/postcard.tres | "Card printed and posted by Intake" (on the very first postcard: the lie is labelled) |
| data/story/sunny_first_receipt.tres | "Condition on arrival: excellent. Processing: routine." |
| data/story/weather_top_partner.tres | "(If you look closely, the corner of a stall door is still in it, and a hoof. Please do not look closely.)" |
| data/story/weather_quota_notice.tres | "Ponies received this period: 0. Ponies processed this period: 3." |
| data/story/weather_wellbeing.tres | "Some partners tell us they wonder where the shipments go." |
| data/story/weather_colour_receipt.tres | "{pony} ...... {colour}" / "she came out beautifully" |
| data/story/company_promotion.tres | "The irregular employee has been processed and her access has been withdrawn." (refers to a report the player never made; also posts on the Rescue path, see (b)) |
| data/story/company_grade_two.tres / _three.tres | "Yield attributable to your ranch: 6%." / "11%" |
| data/story/company_tour_invite.tres | "The intake floor runs cool, for reasons the guide will be happy to explain." |
| systems/letters.gd:106 | "Partners who meet quota sleep so much better." |

### Toasts, prompts and labels that narrate

| Where | Line |
|---|---|
| world/ranch.gd:9506 | "Senior Steward. Double stipend. Tumble is home, and she will not look at you." (the only sign of Tumble's state on the Factory path besides one talk) |
| world/ranch.gd:9508 | "Tumble is safe, under the porch. The Collectors will come looking." |
| world/ranch.gd:10680 | "Promoted: %s. The letter is very warm, and it mentions the yield." (describes a letter that is not shown) |
| world/ranch.gd:10737 | "The Express Chute took %d in the night. +%d bits on your statement." |
| world/ranch.gd:10763 | "A Collector padlocked a pen. Everyone inside is fine. For now." |
| world/act3_world.gd:169 | "A weather pylon: it carries the valley's color up to the Works." |
| world/act3_world.gd:175 | "An Intake Corral: Drifters waiting to be sent up to the Works." |
| world/act3_world.gd:167 | "This pylon is down. The sky over here is a band thinner." |
| world/act3_world.gd:253 | "%s comes out of the vat a different pony. The registry has lost her." |
| world/act3_world.gd:246 | "Their postcards will come in their own words." (promised; no code posts them) |
| systems/story_wording.gd:23-24 | Pony Book label "Processed. Yield 94%" (Factory) / "Taken" (Rescue) |
| ui/epilogue.gd:273 | "In the Thornwood, something with a cutie mark is eating clover." (Gray Gold's whole picture is one sentence, about a place that does not exist) |
| ui/epilogue.gd:281 | "Fennel's postcards are still on the wall." |

---

## (b) Where a new player gets lost, or key info lives only in dialogue

1. **Likely fresh-save deadlock in the intro.** `tumble_meets` needs `met_fennel` (act1.txt:30); `fennel_first_pen` needs `tumble_joined` (act1.txt:48). Only the old-save migration sets either (world/ranch.gd:9909). On a new game neither talk can fire: no Tumble intro, no pen lesson, no favourite-food lesson, no Treat Pouch (`gift_treat_pouch`, world/ranch.gd:9440). Gate dates from commit bc03ec28 (2026-11-08). Confirm with a real run.
2. **The whole tutorial is one letter before any play.** The welcome letter (systems/letters.gd:56-71, about 120 words) opens full screen right after the creator (world/ranch.gd:2846), then a flyover, then Marigold's 6 boxes. Catch, pen, bloom, deliver, balance and quota all arrive before the first step.
3. **The postcard clue is hidden by the economy.** Postcards come only from delivering a **blank** Drifter (world/ranch.gd:9810-9818). Quota, the objective and the welcome letter all push Bloomed-only deliveries ("Bloomed, she pays 10x", systems/letters.gd:66; act1.txt:124). A player who follows the guide may never get a postcard, so Fennel's wall (act2.txt:4-21) has nothing to echo. Pip's "There's a postcard in it, too!" (act1.txt:103) points at a postcard that is not there.
4. **The quota rule lives in dialogue.** "Only ponies with their mark count... 30 bits" is said once (act1.txt:124) plus the welcome letter. The Depot UI and objective card do not repeat why a blank pony "doesn't count".
5. **The Palace door is silent until 17 play-minutes.** Before `palace_open` the door offers no prompt at all (world/ranch.gd:5418, world/interaction.gd:231-232); the only notice is one toast (world/happenings.gd:350).
6. **Rescue path has no trail for its main task.** "Cut pylons at night 0/4" has an empty guide goal (systems/objective.gd:57-59): no motes, no compass icon. Where pylons are is said once: "one in every region" (act3.txt:121). Regions need permits (175 to 1380 bits) the player may not own.
7. **Corrals, the Lantern Line gate and the Dye Vat are never on the objective card.** The Line is explained only in `static_status` (act3.txt:131) and the gate's prompt; the gate is in the far corner at (-92, -68) (world/act3_world.gd:31).
8. **Ally conditions are never stated.** Pip joins after a raid, Bramble after a dye, Fennel after the intake ledger page (systems/path_rules.gd:260-270). The page drops only on a **complete** raid; a partly full saddlebag frees some and gives no page (world/act3_world.gd:282-293).
9. **Clover needs Fennel as an ally** (world/factory_run.gd:674). Nothing says so before the climax; Static only says "Find friends on the way" (act3.txt:123).
10. **Ending requirements appear only after the ending.** Lights Out's 20 net rescues, 3 allies and Clover, and Gray Gold's 5 rescues, are shown on the results card of the lesser ending (systems/endings.gd:84-105). Raided ponies do not count as rescued until Bloomed or sent down the Line (the raid never calls `count_rescue`, world/act3_world.gd:260-294). Each post-reveal delivery subtracts one (systems/endings.gd:52), told nowhere. On the Factory path, Calm Lamps stop Blooms, which blocks Gray Gold's only source.
11. **Heat is explained in one 30-word toast** (world/ranch.gd:10979). The thresholds (40 fine, 65 padlock, 85 take, 100 Placement; systems/path_rules.gd:163-165, :246) are never shown; Placement arrives without warning.
12. **"Find Static at night"** (systems/objective.gd:55), but she stands at (16, 14) all day on the Rescue path (world/ranch.gd:9408-9409, world/people.gd:39).
13. **Rescue players get Company mail.** `due()` admits beats from any chapter at or below the current one (systems/story_library.gd:123); RESISTANCE (4) is above COMPANY (3), so "A promotion, and our thanks" and the grade letters arrive after refusing the contract.
14. **The Survey's cost is invisible.** The chosen pony is walked to the Depot by a toast at some later dawn (world/ranch.gd:4625), no Collector on screen. Blooming does not protect her (no mark check, world/ranch.gd:4597-4625), yet the Rescue path later teaches "Marked ponies cannot be taken" (world/ranch.gd:10783).
15. **Act Two clues are all optional E-talks.** The invitation gates only on 6 deliveries and 2 blooms (act2.txt:78). Nothing nudges the player toward Fennel, Pip or Bramble's Act Two lines, so a goal-driven player can reach Color Day with none of the build-up.
16. **Dead references.** `factory_spotted` (reveal.txt:40-45) is never played (world/factory_run.gd:461-468 just resets). `tumble_rainbow_stripe` is listed as a clue talk (world/ranch.gd:10506) but does not exist. systems/objective.gd:20 and :23 name `marigold_invites` and `static_climax`, which are `marigold_invitation` and `static_ready`.

---

## (c) Walls of text (more than 3 boxes in a row)

Talk boxes (from `python3 -I tools/dialogue_wordcount.py`):

| Conversation | Longest path | Run with no choice | When |
|---|---:|---:|---|
| factory_window | 6 | 4 | Straight after the 40 s Window |
| marigold_arrival | 6 | 3 | Auto-opens, first minute of the game |
| fennel_first_pen | 5 | 3 | Intro (if it fires, see (b)1) |
| fennel_postcards | 5 | 3 | Act Two |
| marigold_depot | 5 | 3 | Act One |
| tumble_meets | 5 | 3 | Intro |
| fennel_recruit | 4 | 4 | Rescue path |
| static_first | 4 | 4 | Rescue path, first talk |
| marigold_invitation | 4 | 3 | Act Two, followed by tumble_lottery's 3 |
| pip_cloud_line | 4 | 3 | Act Two |

Chains and long panels:

- **Opening:** welcome letter (18 lines) -> flyover -> 6 boxes. About 250 words before control (world/ranch.gd:2838-2846, :9947-9975).
- **Color Day to the Factory floor:** 3 boxes (act2.txt:203-210) -> ride cinematic -> loading -> establishing -> 2 boxes (reveal.txt:9-11), then 1, 2 and 2 boxes between short walks (reveal.txt:18-38).
- **The reveal's close:** Window (watch only, not skippable, about 40 s) -> 4 boxes + choice + 2 (reveal.txt:52-66).
- **Long letters (one panel, 10+ lines):** sunny_quota_note (15 lines), weather_survey (14), weather_top_partner (14), sunny_mailbox, sunny_named_thanks, company_grade_three, company_tour_invite (12 each), systems/letters.gd WELCOME (18).
- **Toast stacks:** a Factory delivery can toast the rank-up and then the contract line (world/ranch.gd:10679-10686); a collection day toasts the statement and the quota warning back to back (world/ranch.gd:3174-3178).
- **Every ending:** 4 click-through cards (title, letter, results, credits; ui/epilogue.gd:174-200).
