# Core loop rework (2026-12-14, owner: "catching should be an adventure, not bhop and snatch")

## The problem
- Catching is one verb: hold the beam 2 s on a pony. Drifters stand around in fives, respawn every 90 s, and are all alike. The best play is to bhop through a field and hoover them up.
- Drifters are filler: the quota, the Depot and Bloom all run on them, so the game is about quantity.
- Any slowdown we add (cooldowns, timers) feels forced because the verb itself has nothing in it.

## The idea: few ponies, each one a hunt
Every catch becomes find, read, win over. Fewer catches, each one worth minutes of real play.

1. **Find** -- ponies are not standing in the open. Signs show where one is: hoofprints, a dropped ribbon, rustling bushes, a hum at night, Tumble's tip ("someone's been at the apples by the lake"). Follow the signs to her.
2. **Read** -- her temperament (traits we already have) sets what she wants: shy needs you still and low, skittish wants a lure, a showoff wants you to race her (Hoof Hop gets a purpose), sleepy only shows at night, social comes if a friend is in your bag.
3. **Win over** -- a trust meter instead of the beam hold. The right move fills it; running and hopping near her spooks her. Bhop stops working because it scares ponies, not because a timer says no.
4. **Bring her home** -- she follows you instead of vanishing into a bag (bag stays for later in the week as an upgrade).

Trust is the dark joke: you earn their trust so the Company can collect them.

## Drifters
- Not removed, cut to a few: 1 to 2 in a region at a time, no fast respawn. Each is a lost pony with a trail, not a crowd.
- Bloom comes from the trust you built plus care in the pen, not a 180 s timer.
- The Company's quota asks for specific orders ("one pegasus, blue coat, by Day 3") so you hunt a particular pony instead of farming.

## Why this fixes length without padding
A catch goes from 5 s to 2 to 4 minutes of tracking and play. Ten catches a day is a full day. Nothing waits on a clock.

## Story without reading (owner: players read only the critical info)
Rule: the only text anyone must read is the goal card (under 8 words). Everything else is optional colour for readers. The story and the twist are carried by what you do, see and hear.

- **The pony you won over is the story.** Every catch is a pony you earned the trust of, one at a time, by name. So the twist lands on someone you know, not a number.
- **She doesn't want to go.** She follows you home happily. At the Depot door she stops, ears back, and you have to lead her in. No words. Each act she resists a little more.
- **You see her again.** Her coat colour goes up into the sky rainbow after delivery. On Color Day her colour is a jar on the gift-shop counter with her name on the label (the jars already use delivered ponies' coats).
- **The trails tell it.** The signs you follow while hunting turn wrong across the week: a Company tag in the grass, cart tracks to the Factory, a foal's drawing by an empty pen.
- **Tumble.** Your friend from Day 1 is chosen in the Lottery. You know her because she helped you hunt (her tips are how you find ponies), so losing her costs you something you use.
- **Moments, not paragraphs.** Each crack gets a camera move, a sound or a music drop with innocent words or none (as STORY_STRUCTURE plans). Letters stay as the evidence trail for players who want it.

## The Depot must be good at first (owner, 2026-12-14: all 3 testers saved every pony on their first play)
Today Act One gives the twist away in the first minutes: the Day 1 letter shouts "YOU OWE" and "QUOTA", Marigold calls the Depot "the crate behind your barn" and "the daily Requisition", the receipt calls a pony a "shipment", the Depot menu says "the Collectors take your most valuable pony", and MLP fans know the name "Rainbow Factory" on sight. So nopony is fooled and nopony delivers.

Act One has to make delivering feel like the kind thing to do, and show proof.
- **It is a homes program.** "Sunny Acres Homes": lost ponies go to families. The Depot is a bright little station with bunting, not a crate. Sending a pony off is a happy farewell: she waves, confetti, a family name on her tag.
- **Show the lie as true.** The first pony you send off turns up on Day 2 in a family's yard in town, happy, with her new family. Players see it with their own eyes. (Later in the week that yard is empty, and then her colour is a jar on the gift-shop counter.)
- **No menace words in Act One.** No debt figure, no quota, no Requisition, Collectors, intake or shipment. The pressure starts as a cheerful ask ("three families are waiting this week!") and only turns into owing and quotas in Act Two, as one of the small wrong details.
- **The Factory is not named early.** Act One says "the Academy" and "the Company"; "Rainbow Factory" first appears late in Act Two.
- **Saving is not offered until there is something to save them from.** Players reach the rescue path because of what they saw, not on day one.

## Build order
1. Catching by trust (meter, temperament wants, speed spooks) on named ponies and Drifters.
2. Signs and tracking (prints, sounds, Tumble tips); ponies hidden, not in the open.
3. Drifter count cut and respawn slowed; Bloom from trust.
4. Company orders replace the flat quota; economy re-tuned (econ_sim).
5. Owner playtest.
