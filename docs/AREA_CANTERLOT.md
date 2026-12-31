# Canterlot: crash the gala

Four evenings in a palace, from Day 15 (`systems/story_calendar.gd`). Rarity has an invitation for one, a curtain and a lampshade.

**Files.** `world/canterlot.gd` the place (far west of the valley at x -2400, one room drawn at a time, built a piece a frame once the coach stands). `world/gala_story.gd` what happens. `world/gala_manners.gd` the copying and what it draws. `world/gala_cake.gd` the tower. `world/gala_folk.gd` who is there and what they wear. `world/gala_crowd.gd` the twelve guests, the same twelve in every room. Models `tools/blender_props/props_gala.py`, sounds `tools/synth/gala_sfx.py`.

**The verb: passing.** Somepony does it, and it flies from head to head to the ring over yours; do it as it lands. The four movement keys and jump: bow, chin up, left, right, laugh. Misses turn heads, nearest first; four good ones in a row turn one away. When all of them look you are shown out by the chute, the cat flap, the cuckoo clock, then the great portrait, into the laundry, where the disguise gets one thing sillier. You go on from the same part of the same room.

**The evening.**
1. **The way in needs no card.** On Day 15 she stands on the mail road from the morning on, dressed, and says when. At dusk there is a bell over the whole valley, a toast, and the gold coach comes in along the road (or stands there). It stays until dawn, and comes again each evening until you have been. On later evenings with a coach: the bell, and "The gold coach is back".
2. The ride: "for one"; the curtain; Lady Lampshade; and what she wants: "If the royal box asks who made it, say me."
3. The forecourt and the list. The doorkeeper's bow is the lesson.
4. The receiving line: a manner comes down the line to you. Three rounds, each quicker.
5. The ballroom: ask somepony. One of them is by the plant in a gray sweater. The waltz is danced to the music (`waltz.ogg`, 0.6 s a beat); when the band stops, the prince laughs, and so do you.
6. The garden: a five-tier cake through the hedges. A long run gets it swinging; wait for it. Stand still for the fanfare.
7. The royal box. Celestia knows how many you have sent. She means it. She never asks who made the gown.
   **The jar** (`world/gala_box.gd`). One lock of her mane has gone gray, and on a cushion is a jar in the color of the last pony you sent. You have your legs back, and it is yours to do:
   - *Dab it on*, three times: the jar goes pale as the lock comes up. A purse (400 more), and a present home each evening after (`gala_dab`).
   - *Put it under your lampshade* (or just walk down the steps with it): the shade lights up in her color. "Is that lamp... on?" "It's a lamp." No purse, no presents: "They're one jar short." By your house a lamp stands from then on, warm at night (`gala_jar`, `gala_hue`, `world/gala_lamp.gd`), and clear and empty once the factory is dead.
   - Leave it on the cushion and somepony else does it. Neither flag.
   Rarity and Moondancer each have something to say about it, once a day for three days, and not the same for the one as for the other.
8. The balcony, if you go: Luna, and an empty jar (`gala_luna`).
9. Out past the list with two Lady Lampshades. Moondancer is yours.

**What is wrong here** is the colors: seven jars with a sun on the lid at the bar, a guest who is gray until she is dabbed, a guest whose favorite is Sunny Acres, one gray lock, and what Rarity's thread is dyed with. Nopony says so.

**Sunset Shimmer.** She keeps a place on the beach for Moondancer (`AREA_BEACH.md`). If you showed her the knot (`beach_knot`) she comes to see the coach off: "Second floor. By the window." If she lives with you, she is sitting by the road when the coach comes home. If she comes later, it happens at the first dusk with both of them home (`gala_sunset`). With the knot, Moondancer says "I untied it. So you'd know." and Sunset "I knew. You're late." After that the beach keeps no place.

**Ways it changes.** Rarity gone: Coco Pommel has the invitation, or Lyra. The Steward's way: you are at the top of the list, nopony minds a miss, and they copy you. After the heist: no color in the guests, the fountain, the bar or her mane, and Celestia knows it was you.

**Again** every third evening: a shorter line, the prince for a partner, another figure, the lamp and something more to go with it, something for the ranch each time (a swan hedge, a lantern, a little fountain) unless they are a jar short, and bits. And after the dance:
- *The first evening back, the Smooze* (`world/gala_smooze.gd`; "Make New Friends but Keep Discord"). Announced as "IT", it eats the trumpet. LEAD: it follows the polished tray on your back; whatever shines on a guest is nearer, and it eats that and grows. In at a door by the front wall. "Nopony ever goes in there." It is the royal silver. SURF: the door blows off and you ride it on the flood, twice round the ballroom and out through the hall: steer to those who are stuck (they stand on your back, and on each other), over tables, under lamps and doorways, round lanterns; a knock costs whoever is on top. 25 bits a pony by the tallest it was. ROCK: at the fountain it is only frightened of the noise; sway as it sways, six times, and it gives everything back. Celestia asked for it. It ate all in the ballroom that shone but the seven jars; nopony says so. (`gala_smooze`)
- *The next, lamps out* (`world/gala_dark.gd`). Luna: "Eight lamps, and not one star." Put out the garden's lanterns; a guard with a taper lights them again, the longest out first, by the gaps in the hedges. Blow out his taper and he must fetch a flame from a lamp that still burns. When five are out a second one comes. All eight dark at once, and in the sky are as many ponies as you have sent, five at the most. "My sister keeps the names. I keep these." (`gala_dark`)
- *The last, the sitting* (`world/gala_sitting.gd`). You are painted, with a lampshade on your head that wants to come off: left and right hold it, while the court bows, laughs and leans in at you (each draws breath first). A fall costs the third of it you were in. Then it is hung: a row of favorites, the ones before you gray, the last of them Moondancer, then you in color, then a hook. (`gala_sat`)
- After the heist neither happens: there is only the dance.

**Carried on.** `gala_dark`: on the night of the heist one guard's lantern after another goes out by itself for four seconds (`night_heist.gd` "moon", `night_pens.gd moon_out`).

**Moondancer** has no model: `data/ponies/moondancer.tres` is a donor's body with `look` and `wears`, put together by `PonyVisuals`. She is never met wild.

**To see it.** `scenes/test/gala_play.gd` plays it with keys (`--from`, `--to`, `--bad`, `--falls=<n> --door` for one of the four doors, `--rash`, `--skip`, `--sent`, `--steward`, `--gray`, `--sunset`, `--knot`, `--jar`, `--day`), `scenes/test/gala_cost.gd` says what each room costs to draw, `scenes/test/gala_look.gd` takes stills, `scenes/test/gala_side.gd` one farmer in four places, `test/test_gala_story.gd`.

**Skipping.** A scene's room change sits in a shot's `setup`, which a skip never reaches: `_short_of()` puts the room up afterward. A new scene that changes rooms needs the same.

**What it costs to draw.** Everything a guest, a guard or the dame has on is one mesh in one material (`gala_folk.gd one_cloth`): its colors are swatches of one shared picture, and there is a gray copy of the picture for after the heist. Something new to wear must be put on before `one_cloth` runs, or it is a draw of its own. Her body, ears and hooves are one more (`_lean`, "Coat"), and all of her casts one shadow ("Shade"); past 21 m a guest goes without her drawn line (`gala_crowd.gd _lines`). Draws on the GPU, first build against clothes merged: court 1105 to 904, hall 1224 to 1010, ball 1256 to 1017, garden 1630 to 1378 (the ranch itself: 3200 to 3450). Coat, Shade and the far line came after that measurement and are NOT measured or seen yet: `gala_cost.gd`.

**While you are busy** (`world/gala_sights.gd`, "The Best Night Ever"): fireworks over the roofs from the forecourt; Spike alone by the steps ("I had a whole tour planned.", later "Donut Joe's, after? Anypony?"); in the garden Applejack's cart with nopony at it and Soarin with a pie on his nose ("MY PIE!"), which comes down on her cart: "Two bits. ...Again." Neither pony if she or he was sent; none of it once the color is gone.
