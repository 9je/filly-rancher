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

## Build order
1. Catching by trust (meter, temperament wants, speed spooks) on named ponies and Drifters.
2. Signs and tracking (prints, sounds, Tumble tips); ponies hidden, not in the open.
3. Drifter count cut and respawn slowed; Bloom from trust.
4. Company orders replace the flat quota; economy re-tuned (econ_sim).
5. Owner playtest.
