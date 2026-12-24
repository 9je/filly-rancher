# Canterlot: crash the gala

One evening in a palace, from Day 6. Rarity has an invitation for one, a curtain and a lampshade.

**Files.** `world/canterlot.gd` the place (far west of the valley at x -2400, one room drawn at a time, built a piece a frame once the coach stands). `world/gala_story.gd` what happens. `world/gala_manners.gd` the copying and what it draws. `world/gala_cake.gd` the tower. `world/gala_folk.gd` who is there and what they wear. `world/gala_crowd.gd` the twelve guests, the same twelve in every room. Models `tools/blender_props/props_gala.py`, sounds `tools/synth/gala_sfx.py`.

**The verb: passing.** Somepony does it, and it flies from head to head to the ring over yours; do it as it lands. The four movement keys and jump: bow, chin up, left, right, laugh. Misses turn heads, nearest first; four good ones in a row turn one away. When all of them look you are shown out by the chute, the cat flap, the cuckoo clock, then the great portrait, into the laundry, where the disguise gets one thing sillier. You go on from the same part of the same room.

**The evening.**
1. The coach on the road west of town, dusk or night. It stays until dawn, and comes again each evening until you have been.
2. The ride: "for one"; the curtain; Lady Lampshade.
3. The forecourt and the list. The doorkeeper's bow is the lesson.
4. The receiving line: a manner comes down the line to you. Three rounds, each quicker.
5. The ballroom: ask somepony. One of them is by the plant in a gray sweater. The waltz is danced to the music (`waltz.ogg`, 0.6 s a beat); when the band stops, the prince laughs, and so do you.
6. The garden: a five-tier cake through the hedges. A long run gets it swinging; wait for it. Stand still for the fanfare.
7. The royal box. Celestia knows how many you have sent. She means it.
8. The balcony, if you go: Luna, and an empty jar (`gala_luna`).
9. Out past the list with two Lady Lampshades. Moondancer is yours.

**What is wrong here** is the colors: seven jars with a sun on the lid at the bar, a guest who is gray until she is dabbed, a guest whose favorite is Sunny Acres, one gray lock, and what Rarity's thread is dyed with. Nopony says so.

**Sunset Shimmer.** She keeps a place on the beach for Moondancer (`AREA_BEACH.md`). If she lives with you, she is sitting by the road when the coach comes home. If she comes later, it happens at the first dusk with both of them home (`gala_sunset`). After that the beach keeps no place.

**Ways it changes.** Rarity gone: Coco Pommel has the invitation, or Lyra. The Steward's way: you are at the top of the list, nopony minds a miss, and they copy you. After the heist: no color in the guests, the fountain, the bar or her mane, and Celestia knows it was you.

**Again** every third evening: a shorter line, the prince for a partner, another figure, the lamp and something more to go with it, and something for the ranch each time (a swan hedge, a lantern, a little fountain), then bits.

**Moondancer** has no model: `data/ponies/moondancer.tres` is a donor's body with `look` and `wears`, put together by `PonyVisuals`. She is never met wild.

**To see it.** `scenes/test/gala_play.gd` plays it with keys (`--from`, `--to`, `--bad`, `--falls=<n> --door` for one of the four doors, `--rash`, `--skip`, `--sent`, `--steward`, `--gray`, `--sunset`), `scenes/test/gala_look.gd` takes stills, `scenes/test/gala_side.gd` one farmer in four places, `test/test_gala_story.gd`.

**Skipping.** A scene's room change sits in a shot's `setup`, which a skip never reaches: `_short_of()` puts the room up afterward. A new scene that changes rooms needs the same.
