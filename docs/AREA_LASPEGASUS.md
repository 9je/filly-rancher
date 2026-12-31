# Las Pegasus (Day 10, by balloon)

Code: `game/world/las_pegasus.gd` (the place), `vegas_story.gd` (who is in it, what goes on), one file a game.
Models: `tools/blender_props/props_vegas.py` -> `game/assets/models/vegas/`, clothes in `games/` (`vg_*`).

## What the pictures show (mlp.fandom.com, looked at 2026-12-26; nothing taken from there)

From "Viva Las Pegasus" (S6) and "Grannies Gone Wild" (S8).

- THE CITY: clouds under a teal sky, pale turquoise channels between them, long curved cream bridges with yellow-green
  railings, palms. A balloon port: a round lime platform in tiers, its rim striped blue, red and rainbow, rope posts, two
  rainbow arches with purple cloud signs, moored balloons (magenta with a heart, lime with stars), somepony with two
  orange wands. Skyline: a pink castle with gold onions, an orange pagoda, a blue Ferris wheel, a gray fantasy castle, a
  purple domed theater, a tall teal tower, a magenta crystal. The resort: a stack of dark red round tiers, a bit askew,
  each ringed with bulbs, green windows. The show never shows it at night; the neon is ours.
- THE HALL: gold doors with his head on them, a rim of round bulbs. Tan walls with sandy waves, brown pilasters, tall
  arched windows, a red cornice; terracotta and cream floor with a sunburst; a teal fountain in tiers with a gold statue
  of Gladmane striking a pose. Clouds indoors, a little coaster with rainbow pieces under the ceiling, a small Ferris
  wheel, a swing carousel (teal bowls on purple ropes under a ring of bulbs), gold cloud stairs, a horseshoe-shaped stage
  door in bulbs with red curtains. A dark wood podium either side of it: Flim left (clean-shaven), Flam right (mustache).
- THE ARCADE: purple-blue and dark, yellow and green stars on the walls, brown swirly carpet; a green claw machine full
  of plush bears, ramp ball, a dance machine with a purple pony on it, a photo booth (Lyra and Bon Bon, and Dash behind).
- THE STAGE: teal-green walls backstage, planks, an olive curtain; a pink shell throne, a wooden ship, cut-out waves.
  Trapeze, a purple top hat with a gray rabbit, the Flying Prairinos (hot pink prairie dogs: tower or pyramid?), Big
  Bucks and Jack Pot's glass water tank with a gold lid. Out front blue swags, gold columns, red seats.
- HIS OFFICE: a round cream room looking down on the hall, crimson carpet, a big dark desk, a banker's lamp and on it THE
  BOX: olive-gray, a grille, a button. A plan of the whole city with his own face stuck on every building. A chrome
  microphone comes down from the ceiling into his hoof.
- GLADMANE: periwinkle coat, a huge pale lavender pompadour and sideburns, green eyes, orange sparkly bow tie, navy suit
  with teal lapels and gold epaulets. "Uh-huh-huh." "Thank you very much." "Friendship connoisseur."
- IMPOSSIBLY RICH: a tall green wig, purple jeweled glasses, a blue boa, a purple gown.
- THE CON: mornings he tells one she is being pushed out, afternoons the other. He told Flim that Flam calls him a
  mouthpiece, and Flam that Flim says he couldn't sell heat lamps to yaks. A hoof on the button; the whole hall hears
  him say so; everypony leaves; the statue comes down on ropes. The brothers get the place and start shouting again.
- THE WILD BLUE YONDER: rails striped in two blues, white cloud cars two abreast, cream lap bars, a rainbow arch over the
  gate with a cloud and a gold sun, an endless rope line. A peak, loops, a straight drop, a photo at the drop. It closes
  this week. The Gold Horseshoe Gals walk right past the line.

## The place

| Where | What | From the show |
|---|---|---|
| the port | you land; the balloon home stands there, always | platform, arches, wands |
| the bridge | 48 m, the city either side, the resort ahead | cream bridge, skyline |
| the hall | everything is off it: west the show, east the arcade, north the coaster, up his office | fountain, statue, podiums |
| the arcade | Flim's table | claw, dance machine, booth |
| the stage | Flam's show | trapeze, Prairinos, the tank |
| the Wild Blue Yonder | round the whole city, and once where it should not go | the rails, the photo |
| the back rooms | what the lights run on | ours |

One room is drawn at a time (as Canterlot). Golden hour when you come; night, neon, once the show is over.

## The story

WANT, in the first minute: Rainbow Dash, by a balloon: "The Wild Blue Yonder closes this week. I need a second."
(Applejack or Fluttershy, if Dash was sent away.) The line for it is four days long. The brothers have one gold pass,
and tore it in two when they stopped talking.

1. **The cups** (arcade). Flim's half. Watch how he cheats: first he is only fast; then the pea hops (a green spark, his
   horn); then two hats change places behind his boater; the last time it is under none of them. It is under HIS hat.
2. **The show** (stage). Flam's half. His star, Flitter, has walked out ("They said you laughed at me."). You go on. Swing,
   let go, catch; Prairinos join on your legs; the last one is a dive into a tank that somepony is wheeling away.
3. **The Wild Blue Yonder**. Lean, duck, hooves up. The city's lights stutter, a switch falls the wrong way, and the car
   goes through the theater, and through the back rooms: a wall of color jars, all plugged in, a cheerful sun on every
   crate. Then it is out in the air again. The photo at the end has you in it, screaming, and behind you the wall.
   Nopony says anything about it. (THE TURN.)
4. **The whispers**. Gladmane told each brother what the other never said. Carry it over, when he is not looking.
5. **The High Roller Hustle**. You are Impossibly Rich. He brags; your hoof is on the button; let go whenever he looks. In
   the end he finds out. He is so pleased with himself that he says all of it again, into his own microphone.
   The whole hall heard. Everypony pulls on the ropes.

WHO CHANGES: the brothers. They begin at two podiums and end at one. And Flitter, who is not laughed at.

WHO COMES HOME: Flitter, and only she. Heart over her from the moment you see her (as everywhere, `can_win`).

THE CHOICE, by doing, with nopony there: the big switch in the back rooms. Down: the color goes out of the pipes, over the
roofs and home; the city goes dark, and the coaster has had its last ride. Leave it up and walk out: the lights stay, and
the brothers send your cut every third day, in an envelope with a sun on it.
In the valley: a warm line over the hills by night to the west, or none and more stars; and the envelope.

LATER: (a) three days on, the Yonder's last night, backwards, with Granny in the front row (or, dark, pushed by
everypony). (b) After that the Gladmane contest: five of him, and the real one comes third.
The last night is a chase (`vegas_coaster.gd` LAST): Gladmane comes after you in a car of his own with the till's money bags.
Lean out of the way of his shoes, lean in for a bag, catch stars; three signs take his hair to pieces and the last puts it on
your head. He takes the wrong switch, and leaves by the front doors, bald. 20 bits a star, 45 a bag, and the hair is yours till
home. In the contest his mustache falls off in the second round and he hops after it; from then on the hop is in the act.

CARRIED ON: the box. On the night of the heist it calls one guard away in his voice.

## Small finds
Lyra and Bon Bon in the booth and who is behind them; a rabbit in a hat; the pink shell; a plan with his face on it; one
brown hat in the lost and found; a claw machine that says its odds; nachos and carrot soup; the dance machine.

## Rules kept here
- A try at the cups costs 5 bits if you miss (the prompt says so), and after 25 in a night it is on the house. Nothing here
  can empty a purse. The claw: 2 bits, 1 in 5 wins 8, and the prompt says that too (test_vegas.gd counts it).
- What to do is seen: the spark, the bar that lights when you can reach it, his eyes on the floor as a pool of light.
- Every bulb is one material (`m_vegasbulb`): one number dims the whole city.
- Nopony names Sunny Acres here. There is only the sun.
- The sky is teal by day as in the show; violet and dark by night, so that the bulbs are the light.
- The guests are its own (`TOURISTS` in gala_folk.gd): visors, caps, cameras, holiday shirts, paper flowers, a bellhop.
  Two are bareheaded on purpose: they are in the contest and get a pompadour.
- A body is put together on a worker first (vegas_story.gd `may_step`, PonyVisuals.at_hand) and gets her clothes a frame later.
- What Gladmane's hair does, it does through gala_folk.gd `hair_at`: from how it sits on him, never by its own rotation.
- The color in the jars and in the pipes is as strong as paint and lights the back rooms by itself. In the pipes it goes one
  way: to the switch, and up.

## Everything that is said (captions only; no voices were made)

Dash, or Applejack or Fluttershy: "You! The Yonder closes this week. I need a second!" / "There's a coaster closing. It seats
two. Coming?" / "The Wild Blue Yonder closes this week. I need a second." / "...It seats two." / "Las Pegasus! Nopony's ever lost
here." / "Las Pegasus. Hold on to your bits." / "Told you we'd be back." / "Here we are again." / "The Yonder's behind that. Come
on!" / "It's behind the big one. Come on." / "The Yonder. Two seats." / "So we get both halves. Easy." / "Watch his horn." /
"She swings great." / "Flitter. You have wings." / "One half. Now his brother." / "One half. Now the one with the hats." /
"That's a whole pass! Yonder! Now!" / "That's a whole pass. To the Yonder!" / "Four days, my tail. Hold on!" / "Bar's down. That's
that, then." / "You can see your house from here. Don't look." / "Don't look down. Or do. It's nice." / "Hooves up or it doesn't
count!" / "Hooves up! That's the rule!" / "It was supposed to go LEFT." / "That's the BRIDGE!" / "That's the bridge. That IS the
bridge." / "AGAIN! We're buying that one." / "I never want to do that again. Again?" / "Those two carry his every word. Let's give
them some." / "The hall. And not a word near Gladmane." / "How impossibly rich do you need her?" / "There was a light on. Behind
that poster." / "You go. I'll watch the door." / "Everything's out! ...What did you DO?" / "Everything's out. ...What did you
do?" / "Anything?" / "Balloon's out front. Ready when you are."
Last night and after (and vegas_story.gd BACKWARDS): "Keep the hair. It suits you." / "Last night ever. We're doing it backwards." / "Backwards. My idea." / "Backwards. It wasn't my idea." /
"You can't see what's coming. It's better." / "It went left. It always goes left now." / "And that's it. It's shut." / "It's been
closing every week since I was a filly." / "Home? I'm all shook up." / "It's a Gladmane contest. Nopony won't enter." / "Look
who's back." / "Second! The real one came third."
Gladmane: "Welcome, darlin'. Whatever you want, we've got it." / "Four-day line, sugar. Unless you've got the gold pass." /
"Brothers. Breaks my heart. Thank you very much." / "Slow down, sugar! ...Thank you very much!" / "Whisperin', sugar? I collect
those." / "Sugar, I hear with my hair." / "Now whose little secret is that?" / "Miss... Impossibly Rich, is it?" / "Sit anywhere.
You want to know how it's done?" / his five brags (vegas_brag.gd LINES) / "Blah blah, sugar, blah." / "Ain't that right, Miss
Rich?" / "You follow me, Miss Rich?" / "...You all right, sugar?" / "That box do that a lot?" / "Somepony ought to fix that box." /
"Must be the wig, sugar." / "A hoof on the button! Oh, that's GOOD." / "So what? Who'd believe you?" / "I LIED TO THE BOTH OF 'EM!
UH-HUH!" / "...This thing's on?" / "Never met him, sugar." / "THIRD?"
Flim: "I've half a pass! Tell HIM that!" / "Step up! Find the pea, win the pass!" / "My half's right here, friend! Just follow the
pea." / four "Which?" / four after a guess (vegas_cups.gd) / "Everypony cheats, friend. Nopony looks up." / "He told me you
called me a mouthpiece." / "He only brags behind that door. To money." / "All together, brother?" / "Mares and gentlecolts!
Gladmane..." / "Candles! By candlelight, brother!" / "Your cut, friend. Every third day."
Flam: "I've the other! Tell HIM that!" / "You there! Can you swing?" / "Full house, and my star's walked out! Do you swing?" / four
at a fall (vegas_show.gd) / "They're soaked! They want it nightly!" / "And for our NEXT act--" / "He told ME I couldn't sell a heat
lamp to a yak!" / "...I sold NINE." / "...has left the buildin'!" / "Who is the REAL Gladmane? Nopony cares! Best one wins!" /
"Uh-huh!" / "Uh-HUH-huh!" / "That's him! That's HIM!" / "They love it anyway!" / "Second, the filly! And third... you, with the
mustache."
Flitter: "I quit. They laughed at me." / "They laughed WITH you. How'd you do that?" / "...Nopony ever checked." / "I flew. It's
much quicker." A pony in the line: "Back of the line! We've been here since Tuesday." The whispers: vegas_con.gd ROUNDS.
The guests, when you come near (vegas_story.gd GOSSIP): "We came for the weekend. What month is it?" / "I'm up two bits! I'm down
four hundred." / "The nachos are free. The soup isn't." / "I came on vacation. I work here now." / "Is it night out? They took the
clocks." / "It's about to pay. It's been about to since spring." / "Shh. I'm winning." / "It wants a fifth hoof." / "I'm holding a
place for my grandson. And his."
