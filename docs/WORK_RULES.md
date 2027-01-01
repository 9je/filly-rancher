# How the work is done from 2026-12-31 on (the owner's own words)

Read with docs/PROGRESS.md at the start of every work block. Where it differs from the plan, this wins.

```
Your Jan 5 plan and your repeat-issue list are both good. Keep them.
These rules change how you execute, and override the plan where they
conflict.

THE CORE PROBLEM
You said it yourself: things got marked fixed because a test passed,
then I hit them in real play. Your tests check what you built, not
what a player does. More filming is not the answer. Fix it this way:

1. REPRODUCE FIRST. Before fixing anything I reported, reproduce it
   the way I hit it: real inputs, real save, exported build. If you
   can't reproduce it, say so and list it as UNVERIFIED. Never mark
   it fixed.
2. INVARIANTS, ALWAYS ON. Turn each repeat issue into a rule the game
   checks on itself every frame in debug builds, logging any
   violation with scene, time, and position:
   - No two ponies overlapping or merged; player never pulled from
     one interaction into another (#2)
   - Tumble never takes the E prompt when another interactable is
     closer, never teleports into the player, never stands in a
     minigame area (#3)
   - Frame time over 33 ms logged with what was loading; watch
     day/night switch, casino exit, first 5 minutes (#4)
   - Softlock detector: no player control and no dialogue or cutscene
     progress for 20 seconds = failure (#5)
   - Every minigame spawn on open ground: not inside geometry, clear
     radius, reachable by pathfinding from the player (#6)
   - Only one cutscene at a time, each fires once from its real
     trigger, player model hidden or placed correctly (#7)
   - Every pony model sane: upright, bones within limits, eyes and
     tail attached (#8). Run this on 500 random generated ponies too.
   - Pause works in every state, including dialogue
3. SOAK BOT. Build a bot that plays with random but valid inputs:
   walks, talks to everyone, starts and quits minigames, sleeps
   through days, mashes E, pauses at random. Run it for hours on the
   exported Windows and Linux builds every night starting tonight,
   with invariants on. Every violation is a bug. This replaces most
   filming.
4. A fix is done only when: reproduced, invariant or test added that
   failed before the fix, passes after, soak run clean, and you
   searched the project for the same mistake elsewhere.

PARALLELISM: GO WIDE THROUGH JAN 3
I have double usage until Jan 3. Use it. You are the lead: you plan,
assign, merge, and verify. Subagents do the work.
- Run as many subagents in parallel as the machine handles, each in
  its own git worktree. Default to parallel; go serial only when
  tasks touch the same files.
- One owner per file. Before dispatching, list which scenes, scripts
  and assets each agent may edit. No overlaps. Scene files merge
  badly, so never let two agents edit the same scene.
- Shared code (player, autoloads, save system, the test harness) is
  edited only by you or one named agent at a time.
- Good parallel splits: one agent per area (Cloudsdale, Appleloosa,
  crystal caves, Everfree, beach), one per minigame, one per
  cutscene, one per repeat-issue invariant, one on the soak bot, one
  on the low graphics preset.
- Give each agent a brief with: the goal, its files, the exact bug
  reports in my words, the done rules above, and what to report back.
  They start with zero context, so the brief must stand alone.
- Each agent returns: what changed, evidence, what it could not
  verify. Don't trust the report. Merge one branch at a time and run
  the full suite after each merge. If it fails, send it back.
- Reviewers are separate agents that did not write the code. Use
  them on every merge that touches shared code.
- Run several soak bots at once on different saves and seeds to find
  crashes faster.
- EXCEPTION: lag and frame-time measurement runs alone, with no
  other agents or game instances running. Parallel runs corrupt the
  numbers.
- From Jan 4, usage is normal. Go narrow: leftover fixes and the
  release build only.

CLARITY (#1, the top repeat issue)
You can't judge this yourself because you know the game. So: at each
point in the first hour, and at the start of every minigame, give a
fresh subagent only a screenshot and the on-screen text. Ask it "what
do I do next, how does this work, what do the tags mean?" If it gets
it wrong or hesitates, the game is unclear there. Fix and repeat with
a new subagent. Run these in parallel across all minigames.

THINGS ONLY I CAN JUDGE (#9 movement, audio, art, fun)
Don't burn hours on these. Do your best pass, then give me a fast way
to check: debug jumps and a list.

FILMING
Only for how something looks: camera framing, animation cut-offs,
skyline art. Use a few still frames at named moments, one pass.
Timebox any single verification to 15 minutes, then build a faster
check.

ORDER CHANGES
- Invariants and soak bot come first today, in parallel with my
  Dec 24 notes. Then the rest of today's list.
- The repeat-issue checklist runs every night on the exported build,
  not only Jan 2-3.
- Friend's PC: add a low graphics preset, auto-pick it on weak
  hardware, and write a performance and error log file they can
  send me.
- Feature freeze stays end of Jan 1. Extra capacity goes to more
  testing and polish, not more features.

STATE ON DISK
Keep PROGRESS.md current, including which agent owns which files
right now. Reread it plus the plan at the start of each work block.
Commit after every merged item. Main branch never broken.

DAILY HANDOFF TO ME
- 10 line summary, soak hours run, violations found and fixed
- Lag table for every scene and minigame
- UNVERIFIED list
- 5 things most worth me playing by hand
- Listen list: each new sound or voice and a debug jump to hear it

Don't stop to ask me questions except the v0.1.13 release yes. Pick
the reasonable option, log it, keep going.
```

## Adjustments from the owner, 2026-12-31 about 16:45 (these win over the text above where they differ)

> 1. Budget: stay under 17% of the weekly limit per day through Jan 4. Max 3 helpers at once. Check usage before each dispatch. If the 5-hour window passes 70%, drop to one helper.
> 2. Spend helpers only on work that needs judgment: fixes, reviews, the stranger clarity test. Soak bots, lag runs and the test suite are scripts. Run those unattended overnight and read only the summary of violations, not full logs.
> 3. Nothing new until ponies piling up and Tumble are merged and pass review. Those two come before everything.
> 4. The test that fails when the PC is busy: do not rerun until it passes. Find out why it fails under load. If it is a timing bug, my friend's PC will hit it.
> 5. Floor fall-through: finish the same fix in every other game before calling it done.
> 6. Tonight: soak bots on the exported build for the whole night, then lag measurement alone. Morning report leads with those.

(Reckoning: 33 % of the week was used at 16:33 on Dec 31.)
