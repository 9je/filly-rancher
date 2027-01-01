# The Crystal Caves (opened by a story, Day 5)

Pattern: docs/AREA_EVERFREE.md. Look: docs/AREA_STYLE.md. Target 15 to 25 min. Measured (scenes/test/caves_follow.gd, 2026-12-23): a bot on the real controls that knows every answer needs about 4 min from the ranch to Marble, 46 s of it behind Spike and about 75 s of it scenes. No person has been timed.

**How you get in.** From Day 5 Spike runs up to you with his mouth full and leads you to the foot of the north-east mountain. Maud is staring at a wall of crystal in an old mine mouth. "My sister went in for a rock." "That was Tuesday." Spike eats the wall. The mine tunnel is the same join as the root tunnel: two copies, no fade.

**The rule: light goes where you look.** Everything down here is gray until light touches it. Lean on a cut gem (hold E) and its beam follows your eyes. Whatever it lands on wakes: color runs out over the rock, a gate folds back, the next gem lights. A thing once lit stays lit, so nothing can be undone and nothing can get stuck.

**The way through** (one light, handed from room to room; the idea turns in each)
1. *The Old Workings.* Timbers, rails, roots, valley rock; a hole with the sun in it. Two gems, one gate. A tall mirror in the wall: you.
2. *The Split.* A gorge with no bridge. Crystal grows under a beam: the light is the bridge. The second gap has a spire in the way, so the light, and you, go by way of a mirror. Somepony runs beside you in it.
3. *The Looking Room.* Half the room is glass, and she is on the other side. In there is a gem that is not in here: here there is only a stump, cut clean, by a Sunny Acres crate. The light goes in through the glass. You lean on nothing; she leans on the gem.
4. *The Heart.* All of it gray and huge, roots over the floor. Three gems round the walls, each wakes a third. Then all of it. **(the view)**
5. *The one in the glass.* She is in the pillars now, and she puts on faces: Marble, ponies you sent away (strangers if none), then you. Catch each with the light.
6. Marble, in the last little geode, in the dark, with nine pebbles in a row. "Mm-hmm."

**What says so** (owner 2026-12-24: the puzzles are cool, "just slightly jank"; the Heart did not read: "I thought you shine it at door like others"). The steps and their order are as they were. The gem that has the light breathes until she has hold of it; what it wants breathes, more as the beam comes near, louder after 40 s. A shut gate the light rests on knocks its blades together and a spark runs off to what is still gray. After the third gem the great crystal breathes and rings by itself. Five dull marks stand over the last gate, one a pane. In the panes there is one pony at a time, in a dark room of her own behind the glass: the first time a spark runs to her and she taps on it; when she dodges, a spark of her color goes from the one pane to the next, which flares and rings. Two toasts, once a game (var caves_told).

**The reflections** are her own body turned over at the glass, bone for bone in the same frame (caves_story.gd _turned, _pose).

**The story point.** The Pies are gray. In the big crystal behind them they are not. Nopony explains it. Maud looks for a while. "That's an old one." Spike bites one, stops chewing, puts it down. "I'm full." Something was drinking color long before Sunny Acres, and somepony from there has been down with a saw. If you sent Maud away, she is not at the mouth, and she is in the glass.

**After.** Marble Pie is found nowhere else: she comes out and keeps near the mine mouth. Each dawn a few gems in the caves are gray again; light them for gems. She is still in the Looking Room, and she is a little nearer the glass every day.

**How you get out.** Nothing shuts behind you: the tunnel is open both ways the whole time, and what is lit stays lit (caves_step), so walk out, sleep, save, come back, and the light is where you left it. A fall in the Split puts you back on the last firm ground. When Marble is found the old mine cart by her nook says "ride out", and the one in the first room "ride in", straight to the heart.

**When it waits.** It does not begin at night, while another story is leading you (_story_lead), or on Days 5 and 6 while the Everfree is still open. Nothing of the valley's begins while you are inside (scene_free), and it does not rain in there.

**Sound.** All made here (tools/synth/caves_sfx.py), nothing downloaded. Its own zone, ZONE_CAVES: a low bed of drips and far glass, no birds, no valley music. Every waking is one of five notes of one scale, so a chain of them is a tune; growing bridges climb; the heart runs the whole scale up into one chord, and only then does the night tune come in. It stops when you find Marble. She says "Mm-hmm." and that is all.

**The same world** (docs/AREA_STYLE.md). The toon light and shared palette, the valley's rock, roots and ferns in the first room, gray crystal round the mine mouth outside. Ponies are never grayed by the cave: only rock and gems are.

**How it is built.** world/crystal_caves.gd the place; world/cave_light.gd the gems, beams, bridges and what wakes; world/caves_story.gd who and when. Models tools/blender_props/props_caves.py. State: flags caves_met, caves_found; vars caves_step (how much is lit), caves_gems, caves_day.

**The one in the glass, after** (docs/AREA_DEPTH.md 4). caves_copy.gd: she offers you the last pony you sent; let her out, send her back or break the glass (var caves_copy). caves_again.gd: Marble's game in the dark (flag caves_dark) and the reflection that is early (flag caves_early). With the glass broken nothing in the caves goes gray again. `caves_crystal`: you have the hollow crystal (docs/HEIST.md).

**The long way down: why you go back** (2026-12-29, `world/caves_run.gd`). "A Canterlot Wedding - Part 2": a mine cart, rails round and round the inside of one enormous hole, and at the bottom a gap with the track gone. From the day after Marble is found a second cart stands in the first room.
- One film from end to end, two minutes; hold Esc and you are back beside it. Twice round the hole on rails, sleepers missing (lean, jump). Then the rails stop, and it is a trough of crystal: lean and the cart climbs the side, and comes down by its own weight. Gems on the good line, crystals off it, timber across the bottom to jump, a gap at the end. A hit costs speed and a few gems. Nowhere to fall out of.
- **She** is in the next cart: the one from the glass, and she rides your own last best run, exactly. With the glass broken it is an empty cart with a light in it. Maud rides behind you if you still have her, and says "Whee."
- A different kind of day each day you come: **race**; **dark** (every light out, she stays just ahead with a lamp); **cheat** (she knocks the roof down in front of you and what she passes goes gray); **falling** (the mountain is coming down behind you).
- A bit for every three gems, 90 at most, and 30 for beating her, once a day; a fifth of it after that. Best time kept. State: caves_run_n, _day, _paid, _best, _gems, _line, _line_t, _kind.

**Give it a push** (2026-12-30, `world/caves_roll.gd`). "Maud Pie": the boulder that comes down after Pinkie, and Maud, who stops it. From the second day after Marble is found, unless something else is on, a boulder stands at the far end: E, "give it a push". It goes the wrong way. You run before it through every room to the first; it slows where the way is wide and does not where it is not. Under it you are flat, and spring up again. Its shadow falls over you and runs on before you, pebbles hop, crystals by the way break, its dust overtakes you. Down the long room (z 128 to 109) the lens goes before you and looks back at it; forward stays along the way, and it comes up to 4.6 m there and drops back before the lens does.
- Maud holds up a hoof. "It's a geode." It comes in two. If you sent her, it stops by itself in front of the pebble she left, and stays shut.
- Days: **one**; **two** (a small one in a hurry comes after it); **low** (the lights go out ahead of it). 55 bits for keeping ahead, 20 if it had you. State caves_roll_n, _day, _best, _paid.

**Somepony is still down here** (2027-01-01, `world/caves_eyes.gd`). "A Canterlot Wedding - Part 2": three bridesmaids with green eyes, and the bouquet that gets rid of them. A hole among fat crystals on the left where the Split opens, at (-6.9, 42.2), with a bouquet on a stone before it. Three pairs of eyes open in it one after another as you come, and look at you. E, "throw the bouquet": they go wide, go round after it, and all go for it; one is glad; it comes back out. "Again!" No pay, nothing kept. Models `cv_den`, `cv_eyes`, `cv_bouquet` (`props_areas.py`). Look at it: `scenes/test/areas_far.gd --what=eyes`.

**The last little room** (2027-01-01, `crystal_caves.gd` `_geode`): the roof of the nook is the inside of a geode, amethyst pointing in, and its crystals are violet and pink where they were gray. Nothing hangs under 2.7 m.
