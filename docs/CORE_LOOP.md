# The giant overhaul: the core loop, the Depot and the story as one design (draft, 2026-12-14)

Owner, tonight: catching should be an adventure, not bhop and snatch; nopony reads; all 3 testers saw through the Depot in minutes and saved every pony. Nothing gets built until this plan is agreed.

## What is wrong, in one line each
- **Catching has nothing in it.** Hold a beam 2 s. Fields of identical Drifters respawn every 90 s, so the best play is to bhop through and hoover.
- **Ponies are a number.** Drifters are the currency for the quota, Bloom and the Depot, so the game is about quantity, and nopony is anyone.
- **The twist is told on Day 1.** "YOU OWE", "QUOTA", "Requisition", "the crate behind your barn", "shipment", "the Collectors take your most valuable pony", and the name "Rainbow Factory". Nopony is fooled, so nopony delivers, and the twist has nothing to break.
- **Text carries the story.** Players read only what they must.
- **Too short, and slowing it down feels forced.** The clock caps a week at 1.5 to 2.5 h because a day has little to do in it.

## Five pillars
1. **Every pony is someone.** Few ponies, each unique, each one earned.
2. **Catching is an adventure.** Find her, read her, win her over.
3. **The Depot is good until it isn't.** Act One shows the lie as true; the rot is seen, not told.
4. **Play, don't read.** The goal card (under 8 words) is the only required text.
5. **The min-maxer's best play is the interesting one.** Keeping and sending both pay, and what you send is someone you know.

## The day, as the player lives it
1. **Morning.** The board shows today's family orders as pictures ("a pegasus who loves apples"). Tumble gives 2 or 3 leads, marked on the map as a shape, not a dot.
2. **Out on the hunt.** Go to a region, read the signs, track a pony, win her over (below). She follows you home.
3. **At the ranch.** Pen her and care for her. Bond grows; when it is full she Blooms: she finds her mark, which is her talent.
4. **Her talent works.** Bloomed ponies do jobs you can see (Slime Rancher's production): earth ponies grow food, pegasi bring rain or shade, unicorns polish gems. This is why you keep ponies.
5. **Placement.** A family order wants a pony with a certain talent or look. Only a pony you have bonded with can fill it, so you always send someone you know. The send-off is a ceremony.
6. **Evening and night.** Night-only ponies, the Palace, and later the truth (carts, the Factory, rescue).

## Catching: find, read, win over
- **Find.** Ponies are hidden, not standing in the open. Signs show where one is: hoofprints, a dropped ribbon, rustling bushes, a hum at night, an apple core. Tumble's leads say roughly where.
- **Read.** Her temperament (traits already in the game) decides what she wants:
  - shy: you stay still and low;
  - skittish: you put down her favourite food and wait;
  - show-off: you race her (Hoof Hop finally has a job);
  - sleepy: only at night, and you must be quiet;
  - social: she comes if her friend is following you.
- **Win over.** A trust ring around her fills while you do the right thing. Running, hopping or the wrong move near her spooks her and she bolts, leaving a fresh trail. Bhop stops working because it scares ponies, not because a timer says no.
- **Bring her home.** She follows you in a line (2 at first, more with gear) instead of vanishing into a bag. Walking home with your new ponies behind you is the reward.
- About 2 to 4 minutes a catch, every one different.

## Regions are places to hunt, not fields
| Region | Who lives there | What makes it a hunt | Gear that opens it up |
|---|---|---|---|
| Orchard | Earth ponies | Apple trails, hiding in the rows | -- (start) |
| Lake | Pegasi, unicorns | Prints in mud vanish into water; reflections | Wading boots |
| Everfree Edge | Shy and rare | Dark, sounds, she watches from cover | Lantern |
| Night Meadow | Night-only | Fireflies, quiet approach | Lantern + night |
| Cloudsdale | Pegasi | Clouds you hop across | Cloud shoes |

Gear is the money sink that matters: each piece opens a new kind of hunt, not a percentage.

## The world has to be worth exploring (owner, 2026-12-14: "the map is way too boring")
Looked at (playtest/2026-12-14/worldlook): outside the town every region is a flat green field with a fence ring, a pond and generic Kenney lollipop trees. The town (PonySFM ports) is the only part that reads as the show. The patchwork of kits does not belong together.

Plan: rebuild the world on ONE show-accurate base, then fill gaps from kits that match it.
1. **Base map: RnL Ponyville** (ponysfm.com/rnl-ponyville-sfm-gmod; Blender version on MediaFire; SFM 720 MB as backup). Town, Sweet Apple Acres on the hills, Castle of Friendship, mountains with Canterlot, Cloudsdale in the sky, an Everfree area, day and night skies. Credits: Rhineeheart, Snazzy_summary, LESSMAN, Suroguner.
2. **Canterlot** (mlp_canterlot_a2_sfm) and **Castle of the Two Sisters** for the Everfree, converted from BSP with SourceIO in Blender.
3. **Fill:** RnL's own trees, bushes and fences first; KayKit Forest (CC0) for extra show-style nature; Sketchfab Treebrary (CC-BY) as a hero piece.
4. **Retire** the Kenney kits and lollipop trees to _archive/.
5. The hunt needs places to hide: orchard rows, reeds, hollow logs, cloud banks, ruins. Regions become shaped places with paths, landmarks and cover, not fenced circles.
Pipeline risks: map scale (1 Source unit about 1.9 cm), baked light lost (relight in Godot), brush geometry merged for performance, collision rebuilt.

## Drifters
Cut to 1 or 2 a region with no fast respawn: each a lost blank pony with a trail. **Option for the twist:** Drifters are ponies who came back from the Factory without their colour. In Act Two you Bloom a Drifter and her mark is the same as the first pony you placed on Day 1. Nopony says a word.

## The Depot arc
- **Act One (Days 1-2): Sunny Acres Homes.** Lost ponies go to families. The Depot is a bright little station with bunting. The send-off: she waves, confetti, a family name on her tag. On Day 2 the first pony you placed is in a family's yard in town, happy. You see it. Money comes as thank-you gifts. No debt, no quota, no "Requisition", no "Factory".
- **Act Two (Days 3-5): small wrong details.** Her yard is empty. The tags in the grass have numbers. The orders get colder ("one pegasus"). The ranch's sponsorship turns out to be a debt. Ponies stop at the Depot door, ears back, and you have to lead them in; each day a bit more. The Factory's name first appears late in Act Two.
- **Day 6: the Lottery.** Tumble, whose leads you have used all week, is chosen. You lose the thing that has been helping you hunt.
- **Day 7: Color Day.** The Factory tour. Her colour is a jar on the gift-shop counter with her name on the label.

## Night: the hunt becomes the investigation
The same tracking that finds ponies finds the truth. In Act Two, cart tracks leave the Depot at night; follow them like a trail. Rescue uses the same verb too: win ponies' trust to lead them out and hide them. One skill, learned in Act One for fun, turned against the Company.

## Endings earned by play
The five endings stay, chosen by what you actually did across the week: how many you placed, kept and led out; whether you followed the carts; what you did for Tumble. No final dialogue choice decides it.

## Length (target 3 to 5 h, speedrun about 60 min)
8 to 10 catches a day at 2 to 4 min, plus care, jobs, orders, the show and night: a day is about 25 to 30 minutes, 7 days about 3 to 3.5 h, plus the Factory and the ending. A speedrunner cannot spam catches, and Bloom waits on bond, which comes from care, not a timer.

## What changes, what stays
- **Goes to _archive/:** Drifter swarms and fast respawn, beam-hold catching, the bag as a pony vacuum, the 180 s Bloom timer, the Day 1 debt letter and quota, the Act One menace words.
- **Stays:** pony models, creator, generator (uniqueness fixed), pens, needs, gems, the casino, Pony Show, races, Hoof Hop, regions, the Factory interior, five endings, Marigold, Tumble, the town.

## Build phases (each ends with renders I look at and a short targeted bot run)
1. **Hunt prototype in the Orchard:** signs, temperaments, trust ring, spook, follow home. Owner plays 15 minutes before it spreads.
2. **All regions, night hunts and the gear that opens them.**
3. **Sunny Acres Homes:** the Act One rewrite, the send-off, the pony in the yard.
4. **Bond, Bloom, talents and jobs; family orders; economy re-tuned with the econ sim.**
5. **Act Two rot:** empty yards, tags, colder orders, resistance at the door, the Drifter reveal, night carts.
6. **Lottery, Color Day, endings by behaviour.**
7. **Art and ship** (the old M7 and M8).

## Decisions for the owner
1. **Drifters:** (a) a few lost ponies; (b) gone, every pony unique; (c) a few, and they are the twist (ponies who came back grey). Recommended: (c).
2. **The beam:** (a) gone, trust only; (b) trust first, then a short gentle lift. Recommended: (a), she follows you instead.
3. **Prototype gate:** you play the Orchard hunt before it spreads to every region? Recommended: yes.
