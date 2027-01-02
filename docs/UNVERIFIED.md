# UNVERIFIED (owner's rule, 2026-12-31: not reproduced the way a player hits it = never called fixed)

Leaves this list only when it was reproduced with real keys, has a rule or test that failed before, passes after, and the soak was clean. The nightly soak and docs/REPEATS.md work through it.

## From docs/playtest-2026-12-24.md

| | Your words | So far | Reproduced / proof |
|---|---|---|---|
| P1 | Update worked it didn't restart it just opened a new one on top of it | only read in code | |
| P7 | Game crashed after opening cutscene | played 01-02, nothing: still to try on real Windows | cold new game on the exported Linux and Wine builds, 3 x 150 s with pauses in the scenes, plus 10 soak runs from the start: no crash |
| P8 | Screen quality also looked worse than before mayor mare voice lines stacked on top of each other | partly seen | |
| P9 | Ensure we're not gonna run into the same crashes later | only read in code | |
| P10 | Crash is most important full stop we can't fucking play | only read in code | |
| P15 | Tumble voice is a literal robot it sounds like Siri it's real bad | only read in code | |
| P20 | Raimbowdashes game sucks too many environmental things blocking you hard to beat her her voice is worse than before | played 01-02; her voice is for the owner's ear | human_games at 3 spots, 2 skills: won in 51 to 77 s, never stuck, view blocked under 1.3 s in all |
| P29 | The movement intertis just when walking is annoying bhopping also a bit too hard | only read in code | |
| P32 | The seagull you follow and fly has shiity animations sound and movement | partly seen | |
| P34 | Her animation was bugged in the pack sand minigame | partly seen | |
| P47 | Tbh I feel like all games are unfair they should all be side rarity quest is weird too we already got her and it's quests again idk | played 01-02; for the owner to judge | one sitting a day, 2 days after she moves in, said as "part 1 of 3"; at most one new one a morning and evening |
| P55 | Sheet music on stand is clipping and I would appreciate an Octavia overture song reference instead of the classic song | partly seen | |
| P59 | Train noises read as scary and suspenseful not train | only read in code | |
| P74 | Deep everfree monsters are hard to dodge! Can look a little better too | played 01-02, nothing changed; how hard is for the owner | human_wood: wolves run past, stopped for, fled from: never caught; bridge 6 of 6 |
| P78 | Deep everyfree had no real story it needs depth all other areas need more depth | only read in code | |
| P79 | Getting the flutterhsy bunnies were hard | FIXED 01-02 (9d9a129f) | a frightened one was off again 0.1 to 0.35 s after a green ring, 4 times in 5 s; now yellow for 0.55 s first; frights in 6 games 11 to 1, charging still 12 % slower than sneaking; test_fluttershy_bunnies |
| P91 | Rate catch the full screen ones all laggy | only read in code | |
| P105 | I thought crystal room didn't make it in idk if that puzzle is solvable it's not super clear I don't want to make anything I said was hard too easy just needs to be clear... | FIXED 01-02 (d4cc76dc) | at the last gem the lens looked at the floor, 46 to 56 degrees off: never lit in 60 s by either skill, now 2.2 and 2.3 s (human_caves --from=16); test_camera_lift. Not seen in a picture |
| P114 | Games stay out of walls and houses, and about 35 trees, pots and rocks were cleared to make room. - i worry you made the game map less interesting we need a good balance ... | only read in code | |
| P117 | say which day of three you are on." - we have more than 3 days | only read in code | |
| P118 | The gray spreads smoothly from Sunny Acres instead of in patches. - we also gotta maek it make more sense why is us getting rid of ponies making the town gray doesnt make... | partly seen | |
| P119 | oh the pony with the dog and bush minigame alst night got us stuck it was tough to beat with environment bt eventually it glitched out somehow and we got stuck in the air... | played 01-02, could not be reproduced | Mane Allgood at 3 spots; Esc, mashing, nightfall, walking off, save and load in mid ride: always won, at most 1.1 s in the air (games_broken_probe) |
| P121 | after day 10 things stopped really happening | played 01-02 | something on offer every day to day 22; gaps of up to 3 minutes on day 12 and 8 on day 16 |
| P124 | build out the story more, make the cutscenes make more sense with the story | partly seen | |
| P127 | the story unfolds really fast and none of it's clear | partly seen | |
| P128 | Like the whole tag thing I never even understood | partly seen | |
| P129 | I don't know how we're supposed to get the good ending if we have to kill ponies to move forward | reachable, shown on the card | good ending on day 16 for the usual player (calendar; the jobs written into the save, not played); ending_probe ran it whole |
| P130 | every cutscene or animation needs work in some way or another | partly seen | |
| P131 | some models still not sized properly and looked kind of weird | only read in code | |
| P134 | make the map bigger and do more things, keep the game running smooth | partly seen | |
| P135 | assets flickering. That's still happening throughout | partly seen | |
| P136 | issues with space | open | |
| P137 | We need balance and difficulty, really make it smooth and actually fun to play | partly seen | |
| P138 | a lot of things invisible to us that we're working around | one FIXED 01-02 (d4cc76dc) | the Crusaders' taffy puller, 1.8 m, hidden and solid while their present is out; every solid at 4 hours of days 3, 8, 13, 18: no other; test_crusaders. Trees and props drawn in bulk: 9 spots of solid_probe not looked at |
| P139 | A balanced story with an ending that unfolds better. Maybe slightly slower | partly seen | |

## From docs/playtest-2026-12-26.md

| | Your words | So far | Reproduced / proof |
|---|---|---|---|
| Q1 | tumble voice needs more work | OPEN: three voices sent for the owner to pick by ear (playtest/2026-12-26/tumble/) | |
| Q2 | weird dialogue pacing | Changed and timed (test_voice_timing, test_talk_and_cuts): one pony talks at a time; the next words 0.4 s afte | |
| Q5 | wall to other sea triggered cutscene with pony in the locked area after cutscene you can walk through walls | Fixed, tested: the hill took you across from up to 15 m beside the tunnel; now only the tunnel does (crystal_c | |
| Q6 | ahility to walk through walls disappeared shortly after | The same cause as Q5: it ended when you happened back over the line | |
| Q11 | Cutscenes triggered before twilights game finished | Fixed, tested: a won game counts as on till its ending is over, and every scene waits (test_encounters) | |
| Q12 | Derpys game happened with no cutscene did we lose it | Fixed in code (e9dc179c): she crashes first; her visit and game wait for it (happenings.gd). It was still ther | |
| Q16 | Seeing a catchable pony but not triggering something or knowing what to do is annoying happened twice now | Changed: stand by any pony who has not begun and E with her name begins hers; and standing by her things count | |
| Q19 | Cameras changing several times in a short period in several cutscenes looks bad | Changed: a cut to nearly the same view is a glide; three cuts in five seconds fail a test (8 scenes did, 0 now | |
| Q22 | You should be able to make your custom character more filly like | Changed: filly, mare or stallion for all three kinds, looked at on film | |
| Q23 | Twilight is the only one who talks in the pen and lots of repeats dialogue | Changed: they speak strictly in turn, no line again till she has said them all, kept in the save (test_pen). 3 | |
| Q26 | Where's appleoosa train | Fixed: the station was held back to Day 11 with the stories, so nothing stood by the rails. It is there from D | |
| Q33 | Walking in water sound bad | Changed: recorded splashes, one a step, 9 dB down, no dry hooves under them. For the owner's ear: playtest/202 | |
| Q35 | Twilight needs more vocals in pen I think I said that alr | Changed: 13 new lines, 18 in all; sent for the owner to hear (playtest/2026-12-26/twilight_pen/) | |
| Q37 | Applejack wouldn't shut up during fluttershy move the bunnies part | Fixed in code: world/calls_you.gd, all nine story ponies call twice at most and never over a game, a story or  | |
| Q38 | The color changing pony you find didn't make sense before and didn't make sense jow | Fixed, taken to be the gray pony in the Everfree (they do not remember which): her color is seen running into  | |
| Q42 | Constant winning s oi t them being immediately forced into the next | Changed: after a game nothing begins by itself within 24 m; E beside a pony begins hers at once (test_encounte | |
| Q44 | that was the end of our testing we were too tired and game was a bit boring with the spread out ponies and then randomly a ton of ponies on you one after another | Better, measured (the same six played stretches of Days 1 to 5, about 67 minutes each time, human_days.gd --pa | |

## Seen by the bots, not reproduced

A pony in your line shakes as she walks past the pens (Caramel 15 degrees, Cheerilee 14, Milky Way, Lyra, Pinkie Pie 1 to 2; 2027-01-02). Two and five led there on the real keys for 283 s each: none (`game/scenes/test/line_shakes.gd`). Not fixed.

## Seen in a film or picture, not yet replayed by hand or by the soak

P2 P4 P5 P6 P11 P12 P13 P14 P16 P17 P18 P19 P21 P22 P23 P25 P28 P30 P31 P33 P35 P37 P38 P39 P40 P42 P43 P44 P45 P48 P49 P52 P53 P54 P56 P57 P60 P61 P62 P63 P64 P65 P66 P67 P68 P69 P70 P71 P73 P75 P76 P77 P80 P81 P83 P84 P85 P86 P87 P88 P89 P90 P92 P93 P94 P95 P96 P97 P98 P99 P102 P103 P107 P109 P111 P112 P113 P115 P120 P123 P132 P140 P141 P142

Q3 Q4 Q7 Q8 Q9 Q10 Q13 Q14 Q15 Q17 Q18 Q20 Q21 Q24 Q25 Q27 Q28 Q29 Q30 Q31 Q32 Q34 Q36 Q39 Q40 Q41 Q43
