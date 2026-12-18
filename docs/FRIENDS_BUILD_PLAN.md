# Friends build: 48-hour plan (owner, 2026-12-17 evening)

Goal: a build the owner can hand to friends on **2026-12-19 evening**, from branch `core-loop`.
Ready by the morning of 2026-12-19 at the latest, leaving a day for the owner to play it and for fixes.

## The big gap found while planning
The nine pony cutscenes (Derpy, Maud, Fluttershy, Rainbow, Trixie, Octavia, Pinkie, Applejack,
Rarity) only run in the test stage. **Nothing in the game plays them.** Wiring them in comes first.
Also uncommitted on core-loop: the RACE / SEEK / BUCK encounter work (encounters.gd and edits in
hunt.gd, player.gd, follower_line.gd, pony.gd, ranch.gd, rnl_world.gd). Finish and test it, or
switch it off; don't ship it half-done.

## Night 1 (tonight, 2026-12-17 -> 18), in order
1. **Cutscenes in the game.** Each named pony is found in the valley; walking up plays her scene,
   then she follows you home. Plays once (saved), holding a key skips it, the player gets control
   back cleanly, and the scene picks a clear spot if hers is blocked.
   Check: real-input runs reaching all nine ponies; one recorded clip each, looked at.
2. **RACE / SEEK / BUCK:** test, then commit, or put behind a flag.
3. **Take-9 cinema fixes** (table in docs/playtest-2026-12-16-cinema.md):
   - Fluttershy's tail in the hedge
   - Trixie's plume and wider horn shot
   - Maud's camera and boulder
   - Rarity's flying fabric
   - Rainbow's leg shading
   - Applejack's first scene rebuilt without the hurt leg
4. **Tuning menu** (F9, debug builds only): bounded sliders for the hunt, speed and economy
   numbers, with reset and "copy values".
5. **Stability:** parse sweep, focused tests, a 20-minute real-input chaos run (no 5-ending bot);
   fix every crash and soft-lock found.

**Morning page:** in-game clips of the cutscenes playing, the take-9 finals, and a Linux build to
play (./play.sh).

## Day 2 (owner plays, sends notes) and Night 2 (2026-12-18 -> 19)
6. Owner's playtest notes first, worst first.
7. **"Later visit" cutscene slot,** then its scenes in this order (stop when time runs out):
   1. Fluttershy brings her bunnies
   2. Maud and Pinkie's "flock of seagulls"
   3. Applejack's APPLE.MOV
8. Pinkie's voice lines.
9. Town square ground and map pass.
10. **Ship:** Windows export, then a smoke test on the Windows VM (boot, new game, a cutscene,
    save and load), then a zip in build/friends-2026-12-19/.

**If behind, cut in this order:** 9, then the later-visit scenes from the bottom of the list (7),
then 8. Never cut: 1, 5, 10.

## Working rules for the run
- One Opus 5.5 worktree subagent next to me at most, on an independent item (the tuning menu, or
  the stability run while I do cutscenes).
- Look at renders, not only tests; batch GPU renders; parse sweep before each commit.
- Progress goes in docs/PROGRESS.md as it happens; notes on what changed for the owner go on the
  morning page.
- Commit on core-loop. Merging to master and pushing wait for the owner's go.
