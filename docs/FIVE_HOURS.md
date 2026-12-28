# From 90 minutes to five hours (owner, 2026-12-22)

"How do we take this idea we have from an hour 30 to like 5 hours or beyond and stay fun and interesting". Times are targets to be measured in play, not facts.

Rule: every day brings one new place, pony, trick or twist. A day with nothing new is cut. Never stretch with timers, prices or quotas.

1. To the reveal (about 2 h): what exists, plus the first two or three new areas.
2. Six areas, 15 to 25 min each: deep Everfree and castle ruins, Cloudsdale, Canterlot, crystal caves, Appleloosa, beach. Each has a story, a pony found nowhere else, and one way to play that no other area has. Some open by story, some by bits.
3. Ponies you keep: each favorite has a small story over a few days, so sending her costs something.
4. After the reveal (about 2 h): the heist planned as missions with the ponies you kept, then one long night; or the Steward's gray valley (docs/REVEAL.md).
5. The other route on a second playthrough.

Order: Everfree and Fluttershy first, whole, then timed. It is the pattern for the rest.

## Built for point 3: ponies you keep
- **Fluttershy: the sick barn** (world/sick_barn.gd; `scenes/test/sick_barn_probe.gd -- [--from=0..3] [--sloppy]`). Four mornings, four patients, each its own verb: walk round with the bandage and stand still when the ears go back; jump and let the bird go at the very top; the spoon goes in when the beak opens, and up comes somepony's house tag; and one that is only gray, that you sit with. After that wild ponies notice you 15% later and the gray one gets its color back a day at a time. About ten minutes over four days (headless: 6 to 14 s of pure play each, not timed with a person). Seen rendered 2026-12-23.
- **Trixie: the evening shows** (world/trixie_show.gd; `scenes/test/trixie_show_probe.gd -- [--from=0..3] [--only] [--bad] [--after]`). From the first dusk after she lives with you and the cabinet is broken. Four ropes behind her stage; the first evening she says the word, the second she tells a story, the third she says what it was not. About two and a half minutes an evening with its film.
- **Octavia: the sour note** (world/sour_note.gd; `sour_note_probe.gd -- [--from=0..2] [--only] [--bad] [--after]`). Three days once she lives with you: turn a weather hen until it hums her note, fill four jugs until they are one chord, then find what is still out of tune, by ear, on the grass. It is under it. About two minutes a day.
- **Derpy: dead letters** (world/dead_letters.gd; `dead_letters_probe.gd -- [--from=0..2] [--only] [--after] [--sent]`). Three days of post with a picture where the address should be: find the place it was taken from. On the third day the ponies in the pictures are not at their doors. She leaves you a letter for later. About four minutes a day, all over the town.
- **Pinkie: the twitchy tail** (world/twitchy_tail.gd; `scratchpad/twp.sh`). Three days: catch what falls with a mattress on wheels, by shadow, then by her tail alone, then by ear: it was never above, it goes by under the lawn.

The next four are built on one base, world/kept_story.gd (extend it, add the file to KEPT_STORIES in ranch.gd), and played by one probe: `scratchpad/ksp.sh <tag> --who=aj|rarity|maud|twilight [--from=0..2] [--only]`.
- **Applejack: the rope** (world/aj_rope.gd). Lasso five pigs; heave a stump out of the ground and find iron under it; let a rope down and bring up a pail, a bow, a hat. She asks you something. You nod or you go.
- **Rarity: the needle** (world/rarity_thread.gd). You run, she keeps the thread: a heart, a star while the wind takes the chalk, then an order from Sunny Acres that nopony can read from the grass.
- **Maud: the set** (world/maud_set.gd). Stand-up, evenings. You hold the pause. Six on the stools, then three, then rocks.
- **Twilight: invisible ink** (world/twilight_ink.gd). Evenings. Her light shows writing on the farm; it is hers and she does not remember it. The box at the end holds ten diaries, one page each. She asks the Princess.
- **Rainbow Dash: the safety line** (world/dash_kite.gd, `--who=dash`). She has tied herself to you: hold E and she climbs, let go and she sinks. Rings of cloud; catch what blows out of Sunny Acres; then up to her best nap cloud, the warm one over the chimney.

At most one new story begins in a morning and one in an evening, in the order of world/kept_turns.gd; one you walk past for two days steps aside.
