# Planned updates (owner, 2026-12-08)

Owner's words: "my friend also despite kinda reading most things but clicking through some
didnt fully understand the concept of the depot why youre doing it why you gotta keep ponies
and level them up and that you need to sleep to do that" / "he had a bug in the casino where
he could only bet on a specific pony" / "i wanna plan an update that allows you to bunnyhop
like source games, also an update to add more to the casino to make it more fun".

Order: A (a playtest fix, small) first, then B and C. Each is its own branch-sized update.
Nothing ships to the friend until the owner asks for a build.

## The betting bug (already fixed)

Playtest item 9, fixed 2026-12-08: with 23 ponies, the hidden cards below the race card's
five-card window still took clicks over the stake chips, so picking a stake picked Cheerilee.
The design half stays open in C1: the card only ever offered your own ponies, which reads as
"I can only bet on one pony" even when it works.

## A. Make the loop obvious (Depot, keeping ponies, sleep)

What the code does (mapped 2026-12-08): there are no pony levels. The one growth is **Bloom**
(0 to 1, then her cutie mark), about 180 s of good care in real time. Sleeping only
fast-forwards the pens to dawn. A blank Drifter is worth 30 bits at the Depot; a Bloomed one
takes 300 off the debt and pays 75 bits. The debt starts at 25,000 and grows every collection day.

Why he missed it: every explanation is click-through text. The quota line sits behind one
optional dialogue choice ("Do I have to send them?"). The only hint that ponies Bloom
overnight is an optional Fennel line. The welcome letter teaches gems and the Market but never
mentions Bloom. The debt is not on the HUD. The morning toast says "Good morning! Day N" and
nothing about what grew.

Fixes, shown rather than told:
1. **Morning report.** After sleep, a card with each pony that Bloomed overnight (portrait, new
   mark) and how far the others' Bloom rings moved. This shows that sleep grows ponies.
2. **Sleep prompt says what it buys.** The door prompt reads "Sleep: 2 ponies will Bloom by
   morning". A pen badge shows a moon when she will finish overnight.
3. **The Depot shows the difference.** A blank Drifter's tile shows "30 bits now / 300 after
   Bloom". Delivering a blank asks once: "She hasn't Bloomed. Worth 10x after."
4. **Debt and next collection on the HUD.** A small chip ("Owed 24,100 · collection in 2
   days · 1/2 ponies"), so the reason to deliver is always on screen.
5. **The quota line is always said.** Marigold's first Depot talk always states it. The welcome
   letter's steps become Catch, Pen, Bloom, Deliver.
6. **Tutorial tasks continue past the Market.** "Bloom a Drifter", "Sleep a night", "Deliver a
   Bloomed pony", each with a marker.

Decided: no level system. Bloom is the growth the friend read as levels, and it now gets
shown properly. Adding XP would be a new system to explain on top.

## B. Hoof Hop: Source-style bunny hopping and air strafing

What Source does, in our terms:
- **Air strafing.** In the air, holding A or D while turning the camera the same way adds
  speed. The rule: air acceleration only adds speed along the wish direction up to a small cap
  (Quake's `air_wishspeed`, about 0.6 m/s), measured against the current velocity's projection
  on that direction. Turning the view keeps that projection small, so speed keeps growing.
- **Bunny hopping.** Jumping on the landing frame skips ground friction, so speed carries
  from hop to hop. Holding Space re-jumps on landing (autohop), as CS:GO surf/bhop servers do.

Today (game/actors/player/player.gd:753): air movement is `move_toward(target, rate * 0.35)`,
which pulls velocity toward run speed. You can never go faster than run speed in the air, and
landing brakes at once. The camera is already mouse-captured and movement is camera-relative,
so strafing with the mouse works without camera changes.

Build:
1. **Source air acceleration** replaces the air branch of `_physics_process`: project, cap,
   add. The ground branch keeps today's feel (acceleration 12, braking 18) except on a landing
   frame with jump held or buffered, where friction is skipped.
2. **Autohop**: hold Space to hop on landing. Settings toggle, default on.
3. **A speed cap**, about 2.5x run speed (13 m/s). Past that, the world streams and the camera
   lags, and a pony beam catch at 30 m/s is nonsense. The cap is a number to tune by feel.
4. **Feel**: FOV widens a little with speed, wind rises, the gallop clip plays faster, her mane
   streams. A landing at speed does not trigger the hard-landing stumble (today it would, every hop).
5. **Where it switches off**: carrying a pony with the beam, sneaking, in the Palace hall, in
   menus and conversations. Inside the Palace it would also break the counters and tables.
6. **Tests**: a scripted strafe (fixed input, turning camera) gains speed over 10 hops; plain
   W-holding does not; the cap holds; the stumble does not fire on a hop. Then a recorded clip
   of a real hop chain to look at, not only numbers.

Decided defaults (DECISIONS.md, owner can flip any):
- Always on, not an upgrade to buy. It is a movement-skill toy; locking it behind bits
  hides it from the player who wants it.
- Cap 2.5x run. Higher once world streaming is checked at that speed.
- No HUD speedometer by default; a settings toggle adds one (CS players expect it).

Risks: terrain collision at speed (tunnelling through fences), ponies' follow logic falling
behind, footstep sounds at hop rhythm. Each gets a look in the clip.

## C. More to do at the Spectra Palace

Today: slots, Slots Rush, the big wheel, blackjack, and the races (bet only on your own pony).
Chips are gone (owner 2026-12-08, "kill the chips idea it would be easier to just be able to
gamble with your money", DONE same day): every game stakes and pays bits from the wallet.

Ranked by fun per day of work, recommended first:

1. **Races: back any runner** (fixes the friend's confusion). The card shows the whole field
   (your pony and the Company's runners), with Win and Place bets on any of them. Entering
   your own pony stays as the main draw (her odds, her name on the board).
2. **A prize counter** where the cage was. Palace-only things the Market does not sell: decor for the ranch, a
   cosmetic (hats, a neon mane tint), a lucky charm (one extra rare spawn tomorrow), and one
   big-ticket prize on a plinth (a canon pony's contract). This gives a win a target.
3. **Rainboom (a crash game).** A rocket pony climbs and the multiplier rises; cash out before
   she crashes. 20-second rounds, very readable, a crowd that groans. The dark-humor register fits.
4. **Cloud Drop (plinko).** Drop a chip down a board of pegs; physics you watch. Cheap to build
   with the existing paint kit and very watchable.
5. **Progressive jackpot.** One glowing number over the hall that every slot spin feeds; a
   jackpot win stops the room (lights, regulars turn and cheer).
6. **Regulars react.** The patrons cheer a big win, groan at a bust, and comment on streaks.
   Uses the existing babble voice. Makes the room feel alive.
7. **High-roller room (later).** A velvet rope opens at a lifetime chip total: higher stakes,
   a poker-style game against the regulars, and a hint of the story.

Recommended first batch: 1, 2, 3 and 6. Then 4 and 5. 7 waits for a playtest of the first batch.

Each new game follows the casino's rules (DECISIONS.md, casino section): the menu draws, ranch.gd
moves chips, the house edge is printed on the lobby sign, and the result is shown, not
logged as text.
