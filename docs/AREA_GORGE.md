# Ghastly Gorge (the pet race, run again)

Canon: "May the Best Pet Win!" (S2E7), "Maud Pie" (S4E18), "Rock Solid Friendship" (S7E4), and the wiki's pages on the gorge, the quarray eels and Tank, looked at in the browser on 2026-12-27. Files: `game/world/ghastly_gorge.gd` (the place, the join), `gorge_eel.gd` (one eel), `gorge_race.gd` (the wind, the thorns, the eels, the run), `gorge_story.gd` (who is there, the films, the days after), `game/shaders/gorge_*.gdshader`, `tools/blender_props/props_gorge.py`, `tools/synth/gorge_sfx.py`.

**Where it joins the valley.** The dirt path in the East Field (118, 30) has always run out at the foot of the hill and stopped. There is a cleft there now, slate leaning over it, and a yellow sign with a pony on it at a run and an eel that has noticed. Nothing stood there; no course, story or rail uses it. No toll, no key, no calendar: it is open from the first day, on foot; Rainbow Dash and her race are there from Day 3. Two copies of one S-shaped cleft, as at the Everfree: at its middle, where neither end can be seen, you are moved from the one to the other. No fade, no load; the place goes up a piece at a time while you walk to it.

**The look.** Blue-gray slate in tall flat slabs with near-black sides, an olive floor, a turquoise stream down the middle, yellow-green grass hanging over the rims with autumn trees and black spruce on top, teal mountains with snow where it ends. Holes in the walls. It has the valley's own hour and weather.

**The way through** (320 m, about 26 m deep)
1. The shelf: you come out half way up the wall and look down the whole first reach. A ramp down the left side; or jump.
2. The line, five numbered stakes and a sixth with nothing on it.
3. The wind: it comes up the zigzag in gusts, stronger than you run. A whistle and pale streaks come first, then it. A rock between you and it is all you need.
4. The thorns: as thick as a leg. Two ways through, under and round.
5. The eels: seven holes, both walls. Eyes, dust and a rumble, 1.2 s, then twelve meters of eel. Each keeps its own time, so the reach can be read and run. Caught: the mouth shuts, a beat, and you are spat back to the last stake. It costs seconds and dignity; that one sulks for a round.
6. The slide, and the stone bridge over the gap.
7. The bowl: the finish, one step for one winner, and nothing but sky behind it.

**The game.** Rainbow Dash is running the race again and she is one short. A falcon, a bat, an owl and a butterfly are on the line; Tank is on it too, and has been since yesterday. You run it with the game's own controls. Not a lap race: the course is the opponent.

**The turn and the big scene.** On the slide the wall comes down and Dash's wing is under a rock. You can run on: the line is right there, nopony sees you cross it, and there is no win in it. Or stop and push; Tank gets there and puts his head under it. Then all of the wall comes down, the eels leave their holes, the bridge breaks in the middle, and the mother of them all goes through the gap from wall to wall. You run over her back. Whoever crosses the line with Dash has won, as in the show; it is a step for one, and Tank is on it.

**The crack.** Sunny Acres is so kind as to sponsor it: "a home for every runner-up". Six yellow carriers stand at the finish, in a row by size. The sixth is as big as a pony. From then on there is nothing on the line but the perches and their numbers. Nopony says a word about either. If you sent Rainbow Dash away, there is no race: Tank stands by the stone, pushing it, and there is one blue feather there.

**The secret.** Behind the thorns, one burrow is low enough to walk into. The nest is wound out of thorn wood, ribbons and a good many sunny cards. Three eggs.

**Why you come back.** The run against the clock, once a day for pay (medals at 80, 62 and 52 s; the eels change their time every day); Tank's time is on the board, 4 hours 12. The eggs: one hatches three days after you find them, looks at you, and finds you something shiny every day. The mother sleeps in the gap and is the bridge for good. Maud Pie comes to look at the rocks and has not noticed the eels. Some ponies turn up here and nowhere else in the valley that day.

**State.** Flags gorge_seen, gorge_met, gorge_done, gorge_nest, gorge_hatched; vars gorge_best (tenths), gorge_paid_day, gorge_done_day, gorge_nest_day, gorge_gem_day.

**Budget.** One material for all rock and props (the props' palette), one for the ground, one for water. Walls in MultiMeshes by 40 m squares. No frame over 33 ms, entering or playing. Bakes that would want a rebuild: `data/solid_book.res` (the `gg_*` models), `data/open_ground.bytes` (the mouth, round (126, 30)).

**Look at it.** `scenes/test/gorge_look.gd` (stills and the walk in), `scenes/test/gorge_play.gd` (played with keys), `test/test_gorge.gd`.

## "What eel?" (2026-12-30, `game/world/gorge_maud.gd`)
Canon: "Rock Solid Friendship" (S7E4): Maud mines in the gorge in a tan helmet, finds emerald jasper with an eel's mouth open over her, stands in the mouth and reads, and has seen no eel. Its gallery was looked at on 2026-12-30: green lean-to, kettle, table with a heap of rocks.

When: every other day, by day, from the day after the pet race. Her camp stands by the +x wall at z 180, always.

1. **Talk.** She wants five stones. She walks from one to the next with her eyes on the ground, past the eels' holes at z 184.5, 198.5, 211 and 226.
2. **Shove.** She stoops, two eyes open in the wall: get to her and shove her on before it comes (2.4 s at the first, 1.6 at the last), and get out of its way yourself. Too late, and it has her: she stands in its open mouth, calm. Pull three times.
3. **The fifth** lies at z 246. It is warm. Pick it up, and the mother comes up out of the gap.
4. **Run.** All the way back to the nest in the burrow, the egg on your back, Maud cantering ahead. The small eels keep their time. The mother breaks out of a wall ahead of you four times (z 236, 215, 195, 172; 1.1 s of eyes and grit first). Stones come down where a ring lies. An eel that bites you puts you back the way you came from.
5. "That eel almost ATE us!" "What eel?"

Pay 120 the first time, 60 after that; 10 less for each time she was eaten or you were hit, never under 20. It cannot be lost. The jasper egg stays in the nest. Once Maud is sent, the camp stays and her helmet lies on the table.

Look at it: `scenes/test/gorge_play.gd --from=maud [--late]`.
