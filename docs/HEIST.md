# The heist (the route you get by walking out of the Mayor's office)

Read docs/REVEAL.md first. The owner: "One big heist seems cool but I don't want to sacrifice play time overtime might be better for longevity but I want it to be fun and interesting not just dragged out maybe planning big heist or something".

## The board
The morning after you walk out, something new hangs on the barn wall. A plank board: in the middle a child's drawing of Sunny Acres with the roof off (Spike's), round it six photos on red string. On the shelf under it stands the jar you took. It glows a little.
- A pony who is still here hangs in color, with one drawn card under her: the thing she is good for.
- A pony you sent hangs in gray, face to the wall, and her string is cut. Her card is still there. You do that job another way, alone, and it is harder.
- A done job is stamped with a hoof. The drawing fills in where that job let you see.
- The same moment the pump by Sunny Acres runs backward: some of the color comes out of it (docs/PUMP.md). After the night it is a fountain.
No list, no percent, no words but the names. E on a card starts nothing: it points the trail at her.

## The six jobs (one a day is a good pace; any order; three are enough to go, all six is a better night)
| Card | Pony | The job | What it gives the night |
|---|---|---|---|
| a key | Trixie | Her show is back, and the Mayor sits in the front row. The Great and Powerful Trixie needs a volunteer from the audience. While the Mayor is in the box, you have until the drum roll ends to find the key on her hat, bow and collar, press it in wax, and put it back where it was. | the office door, a short way down |
| a lantern | Derpy | The night mail round, over the roofs: you ride with her and mark every guard you can see from the bag. She drops things. | the guards have mail to read: slower to walk, slower to be sure |
| a cloud | Rainbow Dash | Up the outside of the works at dusk, chimney to chimney. She does not know why you want to look inside. Then she does. | the roof way out |
| a hole | Maud | Dig in from under the depot. Listen to the rock: tap, and she tells you which. Wrong rocks are loud. | a way in that is not the door |
| a cake | Pinkie | The biggest party the factory's guards never asked for. You build it with her; how good it is decides how long they stay. | one empty hall |
| a cello | Octavia | She plays the loud piece while you break the wall behind the applause. Hit it on her beats. | noise costs nothing for one room |

**And the wolves** (docs/AREA_DEPTH.md 1; flag `wood_pack`, set by world/everfree_after.gd after the night count, never if you sold the hall). There is no card for it. On the night there is a howl as you go in, one guard fewer in the pens (two are always left), and a yellow hat where he stood.

**And Luna** (docs/AREA_CANTERLOT.md; flag `gala_dark`). No card either. If you put the palace's lamps out with her, one guard's lantern after another goes out for four seconds in every twenty-one, and he sees nothing till it is lit.

## The night
One place, one go, 15 minutes or more, every job you did is something you use. Presses to dodge, belts to ride, ponies to lead out. Pressed ones cannot be saved.

**The heart of it is the line** (world/night_line.gd, BUILT and tested, not yet in the factory): every pony you let out trots behind you, nose to tail, the way you went. Walk, and each one waits for her moment under a press. Run, and they all run with you, whatever is over their heads. Leave one too far behind and she stands in the dark until you come back. So every door is the same question: take six now, or go back for three more?

**The press room is playable** (world/night_presses.gd; `scenes/test/night_probe.gd -- --how=calm|hasty|run|blunder --n=6`, real keys). You are on the belt, the ponies two and two behind you; tonight the presses fall out of order, each open about four seconds in seven and a half. Careful saves all ten (30 s, 4 runs of 4); sprinting the whole way loses two of six and six of ten. You under a press: thrown back out. A pony who lost you stays there unless you go back; stepping out at the far end (z 63) is how you choose to leave her. Not seen rendered; nothing starts it in the game yet.

The rooms, in order, whichever way the owner picks for playing it (picks page, "night"):
| Room | What you do | What a job gives you there (without it) |
|---|---|---|
| the way in | under the stones | hole (without: the front door, past two guards) |
| coats | find who is still here by the hooks that have no card yet | key opens the pen (without: kick it, loudly) |
| the pens | let them out, a few at a time; the line begins | cake: 0 to 3 parties' worth of guards are out on the lawn |
| presses | cross five of them with the line behind you | lantern: guards are slower, reading their mail |
| jars | the ones who are only color now; you can take one off the shelf, not all | cello: glass may break and nopony hears |
| the vent | up and out, one at a time, while the rest wait | cloud: Dash carries two at a time |

**A second way in: the railway** (flag `heist_rail`, set by Appleloosa's last scene whichever way the lever went: world/apple_station.gd). A stranger who got off it says the back door is on the track; or the judge leaves a one way pass. Nothing reads it yet. The easy place for it is `have()` in world/night_heist.gd: `d["hole"] = d.hole or _story().call("has_flag", "heist_rail")` gives the pens the same quiet start as Maud's hole. Left out on purpose: the first room is drawn as coming up under the stones, so it wants a box car at a loading door instead before that line goes in.

**The night runs end to end** (world/night_heist.gd, 2026-12-22; `scenes/test/heist_night_probe.gd`, run with --fixed-fps 60): at night with three jobs done the board offers "go tonight"; the pens, the slide, the presses, the Mayor at her window, then your barn, where those you brought out sleep from then on. The clock stands still inside the works.

**The pens are playable** (world/night_pens.gd; `scenes/test/pens_probe.gd -- --how=careful|greedy --party=0..3 | --none`): twelve stalls, four ponies at a time to the slide, guards who come in greater number as beds go empty, and a red lamp over whoever the factory wants next: sixteen seconds, then her floor opens. The key opens at once (else three loud kicks), the cello covers a kick, the cake sends guards away, the lantern draws their rounds. A bot with everything done loses about one of twelve; with nothing done it has lost two and freed none after two minutes.

**The morning after is playable** (world/tea_morning.gd; `scenes/test/tea_probe.gd -- --how=good|idle`, with --fixed-fps 60): the Mayor sits at a tea table on your lawn with a cake, and looks about her. Up to six of the ponies you brought home creep out from behind the hedges for a slice. Shoo them, stand in the way, or pour her more tea. A pony she sees stands still: "What a lovely statue." Five statues and she takes one with her, for the hall. A minute and a quarter.

**The chimney is playable** (world/night_vent.gd): in the jar room the presses' steam runs along a pipe as a lump you can see; open the valve just as it arrives and the pony on the grate goes up. Lumps come quicker and sometimes stop to think. Six rude noises (nine with the cello) and the door comes in: whoever is left stays. With Dash's cloud two go at once. You go last. Then everypony comes out of the roof.

**The last night is playable** (world/last_night.gd, last_shift.gd; `scenes/test/last_night_probe.gd -- [--sent=trixie,maudpie] [--slow] [--films]`): any night after the tea. The machine has had nothing, and it hurries. Before each press a friend has something it can not swallow; you set it down so the belt has it under the press when it lands. Mail goes as the belt goes, the rock half as far, the cake half as far again, the cabinet vanishes and comes out behind, the cloud drifts and does not know about belts. Whoever you sent is there as her jar, and it will not have her twice. The Mayor comes down to see to it herself. A beige rainbow; it chokes; then it swallows and does not stop, and you run back out the way you first came in. The house goes in after you, down to its front; then all the color goes home at once, hundreds of tags rain on the lawn, and those it had because of you run past you in a rainbow, once (world/the_fall.gd; docs/ENDING.md). Then the morning, and the names. What stays: the front, the sun lying in the grass, the rainbow, a small beige jar on the doormat, and next morning a letter to the Mayor from a very old customer ("You promised me blue. L.").

**Afterwards: OPEN HOUSE** (world/open_house.gd; `scenes/test/open_house_probe.gd`, 30 s). From the next morning Sunny Acres is what it said it was on Day 1: the bunting is back, no bill, no quota, no Collector, no thuds, and Derpy has the door (unless you sent her). A pony you place gets a real family. Each morning one of them trots up to your mailbox to say hi, and leaves a pot by your door with a flower in her color, up to twelve. The first time, Spike sees it before you do: "One came back." The newest has the yard in town that has stood empty since Day 3. Those the machine had do not come.

**Neighbors** (world/saved_homes.gd; `scenes/test/homes_probe.gd -- [--lots]`, 2026-12-24): from the day after the tea, a house a day. It lies on its back in the grass with ropes on; two of the ponies you got out pull, and you pull when they do (E). It never fails, it only slips. The first of them hangs her Sunny Acres tag over the door, face to the wall. They live there after that. Vars homes_up, home_day.

Not built yet: the coat room as a way in, taking a jar off the shelf, parts played as the crew. None of the nights has been seen rendered.

Then what you do with them ("save"), and who is really in charge ("boss"), are also questions on that page.

## The jobs as built (2026-12-22; world/job_*.gd, each with a scenes/test/*_probe.gd that plays it with real keys)
| Job | When | What you do | Alone |
|---|---|---|---|
| key | dusk | tiptoe behind the Mayor while Trixie has the stage, swap her keys for a carrot | no show to hide behind |
| hole | night | knock on three stones, count the rings, kick when the press lands | one kick more a stone |
| lantern | night, after the hole | hang from Derpy, drop stamps on six guards; their rounds light up on the grass | on hoof, from behind |
| cake | day | drop nine swinging layers on each other; heist_party 0 to 3 is how good a party it was | smaller and faster |
| cello | day, after the cake and her recital | kick bricks on her notes, left and right | the music is behind the wall, so is she |
| cloud | dusk, after the key | sneak a cloud over the roof while the lookout whistles | slower |

**None of hole, lantern, cake, cello, cloud has been seen rendered yet.** They have only been played headless.

## Order of building
1. The board. 2. The six jobs. Both done. 3. Look at all of it rendered. 4. The night (needs the factory place, .worktrees/factory).

**The hollow crystal** (from the caves, flag caves_crystal). It is on the shelf beside the jar. At the presses it holds the first pony one of them comes down on: she stands in front of it with her color, and the crystal is dust. One use, then the flag is gone.
