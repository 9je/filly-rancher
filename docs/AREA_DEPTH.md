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

**As built (2026-12-24)**: world/everfree_story.gd (the want, the camp, the hall), everfree_turn.gd (the bridge), everfree_hall.gd (who is in the hall), everfree_after.gd (the counter and the two visits), everfree_list.gd (her list). `scenes/test/everfree_guards_probe.gd -- --out=DIR [--only=want,camp,bridge,hall,offer,splinter,count] [--take] [--sent]` plays all of it with real keys. Where the plan and the game did not agree:
- The three without a tick are not three bunnies: a brown bunny and a hen are on the bog, the third (one ear down) is at the camp. It is asleep between a wolf's paws, so the walk over the caps and the soft walk are two different things to do.
- They followed your hoofprints, so the lanterns come up *behind* you, on the near bank. For the pack to run at you and end up between you and them, it comes from the castle's side, over the bridge. (It lay on the near side and chased you over; Angel stamped and the bridge threw them in the gorge. That is gone: they are guards.)
- The lanterns going out is played, not watched. Their lights sweep the boards. Stand still when one is on you; move in it and a wolf has you by the scruff, back to the start of the bridge. A wolf leaves the line at three points on your way over, a lantern goes up, says something polite, and is out. The lights left go faster, and turn back when you do not expect it. Angel lies flat when a light is near him.
- Anyone you came to the bridge without, the wolves already had. They bring them.
- "Then she counts you": she draws you at the bottom, in your own coat, and ticks it.
- The hall used to be empty again after a reload. They stay now.
- The Mayor's counter stands by the Depot from the morning after until you answer. E is "point to the trees, for 800 bits". Walking away is the other answer; nopony asks you to confirm either.
- Without Fluttershy (sent on the cart) the counter still asks; Angel pulls the splinter, and counts with his bell.
- The pack at the heist is in: flag `wood_pack`, one guard fewer, a hat where he stood.
- Sent Fluttershy: the hall still has everypony else in it, Angel sits in her place, his ears go down at the
  room beside him, and he draws you in himself. Nothing is said and nopony is promised for tomorrow. The two
  later visits run the same way, without her lines.

## 2. The beach: *the empty place*
- **Want.** Sunset says who she is looking for, once: a friend with a moon on her.
- **The turn.** The card with the moon is there, but its cord is not cut, it is untied. Somepony took it off herself.
- **Choice** as built (lay it, or give it to the sea). Showing her the knot is the third way: she stops writing and starts packing.
- **Again.** (a) A low tide at night with a lantern for every card. (b) A bottle with an answer in it.
- **Carried on.** Moondancer is alive in Canterlot. The gala opens with Sunset at your side if you showed her the knot.

**As built (2026-12-24)**: world/beach_story.gd (the want, the cord, the three ways), world/beach_after.gd (the two visits). `scenes/test/beach_after_probe.gd -- --out=DIR --parts=hello,choice,valley,lanterns,bottle [--way=laid|knot|sea] [--sent] [--bad]` plays it with real keys.
- **The want** is in her first scene, over the empty place: it is for her friend, who went to Sunny Acres too; her tag has a moon on it, and she hopes hers never washes up. (Whose the names are is said right before, in so many words, 2026-12-31.)
- **So that the turn can be seen**: every card on the beach now has its cord cut to two short stubs (`bch_tag`), and she says so once ("They always cut the cord."). The one with the moon has all of its cord, with both gold ends on. Until you show it to her, nopony says so.
- **The three ways** are three places to walk to: the empty place, the sea, and she, who stands a little off. The third: she stops writing, the sea takes the last names, and she packs. Its price is the rows: nopony keeps them now, and after the lanterns they go, a row a day.
- **The valley shows it.** Showed her the cord: her cases stand by your mailbox, packed. They stay there if you send her. What she says from her pen the next day is different for each of the three.
- **(a) The lanterns**, two days on, at dusk or night: she stands at the toll box with a light and goes ahead of you. Push each of seven while the water has it afloat; then all of them go, and you see where to. The one with the moon goes the other way, up the river.
- **(b) The answer**, two days after that, by day: the gull in the party hat has a bottle and will only trade it for hats, set on straight. In it: "Reading. Do not visit." and a stamp, Canterlot Library. Laid: she takes the card up and rubs the name out. Knot: she is packed already. Sea: she knew it all along.
- **If you sent her** both visits are there without her: the lanterns are lit and nopony is there, hers is one of the seven, and the answer is left by the card with her name.
- **For the gala** (another branch): flag `beach_knot` = Sunset is at your side when it opens (if she is yours and not sent; var `beach_who` is who it really was). `beach_answer` = she has had the letter. `beach_laid` with `beach_answer` = the card is no longer in its place: she has it.

## 3. Appleloosa: *up full, back empty* (built 2026-12-24)
**What the game already said, and what the plan became because of it**
- The judge can not be on the first day's 4:10: that train is the scooter, the hoof and the chase, and it never stops for anypony. So the first 4:10 brings no judge, and nopony has time to notice. She is on a later day's, and by then Braeburn knows what else is on it.
- The lever therefore comes on a day after the chase, not in the middle of the first visit. That is also why it costs something: you know what you are choosing.
- "Four ponies in the salt bar" must not be ponies you sent (a pony you sent never comes back). They are strangers.
- Braeburn used to ask to come home with you on your next visit. He now asks once the names are read. Whoever took him home (or sent him) before this was built finds the pony with the red mane in his place in every scene, and if he was sent, his name is the last one on the shelf.
- "Dusty shops, or shining": both are the same town with things put up in it. No second town is drawn.

**The first visit**
1. *The want.* Nine blue ribbons for second on the station wall, and a nail. "The judge is on today's 4:10." Three pictures on her card.
2. *Three things to do*, with him walking you from one to the next. Walk past any of them and he gives up on it.
   - **Hats** (aim and strength). The town is short of citizens, so the cacti get hats. From the third one there is wind; you see it in the dust. The last hat in the lost property box is very small. It fits the very small cactus, and a sunny card hangs out of it.
   - **Tumbleweeds** (running). Wanted, for drifting. Run at them so that they go in at the jail door. The big one has done this before. There is a bow in every other one.
   - **The picture** (watching). Your head under the cloth; press when nopony naps, sneezes, yawns or looks round. The plate that comes out is a real picture of what was in front of you, with a ring round whoever spoilt it; the good one hangs in the station from then on. Then a whistle, a long way off, and for one second nopony is smiling.
3. High noon, the 4:10, the slats, the chase: as they were.

**The day of the judge** (the next visit on a later day)
4. The clock says five past four and runs. Braeburn shows you what the freight throws off for the town (the pay), and the old lever at the west end, for a line that goes nowhere. He has tried all week. It is stiff: hold to pull, let go when it kicks, three notches. The train is in sight for the last of it. You may put it back as long as there is time, or stand there.
   - **Left alone:** the pay lands at your hooves. The judge steps down off the last car without a hair out of place, and looks at everything you did (the hats, the jail, the picture; what you skipped she only writes down). She tidies the lost and found into her bag. First prize goes up on the station roof: it is Sunny Acres' sun, and it plays its five notes. Braeburn holds his smile a little too long.
   - **Thrown:** the whole train swings off into the desert, the judge waving on the back of it. The clock goes to eleven past. "Huh. Late."
5. From the next day the town shows it, for good: flags across the street, flowers and the sun; or sand up against the doors, planks on the shops, the weeds loose again, and four strangers at the bar who do not say where they are from and go under the table when the clock strikes.

**The names** (a later day again)
6. Braeburn has kept the cards. He reads the names on them to the whole town under the clock. The ones you sent are among them; nopony looks at you. The last name is the same either way. In the dusty town, somepony at the back says "Here." In the shining one, nopony does, and one of the townsponies packs her case; the number on the sign goes down by one.
7. The prize in the dusty town is a pie tin on a plank: BEST KEPT, with the last word painted out.

**Carried on.** Either way there is a way in by rail: flag `heist_rail` (docs/HEIST.md).

**Small things to find.** The bank (it is mostly hats). The cacti have names. The crate that goes from the store to the bank and back. The prisoners. What the number on the sign counts.

## 4. The Crystal Caves: *the one in the glass*
- **Want.** Maud has lost her sister in there and will not say she is worried. "She's late. It's been a week."
- **The turn.** The one in the glass knows the names of ponies you sent. She does them very well.
- **Choice.** She offers one back. It is not her. Let it out and it stands in a pen, perfect, and never blinks; the valley loses a little color each day it stays. Break the glass, or bring it back.
- **Again.** (a) Marble will play her one game, in the dark, by sound. (b) Your own reflection is no longer late. It is early.
- **Carried on.** What the caves drink, the Factory wants: the crystal can hold what the presses take.

**As built** (2026-12-24; `world/caves_copy.gd`, `world/caves_again.gd`, `scenes/test/caves_glass_probe.gd`). *Want:* when the wall is eaten Maud says it to your face, and a toast says to find Marble. *Turn:* the panes are the ponies you sent, by name, and they never blink. *Choice:* Marble, Maud and Spike walk home; you are alone, and she knocks. The last pony you sent: "You can have me back." E at the glass lets her out. She follows you, stands in the corner of a pen, and leaves a gem every morning; the gray round the pen grows every morning. Lead her back to the glass and it is over. Or buck Spike's crystal at the glass: rock behind it, no more gray gems in the caves, one pink lock in Marble's mane, and a hollow crystal. Or ride out, and she waits. Maud has one line about it the next day. *Again:* (a) two days after Marble is found, her game in the dark: follow the pebbles, walk, three finds; the one in the glass plays too, and hers ring. (b) Two days after that your reflection is early: stand where she stands, five times. At the end she is gray and wears a tag. *Carried on:* the hollow crystal (from the break, or from (b)) stands by your door, then on the shelf under the plan, and at the night presses it holds one pony's color, once.

## 5. Cloudsdale: *the last shift*
- **Want.** Dash has to make tomorrow's rainbow by herself, since everypony else was "promoted".
- **The turn.** The color comes up from below in yellow drums with a sun on them. She has always thought it was paint.
- **Choice.** Pour it and the valley has its rainbow. Tip it out, and there is a gray stripe in the sky, and a letter from the Mayor.
- **Again.** (a) Teach Scootaloo to stand on a cloud. (b) Dash follows a pipe down.
- **Carried on.** Dash's part of the heist is hers already; this is why she does it.

## 6. Canterlot: *the jar* (built 2026-12-24)
- **Want.** Rarity wants to be asked who made the gown. She never is.
- **The turn.** The royal box thanks you, by number, and then asks for one small thing.
- **Choice.** Dab her color on (a purse, presents), or walk out with it under your lampshade (a warm lamp by your house, and nothing else). Moondancer looks at your hat.
- **Again.** Lamps out with Luna; the sitting, and the row it hangs in.
- **Carried on.** Lamps go out at the heist. The lamp by the house is empty when the factory is dead. Sunset sees the coach off if you showed her the knot.
- docs/AREA_CANTERLOT.md has all of it.

## How it gets built
After v0.1.7 is out, one area at a time, the Everfree first, each in its own worktree and merged when it has been played through and looked at. Each is its own update. Before writing: check every point against what is in the game (docs/AREA_*.md, REVEAL.md, HEIST.md). A pony you sent never comes back, on any route.
