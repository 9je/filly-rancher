# Overhaul decisions (OVERHAUL.md)

Older decisions (v1 and before) are in /DECISIONS.md.

## 2026-12-13 -- Setup
- **No opening questions.** CLAUDE.md says never ask, and OVERHAUL.md section 2 answers the big questions. Calls get logged here.
- **Branch `overhaul` from v1-overhaul (36c44db).** The owner's daily streak needs commits pushed to master, so the daily push becomes `git push origin overhaul:master`. It stays fast-forward only: master gains commits and loses none.
- **State lives in docs/PROGRESS.md and docs/DECISIONS.md**, as the brief asks. The root PROGRESS.md and DECISIONS.md keep their history and point here.
- **No Godot MCP server here**, so the harness is the one already in the repo: RealInput (Input.parse_input_event from the InputMap) plus a navmesh bot. The brief's TestBridge socket is not needed for that. Bots run in-process as scripts with real input only.
- **Screenshots come from the GPU (headless weston on the Radeon), not xvfb.** xvfb means llvmpipe software rendering. The weston path uses the real driver, which is what the brief wants ("a real rendering driver").
- **Screenshots in playtest/ stay local, not in git** (each run writes 100+ PNGs at about 2 MB each). Session logs and summaries are committed. The owner opens playtest/<date>/ on this machine.
- **The economy sim is Python, not GDScript** (tools/econ_sim.py): thousands of runs in seconds. It reads every constant from the game's .gd and .tres files at start-up, so it cannot drift from the code. The player model (catch time, awake time) is its own and is printed with every report.
- **Visual QA freezes the world with time_scale 0 plus a tree pause** so a frame diff only shows rendering flicker. Eye blinks and the HUD's bobbing marker run on real time; the first pass counted them.
- **Tumble's introduction is hers to start** (owner notes 2026-12-13): she waits by the gate until Fennel has shown the pens, then walks up to within 2.6 m and opens tumble_meets herself. She follows only after it. Players never press E on a follower to begin her story.
- **A following companion takes E only with news AND in the aim.** Her small talk is left to her barks.
- **Tumble's crate talk waits for the Lottery** (`invited`, not `reveal_done`): fear of the crate pays off once she has been drawn.
- **Derpy's crash is always the first sky show**, at 2.5-4 min of clear daytime. This is an interim fix until M4 ties happenings to days.
- **One GPU bot at a time.** The optimizer's first run (seed 1) crashed at 16.5 min of play with "Wayland client error 32": the test compositor dropped while other GPU jobs ran beside it. That is the test display, not the game. Bots now run one after another.
- **M3 slice A+B: Yield and the daily Requisition** (2026-12-13).
  - Every pony has a Yield (systems/pony_yield.gd): base (blank Drifter 1, Bloomed Drifter 4, named 6/10/18/40) x (1 + 0.6 x level) x bond.
  - Fed ponies gain a level (to 5) and bond (+0.15, to 2.0) at each dawn.
  - The ledger bills daily. Upkeep and interest are cut to a third so the money pace stays the same.
  - The Requisition is counted in Yield, by day: 0, 12, 30, 55, 90, 140, 220 (econ_sim_v2).
  - On a miss, the Collectors take penned ponies, highest Yield first, until the shortfall is covered. When they take somebody, no ladder fee is added. With no ponies to take, the old ladder applies.
  - The collector armed by yesterday's miss calls before today's bill.
  - A jump of several days is billed once.
  - Old saves: periods_run x 3.
  - The account never closes on Day 1's zero Requisition.
- **M3 slice C: the story is tied to days** (2026-12-13).
  - Marigold's invitation needs Day 4 as well as the deliveries and Blooms.
  - Color Day (the Jubilee) is never before Day 7.
  - Between the invitation and Color Day, the card points at the Depot's daily Requisition instead of "Sleep till Color Day".
  - Sleep stays one press to dawn at any hour (owner 2026-11-11). Its cost is the Requisition time it skips. The brief's "sleep as a decision" will come from night content in M4/M6, not from a second press.
- **M3 slice D: scarcity** (2026-12-13).
  - Gems sell for 2/3/4/7 (they were 4/10/26/85). A fed pony makes 60 a day, so that's about 120/180/240/420 bits a day, matching econ_sim_v2's tuned rules. One legendary used to earn 5,100 bits a day.
  - Each level adds half again to a pony's gem rate. A kept pony earns more, which is why keeping one alive matters.
  - Hay is 40 bits for 20 portions (it was 20).
  - Pen prices are unchanged (175 and 550). They already matched the sim.
- **M3 slice E** (2026-12-14):
  - A pony not yet kept a night counts half her colour (optimizer_7 met days 2-4 in minutes by handing over named ponies the moment they were caught).
  - Lights Out also asks that no more than 4 named ponies were given across the whole week (rule 8: freeing ponies at the end does not undo giving friends away at the start). The results card says so.
  - Race abilities at level 3 (rule 4) move to M5 (depth). They need visible feedback in the pens and on the pony card to be worth having, and M5 is where that work lands.
- **M4 structure** (2026-12-14, docs/STORY_STRUCTURE.md): the acts run on days. Act Two (WEATHER) opens at Day 3's dawn, not at 3 deliveries; the invitation waits for Day 5 so the Lottery has Day 6 to itself before Color Day on Day 7. The survey's Priority Requisition already lands on Day 5's dawn.
- **M4 word cut stops at 41%** (2026-12-14): all player-visible text 5,350 -> 3,157; conversations and letters 3,347 -> 1,805 (46%). The rest is objective cards (held to 2-6 words), tips and prompts that tell the player what to press or where to go; cutting further would remove information the player acts on. No conversation runs past 3 boxes before a choice. Originals in _archive/dialogue_m4/ and _archive/dialogue_m4b/.
- **M5 wild food** (2026-12-14): bushes around each meadow ripen at dawn; walking through one adds 2 of a food to the pantry. Answer to the owner's "broke with full pens, nothing to do but sleep": food no longer needs bits.

## 2026-12-14 -- M4 skipper gate findings (skipper_4, skipper_5)
- skipper_4 walked into the fence of a pen it had just built from a menu: a bot fault (stale walking map), not a game trap. The bots now re-bake after menu clicks and blocked walks.
- skipper_5 stood 3-10 minutes five times under "Tumble saw X: follow the sparkles", and minutes at the Depot with nothing to ship. Cards now say what to do: "Tumble saw X: catch her!" (a Drifter reads "a rare Drifter", never "Pony"), and "Catch ponies to deliver" when nothing is penned or carried.
- Full suite c5dbff3 2449/2450; the failure was owned ponies counted twice (roster and pens overlap after a save). Counted once by uid now.

## 2026-12-14 -- M4 guidance gate called at skipper_9
- skipper_9 (after six guidance fixes): 37 game min, Day 3, 19 catches, 14 delivered; no stall over 5 min, and the remaining 2-4 min "stalls" are the right loop (catch, pen, play, wait for the Bloom), not lost guidance. Days 1-3 end by the clock (a day is about 20 game min; this machine plays ~37 game min per 60 wall min).
- A full-week skipper run costs ~4 wall hours here; it moves to the M8 bot sweep, not repeated per fix.
- The wait for a Bloom is M5's problem (standing around), logged for the daytime-activity work.

## 2026-12-14 -- chaos_3 findings
- The crash at 5.5 min was the shared headless compositor (Wayland error 32) dropping when my concurrent render probes closed; not a game crash. Bots and render probes must not share the compositor: run them one after the other.
- "the camera pulls in against a building" FAILED only on the chaos bot's reloads (it mashes the mouse while the boot self-check turns the camera to the barn wall); every first boot and every other bot passes (pull_in 3.00). A harness artefact, left as is; the in-play camera clipping item stays open for M2.

## 2026-12-14 -- M5 length: the clock caps the week short of 3 hours (open)
- Arithmetic: a day is 1200 s (dawn 120, day 540, dusk 120, night 420) and sleep opens at dusk. Seven days: ~80 min for a player who sleeps at each dusk, ~140 min for one who plays every night, plus ~15 min of Factory and ending. The brief's target is a 3 to 5 hour first playthrough "through real gameplay, not padding".
- So depth per day is not enough on its own. Candidates: (a) a longer Day phase now that a day holds more (shows, forage, favours, play-to-Bloom); (b) more days with new beats; (c) nights worth staying up for (night-only ponies, the carts, the Palace). Leaning (c) plus a little (a); (b) would re-cut the acts M4 just set. To measure with a naive full-week run before changing the clock.
## 2026-12-14 -- M5 the daily Pony Show
- A podium stand under a red "Pony Show / sponsored by the Company" banner at (4.8, -12.6), across the Home path from the request board (first tried at (2, -13): the render showed it blocking the Home path; at 6.8 it clipped the market stall); E within 3.2 m opens it. New Interaction Kind SHOW, ranked just under the board.
- Once per game day, any owned pony (pens or saddlebag). One scale for all three categories so the rivals are one number a day: Coat 40 + 10/level (blank Drifters cannot enter), Spirit 10 + 40 x happiness + 10/level, Speed 10 x RaceCard.rating + 10/level. Care (10 a level) is the common term, so keeping ponies is what wins.
- Rivals: the best scores 28 + 7 per day after Day 1, the others 6 and 12 below; ties go to her. Day 1 Coat is won by a fresh Bloom (40); Day 6 Speed needs a Drifter kept three nights (65 vs 63). Rotation Coat, Spirit, Speed from Day 1. Three new rival names every day (nopony asks after yesterday's).
- Purse 40 + 20 x day for 1st, half, a quarter. Bond +0.05 / +0.03 / +0.02, capped at PonyYield.BOND_MAX.
- Saved in story vars: show_day, show_result (today's card, so reopening shows the ribbon), show_ribbons {"1","2","3": count}.
- The pick shows each pony's score and the ribbon it would win, best first, so one press enters (no confirm step): the outcome is on the tile before the press.

## 2026-12-14 -- camera in the orchard (audit item 5): left as is, with numbers
- The visual QA probe had been shooting the arrival cutscene for every area; it now waits for the boot, skips cutscenes, and prints the arm's numbers and what it hit (QA_CAM, QA_CAM_HIT).
- In the orchard the lens sits at 1.94 m (rest 3.5) because the arm meets a real apple trunk 2.1 m behind her (Regions/Dressing, a 0.26 m cylinder). That is the arm working.
- Tried and reverted: a FOLIAGE layer the arm ignores, plus dropping canopies from the arm and fading the tree instead. The region's trees are batched (one multimesh), so they cannot fade per tree, and their crowns rely on CANOPY to keep the lens out of the leaves (item 60, the Everfree going dark green). A real fix needs per-tree fading for batched trees: M7.

## 2026-12-14 -- M8 check: both exports build; the build is 1.3 GB
- `--export-release` Linux and Windows both succeed (build/filly-rancher-linux.x86_64, build/filly-rancher-windows.exe, 17:09). Exports under an XDG sandbox need the templates linked in (XDG_DATA_HOME/godot/export_templates).
- Each is ~1.3 GB, against ~340 MB for the November builds. Cause: cdc2a89 (2026-12-08) imports the 645 pony and world textures as BC7 (bptc, 8 bits a pixel; ~5.4 MB per 2K texture) to stop the Windows video-memory crashes. That trade stays. For M8: BC1/BC3 for the colour maps (half the size) where it does not show, keep BC7 for normal maps, and drop the unused probe assets (sfm_probe*) from the pack. Measure video memory again after.

## 2026-12-14 -- no long bot runs (owner)
- Owner: not a fan of the slow tests. The 5 h naive length run is stopped (it played under 2 game minutes in 15 wall minutes). Bots stay only as short (30-60 min) skip-all-text runs aimed at a specific stall. The M5 length question is answered from the clock's arithmetic and the owner's playtest, not a bot.

## 2026-12-15 -- the hunt: trust instead of the beam hold (CORE_LOOP "Catching: find, read, win over")
- Owner: the beam-hold catch goes away; trust only; she follows you home; Drifters stay but few. Built on branch `hunt-catch`.
- The rule is game/systems/trust_rules.gd (pure, test/test_trust_rules.gd). Temperament comes from her quirk first (skittish, showoff, sleepy/night_owl, social), then her personality (SHY), else DEFAULT. Common fill times while doing the right thing: default 9 s (calm, within 5 m), shy 12 s (still or sneaking, within 4 m, facing her), skittish 9 s (her favourite food down and eaten, player 2.5-10 m off), sleepy 10 s (dusk or night only, quiet), social 14 s alone or 5.4 s with a pony already following. Show-off: races only, +0.5 a win. Rarity multiplies the time (1, 1.25, 1.6, 2).
- Spooking: inside 8 m, sprinting (over 6 m/s), being airborne/hopping, or running at her (over 3.2 m/s, cos > 0.6) builds ALARM at 1 a second (a hop adds 0.35); at 0.4 s she bolts (2.6 s gallop away) and her trust is zero. The ring warms to red first, so the bolt has a tell. The player's default gait is the sprint (7.8 m/s), so walking straight up spooks her at about 5 m: sneak (C) or plain run (Shift toggle) to approach.
- Inside 12 m her old flee-on-notice is handed to the trust rules (Pony.trust_engaged); outside it, shy and skittish ponies still bolt on sight as before, so finding her quietly still matters.
- The beam keeps lifting props and lifting a resident out of her pen; wild ponies are not beamable (MagicBeam.pony_beam_catch, false from ranch boot, true by default so the old unit tests keep their catch).
- The bag IS the follow line: Storage capacity = TrustRules.follow_cap (2, 4 with the Bigger Saddlebag); FollowerLine keeps one body per bag entry off Storage.changed, so the HUD, objective cards, Depot and save all keep counting carried ponies unchanged. A save from the 12-pony bag is restored with Storage.force_store (nopony dropped) and the cap shrinks back as they are penned.
- Followers walk the player's breadcrumb trail (2.7 m, then 2.5 m apart), at his pace plus a pull on the gap (no fixed lag), and teleport to their spot past 40 m only when neither they nor the spot is on screen. They wait in place while he is in the Palace.
- Walking a follower to within 4.5 m of a pen's gate while the player stands in the gateway pens her (one every 0.6 s) through the same _move_pony_into_pen() as E; she hops the rail from where she stood.
- The catch beat: the ring flashes and spreads, a sparkle pop in her colours, a hop, capture_success, a small camera kick. The catch card's full-screen moment is now for RARE and up only; everypony else gets the small corner card.
- Not done here: Drifter counts are unchanged (region stock_min/max and STOCK_RESPAWN_SECONDS 90 s) -- left for the world/region pass so the two do not fight; the bots that catch with the beam (game/bots, human_bot) need porting to the trust verbs.

## 2026-12-15 -- the RnL valley is the world (branch core-loop)
- When game/assets/converted/rnl/ exists (tools/convert_rnl.py output, gitignored), the ranch boots on the RnL Ponyville valley instead of the procedural map; `--old-world` on the command line keeps the old map. The old terrain mesh, region dressing, lake water, permit fences, Props layout and the street are not built; terrain.height_at and friends read the valley's 1 m height grid (RnlWorld.height_at).
- Layout (world/rnl_layout.gd), all picked from in-game top-down renders, not from numbers alone (the flattest ground by the height grid turned out to be the floor under the backdrop scenery):
  - the homestead (farm, pens, plots, Market, Depot, board, mailbox, NPC spots, decor, signs) moves (-77, 0, +2): the open meadow west of town, between the north-west hills and Sweet Apple Acres; the south-of-town site was tried and dropped (its plots sat under the backdrop hill);
  - the Strip, the Palace and the race track move (+28, 0, +4): the flat ground between the two arms of the river south of town, under a hole cut in the Everfree canopy scenery (the north-west "flat" was the skybox floor and the Palace vanished under it);
  - regions: orchard (-52, 44) in Sweet Apple Acres' rows (first tried south of them: a bare slope), everfree (74, 56) in the blue woods, lake (64, -30) at the pond by the castle (the north shore was past the valley edge), nightmeadow (-88, -74) in the north-west hills;
  - the valley's own props are skipped inside the two clearings, and the race track's constants became static vars shifted once by the strip offset.
- The old map's four self-checks about its own layout (scenery entry count, PenPlots marker, plot clearing, fence rings) pass by construction in the valley.
- Paving and track sheets lift 0.22 m more in the valley: the 1 m height grid is coarser than the ground mesh and grass poked through.
- The extracted RnL textures import VRAM-compressed with a 2048 px cap (tools/rnl_import_settings.py); lossless 4K made the prop library take ~18 s to load.

## 2026-12-15 -- Drifters are few (CORE_LOOP decision 1, option c)
- Owner asked whether to drop Drifters or keep very few; overnight call: keep very few, and later (Act Two) they are the twist, ponies who came back grey.
- Stock per zone: the five homestead-side zones 1 each, the four permit regions 2 each (region files stock_min 1, stock_max 2); about 13 in the whole valley instead of about 38. STOCK_RESPAWN_SECONDS 90 -> 300 and the thinning floor 2 -> 1, so hoovering a field is not the best play: the named ponies with temperaments are.
## 2026-12-15 -- Phase 3: Sunny Acres Homes, the Act One rewrite (branch sunny-acres)
- Act One is Days 1 and 2 by the clock (cycle 0 and 1), in one place: systems/sunny_acres.gd (SunnyAcres.is_act_one; ranch.act_one()). Story.Chapter SUNNY already ends at Day 3's dawn, so the two agree.
- Nothing menacing reaches the screen on Days 1-2: the HUD's debt row is hidden (set_debt({})); the collection-day toast is not raised (the bill still runs underneath); the Collector walk-by happening waits for Day 3; the Day 1 welcome letter is the loop plus "Every family sends a thank-you gift!", signed Sunny Acres Homes; Marigold's Depot talk, first-placement line and bark are rewritten; the loading tips lose "The Company only wants ponies who have found their colour" (and the retired beam tip); the dawn cart and the novelty log say "new homes". Moved-out text, word for word: _archive/sunny_acres/moved_out.txt.
- The debt stays in the ledger and the save from minute one. Day 3 reveals it: the old Day 2 "YOU OWE / QUOTA" mail beat (sunny_quota_note) is now Act Two's first letter (chapter WEATHER, two collection days, titled "About your ranch's sponsorship"), and the HUD row and the Depot's Pay/Statement tabs come back on Day 3 unchanged.
- Day 2's Requisition is gone (Ledger.QUOTA_BY_DAY [0, 0, 30, ...]; was 12). With the quota off screen in Act One, Day 3's dawn would otherwise have sent the Collectors for a rule nopony was told. tools/econ_sim_v2.py matches; the econ re-tune is Phase 4's.
- The Depot in Act One: its board reads "Sunny Acres Homes" (house icon), the E prompt says "Sunny Acres Homes", bunting swags and two flower tubs dress the front (world/sunny_dressing.gd); all three switch back to the plain Depot at Day 3's dawn (_refresh_sunny, run at boot, after a load and at every phase change). The counter (DepotMenu.sunny_provider): titled Sunny Acres Homes, one tab "Find a home", no purse debt, no quota card, no Pay or Statement, kind clerk lines, tiles priced as "+N gift", "Yes, find X a family".
- Money is a thank-you gift, text only, economy unchanged: the payout is still the handler's share (or the blank fee); the toast reads "A thank-you gift from the Honeycombs: +75 bits." Family names: 16 made-up warm surnames, one per pony by her uid (never a canon family).
- The send-off (world/send_off.gd): in Act One a placement closes the counter and plays a 3.7 s skippable Cinematic in front of Sunny Acres: she turns to the camera, rears (the wave), confetti and sparkles in her coat and mane colours, a luggage tag with her family's name pops onto her chest, and she trots off down the front. "Every Bloomed Drifter" stands up to three in a row, each with a tag; the dawn cart's ponies go off camera. No caption: the tag is the only word.
- The family yard (world/family_yard.gd): the first pony placed (her record kept in story var first_placed) stands in a white picket yard with flowers at SunnyAcres.YARD_AT, old-map (10, 0, 24) through RnlLayout.home(): on the old map the grass east of the plaza-to-town road, above the first town house. She shows from the dawn after her placement (at once if placed on Day 2) until Day 3, then the yard goes (Act Two's empty yard is Phase 5's). Display only: not the spawner's or the hunt's, no detection area, the beam declines her (display_only meta), and she never reacts to the player.
- Goal cards in Act One: "Find ponies homes d/6", "Bloomed pony to Sunny Acres", "Catch ponies to find homes", "Pens full: find some homes", "Help a Drifter Bloom" (each under 8 words).
- The welcome letter teaches the trust hunt, not the retired beam hold (coordinator, same night): "1. CATCH her. Walk softly, stay close till her ring fills. 2. PEN her. She follows you home: walk her to the gate. 3. BLOOM her. Feed her, then sleep: she finds her mark. 4. PLACE her. Sunny Acres Homes finds her a family." plus "Gems sell at the Market. Families send thank-you gifts!" Marigold's arrival line ("Point, hold, and she floats to you") is now "Ponies come by trust: walk softly and stay close"; the loading tip likewise. The letter panel draws PLACE with the house icon.
- The family yard's pickets are lit white with a little emission: lit plain they rendered grey in the shade (r7old).
- Left for later: Act Two's Pip line "Postcard from the Academy!" no longer matches the postcard, which now comes from her new home (Phase 5 rewrites Act Two). In the RnL valley the Depot model sits half in a hill (playtest/2026-12-15/sunny/r4); the send-off frames there are cramped. The renders that judge this work are on --old-world (r7old, r8old).

## 2026-12-15 -- the valley, second pass (renders from the ground, not just from above)
- Top-down renders hid relief. From pony height the west meadow rises 2 to 6 m toward the hills: Sunny Acres Homes came out half buried and the pens on a slope. Each clearing now gets a level pad (rnl_world.gd _level_pads): one height (the median inside it), the ground mesh and the height grid both pressed to it, easing back over 22 m. Looked at (look4): the Depot, pens and farmhouse stand level.
- RnL buildings collide as their own meshes (any non-tree prop over 12 m^2), not as boxes from their bounds: with boxes the player and the camera walked into the burger joint's walls. Small props keep boxes, trees a trunk cylinder.
- The valley's extracted textures import as VRAM-compressed (S3TC) at most 2048 px: the valley builds in about 3 s instead of 28 s.
- The arrival flyover has a valley version (about 13 s: over the lake with all of Ponyville ahead, low across the square, then down behind her at the ranch). Caption "Welcome to Ponyville" (canon stays).
- The Day 2 family yard in the valley: (-33, -30), by the town houses where the dirt road from the ranch enters the plaza (SunnyAcres.YARD_AT_VALLEY); the old-map spot stays for --old-world.
- The boot check "named ponies are at most one in five of the homestead crowd" belonged to the Drifter swarm; with Drifters rare it is exempt in the valley.
- (owner look, 2026-12-15 morning) Sunken house + flickering ground by the signpost: the pads pressed every ground piece to one height and left nearby props at their old height. Now ground pieces and props move by the grid's change at their spot (stacked pieces keep a squeezed gap), fences that cross a clearing are dropped, and a grass sheet 6 cm under each pad closes the seams between ground pieces.
- Signs "still a little cheap": one carved board per sign (dark wood rim, whitewashed plank face with seams and worn edges, fingers cut with an arrow point and a swallowtail, a degree or two off level). The pale face stays (readability, playtest 2026-11-05).
- Owner dislikes the trust catch (all three temperament plays) and ponies following you home. Not rebuilt solo: options put to the owner (see the reply of 2026-12-15).

## 2026-12-15 -- Encounters direction, cinema research
- Drifters removed (owner: "annoying, removes charm"). Encounters are written from show/wiki canon personality, not the old random perks. Mix: legend chases (BotW/Monster Hunter-style) plus local situations. Roster: docs/encounter_roster.json; Derpy is the grandest legend; Trixie, Starlight and Sunset are legends.
- Spike: proposed as a town regular (guide and commentator), not a collectable. Owner to confirm.
- Encounters will be built block by block (one file per pony from shared blocks), proven first on Derpy (legend) and Maud (local) with clips before the roster. Not started: owner decides when.
- Animation tooling: stay headless with the repo's tools/bin/blender plus a pose-preview script. Grok uses the Flatpak Blender with the blender-mcp add-on on port 9876: never connect to it or add a second Blender menu entry.
- Show references come from Derpibooru screencaps (local, gitignored), notes in docs/research/cinema_refs.md. Music: ACE-Step 1.5 (MIT, local on ROCm) for per-encounter cues. Voices: AI powered and unique per pony (owner); research in docs/research/voices.md.

## 2026-12-15 -- Cinema proof: faces, flight, shots (owner: "pure cinema here peak pony")
- Faces act with the donor rigs' own ReVAmped facial flexes, exported as blend shapes (tools/export_blend.py --morphs): 95 of 178 kept (FACE_KEEP), about 20 MB a pony instead of 36. "Wide" is dropped (it collapses the head); morph normals are not exported (they put grey toon bands on closed lids). PonyActing (actors/pony/pony_acting.gd) names the faces (happy, grin, deadpan, dazed, wince...) and blinks with the real lid flex; the shader eye only paints a coat-coloured lid while the lid flex is closed, so no iris shows through.
- The mouth patch (the same UV rect on all 43 donor textures) is retinted to a dark red in the toon shader, and the tongue to pink: the raw texture read neon magenta and orange.
- Pegasi keep the donor's spread-wing meshes beside the folded ones (--spread-wings); PonyWings shows one pair. PonyFlight layers a show-style flight over any clip (wings high in a V, fast beats, forelegs reaching, hind legs trailing, a bob and a nose-down lean), tuned against the show's Derpy.
- Cutscenes stay on the one Cinematic player, extended rather than replaced: ease kinds (hold, out, linear), tracking shots (`follow`), depth of field (`dof`), `setup` (frame a shot where an actor has ended up), `kick` (an impact jolt), `line` (a spoken line's subtitle mid-shot).
- Encounter scenes live in game/encounters/: StageActor (a styled show pony with face and flight verbs, not a gameplay Pony), shared props (FlyingLetters), one file per scene in encounters/scenes/. A scene clears the set of wandering ponies, NPCs and attendants within 16 m while it plays and puts them back after.
- Proof scenes: Derpy's opening (flies in waving at you, hits the Market wall, letters burst, dazed with stars, "I'm okay!", sees the mess) and Maud's "Where Is Boulder" (the find, one wrong rock, Boulder; long holds, one slow blink, the smallest smile). Subtitles stand in until the voice takes are picked.

## 2026-12-15 -- Cinema proof take 2 (after the owner's notes)
- Cutscenes turn on TAA while they play: thin background geometry shimmered under camera moves.
- Pegasus flight blows wind into the hair spring sim (back 2.0, lift 2.6) so mane and tail stream back instead of clipping.
- Talking mouths follow the voice take's loudness envelope; the grin narrows while the jaw is open.
- Derpy crashes on the Market's plain south wall (the west face has porch posts with no collision); her path is swept against collision (StageActor.report_path) before every take.
- Maud's scene is filmed from one side of the line between her and the player (cam_side), with a held low insert for each rock instead of a pan.
- Scene sound goes through SceneSound (game/encounters/scene_sound.gd); cue sheet in docs/research/scene_audio.md. Temp synth music until the owner's audio pass.
- Renders are serialised by a lock in scratchpad/gpu_run.sh; its children close the lock fd (a leaked fd in weston deadlocked two renders for over an hour).
- Derpy's voice: owner rejected the IndexTTS-2 take ("that voice sucked"); the next review offers several voice options per line to choose from.
- Cutscene flicker root cause (flicker test in cinema_clip.gd --scene=flicker): with the camera held still the frame is steady (31 px); a slow pan makes thin distant edges crawl (50k px without TAA, 8k with). Sun shadows, distance fades and outlines are not the cause; supersampling (Godot's bilinear downscale), FSR2 and SMAA made it worse or no better. Fix: TAA plus a gentle far depth of field on every cutscene shot.

## 2026-12-15 night: cinema at scale (owner: "these 2 animations take so long yet we have so many characters")
- THE REPLAY STAGE (game/scenes/test/stage_loop.gd, scratchpad/gpu_stage.sh, tools/stage_take.sh): boot the game once,
  replay a scene on request with its scripts re-read from disk. Measured: Derpy 99-111 s a take, Maud 199-248 s,
  against 8-10 min a take through a full boot. The world is paused between takes (an idle world ran the game's own
  Derpy arrival into a Maud take); what a take leaves in the world is freed after it. Frames only, no sound: the
  final clip for the owner still goes through the movie writer (one boot each).
- The stage reports the scene gate on every take: PATH_CLEAR, WALL_DEPTH, SIGHT_HIDE, FACE_CROP/FACE_OK, and per-shot
  flicker. FACE_CROP counts frames where a pony's body is in the picture but her face is cut by the frame edge.
- ENCOUNTER BLOCKS (game/encounters/staging.gd): establish, close, ots, insert, two_shot, all placed from her spot and
  yours on one side of the line, plus play() that clears every sight line. First scene built from them:
  Fluttershy "Um... hi." (game/encounters/scenes/fluttershy_hi.gd). A line with no recorded take plays as a caption
  with a silent mouth envelope until her voice is picked.
- Independent review r3 (frames only) drove take 3: Derpy's crash kept in frame, a real splat on her side with a
  scramble up on camera, letters each at their own height (stamps blinked where two shared one), her face in the last
  shot; Maud's offered rock slides in from your side, the repeated close-up became an over-the-shoulder, dead air cut
  (36 s to 32 s), and she turns to Boulder at the end.
- Guide-trail motes (the player's wayfinding sparkles) are hidden in every staged scene: they were the pink sparkle
  by Maud's hooves.

### 2026-12-16 (day): review r5, Rainbow Dash, voice training
- SPLAT POSE (game/encounters/splat_pose.gd), a SkeletonModifier3D blended by influence: legs flung out front and
  back with a wide sideways splay, tail laid flat, chin down. Measured, not guessed: the rig's skeleton faces +Z, and
  a probe scene (encounters/scenes/_splat_probe.gd) holds the pose from the side, front and above. The legs flail
  out during the fall so she lands already spread (r5: she landed standing, then splatted).
- The same modifier with only its neck on is the general "bow the head" tool: Derpy looks down at the letters, Maud
  bows to Boulder (a body pitch did not read).
- Maud: Boulder moved to her far side, hidden behind her forelegs from every land-side camera until the reveal (r5:
  it was in plain view from the first frame). The rock insert is framed from Boulder's side of the line with a 22
  degree lens so Boulder sits outside it (measured, 30 degrees off the look line).
- Fluttershy: every peek is one shot (she rises inside the close-up, not before the cut); the second peek rises
  higher so the smile clears the hedge, from a different angle; she walks behind the hedge's far end and stops on the
  line beside you, side-on.
- WING OPEN (game/encounters/wing_open.gd): the ReVAmped rigs (Rainbow Dash, Fluttershy) have no spread-wing mesh;
  their rest pose holds the wings out, so the modifier returns the wing bones to rest and flaps them at the base.
- Those rigs also have no eyelid flexes: Rainbow Dash can't be shown asleep with her eyes shut yet, so her nap is
  told by her tail draped over the cloud. Eyelid-bone closing is logged as a gap.
- The stage runs any encounters/scenes/<name>.gd with run(ranch, player, spot, you_dir); a new pony needs no stage
  edit.
- Voice: GPT-SoVITS v2Pro fine-tune, per pony, on PonyPreservationProject clips (tools/voice/scripts/
  sovits_train.py, a headless copy of the web UI's steps). PyTorch's ROCm 7.1 build runs on the RX 9070 XT. Fluttershy
  first: 683 clean clips, 32 minutes.
- Trixie: her horn tip is taken from her rig's rest pose (0.42 above the middle of her eyes, a touch forward) and
  carried by the Head bone; a skinned mesh's box is not in world space (t2 put the glow beside her head).
- Octavia: a plain music stand turned to face you, with staves on the sheet so the insert reads as music, not a
  grey screen. Her panic is two too-fast blinks under a deadpan face.
- Derpy's mailbag (game/encounters/mailbag.gd): leather saddlebags on bone Chest1 whose flaps burst open as the
  letters fly; the letters used to come out of nothing.
- Voice pick for Fluttershy's "Um... hi.": the trained model's anxious-mood take that speech recognition hears as
  exactly "Um, hi." (the short line is so soft that half the takes are misheard). Placeholder until the owner picks.
- Rainbow Dash's voice: 647 clean clips, 32 minutes, random over all moods (seed 7), same recipe as Fluttershy.

### 2026-12-16 (evening): after the owner's take-4 picks (docs/playtest-2026-12-16-cinema.md)
- Order: picked voice takes in; Trixie's real show line + a funnier fizzle; Maud's pause and eyes; then Rainbow Dash
  redo (Derpy-style flight on curves, voice retrained on all her clean audio); then Derpy, Fluttershy, Octavia.
- Trixie's "The Great and Powerful Trixie!" uses her own show clip (the owner asked for the soundbite).

## 2026-12-16: Octavia's bow stays lost; subtitle restyle goes to the owner
- The bow-in-her-mane reveal is cut. Her quest is following the bow's trail (foal, bird, hedge), so the scene must not find it; the owner says players will know what a bow is. The Teen Spirit sheet (owner's easter egg) and the cello stay.
- The owner finds the caption card cheap and AI-made. Seven styles mocked over real frames for them to pick: https://claude.ai/artifact/E4bWEw1brYuWhPY9JadHVA
- Take-5 review page (six finals with the new subtitles, Rainbow Dash old-vs-retrained voice): https://claude.ai/artifact/VnVN1fMQu6vaxhdaMLq4LW

## 2026-12-17 (overnight): take 6 and Rainbow Dash's face
- Take-6 review page (all take-5 notes, 1080p, clips end with the cutscene, voice shortlist): https://claude.ai/artifact/TYsRdzME6m1teCEKVbTW3v
- Rainbow Dash's lips: her pack's DEF_Jaw bone moves only her tongue (forced open, it dropped below her chin). Her
  pack does have mouth and lid shape keys, driven from bones and dropped by export_apply under a Subsurf. The
  exporter's new --face-map bakes the Subsurf and writes them as the acting layer's flexes: JawOpen = JawDown and
  both lip keys scaled up (JawDown alone is 2 mm at speech levels), CloseEyes = the top and middle lid keys on body
  and lashes. She now talks, blinks and sleeps with her own lids (docs/pipeline.md has the command).
- Her eye stand-in (coat-colored eye surfaces) stays only while she sleeps: it covers a sliver of eye white under the
  lid and her far iris poking past her nose bridge. Waking now restores the toon eye shader; clearing to null had
  left the raw gray whites in every take since rainbow_v6.
- She wakes to a half-lidded glare, not wide eyes: side-on, a wide-open eye was a white disc with the iris on the far
  rim. The shot's camera is 25 cm higher (her mane hung over her eye from below) and she is turned a third toward it.
- Painted-lid ponies (Octavia, Trixie): a fully shut lid now draws the show's closed-eye arc across the lower eye;
  the lash band alone sat on the bottom rim and the blink read as a blank disc.

## 2026-12-18 23:10 -- The Windows playthrough runs on real Windows (winvm), headless
Every GPU route through Proton on this PC fails tonight, and the 16:20 RC (which booted on real
Windows) fails the same way, so the cause is the Proton/vkd3d stack here, not the game: D3D12 aborts
(exit 3), Vulkan on Xvfb cannot present and falls back to D3D12, Vulkan on a rootful Xwayland hangs,
and llvmpipe runs under 3 fps (two hours for the run). Headless under Proton stopped right after boot.
So the gate is playthrough_d13.gd inside the exported FillyRancher.exe, headless, on the winvm
Windows Server VM. Headless skips the twist and end card (ranch._maybe_end_preview needs a display),
so those are proven by the GPU Linux run of the same script (d13_linux5, with the card shot after
its fade), and the Windows build gets a plain boot check for D3D12.

## 2026-12-19 15:30 -- The welcome gates nothing
Marigold's welcome is one bark now (owner 2026-12-18), but it still set the has_scoop flag that every
big find's scene waited for. A steward who walked off before she caught up could stand at Applejack
and get nothing, with no word why. Call: reaching a big find completes the welcome on the spot
(ranch.finish_arrival); the bark still plays if Marigold arrives. Kept the flag rather than
deleting it, because saves and other code read it.

## 2026-12-19 18:05 -- Calls made for the owner before the first play (owner: "can't answer without seeing it")
- Game lengths left as they are; tonight's play decides (bot wins in 6-16 s, people are slower).
- No goal card on the HUD; the compass now follows the friends loop (find, home, Sunny Acres, next gate).
- Twist left as it is; judged from the friends' faces tonight.
- Build released on GitHub (owner: "get build on github"): tag friends-2026-12-19, zip from the exe
  that passed the real-Windows Day 1-3 run and the GPU Linux run with the twist.

## 2026-12-20 -- Lag pass after the first friends play (owner: "pretty freaking laggy ... especially when you got pens full of ponies")
- Measured first (scenes/test/perf_pens.gd, perf_groups.gd): from the pens the map drew ~10 M
  triangles a frame, ~6 M of them RnL props that were one map-wide MultiMesh each (never culled,
  no LODs). Fix: chunk props and ridge trees per square, 70 m draw distance on small props,
  mesh LODs on props_lib/backdrop imports. 9.7 M -> 3.0 M; renders compared ref/lod/low by eye.
- Pens full: 24 penned ponies add ~5 ms CPU on this machine, spread across rendering, skeleton
  modifiers and physics; the existing pony detail tiers already cover far/off-screen ponies.
  Not changed further tonight: the remaining big levers (Jolt physics, threaded rendering) risk
  new crashes on friends' Windows PCs.
- Graphics preset picks itself until the player picks one: integrated GPU starts Low; a slow
  stretch (median < 40 fps for 8 s) steps it down. Never steps up.
- game/assets/converted is untracked: the generate_lods change lives in this machine's import
  files only; re-set it if the RnL import is ever regenerated.

## 2026-12-20 -- playtest round calls (docs/playtest-2026-12-20.md)
- **Racetrack (owner):** any pony can win; faster ponies get better odds. Speed follows the character (Rainbow Dash fastest).
- **Tumble was never removed:** her intro waited on met_fennel + has_scoop, which the friends loop no longer sets, so she never joined while her UI lines stayed. Call: bring her back from Day 1 (meets you in the intro, gives leads), out of the way (no body-blocking, waits outside buildings and cutscenes), so the Day 6 Lottery (owner liked it) lands.
- **Backstory:** Mayor Mare hires you; lost ponies across the valley go to Sunny Acres Homes families. Short skippable intro at the gate, then a guided first loop through the main places, then free roam.
- **Drifters** cut from the friends loop; **Weather Corp hints** light and deniable from Day 1; **camera pitch** opens wider only during sky games.
- **Perf:** coat colors baked (data/coat_colors.json) instead of read back per pony build; casino hall disabled when outside; herd arrivals staggered one per 0.3 s with threaded model loads.

## 2026-12-20 -- the new-game onboarding (fb-intro: D1, D2, D3, D5, C3, C4, M9)
- **Mayor Mare has no model.** None in data/ponies or the converted ponies, so she is a story
  character (data/characters/mayor.tres) built the way Marigold is: the Carrot Top body (the
  curled bouffant is closest to hers, picked from a six-donor lineup) in her canon colors (tan
  coat, silver mane, blue eyes), a book mark (no scroll mark exists). No glasses or collar yet.
  She is a scene actor only: she walks back to town after the welcome and is freed.
- **The welcome** (encounters/scenes/mayor_intro.gd, about 28 s, hold Esc): eight short lines.
  The off note is "Not one pony has ever come back!", said proudly. Derpy is a crash off-screen
  ("...That'll be the mail."), so her own Day 2 crash at the Market stays a big find.
- **The tour** (systems/tour.gd): pens, Sunny Acres, the Market, then the first pony; each place
  gets Tumble's bark when the step starts and a 3.7 s camera beat with her line on arrival. The
  objective card stays hidden (owner 2026-12-18); the compass and Tumble carry it. The first
  pony placed ends it. Old saves never get it (tour_on is set by the intro only).
- **Tumble** joins in the welcome (or whenever the welcome's flags are set), never collides with
  the player, follows at 3.2 m, waits outside under a roof, and is hidden while any cutscene
  plays unless the scene casts her. Her name is on screen only once she is with you.
- **C4/M9 root cause:** a frozen camera rig left the see-through tube and fades applied through
  the scene; Cinematic now releases every rig at the start of a scene.
- **C2 (Derpy):** the wall smash plays on Day 1 when the tour reaches the Market (the player is
  set down south-west of the wall first, so she is in the wide shots); the old sky landing
  never plays in the valley (sky_events.derpy_allowed), only the Rainboom. The Day 2 walk-up
  find stays as the fallback for saves without the tour.

### 2026-12-20 -- Tumble in the pony games (owner request)
Owner: "integrate tumble into some of the mini games somehow if she's there". Call: when Tumble
is following (ranch.tumble_with_you()), she joins a pony game as a helper, never a player:
watches beside you and cheers a win; in hunt games (Rarity's gems, Fluttershy's bunny) she
sniffs toward the target after a few seconds as the show-don't-tell hint; in Dash's race she
runs too and is left behind. Built after fb-games merges (same files).

- **Web installer (2026-12-20, owner request).** Windows players get FillyRancher-Setup-vX.exe (4.4 MB, Inno Setup 7, tools/installer/). It downloads the game as a 7z (441 MB, from 649 MB zipped) from tf2sex.com/fillyrancher/, checks its SHA-256 (baked in at compile time), unpacks with Inno's built-in 7z decoder, and installs per-user (no admin) with Start menu and desktop shortcuts and an uninstaller. Theme: Fluttershy banner and icon cut from the loading art, title in Fredoka, our own "Market Stalls" tune (mute button), pony-flavoured wizard text. Compiled and tested end to end in winvm (tools/installer/winvm_build.ps1: real download, exe hash match, shortcut, uninstaller), because installing Inno under Wine on the PC was refused. The full zip stays on the release as a fallback. Kuma: HTTP HEAD monitor "Filly Rancher download (tf2sex.com)", tag filly-rancher. For a new version: 7z the export, upload to /srv/tf2sex/data/site/fillyrancher/, update the param defaults in winvm_build.ps1, re-run it.
- **Cuter installer, no sound (2026-12-21, owner: "i want the installer to be cuter more pony pics no sound").** The jingle, its Music button and the winmm calls are gone. Every picture is now the game's own ponies: game/scenes/test/installer_portraits.gd renders nine canon ponies (Fluttershy, Rainbow Dash, Twilight, Pinkie Pie, Applejack, Rarity, Octavia, Derpy, Trixie) on a transparent background in the portrait studio's light with their happy faces, and tools/installer/make_art.py composes them on a pastel sky-and-meadow: the banner (Fluttershy big, Twilight and Rainbow Dash peeking over the hill, Pinkie popping up), a Fluttershy badge in the corner of the inner pages, eight friends crowding the welcome page under its text, and a Mane Six photo on the finish page. The page pictures are 24-bit BMPs at 100/150/200% placed by [Code] (picked by ScaleX, shrunk to fit the label width and the space under the text). Banner sizes stay at the 202x386 set the tested build used. Pony faces mirror nothing (each side is its own render), so manes and cutie marks stay canon.
- **In-game updates (2026-12-21, owner request: "have the game prompt for updates ... update and restart itself so we dont gotta reinstall").** A full install is a base (game/build_info.json {"version","base"}). Later releases of the same base ship one cumulative patch .pck (Godot --export-patch against that base's whole-game pack, kept in build/bases/, gitignored), so a fix is KBs to MBs, not the 2.6 GB game. tf2sex.com/fillyrancher/latest.json names the newest version, per-platform patch URL, SHA-256 and size. The title asks once a session (quiet offline or when current) and shows a paper card with Fluttershy: "Version X is here!", Update / Later; Update downloads with a bar, checks the SHA-256, keeps the pack in user://updates/, restarts. systems/updater.gd is the first autoload and mounts the pack in _init, before any other game script loads, so the patched game is what runs; a pack for another base (a newer full install) is deleted. A new base or a change to updater.gd itself offers the installer link instead. Requests run on a worker thread (a loading main thread starved them and they timed out). Proven on a real exported Linux build: 0.1.3 found 0.1.4 on a local server, downloaded the 11 KB patch, restarted itself and ran the patched script; a bad SHA, an up-to-date check and a new base all behave. Release: `tools/release_update.sh base <v>` at a full release, `tools/release_update.sh patch <v> --notes "..." --upload` after. The next full installer (0.1.3) is the first that can update itself; v0.1.2 players need that one more reinstall.
- **Flitter, Milky Way and Night Light come home to the wild (2026-12-22), each with a game off her or his own flank.** Flitter (lake): a ribbon of dragonflies you must not cross on the ground. Milky Way (orchard, night and dawn): riding a rolling milk bottle over strawberries. Night Light (night meadow, dusk and night): his moon swing. The two rides share char_game.gd ride() and player.gd carry_to(): the player is carried by the ride and her stick still leans it.
- 2026-12-22 -- **Visit scenes happen where she lives**: the set goes up in her own pen while you are not looking, the real pony is held on her mark, the film starts from the game camera and hands her back where she stands.
- 2026-12-22 -- **Seagulls**: the tea party still cures Pinkie when you meet her. Once Maud lives here too, Pinkie is found flat-haired again beside a party nopony came to; "You. Flock of Seagulls." is Maud getting her attention, and the poof is for good. No food in her mouth, no rock.
- 2026-12-22 -- **APPLE.MOV**: both lines are the original clip's audio, never to be generated. Carrot Top says the off-screen line at the gate; the REC overlay is gone; Applejack really eats them all.
- 2026-12-22 -- **Visit scenes, second pass**: every one opens on the same glide over the gate; your own pony is whole in the picture or not in it; no pen badge floats in any scene; the last apple is the same apple from the pile, and Applejack lies down for it (her head does not reach the ground standing).

## 2026-12-25: between the big scenes
- human_days.gd plays whole days as a wanderer. "E did nothing", "falling" and "held still" in it are mostly the probe's own blind spots (a menu opened and shut, a bark, a pony's game holding you); read them with the trace.
- E at a pen with somebody in it and nothing else to do says hi (last in the order). It replaces "saddlebag empty" there.
- A trail to a building ends at its door, a trail to a pony within E's reach of her.
- Tumble and loose ponies keep 1.15 m clear of the Market's, Depot's and Farmhouse's doors. The other townsponies are exempt.
- Down in the river gorge a trail to anything past its mouth goes along the water (ranch.gd along_the_river). Elsewhere trails still run straight.
- The E card outlives its offer by 0.4 s, so an edge does not make it blink. Not over a menu or a scene.
- Odd things are 18 now. The eight new ones stand where the wanderer found nothing; they pay once (25 bits), can be done again, and any step ends a pose.
- 2026-12-26, out of your way ("first pony standing in way still"): a townspony you walk into steps ACROSS your line, from 2.3 m, never along it (actors/npc/npc.gd _path_push); Tumble leads from 2 m beside the line to the place, not on it; Carrot Top shows her carrot from the end of the row.
- Cheerilee's post is measured from her blackboard, level with it and past its edge; her show is seen from the class's side and its answer is always the stool on her own side, so that she never crosses the board.
- Nurse Redheart's show begins for whoever is among her things, not only near her. Till then only a poorly bunny and a pool of light before her cart: the picture of what a patient needs comes up when she begins.
- Ground that something else plays on is kept from ponies' games (world/open_ground.gd KEPT): the Dizzitron stood in the middle of one of the FIELDS ponies are sent to.
- A pony held by her own game or a scene no longer walks up to you (actors/pony/pony.gd): the curious ones left their posts at 0.6 m/s and stood in the picture.
- 2026-12-27, the checker: the shield round land not yet bought opens for a scene only when one is truly on, or for a game that has BEGUN near you. It used to be down for 20 s after anything at all and whenever a pony waved within 16 m, so 21 of 24 sides of the closed orchard let you in.
- The things from the show (phoenix perch, looking glass, muffins, hen) stand clear of the fields games are moved to; a test holds them to it.
- The sun pictures wait until the card of a pony coming home is gone: both are at the top in the middle.
- 2026-12-27, the checker: where a pony lives and nowhere has ground for her game, she stands on the nearest of the valley's open places instead (spawner.gd _a_field), and if there is none, on the roomiest spot found and not the first. Lyra was laid out behind an inn: 17 s of her game unseen, never won. The North Meadow marker moved from under the tied-up balloon (no room for a game anywhere in it) to (-59, -27). A canon pony's spot keeps others off only until her scene has been.
- The wave at the beach breaks and drains before anything else can begin there (beach_story.gd _breaks): the "sea goes out" scene used to start again on top of it.
- A pony's game is laid out near her when two grounds are about as good, and when it does have to be farther on she goes ahead to it as you come to her (char_game.gd): she waited for you there and it for you here.
- The lawn behind Sunny Acres holds one thing at a time: a kept pony's story waits while the doll's carts and barrels stand there (want_it.gd), and the doll's morning waits for a story already laid. Rarity's third cloth ("HELP") lay under a market stall and could not be sewn: 28 stitches in 120 s; now 109 in 11 s.
- Where a story wants the ground to itself (Fluttershy's blanket, the doll's morning) no pony's game is put down within 20 m, and who stands there goes home at the change of the hour (spawner.gd story_spots). Aloe's pool lay by the blanket and nothing more came of the bunnies.
- No pony's game is put down where any story of the valley waits for you, either (ranch.gd _story_ground, WAITS_AT). Left as it is: if you are already in a pony's game beside Trixie's cabinet, the show waits till you leave her.
- Tumbleweeds: pushed more or less at the jail, one goes at the jail, and the big one tires of dodging after 12 s of it. A bot that plays late on the keys could not get the fifth in 100 s.
- 2026-12-31, 10:58. On Days 1 and 2 the next goal stands at the top of the screen (task card), and goes back to living in the world from Day 3 on (owner 2026-12-18 "not in a quest line", but a stranger was lost after the first pen). The first pony penned goes to Sunny Acres before the mail calls; the mail notice waits for the tour's end; "That sun again." not on Day 1.
- `./play.sh jump`, F10: 24 stories and 42 games, each checked from a real boot with the townsponies (jumps_probe.gd -- --people). A headless probe without --people has no stories in it at all, and first_minutes.gd does not run headless.
- 2026-12-31, 11:35. Barrels and crates (world/barrels.gd): E comes last of all; the same contents and pay for all three kinds of pony; about 2 bits each; back two days later; only against walls, never by a door or in a gap; nothing that falls out is solid. A scene or a talk that begins while one is held up puts it back. Known and left: at a few spots an earth pony kicks from up to a meter short.
- In a pony's game the E prompt has one fixed place, hearts and name cards are off, and the line at the top may carry a count.
- 2026-12-31, owner: no size cap on the project; be as efficient as can be and leave no lingering files. tidy.sh lost its 130 GB limit and gained the session's temp folder.
- 2026-12-31. No autoload may stand above Updater in project.godot: whatever loads before the patch is mounted stays at the base version for good (proved with a small project). The friend's log starts with the ranch instead.
- 2026-12-31. Under the pause menu every timer of the world stands still, but three in ranch.gd: the one before your eyes open in the morning (the new day's card holds the world by then), the counter that closes itself, the camera's wait for the toasts.
- 2026-12-31. The third of the first tasks is "Find a pony a home", not "Sell a gem" (nothing in the first hour asks for a gem; its coin glowed on after the pony was homed). Old saves are turned over when loaded. The bag's places show pony heads (rarity shapes gone from it), "Pantry" is "Food" and hidden at 0, Sunny Acres is a sun on the compass. The goal says "Go to a pony with a heart": every pony you can win has one.
- 2027-01-01: THE THREE EMPTIEST STRETCHES: nothing built. Days 2, 5 and 9 lived by human_days.gd --pace: longest gaps 96, 33 and 50 s, no "dull" in any. The 96 s (Day 2, dusk) were the test player standing on one spot by Berry Punch, with Starlight already sent to them; that evening has the cart, the slumber party and the small night things. FEATURE FREEZE from here (the areas helper's two improvements each were begun before it).
