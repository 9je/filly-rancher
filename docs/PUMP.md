# The pump (what makes the valley gray)

The owner, 2026-12-24: "why is us getting rid of ponies making the town gray doesnt make sense unless its that machine sucking stuff but we were unable to interact with the machine."

So there is one machine, outside, and you can touch it. A tall yellow sun with a smile, three pipes in the lawn and a glass tank on its head, in the gap between Sunny Acres' north wall and the cottage with the order board. A pony goes in at the front; her jar comes out of a hatch in the wall, down a rail, and is poured in. It swallows, and the color of the grass runs over the ground into its pipes. The gray lies round it, and its tank is as full as the valley is gray. The Mayor says one line, once: "It takes one to prime the pump." Nothing else explains it.

## What stands there
| When | What you see | E |
|---|---|---|
| Day 6, or Day 7 if Day 6 has something new (never the third new thing of a day) | three pipes in the lawn, and its face still in the crate, looking out | drop a pebble: a long way down, and then somepony swallows |
| two days later, or once you have chosen a route | the whole pump, dry, polite. White daisies by its foot | crank it: it coughs, and one daisy goes gray. Pull the plug: one drop. Listen |
| you sat down to tea, and one has gone in | it runs | crank it, pull the plug, listen |
| you walked out | dry, or as full as it was; every job of Spike's makes it run backward | it burps; pull the plug if there is something in it |
| after the last night | a fountain, six colors, lid on the grass | make a wish: one of the ponies who are gone, only her color, goes once round you |

The red wheel on the pipes behind Sunny Acres turns too (E). It turns itself back.

## Rules
- The first pony after the tea is a scene (13 s), wherever you are. Every one after that is under 3 s if you are within 48 m, and only a gulp and a higher tank if not. A job for the Mayor is the same, without a jar.
- The crank: color comes up the left pipe or the right one; press that way as it arrives. 12 s, once a day, 100 to 400 bits, less 100 for every plug you have pulled, never under 50. It takes a little color more (six times at the most).
- The plug: three tugs. Over half of the color is back until the morning. No bits, and no cranking that day; the sun on the Mayor's easel smiles less for two days. In the morning it is mended: a sign ("Please don't."), then a lid with a bow as well, then a guard as well, asleep on a pillow. Tug while he breathes in.
- Neither makes money out of the other: a pulled plug pays nothing and costs that day's crank and 100 bits of every one after it.
- The pumped color that is only from the caves (caves_copy.gd) keeps her pen as its middle.

## In the story
var pump_day (it came), pump_level, pump_sent and pump_jobs (what has been shown), pump_colors (the last eight in it), pump_jars, pump_crank_day, pump_extra, pump_jam_day, pump_jams, pump_dry_day, pump_dry_n; flag pump_primed.

## In the code
world/pump.gd, world/pump_gobs.gd (every drop is one draw), shaders/pump_fill.gdshader, shaders/color_run.gdshader. How full: gray_valley.gd `drunk()`. Props: tools/blender_props/props_pump.py. Sound: tools/synth/pump_sfx.py. Played with real keys by `game/scenes/test/pump_probe.gd`; tests: test/test_pump.gd. Its place is on the map of open ground by hand (open_ground.gd `PUMP`): move both.
