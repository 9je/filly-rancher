# The economy, added up (2026-12-30)

Bits, days and limits below are read from the code. **Minutes, ponies won a day and how well a game goes are guesses.**
Run it: `python3 tools/econ_sim_v2.py --players` (its tables are STORIES, DAILY, USEFUL, NICE, PLAYERS; change them with the game).
The owner on 2026-11-08: "far too fast for the story: a full set of legendaries and the debt cleared in about 1 h".
What was done then: gems worth 2 / 3 / 4 / 7 (were 4 / 10 / 26 / 85), a color quota every day, Drifters gone (DRIFTERS = false).

## What comes in

| source | bits | how often | from day | minutes (guess) |
|---|---|---|---|---|
| **a pony in a pen** | 60 / 90 / 120 / 210 a day by rarity at level 0, a fifth more a level: **120 / 180 / 240 / 420 at level 5**, and she gains a level each fed night. Asleep or awake | always | 1 | 1 for all of them |
| sending a pony | a quarter of her credit: 50 / 120 / 300 / 1,000; all of it once the debt is paid | once a pony | 1 | 0.5 |
| Pony Show | 60 rising to 220 (Day 9 on) | daily | 1 | 1 |
| favours on the board | 80, or 51 to 132 for gems, and 3 apples | 3 stand at a time; "bring me" ones soon hold all three places | 1 | 0 to 3 |
| tutorial, survey | 20 + 30 + 50, 50 | once | 1 | - |
| rematches | 20 / 40 / 80 by stars | 2 a day | 3 | 2 |
| cloud shift | 150 | daily after the first | 7 | 4 |
| cart run / boat / zap apples | up to 120 / 80 + 10 a dry pony / 100; a fifth for a second go that day | full once a day | 6 / 3 / 5 | 2 to 3 |
| gorge clock, eel's gem | 90 / 60 / 40 / 20, 25 | daily | 3 | 2 |
| balloon | 4 a cloud, 60 for all | daily | 2 | 3 |
| leaves / temple / ice / star / catapult | 20 + 25 / 40 / 25 / 15 / 5 x 5 | daily | 1 | 1 each |
| beach finds, things that pass by | 8 to 17 each, 10 to 15 each | about 4 of each a day | 2, 1 | on the way |
| night: fireflies, raccoon | 25, 10 to 15 | nightly | 2 | 1.5 |
| late shift: cards, sign, beds | 3 x 10, 15, 25 | nightly | 8 | 4 |
| Gala, Las Pegasus | 400 every 3rd evening; 400 once, then 100 every 3rd day if you took the cut | | 12, 8 | 12 |
| stories, once each | strays 60, want it 150, recital 80, gorge 150, mail 90, dash 120, spike 90, see-saw 80, caves 120, swarm 140, hurricane 160, rainboom 180 or 240, pinkie up to 1,380, cider 170 (340 crooked), magic duel 180, dragon 180, tea 250, lost foal 150, Appleloosa 400 + 60 a job + 150 | once | 2 to 15 | 3 to 12 |
| ponies you keep, their stories | about 60 to 200 a visit | 3 days each | when she is yours | 2.5 |
| Crusaders | 15 a job, 60 / 120 / 300 at 3 / 6 / 9; the box 150 | once each | 2 | 2 |
| places, secrets | 30 each (200 the last), 25 each (300 the last) | once | 1 | 1 |
| sets in the book | 2,000 / 2,000 / 2,500, all rares 6,000, all legendaries 10,000 | once | late | - |
| tables at the Palace | 98.5 to 99.5% back | no limit, loses slowly | 1 | - |
| **the Mayor's side only** | 220 / 420 / 800 / 1,500 on top a pony sent; improvements 1,000 to 2,000 a day (six); the road 2,000 to 3,000; rent 150 a day; pump 50 to 400 a day; first sight 1,500; Tumble 1,500; runaway 1,200 every other night; Spike 10,000 | | 6 | 3 |

## What goes out

| | bits |
|---|---|
| pens: two plots to clear 115 + 290, four Big Pens 175 each, four Grand 375 each | 2,605 |
| gates: orchard 175, lake 345, night meadow 805 | 1,325 |
| gear: monocle 125, saddlebag 140, shoes 160, whistle 205, long beam 230, scoop 275, gem chute 345, cart 370 | 1,850 |
| ticket to Appleloosa, once | 600 |
| **everything that does something** | **6,380** |
| decorations at the Market, 12 | 66,070 |
| prize desk at the Palace, 7 (Trixie's Contract 20,000 of it) | 35,600 |
| food | about 10 a day a pony; wild food is free |
| the Mayor's side: gold paint, 8 | 17,850 (and lens, lamp, lure, chute 3,160) |
| the debt | 25,000, may be paid, need not be. Grows about 1,700 a day if you send nopony; over 40,000 (about Day 10) the Collectors fine you 500, then shut a gate, a pen, the beam |

Barrels and crates (world/barrels.gd): 16 of them, about 2 bits each, 34 if you smash all of them on one day and 58 at the very most. A
broken one is back two days later, so 17 a day in the long run. The same for all three kinds of pony. Not in the table below.

## Three players (none sends anypony; sets, tables and the debt left out)

Income on the day / bought so far, in bits. A day is 20 minutes; two are awake for 15 of them, the third for 19.

| end of day | only ponies (5 a day) | a bit of all (3 a day) | hunts bits (3.5 a day) |
|---|---|---|---|
| 1 | +164 / 0 | +451 / 350 | +476 / 350 |
| 2 | +502 / 650 | +683 / 940 | +877 / 1,230 |
| 3 | +812 / 1,230 | +1,060 / 2,010 | +1,343 / 2,610 |
| 4 | +1,570 / 2,960 | +1,455 / 3,335 | +1,790 / 4,485 |
| 5 | +2,417 / 5,235 | +1,829 / 5,235 | +2,240 / 6,610 |
| 6 | +3,226 / 8,575 | +2,317 / 7,775 | +2,942 / 9,495 |
| 7 | +3,822 / 12,375 | +2,855 / 9,495 | +3,496 / 12,375 |
| 8 | +4,265 / 16,600 | +3,402 / 12,375 | +4,075 / 16,600 |
| 9 | +4,659 / 19,475 | +3,953 / 16,600 | +4,721 / 19,475 |
| 10 | +4,913 / 23,475 | +4,499 / 19,475 | +5,011 / 23,475 |
| 11 | +5,042 / 27,500 | +4,822 / 23,475 | +5,275 / 27,500 |
| 12 | +5,080 / 34,000 | +5,128 / 27,500 | +5,504 / 34,000 |
| 13 | +5,080 / 40,900 | +5,324 / 34,000 | +5,643 / 40,900 |
| 14 | +5,080 / 40,900 | +5,444 / 40,900 | +5,703 / 40,900 |
| 15 | +5,080 / 51,250 | +5,457 / 40,900 | +5,675 / 51,250 |
| has all that does something | Day 6 | Day 6 | Day 5 |
| has all there is (108,050) | not by Day 15 | not by Day 15 | not by Day 15 |

**Changed 2026-12-30** (systems/production.gd): a happy pony's gem every 40 s, not 20, and a level adds a fifth, not half. Before it
"a bit of all" earned 2,372 on Day 3, 8,487 on Day 7 and 18,806 on Day 15, had everything useful on Day 4 and everything there is on
Day 13; nine bits in ten came out of the pens for no minutes at all, and made every game's pay pointless. To undo it, those two numbers.

Everything else put together is 200 to 700 a day, on purpose about 25 to 60 a minute. Nopony is ever stuck: the first pens are free,
wild food is free, gems come from Day 1, and the fine goes on the debt if you can not pay it. Minutes a thing takes and ponies won a
day are guesses; the amounts are from the code.

---

# Where the rules came from: the OVERHAUL M3 draft (2026-12-13), not what is in the game today

Baseline numbers and the problems are in docs/AUDIT.md section 2 and docs/GAME_BIBLE.md "The economy".

## The one idea

**The Factory does not want ponies. It wants colour, and the most colourful ponies are the ones you love.**

Every pony has a Yield: how much colour she would make. Yield grows with what you invest in her: days kept, care, play, her level and bond. A freshly Bloomed Drifter yields a little. A pony you have kept for four days, levelled, named and played with yields many times that. The daily quota is counted in Yield and grows every day. Early on, Drifters cover it. By mid-week only a loved pony does.

## Rules (draft numbers; the sim tunes them)

1. **The daily Requisition.** Each dawn the Depot posts the day's demand, due by nightfall:
   - Yield needed: day 1: 0 (tutorial), d2: 20, d3: 45, d4: 80, d5: 130, d6: 200, d7: the Jubilee (whatever you bring decides the ending).
   - From day 3, often a demand on top: "a pegasus", "a pony of level 3+", "a named pony", and from day 5, sometimes **one of yours, by name**: the Factory picks the pony with the highest Yield you have kept longest.
2. **Missing a Requisition.** At night the Collectors come and take what is owed themselves, the highest-Yield ponies first, until the debt is covered. Hoarding means the Factory picks for you. Three misses: you are Placed (the Placement ending).
3. **Yield of a pony** = rarity base (Drifter 4, common 6, uncommon 10, rare 18, legendary 40) x (1 + 0.6 x level) x bond (1.0 to 2.0). A blank (unBloomed) Drifter yields 1.
4. **Levels and why to keep a pony alive.** A pony levels by days kept, fed and happy (+1 a night), plus play. Each level raises her gem rate, and level 3 unlocks her race's ability:
   - earth: doubles a pen's crop;
   - pegasus: clears weather over the ranch for a day;
   - unicorn: senses a rare in the region.

   Named ponies have unique abilities. A loved pony is your engine and your highest-value sacrifice at once.
5. **Scarcity.**
   - Food portions cost about 5x more, and a pony eats twice a day.
   - Pens cost upkeep per day.
   - Space is limited by money.
   - Gems pay less, and more from levelled ponies.
   - The debt charges daily rent, so idle money drains.
6. **Time.** Sleep opens only from dusk. A day is 20 real minutes, of which about 11 are daylight. Days 1-7 always happen, the story is tied to days (not to delivery counts), and meeting a quota early never advances anything.
7. **Night.** Collectors walk the roads (stealth; caught = a fine or a pony). Night-only ponies, the Factory carts, secrets and the Rescue path's work all happen at night. Staying up costs the next day: tired means slower and a weaker beam until a nap. Sleeping through skips the night's chances. So sleep is a decision.
8. **Endings are earned by the week.** They are decided by the total Yield given, which ponies were given (loved ones count most), ponies freed, requisitions met or missed, and what you did on the Jubilee night. They are not decided by one choice.

## Proof required

- The sim: every strategy reaches day 7, no strategy meets the day-6 quota with Drifters alone, the hoarder is punished (the Collectors take their best), and a balanced player ends day 7 near zero slack.
- The optimizer bot, on real input, cannot coast.
