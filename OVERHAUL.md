# OVERHAUL: Turn this game into something people can't put down

You are the lead developer, designer, and QA team for this Godot project. This is a long autonomous run that may last days across many sessions. Your job is not to polish what exists. Your job is to make this a game that feels like a polished indie release: fun to play, tense, beautiful, show accurate, and thematically sharp.

Read this whole file before doing anything. Re-read it at the start of every session.

---

## 0. Ground rules

- **Never block on me.** Section 2 already answers the big questions. If something truly critical is still unclear, ask at most 3 short questions once, at the very start. After that, make the call, write down why in `docs/DECISIONS.md`, and keep going.
- **Work on a branch** called `overhaul`. Commit after every meaningful change with a clear message. Never force-push, never rewrite history.
- **Never delete content outright.** If you cut dialogue, scenes, or systems, move them to `_archive/` with a note on why.
- **Keep these unless they are broken:** the pony models, the character customizer, and the random pony generator. Build on them, don't replace them. (The generator does have a uniqueness bug, see Section 1.)
- **Must run on Linux and Windows.** Don't use anything platform specific.
- **Keep a running state file** at `docs/PROGRESS.md`: current milestone, what's done, what's next, known bugs, open risks. Update it before you stop for any reason, so the next session (or a fresh context after compaction) can pick up cold with zero guessing.
- **Do not mark anything done until you have seen it working in a real run** (screenshots or a playtest log). "It compiles" is not done.

---

## 1. Diagnosis (what is actually wrong)

Playtesting with real players found:

### Core loop and economy (highest priority)
1. **Ponies are supposed to be one-of-a-kind, but they aren't.** Players have caught the exact same pony more than once. Every generated pony must be truly unique for the whole save.
2. **The loop is trivially gamed.** Players keep their favorite "one-of-a-kind" ponies forever and only sacrifice the ones they leveled up. The routine collapses into: catch a bunch, earn money, buy food, sleep, repeat.
3. **The quota is meaningless.** Players blow past it by day 2. No playthrough has ever reached day 7. The game ends before its own structure plays out.
4. **The day and night cycle is weird and unclear.** Players don't understand what time it is, what night means, or why they should care.

### Everything else
5. **Too short.** Friends beat it in under an hour and joked about a 20 minute speedrun. Target: a first playthrough of 3 to 5 hours, with a skilled speedrun no faster than about 60 minutes, through real gameplay, not padding or slower walk speeds.
6. **Too much dialogue.** Players click through walls of text, then don't understand what is happening or where to go. The story is told, not played.
7. **Inconsistent hand-holding.** Over-explained in some places, confusing in others. Players get lost.
8. **The tonal shift doesn't land.** It's supposed to start as a cute, cozy pony game and slowly rot into something creepy and dark. Right now the shift is announced instead of felt.
9. **Cutscenes are jank.** Mostly slow pans over static models.
10. **Bugs and visual glitches,** including flickering assets in several places.
11. **Your previous self-testing was useless.** It played the game perfectly through scripted state changes, so it never got lost, never broke anything, never tried to cheese the economy, and never looked at the screen. That changes now (Section 4).

---

## 2. What I already know I want

- **Concept:** My Little Pony (G4 show style) ranch game in the spirit of Slime Rancher, with a dark Rainbow Factory twist. The player works for the factory. The core moral tension: keep feeding ponies to the factory, or turn against it and save them.
- **Look:** As show accurate as possible. Ponies, props, environments, UI, and effects should look like they came out of the show, at least in Act 1, before things start to rot.
- **Assets:** You find and download everything yourself (see 5g). Prefer existing fan-made show-accurate assets found online (3D pony models, props, environments, textures, vector art, sound effects, voice clips, music) over making your own. This is a private game for me and my friends, never distributed publicly. Still record where every asset came from in `CREDITS.md` so artists get credit.
- **Players:** Me and a group of friends who like gameplay over reading. They will try to break and min-max anything.
- **Endings:** Keep 5 endings, but they must be earned through how the player actually plays, not just a final dialogue choice.
- Anything else not covered here: decide, log it in `docs/DECISIONS.md`, move on.

---

## 3. Phase 1: Audit (do this before changing any gameplay)

1. Read the entire project: scenes, scripts, dialogue files, assets, autoloads, project settings.
2. Write `docs/GAME_BIBLE.md`:
   - The story as it currently exists, beat by beat, including all 5 endings and what triggers each.
   - Every mechanic and system, and how deep each one actually is.
   - The full economy: every source and sink of money, food, XP, and ponies, with numbers.
   - How the day/night cycle, quota, and day 7 actually work in code.
   - A map of every area and how the player moves between them.
   - A word count of all dialogue, broken down by scene.
   - Every cutscene and what it is trying to communicate.
3. Write `docs/AUDIT.md`:
   - Every bug, error, and warning you can find (run the project, read the logs, check for missing resources, null references, orphan nodes, signal errors).
   - Exactly why duplicate ponies happen.
   - Every dominant strategy or exploit in the economy.
   - Every place a new player is likely to get lost, and why.
   - Every place the tone shift is told instead of shown.
   - An honest take on what is fun, what is filler, and what is missing.
4. Build the testing harness (Section 4) before touching gameplay. You need it to measure whether your changes work.

---

## 4. Real testing (the most important section)

You must test the game like a human player, not like a developer with god mode.

### 4a. Tooling
- Use the Godot MCP server set up in this environment to run the game, inject input, and screenshot the live game. If none is available or it doesn't work, build your own: an autoload `TestBridge` that takes commands over a local socket, injects input via `Input.parse_input_event`, and saves viewport captures to disk.
- If running without a display, use `xvfb-run` with a real rendering driver so screenshots show what the GPU actually draws. `--headless` renders nothing and will hide visual bugs.
- Add a test framework (GUT or gdUnit4) for logic: save/load, pony uniqueness, economy math, quota and day progression, ending triggers, inventory.

### 4b. Playtest bots (all must use real inputs only, no setting variables or teleporting)
- **Naive player:** knows nothing about the solution. Explores using only what is on screen (visible prompts, objective text, landmarks). Log every stretch of more than 60 seconds without progress. Those are navigation failures to fix.
- **Skipper:** mashes through every dialogue box as fast as possible, exactly like my friends did. Afterwards, check whether the objective is still clear from the world and UI alone. If not, that is a design failure.
- **Optimizer:** plays like my friends. Its only goal is to win as fast and as safely as possible with zero attachment to anything. It must find the dominant strategy. If its strategy is boring, repetitive, or skips the game's intended tension, the economy is broken. Re-run it after every economy change.
- **Chaos monkey:** random inputs, walks into walls and corners, jumps everywhere, opens and closes menus, pauses mid-cutscene, saves and loads at odd moments, sleeps at odd times, loses window focus, resizes the window. Log every error, softlock, stuck state, and fall through geometry.
- **Speedrunner:** tries to sequence-break and skip content. Decide for each skip whether it's cool skill expression or a bug.

### 4c. Economy simulation
- Build a headless script that simulates thousands of full 7-day runs using different strategies (hoarder, optimizer, sacrifice-everything, save-everyone, random). Output what day the quota is met, money curves, and how many ponies each strategy ends with. Use it to tune numbers before handing changes to the bots.

### 4d. Visual QA
- At regular intervals in every area, capture screenshots and actually look at them. Check for: z-fighting, shadow acne, transparency sorting errors, missing textures (magenta), clipping, bad lighting, UI overlap, text overflow, and anything that doesn't look show accurate.
- **Flicker detection:** with the camera held still, capture consecutive frames and diff them. Pixels that change with nothing moving are flicker. Common causes: coplanar meshes, overlapping decals, near/far clip planes too wide, LOD popping, shadow cascade boundaries, transparent materials sorting against each other.
- Save screenshots to `playtest/<date>/<area>/` so I can look too.

### 4e. Fresh eyes review
- After each milestone, spawn a subagent that has NOT seen the code or your plans. Give it only screenshots, frame sequences, and playtest logs. Ask it: What is happening in this story? What time of day is it, and does it matter? Where would you go next? What looks cheap, broken, or off-model? Is this fun? Treat its confusion as real player confusion.

### 4f. Metrics and real player telemetry
- Every bot run writes a log with: time per area, current day, failures, time stuck, dialogue shown vs. skipped, ponies caught/kept/sacrificed, money, errors. Track these across milestones in `docs/METRICS.md`.
- Also add an opt-in session logger to the game itself that writes the same data to a local file during real play, so my friends' next playtest gives you real data to read.

---

## 5. Design overhaul

### 5a. Core loop and economy (fix this first)
The loop is where the theme lives. Right now the optimal play is emotionally empty. Rework it so the dominant strategy forces the exact choice the story is about: who do you give up?

- **True uniqueness.** Add a persistent registry of every pony ever generated in a save (seed plus appearance hash). Never generate a duplicate. Every pony has a name, a look, a personality trait, and a small history that builds while you keep it. Make players actually care.
- **Kill the hoarding exploit.** Leveled and loved ponies should be worth more alive (they produce more, unlock things, have abilities) AND be exactly what the factory wants most. Sacrificing low-value ponies should stop being a viable way to meet quota. Consider quotas that ask for specific ponies, traits, or levels, and a factory that notices and punishes hoarding.
- **Make the quota matter.** Quotas must escalate every day so that coasting fails. Meeting the quota early should never end the game or make the rest of the week trivial. The game runs the full 7 days (or whatever structure you decide is best), and day 7 must be something every playthrough reaches and remembers. Story beats should be tied to days, not to hitting a number.
- **Pressure and scarcity.** Food, money, time, and space should create real tradeoffs. "Get money, buy food, sleep" must never be a safe loop by day 2.
- **Day and night cycle.** Make time obvious: a clear clock or sun indicator, sky and lighting that change, audio that changes. Give night a purpose: danger, factory activity, secrets, pony behavior changes, things you can only do or see at night. Make sleeping a decision with consequences, not a skip button.
- Prove every change with the economy simulation and the optimizer bot. Write the final numbers and reasoning into `docs/ECONOMY.md`.

### 5b. Story and the slow rot
- Structure it in clear acts with escalating wrongness, mapped onto the days. Act 1 must be genuinely cozy and charming so the turn hurts. Plant small "something's off" details very early that only make sense on reflection.
- **Let the mechanics themselves corrupt.** The ranching loop the player loved in Act 1 should start to mean something horrible. The UI, music, color palette, NPC behavior, and pony animations can all slowly shift. Think about how Inscryption, Doki Doki Literature Club, Pony Island, and Undertale use the game itself to deliver the twist.
- Environmental storytelling over exposition: notes, changed rooms, things in the background, ponies who quietly disappear, sounds that shouldn't be there.
- The 5 endings should each be earned by how the player treated their ponies and the factory across the whole week.

### 5c. Dialogue
- Cut total dialogue word count by at least 50%. Every line must characterize, deliver a clue, or create dread. Everything else goes to `_archive/`.
- No more than about 3 boxes in a row without the player getting control back.
- Important information must never live ONLY in dialogue. It must also be in the world, the objective tracker, or both.
- Give characters distinct, sharper voices that fit the show. When things go wrong, dialogue gets shorter and stranger, not longer and more explanatory.

### 5d. Navigation and guidance
- Replace hand-holding with readable world design: lighting and color that draw the eye, clear landmarks, sightlines to the next goal.
- One clean, optional objective tracker for players who skip text.
- Teach mechanics by putting the player in a safe space where the only thing to do is the new thing. Remove tutorial text that explains the obvious.

### 5e. Length through depth, not padding
- Deepen the core loop: progression, upgrades, unlocks, meaningful choices, goals the player sets for themselves.
- Add gameplay that supports the theme: puzzles, light stealth or chase sequences at night or in the dark acts, management pressure, moral choices with consequences you can see in the world.
- Add optional content and secrets that reward curious players and reveal more of the dark story.
- No fetch-quest padding, no slowing movement, no artificial grinding.

### 5f. Cutscenes
- Rebuild cutscenes with real camera work: multiple shots and cuts instead of one slow pan, `AnimationPlayer` driven camera rigs, framing, letterboxing where it fits.
- Ponies must actually act: poses, expressions, head turns, ear and tail movement, blinking, in a way that matches how the show animates them.
- Sync to music and sound. Keep them short. Turn any cutscene that could be a playable moment into a playable moment.
- Every cutscene skippable, and skipping must never break state.

### 5g. Art, assets, and feel
- **You find all assets yourself.** I will not hunt for or download anything. Search online for show-accurate fan assets (DeviantArt, Sketchfab, SFM workshop, fan model archives, vector resource packs, sound and voice clip collections) and download them. Convert formats with Blender's command line where needed. Keep everything stylistically consistent with the show: flat colors, clean outlines, toon shading. Write a shared toon/outline shader so mixed assets look like one game.
- If an asset is behind a login or can't be downloaded automatically, skip it, use the next best option, and list it under `## NEEDS JORDAN` with a direct link, as optional.
- **Asset review pages (never blocking).** For every important asset choice (main characters, buildings, key props, music, voices), pick your best option and use it immediately. Then add it to a review page so I can override later if I want:
  - Generate a self-contained HTML file at `review/assets.html` (one file, no server needed, opens in any browser, works on a phone).
  - For each choice, show side by side: a show reference image, each candidate rendered IN-ENGINE with the game's shader and lighting (not just the source thumbnail), and for audio a play button per candidate. Mark which one you picked and why in one line, plus the source link.
  - Each row has simple pick buttons. A button at the bottom exports my picks as a JSON file (`review/picks.json`) or copies the JSON so I can paste it to you.
  - At the start of each session, check for `review/picks.json`. If it exists, apply my picks, archive the file, and note the changes in `PROGRESS.md`.
  - Use the same review-page pattern for any other decision you think I'd want to see visually (character designs, color script per act, UI style, cutscene storyboards). Keep each page focused and quick to get through: comparisons, not essays.
- Lighting pass on every area with a per-act color script: bright show-accurate palette in Act 1 that visibly drains and twists as the story darkens.
- Juice: responsive controls, camera smoothing, particles, a sound on every interaction, small feedback where it fits.
- Audio: ambient soundscapes per area, music that evolves with the acts and with day/night, deliberate silence in the dark parts.
- Polished, consistent menus and UI, with a strong title screen. Settings: graphics quality, resolution, volume sliders, control rebinding, text speed.
- Stable frame rate. Profile and fix anything that drops frames.

---

## 6. Milestones

Work in this order. At the end of each milestone: run all bots, run visual QA, run the fresh eyes review, update `METRICS.md` and `PROGRESS.md`, commit, and tag it (`overhaul-m1`, etc.).

1. **M1: Audit and harness.** Game bible, audit, test harness, economy simulation, and all 5 bots working on the current game. Baseline metrics recorded.
2. **M2: Stability.** Every bug, softlock, error, and flicker from the audit fixed, including duplicate ponies. Clean logs on a full chaos run.
3. **M3: Core loop and economy.** Section 5a done. The optimizer bot can no longer coast. Every simulated strategy reaches day 7, and the hoarding exploit is gone.
4. **M4: Story and structure redesign.** Act structure, beat sheet, ending conditions, and dialogue cuts written into `docs/` FIRST, then implemented. Skipper bot still finishes knowing where to go.
5. **M5: Depth and length.** New mechanics and content in. Naive player first playthrough lands at 3+ hours.
6. **M6: The rot.** Mechanical, visual, audio, and UI corruption across the acts. Fresh eyes reviewer can describe the tonal arc without being told.
7. **M7: Cutscenes, art, and presentation.** Show-accurate asset pass, cutscenes rebuilt, lighting, color script, audio, and juice done.
8. **M8: Polish and ship.** Settings, menus, performance, Linux and Windows export builds, full regression on every bot. Write `docs/RELEASE_NOTES.md` covering everything that changed and anything still rough. Then build the overhaul report (Section 6a).

### 6a. Overhaul report artifact
When M8 is done, make a visual report of the whole overhaul as a Claude artifact.
- **Content:** before/after screenshot comparisons for every area and cutscene (use the M1 baseline captures), the new story beat sheet and 5 endings, economy changes with charts from the simulation (quota day, money curves, strategies before vs. after), metrics trends across milestones (playtime, time stuck, dialogue word count, bugs), every asset used with its source, what's still rough, and recommended next steps. Scannable and visual first, short text.
- **Publishing:** if a Claude artifacts tool is available in this session (tools named like `claude-artifacts`), publish the report as an artifact and put the link at the top of `PROGRESS.md`. If not, build it as one self-contained HTML file at `review/overhaul-report.html` with all images embedded, so I can hand it to Claude in the app to publish as an artifact.
- Update the same report after every extra improvement loop.

If you finish M8, start another loop: run the bots and fresh eyes review, pick the 10 biggest remaining problems, fix them, repeat.

---

## 7. When you stop

Any time you are about to stop, run out of context, or hit something you truly can't solve:
1. Commit everything.
2. Update `docs/PROGRESS.md` with exactly where you are and the next 3 steps.
3. Put any real blockers for me at the top of `docs/PROGRESS.md` under `## NEEDS JORDAN`. Keep it short.

Then continue with whatever isn't blocked. Begin with Section 3.
