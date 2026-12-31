# Appleloosa (area 2, bought with bits)

Pattern: docs/AREA_EVERFREE.md. Target was 15 to 25 min; the bot takes 8 min through all of it (every scene watched), so by hand it is likely 10 to 14.

**Sound.** Its own zone (sound.gd ZONE_DESERT, bed_desert): dry wind and heat, none of the valley's birds. The street has the market's tune, the duel is silent, the chase has the chase's, and after the scooter there is only wind (apple_story.gd tune()).

**How you get in.** From Day 4 a pink train stands at Ponyville's old station. A ticket is bought once (600 bits), then every ride is free. You take a window seat: the valley really slides past, the hill's tunnel goes over you, and it is orange when it ends. About 30 s, skippable. The town goes up a piece a frame as you come near the station. Same way home.

**The place.** One street, false fronts, a saloon with a salt lick, a clock tower that is right to the second, an orchard in red dirt, mesas, one railway line. It has its own light: noon when you come, evening when the freight has gone, whatever the valley's clock says.

**The dark thread.** The freight to Sunny Acres comes through at 4:10 and does not stop. It is painted yellow, with a smiling sun. Small things fall out of its windows: bows, tags. The station keeps them on a shelf. Braeburn thinks they are presents, and is so proud of how punctual it is: "Goes up full. Comes back empty."

**The way through** (four different things, no two alike)
1. *Hello.* Braeburn, his town, his clock. Nine ribbons for second, and a judge who comes on the 4:10. He walks you from one thing on her card to the next: hats for the cacti, tumbleweeds to jail, everypony in one picture (docs/AREA_DEPTH.md, 3). Walk past any of them and he gives up on it.
2. *High noon.* A pie duel: stand still, wait for the bell, throw first. The tumbleweed, the sneeze and the wrong bell are not the bell. Best of three. Loser wears it.
3. *The 4:10.* The train comes through at a trot. Run beside it and catch what falls out. The last thing is a scooter. There is a small orange hoof between the slats. **(the turn)**
4. *The handcar.* Two pairs of rails, a pump with him on the other end (push when your end is up), and a hop from one pair to the other round what comes off the train.
5. *The roofs.* From the caboose forward, ten cars: one easy hop from car to car (the load and the tanks are boarded over), pink arrows where to land, striped bars to jump, water spouts to go round (the other half is clear), steam to wait for. A knock never puts her in a gap; a fall puts her back where she stood. Somepony is knocking. Pull the pin ahead of her car.
6. *The end.* It rolls home by itself. The door slides. Scootaloo, all packed: "Which house is mine?" Braeburn has nothing cheerful to say, for once. She rides home beside you.

**After.** Scootaloo is found nowhere else. What you do with her is the game: Sunny Acres still wants her. Braeburn has started to count the bows. The town stays open: the freight still passes every evening, and somepony has to pick up what falls.

**How it is built.** world/appleloosa.gd: the place, and the ride. world/apple_line.gd: one stretch of railway where the train stands still and the desert goes by; the ride's second half, the handcar and the roofs are all played on it. world/apple_story.gd: who says what, and when, up to the scooter. world/apple_chase.gd: the handcar, the roofs, the door. Flags: apple_ticket, apple_met, apple_duel, apple_tags, apple_done, apple_hers. scenes/test/apple_play.gd plays it all with keys; the ground's picture is painted by scenes/test/paint_apple_ground.gd from the same function the hooves use.

**The days after** (two later visits, each on its own day). *Five past four:* the judge and the town's pay are on the 4:10, and the old lever at the west end could send it elsewhere. *The names:* Braeburn reads out the backs of the cards he kept. Either way the town keeps what you chose, for good. After the names he asks to come home with you.

world/apple_fun.gd: the three games, the signs, the townsponies' rounds, the bank. world/apple_finder.gd: under the camera's cloth. world/apple_station.gd: the lever, the judge, the strangers, the names, and how the town is dressed after. Flags: apple_hats, apple_weeds, apple_photo; apple_lever, then apple_shine or apple_dust; apple_names, heist_rail. Vars: apple_photo_jpg, apple_done_day, apple_lever_day. scenes/test/apple_station_probe.gd plays any part of it with keys. New lines have no voice yet.

**Over a barrel** (any visit once the town is yours, a bell on the porch by the pie table). Noon, dust on the ridge, and the herd comes round the clock tower: hay bales across Main Street and pies are all there is. A bowed head takes no pie, one weaves, little Strongheart takes yours off the counter, and the Chief needs three, in the mouth, while he bellows. Fed, a buffalo sits down and licks its face. Bales gone, they eat the orchard and the town cheers anyway. Three kinds of day in turn: plain, one where they throw some back, one with dust. They run beside the train until you have met them, and every second day after; on other days two of them stand in the row the town left them.

world/apple_herd.gd, world/buffalo.gd, models tools/blender_props/props_herd.py. Flag herd_done; vars herd_days, herd_day, herd_best, herd_paid, herd_paid_had. scenes/test/sky_probe.gd --do=herd|ride plays it with keys (--as=good|bad|idle|leave, --kind=0..2, --again).

**The hay** (world/apple_hay.gd, var apple_hay): a tower of bales at the corner of the corral. It sways; touch it and it comes down, one bale last. Next time it stands a bale higher.
