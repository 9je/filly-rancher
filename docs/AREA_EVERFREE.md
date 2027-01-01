# The deep Everfree (area 1, the pattern for the rest)

Owner: "All areas should be built out to be interesting and have some sort of story point. If it is holding a legendary pony (fluttershy is my ultimate favorite) it shouldn't be unlocked from the statt". Length target 15 to 25 min, to be timed.

**How you get in.** The morning after her house falls (world/strays.gd, stray_down) her blanket is empty. Angel waits on it and points at the trees. The south bank past the wood, a wall until now, has an open root mouth. You walk in; it is black for a few steps; you walk out in the deep wood. No fade, no load: the two root tunnels are the same tunnel, and the player is moved while there is nothing to see but the tunnel. Later areas can use the same join.

**The rule: the wood listens.** Timberwolves are heaps of dead branches. Walk or sneak and they are heaps. Run, jump or gallop near one and it starts to pull itself together: twigs first, then a leg, then the eyes. Stand still and it falls apart. Finish it and it carries you by the scruff back to the last lantern. Nopony explains this: the first heap twitches when a bunny hops past it.

**The way through** (one line, about 200 m, each part looks different from the last)
1. The root tunnel. Black, then blue light.
2. The Listening Wood: giant trunks, heaps, bells ahead of you. The bunnies' bells are the trail.
3. The bog: glowing caps to step across; lost animals to bring along.
4. The rope bridge over the gorge. The castle, seen for the first time, all at once.
5. The Castle of the Two Sisters: roofless hall, two thrones, moonlight. Eyes in every window. Then lanterns: it is every animal in the valley, and Fluttershy, who is hiding them.

**The story point.** She did not get scared and run. She counted the tags. Never said out loud. She will not come home with you unless you promise; what you do with her after that is the game.

**Who the wolves are for** (2026-12-24, docs/AREA_DEPTH.md 1). Not you. The camp after the bog and the bridge say so, in that order; the bridge is no longer a chase.

**After.** Fluttershy can be asked to live on the ranch. The wood stays open: rare ponies at night, wild food found nowhere else, the castle as a place to come back to.

**Zap apples: why you go back** (2026-12-29, `world/everfree_zap.gd`). "Family Appreciation Day": near-black trees with pale stars all over them, teal lightning round a crown, broad bands of rainbow, and apples in stripes with a bolt for a stem, gone in a puff if nopony picks them. Granny Smith as a filly found them in this wood, with a timberwolf at her tail, and banged cooking pots at it. From the day after you find who you came for, six of those trees stand in the Listening Wood, with a basket and a cooking pot by the first lantern, and Apple Bloom (or Applejack) if you still have them.
- E at the basket: a hundred seconds. Lightning goes for one tree after another. A rainbow stands from that tree to the basket and gets thinner till the apples are gone. Buck it, carry them back, and only what is in the basket counts. In the last ten seconds it is every tree.
- The heaps hear you again. The pot knocks every wolf near you to bits and half wakes those further off. Caught, you are at the last lantern without your apples.
- A different kind of day each day you come: **plain**; **bunnies** (ears on; they are half awake, and none hears a pony who hops); **big** (five heaps are one wolf, which goes for the last noise and shakes apples out of the trees it shoulders); **struck** (the lightning hits a wolf, and now it has the apples and runs from you).
- If you sold the animals there is no wolf at all, and the apples go one by one before you get there.
- One gray apple with a sun tag lies off the way. Once.
- 5 bits an apple, 100 at most, once a day; 1 after that. Best basket kept. State: wood_zap_n, _day, _paid, _best, _in, flag wood_zap_gray. Models `tools/blender_props/props_zap.py`.

**The hill in the bog** (2026-12-30, `world/everfree_hydra.gd`). "Feeling Pinkie Keen": a box of frogs, four orange heads, and columns of stone over the gorge. From the second day after you find her, if the animals are still yours, the box stands by the bog: E, "take the frogs home".
- Eight frogs, seven leaves and a hill. She goes across the caps with the frogs on her back; the last likes the hill. The hill gets up.
- Then you run, to the gorge. A shadow on the ground is where a head comes down; one that hits throws you on ahead, and costs. The small head has the bridge. The columns are the way over, and each falls once you have stood on it.
- Days: **plain**; **cold** (it sneezes: mud in gobs, and it stops for each); **awake** (it has been waiting). 4 bits a frog, 48 for getting over, 8 off a hit. State wood_hydra_n, _day, _best, _paid.

**What plays under the castle** (2026-12-30, `world/everfree_organ.gd`). "Castle Mane-ia": from the third day an organ is heard through the hall's floor. The trapdoor in the aisle opens under your hooves; down a long slide into cushions; wall lamps on ponies' legs light as you pass; half way up the carpet it stops. It is Pinkie. Sent, the cloak goes down with nopony in it, and by and by the organ goes on. Her tune, less the last note.
- Then five keys in the floor: she plays, you run it after her, 3, 4, 5 and 6 notes, three slips. Days: **plain**; **round** (two keys change places between rounds). 5 bits a note. E at the cushions climbs out. State wood_organ_n, _day, _best, _paid, flag wood_organ_seen.

**Poison joke** (2026-12-30, `world/everfree_joke.gd`). "Bridle Gossip": three beds of blue flowers where a pony cuts the corner. Nothing happens, and then she is a quarter of her size for forty seconds. Once a day.

**Giggle at the ghosties** (2026-12-30, `world/everfree_faces.gd`). "Friendship is Magic - Part 2": five trees beside the way are trees until you are near; then they have eyes and claws. Go right up to one and it smiles, for the rest of the day. All five: 15 bits, once a day. From the day after she is found.

**Who you meet on the way in** (2026-12-31, `world/everfree_meets.gd`). Nothing on screen says what any of it is.
- **The manticore**, z 83, past the bog ("Friendship is Magic - Part 2"). It roars, and looks at its paw, and at you. E: a thorn, a roar in the face, a lick. From the next time it sleeps there with a leaf round the paw; E scratches its ear and its leg goes. If you sold the animals there is only the thorn. Flag wood_thorn.
- **The boulder on the mirror pool**, z 20 ("Too Many Pinkie Pies"). E knocks. Somepony knocks back, once more each day (7 at most). With Pinkie sent, they start. Vars wood_knocks, wood_knock_day.
- **Violet mist**, over the bridge ahead of you and in at the castle's door, once a visit.
- Where they stand is measured (`deep_everfree.gd` CLEARINGS): no trunk within 5 m or before his face, no ferns round them. Each film's lens is picked by rays (`_lens`), and `wild_play.gd --what=meets` checks every tenth of a second that the face or the rock is in the picture.

**Behind the thrones** (2027-01-01, `world/everfree_stand.gd`). "Friendship is Magic, part 2": the stand the Elements were on, five stone balls and a great one under ivy, round the end of the thrones' wall at (-2, 180.5). The castle's last rafter goes from tower to tower over it, with the two sisters' banners, and shows over the wall from the hall. Once Fluttershy is found, E, "make a spark": the stones light one after another, each in its pony's color; all five and the star comes out, and a hen who took it for a nest goes up. A pony you sent stays stone, and then there is no star. Nopony says why. Models `ef_elements`, `ef_rafter`, `ef_banner_sun`, `ef_banner_moon`. Look at it: `scenes/test/areas_far.gd --what=stand [--gone=rarity]`.
