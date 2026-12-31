# The places between the places

Owner, 2026-12-27: "it feels bigger and better", "a bit boring", "clear references to iconic scenes are the best". Eleven places (eight on 2026-12-27, three more on 2026-12-30, where the sums of `scenes/test/valley_sums.gd` found the emptiest ground one can walk to) where a walk used to pass nothing for up to 13 seconds. Nothing in them comes to you. Every wiki page and gallery was looked at on mlp.fandom.com before anything was built; what the pictures show is written at the top of each file.

Code: `game/world/valley_places.gd` (which is near, what E does, what is paid) and one `place_*.gd` each. Models: `tools/blender_props/props_valley.py`, all `vp_*`. Tests: `game/test/test_valley_places.gd`. Films: `game/scenes/test/valley_probe.gd`.

| Place | Where (x, z) | Episode | What you can do |
|---|---|---|---|
| Steven Magnet's bend | the river, (1.5, 53.5), seen from the bridge and both banks | Friendship is Magic, part 2 | Ask what's wrong: he wails and falls over. Give him some of your tail: half his mustache is your color from then on, and his back is a new crossing at z 57. Say hello by night. |
| The Running of the Leaves | South Orchard, from the line (-69, 87) round by (-100, 74) and home along the ridge to (-80, 71) | Fall Weather Friends | Take a number (it is on your flanks) and run: 3, 2, 1. The leaves only come down if you gallop past. 8.0 s to beat: 20 bits a day for coming in, 25 more for beating it. Those you have caught run with you. Turn the arrow the right way first. |
| The temple | past the orchard, (-115, 109.5) | Read It and Weep | Take the statue and be out of the mouth in 5 s. 40 bits a day. Too slow, and it lets you out with nothing. |
| The last pond of winter | behind the Night Meadow, (58.5, -128) | Winter Wrap Up | Skate. No brakes. A figure eight pays 25 bits, once a day. Snow on the slope behind, and Rarity's heap of nests. |
| A table for two | (0, -119.5) | Hearts and Hooves Day | Drink, and love the first thing you see: to it, twice round it, and cheek to stone. Walk away and it is over. |
| Rainbow Dash's house | clouds from (100, 5), up to her lawn | Sonic Rainboom; Cloudominium | Bounce up, read her mail, taste the rainbow, hop off. |
| The hill | behind the station, boards from (-55, -57) to (-68, -89) | Owl's Well That Ends Well | Look through the telescope. By night: meteors, and a wish. |
| Tom | (109, -75) | The Return of Harmony, part 2 | Say hello. |
| Winsome Falls | where the river leaves the valley, southeast: board at (122, 80), bank at (126, 79) | Sleepless in Ponyville | Three rainbow falls down the hill, seen from right across the meadow. Wash: for 90 s you leave Rainbow Dash's trail wherever you gallop. |
| Rambling Rock Ridge | northwest, past the station's hill, (-106, -107) | A Dog and Pony Show | A gem looks out of the ground. Dig, and a paw takes it. Follow the hump of earth to the hole where it stops and dig again, three times; then whine. 25 bits a day. |
| Moving day | by the river south of the Strip, (-8, 102) | Feeling Pinkie Keen | Five frogs have got off Fluttershy's cart. Walk up to one and it rides on your back; run and it hops off. The sixth falls on you. Put them in the cart: 20 bits a day. |

The first E at each pays 30 bits ("Place 3 of 11"); the last pays 200. They are not among the secrets.

## The race

Rainbow Dash is 11, with a rope round her wings; Applejack is 8; Twilight is 42. Two thirds of the way home Rainbow's rope "slips" and she flies. Applejack has her by the tail; they come in together, last. Twilight runs as her book says. **If the arrow is still wrong, Applejack goes the wrong way, and then nopony holds Rainbow Dash.** Only ponies you have caught, and not sent. Where a number lies on a flank: `world/flank_number.gd`, made ahead by `scenes/test/bake_numbers.gd`.

## Moved

- Three trees of the west bank, from (-2.4, 52.1), (-2.7, 55.1) and (-2.5, 58.3) to (-6.4, 66.6), (-6.2, 71.4) and (-2.2, 68.6) (`rnl_world.gd` REPLANTED): they hid Steven.
- Steven himself, 7 m down the river: a house stood at his back.
- The run's start, from the carrots at its west end to its east end. The new last leg is the top of the ridge, which no pony's game could use.

- A fourth tree, from (-1.87, 48.69) to (-6.3, 76.4): from the path at (-6, 45) its crown was right before his face.

## Under it

- The board at the falls says who makes the color.
- The red wagon at the ridge has shafts and a collar on it now, a pony's size. The dogs are hiring. The last one was loud.
- Once Fluttershy is sent, the frogs do not run about any more. They sit round her cart and wait.
- The board at the run: those you sent are "withdrawn". The others are "running late".
- Under the statue it says who it was made for.
- One of the two glasses is always empty already.
- Once Rainbow Dash is sent, her house is to let.
- Most stars fall. One goes up, from Sunny Acres.
- Steven sees what goes over the bridge at night.

## Captions (no voices were made)

- **Steven Magnet:** "Half my beloved mustache! GONE!" / "I simply CANNOT be seen like this!" / "My mustache! How WONDERFUL!" / "Well? How do I look?" / "It brings out my eyes." / "Cross as often as you like, darling." / night: "The carts go over so quietly at night." / "Everypony in them is asleep." / "I always wave. They never do."
- **You:** "First! Out of one." (Second, Third, Fourth; two, three, four) / "There. Somepony turned it." / "It clicked. Why did it click?" / "It said it was NOT a trap." / "Made for Sunny Acres Gifts." / "Oof." "Brakes!" "I meant to do that." / "Shmoopy-doo?" / "You're my sugar bear." / "No, YOU'RE my sugar bear." / "...it is a stone. It was always a stone." / "SPICY!" / "Still spicy." / "Why is it still spicy?" / "Still warm." / "Whose are these?" / "Nopony is coming back for them." / "You can't say it out loud." / "Hello, Tom." / "He is a very good listener." / "You could swear he moved."
- **Rainbow Dash:** "Oops. It slipped." / "We TIED!" / "What wings?"
- **Applejack:** "Mmmf! No WINGS!" / "For last." / "This ain't the way. Is it?"
- **Twilight:** "Just like the book said!"
- **Her mail:** "Dear Neighbor. Your falls are loud." / once sent: "Your Sunny Acres pass is inside!"
