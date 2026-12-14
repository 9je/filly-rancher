# Story structure (OVERHAUL M4)

Written before the code, as the brief asks. It builds on docs/GAME_BIBLE.md (what is there) and
docs/audit_story_notes.md (what is wrong). STORY.md stays the source for characters and lore.

## 1. The week, act by act

The story clock is the day (dawn to dawn), not the delivery count. Each act opens at a dawn,
so a player who rushes deliveries cannot skip the build-up, and a player who dawdles still
gets the turn on schedule.

| Days | Act | What it should feel like | Requisition | Chapter |
|---|---|---|---|---|
| 1-2 | **Act One: Sunny Acres** | Cozy, generous, funny. The town likes you. | 0, then 12 | SUNNY |
| 3-5 | **Act Two: Small Wrong Details** | Still sunny, but the town is a beat off. The quota bites. | 30, 55, 90 | WEATHER from Day 3 dawn |
| 6 | **The Lottery** | Tumble is chosen; everyone is thrilled except her. | 140 | WEATHER |
| 7 | **Color Day** | The open house, the Window, the choice. | 220 | CONTACT at dawn, then COMPANY or RESISTANCE |
| 8+ | **Act Three** | The path's consequences, the climax, an ending. | path rules | COMPANY / RESISTANCE |

Change from today: WEATHER starts at Day 3 dawn (it is now "3 deliveries", which a fast player
hits in the first ten minutes). The invitation moves from Day 4 to Day 5 so the Lottery has a
day of its own before Color Day; the invitation still also needs 2 Blooms.

## 2. Beat sheet

Each beat: when, the channel (T talk, L letter, W world, C camera), and the one thing it plants.
"Required" beats are on the objective card or fire by themselves; the rest are optional colour.

### Act One (Days 1-2), cozy

| Beat | When | Ch | Plants |
|---|---|---|---|
| Marigold's arrival, the Scoop | Day 1, first minute | T (3 boxes) | The program is a kindness. |
| Fennel's first pen, the treat pouch | Has the Scoop | T | "A pony who's happy long enough..." |
| Tumble finds you | Fennel met; she walks up herself | T + W | The friend the week is about. |
| First Bloom | A penned Drifter Blooms | C | Blooming is the best thing that can happen. |
| Derpy's crash | First sky show, ~3 min | C | The valley is funny and alive. |
| Marigold explains the Depot | 1 pen and 3 catches | T | Deliveries brighten the rainbow. |
| First delivery: the sparkle goes up into the rainbow | Every delivery | W | Colour leaves with the pony (true, and seen). |
| The welcome postcard | Dawn after a delivery | L | "Printed and posted by Intake" (the lie, labelled). |
| Collector walk-by (no words) | Day 2 afternoon | W | Grey coat, clipboard, a stop at your fence. |

**Early "something's off" plants (only make sense later):** the postcard footer; the rainbow
brightening per delivery; the Collector's silence; Fennel's "you'll see that too"; Pip saying
the Academy mail is always dry.

### Act Two (Days 3-5), small wrong details

| Beat | When | Ch | Plants |
|---|---|---|---|
| Employee Appreciation Survey: name your special pony | Day 3 dawn | L | You will be asked for her later. |
| Fennel's postcard wall (Clover) | Day 3+ | T | Same card six years. |
| Pip and the dry Academy mail | Day 3+ | T | Nopony comes back down. |
| Bramble's Rainbow Dye shades | Day 4+, 3+ deliveries | T + W | The shade names match ponies you gave. |
| The first Collectors' visit after a miss | First missed Requisition | W + L | They take your best, and say thank you. |
| Night carts on the lift | Day 4+ nights | W | Heavy going up, light coming down. |
| Tumble will not go near the Depot | Day 4+ | W + bark | She knows something. |
| **The Factory names one of yours** (Priority Requisition) | Day 5 dawn (Survey pony, or your best if none) | L + W | The loved pony is the one they want. |
| The invitation and the Lottery | Day 5+, 2 Blooms | T (3 boxes) | Tumble is drawn. |

### Day 6, the Lottery

| Beat | When | Ch | Plants |
|---|---|---|---|
| Tumble hides under the porch | Invited | T | "Hoof-shake promise." |
| The town congratulates you | Day 6 | barks | Everyone is happy for her. Too happy. |

### Day 7, Color Day

Unchanged from the bible (R.0 to R.10), with the window dialogue cut to 3 boxes then the choice.

### Act Three

Unchanged in shape. Fixes: Rescue-path players no longer get Company mail (chapter gate is
exact for COMPANY letters); "Find Static at night" becomes "Find Static by the road".

## 3. The five endings, earned across the week

The ending function (systems/endings.gd) reads the path, the climax, and from M3 the whole
week's named ponies given.

| Ending | Condition |
|---|---|
| The Brightest Rainbow | Factory path, Jubilee lever, fewer than 5 rescued |
| Gray Gold | Factory path, Jubilee lever, 5+ rescued (Blooms after signing) |
| Lights Out | Rescue path, lever, 20 net rescued, 3 allies, Clover, **4 or fewer named ponies given all week** |
| Half Light | Rescue path, lever, anything short of Lights Out |
| Placement | Rescue path, Heat 100 at a collection day |

M4 adds: each ending's results card shows the week (named given, Collectors' visits). The
requirements for the better sibling are shown BEFORE the climax too, on the objective card's
detail line, not only after.

## 4. Dialogue cuts

Target: total player-visible words from about 5,350 to about 2,650 (50%). Conversations
2,199 to about 1,000; letters 1,600 to about 800; toasts and the rest trimmed where they
narrate the horror.

Rules for every line (brief 5c):
- It characterises, delivers a clue, or creates dread. Anything else goes to `_archive/`.
- At most 3 boxes in a row before the player chooses or moves.
- Nothing important lives only in dialogue: it is also on the objective card or in the world.
- Nopony names the horror. When things go wrong, lines get shorter and stranger.

Voices:
- **Marigold**: sunny corporate. Exclamation marks, programme words, never a straight answer.
- **Fennel**: dry, few words, farmer's understatement. Warm only about Clover.
- **Tumble**: a foal. Short, bouncy, literal; scared shows as smaller words.
- **Pip**: chatty courier, over-shares about mail, notices patterns, laughs them off.
- **Bramble**: merchant patter, numbers, prices; nervous when it gets real.
- **Static**: clipped, practical, no jokes.

Cut list (by conversation; longest first): marigold_arrival 6 to 3 boxes; marigold_depot 5 to 3;
fennel_first_pen 5 to 3; tumble_meets 5 to 3; fennel_postcards 5 to 3; factory_window 6 to 3 +
choice; fennel_recruit and static_first 4 to 3; marigold_invitation + tumble_lottery 7 to 4.
Lines that name the horror outright (audit_story_notes.md (a)) are rewritten to innocent words
or cut. Letters over 8 lines are cut to 8 or fewer.

## 5. Order of work

1. Day-based acts: WEATHER at Day 3 dawn; the invitation Day 5; the Priority Requisition on
   Day 5 dawn; act-two clue talks gated by day.
2. Dialogue and letter cuts (one pass over every file; old text to `_archive/dialogue_m4/`).
3. Plants in the world: night carts on the lift, Tumble avoiding the Depot, dye names.
4. Rescue-path mail fix, Static's objective wording, dead references.
5. Prove it: skipper bot (skips all text) still finishes knowing where to go; optimizer week.
