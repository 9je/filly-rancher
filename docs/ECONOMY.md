# Economy redesign (OVERHAUL M3) -- DRAFT, to be proven in tools/econ_sim.py before code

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
