# The grand reveal: Sunny Acres is the Rainbow Factory (owner's picks, 2026-12-22)

The owner's words are in DECISIONS.md ("The owner's calls on the review page"). This is the plan built from them. The old factory level is not reused as it was ("terrible stuff", docs/playtest-2026-11-10.md items 7 to 26: read those before building anything here).

## What is true
- Sunny Acres Homes is the front of the Rainbow Factory. No pony ever got a family.
- Mayor Mare runs it. Celestia and Luna may be above her: leave one door open for that, decide later.
- Rainbow Dash is innocent. She finds the ponies in the rainbow with you (from Day 10, world/rainbow_run.gd).
- The machine is the music video's: great crushing presses, belts, vats of color. Cartoon horror, in full, with blood. It is the one place where the show's look meets something that is not cute.
- A pony you sent is dead. Nothing brings her back, on any route.

## Three ways in, by what you did
| You | How you find out | When |
|---|---|---|
| sent a lot (the Steward's Ledger is full) | INVITED. The Mayor sends a gold ticket: guest of honor, a parade, a tour. She is proud of you. She hands you the lever. | when the count is reached, not before Day 8 |
| sent a few | FOLLOWED. The cart leaves behind Sunny Acres at night with a pony you know. You follow it in. | from Day 9, after a send-off |
| kept or hid them, or dug into the clues | BROKE IN. The mail slot, the cord in Spike, the painted house, the rainbow: each clue is a way to the back wall. Enough of them and it opens. | as early as Day 8 |
The same place, the same machine, a different first sight of it. Each one ends on the same picture: a pony you know goes in, and a jar comes out.

## The choice is what you do next, not a button
- **Pull the lever / take the bits**: the Steward's route.
- **Walk out, or grab a pony and run**: the heist route.

## The Steward's route: filthy rich while the valley goes gray
- Every pony sent pays many times more, and primes the pump by Sunny Acres (docs/PUMP.md), which drinks the valley's color from there outward, smoothly, never in patches. The richer you are, the grayer it is. The world is the score.
- What the bits buy is loud and golden on gray ground.
- Runaways: some ponies know. Hunting is the catching games turned inside out: she hides, she begs, she uses the tricks you taught her. Only if it can be done well (the owner's own doubt).
- The end: nothing left to send but Spike, then you.

## The heist route: plan it over days, then do it once
- **A board in your barn.** Each day adds one real piece, and each piece is play, not a wait: scout the roof with Dash, copy a key at Trixie's cabinet show, learn the guards' round in Derpy's mail round, dig in with Maud, Pinkie's distraction, Octavia's concert to cover the noise. The pieces are the ponies you kept.
- Who you have decides what plan you can make. More friends, more ways; every one you sent is a hole in it.
- **The night**: one long level (15 minutes or more) that uses every piece. Presses to dodge, belts, ponies to lead out. Those already pressed cannot be saved.
- The end: the machine eats itself, and all the color goes back into the sky at once.

## Order of building
1. The place: outside (what is behind Sunny Acres' back wall), the hall of presses, the belt, the jar room, the Mayor's office. Built good enough for a screenshot before any play goes in.
   BUILT 2026-12-22 (world/rainbow_factory.gd; ranch.rainbow_factory().enter() / leave(); pictures and a film: scenes/test/factory_place_probe.gd). In order: the sunny hallway that is only a front, the coat room, a balcony over the hall of presses, the jar room, the stairs, the Mayor's office over it all. What is left for it: what Sunny Acres' back wall looks like from outside, and its own sounds.
   Its own sounds (world/factory_sound.gd, tools/synth/factory_sfx.py) and the back wall in the valley (world/sunny_back.gd) followed the same day.
2. First sight, three ways (invited, followed, broke in).
   FOLLOWED BUILT 2026-12-22 (world/first_sight.gd; probe scenes/test/first_sight_probe.gd).
   INVITED and BROKE IN BUILT 2026-12-22 (world/sight_invited.gd, world/sight_broke_in.gd with sight_chute.gd; probe scenes/test/sight_ways_probe.gd). Which one a save gets is one function, world/sight_ways.gd: 8 or more sent is INVITED from Day 8; four things found out is BROKE IN from Day 8 (having sent two or fewer counts for two of them); anypony else FOLLOWS from Day 9, and from Day 11 even with nopony sent. Left: voices.
3. The valley going gray (shader, one dial), and the Steward's pay.
   BUILT 2026-12-22 (world/gray_valley.gd; probe scenes/test/gray_probe.gd). 
   WHAT DRINKS IT BUILT 2026-12-24 (world/pump.gd; probe pump_probe.gd; docs/PUMP.md): the pump, which you can crank or unplug.
   WHAT THE BITS BUY BUILT 2026-12-23 (world/gold_ranch.gd; probe gold_probe.gd): the Mayor's bucket of gold paint; eight things, 250 to 6,000 bits each, the last two a statue of you and a sun. Gold never goes gray.
   THE RUNAWAYS BUILT 2026-12-23 (world/runaway.gd; probe runaway_probe.gd --how=creep|chase --end=send|free): from three sent, every other night, one of your named ponies gets out; you follow her color over the gray grass. Send her up for 1,200 more, or walk away and a little of the color comes back.
   THE END BUILT 2026-12-23 (world/last_one.gd; probe last_one_probe.gd [--films] [--turn-back]): eight sent and nopony left, Spike is on the step with a tag on. Next morning the door is open for you. Somepony new comes up the road. Not saved: Continue is that morning, the door still open.
   MADE LARGE 2026-12-25 (world/more_acres.gd; probe ending_probe.gd): your house goes, Sunny Acres stands everywhere, then somepony new, The End, the names. Or stand by the Mayor at the open door: "after you", and you have her place. The whole of it: docs/ENDING.md.
4. The board, and two heist pieces that work end to end (docs/HEIST.md).
   THE BOARD BUILT 2026-12-22 (world/heist_board.gd; probe scenes/test/heist_probe.gd). Left: the six jobs.
5. The night.

## Length (owner, 2026-12-22: "I want to try and get more time out of this game right now we can beat it in an hour or less (before rework) and it made me sad")
A day is 20 minutes, about 11 of them daylight. Day 7 starts after about 1 h 10 (sleeping every dusk) to 2 h (never sleeping). So the reveal is the MIDDLE of the game, not the end: Act One and Two up to it, then as long again on the route you chose. Target: 2 hours to the reveal, 3 hours or more after it. More places, each with a story and its own ponies, come before the reveal and pace it; no filler days.

## Walked end to end (2026-12-22)
`game/scenes/test/first_sight_walk.gd -- --end=out|sit` goes through the whole visit with the real keys, without a picture: about 80 s, of which some 25 s are walked (running all the way; a player who looks around takes longer) and 55 to 60 s shown. Both ends work. It found and fixed: "go out" offered all over the valley after the visit; an empty space under the office stairs you ran into (now a wall, NOT YET SEEN rendered); the chair hard to get near enough to.

### Tumble's tag (Steward's route, 2026-12-23)
From gray_sent 3 she says something each morning about the quiet; from 6 (or empty pens) she waits on your step in her
own home tag. E = "fix her bow" (short film: "I got picked! A home! A real one!" / "I'll come back! I'll be the first!"),
then she trots to Sunny Acres and turns to wave twice. "take the tag off" on the way keeps her two more mornings.
In she goes: gray_sent +2, 1500 bits, flag tumble_gone. Spike's last walk waits for that.
