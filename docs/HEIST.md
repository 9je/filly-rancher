# The heist (the route you get by walking out of the Mayor's office)

Read docs/REVEAL.md first. The owner: "One big heist seems cool but I don't want to sacrifice play time overtime might be better for longevity but I want it to be fun and interesting not just dragged out maybe planning big heist or something".

## The board
The morning after you walk out, something new hangs on the barn wall. A plank board: in the middle a child's drawing of Sunny Acres with the roof off (Spike's), round it six photos on red string. On the shelf under it stands the jar you took. It glows a little.
- A pony who is still here hangs in color, with one drawn card under her: the thing she is good for.
- A pony you sent hangs in gray, face to the wall, and her string is cut. Her card is still there. You do that job another way, alone, and it is harder.
- A done job is stamped with a hoof. The drawing fills in where that job let you see.
No list, no percent, no words but the names. E on a card starts nothing: it points the trail at her.

## The six jobs (one a day is a good pace; any order; three are enough to go, all six is a better night)
| Card | Pony | The job | What it gives the night |
|---|---|---|---|
| a key | Trixie | Her show is back, and the Mayor sits in the front row. The Great and Powerful Trixie needs a volunteer from the audience. While the Mayor is in the box, you have until the drum roll ends to find the key on her hat, bow and collar, press it in wax, and put it back where it was. | the office door, a short way down |
| a lantern | Derpy | The night mail round, over the roofs: you ride with her and mark every guard you can see from the bag. She drops things. | the guards' rounds are drawn on the floor of the night |
| a cloud | Rainbow Dash | Up the outside of the works at dusk, chimney to chimney. She does not know why you want to look inside. Then she does. | the roof way out |
| a hole | Maud | Dig in from under the depot. Listen to the rock: tap, and she tells you which. Wrong rocks are loud. | a way in that is not the door |
| a cake | Pinkie | The biggest party the factory's guards never asked for. You build it with her; how good it is decides how long they stay. | one empty hall |
| a cello | Octavia | She plays the loud piece while you break the wall behind the applause. Hit it on her beats. | noise costs nothing for one room |

## The night
One place, one go, 15 minutes or more, every job you did is something you use. Presses to dodge, belts to ride, ponies to lead out. Pressed ones cannot be saved.

## Order of building
1. The board (world/heist_board.gd) and what is on it.
2. Trixie's key: BUILT (world/job_key.gd, played in the front rows, not in the box). 3. Maud's hole: BUILT, not yet seen rendered (world/job_hole.gd). 4. The others. 5. The night.
