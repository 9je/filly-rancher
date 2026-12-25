# The last stretch: from the big discovery to the credits

One page. Details: docs/REVEAL.md, docs/HEIST.md, docs/IMPROVEMENTS.md. Days as the player counts them.

## The way there
| When | What | What starts it | What must be understood |
|---|---|---|---|
| Day 9 to 12 | **The discovery** (first_sight.gd, three ways in) | 8 sent: a gold ticket. Few sent, but clues: a light at the mail wall. Else you follow the one you sent | The house with the smiling sun is the front of a color factory. That is where they went |
| Same night, her office | **The choice.** Sit down, or walk out | One prompt each. No timer | Sit: you are paid, you go on. Walk out: you stop it |

## The two roads
| | Saving (walked out) | Evil (sat down) |
|---|---|---|
| Day by day | Spike's plan in the barn: six jobs, one a day. A friend you sent does not come; you do hers alone | Six "improvements", a straighter road, more ponies sent. The valley loses its color |
| Big night | From three jobs: into the works, open the pens. The Mayor says hello | |
| Then | She comes to tea. The ones you brought out build houses down the road | Tumble goes (from 6 sent). Nopony left and 8 sent: Spike is on the step with his bag |
| **The end** | Any night after tea. Five friends jam the belt, the Mayor goes under her own press, it begins to swallow: run. **The house goes in after you** down to its front; all the color comes back up; hundreds of tags rain down; the lost run past you once and go up; the sun falls off and lies there upside down. Morning, whoever you still have, the names | The door stands open. **Go in**: you are the jar on her sill. **Or let her go first** ("after you"): you have her place. Then the sun on a chain takes your own house, the same house comes up where it stood, and then everywhere. Somepony new sees your Day 1. The names |
| After it | Free play. The front stays, the sun lies in the grass, Sunny Acres is a real home from now on | Title screen. Continue is the morning at the open door, so both of its ends can be seen |

Code: `world/the_fall.gd` (saving), `world/more_acres.gd` (evil), `ui/end_credits.gd` (The End and the names, first the player's own ponies by where they are now).

## "Can I still get the good ending if I sent some?"
Yes, always, until Spike himself has gone. Nothing counts against you but the ones who are missing: their job is done alone, their name is under "In the rainbow", they run in it at the end.
- Somepony who sat down is called to the covered board in the barn after 2 and 8 sent, or 2 and 6 days, and after 9 days every day (card "Spike is hiding something"). From under the sheet: "You can still stop, you know." / "It's not too late. For the others."
- Pull the sheet off: the saving road, from wherever you are. "Nopony goes up again."
- The lock is Spike's walk to the door, and that is slow, long, and can be turned round.

## What pays off
| First days | At the end |
|---|---|
| Day 1: the camera goes up the house to the smiling sun, five notes | Saving: the same shot, the notes run down, it shakes. Evil: the same shot for somepony new |
| The tag with the sun round the neck of everypony you send | Saving: hundreds rain out of the house. Evil: held up to the lens till the sun fills it |
| "Where do they go?" | They run past you in the rainbow, once |
| The house next door | It was only ever a front; or it is every house there is |

## What can hold it up
Nothing waits on a clock but the time of day. Every film can be skipped (hold Esc) and ends in the same state. A night's work that goes wrong is offered again. The saving end is saved the moment you are out of the door; the evil end is never saved, only the morning before it.
