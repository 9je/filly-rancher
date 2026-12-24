# Rules for a helper building one piece (2026-12-24)

- Worktree only: `git worktree add .worktrees/<name> -b wt-<name> core-loop`. Assets are partly gitignored: see how .worktrees/ground or .worktrees/stage got theirs. Never write into the main checkout, never push or merge.
- Never ask the owner; make the call and list it in the report.
- THE OWNER IS PLAYING A GAME ON THIS PC. No GPU renders, no xvfb or llvmpipe renders, till the parent session says so. Headless Godot only (`tools/bin/godot-4.7.2 --headless`), one at a time, always `nice -n 19`, always with XDG_DATA_HOME in your worktree's scratch (never the real game folder), never a relative --log-file. Blender: only tools/bin/blender/blender, background, nice -n 19, no Cycles.
- Write a probe in game/scenes/test/ that plays every part with real keys (late, not dead straight, as a person does) and can save frames; run it headless for the logic; give the parent the exact film command (docs: scratchpad/gpu_run.sh). Say plainly what nobody has seen.
- EVERY Godot, Blender, synth or test command goes through `/home/admin/Documents/filly-rancher/tools/quiet.sh <command>` (one at a time for all helpers together, two cores, idle time only). No loops, no parallel lanes, no whole suites: only the tests your change touches. The owner lost frames to us on 2026-12-24.
- Never touch ../ponygame or the Flatpak Blender (port 9876). Never pkill or pgrep by pattern; stop only what you started, by PID. Nothing outside the repo folder. No downloads of models, clips or music; list wishes in docs/MODEL_SOURCES.md. Music and sounds: original, tools/synth.
- Canon looks and names. Creatures and machines from the show. Canon ponies are never modeled by hand.
- Lag is the top issue: MultiMesh for crowds, no per-frame searches, new materials in systems/shader_warmup.gd, one thing built a frame, nothing left running afterwards. Measure your tick.
- node.create_tween(), is_instance_valid guards (tools/freed_check.py). Skippable at any moment with the state right. A pony the player sent away is never in it: say who stands in, or leave the place empty.
- systems/cinematic.gd, systems/story_calendar.gd (one new thing a day), objective.gd steps, sun_signs.gd: use them, look at how world/mail_round.gd, spike_hoard.gd and everfree_story.gd do it.
- OpenGround (world/open_ground.gd) says where there is room. Nothing in the player's way, nothing that can trap her.
- No em dashes anywhere (use " -- "), US spelling, few words on screen, captions only (list new lines for voices).
- tools/parse_sweep.sh (PARSE_OK) and the related tests before each commit; add tests. Commit messages end with:
  Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_01MqGcJYMfhKXRZyK1Lz6G7f
- Report: what the player gets, commits, tests, timings, what is unseen or weak, film commands, lines for DECISIONS.md.
