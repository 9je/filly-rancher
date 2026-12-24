# The beach (low tide gives things back)

Owner: "I like all of these as long as they read well and transition seamlessly not janky." Files: `game/world/tide_beach.gd` (the place, the join, the light), `beach_tide.gd` (the sea, the bell, the gulls, the sound), `beach_story.gd` (who is there and when), `beach_after.gd` (the two visits after), `game/shaders/beach_*.gdshader`, `tools/blender_props/props_beach.py`, `tools/synth/beach_sfx.py`.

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

**The look.** Always the same sunset. Ribs are its shape: the wreck's, the whale's, an umbrella's. Striped umbrellas mark every place the sea does not reach. The water is the valley's own water, same blue, same pale cells, gone green and gold. One height map of the bed is shared by the hooves, the sand and the sea, so wet sand, foam and depth always agree and no screen is read back.

One night it is night here, for the lanterns: `night` in tide_beach.gd, 0 to 1. Otherwise the light is this one evening whatever the hour, the weather and the debt are in the valley: `_light()` runs after the sky rig and after the dread's grade (`world_tone.gd` writes the sky a second time each frame) and has the last word on both. Valley events (`happenings.gd`, `sky_events.gd`, `scene_free()`) wait until she is home.

**State.** Flags beach_open, beach_met, beach_done, beach_laid, beach_knot, beach_hers, beach_heard, beach_lit, beach_answer; vars beach_step, beach_got, beach_day, beach_who, beach_found, beach_found_day, beach_after_day, beach_said_day. All is laid out again from those, so a save in the middle comes back to the start of the turn you were in with what you had already brought.

**Look at it.** `scenes/test/beach_cams.gd` (pictures from anywhere, any water), `scenes/test/beach_play.gd` (played with keys, from any turn; `--saved` saves and reloads in the middle), `scenes/test/beach_after_probe.gd` (the choice and the two visits, with real keys), `scenes/test/beach_side.gd` (one pony in the valley, at the arch, in the Everfree and here), `test/test_beach_story.gd`.
