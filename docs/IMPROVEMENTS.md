# Improvements (the Steward's route after the tea)

Read docs/REVEAL.md first. The owner, 2026-12-24: "without getting too gross and violent, we need more destruction and to be truly evil and have more paths that are interesting and fun". This is the dark mirror of docs/HEIST.md: six jobs, any order, at most one a day.

## The easel
The morning after you sat down to tea an easel stands on the lawn by Sunny Acres: "Coming soon!", six watercolors with a flap over each half. On the flap: what is there now. Under it: what will be. Look closer (E), left and right to choose, E to lift, E again and you are doing it, back to leave it. Nothing asks twice: the trail leads there once a day, until you have looked. A day you leave it alone, the sun on top of the easel smiles a little less. That is all that happens.
A place some other story still needs says "wet paint" until that story is done; the lake has to be bought first.
Every job is yours: 40 to 90 seconds, two or three keys, no way to lose, only to do it well. It pays 1,000 to 2,000 bits, takes the color one pony would have (gray_sent + 1; the pump is seen to drink it, docs/PUMP.md), and what it did to the map is saved.

| Job | What you do | What is left | The small thing |
|---|---|---|---|
| ball | drive a crane whose wrecking ball is the smiling sun; it swings as you drive, E drops it | no sheds, no bunny house; the crane | the bunnies sit where their windows were |
| press | one shift at the lever: shadows on a paper screen, press on the beat, mind the staff | a cart of jars, "Fresh today", glowing by the road | the last shadow is small, and waves |
| saw | drive Flim and Flam's Super Speedy Cider Squeezy 6000 (S2) through the trees by the Everfree | stumps, each with a tag | the last one had a swing on it, and a drawing |
| water | pump, and fill bottles to the line | the lake is a hole with a boat in it; a stall sells "Real Sky Water" | something looks out of the last bottle |
| carpet | roll up Dash's bit of rainbow, laid out on the west lawn; stamp the lumps flat | bare grass at her track, a rolled rainbow with a bow on by the road | the lumps run ahead of you |
| stack | crane the rings of a second chimney on top of each other | it stands as crooked as you built it, and smokes in the color of whoever went last | Tumble helps, and signs it |

## Rules
- No pony is seen being hurt. A shadow, a thud, a color, a bow.
- What the Mayor brings keeps its color (improve.gd BRIGHT) while the valley goes gray round it. What you broke does not.
- The Mayor is only ever pleased, or a little sad. Pull the pump's plug and the easel's sun smiles one step less for two days.
- Leaving the route (Spike's sheet in the barn) takes the easel away. What was wrecked stays wrecked. Whoever you still have says nothing about it; when they pass, they stop and look.
- Nothing loses its story: strays.gd, rainbow_run.gd and the lake have a version among the ruins.

## In the story
var imp_from (the day of the tea), imp_day (the last day you did one), imp_looked (the last day you looked); flags imp_seen, imp_ball, imp_press, imp_saw, imp_water, imp_carpet, imp_stack; var imp_stack_x (how crooked), imp_jars, imp_saw_ate, imp_saw_last.

## In the code
world/improvements.gd (the easel, and what is left), world/improve.gd (what every job shares), world/smash.gd (things that fly: one MultiMesh a kind, no physics bodies), world/improve_<job>.gd. Props: tools/blender_props/props_improve.py. Sound: tools/synth/improve_sfx.py. Each is played with real keys by `game/scenes/test/improve_probe.gd -- --job=<job>`.
