# Depth (OVERHAUL M5) -- design notes, written before the code

## Race abilities at level 3 (economy rule 4, moved from M3)
A pony kept three fed nights (level 3) gains her race's knack. Each must be SEEN in the world,
not read on a card.

| Race | Knack | Effect | Seen as |
|---|---|---|---|
| Earth | Green Hoof | Her hunger rises 40% slower; pen-mates' 20% | Little flowers spring up where she grazes |
| Pegasus | Cloud Catcher | One gem in four comes as two | A puff of cloud when the gem pops |
| Unicorn | Spark | Pen-mates' happiness drifts up while she is happy | A soft horn glow, sparkles over the pen |

Implementation notes: race comes from the pony's look (stock ponies: PonyGenerator look.race;
named ponies: their CharacterDef/model). Add `PonyYield.knack(inst) -> StringName` (pure, tested),
then hooks in systems/needs.gd tick (earth), systems/production.gd tick (pegasus), and the pen's
happiness pass (unicorn). Visuals in world/pen.gd.

## Daytime with full pens and no money (owner 2026-12-14)
With the daily Requisition, full pens now mean "deliver the ones who have settled". Still
needed: something to do between deliveries that is not catching. Candidates, picked by M5:
- Favours board jobs that pay in food, not bits (Pip's lost foal, Bramble's errands).
- Wild gem patches in the regions (forage: a reason to explore).
- Pony shows: enter a levelled pony for a ribbon and a bit purse once a day.
