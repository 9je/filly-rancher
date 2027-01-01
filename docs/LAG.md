# LAG: where the time goes, and how to see it

Measured 2026-12-30 and 31 on the dev PC, mostly with other work running beside it, so read every number as "about": the
same probe twice differs by 10 to 20 %. A frame at 60 pictures a second has 16.7 ms. Unless it says GPU, a number is the
main thread's own time in a headless run with `--as-seen`. Before and after are the same probe.

## Mended

| What | Before | After | Where |
|---|---|---|---|
| First game on a PC, the first look across the valley (GPU, cold) | one picture stood still for 490 to 710 ms, in 3 places of 3 | 0 of 3 | `systems/shader_warmup.gd` `_alone` |
| APPLE.MOV begins at Applejack's pen, first frame | 163 to 227 ms | under 16, three runs of three | `actors/player/visit_scenes.gd` `_cast_ready` |
| Maud and Pinkie's visit begins, first frame | 62 ms | under 16 to 20 | the same |
| Canterlot built for the Gala, longest piece | 68 to 80 ms | 9 to 12 ms | `world/gala_folk.gd`, `world/gala_story.gd` |
| Spike's yard set, one frame | 86 ms | not measured again | `systems/same_paint.gd` |
| A material tinted that has been tinted before | 0.45 ms (a bow 0.92) | 0.05 to 0.1 (0.1 to 0.19) | `systems/same_paint.gd` |
| Every frame by the full pens | 10.7 to 11.9 ms | 9.4 to 10.0 | `systems/unseen.gd` |
| Every frame in town | 8.5 to 9.4 ms | 6.6 to 7.2 | `systems/unseen.gd` |
| Every frame in the meadow | 9.0 to 9.2 ms | 7.3 to 7.8 | `systems/unseen.gd` |
| What E would do, asked each tick; now each third | 8.3 ms a frame | 7.9 | `world/ranch.gd` `offer_every` |
| The Depot opens, the frame it opens in | 16 to 32 ms, middle 21 | 13 to 25, middle 15 | `ui/depot_menu.gd` `at_once` |
| The pony creator, a dragged color let go | 300 to 500 ms | 15 to 26 ms | `ui/creation_screen.gd` `_recolor_cards`, `ui/swatch_grid.gd` `_restyle` |
| The pony creator, `_refresh_swatches`, two or three times a pick | 80 ms | 7 | `ui/swatch_grid.gd` `_restyle` |
| `OpenGround.middles` | 2.4 ms | 1.0, same answers 200 of 200 | `world/open_ground.gd` |
| A canon scene's script, loaded as the scene began | 15 to 30 ms | read as you walk up; not measured again | `encounters/canon_spots.gd` |

What did it, in one line each:
- **The half second.** The loading screen laid out every shader while the 3D picture was off, so it was written but never
  drawn. The tour then draws what `data/std_looks.json` has a mesh for, and that was not all: Winsome Falls was the first
  such thing to come into the lens. Now the tour draws each one that the book does not have. The loading screen draws 272
  looks (251 before); its tour took 7.3 to 8.0 s against 6.8 s before, on a loaded PC.
- **Bodies nobody sees** are posed less often, and are right again in the first picture after a turn or a cut.
- **The Gala's cast** is dressed on workers before the palace is needed.

## How to measure

- **Cold pipelines (needs a screen: through the GPU queue).** `tools/hitch_run.sh cold <tag> <probe> --people --looks`. The
  last line must say `Stood still for a pipeline: 0`. If not, `CAME` under the slow frame lists what was in the lens for the
  first time. Three runs that found it: `passing_film`; `place_hitch --place=gorge`; `valley_probe` with the leaves race.
- **See-through is another look.** `GeometryInstance3D.transparency` above 0 (and a distance fade) makes the card write a new
  pipeline for every shape it is set on, 0.5 to 1 s each on a fresh install, in the middle of play. Thin things out in dots
  instead: `ThinOut.to(meshes, k)` (systems/thin_out.gd); test_thin_out.gd lets nobody else use `.transparency`. Warming the
  see-through looks on the loading screen only moved the wait there (24 to 30 s of loading): tried and taken out, 2027-01-01.
- **What breaks leaves dust.** A mesh that is first drawn in play (a puff's lump, a swarm) has its own shape of vertex: it
  belongs on the loading tour (`shader_warmup.gd`) or in `data/std_looks.json` with the right `corners` (the swarm: 31).
  Cold on 2027-01-01, `Stood still for a pipeline: 0`: Applejack, Rarity, Derpy, Soarin, the duel, the swarm, the
  hurricane, a pen visit, passing ponies.
- **Ordinary frames, worst frames, nodes.** `scenes/test/lag_map.gd` (its head has the command). `--only=` one of `pens`,
  `town`, `meadow`, `gallop`, `save`, `menus`; and `unseen`, `offer`, `depot`, `gala` switch the mended thing on and off.
- **Which function.** `tools/frame_profile.py` around any of them.
- **Laid out is not drawn:** `test/test_warm_shaders.gd` fails if a shader of ours is in neither the book nor the tour.

- **A visit's start.** `scenes/test/visit_ingame.gd` with `--as-seen --hitches=16 --only=seagulls,applemov`.
- **A long life.** `scenes/test/human_days.gd --keep=<file> --as-seen`, once a day, each run going on from the last save.
  `KEPT loaded` and `KEPT saved` print nodes and orphans.

## A long life

One save, days 3 to 10, 2026-12-31: no script error. The ranch grew from 9 ponies to 20. Nodes just after loading: 8,390 to
9,180, no rise from day to day. By evening 11,110 to 13,310 (places built on the way), and gone again with the next load.
Orphans 75 to 128 after loading, 128 to 274 by evening. Each day was a process of its own: many days without quitting were
not tried.

Not the game, though it looks like it:
- Without `--as-seen` a headless run loads and builds in other places than a PC with a screen does. Film starts of 150 to 590
  ms were that, and were never there for a player.
- 15 to 35 ms at a film's start headless is `clear_shot.gd` with no renderer.
- Physics spikes of 70 to 206 ms every 7.5 s in `human_days.gd` are the test player thinking.

## Left, worst first

- A visit's set goes up behind your back in one frame of 40 to 65 ms (`visit_set.gd` `put_up`; headless, where its script
  is read on the spot; with a screen that is read ahead, and it was still 59 and 51 ms on a loaded PC, under 25 on a calmer one).
- The visits' first frames with a screen: 47 and 79 ms on a loaded PC, 36 and under 25 on a calmer one. No body is made in them.
- A game's first tick: 59 to 66 ms where Minuette's begins (GPU), 20 to 23 of it her body loading.
- The casino's race floor 31 ms, the Jackpot sign 43, a gray pony's coat 30, a jump 46: once each, with the profiler on.
- The first tick of the pump 13 ms, the recital 8 to 11, the mail round 7. Only when all stories open on one day.
- Not measured yet: the slumber party and the other big story days; all are in the queue for the night of 2027-01-01.
- `VALLEY_BAKE_STALE ... rnl.res (slower start)`: the valley's bake is older than the valley. **Make it anew before a
  release** with `scenes/test/bake_valley.gd`.
- The graphics card is not the trouble here: 2 to 3 ms a picture on the dev PC. A weak card has not been tried.
