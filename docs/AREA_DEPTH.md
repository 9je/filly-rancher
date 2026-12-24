# More story in every area (owner, 2026-12-24)

"Deep everfree had no real story it needs depth all other areas need more depth."

## Why they read thin
Each area has a rule, a row of set pieces and one scene at the end that carries the whole story. Until that scene nopony has told you what you are there for, and after it there is no reason to come back.

## What every area gets
1. **A want, said to your face in the first minute.** Somepony, in person, one or two lines. No guessing what the visit is for.
2. **A turn in the middle** that changes what you thought the place was. Played, not told.
3. **Somepony changes** because of what happened, and you can hear it in what they say the next day.
4. **One choice with a price**, made by doing something, not on a menu. It is remembered, and it shows in the area and in the valley.
5. **Two more visits** on later days, each with a new scene and something new to do. Not chores.
6. **One thing carried on** into another area or the heist board (docs/HEIST.md), so the areas are one story.
The dark part stays shown and never said (Sunny Acres' cheerful things turning up where they should not).

## 1. The deep Everfree: *the ones who guard* (first)
- **Want.** Angel has her list: every animal in the valley, drawn very small, each with a tick. Three have none. He puts his paw on those three. They stay on screen as three small drawings.
- **On the way.** Her camp: tea still warm, a pair of nail scissors, a heap of sunny tags cut in half. A wolf heap by the fire has a bandage on. The second kit is asleep between the paws of another.
- **The turn: the bridge.** The pack comes at you, you run, they are faster than you thought. They go straight past. At the far end of the gorge there are lanterns and a loud, friendly voice: "Come out, come out! We have soup!" Sunny Acres followed your hoofprints in. The wolves stand across the bridge with their backs to you. The lanterns go out one at a time. A yellow hat comes down on the wind. The wolves were never hunting you: they carry strangers out by the scruff, and she taught them that.
- **The hall.** As it is, but she has the list: three ticks, and then she counts you.
- **The choice.** Next day the Mayor asks, over the Depot counter, whether you have seen any animals, and puts 800 bits down. Take them, and the next time the hall is empty and swept, with a row of bells on the floor, and Fluttershy never mentions it. Leave them, and the hall fills up.
- **Again.** (a) A splinter: hold a wolf still with your eyes on it while she pulls. (b) The night count with her: there is one too many, and it is wearing ears it made itself: a foal who ran from the cart.
- **Carried on.** The pack comes to the heist if the hall is still full.

## 2. The beach: *the empty place*
- **Want.** Sunset says who she is looking for, once: a friend with a moon on her.
- **The turn.** The card with the moon is there, but its cord is not cut, it is untied. Somepony took it off herself.
- **Choice** as built (lay it, or give it to the sea). Showing her the knot is the third way: she stops writing and starts packing.
- **Again.** (a) A low tide at night with a lantern for every card. (b) A bottle with an answer in it.
- **Carried on.** Moondancer is alive in Canterlot. The gala opens with Sunset at your side if you showed her the knot.

**As built (2026-12-24)**: world/beach_story.gd (the want, the cord, the three ways), world/beach_after.gd (the two visits). `scenes/test/beach_after_probe.gd -- --out=DIR --parts=hello,choice,valley,lanterns,bottle [--way=laid|knot|sea] [--sent] [--bad]` plays it with real keys.
- **The want** is in her first scene, over the empty place: it is for her friend, who has a moon on her, and she hopes hers never washes up.
- **So that the turn can be seen**: every card on the beach now has its cord cut to two short stubs (`bch_tag`), and she says so once ("They always cut the cord."). The one with the moon has all of its cord, with both gold ends on. Until you show it to her, nopony says so.
- **The three ways** are three places to walk to: the empty place, the sea, and she, who stands a little off. The third: she stops writing, the sea takes the last names, and she packs. Its price is the rows: nopony keeps them now, and after the lanterns they go, a row a day.
- **The valley shows it.** Showed her the cord: her cases stand by your mailbox, packed. They stay there if you send her. What she says from her pen the next day is different for each of the three.
- **(a) The lanterns**, two days on, at dusk or night: she stands at the toll box with a light and goes ahead of you. Push each of seven while the water has it afloat; then all of them go, and you see where to. The one with the moon goes the other way, up the river.
- **(b) The answer**, two days after that, by day: the gull in the party hat has a bottle and will only trade it for hats, set on straight. In it: "Reading. Do not visit." and a stamp, Canterlot Library. Laid: she takes the card up and rubs the name out. Knot: she is packed already. Sea: she knew it all along.
- **If you sent her** both visits are there without her: the lanterns are lit and nopony is there, hers is one of the seven, and the answer is left by the card with her name.
- **For the gala** (another branch): flag `beach_knot` = Sunset is at your side when it opens (if she is yours and not sent; var `beach_who` is who it really was). `beach_answer` = she has had the letter. `beach_laid` with `beach_answer` = the card is no longer in its place: she has it.

## 3. Appleloosa: *up full, back empty*
- **Want.** Braeburn wants his town to win Best Kept Station. The judge is coming on the 4:10.
- **The turn** as built (the hoof between the slats).
- **Choice.** The points lever. Leave it, and the freight pays the town and the town shines. Throw it at 4:09, and the train goes somewhere else: no pay, dust, empty shops, and four ponies in the salt bar who do not say where they are from.
- **Again.** (a) The judge arrives; the prize is a smiling sun. (b) Braeburn reads out the names from the shelf, to the whole town.
- **Carried on.** The railway into Sunny Acres is a way in for the heist.

## 4. The Crystal Caves: *the one in the glass*
- **Want.** Maud has lost her sister in there and will not say she is worried. "She's late. It's been a week."
- **The turn.** The one in the glass knows the names of ponies you sent. She does them very well.
- **Choice.** She offers one back. It is not her. Let it out and it stands in a pen, perfect, and never blinks; the valley loses a little color each day it stays. Break the glass, or bring it back.
- **Again.** (a) Marble will play her one game, in the dark, by sound. (b) Your own reflection is no longer late. It is early.
- **Carried on.** What the caves drink, the Factory wants: the crystal can hold what the presses take.

## 5. Cloudsdale: *the last shift*
- **Want.** Dash has to make tomorrow's rainbow by herself, since everypony else was "promoted".
- **The turn.** The color comes up from below in yellow drums with a sun on them. She has always thought it was paint.
- **Choice.** Pour it and the valley has its rainbow. Tip it out, and there is a gray stripe in the sky, and a letter from the Mayor.
- **Again.** (a) Teach Scootaloo to stand on a cloud. (b) Dash follows a pipe down.
- **Carried on.** Dash's part of the heist is hers already; this is why she does it.

## How it gets built
After v0.1.7 is out, one area at a time, the Everfree first, each in its own worktree and merged when it has been played through and looked at. Each is its own update. Before writing: check every point against what is in the game (docs/AREA_*.md, REVEAL.md, HEIST.md). A pony you sent never comes back, on any route.
