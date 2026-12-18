# Encounters: every pony is a little scene

Owner, 2026-12-15: "I think we need to make encounters more unique and personality based."
Replaces the trust ring (docs/CORE_LOOP.md "Catching"), which the owner disliked in all three
plays shown, and the follow-home line ("looks a little funny").

## The rule
- When you find a wild pony she is already DOING something that says who she is. You see it
  before any UI: posing on a rock, giggling in a bush, stretching for an apple she cannot reach.
- Winning her over is joining in, her way. Each personality has its own verb: race, seek,
  sneak, fetch, wait, buck, choose. No meter to fill; the scene has its own goal and its own
  ending beat (she laughs, nuzzles, a little animation).
- Then she sets off for your ranch on her own and is waiting at the pen gate when you get back.
  Nopony follows you in a line.
- Failing is part of the scene, not a reset: she wins the race and teases you, she finds a new
  hiding spot, she wakes up and huffs off to another tree. You can come back.
- Scenes are sited on real map spots (an apple tree, the riverbank, a hilltop, the bridge), so
  the valley is where the stories happen.
- Rare ponies get a harder or longer version of the same scene, not a slower meter.

## The slate (quirk -> scene -> what you do)
| Quirk | You find her | You |
|---|---|---|
| Show-off | posing on a rock, waving you over | race her to the landmark she points at; win or lose close |
| Prankster (new) | a bush that giggles | hide and seek: find her three times as she hops between real props |
| Glutton | stretching for apples she cannot reach | buck the tree; she eats the apples that fall |
| Skittish | peeking from behind a tree | turn your back and sit; she creeps up only while you are not looking |
| Sleepyhead | asleep under a tree | tiptoe up without waking her (sneak, mind the twigs) |
| Night Owl | stargazing on a hill, at night | lie down beside her until a shooting star |
| Loner | sitting alone by the river | bring her a flower from nearby and sit a moment |
| Escape Artist | stuck in a hedge or fence | free her: a short timing wiggle |
| Social | a picnic with two friends | join the circle; one choice of what to say |
| Sparkler | admiring herself in the pond | find the gem glinting nearby and give it to her |

## Build order
1. Framework: Encounter scenes keyed by quirk; the pony's idle vignette; the ending beat;
   the walk home to the pen gate (no follow line). Quirks without a scene yet use the trust
   ring until they get one.
2. First three, picked for different verbs: Show-off (race), Prankster (seek), Glutton (buck).
3. Clips of each for the owner, then the rest of the slate.

## Built (2026-12-18, game/actors/player/encounters.gd)
Race (Show-off), Seek (Escape Artist), Buck (Glutton), Creep (Skittish), Tiptoe (Sleepyhead),
Flower (Loner). Each ends on her own happy beat (a hop, nod or laugh) before the catch moment;
a one-line toast of under 8 words says the verb the first time. Night Owl, Social and Sparkler
still use the trust ring. Clips: game/scenes/test/encounter_clip.gd --scene=<name>.

## Why it serves the story
You learn who each pony is by playing her scene, which is exactly what makes the Depot hurt
later: the pony you raced, the one who hid in the bush. Nothing here is written on screen.
