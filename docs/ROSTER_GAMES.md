# Friends build: one game per character (owner decisions 2026-12-18 18:45)

Each game: one clear mechanic, 20-40 s, in the open world with the normal camera (no cinematic).
THE SHAPE (enforced by game/char_games/char_game.gd): she SHOWS it first, you COPY it, the same win
flourish, she follows you. Controls: MOVE (and look) plus ONE action button (E). No text: no hints,
no instructions; one short bark max; a glowing ring marks where to go. Fail is soft: instant retry,
no screen, no penalty. Test: tools/char_game_test.sh <pony> (win + fail bots, ~4 s).
Owner rule: if the game could be handed to another pony unchanged, it fails.

PLAYTEST 2026-12-20 (G1, G5, G10): every show waits till you are close and the camera frames
it; E beside her mid-game shows it again. Games ask more later (char_game.gd `tier`: 0 Day 1
and always the first pony, 1 Day 2, 2 Day 3+, a rare pony one step up): Trixie swaps more and
faster, Pinkie ducks sooner and pops more, Starlight blinks sooner, Derpy's letters fall faster
and more of them, Redheart calls more, Sweetie Belle's tune is longer, Maud's rock to be caught more times and faster,
Twilight's aim steadier, Rainbow Dash's head start shorter, Scootaloo's lip shorter. Speeds
follow the show: Rainbow Dash is the fastest pony in any game (char_game.gd DASH_TOP), every
other pony a share of it by her base_speed.

THE LOOP: explore, spot a pony, win her with her game, she follows you home, Sunny Acres places
her, paid plus a gift, the payment opens the next zone gate. Zones in order: ranch, orchard, lake,
night meadow (the Everfree ponies live in the night meadow for this build). Always 2-3 ponies
visible across the next locked gate.

BIG FINDS (a cutscene the first time you find her, then her game), spaced out:
Day 1 applejack (orchard), fluttershy (ranch, dusk); Day 2 derpyhooves (crashes into the Market
wall when you first reach town), rarity, pinkiepie, rainbowdash (dusk); Day 3 maudpie, octavia,
trixie (night meadow).

## Kept (40 of 43; 3 cut = 7%)
| pony | show trait | what the player does | owner (agent) |
|---|---|---|---|
| rainbowdash | "20% cooler", speed | the Iron Pony ("Fall Weather Friends"): a lap round the flags against her, her strength bell, a tug of war over the mud, then wings tied: she drags you round the sky on the rope and you tie, for last | A |
| fluttershy | gentle with animals, shy | three wild bunnies (green nibbles, yellow stop, red do not move), the last is Angel, who wants something first; then a cockatrice ("Stare Master"): round it to her from rock to rock while its eyes are shut, and she Stares it down | A |
| pinkiepie | pops up everywhere | her head pops out of things (the last one far too small); E before she ducks; which one rattles most; the three cups; "Hi again!" you are sitting on her head; the party cannon and the cake | A |
| rarity | A Dog and Pony Show | dig up what her horn lights (E; the big gold ones take three and somebody hears), gems hang over your head till you bring them to the cart. Eyes in the holes you left, a paw winds up over a ring and slaps: dodge and it is stuck, stamp it (E) for a gem. Then a mound runs off with the best one, or it shines in a bush, a dog in there claps a gray hand on it and is off with it under the grass: head it off. The cart goes down a hole, she WHINES, the dogs hold gems out by the armful, white flags (2026-12-25) | A |
| twilight | astronomy, her telescope | aim the camera at the 3 stars she names, in order (dusk/night) | A |
| derpyhooves | mail, and her help | letters come down in gold rings, barrels and crates in red ones; what you catch is marked apple, balloon or diamond: run by the box with that mark. Flattened, the whole bag goes up and comes down again. Then she helps: on a black thundercloud hopping after you, or behind a parcel she can not see past. All three flags up, the boxes burst, it rains letters; and one more thing: a muffin the size of a house, and her out of the top of it (2026-12-25) | A |
| scootaloo | scooter stunts, CMC | she scoots off her plank ramp over the crates, wings buzzing; you gallop up it and press E at the lip to launch; each clean jump she adds a crate (3 jumps) | A |
| sweetiebelle | singing | she sings 3 notes, each lighting a colored pad; walk onto the pads in her order | A |
| starlightglimmer | teleport magic | follow her streak and be where she comes out; two streaks, and the gray one is an equals sign; then the time spell runs it all backwards and she goes with no streak: be where she came out before; "I like... kites." | A |
| aloeblossom | spa: bubble bath | gallop onto the warm jet: it throws you sky high, steer in the air and cannonball into the bare patches; every splash whips up suds, 8 lotus candles light as the bath fills. Land on the grass and some foam goes flat | A |
| lotusblossom | "Applejack's Day Off", "Castle Sweet Castle": the steam room with no steam | be the cork: stand on the hole in the pipe as the lump of steam comes by; then two holes; then something far too big sticks at the bends, jump on it, and it leaves by the wall (or: too much steam, jump on the towels and let it out) (2026-12-27) | A |
| redheart | nurse | she calls a supply ("Bandage!"); grab the matching one off the tray, 3 times | A |
| applejack | Applebuck Season, all by herself | her two baskets on your back: she kicks the tree in a beat, the apples come down in a line, gallop under it and tip them in a tub before the baskets run over (the wormy one tips half). She drops off mid-kick and YOU buck the tree (E). Then by chance the full tub goes over the moon and lands on her head, or a row of rabbits helps itself (run at them). One last tree: every leaf and apple goes up, it rains apples, and you walk a leaning tower of them to her cup (2026-12-25) | B |
| applebloom | crusading for a mark | push the crate under the branch so she can reach it | B |
| braeburn | "Welcome to Appleloosa!" tour guide | stay close while he gives his whole tour | B |
| berrypunch | grapes | she stomps the grape tub; press E in time with her stomps, 5 times | B |
| caramel | farmhand | herd 3 loose chickens into the coop | B |
| carrottop | carrot farmer | hold E and let go in the sweet spot to pull 3 carrots | B |
| cheerilee | teacher | pop quiz: 3 questions about the valley, pick answers | B |
| trixie | Great and Powerful magician | shell game: watch the hats shuffle, pick the one with the ball | B |
| drwhooves | time, and a loop in it ("Slice of Life": flameless fireworks) | turn every hourglass before the bell; there are too many, so the bell winds you back and the you from before runs its round again beside you: do the rest, and never bump into yourself. Then two clocks to be stood on at once, by one pony (2026-12-27) | B |
| sunsetshimmer | the mirror portal | she steps into a mirror and out of another; of 3 mirrors, walk into the one that ripples | B |
| bonbon | secret agent | tail her without entering her view cone | C |
| lyra | the bench, the hands, Bon Bon the secret agent | five long strings: run through the ones that glow, hop the gray ones; then a hand of light plays a line and you do as it did, and it wants a high five (or: fetch Bon Bon's "candy" case over the alarm strings) (2026-12-27) | C |
| cloudchaser | "Wonderbolts Academy": the cloud machines and the balloon | roll a ball of cloud over the little ones till it is bigger than you (Flitter flies into it); then it is on your back: be under each pony who falls (or: a thundercloud, let go when it crackles) (2026-12-27) | C |
| minuette | "Amending Fences": the friend with the smile, a camera with a timer | get in the picture before it goes off: run to the mark beside her and STAND; then Moon Dancer has to be in it too (or: be in the air when it clicks); then the camera gets up on four pink legs and runs; then everypony. The real pictures hang on the garland behind her (2026-12-27) | C |
| soarin | "MY PIE!!!" (The Best Night Ever) | hot pies from the stand to his V.I.P. table, birds dive at the shrinking patch: a little one fills one plate, the big one two and brings twice the birds. Then all four birds carry one off together (E under it when it sags), or he fetches one himself and it is HOT (it hops from your head to your head). Every plate full: THE pie; three steps from his nose the whole flock knocks it out of the world, and you had better be under it (2026-12-25) | C |
| shiningarmor | the shield | green bolts fly in at him from the edges; you wear his bubble: get in between and they bounce off, 6 / 8 / 10 stars, then the great dome | C |
| lightningdust | whips up tornadoes | rain and storms only: run rings round her twister with the wind to wind it up, hop the barrels it rolls at you, and it flings you both into the sky | C |
| pokeypierce | pops balloons with his horn | run and jump into the first balloon: it pops and bounces you up to the next; clear the string without touching the grass, then a longer one back | C |
| spitfire | drill sergeant | she runs to a cone and freezes; you copy: run to the cone she points at and freeze, 3 drills | C |
| maudpie | rocks, Boulder her pet rock | fetch, with a pet rock: she throws him, he stays thrown, so you bring him back; then from among her other rocks (he is the one in the collar); then straight up, and you wait with his cushion and catch him 4 / 5 / 6 times by his shadow, quicker each time and then sliding | C |
| marblepie | painfully shy, "mm-hmm" | she only steps closer while you look away | C |
| limestonepie | rock farm, Holder's Boulder | gallop into the round boulder and bowl it through her stacks, the last ones racked like pins; ram the roped-off Holder's Boulder and she stomps | C |
| flitter | dragonflies (three on her flank); "Hurricane Fluttershy" on foot | run through the cattails and a ribbon of dragonflies falls in behind you (hop over it); then round the reservoir till it goes up in a spout, hopping the ducks and barrels it throws; then somepony is in it: jump and grab them. It rains frogs (2026-12-27) | C |
| milkyway | the winged milk bottle on her flank | climb onto a bottle as big as you and run: it rolls under you and does not stop when you do. Squash the strawberries laid out in a heart, then the ones that hop away; the milk goes pink, and at the end the cap blows and takes you with it | C |
| nightlight | Twilight and Shining's dad, the moon on his flank, Princess Bingo | he pushes you on a moon hung from a star: lean, let go, and stamp the squares of a bingo card you sail through, three in a row. Then his daughter's exam goes wrong over the hill and he is a cactus: swing back into him, OW, and up (or: nothing weighs anything) (2026-12-27) | C |
| pinkamena | "Party of One": her guests are a sack of flour, a ball of lint, rocks and a pail of turnips | night: look at a guest and it is only a sack; look away and it scoots for the dark. Touch one and it rides home on your back, facing you; with all four in their chairs the last chair is yours | C |
| mane_allgood | Scootaloo's mom, an explorer who studies strange creatures | track a timberwolf pup: it cannot be seen when it runs, only its paw prints landing one by one; follow them to the right bush (it shivers, two eyes in it), and the third time what comes out is not so little: hold on, lean against its bucking till it lies down and flowers | C |
| octavia | cellist | bring her the bow she lost, then gallop in the light to draw it: 16 notes, 3 phrases | C |
| vinylscratch | DJ, and Octavia | on a record nine meters wide that turns under you: run over a pad and it plays when the needle passes; hop the needle. Then Octavia joins in with a bow that sweeps the other way (or: Vinyl scratches, and it jerks back); 33, 45, 78 (2026-12-27) | C |
| cocopommel | her scarf (Rarity's gift) | the wind takes her scarf; chase it down | C |

## Cut: not in this build (Sunset Shimmer kept: owner's favorite). Shining Armor and Pokey Pierce came back 2026-12-21 with games of their own,
Flitter (lake), Milky Way (orchard), Night Light (night meadow, dusk and night) and Pinkamena (night meadow, night only, rare) and Mane Allgood (night meadow, any hour) 2026-12-22.
kerfuffle (Everfree extra). Why: time; these are the least known and the furthest out.
