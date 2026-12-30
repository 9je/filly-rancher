# The economy, added up (2026-12-30)

Bits, days and limits below are read from the code. **Minutes, ponies won a day and how well a game goes are guesses.**
Run it: `python3 tools/econ_sim_v2.py --players` (its tables are STORIES, DAILY, USEFUL, NICE, PLAYERS; change them with the game).
The owner on 2026-11-08: "far too fast for the story: a full set of legendaries and the debt cleared in about 1 h".
What was done then: gems worth 2 / 3 / 4 / 7 (were 4 / 10 / 26 / 85), a color quota every day, Drifters gone (DRIFTERS = false).

## What comes in

| source | bits | how often | from day | minutes (guess) |
|---|---|---|---|---|
| **a pony in a pen** | 120 / 180 / 240 / 420 a day by rarity at level 0, +50% a level: **420 / 630 / 840 / 1,470 at level 5**, and she gains a level each fed night. Asleep or awake | always | 1 | 1 for all of them |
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
| stories, once each | strays 60, want it 150, recital 80, gorge 150, mail 90, dash 120, spike 90, see-saw 80, caves 120, swarm 140, hurricane 160, rainboom 180 or 240, pinkie up to 1,380, cider 170 (340 crooked), tea 250, lost foal 150, Appleloosa 400 + 60 a job + 150 | once | 2 to 15 | 3 to 12 |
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

## Three players (none sends anypony; sets, tables and the debt left out)

Income on the day / bought so far, in bits. A day is 20 minutes; two are awake for 15 of them, the third for 19.

| end of day | only ponies (5 a day) | a bit of all (3 a day) | hunts bits (3.5 a day) |
|---|---|---|---|
| 1 | +353 / 350 | +573 / 490 | +598 / 490 |
| 2 | +1,746 / 2,010 | +1,363 / 1,780 | +1,611 / 2,010 |
| 3 | +3,333 / 5,235 | +2,372 / 4,140 | +2,752 / 4,860 |
| 4 | +5,335 / 9,495 | +3,566 / 7,775 | +4,177 / 8,575 |
| 5 | +7,877 / 16,600 | +4,939 / 12,375 | +5,777 / 14,100 |
| 6 | +10,743 / 27,500 | +6,621 / 16,600 | +8,013 / 19,475 |
| 7 | +13,234 / 40,900 | +8,487 / 27,500 | +10,062 / 27,500 |
| 8 | +15,205 / 51,250 | +10,336 / 34,000 | +12,148 / 40,900 |
| 9 | +16,717 / 65,050 | +12,161 / 40,900 | +14,290 / 51,250 |
| 10 | +17,797 / 85,050 | +14,008 / 51,250 | +15,854 / 65,050 |
| 11 | +18,391 / 108,050 | +15,579 / 65,050 | +17,177 / 85,050 |
| 12 | +18,580 / 108,050 | +16,900 / 85,050 | +18,118 / 108,050 |
| 13 | +18,580 / 108,050 | +17,809 / 108,050 | +18,776 / 108,050 |
| 14 | +18,580 / 108,050 | +18,447 / 108,050 | +19,117 / 108,050 |
| 15 | +18,580 / 108,050 | +18,806 / 108,050 | +19,175 / 108,050 |
| has all that does something | Day 4 | Day 4 | Day 4 |
| has all there is (108,050) | Day 11 | Day 13 | Day 12 |

With half the ponies (1.5 a day) "a bit of all" has everything useful on Day 5, earns 6,800 on Day 10 and has 65,000 worth on Day 15.

What it says: from Day 3 on **nine bits in ten come out of the pens**, for no minutes at all. Everything else put together is
200 to 700 a day, on purpose about 25 to 60 a minute, so no single game makes the others pointless; the pens make all of them pointless.
Nopony is ever stuck: the first pens are free, wild food is free, gems come from Day 1, and the fine goes on the debt if you can not pay it.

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
