# Friends build: 48-hour plan (owner, 2026-12-17 evening)

Goal: a build the owner hands to friends on **2026-12-19 evening**, from branch `core-loop`. It
must be ready by the morning of the 19th, so the owner has a day to play it.

Owner's bar: "the map to be spotless... the new gameplay loop and for it to be fun and interesting:
good scenery, spawns, sounds, dialogue, whatever it takes."

## Scope call
**The build is Act One, played to a high polish:** Days 1 to 3, about 45 to 60 minutes. It ends
on a "to be continued" card.
- Act Two, the endings, and CORE_LOOP phases 4 to 6 are not built on core-loop. Half-building
  them in 48 hours would make the whole build worse.
- Better a first hour that feels finished than a week that doesn't.

## Gaps found while planning
- **Cutscenes:** the nine pony cutscenes only run in the test stage, and nothing in the game plays
  them.
- **Uncommitted encounter work:** RACE / SEEK / BUCK sits uncommitted on core-loop, in
  encounters.gd and edits to hunt.gd, player.gd, follower_line.gd, pony.gd, ranch.gd and
  rnl_world.gd.
- **Broken tests:** bots and the beam-catch tests are broken by the hunt (known since
  2026-12-15).

## Acceptance (how "done" is shown, not claimed)
- **Map:**
  - A fly-over render grid of the whole valley: every clearing, the square, the ranch, the edges,
    at noon and dusk.
  - Every defect listed with a frame, fixed, then re-rendered.
  - Then an independent reviewer pass on fresh renders, briefed to the stylized toon bar.
- **Loop:** a minute-by-minute script of the first hour, then a real-input play recording of it.
  No stretch over 2 minutes with nothing to do, see or hear.
- **Sound:**
  - every area has its own ambience
  - footsteps change with the ground
  - every pony scene, pickup and delivery has a sound
- **Dialogue:** every townspony the player meets in Act One has lines that fit who they are; no
  placeholder text anywhere (grep for TODO/placeholder strings).

## Night 1 (2026-12-17 -> 18), in order
1. **Map audit and fix.**
   - Render the grid. Fix:
     - ground textures (the square's floor)
     - seams, floating and sunken props
     - empty or samey stretches
     - edge walls
     - pop-in
   - Dress dull areas with scenery that gives each place a look.
   - Re-render, then the independent review.
2. **Cutscenes in the game.**
   - Each named pony is found somewhere worth finding in the valley. Walk up, her scene plays,
     she follows you home.
   - Each plays once (saved), holding a key skips it, the player gets control back cleanly, and
     the scene picks a clear spot if hers is blocked.
   - Check: one in-game clip each, looked at.
3. **The first hour.**
   - Write the minute-by-minute script.
   - Place the spawns along it: named ponies and Drifters where the route and the scenery lead.
   - RACE / SEEK / BUCK: tested and in, or switched off.
   - Townspony dialogue pass.
   - Ambience and footstep surfaces.
   - Then play it on real input and fix every dead stretch.
4. **Stability:**
   - parse sweep
   - fix the broken tests
   - a 20-minute real-input chaos run (not the 5-ending bot)
   - every crash and soft-lock fixed

**Morning page:**
- before/after map renders
- in-game cutscene clips
- a recording of the first-hour route
- a Linux build to play (./play.sh)

## Day 2 (owner plays, sends notes), Night 2 (2026-12-18 -> 19)
5. The owner's notes, worst first.
6. **Take-9 cinema fixes** (table in docs/playtest-2026-12-16-cinema.md):
   - Fluttershy's tail
   - Trixie's plume and horn shot
   - Maud's camera and boulder
   - Rarity's fabric
   - Rainbow's legs
   - Applejack's first scene rebuilt
   - Pinkie's voice
7. **"Later visit" scenes:**
   - Fluttershy's bunnies
   - Maud and Pinkie's seagulls
   - Applejack's APPLE.MOV
8. **Tuning menu** (F9, debug builds only), if the owner's notes call for tuning.
9. **Ship:** Windows export, then a smoke test on the Windows VM (boot, new game, a cutscene, save
   and load, the ending card), then a zip in build/friends-2026-12-19/.

**If behind, cut in this order:**
1. item 8
2. the later-visit scenes from the bottom of the list
3. the smaller take-9 fixes

Never cut: the map, the first hour, stability, shipping.

## Working rules
- **Agents (owner, 2026-12-17: "use subagents, speed up, just monitor usage"):** up to 3 Opus
  5.5 worktree subagents at once on independent items, e.g. map fixes by area, the dialogue pass,
  sound, the stability run. I review and cherry-pick each one. Fable only for the independent
  render review. GPU work stays serialized through gpu_run.sh: agents queue their renders and
  never run their own weston.
- **Usage watch** (tested 2026-12-17):
  - Run `claude -p "/usage"` from $CLAUDE_JOB_DIR/tmp (prints the session and week percentages),
    or read `~/.claude/usage/latest.json` (written by the status line on every reply).
  - Check before each agent launch and every hour.
  - **5-hour window** (owner, 2026-12-17):
    - Run flat out (up to 3 agents) until 90%. From 90%, launch no new agents; running ones
      finish.
    - At 95%: stop and idle until the reset time /usage prints. Wait on that clock with one sleep
      to the reset (no polling loop), then go flat out again.
  - Keep the week under 60% by the end of night 1, so night 2 and the ship day have room. At
    7 pm on 2026-12-17 it stood at 25%.
- **Look at renders:**
  - look at renders and clips, not only tests
  - batch GPU renders
  - review is token-lean: 2 to 4 frames per issue
- **Commits:** parse sweep before each commit. Progress goes in docs/PROGRESS.md as it happens.
- **Branches:** commit on core-loop. Merging to master and pushing wait for the owner's go.
