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
