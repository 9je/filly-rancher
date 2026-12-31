# The beach (low tide gives things back)

Owner: "I like all of these as long as they read well and transition seamlessly not janky." Files: `game/world/tide_beach.gd` (the place, the join, the light), `beach_tide.gd` (the sea, the bell, the gulls, the sound), `beach_story.gd` (who is there and when), `beach_after.gd` (the two visits after), `beach_boat.gd` (the boat trip), `game/shaders/beach_*.gdshader`, `tools/blender_props/props_beach.py`, `tools/synth/beach_sfx.py`.

**How you get in.** The river used to run into a bare green cliff in the east. There is an old stone toll arch there now, with a wooden board across the water and a box on a post, and some sand has got through. From Day 3 a gull in a party hat goes on ahead of you to it. 25 bits in the box, once: the board goes up into the stone for good. You wade down the river under the hill, round one bend, and it is sunset. No fade, no load: two copies of one tunnel, as at the Everfree.

**The rule: the tide.** Out about 15 seconds, bare about 34, in about 24, high about 15. When it is out, the flats are bare and you run for what lies there. When it is in, stand on something high or it carries you back up the beach on its back. It costs the ground you had made and what you were carrying, and nothing else. There is no clock on the screen. The bell buoy lies on its side at low water and rings as the sea turns; the gulls are down on the sand while there is time and get up a little before there is not; the foam is really where the water ends.

**What it turns into** (one line, about 250 m out to sea)
1. The names. Sunset Shimmer writes them by the water, the water takes them, she writes them again.
2. Three things on the flats, each farther out. The gulls stand round them.
3. Crabs in party hats run off with three cards. They sprint and rest; when the sea is in they are stuck on a hump of sand with you.
4. The wreck. A case is wedged low in it and only floats up to the deck at high water, so you have to be up there when the sea is in. Once you are up there it does not keep you waiting.
5. The spring tide. Pack the soft places in the sand bank before it gets to the rows. It finds new ones.
6. The lowest tide. The sea goes out past everything, very quiet. You walk through a whale's ribs to a stone wall with a smiling sun on it, and what runs out of the smile is color. A card is caught in the bars. Pull it, and the color stops, and then all of the sea comes back at once.

**The story point.** Every single thing that washes up has a sun on it. She lays the name cards in rows, very neatly, and keeps one place empty. She is glad of every tide that does not bring the one she looks for. Names of ponies you really sent are on the cards. "Was there one with a moon on it?" You have it on your back. Lay it in the empty place, or give it to the sea and she never knows, or show her its cord, which is untied where all the others are cut (AREA_DEPTH.md 2). Nopony says what any of it is.

**After.** She comes home with you: that same day if she has seen the card, the next day if she has not. What you do with her then is the game. Every day the sea leaves four things worth a few bits. If the moon went back to the sea, the sea brings it back, every day, until you lay it where it belongs.

**The boat trip: why you come back** (2026-12-29, `world/beach_boat.gd`). "P.P.O.V. (Pony Point of View)": a boat went down, and each of the three who were in it tells it so that it was one of the others; under it all the time was the tri-horned bunyip, who likes cucumber sandwiches. From the day after the last tide a wine-red boat lies on the sand to the right, and whoever tells it today waits beside it.
- E at the boat: about two minutes, one film, Esc puts you back beside it. The sea stands over the humps and has real waves: fast down them, slow up them, off the top you fly. Ninety seconds to fish out what this telling is about, among the wreck, the stacks, the bell and the whale. Frills in the water are him: turn hard, jump, or throw a sandwich (E). Who falls in lies in a ring till you come by.
- Then the wave, as wide as the world, and you ride it in between the umbrellas, over his coils, up the sand.
- A different telling each day you come: **Rarity's** (tea; Applejack takes the wheel, "To our doom!"), **Pinkie's** (paper fish on balloons, only from the top of a wave or out of a jump; Rarity throws luggage in your way), **Applejack's** (chests that sink; the gulls know where, Pinkie has the map), **the true one** (all of it; he swims beside you, every sandwich comes back as a chest, and he carries the boat home). Only those of the three you still have are aboard or tell it. All three sent: the boat is there, and it is always the true one.
- The secret: feed him in the whale. Once.
- 3 bits a thing, 80 at most, and 10 for each pony still aboard, once a day; a fifth after that. Most ever brought ashore is kept. State: boat_n, boat_day, boat_paid, boat_best, flag boat_heart. Models `tools/blender_props/props_boat.py`. The waves are `swell` in `beach_sea.gdshader` and the same sum in the script; the wave is the last run's wall with a longer face (`tide.wall_wide`).

**The look.** Always the same sunset. Ribs are its shape: the wreck's, the whale's, an umbrella's. Striped umbrellas mark every place the sea does not reach. The water is the valley's own water, same blue, same pale cells, gone green and gold. One height map of the bed is shared by the hooves, the sand and the sea, so wet sand, foam and depth always agree and no screen is read back.

One night it is night here, for the lanterns: `night` in tide_beach.gd, 0 to 1. Otherwise the light is this one evening whatever the hour, the weather and the debt are in the valley: `_light()` runs after the sky rig and after the dread's grade (`world_tone.gd` writes the sky a second time each frame) and has the last word on both. Valley events (`happenings.gd`, `sky_events.gd`, `scene_free()`) wait until she is home.

**State.** Flags beach_open, beach_met, beach_done, beach_laid, beach_knot, beach_hers, beach_heard, beach_lit, beach_answer; vars beach_step, beach_got, beach_day, beach_who, beach_found, beach_found_day, beach_after_day, beach_said_day. All is laid out again from those, so a save in the middle comes back to the start of the turn you were in with what you had already brought.

**Look at it.** `scenes/test/beach_cams.gd` (pictures from anywhere, any water), `scenes/test/beach_play.gd` (played with keys, from any turn; `--saved` saves and reloads in the middle), `scenes/test/beach_after_probe.gd` (the choice and the two visits, with real keys), `scenes/test/beach_side.gd` (one pony in the valley, at the arch, in the Everfree and here), `scenes/test/beach_boat_probe.gd` (the boat trip: `--as=good|bad|none|leave --twist=0..3 --gone=... --heart`), `test/test_beach_story.gd`, `test/test_beach_boat.gd`.

**The nest** (2026-12-30, `world/beach_turtles.gd`). Every other day from the second after the last tide. E, "tap on an egg": twelve turtles go down the sand, and four gulls want them. Run at a gull and it goes; one that has a turtle is slow to climb, and lets go if you jump under it; one on its back wants a nose.
- Days: **plain**; **all at once**; **crabs** (the ones in the party hats carry them down, sideways; the gulls take the hats, and a crab without his hat sits down till you jump and get it back). 4 bits each, 16 more for all.
- Once, there is a thirteenth egg. What comes out has a sun on it and goes up the river. The gulls come down in a row and watch. Nopony says why. State beach_turtle_n, _day, _best, _paid, flag beach_turtle_sun.
- The boat waits while they cross.
