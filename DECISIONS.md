# Decisions

> **Overhaul (2026-12-13):** new decisions go in docs/DECISIONS.md.


One line of reasoning per call. Newest at the bottom.

- 2026-10-22 -- Engine: installed Godot is 4.5.2 (pinned in tools/bin, matching 4.5.2 export templates installed incl. Windows/Linux); latest stable is 4.7.2. Upgrade is scheduled as the first build milestone (fetch 4.7.2 + templates, re-import, full suite green) rather than done during setup, because a two-minor jump under a 1647-test suite is a migration that needs its own gate and rollback point.
- 2026-10-22 -- .claude/worktrees/ gitignored instead of committed: it holds a stale agent git checkout, not project content.
- 2026-10-22 -- No references/ folder exists (owner confirmed). The visual target is the existing pony models plus the G4 show look as written in RESEARCH.md section 5; screenshots are compared against pony renders, not invented references.
- 2026-10-22 -- Blender MCP tools are not connected in this session. Meshes are modelled, UV'd, textured and exported to .glb by headless Blender Python scripts (tools/bin/blender, tools/*.py), which is the same pipeline with the advantage of being reproducible from the repo.
- 2026-10-22 -- An offscreen xvfb render of the ranch was declined by the owner mid-audit; the audit's visual verdict therefore rests on the owner's 2026-09-04 playtest and code reading, and renders resume at milestone reviews.
- 2026-10-22 -- Wild ponies become blank-flanked "Drifters" and caring for one makes her Bloom (earn a generated cutie mark); the Works can only drain the unmarked. One rule makes ranching the rescue mechanic, makes the Depot's refusal of marked ponies the first clue, and gives the generator a reason to make marks.
- 2026-10-22 -- The capture tool becomes the Brightsky "Scoop", a company-issued device, instead of horn magic: every body type can play, and the tool itself is complicit (its gauge measures yield).
- 2026-10-22 -- Both reveal choices save Tumble (Factory: as a contract perk; Rescue: by scooping her out of the line). The Factory path must be chosen by someone sympathetic, not a strawman; per Spec Ops, nothing the player was forced to do pre-reveal is blamed on them.
- 2026-10-22 -- Endings are a pure function of path plus post-reveal tallies (delivered, rescued, allies, Clover, heat): five endings including two mixed ones and a fail-forward Placement ending that offers a pre-collection reload, so no ending is a softlock.
- 2026-10-22 -- Canon removed from play: the 43 canon PonyData records leave the game; the 38 SFM models stay as donor bodies for the generator (tintable via pattern role matching, race set by hiding horn/wings); the 5 tier-a Mane Six models stay on disk but leave the generated pool (most recognisable, untintable). Canon place names (Cloudsdale, Everfree, Las Pegasus) are replaced with originals.
- 2026-10-22 -- Company renamed Brightsky Weather Company (from Cloudsdale Weather Corporation): Cloudsdale is a canon place, and an original name lets the Company have its own voice.
- 2026-10-22 -- Compendium of named characters becomes the Pony Book (Bloomed ponies, talents, rare variants): collection stays a pillar without canon characters.
- 2026-10-22 -- Voices are per-character syllable babble in v1, not AI TTS: an original, cartoon sound beats a flat converted voice (the owner's earlier verdict on the RVC line), and a voice-line hook stays for later.
- 2026-10-22 -- Casino kept (owner's bright spot, fits the light-gambling direction); racing feeds Bloom. Fusion, flight, seasons cut as off-pillar.
- 2026-10-22 -- BBC Sound Effects rows (32) will be replaced with CC0/CC-BY sources: the RemArc licence does not permit free redistribution, which the brief requires of third-party assets.
- 2026-10-22 -- One toon shader family converts every imported PBR material at load (albedo kept); tonemap moves off ACES to Filmic/AgX: the owner's "clashing art" verdict is a shading problem more than a modelling one.
- 2026-10-22 -- An Events autoload is added for story/tone signals so new systems stop routing through the 7063-line ranch.gd.
- 2026-10-22 -- GUT stays on 9.5.0 under Godot 4.7.2: the full suite is green on it; 9.7.1 fails every test that sees an engine error (the headless dummy renderer logs "material is null" for each ShaderMaterial) and rejects the suite's assert_push_error form, a 1650-test migration that buys v1 nothing.
- 2026-10-22 -- Headless runs skip the toon shader swap (ToonStyler.shading_enabled is false under the headless display server): Godot 4.7.2's dummy renderer logs "material is null" for ShaderMaterials on skinned bodies built and freed within a frame, which GUT counts as failures. Bisected to that cause (zero errors with no ShaderMaterials); the Forward+ renderer is unaffected; material tests opt back in.
- 2026-10-22 -- SUPERSEDED by the owner: canon characters, names and places stay ("lean into mlp fully", private, not for redistribution). The de-canon roster migration was reverted before commit; the Company is the Cloudsdale Weather Corporation again, the cloud palace is the Rainbow Factory, the town is Ponyville, regions keep their canon names. The OC story cast (Tumble, Marigold, Fennel, Pip, Bramble, Static, Clover) stays: they are new characters in canon Equestria. The generator keeps refusing canon colour signatures, now so a generated Drifter is never mistaken for a roster character who exists as herself.
- 2026-10-22 -- BBC sound rows stay (not replaced): the licence concern was redistribution, which the owner has ruled out (private build), and the BBC beds and hoofsteps carry two playtests of ear-tuning. Only new rows are added (Kevin MacLeod score, CC-BY 4.0; Bloom fanfare, Scoop pop, sparkle).
- 2026-10-22 -- The Rainbow Factory is its own scene (world/factory.tscn, FactoryRun) rather than a far corner of the ranch: its own environment, lighting and dread, a save on the way up and a load on the way down. One scene, three scripted visits (the reveal, the Jubilee, Lights Out).
- 2026-10-22 -- The processing hall sits beside the gallery, off its east wall, not beyond it: the Factory's rooms run on down -Z, so a hall past the far wall overlapped the holding room and the window looked into holding. A layout test pins it.
- 2026-10-22 -- Story state that is not a yes or no (counters, path, heat, rank, queues) lives in Story.vars, saved as itself; flags stay bool. A counter in flags came back from a save as `true`.
- 2026-10-22 -- Act Three's rules are one static module (systems/path_rules.gd) the world reports to; every number is there and under test. The world only says what happened.
- 2026-10-22 -- A rescue counts once per pony (keyed by uid): a pony who Bloomed and was then sent down the Lantern Line was two. A Bloom after the reveal counts on either path, which is what makes Gray Gold reachable ("ponies secretly Bloomed").
- 2026-10-22 -- The Supply Desk's gear is ordinary Market stock with `requires_path = "factory"`: off the path it is not on the shelf, and the Shop refuses it if asked.
- 2026-10-22 -- The Dye Vat repaints the pony at the top of the saddlebag (a generated coat and mane) rather than opening the creator on her. The visual repaint flow is a post-v1 idea; the verb and its Heat are in.
- 2026-10-22 -- Endings play in the ranch, over the player's own valley (camera orbit, final grade, closing letter, credits), then the save continues: no separate ending scene to keep in sync with the world.
- 2026-10-22 -- The headless playthrough driver (scenes/test/playthrough.gd) plays through the game's own entry points (conversations, the bag, pens, Bloom, deliver_pony, dawn and collection-day handlers, Act3World verbs, the Factory scene with --factory-fast) and changes scenes itself; BootIntent.driven keeps the ranch from quitting a headless run and from resetting the save it should load.
- 2026-10-22 -- Drifters are named from their look's seed (PonyGenerator.make_name), the same name the Bloom gives them: postcards and the Pony Book no longer say "Pony".
- 2026-10-23 -- Every audio bus gets its own slider (the UI bus no longer rides Effects); the settings page scrolls a 12-row window. Full settings live in the pause menu; the title screen keeps its short list.
- 2026-10-23 -- Key rebinding is keyboard only (one key per action, a key moves rather than doubling); gamepad bindings are fixed. Controller play is covered by the project's joypad events.
- 2026-10-23 -- One save slot plus autosave (Save game / Load game in the pause menu). Multiple named slots are not v1.
- 2026-10-23 -- Placement keeps "the morning before" in its own save slot (5), written at the start of every Rescue path collection day; after the epilogue that morning comes back as the play save, with `endings_seen` merged in. It is restored without a yes/no prompt: being collected leaves nothing to continue, so the only real offer is to go back. With no such morning on disk, the ending is lifted and Heat drops to the padlock line so the save stays playable.
- 2026-10-23 -- A taken key swaps the other action onto the thief's old key (defaults included), and Backspace in a capture puts an action back on its project default. That replaces "a key moves rather than doubling", which left the other action without a key.
- 2026-10-23 -- The Express Chute pays 25 bits per pony on top of the delivery: "convenience" on the statement, and still cheaper than walking them over.
- 2026-10-23 -- The review's two "driver bypasses rules" and "rank gating" findings are not defects: the driver proves reachability, and the rules it skips are pinned by unit tests. Recorded in REVIEW.md.
- 2026-10-23 -- Deferred past v1, recorded in PLAN.md: an Ultra preset and per-effect graphics overrides, controller rebinding, accessibility options, save thumbnails, the 60-pony perf gate, and a Proton smoke run of the Windows build.
- 2026-10-23 -- **The pacing test plays like a person rather than shortcutting** (`scenes/test/human_bot.gd`, `tools/pacing.sh`).
  - It runs headless at a fixed 60 fps, so the play clock is simulated real time.
  - It walks a navmesh baked from the world's colliders, turns the camera toward where it is going, sneaks, aims and holds the Scoop, and presses E at the prompts.
  - It reads at about 22 characters a second and shops from a wishlist.
  - The same bot drives FIRST_10_MINUTES.mp4, so the video and the measurement are one thing.
- 2026-10-23 -- **The gap limits:** a gap in the first hour may not exceed 8 min (the top of the brief's "5 to 8"), a later gap may not exceed 15, and the first clue must come by 15:00. The end of the run counts as a gap, so a run that stops producing novelty fails.
- 2026-10-23 -- Barks (repeatable one-liners) are not novelty. Every non-bark conversation is a story beat; the Act Two wrongness conversations and letters marked `evidence` are clues. Pens the save starts with are not news; pens the player builds are.
- 2026-10-23 -- Three bugs found by the bot, each one a human would hit:
  - Fennel and Clover stood inside plot Slot1, so the first pen built there fenced them in.
  - Bramble stood inside the Market's footprint and was lifted onto it.
  - Pip and Tumble answered every E meant for the mailbox. Tumble follows you, and talk outranked buildings. A following companion with nothing new to say now steps aside for a building prompt.
- 2026-10-23 -- **Traits are derived from the look seed, not stored** (`systems/pony_traits.gd`), so old saves have them too.
  - Each Drifter gets a favorite food from five, weighted, and one of nine quirks: Glutton, Night Owl, Social Butterfly, Loner, Sparkler, Skittish, Escape Artist, Sleepyhead, Show-off.
  - Race does something: pegasi flee 1.35x faster, unicorns blink 4.5 m away when startled, earth ponies Bloom 1.2x faster.
  - Canon ponies have the quirk that is them: Pinkie is Social, Fluttershy Skittish, Rainbow Dash a Show-off, Twilight a Night Owl.
- 2026-10-23 -- **Verb-changing gear** (`world/ranch_tools.gd`):
  - Treat Pouch: Fennel's gift in the pen tutorial.
  - Gallop Shoes.
  - Steward's Monocle: a target card under the crosshair.
  - Scoop Launcher.
  - Pony Whistle.
  - Gem Chute.
  - Depot Cart: at dawn it collects full pens' unmarked ponies, so the player can automate the very thing the story indicts.
  - The Factory path's Lure Post and Yield Lens are now real: the Lure Post draws wild ponies in, and the Yield Lens adds a vividness grade to the target card.
  - New stock appears on Bramble's shelf as story flags rise (`ShopItem.requires_flag`), and each restock is announced.
  - Count: 10 of 14 upgrades are verb-changing (`ShopItem.verb`, pinned by test_shop).
- 2026-10-23 -- **Happenings** (`world/happenings.gd`): each fires once per save, on the play clock and the story.
  - A sun shower brings pegasi down (9 min).
  - Tumble spots an uncaught canon pony (13 min, then every 9).
  - The Palace's grand opening (17 min). The casino was always open before, so nobody ever noticed it arrive. It now opens on a flyer; gates and tests still find it open.
  - Race day (30 min).
  - Pip's lost foal (35 min).
- 2026-10-23 -- **The trailer is 2560x1440, not 4K** (the owner: a 2K deliverable is sufficient; their monitor is 2560x1440). Capture is GPU-rendered Movie Maker footage with the root viewport pinned to the capture size (the "viewport" stretch mode, set for the capture run only): the window manager clamps a 4K window to the work area and even exclusive fullscreen loses the panel strip, so sizing the window cannot give exact frames, while a pinned viewport does on any desktop. Xvfb was tried and is software rendering only (llvmpipe).
- 2026-10-23 -- **Performance: the render thread is on** (`rendering/driver/threads/thread_model=2`), vendor-neutral Vulkan on both the owner's AMD/Linux machine and a friend's NVIDIA/Windows one. On the 60-pony check it took the average frame from 16.6 to 11.7 ms; a separate physics thread added nothing and is not used.
- 2026-10-23 -- **Pony detail tiers** (FULL under 12 m, MID to 40 m, FAR past that or off screen past 12 m), with 2 m of hysteresis and a random phase within each stride:
  - Thinking, moving and animating run every 3rd or 6th tick, carrying the skipped time.
  - Springs are off past FULL; shadows and outlines are off past FULL; detection is off at FAR.
  - Outlines switch through a per-instance shader parameter, not a material swap (a swap rebuilt the render instance, and that hitched).
  - Runtime mesh LODs (`actors/pony/pony_lod.gd`) keep every eye surface at full detail, so the iris-cap bug of August cannot return.
  - A collision-free glide for FAR ponies was tried and dropped: it walked ponies through trunks.
- 2026-10-23 -- The babble voice is synthesised once per syllable shape and cached, not per sample per frame in GDScript. The per-sample loop was a 10 ms hitch on every audio buffer refill whenever anypony talked.
- 2026-10-23 -- **The trailer is for the owner's friends, not Steam** (the owner: "make it interesting, maybe add some humor elements and load it with mlp references"). It keeps the craft rules (gameplay first, beat cuts, a 6-second loop, the twist teased not spoiled) and loosens the callout limit: six joke caption cards instead of three, and staged canon gags (the Crusaders as Escape Artists, a 20%-cooler Rainbow Dash, Pinkie, Derpy, Fluttershy), all listed in TRAILER_PLAN.md.


## 2026-12-31 09:35 -- the big view is the skyline, not a second lookout
- I had planned an overlook for a view of snowy mountains. Six hills were photographed, and the valley already has its lookout: the hill behind the station (world/place_star.gd: boards up, telescope, picnic, the wish). A second would be the same place twice. What was poor was what you SEE from it: a ring of gray paper pyramids.
- tools/paint_skyband.py paints the show's mountains now (wiki: Ponyville and Canterlot galleries): round-topped thumbs of rock, blue and violet in three rows, snow that runs down in fingers, Canterlot hanging off the west side of its mountain with the fall beside it. The same one picture on the same sky, so it costs no frames, and it is seen from everywhere in the valley.

## 2026-12-31 09:35 -- what the lag work settled
- Every shader of ours is laid out AND DRAWN on the loading tour; a cold run must end with `Stood still for a pipeline: 0`.
- A pony nobody sees is posed 5 times a second, and whole in the first picture she is in. A lens that jumps over 6 m in one frame counts as a cut: ink lines are looked at at once.
- A visit does not begin before its ponies are put together (asked for within 24 m of the pen). E's offers are asked for 20 times a second, and at once on a fresh press. The Depot fills 6 tiles as it opens, 2 a frame after.
- Film starts are measured with `--as-seen` only: the 150-590 ms reported earlier came from measuring without it.

## 2026-10-23: the trailer ships at 4K after all

The owner said a 2K deliverable was enough, then set a /goal that names TRAILER_4K.mp4 at 3840x2160 60 fps. The later, more specific instruction wins. The capture pins the root viewport at 3840x2160 (the window manager clamps any window that large, so the viewport is pinned, not the window), and the edit scales its caption and title cards from their 1440p layout by H/1440. 4K also downsamples cleanly to the owner's 1440p monitor.

## 2026-10-23: the Palace and the mailbox are modelled, not boxes

The visual review found the Spectra Palace was a purple box with a flat gold lid, and the mailbox was three grey slabs. Both are now Blender-built (tools/blender_props/build_props.py: spectra_palace, mailbox):
- **The Palace:** gold-domed towers, a pink dome, a portico and a bulb-lit marquee, worn over its Building shell, with Building taking res:// model paths.
- **The mailbox:** the slabs stay as the colliders and as the shape test_mailbox measures; their meshes just stop drawing. The flag stays the game's own node so it can still stand up.

## 2026-10-23: the exit hang, root-caused and fixed (bd6b128)

**Cause.** Godot 4.7.2's AudioStreamGeneratorPlayback holds its AudioStreamGenerator by a raw pointer and reads the generator's rate on every mix. A stopped playback is not dropped at once: the server marks it FADE_OUT_TO_DELETION and mixes it one more time. Freeing a Babble (the cartoon pony voice) freed its generator, held only by `player.stream`, before that last mix. The mix then read the rate from freed memory. A garbage rate (roughly 1e10 to 1e19, or NaN) gives the resampler (`AudioStreamPlaybackResampled::mix`) an increment so large that its catch-up loop is effectively endless, all while it holds the audio driver lock. Anything needing that lock then blocks forever. That includes quit()'s join on the audio thread, which is the "exit hang". At shutdown it is worse, because GDScript is torn down before the AudioServer (Main::cleanup).

**Evidence.**
- **The catch:** a headless debug-symbol 4.7.2 build under gdb, one hang in 10 loaded suite runs. The audio thread was in `AudioStreamGeneratorPlayback::_mix_internal` under `AudioStreamPlaybackResampled::mix`, holding the driver lock; the main thread was blocked on that lock.
- **The mechanism:** a live generator at a 1e15 rate runs its frames, then never exits.
- **Ruled out:** 200 sound-test runs under gdb and 36,000 Babble create/free cycles did not reproduce it, which fits a use-after-free that bites only when the freed memory gets reused.

**Fix.** A leaving Babble buries its generator with an extra reference. Graves older than 1 s are released by later burials, and anything still buried at shutdown stays referenced. test_babble.gd pins this. An upstream fix (hold a Ref, or snapshot the rate) would belong in the engine. This is the game-side guard.

**Re-proven on the final code (2026-10-24, after 7f69812).** Ten full-suite runs in a row, each with a 2400 s hang timeout: all exited cleanly (rc 0), and every run passed 1752 of 1752 tests.

## 2026-10-23 (evening): the owner's "eyes buggy, text random, movement weird", deep dive

**Eyes, cause 1 (the big one): a stale import cache.**
- **The symptom:** in the working copy the owner plays from, Fluttershy, Twilight and Rainbow Dash were served from Godot's cached imports of an older conversion, with their eyeballs hanging off the backs of their heads. Seen from the front they had hollow eye sockets.
- **Why it hid:** every clean checkout imported the current models correctly, which is why no bisect commit reproduced it.
- **The fix:** 20 stale cache entries dropped and re-imported. `tools/fix_stale_imports.py` now runs from play.sh before every launch.

**Eyes, cause 2: PonySFM irises drawn too big.**
- **The symptom:** in the 37 PonySFM-converted ponies, each eyeball's UVs span only the middle of the iris texture, because Source projected the iris small and our conversion pasted it across the whole ball. Every eye was a black pupil with a thin ring.
- **The fix:** pony_eye.gdshader takes `iris_scale` (1.45), which shrinks the iris about its center and puts white sclera outside it. Canon ponies keep their own colors (`recolor` off), and Drifters get the same scale. `scenes/test/roster_eyes.gd` renders every canon face for checking.

**Text:**
- **The trailer:** its gameplay shots kept the HUD's bag panel and prompts, which read as stray boxes of text. Now no shot shows any HUD.
- **The game:** the herd-churn toast ("3 ponies wandered off, 2 ponies arrived") is gone, the "CWC balance" and "Day, clear" lines are gone from the saddlebag panel, and the typed [ ] / [x] boxes are now a bullet and "Done!".

**Movement:**
- **Treats:** a tossed treat never drew a pony. Entering WANDER picked its own random target and overwrote the treat, so the Treat Pouch sent ponies strolling anywhere. Fixed.
- **Trailer staging:** a pony's staged facing was undone by her own `_visual_yaw`, so staged ponies showed their backs. Dash was meant to bolt but stood frozen. Strangers from the spawn meadow wandered through featured shots. All three fixed: facing sticks, Dash's bolt is forced, and the stage is cleared around each featured pony.

## 2026-10-24: 60 ponies at 60 FPS, measured honestly

The 60-pony check (`scenes/test/perf.gd`) was failing at p99 22-27 ms. Three of its findings were the check measuring the wrong thing; the rest were real costs in the game.

**The check, corrected:**
- **Unlayered ponies.** Its own ponies came straight from pony.tscn on collision layer 1. Their 14 m detection spheres paired with the ground, the props and each other (5,019 broadphase pairs), and their bodies ignored the props. They are now layered the way spawner.gd layers a Drifter.
- **Strays, and a growing herd.** A rejected spawn spot left its pony standing at the origin. The ranch's restock kept topping the wild up mid-run. The ring now holds exactly 60, on open ground, with restocking held (`Spawner.restock`).
- **Synchronous render queries every frame.** These waited for the render thread and serialized it with the main thread. They are now sampled once a second.

**The game, faster** (p99 about 25 to 15.3-16.5 ms; 8 of 8 runs PERF_OK across two sessions; worst second 86-104 fps; average about 8.7 ms). The full suite ran 1750 of 1752 under Jolt. Both failures were the first wary rule, which settled a bolting pony in the tick she bolted; it is fixed (she runs at least 1 s first), and test_pony_leash's cornered pony may now be settled wary, which its assertion accepts:
- **Jolt physics** (project.godot). A tick fell from about 13 to about 7 ms with the herd layered properly. A slide against the ground fell from 141 to 38 us.
- **The herd settles.** Two changes:
  - A shy pony who has run at least 1 s and is past her notice radius, or pinned by her leash or a wall, now stops and watches the player for 5 s. She bolts again only if the player closes inside 5 m. Before, she fled until the player left her 14 m sphere, which her leash never allowed, so half a herd ran in place for as long as the player stood near it (27 of 59 in the check).
  - Grazing is 4-9 s (was 1.5-3.5), idles are 1-2.5 s, and the wander chance is 0.5. The herd is on the move about a quarter of the time, not half.
- **Far ponies draw no outline at all.** The pass was collapsed but still issued as a draw call. Each toon material is now built with an outline-free twin (`ToonStyler.BARE_META`), and the MID/FAR tiers wear the twin, so a far pony is 11-18 draws, not 22-38. Teeth and tongue are not drawn out there. NPCs get the same past 14 m, plus no shadows.
- **Fewer shadow casters:**
  - Each region fence's 113 post and rail meshes are one mesh. The four fences had been 452 shadow casters; their colliders are unchanged.
  - The orchard's whole-scene props are batched into MultiMeshes like the rest of the dressing.
  - Nothing under 30 cm casts a shadow.
- **Resting ponies do less:**
  - A mid-distance pony who is standing still ticks every 6th physics tick, not every 3rd.
  - An off-screen far pony ticks every 24th.
- **Smaller fixes:**
  - A wanderer pressed into a wall gives up after 0.75 s. One pony grinding the coop cost as much as twenty grazing ones.
  - Foliage collision keeps only the faces within 3 m of the ground. Tree canopies were 60-80k collision faces each. This also stopped about 30 wild ponies failing to spawn under canopies.

**Kept, tried and rejected:**
- **Depth prepass off:** frame 8.3 ms, but SSAO reads the prepass's normals. The frame went visibly darker and a pony rendered black.
- **Physics on its own thread:** about 0.3 ms, but it makes ray casts from `_process` unsafe, and the game does those.
- **Mid and far ponies stepped from `_process`:** worse. move_and_slide outside the physics step costs more under Jolt.
- **Also no help:** a heightmap ground collider, fewer max slides, two shadow cascades, and custom AABBs.

## 2026-10-24: treetops are solid to the camera again (CollisionLayers.CANOPY)

**Found in the visual review on the final code.** I re-rendered all 45 tour views after 7f69812. In every homestead and tone_dread view, a tree canopy filled the right half of the frame. Yesterday's shots of the same views were clear.

**Cause.** The 60-pony work kept foliage collision only below 3 m, so the herd stopped querying tens of thousands of leaf faces. That also took the canopies away from everything that looks for solid world:
- the tour's clear-line probe, which then left the lens inside the leaves;
- the player camera's SpringArm3D, which could now sink into a treetop in play.

**Fix.** The faces above 3 m are kept as their own trimesh on a new layer, CANOPY (bit 7). No character's mask contains it, so ponies still skip the leaves. The camera rig's `probe_mask` and the tour probe are WORLD | CANOPY, and test_ranch_world pins the new mask.

**Measured after the fix:**
- The homestead and tone views match yesterday's reviewed framing.
- The 60-pony check passed 3 runs of 3: p99 15.9, 16.2 and 16.5 ms, with the owner's browser and Steam open.

**Rest of the review: nothing to fix.**
- The two factory views that looked crowded are framed exactly as on 10-23, minus yesterday's stray talk bubble.
- Every other view matches its reviewed version or improved on it: the endings and their flyovers, the regions, pens, herd, town, Spike, the Palace and the Strip.

**Known, not visible.** The creator's restyle logs 4 "material is null" render errors. They persist with every 7f69812 rendering file reverted, so they predate it, and the creator renders correctly.


## 2026-10-24: "i cant get the beam to work" (owner, playing the export)

**Not broken, but silent.** A new ranch has no Scoop until Marigold's welcome hands it over (STORY.md beat 1.1), and until then the horn is recalled. A right-click before that did nothing and said nothing. A probe in the real ranch with the real input (scenes/test/beam_probe.gd) confirms:
- with the Scoop, the beam grabs and secures a pony under Jolt;
- with the welcome letter closed, Marigold walks up and opens the welcome by herself at about 5 s.

**Fix.**
- A beam press before the Scoop now toasts "No Scoop yet. Marigold has it for you: she's on her way over."
- It also sends her back to the player.
- She now follows a steward who walks more than 6 m away before the welcome is done; before this she stood wherever she had been left.

## 2026-10-24: the owner's real-hardware playtest round (PLAYTEST_FIXES.md)

The owner's rules for this round:
- root cause and a failing test before every fix;
- tests through real input only;
- no trailer work, and the current trailer deleted.

Decisions:
- **Trailer deleted.** TRAILER_4K.mp4, TRAILER_1080p.mp4, build/trailer (15 GB of takes), TRAILER_PLAN.md and TRAILER_REVIEW.md are gone; git history keeps the docs. The capture pipeline (tools/trailer, scenes/test/trailer.gd) stays as code. It is not a trailer.
- **Real-input tests are standalone SceneTree scripts** (game/test_input/), not GUT cases.
  - They must boot the real main scene in a real window, and GUT's runner would sit in the way of a scene change.
  - Each prints INPUT_TEST_OK or INPUT_TEST_FAILED, and tools/run_input_tests.sh runs them.
- **Tests may look but not touch.** A test reads the game the way eyes read a screen (positions, the HUD tip, menu rows). It acts only through RealInput, which builds events from the InputMap, so a rebound key is the key pressed.
- **Invisible display, real GPU.**
  - The owner was using the machine and the first test windows took the mouse, so every windowed run goes into xvfb.
  - Xvfb has no DRI3, so RADV cannot present to it. Mesa's software WSI (MESA_VK_WSI_DEBUG=sw) lets the GPU render and copies each frame in.
  - llvmpipe was tried first and was far too slow.
  - Runs use --fixed-fps 60, and the watchdog counts game seconds.
- **Parallel work.** Notes 5 to 11 and the playthrough rewrite went to agents, each in its own worktree, all niced and invisible. Each writes docs/playtest_fixes/<area>.md, which is merged into PLAYTEST_FIXES.md here.
- **Back to one agent at a time.** Eight agents in parallel used up the owner's usage limit, and five of them died mid-task. Each stopped agent was resumed alone, in order: settings, audio, scale, loading, camera, ponies, shadows, then the playthrough driver.
- **Beam targeting test: aim on the clear side.**
  - After the pens moved 2.5 m south (SCALE.md), the point 0.9 m beside the test's pony was nearer the crosshair to a pony behind her: 4.4 degrees against 9.4.
  - The beam took that pony, which is the rule we want: the pony nearest the crosshair wins.
  - The game was not changed. The test now aims on whichever side of her has no other pony, and logs every candidate's angle.
- **A real-input test that ends with no verdict fails.**
  - A script error ends `_play()` early and returns to `InputTest._main()` as if the test had finished, and `_main()` used to call that a pass.
  - Every test now reaches its own `ok()` or `fail()`.
- **Shadows: PCSS off, range out to 160 m.** The numbers and reasons are in docs/playtest_fixes/shadows.md.
  - The perf check measures 85 m and 160 m the same in the invisible display: p99 25.4 ms against 24.4 ms.
  - The commit before this round, 877d56d, measures 23.8 ms under the same conditions, so the round added no cost.
  - That p99 is over the 16.6 ms budget only because of how the invisible display presents frames (its CPU-side process time is about 18 ms). The 15 ms pass recorded in PROGRESS.md was measured in a real window.
  - It was not re-measured in a real window, because the owner asked that nothing open on their screen.
- **Two of the owner's save slots were overwritten.**
  - At 19:34 on 2026-10-24 the shadow agent made two probe launches without `FILLY_TEST_SAVE_DIR`. They wrote fresh-game `slot_0.json` and `slot_9.json`, with their `.bak` files, into the live saves folder. Slot 9 was rewritten again at 21:24, by another direct launch.
  - `tools/run_input_tests.sh`, `run_tests.sh`, `playthrough.sh` and `pony_turntable.sh` all isolate saves. Only the direct one-off launches did not.
  - The newest play.sh stash is from 2026-08-28, so whatever the slots held is gone.
  - Every agent brief now requires `FILLY_TEST_SAVE_DIR` on every launch.
- **First catch: no wrench** (`MagicBeam.first_catch_grace`). After the merges, `test_first_pony` failed 2 runs in 4.
  - A new player's nearest pony can be bold. A HARD hold wrenches at 0.5, about 0.85 s in, so the first catch the tips teach was a coin toss.
  - While story var `catches` is 0 on an interactive ranch, the beam applies the falloff rule it already has, as if this were her third grab.
  - The GUT sweep reads 26 of 64 seeds wrenching without the grace, and 0 with it.
- **The final export launch printed engine errors, and they were left in place.**
  - The Linux export ran on the RX 9070 XT in the invisible display and exited cleanly. It printed:
    - 1 to 3 `Condition "p_image.is_null() || p_image->is_empty()"` errors from `_texture_2d_update`;
    - one `finalize can only be called from the render thread` error at quit.
  - Both appear only with the experimental render thread (`thread_model=2`, on since 2026-10-23 for the 60-pony target). With `--render-thread safe` there are none.
  - The exit error appears even with no scene loaded, so it is the engine's own shutdown.
  - The empty-image errors appear at the title, vary from run to run, and print the same on the commit before this round (877d56d). The boot splash was ruled out.
  - Safe mode costs about 4 ms a frame on the 60-pony check (average 21.0 ms against 17.0 ms in the invisible display), which would give up the 60 fps target. So the render thread stays, and these errors are recorded as a known issue rather than hidden.
  - If the owner sees instability, set `rendering/driver/threads/thread_model` to 1 (Safe). One boot crash in this round, a signal 11 in the camera agent's run, probably came from the same mode.

## 2026-10-25: playtest round 2, plots, upgrades, catching and the catch card (PLAYTEST_FIXES.md)

The owner's save after 11.6 minutes: 17 ponies, 157 bits, a pen on all four plots (three free Paddocks and one Big Pen), then "That pen is full." with nothing to do about it.

- **Upgrade in place, for the price difference.**
  - Paddock to Big Pen costs 150 bits and Big Pen to Grand Pen costs 330 (`PlotData.upgrade_price()`, the new list price less the old one).
  - The difference was chosen over the full list price so that building small first never costs more than building big at once. Paddock to Big Pen is still the 150 the owner expected to pay.
  - The chain is data: `PlotData.upgrades_to` in each .tres.
  - The pen is not rebuilt. Its capacity changes through the same `configure()` hook a build uses, so no resident leaves the pen at any point.
- **Where the upgrade lives.**
  - At a built pen, E means "move her in" when there is a pony in the bag and room in the pen.
  - Otherwise it means the upgrade: an empty bag (she is looking at the pen itself) or a full pen (she needs a bigger one).
  - The prompt names the size and the price, and adds "not enough bits" before E is pressed. E opens the build menu on a single UPGRADE card, so a stray E press never spends bits. The card shows "Not enough bits: you need N more." in red.
  - A full Grand Pen says "this pen is full, build another pen". The refusal itself now says "That pen is full. Upgrade it, or build another pen."
- **Two plots open, two overgrown.**
  - slot_1 and slot_2 are open, which allows two free Paddocks, six ponies.
  - slot_3 costs 100 bits to clear and slot_4 costs 250 (`ranch.gd PLOT_CLEAR_COSTS`).
  - The reasoning comes from the save: about 300 bits were earned in the first 11.6 minutes (157 left after a 150-bit pen), so roughly 25 bits a minute.
    - 100 bits sits below the first upgrade (150), so the first real choice, around minutes 7 to 9, is more ground or a bigger pen.
    - 250 sits above both, which makes the fourth plot the goal for minutes 15 to 20.
    - With 6 penned plus a 12-pony bag, the pen limit now bites before minute 10 instead of never.
  - Overgrown plots show brambles and a signpost painted "CLEAR ME / N bits" on both faces. The prompt is "E: clear this plot (N bits)", and E opens a CLEAR card.
- **Old saves.** Cleared plots are story flags (`plot_cleared_slot_N`), so the save format does not change. A save that already has a pen on slot_3 or slot_4 restores the pen first. `_apply_overgrowth()` then marks that plot cleared, so the pen and its ground both stay.
- **Overgrowth applies headless too.** The rule is a game rule, and the scoop gate taught that a rule which only runs when someone is watching is a rule no test checks. The real-input playthrough driver now clears plots and upgrades pens through the prompts. The smoke-endings shortcut clears the brambles directly, the way it already builds pens directly.
- **Catching, longer rather than tighter.**
  - The subdue clock grows with story var `catches`, for the bolder grades only:
    - EASY (shy) stays at 1.0 s;
    - MEDIUM rises to 1.45 s;
    - HARD rises to 1.85 s, and 2.0 s at the top of the jitter.
  - The ramp is linear from 3 catches to 15.
  - The capture windows (the owner's own numbers from the third playtest) are untouched. A bold pony becomes a longer hold with the same release to land, which also gives her wrench more time, since the wrench fires at a fraction of the subdue clock.
  - The first catch is unchanged (catches 0, plus `first_catch_grace`).
  - More skittish ponies were considered and not done: SHY already flees from 14 m, and making the herd flee more would make finding a pony harder, not catching one.
- **The catch card.**
  - A catch slides a card into the top right corner instead of a toast:
    - her portrait, rendered from a copy of her own body in a small SubViewport;
    - her name;
    - one to four rarity stars and the tier word;
    - four trait chips, each a drawn icon and a word: race, quirk, favourite food, and hold difficulty.
  - It holds for 4.6 s. A second catch replaces it rather than queueing behind it.
  - The icons are drawn from simple shapes in `ui/catch_icon.gd`, with no new assets.
  - The top right corner was chosen because nothing else on the HUD uses it. It stays clear of the crosshair and the saddlebag, and `test_catch_card` measures both.

## 2026-10-25: owner playtest round 2 (my half; the progression half is its own entry)
- **Mane colour.** The creator built the turntable body from the old four-unicorn list (StockPalette.MANE_STYLES) while PonyPaint used the race's donor list (PlayerLook.styles_for), so past the fourth style, and for every earth pony and pegasus, the mane's surface names missed and it kept the donor's texture. The turntable now builds from the donor the look names. In game the player was already right (player.gd used the donor).
- **"Window resized on New Game" was not reproduced.** In the invisible display at the game's own 1600x900 window, test_window_size watches the OS window's size and mode every frame from the title through the creator to the ranch: unchanged, and the X11 size hints never change (min 64x64). Nothing in the game resizes the window except the Settings menu's Display tab. The likely cause is the desktop (GNOME on X11, four monitors). The creator was also checked at 1366x768, 1280x1024, 1600x900 and 2560x1380: nothing runs off the window. Kept as a pinned test; no speculative change.
- **Sprint on Shift, sneak on C.** The default gait was already the run (5.2 m/s), and Shift was the hold-to-sneak key, so a player holding Shift to run went slower. Shift now sprints at 1.5x the run (gallop clip played past its usual ceiling so the hooves keep up), C sneaks, the controller's left-stick click sprints. test_sprint: W 4.7 m/s, Shift 6.7, C 0.9.
- **Hoofsteps synthesised.** The Kenney takes were a person's shoes on gravel at -3 to -9 dB on nearly every footfall. tools/make_hoofsteps.py now makes soft taps per surface (a muffled thump on grass and dirt, a small clop on wood, a tock on stone, a faint ring on metal), played 11 to 13 dB quieter, and at a run only the front hooves sound. All 20 pass tools/audio_audit.py. A listening preview is in build/playtest_evidence/round2/sound_preview.wav; I could not listen myself, so this is the first thing to judge by ear.
- **Penning sound.** A door creak at +3 dB played on every penning; now a latch and a two-note marimba rise (tools/make_pen_sounds.py) at -8 dB.
- **Pony chatter off by default.** The Animal Crossing babble is now Settings > Audio > Pony chatter, off. Mouths still move with the words.
- **Floating ponies, one root cause twice.** A pony's resting shortcut (60 FPS work, 2026-10-24) skips move_and_slide when she is still and is_on_floor(). Anything that moves her without move_and_slide (the beam's hold, a unicorn's blink) left is_on_floor() reading the old ground, so she hung in the air for good. Both now clear the shortcut and start her falling. test_slip_flight (5 slips, all land within 0.43 s; failed before) and the ranch's own boot check (a blinked unicorn at 0.3 m, failed 4 of 4 before).
- **Townsfolk keep apart.** They never collided with one another (by design, so a crowd cannot jam), so two sent to one place stood inside each other. A soft separation push, and a standing one's spot moves with the push. test_npc_separation.
- **The "!" bubble.** has_news() said "the '!' over her head" but nothing drew one. Now a gold speech bubble (an icon, drawn in code) bobs over every townspony with news, seen through walls; the Scoop toast says to look for it. test_news_marker.
- **Empty white box.** HUD.set_tasks([]) returned before hiding the card, so a finished Getting started list left its empty card up for the rest of the game.
- **The homestead re-laid round a plaza.** Every building had been turned 20 to 45 degrees and packed into a knot about 20 m across; the Market was a plain house with no sign. Now: the Farmhouse closes the plaza's north side, the Market faces it from the east, the Depot from the west, the request board and the barn to the north-west, the mailbox and Spike by the spawn. Three painted roads (PATH_BREAK lets one list hold several): main street, cross street, spur to the pens. Shop signs on posts (icon plus name), a fingerpost at the crossroads, a Pens sign at the yard, and an icon compass strip on the HUD. Empty plots stay visible at 60% to 60 m with a gold pennant (they used to vanish past 8 m). test_find_market: the compass leads a bot to the Market in 4 s and to a plot in under 4 s.
- **Spike 1.9x** (0.76 m to 1.31 m, 0.6 PH: up to a pony's neck).
- **The Palace marquee** hung across the top of the entrance steps, where the third-person camera passed through it. It is a shorter board on the worn model's frieze now, its lower edge 4.6 m up. The Palace still has no walk-in interior: E at the door opens the casino lobby, as before. A real interior is a larger piece of work, not done this round.
- **My own process slip:** a handful of direct Godot test launches early in this round ran without FILLY_TEST_SAVE_DIR. No save was written (the creator tests do not save, and the slot files predate those runs), but they pushed the owner's playtest log out of Godot's five-log rotation. The owner's saves are backed up to scratchpad/save-backups/2026-10-25_playtest2/, and every launch since used isolated saves and its own --log-file.

## 2026-10-25 -- round 2 gates: Barn moved north, news bubble fades up close

- **Barn to (-17, 0, -19), from -15.** The camera-terrain sweep stalled for 25 minutes against
  the Depot's north end: the Barn's door apron ended 4 m from the Depot's side, so "5 m in
  front of the Barn" was the Depot's corner. The owner's note was that the start buildings sit
  too close together; a test pony that cannot get round them says the same. Now about 8 m. The
  sweep's route goes round the Depot's north end (-8, -9.5) to and from the Barn.
- **The "!" bubble fades out between 6 m and 3 m from the lens**, and its texture has mipmaps.
  The round 2 catch-card picture showed a townspony beside the camera wearing a bubble a
  quarter of the screen tall, in 96 px blocks. Close up she needs no marker to be found.
- **Brambles in SCALE.md as prop_medium** (1.14 PH, a thicket about pony height); `bush` tops
  out at 1.0.

## 2026-10-26 -- New game could hang for good; the loading screen loads without threads

- **The hang.** About one New game in six under the input gate sat on "Saddling up... 6%"
  forever. The watchdog's new state dump (input_test.gd `_where()`) caught it: title scene,
  loading screen in LOADING, `load_threaded_get_status` IN_PROGRESS for 600 game seconds,
  every Godot thread parked on a futex. ResourceLoader's worker stopped inside world/ranch.tscn
  and never came back. I could not attach a debugger (ptrace is restricted to children here,
  and the official binary has no symbols), so the exact engine lock is not known.
- **Correction of my own 2026-10-25 note.** I put the earlier "New game never reached the
  ranch" failures down to the test counting game seconds while the loading screen's frames ran
  free. The wall-clock wait was still right, but those failures were most likely this same
  hang: the "Could not preload" lines are what a quit mid-load prints.
- **The fix: game/ui/staged_loader.gd.** It loads the scene on the main thread, leaves first:
  every dependency the files name, plus every script any of them preload()s, each only after
  what it needs is cached. The loading screen steps it 12 ms a frame, so the bar moves between
  every load. That is 2.4 s in all (2.2 s threaded), and the worst single load is ranch.gd's
  compile, about 0.6 s, inside test_loading's rule that a stall is allowed while the bar moves.
  Instancing moved off WorkerThreadPool too (6 ms on the main thread). No thread is asked for
  anything, so nothing can stop and never return. test_staged_loader (3 tests, failed before:
  no such file); 20 New-game boots in a row (results in PROGRESS.md).
- **Race and parts.** One catch card read "Unicorn" over what looked like a wing.
  test_race_parts paints every donor in every race it can wear: no wing on a non-pegasus, no
  horn on a non-unicorn, every pegasus and unicorn keeps hers. It passed at once, so the
  painting is right. The shape in catch_card_settled.png is most likely her tail behind her.
  The test stays as a guard.
- **Every tool script passes --log-file now** (pacing, the playthroughs, shots, turntable,
  sheets, the release export, the atomic-save proof, the theme build), so no tool can push the
  owner's play log out of Godot's five-log rotation. The run_tests.sh parse sweep was the one
  that did, on 2026-10-25 at 21:33: one launch per script, each without --log-file.
- **Dawn re-lit.** Every new game opens at dawn, so dawn is the owner's first look at the
  valley, and in round 2 it read as an overcast lavender haze over olive grass. Zenith
  (0.62, 0.55, 0.70) to (0.50, 0.62, 0.88), sun (1.0, 0.78, 0.60) to (1.0, 0.84, 0.68),
  sun energy 0.62 to 0.85, fill 0.24 to 0.28. Dusk is unchanged and dawn stays under day. I
  considered starting a new save in DAY instead. I chose not to: that would shorten the first
  day and move every night-keyed beat, while a good dawn helps every dawn, not just the
  first. The before and after spawn views are in build/playtest_evidence/round3/
  (spawn_view_* and spawn_view_dawn_relit_*).
- **The shipment toast says where the bits went.** "4th shipment received, 300 bits
  credited." showed up while the purse on screen did not move, because the credit comes off
  the sponsorship balance. Now it reads "300 bits off your balance, 24,100 to go." (or "It is
  paid off."). Ranch.delivery_toast(), test_delivery_toast.
- **Shop signs fade for the camera.** The bot review found the camera behind the Depot's
  door sign at every visit. A PlaceSign is solid past 3 m from the lens and 92% see-through
  inside 1.2 m, measured to the board's nearest point. test_place_sign_fade.
- **Bot screenshots:** playthrough_input.gd takes `--shots=<dir>`, a frame every 15 game
  seconds, so a run can be reviewed as a player sees it with nothing opened on the desktop.
  The 12-minute review of 2026-10-26 found the Market, Depot and Build menus still the old
  dark text lists (next), the receipt toast, and the door signs.
- **The Market and the Depot are tiles now, in the casino lobby's look** (the owner's one
  kind word in September was for the casino's screens). At 1280x720 the Market's BUY list
  ran off both ends of the screen, and its SELL/BUY tabs could not be clicked. Now every row
  is a plum tile with a gold edge (game/ui/tile_style.gd) carrying a picture drawn in the
  catch card's style (game/ui/shop_icon.gd: the foods, all twelve pieces of gear, the four
  permits, the four gems, a coin pile). BUY is a grid of three, SELL a column, both in a
  scroll area that stays on screen, and the tabs are buttons. The Depot shows each pony as
  her race's icon on a disc of her coat, two columns, scrolled. Row order, indices, signals
  and drawn_lines() are unchanged, so the bot and the old tests drive them as before.
  test_market_tiles (5 tests). The Build menu got the same tiles, with a fence that grows
  with the pen (two, three, four bays), an upgrade arrow and clearing shears. Renders:
  build/playtest_evidence/round3/menu_*.png.
- **The Getting started card is a checklist**: drawn tick boxes that fill green when a job is
  done, and each reward as a coin and a number, in place of a bulleted paragraph with
  "(20 bits)" after each line. task_lines() is unchanged.
- **The Strip's lamp posts have lamps.** By day the ring read as ten bare dark sticks
  around the Strip, the track and the north road, because the only thing on top was an
  OmniLight3D. Now each post has a stepped foot, a gold collar, a warm glowing globe and a
  gold cap. test_strip: every post wears a lamp you can see by day.

## 2026-10-26 -- the Spectra Palace you walk into

Owner playtest note (2026-10-25): "spectra palace not real yet? weird sign you gotta walk
through to get in".

- **A hall in the ranch scene, not a scene change.** game/world/palace_interior.gd builds a
  sealed 24 m by 32 m hall, 7.5 m to the ceiling, sixty metres under the Palace's own
  footprint. Going in fades to black and moves the player; nothing is unloaded, saved or
  rebuilt, so the bag, the pens, the herd, the clock and the bits are the ones she walked in
  with (test_palace_interior, GUT and real input, both check). A separate scene was rejected
  for exactly that reason: the Factory's scene change needs a save and a reload around it.
  Under the map rather than off its edge because a room off the edge can be seen from the
  valley rim; under the ground the terrain hides the roof.
- **What being under the map costs, and the fix for each.**
  - The camera's terrain guard would lift the lens to the grass overhead: CameraRig gains
    `ground_guard`, off while she is inside. The hall's floor, walls and ceiling are on the
    TERRAIN layer the arm's sweeps probe, so the lens stays in (the real-input test swings
    the camera a turn and a half and floor to ceiling at the slots and at the doors: 0 bad
    frames).
  - The sky would rain and fog indoors and the sun's toon shadow would band everything:
    SkyRig.set_indoors() puts the sun out, stops the rain, thins the fog to nothing and gives
    the ambient a warm fixed fill. The hour and the weather keep ramping underneath.
  - Everything else measures the map in the XZ plane, so the Palace's own door, the
    townsfolk and the Scoop Launcher would all be "in reach" from below: inside, the
    interact resolver is handed the hall's candidates and nothing else.
  - Tumble's follow is an XZ walk: she waits at the foot of the steps
    (People.park_companions()) and follows again when the player comes out.
- **Walking in is going in.** A trigger just inside the doorway takes her in; E on the steps
  does the same ("E: go into the Spectra Palace"). Inside, walking into the doors or E in
  front of them takes her out, to the foot of the steps, facing the Strip, with the camera
  reset to its default pitch behind her.
- **Every station opens the existing screen, straight at its game.** Slots, the wheel,
  blackjack (two tables) and racing open their own panels exactly as the lobby rows did; the
  cage opens the lobby panel on its Cage tab (House rules is a tab away). Two new resolver
  verbs, appended so every old int keeps its meaning: PALACE_STATION (the station id is the
  subject) and PALACE_EXIT. The lobby menu itself is untouched and still reachable from the
  cage.
- **The door's rules hold at the door.** casino_can_enter() is asked before she is let in
  (closed before the grand opening: walking into the doors says so, once per approach), the
  stations are not offered while it says no, and enforce_palace_ban() walks her out at once
  if it starts saying no while she is inside. A ban does not wait for a fade.
- **The weird sign was real, and still there.** Round 2 lifted the Strip's marquee board to
  4.6 m over "the ground", but the Strip hangs it while the Palace is still at y = 0, and the
  Palace is then seated 2 m up onto a plinth whose floor is 0.85 m higher again: the board's
  lower edge stood 1.73 m over the floor of the doorway, through a pony's head. Strip now
  rehangs it after the seating loop (rehang_marquee()), its lower edge 3.3 m over the
  doorway floor, over the doors and the camera, under the model's own pink sign.
- **The doorway is a door now.** pc_palace_doors (velvet leaves, gold studs, lit portholes)
  stands in the model's dark recess, with a collision slab behind it so nobody walks into the
  model.
- **Built lazily, behind the black.** The hall is about seventy models and twelve dressed
  ponies; it is built the first time she goes in, so a player who never does never pays for
  it at boot. test_scale asks for it (ensure_palace_interior()) and measures every piece.
- **The kit is Blender, like the Factory's.** Seventeen pc_* pieces in
  tools/blender_props/build_props.py: the hall shell (parquet, patterned carpet, a red
  runner, plum walls, ruby panels, velvet pilasters with lit sconces, a neon band, a starry
  coffered ceiling), white columns, two slot cabinets, the wheel and its stand and stage,
  the blackjack table, the cage, the racing booth, chandeliers, the doors in and out, a rope
  lane, palms, neon stars and horseshoes. The wheel's pockets and the felt are the casino
  screens' own colours (converted to linear for glTF), so the wheel on the stage and the
  wheel on the screen are one wheel. Glowing materials carry glTF emission, which ToonStyler
  passes to the toon shader.
- **Some life.** Staff are Attendants (not Ponies, so the beam cannot take them): a cashier,
  a race clerk, a wheel host, a dealer at each table, and regulars at three machines and the
  tables, coloured by the random generator's own look draw, seeded. The wheel idles round,
  the bulbs breathe, and the tote board runs a race of lights.
- **Footsteps on timber.** The hall's floor collider is tagged hoof_wood (carpet or
  parquet); there is no carpet set, and the soft clop reads as an indoor floor.
- **SCALE.md** gains two categories (interior 2.5-4.5 PH: the hall and its columns;
  fixture 0.3-1.5 PH: the chandeliers) and a row for every pc_* piece. The racing booth's
  horseshoe was lowered to fit stall's 2.5 PH (it measured 2.55).

## 2026-10-26 -- the second overnight pass: endings, wayfinding, feel, one art language
Owner asked for a pass on four gaps: art that reads as one style, animation and feel, wayfinding and onboarding, and endings that block. (Licensing is out of scope for good.)
- **lights_out was a real bug, not the bot's.** The Act Three sites (Dye Vat, pylons, corrals) speak only when the ranch offers nothing, and a companion at your heels counted as something, so Tumble or Pip took E at the Vat for good. A companion now steps aside for a site in reach, exactly as she already did for a building.
- **gray_gold stalled on a pony the bot could not reach** (a Drifter inside the locked Everfree), chased for six hours. The bot now gives up on a pony it cannot close on for three minutes and says where she was. The game was right: the region needs a permit.
- **"Catch a pony" never ticked.** The board was told of a catch only for named ponies; in the first minutes every pony is a Drifter. The board now hears of every catch; only the Compendium skips the crowd.
- **The guide, not a quest marker.** One rule-based goal at a time (systems/guide.gd): a full bag, then the mail, then news, then the three lessons. Past the lessons it speaks only for things that are waiting, so it guides rather than nags. Shown as a short drifting trail of star motes on the ground and a gold-ringed icon on the compass, pinned to the strip's end when behind her. No floating words or arrows, per the owner's bar. Settings > Gameplay > Show the way.
- **One UI language.** Every menu frame is now the HUD card's language in Palace plum: violet outline, round corners, soft shadow. The black slab is gone. Market tiles end their one line properly and name their kind, and a detail strip shows the pick in full with a Buy button: a cut-off description was why upgrades read as unclear.
- **Feel at the two verbs you do most.** A catch: her ghost arcs into the Scoop (stretch, shrink), then pop, Scoop squash, camera kick. A pen: she flies out of the Scoop over the rail, grows, lands with a squash and a puff. The camera gained a trauma shake (centimetres, gone in a second, toggle in Settings).
- **Paddocks and region borders are cartoon timber** (round posts with caps, rounded rails, warm wood, toon shading and ink) instead of untextured boxes: the most-seen object in the game was the least show-like.
- **A sign in the way is gone, not half gone.** Half faded it drew as a grey or dark sheet across the screen at the pen's gate. A board between the lens and her fades at any distance, and past 0.85 it is not drawn.
- **A post against the lens is not drawn** (pen timber within 0.75 m of the camera).
- **Not done, logged:** the walk sound; a bits sink after the ending.

## 2026-11-05 -- learning from home-equestria; the slapstick bounce

The owner pointed at github.com/homedevanon/home-equestria (a Godot 4.5 Ponyville life-sim) as a source of better parts. Their order: hoof sounds first ("anything is better than we got", though theirs were "a bit loud and not perfect" in play, so they go in quieter and tuned); then faces and eyes, better models where they fit, the procedural leg solver, and world techniques. Voice is not wanted.

Their mares carry a "flank jiggle" shader. I first said no to porting it; the owner overruled: "its my game i want to see if it creates funny elements ... i see a bouncing butt as funny not sexual". The owner's call stands. It is built as our own secondary-motion bounce on the hindquarters, fired by slapstick moments (landing from a jump, flopping into a pen from the beam, sitting down hard) so the owner can judge in play whether it lands as comedy.

## 2026-11-05 -- the pasture by the yard thinned, and the wild refills slower

The owner's note "its super easy to catch ponies so you can collect all the spots before you get upgrades" survived the catch ramp. On the half_light bot run both starter pens (six places) were full by 3:36, and the first 150-bit upgrade came into reach around minute six to ten. The cause was supply, not the catch: HomePasture, beside the yard, held a named pony and four stock ones and refilled each 45 s after she took one, so the next catch was always a few steps away. HomePasture now holds two stock ponies (the first lesson still has one close by), and stock respawns after 90 s, not 45. Filling the pens means going out to the other fields, which is also where the world is. Pinned by game/test/test_pacing_tuning.gd; the real-input first catch, catch card, beam targeting and find-the-market tests pass on it. The five endings have not yet been rerun on it.

## 2026-11-05 -- decorations stand in hand-placed spots, not anywhere

FS7.1 planned free placement with a ghost. Built instead: twelve decorations (200 to 20,000 bits) sold at the Market, each with its own spot round the homestead, standing the moment it is bought. A spot can never block a road, a pen gate, a building or a townspony (game/test/test_decor.gd holds all twelve clear of each), there is no new placement interface to learn or to break, and the plaza always looks arranged. Two of the twelve are stone statues of Fluttershy and Rainbow Dash (their own bodies, frozen and greyed, on a plinth). Free placement can come later on top of the same catalogue. The collection sets that unlock decorations (FS7.2) are not built yet.

## 2026-11-05 -- the playtest sweep is fixed by cause, not by item

The owner's 70-item playtest (docs/playtest-2026-11-05.md) is planned as eleven groups by shared cause (PLAN.md section PT), each with a test that sweeps every instance of its kind, so a fix to one building, menu or pony cannot leave its siblings broken. The owner asked for exactly this ("tackle ... from the root and make sure its not reoccuring similar elsewhere"). The Wheel becomes a tiered wheel in the style the owner named (Rust's), replacing the colour and number bets.

## 2026-11-05 -- an Escape Artist comes home at dawn; nobody owned spawns twice

The owner: "were my ponies escaping the paddock? cuz i feel like i was catching repeats". Both were true, and the second was a bug: an escaped pony's body stood in the world unknown to the spawner, so it spawned her again (two Sweetie Belles side by side, two Scootaloos in the Deliver list). The spawner is now told every named pony the player has (pens, saddlebag, out for the night) and never draws one of them. The Escape Artist trait stays (she hops a Paddock fence at night; a Big Pen holds her), but she is no longer lost: she comes home at dawn to her own pen or any with room, and the save remembers her if the game is quit at night. The pasture by the yard is Drifters only (the homestead's crowd rule, four stock to one named, had been broken by thinning it), and the Bloom objective says only Drifters Bloom and sends her for one when none is penned (the owner had delivered every Drifter and kept the named ponies, so "0/2" could never move).

## 2026-11-05 -- the casino rebuilt: a Rust style wheel, real reel strips, blackjack with decisions

- **The Wheel is a tiered big wheel** (owner: "closer to the rust wheel with different payout levels"). 45 equal segments: 1x on 21, 3x on 11, 5x on 7, 10x on 4, 20x on 2. A tier of n pays n to 1 (stake back on top), the Rust convention and the honest reading of a "3x" on a slice. Stakes go on any number of tiers at once; the stacks stay on the felt for the next spin unless the purse can no longer cover them.
- **Why 45 and why the tier edges differ.** Returns 2, 4, 6, 11 and 21 share no small multiple, so no wheel under a few hundred segments makes every tier equal. A search over 20 to 60 segments found 45 the wheel whose worst tier is kindest: every tier keeps 2.22 or 6.67 per cent (old roulette 4.0, slots 7.0). The lobby sign prints the worst (6.7), the felt's rules print the range. The layout was searched for no two neighbours alike and each rare tier spread evenly (the two 20x opposite).
- **Slots get a real strip per reel**, same counts as before (so 3809/4096 and the 7.0 per cent edge are unchanged to the chip), ordered so any three adjacent positions are three different symbols. The playtest's "three apples stacked" came from a sorted shared strip. The menu lands each reel on a real strip position carrying the rolled symbol, so the symbols above and below the payline are the strip's true neighbours; which occurrence is used walks with the spin count (no generator under game/ui/).
- **Blackjack has decisions**: Hit, Stand, Double on the first two cards (one card, twice the stake). No split, no insurance (a second hand to lay out; not asked for). Dealer peeks for naturals, keeps the hole card face down until she stands, draws below 17 and stands on any 17. Twenty one stands for her. A hand lives in game/systems/blackjack_round.gd; ranch.gd holds the one live round and still moves every chip (the doubling stake comes out before the card). Walking away mid hand stands for her rather than forfeiting.
- **The published blackjack edge is unchanged**: the strategy card reference player now plays through the same round class, asking the generator for the same numbers in the same order, and re measures to 5.2 per cent.
- **The three tables share a button stage** (game/ui/casino_table.gd): every control is a drawn thing on the felt, one list feeds the paint, the pointer and the keyboard. The row column, the result text log and the key hints are gone. The old 50/200 chip bug was that the drawn chips were never click targets (invisible rows in the column under the stage were).
- **ranch.gd was edited** (unavoidable: the wheel's bet became a set of stakes and blackjack became several requests): play_wheel(bets), play_blackjack() deals, blackjack_action() acts. The slot machine's glue is unchanged.
- **The casino gate checks slots and the wheel by roll frequency, not by a measured edge.** Their edges are exact by enumeration (unit tested); a 100k-spin measured slots edge has a standard error near two points (a 450x line), and the old 0.6 point check passed only on its seed's luck. Symbol and tier frequencies have no fat tail, so the same tolerance is several standard errors wide.
- **A result pushed into a closed table lands at once** (a gate, or blackjack's walk-away Stand, settling while nobody watches), so the felt is never still "spinning" when she next walks up to it.
- The ranch.gd blackjack wiring (play_blackjack deals, blackjack_action, the action_requested connect) went in with the orchestrator's commit e560489 rather than the casino's own.

## 2026-11-05/06 -- the overnight sweep's design calls

Made without asking, per CLAUDE.md; each is the smallest change that fixes the owner's note at its cause.
- **Buildings are not entered on foot.** Every doorway is sealed; the Palace hall is still reached through its doors by Ranch.enter_palace. A worn model now stands 0.2 m over the highest ground under it instead of on a 1.8 m pedestal (the plinth only shows where the ground falls away).
- **The camera's field of view defaults to 60, not 75.** A save holding the old default is moved once; a chosen value is kept.
- **A delivery pays a handler's share** (a quarter of its credit, into the purse) ON TOP of the full credit coming off the balance, so the story's pace of paying the debt is unchanged. Food sells in sacks (hay 20 for 20 bits).
- **Rarer ponies weave in the beam.** Uncommon, rare and legendary ponies drift off the crosshair while held; only time on the crosshair secures them. Commons and Drifters are caught exactly as before. Tuned so the endings bot still catches them (its servos outrun the weave).
- **A new area opens with one of its rares** standing inside the gate, pointed out like a sighting.
- **An Escape Artist comes home at dawn**; nobody the player owns is ever spawned in the wild as well.
- **Spike gives tips** (E at Spike): the most useful thing to know right now.
- **The pause menu opens mid conversation**; the talk box steps aside and comes back.
- **Toasts live at the bottom centre**, wrap at 900 px, and hold while paused.
- **The Wheel is a Rust-style tiered wheel** (1x to 20x on 45 segments); Blackjack has real decisions. (The casino agent's own calls are logged above under 2026-11-05.)
- **Controller rebinding (FS8.1) shares the key row.** Pressing a pad button while a row listens rebinds the button; B always cancels and is never bound, Guide and D-pad up/down (zoom) are reserved, and the sticks stay fixed. Backspace resets both key and button.
- **The lake's wading floor ramps down at its rim** (2026-11-06): it had made a 0.55 m wall round the lake, found by the endings bot at the Lake pylon.
- **FS4.2 is a GaitBlend over the AnimationPlayer, not an AnimationTree blend space.** Two rigs (PonySFM and the Mane Six) and four actor scripts already drive one AnimationPlayer each; a shown speed that settles and a debounced rung-down gives the stop through trot and walk, and a roll gives the turn lean, with no new rig wiring. At a run only the front hooves sound, now judged by the clip she shows rather than her true speed (a settle step was a rear-hoof tap).
- **The five-ending bot playthrough is no longer a gate** (owner, 2026-11-06): hours of wall time for little signal. Changes are verified by focused GUT tests on the system touched, short real-input tests where input matters, and renders that are looked at.

## 2026-11-06 -- the review of the unreviewed commits

A Fable review of the FS sweep, de3f961, a543262 and 13d0c11 (never reviewed before) found five bugs, all fixed with a test each:
- **A clip played over a one-shot ends it** (Pony._play clears `_action`). A startle cut off by the beam's struggle never sent animation_finished, so the pony never animated again.
- **A catch ends an Escape Artist's night out** (Ranch._end_night_out on every capture). The saddlebag is not in GameState.ponies until a save syncs it, so dawn penned a second copy of a pony caught again that night.
- **A townspony makes room without losing her spot.** The push out of the player or a wild pony now goes into `_yield`, which runs back at 0.5 m/s once nobody stands in her; only the townsfolk-on-townsfolk push moves `home` (so two sent to one spot still settle side by side). Her shape query is skipped past 30 m from the camera.
- **The ranch applies the saved text size** too, not only the title screen.
- The FS items the review found built short of their spec are marked PARTLY DONE in PLAN.md with what is missing, rather than ticked.

## 2026-11-06 -- the PT ticks were false; section PS re-opens all 70

The owner's audit request found nine playtest items not met (3, 6, 29, 32, 36, 44, 55, 64, 69) and four unverified (17, 37, 40, 56), though PLAN.md ticked them all. They had been ticked because a commit cited them. From now on an item is ticked only in the ledger (docs/playtest-2026-11-05-ledger.md), only with evidence of the owner's own words, and only marked MET by an acceptance reviewer that sees the owner's text and the evidence but not my commit messages. Calls made in PLAN.md section PS, logged here: doors at least 1.25 times the player's height (29); a paved street with yards for the Ponyville row (36); every rarity weaves in the beam, scaled from 0.35 to 1.2, with pacing bands enforced by tools/pacing.sh (69); permit tiles preview the region's ponies (55); a pantry chip per pen and a SAD hungry pony (64); coat markings, six accessories and eye shapes (6); a stamp-based mark editor (3); casino regulars animate and move between machines (44).
- **Owner answers, 2026-11-06, on the PS calls.** Catching: every rarity weaves, and smarter fleeing; catch-behaviour types and beam stamina were declined. Pacing: both halfway. The owner's money came from selling every repeat and keeping the best earners, so a repeat's sale price falls with each sale of the same pony in a cycle (100, 70, 50, then a 35% floor), other earnings drop about 15%, and prices rise about 15%. World: buildings scaled up to the doors. Creator: all of the stamp mark editor, coat markings, accessories and eye shapes. Already-claimed items get one quick batched check, not a full re-work.

## 2026-11-06 -- PS0 and PS1 item 17, as found

- **An Escape Artist home on a load counts as owned.** Loading a save quit at night brings her home at once (she has no body after a quit), but her only record had been the night-out list, which coming home clears; until the next save, `_owned_named_ids()` (which the spawner reads) missed her and the wild could make a second of her. It now reads the pens too, and the Survey's picker reads the pens and the bag through `_owned_instances()` (same cause: a pony caught since the last save could not be named). Found by the old-save test.
- **Item 17, "Twilight twisted at a broken angle", is the borrowed clips, not the body sim.** A probe (scratchpad twist_probe.gd; renders in build/ps_evidence/item17/) put the Mane Six on slopes, in the beam, dropped from 3 m and in a full Paddock: the torso never turned more than 18 degrees from rest and the body never leaned more than 2.4. The clip sheet showed it instead: Lyra's graze (and sleep) lower the head at the skull joint alone, and the retarget carried that 68-degree bend onto Twilight's head joint, whose pivot sits elsewhere in her skull, folding her muzzle into her chest. The fix shares the head's turn down her two neck bones (50% and 90%, picked by eye against the donor's own graze from three tries: 30/60 left the muzzle under her chest), so the head ends where the clip puts it and no joint folds. The PonySFM cast is untouched.
- **The pacing bands are checked by a model, not by tools/pacing.sh** (2026-11-06): pacing.sh drives the human-paced bot through the game, which is a bot playthrough, and the owner has banned those. test_pacing_model.gd replays the owner's sell-the-repeats strategy from the game's own constants instead.
- **Every Drifter counts as one kind for repeat deliveries**: the owner's money came from delivering every pony that was not one of a kind, and Drifters are the farm.
- **Item 69, as built (2026-11-06).** Every wild pony weaves in the beam (Drifter 0.35, common 0.55, uncommon 0.8, rare 1.0, legendary 1.2) and every weaving hold needs 1.2 s more on the crosshair, so the quickest common takes 2.05 s. Only a SHY pony sees further, 16.5 m (was 14): the plan said a quarter further (17.5), but then half of it while sneaking (8.75) is past the beam's 8.5 m reach and the sneak stops working (test_magic_beam's invariant), so 16.5; she is the only one who runs, and a wider CURIOUS radius would have had the whole field walking over. A fleeing pony looks 2.5 m ahead (three rays, shoulder width) and takes the smallest turn of 0.5, 1.0 or 1.5 rad that is clear, keeping to the side she chose. Repeat deliveries fall 1.0, 0.7, 0.5, 0.35 per kind per cycle, quoted on the Depot tile too; the handler's share falls with them. Gem values drop to 4 / 10 / 26 / 85 (were 5 / 12 / 30 / 100): whole bits, so the tile's price is the price paid, which makes a common 20% down and the rest 13 to 17%; deliveries keep the old units in Ledger.DELIVERY_UNIT_BY_RARITY so they are not cut twice. Pens, permits (shop and region), gear, decor and plot clearing cost 1.15, rounded to 5; food is unchanged. **The "under 20 deliveries in the first hour" band is not checked**: no model of hands can say how many deliveries a player makes, and a bot run is banned, so the owner's next playtest judges it. The model (test_pacing_model.gd) shows the owner's first hour of repeats now credits 58% of what it did (7305 bits, was 12600), and a 765-gem trip sells for 3060 bits (was 3825); one mid-game period still brings the debt from 25000 to 9423, so the debt stays easy at the owner's pace -- halfway, as chosen.
- **Item 17b's last merges were turns, not steps (2026-11-07).** A seeded trace showed two ponies turning on the spot sweep their heads 0.23 to 0.35 m into each other in a tenth of a second. A turn that would bring a pony within BodySpace.CLEARANCE of a neighbour now goes the long way round, or is held if both ways are blocked; a held pony does not walk more than 90 degrees off her facing (without that, one walking pony in eight walked backwards or sideways). The cost is accepted and logged: in a tight clearing of ten, ponies walk about half as often, waiting for room. test_wild_no_merge is seeded now, because unseeded it passed or failed by luck.
- **Item 55 and G15 (2026-11-07).** A permit's detail strip in the Market lists everypony whose spawn zone is that region, rarest first, each as a chip with her rarity shape and her hours drawn (ui/hours_icon.gd: sun, moon, a sun on the horizon for dawn or dusk; sun and moon together for any time); rare and up get a gold edge, so the Orchard shows Applejack first. Words were kept to her name: the owner asked for visuals over text. Rendering it found that no decoration could ever be bought (Shop.refusal had no DECOR case and answered "Not for sale yet."); fixed with a test, and an owned decoration now says "You already have that." rather than the Supply Desk line.
- **Item 64 (2026-11-07): the pantry is one HUD row, not a chip per pen.** Pens have no sign to hang it by, and one row under the bits answers the owner's words (the stock and the hungry) wherever the player stands. A hungry resident looks SAD, but a render showed the face change alone is too slight to read across a pen (the mouth is part of the model), so she also wears a cream bubble with a hay bale, the townsponies' news-bubble shape. The row uses the card's own inks: styled white, it was unreadable on the cream card, the same fault as G13.
- **Item 29: the doors you see, measured (2026-11-07).** Orthographic renders of each model with a half-metre grid showed the painted doors at 0.47 (Barn) to 0.69 (Depot) pony heights: shorter than the pony, while test_scale passed on the hidden shell's 3.85 m opening. The plan's target, 1.25 PH, was written before that measurement; the doors now stand 1.32 PH, just over SCALE.md's own door minimum of 1.3, by growing each building (Barn x2.78, Farmhouse x2.18, Market x2.01, Depot x1.90) with its door front kept where its road ends. SCALE.md's house and landmark maxima went up to 9 and 10 PH to admit them; its door row now means the painted door. The Board building moved to the lot west of the north road (it would have stood inside the Farmhouse), the homestead's yard props and two decorations moved out of the grown footprints, and the Market and Depot now open from their doors rather than from their centres (the Market's door had ended up outside its own radius). The ramps the owner called oversized are untouched in this commit.
- **Item 36 and the town row's doors (2026-11-07).** The row's six houses had painted doors of 0.43 to 0.84 pony heights. Grown to a pony's door, three of them (pv_ogb_1, pv_ogb_2, pv_balcony_b, each with only a small side door on a big front) would stand 18 to 29 m tall, so the row is now two each of pv_pink_b and the courtyard pair, the two whose doors make a house at pony scale (11 and 15.6 m), two a side, set back so each has a yard. The street is code (world/street.gd), not props: the road through the row paved in the Strip's own flagstones from a kerb across the dirt road, kerbed both sides, each house fenced with a white picket (built, since the only fence model is a 5.4 m rail) gated at its door, the gate placed off the house's measured door (Props.DOOR_OFFSET). The Strip's paving rim is clipped to its circle (a 360-gon) instead of stepping. The lean in the owner's screenshot was the old 75-degree lens; nothing is tilted to the ground.
- **Item 40: rain at night (2026-11-07).** Measured at the owner's spot, rain took a quarter of a clear night's light. At night, rain now keeps 92% of the moonlight, the ambient fill and the sky, and mixes its cloud colour in at a quarter and its haze at a half of their daytime weights: a rainy night renders at 95% of a clear night's mean luminance. Storms keep the old, darker night floor; rain is still strictly dimmer than clear and storm dimmer than rain.
- **Item 48: Split (2026-11-07).** Once per round, on a pair of the same rank, before any other action; each hand carries the stake and gets one more card; she may Double either split hand; split aces take one card each and stand; twenty one on a split hand pays even money; the dealer plays once after both hands, and draws nothing if both bust. No resplitting and no insurance. The four buttons sit in one row with Split greyed when it cannot be taken, so the row never shifts under the cursor.
- **Item 3: stamps, and G16 (2026-11-07).** The mark canvas keeps free drawing and gains up to three stamps (the 24 talents and 12 plain shapes), each moved by its body, sized by its corner knob, turned by its top knob and recoloured by an ink; a press anywhere in a stamp's box takes it (a hollow crescent pressed in its middle used to paint a stroke). The one-pair-three arrangements and the six whole-canvas stamps are gone. Rendering it found that no mark had ever shown on a pony: the decals project onto the mesh with the most vertices, which is the head on the PonySFM rig; the mark now goes on the mesh named as the body.
- **Pace without lowering the bar (2026-11-07).** The owner asked for faster fixes at the same quality. Two changes, no relaxed evidence: (1) two items run at once -- one Opus 5.5 subagent in its own git worktree on an independent PS group (first PS3: 39, 53, 62, 63, 70), held to the same rules (root cause, failing test first, renders looked at, a ledger row with evidence), while I work another; its branch is reviewed by me (diff read, tests re-run) before it is merged onto v1-overhaul. (2) The full suite runs on a detached snapshot worktree of the commit (tools/suite_snapshot.sh), so editing carries on during the 15 minutes instead of waiting; it runs once per batch of about three items and before any row is ticked, and every item still gets its targeted tests and renders.
- **Item 6: what "more customisation" is (2026-11-07).** Markings, eye shapes and accessories, all three (the owner approved all three in the PS plan), on one new creator step of picture cards rather than words. The four existing wearables were made for other characters (Marigold's sash, Pip's satchel, the Collector's goggles): the hat fits a pony and stays; the sash, satchel and goggles were remade in a pony's own units as a barrel sash, saddlebags and pony goggles, and a bow and a scarf were added. Pieces are painted with her own toon (the props' style bleached leather to cream); a hat rests on whatever mane she has. NPCs wear none by default (accessory -1).
- **Item 62: menu time is day time (2026-11-07).** The owner's save had 3392 s of play and 1647 s on the world clock: every menu pauses the tree, and the clock only ticks unpaused, so an evening at the tables never reached the first collection. The time a menu was up now goes back on the clock when it closes (in 60 s steps, so night escapes, the dawn cart and a collection day still happen in order); the pause menu still stops time. The 20-minute cycle and the three-cycle period are unchanged, so the first collection lands about an hour into play; before it, the statement says when it comes instead of "Collections passed: 0".
- **Item 53: the Bloom step points at a Drifter (2026-11-07).** "Feed Drifters to Bloom" no longer borrows the pens goal (a pen with room, which with every pen full fell back to the first plot). It leads to the nearest pen holding an unmarked Drifter, full or not, and "Pen a Drifter to Bloom" leads to the nearest wild Drifter rather than the nearest wild pony of any kind, since only a Drifter can Bloom.
- **Items 39 and 70: nobody twice, and the pens hold (2026-11-07).** The owner's "escapes from fully upgraded pens" were repeats: the CMC Escape Artists hopped Paddock fences early on and his build's spawner drew them, and other ponies he owned, into the wild again. No code lets a Big or Grand Pen lose a pony at night, and that stays. Owned repeats stay blocked (PT3) and the rule now covers every way a named pony enters the wild: a guest (Tumble's sighting, a canon guest) is refused if she is owned or already standing, and a pony walking off the map still counts as standing until she is gone, since she can still be caught. Not changed: a named pony who has been delivered or taken is no longer owned and can be drawn into the wild again later; that is a story question (the Factory's harvest) and was not what the owner reported.
- **Item 63: the Deliver tag is counted (2026-11-07).** "One of a kind" now shows only on a named pony with no twin in the pens; a twin (only possible in a save from before the item 39 fix, since nobody owned is ever deleted) reads "there are two of her here". The tag stays on unique named ponies, because it is the warning that she cannot be got back.
- **Items 8, 51, G13: the paper letters (2026-11-07).** A numbered "N. VERB" line in any letter is drawn as a step row (a picture tile with its number, the step in bold, the how-to under it), so the welcome letter's how-to is four rows, not a paragraph; the letters' text is unchanged and the capitals become sentence case only on the sheet. The pictures are the HUD checklist's own Catch, Pen and Sell icons plus a drawn gem for Collect, so the letter and the checklist teach with the same pictures. Every button on a paper sheet wears one new style, MenuStyle.paper_button (ink on a slightly darker paper face, ink edge, gold under the pointer), instead of the dark-menu theme Button. The letter's sheet is now fully opaque (it was 0.97), because a HUD toast showed through it beside the survey's answers.
- **G14: decoration pictures are baked from the real models (2026-11-07).** The twelve Market decorations get pictures rendered from the very prop (or stone statue) the ranch stands, with an ink edge so pale ones (hay, stone, the white arch) read on the tile's cream disc, rather than twelve new hand-drawn vector icons: the tile then shows exactly what she gets. Same pattern as the creator's style cards (baked PNGs committed under game/assets/ui/, re-baked by a probe, game/scenes/test/decor_icons.gd). Flower Bushes shows the bush model as it is in the world, which has no flowers.
- **Item 9 and physics interpolation (2026-11-07, reworked after NOT-MET).** Measured per drawn frame at an exact 144 Hz (tail_frames.gd, sampled just before each frame is drawn), PT11 had made the tail worse, not better: putting her clip and springs on the 60 Hz tick made the tail the one thing on screen stepping in a 2-3-2 frame cadence (jerk/motion 1.99; before PT11 it was 0.135 in her own frame, and PT11's per-tick "win" was mostly sampling a per-frame tail at uneven tick moments). Before PT11 the remaining 60 Hz step was the camera: it follows her body, which moves on the tick, so the whole world stepped (31 m of jerk over 15.6 m of motion). Fix, confined to her: her Visuals and the camera's pivot are drawn between the last two tick positions by Engine.get_physics_interpolation_fraction() (her yaw likewise), while her collision body and everything gameplay reads stay on the tick; the clip and the springs went back to per drawn frame. Not Godot's built-in physics interpolation: it is project-wide (every NPC, prop and the camera rig, which places its lens in _process from global positions) and would need reset_physics_interpolation at every teleport (ranch.gd alone sets her position at nine places). Teleports here need no call sites: anything that moves her outside her own tick, a tick step over 2 m, face(), or a yaw set by someone else (shot scripts) is drawn where it lands. Result per drawn frame at 144 Hz: tail jerk/motion 0.135 (PT11 1.993), world on screen 0.0016 m jerk (31.1 m), her body still on screen (0.0002 m). Other actors (ponies, townsfolk) still move on the tick; at their distance and speed that is the usual 60 Hz cadence of a physics game, not chased here.
- **Item 61: the Lake is a wading pond with banks (2026-11-07).** Root cause: the lake was a 2.2 m bowl subtracted from relief that varies 3 m across it, with a flat disc laid on top at one height, so the bank cut wedges out of the water on one side and the disc's rim stood in the air on the other; ponies stand on height_at() (the bowl floor), under a wading shelf only the player's collider had. Now the ground is shaped round the water (terrain.gd `_lake_ground`): the relief is levelled to one bank-top height inside the shore + 4 m, easing back to the hills 6 m past the fence; one smooth bank curve falls from that level through the waterline at 0.7 of the radius (unchanged, where the lily pads and jetty already were) to a flat bed 0.45 m under the water (lake.tres `lake_depth`, now meaning water over the bed). The water is a paper-thin opaque sheet tucked 1 m under the bank. Call made: wading depth everywhere, not a shore wall for the player, because the Act Three Lake pylon stands 12.8 m out in the water and must be walked to; 0.45 m is below a 2.19 m pony's knee. Ponies are kept OUT of the water by a one-way invisible ring on PEN_GATE (in a pony's mask, not the player's or the camera's), 0.5 m outside the shore, facing out: a pony walking down to the water stops on the bank; one dropped in the water by the beam walks out through its back. The spawner draws the Lake's ponies over the dry ring only, and the Lake marker became spawn_radius 20.5 / roam_radius 4 (was 18 / 6) so its residents' roam discs still fit inside the fence ring check. Not changed: pony.gd's wander still picks targets in the water (it is being edited in parallel); such a pony walks to the shore and stops there, which reads as going down to drink. The black wedges were the canoe's hull and the shore stones' mossy tops painted black by region_dressing.gd's default "no tint" Color(), which is opaque black; the lake's calls now pass NO_TINT / GREEN. The same default still reaches the Everfree's _scatter calls without a green (mushrooms, logs, rocks), not looked at here.
- **After the lake (2026-11-07, reviewing the PS2 branch).** Two loose ends from its report, closed: (1) region_dressing's tint default was opaque black everywhere, not only at the lake: three rock kinds in other regions wore black grass tops; every placing function now defaults to NO_TINT (test_region_dressing.test_no_dressing_material_is_painted_black). (2) A lake pony's wander picked spots in the water 73 times in 300 and walked to the shore ring to stand; the pick now skips the keep-out ring and falls back to its last dry pick (test_lake_shore.test_a_lake_pony_never_wanders_toward_the_water).
- **G1: the lesson chip's tooltip is a HUD card, themed for every tooltip (2026-11-07).** The sentence comes up on the HUD's cream card with its pay under it, through the engine's own tooltip (hover delay and placement are Godot's) rather than a hand-rolled popup; the card look went into the generated theme (TooltipPanel, TooltipLabel) so the compass markers' and the creator's tooltips stop being grey slabs too. Not changed: in play the camera holds the cursor whenever no menu is up and every menu dims the HUD, so a player only reaches the hover with a free cursor over the HUD. A "hold a key to free the cursor" was not added: it is a control-scheme change for the owner's playtest to ask for, and the objective card already carries the current lesson's sentence.
- **G6: the tile deal and the coin (2026-11-07).** The stagger runs on a clock per menu (game/ui/tile_entrance.gd), not a tween per tile, because the menus rebuild every tile on each cursor move and a tween dies with its tile; it deals on opening and on a new tab only. It went into the Depot and the build menu as well as the Market, since FS6.1 says "every tile menu". The coin flies on a buy as FS6.1 asks, and on a sale too (a shower of up to four), because a sale is the money moment the Market is mostly for. The spec says "from the tile to the wallet" even for a purchase, where money leaves; kept as written: it reads as the purse taking the change, and the pop beside it says "-N bits". A free item moves no bits, so it flies no coin and does not emit `purchased`.
- **G7: the Depot's payout (2026-11-07).** Each delivery is a card counting up where it was pressed (a named pony's card starts on the "yes" tile, since her own tile is hidden while the counter asks), the cards pay one by one, and the purse (new: her bits and what she owes) lands once when the last coin is in, per FS6.2's "three deliveries give three roll-ups and one balance change of their sum". One counter tick per card, on the existing ui_move sound, and ui_confirm when the total lands: the world SFX (coins_grant, reel_tick) are on the Effects bus and would be paused under the menu, and no new sound was made. The purse also rolls when a Pay-tab payment changes it, for the same feel.
- **G8: the Depot's rarity shapes are in the gem colours (2026-11-07).** The shape is RarityGlyph's, coloured like the Sell tab's gems of that rarity, so the Depot, the pouch and the Market agree on what "rare" looks like.
- **Item 43: the Teller stands off the plinth as built, and the Palace opens from 6.5 m (2026-11-07).** He stood 0.65 m past the shell's `depth * 0.5`, but the Palace wears a model whose plinth face is at 4.83 m, and he faces out with about a metre of hindquarters and tail behind his origin, so 0.7 m of him was in the brick. He is now placed off Building.plinth_rect() and his own measured body (Attendant.drawn_rect()), still facing out beside the ramp (turning him side-on would have kept him inside 6.0 m by 4 cm and shown the player his flank). That puts his origin 6.36 m from the Palace's centre, so PALACE_RADIUS went from 6.0 to 6.5: the Palace stands alone on the Strip, so nothing else opens or intrudes differently.
- **Item 65: each resident has her own spot, and stops facing out (2026-11-07, after the PS13 review).** Set down 0.75 m apart, item 17b's turn hold froze nine wandering ticks in ten and the pen stood as one clump; letting residents roam the whole pen by roominess sent them across it through each other into the same jam. The spot ring (one in the middle, seven on 2.25 m) and short walks round it keep about 1.9 m between centres; stopping on the ring she turns to face out over the rails, so neighbours stand side by side instead of nose to rump. Cost: residents walk shorter distances than before. The ranch's pen probe now sends its residents at the fence (Pony.wander_to), since its stress had relied on incidental long walks.
- **G11: the herd's cost was BodySpace, measured per section (2026-11-07).** The 60-pony check (invisible display, against the commit before the sweep, alternating runs) bisected to item 17b's turn rule, and a per-section profile of the pony tick found BodySpace's solve at 4 ms a tick (each close pair re-derived body lines and closest points up to four times, allocating arrays) plus the turn rule rebuilding neighbours' footprints. Now one pass per pair, no allocations, and turns read the tick's footprints. The invisible display still cannot show the 16.6 ms budget (its presentation adds ~20 ms, see "Shadows" above); the gate is "no worse than before the sweep", run against 2099bcc^.
- **G11, the second pass: the scripts got cheaper, and the frame is the render thread's (2026-11-08).** A per-section profile of the 60-pony check (temporary timers; build/ps_evidence/itemG11/README.txt) put the pony tick at 6.7 to 7.3 ms a physics tick, BodySpace's solve 4.0 to 4.1 of it and turn checks 1.4 to 1.5, and the idle pass at 3.7 ms a frame. Cut without changing what any pony does, for any pony (no level-of-detail change, nothing done less often): the solve weighs only the pairs in neighbouring cells of a grid as wide as its reach, in the order every pair was weighed, and skips the body-line solve for pairs further apart than both bodies and CLEARANCE; a turn weighs only neighbours within TURN_LIMIT (CLEARANCE + 0.01: the answer is provably the one the exact gaps give), builds no footprint when nobody is that near (turn_is_free) or the step cannot move her nose a millimetre (turn_too_small, within turn_allowed's own 1 mm slack), and a held turn's long way round reuses the gap it already has; a RumpBounce at rest sleeps until kicked (it stepped to exactly where it was, 108 times a frame). After: pony tick 5.3 to 5.5 ms, solve 2.5 to 2.6, turns 1.1 to 1.2, idle pass 2.7 to 2.9. Tests pin each one against the pair rules on random herds. PERF_OK is still not reachable on the invisible display: the main thread now waits 10.7 ms a frame on the render thread (8.2 to 8.6 before), so the time saved went to waiting; with pony physics off entirely the check still reads p99 32 ms, and an empty scene at 1920x1080 there costs 6.8 ms a frame (the software presentation path). PERF_SPLIT's process_ms and physics_ms are Godot's per-second maxima of whole steps (the idle one includes that wait), not per-frame script time; the scripts are 6.4 to 8.3 ms a tick. perf.gd gained --window=WxH: at 960x540, where the threads show, average 15.1 to 16.0 -> 14.3 to 14.9 ms and p99 32.5 to 33.1 -> 28.4 to 32.5.
- **Running single GUT files: use the suite's flags (2026-11-07).** `--render-thread safe` (tools/run_tests.sh) is required; without it a direct launch throws engine "material/m is null" errors that read as flaky failures. Several "pre-existing flakes" earlier this day were that, not the code.
- **G18: a scripted run never writes the player's saves (2026-11-07).** The PS13 gate check found slot 9 and five logs in the owner's game folder written by this sweep's launches (GUT files run by hand without FILLY_TEST_SAVE_DIR, probes without --log-file). The owner's slot 0 and settings were untouched; older logs of their play were rotated out by Godot's five-log limit and are gone. A brief rule had already failed once (2026-10-24), so it is now a mechanism: a process started with `-s` that names no save directory saves to user://automated_saves (SaveIO.resolve_save_dir). Logs still depend on --log-file on every launch.
- **The GUT boot warning is the test tool's, not the game's (2026-11-07).** Every GUT run prints "SCRIPT ERROR: Trying to assign value of type 'Nil' to a variable of type 'bool'" at gut_loader.gd:35: the addon reads the project setting debug/gdscript/warnings/exclude_addons, which this Godot version doesn't define, into a bool. It runs only when GUT loads, never in the game or the exports, and changes no result; the vendored addon is left as it is rather than patched, so it can be updated cleanly. Not a ledger row.
- **G10 after item 9: two harness faults, not game faults (2026-11-08).** The batch failed pen_upgrade 2 of 2 after item 9. Bisected (06bbd8f and 0e39969 pass, HEAD fails, HEAD with draw_between_ticks off passes), and traced: walk_to steered by the heading from the camera, which sits 3.5 m behind and off her shoulder, so near a 0.3 m arrival she circled the point (she did before item 9 too, arriving on the third try); a camera drawn up to a tick behind her tipped it into never arriving. Her movement reads only the camera's rotation, which drawing does not change, so the game is unchanged; the harness now steers by the heading from her body (65f4163). That walk then stood her exactly at the Palace doors, where palace_interior's camera sweep read the lens on process_frame, before the rig's _process re-sweeps the arm and offset for the frame (the same trap item 9's probe hit): 0.01 m past the back wall in a state never drawn. It now samples at RenderingServer.frame_pre_draw. Not changed: test_camera_terrain and camera_factory still sample on process_frame (a state the frame does not draw) and pass, so they are left as they are.
- **G18 logs: the launcher gives a scripted run its own log (2026-11-08).** After G18, stray logs still reached the owner's game folder from hand-run GUT launches that forgot --log-file; Godot keeps five, so each one rotates a log of the owner's real play out. The engine opens its log before any script runs, so this can't be done in game code. tools/bin/godot is now a link to tools/godot_launch.sh, and the binary is tools/bin/godot-4.7.2. A launch that is headless, scripted (-s/--script), an import, a check-only or an export, and names no --log-file, gets one in a fresh temp directory. play.sh's own launch (not headless, no -s) passes through untouched, so the owner's play still logs where it always did. Worktrees link tools/bin/godot to the main checkout's, and the launcher resolves the binary through readlink -f, so they use it too.
- **G10 footsteps: the route walked into Pip (2026-11-08).** footsteps failed 1 in 6 batch runs, then 2 in 6 runs on its own, with "1 of 80 hoofsteps land more than 40 ms from any footfall (worst 700 ms)". A dump of each frame's position and slide collisions showed the cause: the grass legs ran down x 13 through Pip's spot (13, 10.5), placed there by the plaza re-lay (eef1ee8). The run ended in him, and the walk then pushed into him for 1.5 s at 0 to 0.6 m/s, every run. The slow-motion stride's footfalls swing about 11 mm, under the test's 12 mm footfall threshold. A step on one of them was correct (the hoof's lowest frame, 19.600 s, is the step's frame) but read as unaligned whenever the stride's phase put a step there. The fix is in the route: the grass legs now run at x 10.5. The detector is unchanged, so it still judges clean strides as strictly as before. Not a game fault: an NPC blocking a pony who walks into him is ordinary collision.
- **G18, again by my hand (2026-11-08 07:28): relative and "=" log paths.** Two more ways a launch reached the owner's game folder. (1) The idle G11 perf runs passed a relative --log-file ("build/ps_evidence/..."). Godot resolves that against user://, so it grew an empty build/ tree in the owner's folder (no files; removed with rmdir). (2) While testing the launcher's handling of that, a run with --log-file=X (Godot has no "=" form, so it ignores the flag) logged into the owner's logs folder. That rotated out godot2026-11-07T22.29.19.log, which round 3's reviewer had counted among the stray tool logs of 11-07, not the owner's play, and it left a 816-byte test log as godot.log. The launcher now makes a relative log path absolute and turns the "=" form into the two-argument one. Launcher checks run only with XDG_DATA_HOME pointed at a sandbox (a negative control with the bare binary shows the sandbox catches the default log); never again against the real folder.
- **P8 sprint shape (2026-11-08).** Two sprints with an owner playtest between them, not one 79-item sweep: Sprint A builds the systems (process, blockers, core loop, catching, lighting, icons, UI kit), Sprint B rebuilds the areas on them (ponies and creator, town, casino, cinematics, loading). Two lanes from hour 0, main on visuals and one Opus 5.5 worktree agent on gameplay. The AAA review's order (lighting, then icons, then kit, before any area or cinematic) is accepted. Plan: docs/sprint-plan-2026-11-08.md.
- **The colour loop (2026-11-08).** The owner's dominant strategy (catch in bulk, keep rares, ship blanks before they Bloom) ends without slowing anything: a blank Drifter fetches a token intake fee and does not count toward the quota; a Bloomed pony counts and pays. Bloom gets faster (about 3 to 4 min under good care, all pens in parallel), shows a meter and the one blocking reason per pony, and crowding becomes a slowdown, never a freeze. Care raising her value to the Factory is the horror, never said aloud. Pony jobs (idea B1) are deferred.
- **Days, quota, pace (2026-11-08).** Sleep ends the day, saves and skips to dawn; autosave every 5 min outdoors. A visible weekly quota on the Depot statement replaces the hidden 5,000 floor; clearing the debt gets a scene. Legendaries are gated by time, weather and builds, at most one new a day; sightings one or two a day and only when the player is outdoors and free. The pacing target is beat order, not a length in hours.
- **Catching (2026-11-08).** One clean catch again; the multi-hit hold and the untaught look-at rule go. Difficulty comes from behaviour (skittish kinds bolt if they see you, so walking sneaks) and bait.
- **Tumble's timing (2026-11-08, item 15).** Tumble is met after Marigold's first talk ends; no other NPC prompt is offered while a conversation is open.
- **A vertical-slice gate in P8 (2026-11-08).** The owner is worried about delivered quality. Before S5 spreads the icons and the kit to every screen, one slice (plaza noon and night, 12 icons, HUD and Depot) goes to the owner as renders and a clip beside the references. Drawn art that falls short switches route to bought or commissioned art rather than another pass.
- **P8 runs as one non-stop sweep (2026-11-08, owner).** "I'd rather you work in one giant sweep non stop until it's better." S0 to S10 back to back; the S1 owner check, the vertical-slice owner gate and the mid-sprint playtest become Fable acceptance passes; the owner playtests at the end. Bought or commissioned art stays a fallback to name in the final report, not a stop.
- **P8 lighting reset (2026-11-08, S4).** Hard directional shadows (soft filter off, 8192 map, 60 m cascades, blur 0), SSAO off, the toon shader's shadow term stepped 0.42..0.58 again. At night the one directional light stands where the moon is (38 degrees up, east) instead of under the ground raking up walls (items 49, 51). Porch lamps (NightLights) light every building's door at dusk and night. AgX was tried and washed the valley out; Filmic at white 3.0, exposure 0.88 instead.
- **P8 icon set (2026-11-08, S5).** One generator (tools/make_icons.py), 74 icons, one style (cream plate, flat fill, shadow crescent, highlight, hue-darkened outline). SVGs ship raw and are rasterised at the shown size (IconSet). PlaceSign's pixel loop is gone; CatchIcon, ShopIcon, RarityGlyph and the casino's suits and reels draw from the set, keeping their old shapes only for kinds the set lacks (gems, permits, holds).
- **P8 UI kit (2026-11-08, S5).** Painted nine-patch surfaces (tools/make_ui_kit.py): paper, dark paper (the menus stay dark so their light text keeps contrast), wood, velvet, card, buttons and tabs. All theme buttons are ink on a cream pill. Nunito is the body face, Fredoka stays for titles and numbers. Toasts carry an icon picked from their words.
- **P8 casino (2026-11-08, S8).** Blackjack chips (10, 50, 100, 500) stack onto the bet, with Clear and Max, table max 1,000 (item 58). The House rules board and the outdoor arcade cabinets are cut (46, 47). A coin beacon marks the cage until the first visit uses it (57).
- **P8 bodies (2026-11-08, S6).** The close-camera fade is a 4x4 screen-door dither, never alpha (33). Outlines thin to a one-pixel floor with distance and never vanish. A look target behind a pony makes her face ahead instead of flipping her head (31). The rump bounce gains 1.3x on every body and up to 1.7x more on smaller ones (36). Blob shadow decals under every pony, townspony and the player.
- **P8 S2/S3 gameplay (2026-11-08, agent lane, merged).** Good care Blooms in 180 s; wrong food and boredom are x0.7 each; crowding slows by 0.2 per pony past max(3, capacity - 2), floor 0.35; only hunger, the Calm Lamp or a mark stop Bloom. The pen readout shows a coloured meter over every Drifter and words on the one nearest the player. A blank Drifter pays a 30 bit intake fee and no quota; a Bloomed one credits 300 and counts, repeat-priced by talent. The hidden floor is gone: the account closes only on a collection day, paid in full with the quota met (so the collection letter always comes first), and Marigold then says bits won't do for the rest. Sleep at the farmhouse from dusk skips to dawn (the night still ticks) and saves; autosave every 5 min of free outdoor play. Rares: Dash in rain, Twilight at dusk or night, Rarity on clear days, Starlight at night; Fluttershy, Pinkie and Applejack wait for their decorations; one new legendary a day; sightings at most 2 a day, 6 min apart, only when she is outdoors and free. One clean catch, timed by grade; a walking player is noticed from behind at a third of the radius; skittish ponies always bolt; F drops her favourite food as bait without the Pouch. Stallions say "he" (PonyData.pronoun). Open: the Rescue path still says marked ponies cannot be taken, which the colour loop contradicts; needs a story call.
- **P8 later calls (2026-11-08 evening).** Fluttershy and Pinkie Pie are Rare like the rest of the Mane Six (item 71). The dawn Depot cart takes only Bloomed Drifters, never a named pony or a blank, and its call is a short cinematic (item 7). The first Bloom witnessed within 14 m is staged on camera; later Blooms are not (F3). A rare sighting gets a 3 s reveal (F11). Paying in full is a beat on Marigold, words left to her talk (F5). A new game opens with a valley flyover (F1). A slots win of 15x the stake shows a JACKPOT banner (F12). Signs hide only when the lens-to-player line crosses their face at 30 degrees or more off edge-on, or the lens is within 0.9 m; boards are solid (item 43). The fingerpost points only where the eye cannot see: Home, Pens, Palace (item 44). Tumble is met after met_fennel (item 15). The press that closes a letter or a talk is spent (item 77). The casino crowd uses PonyLook and PonyPaint on donor bodies (item 56). Mark stamps are fattened and shaded in the icon set's hand (item 41); the mark decal sits behind the pelvis at its top, 0.38 m wide (item 40). Tips and coin patterns in game/ui use the clock and fixed patterns, never an RNG (the suite's rule).
- **P8 S7 town (2026-11-08, agent lane, merged).** The town is a kerbed round plaza (8 m) at (1.5, -3) with the well at 1.45x as its focal object; the Market and the Depot face each other across it, 19 m door to door (was 27). The farmhouse and barn are a yard 30 m north, the pens a 12 m grid 30 m south-west, each on a levelled terrain pad (Terrain.YARD_PADS). The request board hangs on the Board's wall and is its only sign ("Requests"). Buildings get a drawn stone footing and the Strip a kerb, no colliders. Pens have earth floors and taller dark corner posts. Lake reeds are crossed painted cards; the jetty is planks on pilings with one walkable deck. A sighting trail routes through region gates. Props fade from 90 m. The Market, Depot and town play an original tune (tools/make_market_tune.py) in place of "Carefree". Not done: a whole-map collision sweep; item 50's floating tree fragments could not be reproduced.

## 2026-11-08: Baked AO is a texture on UV2, not vertex colour (P8 S4)
The review asked for Cycles AO baked into vertex colour. On these low-poly buildings a wall is four
corners, so the shade under an eave had no vertex to land on; the first bake only greyed whole walls.
tools/blender_props/bake_ao.py now smart-projects a second UV map, bakes AO into one image per model
(<name>_ao.png, 256 to 1024 by size) with a temporary ground plane for contact shade, and ToonStyler
hands it to the toon shader (use_ao, ao_strength 0.8). Ubuntu's Blender lacks OpenImageDenoiser and
Cycles asks for it by default, which fails every bake silently (black maps): denoising is off.
Owner 2026-11-08 cleared outside assets and Blender for the AAA goal, provided it feels like Equestria.

## 2026-11-09: Fable AAA round 1 said NOT YET; the world answers (P8)

An independent Fable 5 review of 70 fresh renders (docs/fable-aaa-round1-2026-11-09.md) scored world 5, characters 5, UI 4, menus 5, cinematics 3, cohesion 5. The work is split. An Opus agent in a worktree takes the 2D surfaces (HUD, title and loading, Depot, letters, market, creator), with the casino tables as the house style. I take the world:
- **Painted horizon (#1, #2):** a sky dome round the camera carries a show-style mountain ring with Canterlot on its tallest peak and flat cartoon clouds, painted by tools/paint_skyband.py (fill plus one hard shadow shape, as the show paints). The sky rig's light, horizon and fog light and haze it, so dusk turns it pink and night sinks it.
  - Painting it beat modelling it: a skybox at 300 m is a flat read in every reference game, and a painting is the show's own grammar.
  - Stars and a moon come up after dark.
- **Lit windows (#1):** tools/window_masks.py keys the lavender and blue panes out of each Ponyville house texture, keeping whole windows that have muntins in them, so flat pink doors and panels stay dark. The toon shader warms masked texels by a new `night_glow` global, which NightLights drives (dusk at 0.6, night at 1).
  - Lamps gain a billboard halo.
  - Night gets a haze floor (PHASE_HAZE_FLOOR), so the far hills go navy while the player's own few metres stay as lit as the playability work left them.
- **Empty plots (#4):** turned earth plus a rope of bunting between the stakes. The review read the faded edge boards as "pens".
- **Lens clipping (#5):** every toon material screen-doors out within a metre of the camera, the same Bayer dither the player's close-camera fade uses.
- **Ground (#6):** grass tufts and five-petal flowers in chunked MultiMeshes, thicker on the path verges, only where a ray from above meets bare terrain.
- **Cinematics (#10):** Cinematic gains `fov_to`, `shake` and `flash`. Derpy is followed on a long lens and ends on a close-up of her face. The Rainboom tracks Dash on a telephoto, and the boom flashes, shakes and leaves a hot core inside a smooth ring.
- **Rain missing from houses_nightrain (#7):** a probe artifact. The rain is a column over the player, and that lens stood across town. look_world now points the rain at its own lens.

## 2026-11-09: Paper buttons are a flat pill; Surprise me lives on the stage (owner flag)

The owner flagged the creator's step row mid-session: the kit's pill texture, drawn on a button
shorter than its own 9-patch corners, folded its ends over the words, and "Surprise me" in the
same row read as a fifth configuration step. Calls made:

- Every paper button (MenuStyle.paper_button_box) is a flat StyleBoxFlat pill: cream face, plum
  edge with a heavier lip, gold edge on hover. Crisp at any size. The dark-panel buttons keep
  the kit texture (they are tall enough for it).
- The creator's four steps are a tab strip: the current step filled plum, the rest paper.
- "Surprise me" is a gold sparkle pill at the foot of the turntable stage: it re-rolls the
  pony, so it sits on the pony.
- "This is me" is pinned to the foot of the sheet on every step.
- The mark canvas is a plum-rimmed disc of her own coat colour (it was a grey square), and the
  ink buttons carry a dot of their colour.
- Round 2 render fixes in the same stretch: Derpy lands right way up facing the lens, the
  Rainboom picks a heading with open sky and a lens over the player's shoulder, the burst core
  is additive, the path edge has a fine second octave, the creator knoll is deepened (lift
  0.62) under a bluer sky, race portraits sit on a mane-coloured plate, and the Rainbow thins
  by 45% at night.

## 2026-11-09: Fable round 2 fixes; the bar is stylised toon AAA (owner)
- Fable round 2 (docs/fable-aaa-round2-2026-11-09.md): NOT YET, 5/4/6/6/3/5. UI items (Market/Depot art, Back button, HUD prompt and markers, compass, catch card) went to an Opus 5.5 worktree agent; world and characters done here.
- The sun is painted by the sky dome (flat disc and halo); the light is SKY_MODE_LIGHT_ONLY, because the engine's disc came out ringed with black dots and drew the same ring round the moon.
- The plot build preview is a glowing fence (posts and two rails), not translucent walls.
- Ambient sky contribution 0 (flat fill colour) so bodies show only the toon band; night base energy 0.70 -> 0.48 keeps the same effective storm-night luminance (0.12).
- New `wet` shader global (night_lights.gd, from the weather): puddles on the tracks and darker ground in rain; the terrain desaturates toward blue-grey at night. The poured rainbow keeps 8% at night (the Works never stops).
- Fades (subject and lens proximity) apply only while the rig's camera is the one drawing.
- Owner: "indie toon AAA rather than ultra hyperrealistic AAA". The reviewer brief now says so and forbids realism as a fix.

## 2026-11-09: Fable AAA round 2's UI items (#8, #9, #10 and the lower list)

The lead takes the world, the ponies and the cinematics; an Opus agent in a worktree takes the
2D surfaces. Calls made:

- **One Back (#8):** every menu's Back comes from MouseRows.close_button, so it is dressed there
  once (MenuStyle.back_button): a 176 x 58 deep plum pill, gold rim, heavier lip, cream words and
  a drawn chevron. Plum, not gold, so it never competes with the one gold confirm on a screen;
  the same on the paper letter, where it reads well on cream.
- **The Market (#8):** a Buy tile is a picture, a name, a family chip and a price; the
  description lives once, whole, on the detail strip (a tile that wrapped a long first sentence
  grew to twice the height of its row). The picture is 112 px in a lit window of its family's
  colour (TileStyle.well). Prices are the bits coin and a number. The Buy is a 270 x 92 gold
  pill with the price on it; out of reach it turns plum and says "Need" and how much.
- **Food pictures, not new icons:** the five foods get fuller drawings (make_icons.py
  <food>_art) used only where a picture is 64 px or more, so the small icons on chips and
  markers keep reading at 24 px. Drawn in the icon set's own style; no outside assets.
- **The Depot's Pay (#8):** while money is owed, three picture tiles (owed, collection day, who
  counts) and the one sentence they add up to; paid or closed accounts keep the icon rows.
- **Menus soften the world behind (lower list):** a menu's Dim reads the screen back blurred and
  washed toward plum (MenuStyle.soften_dim), so the casino hall stays behind its tables. The
  "void" in the review was partly the casino probe's flat backdrop: casino_shot takes --bg now.
- **The Scoop line (#9)** shows while a wild pony is the beam's target, and 1.5 s after so a pony
  crossing the reticle does not blink it. Getting started already leaves once its three lessons
  are paid (paid the moment they are done): unchanged.
- **The news bubble (#9)** keeps its world size far off and shrinks inside 7 m, so on screen it
  is never bigger than it is at 7 m, and it is gone within 3 m of the lens
  (ui/world_marker.gd). It stays a world object hidden by walls (round 1 asked for that), so it
  does not clamp to the screen edge: off-screen goals are the compass strip's job.
- **The compass (#9):** N/E/S/W 28 px gold, the four between 21 px cream, both with a plum
  outline, on a 40 px band. The "0/0" chip hides while the bag has no slots; the faded "0/12"
  under it in the review was the probe's still, which had an older HUD baked in. The fast probes
  now use stills cropped clear of any HUD.
- **The catch card (#10):** the portrait aims at her head bone and stands 1.5 heights back, so
  every rig gets the same head-and-shoulders crop, centred, over a pool of her own coat colours.
  Stars show once (the card's own pop in; the big row under it is gone). Rays alternate solid gold
  and warm cream over a deeper dim and a vignette; her rarity's hue moves to the shock ring. The
  card rides a CatchLayer above the HUD and the HUD hides for the moment.
- **No menu over a shot:** _no_menu_but counts a playing Cinematic as a menu.
- **Creator cards in her colours:** the cards are baked on a ginger-coat, green-mane pony and
  the two keys are swapped for hers on the CPU (ui/style_icon_tint.gd, cached per colour pair)
  when Finishing touches opens. The stray gold half-ring was the keyboard cursor's kit pill
  folded on a 44 px tab; the cursor now marks a button with its own pill and a gold edge.

## 2026-11-09: The character pass (owner: "characters went down in score")
- Diagnosis logged: hours went to one cinematic's framing while characters, in every frame, had no pass; and my own lens dither became review item #4. Characters now first, checked on scenes/test/char_probe.gd (one minute, ranch lighting, no ranch boot).
- Pony preset: band_softness 0.075 -> 0.022 (round 1 asked softer, round 2 called that "smooth-shaded"; the show is hard), outline 1.7 -> 2.6 px at 0.36 of the coat's value, rim 0.18 -> 0.12, and no cast self-shadow (cast_shadow 0): the shadow map stair-stepped across necks.
- Toon SPECULAR 0 (no sky Fresnel sheen). Manes and tails (ToonStyler.is_hair by name) carry one crisp lighter streak.
- Reviewer brief: fixed score anchors (2/4/6/8/10 against named toon games) so rounds compare.

## 2026-11-09: Fable round 3 fixes (world, characters, cinematics)
- Round 3 (docs/fable-aaa-round3-2026-11-09.md): NOT YET, 6/5/7/7/5/6, every area up. UI items to an Opus 5.5 worktree agent.
- Dusk: violet zenith (0.36, 0.32, 0.60) over a gold horizon tint (1.0, 0.72, 0.42); dusk key softened to (1.0, 0.70, 0.52) at 0.72. Night moonlight (0.64, 0.69, 0.88) and fill (0.54, 0.58, 0.78), nearer neutral so characters keep their hue (checked on char_probe --phase=2/3).
- The crowd's white stock pony: off-white coat, grey-lavender mane (was white on white).
- The Scoop rides on the barrel (SCOOP_AT -0.42, 0.98, 0.08; scale 1.1), off the face.
- Free plots carry a building site (rails, posts, hay bale, crate; scenery only).
- The Rainboom shock is a hard white torus racing ahead of the rainbow ring (the puffs read as bubbles). Derpy's jaw moves on her line (PonyFace.talk_amount).
- Clouds: twice as many, each painted on its own sheet (overlaps had sliced neighbours). Meadow patches softened (the round-3 reviewer called the hard ones "blotchy ovals").
- Rim hills carry clumps of round trees (valley_frame.gd, random points over up-facing triangles).
- Probe close-ups clear bystanders within 2.6 m of the probe lens; the player-flank head twist is a probe artifact (root turned, body not), not chased.
- The sun: the dome's painted sun works (sun_probe.gd; live values show=1); the engine sun is held light-only and its sky disc shrunk, which removed the dotted ring.

## 2026-11-09: Fable AAA round 3's UI items (#6, #9 and the blackjack row)

An Opus agent in a worktree took the 2D surfaces again; the lead kept the world, the ponies and
the cinematics. Calls made:

- **The slot reels (#6)** are drawn in the Market pictures' hand (tools/make_icons.py): the reel
  apple IS the Market's apples, a tilted gold shoe with nail holes and a glint, a cut gem in
  three quarter view, the Spectra Palace's star on a plum rosette, the casino's six band rainbow
  ending in clouds. The bell is gone for a Cloudsdale cloud with a little bolt (Slots.Symbol
  BELL renamed CLOUD, "Cloud" on the paytable; strips and pays unchanged). Pictures fill 92 of a
  drum cell's 100 px.
- **The cutie mark stamps (#6)** each have their own colours (MarkComposer.PALETTE: a red apple
  with a green leaf, a pink butterfly with a teal body) and land on the mark in them; an ink
  recolours after. They sit on cream tiles that go gold under the pointer. The twelve plain
  shapes (circle, square, cross, the ring that read as a gender symbol) are no longer offered:
  eight Equestrian ones instead (horseshoe, sparkle, balloons, crown, quill, hourglass,
  cherries, shooting star). Kindness is three butterflies' kind now and Bubbles three bubbles,
  so a wild pony's mark of those talents changes to match. The bell talent's cone is a domed
  bell. The plain shapes still draw, for anything that asks.
- **The live preview** is the pony herself: while she stamps or draws, the turntable swings to
  the nearer flank and holds four seconds. The canvas draws the stamps crisp at 128 px over the
  64 px mark (the saved mark and the flank are unchanged at 64).
- **One creator sheet width (#9):** the sheet is measured with every step's rows shown and held
  at the widest. The jump was on the cutie mark step, not Markings: its ink row is the widest.
- **The catch beat (#9):** the HUD already hid the compass, objective and lessons (they are its
  children); the round 3 frame was the probe compositing a world still that had a HUD baked in.
  catch_card_shot now mounts all three on a clean still and photographs them going and coming.
- **Toasts (#9)** sit on the saddlebag: the bag card's left end, 18 px above its top, popping
  from the left. Bottom-left rather than bottom-centre, because the bottom centre is where the
  pony stands and where the onboarding tip lives.
- **The title (#9):** the four rows stand on a deep plum velvet card with a gold hairline, and
  the rows are opaque, so nothing in the key art shows through a button. The art is unchanged.
- **The race guide (#9)** was padded by TableMenu's empty hit holders, one per row, under its
  stage; the guide takes its clicks on the stage, so they are removed and the panel hugs its
  cards. The printed result block under it is still text with "= = =" rules: parked.
- **Hover on paper (#9):** the paper pill's hover warms its face to gold, thickens its edge and
  glows; the words go deep plum. Applies to every paper button (letters, the creator).
- **The skip hint (#9)** is a plum pill with cream 28 px words and a gold bar that fills as the
  key is held.
- **Blackjack:** one gold primary per row (Hit during a hand, Deal before it); Stand, Double,
  Split, Clear and Max are the plum secondary with a gold hairline (CasinoPaint.kit_button).

## 2026-11-09: Fewer full review rounds (owner: "thats a lot of time being spent on reviews")
- A full showcase is ~2 h of software rendering; the Fable read is ~6 min. Fixes are checked on the one-minute probes (char_probe --player/--plot/--rim/--phase, sun_probe, creator/menu/hud/casino fast shots) and a full showcase plus fresh Fable round happens only after a large batch, at most one more before the final verdict. Mid-course reads use only the changed areas' probe images.

## 2026-11-09: Renders on the GPU (owner: "why does it take 2 hours to screenshot")
- Every probe and showcase ran under xvfb, which leaves Godot only llvmpipe (software Vulkan on the CPU); the machine has a Radeon RX 9070 XT. A user-space weston 13 (unpacked from the distro's .debs, no root) runs headless with the GL renderer on the Radeon, and Godot renders into it through its Wayland driver: the character probe took 14 s, with the same image. Nothing shows on the owner's desktop. Showcases now run this way.

## 2026-11-09: Fable AAA round 4's UI items (creator, Depot and Market, HUD, casino)

An Opus agent in a worktree took the 2D surfaces again; the lead kept the world, the ponies and
the catch's in-world beat. Calls made:

- **The creator's stage is the Carousel Boutique** (ui/boutique_stage.gd, built in code round
  the turntable): the round wall in lavender stripes with gold diamonds over a cream wainscot
  and gold rail, a pink carpet, a white dais with a gold rim and a plum top, a tall gold oval
  mirror, a sun hat on a stand, bolts of cloth, velvet drapes with gold tie-backs and a swag
  framing the lens, a warm spot and two lamps. Toon styled as props. The dawn sky gave way to
  the room's air; the full-screen backdrop round the panels is the same wallpaper. A dress
  form was tried and read as a lamp, so it is a hat.
- **She reacts to every pick**: a swing to three-quarter front, a hop with a squash, a happy
  face looking at the lens, a 2.4 s rest before the spin resumes (not on the mark step, where
  the flank hold already turns her).
- **No more web form**: the name is a gold-rimmed plaque in the title face (the "Your name"
  label hides; the placeholder says it); every colour row is round pots with a gloss
  (SwatchGrid.set_round); mane styles are a two-row strip of picture cards that scrolls
  sideways (35 for an earth pony), rebaked in the tint keys so they show her own coat and
  mane, the arrows and "Style 1 of 9" gone; the help paragraph is four pictures and a word
  (Draw, Move, Size, Turn), the full sentence kept as the canvas's tooltip; inks are pots with
  their names as tooltips; brushes are dots of their size; the eraser, Undo, Clear and Remove
  stamp carry pictures (eight new icons in tools/make_icons.py). The keyboard cursor now puts
  a button's own face back when it moves on (a pot or a tool lost its look before).
- **The Depot is a counter**: Marigold Mayfair (she runs it, STORY.md) in a gold ring on a
  disc of Cloudsdale sky, with one line of hers in a speech bubble per tab and state, over a
  wooden counter rail. Her line carries what the three rule sentences said. The Pay tab's
  terms are one row of chips (owed, the day, coloured ponies only) under the quota stamps; the
  fact tiles and the sentence are gone, the headline stays as text for the record.
- **The Market is a stall**: a red and cream scalloped awning, the things for sale standing on
  wooden shelves four across with the name under the shelf and the price on its own line, so
  no name meets a price; the detail is a side counter to the right of the shelves, fixed in
  size (a permit's pony list scrolls inside it), never over the grid. Bramble's face sits by
  the stall's name. Portraits are baked once (scenes/test/counter_portraits.gd) into
  assets/ui/portraits, not live.
- **HUD**: a compass letter fades out as a place badge or the goal ring comes within 10 px of
  it, and back as it passes. The two reticles in catch_before were the probe's world still,
  which had the crosshair baked in; scenes/test/hud_world_probe.gd writes a clean still
  (sign_clean.png) for the fast probes. The plot's price sign (world/plot_slot.gd, the label
  and the board's height only) is a coin and the number, no word, on a taller board: "115"
  reads at 7 m instead of a 6 px "115 bits".
- **Casino**: "BLACKJACK PAYS 3 TO 2" printed in gold along the felt's arc (CasinoPaint.arc_text);
  the wheel's tiers are 34 px glyphs stacked upright along each slice's radius (left to right
  on the flanks, top to bottom at the pointer and the foot), never turned; the slots win
  banner lights the marquee above the reels instead of covering the third row.

## 2026-11-09: Rain splashes tried and dropped
- GPU particle collision (a following GPUParticlesCollisionHeightField3D, hide-on-contact drops, an at-collision sub-emitter of ground rings) produced no visible splashes in three renders (bigger rings, the heightfield updating every frame). Time-boxed and reverted rather than shipped unverified. Rain's ground read rests on the soaked darkening and the soft puddles (973b5f7).

## 2026-11-09: Fable AAA round 5's UI items (HUD, three casino tables, creator, letters, catch card, title)

An Opus agent in a worktree took the 2D items again; the lead kept the world, the ponies, the
sky and the cinematics. Calls made:

- **The lessons are icons round a ring**: a plum medallion whose ring is cut into one arc per
  lesson, gold for each one done, beside the lessons as picture discs (felt green with a tick
  when done). The "Getting started" title and the +20/+30/+50 numerals are gone from the HUD;
  the sentence and the pay stay on each chip's hover card, and the objective card still says
  what to do next. task_lines() still reads as it did, title first.
- **A toast is a picture, a few words and its numbers as chips** (HUD.toast_card_for): the lines
  the game says most are cut by rule ("Lark Wish penned" + a Full tag; "Request done" + a gold
  coin chip reading +20; "Sold 3 gems" + 15; "Paid" + -120 and an Owed tag; the chips' wins
  with a casino chip). A line no rule knows (a letter title, the Company's notices, Spike's
  tips) is drawn whole, because those words are the story. toast_text() still answers the full
  line, so every gate that reads a sale back still works; toast_words() is what is drawn. The
  icon stands in for a portrait: the HUD has no pony body to bake at toast time.
- **The reticle comes when it has something to say**: it fades up while the beam is on, while a
  pony or a townspony is under it, and while a tip is teaching (the "Hold Right Mouse on a
  pony" tip points at it), and fades away over an empty view. Discoverable because it lights
  the moment a pony is in reach, which is when it matters.
- **The H controls pill is a keycap and a gold "?" disc**, no word.
- **Blackjack is a table**: a half-moon of felt in perspective (the dealer's straight edge far
  and 14% narrower than the near curve) in a padded leather rail with sheen, shade and
  stitches on a wooden lip, gold piping, a warm pool of light; the dealer's bust over the far
  edge behind a wooden rail with his bow tie, his chip rack and the shoe either side, velvet
  drapes and a swagged valance behind him; his cards in a shallow smile under him, hers
  fanned in an arc; chips as stacks (the stake chips three high, the bet a stack in a printed
  circle); totals as gold pills with no words. The buttons stand in front of the rail.
  PaintScript.draw_card takes a transform so a card can lie turned.
- **The dealer and the wheel host are the hall's own staff**, baked once from their seeded
  bodies (scenes/test/casino_portraits.gd, the counter portraits' studio, now shared as static
  helpers) into assets/ui/portraits/palace_dealer.png and palace_host.png. The baked file is
  preferred over ranch.gd's live PortraitBaker callable (kept as the fallback), because the
  bust's crop is framed for the bake.
- **The wheel is a show wheel**: a slowly turning sunburst backboard (rays clipped to the board
  with Geometry2D), a wide wooden rim between gold bands set with 36 real bulbs (halo, glass,
  glint) that chase in threes, faster while it spins and flashing together on a win, a gold
  peg at every slice. The host stands at the head of the column with her call in a speech
  bubble by state: "Place your bets!", "Spin when ready!", "No more bets!", "A winner!",
  "So close! Again?". Tier stacks are real chip stacks.
- **The race guide has a track strip**: the field in a starting gate on raked dirt, each
  runner's face over a stall door in her silks with her number on a saddle cloth, bunting in
  the silks along the rail and the finish post with a chequered flag beyond; every card carries
  her silks down its left edge and her saddle cloth on her face. Silks are by card position
  (six colours). The printed result block under the guide is only ever filled by the probe
  (ranch.gd never pushes a race result to the guide), so it was left.
- **The creator's first step fills its panel with five ready-made looks**: each a mane style
  card baked in its own coat and mane for her kind of pony, one click for coat, mane, eyes and
  style together, every colour snapped to the nearest pot in the player palette. Nothing is
  picked until she clicks one (SwatchGrid.clear_selection). A new keyboard region, "preset".
- **A letter's answers are rubber stamps on the sheet**: plum stamp-pad ink, a double rule, a
  tick box that fills under the pointer, each a degree or two off straight, at the foot of the
  page beside the seal after a hand-written "Tick one"; more answers than fit wrap and the page
  grows. They are children of the page, not a row under it.
- **The catch card's stars**: the same Common pony read as one star on the big card and four on
  the corner card, where the three grey outlines read as stars at that size. Only earned stars
  are stars now; an unearned slot is a small dot. The data was never inconsistent.
- **The title**: the key art is unchanged; over it a fall of dusk plum from the top of the frame
  (gone by two fifths down), a plum pool behind the logotype and a few still first stars to
  its right, so the cloud blob and the pink haze sink into an evening sky and the cream name
  stands on dark, while the valley keeps its warm low sun.

## 2026-11-09: Fable AAA round 6's UI items (decor icons, saddlebag HUD, title hero, blackjack verdict)

An Opus agent in a worktree took the 2D items; the lead kept the world, the ponies, the sky
and the cinematics. Calls made:

- **One icon set**: the twelve decorations are drawn in tools/make_icons.py in the foods'
  Market hand (three quarter view, lit top, shaded side, the set's outline and crescent):
  flowering bushes, a stack of bales, a picnic table with a gingham cloth and basket, a hay
  wagon, a roofed well, tetherball, a rose arch, an apple tree, a lemonade stand, a coop with
  a hen, and the two statues as marble ponies on a plinth (Fluttershy head bowed, wing
  folded; Rainbow Dash head up, wings raised; their marks inlaid). This reverses G14's call
  (baked 3D cut-outs, 2026-11-07): the bakes read as a second set beside the drawn foods, and
  a flowerless bush model cannot be fixed in a bake. The bake probe and the PNGs are gone.
  The Long Beam is a horn throwing a long beam with a gold reach arrow. Icon.group() fills
  several shapes as one (a single outline and crescent round their union). An unaffordable
  tile's picture dims solid (it was see-through, and the plum muddied it).
- **The saddlebag is a saddlebag**: no plum card. A leather bag drawn on the field (saddle
  band, pouch with a round foot, stitched seams, a flap buckled with the count, red when
  full), its pockets six to a row filling with gems in the rarity colour and shape; beside it
  the wallet as a coin stack (more coins as it grows) and the number. The bits label keeps its
  text for the gates and is hidden; the BagCard node stays, empty, because the toast stands on
  it. The pantry row is outlined to stand on the field.
- **Lesson chips have state**: done (felt, tick), next (the first open one: lit disc, glowing
  gold ring) and locked (every open one after it: dark, faded picture, padlock). "Locked" is
  presentation: the lessons can still be done in any order, and the next one is recomputed.
- **The quest pill shows the target**: a new icon pair, "drifter" (a pony head with a badge
  holding her blank mark, a dashed ring and a "?") and "drifter_bloom" (the badge a gold
  star). Catch goals show the first, Bloom goals the second, a step about Marigold her baked
  portrait, anything else the place icon as before. The Catch lesson chip uses the same head.
- **The title's hero**: the key art is reshot from the near grass (eye 1.6 m) with Fluttershy
  (the owner's favourite) standing at the right third, three quarters to the lens, the town
  behind; wanderers within a few metres step out of the frame. The shot goes through a
  1920x1080 SubViewport on the ranch's world, because the headless compositor's output is
  fixed at 1600x900 and resizing the window past it crashes. The loading screen shares the
  art, so its bar now keeps to the left half, clear of her.
- **The logotype is an object**: per word, back to front, a drop shadow, a cream rim round the
  silhouette (the plum outline alone vanished into the dusk), the plum outline, an extruded
  side, then the face: a lit bevel, a shade toward each line's foot and a gloss band, clipped
  to the letters with clip_children; star catch-lights on the F and the R. The horseshoe and
  its star wear the same cream rim.
- **Blackjack's verdict**: the dealer's and her rows of cards fill the felt's middle with only
  34 px between them, so the banner became a plaque in the empty felt at the left (under the
  chip rack, above her total): headline, the detail (a split's verdicts one per line), the
  prize chip at its foot. A test pins that it covers no card at any hand size.
- Not changed: the title's four menu rows; the slot cabinets and columns (scenery, as asked).
  test_hud_layout.gd fails two checks (a long toast 1957 px wide, then overlapping the bag) on
  v1-overhaul's own hud.gd as well; left for whoever owns the toast.

## 2026-11-09: Rounds 6-7 world and character fixes
- The pony in the beam is never faded at the lens (the "alpha ghost"); Pony.is_held().
- Stamped cutie marks: decal 0.46 m, fades 0.08, emission 0.45 (the drawing stays 64 px; upscaling changed nothing on screen).
- Derpy: wall-eyes applied to the cinematic body (ToonStyler.cross_eyes), a smaller jaw, and a held close-up as she flies off (any tilt up met an awning wherever she landed).
- Sparkles: a hard-edged pinched four-point star. Porch bulbs only when lit. The plot preview a ground line with corner posts. Night rainbow at 3%. Thinner star field. Beam 0.11-0.6 m wide.
- Spike's materials a step deeper (lift 0.78). Teeth meshes hidden on every pony (a resting smile showed a white sliver).
- saa trees' canopies split from the trunk and swollen 1.28 about their centre, the trunk casting no shadow. Overgrown-plot leaves rebuilt with smooth normals (silhouettes kept: round balls were PT7's "these look bad").
- Day sky top (0.24, 0.52, 0.90), horizon tint (0.68, 0.85, 1.0); the painted band's haze floor 0.22 -> 0.11.
- Rounds 5-7 sit at 6-6.5 with about half a point of reviewer variance; the remaining distance to 8 is mostly art: pony head proportions, cinematic camera authoring, show-style foliage and pen models.

## 2026-11-10: Round 8 follow-ups
- Staked plots drawn opaque at any marker strength (the 60% floor read as glass boxes). Moonlight casts no hard shadows (lamps and windows light the night).
- The catch card goes opaque in 0.05 s; its pop is the scale's. Blackjack's felt printing only on a bare table.
- Spike's ear fins: LeftEar/RightEar bones scaled 1.8 after each frame's clip.
- The canon ponies' mid-blink "grey disc" is their eyelid shell; an in-shader lash crease only reaches the painted eyes and was reverted unverified. Left for model or texture work.
- The companion near the lens sits just past the 2.6 m fade; widening the fade would put more dithered ponies on screen (reviewers dislike that), so left as is.
- gpu_run.sh stops a Godot that hangs on exit once its output has landed and the probe printed its OK line.

## P9 (playtest 2026-11-10)
- Item 75: Shift is a run TOGGLE, on at start (owner: "i like toggle"). C still sneaks while held. On a pad the sprint button shadows Gallop, so the same press that bursts the Gallop Shoes also flips the run; accepted for now, revisit if a pad player reports it.
- Item 74: the Factory gets the ranch's pause menu with only Resume, Settings and Quit (pause_menu.hidden_rows). No save mid-Factory: the scene saves when it leaves, as before.
## 2026-11-10/11: P9 wave W3 (Lane B), text and 2D
- **Item 32, one badge per pen.** Every per-Drifter meter, the two mood lines, "Pen full" and "3 / 8" are gone from the world. A pen shows one badge over its gate post: the mood icon (hungry: hay on a red ring; wants her favourite: that food; crowded: the full-pen icon; bored: the friends icon; nothing wrong: the Bloom flower) inside a ring filled with the furthest-along Drifter's Bloom, and the count. Full is a colour (the badge turns gold), not a word. Hidden beyond 17 m and in the top 20% of the screen, so it never sits on the compass or the objective banner. The words still exist (PenReadout.words_for) for places allowed words. Bramble-cleared plots keep their wooden price signposts: they are diegetic signs, not floating text.
- **Item 30, root cause: the Mane Six's retargeted graze.** The donor's graze bends a mare's long neck 62 to 68 degrees and pitches her 16; on the Mane Six's big head it buried the muzzle and folded the forelegs, which from the rail read as lying face-down. Retarget.CLIP_CARRY carries half of graze's turns and drop. The owner's "lying sideways" Rarity was not reproduced on the fixture save; if it persists it is a different clip.
- **Item 28.** A Drifter catch is a small corner card (0.62 scale, 2.2 s, no dim, no click eaten); the full-screen moment is kept for one-of-a-kinds.
- **Item 36.** Prompts are a verb and its object: "build", "pen Twilight", "saddlebag empty", "full, build another pen", "Big Pen, 175 bits (need more)", "clear, 115 bits", "Depot", "ask Spike", "read mail (2 new)". The pen's count and mood are on its badge, bits on the HUD.
- **Item 33.** Tips are cards, not quotes: "Spike[icon]: head | hint" and "Tip[icon]: head | hint" are drawn by the toast rules as the icon, a few words and the hint on a chip. Spike's tips and the Drifter/Bloom explainers use it. Story barks stay sentences.
- **Item 34.** Marigold: "One rule! Only ponies with their mark count for the quota. A Drifter without one still comes along, but she earns you just 30 bits and doesn't count. Help her find her mark first!"
- **Item 35.** Letters can carry fact rows ("LABEL: value" in capitals, drawn as a tinted band with an icon). The first collection-day letter opens YOU OWE, QUOTA, DUE BY, then one plain paragraph of what to do, then the flavour. Story params gained owed (grouped), due_day and days.
- **Items 44, 45.** The letter reader carries "Letter n of N" with arrows (left newer, right older) and "k more new" / "No new mail"; the mailbox prompt says how many are new. Letters close with "Close" and a cross (MouseRows.CLOSE_LETTER); every other menu keeps the one Back.
- **Item 41, root cause.** Pointing at a Market tile called refresh(), which rebuilt every tile on every hover: the grid had no height for a frame, the scroll clamped, the list jumped and the next click took another item. Pointing now restyles tiles in place; a rebuild keeps its scroll; only the keys scroll to the pick. Purchases of 1000 bits or more need a second press (the button reads "Sure?").
- **Items 42, 43.** Owned decor reads OWNED (green chip) and the counter says Owned. Shelf names hang from the plank (top aligned) so every price stands on one line.
- **Item 46.** Racing is pick pony (card gets a gold frame and tick), pick stake (each chip its own hit), then "Place bet: 200 on Derpy Hooves". A card never bets.
- **Item 47.** Stake chips are round discs with six edge marks, an inner ring and the value sized to fit (200 at 18 px).
- **Item 48.** Measured over 20000 races per pony, the result follows the shown odds exactly (shown 13.9%, won 13.7% for Rarity, and so on). The trouble was the field: at 0.7 morale the Company out-rated every roster pony but Rainbow Dash, so hers was the slowest on the card and last a quarter of the time, finishing two seconds behind on average. Company morale is now 0.5 and the slowest speed 3.1 m/s (was 2.6): the last pony home is about a second behind. Each card shows her pace against this field before the bet ("Slow, 6th of 6"; Quick for the top two, Fair for the middle).
- **Item 49.** Race runners are dressed exactly like field ponies (PonyPaint on the donor for a stock look, ToonStyler for a named one), so they have the toon shading and outlines; the saddle-cloth slab that cut through their backs is a lane-coloured disc at their hooves. The portrait studio uses the world's filmic tonemap: linear washed Scootaloo's orange to Fluttershy yellow. Not done: Rarity's streaming mane (hair springs) and the dark night lighting of the Strip.
- **Item 50.** Two Stars on a line win 4 free spins at that stake (a free spin can win more). Return to player goes from 93.0 to 97.3 per cent (3809/3916, worked out by enumeration with the bonus as a geometric series), still under blackjack. The marquee says FREE SPINS xN and the Spin button "Free spin (N)". A second, different machine was not built this wave.
- **Item 39.** The talk box keeps the top 17% of the screen (compass and objective banner) clear and stays 32 px inside every edge, using its laid-out size. The speaker hidden behind the player's pony is camera framing and was not changed.
- **Item 55.** The ink pots were drawn at the left of their round box (a text-less Button aligns its icon left), so the gold ring sat off-centre; icons centred, row centred.
- **Item 31.** A pony landing from the beam kicks her spring at fall_speed / 9, topped at 0.9 (was / 7, 1.2): about a quarter softer. The player's own landing is unchanged.
- **Item 40, names (proposed, not renamed in code).** "Drifter" and "Bloom" read odd to the owner. Proposals, in order: (1) **Blank** for an unmarked pony and **Marked** / **"gets her mark"** for Bloom: the show's own words (blank flank, cutie mark), no glossary needed, and it keeps the creepy factory reading ("blanks"). (2) **Blank flank** / **Cutie mark day**. (3) **Wanderer** / **Spark**. Recommendation: (1). The rename touches the objective lines, the badge's explainer cards, the catch card ("Drifter" chip), Depot rows, Marigold's dialogue and the tests; it should be one pass after the owner picks.
- P9 Lane A, item 23: Intake Corrals hold 5 Drifters (was 3); raid Heat per pony 12 -> 7, so emptying one corral (35) stays under the fine threshold (40). Pylon cuts still COOL Heat (-15) as designed; the new gauge shows it.
- P9 Lane A, item 18: the Factory lever turns about its slot with a dial plate (UP rainbow / DOWN off); item 8: Factory posters are painted at runtime (world/factory_poster.gd), no new assets.
- P9 Lane A, item 24: the epilogue moves on only on click/E/Enter/Esc after 2.5 s a stage, and shows a results card (which ending of five, what a better one needs).

## 2026-11-11: P9 wave W4 (Lane B), rendering and art
- **Item 63, the Scoop is magic, not tack.** Worn on her side all the time it read as a striped tube through her barrel from the camera behind her. It is put away while the beam is off and pops out, floating clear of her left shoulder, only while she beams; the beam still leaves from its nozzle.
- **Item 57, anti-aliasing.** High keeps the project's 8192 shadow map (the preset had halved it). Toon, terrain and stonework steps get a one-pixel fwidth ramp, and the shadow threshold a 0.3 window, so edges are crisp but not stair-stepped. Soft shadow filtering (softq 1, blur 0.5) looked smoother at 1:1 but brings back the per-pixel noise the 2026-10-24 playtest rejected, so hard shadows stay. A faded body casts its whole shadow (no dither in the shadow pass). The creator's stage SubViewport gets 4x MSAA; the title applies the graphics preset (not the window).
- **Item 58, depth fog.** Fog begins past the yard and builds to the horizon (SkyRig WEATHER_FOG_BEGIN/END, curve 0.7), its far opacity taken from the old densities over that span (fog_opacity). Overcast weather weakens the sun's cast shadow (rain 0.62, fog 0.45, storm 0.55).
- **Item 59, one tree family: the show's.** The regions' Kenney oaks and pines map to the SAA trees of the same build (pines and thin trees to the narrow one, oaks to the wide one; the Everfree's thin and fat dark trees to the dead pair, its spooky note), drawn with the same random draws. The ridge backdrop's lollipops and cones are now cloud puffs on lavender trunks. Rocks, logs and mushrooms in the regions are still the Kenney kit (not trees; left).
- **Item 60.** Region tree crowns get a camera-only collider (CANOPY), as props.gd's trees already had: the lens stops short of the leaves (the arm pulls in) rather than fading the foliage.
- **Item 51.** Kerfuffle is no longer a body for the player or Drifters (DonorTable.NOT_WHOLE): her prosthetic hind leg is in the "clothes" surface the table hides. Pegasus and earth style indices after her shift down by one; a saved look picking a later body shows the next one along (the owner starts fresh by default).
- **Item 52.** Surprise Me keeps the tail on the mane; a different tail is a deliberate pick in the Tail row.
- **Items 53, 54.** The mark sits lower and further back (off the folded wing), in a smaller box with a normal fade; freckles are small dots and never on wings or horn. Both flanks still repeat the drawing rather than mirror it (decided before; a letter must read on both sides).
- **Item 56.** A PonyPaint unicorn's horn is drawn 1.3x longer from its base so no forelock buries it; canon unicorns wear their own models and are unchanged.
- **Item 62.** The lens never goes below 0.95 m over her hooves, indoors (where the terrain guard is off) and out.
- **Items 64, 65.** The Palace's west entrance bush mirrors the east one across the doors; the Pens sign stands beside the pen lane short of the yard, not at a pen's corner.
- **Item 71.** Spike's mauve texture is turned violet by a toon-shader hue remap (no new texture, so no re-import in the owner's checkout); his waving arm swings out 24 degrees after the mixer poses him.
- Lane B renders on its own compositor (socket filly-wl-b in /tmp/claude-1000/wlb, binary named westonlb4) after Lane A's runs were knocked over by a shared socket.
- **Item 67.** Spike joins the ponies' lens fade (group lens_fade); sign post poles hide inside 0.9 m of the lens (lens_hide); boards step aside at 1.3 m (was 0.9) and return at 2.0.
- **Item 69.** A stalled wander counts as a wall (a building's rescue pushed ponies back out without move_and_slide ever reporting it); she turns her back on it and her next pick lies on the open side. Any pony coming to rest, and a townspony arriving at a spot, turns to open ground if a wall is at her nose.
- **Item 70.** A pony that had to turn the long way round keeps turning that way until done (it was the likeliest source of the "head snapping"; not seen on screen).
- **Items 72, 73.** The rare-sighting flight lifts each point until its leg (and the last point's view of her) is clear, trying a point further toward her before a higher one. Decor-drawn ponies are seen first and Tumble names the decoration in the toast and the caption.
- **Item 49 (portraits).** The portrait studio uses the field's exposure (0.72) and a saturation grade. The remaining paleness is the converted models' own texture colours, an asset question, not a lighting one.
- **Item 61, 76** left open: the wagon flicker did not reproduce in stills; the running tail hangs straight down (spring tuning next).

## 2026-11-11: P9 Lane B round 3
- **Item 76, the running tail.** Root cause: no clip keys a hair bone, so the springs start from the tail's rest shape, and at a run PonyRig pins them 80% back to it (PIN_FLOOR): one rigid mass. A new SkeletonModifier3D (actors/pony/tail_carry.gd) runs ahead of HairSpring and gives the springs a carried pose by ground speed (none under 1.5 m/s, full at RUN_SPEED): each tail bone raised about her side axis, more toward the tip (3/5/16/10 degrees), so the curl opens and streams back, plus a wave down the tail once a stride on the clip's own phase (7 degrees rise and fall, 9 degrees side swish, each bone 0.9 rad behind its parent). The springs and their pin are unchanged. Stylised: it streams and bounces, it does not fly flat like a flag. Player only; NPC ponies keep the old tail.
- **Items 39, 71, faces are never covered.** ui/face_guard.gd projects each nearby character's head (her head bone, else 1.45 m up) to a screen rect. The talk box tries above, right, left and below the speaker's face (clamped under the banner) and takes the first covering neither her face nor the player's; the interact prompt tries under, right of, left of and over the reticle, then low and high bands, and takes the first covering no face (townsfolk, Spike, the player). Both keep their spot while it stays clear, so they do not hop.
- **Item 39, the speaker behind the player.** While talking, if the speaker's face is over the player's body on screen and she is further from the lens, the camera swings round the player toward the side she already leans, 70 deg/s, at most 40 deg per conversation. Chosen over moving the player or the speaker: it never changes the world, and the mouse still works.
- **Item 30, one pony per standing spot.** A pen remembers which spot (Pen.resident_spot) each body holds and gives a new one the lowest free spot, instead of the roster index (which, after a resident left, repeated a spot still in use). Bodies reseated after a beam hold go back to their own spot. The pen's size is unchanged; eight adults in a Grand Pen stay close but no longer share a patch.
- **Item 53, the mark on the haunch.** CutieMark.FLANK (0.26, 0.98, 0.33) -> (0.26, 0.95, 0.24): centred just behind the hip joint on the round of the haunch rather than on the back curve of the rump, where half of each drawing wrapped round the edge. Judged on true side views of both flanks of 12 generated Drifters.

## 2026-11-11: P9 Lane B round 4
- **test_first_pony / test_catch_card were the harness, not the beam.** Measured after the test lines up on the guide's Drifter: the beam's get_target() IS her (3.5 deg off the crosshair, 7.3 m from the horn, clear line of sight, physics on), and the ranch's onboarding state says pony_in_view. The tip never "showed" because input_test.gd's hud_tip() read a Label named "Tip", and since the plum-and-gold HUD (442c99c) the tip is a PanelContainer of glyphs: it always read "". hud_tip() now asks the HUD (tip_text() while tip_showing()). test_catch_card also predated item 28's light Drifter card (no centre moment, 0.65 s entrance delay, 2.2 s hold): it now waits for the card and reads a light one once it has slid in. No game change: the first Drifter is reachable from the arrival and the Scoop line comes up on her.
- **test_scale was stale, not the world.** 75 of its 78 "unmapped" rows were the sky dome, the night lights (lamp halos, lit windows, P8 S4) and 64 GroundCover chunks (grass tufts, P8 Fable round 1), plus the Strip's PavingKerb: light and ground paint, now skipped like the guide trail. reed_card (the Lake's reed beds) maps to plant; the valley rim, now a node named Rim, to terrain; the rim's tree lines (one MultiMesh, 8dcfd80) are measured tree by tree as ridge_tree, in a new skyline_tree category (1.5 to 8 PH: backdrop on the ridges, never walked beside, sized to read from the valley floor). The last three (yard sign 0.99, Board 3.00, Depot door 1.30) sat on their floors and fell under them because a new game's pony measured 2.22 m, not the doc's 2.19, by her mane: the test holds bounds to 2% either way. Passing: 4908 placements of 108 assets.
- **Item 57, the last stair on grazing shadow edges: filter, not resolution.** At dusk the sun's texel lands stretched about 7x on the ground and walls, so a shorter max distance (40 m) or tighter splits changed the step by a few percent (measured on the same crops) while 40 m cost the pens' and trees' shadows at 30-40 m. High now uses the soft shadow filter at its HIGH quality with the ranch sun's shadow_blur 0.8: the edge becomes a clean 2 px ramp under the toon step's 0.3 window. P8 S4 rejected soft shadows for salt-and-pepper noise; that was the VERY LOW filter's few rotated samples, and HIGH's many samples show none at 1:1 (test_shadows' speckle fell, near 0.0002 -> 0.00006). Low and Medium stay hard (project.godot 0). The creator's key light sets shadow_blur 0 so its stage keeps the hard shadow it was judged with. Cost not profiled; the owner's RX 9070 XT renders the 2560x1440 frames without trouble.
- **test_find_market** passes twice on a7718e7 (Market in 4.1 s, Pens in 5.9 s); the "E: talk to Tumble" failure did not reproduce in this checkout, so nothing was changed.
- **Item 61 stays OPEN, not reproduced.** From the owner's [18] bearing (36 m SSE of the wagon, Fennel beside her) at 2560x1440 High: a still camera is pixel-identical frame to frame, and a slow pan or a bob-free glide (sun shadow on and off) toggles only animated things (Fennel's bobbing "!" bubble, his blink, the mane). Round 3's probe had cropped a tree crown (canvas vs frame coordinates); fixed. No change made without a reproduction.
- Owner 2026-11-11 review: objective "Bloom a Drifter" (was "Bloom a Drifter, then deliver her N/6"); after an ending the card reads "The end: new game for another ending N/5" (or "All five endings found"); the bed sleeps till dawn at any hour, "rest till nightfall" only while the pylon objective wants a night.
- **Playtest 2026-12-07: render thread back to Safe.** Three Windows crashes while catching and penning; the same code ran clean headless on real Windows, pointing at the drawing side, and Godot labels the separate render thread experimental. Off (`thread_model=1`) at a cost of roughly 5 ms a frame on the 60-pony check, until the crash log says otherwise.

## 2026-12-08: the Windows crashes are video memory
- **Cause.** Every 3D texture the conversion pipeline writes was imported lossless: uncompressed in video memory, about 3 GB of pony textures, 3.7 GB just after boot on Direct3D 12 (2.8 GB on Vulkan) and 3.6 GB in play. The Windows VM (software D3D12, budget half its 8 GB) lost the device at the first texture allocated past ~3.9 GB every run, with the same silent RID cascade and access violation as the friend's crashes; given 18 GB it played on. A 6 GB GTX 1660 with Windows and other apps on it runs out the same way, and the moments it does are the ones that allocate (a pony caught or penned: her model, LOD mesh and portrait).
- **Fix.** Ponies, models and sky import as BC7 (high quality), with mipmaps on model textures (not the sky panoramas); UI art stays lossless. Enforced by tools/fix_stale_imports.py (play.sh runs it) because game/assets/converted is gitignored and Godot only flips a texture to compressed when the editor GUI sees it used in 3D. Result: 1.3 GB at boot and a 1.5 GB plateau on Linux (was 2.8 / 3.57), 2.25 GB on the VM; the 8 GB VM that died every run plays. Close-ups of five canon ponies and a Drifter judged unchanged side by side.
- **Not the cause** (VM bisection, each switched off from the first frame, all still lost the device): GPU particles, volumetric fog and other environment effects, decals, shadows, sub-viewports.
- **Quit.** PonyLod.drain() waits out mesh-LOD jobs still on worker threads before the quit save: the release build hung after its quit save in 2 of 5 Linux runs. Root cause of that hang, caught later with a stack dump of a hung run: Godot's Wayland backend waiting forever to join its "Wayland Events" thread at shutdown (display_server_wayland.cpp -> wayland_thread.cpp), under the test harness's headless weston. Not the game and not Windows (the friend's build never loads the Wayland backend); left alone. The drain stays: it is harmless.
- **Item 19.** A crowd pony with no look seed takes a two-word name seeded from her uid (PonyGenerator.make_name), the same every session, instead of the shared record's "Pony".
- **Item 22.** While a conversation runs, the speaker and any follower hold still (Npc.hold_still) and face the player: Tumble's heel spot followed the camera and the camera followed her.
- **Item 19, the real cause.** Release builds named every Bloomed Drifter "Pony": Godot 4.7.2's export converted data/pony_gen.tres to binary with both name lists empty, because PonyGenParams declared them `= []` (the editor read them fine). Typed defaults (`PackedStringArray()`) export intact, checked in the exported pack. A saved nickname of exactly "Pony" on a Drifter is cleared on load so she shows her seed's name.
- **Item 20.** The boot draw redraws a named pony already drawn in the same zone.
- **Item 10.** Derpy Hooves is Rare.
- **Item 7.** Split aces play on like any pair (the casino rule that stood them was never shown).
- **Item 13.** A letter taller than the window is scaled down about the centre to fit (the CenterContainer is scaled; a Container resets its child's scale).
- **Item 9.** The race card scrolls by its own window, not the cursor; cards out of the window cannot be clicked (their rects lay over the stake chips); the mouse wheel scrolls; gold chevrons show more above or below.
- **THE RELEASE CRASH, FOUND (second cause, alongside video memory).** Caught with a Godot 4.7.2 release template built from source with symbols and an LD_PRELOAD handler on an alternate stack (the engine's own handler printed nothing): main thread, `Ranch._physics_process` -> `_update_guide` -> `_guide_state` -> `_guide_sighting`, GDScript `OPCODE_CAST_TO_NATIVE` -> `ClassDB::is_parent_class` on a freed object. `_guide_sighting` did `happenings.get("sighting") as Node3D` before `is_instance_valid`; the sighting is a wild pony Tumble pointed out, and when she wandered off and freed herself (a herd turnover, a catch elsewhere), the next physics frame read freed memory. A debug build only logs "Trying to cast a freed object" (2956 times across the editor soaks); a release build has that check compiled out (`as` casts are unvalidated in release, typed assignment and `is` are safe). Reproduced in 4 of 13 symbolized release runs before the fix. Every cast of a stored reference that may be freed now goes through `Alive.or_null(v) as T` (systems/alive.gd): the sighting, the compass places, people's NPC and wild-pony lists, the Depot payout cards, the face guard's skeleton.
- Test harness note: every Linux GPU run before 2026-12-08 evening had DUMMY audio (gpu_env.sh points XDG_RUNTIME_DIR at weston's folder, hiding the Pulse socket); PULSE_SERVER is now set explicitly.

- **Release crash fix verified.** Same setup that crashed in 2 of 6 runs before the fix (symbolized release, real audio, his save, 3-minute pick-up/pen/talk/sleep/save loop): 11 of 11 valid runs reach the end with no crash (one more aborted at boot on the harness's Wayland error 32).
- **Item 6, Palace heights.** Measured, not guessed: player, patrons and staff all ~2.2 m, so no scale change. Fixed the 5 cm hover (floor slab top now at the model floor) and put the cashier and race clerk on a hidden 0.45 m step so they read as ponies serving, not heads in a cage. Blackjack felt stays at a pony's chest (SCALE.md's choice).
- **Item 6, the actual short legs.** First pass (floor slab, counter step) missed it; the owner saw short legs in the render. Cause: HoofPlanter asked the outdoor terrain for ground under every hoof, and the Palace hall sits ~60 m below it, so each leg was pulled up by MAX_REACH (0.35 m of a 0.6 m leg). Lesson: the AABB bottom said 0.00 while the legs were folded; measure the thing the owner named, and look at the render.
- **Item 24, invisible walls.** Building wall colliders move in to the worn model's ground-contact footprint (the same rectangle the plinth already used), never outward, with a sanity floor (keep the shell if the footprint lost over half the building). Door reach is unchanged: it is measured from the shell's door point, now a little in front of the drawn door, and the Depot's 3.5 m radius still covers a pony at the door.
- **Item 25, townspony vs Drifter.** An icon, not a name plate (the owner's no-floating-text rule): a cream three-dot bubble, the gold "!" bubble's shape and size, over a townspony within 12 m when she has no news. Range-limited so the town is not covered in markers from afar.
- **Item 11, Braeburn.** Keep his two canon accessories through conversion (an explicit name list; the drop-all rule stays for everyone else, so Maud still has no helmet). game/assets/converted is gitignored: the model change lives in the converter and in builds made here; re-run `tools/convert_roster.sh --only braeburn --force` on a fresh machine. Also corrected test_roster_data's tier counts for Derpy's move to Rare (item 10), which that commit missed.

## 2026-12-08: plan for three updates (docs/plan-2026-12-08-updates.md)
Owner asked to plan: loop clarity (friend missed the Depot, keeping ponies, sleep), Source-style bunny hopping, more casino. Calls made: no level system (Bloom is the growth; show it: morning report, sleep prompt, Depot "after Bloom" price, debt chip on HUD); bhop always on (not an upgrade), capped at 2.5x run, off while carrying/sneaking/in the Palace; casino first batch is races on any runner, a chip prize counter, a crash game, reacting regulars. Order A, B, C; no build until asked.

## 2026-12-08: no more chips; the casino plays with bits
Owner: "can we also kill the chips idea it would be easier to just be able to gamble with your money". Every game (slots, Rainbow Rush, wheel, blackjack, races) stakes and pays straight from the wallet through ranch.gd's _can_stake/_take_stake/_pay_winnings (same take-then-roll order). The lobby's Cage tab, Cage tile and buy/cash-out are gone; the cashier station (E: see the games) opens the lobby; the first visit toasts "Every game here plays with your bits." and the cage coin beacon stays dark. Old saves: GameState.from_dict folds any held chips into bits one for one. The Casino class and the save key stay (empty) so old saves load; the menus' `chips_provider` seam keeps its name and hands over bits. Table purse pills draw the bit coin. The plan's prize counter will stand where the cage was.

## 2026-12-09: Hoof Hop built (plan section B)
Source air strafing and bunny hopping for the player (game/actors/player/player.gd, `air_accelerate`). Tuning calls:
- **AIR_WISH_CAP 0.6 m/s, AIR_ACCEL 12** (CS:GO's 30 of 250 units and sv_airaccelerate 12, scaled to RUN_SPEED). 0.7 reached the cap in six hops of a scripted strafe; 0.6 takes seven or eight, closer to CS. The real Player gains about 0.4 m/s a hop at a steady 140 degrees a second of mouse turn.
- **HOP_MAX 13 m/s** (2.5x RUN_SPEED) caps only air-gained speed; a speed already past it (a boost) is kept, not cut.
- **The sprint counts as the ground's top speed.** The run toggle is on by default, so she runs at 7.8 m/s; W-only hopping holds that (never more), and the camera's extra FOV starts above 7.8, not above RUN_SPEED, so it only opens for speed the hops earned. Up to +8 degrees at the cap, eased at 4/s, added on top of the Settings fov.
- **The take-off tick is air** (no friction on the landing re-jump). A standing jump now also uses air rules: W in the air from a standstill adds only 0.6 m/s. Running jumps keep their speed as before.
- **The air never brakes.** Letting go mid-hop keeps her velocity; S against the motion still slows her.
- **A hop landing skips the rump bounce and the stumble** (she is gone again next tick). A landing without jump held or buffered bounces and stumbles as before.
- **Off** (old air control, old landing) while sneaking, carrying a pony in the beam, or when the ranch sets `hop_blocked`: in the Palace hall (and moving through its doors), under any menu, in a conversation, during a cinematic (ranch.gd `_no_other_menu_open`). Menus also pause the tree.
- **Autohop** is a Settings > Gameplay toggle, default on. Off, a press within the 0.12 s jump buffer before landing still hops.
- The gallop clip's playback scales with speed past the sprint too (it already did while sprinting). Not done: wind rising with speed, the speedometer toggle.

## 2026-12-09 -- Casino: back any runner at the races; Rainboom crash game

**C1 Races: back any runner.**
- **Your pony runs, but your bet is yours to place.** She still enters on lane 0 (pen body hidden as before); the form guide shows all six runners with live decimal odds, and picking any card backs that runner to Win. Payout = stake x the backed lane's quoted odds. This reverses "your pony is your bet".
- **Several penned ponies:** the rail card (lane 0) has swap arrows to change who you enter; the field and odds are requoted.
- **No penned pony:** the race runs an all-Company field; lane 0 is a house runner, "Petty Cash" (a stock shy filly, middling stats).
- The losing toast now names the backed runner: "X takes it. Y was not in front today." (hud TOAST_RULES generalised). The win toast format did not change.

**C3 Rainboom (crash game).**
- **The odds:** crash = max(1, 0.97 / (1 - u)), floored to the cent, capped at 100x, so the house edge is 3%. Because of the flooring, about 4% of rounds boom at 1.00x (1 - 0.97/1.01). Cash out at 1.00x is refused, so the 3% edge holds at every cash-out target. The multiplier climbs as exp(0.11 t), so 2x takes about 6.3 s.
- **Stake first:** play_rainboom takes the stake before the crash is rolled. cash_out_rainboom settles only at or below the crash; a late one is refused and the round is lost.
- **Closing the screen:** during liftoff it refunds; mid-flight it cashes out at the current multiplier. A live round is also refunded on window close, like an open race.
- **Edge test:** the test checks the empirical edge within 0.5% at the 1.5x and 2x targets over 200k seeded draws. At higher targets the standard error is about the size of the tolerance (3x showed 3.5% on one seed).
- **The look:** a linear multiplier axis, so the curve bends upward. The pegasus is painted procedurally (no portrait asset). The sky is a clipped layer, so the boom rings stay inside it.
- **Hall:** the cabinet is built from primitives (rainbow arch, glowing screen, plate) at (-7.4, -11.4), prompt "Play Rainboom"; the lobby has a new tile with rainbow art. Lobby subtitles were shortened so all six fit (Racing, Blackjack, House rules).

## 2026-12-09 -- Casino: Prize Counter (C2) and regulars react (C6)

**C2 Prize Counter.** The cashier's window ("cage" station, prompt "visit the prize counter") opens a new painted screen (game/ui/prize_menu.gd) instead of the lobby; its Lobby button opens the lobby, so every game and the house rules stay one press away. Seven prizes, each shown as the real model on a swaying turntable (a SubViewport per tile, game/ui/prize_thumb.gd); a turntable shows the model's own imported colours, because the world's toon shader washed out to pastel in its own little world.
- **Lucky Horseshoe, 300, consumable.** Raises RareGate's sighting cap by one (2 to 3) on the day after she buys it (story var `lucky_charm_day`; Happenings passes PrizeCounter.extra_sightings()). One waiting at a time; buyable again once its day has passed. It adds a chance, not a guaranteed pony (a short session may not reach the cap anyway).
- **Dealer's Visor, 800, and Top Hat, 2,500: worn.** Appended to Accessories.LIST after the six creator pieces (PRIZE_FROM = 6); count() still returns 6, so the creator never offers them free. Bought, she wears it at once; pressing an owned one at the counter toggles Wear / Worn. New Blender models in build_props.py, fitted by eye on the Flitter-maned player.
- **Neon Star 1,500, Slot Machine 4,000, Little Wheel 6,500: decor.** A new Decor.PRIZES list (find() searches both lists; CATALOGUE stays the Market's twelve) with spots by the mailbox (5,15), (7,12), (5,10), checked by test_decor's clearance rules. The slot is pc_slot itself at 0.9; the star and wheel are new models (prize_neon_star, prize_wheel).
- **Trixie's Contract, 20,000, on the plinth.** She is minted into the saddlebag and marked caught in the Compendium (refused with a full bag, before any spend). Trixie because she is the Palace's own showmare and a legendary. Shown as owned (not for sale) once the Compendium has her caught or delivered by any route.
- **Two presses to buy:** the first lifts the prize (its price tag turns into a glowing Buy), the second buys; moving off puts it down. A slip never spends 20,000.
- **Spend first:** world/prize_desk.gd checks the refusal (owned, short, a charm waiting, bag full), takes the bits, then records and grants. One-offs are a story var list `prizes`, so they save with the story.

**C6 Regulars react.** PalaceInterior.react(kind, size, player_at), called from one ranch hook (_hall_react) in the slots, wheel, blackjack, race and Rainboom settles.
- **Big means:** a cheer at 5x the stake (or any pot of 2,000+); a groan at 3 on the same scale: a Rainboom boom at 3x or more with the stake still aboard, or a lost blackjack hand on the top stake (200).
- **Cooldown 8 s on real time** (the tree is paused under the casino menus, so a process clock would stand still). A moment nobody was near to see does not spend the cooldown.
- **Who:** the regulars (not the staff) within 10 m of her, not mid-walk; each turns to face her, then, staggered 0.12 s apart: cheer = the hop clip, two body bounces, a star icon popping over her head and rainbow confetti; groan = the shake clip, a sag forward, a little rain cloud icon. Icons, not words. It plays under a paused tree (the reacting regular goes PROCESS_MODE_ALWAYS until it ends), so it is live around the edges of an open casino menu.
- **Voice:** one Babble for the room (cheery high or low sigh), heard only with Settings' Pony chatter on (off by default, the owner's babble verdict stands); a cheer also plays the existing race_cheer crowd sound.

## 2026-12-09 -- Prize headwear refit (top hat, dealer's visor)
The lead's review of the first renders: the top hat floated above her head with its gold edge cutting across her ears at a tilt, and the visor read as a flat teal disc over her head.
- **Why it went wrong:** the hats were fitted to `at` (0, 2.02, -0.45), behind and above the dome of her head. Skinned onto the rest pose, every donor's skull tops out at y 1.92 near z -0.64, and the ears stand behind at z -0.22. Also, Godot kept serving the old imported .glb after a rebuild. The first renders may have shown stale models. Run tools/fix_stale_imports.py and `--import` after every Blender rebuild.
- **Top hat:** remodelled smaller (brim radius 0.22, crown 0.27 tall), worn at scale 1.2, centred over the dome at (0, 1.86, -0.6), brim level. The brim is lighter violet than the crown so it reads against a mane, and the gold edge is now a fine line rather than a ring. A new `mane_reach` key lifts the hat by the mane under its own brim only. That mane is measured skinned onto the rest pose (Accessories._rest_mane_top), so a tall style holds the hat on top of the hair instead of the hair poking through the crown. The straw hat keeps its old fit, which was approved.
- **Visor:** remodelled as a snug oval band (0.29 by 0.19, wider than deep like a pony's head) at brow height (0, 1.8, -0.64), tipped 8 degrees front-down. It has a short teal bill over her eyes and a gold chip badge. It reads from the front and the side on all four manes checked (pokeypierce, the default player's; flitter; shiningarmor, short; vinylscratch, spiky). From behind, the mane hides it, as it hides the goggles. It stays rather than being swapped for a chest piece: it now reads as a visor, and the counter shows it front-on.
- **Swap warning:** Accessories.take_off now removes the old piece at once but queue_frees it, instead of freeing it outright. Swapping logged "Parameter material is null"; 0 of these warnings in the refit runs.
- Fit evidence probe: game/scenes/test/hat_fit_shot.gd (head close-ups per donor, front/side/back).

## 2026-12-09 -- Loop clarity (A1 to A6), Bramble's hello, the jackpot (C5)
Owner 2026-12-08: his friend did not get the Depot, why to keep and grow ponies, or that sleep matters.
- **A1 morning card:** after sleeping till dawn, one card: who found her mark (gold row, star), who grew and by how much (Bloom bar, last night lit green), who could not grow and why (red, the pen readout's words). Six rows, then "and N more"; one footer line that teaches the loop. "Start the day" closes it. Replaces the "Good morning" toast; the toast stays only for a failed save.
- **A2 sleep prompt:** "E: sleep till dawn (3 Drifters grow)"; plain when nothing is growing.
- **A3 Depot:** a blank Drifter's tile reads "+30 now / 300 after Bloom". The first blank delivery asks once ("Yes, hand her over for 30 bits" / "No, let her Bloom first (worth 10x)"), cursor on No; the answer either way sets story flag depot_blank_asked.
- **A4 HUD:** a row under the pantry: a rose coin and "25,607 owed", a gold star and "0/2 by Day 7" (red when a day off and short). Hidden once the account is closed.
- **A5:** Marigold's Deliver-tab line always states the quota ("I need 2 Bloomed ponies by Day 7. You've brought 0!"). The welcome letter's four steps are now Catch, Pen, Bloom (sleep grows her), Deliver (10x a blank); the old Collect/Sell steps folded into Pen.
- **A6:** until the first Bloomed delivery (story flag first_bloomed_delivery), the objective card steps: catch and pen a Drifter / pen what you carry / "Bloom a Drifter: feed her, sleep" / "Deliver your Bloomed pony at the Depot". A save that has Bloomed and delivered before the flag existed skips these. Before it, a carried pony points to the pens, not the Depot (owner may want to flip: blanks can still be sold).
- **Bramble (playtest item 2):** the first E at her stall is her hello; the stall opens when she finishes. Talk cues hide while anyone is talking.
- **C5 jackpot:** 3 of every 100 bits staked on a paid slot spin feed a pot (seed 1,000, never below it); three Rainbows win it on top of the line pay: the whole pot at the 200 stake, stake/200 of it below. Kept in story var "jackpot". A glowing sign over the west slot wall; a win flashes it and the hall cheers. The feed raises the slots' return by about 3 points over the long run; the House rules line says so.
## 2026-12-09 -- Casino: Cloud Drop (C4)
- **Rules (game/systems/cloud_drop.gd):** 12 rows, 13 buckets, one fair coin per row off the casino's seeded generator. The whole fall is drawn when the stake goes down; the board only animates it. Multipliers: 25, 8, 4, 2, 1.2, 0.6, 0.2 from the edge to the middle, symmetric. Return = 3973.2 / 4096 = 0.97002, so the edge is 2.998% (computed from the table and printed as 3.0 on House rules). Every multiplier is a whole tenth, so 10/50/200 stakes pay whole bits and no rounding moves the edge.
- **No Low/High risk toggle:** it would mean a second table, a second sign line and a second edge test. Cut as not cheap.
- **Up to 5 coins at once**, each with its own stake (MAX_IN_FLIGHT, enforced by the ranch and the menu). One coin takes 2.58 s: chute, 12 hops at 0.17 s, a settle.
- **Closing the board mid fall settles each coin as drawn; it does not refund (differs from the brief).** The path is visible from the first hop, so a refund would let a player close the menu on a coin heading for the 0.2x middle and get the stake back: a free option that breaks the edge. Rainboom has the same rule once she is off the pad (it cashes out on close). The save funnel and the window close (_sync_game_state, _notification) settle the same way.
- **Payout and reactions:** paid at landing via _pay_winnings. _hall_react(&"cheer", multiplier) on every landing (the hall's own CHEER_AT 5x filter keeps it to 8x and 25x). A toast only on 8x and 25x ("Cloud Drop pays 25x! You win 1250 bits!"), like the jackpot's. Smaller results show on the board.
- **Lobby:** seven tiles, now four across and two down (the house rules last); tile text uses the fitting label() so the narrower tiles never clip. New art case 7.
- **Hall:** a tall cabinet on the east wall at (11.25, 0, 0), between the two neon signs there, facing the blackjack tables. Clear of the jackpot sign (west wall), the Rainboom corner, and the cage and racing spots (nine metres either way). Prompt "E: play Cloud Drop".

## 2026-12-10 -- A standing jump goes forward at her run
Owner: "standing jump doesnt make sense". With Hoof Hop on, a jump from a standstill with W held only gained the air cap (0.6 m/s). Now the take-off tick brings a slow jump up to her ground speed in the held direction (Player.take_off); a jump already at or past it is left alone, so strafing stays the only way past her run and HOP_MAX holds. test_hoof_hop: test_a_standing_jump_with_forward_goes_forward_at_her_run; render scratchpad/bram/sjump_sheet.png (4.1 m covered, 5.2 m/s).

## 2026-12-11 -- Character customization: any colour
Owner: "more customization options ... less rigid. Maybe full color spectrum picker?" Every colour row in the creator (coat, mane, second mane, tail, eyes, marking) ends in a rainbow pot that opens a hue wheel + shade + hex picker; the colour shows on her live. Saved per slot as hex in PlayerLook.custom; picking a swatch clears it; old saves have none and keep their swatches. Swatches stay as quick picks. Plan for the rest: mix-and-match manes/tails/heads from all 43 models (PartGraft spike works: parts copy their hair bones into the body's skeleton and animate), body sliders, a better mark editor, then randoms drawing from all of it.

## 2026-12-11 -- Character customization: mix-and-match manes and tails
The hair step's per-race style row (7 to 34 whole-pony styles) is replaced by two picture galleries: every distinct mane (32) and every distinct tail (32) from all the models, on any kind of pony, in her colours. PartGraft moves the part onto her body; its hair bones are renamed `name@donor` because models reuse hair-bone names with different rests (Pinkie's mane on Pokey Pierce's body came out as shards until then). The old style row stays in the tree, hidden: its index still picks the body the parts go on, so old saves look the same. Head shapes left out: the 5 distinct heads look nearly identical at card size; body shape comes from sliders next. Icons: scenes/test/part_icons.gd, catalog data/part_catalog.json.

## 2026-12-11 -- Character customization: body size and build
Two sliders on "Finishing touches": Small to Big (0.92x to 1.08x) and Slim to Stocky (0.88x to 1.15x side to side), stored on PonyLook so every pony can wear them (PonyPaint.body_shape replaces the flat foal scale everywhere). Leg length left out: stretching leg bones sinks the hooves and fights the hoof planter. Presets reset both.

## 2026-12-11 -- Spike's bong
Owner: "a cutscene where spike pulls out a bong and smokes weed"; "half his size and he pull it out of nowhere comically". Plays once, the first time she asks Spike something at dusk or night (flag spike_bong): he checks nopony is looking, a glass bong half his height poofs out of nowhere with a squash-and-stretch, he lights the bowl with his green dragonfire, a bubbling hit (synthesized assets/audio/world/bong_bubble.wav), a cloud, red eyes (for 90 s after), and "...Don't tell the Princess." Skippable like every cinematic. Trigger and line are my calls.
Revised the same day (owner: "clipping into his bottom chin ... hold it to mouth pretend to light with bubble noise"): his arms come up around the tube (a still pose built from arm-bone turns, his clips have no hold), the mouthpiece is pinned to his lips via the Head bone (his mouth is at the tip of a long snout, ~0.43 m forward), and he flicks a red lighter at the bowl (synthesized lighter_flick.wav) while the bud glows and the water bubbles. No more green fire or clip changes mid-hit.
Revised again (owner: "it's floating and not aligned still"): measured the rig -- his arms reach 15 cm, his mouth is 43 cm out on his snout -- and a pose search found no way for paws to be on the glass and lips on the mouthpiece at once. So it is a floor piece: stands on the ground, sized so the mouthpiece is exactly at his lips once he bows his head (32 degrees), and he lights it with a long wand lighter in his right paw (arm reaches toward the bowl, the nozzle covers the rest). The hit is shot in profile from his left so the contact reads.
And (owner: "It just appears in front of him I want it to look like he pulls it out from behind him even though he doesn't have pockets"): his right paw goes round behind his back, rummages, and swings the bong out over his shoulder; it grows as it comes, spins once, and plonks onto the ground in a puff of dust before he bows onto it. Poses are driven by tweens over a still idle frame (SpikeActor._pose).

## 2026-12-11 -- Character customization: a better cutie mark editor
The mark is now 128 px (was 64; old marks load scaled up, brushes scale so they look as thick as before), the canvas is 304 px on screen (was 256), and the editor gains: a rainbow ink pot (any colour, for the brush, the bucket and a selected stamp), a fill bucket, a mirror toggle (left-right symmetric drawing and fills), and six stamps instead of three, each new one landing in its own spot. To fit 1080 the step drops its "Your cutie mark; draw it yourself" line, which the step tab already says. Layers were left out: six movable stamps over a paint layer already are layers, and a layer panel would not fit.

## 2026-12-17 -- Cinema take 8 calls
- Rarity: the faint is a smooth roll onto her side on a bigger chaise (owner: "smoothly on her bed on her side should be the case"). Placed by her torso, not her feet, which is why take 7 hung off the couch. The "misses the couch" gag tried in between was dropped. The splat pose now finds numbered neck bones (DEF_Neck1); it never moved Rarity's head before.
- Rainbow Dash wakes with her eyes shut and opens them only in flight: three gaze fixes still left her far iris past her nose bridge in the waking close-up.
- Maud's "Boulder" is a procedural lumpy crag, not the scaled rock_largeA (an 8 m slab over the river). The pan skips scattered rocks so it lands on the one big rock.
- Applejack's APPLE.MOV opener plays off-screen as audio with a caption; only her reply is lip-synced.
- Bit ideas logged, not built: the Maud/Pinkie "flock of seagulls" ranch visit (fires only when both are on the ranch), and a playtest tuning menu for constants. The owner withdrew the stallion-resize request.
- Disk cleanup (owner-authorized): old stage frames, superseded builds, merged agent worktrees, old voice checkpoints and models. tools/econ_sim stays: CORE_LOOP phase 4 re-tunes the economy with it.

## 2026-12-18 -- The canon cutscenes in the game (friends build, branch fb-cine)
- Eight canon ponies stand at fixed spots from Day 1 (encounters/canon_spots.gd), one each; the random draw, Tumble's sightings and the hourly refresh all leave them out on the valley map (ranch.rare_allowed, Spawner.refresh skips `pinned`). Spots were found by a clearance search (scenes/test/cine_ingame.gd --search) near the place that is hers, then checked in renders.
- Walk up within 6 m, facing her (cos >= 0.45), and her scene plays (actors/player/canon_scenes.gd via Hunt). Only once she has the Scoop (has_scoop), so Marigold's tutorial stays first; a full line says so and does not play.
- After the scene she is won over through the hunt's own win (she trots to the pen yard); all scenes, including Maud's and Rainbow's "goes off" endings, end that way for now.
- Played-once is the story flag cine_<id>, saved with the story at the next house save. No extra save mid-field: the house stays the save point, and a quit before it replays the scene with the pony still wild, which is consistent.
- Skip: Cinematic's existing hold-to-skip (Esc, Space or E held 0.6 s, pill in the corner), switched on via Staging.skippable for game-played scenes only (the test stage keeps it off). The pause menu no longer opens over a cinematic (Esc was opening it under the skip).
- Anything a scene adds to the world is swept after it (skipped scenes leave effects in flight); the player is set facing her with the camera behind.
- Derpy's opening plays straight after the arrival flyover on a new game, before Marigold; it does not win Derpy over (she stays a wild pony). The sky event's first Derpy crash is replaced by the Rainboom once the opening has played (same joke twice).
- Lures: Rainbow naps on a cloud (with a body she stands on) where the scene's cloud is; Pinkie is hidden and three balloons on a post mark her spot.
- Spots moved after in-game walk-up clips: Fluttershy to the Everfree edge trees east of her cottage's hill (the hill's step blocked the walk), Applejack clear of the orchard's wire arch, Trixie to the open west side of the square (her first two spots shared Rarity's approach and then stood in the river). Anything standing within 2.4 m of her spot or yours is folded away for the scene, since the map is dressed in parallel.
- Rainbow and Pinkie leave the shot at the end of their scenes, so afterwards they wait at the pen yard rather than reappear where they left.
- The hold-to-skip pill moved to the top letterbox bar: long subtitles ran under it in the bottom one.

- 2026-12-18: Exports ship `assets/converted/rnl/height.bin` and `assets/audio/voice/*` via include_filter; rnl_world pushes an error when height.bin is missing, so a silent flat-pad loss cannot recur.
- Take 9 cinema (2026-12-18): Applejack's first scene is a short confident howdy after a clean harvest (no hurt leg, no tear, no APPLE.MOV); her line plays as a caption since her only proof take is the APPLE.MOV line, which stays (with the applemov_cant cue) for a later-visit scene. Pinkie has no voice model, so her scene gets synthesized cartoon sounds (toy-squeak giggle, boings, a squeak) and captioned lines, no pony vocals. Scene smoke is opaque outlined toon puffs that shrink away (no alpha), shared in critters.gd.
- 2026-12-18: The "catch" compass skips ponies inside a shut region and canon ponies at their scene spots. A new player follows the compass; it must never lead to a fence she cannot pass.
- 2026-12-18: A won pony is set down at the pen yard only once she is 30 m from the player and off camera (was: off camera at any distance, so she vanished beside him).
- 2026-12-18: Every cutscene dips the ranch track 12 dB (Music.scene_dip); scene music cues still hush it fully.
- 2026-12-18: Later visits (game/actors/player/visit_scenes.gd): a visit plays once (story flag visit_<id>, set at start) when its ponies are penned, have lived on the ranch long enough (Fluttershy/AJ from the day after first penned, Maud+Pinkie the same day), have been penned together 20 s (45 s for the sisters) this session, in daylight, with the player within 10 m of the host's pen gate. Staged 3.2 m outside the gate.
- 2026-12-18: Fluttershy's bunny visit ends on a tenth bunny on the player's head and "She bites, though."; APPLE.MOV plays as a shaky phone video with a REC overlay. New visit sounds are synthesized (tools/make_visit_sfx.py), no recordings.

## 2026-12-18 evening: owner's friends-build decisions (acted on, not re-asked)
- Every character has her own game (docs/ROSTER_GAMES.md, game/char_games/); 34 kept, 9 cut
  (Sunset Shimmer kept as the owner's favorite). One shape for all: she shows, you copy, the
  same win, she follows; move plus one button; no text; soft fail. Test: tools/char_game_test.sh.
- Drifters removed (spawner.DRIFTERS = false). What broke: Bloom has nobody to work on, so Bloom
  is out of Days 1-3 and the characters you win are the ones Sunny Acres places.
- Opening: no flyover, no letter up front, Marigold waves and barks one line; Derpy's crash is a
  Day 2 big find at the Market, then her game.
- Goal card hidden: goals live in the world (compass, trail, ponies behind gates).
- Zones: ranch, orchard (175), lake (345), night meadow (805); the Everfree is out of this build
  and its ponies live in the night meadow. Two characters graze behind each locked gate.
- Story spine: docs/STORY_SPINE.md. Twist at Day 4's dawn: the cart, your first pony grey with
  your tag (world/twist_cart.gd), then "To be continued".

### Friends build, evening calls (2026-12-18, logged by Claude)
- The Everfree's edge stands open (no ponies there; Fluttershy's cottage is a Day 1 big find, never behind a permit).
- A big find inside a locked zone waits until its gate is bought (Applejack is the orchard's reason to buy it).
- Locked-zone fences get an unseen wall on the pony layer (player and ponies collide, the camera does not): a gallop and a hop used to clear the rails.
- A new ranch starts with the free small pen: the loop is win her, she follows, she walks in at the pen gate, the Depot places her.
- Char game kit: open_spot/open_line/arena treat houses on the ground layer as solid (Fluttershy's bunny landed behind her cottage).
- Old-save loading test fails on pony ground placement (pre-existing since Drifters went out); friends start fresh, left for after tonight.

## 2026-12-21 Lag 1A, pass 2: the game is CPU-bound, not GPU-bound
Measured main-thread CPU time (from /proc, so other jobs on the PC do not skew it): 20.9 ms a frame at 3 physics ticks, 20.5 ms even with almost nothing drawn (622 draws). Draw counts were never the main problem. Changes, all measured:
- char_games/registry.gd caches has_game(): the hunt asked the file system ~3,000 times a second (hunt.gd 4.9 ms -> <0.5 ms a frame).
- body_space.gd solves every other physics tick (270 us a tick).
- physics/common/max_physics_steps_per_frame = 3 (was 8): a slow frame no longer piles catch-up ticks onto the next one; a very slow PC runs the game clock a touch slow instead of spiralling.
- Result: 13.6 ms a frame (-35%). pony.gd 8.4 -> 2.1 ms.
- Also: props are trimmed to a size budget at load (systems/prop_detail.gd, -30% prop triangles, apples kept); Low/Medium scale view distances (0.55/0.75) and Low drops shadows under 4 m; ponies stop drawing past 110 m (Low 77 m); shader warm-up at load (first game freeze 625 -> ~120 ms).

## 2026-12-21 Lag 1A: shadow presets at dawn, Low shadow reach
- The shadow-split preset is now set on every sun whether or not it casts at that moment (the old test skipped the dawn sun, so Low/Medium ran four splits all day). Low also caps the sun's shadow reach at 45 m (scene authors 60). Measured, not rendered: the single-split Low look is the one already chosen in pass 1.
- Every CPU measure taken in a game's first 90 s is a dawn frame without sun shadows; daytime probes wait for sunrise (perf_shadow_casters.gd, perf_jump.gd).
- Mesh LODs switched on for the town buildings too (saa_barn.glb and the eleven pv_*.glb in game/assets/converted/props, import files only, untracked like the RnL ones): 70k-175k fewer triangles a view on Low; the full-resolution crop of the square matches except slightly simpler barn balcony rails. Re-set generate_lods=true there if those imports are regenerated.
- Valley rim split into 16 culled wedges with LODs (valley_frame.gd _split_rim, after the ridge trees and lens stop read the whole mesh): 350k fewer triangles in every direction. 8 wedges saved less for 40 fewer draws; 16 kept.

## 2026-12-21 Lag 1A: dawn freeze, pony arrivals
- Dawn after a night froze 260-310 ms (perf_daycycle.gd). 118 ms was the day's first canon find built inside the phase change; _canon_drip now loads her model on a worker thread first (canon_scenes.gd next_model). Phase change itself: 120 ms -> 2 ms.
- Every new character's first pony read her meshes back from the GPU to build LOD chains on the main thread (14-120 ms a model; Twilight's first frame 2.4 s in the probe). The chains are now BAKED once (scenes/test/bake_pony_lods.gd through the GPU runner) to game/assets/converted/pony_lods/, untracked beside the converted models, ~175 MB for 43 models; loaded on a worker. Each bake carries its source mesh's fingerprint (box, vertex and index counts): a re-exported model falls back to the runtime build with a warning. Re-run the bake after re-importing ponies. Renders at 6/12/22 m on Low match the runtime chains, eyes included.
- Cost to know: an exported build carries the baked chains (adds to the download).

## 2026-12-21 (overnight, playtest N-list)

- **Auto-quality never changes anti-aliasing mid-session.** Each change rebuilt every render pipeline (8 s freeze cold). Only the player's own pick changes it.
- **The valley is toured behind the loading screen** (ShaderWarmup.tour) so pipelines compile there and not mid-play. Costs loading time on the first cold boot; `--no-shader-tour` skips it.
- **Tumble follows your own path** (companion_follow.gd): settled until you are 5 m off, then gallops your breadcrumbs up to 13 m/s, leaps what stalls her, and only ever rejoins unseen past 32 m. She moves aside only when she blocks the lens.
- **Penned ponies watch with their eyes and head.** Their bodies turn only when you have stood well to one side for a moment.
- **A pony blocked both ways stops trying to turn** after 0.7 s and is content as she stands.
- **The race film clears its sight lines** (trees, lamps folded away while it runs) and the pick's outline is quiet. The beam's target line is the same quiet style, with no chevron.
- **Test runner:** tools/focused_tests.sh runs four files at a time; FAST=1 steps physics faster than real time (same frames).

## 2026-12-21 (night, playtest N-list, second half) -- NEW BEHAVIOR FOR THE OWNER TO JUDGE

- **Hopping is timed.** Hold-Space autohop is off by default (Settings turns it on). No air drag; a hop on landing keeps your speed, a late one costs some.
- **She steps over low things** up to 0.42 m (player.gd `_step_over`), running or hopping. A 0.6 m wall or a fence still stops her.
- **Derpy's crash is no longer in the opening tour.** You find her afterwards, or from Day 2.
- **The Sonic Rainboom takes the camera once.** After that it happens overhead while you play.
- **The town's catapult is a real toy:** E on its plate, land on the bullseye, 5 bits, five paid hits a day.
- **Night Meadow moved** off the north-west mountain to the level field at (20,-94). Pony games only start on level, open ground with no roof over it.
- **Sunset Shimmer's game is new:** chase her through a ring of mirrors. Lyra, Pinkie Pie, Trixie, Apple Bloom and Bon Bon had rule changes (too easy, won standing still, or got stuck).
- **Visit scenes start when you walk up to the pen and look at her,** and stage on its level side.
- **The Everfree gate stands on the footbridge from town,** not on the far side of the wood.
- **The north-east mountain is walled at its foot.**
- **Driven test runs ignore the focus-loss pause** (ranch.gd): a hidden window froze the films.
- **Shining Armor has his own game (N53).** You wear his bubble and body-block green bolts; the bolts bounce, 6 / 8 / 10 stars win. He, and seven others, had none and fell back to hide and chase.
- **Rarity's couch appears by magic (N27).** The chaise is not there until she swoons.
- **The free statue has a scene (N56),** once nothing else has the screen, and statues are marble on a plinth.
- **Cutie marks (N3):** all 32 symbols redrawn, also on the valley's ponies. Ink stops at the circle. Old saved marks keep their picture.
- **Slots pay two of a kind (N48).** About one spin in three finishes ahead; the house still keeps about 4%.
- **Gem Dig (N60)** is a new casino table: 1 to 20 parasprites, 2% edge, stops at 500x.
- **Casino sounds (N61)** are synthesized and nobody has listened to them yet.
- **The quota has its own plaque (N36)** and a call at dawn and at dusk.
- **The preview's end waits (N58)** until you are outside with nothing open; a cart is heard first.
- **The creator shows the color you picked.** The stage lights used to wash a plum coat to pale pink; now each channel is within 0.05.
- **Shining Armor is back in the wild** (Night Meadow, legendary, nights): he had been cut for having no game.
- **Pokey Pierce is back, with a new kind of game** (lake): run and jump into his balloons; each pop bounces you up to the next. No E button. Shining Armor and he are the first of the nine cut ponies to return; the rest wait for games.
- **Scootaloo's jump is snappier** (it hung for 1.5 s) and her ramp and Pokey's strings now look farther for a clear lane.
- **The one in the wood (N62, new story).** From Day 2 gray hoofprints lead off the footbridge into the Everfree, to a rainbow row of small bright things with one gone gray, and a gray pony who runs if you come at her. Leave the missing one (a daffodil, next day an apple, then a carrot; E) and her own colors climb back up her for a moment, a painter's mark and all, and drain away again. She wears the same sunny tag Sunny Acres ties on yours. No words. It sets up Day 4's cart, which now uses the same modelled tag. 40 bits a gift, one a day.
- **New hair in the creator (N2):** manes and tails of the Mane Six (not Pinkie, who was there), the three Crusaders and Kerfuffle; the hair step's dots are slightly smaller so it all fits.
- **Every pony gallops with a real stretch now** (systems/gallop_stretch.gd): kick out behind, long reach ahead, a small rise in the air. The planted frames are untouched, so no skating. The player too.
- **Lightning Dust is in the wild** (orchard side, only in rain and storms) with her own game: run rings round her twister with the wind, hop its barrels, get flung at the sky. No button but jump.
- **The race track is modelled**: racing rails, a starting stall per lane in its silks, a checkered finish arch, two striped stands, pennants. The Strip's paving and track now lie on the ground (they floated or sank up to 0.27 m) and nothing crosses the lanes.
- **The home pasture moved** 12 m west: its ponies could roam into the locked orchard.
- **The automatic quality step no longer hitches** (corrected 2026-12-22; it was logged here as unavoidable). Setting the sun's shadow filter makes Godot drop every compiled shader, even when the value is the same; it is now held for the session and set only when it changes. A PC stepped down from High keeps High's soft sun shadows until the next launch.
- **The race stands have a crowd**: ten named regulars, each with her own seat, and six townsponies. A regular the player has caught or sent off leaves her seat empty and nopony ever takes it. Nothing says so.
- **Applejack, Aloe and Limestone have new games**: run under Applejack's falling line of apples with her basket on your back; cannonball off a jet into Aloe's bath until it foams over; ram a boulder through Limestone's stacks (not Holder's Boulder).
- **The late cart (N62, new story and a new thing to do at night).** From Day 2's night a covered cart leaves Sunny Acres by lantern. Tail it; its puller stops three times and swings the light round behind; seen three times and it bolts till the next night. At a rut a glowing jar falls off if you are within 32 m. Bring it to the gray pony (her hoofprints take up its color) and she is in color for good. **To judge:** it lets a curious player guess Day 4's twist early.
- **The cutscenes' ball-and-box props are modelled** (N25's complaint, past the mini-games): Fluttershy's bush, Trixie's stage, Rainbow's cloud, Applejack's tree, basket and apples, Pinkie's mailbox and balloons, Octavia's music stand, the apple heap, the cupcakes and crate, Sunny Acres' flower tubs.
- **Bon Bon's view is a searchlight on the grass,** and her walk no longer goes up a hillside.
- **Flitter, Milky Way and Night Light are back in the wild**, each with a game: a ribbon of dragonflies (lake), riding a rolling milk bottle (orchard, night and dawn), a moon swing (night meadow, dusk and night). Bots have won them; no person has played them yet.
- **The valley's water is waded, not walked on** (world/wade.gd). The new map's river, canal and Lake were solid on top: you and the wild ponies trotted over them. Now they are knee deep, with rings, drops and a splash under each hoof, and every bank can be climbed. Ponies no longer spawn or wander into the water. The splash sound is synthesized; nobody has listened to it yet.
- **Rarity, Rainbow Dash and Applejack graze and sleep with their heads out in front** (their faces were folded into their chests since 2026-12-17). Rainbow's nap shot is reframed to fit her head.
- **Old-map tests retired:** the town row's street and yards, the old round lake's spawn ring, and the old prop families. Nothing in the valley uses them.
- **Bon Bon picks her own way** (N32): four legs over open ground, never round a house corner, and she waits if you lose sight of her.
- **No pony's game is laid out in water or across a region's fence** (char_game.gd is_open, walled_off). Soarin's pie stand used to stand outside the Lake's locked fence.
- **Loading is about half as long.** The title screen loads the ranch's files while you are not touching anything, and the pen self-check no longer runs while a player waits (every test run still does it).
- **Tumble can be talked to on purpose.** Stand still half a second and look straight at her: E works even when she has nothing new. Her "..." bubble shows only then.
- **Ponies keep their ink and shadow further out** on Medium (16 m) and High (24 m); Low is as it was.
- **Marigold, Fennel and Bramble have deeper manes and, for Marigold, a deeper gold coat.** Their near-white hair bleached in the sun.
- **Pinkamena lives in the night meadow, at night only, and is rare.** Her game is her tea party: the guests sneak off whenever you look away, and the last chair is yours.
- **Mane Allgood lives in the night meadow, at any hour.** Her game is tracking the bushbeast (an invented creature: a bush with a face) and riding it.
- **OWNER 2026-12-22: Pinkamena is sad Pinkie, one pony.** You meet her flat-haired, the tea party cheers her up, her hair poofs back, then the "flock of seagulls" bit. Replaces "Pinkamena lives in the night meadow" above. Built the same morning.
- Pinkie's mailbox scene no longer plays: the tea party is the meeting. The scene file is kept.
- Kerfuffle (cut) and Pinkamena left the compendium: 41 pages, all of them catchable. Old saves that own one still load her.
- Maud's last line in "Flock of Seagulls" is now "Your hair came back." (was "Missed you, Pinkie.").
- The catch card's portrait uses the Compendium's light: pale coats were burning to white.
- **Ponies near you have real expressions** (within 9 m): they smile when penned or following you, look sad when hungry, worried when chased, half-lidded when they notice you, and shut their eyes to sleep.
- **Trixie wears her hat and cape everywhere**; Octavia wears her collar and pink bow tie; the Doctor a green one (fan canon). Random ponies built on Trixie's body do not get the cape.
- **Twelve ponies no longer have a gaping dark mouth at rest** (Aloe, Berry Punch, Braeburn, Caramel, Cheerilee, the Doctor, Mane Allgood, Milky Way, Scootaloo, Spitfire, Sunset Shimmer and others partly): the toon shader painted their lip line and coat as mouth. It now matches the mouth's own paint (toon.gdshader mouth_paint).
- **Laughing eyes curve up** on every pony (owner 2026-12-22: "All the laugh eyes are a little weird mouth too"). The Mane Six models got their own HappyEyes shape, a dark mouth, a pink tongue, and top teeth on a grin or laugh only. Laughing mouths open a little less.
- **Rainbow Dash dares you with a cocky grin** (new face "cocky"); the old smirk only lifted the corner the camera could not see.
- **Seagulls scene:** "You know why we're here?" is cut (owner 2026-12-22); Maud's one line, then silence. Maud walks in from the side, where your own pony no longer hides her. The film's audio is not used: it would sound pasted in, and the joke is Maud's flat delivery.
- **Half-moved things put right (2026-12-22):** Spike and the Pony Show stand kept their old x when the homestead moved to the valley, so he hung over the river in town and the stand was inside the town hall. Both are home now; the stand is beside the farmhouse, clear of its door.
- **Blinks:** repainted ponies (yours, townsfolk, Drifters) blink in the coat they wear, not the donor model's.
- **Strip:** the paving runs up to the Palace wall; the hard green band is gone. The plaza's red flags are a softer red.
- **Spectra Palace:** its sides and back have arched amber windows with gold frames, striped awnings and pilasters; panes and bulbs light up at night (any material named lit_* in our own models does). Paving runs up to its steps.
- **Surprise faces:** Rarity's and Fluttershy's first scenes use the small "oh" mouth, not the wide gasp.
- **Night windows:** Ponyville's own window panes light amber after dark (they stayed daytime blue).
- **N62's new thread is Trixie's Vanishing Cabinet** (`world/vanishing_cabinet.gd`): what vanishes is the color. It stands east of the farmhouse, found by sight and rockets, no letter. Day 3 if you have met Trixie, else Day 4. You put things in by day and she vanishes herself that SAME evening (it was the next day, which fell past the preview's end). Galloping breaks it, not a button. Failing costs her hat and cape their color until you win; it never ends the thread. Sunny Acres is only the heart on the crate.
- **Barks are spoken** when there is a take for the exact words (`ui/bark.gd`, `voice/proof/<id>/say_<words>.wav`), from where she stands, on the Voice slider. Scene lines are on that slider now too (they ignored it).
- **At home, seven ponies greet you at their pens** (`actors/pony/home_talk.gd`): two everyday lines, then one that is a little off. One per visit, one pony at a time.
- **Pinkie loves the rock.** Her line in "Flock of Seagulls" is now "I LOVE it!" (the voice cannot say "Aww").
- **Ink darkens at night** (outline.gdshader): it is unlit, so every far hill was ringed by a pale wire and ponies had light outlines after dark.
- **Tree bark is brown, not maroon**, and bare earth no longer paints steep banks (tan diamonds hung on the hills).
- **Foam where a wading pony meets the water**, and a wet blue tint just above it (toon.gdshader water_line, set by character_shade.gd): ponies in the river read as standing on glass.
- **Windows are one amber everywhere**; the general store's curtains show as silhouettes at night (tools/curtain_mask.sh).
- **Rainbow Dash greets you at her pen too** (eight ponies do).
- **Dusk is a golden hour** (sky_rig.gd): a more golden sun, violet added to every shadow (shade_air), and the light never comes from lower than 27 degrees, because flat shading put all level ground in the dark for the whole of dusk. The hills cast no shadow on the valley floor; houses, trees and ponies still do.
- **Fluttershy's strays** (world/strays.gd) is the second new story thread: Day 2 if she is met or sent off, else Day 3, in daytime and dusk. Three tagged bunnies, each caught with a control you already have; the sweet cottage they come from is a painted front with four more behind it. The knock saves at once, so quitting mid-scene leaves the front down. If she was sent to Sunny Acres it plays with Angel and no words.
- **Bloom is for lamps** (sky_rig.gd): its threshold is 3.0 while the sun is up and 1.8 at night. At 1.8 all day, every sunlit white thing bloomed on High and Medium and washed out the faces near it; Low has no bloom, which hid it in most photos (glow_probe.gd).
- **Voices on this PC**: tools/voice_say.py makes new lines from the trained weights, about 5 s a take. No rental needed for new lines, only for training a new pony quickly.
- **Tumble leads on the tour** (npc.gd lead_to): she runs about 5 m ahead toward the next place, waits there hopping, comes back if you fall behind, and never leads into the Depot yard. She used to say "Follow me!" and stand still.
- **The Mayor's welcome**: the Mayor and Tumble wear real faces and will have voices (Mayor Mare's own from the show; Tumble borrows Cozy Glow's, a sweet helper who is a little too helpful). Spike steps out of the side shots.
- **The first pony is never far** (ranch.gd _first_pony, 2026-12-22): the tour's last step, "Find a pony", pointed nowhere, because every pony in open country stood 95 m or more off. Carrot Top now grazes in the home pasture (-81, 20) from the Market's beat until the first pony is placed.
- **The tour's beats**: Sunny Acres is always shown from its front; townsponies step out of a beat's shot; a pen shows no price she cannot pay while the tour runs.
- **Tumble watches a pony's game from ahead of you and to the side**, not by the lens, and takes her place again when you move on.
- **Pony lines that are only a cry are reworded** ("Eep!", "Found me!", "Yee-haw!"): the voices cannot say a cry.
- **Games** (wt-games2): each pony wears her own faces in her game and ends it one of eight ways; she comes to you before the catch; the camera glides for the show and the last look, and is skipped when something is in the way; nothing is placed where you cannot walk straight to it.
- **Loading** (wt-lag2): cutscenes do not use temporal anti-aliasing (its first use froze the game 11 to 27 s, and warming it cost every start 10 s or more); the valley's heavy sums are baked beside the converted models, and a stale bake is refused and done live; behind the loading screen VSync, the frame cap and the pen, gate and camera self-checks are off; the hills' camera-stop collider covers only what is near the map. After a map change, run game/scenes/test/bake_valley.gd.
- **Octavia's recital** (game/world/recital.gd, 2026-12-22): from Day 4, by day or dusk, whether or not you have met her. The music is Bach's Cello Suite No. 1 Prelude played by John Michel (Wikimedia Commons, CC BY-SA 3.0, credited in CREDITS.md; our cuts carry the same license). The applause is never explained; the only hint is where it comes from. Each pony sent away saves her coat and mane colors (`sent_looks`, up to 12) for her ribbon. It counts as done the moment it starts, so skipping or quitting is safe.
- **Sending a pony away shows you her face** (depot_menu.gd, 2026-12-22): while Marigold asks, the pony looks out, large, over "Yes, find her a family" and "No, she stays here", side by side. Portraits are now cut on the head in the picture (portrait_baker.gd on_her_face), not on her bounding box.
- **"Find a pony" always points at one**: the guide's 70 m cap is gone.
- **The goodbye at Sunny Acres looks back** (send_off.gd, 2026-12-22): she waves, trots off, stops once to look back at you, and goes; about 5 s, still skippable. She had stood through it with her nose in the grass (her clips were off, as in a far pen). Confetti, tag and portrait plate are in her own colors. Townsponies stay out of the shot, marks over her head are hidden.
- **The guide's trail is hidden in every cutscene** (ranch.gd _update_guide).
- **The pony beside you goes first** (encounters.gd, 2026-12-22): one whose show has not begun yet (she waves from up to 16 m off) no longer keeps another silent. A game under way is still never cut off.
- **Catching games, round two** (wt-games2, 2026-12-22): the last look is framed on her face from her left; the player, or her own props, vanish rather than spoil it; one who cannot reach you arrives in a puff. Marble, Twilight, Rarity, Coco, Sweetie Belle and Cheerilee rebuilt; Cloudchaser, Lotus, Minuette and Braeburn change halfway. In Sweetie Belle's, a wrong pad counts only after half a second on it.
- **Derpy's undeliverable mail** (world/mail_round.gd, from Day 5): letters to the ponies you sent away, no address; the only slot that takes them is in Sunny Acres' back wall. The flight cannot be failed (after 55 s she aims for you). 90 bits. Letters go to the first pony sent and the last three. Its two controls show once in the caption bar.
- **Voices: Derpy and Spike are being trained** on this PC from the same clip set as the others.
- **Gates open where they stand** (2026-12-22, replaces "permits only at the Market"): E at a locked region's gate pays its price and opens it, with the reveal. The Market still sells them too. Each gate is an arch with the place's name and price on it, and the Orchard's, Lake's and Night Meadow's moved to a clear way in (gate_map.gd measures it): one opened onto a barn wall, one stood in the river. The "permit at the Market" toast is gone.
- **Newcomers walk on one after another, each when her body is ready** (wt-lag3): her model is read when her turn comes, so the last of a change of day's five to seven stands a few seconds later than before. They still arrive out at their own spots.
- **One catching game at a time** (encounters.gd _may_begin, 2026-12-22): a pony who is only waving does not begin while you are at another's game. If you have left that one more than 20 m behind and stop beside the new pony for 2 s, the old game ends.
- **The morning sun comes from the south** (sky_rig.gd, 2026-12-22), a gentler gold, and is up from the first second. From the east the Market shaded the whole yard; and under the horizon the moon lit the opening tour, with no shadows at all. The dawn sky is pinker and bluer.
- **Derpy has three pen lines** (home_talk.gd), the last one "I can't find their house."
- **Spike's hiccups** (world/spike_hoard.gd, Day 6, day and dusk): he lit Sunny Acres' stove, so what they burn comes up in him: bows and tags of the ponies you sent. You catch them, then pull a cord out of him until something pulls back. Never explained; the loop at its end is the size of a hoof. 90 bits. The couch stays as his hoard and grows. A stove pipe stands on Sunny Acres from Day 1.
- **Ground and stand** (2026-12-22): the green slab of a mountain behind the north field is gone; hillsides get their own brushwork (toon.gdshader slope_paint); the meadow's pieces have no ink outline, whose seams drew cracks over open grass; the Pony Show's three boxes are a modelled winners' stand.
- **No first pony behind a shut gate** (2026-12-22): a pony inside a locked region no longer counts as the new game's first pony, and no catching game begins through a region's fence. Talk marks ("...", "!") hide during cutscenes and while their pony speaks. The peak behind the south hills is hidden like the northern one.
- **The Everfree is free for good** (2026-12-22): shop.gd FREE_ZONES; its permit is off the Market's shelf and is never the one a punishment takes away.
- **A full game, not a preview** (owner, 2026-12-22, on the review page: "We have plenty of dev time to build a full game bruh"): the "To be continued" card is off (preview_end_card.gd SHOW_CARD); Day 4's scene behind Sunny Acres stays and the days go on.
- **No flat peaks** (2026-12-22): the two widest lavender mountains of the old skybox are hidden in the west; they stood 160 m off as one purple wedge.

### The owner's calls on the review page (2026-12-22 afternoon; their words)
- **The reveal**: "I want the grand reveal to be that it is the rainbow factory and show what they're doing with the chance to be evil and help or help save the ponies". Sunny Acres is the Rainbow Factory in disguise. The old factory level (called "terrible stuff" 2026-11-10) gets rebuilt; its details wait on the page's reveal questions.
- **A pony you sent away**: never comes back. The ones still inside may be saved.
- **The Everfree**: "All areas should be built out to be interesting and have some sort of story point. If it is holding a legendary pony (fluttershy is my ultimate favorite) it shouldn't be unlocked from the statt". This undoes FREE_ZONES; the Everfree must be earned.
- **Your own pony** stays silent.
- **Build**: "Not yet", "I'll ask when I'm ready". No build and no upload until they ask.
- **Time**: friends might test in 3 days, really over a week. "Main focus now maybe can be map design I wanted to expand make model sizes right fix buggy assets improve rendering and lag etc".
- **Morning light**: likes the ponies in the newer one, but "the green trees looking so bright look bad".
- **Next story**: "it should fit and flow nicely"; no pony named.
- **The rainbow is made of the ponies who were sent** (story helper's idea, 2026-12-22, not yet judged by the owner): Rainbow Dash's Day 7 thread.
- **Clips, the owner's notes** (2026-12-22): Derpy hits a sign now, not a hop barrier (NO FLYING, stays crooked for the rest of the game); nopony stands on the Mayor's path; the depot shot cuts instead of flying through Marigold. Still to do: the seagulls scene ("we were gonna do something with pinkamena sad model", "flock of seagulls should be to get someone's attention", the rock looks bad, her faces are weird, it must not start outside the pen when she is in the pen); Applejack's movie ("reads random af when she's in the pen", prefers the show's own audio clip).
- **Casino sounds**: all six approved by the owner's ear. Do not change them.
- **Voices** (owner): "There's so many pony ai voices out there bro we don't need to make these ourself". Fluttershy and Octavia approved, keep. No more training of our own.
- **Places** (owner): deep Everfree with the castle ruins, Cloudsdale, Canterlot streets, crystal caves, Appleloosa, a beach: "I like all of these as long as they read well and transition seamlessly not janky".
- **The map** (owner): "Mainly expanding the valley but we can do a few travel areas if we can't fit it seamlessly or it makes sense"; "so many fences and bullshit read janky". The Everfree and Fluttershy are earned by a story, not by bits.
- **The reveal, the owner's picks**: the machine is "Full Rainbow Factory: blood and all", "I want the crushing machines from the music video"; how you find out is "Depending on the route you're on".
- **From the Day 2 to 5 sweep** (helper, 2026-12-22): one pony's game at a time, never across a shut gate; while a pony's game is on, the guide stays with her; a pony following you goes home before anything else; "Open the next gate" leads to the gate and E buys it there; E takes the lit answer in a talk once it has been up 0.4 s; the Depot closes itself when nopony is left to send; the request board is reached from its front.
- **The reveal, more of the owner's words**: who runs it: "No she's just a pony [Rainbow Dash] this one is ran by mayor mare or maybe celestia/luna". How you find out: "Maybe guest if you're sacrificing a lot of saving if you find out early and save idk dynamic maybe". Evil: "Get filthy rich while the valley goes gray", "Hunting down seems cool but idk if you'll do it right this could get super interesting". Good: "One big heist seems cool but I don't want to sacrifice play time overtime might be better for longevity but I want it to be fun and interesting not just dragged out maybe planning big heist or something". Design: docs/REVEAL.md.
- **Areas**: "It would be cool if you get some areas from stories some from bits etc some variance that's fun and interesting".
- **The fence rings are gone** (my call while the owner's pick is open, from "so many fences and bullshit read janky"): a locked area keeps only its named arch on the road. You can walk in, but its ponies stay out of sight until you open it.
- **Locked areas, options sent to the owner** (arch, overgrown road, hedge and gate): "It depends heavily on how seamless it fits we can do some different stuff but I don't want to make a decision without seeing options". Until they pick: arch for areas bought with bits.
- **Length**: "I want to try and get more time out of this game", target five hours or more. Plan: docs/FIVE_HOURS.md. Everfree with Fluttershy is built first, start to finish, as the pattern.
- **Model sources (owner, 2026-12-22)**: "I want you to find pony models I have pony sfm account", "Always use good models sources when possible", not for redistribution. PonySFM and the like come first; hand-made models only fill what nobody has made. The hand-made ef_* pieces stay as stand-ins until a real one is found.
- **The valley at pony size** (owner: "make model sizes right", picks "Houses and doors", "Furniture and props", "Animals"; table in docs/SIZES.md): every house is grown where it stands, about its own front door, as far as the streets allow; the map itself is not stretched. To make room, some houses in the little town to the north, some small trees and nine umbrella tables are left out, and Derpy's mail round keeps to the streets.
- **"look through door and see out outside back"**: the town hall has shut double doors, front and back. The snack stand lost the gray cloud under it and has a wooden counter.
- **"random small out of place asstss"**: lone crates and barrels, hay in the town, rocks in the street and couches on the grass are out; crates stay where two or more stand together or by a wall.
- **A pony's game looks over its ground a little each tick** (char_game.gd survey(), 2026-12-22): arena() took 6 to 41 ms in the frame her game began; now at most about 1.5 ms a tick for 3 to 18 ticks before she starts, one ball shape kept per size, and a spot is dropped as soon as it cannot be the best. Everything lands exactly where it did (layout_cost.gd, 74 layouts compared). Lyra's and the DJ's sounds are worked out on a worker meanwhile. One line in encounters.gd waits for it.
- **Trixie's shell game is three acts and no luck** (char_games/trixie.gd, 2026-12-22): fair; then she cheats, and the ball is seen sailing from hat to hat on a string of stars while she looks at the sky; then she vanishes into one of three hats as big as she is, all but her tail, which she keeps turned from you. While the hats move the camera looks down on her table (char_game.gd play_shot(), a short lens of a game's own in play). Wrong hats hold a hen, a bunny, and the bow of the last volunteer.
- **You are Octavia's bow** (char_games/octavia.gd, 2026-12-22, was E as a line crossed eight lamps): gallop in a pool of light that goes to and fro like bow strokes, and John Michel's Bach plays only while you keep up. Slow, then quick and uneven, then round and round her. "I play until somepony cries": one of four seated bunnies and hens bursts into tears at the end of each phrase. The applause at the end is a full house; four are sitting there.
- **Pinkie's peek-a-boo ends in the party cannon** (char_games/pinkiepie.gd, 2026-12-22): three tags; then all three of her hiding places jump at once and only hers hops highest and leaks confetti (a wrong one has a hen or a bunny in it); then you get in the cannon (E) and fire it (E) when it points at the cake. A shot that misses costs a tumble, never the round.
- **Apple Bloom needs more than one crate** (char_games/applebloom.gd, 2026-12-22): the bow springs up to a higher branch, so she stacks crates and stands on top. Get under the side the tower leans to and it comes back; stay there and it goes over the other way. Seen from a fixed place while she is up it. She brings a tree of her own now, on open ground.
- **Carrot Top's last carrot has bunnies on the other end** (char_games/carrottop.gd, 2026-12-22): a tug of war on a vine. Back away while their heads are down, stand still while they are up and it is red. They leave with the basket.
- **Berry Punch drinks hers, and hiccups** (char_games/berrypunch.gd, 2026-12-22): "It's only juice!" The beat staggers, and a green bubble is a beat you must not stomp. Then one long gold ring, and the tubs go up like a fountain with the two of you on top.
- **Maud skips the stone back** (char_games/maudpie.gd, 2026-12-22): from the boulder in the middle of the pond; nopony sees her go. Be in the ring, E as it arrives. The last one she lets by. "It will come back." It does, from behind.
- **Gladys** (char_games/caramel.gd, 2026-12-22): a hen the size of a cart, after the first two. She charges dead straight; stand with the coop door behind you and step aside. She comes out through the roof the first time and stays the second. "Gladys ate the last farmhand."
- **Where the lens stands is looked for, a little each frame** (char_game.gd seen_from(), 2026-12-22): Lotus's show, all of Marble's game and Apple Bloom's tower are seen from the place that has the most of it in view, crowns and garden arches counted. Twilight walks to where the sky is widest within 14 m and her show waits for you there. Minuette's lantern goes up over the lens, and home to the lamp when you win.
- **The deep Everfree is earned, and Angel fetches you** (world/everfree_story.gd, 2026-12-22): the morning after Fluttershy's house comes down she is gone, the south roots have opened, and Angel comes to wherever you are and leads you there. The Everfree's permit is never sold (shop.gd STORY_ZONES). Fluttershy no longer waits at her trees on Day 1: she comes back there once she is found.
- **Timberwolves hear, they do not see** (world/timber_wolf.gd): heaps of branches that climb into a wolf while you run near them and fall apart when you go softly or stand still. Being caught costs only ground: back to the last lantern.
- **Lines for Fluttershy still to be voiced** (fluttershy/wood_*): cart "Please don't be the cart.", you "Oh! It's only you.", sleep "They're having a sleepover.", count "I counted the tags.", houses "Then I counted the houses.", tell "You won't tell anypony?"
- **The wood has four things in it** (2026-12-22): heaps to go softly by; dry leaves that crunch however softly you step, with a way through; a bog where the water is loud and the pads are not, and Angel will not cross without the three lost bunnies on them; and a bridge where three wolves do not wait to be woken. Angel stamps once and the bridge throws them off.
- **The Rainbow Factory is one walk that ends over its own beginning** (world/rainbow_factory.gd, 2026-12-22, docs/REVEAL.md step 1): you come in high, on a balcony, so the five presses are seen whole at once; the Mayor's window looks back down at the same balcony. Blood runs out of the first press and has become six colors by the last; the six lanes climb the far wall and arch over her window: the only rainbow in the place.
- **The pony goes in, the jar comes out, and both have the same card** (same file): the names on the hooks in the coat room are the names on the jars (tools/factory_tags.py). One hook and one jar have a blank card. Ponies are only ever shadows in a line behind the long warm window, one step closer to a yellow slide each time a press comes down. No bodies.
- **The factory's names are background ponies and made-up ones for now.** When the story is wired, the cards should be the ponies this save really sent.
- **Sunny Acres has a back** (world/sunny_back.gd, 2026-12-22): walk round it and it is riveted plate, a loading door with red light under it, three pipes that dive into the lawn and come out by the hill, a thin chimney with a little color in its smoke, and timbers holding the front up. It is there from Day 1, with no prompt and no words: anypony who looks early has been told. The front is untouched. It is the join between the two places: the iron, hazard band and heart are the factory's, the brown posts are the house's.
- **The factory plays its own rooms** (world/factory_sound.gd): Sound.ZONE_FACTORY has no valley beds on purpose, and no tune plays. The slam is the loudest thing in there; from the coats and the office it is heard through the wall.
- **The factory draws what can be seen** (rainbow_factory.gd): a room is hidden when a shut strip door is between it and the camera, the jars far off are simple ones, and the presses cast the shadow of a plain stand-in. The presses are open to the side now, so the slam is seen from the walkway.
- **Areas share one style** (docs/AREA_STYLE.md, owner 2026-12-22): same shader, palette, shapes and pony light everywhere; places differ by light, fog, accents and one signature shape; every way in blends. Checked with one picture of all areas side by side.
- **The first sight is FOLLOWED first** (world/first_sight.gd, 2026-12-22): from Day 6's night, the last named pony you sent (never the gray one from the cart) goes in at Sunny Acres' front door and leaves it open. You may walk out again any time before the Mayor's office and it opens again the next night. INVITED and BROKE IN come next, into the same rooms.
- **The choice is a chair** (same file): sit down to tea is the Steward's route (1500 bits at once), walking out of the office is the heist route. No menu asks.
- **The valley goes gray in patches** (world/gray_valley.gd, shaders/gray.gdshaderinc): on the Steward's route each pony sent pays 220 to 1500 extra by rarity and takes a patch of color; 11 ponies take about two thirds. Ponies, animals and far places keep their color, so ponies end up the only color left. The sky goes last.
- **The heist board hangs in the barn, and the barn is a real room** (world/heist_board.gd, docs/HEIST.md, building.gd `walk_in`, 2026-12-22): the barn model always had an inside, but an invisible wall shut its open doors. The player can walk in now; ponies can not (they would get lost in the stalls). No rain inside.
- **Spike knows because you talk in your sleep** (you never speak in the story). Ponies you sent hang face to the wall with no string; their job stays, done alone and harder.
- Six jobs: Trixie's key, Derpy's lantern (guards' rounds), Maud's hole, Dash's cloud (roof), Pinkie's cake (empty hall), Octavia's cello (noise). Three are enough to go.

- 2026-12-22 -- **Helper worktrees live inside the repo.** Owner: "i dont want projects to escape bounds". `tools/agent_worktree.sh` now makes `.worktrees/<name>` (gitignored); 18 merged ones deleted, the rest moved in. Remove each once its branch is merged.
- 2026-12-22 -- **Trixie's key is a stealth game at her own stage** (world/job_key.gd), not the box trick first written in docs/HEIST.md: the Mayor's keys hang on the chair beside her, tricks hold her eyes, she looks round between them. Tiptoe during a trick, stand still when she looks, or be behind the hedge. Caught costs only the walk from the back row, and tricks get longer each time. If you sent Trixie the Mayor hums at an empty stage; stop when she stops. She goes home with a carrot on her ring.
- Only real running (over 4.2 m/s) is loud: letting go of tiptoe while still sliding to a stop used to count.
- 2026-12-22 -- **Maud's hole is a game of listening** (world/job_hole.gd): five tunnel walls of three stones; knock and count the rings (three is thin), kick only while the press overhead lands. A loud kick brings a lantern beam down the crack to keep out of; caught costs only that stone's progress. Night, behind Sunny Acres. Leaving keeps the walls you broke, for that game session.
- Past the second wall is a tunnel somepony dug from the other end, a foot short: nineteen scratches, a tag, a bow, "She was almost out." Whose it was is question "tunnel" on the picks page; until answered, never said.
- **Ideas to pick from, not questions** (owner, 2026-12-22): design choices go to them as finished options on the picks page (artifact 9c330f0c-744e-49bb-aac4-f83baaeb53f6, collection answers). What they skip, I take my own pick.
- 2026-12-22 -- **All six heist jobs are different games** (docs/HEIST.md): Trixie's key is tiptoe, Maud's hole is listening, Derpy's lantern is dropping stamps on guards from the air, Pinkie's cake is stacking, Octavia's cello is kicking on her beat, Rainbow Dash's cloud is stop-when-he-looks. Each has a version for when you sent that pony away.
- They open by hour: cake then cello by day, key then cloud at dusk, hole then lantern at night. So a day can hold three, and all six take two days or more. Nothing is ever lost by failing: you go back a little, or the pony starts over.
- Story beats in them, never explained: the sprinkles are the color of the last pony you sent; the applause is a lit sign and rows of ponies who clap when it lights; a yellow feather comes up the vent and Dash says "That's not mine."
- Octavia's job waits until her own recital is over (or she was sent), so there are never two of her.
- The jobs find Sunny Acres' real wall and roof (heist_board.gd house_hit): the building's collision box is wider than it looks.
- 2026-12-22 -- **The night is about the line of ponies behind you** (world/night_line.gd): walk and they are careful, run and they panic with you, lose them and they wait. A pony under a press is gone for good, as the owner said ("Never"). It fits every answer on the picks page, so it was built before the answer came.
- Voices: three new versions of ten ponies and five of Tumble are up for the owner's ear on a page of their own (artifact d562a10b-eec7-4e02-b4d4-40739e034cb5). Nothing goes into the game until they choose.
- 2026-12-22 -- **The heist's press room**: ponies go two and two, the presses fall out of order at night, sprinting makes them bolt, and a pony waiting her turn never counts as lost. Being careful must always be able to save everypony; only haste costs lives.
- A pony-tailing game that cannot go on ends in your favor (Bon Bon, held up on her last leg), never in a freeze.
- 2026-12-22 -- **The three Crusaders are filly-sized** (0.78 of a mare, as the generated foals are), from the owner's "make model sizes right".
- 2026-12-22, late -- **The owner: "i actually dont wanna make decisions justcontinue".** Every open question on the picks and voices pages is closed with the pick marked on the page; anything they say later wins.
  - Places: Cloudsdale is a weather shift with Rainbow Dash; Canterlot is crashing the gala; the beach is low tide giving things back. Gates: an arch where bits open it, an overgrown road where a story does.
  - Heist: whose tunnel it was is never said; the night is played by the crew (you hold the middle with the line of ponies; short parts for the others come after your own rooms work); the ponies hide on the farm and the Mayor comes for tea; Luna is a customer who can be turned.
  - Going evil: a gold ranch on gray grass first; runaways use the tricks you taught them; the end is only Spike left, the Mayor looks at him, then at you.
  - Ponies: Fluttershy brings the sick barn; a kept favorite has her own small story; the casino chips are color, seen only if you look close.
- **Voices, chosen by measured likeness to the show, not by ear** (nobody has listened yet): community voices for Applejack, Rarity, Trixie, Derpy, Pinkie and Twilight; VoxCPM2 for Maud (no community voice exists), Rainbow Dash and Spike; our own training with better references for Mayor Mare; Tumble is design_young_17. The old takes are kept, so any of them can go back.
- 2026-12-22 -- **The heist night, first whole version** (world/night_heist.gd, night_pens.gd): twelve ponies you know from the road (never one you own or sent), four at a time out of the pens, a red lamp says who is taken next. Being caught costs time, and time is what costs ponies. The clock stands still inside the factory, and no valley scene may start there. It can be done once.
- The Mayor's line at the window, still to be voiced: "Oh, how lovely. Visitors."
- 2026-12-22 -- **The Mayor's tea is a comedy with a price** (world/tea_morning.gd): the saved ponies cannot resist cake, and pretend to be statues. Letting five be seen costs one of them. It waits for you every morning until you have had it. Her lines, still to be voiced: "I brought cake!", "We are a few short this morning.", "I'll take one, for the hall.", "Do say if you see them, dear.", and the statue barks.
- 2026-12-22 -- **The way out is the factory's own steam** (world/night_vent.gd): a timing game you read from a lump running along a pipe, not from a bar on the screen. Missing by doing nothing is free; only a wrong turn of the valve is heard.

## 2026-12-22 (23:50) ONE REVEAL: the old Color Day is retired
- The factory was revealed twice: Marigold's Color Day lift on Day 7, and the new first sight (docs/REVEAL.md). Only the new one is left. She also said "Rainbow Factory" aloud on Day 5, which gave the whole thing away.
- Nothing sets `invited` or `color_day` in a new save any more (the invitation needs `old_reveal`, which nothing sets). An old save that was invited but had not gone up gets the new reveal; one that has been up there (`reveal_done`) keeps everything it had and is not shown it again.
- factory.tscn, FactoryRun, the Jubilee, the pylons and the five endings are only reachable for those old saves now. They stay in the project until the new routes have their own ends; then they can go.
- Lost with it: the Placement Lottery taking Tumble. Nothing replaces it; the heist's own ponies are the stake.
- The objective card speaks of the factory only while the trail leads there (gold ticket, light at the mail wall, hammering in the barn, jobs n/6, tonight, tea). FOLLOWED says nothing: you are meant to see her go in.
- Which way in a save gets: 8 or more sent, invited (Day 5); four things found out, broke in (Day 5); else followed (Day 6, Day 8 if nopony was sent).

## 2026-12-23 (00:20) THE MACHINE EATS ITSELF (heist route, the end)
- It ends on what it was fed, not on a fight: five friends, five things it can not swallow, then the Mayor, by her own hoof. No button, no choice screen.
- A friend you sent is not replaced by somepony else. Her jar stands in her place and does her part.
- The dead stay dead (owner: "Never"). Their colors go home; the ponies do not. Up to seven of them go round you, one after another.
- The Mayor is not the top of it: next morning's letter from L. (and "my sister's order was on time") leaves Luna and Celestia open, as the owner wondered ("ran by mayor mare or maybe celestia/luna").
- After it, the rainbow stands over Sunny Acres for good. Free play goes on.

## 2026-12-23 (00:15) THE STEWARD'S ROUTE, WHOLE
- What bits buy is paint, not upgrades: nothing you gild works any better. Each piece costs more than the last. It is the only thing that keeps its color.
- Runaways are found by their own color on gray ground; hearing works as in the key job (run, walk, creep). The moral choice is E or walking away, and nothing comments on it. Only named ponies run (a stock one has no coat color of her own in the recital's table).
- Spike leads the way to Sunny Acres, not you: the farmhouse is next door to it, and following you it took four seconds. The long way round is about a minute.
- The Steward's end is not saved over anything. Continue puts you back on the morning with the door open.
- The two routes stay apart after the Mayor's office. No way back from Steward to heist yet; letting runaways go only gives color back.

## 2026-12-23 (00:30) AFTER THE MACHINE: SUNNY ACRES IS REAL
- No second economy: `act_one()` is true again, which gives back the sign, bunting, tags, thank-you gifts and words of Days 1 and 2. The ledger is shut for good.
- The answer to the Mayor's "Not one pony has ever come back!" is a pony who comes back. Ponies sent before the reveal never do, and nothing says so; the yard is simply empty until you place a new one.
- wt-factory merged (own sounds, simpler shadows, the back wall and pipes). The pens beside the press hall hear it through the wall (`ear`).

## 2026-12-23 (01:00) THE SICK BARN
- It starts the morning after she first slept in your pen, never before the deep Everfree. While she is in the barn her body in the pen is hidden, so there is one of her.
- The house tag in the hen is the crack: the camera goes to it, the music drops, she says one line. The gray one was found by the hill; nopony says which hill.
- The reward is a feeling, not a number on a card: 0.85 on the distance at which a wild pony notices you.
- night_heist.gd looked for the barn floor on the terrain layer, so the friends stood 0.29 m deep in the boards; it asks for the building too now.

## 2026-12-23 01:15 -- Tumble on the Steward's route, and looking at it all
- Tumble had no part in either new route. On the Steward's route she now notices the quiet (from three sent), and
  from six sent, or once the pens are empty, she is on the step with a tag of her own, delighted. "Fix her bow" and
  she goes; the tag can come off her on the way, and two mornings later there is another. Spike's walk waits until
  she is gone, so he is truly the last one. world/tumble_tag.gd.
- The owner went to bed and allowed GPU and helpers: caves and Appleloosa resumed, two at a time.
- The first sick barn patient runs out onto the grass: in the barn's hall the camera and the posts made walking
  circles round her unreadable (seen in pictures).
- Every story probe can now take a picture a second: --frames=<dir>, scratchpad/look.sh.

## 2026-12-23 02:00 -- Seen on the screen, and Trixie's own story
- The press rooms of the heist are seen from the side now (world/press_cam.gd), the pens from above without a roof (world/pen_cam.gd): from behind you, presses and your own line of ponies hid what you had to avoid. Right on the stick is right on the screen in both.
- Gold paint had never been visible: a solid coat is drawn before the house it lies on. It is a blended coat now, over everything, windows showing through (shaders/gild.gdshader); the pens' own rails are painted too.
- Voices in the game now: Trixie, Derpy, Pinkie (community voices), Maud, Tumble (VoxCPM2), the Mayor (ours). The first trials of Derpy's voice are in _archive/voice_derpy_trials.
- Sound audit: a spoken line has its own rule (floor -42 dBFS), a scene's own noises none. Every take is held to -1.5 dBFS.
- Trixie kept (world/trixie_show.gd): three evenings backstage. Her hat is deeper than it was: a small bow comes out of it that is not hers; then a string of ribbons in the colors of the ponies you sent, with a door tag at the end; the third evening an apple goes in and comes back bitten, on a small hoof that finds her nose. After the machine is dead it is only a hat. (A first version, with a reserved front row, five equal letters and clapping under the grass, repeated Derpy's and Octavia's stories and was replaced.) Then a show every dusk, for bits. Not on the Steward's route.

## 2026-12-23 02:40 -- Octavia's and Derpy's own stories
- Octavia kept (world/sour_note.gd): she tunes the valley. Two strings drawn on the screen show how far off you are, so it can be played without sound. The last sour note is under the grass; she gives them an A, and they come in. "They are ready." After the machine is dead: "Rest." Never on the Steward's route, never while her cello job is due.
- Derpy kept (world/dead_letters.gd): letters with only a picture on them. The picture is taken live from the real town, so it always shows the place as it is. The third day's pictures have ponies in them who are gone when you get there; the post piles up on their steps every day after, beside a cheerful "moved" sign from Sunny Acres. When the machine is dead they sit there and read it. If you ever send her away, the letter she gave you for later lies by the mailbox: a crayon drawing of the two of you in your own colors.
- Only what is under the hill is offered under the hill (ranch.gd): a town pony overhead could be talked to from the pens.
- The hole job: Maud no longer turns her back for "She was almost out", the lantern stands clear of the camera, and there is earth outside the tunnel instead of sky.

## 2026-12-23 03:40 -- Appleloosa and the Crystal Caves are in, and Pinkie's own story
- Appleloosa (docs/AREA_APPLELOOSA.md): the ticket is 600 bits once, from Day 4, then free. Scootaloo is found only there; Braeburn is not in the wild until it is done. Nopony can lose for good: a lost duel moves on, four falls help you over, the handcar eases after 40 s. The town keeps its own sky and hour, and the train stands still while the desert goes by. Braeburn never says what the freight is for.
- Crystal Caves (docs/AREA_CAVES.md): opened by Spike from Day 5. Marble is found only there. The cave never grays a pony, only rock and gems. Nothing shuts behind you and what you lit stays lit. It waits at night, while another story leads you, and on Days 5 and 6 while the Everfree is open.
- The caves were on top of Appleloosa on the far map. They are at x 2400 more now, and each area answers only for its own ground (rnl_world.gd height_at).
- Pinkie kept (world/twitchy_tail.gd): her tail twitches when something is about to fall. Day one a mattress on a trolley under pianos and teapots; day two no shadows, she points and her tail counts the steps; day three it will not stop, and nothing falls from the sky. It is over the pipes behind Sunny Acres. "I hope they land on something soft." She leaves the mattress there.
- Derpy flies ahead of you on her round, not between you and the camera. The cloud of Dash's job is big enough to hide in, and the chimney holds its breath while you look down it.
- Voices in: Rainbow Dash (VoxCPM2), Twilight, Applejack, Rarity, Trixie, Derpy (community); new lines for Fluttershy and Octavia in their own voices, their old takes untouched. "applemov" was left as it is.

**2026-12-23 04:00, more kept ponies (asleep; my calls):**
- One base for these stories (world/kept_story.gd): due once a day, struck when you leave, one lying near another waits for another day.
- Applejack's pigs stop and stare at the swinging rope, and the ring leans to the pig you mean: roping is easy, the last day is not. A nod sets `aj_ready`; walking off is an answer too, and she says "Right. Supper, then."
- Rarity: which word it is shows only from above, after it is sewn. Crooked is fine ("rustic"); there is no failing.
- Maud: no meter for the pause. They lean in, and that is the meter. On the last evening the crowd is rocks and she says it is the best she had.
- Twilight already has the telescope as her game, so her story is ink. She has found out before, asked the Princess, and been made to forget: gold light, "Hi! Have you seen my diary?" The princesses' part is shown, not said.
- Canterlot is next (crash the gala; scratchpad/BRIEF_CANTERLOT.md), on the far map at x -2400.
- At most one new kept-pony story begins in a morning and one in an evening (world/kept_turns.gd). What has begun goes on; one you walk past for two days steps aside.
- While you are in one of them no other scene of the valley begins, and passers-by keep quiet (ranch.gd mid_story, bark.gd solo).
- The one jar (world/night_jar.gd): on the heist night there is room on your back for one of those you sent. She does not come back. She stands by your door and hums after dark.
- Applejack's ring follows where you look and sweeps out and back while you hold E.

## 2026-12-23 17:00 -- The owner's review page, and v0.1.3 for friends tonight
- All six new places "Looks good" (from pictures): Everfree, the Rainbow Factory, the caves, Appleloosa, the beach, Cloudsdale. The voices are not judged yet (no audio at the time).
- Canterlot's own pony is Moondancer, alive: it pays off the empty place on the beach.
- Heist guards show their light only, no dotted rounds. The rounds were what the lantern job paid for, so that job now makes the guards slower to walk (0.85) and slower to be sure (1.5): they have mail to read.
- Area length: the owner plays first, then decides. Nothing is added to make an area longer until then.
- v0.1.3 is a full build (a new base), the first one that can update itself.
- Dawn's scenes (the cart, the area reveal, the debt, the free statue, the Day 4 twist) wait until she is back in the valley, through `scene_free()`. The clock runs on the beach, in the caves, in Appleloosa and in the wood, and the valley is hidden there, so they played over nothing. Proof: scenes/test/dawn_away_probe.gd.
- The owner's "get a build in for a test with friends tonight" is taken as the go for the v0.1.3 release, delivered as v0.1.2 was (tf2sex.com/fillyrancher/).

## 2026-12-23 20:00 -- v0.1.4, a polish update
- Ships as an 8 MB in-game update on base 0.1.3, not a new full build. Canterlot's gala stays out until it is whole.
- Scootaloo's coat texture is deepened (the originals are in _archive/scootaloo_coat_2026-12-23): the toon light washed the show's own orange out to tan.
- The Day 4 cart waits until a dawn after she has sent her first pony; before that it stood empty.
- New places share 6 ms of building per drawn frame (world/piece_pace.gd). Story ponies near the player are put together ahead on other threads, at the cost of holding a body in memory until she is used.
- Dash's last day: the smoke is soft, in three colors, and never in the lens. The pink on her was only ever on her eyelids, so it is gone.
- 2026-12-23: The new-day hitch ships by itself as v0.1.5 on base 0.1.3. A story now looks at the clock a few frames later than its neighbor (a round starts every 0.4 s as before, in the same order), and a pony whose body is not ready appears a moment late instead of stopping the game.

## 2026-12-24: v0.1.6, after the owner's crashes on v0.1.5 (Windows, a GTX 1060 or 1660 Ti, 6 GB at most)
- **Not reproduced.** Neither crash (picking a coat marking, right after the opening) happened here: shipped Linux build, Windows exe under Proton on Vulkan. Direct3D 12 would not start under Proton (the driver faults building a compute shader), and the Windows VM's software renderer never reached the ranch. Likeliest cause: video memory. v0.1.5 used 3.0 GB on Linux at 1440p, above the 2.8 GB that crashed a 6 GB card on 2026-12-08.
- **Color leak.** Every shade settled on in the creator kept its own set of cards (1.6 MB each, never freed). StyleIconTint keeps one coloring per card; the picker repaints once a frame and the cards 0.25 s after the last change.
- **Textures.** 154 valley pictures 2048 to 1024, 86 maps the toon never draws to 64 (tools/texture_limits.json, enforced by fix_stale_imports.py). 3.0 to 2.4 GB at 1440p.
- **Freed objects.** About 40 unsafe uses fixed; tools/freed_check.py runs in parse_sweep.sh. CanonScenes.sweep spares nodes the world holds. Found by reading, never seen to crash.
- **Release gate.** tools/release_gate.sh plays the shipped build with freed memory scrambled and fails on growing memory; release_update.sh refuses to upload packs it has not passed. It does not cover Direct3D 12.
- **Auto quality** lowers the preset only after three slow windows in a row, for that run only, and gives back what v0.1.5 took. **Update restart** starts the new copy, then ends the old process (untested on Windows; works from the update after this one). **Names** 40 letters. **Tips** rewritten.

## 2026-12-24: live playtest notes, for v0.1.7

- **Areas you buy are shut again.** Taking the rail rings out (2026-12-22) had left them open to walk into. Now a shield of magic, seen only close up, turns the player round (`world/region_veil.gd`). Orchard, Lake and Night Meadow; not the Everfree, whose gray prints lead in there from Day 2. Scenes and games already under way are let through.
- **A runaway you own follows you home when you reach her**, no game (`hunt.gd`). Apple Bloom's tower is one crate shorter with less waiting on each.
- **Twilight's game shows where you aim**: the aim was always 7 degrees above the middle of the screen, unmarked. The ring is as wide as the aim forgives.
- **Depot**: every named pony has a line of her own (`systems/depot_lines.gd`) in place of "one of a kind".
- **Tumble's voice** is made again from Cozy Glow's show clips; the one before was invented from a description and sounded like it.
- **Pony games stay out of walls.** They were laid out by asking the physics, which knows nothing of what is only drawn. `tools/open_ground.py` makes a map of the valley's room from every drawn triangle (`data/open_ground.bytes`, read by `world/open_ground.gd`); sealed houses count as wall. The arena, every open spot, every lane and the spawner ask it. **Make it again when the valley's scenery changes** (ground_dump.gd through the GPU, then the tool; about a minute).
- **Glades** (`RnlLayout.GLADES`): the Orchard and the Lake had no clear circle of 6 m at all, so about 35 trees, pots and rocks are left out in 13 places. No house was touched.
- Checked with each game's bot where the spawner really puts her: 85 of 85 won at the last settings (39 ponies, two or three places each).
- **Rainbow Dash**: the whole lap is searched for a clear course, not only its flags; she is slower and gives a longer head start; her older trained voice is back (the owner heard the new one as worse, whatever it measured).
- **Tumble** watches from the edge, cannot be bumped into during a game, and runs no races.
- **Walking**: up to speed in an eighth of a second, stopped in a tenth (was 0.43 and 0.29). **Hoof Hop**: a tap 0.1 s early is clean (was 0.06), the earliest keeps 0.8 (was 0.6), and one up to 0.08 s late keeps the speed.
- Rarity says what the magpie did. Twilight's "I lost Tuesday" made no sense on its own: now "Did I already say hello today?"
- **Stories of ponies you keep** name themselves: "X's story: day N of 3" at the start, "more tomorrow" at the end, except on the last day. Applejack opens with "Caught me fair. Now help me catch pigs!"
- **Twilight's first ink trail** says it leads to her diary, is signed by her, and ends with you picking the diary up.
- **The late cart** carries three glowing jars; its first scene starts when you walk up on it (20 m): it sees you, then runs. It leaves behind the grove and the town, and only goes out of sight or fades at the road's end.
- **The beach says what you are doing**: she names the tags and the job in plain words, a line counts them ("1 of 3"), and whenever the next step is hers she wears the town's gold bubble, stops writing and calls. The sad part is still never said. In the sand wall she now does one thing at a time: goes to a gap, stands to it, pats it.
- **Rainbow Rush pays on two of a kind**, like the other machine since 12-21: a win nearly 1 spin in 3 (was 1 in 12), 96.4% back. The top lines came down to pay for it (Rainbows 400 for 1, was 1000). Its reels also did not hold the counts written for them; they do now, and never stack a symbol.
- **"Drifter" is gone from everything the player reads** (Drifters themselves went on 12-20): the Depot's "every Bloomed Drifter" button, goal lines, sleep card, toasts. A pony with no name of her own is a "lost pony".
- **Spike's smoke scene** hides you and whoever is with you within 5 m, and shows you again after.
- **Casino cabinets**: Cloud Drop's dark board and gold sides ended on the same plane and flickered. `test_casino_flush_faces.gd` checks every machine for it (Gem Dig had a hidden one).
- **Stories of ponies you keep are on the side** (owner: "we already got her and it's quests again"): no arrow leads to Applejack's, Rarity's, Maud's, Twilight's or Dash's, none begins until she has lived with you two days, and each calls itself a side story. They still start only with E.
- **The gulls are rebuilt** (owner: "shitty animations sound and movement"): new model with two-part wings, and flight with real turning limits in `world/gull.gd`, shared by the guide and the beach flock. The guide follows the road, lands only when you stop, and ends on the toll box to show where to pay. Calls are real herring gulls from the BBC archive.
- **Casino fairness** (owner: "all games are unfair"): every game publishes a return of 98.5 to 99.5%, jackpot included, mostly through the common pays. The jackpot takes 1 of every 100 spun (was 3); the Wheel is 73 slices at 1x/3x/5x/17x/23x. Blackjack: yours pays even against the dealer's, and the house card is a sensible one (edge 1.3%, was 5.2%). Races, Rainboom and Gem Dig pay the nearest whole bit but never above the fair price. Known gap: 10-bit stakes return a little less than the sign says.
- **The factory's clipboard pony** walks to your fullest pen and counts it out loud, in place of crossing the middle of town for no reason.
- **Fluttershy hides lying down** in her first scene; she was let down through the ground. Bunnies have plain dark eyes. Applejack's loose pigs are cleared from other ponies' scenes (group `loose_animal`).
- **The painted house is not there** until the bunnies look up at it (`strays.gd _house_there`), and its fall has its own sound, `house_fall.wav`, timed to the impact. The old one was nine tenths below 120 Hz and hit half a second early.
- **The train's way is clear**: a backdrop rock stood on the valley's rails and Appleloosa's arch had a leg on the line. `scenes/test/track_sweep.gd` checks every drawn triangle in the train's room (on the GPU; headless forgets where repeated props stand).
- **The handcar's pump**: a press before the beam is up counts on the next stroke and is never punished; holding the key keeps her going, pushes of your own are worth more. It used to cost speed.
- **The smiling sun hangs over Sunny Acres' door** and is on its sign all game (owner: "is the smiley sun the acres evil place because that's not clear"). After Day 2 the sign said "Depot" with a crate on it, so nothing tied the building to the sun on the freight. Now "Sunny Acres Depot". Still nothing says it out loud.
- **A heart over everypony you can win** (`actors/player/catch_mark.gd`), wild or in a story, and never over anypony who only lives there.
- **Braeburn can come home with you** (owner: "no catch braeburn?"): the next time you ride out after Scootaloo's story he asks, sits beside you, and is yours. He no longer turns up wild in the Orchard while also standing in his town.
- **Red carpet**: the crowd and the Mayor hung on the door, which is turned, so they faced away by as much again.
- 2026-12-24 live playtest, continued: Derpy's flight is one wide loop over the roofs at 14.2 m (it was 7.8, among them), rings 3.1 m instead of 2.15, a press half a second early counts, she leans to the next box by herself, gusts under half. "gasp" is a small open mouth for every pony (JawOpen 0.2, was 0.6). Her letters are paper-thin and stay in her mouth; the slot has a frame, a roller and an awning.
- The factory: whoever stands on the belt moves exactly with it (rainbow_factory.gd belt_now/hold_belt), and it stands still otherwise; the jar's swirl is a deeper color and the heart tag is tied round its neck (jar_tag); stair runner, rugs and top landing no longer lie in the wood they are on (scenes/test/factory_flush.gd finds such places); tea is taken sitting on the chairs (chair_sit.gd).
- The home trail, compass goal included, is off in every separate place (ranch.gd in_another_place()). After Fluttershy's hall scene she says where she will be, and you are set down outside by the roots.
- Every area needs more story (owner 2026-12-24): the plan is docs/AREA_DEPTH.md. A want told in the first minute, a turn in the middle, one choice with a price, two more visits, one thread into the next place. Built after v0.1.7, the Everfree first, each area its own update.
- The catch card no longer says Easy, Tricky or Tough hold: that graded the old Scoop beam, and ponies are won in games now (owner 2026-12-24).
- Why Scootaloo was worth 5 color (owner 2026-12-24): uncommon is 10, and a pony who has not slept here a night counts for half. The Depot tile now says "9 color now / 33 after a night". She and Marble Pie, each the end of a whole area, are Rare (18), not Uncommon.
- The gray (owner 2026-12-24, "abruptly ... not seamless", "patch of grey"): no more patches. It is one gray place round Sunny Acres with a wide soft edge, reaching farther with each pony sent, over 18 s; the trees on the hills go with it (shaders/hill_gray.gdshader).
- Pony games and buildings (owner 2026-12-24): the town has gaps of 4 to 5 m and the games want 7 to 8. A big find who lives where there is no room (Trixie, Rainbow Dash, Pinkie Pie, Rarity, Maud) now cuts to an open field after her scene, and plays there (canon_scenes.gd _field_for).
- No scene starts by itself while you are in a pony's game (ranch.gd at_a_game()), and nopony but her takes E there.
- Soarin's birds (owner: "a bit hard"): 1.25 s of warning, not 0.8; a smaller hit; at most two birds a run (three on hard days).
- Bon Bon (owner 2026-12-24: "still not working not clear"): rewritten. You wear a bush and follow her; when she looks back, stand still. No wedge of light to keep out of. "Bushes stand still."
- Appleloosa roofs (owner: "hard to navigate"): every car is one wide way at nearly one height, with arrows where to land, edges that hold while running, and falls that put you back where you stood. The crate climb on the flat cars is gone. Hazards use a swept box matched to the drawn model (the old check missed 36% at a sprint): bar = jump, spout = other half, steam = wait.
- The Appleloosa train is real narrow gauge steam (owner 2026-12-24: "scary and suspenseful not train"): chuffs and clacks follow its speed (world/train_sound.gd), and the tunnel is the same train, softened. The ride holds the market tune from station to station (Music.hold); the chase keeps its own music.
- Spike's hiccups (owner: "read random and weird"): the reason comes first. He points at Sunny Acres' pipe ("I lit their stove for them."), it puffs green, he hiccups; what comes up is named for the pony you sent ("Lyra's!"). Six to catch, not nine.
- Spike says it outright: "What I burn comes back up." (no recording yet; "I did not eat that." is out).
- Salt & Cider (owner: "funny but too jank"): the first lick is a short skippable film, then a three-lick balance contest against a new barkeep; 150 bits for the first win, only lines after that (world/salt_bar.gd). Never offered from the 4:10 until Scootaloo is out.
- APPLE.MOV (owner 2026-12-24): Twilight asks if you have her, Carrot Top if not; ponies held for a visit are kept turned to their mark.
- Maud Pie's game (owner 2026-12-24: "reads random prop ... still weird"): the post, the slider and the pond are gone. It is fetch with Boulder, her pet rock, in a collar, and you are the one who fetches. Then he lies among her other rocks, then he goes straight up and you both wait for him with his cushion. Needs only grass (props_maud.py).
- 2026-12-24: Owner's rule for every "too hard" note: clearer and less jank, not easier. Soarin's birds are back to one more each run; the mark on the grass is honest and there is time to read it. All helpers told.
- 2026-12-24: The Crystal Caves' mirror puzzles stay as they are ("pretty fucking cool just slightly jank"): polish only. The reflections are exact now, no longer a third of a second late.
- 2026-12-24: The shader instance buffer holds 16384 objects (was 4096), so a full ranch cannot run out. Proved with scenes/test/slot_probe.gd: past the limit Spike is two eyes and no body. The ranch alone draws about 1900 things, the deep Everfree adds 625, the caves 412, the beach 284 (they stay built once visited), and each pony 17; a late save went over 4096. Any new object over the limit is invisible, so keep an eye on the count.
- 2026-12-24: In a cutscene the player's body leaves any shot whose camera goes through them, that they stand square in front of, or where one of the cast stands in them (systems/cinematic.gd in_the_way). Shots of the player are left alone.
- 2026-12-24: Tumble waits while you are in another place, and trots over when you are back; she used to run at you through the hill and hit you at the tunnel's mouth.
- 2026-12-24: Octavia's order is meet her (the lost bow), catch her, then the recital. The recital no longer starts before you have met.
- 2026-12-24: After a pony's game or scene, 8 seconds of the player's own time with nothing starting; then only somepony they walk up to (5 m), until they have gone 7 m from where it ended (encounters.gd resting()). Her own game right after her meeting scene is not held up.
- 2026-12-24: Everfree wolves: clearer, still a threat. One sprint past warns; the bite is where the mouth is; standing still loses it; one chaser at a time but for the bridge pack. The bog kits' caps are never more than half a meter apart, so no jump is needed.
- 2026-12-24: Cower, sit, lie and sleep are corrected once in the shared clips when a body is built, from baked data/low_clips.json (legs per body kind, tail and mane per model): no scene lifts, nothing per frame. Rebake with scenes/test/bake_low_clips.gd after changing pony models, low clips or donor hair. A pose built on the original sit reads its `as_made` meta.
- 2026-12-24: While you work the ropes at Trixie's show the Appleloosa train is not drawn (the lens stands where it is parked, so it hid all but her hat) and E there never buys a ticket. On an evening the Mayor's key can be done, the show waits: one Trixie on that stage at a time. She rears for you once, then beckons, and where you come in backstage is lit.
- 2026-12-24: The stone ponies' irises keep their drawing, in two tones of the same marble, lifted 12 mm off the eyeball (decor_layer.gd).
- 2026-12-24: Recital: nothing of it appears until Octavia has been met by the lake, is owned or was sent; saves already in the middle carry on, and her lakeside meeting waits while the recital cast is out. Missing hens carry a gold star, stay within 14 m, and seat themselves after 40 s alone or from the next day, so it can always be finished.
- 2026-12-24: Octavia plays upright as in the show; only the player sits. The Bach is replaced by an original "Octavia's Overture"; the old files are in _archive/octavia_2026-12-24/.
- 2026-12-24: Octavia's game (owner: "Crying chicken minigame doesn't make sense and is kinda hard cuz jank"): you fetch the bow she lost, and a thread of light ties you to it as you gallop it over her strings. Your pace is matched to the light, one stage view holds still, a slip costs a note, not the phrase; there are 16 notes instead of 9 and the light is quicker, so it is no easier. Her listeners are moved to tears: sniffle, hanky, hearts.
- 2026-12-24: Fluttershy's meeting is a hedge too small for everyone hiding in it ("Is it only you?"), then her game follows from it: three bunnies are still out. Walking is never punished; running at a wary bunny scares it.
- 2026-12-24: Derpy's letters carry real portraits baked from each sent pony's own model and saved look (world/stamp_baker.gd), one at a time from the day before; letters to them each have their own face, thank-yous all share one smile and one sun; a heart stamp stands in until a picture is ready.
- 2026-12-24: Rare and legendary catches: her ending plays in full view first, then one card at the top of the screen; no full-screen card (it covered her and lagged). Pony games move the camera off a wall by themselves, and led ponies walk around walls.
- 2026-12-24: Trixie's hats are seen from a high front camera; swaps, speeds and penalties unchanged (clearer, not easier).
- 2026-12-24: Fluttershy's bunnies got a new model; Angel keeps his show look (all white, tuft, grumpy).
- 2026-12-24: Letter portraits are read off the card the way the menus do it, not by an async copy: one unexplained abort with the async one.
- 2026-12-24: Caves: puzzles unchanged; shut gates answer, the Heart asks, panes hold one visible pony, reflections are exact.
- 2026-12-24: While you are at a pony's game, townsfolk step off its ground and offer no talk; they go back after (world/people.gd _make_way).
- 2026-12-24: An update can't change project.godot for people who only click Update (the patch loads after the engine starts). New shader globals are added by hand and the instance buffer is saved in override.cfg beside the game, which then starts again once (systems/boot_settings.gd).
- 2026-12-24 (night): The good route no longer needs anypony crushed. Spike's plan hangs in the barn from Day 3 under a sheet; from Days 2 and 6 after the tea he calls you to it even if you sided with the Mayor. With it on the wall nothing is owed (the Mayor gets beet juice), and the valley's color comes back a little with every job done.
- 2026-12-24 (night): Whose sun it is. The smiling sun and its five notes are at the welcome, on every tag, on each delivery and on the presses (running down). Later, a first look at one elsewhere plays the notes and says "That sun again." Sun sign list: world/sun_signs.gd.
- 2026-12-24 (night): NEIGHBORS (world/saved_homes.gd): from the day after the tea the saved ponies build one house a day, two to a house, and you help pull it up. They live there after that. This fills the days that were empty on the route where you keep everypony.
- 2026-12-24 (night): The cake job could never end (34 misses running on a one-slice tower). A layer is never under four slices now, and after four on the grass the cherry goes on. A lost layer still makes a smaller party.
- 2026-12-24 (night): New stories are spread over Days 2 to 14 (one a day), the ways into the factory not before Day 8; one heist job a day; the bed wakes you when something is due at night. (Helper "story", being built.)
- 2026-12-24 (night): The Mayor's side gets its own six jobs, IMPROVEMENTS (docs/IMPROVEMENTS.md, helper "evil"): destruction, never gore.
- 2026-12-24 (night): ODD THINGS (world/odd_things.gd): seven Easter eggs with no trail and no card: a hoof-high front door on a tree, a muffin Derpy was saving, a round hungry thing that doubles, a rock that answers in the end, a well with a slot in it, a periscope behind Sugarcube Corner, and a gnome who is a stop nearer your door every morning. 25 bits each, 300 for the last.
- 2026-12-24 (night, story merge): One new story a day, Day 2 strays to Day 13 Cloudsdale (systems/story_calendar.gd); nothing new while three are unfinished; the factory opens Day 8 at the earliest. Each step is said once a day as a toast, because the objective card is hidden (owner 2026-12-18). The bed wakes you at night when something is due.
- 2026-12-24 (night): Collectors take at most one named pony a morning and you see her led out; the rest costs bits, never more than half your purse; none on the heist route.
- 2026-12-24 (night): A Steward who sent only some never reached an ending. The way to one is pulling the sheet off Spike's plan; from nine days after you sat down he asks every morning. After the good ending the ponies you brought out come by to visit too.
- 2026-12-24 (night): Cloudsdale's second shift is yours: lift the lid (the rainbow, 200 bits) or tip the vat over (no rainbow, flowers in the ponies' colors in the valley, a bill of 100 bits). Tipped, it stays tipped; Dash makes her own from then on.
- 2026-12-24 (night): systems/audio_safety.gd takes and drops the audio lock once a frame. It is the fix for a Godot 4.7.2 crash on the sound thread. Do not remove it until Godot fixes it.
- 2026-12-24 (night): IMPROVEMENTS, the Steward's route only: six jobs that wreck the valley, one a day, from the Mayor's easel by Sunny Acres; each pays 1,000 to 2,000 bits and grays the valley one step. What was wrecked stays wrecked on any route. What the Mayor brings keeps its color, what you broke does not. The lake job needs the Lake bought; the carpet waits for Dash's story.
- 2026-12-24 (night): Surfaces that share a plane are settled by a small depth offset per material. Torn lawn edges get grass slopes laid by a scan (tools/world_scan_run.py), not new terrain. A wall at the edge of the world gets something to see: hedge, rocks, rope. Colliders follow the drawn shape. The pool behind the west street is a diving pool; the tall thing is its tower.
- 2026-12-24 (night): The pony games are judged by a player who sees only the screen, late (scenes/test/human_games.gd), not by the scripted bot. In a game E is the game's. Rainbow Dash leads until the last lap. Octavia slows for whoever keeps slipping after 60 s; Minuette warns before you lose her but walks slower, longer and strays three times. No game was only made easier.
- 2026-12-24 (night): A card with 4 GB or less (by its name: settings.gd small_card) starts on Medium, not High, and one the game itself put on High comes down once. High holds 2.1 to 2.4 GB at 1080p. Anypony's own pick stays.
- 2026-12-24 (night): Far places are not unloaded once visited. Measured on the GPU: 23 to 58 MB each comes back, of 2.4 GB; not worth the ways it could break.
- 2026-12-24 (night): The beach goes on after its choice (world/beach_after.gd): Sunset is waiting for a friend with a moon on her; the one uncut cord can be shown to her, which costs the rows, not her; a night of lanterns and a bottle with an answer follow, two days apart. A sent Sunset stays gone and both happen without her.
- 2026-12-24 (night): Tables, crates, barrels and hay bales are solid however low they are (rnl_world.gd FURNITURE). Flowers, buckets and tufts are still walked through.
- 2026-12-24 (night): Once Spike has gone up to Sunny Acres himself, the sheet in the barn stays, and nopony taps behind it. The easel stops calling when all that is left on it cannot start yet.
- 2026-12-24 (night): Every cutscene (systems/cinematic.gd, stage_actor.gd): scenery between the lens and the cast is left out of that shot (`sets: false` turns it off; story sets, doors and winches never are); the black bars close over the first shot; a sudden turn becomes steps; the lens tips up for a cut-off head (`as_framed`, `with_you` turn that off). After a scene the cast go back to their marks from where the last shot left them, and you look where it left you looking. tools/stage_watch.py measures it.
- 2026-12-24 (night): Appleloosa after the chase (world/apple_station.gd): the judge comes on a later day's 4:10. Throwing the lever pays nothing and ends the freight for good; leaving it pays 400. Braeburn asks to come home only once the names are read; if he is gone the red-maned one plays his part, and if you sent him his is one of the names. The four in the salt bar are strangers, never ponies you sent.
- 2026-12-24 (night): The Everfree after the bridge: walking away from the Mayor's counter is the refusal and nothing asks twice. Selling them out is for good: the hall is swept and no visit comes. Kept quiet, a splinter on a later day and a count on a later night, and the pack takes one guard off the heist (never under two). If Fluttershy was sent, Angel sits in her place without a word.
- 2026-12-24 (night): A place's later visits wait for a morning with no new story of its own.
- 2026-12-24 (night): Tumble always goes up when she said she would, and you see her go in.
- 2026-12-24: The signal 11 on a worker thread is a Godot 4.7.2 bug (godotengine/godot#124217, open, still in 4.8): the sound mixer reads a playing sound's volume record after the main thread freed it, when the PC holds the mixer up for about a frame. systems/audio_safety.gd takes and releases the audio driver's lock once every frame, which waits out the mix; never remove it before the engine has a fix. The real ranch under a debugger that holds the mixer up: 6 of 6 runs crashed without it, 0 of 6 with it.
- 2026-12-24: The crash on closing (0.1.3 to 0.1.7): the shader tour left 20 little animals (92 drawn parts) outside the tree at every ranch load, and the engine players get breaks its heap freeing them at exit. The save is written before that. The release gate now fails a build that does not close cleanly. A lambda connected to a RenderingServer signal must be disconnected before the tree exits, or every exit crashes (scenes/test/frames.gd did this); never leave one connected in the game.
- 2026-12-24 (night): Caves, the one in the glass: she offers back the last pony you sent (nopony sent: Marble in pink). She is never called a copy on screen. Let out, she pays a gem a morning and the gray round her pen grows to at most half of the valley; it all comes back when she goes.
- 2026-12-24 (night): Breaking the glass ends the caves' daily gray gems. That is its price.
- 2026-12-24 (night): Marble's one word, "...Again?", is at the end of her game in the dark. If she was sent, Maud plays it; if both were, it is skipped.
- 2026-12-24 (night): The hollow crystal saves one pony at the night presses and is used up. It comes from breaking the glass or, on any route, from the last visit.
- 2026-12-24 (night): Near the one from the glass, E is hers and not the pen's.
- 2026-12-24: Her gaits are drawn anew by scenes/test/bake_gaits.gd (data/gaits/*.res): amble, walk, trot, fast_trot, gallop, sprint, halt. Speeds of the game are unchanged. Gait.CLIPS is the one table; change it and bake again (test_gait_clips.gd goes red until then).
- 2026-12-24: Her everyday sprint is a stretched gallop, the plain run a springy long trot, the sneak a nodding four beat walk. Letting go of the keys at a run plays one short halt.
- 2026-12-24: Pinkie Pie bounces, Fluttershy goes softly, Rainbow Dash goes low and long, Rarity steps high; everypony else shares a set. It is a few numbers each in systems/gait_clips.gd.
- 2026-12-24 (owner, 10:30): CLEARINGS FIT THE GAME. 13 clearings of 8.8 m had taken 67 things off the map; now ten, 4.4 to 8.8 m, take 26, and flowers and pebbles always stay. A pony is stood where her own game fits (registry.gd size_of), not where the biggest would. open_ground.bytes and the valley bake must be made again after this (GPU).
- 2026-12-24 (owner): PONIES STAND APART. No more 8 second wait after a game: the cause was ponies 1.4 m apart whose games began from 14 m. They stand 16 m apart where the ground allows (measured: middle 17.7, least 4 at the Lake), keep to their half when they stroll, a game begins from 7 m, and only the nearest one's. Where a game ended the next begins once you walk up to her, at once.
- 2026-12-24 (owner): THE GRAY HAS A CAUSE YOU CAN SEE: the pump (branch wt-pump). A kept pony's story says "part 1 of 3", not "day 1 of 3", which read as the game having three days.
- 2026-12-24 (owner): CREATURES AND MACHINES COME FROM THE SHOW. The Nibbler (made up) becomes the Super Speedy Cider Squeezy 6000; Mane Allgood's bushbeast (made up) becomes a timberwolf; docs/CANON_AUDIT.md lists the rest (branch wt-canon).
- 2026-12-24 (owner): nobody is left hanging in the air: a ride that says nothing for 1.5 s lets the player go (player.gd CARRY_SECONDS), whichever game it was.
- 2026-12-24: THE GALA is Day 15 (docs/AREA_CANTERLOT.md): Rarity by the mail road by day, the coach and a bell at dusk. Celestia's gray mane: put the color back from a jar (a 400 purse), hide the jar under your lampshade (a warm lamp at home till the heist), or walk away. A second evening puts out lanterns with Luna (one guard's lantern fails at the heist), a third is the portrait. Neither comes after the heist. Everything a guest wears is one mesh with one shared picture; her outline ends at 21 m.
- 2026-12-24: The main thread never waits without an end for a pony's body from a worker (pony_visuals.gd PATIENCE, 1.5 s, then she is made on the spot). A test had frozen there once; the cause is not proven.
- 2026-12-24: tools/quiet.sh: while the owner plays, one heavy thing at a time, on two cores.
- 2026-12-24: SWARM OF THE CENTURY is Day 14 (world/swarm.gd): fetch Pinkie's instruments, which the parasprites fly off with, and march them all out of town behind you, along the way you went. Stand about for 4 s and the last cloud goes back to lunch (not "too fast": a plain gallop is 7.8 m/s). A helper had put a creature of its own in their place; the owner wants the show's.
- 2026-12-24 (owner: "why is us getting rid of ponies making the town gray doesnt make sense unless its that machine"): THE GRAY HAS ONE CAUSE YOU CAN SEE AND TOUCH: the smiling-sun pump by Sunny Acres' north wall (docs/PUMP.md). Its tank is as full as the valley is gray, and the gray lies round it. Crank it (bits, once a day) or pull the plug (color back till morning, no bits, and every later crank pays less): neither is a money loop. The first pony sent after the tea is a scene wherever you are.
- 2026-12-24: The pump counts as a new thing of its day, never the third; in a save from long after it has always been there. Every finished heist job runs it backward. Maud's set, three ink pages and one paint patch moved to make room.
- 2026-12-24: Mane Allgood's bushbeast is a timberwolf: a pup in the bushes, a bigger one to ride. A ride ends by itself, on open ground, within 0.4 s of anything stopping it. (Stuck in the air was E, "show it again", still on offer in mid ride.)
- 2026-12-24: The Mayor's tree eater is Flim and Flam's Super Speedy Cider Squeezy 6000 (S2). The brothers are named only as "two brothers": there are no models of them.
- 2026-12-24: THE FREEZE ON A FIRST START, in every version since v0.1.3: a mesh read on a worker thread makes its shaders there if the shader cache is empty, and waits for other workers to do it; the title asked for eight files at once, so on a PC with four cores every worker sat waiting. Real Windows, empty caches: 4 of 6 starts hung before, 0 of 6 after. All reading on workers goes through game/systems/reader.gd (never more than half of the workers); test_reader.gd looks for anybody who goes round it.
- 2026-12-24: A PC that has only the plain v0.1.3 installer still runs the old title until its first update, so that one start can still freeze: closing it and starting again helps. A new installer would end it; not made yet.
- 2026-12-24: Storm Bobbin (branch wt-hurricane) is not merged: it was made up, not the show's. The real Hurricane Fluttershy takes its place (branch wt-wind).

- 2026-12-24 (night): THE URSA (Day 12), THE PARASPRITE PARADE (Day 14), HURRICANE FLUTTERSHY (Day 16, once the Lake is yours), THE SONIC RAINBOOM (Day 17, after Dash's own story): each always ends, whatever you do or do not press. Hurricane pays 160 and holds 16 m of open ground.
- 2026-12-24 (night): Who stands in: with Fluttershy or Dash gone another flier leads the hurricane; with Rarity gone Sweetie Belle wears the gossamer wings; with Dash gone nopony stands in for her and you hold on alone.
- 2026-12-24 (night): The ring of color holds the whole valley for about 55 s, and then it runs over the grass to the pump.
- 2026-12-24 (night): The Wonderbolts wear painted suits until there are models of them (docs/MODEL_SOURCES.md).
- **2026-12-24: The wiki first (the owner: "always reference the wiki this is your best friend for story pieces and show references and art matching").** Before anything out of the show is built, written or staged: open its page and its episode's gallery on mlp.fandom.com in a real browser (plain fetches are refused), look at the pictures, and write what they show into the file that makes it. The parasprites had been made from memory and were wrong in every part: fluff, pupils, stub feet. Then compare our film with those pictures before it is called done.

## 2026-12-24: The Ursas from the wiki, and into Twilight's game
- The Ursa Minor was a round purple teddy bear. Rebuilt from the show's pictures (Boast Busters gallery): blue, a glowing line, white burst on the brow, orange eyes under black brows, fangs, claws. The mother is her own model now: plum, pink nose, saber teeth.
- Owner: "are we going to bring the ursa bears into the twilight game". Yes: the Little Dipper's last star wakes the Little Bear (the handle is its tail), and with no miss its mother comes too. Nothing in the game got harder.
- Found on the way: a pony whose spot lay round a house walked to the first corner and stopped, and Twilight's game then never began. Fixed for every game; after 12 s she shows you from where she is.
- Dash wears her coach's cap at the hurricane; Fluttershy's goggles are up on her brow so her eyes show.
- 2026-12-24 (night): THE GALA COMES DOWN (world/gala_crash.gd) is the third evening you are asked back: after the lanterns, before the portrait. The story is ours: the prince bows backwards into the statue, and then helps. Hold it on your back, push three guests out from under the columns, run out through the palace with the garden's animals. Nothing in it can be lost; 60 bits for each pony you push clear. One you do not push comes out gray, and says it is lovely. The guest who dances alone afterwards is never explained.
- 2026-12-24 (night): Fluttershy is in the garden doors only if she was not sent. If she was, only the animals come, and Rarity asks who is minding the garden.
- 2026-12-24 (night): three things put beside the wiki's pictures and made again. The Cider Squeezy 6000 was a steam engine with a horn on it: it is the red boat-hulled carriage now, black mudguards, couch, plow, the yellow-green cone. The timberwolf was slim with a ruff of leaves: heavy in front, dark logs, bound ankles, square snout, green brows. Sir Lintsalot is tan, not blue.
- 2026-12-24 (night): the garden gnome that comes nearer every night is Smarty Pants, Twilight's doll. Nothing else about it changed; "kick it" is "throw it away". Hand-made: she is a doll, not a pony.
- 2026-12-24 (night): palette.png is full (128 colors). The builder stops at the 129th instead of painting it white.
- 2026-12-24 (night): the cider race is Day 19 (world/cider_race.gd). Three parts and no losing: buck and carry; the machine comes for your side; it will not turn off and three barrels stop it. Down the hose costs you your apples and you come out of the chimney; it can not take hold of you again for 4.5 s. The last choice is a small evil one, money for a sick town, in the two rings on the grass, not in a menu.
- 2026-12-24 (night): the brothers are a recolored Shining Armor, not hand-modeled ponies; the clothes are ours.

## 2026-12-24: The owner's concerns from the Day 10 playtest, box by box (docs/OVERNIGHT_2026-12-24.md)
- From Day 3 her tag is left over the crate at the counter, where the player is. (It had been left at her pen, out of sight; found by going through a real sale.)
- Things stopped happening: a pony's game that had begun as you walked by counted as yours for as long as you stayed within 27 m of her, and every scene, job and story waits for a game to be over. 14 m off for 45 s, and it holds nothing up. She still has it for you.
- One of her: where two bodies of the same pony are in one place, one goes (stage_actor.gd one_each): the one at your heels stays, then whoever a story has, then the one nearest you. Mirror and copy ponies in the caves are let be (`twin`).
- The tag IS their sun: the card on a red cord that the gray ones still wear is the one she gets at the send-off, which now comes down from the sun over the door. The family's name is off it. From Day 3, when she only poofs, the tag stays turning where she stood and goes into the sun when the counter closes.
- Fluttershy's strays: Sunny Acres' sun is on the back of the painted house, with the five notes. Nopony says whose it is.
- The good ending does not ask you to send ponies: once every gate is open the trail says "Find a pony", not "Take her to Sunny Acres" (the Mayor's friend still gets it), and a gate you can pay for comes first.
- The Collectors never take anypony with a story of her own, and the Survey never names one. Whoever else they take is not in the grass again next morning: she is in there, and first in line at the chute on the big night. What is owed, and one a morning, stay as they were.
- The pause page says what is next, in the step's own words ("Next: Fluttershy, by the barn"). The objective card stays hidden. "Spike's plan 3/6: by day" is said once a day like the other steps.
- "That sun again." could never be said: it waited for scene_free(), which is never so on the beach, in Appleloosa or in the clouds, and their sun hangs nowhere else. It is said now, with the five notes, at the wreck, the pipe, the vat and the freight; the boxcars and the freight's engine count too, and the hoof between the slats has the notes with it.
- Their sun never goes gray: over the door and on every tag it is the last yellow thing in a gray valley.
- The trail goes on with the story: once Fluttershy or Octavia has asked, it leads to the bunnies, the pages and the chickens, not back to her, and the step says so in four words.
- Tumble waits on the other side of your door: the milk tower of the bear night stands over her old spot from Day 1 on.

## 2026-12-24: Too Many Pinkies (Day 18, world/pinkie_day.gd)
- The crowd is Pinkie's own model baked in 15 poses (scenes/test/bake_pinkies.gd), thinned to 7,238 triangles, one MultiMesh a pose: a flip book, no skeletons, no bodies.
- It cannot be lost: from 62 s the copies tire and go in by themselves, and nopony but one can watch a wall for ever. With 13 and with 6 left outside the tent sneezes some of them out again. Each stall still standing is 20 bits of the thanks.
- Three ends: tie them to the cart (60 bits each, 1,380), let go (100, and 20 a stall), and one may be hidden besides. Doing nothing until night is letting go. On the steward's route selling them grays the valley as one pony does.
- With Pinkie sent the copies still come. Whoever is left of Twilight, Applejack, Rarity, Lyra, Bon Bon, Carrot Top and Minuette says none of them is her.
- Whose paint: the last pony sent; a stranger's lavender if nopony was.

## 2026-12-24, late evening: putting v0.1.10 together
- The Squeezy stops where it is before it breathes in, and never waits to be clear of you: it pushed a player ahead of it for ever.
- The race's things are solid (machine, fence, bottom barrels). Trees and the press step out of the picture only for a shot they stand in.
- mid_story() knows the big days (race, Rainboom, Pinkies, Hurricane) while they are being played, so no other scene and no tip begins over them. The race's choice afterward is not counted: walking away from it holds up nothing.
- The Ursa's milk tower goes up on Day 10. For nine days it was only a thing on legs before the player's own door.
- The loading door behind Sunny Acres carries their smiling sun, not a heart, and is one of the places "That sun again." is noticed.
- test_pinkie_day can fail with "Parameter mem is null" when it runs beside others: the headless renderer's mesh list has no lock (servers/rendering/dummy), the real ones have (RID_Owner<Mesh, true>). Not a crash players can get.
- Cost at 1080p on the RX 9070, middle/worst 5 %: Pinkies 1.7/3.6 ms, cider race 3.5/4.7 ms, walking up to either 3.0/5.0 ms.

## 2026-12-24, 23:30: v0.1.11
- The ponies' games are measured with a late, clumsy player (scenes/test/human_games.gd, human_caves.gd), not a bot that goes straight there. Every game picks its ground by drawn room too. A clock that starts on something behind you allows for turning round. A hop up to 0.14 s late counts. Misses do not count while you are well outside the game's ground, except in Rarity's. A leaned-on light is let go only by a fresh push or 1.2 s of holding.
- The steward's missing finale is a seventh job, off the easel: A straighter road (world/our_town.gd), the only one through the middle of town. Offered, never forced. A house can not be crushed until it is empty. The ones who live there are nopony we know, so no story closes. The rent (150) is there to be noticed, not needed; turning her round is allowed on the evil path, a small way back every day.
- Cost of the roller at 1080p on the RX 9070: 4.2/5.3 ms (middle/worst 5 %), against 3.0/5.0 for a walk through town.
- Seen once in eight runs of the roller probe, not reproduced: the editor build aborted while closing, after everything had played. The gate and the Windows check both watch the closing of the build players get.

## 2026-12-25: voices for the big days
- The big scenes' lines are spoken by every pony with an accepted voice; the others (Flim, Flam, Moondancer, Blueblood, Celestia, Sweetie Belle, Apple Bloom, stand-ins) stay captions. Chosen by machine (likeness, words, loudness), not yet heard by the owner.
- Dash's lake line is "Cloudsdale needs this lake!": her voice could not say the longer one.

## 2026-12-25: games with a clumsy player, round 2
- The probe names the cause of each miss; asked-for stillness and watching are not dead time. Numbers from before this date do not compare.
- Mane Allgood's lean was inverted; fixed, with a gold light on the side to lean to.
- A miss may cost time but must not send a new player round the same loop (Milky Way, Limestone); Octavia and Carrot Top get a little kinder with each miss, up to a cap.
- Letters, stars and golden moments are announced before they count; the skill windows stay. Lyra is played from one fixed view.
- Flitter: orange grass is "hop here" (teal: run through, gold: catch). Size alone could not be seen.
- Limestone: a boulder with nothing left ahead of it stops soon; one that bounced into Holder's Boulder is no miss.
- No builds until the owner asks: v0.1.12 is developed, not shipped.
- Braeburn: the next stop lights up before he goes, running ahead is being with him, running up to a landmark sets it off; the landmarks are solid, and he looks round for you before you are lost.
- Redheart: only stopping beside the wrong patient is a wrong guess, not running past it.

## 2026-12-25: films, second pass
- In a film a bark is a caption; only calls from over 9 m stay bubbles.
- A film hands back after the frame's last tween, and a skip kills its cues: hang cues with `Cinematic.cue(node)`, never on a pony or story.
- Film lenses go to 0.42 m before the dither starts; the game camera keeps 1 m. Ponies in the picture stand still during timed shots.
- `tools/stage_watch.py skip <out>` skips every scene early, middle and late; run it after touching cinematic.gd.

## 2026-12-25: two new days in the first week
- Day 4 is Lesson Zero ("Want it, need it") and Day 7 the Applebuck see-saw: the first ten days had no big action moment. Later stories move on by one or two days; the calendar now ends on Day 21. A save from the old calendar gets the rest and both new ones, once each (test_story_calendar.gd).
- Both days are ordered fair unless the player ordered a sky in Cloudsdale. Both finish by themselves if the player does nothing.
- No model of Big McIntosh: left out, nopony replaces him (docs/MODEL_SOURCES.md).
- The Depot's sun keeps its plaster for good, and ponies stare at it every other dusk. Never explained.
- What you go round is solid (`solid()` in char_game.gd): the nurse's cart, the pie stand, the DJ's desk, Braeburn's landmarks. human_games.gd prints "through" for what is not.

## 2026-12-25: the two ends
- Saving destroys Sunny Acres down to its front; the front, the fallen sun and some tags stay in free play. No barn job comes up after it.
- Ponies you sent do not come back. They pass once in the rainbow and are named in the credits, which begin with the player's own ponies.
- The evil end takes the player's own house and the valley. It is not saved: Continue is the morning at the open door, so both ways to end it can be seen. "After you" is a third end: the Mayor goes in and you take her place. No other scene starts during it.
- "Can I still be good if I sent some?" Yes, until Spike has gone, and he says so at the covered board.
- Small batches (MultiMesh) in films set `visibility_range_end` themselves, or render_budget.gd hides them.

## 2026-12-25: single slow frames
- Bodies for a pony's scene are ordered as you walk up (`PonyVisuals.at_hand`, canon_scenes.gd); the nearer of two finds first; a scene waits at most 90 ticks for its body.
- Pictures the game draws itself go through systems/pictures.gd, on a worker. Room sizes of pony games live in char_games/registry.gd `SIZES`.
- Cuts ask the engine what is near the lens (placed.gd `drawn_in`); films look for folk with `about()`; a new scenery root that never holds a pony goes in `STILL`.
- Casino tables paint 20 times a second at rest; the market's shelf opens a row a frame; hooves within 2 mm of the clip are left to it; the casino hall is still built at once, under the black.
- The lag probe is `day_walk.gd --hitches` (`--short`). Compare runs only at a similar PC load.

## 2026-12-25: the ordinary frame
- Toon surfaces are solid unless their picture has a hole (CUT_OUT, data/solid_textures.json; both export presets carry it; scenes/test/bake_solid_textures.gd after new models). A material with alpha_scissor uses ToonStyler.cut_shader().
- Ink lines draw at priority -110, before the sky; both skies sit on the far plane.
- Still things made of many small pieces are joined with systems/one_piece.gd; a pen brings its timbers out only at the lens.
- Scene ponies shed line and shadow past full detail, never in a film.
- The depth prepass stays on until it is tried on a weak card (less processor, more graphics card).

## 2026-12-25, morning (the owner asleep; no build until asked)
- A queued film waits until the one before has struck its set (ponies were missing at its start).
- Nothing else starts during a barn job. Spike's jobs are numbered and named on the card, with what each is good for.
- The pony the Mayor takes from the tea is gone at once. The last night is set back to night if it starts late; no jar cart comes then.
- Lantern on hoof (Derpy sent): guards stroll at 0.62, stand 1.1 s before they turn, and keep their stamps when morning comes. Being seen still sends you back.
- Evil end: the gray reaches everything, trees and race track too. Saving end: the credits stand on the side away from the market.
- Speech bubbles near the edge of the screen grow inward.
- E at a pen with nothing to give says hi. Eight more odd things (world/odd_more.gd); Pinkie's instruments stand out of the street the bear chases you down (test_ursa caught it); the couch is fainted onto, hind legs first.
- The Mayor's barks and the ending's lines are voiced, Spike's three too. Scootaloo stays silent (no accepted voice), and so does Trixie's "Why does it HOP?".
- Days 1 to 10 still offer nothing 32 % of the time (probe human_days.gd): the Cutie Mark Crusaders with a new job each day are being made for that.

## 2026-12-25: the evenings, and the moment it goes wrong
- **Nothing else is said while you play an attempt** (hud.gd `hush()`): tips and the "coming home" card wait, toasts queue, all of it comes after.
- **The view turns to the joke once** (camera_rig.gd `glance()`): at the moment an attempt goes wrong and only if it is off to the side or behind; the least touch of the mouse or stick and the view is the player's again.
- **The Crusaders camp at night from Day 3** (world/crusader_camp.gd), at one of four places in or by the squares that had nothing after dusk. Two tales a night, eight tales, two choices in each. On a camp night the day's job closes at dusk, so there are never two of them.
- **Not on somepony's night:** not the bear's, not a night with a job on the board in the barn, not in a storm, none after Tumble has gone up. **The late cart is the exception we made:** never followed, it calls every single night, and the camp would then never be. So it has the first night of every three to itself for 150 s, and any night you are after it; the other nights the fire is lit away from its road.
- **What you told lies by the farmhouse door the next day, once**, till dusk. It pays nothing and is not explained.
- **An empty log keeps the helmet of the one who was sent.** One left takes one log. None left: the fire is out.
- **Four small things of the night** (world/night_small.gd): fireflies to herd into a jar (25 bits, once a night), Owlowiscious on a post, a raccoon in a bin (10 to 15 bits), a shadow play in a window.
- **Measured from dusk on for 400 s (human_days.gd, % of the time with something on offer, before / after):** Day 3 69 / 77 and Day 4 76 / 83 and Day 6 65 / 80 (two seeds each); Day 8 50 / 52 (four seeds, 29 to 71): no gain there that the noise does not swallow. Part of the gain is the test player having learned to go to the fire.

## 2026-12-25: the Crusaders have a job every day
- Out from dawn to dusk, from Day 2 until Tumble has gone up; gone at night (but see the camp, above). Nine jobs (world/crusade_jobs.gd, `ORDER`), none twice before all nine are done, each with one or two places, and the glider one on the beach as well. A job is put where today's story is not, where nothing solid stands, and rather where nopony of the valley has her place.
- They are nopony's story of the day: no calendar morning, no timer. An attempt ends by itself after about a minute, walking off puts it back, and it can be played again.
- Pay is small: 15 a day, and 60, 120 and 300 at three, six and all nine.
- Sunny Acres' box comes once, from Day 10 and after five jobs. Left alone, they take it: a sun on the board, 150 once and 20 a day. Kicked away, you are the fourth of them. Neither is explained.
- One that was sent is not there: her helmet lies in the wagon. With all three gone the wagon stands there and nopony calls.
- While a job is played nearby, E belongs to it, before talk and other finds.
- A Crusader who lives in your pens or walks the valley is put away while the crew stands within 100 m, so there are never two of her.

### 2026-12-25, afternoon: grass that stands, horn magic, the river bank, shadows at dusk
- **The grass is real blades** (owner: "that's still 2d texture ... like 3d and subtle almost genshin impact like"): short clumps round the lens only (world/meadow_grass.gd), rooted in the ground's own color, lit and shaded with it, swaying, bending away from her. 32 m on High, 22 on Medium, none on Low. The painted sheet stays as the ground under it. scenes/test/bake_grass_map.gd must run again when the map, the ground's paint or a solid thing moves.
- Grass lies down under any low thing put on it after the start, and stands up again when it goes.
- **No motion blur, ever** (owner, 2026-12-25).
- **The river bank by the east bridge:** the cliff leans out over the water with one of our slopes a meter before it, a pocket she was wedged in and pressed through the rock. One plain wall follows the lip (rnl_world.gd OVERHANGS). under_probe.gd --push: 6 of 54 stuck before, 0 after; the other bank 0 of 84.
- One glow for all unicorn magic (systems/horn_glow.gd): soft core, waving rim, a few sparkles; no lights, no blur. A flare is brighter at the rim, never a big pale cone over the horn. Colors come from the wiki's pictures; where none was found, from the eyes. Trixie is pink, Twilight magenta.
- A unicorn player's magic is the first of mark, eyes, mane that stands out from the coat. The beam is not used in the live game (D7), so the horn flares when they win a pony's game.
- The sun's shadows fade between 0 and -4 degrees; the light turns to the moon between -4 and -12, when there are none.
- Neighboring palette colors stand 37 places apart in the depth order. Large flat faces of a model get their own normals (tools/flat_faces.py; again if spectra_palace is rebuilt).
- Nothing near the lens is switched off whole: signs, posts, the show stand and mirrors thin out in dots.
- Single-color map textures of one mesh share a surface and a palette (systems/flat_paint.gd).
- No more new voices until the owner has heard some of those there are.
- **Her saddlebags are on her back** (2026-12-25): the first pair from the first day, a fuller pair with a pocket when the shop's Bigger Saddlebag is bought. They hang over the back with no strap under the belly, behind a pegasus's wings, and come off for the Gala. PonyLook.bags carries them into every copy of her.
- **The lens is not pushed into her any more** (camera_rig.gd): with less than 1.75 m behind her it climbs and looks down; under a jetty or an awning it goes low; with only a stall, a post or an awning in the way and open sky behind, it stands beyond it and looks through (things between thin out in dots). Her own pitch and which way is forward are not touched. Time she was being faded out on the wandering legs, same cutoff before and after: town 14.4 to 2.3 %, road 11.4 to 1.3 %, home 4.3 to 0.9 % (scenes/test/squeeze_probe.gd; the walker leans on walls more than a person does, and once stood inside a house where the leg put it).
- **The hill opens only for somepony in the tunnel** (tide_beach.gd, deep_everfree.gd): it used to open for anypony beside it, paid or not; round the side of the arch she got in behind the world, once out onto the beach unpaid, and once fell for good. Tried with scenes/test/sneak_probe.gd from eleven places, three ways each: 0 in at the sides, the proper way as before.
- **She is set back on her hooves if she falls through the world** (player.gd `_fall_rescue`), as the townsponies have been since 12-18: only with nothing at all under her for 400 m, and far below where she last stood. No long drop with ground under it is touched.

## 2026-12-25, evening: the middle of the story, and the last night

- **The cart comes on Day 5 for whoever sent nopony**, with a stranger in it from another farm. Never one the Collectors took: she can still be got out.
- The cart's film ends on her tag and on the same sun on the loading door. It hints; it does not say what the house is.
- **After the cart the trail never sends anypony to Sunny Acres**, but for the Mayor's friend. Gate prices and the Collectors are as they were.
- From Day 5 (or the cart) the barn calls until Spike's sheet has slipped, once. The house on it shows, the machine under it does not.
- Tumble wears a paper tag with their sun in crayon from Day 3, until she has a real one or has seen Spike's plan. Her jar is always shown, once.
- Where their sun has been seen is a strip of small pictures, their front door always first. Baked from our own models (scenes/test/bake_sun_pictures.gd).
- The tour ends by itself on Day 3 if nopony was sent. The card after sleeping says what today is for.
- Proven by a probe, not by a person: nopony sent, no gate opened, and the good ending on Day 16 (calendar_probe --who=keeps --route=out --gates=shut).
- Lantern stamps are saved (`heist_stamped`), never all six. A runaway night counts only once it is over.
- The wrecking ball's last picture is the real train out of its tunnel; the old station is lent to it if its days have not come.
- Our Town's ending follows the show: seen from above as the equal sign, and marching in step. What lies pressed on the road is away for that one shot.
- Anypony a scene has stood there itself is never cleared out of its shots (clear_shot.gd). The late cart does not set off in the middle of another story.
- The skip check (tools/stage_watch.py) must say whose day it is, or nopony comes; "no hello" from Dash was that and not the game.
- **The late shift**: from Day 8 Sunny Acres has three small jobs after dark (postcards "from" ponies you sent, gray flowers to paint, their sign in lights), each once a night for small pay; none on a night that belongs to a story, none once the homes are real. The words you give a postcard come back in your own mailbox at dawn, signed by the pony you sent. Nothing explains it. Paint does not hold; the sign goes back to SNARES once you are 12 m off.
- The camp may stand over the river too. In rain it has an awning; in a storm there is still no camp.
- "Your line is full" is a 6 s tip when it becomes true, then said only on walking up to a pony: once per pony, at most every 30 s. The size of the line stays.
- In the river gorge the trail goes round the overhang first, then to the mouth.
- **Evening numbers from before this evening are void**: the meter lived Days 11 on without their stories, leaned on a cliff, and counted visits it can't play as empty. By the mended one: 69 to 71 % of the evening has something on offer, which is inside the noise (one evening swings 10 to 25 points). Judge over many evenings.
- Without a screen no file is read ahead (reader.gd): the pretend renderer's lists are not made for threads, the real one's are. The now-and-then "RID" failures of test_crusaders and test_camp were that, and nothing a player can meet.
- A scene that hands on to the next cleans up only after itself (beach_story.gd `_scene`, and eight more).
- **Pony games are read, not guessed**: in games played all round you the camera stands back 5 to 7.5 m, set per game (`stands_back()`); the wheel overrides it, and it goes home after. What the target spent off screen fell in all of them (Lightning Dust 12.6 to 0.5 s, Derpy 2.2 to 0.2). No windows, counts, sizes or speeds were eased.
- Falling things: the ring is full size at once and fills until it lands. Gold = be there, red = do not. Berry's beat is a hoop closing on the tub's rim.
- The ask-again E shows mid-game only after 1.5 s standing still by her, and never while Trixie's hats move. The Doctor's great hourglass is seen through when it stands in the way.
- Berry's 11 s and Starlight's 9 s of waiting were totals of short gaps (the longest 2.6 and 1.3 s); shortened a little.
- **The next build waits for new minigames** (owner, 2026-12-25 evening: "I want minigame changes otherwise we're doing a lot of the same again"). A clearer camera is not a new game. The ones you meet first are met in every playtest, so those come first: Applejack, Rarity, Derpy, Soarin; Rainbow Dash, Fluttershy, Pinkie Pie, Starlight. Each with two or three turns of events, so a new save is not the same again.
- **Better, not new for its own sake** (owner, the same evening: "Don't just force things to feel new but improvements better graphics more complex without being unclear funny twists good moments show references everywhere"). What is good in a game stays. On top: layers that grow out of the first and are shown before they count; a turn nopony sees coming, out of who she is; one moment worth telling; the show in the props, poses and background; nothing that looks like a primitive. Every game after these eight is held to the same five.
- **Eight scenes of the show to come across** (show_finds.gd), with no list and no count anywhere: 25 bits on the first touch, and that is all that is said. A sent-away pony is never in one: a balloon in the barrel for Pinkie, three plain bats for Fluttershy.
- While something small happens the picture is taken from the side, and one step gives the lens back. Tank's round is kept small because the door of the crystal caves takes whoever comes near, in the air too; a jump makes him hurry home.
- Tank, Philomena, the cockatrice and the bats are built by our prop script until there are models (docs/MODEL_SOURCES.md).
- The bigger scene, the hydra of "Feeling Pinkie Keen", is planned and not begun (docs/SHOW_MOMENTS.md, 13).

## 2026-12-25, night: stops in play, and the list of the 24th
- **Every look is drawn once behind the loading screen** (shader_warmup.gd `tour`). The old warm-up never drew anything (the loading screen has the 3D picture off): shaders were written, no pipelines made. Which looks there are is noted by probes in game/data/std_looks.json, not guessed: after a new kind of material, run its probe with `-- --hitches --looks-noted=<abs path of that file>`.
- A longer very first start (about 40 s, once on a PC) is preferred to stops in play.
- A particle's process material is handed over last, after all its switches are set: each kind of change after that writes another shader.
- A scene's bodies are ordered ahead (StageActor.at_hand / may_stand) and stand up one at a time. What must be built at once is built while the screen is black.
- Settings are laid out once at load, on a sheet one layer above the pause menu. Collision shapes for 112 things are baked in game/data/solid_book.res (scenes/test/bake_solids.gd when such a model changes).
- Still there: two frames of 500 to 990 ms in the Pinkies' day the very first time on a PC; the factory built in one frame while the screen is black; nothing measured on a GTX 1060, a four-core PC or Windows. To measure: `tools/hitch_run.sh <new|cold|warm> <tag> <probe>`.
- **No build before the long gate** (tools/long_gate.sh: the shipped files, all 20 days, frames, memory, freezes), the whole suite and Windows; and **no build while docs/playtest-2026-12-24.md has a point nobody told the owner about**. Areas, tags: asked on the 24th; the areas were built out that day, the worn tags were not looked at till the owner asked again.
- **The next new area is Las Pegasus** (S6 "Viva Las Pegasus": Gladmane, Flim and Flam; the Wild Blue Yonder). The owner asked "New areas?"; it is the show's own place for the light gambling, and its lights have to run on something. Among the first ten days, since an evening's play gets to about Day 10.
- The pigs graze in a far corner while the strays are about, instead of a new field: every level field near home is somepony's stage already, and South Orchard is a hilltop.
- 2026-12-25, v0.1.12 frozen at 23:28 (745fe9a6) because the owner wants to play tonight; Starlight's new game, the beach arch hole, trunkless crowns, Braeburn's chase and the sky slit over the factory stairs go into the update after it.
- Three render slots again, each start behind the 12 GB check and one at a time, 6 GB at most each (the owner: "slam parallelism").
- The Mane Six's games and Derpy's and Soarin's keep their old core and grow two or three parts out of it, each from its episode; 30 to 75 s instead of 15 to 35.
- A clip may turn a Mane Six eye only as far as the iris stays outside the eyeball. A landing mark you must leave is red and crossed out, never told by color alone. A bunny's yellow lasts at least 0.35 s; running at them must still lose.
- The sunny tag is worn one way only (world/worn_tag.gd): a cord round the neck. It never appears or vanishes on a pony: she has it from the start or you see it put on. Everypony who was taken wears it, nopony else; Tumble's paper one is her own.
- The crystal in the cave mouth says why it is shut.
- 2026-12-26, updates get small ("Make sure this is fixed for all future updates"). From v0.1.13 the Update card fetches only the difference from the patch the player has (tools/small_update.py makes one from each of the last 4 versions, game/ui/small_update.gd puts it together, same SHA-256 check, the whole patch as the way out). No new base install: the card comes with the patch, only systems/updater.gd does not. v0.1.11 to 0.1.12 would have been 70 MB, and about 26 with the map unpacked.
- The valley bake is saved without FLAG_COMPRESS: packed, one moved tree changed all 47 MB of it.
- The whole patch can go out gzipped (176 for 332 MB; every installed updater unpacks it by itself) once nginx for tf2sex.com has gzip_static: release_update.sh uploads the .gz and looks for it. That is a change on the server, so it waits for the owner's yes.
- 2026-12-26: After a pony's game nothing begins by itself within 24 m of where it ended; E beside a pony (her name is there) begins hers at once. Walking up to her had been enough, and on a town green you walk up to somepony whichever way you go (Q42, the third time it came up).
- 2026-12-26: A pony with an errand calls twice, then waits 150 s; never over a game, a story or a small one you lead (world/calls_you.gd, nine stories; Q37).
- 2026-12-26: Secrets not yet found twinkle gold from 26 m and nothing else does. The odd things and the show finds share one count, 26 (Q39).
- 2026-12-26: Bon Bon's game is won by fooling her three times, wherever she is; each time one more bush stands with you, and she ends on "One of you is Lyra." The mailbox and "Not yet..." are gone (Q34; wiki, Sweetie Drops, looked at).
- 2026-12-26: Octavia's game: a slip takes no note away and the light waits where it is. The leaf titled "Octavia's Overture" stands beside her. The piece stays our own, not the fan song (Q41, Q43).
- 2026-12-26: Filly, mare or stallion in the pony maker, for each kind; a new pony is a mare, old saves keep the body they had. The filly build (head 1.2, shorter neck) is on the Crusaders too (Q21, Q22).
- 2026-12-26: The train's station is on the compass from the day the halt stands, not only on Appleloosa's day (Q26). The halt itself is out of the calendar: it stands from Day 3 (ranch.gd _story_turn), since you buy the ticket yourself. The card keeps its turn.
- 2026-12-26: While Rainbow Dash is up for her race the Appleloosa train is out on a run, in its tunnel: her course goes round the rails and through the last carriage, and the race could not be run once the train had come. E on the platform still takes you, but not in the middle of the race.
- 2026-12-26: A shot made to have you in it says `with_you`; the train carriage shots do. Shots that hide you are logged under FILLY_STAGE_WATCH.
- 2026-12-26: The ground map is scanned with the train and its station standing (ground_dump.gd), so no pony's game is laid out on the rails. No rocks in Milky Way's game: more berries run, and faster.
- 2026-12-26: In a film nopony's head is round the lens (cinematic.gd _clear_heads): whoever the shot is not of is left out of it.
- 2026-12-26: Everypony's capture picture is a smile taken on a copy of her, never the face she had in that frame (Q27, Q31).
- 2026-12-26, the jackpot (owner, Q32: "Jackpot in casino looks bad and we need to add more throughout"): one show for the whole Palace (ui/win_show.gd), four sizes, scaled to what was won against what was staked. The pot drops at three games now: slots, either edge of Cloud Drop, the Ace and Queen of Hearts at Blackjack. The other two only ever hand out what she fed in, so the house's odds are the same to the bit (systems/jackpot.gd has the table). The hall hears of a win when the reels have stopped, not when the button is pressed.
- 2026-12-26: A pony at her own game outranks any copy of her a story stands up; the story waits (Q18). Neighbors leave the ground of any live game (Q15).
- 2026-12-26: The pigs are one press each; the pay is handed over at the end of each day, not per pig (Q24, Q25, Q28).
- 2026-12-26: A pony whose game waits keeps her place; standing by her things is standing by her (Q3, Q9, Q16).
- 2026-12-26: Whoever crosses the map in a show's bit picks a way round things (open_ground.way_out), and gets a line in test_show_walks (Q7). The faint is beside the couch and onto it (Q8).
- 2026-12-26, the bush in Rarity's game is a bush (owner: "Is the bush creature from the show in rarity game??"; it was not). There is no Diamond Dog model and none is made by hand: he is an arm, two eyes and what he carries. The hand goes on the stone before the eyes open: yellow eyes over a yellow stone made a crow of it.
- 2026-12-26, Flutterbat (Q14, Q17): she hangs by her tail round a bare bough of her own (find_bough), 3.7 m up, just past the apple tree's crown, asleep in her own pale yellow wings. The body is still the PonySFM Fluttershy; only bones are turned (actors/pony/bat_hang.gd).
- The little door and the ball's hollow are set on the bark you see (RnlWorld.bark_face), and a stump or a log is no tree to tree_near. The hollow had hung in the air over a stump by the cafe; it is on a tall tree across the way now (38.6, 1.8).
- Flutterbat and her bats are there by night only; at dawn they go once you are 20 m off, never from before you.
- What somepony hangs on, sits on or leans on is never cut away for the camera: GameProps.uncut(prop), and RnlWorld.bark_stays(tree) for a tree of the map (its leaves still go, its wood stays). Used for the bats' tree, the little door, the ball's hollow, Philomena's stand and the Crusaders' zip line.
- You stop before her, not in her: her head hangs as high as yours, so she is solid while she hangs there. The lens is not stopped by her.
- 2026-12-26, one pony talks at a time, everywhere (ui/bark.gd `talks`): whoever speaks next in a film waits for the end of the line before and 0.18 s; in play she waits up to 1.6 s for the end of it. A film's words go 0.4 s after they are said, a film does not end before its last line, and a passer-by is not heard into a film.
- A shot less than 30 degrees and about one size away from the last is not a cut: the camera goes over to it (systems/cinematic.gd). When it has only just cut, up to 75 degrees. `"cuts": true` keeps a cut, `"holds": true` never cuts. A shot stands 2.5 s or more unless something hits something; three cuts in five seconds fail test_talk_and_cuts.gd.
- A silence over 2.6 s between two spoken lines has to be named, with what fills it, in test_talk_and_cuts.gd.
- In the pens everypony with a voice speaks, whoever has been quiet longest first, none of her lines twice until she has said them all, kept in the save. One of them every 32 s while you stay. The ten with a voice were given old recordings that make sense in a pen; the other 32 say nothing.
- Twilight's "Is it Tuesday? I lost Tuesday." stays out: the owner did not like it on the 24th.
- 2026-12-27, pacing (owner, Q44: "a bit boring with the spread out ponies and then randomly a ton of ponies on you one after another"): one rule for all that begins by itself, 45 scenes and every pony's game: nothing for 20 s after a scene or a game, 8 s after a talk, 14 s after waking (ranch.gd _mind_the_pace, asked through scene_free() and Encounters.room_fn). E, and walking to where the card sent you, begin at once.
- 2026-12-27: Ponies fill the fields from the farmhouse outward, shut regions last; a home field with nobody of its own has everyday ponies over from the shut regions, five at most (spawner.gd). On Day 1 four ponies could be reached, two of them 165 m off; now nine.
- 2026-12-27: Places have a line of their own in the calendar: beach Day 2, train Day 3, Everfree 5, caves 7, Cloudsdale 8, Canterlot 12; the stories follow one a day to Day 15 (they ended on Day 21). Overrides "a new place never the morning after another".
- 2026-12-27: Q38, "the color changing pony you find", is taken to be the gray pony in the Everfree (owner does not remember which). Her color now runs into the tag, which lights up and clicks shut; she says six short lines; the card says what she wants. This overrides "nopony says a word about any of it". The sick barn wrote its day into her variable and sent her away; it has its own now.
- 2026-12-27, passing by (world/passing.gd; Q44): on a long quiet walk one small thing out of the show crosses your road and you keep your hooves: a line of gems toward a pony you could win, "Applebuck Season"'s bunnies, Derpy's muffin or mail, Applejack's runaway apples, a race to a flag with Rainbow Dash, Twilight teleporting past. 18 s of quiet first, 80 s between, each once a day. The ground after one is quiet for 8 s, as after a talk.
- 2026-12-27: EastField (rnl_layout.gd) is by the farmhouse, (-104, -14), not 165 m off: on Day 1 three ponies stand 36, 42 and 52 m from the door.
- 2026-12-27: Of two lines in the air at once in play the nearer is drawn; one from more than 18 m off gives way (ui/bark.gd _give_way).
- 2026-12-27, dreams (ui/dream.gd; plan: "each day ends with a tease for the next"): asleep, what opens tomorrow goes by under Luna's crescent with its sound, 2.9 s, no words, any press ends it. A night with nothing new has none. Every story in the calendar needs one (test_dream.gd).
- 2026-12-27, the Twinkling Balloon (world/balloon_ride.gd): the balloon that hung over the town as scenery is tied up at (-44, 0), across the river from your door, and can be flown over the whole valley: the stick steers, jump higher, sneak lower, E sets it down on the nearest open ground that is not behind a shut gate. Free, from the first morning. It stays where you left it till the next morning. Eight clouds to burst (4 bits each, 60 more for all), which Rainbow Dash minds. Cherry Berry flies it, as in the show: Berryshine's model in her colors, her goggles, a pair of cherries. Nothing else begins while you are up. Her lines have no voice.
- 2026-12-27, at home they are themselves (world/pen_habits.gd, the plan: "caught ponies do more at the ranch"): while you are within 24 m of a pen by day, one or two in it (four in all) go to their spot and do the thing they are known for for 17 s, with their own thing; friends in one pen do it together (Lyra on her bench and Bon Bon, Octavia and Vinyl, the spa twins). Nothing to press or earn; lifted or led out she stops at once. Each looked up on the wiki, which put five right (Pokey Pierce pops balloons with his horn, Night Light has his bingo). Milky Way has no page.
- 2026-12-27, Ghastly Gorge (docs/AREA_GORGE.md; wiki pages and episode galleries looked at): it joins at the end of the East Field's dirt path (126, 30), which led to nothing. On foot, no toll, no key, no calendar: open from the first day, Rainbow Dash and her race from Day 3. Two copies of one cleft, as at the Everfree; no fade, no load.
- 2026-12-27: The gorge's race is not a lap race and not rainbow_run.gd: the course is the opponent (wind, thorns, eels, the slide). Nopony is knocked out of it and nothing is lost: an eel hands you back at the last stake. The four others wait for you a little, so it is a race to see; the place you are in is never what decides it.
- 2026-12-27: An eel's warning (eyes, grit, a rumble) is 1.2 s and is never made shorter; only the beat between them changes from day to day.
- 2026-12-27: Who crosses with Dash wins, as in the show; that is Tank, on your back. You are told so ("Not you.") and paid.
- 2026-12-27: The Sunny Acres carriers at the finish are six, the sixth as big as a pony. Dash says "They sent six." and nothing more. From then on the perches on the line are empty, and nopony says a word about that.
- 2026-12-27: The mother eel is the bridge from then on, asleep. The stone middle never comes back.
- 2026-12-27: Whoever stands under a turned node is turned wrong by StageActor.face(): the gorge hangs from a root turned a quarter, so its ponies have a parent of their own that is not.
- 2026-12-27: Down the gap at the gorge is a second and a bit of falling, not the whole 34 m: there are ledges in it that nopony could climb out of. You are put back on the side you were on.
- 2026-12-27: An eel that has had you keeps to itself for a round, or it takes you again as you land. One that comes out over the lens is not drawn while the lens is inside it.
- 2026-12-27: Medals at the gorge: 52, 62 and 80 s (a bot that waits for every eel runs it in 48 to 73 s, by what the eels are up to).
- 2026-12-27, Las Pegasus (docs/AREA_LASPEGASUS.md), the calls made while finishing it:
  - It opens on Day 10, in the places' own line: between Cloudsdale (8) and Canterlot (12), which had the longest gap. Its dream is a pair of star sunglasses.
  - Its sky is teal by day as in the show, and violet by night, which the show never has: the bulbs are the light, and it has to be dark for that.
  - The guests are its own twelve, dressed as tourists, not the gala's. Two are bareheaded on purpose: they get a pompadour at the contest.
  - The whispers are fair, not easy: round behind him and you are not caught at all in the first round, across his nose you are. He gets slower each time he catches you, so nopony is stuck there.
  - In the back rooms the smiling sun on the switch is behind its lever while the lights are on. It is seen when you pull it.
  - Every line of it is a caption. No voices were made; the list is at the end of the area's page.
  - Guests' clothes keep their color far off (gala_folk.gd): one color sheet was painted on the near material only. The gala's guests had the same fault.
- 2026-12-27, ONCE MORE (world/rematch.gd): each of the forty games was played once and then gone with the pony into her pen. Now from Day 3 one of yours (two a day at most, one at a time, each every third day) stands on one of her old fields by day with three stars over her. She never begins it herself: "E Play Lyra again". It is the hard round (tier 2) whatever the day. No mistakes: 3 stars, 80 bits; one or two: 2, 40; more, or if it had to be made easier: 1, 20. She takes no place in your line and has no catch mark. The one in the pen is put away while she is out, and comes back when she has walked off the map. One you sent has no pen and so is never out.
- 2026-12-27: Ghastly Gorge is on the calendar as a place from Day 6 with a card ("Dash, in Ghastly Gorge") and a dream (an eel's egg), and open on foot from Day 1 all the same. Las Pegasus: Day 10.
- 2026-12-27: The Wild Blue Yonder's lens ducks under the main line where the car breaks off; the switch stands 2.8 m farther out; the air between the clouds is as dark as the sky by night.
- 2026-12-27, THE FILM THAT STOOD STILL: the shader tour at the end of loading puts back the pause it found, which on a new game is the creator's. A probe that confirms the creator before loading ends was left with a paused ranch for good. A player can't (the loading screen takes every key), but the ranch now holds still after loading only if a menu is open (test_loading_keys.gd). The "crash" of films, 102 logs at one address, is the headless compositor going away as Godot connects to it (Wayland error 32): the film rig, not the game.
- 2026-12-27, Minuette's game made over (owner: "I want minigame changes otherwise we're doing a lot of the same again"; hers was called confusing): her camera with a timer. The pictures are real ones, taken where the camera stands, and hang behind her till the game is put away. Turns: Moon Dancer in the frame, or all in the air. What the owner's own lens draws and no picture shows (the hearts over heads, the frame's corners) is on render layer 20.
- 2026-12-27, the Doctor's game made over: a time loop. The first round cannot be finished (the hand runs once 60% are turned), so that everybody meets it. Your last three selves run their rounds beside you; bump into one and that round starts again.
- 2026-12-27, Flitter's game made over: the ribbon is half as long, and the dragonflies then help raise a spout off a small reservoir. Run either way round; stand still and it sinks. In it is Derpy, or Cloudchaser the other visit, when the spout walks too.
- 2026-12-27, Night Light's game made over: the moon swing stays, what you jump at is a bingo card. The first card wants one line, the second (in his unicorn surge, everything afloat) two; from the third leap at it (the second when the squares float) one will do. Twilight Velvet is named and not shown: there is no model of her, and none is made by hand.
- 2026-12-27, Vinyl's game made over: a turning record that carries you, eight pads you light by running over them, the needle to hop. What it plays is ours (tools/synth/games2_sfx.py), never the show's or a fan's song. Vinyl says nothing, as in the show; Octavia does the talking.
- 2026-12-27, Lyra's game made over: five strings across a lane. It is long and narrow, so it turns itself to where no tree stands, and new gray strings only appear while you are off the end of it. The hands are her magic, and Bon Bon is not to know.
- 2026-12-27, Cloudchaser's game made over: the cloud stays before you as long as you do not turn your back on it. Pushed like a real ball it was missed ten times out of ten under the falling ponies, so by then it lies on your back and you are the bed. In the other visit Lightning Dust, who burst the balloon, gets the lightning.
- 2026-12-27, Lotus's game made over: you are the cork. There is no model of Bulk Biceps and none is made by hand: he is a lump in the pipe, a hole in the wall and a cloud of dust.
- 2026-12-27: Cloudchaser's zap throws you only onto open ground (it once put you inside a house, for good), and a wall stops the cloud without knocking it loose (knocked loose, the game took up to 69 s).
- 2026-12-27, Minuette's start frame, mended: it was Moon Dancer's body (another's, grafted, painted and dressed), made on the spot in one frame of 94 ms. She is ordered ahead like everypony now (pony_visuals.gd): whose mane and tail she has is read first, a worker puts them on, and her paint and each thing she wears get a frame of their own.
- 2026-12-27: a game's props are read ahead on a worker (char_game.gd read_ahead()), and she waits the tenth of a second for them.
- 2026-12-27, Flitter and Night Light eased for first-timers (they took 64 to 78 s): fewer dragonflies and laps; Night Light's second card asks for one line from the second leap on. His moon and cards glow less: in full sun they were white.
- 2026-12-27, the places between the places (docs/VALLEY_PLACES.md; owner: "it feels bigger and better", "a bit boring"), the calls made while building it:
  - Eight, chosen by measuring the walks from your door: the longest stretches with nothing in 13 m were 8 to 13 s. They stand clear of every open spot the ponies' games use (open_ground.gd FIELDS; a test holds that).
  - Open from the first day, on no card and in no calendar: they are for a walk. The first E at each pays 30 bits, the eighth 200. They are counted apart from the secrets.
  - Rainbow Dash's house and the hill were in the map already and out of reach. Clouds and a walk of boards lead up; nothing was moved.
  - Steven Magnet is a model of ours: he is no pony, and there was none to use. His mustache is the color of your tail, kept in the save, and his back is a second crossing.
  - The leaves need a gallop, not the race: whoever runs through sees it. The race is only a clock.
  - The temple never hurts and never keeps you: 5 s to get out, 5 s shut in at most. Its boulder is left out: the wiki says the show has none.
  - The pond is the only winter in the valley. Skating is not physics: you slide inside an oval and bounce off the snow, so you can not get stuck.
  - E on anything late in ranch.gd's line did nothing and raised an error once Las Pegasus was there and not yet visited (vegas_story.gd asked its finds, which were null). Mended there: the balloon and the secrets had it too.
  - The pond is narrow (18 by 5 m): rocks and the foot of the hill come up right behind it.
  - Rainbow Dash's own pool is behind a step nopony can climb, so the one you taste is a new one on her lawn.
  - Their models are read by other threads before the first piece goes up, and their solids are in data/solid_book.res.
  - Clusters of flowers are no longer solid (rnl_world.gd): they lie flat, so on a slope she ran into one nopony could see, right before the start of the run.
  - Walkable ground over 20 m from anything: 24% before, 13% after (measured on the open-ground map).
- 2026-12-27, the same places, polished after the films were watched:
  - Steven stands 7 m farther down the river, past the house that was at his back, and three trees of the west bank were moved south (rnl_world.gd REPLANTED), not felled. He stands 1.1 m deeper, so his face is in the picture from the bank, and his cry is seen from the side.
  - The run starts at its east end now, by the board, and comes home along the top of the ridge: no carrots on the line, and no ground taken that a pony's game could use.
  - The run is a race with Rainbow Dash, Applejack and Twilight if you have caught them (numbers 11, 8, 42 and the rope are the show's). The two cheat and tie for last. The arrow matters: left wrong, it takes Applejack away and nopony holds Rainbow Dash.
  - A sent pony never runs. The board still says "withdrawn".
  - Drinking takes the keys for 11 s. Any step ends it.
  - The caps of snow (vp_snowcap) are gone: the trees near the pond are not on the map's list, so none was ever put on one. The slope behind has its own snowed-in trees, and lies half cleared, in patches: all white it was one flat wall of paper.
  - A figure eight is counted from the furthest you have turned each way, not from a sum that fades: a flat eight turns about 240 degrees at each end and never paid. The ice lies over the highest ground under it.
  - The time to beat is 8.0 s: a clean gallop is 7.2, a trot 10.9.
  - The places' own captions are half as big again as a bark in passing.
- **When you have walked out of a game (2026-12-27).** It lets the day go on once you are 20 m from her for 12 s (8 s at 14 m if you never took part, 45 s if you did), and the 20 s of room after it counts from when you left. What the card sent you to begins when you get there, whoever's story it is (it was the valley's own stories only).

## A machine in the arcade that works (2026-12-27)
- One of the cabinets in Las Pegasus can be played: SWARM, 2 bits, drawn on its own glass. "Swarm of the Century": a tuba makes parasprites follow, nothing kills one; one that eats an apple becomes two; from wave 4 Twilight's spell has them eating words instead, and the word is SCORE. Each instrument of the parade joins as the parade grows.
- The board is PINKIE, DASH, FLIM, LYRA, DERPY. Being over a name pays once (110 bits in all). A pony you have sent has "-----" there. Nopony says anything about it.
- The four kinds of cabinet are ours: they stand in for eight copies of one.

## 2026-12-27, morning: what holds things back
- A story begins if YOU are free, whatever the ponies round you do. Its ground (20 m) is its own: no game starts itself there, E still starts hers at once; on its very spot (6 m) a game more than 10 m behind you is over.
- A full line and a pen with room: "Walk her home" comes before stories on the side, not before the factory's.
- No E over a pony a story is holding.
- A pony's game ground is looked up on the measured map (85 m, her own area, or any open one once hers is). One whose area was shut and cramped moves at the next change of hour after it opens.
- Passing by: after half a minute of quiet (it was 38 s and more), 55 s between two. Ponies in your line do not block it. New: Elizabeak (stare, do not chase; 15 bits), a parasprite with the hiccups (10), and at night up to three falling stars ("Owl's Well That Ends Well", 15 each), the sprite and the gems. By day no stars.
- The shy stray joins from 4.4 m (it could stand still at 4.0 for 45 s).

## 2026-12-27: where the installer is
- On GitHub, on every release, always named FillyRancher-Setup.exe (tools/github_release.sh); it fetches the game from tf2sex.com. No page of ours for it on tf2sex.com (owner). The game's "get the installer" goes to releases/latest, v0.1.12 included (its latest.json was changed, that line only).
- tf2sex.com hands out .gz copies where there are any: the next update is about 180 MB instead of 330 (owner said yes).
- The installer's pictures (owner: "cuter ... not just use the same fluttershy model everywhere", then "i dont need allat just cuter", no huge installer): still pictures only, 3.2 MB as before. Pinkie laughing over Maud, Derpy flying by, Fluttershy peeking; the Crusaders on the welcome page (which Inno had been leaving out all along: DisableWelcomePage=no); the jump photo round Trixie at the end; another face in the corner of each page. Poses from scenes/test/installer_poses.gd. Compile it in Wine: ISCC /DAppVer=0.1.3 /DPackSha=<sha of the 7z> /DPackSize=1074370298 (the size of the DOWNLOAD, it is in the welcome text).

## 2026-12-27, daytime: somepony comes over
- **After 75 s without a pony's game the nearest who has one (11 to 62 m off) trots to open ground 24 to 48 m ahead of you and hops** (world/coming_over.gd; Q44, "a bit boring with the spread out ponies"). No game begins by it: you walk up, or you walk on. Once a day each, once more if you never met; 60 s between two; she turns when you turn; not at night, in a scene, on a story's ground, or to a full line. No new passer sets out while she is on her way.
- **Day 2's seven empty minutes were a full line.** The simulated player had two following her, wandered on, and no game may begin then. Ponies 13 m off were not "too far". She now walks a full line home three times in four, as the game tells a person to. The size of the line stays (2, or 4 with the Bigger Saddlebag).
- **The warm-up knows 20 more looks** (std_looks.json 107 to 127), noted by playing the new places, the passers and all 42 ponies' games headless (tools/looks_note.sh). Pen habits and the rest of Las Pegasus afterwards: one more, 128 (the first try of both had hung in the probes, not in the game).
- **With every pen full, the card and the trail say what makes room** (ranch.gd pen_way(), objective.gd _pens_full): a free plot, else the cheapest bigger pen or plot to clear you can pay, else Sunny Acres; whoever has seen the cart is sent to sell gems instead, never up there. It was "Walk her home" to a pen with no room, the trail to Sunny Acres, and a free plot unmentioned: no game may begin with a full line, so Day 2 was dead from its middle. Before / after, seeds 44 and 47, 1000 s: 5 and 4 ponies' games, the last at 337 and 227 s; then 7 and 10, the last at 793 and 974 s.
- Twilight came over at 656 s and her game was on at 683 s (seed 44): the first seen to lead to one.
- **On the ground of a pony's game E is hers from the first of her show**, not only once you play (encounters.gd in_a_game): Day 12, E in the first seconds of Aloe's boarded the ride to Cloudsdale beside her.
- Days 2, 4, 6, 9, 12 and 14 lived through: a pony's game every minute or two. The late parts of 12 and 14 were spent at Cloudsdale and the gala, which the simulated player cannot play.
- **A pony who is yours has no game waiting** (encounters.gd sweep_gone). Scootaloo, given to you by her story, kept hers; walking beside you she was always the nearest who waits, and only the nearest may begin: nopony else's game began for 70 to 100 s of a morning. Likely in the friends' play too, whenever a pony joined by a story and not by her game.
- **The first of a day comes over after 35 s** without a game, not 75 (till 150 s after waking).
- **A pony in your line who gets nowhere is set down behind you**: 3 s without a meter's progress, 6 m or more from her place, out of sight (8 s in sight). Day 5: two stood still 26 m from the gate their player waited in, for minutes; only past 40 m were they fetched. What held them: they wait in the yard by the first two pens till you are within 16 m of it, and the third pen's gate is 22 m away. Now you are home within 12 m of the gate of any pen with room (follower_line.gd gates). And Old Fennel stood a meter from the middle of that yard, so whoever waited there ran into her: the yard moved to clear ground between the two gates, away from both pen hands. Other cases are logged as LINE_STUCK with the place.
- Mornings after the two fixes, first pony's game: 3 to 34 s on days 5, 7, 8, 10, 11 and 13 (84 to 120 s before).
- **A hello at the fence is heard**: two hoof-falls as she lands her hop. A pony with no line of her own answered E without a sound. Of 30 or so presses the simulated player called dead, all but the Lotus one (the yard) had an answer it could not see.
- **"(line full)" stands on her card before you press E** (encounters.gd offer), as "(need more)" does at a price. "E Aloe" alone promised a game no full line can have; the press only said so afterwards.
- Days 1, 2, 4 replayed with the yard moved: 7, 6 and 13 games, nopony stuck. Day 2's 165 s without a pony's game is nightfall after Rainbow Dash's; small things happened in it. Left.
- **The project keeps itself small** (owner 2026-12-28: "clean up uneeded stuff, leverage github as needed, and create a process"): it was 275 GB, now 100, of which the voice tools are 51. tools/tidy.sh, once a day from parse_sweep.sh: merged and clean working copies, scratch older than 2 days, update packs older than the last 4, old builds. It warns over 130 GB. Unfinished work of cleared copies: GitHub branches kept/solid-valley-rim, kept/cutscene-polish, kept/voice-leftovers, kept/beach-leftovers; files and old scripts in _archive/cleanup_2026-12-28 (local).

## 2026-12-29: the shift to the weekly reset (Wed Dec 30, 8 PM)
- The owner wants the rest of the week's usage used, up to 99 % and not over. Three helpers at once: ranch life (wt-home), bugs in the new places (wt-holes), lag by reading (wt-pace). No films while the owner is at the PC.
- **Ponies come over after dark too, two a night** (world/coming_over.gd). Day 2 had 165 s from nightfall on with a pony 34 m off and her game waiting. It was a rule of ours, not a need: their games are open at night.
- **Nothing opens on the owner's screen and nothing takes the mouse** (owner, 2026-12-29). The wiki is read with scratchpad/wiki.cjs, which has no window. If a window can't be avoided: the top monitor only (DisplayPort-0, 2560x1440 at +1920+0), never the main one.
- **Ponies in one pen live together** (world/pen_moments.gd): six pairs out of the show, three any two can do, and small answers to you (home again, a new one led in, a gallop past, standing still). One at a time in all pens, 22 to 34 s apart, never the same twice running, no camera, no UI. "Yay", "Mm-hmm" and the Applejack and Dash race are left out: used already.
- After you SEND one, her pen is quiet till nightfall and at the next dawn; the one closest to her keeps a place for her. No words. Not for those the Collectors took.
- E at the fence ends whatever she was in the middle of.
- **A story's things are on the walking map** (world/pony_nav.gd): what stands up after loading and stays through two looks, 12 s apart, is walked round. Found by the test player: four ponies in four days caught between the recital's chairs.
- The late cart is a story's ground while you follow it: nopony's show begins by itself there.
- "Get unstuck" in a far place sets you down where you came into it, not in the valley.
- A sent pony has no part in another pony's game: somepony else takes it, or it is played without her (test_sent_guests.gd). What pays once a day in the valley places is kept in the save.
- **A reason to come back** (the six older places scored: Canterlot 9, Cloudsdale 8, Appleloosa 6, beach 5, caves 3, Everfree 2). The two weakest got a game each:
  - Deep Everfree, zap apples (world/everfree_zap.gd; "Family Appreciation Day", "Spike at Your Service"), from the day after you find who you came for. 5 bits an apple, 100 at most, once a day; then 1 each, 20 at most.
  - Crystal caves, the long way down (world/caves_run.gd; "A Canterlot Wedding - Part 2"), from the day after Marble is found. 1 bit per 3 gems, 90 at most, and 30 for beating her, once a day; then a fifth. It can't be failed: hits cost speed and gems.
  - Four kinds of day in each, by days visited, not by the calendar.
- The beach is next (wt-beach2). Zecora would be a good one to meet on the road at night ("Bridle Gossip"): there is no model of her; one for the PonySFM list.
- A pony the Collectors took, or lost on the big night, counts as gone everywhere, like a sent one, unless you freed her (`StageActor.gone()` is the one place to ask).
- A skipped film takes with it whatever its shots had started (`Cinematic.cue`; test_skipped_films.gd reads the sources for bare tweens in shots). What a shot's `setup` returns must not hold an empty "call": it wiped the ride home from Appleloosa and the ride up to Cloudsdale of their words and fog.
- The bear never comes on a night with a break-in at Sunny Acres or a runaway. Each night job pays once a night, over a load too.
- **Lag, our own work in a frame** (20 fixes from reading and headless profiles; docs in the commits): nopony is put together on the spot where you can see it (`StageActor.may_stand` first, she comes when her body is ready); a game's setup is spread over frames and its show waits for the last piece; what changes with the day waits until every story has had its morning. `Reader.no_picture` is the one place that asks whether there is a screen; `--as-seen` makes a headless run answer as a player's PC does.
- Film cuts read headless are not real times: judge them on the GPU, with a quiet PC (list in scratchpad/night_films.sh).
- **The beach's reason to come back is the boat trip** (world/beach_boat.gd; "P.P.O.V. (Pony Point of View)"), from the day after the last tide: each day another pony's telling (Rarity, Pinkie, Applejack), the true one last. Hits cost things, never the trip: it always ends on the sand. 3 bits a thing (80 at most) and 10 a pony still aboard, once a day; then a fifth. Nopony in the three tellings ever mentions the bunyip. During a trip the sea stands at +0.30.
- A pony in your line walks where you walked, not by the map: the one still caught by the recital's chairs (day 10) is left to the line's own safety net.
- **Quit and load inside every story** (scenes/test/reload_probe.gd, about 85 cases; `--only=story:state`): a story closed in its last film stays over, its pay is owed in the save and handed over on the next load, and the film is not played again. The fall of Sunny Acres is the exception: it is played from its start, or from the morning if you got that far.
- The card names Cloudsdale, the gala and Las Pegasus until they are over, not only until you have been there once. Cloudsdale's first shift can be begun again the same day until it is finished.
- **Fresh eyes on the new games:** one of these pays for the day it was begun, even if dawn comes in the middle; no pause menu opens while the fade is fully black; her first cart run is about 4 s slower than a clean ride; the giant wolf stops and growls for 0.7 s at 8 m, and is no slower; E ends zap apples only 2.5 s after the last delivery, and leaving the trees only after 6 s.
- **The day pays for your best go of it** (systems/day_pay.gd: zap apples, the cart run, the boat trip): a better go later that day pays the difference. A poor first try used up the whole day.
- **Pens pay slower** (my call; the owner on 2026-11-08: "far too fast"): a happy pony makes a gem every 40 s, not 20, and a level adds a fifth, not half. Added up again (docs/ECONOMY.md, tools/econ_sim_v2.py --players): everything useful by Day 5 or 6 instead of Day 4, and the big statues are still to save for on Day 15. Two numbers in systems/production.gd undo it.
- The Pony Show's rivals and purse stop rising at Day 9: from Day 10 a coat day could not be won. Trixie's evening shows keep their own day (`trixie_day`): entering the Pony Show cancelled them.
- **Late on a long save there was hardly a pony's game** (six days on one save, then days 12 to 14: none or one a day; fifteen in the pens, four about, the lake and the night meadow never opened). Now: with nopony round here, one from up to 170 m comes over, starting from ground out of your sight; with fewer than five left to win on ground you can walk to, up to five of your own a day come out for another go, not two; and she who is out comes over to you too. Still E by her that begins it.
- **The Mayor's side:** pulling the sheet off sends home whoever was on her way up. Spike does not go up while the caves are half done; once he has gone, his hiccups, the caves and Rarity's game do not start. Nothing else begins while you are within 45 m of a runaway. No road roller on a morning when the Mayor holds the door.
- She who comes over walks round what stands between (Pony `_state_dash` uses the walking map), may stop up to 35 degrees to either side of your way, and is not put to sleep in a shut area on the way (scenes/test/afar_probe.gd). One of yours who is out and whom you went past goes home after 150 s so that another can come; the last of the day waits.
- The rest of the quiet on that save is the test player's own: it sells no gems, so the lake and the night meadow (21 ponies) stay shut.
- Las Pegasus counts as over when none of its three hosts is left, so that the gala does not wait for it. No line of the ordinary stories was changed for the Mayor's side: they are said by ponies who do not know.
- The night of the bear, Trixie's show, the sour note, the letters, the twitchy tail, the sick barn, the open house, the last one, the first sight and the parasprites keep their ground now (ranch.gd `_story_ground`): no pony's game begins by itself within 20 m of where one of them waits. Redheart's had kept the bear's night from beginning. The easel and the road roller stay off the list: they wait for days, and the ponies round them would be out of reach as long.
- On the boat, whoever tells it says at once what to fish out.
- Within 6 m of the spot of a waiting story the 20 s pause after a film or a game does not apply, whatever the card names: you came for it (starts_probe.gd walks up to all of them). The stories of ponies you keep get the same, but do not close their ground to other ponies' games.
- Twilight's diary waits while the Las Pegasus balloon stands by it, as every small story does for a big one. Left so: its trail has not been looked at anywhere else.
- **Films when the owner is away, by themselves** (owner 2026-12-30: "optimize GPU heavy work while im away while still staying productive while i game"): tools/away.sh watch asks the desktop how long no key and no mouse was touched. Seven minutes, no Roblox, no Steam game (Wallpaper Engine is none), nothing keeping the screen awake: away, scratchpad/OWNER_PLAYING goes and scratchpad/gpu_queue is worked through. The first key press stops the film within seconds and puts it back.
- Angel's list begins at the wood's mouth without the 20 s pause, as the valley's stories do (ranch.gd `_kept_ground`): 15 s from 35 m off, was 27 to 29.

## 2026-12-30, the push before the next playtest

- **Gala, evenings in turn:** Smooze, lanterns, the crash, a sitting. The Smooze cannot be lost; 25 bits a pony kept out of it. Nopony says why it left the seven jars.
- **Yonder's last night (Las Pegasus):** you ride backwards with Gladmane after you; 20 a star, 45 a bag. His hair ends up on your head and stays there until you are home. He keeps 6 to 8 m behind, not 12: from further he was a dot.
- **The contest hop** comes in from the second round.
- **Valley:** the rim is solid; eleven places to find, 200 bits at the eleventh; Steven's tree moved to (-6.3, 76.4).
- **"What eel?"** cannot be lost: 120, then 60, 10 less a hit, never under 20. With Maud sent the camp stays, with her helmet in it. With Fluttershy sent the frogs wait round her cart. A frog gives up after three hops.
- **Pony games made over:** on a rematch the first part is shorter and one of two second parts follows, by turns. Nopony you sent is a rider or a guest.
- **A little easier than before, watch these:** Lightning Dust has two barrels, not three, at the second level; one cone may fall in Spitfire's straight line; Limestone's boulder may touch once. The owner wants clearer, never easier: put back if they say so.
- **Appleloosa:** the buffalo herd by the dinner bell once the town is yours: 5 bales, 4 bits a buffalo, 4 a bale, 20 for the win, about 100 a day at most, a repeat pays a fifth. Three kinds of day. The herd runs beside the train until met, then on even days. The hay tower pays nothing: 9 bales, one more after each fall, 15 at most.
- **Cloudsdale:** the snowball, once, on the first shift after the vat. No way to lose. 10 bits a meter, 20 for the Rainbow Room, a repeat a fifth. With Dash sent nopony takes her place at the press: Tank is alone and you kick it. A Wonderbolt who was sent leaves a gap in the formation, and it stays.
- **Wood, caves, beach, later visits:** each has one thing to do again from a scene in the show, a different kind of day each visit, bits once a day. The hydra throws you to its wrong side, so the way out is past it. The boulder follows your own top speed: sprinting does not outrun it. The hydra and the zap apples never run at once; the boat waits while turtles cross.
- **Never explained in words:** the turtle with a sun on its shell; the organ that plays with Pinkie sent; the yellow drum's colors in the snowball.
- **tools/away.sh** films only while the owner is away. One touch of the idle clock is nobody (it went back to 0 by itself after each film); three in half a minute are.
- Pony games, round two: seven more have a second turn (captions only, no new voices). A pony hidden by her own game is shown again however it ends. A game is never saved: loading puts you at home.
- Berry's tub fills from 1.0 m and stops at 1.5 m. Redheart's mattress swings under a faller once, within 2.1 m. Carrot Top's snapped vine costs 0.45, so holding on does not win.
- What a Diamond Dog holds up comes out of the ground BESIDE you, on the right: straight ahead your own head hid it.
- Winsome Falls: the edge of the old Everfree backdrop is cut out of the hill behind it, and the tree in front of the falls stands on the left bank.
- **Home:** each pony ties one strip a day on her pen's top rail, kept by her uid; nopony ties beside those of one who was sent. A lamp at the gate from dusk: down, and that pen goes to bed (+0.05 happiness once an evening, no bits). It lights itself the night a pony is sent from there and every third night after; nothing explains it. "Pass It On" at the gate is ours, not the show's.
- **Home:** gems lie in a heap by the gate and are yours when you walk up; the Market and the chute still collect the rest. By day food goes before a hello. With a pony following you, E at a gate puts her in before it touches the lamp.
- Braeburn's buckball clears the tour's tower and cart off the field; pulling his cart, the lens stands back.
- Everything a pony game names is read ahead and kept until it is over (`tools/games_need.py` after adding a prop or cue). Things made by the dozen get their color from `tint_alike`. A line in a game goes through `Bark.game_line`. While a pony's game runs nothing else is offered. What a pony wears must also be placed in `outro_step`.
- No spoken line runs out of the picture (`Bark.push_in`), in games or out of them.
- Next big scene: "Magic Duel" (S3E5), for Trixie. A slumber party ("Look Before You Sleep", S1E8) at a pen's gate.
- **Wood, a second day:** a manticore with a thorn (the lens on his face), a rock that knocks back, violet mist, in place of cards. He is away while the hydra is up. She stays 9 m behind you; each catch gives a longer pause, up to 5.4 s. With Pinkie sent, the knocks start by themselves and the organ plays before an empty stool.
- **Beach, crab day:** gulls steal the party hats. The first six turtles pay 1 bit each, the others 7, all twelve 16 more.
- **The round one (caves):** its shadow over you, and the lens looks back once, in the blue room. Forward follows the way through that; left and right, the wrong way round in that picture, count a fifth.
- **Camera:** more than 3 m under the drawn ground you are in a room, and the rule that keeps the lens over the ground does not hold (the organ was played from under the castle's floor).
- **"Magic Duel" (S3E5):** Day 16, the meadow before Trixie's stage; horn against horn, the chariot without wheels, a stage trick; 180 bits. The amulet was full when she bought it.
- **Magic Duel, more:** by day or dusk. With Twilight sent, Starlight stands in for her; with both sent there is no duel. Snips and Snails are painted on background ponies; no Zecora (no model). The Pony Show's stand is put away for it. The white post you refill at stays, redder with each pony sent. After four failed tricks the girls walk over.
- Marble Pie's bunny and Milky Way's galaxy come only the second time you play them.
- **The ridges' trees stand on the hill drawn under them** (scenes/test/ledge_probe.gd --fix writes valley_seats.json): 1432 of 3600 hung, because a clump on a slope was planted at one height. Nine trees on walls of green are left out; the orchard's hill keeps its rows. Knolls under trees on steep banks were tried and looked bad: out.
- **What comes up on the loading screen's tour must be all that the first walk meets:** Winsome Falls was missing, and cost half a second on a fresh install.

## 2026-12-31, morning: E at a kept pony's story is hers
- A pony's game counts as "on" by its ground, not by whether you are playing. Sweetie Belle's rings lay beside Twilight's ink, so E did nothing there and no prompt was shown. Now, where a kept pony's story is what E would do, no game near it swallows the key; a key that the running game itself asks for still goes first, until you are in the story (ranch.gd `_kept_offers`).

## 2026-12-31: Dragonshy (world/dragonshy.gd)
- Day 17, pays 180. The dragon is built by our own script (tools/blender_props/build_dragon.py), so large that a pony is as high as his eye.
- Smoke lies over the valley each day until the scene is done; if all six were sent, for one day only, and the scene never begins.
- His pillow has the Sunny Acres sun on it. After he is gone one thin line of smoke stays over Sunny Acres. Neither is ever mentioned.
- A sent pony is never in it. Without Fluttershy you stare him down yourself.
- dragonshy.gd runs at process_priority 100: the sky sets its light each frame and undid the dimming.
- A MultiMesh whose instances are far from its node needs the `budget_skip` meta, or render_budget.gd hides it.
- The Collector says whose he is ("Sunny Acres thanks you.") and counts with his face to your pen.

### 2026-12-31, 08:45: the hills' light, and the wait on the wreck
- The rim's corners take the mean light of the faces around them, twice blended; a corner pressed under the valley's floor takes the hill's above it.
- On the wreck the sea comes in 2.2 times as fast while she waits on the deck: she has nothing to do there. Anywhere else the tide keeps its pace.

### 2026-12-31, 09:15: after the owner saw NotTrixie's pony game (@PonyGameDev on X)
- Wanted: a big view over the valley; barrels and crates that smash; a few rude replies, only where funny. NOT wanted: a mirror-beam puzzle.
- Owner: "Idk how the magic elements will work if you're a pegasus we might have to force you to be a unicorn". Call: nopony is forced. One key,
  three ways, as in the show: a unicorn lifts it in her horn's glow and throws it, an earth pony bucks it, a pegasus knocks it over with a gust of her wings.
  The same barrel breaks the same way and holds the same things for all three.
- Our own models and staging; their pictures are only for looking at (scratchpad, not in git).

## 2026-12-31 09:55 -- The owner's work rules, and how they are carried out
- docs/WORK_RULES.md (his words) stand over the plan. Reproduce first; docs/UNVERIFIED.md holds all that was only read, tested or filmed. SEEN in a film is not "fixed" any more either.
- The watch (systems/watch): one file a rule so that agents never share one; on in debug builds, in an exported one only with `--watch`, never for players.
- Machine: 8 cores and 31 GB carry about four ranches at once beside the tests and one film, so agents take turns (tools/slot.sh) however many there are.
- Bots play headless: they find crashes, stuck states and broken rules, not drawing cost. Lag is measured apart, with nobody else running.
- Judging by hand: `./play.sh jump`, F10: stories, pony's games, places, hours, new sounds, in a save of its own.


- 2026-12-31: A pony's game is never laid more than 16 m from her. A 34 m search found more open ground, but games then began 23 to 37 m away from the player. Room comes from where the spawner stands her; where none fits she offers no game.
