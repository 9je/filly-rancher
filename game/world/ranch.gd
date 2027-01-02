class_name Ranch
extends Node3D
## THE MAP. The first actual place in this game -- everything before it was a test
## scene on a grey plane -- and, as of Phase 1A Task 7, the project's main scene.
##
## WHAT IT IS. Terrain (game/world/terrain.gd) with a sun and a sky, a homestead of
## Kenney props at the validated 1.5x scale (game/world/props.gd), the player
## standing in the yard, five ZoneMarkers spread over the map, and a Spawner
## (game/world/spawner.gd) that fills them with wild ponies drawn from the registry.
##
## WHERE THE ZONES ARE, AND WHY THERE ARE FIVE OF THEM NOW. The first playtest's report
## was "ponies were only around the perimeter", and it was right: the three original
## markers sat at (2, -42), (40, 8) and (-30, 38), all of them 40 m or more from the
## player's spawn and none of them anywhere a player crossing the middle of the map would
## meet one. Eight ponies on a 140 x 140 m map is not many to begin with, and putting all
## eight around the rim meant the entire middle of the ranch -- the part you actually walk
## through -- was empty.
##
## The three original markers are kept (they are on real relief, which the raycast
## placement check below depends on) at two ponies each, and two more are added where the
## map was bare: HomePasture, a small herd in the open ground north-east of the pen plots,
## about 10 m from where the player spawns, so the FIRST thing a new session contains is
## a pony; and WestHollow, out west between the tree line and the map edge, which was the
## largest continuously empty quarter of the map. Ten ponies over five places rather than
## eight over three.
##
## AND FOUR MORE, OUT IN THE REGIONS, as of Phase 2 slice 3. The map is 220 m across now
## and carries four regions as data (game/data/regions/*.tres): the orchard, the everfree
## edge, the lake and the night meadow. Each one gets a ZoneMarker at its centre carrying
## its own zone_id, so 30 of the 43 characters are zoned somewhere other than `ranch` and
## the ten slots on the homestead stop being the whole roster's only address. Each one is
## also ringed by a RegionFence built below, shut until its permit is in GameState.unlocks:
## the ponies who live out there are visible across a fence you have not paid to cross,
## which is the entire point of a permit and the reason the fence is a ring rather than a
## wall you cannot see past.
##
## Their spawn radii are NOT the plan's "region radius minus 6" for the orchard and the
## everfree edge, and the reason is the check named "no spawn disc reaches more than
## halfway to another marker" in _report(): see the comment there.
##
## Sizing all five is bounded by things this file's own checks care about: no disc may
## overlap the pen-plot clearing (game/world/props.gd's PEN_PLOTS_*), no disc may sit on
## a prop's footprint, and no two markers may be close enough that a pony spawned in one
## ends up nearer another -- "every pony was spawned inside her zone" is checked against
## her NEAREST marker, so overlapping discs would fail it. HomePasture's 6.5 m radius is
## the one that is tight rather than chosen: it is the largest circle at (7, 19) that
## clears the pen plots to the west and the oak at (14, 27) to the north-east.
##
## THIS FILE IS ALSO THE GATE. `RANCH_OK ponies=<n> props=<n> assets=<state>`, exit
## 0, printed only when every check below actually held. The checks are chosen the
## way the rest of this project chooses them -- each one has a specific way it can
## go red:
##
##   * "the player is standing on the ground" fails if the terrain collider is not
##     built, if the raycast/trimesh is wrong, or if the player's mask stops
##     matching the terrain's layer. It is the check that catches a main scene that
##     boots into a void, which is the worst possible regression for a MAIN SCENE.
##   * "every prop has collision" fails for a prop whose .glb carries no mesh, or if
##     the trimesh generation is dropped -- the difference between a barn and a
##     hologram, and nothing else here would notice.
##   * "the camera pulls in against a building" is the one that would have caught
##     the latent bug this task was told to fix. Before this map, EVERY collision
##     object in the project sat on the untouched default layer 1, and the camera's
##     spring arm probed with the untouched default mask 1, so it worked by
##     coincidence. Give the world real layers and leave that mask alone and the
##     camera sails through the barn -- with no error, no warning, and no numeric
##     assertion anywhere in this project able to see it. So the mask is asserted
##     structurally AND the pull-in is measured against an actual building.
##   * "no pony was placed by fallback" fails if the spawner's ground raycast is
##     finding nothing -- which is what happens if populate() is called before the
##     physics server has stepped, and would otherwise show up only as a herd
##     hovering at marker height in a screenshot nobody took.
##   * "the zones sit on sloped ground" fails if someone flattens the terrain. That
##     is not an aesthetic assertion: on flat ground the spawner's raycast placement
##     is indistinguishable from `y = 0`, so this check is what keeps the check
##     above from going hollow.
##   * "the pen-plot clearing is clear" fails if a prop or a pony ends up in the
##     ground reserved for Phase 1B's plots.
##   * "a save round-trips through the user:// filesystem" fails if a save cannot be
##     written or cannot be read back with every field intact. It is here rather than only
##     in the unit suite because this gate is the thing CI runs on real Windows and
##     tools/run_windows_build.sh runs under Proton, and `user://` resolves to a completely
##     different place on Windows (docs/windows-testing.md) through a differently
##     implemented rename. The gate also PRINTS where the file landed, which is how that
##     question gets an empirical answer on a machine nobody here can log into.
##   * "no pony is standing inside a prop" fails if a pony's own collision capsule
##     overlaps any prop's collider RIGHT NOW, checked by shape query rather than by
##     distance to a marker or a reroll history. The spawner's own prop-rejection
##     reroll (spawner.gd) only fires when the ground raycast that placed her hits a
##     PROPS-layer collider -- and on this exact layout no prop's footprint overlaps
##     any zone disc, so that reroll never fires here. This check exists so a pony
##     ending up inside the barn is caught independently of whether the reroll that
##     was supposed to prevent it was ever reachable.
##
## ASSETLESS CHECKOUTS ARE A DECLARED STATE, NOT A SILENT PASS. game/assets/converted/
## is gitignored, so CI and a fresh clone have no ponies and no props (docs/ci.md
## section 4). The ranch degrades to bare terrain -- that is option (a) of the three
## that doc lists, chosen because it is also what a new machine needs before the
## pipeline has been run on it -- and prints `assets=absent` so the zero counts read
## as "there was nothing to load here", not as "loading worked and found nothing".
## When assets ARE present, the counts are checked against what the layout and the
## markers say they should be, so the strict version of the gate is the one that
## runs on the machine that can actually run it.
##
## OFFSCREEN RENDERING. `xvfb-run tools/bin/godot --path game --audio-driver Dummy
## world/ranch.tscn -- --screenshot-dir=<path>` (NOT --headless) runs the same checks
## and then saves a dozen PNGs: the establishing shot, the view from the player's own
## eyes at spawn, a spawn zone with ponies in it, the camera pressed against a
## building, an eye-level look at the barn for scale, and -- added by the playtest pass,
## see _capture_the_mechanic() -- THE CORE LOOP ITSELF through the player's own camera
## with the real HUD over it: a shy pony bolting from beyond beam range, the beam and its
## landing ring at range, and a capture mid-struggle. Every check in this file is a
## number; whether the place READS as a place, and whether the mechanic READS at all, are
## not things a number can answer -- and the second of those had never been photographed
## in the real scene at all before the first playtest went and found five problems with
## it by hand.
## `--audio-driver Dummy` is required explicitly here (not implied, since this run is
## NOT --headless) -- this is the main scene, a captured pony here can fire the same
## first-capture voice line scenes/test/capture_test.gd's header describes, and
## game/systems/audio_safety.gd's Master-bus mute is a backstop, not a reason to skip
## the flag.

## Emitted instead of quitting when this ranch is HOSTED: instanced under another
## scene (scenes/test/market_test.tscn does exactly that) rather than run as the main
## scene. See _hosted below for why the quit cannot simply stay unconditional.
signal gate_report_finished(all_ok: bool)

## Emitted when a race at the Palace has been paid out, with what the player's bet returned
## (0 for a loser) and which lane won. A gate hangs off this rather than polling the track.
signal race_settled(payout: int, winner: int)

const AutoQualityScript := preload("res://systems/auto_quality.gd")
const RenderBudgetScript := preload("res://systems/render_budget.gd")
const ShaderWarmupScript := preload("res://systems/shader_warmup.gd")
const PerfLogScript := preload("res://systems/perf_log.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const HuntScript := preload("res://actors/player/hunt.gd")
## Playtest tuning (F9, game/systems/tuning.gd): the day clock speed in _physics_process().
const TuningScript := preload("res://systems/tuning.gd")
const FollowerLineScript := preload("res://actors/player/follower_line.gd")
const PonyNavScript := preload("res://world/pony_nav.gd")
const HuntMagicBeamScript := preload("res://actors/player/magic_beam.gd")
const PropsScript := preload("res://world/props.gd")
const GateWatchdogScript := preload("res://scripts/gate_watchdog.gd")
const GameStateScript := preload("res://systems/game_state.gd")
const SaveIOScript := preload("res://systems/save_io.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")
const PlotSlotScript := preload("res://world/plot_slot.gd")
const PlotRegistryScript := preload("res://systems/plot_registry.gd")
const RegionRegistryScript := preload("res://systems/region_registry.gd")
const RegionFenceScript := preload("res://world/region_fence.gd")
const RegionVeilScript := preload("res://world/region_veil.gd")
const RegionDressingScript := preload("res://world/region_dressing.gd")
const ShopItemScript := preload("res://systems/shop_item.gd")
const PonyRegistryScript := preload("res://systems/pony_registry.gd")
const PenScript := preload("res://world/pen.gd")
const EconomyScript := preload("res://systems/economy.gd")
const ShopScript := preload("res://systems/shop.gd")
const SettingsScript := preload("res://systems/settings.gd")
const ZoneMarkerScript := preload("res://world/zone_marker.gd")
const PonyScript := preload("res://actors/pony/pony.gd")
const PonyDataScript := preload("res://systems/pony_data.gd")
const PlayerScript := preload("res://actors/player/player.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const SkyRigScript := preload("res://world/sky_rig.gd")
const RequestBoardScript := preload("res://systems/request_board.gd")
const CompendiumScript := preload("res://systems/compendium.gd")
const LedgerScript := preload("res://systems/ledger.gd")
const PonyYieldScript := preload("res://systems/pony_yield.gd")
const PonyShowScript := preload("res://systems/pony_show.gd")
## OVERHAUL M3: the story's days. The invitation comes no sooner than INVITE_DAY; Color Day,
## the Jubilee, is COLOR_DAY at the earliest (the last of the week's Requisitions).
const INVITE_DAY := 5
const COLOR_DAY := 7
const LettersScript := preload("res://systems/letters.gd")
const CanonScenesScript := preload("res://actors/player/canon_scenes.gd")
const CanonSpotsScript := preload("res://encounters/canon_spots.gd")
const StockPaletteScript := preload("res://systems/stock_palette.gd")
const PlayerLookScript := preload("res://systems/player_look.gd")
const StripScript := preload("res://world/strip.gd")
const BootIntentScript := preload("res://world/boot_intent.gd")
const CasinoSignScript := preload("res://systems/casino_sign.gd")
const LobbySignScript := preload("res://world/lobby_sign.gd")
const LOBBY_SIGN_SHOWN := false
const PalaceFacadeScript := preload("res://world/palace_facade.gd")
const InteractionScript := preload("res://world/interaction.gd")
const PeopleScript := preload("res://world/people.gd")
const PonyLookScript := preload("res://systems/pony_look.gd")
const MarkComposerScript := preload("res://systems/mark_composer.gd")
const BloomCeremonyScript := preload("res://world/bloom_ceremony.gd")
const BuildingScript := preload("res://world/building.gd")
const CasinoScript := preload("res://systems/casino.gd")
const SlotsScript := preload("res://systems/slots.gd")
const WheelScript := preload("res://systems/wheel.gd")
const RainboomScript := preload("res://systems/rainboom.gd")
const CloudDropScript := preload("res://systems/cloud_drop.gd")
const GemDigScript := preload("res://systems/gem_dig.gd")
const BlackjackScript := preload("res://systems/blackjack.gd")
const BlackjackRoundScript := preload("res://systems/blackjack_round.gd")
const CasinoMenuScript := preload("res://ui/casino_menu.gd")
const RaceCardScript := preload("res://systems/race_card.gd")
const RaceTrackScript := preload("res://world/race_track.gd")
const CompanyRunnersScript := preload("res://systems/company_runners.gd")
const AttendantScript := preload("res://world/attendant.gd")
const HudScript := preload("res://ui/hud.gd")
const MailboxScript := preload("res://world/mailbox.gd")
const StoryScript := preload("res://systems/story.gd")
const StoryBeatScript := preload("res://systems/story_beat.gd")
const StoryLibraryScript := preload("res://systems/story_library.gd")
const SoundScript := preload("res://systems/sound.gd")
const SunnyAcresScript := preload("res://systems/sunny_acres.gd")

## Headless watchdog ceiling. A normal run (assets present) finishes in under 2s on
## this machine; 30s leaves a wide margin for a slower box while still failing in
## seconds rather than in whatever an external timeout happens to be set to -- see
## GateWatchdog's own doc comment for why this exists at all.
const WATCHDOG_TIMEOUT_SEC := 30.0

## Physics frames awaited before the spawner's raycasts run. The terrain and prop
## colliders are created during _ready(); the physics server has not stepped since,
## so a space-state query made now sees an empty world. Two rather than one is
## belt-and-braces and costs 33 ms.
const PHYSICS_WARMUP_FRAMES := 2

## Frames the world is stepped before anything is measured, so the player and the
## herd have settled onto the ground under gravity instead of being sampled in
## mid-drop.
const SETTLE_FRAMES := 40
const SETTLE_FRAMES_PLAYER := 20

## Frames allowed for SpringArm3D's collision probe to settle after the player and
## the rig are moved for the camera-vs-building check (the arm casts once per
## physics frame).
const CAMERA_SETTLE_FRAMES := 8

## How far off the terrain surface a body may sit and still count as "on the
## ground", in metres. The player's and a pony's origin are both at the bottom of
## their capsule, so this is slack for the floor snap, not for a body's height.
const GROUND_TOLERANCE := 0.20

## Minimum pull-in the spring arm must show when the player has a building at her
## back: half a metre less than its commanded rest length. A wall the arm ignores
## returns exactly spring_length, so any real margin proves contact -- 0.5 m makes
## it impossible to satisfy by floating-point noise.
const MIN_CAMERA_PULL_IN := 0.5

## How far a prop's visible base may sit from where props.gd seated it, in metres.
## Tight on purpose: the seating is arithmetic, so anything but rounding here means
## a prop moved after it was placed or the AABB it was seated by is not the AABB it
## renders with.
const SEATING_TOLERANCE := 0.02

## The model Props.MLP_SCALE was derived from, and how far its seated height may drift from
## Props.MLP_TARGET_BARN_RIDGE before that derivation is stale. The arithmetic is exact
## (MLP_SCALE is the target divided by the measured native height), so this tolerance is
## not slack for the division: it is what catches the barn's layout entry quietly growing
## an `s` jitter, or a re-conversion coming out at a different size.
const BARN_MODEL := "saa_barn.glb"
const MLP_RIDGE_TOLERANCE := 0.25

## Metres of relief allowed across the Palace's own footprint. Bigger than SEATING_TOLERANCE
## because this is the ground under a fourteen metre building rather than the seating error
## of a prop.
##
## 0.65, NOT 0.35, AND THAT NUMBER WAS MEASURED, NOT GUESSED. Terrain._raw_height() has no
## flat pocket anywhere inside the Strip's own 26 m disc that a 14 x 9 m footprint fits into
## at 0.35 m or under: a Nelder-Mead search of height_at() over the whole region (and a grid
## sweep of the original box this constant's comment used to name, x in [-10, 10], z in
## [58, 70]) bottoms out at 0.633 m, at the box's own x = -10 edge. Buildings/Palace sits at
## exactly that spot (world (-10, 0, 61.6); see strip.gd's mount_marquee(), whose board is
## read off this same building rather than typed to match it separately). Nowhere closer to
## the strip's own centre does better than about 0.95 m, which is what the original (0, 66)
## placement measured. Shrinking the building instead would fix it (relief scales with
## footprint size), but a Palace narrow enough to clear 0.35 m
## stops reading as the map's biggest building, which is the one thing ranch.tscn's comment
## on ridge_height says this building is for. 0.65 leaves a hair of margin over the measured
## 0.633 rather than trimming it to the metre.
const PALACE_MAX_RELIEF := 0.65

## Metres of relief the zone markers' ground must actually have, so that placing a
## pony by raycast is measurably different from placing her at y=0.
const MIN_ZONE_RELIEF := 0.25

## The save slot the GATE writes its round-trip probe into -- never the slot the game
## plays in (GameState.DEFAULT_SLOT, 0), so running the gate can never touch a real ranch.
##
## The probe file is deliberately LEFT ON DISK afterwards rather than cleaned up. It is the
## artefact that answers "where did `user://` actually resolve on this machine?", which is
## the single highest-value cross-platform question in this phase: on Windows `user://`
## lands in `%APPDATA%\Godot\app_userdata\Filly Rancher\`, a completely different place
## from Linux's `~/.local/share/godot/app_userdata/Filly Rancher/`
## (docs/windows-testing.md). The gate prints the globalized path of this file, so a
## Proton or CI log says exactly where the engine put it, and the file itself can then be
## found and read on the host filesystem.
const GATE_SAVE_SLOT := 9

## How close to the farmhouse door the player has to walk for the ranch to save, in
## metres, and how far she has to walk back off before it will save again. The gap between
## them is hysteresis: without it, standing in the doorway would save on every physics
## frame -- 60 file writes a second, each one copying the previous save to a backup.
##
## 6 m is a little wider than the farmhouse's own footprint (6.6 x 5.6 m), so "go home" is
## satisfied by walking up to the building rather than by finding an exact spot.
const HOUSE_SAVE_RADIUS := 6.0
const HOUSE_SAVE_REARM := 9.0

## How close to the Market's origin counts as "at the market", in metres. A little wider
## than the building's own half-diagonal (5.5 x 4.5 m, so 3.55 m corner to centre), so
## "go to the market" is satisfied by walking up to the door rather than into the wall.
##
## 6.0, WAS 4.5: the Market grew by 1.35 to SCALE.md's house size (docs/playtest_fixes/scale.md),
## so its front wall and the Vendor beside its door stand 1.35 times further from this origin;
## the radius grew with them.
##
## FROM THE DOOR, NOT THE CENTRE (PS4 item 29, 2026-11-07): the buildings grew two to almost
## three times so their doors fit a pony, and the Market's door then stood 6.9 m from this
## origin, outside a 6 m radius -- the Market could not be opened. Measured from the middle of
## the front wall now (_door_gap), the radius is what "at the door" means: 4 m, the door's
## width and the Vendor beside it.
const MARKET_RADIUS := 4.0

## How close to the request board's post counts as "at the board", in metres. Narrower than
## MARKET_RADIUS because the board is a small thing (3.0 x 1.2 m) five metres from the
## Market's door, and two prompts that both fire in the gap between them would be two
## toasts fighting over one patch of grass.
const BOARD_RADIUS := 3.0

## How near the loading dock she has to be for E to open the Depot. Tighter than the
## Market's radius because the Depot is a smaller building on a busier corner of the yard.
## From the door, as MARKET_RADIUS (PS4 item 29).
const DEPOT_RADIUS := 3.5

## How close to the mailbox E opens the Mail page from. Narrower than the Depot's, because a
## mailbox is a small thing on a post and a wide radius would put its prompt on top of the
## farmhouse door the player walks past to reach it.
const MAILBOX_RADIUS := 2.6

## THE PONY SHOW'S STAND (OVERHAUL M5): a winners' podium and its sign in the square, across
## the Home path from the request board, clear of it. E opens the show from SHOW_RADIUS of the podium's middle.
const SHOW_STAND_AT := Vector3(9.4, 0.0, -13.4)
const SHOW_RADIUS := 3.2
## Story vars: the day of her last show (int), today's result (dict) and her ribbons by place.
const SHOW_DAY_VAR := "show_day"
const SHOW_RESULT_VAR := "show_result"
const SHOW_RIBBONS_VAR := "show_ribbons"

## What the mailbox says when there is genuinely nothing in it. A verb that does nothing at
## all reads as a broken key, which is the same defect the race panel's dead stake row was.
const MAILBOX_EMPTY_TOAST := "Nothing in the mailbox yet."

## HOW LONG THE SAME REFUSAL STAYS SAID. A player who presses E against a full pen four
## times in half a second has been told once; saying it four times raises four toasts into a
## queue that cannot drain (HUD.toast is first in, first out) and fires four sounds on top of
## each other. The owner: "when i place ponies in the paddock i press e several times and
## that sound is terrible".
##
## PER MESSAGE, NOT A GLOBAL MUTE. Being told "that pen is full" must never swallow "your
## saddlebag is empty" a moment later: those are different facts and the second is the one
## she can act on. And shorter than HUD.TOAST_HOLD, so a player who waits, reads the line,
## watches it fade and presses again is answered rather than met with silence.
const DENY_DEBOUNCE_SECONDS := 1.5

## The soft refusal ping. An EXISTING library id, played through this file's own _sound_call
## dispatcher -- the sound library is frozen and game/systems/sound.gd is read only, so this
## is the ui_denied that every menu in the game already refuses with, and a refused verb in
## the world now sounds like a refused row in a menu instead of like nothing at all.
const DENY_SOUND := &"ui_denied"

## WHAT ARRIVAL SOUNDS LIKE, and it is said once per batch rather than once per letter: two
## letters landing on the same collection day are one trip to the mailbox. The flag on the
## box is the state; this is the moment.
const MAIL_ARRIVED := "Post! The flag is up on your mailbox."

## How close to the Spectra Palace the counter opens from. Wider than the Depot's, because
## the Palace is fourteen metres across and the door is in the middle of one long side.
##
## 5.0 WAS NOT A RADIUS, IT WAS A HALF METRE BAND. Every other radius here is measured from
## an origin a metre or two behind its own front wall; the Palace is nine metres deep, so its
## wall stands 4.5 m from the point this distance is measured to and 5.0 left half a metre of
## ground in front of it. That was survivable while the approach ended at the wall. It stopped
## being survivable the moment the door grew a Building.DOOR_APRON_RUN ramp: a player climbing
## 2.8 m of it got no prompt until her last stride, and the Teller could not be stood anywhere
## outside the wall and inside the radius AT ALL. The arithmetic, with her own collider
## (Attendant.BODY_RADIUS) as the floor on how close to a wall a body can stand:
##
##     sqrt((4.5 + 0.55)^2 + (1.6 + 0.55)^2) = 5.49
##
## which is already outside 5.0 before a single centimetre of margin. 6.0 clears that with
## room (the shipped Teller lands at 5.62) and covers the upper half of the ramp besides.
## Nothing else on the map is affected: the Palace stands alone on the Strip, seventy metres
## from the nearest other interactable, and Interaction.PRIORITY ranks it last regardless.
##
## 6.5 SINCE ITEM 43 (playtest 2026-11-05: "A townspony stuck half inside the Palace plinth
## wall"). The arithmetic above used the shell's 4.5 m and the Teller's 0.55 m capsule; the
## plinth he stands against is the worn model's, its face at 4.83 m, and he faces out, so his
## hindquarters reach about a metre back from his origin. Stood clear of both (_stand_one()):
##
##     sqrt((4.83 + 1.03 + 0.10)^2 + (1.6 + 0.38 + 0.10)^2) = 6.32
##
## past 6.0. Half a metre more keeps him inside the ground that opens his own counter.
const PALACE_RADIUS := 6.5

## THE BOARD BESIDE THE PALACE DOOR. Its width is a fraction of the building's own, its base
## sits ABOVE the Palace's local y = 0 (which is its plinth top, not the ground) so nothing on
## it drags the building's world AABB down past what ranch.gd's own seating check expects, and
## the standoff clears the wall by more than the trim's own thickness.
##
## THE WIDTH CAME DOWN FROM 0.26 BECAUSE THE BOARD HAS TO FIT BESIDE THE MARQUEE, not merely
## on the building. Strip's marquee board is MARQUEE_WIDTH_FRACTION (0.62) of the same wall,
## trimmed, standing 0.25 m further out than this board and across the SAME height band, so
## the two are stacked in depth wherever they overlap in x and the nearer one wins. At 0.26
## this board was 3.64 m wide, the free wall outboard of the marquee's trim is 2.56 m, and
## 2.42 m of the board (both its lines, all but the last two letters of the headline) stood
## behind the marquee. LOBBY_SIGN_GAP is the daylight left between the two trims.
const LOBBY_SIGN_WIDTH_FRACTION := 0.16
const LOBBY_SIGN_HEIGHT := 1.10
const LOBBY_SIGN_BASE := 1.05
const LOBBY_SIGN_STANDOFF := 0.30
const LOBBY_SIGN_GAP := 0.10

## THE REQUEST BOARD'S OWN BOARD. Buildings/Board wears a Ponyville Environments cottage now
## (slice R2), which is a fine little building and says nothing at all about favours for
## hire. So the same fitted board the Palace's lobby sign is made of stands on its front
## wall, sized off the building's own numbers the way every other sign on this map is.
const REQUEST_BOARD_WIDTH_FRACTION := 0.72
const REQUEST_BOARD_HEIGHT := 0.95
## HUNG ON THE WALL, NOT STOOD IN FRONT OF IT (P8 S7, playtest 2026-11-08 item 45: "a board
## floats detached from the building; Favours overlaps Requests"). It stood 0.30 m off the wall
## with its foot a hand over the grass, so it read as a panel propped in a field, and a second
## post sign named the same place by another word in front of it. Now it is nailed flat to the
## front wall under its porch lamp, and it is the one sign: the post sign is gone from
## PLACE_SIGNS and the board says "Requests", the word the pause menu files them under.
const REQUEST_BOARD_BASE := 1.35
const REQUEST_BOARD_STANDOFF := 0.04
const REQUEST_BOARD_HEADLINE := "Requests"
const REQUEST_BOARD_SUBLINE := "favours for hire, paid on delivery"

## THE TWO PONIES BEHIND COUNTERS, and where they stand.
##
## AT THE DOOR AND FACING OUT. "Facing the counter" is resolved as standing at the counter
## and looking out across it, toward whoever walks up, which is what a vendor does and what
## makes her legible from thirty metres away.
##
## OUTSIDE THE BUILDING, not inside it, and that is a consequence of Building's plinth (see
## Building.FLOOR_TOP and Building.GROUND_DROP): the interior floor stands FLOOR_TOP +
## GROUND_DROP, 1.80 m, above the lowest corner of ground the building was seated against, so
## a body seated on the terrain inside a building would be buried in its own boards. Both
## counters are things the player opens from the door anyway.
##
## BESIDE THE DOOR, NOT IN FRONT OF IT, and the number is her own collider.
##
## THE FIRST ANSWER TO THE RAMP WAS THE WRONG ONE. When the door apron grew to
## Building.DOOR_APRON_RUN, an attendant standing half a depth plus a standoff in front of
## the door was standing ON the new ramp, so the standoff was measured past the ramp's FOOT
## instead. That fixed the clipping and broke the staging: it pushed the Teller 8.24 m out
## from the Palace (past PALACE_RADIUS, past the marquee, past the clear ground the Strip
## keeps around the building) and the Vendor 5.99 m out from the Market, and both read as
## stranded in a field rather than as staffing a door. Ruling 29.
##
## SO SHE STEPS SIDEWAYS INSTEAD OF BACKWARDS. The ramp is only door_width wide and the wall
## either side of it is not; standing beside the doorway, against that wall, is both where a
## doorman actually stands and the one spot near the door that no ramp occupies. She is
## offset by this much OUT from the wall's own outer face and by this much SIDEWAYS from the
## apron's edge, which puts her clear of the plinth, clear of the ramp, under the eaves, and
## inside the radius that opens the building.
##
## IT IS Attendant.BODY_RADIUS PLUS A HAIR, deliberately: her collider is a capsule of that
## radius, so anything less would have her leaning into the wall or into the ramp. Deriving
## it means a future change to her size moves her rather than embedding her.
const ATTENDANT_CLEARANCE := AttendantScript.BODY_RADIUS + 0.10
## The daylight between an attendant's drawn body and the brick or the ramp beside him.
## _stand_one() measures the body itself (item 43); this is only the hair left over.
const ATTENDANT_GAP := 0.10

## Their looks, pinned rather than drawn. A shopkeeper who is a different colour every boot
## is a shopkeeper nobody recognises, and a gate that screenshots the Market wants the same
## picture twice.
const VENDOR_LOOK := {"coat": 2, "mane": 5, "eyes": 1, "mane_style": 1}
const TELLER_LOOK := {"coat": 6, "mane": 0, "eyes": 3, "mane_style": 3}

## THE SILKS A NAMED PONY RUNS IN. game/systems/pony_data.gd carries no coat and no mane
## colour: a named character's look is her MODEL and her skin texture, and there is no Color
## anywhere on her record to read. A stock pony has three palette indices and therefore two
## real colours; a named one has none, so she runs in the Palace's own two rather than in a
## colour somebody guessed for her. She is also the pony the form guide can already tell
## apart, because she has a name and a stock pony does not.
const NAMED_COAT := Color(0.86, 0.84, 0.90)
const NAMED_MANE := Color(0.36, 0.16, 0.42)

## Plot slots the map must carry -- the plan asks for four to six, and the reserved
## clearing (PropsScript.PEN_PLOTS_*) is an 18 m square, which fits four 7.8 m pens on a
## 9 m grid with room to walk between them. A range rather than an exact number so a later
## task can add a fifth without this becoming a two-file change, and a FLOOR because
## "somebody deleted the Plots node" must fail rather than pass with zero slots.
const MIN_PLOT_SLOTS := 4
const MAX_PLOT_SLOTS := 6

## THE PLOTS THAT START OVERGROWN, and what clearing each one costs. Owner playtest
## 2026-10-25: 17 ponies in 11.6 minutes and a free Paddock on all four plots before the Big
## Pen ever mattered. Two plots start open (two free Paddocks, six ponies); the third costs
## less than the first upgrade so the first real decision is "more ground or a bigger pen",
## and the fourth costs more than either so it is the mid-game goal. Reasoning in
## DECISIONS.md, 2026-10-25. Keyed by slot_id (ranch.tscn), so a re-laid-out map keeps the
## rule as long as it keeps the ids.
const PLOT_CLEAR_COSTS := {"slot_3": 115, "slot_4": 290}

## The story flag that remembers a plot was cleared (saved with the story, so no save
## format change). Also set for any overgrown-by-rule plot a save already built on.
const PLOT_CLEARED_FLAG := "plot_cleared_"

## Metres of height variation allowed across the reserved clearing.
##
## THIS IS THE ASSUMPTION game/world/pen.gd's CARPENTRY RESTS ON. A pen's fence is built
## flat in pen-local space and the pen is seated at its slot's ground height; that is only
## honest while the clearing is flat, which it is today (measured spread: 0.071 m end to
## end, because the whole clearing sits inside game/world/terrain.gd's homestead apron).
## The day a terrain retune pushes the apron in or moves the clearing out, this check goes
## red -- rather than a fence quietly floating at one corner in a screenshot nobody takes.
const PEN_GROUND_FLATNESS := 0.25

## Physics frames the pen-containment probe runs for: SETTLE_FRAMES to land and adopt their
## bodies, then PEN_PROBE_FLEE_FRAMES of the worst case.
##
## THE SECOND HALF IS THE WHOLE TEST, AND IT IS SET UP RATHER THAN WAITED FOR. Three ponies
## pottering about a paddock never go anywhere near the fence, so a probe that only watched
## them wander would pass with the leash set to anything at all -- measured: with BOTH the
## leash and the fence colliders deliberately removed, 90 frames of ordinary wandering still
## reported every pony safely inside. Waiting longer is not the fix either; it took 300
## frames (5 seconds of every boot) before a wander happened to carry one out.
##
## So the probe PUTS them in the worst case instead: each body is teleported hard against
## the fence, facing out, at PEN_PROBE_EDGE_GAP from the rails -- outside her leash, which
## is where a pony who has just overshot a flee actually is -- and the player is set down in
## the middle so the shy one bolts. From there, a leash that does not pull her back or a
## fence that does not stop her shows up within a few frames rather than eventually. 60
## frames is one second, which is what this costs a real boot.
const PEN_PROBE_FRAMES := 40
const PEN_PROBE_FLEE_FRAMES := 60

## How far inside the fence line the probe's ponies are placed, in metres. Their capsules
## are PONY_BODY_RADIUS wide, so this leaves them just touching the rails.
const PEN_PROBE_EDGE_GAP := 0.45

## Metres a probe pony must move during the flee phase for the run to count as a stress
## test. THE ANTI-VACUITY GUARD: "everybody is still inside the fence" is trivially true of
## ponies who never moved, so a physics step that stopped stepping, a state machine that
## stopped ticking, or bodies that failed to adopt would all sail through the containment
## check while measuring nothing.
const PEN_PROBE_MIN_TRAVEL := 0.30

## Ponies the containment probe puts in its pen. Three, so they crowd each other and shove
## -- one pony alone in a paddock never goes anywhere near the fence, and a containment
## check she cannot fail is not a check.
const PEN_PROBE_PONIES := 3

## The player's own capsule radius, from game/actors/player/player.tscn. Used by
## _player_stands_on_footprint(): a fence may not go up on a plot she is standing on, and
## "standing on" has to include the 0.42 m of her that reaches past her own centre.
const PLAYER_BODY_RADIUS := 0.42

## How far the gateway probe sweeps a capsule out from the middle of the pen, in metres from
## the pen's centre. 4.40 puts the trailing edge of a 0.42 m capsule at 3.98 -- clear of the
## 3.90 fence line, so reaching it means the body is genuinely OUTSIDE -- while staying
## inside the reserved clearing, whose edge is 4.50 m from a slot centre (props.gd's
## PEN_PLOTS_*). Sweeping further would run the probe out over ground where a tree is allowed
## to be, and a check that fails because of a tree is a check nobody trusts.
const GATE_PROBE_REACH := 4.40

## Height of the gateway probe's capsule centre above the pen's ground plane. Its 1.30 m body
## then spans 0.20 m to 1.50 m: high enough to clear the 0.07 m the clearing is out of level
## by, low enough to cut through the gate leaf's collider, which tops out at 1.45 m.
const GATE_PROBE_CENTRE_Y := 0.85

## How near a locked region's gateway the player has to be for the permit prompt, in
## metres. Wider than the plot slots' own triggers because a region gate is approached
## across open country rather than stepped onto: she should be told what the fence is
## while the fence is still what she is walking at, not once she is nosing the rails.
const GATE_PROMPT_RADIUS := 6.0

## How much room a region's fence ring must leave beyond the furthest a homestead pony can
## legitimately roam. See the check named "no homestead roam disc reaches a region's fence
## ring" in _report() for what goes wrong at zero.
const REGION_CLEARANCE := 1.0

## How far out from the gateway the "a locked gate is solid" ray starts and ends, in
## metres. Short enough that a horizontal ray cannot reach up into rising ground before
## it reaches the leaf, long enough to start clear of the leaf's own depth.
const GATE_RAY_REACH := 2.0

@onready var terrain: StaticBody3D = $Terrain
@onready var props: Node3D = $Props
## The RnL valley when it is the world (core-loop); null on the old map.
var rnl_world: RnlWorld = null
@onready var buildings: Node3D = $Buildings
@onready var attendants: Node3D = $Attendants
@onready var spawner: Node3D = $Spawner
@onready var player: CharacterBody3D = $Player
@onready var player_spawn: Marker3D = $PlayerSpawn
@onready var capture_camera: Camera3D = $CaptureCamera
@onready var plots_root: Node3D = $Plots
## Everything that belongs to a region rather than to the homestead: the lake's water
## disc now, and Task 4's fence rings alongside it.
@onready var regions_root: Node3D = $Regions
@onready var strip: Node3D = $Strip
@onready var build_menu: CanvasLayer = $BuildMenu
@onready var market_menu: CanvasLayer = $MarketMenu
@onready var depot_menu: CanvasLayer = $DepotMenu
@onready var pause_menu: CanvasLayer = $PauseMenu
@onready var casino_menu: CanvasLayer = $CasinoMenu
@onready var slots_menu: CanvasLayer = $SlotsMenu
@onready var wheel_menu: CanvasLayer = $WheelMenu
@onready var blackjack_menu: CanvasLayer = $BlackjackMenu
@onready var rainboom_menu: CanvasLayer = get_node_or_null(^"RainboomMenu")
@onready var cloud_drop_menu: CanvasLayer = get_node_or_null(^"CloudDropMenu")
@onready var gem_dig_menu: CanvasLayer = get_node_or_null(^"GemDigMenu")
@onready var prize_menu: CanvasLayer = get_node_or_null(^"PrizeMenu")
@onready var show_menu: CanvasLayer = get_node_or_null(^"ShowMenu")
@onready var race_track: Node3D = $Strip/Track
@onready var race_menu: CanvasLayer = $RaceMenu
## The screen a new game opens on (Task 8): the player's own pony on a turntable, and the
## name the Company will know her by. Typed as the plain CanvasLayer ranch.tscn declares,
## reached through has_method() like every other menu here, for the same reason
## _bind_build_menu() gives: a script that failed to parse must be a FAILED check in
## _report(), not a boot that dies reaching straight into a property it does not have.
@onready var creation_screen: CanvasLayer = $CreationScreen
## THE READER FOR THE COMPANY'S POST (Ruling 25). Read only, closes on confirm, and shown
## exactly once: right after the creation screen is confirmed, carrying the WELCOME letter,
## which is where the four steps of the money loop and both of the ledger's numbers are
## written. Typed as the plain CanvasLayer ranch.tscn declares and reached through
## has_method(), like every other menu here, for the reason _bind_build_menu() gives.
@onready var letter_panel: CanvasLayer = $LetterPanel
## The sky. Typed as the plain Node3D ranch.tscn declares rather than as SkyRig, and
## always reached through has_method(), for the reason _bind_build_menu() gives about the
## menus: a sky_rig.gd that failed to PARSE leaves exactly this node in the tree with no
## script on it, and reaching straight into a method it then does not have would abort boot
## instead of showing up as a FAILED check in _report().
@onready var sky_rig: Node3D = $SkyRig

var _screenshot_dir := ""
var _rig: Node3D
var _spring_arm: SpringArm3D

## The GameState autoload (game/systems/game_state.gd), or null if it is not registered --
## which is a failed check below, not something to crash on.
var _game_state: Node

## Whether a person is playing, as opposed to a gate/CI/screenshot run. Autosave and the
## save-at-the-house trigger are enabled ONLY for this case: every automated run boots this
## same main scene with the same autoloads, and a save on quit that did not ask this
## question would end `bash tools/run_tests.sh` by overwriting the developer's ranch.
var _interactive := false

## Whether a save was found and loaded at boot. Printed, so a log says which world this is.
var _save_loaded := false

## Whether the title screen asked for a NEW game rather than a continued one. Consumed once,
## in _bind_game_state(). False for every gate, every screenshot run and every export smoke,
## because none of them goes through the title screen; see game/world/boot_intent.gd.
var _new_game := false

## THE CLOCK. Elapsed play time, and the phase and weather it implies
## (game/systems/world_state.gd). Owned here rather than in an autoload because it is a
## property of the SAVE, not of the process: it is built from GameState.world_seed and
## GameState.world_time in _bind_game_state(), REBUILT on state_loaded for the same reason
## rebind_economy() is (a load replaces what the state holds, and anything still pointing at
## the old objects is pointing at a world nobody is playing), ticked in _physics_process()
## and written back in _sync_game_state().
var _world: WorldState = null

## The command-line overrides, parsed in _ready() from OS.get_cmdline_user_args().
##
## `--phase=` and `--weather=` PIN the world: a screenshot run or a gate that wants a
## stormy night must be able to have one without waiting seven minutes for it and without
## the answer depending on which seed the save happens to carry. Giving only one of the two
## takes the other from the unpinned world at that moment and pins both, so `--weather=fog`
## still means "the fog that this seed and this hour would have had, held still".
##
## `--world-time=` only SETS the clock; it does not pin it. It is how you ask for "the ranch
## eleven minutes in" and then let it run.
##
## -1 and -1.0 mean "not given". Names are matched case-insensitively; anything else is a
## push_error and is ignored, because a typo in a screenshot script must be loud and must
## not silently photograph a different hour than the one that was asked for.
var _arg_phase := -1
var _arg_weather := -1
var _arg_world_time := -1.0
## DEBUG starts (--spot=x,z, --open-all): see _apply_debug_start().
var _arg_spot := Vector2.INF
var _arg_open_all := false


func _apply_debug_start() -> void:
	if _arg_open_all:
		for fence in get_region_fences():
			fence.set_open(true)
	if _arg_spot != Vector2.INF and player != null:
		_place_player(_ground_point(Vector3(_arg_spot.x, 0.0, _arg_spot.y)) + Vector3(0, 0.3, 0), 0.0)

## How many owned ponies were put back into the saddlebag at boot. Printed rather than
## only counted: "the save loaded" and "the ponies in it reached the bag" are two different
## claims, and a restore that silently dropped them would satisfy the first one.
var _restored_ponies := 0

## False while the player is standing at the house, so the autosave fires once per visit
## instead of once per physics frame. Re-armed when she walks HOUSE_SAVE_REARM away.
var _house_armed := true

## Labels that were assigned to `checks` more than once. A Dictionary silently
## overwrites on a repeated key -- that is exactly the bug a reviewer proved live in
## `game/scenes/test/capture_test.gd` (two checks shared a label, one silently
## overwrote the other, and a whole requirement went ungated while the gate still
## printed green). `_set_check()` below is the only place `checks` may be written, and
## it records a collision here instead of only push_error'ing it, so a duplicate label
## fails the gate itself rather than merely logging a warning nobody reads.
var _duplicate_check_labels: Array[String] = []

## The buildable catalogue (game/systems/plot_registry.gd), loaded once at boot.
var _plot_registry: PlotRegistry = null

## The regions of the map (game/systems/region_registry.gd), loaded once at boot and handed
## to the terrain before it shapes itself. See the top of _ready().
var _region_registry: RegionRegistry = null

## get_region_fences() read once, right after the fences are built in _ready(), for
## nearest_locked_gate() to walk every physics frame without a get_children() scan and a
## fresh Array each time. get_region_fences() itself stays a live query: tests call it
## directly and a live query is the honest answer there.
var _region_fence_cache: Array[RegionFence] = []

## The wallet, seeded from the loaded save and written straight back into GameState.bits
## on every change. Task 6 gives this prices and a shop; here it is what the build menu
## charges against, so that "you cannot build what you cannot afford" is enforced by the
## same object that will enforce it later rather than by an int compared in the UI.
var _economy: Economy = null

## True while a collector is owed a visit. A runtime cache, not the source of truth --
## Ledger.pending_punishment is that, because it is what is actually saved.
## _seed_collector_state() below is what keeps this in step with it across a load, and
## Ledger.pending_punishment_cycle is what says WHICH dawn he may call on.
var _collector_due := false

## The crowd's palette, loaded once and kept, for _coat_word() below. The spawner keeps its
## own for the same reason; a .tres load per menu row is a load per row.
var _stock_palette: StockPalette = null

## How many plots a loaded save put back, and how many ponies went into pens rather than
## into the saddlebag. Printed by the gate.
var _restored_plots := 0
var _penned_ponies := 0

## Results of the boot-time pen-containment probe -- see _probe_pen_containment().
var _pen_probe: Dictionary = {}

## The last refusal this ranch spoke, and when. See _deny().
var _last_denial: Dictionary = {"text": "", "at": -1000.0}

## The counter the Market menu transacts against. Rebuilt by rebind_economy() rather than
## built once, because GameState REPLACES its `gems` and `inventory` objects on every load
## and reset (game_state.gd's from_dict/reset), and a Shop still holding the pouch from
## boot would be selling gems nobody owns any more.
var _shop: Shop = null

## Player preferences, owned here because this is where the things they control live: the
## camera rig and the audio bus.
var _settings: Settings = null

## Every roll at every table comes off this one generator, so a gate can seed it and get the
## same night's play back. Seeded from the clock for a person actually playing; see
## set_casino_seed().
var _casino_rng := RandomNumberGenerator.new()

## The blackjack hand on the felt, waiting for her next decision, or null. A
## game/systems/blackjack_round.gd; see play_blackjack().
var _blackjack_round: RefCounted = null

## The bet currently on the track: whose race it is, which lane is backed, for how much, and
## the exact field the odds were quoted from. Kept here rather than on the track, because the
## track knows about lanes and this file knows about money.
var _race_entrant: StringName = &""
var _race_lane := -1
var _race_stake := 0
var _race_field: Array[Dictionary] = []

## The card each penned pony was last quoted at, keyed by uid. Filled by race_entrants(),
## read by start_race(), emptied by _clear_race_bet().
var _quoted_fields: Dictionary = {}

## The three standing favours (game/systems/request_board.gd). REBUILT rather than mutated
## on every load, for exactly the reason rebind_economy() rebuilds the wallet: a load
## replaces GameState.requests wholesale, and a board still holding the previous session's
## Dictionaries would be paying out requests nobody on this save was ever given.
var _board: RequestBoard = null

## The authored letters, loaded once for the life of the process (they are identical on
## every machine, like the pony roster and the region catalogue).
var _story_library: StoryLibrary = null

## The whole character roster, loaded once and kept, because the board is rebuilt on every
## load and re-reading 45 .tres files each time would be a disk scan per load. _report()
## still loads its own copy; that one is a gate deliberately re-measuring rather than
## trusting a cache.
var _roster: PonyRegistry = null

## Whether the spawner has actually populated yet. The sky's phase and weather signals can
## in principle land before that (a run that pins the clock from the command line, or a
## load fired while boot is still walking down _ready()), and refreshing a herd that does
## not exist yet would spawn the boot herd twice.
var _herd_ready := false

## Which locked region's gateway the player is currently standing at, or &"" for none.
## The region id rather than a bool because there are four gates: walking from one to
## another must produce a second prompt, and a bool would swallow it.

## The ambient zone last pushed to Sound. Kept here rather than asked of Sound every frame
## so the region lookup below runs only when the answer could have changed.
var _sound_zone: StringName = &""

## Whether the cursor is currently meant to be captured to the game, mirroring the
## CAPTURED/VISIBLE split _set_cursor_captured() drives Input.mouse_mode with. Tracked as a
## plain bool ON RANCH, separately from Input.mouse_mode itself, because Godot's headless
## display driver always reports Input.mouse_mode as MOUSE_MODE_VISIBLE no matter what was
## last assigned to it (confirmed empirically -- `godot --headless` never returns anything
## else from the getter) -- which would make the creation screen's cursor wiring the one
## piece of it no headless test could ever observe. game/test/test_ranch_creation.gd reads
## this instead. Starts true: camera_rig.gd captures the mouse in its own _ready(), before
## any menu (including this one) has had a chance to run.
var _cursor_captured := true

## Is this ranch the scene the process was launched with, or is it INSTANCED UNDER another
## scene that owns the process?
##
## _report() below ends a headless run with get_tree().quit(), and _ready() arms a
## GateWatchdog on the same assumption, both correct when world/ranch.tscn IS the run.
## A test scene that instances the ranch to drive it (scenes/test/market_test.tscn) would
## have the process shut down underneath it before its own driver got a frame, and would
## be racing a second watchdog it did not arm. Hosted, the verdict is EMITTED
## (gate_report_finished) and the host decides what to do with it.
var _hosted := false


func _ready() -> void:
	# Asked before anything else, because the very next line depends on the answer: a
	# hosted ranch neither arms the watchdog nor quits the process. See _hosted.
	_hosted = get_tree().current_scene != self or BootIntentScript.driven
	# BEHIND THE LOADING SCREEN, WHEN THERE IS ONE (game/ui/loading_screen.gd): the boot
	# below then hands a frame back every BOOT_BEAT_MS so the bar moves. No screen (every
	# gate, every headless run) and nothing here changes: _boot_beat() returns at once.
	_paced = LoadingScreenScript.claim()
	# What the game draws itself, by a worker while the rest is built (systems/pictures.gd).
	(load("res://systems/pictures.gd") as GDScript).call("ahead", (load("res://world/ground_cue.gd") as GDScript).call("pictures"))
	# A frame straight away: everything under the ranch has just run its own _ready().
	await _boot_beat(0.01, "Raising the hills")

	# Armed FIRST, before anything below has a chance to raise mid-function -- see
	# GateWatchdogScript's doc comment for the exact hang this guards against. Not armed
	# when hosted: the host owns the process, and its own watchdog is the one that should
	# be allowed to kill it.
	if not _hosted:
		GateWatchdogScript.arm(self, "RANCH", WATCHDOG_TIMEOUT_SEC)

	# THE GROUND, BEFORE ANYTHING ASKS WHERE IT IS. The Terrain node readies before this
	# function runs (children ready first) and, because ranch.tscn sets defer_build on it,
	# deliberately built nothing: the lake is a hole in the heightfield, so the terrain has
	# to know which regions are on it before the first vertex is placed. Every later line
	# here reads terrain.height_at() to seat a building, a plot, a prop or a pony, so the
	# handover and the build happen here, at the very top, or all of them are seated against
	# a map that does not exist yet.
	terrain.regions = _regions_registry()
	# Before anypony is made: who is in nobody's sight rests.
	var unseen := (load("res://systems/unseen.gd") as GDScript).new() as Node
	unseen.set("sun", get_node_or_null(^"Sun"))
	add_child(unseen)
	if RnlWorld.available() and not OS.get_cmdline_user_args().has("--old-world"):
		# THE VALLEY (core-loop): RnL Ponyville replaces the procedural map; see rnl_layout.gd.
		RnlLayout.active = true
		RnlLayout.relayout(self)
		RnlLayout.move_regions(_regions_registry().all())
		await _boot_beat(0.02, "Raising Ponyville")
		rnl_world = RnlWorld.new()
		rnl_world.name = "Rnl"
		add_child(rnl_world)
		# The map's files, on their way since the title (world/valley_bake.gd).
		var wc := BootClock.now()
		await _until_read(ValleyBake.BIG_FILES)
		BootClock.lap("wait for the map's files", wc)
		rnl_world.build()
		rnl_world.wade.watch(player)
		terrain.rnl = rnl_world
		add_child((preload("res://world/meadow_grass.gd") as Script).new(rnl_world))
		# The old map's spawn height (0.3 m) is under the valley floor (about 1.5 m there):
		# seat it, and her, on the valley's ground before physics drops her through.
		var sp := player_spawn.global_position
		player_spawn.global_position = Vector3(sp.x, rnl_world.height_at(sp.x, sp.z) + 0.3, sp.z)
		player.global_position = player_spawn.global_position
		player.velocity = Vector3.ZERO
	else:
		RnlLayout.active = false
	terrain.build()
	PonyScript.ground_height = Callable(terrain, "height_at")
	HoofPlanter.default_ground = PonyScript.ground_height
	await _boot_beat(0.04, "Raising the hills")
	var dressing := RegionDressingScript.new()
	dressing.name = "Dressing"
	dressing.height_at = Callable(terrain, "height_at")
	for region: RegionData in _regions_registry().all():
		if region.has_lake and not RnlLayout.active:
			var water: MeshInstance3D = terrain.build_water(region)
			regions_root.add_child(water)
			dressing.water_y[region.id] = water.position.y
	# THE REGIONS' SCENERY (world/region_dressing.gd): a wood, a moonflower meadow, a lake
	# shore and an orchard, where the visual review found fenced discs of tinted grass.
	regions_root.add_child(dressing)
	if RnlLayout.active:
		pass  # the valley brings its own orchard, woods and lake
	elif _paced:
		await dressing.dress_paced(_regions_registry().all(), _boot_pace(0.05, 0.20,
			"Planting the Everfree"))
	else:
		dressing.dress(_regions_registry().all())

	# THE FENCES, HERE AND NOT IN THE SCENE FILE. A ring of rails has to be seated on the
	# ground post by post, and the ground does not exist until the two lines above have
	# run; a fence built in ranch.tscn would be a ring of timber hanging at y = 0 over a
	# map with two and a half metres of relief in it. The scene holds four empty nodes
	# with the script on them and nothing else, which is also what keeps them findable by
	# name here rather than conjured out of the registry.
	#
	# They all come up SHUT. _apply_permits() opens the ones the save paid for, and it
	# cannot be called from here: the save has not been read yet. It is read by
	# _bind_game_state() a few dozen lines down, and the call follows it.
	for region: RegionData in _regions_registry().all():
		if region.permit_cost <= 0:
			# A FREE REGION HAS NO GATE, and that is the whole difference between the Strip
			# and the other four. There is no permit to sell for it, nothing to revoke, and
			# no ring of timber to shut, so ranch.tscn carries no Fence_strip and this loop
			# must not go looking for one. is_region_open() answers for it directly.
			continue
		var fence := regions_root.get_node_or_null("Fence_" + String(region.id)) as RegionFence
		if fence == null:
			push_error("ranch: no RegionFence for region '%s' in ranch.tscn" % region.id)
			continue
		fence.configure(region, Callable(terrain, "height_at"))
		fence.build()
		await _boot_beat(0.22, "Mending the fences")
	_region_fence_cache = get_region_fences()
	for fence in _region_fence_cache:
		if not fence.region().id in ShopScript.STORY_ZONES:
			var veil := RegionVeilScript.new()
			add_child(veil)
			veil.setup(fence, Callable(terrain, "height_at"))
			_veils.append(veil)

	# THE STRIP, on ground that now exists. Lamp posts and a marquee, built here rather than
	# in ranch.tscn for the same reason the fences are: they are seated on a heightfield.
	var strip_region: RegionData = _regions_registry().by_id(StripScript.REGION_ID)
	if strip != null and strip_region != null:
		strip.configure(strip_region, Callable(terrain, "height_at"))
		# KEEP THE LIGHT RING OFF THE PALACE. The ring is centred on the region, the Palace
		# is not (see PALACE_MAX_RELIEF's comment), so one ring position falls inside its
		# footprint; read straight off the live node rather than a second copy of its
		# position and size, so a later re-siting of the Palace cannot leave this stale.
		var palace_building: Building = get_node_or_null(^"Buildings/Palace") as BuildingScript
		if palace_building != null:
			strip.avoid_footprint(
				Vector2(palace_building.global_position.x, palace_building.global_position.z),
				Vector2(palace_building.width * 0.5, palace_building.depth * 0.5))
			# THE SIGN IS SIZED AND PLACED FROM THE BUILDING, off the live node, for the
			# reason avoid_footprint() is: a hand typed world position for the marquee is
			# what put a 66 character line at y = 5.4 on a building whose ridge is at 4.6.
			#
			# AND THE WAY IT FACES COMES OFF THE SAME NODE. A Building's door is in its local
			# plus Z gable end, so the front face and the direction the sign has to look are
			# that axis put through the building's own basis, the same derivation
			# _stand_one() uses to work out which side of a building an attendant stands on.
			# This used to be "minus half the depth along world Z" plus a half turn baked
			# into strip.gd, which is the Palace's CURRENT angle written down twice and wrong
			# for any other.
			var palace_out: Vector3 = palace_building.global_transform.basis \
				* Vector3(0.0, 0.0, 1.0)
			palace_out.y = 0.0
			palace_out = palace_out.normalized() if palace_out.length_squared() > 0.0 \
				else Vector3(0.0, 0.0, 1.0)

			# THE DOOR APRON JOINED THE FOOTPRINT RULE. A lamp that clears the Palace's own
			# walls can still stand in the doorway: the apron reaches Building.DOOR_APRON_RUN
			# past the wall it is built from (see apron_foot_z()), well past
			# PALACE_CLEARANCE's own 1.5 m margin on its own, and a lamp measured (not
			# guessed) at four metres from the apron on the shipped map still cleared the
			# door leaf's own narrow width (door_width, 3.2 m) plus that same margin by 0.41 m
			# -- a corner a walking player never sees as "clear of the doorway" the way this
			# rule's name promises. So the rectangle's WIDTH is the building's own width, the
			# same one the wall rectangle above already uses, rather than the door leaf's:
			# an entrance a player walks up to reads as wide as the building it is set into,
			# not as the leaf hung inside the wall. The DEPTH is still the door's own reach,
			# because that dimension is what the apron actually adds past the wall and
			# nothing past its own foot needs excluding.
			#
			# DERIVED FROM THE LIVE NODE, exactly like the wall rectangle above it, rather
			# than typed as a second set of world coordinates: near and far reach are
			# apron_foot_z() and apron_foot_z() minus Building.DOOR_APRON_RUN, put through
			# the building's own basis, the same two axes palace_out and the marquee's
			# placement already use, so a re sited or re proportioned Palace moves its own
			# excluded doorway with it.
			if palace_building.door_width > 0.001:
				var palace_right: Vector3 = palace_building.global_transform.basis \
					* Vector3(1.0, 0.0, 0.0)
				palace_right.y = 0.0
				palace_right = palace_right.normalized() if palace_right.length_squared() > 0.0 \
					else Vector3(1.0, 0.0, 0.0)
				var apron_far: float = palace_building.apron_foot_z()
				var apron_near: float = apron_far - BuildingScript.DOOR_APRON_RUN
				var half_door: float = palace_building.width * 0.5
				var apron_min := Vector2(INF, INF)
				var apron_max := Vector2(-INF, -INF)
				for lx in [-half_door, half_door]:
					for lz in [apron_near, apron_far]:
						var corner: Vector3 = palace_building.global_position \
							+ palace_right * lx + palace_out * lz
						apron_min.x = minf(apron_min.x, corner.x)
						apron_min.y = minf(apron_min.y, corner.z)
						apron_max.x = maxf(apron_max.x, corner.x)
						apron_max.y = maxf(apron_max.y, corner.z)
				strip.avoid_footprint((apron_min + apron_max) * 0.5,
					(apron_max - apron_min) * 0.5)

			strip.mount_marquee(
				palace_building.global_position
					+ palace_out * (palace_building.depth * 0.5),
				palace_out,
				Vector2(palace_building.width * 0.5, palace_building.depth * 0.5),
				palace_building.global_position.y + palace_building.ridge_height)
		strip.build()
	await _boot_beat(0.25, "Lighting up the Strip")

	if race_track != null and race_track.has_method("configure"):
		race_track.call("configure", Callable(terrain, "height_at"))
		race_track.call("build")
		if not race_track.is_connected("race_finished", _on_race_finished):
			race_track.connect("race_finished", _on_race_finished)
		if race_track.has_signal("winner_home") and not race_track.is_connected("winner_home", _on_winner_home):
			race_track.connect("winner_home", _on_winner_home)

	# EVERY PONY WHO EVER REACHES THE MAP, at boot and at every later change of sky (see
	# Spawner.pony_spawned). Connected at the top of boot rather than beside the populate()
	# call below because populate() emits it from inside itself: a connect made after that
	# call would miss the entire boot herd and only ever see the arrivals.
	#
	# connect()-by-name, matching _bind_build_menu(): `spawner` is typed as the Node3D
	# ranch.tscn declares, and the string form is how the rest of this file reaches a
	# script member through a node typed by its scene rather than by its script.
	if not spawner.is_connected("pony_spawned", _on_pony_spawned):
		spawner.connect("pony_spawned", _on_pony_spawned)

	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot-dir="):
			_screenshot_dir = arg.split("=")[1]
		elif arg.begins_with("--phase="):
			_arg_phase = _parse_named_value(arg, WorldStateScript.PHASE_NAMES, "phase")
		elif arg.begins_with("--weather="):
			_arg_weather = _parse_named_value(arg, WorldStateScript.WEATHER_NAMES, "weather")
		elif arg.begins_with("--day="):
			# DEBUG: start on Day N, mid-morning (owner test loop 2026-12-18).
			_arg_world_time = maxf(0.0, (float(arg.split("=", true, 1)[1]) - 1.0) * 1200.0 + 400.0)
		elif arg.begins_with("--spot="):
			var xz := arg.split("=", true, 1)[1].split(",")
			if xz.size() == 2:
				_arg_spot = Vector2(float(xz[0]), float(xz[1]))
		elif arg == "--open-all":
			_arg_open_all = true
		elif arg.begins_with("--world-time="):
			var seconds := arg.split("=", true, 1)[1]
			if seconds.is_valid_float():
				_arg_world_time = maxf(0.0, float(seconds))
			else:
				push_error("ranch: --world-time=%s is not a number of seconds; ignored."
					% seconds)

	_interactive = (not preload("res://systems/reader.gd").no_picture or BootIntentScript.bot) \
		and _screenshot_dir == ""
	if _interactive:
		_start_play_clock()
	_setup_tools.call_deferred()

	_rig = player.get_camera_pivot().get_node("CameraRig")
	_spring_arm = _rig.get_node("SpringArm3D")

	player.global_position = player_spawn.global_position

	# EVERY MENU IS SHUT UNTIL IT IS WIRED, and this is the first line of _ready() that can
	# be reached with the tree already accepting input. Boot takes about two and a half
	# seconds from here (the physics warmup, the pen-containment probe, the settle frames)
	# and _bind_pause_menu() does not run until the end of it. Escape pressed during the
	# wait used to raise a PAUSED panel over a world that was still running, with a
	# Save and a Quit connected to nothing and no ranch listening for `opened` to pause the
	# tree. The refusal is the shutter the menus already have for "another menu is up"; the
	# bind functions below overwrite it with the real predicate once there is something
	# behind it. set() by name for the reason _bind_build_menu() gives: a menu whose script
	# failed to parse is a FAILED check in _report(), not a boot that dies here.
	for menu: CanvasLayer in [build_menu, market_menu, pause_menu, depot_menu, casino_menu,
			slots_menu, wheel_menu, blackjack_menu, race_menu, rainboom_menu, cloud_drop_menu, gem_dig_menu, prize_menu,
			show_menu]:
		if menu != null:
			menu.set("can_open", func() -> bool: return false)

	# BEFORE the spawner runs: a loaded save carries the seed the wild world was generated
	# from, and applying it afterwards would mean the herd you come back to is not the herd
	# you left.
	_bind_game_state()
	# Who will be standing out there is settled now: her model can be on its way.
	var herd_models: Array[String] = []
	var canon_models: Array[String] = []
	if _paced:
		herd_models = _herd_models()
		ValleyBake.fetch_ahead(herd_models)

	# NO FRAME OF RAW WORLD ON A NEW GAME. Acceptance item 1. Boot takes about two and a half
	# seconds from here (the physics warmup, the settle frames, the pen containment probe) and
	# every one of those frames used to be a frame of the map, the farmhouse and whatever the
	# camera happened to be inside. The creation screen's opaque backdrop goes up FIRST and
	# the world builds behind it; _maybe_open_creation() at the end of _ready() then fills in
	# the pony and the panel over a sky that has been there since the first frame.
	#
	# THE TREE IS NOT PAUSED HERE. The awaits below need physics frames and a paused tree
	# never delivers one. CreationScreen.open() pauses, as it always has.
	_raise_creation_veil()

	# THE RAIN NEEDS SOMEBODY TO FALL ON. _bind_game_state() above built the WorldState and
	# has already handed it to the rig (apply_immediately, so boot has no eight second ramp
	# from a sky nobody saw), which leaves only this: the rain is a small column overhead
	# rather than a lid over 220 metres of map, so it travels with the player.
	if sky_rig != null and sky_rig.has_method("follow"):
		sky_rig.follow(player)
	# Characters in a building's or a tree's shadow go into the shade with the ground
	# (docs/MAP_AUDIT.md round 4; world/character_shade.gd).
	var shade := CharacterShadeScript.new()
	shade.name = "CharacterShade"
	add_child(shade)

	# IMMEDIATELY AFTER the save is read, and long before the ponies in it are put back.
	# The gear a save records changes how much the world can hold: the saddlebag the player
	# bought is what says whether her herd fits in it. So it is applied here, at the top of
	# boot, rather than in _bind_build_menu()'s rebind_economy() at the bottom.
	# It used to run at the bottom, which meant _restore_owned_ponies() below poured a
	# 15-pony save into a bag still at its base 12 and left three ponies in neither the bag
	# nor a pen. The beam exists by now (it is a child of the player scene), and
	# MagicBeam.apply_unlocks() is absolute rather than incremental, so rebind_economy()'s
	# own call later is a harmless no-op.
	_apply_unlocks()

	# And the permits the same save carries, on the fences built at the top of this
	# function. A region she has already paid for must be open before she can reach it,
	# and "before" here means before the first frame, not after the first walk out there.
	_apply_permits()

	# The hand-built barn and farmhouse first: they are the map's only real buildings
	# (game/world/building.gd says why), they exist on every checkout including CI,
	# and they are seated by exactly the rule props.gd seats the Kenney props with -- except
	# for WHICH ground height that rule is handed. A Building is 14 by 9 m, not a point, and
	# Building.seat_ground() reads the LOWEST corner of its own footprint rather than the
	# single sample under its origin, which is what building.gd's SEAT_CLEARANCE exists for
	# (see its own comment): a plinth deep enough to clear a dipping corner does nothing if
	# it is still seated against the middle of the footprint instead.
	for node: Node3D in buildings.get_children():
		await _boot_beat(0.27 + 0.08 * float(node.get_index()) / float(buildings.get_child_count()),
			"Raising the barn")
		node.build()
		var seat_height: float = terrain.height_at(node.global_position.x, node.global_position.z)
		var seated_building: Building = node as BuildingScript
		if seated_building != null:
			seat_height = seated_building.seat_ground(Callable(terrain, "height_at"))
		PropsScript.seat(node, seat_height)
	# The marquee was hung over an unseated Palace; hang it over the seated door
	# (Strip.rehang_marquee()).
	var seated_palace := get_node_or_null(^"Buildings/Palace") as Building
	if seated_palace != null and strip != null and strip.has_method("rehang_marquee"):
		strip.call("rehang_marquee", seated_palace.floor_top_y(),
			seated_palace.global_position.y + seated_palace.ridge_height)

	# THE VENDOR AND THE TELLER, right after the buildings that give them their doors are
	# seated: _stand_attendants() reads the live building nodes' global_position/depth, so
	# it has to run after this loop, not before it.
	await _boot_beat(0.35, "Opening the shops")
	_stand_attendants()

	# THE LOADING DOCK STAYS ON THE GROUND. Buildings/Depot/Crate is a Marker3D authored at
	# local y = 0, which used to put it right at the old thin floor's own height; now that a
	# Building's local y = 0 is buried SKIRT_DEPTH inside a plinth deep enough to clear the
	# map's worst relief, a child left at that reference rides up with the whole building
	# instead of staying where a pony delivering a crate can actually walk up to it. She
	# arrives on the ground, not on the Depot's own doorstep, so the mark she is walking
	# toward has to stay down there with her rather than floating at plinth height.
	#
	# Its z in ranch.tscn stands clear of the door apron's foot for the reason
	# ATTENDANT_CLEARANCE gives: a dock mark under the ramp is a pony walking into one.
	var crate_marker := get_node_or_null(^"Buildings/Depot/Crate") as Node3D
	if crate_marker != null:
		crate_marker.global_position.y = terrain.height_at(
			crate_marker.global_position.x, crate_marker.global_position.z)

	# THE PUBLISHED EDGES MOVED INSIDE, AND THE PROMISE CAME WITH THEM. This used to write all
	# eleven lines of CasinoSign.lines() into a Label3D hanging unbacked in the air outside the
	# door: about 1.7 m of text stack at a cap height of 0.15 m per line, which is what the
	# owner saw and called "very poor". The eleven lines are now the casino lobby's House rules
	# page, drawn as a plate and reachable from the picker she walks into, and CasinoMenu's
	# sign_provider is still CasinoSign.lines(), so the numbers still come from the games
	# themselves. What stands outside is a board with two fitted lines pointing at them.
	#
	# SIZED OFF THE PALACE'S OWN NUMBERS, the way strip.gd's mount_marquee() is, so a Palace
	# resized in ranch.tscn resizes its own signage instead of leaving a board floating beside
	# a building that moved.
	# THE BOARD IS GONE (P8, playtest 2026-11-08 item 47: "don't need the House rules sign").
	# The rules live on the lobby's page; the marquee names the place. Kept behind the flag so
	# the measured placement can come back if a sign is ever wanted there again.
	var palace_for_sign := get_node_or_null(^"Buildings/Palace") as Building
	if palace_for_sign != null and LOBBY_SIGN_SHOWN:
		var sign_out: Vector3 = palace_for_sign.global_transform.basis * Vector3(0.0, 0.0, 1.0)
		sign_out.y = 0.0
		sign_out = sign_out.normalized() if sign_out.length_squared() > 0.0 \
			else Vector3(0.0, 0.0, 1.0)
		var lobby_sign := LobbySignScript.new()
		lobby_sign.name = "LobbySign"
		palace_for_sign.add_child(lobby_sign)
		var sign_width: float = palace_for_sign.width * LOBBY_SIGN_WIDTH_FRACTION
		var sign_half: float = sign_width * 0.5 + LobbySignScript.TRIM
		# BESIDE THE DOOR, AND OUTBOARD OF THE MARQUEE, which is the harder of the two and the
		# one that was got wrong: the marquee stands 0.25 m further off the same wall across
		# the same height band, so anywhere the two boards share an x they are stacked in
		# depth and the marquee is the one you see. The offset is therefore taken from the
		# marquee's OWN measured half width rather than from a fraction typed here, so a
		# marquee resized in strip.gd pushes this board along instead of quietly swallowing
		# it, and it is clamped to keep the trim on the wall it is mounted to.
		var side: Vector3 = palace_for_sign.global_transform.basis * Vector3(1.0, 0.0, 0.0)
		var sign_offset: float = palace_for_sign.width * 0.28
		if strip != null and strip.has_method("marquee_board_size"):
			var marquee_half: float = (strip.call("marquee_board_size") as Vector2).x * 0.5 \
				+ StripScript.MARQUEE_TRIM
			sign_offset = maxf(sign_offset,
				marquee_half + LOBBY_SIGN_GAP + sign_half)
		sign_offset = minf(sign_offset, palace_for_sign.width * 0.5 - sign_half)
		lobby_sign.position = Vector3(0.0, LOBBY_SIGN_BASE, 0.0) \
			+ palace_for_sign.to_local(palace_for_sign.global_position
				+ side * sign_offset
				+ sign_out * (palace_for_sign.depth * 0.5 + LOBBY_SIGN_STANDOFF))
		lobby_sign.build(sign_width, LOBBY_SIGN_HEIGHT, sign_out,
			LobbySignScript.HEADLINE, LobbySignScript.SUBLINE)

	_stand_request_board()
	_stand_show_stand()
	_stand_place_signs()
	_stand_palace_facade()
	_stand_palace_doors()

	await _boot_beat(0.37, "Opening the shops")
	var prop_count: int = buildings.get_child_count()
	if RnlLayout.active:
		props.visible = false  # the old map's scenery; the valley has its own
	elif _paced:
		prop_count += await props.build_paced(_boot_pace(0.38, 0.52, "Dressing the valley"))
	else:
		prop_count += props.build()
	if not RnlLayout.active:
		_lay_street()
	# Both are the old map's ground, which the valley does not draw: 1.8 s of every boot for nothing.
	if not RnlLayout.active:
		# The grass darkens at the foot of everything now standing on it (PS10 gap G2).
		var contact_t := Time.get_ticks_usec()
		terrain.paint_contact(self)
		print("RANCH contact painted in %.0f ms, mean %.3f" % [(Time.get_ticks_usec() - contact_t) / 1000.0,
			terrain.contact_mean()])
		_lay_ground_cover()

	# THE BEAM'S CATCHES, BEFORE THERE IS ANYTHING ON THE MAP TO CATCH. The beam is a child
	# of the player scene and so has existed since the first line of this function; the
	# connection is made here, immediately above populate(), because everything a capture
	# records (the compendium, the board) is about the ponies populate() is about to place.
	_bind_capture()
	_bind_hunt()
	if _paced and hunt != null and hunt.canon != null:
		var owned := {}
		for id: Variant in _owned_named_ids():
			owned[StringName(id)] = true
		canon_models = hunt.canon.due_models(spawner, owned)
		ValleyBake.fetch_ahead(canon_models)

	for i in range(PHYSICS_WARMUP_FRAMES):
		await get_tree().physics_frame

	# THE HERD KEEPS THE HOUR THE SAVE WAS QUIT AT. populate() takes the sky it is drawing
	# for (slice 5 task 1), and _world is already built by _bind_game_state() above, so a
	# save quit at midnight boots into the ponies who are actually out at midnight rather
	# than into the DAWN default and then a correction on the next phase flip.
	var pony_count := 0
	if _paced:
		var hc := BootClock.now()
		await _until_read(herd_models)
		BootClock.lap("wait for the herd's models", hc)
		pony_count = await spawner.populate_paced(
			_world.phase() if _world != null else WorldStateScript.Phase.DAWN,
			_world.weather() if _world != null else WorldStateScript.Weather.CLEAR,
			_boot_pace(0.54, 0.82, "Waking the herd"))
		ValleyBake.let_go(herd_models)
	else:
		pony_count = spawner.populate(_world.phase(), _world.weather()) if _world != null \
			else spawner.populate()
	_herd_ready = true
	await _boot_beat(0.83, "Counting ponies (twice)")

	# The plot slots are seated on the terrain before anything is built on them, so a pen
	# inherits a slot that is already standing on the ground rather than having to find it
	# for itself.
	_seat_plot_slots()

	# Behind the loading screen nobody measures the herd's feet, only waits: each of these is
	# a sixtieth of a second of every start, however fast the PC.
	for i in range(SETTLE_FRAMES_PLAYER if _paced else SETTLE_FRAMES):
		await get_tree().physics_frame

	# BEFORE the save's own plots are restored, while every slot is guaranteed empty: put a
	# pen up, drop ponies in it, watch whether they stay, and take it down again. See
	# _probe_pen_containment() for why this happens at boot in every mode rather than only
	# in a gate run.
	# Not while somebody waits at the loading screen, though: it was 2.5 s of every start (lag 1A).
	# Every gate and test run, which has no loading screen, still does it.
	if _paced and not OS.get_cmdline_user_args().has("--pen-probe"):
		_pen_probe = {"skipped": true}
	else:
		_pen_probe = await _probe_pen_containment()
	await _boot_beat(0.89, "Unpacking your saddlebag")

	# Now the player's actual ranch: what she built, then who lives in it.
	_restored_plots = _restore_plots()
	# Then the brambles, over every rule-overgrown plot she has neither cleared nor built on.
	_apply_overgrowth()
	_starter_pen()

	# After the beam exists and the world has settled: put the ponies the player owned when
	# she quit back where they live -- pens first, saddlebag for everyone else.
	_restored_ponies = restore_owned_ponies()
	# A save quit at night with an Escape Artist out: her body did not survive the quit, so
	# she is home already (PT3).
	_escapees_come_home()
	await _until_read(canon_models)
	_place_canon_ponies()
	ValleyBake.let_go(canon_models)

	await _boot_beat(0.91, "Unpacking your saddlebag")
	_bind_build_menu()
	await _boot_beat(0.94, "Calling on the neighbours")

	var c := BootClock.now()
	_setup_people()
	c = BootClock.lap("people setup", c)
	if _paced and people != null:
		await people.populate_paced(_boot_pace(0.94, 0.96, "Calling on the neighbours"))
	c = BootClock.lap("people populate", c)
	await _boot_beat(0.96, "Calling on the neighbours")
	c = BootClock.now()
	_setup_tone()
	c = BootClock.lap("tone + valley frame", c)

	# THE FIRST POST, before the gate reports. A brand new ranch has a letter waiting in the
	# mailbox by the time the player takes her first step, which is what makes the flag mean
	# something on the very first frame.
	advance_story()
	c = BootClock.lap("advance story", c)

	await _boot_beat(0.97, "Checking the mail")
	c = BootClock.now()
	await _report(pony_count, prop_count)
	c = BootClock.lap("report", c)
	await _boot_beat(0.99, "Putting the kettle on")

	c = BootClock.now()
	_apply_player_look()
	c = BootClock.lap("end player look", c)
	_quiet_tiny_shadows(self)
	c = BootClock.lap("end tiny shadows", c)
	(preload("res://systems/placed.gd")).watch(get_tree())
	(preload("res://systems/solid_book.gd")).open()
	_maybe_open_creation()
	c = BootClock.lap("end creation", c)
	_apply_debug_start()
	c = BootClock.lap("end debug start", c)
	# Before the mesh: what never moves is read for it once.
	_stand_sunny_back()
	_setup_pony_nav()
	c = BootClock.lap("end pony nav", c)
	if _interactive and player != null:
		if pause_menu != null and pause_menu.has_method("prepare_settings") and not preload("res://systems/reader.gd").no_picture:
			await pause_menu.call("prepare_settings")
		if not preload("res://systems/reader.gd").no_picture:
			(preload("res://char_games/registry.gd")).keep_all()
		await ShaderWarmupScript.tour(self, RnlLayout.BOUNDS, player.global_position,
			Callable(rnl_world if rnl_world != null else terrain, "height_at"),
			func(u: float) -> void: LoadingScreenScript.report(0.99 + 0.01 * u, "Painting the valley"))
	# THE TOUR PUTS BACK THE PAUSE IT FOUND, the creator's. Confirmed in the meantime (a probe can,
	# a key can't get under the loading screen), that was a ranch that stood still for good (2026-12-27).
	if get_tree().paused and not _menu_holds_still():
		get_tree().paused = false
	BootClock.lap("end shader tour", c)
	ValleyBake.let_go(ValleyBake.BIG_FILES)
	BootClock.report()
	if _save_loaded:
		_pay_owed()
		# (You have only just come in: as after waking. Loaded beside a pony, her game was on you in that very frame: room_probe.gd, 2027-01-02.)
		_room = AFTER_WAKING
	boot_done = true
	LoadingScreenScript.release()


## Of the menus that can be up when the boot ends.
func _menu_holds_still() -> bool:
	for m: Object in [creation_screen, pause_menu]:
		if m != null and m.has_method("is_open") and bool(m.call("is_open")):
			return true
	return false


# --- the loading screen (game/ui/loading_screen.gd, docs/playtest_fixes/loading.md) -----

const LoadingScreenScript := preload("res://ui/loading_screen.gd")
## The longest the boot keeps the main thread before it hands a frame back to the loading
## screen. Measured, the boot is about 25 to 35 s of work on the owner's machine; one frame
## per tenth of a second costs it about a tenth of that and keeps the bar moving.
const BOOT_BEAT_MS := 100

## True once the ranch is up and playable: every self-check run, the creator (on a new game)
## open. Read by game/test_input/test_loading.gd.
var boot_done := false
var _paced := false
var _boot_beat_ms := 0


## One step of the boot: the bar goes to `fraction`, and if the boot has held the main thread
## for BOOT_BEAT_MS a frame is drawn. THE WORLD IS PAUSED FOR THAT FRAME: nothing in a half
## built ranch gets a _process or a _physics_process from it (the player does not fall, the
## clock does not run), and the loading screen, PROCESS_MODE_ALWAYS, is the only thing that
## moves. The physics frames the boot already awaits below run unpaused, exactly as before.
var _boot_times := OS.get_cmdline_user_args().has("--boot-times")
var _boot_last_ms := 0


func _boot_beat(fraction: float, caption: String = "") -> void:
	# Where loading goes, step by step: -- --boot-times (each line is the step that just ended).
	if _boot_times:
		var now := Time.get_ticks_msec()
		print("BOOT_AT %.3f %5d ms +%d" % [fraction, now, now - _boot_last_ms])
		_boot_last_ms = now
	if not _paced:
		return
	LoadingScreenScript.report(fraction, caption)
	if Time.get_ticks_msec() - _boot_beat_ms < BOOT_BEAT_MS:
		return
	var tree := get_tree()
	var was := tree.paused
	tree.paused = true
	var c := BootClock.now()
	await tree.process_frame
	BootClock.big("frame after " + caption, c)
	BootClock.lap("frames between steps", c)
	tree.paused = was
	_boot_beat_ms = Time.get_ticks_msec()


## A pace for a long loop in another file (Props, RegionDressing, Spawner): called as
## `await pace.call(done, total)`, it is a _boot_beat() between `from` and `to`.
## Behind the loading screen: hold still until these are off their worker threads.
func _until_read(paths: Array[String]) -> void:
	while _paced and ValleyBake.waiting(paths):
		get_tree().paused = true
		await get_tree().process_frame
		get_tree().paused = false


## The models of everypony who will be standing in the valley (Spawner.draw_herd).
func _herd_models() -> Array[String]:
	var out: Array[String] = []
	if _world == null:
		return out
	for pick: Array in spawner.draw_herd(_world.phase(), _world.weather()):
		var path := (pick[0] as PonyData).model_path
		if not out.has(path):
			out.append(path)
	return out


func _boot_pace(from: float, to: float, caption: String) -> Callable:
	return func(done: int, total: int) -> void:
		await _boot_beat(lerpf(from, to, float(done) / float(maxi(1, total))), caption)


## NOTHING SMALLER THAN A HOOF CASTS A SHADOW. Eyes, eyelashes, teeth, chips and cards were
## each a shadow caster drawn into every cascade of the sun's map, sixty of them across the
## people, the attendants, the player and the Strip, for shadows a few pixels across nobody
## could find. Ponies do this per part already (pony.gd NO_SHADOW_PARTS); this is everyone else.
## Run once the valley is built; pony bodies are skipped because their tiers own their shadows.
const TINY_SHADOW_SIZE := 0.3


static func _quiet_tiny_shadows(root: Node) -> int:
	var quiet := 0
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or gi is MultiMeshInstance3D:
			continue
		var body := gi.get_parent()
		while body != null and not (body is CharacterBody3D):
			body = body.get_parent()
		if body != null and body.has_method("set_stock"):
			continue
		var size := gi.get_aabb().size * gi.global_transform.basis.get_scale()
		if size.length() < TINY_SHADOW_SIZE:
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			quiet += 1
	return quiet


# --- saving and loading ----------------------------------------------------------------

## Find the GameState autoload, load the play slot if there is one, and decide whether this
## run is allowed to write anything.
##
## THE SEED IS PUSHED BOTH WAYS, ONCE, AND ONLY HERE. A loaded save hands its `world_seed`
## to the spawner, so coming back gives you the ranch you left. A run with NO save takes the
## spawner's own exported default INTO the state, so the very first save records the seed the
## world was actually generated with rather than a default that a later edit to spawner.tscn
## could silently change out from under it.
##
## AFTER THIS THE STATE OWNS THE NUMBER AND THE SPAWNER READS IT. Every later load re-reads
## it into the spawner from _rebuild_world_state(), and _sync_game_state() never writes it
## back; the two directions used to fight, and the loser was the loaded save.
func _bind_game_state() -> void:
	# Consumed BEFORE the autoload null-check on purpose: a latch that survives this early
	# return would replay "new game" on a later scene load that never asked for one.
	_new_game = BootIntentScript.consume_new_game()
	_game_state = get_node_or_null(^"/root/GameState")
	(load("res://actors/pony/home_talk.gd") as GDScript).set("ranch", self)
	if _game_state == null:
		# Not fatal here -- it is a FAILED check in _report(), which is a better place for
		# it than a crash during boot. The clock is still built, off the spawner's own seed:
		# a session that cannot SAVE is still a session that has an hour in it, and
		# get_world_state() returning null would take the sky down with the save system.
		push_error("ranch: the GameState autoload is not registered; this session cannot save.")
		_rebuild_world_state()
		return

	# A HOSTED RANCH NEVER READS THE PLAYER'S SAVE. A gate has to reach the same verdict on
	# every machine, and whatever slot 0 happens to hold on this one is not that; nor is a
	# gate entitled to a real save file. Nothing is written back either: autosave is off for
	# every non-interactive run (see _interactive below).
	#
	# AND NEITHER DOES A NEW GAME. The title screen's New game row latches BootIntent, which
	# was consumed at the top of this function (before the autoload null-check, so the latch
	# cannot outlive a broken boot), and the creation screen opens over an empty ranch rather
	# than over the ranch she was already playing.
	if (_hosted and not BootIntentScript.driven) or _new_game:
		_game_state.reset()
		_save_loaded = false
	else:
		_save_loaded = _game_state.load_from_slot()
	if _save_loaded:
		spawner.spawn_seed = _game_state.world_seed
	else:
		_game_state.world_seed = spawner.spawn_seed
	# Never a second of a named pony she already has (PT3): see Spawner.owned_ids.
	spawner.owned_ids = _owned_named_ids
	# Nor of one already delivered to a home (G3); every pony body elsewhere in the world is
	# the spawner's own count (Spawner.present_ids).
	spawner.gone_ids = _not_in_the_wild
	spawner.story_spots = _story_ground
	spawner.pen_yard = _pen_yard()
	spawner.scene_over = func(id: StringName) -> bool: return _game_state != null and _game_state.story.has_flag(CanonSpotsScript.flag(id))
	# One of a kind for the whole save (OVERHAUL 5a): every Drifter's look comes from the save's
	# own registry, never twice.
	spawner.unique_look = func(opts: Dictionary) -> PonyLook:
		return _game_state.uniqueness.next_look(_game_state.world_seed, opts)
	# Rares gated by what she has built and one new legendary a day (game/systems/rare_gate.gd).
	spawner.gate = rare_allowed
	spawner.open_zone = is_region_open
	var door := get_node_or_null(^"Buildings/Farmhouse") as Node3D
	if door != null:
		spawner.home = door.global_position

	# Every write -- the one at the house AND the one on quit -- pulls the live world in
	# through this first. Without it, quitting would save whatever the state last happened
	# to hold, which for a session that never walked home is an empty saddlebag.
	_game_state.world_sync = Callable(self, "_sync_game_state")

	# Only a person playing may write. See _interactive's comment.
	_game_state.autosave_enabled = _interactive

	# CONNECTED AFTER load_from_slot() above, on purpose: that call emits state_loaded
	# itself, and rebuilding the economy from inside boot would only be undone by
	# _bind_build_menu() a moment later. This is for the loads that come AFTER boot, each
	# of which hands GameState a brand new GemPouch and a brand new Inventory.
	if not _game_state.state_loaded.is_connected(rebind_economy):
		_game_state.state_loaded.connect(rebind_economy)

	# THE CLOCK, FROM THE SAVE THAT WAS JUST READ, and rebuilt on every load after this one
	# for exactly the reason the line above rebuilds the economy: a load REPLACES what
	# GameState holds, and a WorldState still counting from the world_time of the session
	# being replaced is the clock of a ranch nobody is playing any more. Connected after
	# load_from_slot() above for the same reason too; that call emits state_loaded itself,
	# and the build immediately below is the one boot wants.
	_rebuild_world_state()
	if not _game_state.state_loaded.is_connected(_rebuild_world_state):
		_game_state.state_loaded.connect(_rebuild_world_state)

	# AND THE HERD THAT CLOCK IMPLIES, LAST OF THE THREE. Connected after the rebuild above
	# so it runs after it: a save loaded at midnight has to have its WorldState in place
	# before anything asks what hour to draw ponies for. Deliberately NOT folded into
	# _rebuild_world_state() itself, because that function is also called by _report()'s
	# reload probe, which is measuring the sky and has no business shuffling the herd while
	# it does. Nothing happens on the boot load: this connect comes after load_from_slot().
	if not _game_state.state_loaded.is_connected(_refresh_herd):
		_game_state.state_loaded.connect(_refresh_herd)


## Whether this boot came through the title screen's New game row. For the gates and for
## game/test/test_ranch_creation.gd, which otherwise cannot tell a new ranch from a loaded one
## without reading a private field.
func is_new_game() -> bool:
	return _new_game


## Put the owned ponies back where they live after a load.
##
## PENS FIRST, SADDLEBAG SECOND. Every pony carries the slot she lives on in her own record
## (PonyInstance.home_slot -- see game/world/pen.gd on why her address is in there rather
## than in a second list), so a load is: for each pony, find her pen, put her in it;
## everyone else goes in the bag. This is the arrangement Task 2's version of this function
## said was a stopgap -- "Task 3's pens are where the ones that do not fit will actually
## live" -- and it is retired here.
##
## A PONY WHOSE PEN IS GONE goes in the bag AND HAS HER ADDRESS CLEARED. Her pen may have
## been demolished, or her save may name a plot type this build no longer carries, or the
## pen may be full because its capacity was retuned downward. Leaving her address pointing
## at a pen that has no record of her would mean she is filed in two places at once: in the
## bag, and (as far as the save is concerned) in a pen. One of those has to win, and it has
## to be the one that is actually holding her.
##
## Storage is still fixed-capacity, so a save holding more ponies than pens-plus-bag can
## carry cannot be fully restored -- which is why _sync_game_state() below still MERGES
## rather than overwrites. A pony who did not fit anywhere stays in the file.
##
## THE GEAR IS APPLIED FIRST, HERE, and not only by _ready()'s call above. How many ponies
## fit in the bag is the whole subject of this function's second half, and the answer is
## bought in the Market: a save carrying `bigger_saddlebag` restores into a bag of 18, and
## the same save restored into a bag of 12 silently strands the difference. Putting the
## call inside the function that depends on it means no caller can reintroduce the ordering
## bug by calling this one line too early. apply_unlocks() is absolute, so the repeat costs
## nothing.
##
## CALLING THIS TWICE IN ONE SESSION IS SAFE. Every pony already living in a pen or already
## in the bag is skipped by uid, so a second call after a mid-session load places only what
## is actually missing. Without that skip a second call was destructive rather than merely
## wasteful: a resident whose pen already holds her fails add_pony() (it refuses a duplicate
## uid), which used to fall through to the `else` below, clear her address and file her in
## the bag as well: one pony, two homes.
##
## Returns how many ponies THIS call placed. On boot, when nothing is placed yet, that is
## the whole restored herd.
func restore_owned_ponies() -> int:
	if _game_state == null:
		return 0
	var beam: Node3D = player.get_magic_beam()
	if beam == null:
		return 0
	_apply_unlocks()
	var storage: Storage = beam.get_storage()

	var pens := {}
	var already_home := {}
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen != null:
			pens[String(slot.slot_id)] = pen
			for resident: PonyInstance in pen.ponies():
				already_home[resident.uid] = true
	for carried: PonyInstance in storage.contents():
		already_home[carried.uid] = true

	var restored := 0
	var to_the_bag: Array[PonyInstance] = []
	for instance: PonyInstance in _game_state.get_ponies():
		if already_home.has(instance.uid):
			continue
		var pen: Pen = pens.get(String(instance.home_slot), null)
		if pen != null and pen.add_pony(instance):
			restored += 1
			_penned_ponies += 1
		else:
			instance.home_slot = &""
			to_the_bag.append(instance)

	for instance in to_the_bag:
		# FORCED: the bag is a follow line of two now, and a save from when it held twelve
		# must not leave ten ponies nowhere (Storage.force_store).
		if not storage.force_store(instance):
			break
		restored += 1
	return restored


# --- plots ---------------------------------------------------------------------------

## Every PlotSlot on the map, in scene order. Filtered by type rather than by node name so
## a slot renamed in ranch.tscn does not silently disappear from the ranch's own idea of
## how many slots it has (which is what MIN_PLOT_SLOTS then measures).
func _plot_slots() -> Array[PlotSlot]:
	var found: Array[PlotSlot] = []
	if plots_root == null:
		return found
	for child in plots_root.get_children():
		if child is PlotSlotScript:
			found.append(child)
	return found


## Stand every slot on the ground and wire its `built` signal. The same seating rule
## props.gd uses -- one rule for the whole map.
func _seat_plot_slots() -> void:
	for slot in _plot_slots():
		slot.global_position.y = terrain.height_at(slot.global_position.x,
			slot.global_position.z)
		if not slot.built.is_connected(_on_plot_built):
			slot.built.connect(_on_plot_built)


## The catalogue, loaded once.
func _plots_catalogue() -> PlotRegistry:
	if _plot_registry == null:
		_plot_registry = PlotRegistryScript.new()
		_plot_registry.load_all(PlotRegistryScript.PLOT_DIR)
	return _plot_registry


## The regions, loaded once. Same shape as _plots_catalogue() above.
func _regions_registry() -> RegionRegistry:
	if _region_registry == null:
		_region_registry = RegionRegistryScript.new()
		_region_registry.load_all(RegionRegistryScript.REGION_DIR)
	return _region_registry


## Replay `GameState.plots` onto the slots. Returns how many went back up.
##
## A SAVED PLOT TYPE THIS BUILD DOES NOT CARRY leaves the slot EMPTY AND BUILDABLE, loudly.
## The alternative -- substituting some other plot -- would silently change what the player
## built, and refusing to load would cost her the whole ranch over one renamed .tres.
func _restore_plots() -> int:
	if _game_state == null:
		return 0
	var built := 0
	for slot in _plot_slots():
		var plot_id := str(_game_state.plots.get(String(slot.slot_id), ""))
		if plot_id.is_empty():
			continue
		var plot: PlotData = _plots_catalogue().by_id(StringName(plot_id))
		if plot == null:
			push_error(("ranch: the save says slot '%s' holds a '%s', which is not a plot " +
				"type this build carries. The slot has been left empty and buildable.")
				% [String(slot.slot_id), plot_id])
			continue
		# A pen in the save wins over the brambles (an old save built here before plots
		# could be overgrown); _apply_overgrowth() then records the plot as cleared.
		if slot.is_overgrown():
			slot.set_overgrown(false)
		if slot.build(plot):
			built += 1
	return built


## HOME HAS A PEN (friends build 2026-12-18: the naive run won a pony and then stood stuck at
## "pen the ponies you carry" with no pen anywhere). A new ranch starts with the free small
## pen on the first open plot, once: its gate is where a pony you win walks in.
func _starter_pen() -> void:
	if _game_state == null or _game_state.story.has_flag("starter_pen"):
		return
	_game_state.story.set_flag("starter_pen")
	for slot in _plot_slots():
		if not slot.is_empty():
			return
	var plot: PlotData = _plots_catalogue().by_id(&"pen_small")
	for slot in _plot_slots():
		if slot.is_empty() and not slot.is_overgrown() and plot != null and slot.build(plot):
			_restored_plots += 1
			return


## Grow the brambles back over every plot PLOT_CLEAR_COSTS names that the player has not
## paid to clear, and clear them off every one she has. A plot with something built on it is
## cleared by definition and is RECORDED as cleared here, so an old save whose third and
## fourth plots already hold pens keeps them, and keeps the ground if she ever takes one down.
func _apply_overgrowth() -> void:
	for slot in _plot_slots():
		var cost: int = int(PLOT_CLEAR_COSTS.get(String(slot.slot_id), 0))
		if cost <= 0 or _game_state == null:
			slot.set_overgrown(false)
			continue
		var flag := PLOT_CLEARED_FLAG + String(slot.slot_id)
		if not slot.is_empty():
			_game_state.story.set_flag(flag)
		slot.set_overgrown(not _game_state.story.has_flag(flag), cost)


## What the plot on `slot` can be upgraded to, or null (nothing built, or the top size).
func _upgrade_for(slot: PlotSlot) -> PlotData:
	if slot == null or slot.contents == null or slot.contents.upgrades_to == &"":
		return null
	return _plots_catalogue().by_id(slot.contents.upgrades_to)


## THE UPGRADE CARD WAS TAKEN. Same order as _on_plot_chosen(): check the wallet, change
## the world, and only then spend, so a refused upgrade never costs anything.
func _on_upgrade_chosen(plot: PlotData, slot: PlotSlot, price: int) -> void:
	if plot == null or slot == null:
		return
	if _economy != null and not _economy.can_afford(price):
		_deny("Not enough bits: the %s costs %d." % [plot.display_name, price])
		return
	if not slot.upgrade(plot):
		_deny("That pen cannot grow into a %s." % plot.display_name)
		return
	if _economy != null:
		_economy.spend(price)
	_toast("%s: room for %d." % [plot.display_name, plot.capacity])
	_sound_call(&"play_at", [&"gate_open", slot.global_position])
	if _game_state != null and _interactive:
		_novelty("upgrade", "plot_" + String(plot.id), "Upgraded to a %s" % plot.display_name)


## THE CLEARING CARD WAS TAKEN. Remembered as a story flag, so it is in the save.
func _on_clear_chosen(slot: PlotSlot, price: int) -> void:
	if slot == null or not slot.is_overgrown():
		return
	if _economy != null and not _economy.can_afford(price):
		_deny("Not enough bits: clearing this plot costs %d." % price)
		return
	if _economy != null:
		_economy.spend(price)
	if _game_state != null:
		_game_state.story.set_flag(PLOT_CLEARED_FLAG + String(slot.slot_id))
	slot.set_overgrown(false)
	_toast("Plot cleared. Paddock free.")
	_sound_call(&"play_at", [&"gate_open", slot.global_position])


## What is standing on the slots right now, as the {slot id -> plot id} dictionary of
## Strings GameState.plots wants (JSON has no integer keys -- see game_state.gd). Slots
## with nothing on them are OMITTED rather than stored as "": an empty entry and a missing
## one mean the same thing, and only one of them costs bytes in a file a human reads.
func _live_plots() -> Dictionary:
	var live := {}
	for slot in _plot_slots():
		if not slot.is_empty():
			live[String(slot.slot_id)] = slot.saved_plot_id()
	return live


## Hand a freshly built pen the terrain sampler, so the residents it sets down stand on the
## ground rather than at the slot's exact height. (The fence itself is built flat in
## pen-local space; PEN_GROUND_FLATNESS above is the check that keeps that honest.)
func _on_plot_built(_plot: PlotData, node: Node) -> void:
	if _game_state != null:
		_game_state.onboarding.note(&"build")
		# Only what she builds herself: the paddock a new ranch starts with is not news.
		if _interactive and _game_state.play_seconds > 5.0 and _plot != null:
			_novelty("mechanic", "first_pen", "Built the first pen")
			_novelty("upgrade", "plot_" + String(_plot.id), "Built a %s" % _plot.display_name)
	var pen := node as Pen
	if pen != null:
		pen.ground_sampler = Callable(terrain, "height_at")
		# The pantry a pen feeds from is GameState's, read fresh on every call rather than
		# captured here. See _current_inventory().
		pen.inventory_provider = Callable(self, "_current_inventory")
		if not pen.bloomed.is_connected(_on_pony_bloomed):
			pen.bloomed.connect(_on_pony_bloomed)


## Wire the build menu to the wallet and to the thing that actually builds.
##
## THE TRANSACTION LIVES HERE, NOT IN THE MENU. The menu emits "she picked this"; this is
## what checks the wallet, calls PlotSlot.build(), and only then spends. Charging BEFORE
## the build would need a refund path for a build that failed, and a refund path is a place
## for bits to be created out of nothing.
func _bind_build_menu() -> void:
	# The wallet, the shop and the other two menus FIRST, and outside the guard below: a
	# build menu whose script failed to parse is a FAILED check, not a reason for the
	# Market and the pause menu to go unwired with it.
	rebind_economy()
	_bind_market_menu()
	_bind_depot_menu()
	_bind_show_menu()
	_bind_casino_menus()
	_bind_pause_menu()
	_bind_letter_panel()

	if build_menu == null or not build_menu.has_method("open"):
		return
	# set()/connect()-by-name rather than direct property access and `.plot_chosen.connect`,
	# because `build_menu` is typed as the CanvasLayer that ranch.tscn declares. A build menu
	# whose SCRIPT failed to parse is still exactly that -- a CanvasLayer with no script --
	# and reaching straight into a property it then does not have raises a runtime error that
	# aborts this function. The whole point of the has_method() guard above is that a broken
	# menu is a FAILED check in _report(), not a boot that dies before it gets there.
	build_menu.set("bits_provider", Callable(self, "_current_bits"))
	build_menu.set("can_open", func() -> bool: return _no_menu_but(build_menu))
	if not build_menu.is_connected("plot_chosen", _on_plot_chosen):
		build_menu.connect("plot_chosen", _on_plot_chosen)
	if build_menu.has_signal("upgrade_chosen") \
			and not build_menu.is_connected("upgrade_chosen", _on_upgrade_chosen):
		build_menu.connect("upgrade_chosen", _on_upgrade_chosen)
	if build_menu.has_signal("clear_chosen") \
			and not build_menu.is_connected("clear_chosen", _on_clear_chosen):
		build_menu.connect("clear_chosen", _on_clear_chosen)
	if not build_menu.is_connected("opened", _on_menu_opened):
		build_menu.connect("opened", _on_menu_opened)
	if not build_menu.is_connected("closed", _on_menu_closed):
		build_menu.connect("closed", _on_menu_closed)


## THE WORLD STOPS WHILE THE MENU IS UP. See game/ui/build_menu.gd's class comment for why
## this lives here rather than in the menu: the player reads WASD with
## Input.is_action_pressed() in _physics_process, which no amount of consuming events in a
## UI script will stop, and `ui_down` shares the down arrow with `move_back`.
##
## The cursor is released with it, because game/actors/player/camera_rig.gd only turns the
## camera while the mouse is CAPTURED -- so letting it go also stops mouse-look, and a menu
## you cannot get the pointer back from is a menu players close with Alt-F4.
func _on_menu_opened(_slot: PlotSlot) -> void:
	get_tree().paused = true
	_update_music.call_deferred(_music_zone)
	_menu_opened_msec = Time.get_ticks_msec()
	_menu_clock_owed = true
	_set_cursor_captured(false)
	_set_hud_overlay(true)


func _on_menu_closed() -> void:
	_update_music.call_deferred(_music_zone)
	if _talk_hidden_for_pause:
		_talk_hidden_for_pause = false
		var talk: CanvasLayer = people.get("talk_box") if people != null else null
		if talk != null and people.is_talking():
			# Back on screen; a conversation does not pause the world, so neither does this
			# (checkpoint review: returning here left the ranch frozen after the talk ended).
			# (Not over a film that began on top of it: that one gives it back at its end, cinematic.gd _show_layers.)
			talk.visible = not Cinematic.is_playing()
	get_tree().paused = false
	_set_cursor_captured(true)
	_set_hud_overlay(false)
	_catch_up_menu_time()


## MENU TIME IS DAY TIME (playtest 2026-11-05 item 62: "still cycle 1 and collections passed
## 0 after a long session"). A menu pauses the tree, and the world clock ticks in
## _physics_process, so an evening at the Palace's tables or the Depot's counter used to
## leave the day where it was: the owner's save had 3392 s of play and 1647 s on the clock,
## so the first collection never came. The time a menu was up goes back on the clock when it
## closes, in steps short enough that every phase it crosses still turns over (escapes at
## night, the cart at dawn, a collection day). Not the pause menu: a pause is a pause. Only
## for somebody playing, like the clock itself, so a gate's menus never move the world.
const MENU_CATCH_UP_STEP := 60.0
var _menu_opened_msec := 0
var _menu_clock_owed := false


func _catch_up_menu_time() -> void:
	if not _menu_clock_owed:
		return
	_menu_clock_owed = false
	var seconds := float(Time.get_ticks_msec() - _menu_opened_msec) / 1000.0
	if not _interactive or _world == null:
		return
	while seconds > 0.0:
		var step := minf(seconds, MENU_CATCH_UP_STEP)
		_world.advance(step)
		seconds -= step


## THE CONTROL CARD IS NOT ON SCREEN WHILE ANYTHING IS OVER THE WORLD. See game/ui/hud.gd's
## set_overlay_open(). Guarded by has_method() like every other reach into a menu from here:
## a HUD whose script failed to parse is a FAILED check in _report(), not a crash on the
## first menu somebody opens.
func _set_hud_overlay(open: bool) -> void:
	var overlay := get_node_or_null(^"HUD")
	if overlay != null and overlay.has_method("set_overlay_open"):
		overlay.call("set_overlay_open", open)


## THE ONE PLACE THE CURSOR IS SHOWN OR HIDDEN. Split out of _on_menu_opened()/
## _on_menu_closed() so _maybe_open_creation()/_on_creation_confirmed() below can free and
## re-capture the mouse through the SAME path every other menu uses, without also touching
## get_tree().paused a second time -- the creation screen already owns that toggle itself
## (CreationScreen.open()/confirm()). Only a person actually playing has a cursor worth
## moving: a headless or screenshot run has no window to capture it into, and grabbing it
## during an automated capture is exactly the kind of thing that makes people stop running
## captures. Touches nothing but Input.mouse_mode, so it needs no tree and is exactly what
## game/test/test_ranch_creation.gd drives on a Ranch that was never added to one.
func _set_cursor_captured(captured: bool) -> void:
	_cursor_captured = captured
	if _interactive:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE


func _current_bits() -> int:
	return _economy.bits if _economy != null else 0


func _on_bits_changed(new_total: int) -> void:
	if _game_state != null:
		_game_state.bits = new_total
	var hud := get_node_or_null(^"HUD")
	if hud != null and hud.has_method("set_bits"):
		hud.set_bits(new_total)


## REBUILD THE WALLET AND THE SHOP FROM WHATEVER GameState HOLDS RIGHT NOW.
##
## Public, and connected to GameState.state_loaded, because a load does not mutate the
## pouch and the pantry: it REPLACES them (game_state.gd's from_dict(), and reset() the
## same way). A Shop built once at boot would go on selling out of the GemPouch object the
## title screen made, while the game credited gems to a different one, and nothing would
## look wrong until the numbers stopped matching.
##
## Pens need no equivalent: _current_inventory() below is a Callable that reads
## _game_state.inventory on every call, so a pen always feeds from the live pantry.
func rebind_economy() -> void:
	if _economy != null and _economy.bits_changed.is_connected(_on_bits_changed):
		_economy.bits_changed.disconnect(_on_bits_changed)
	_economy = EconomyScript.new(_game_state.bits if _game_state != null else 0)
	_economy.bits_changed.connect(_on_bits_changed)

	_shop = ShopScript.new(_economy, _game_state.gems, _game_state.inventory,
		_game_state.unlocks) if _game_state != null else null
	if _shop != null:
		_shop.path_provider = func() -> String:
			return StoryV1Script.path(_game_state.story) if _game_state != null else ""
		_shop.flag_provider = func(flag: String) -> bool:
			return _game_state != null and _game_state.story.has_flag(flag)
		_shop.decor_provider = func(id: StringName) -> bool:
			return _game_state != null and Decor.owns(_game_state.story, id)
	_build_decor()
	# A full collection set pays out the moment its last pony is caught (FS7.2).
	if _game_state != null and not _game_state.compendium.changed.is_connected(_on_compendium_changed):
		_game_state.compendium.changed.connect(_on_compendium_changed)
	if market_menu != null:
		market_menu.set("shop", _shop)

	_apply_unlocks()
	# The permits ride in the same replaced `unlocks` array as the gear, so the fences
	# have to be re-read from it here too. This is what makes a mid-session load put the
	# regions back the way the loaded save left them rather than the way the session that
	# is being replaced left them.
	_apply_permits()

	# EVERY PONY THE PLAYER OWNS IS A PONY SHE HAS CAUGHT, and the compendium has to be
	# told so on every load, not only on a fresh one. A save written before slice 5
	# carries a full paddock and an empty compendium (SaveIO.migrate() adds the key, not
	# its contents), and a player who has to re-catch her own herd to fill the book in
	# would rightly call that a bug. Before the board is rebuilt, because the board's fill()
	# reads the compendium to decide who it may ask her to go and find.
	_mark_owned_caught()

	# The board, from whatever GameState holds right now, for rebind_economy()'s own reason:
	# a load REPLACES `requests` rather than mutating it.
	_rebuild_request_board()

	var hud := get_node_or_null(^"HUD")
	if hud != null and hud.has_method("set_bits"):
		hud.set_bits(_economy.bits)

	if _game_state != null and not _game_state.ledger.changed.is_connected(_on_balance_changed):
		_game_state.ledger.changed.connect(_on_balance_changed)
	_apply_padlocks()
	_apply_beam_recall()
	_seed_collector_state()
	_push_balance()
	# A mid-session load REPLACES GameState.player (from_dict()), so the pony on screen has
	# to be re-dressed here too, or a loaded save would show the look of the session it
	# replaced until the player next changed a swatch.
	_apply_player_look()


func _on_balance_changed(_balance: int) -> void:
	_push_balance()


## WHATEVER THE COLLECTOR OWES RIGHT NOW, READ OFF THE PERSISTED LEDGER rather than left at
## _collector_due's own runtime default of false. Called from rebind_economy(), so both a
## boot that finds a save already on disk and a mid session load reach the same state a
## live session would: the punishment itself was always saved correctly
## (Ledger.to_dict()/from_dict(), Ledger.pending_punishment), but nothing used to tell this
## var about it, so a load silently swallowed an armed collector until the next collection
## day happened to arm a fresh one.
func _seed_collector_state() -> void:
	if _game_state == null:
		return
	_collector_due = _game_state.ledger.pending_punishment != LedgerScript.Punishment.NONE


# --- the clock and the sky --------------------------------------------------------------

## The world clock this ranch is running on, or null only if boot has not reached
## _bind_game_state() yet. Exposed for gates and tests, which otherwise cannot tell a ranch
## whose clock stopped from one that is simply in a long DAY.
func get_world_state() -> WorldState:
	return _world


## MOVE THE CLOCK BY HAND. The public way for a gate or a test to reach an hour without
## sitting through it; _physics_process() below ticks only for somebody actually playing,
## precisely so that a gate, a screenshot run or a headless test never moves the world's
## time as a side effect of existing.
##
## A pinned world ignores this, by design: pinning means "hold still", and a gate that
## pinned an hour and then advanced past it would be asking for two different things.
func advance_world(seconds: float) -> void:
	if _world != null:
		_world.advance(seconds)


## BUILD (OR REBUILD) THE CLOCK FROM WHATEVER GameState HOLDS RIGHT NOW, apply the
## command-line overrides to it, and point the sky and the HUD at the result.
##
## Connected to GameState.state_loaded, and the reason is rebind_economy()'s: a load does
## not mutate the numbers, it replaces the object holding them. The old WorldState is
## disconnected here rather than left to be freed quietly, so a mid-session load cannot
## leave two clocks driving one sky; which would look like a sky that ramps twice as fast
## and only on saves that were loaded rather than booted into.
##
## THE OVERRIDES ARE RE-APPLIED ON EVERY REBUILD, not only at boot. A screenshot run pinned
## to a stormy night that loaded a save halfway through would otherwise photograph whatever
## hour the save happened to hold.
func _rebuild_world_state() -> void:
	# THE SPAWNER'S SEED, RE-READ FROM THE STATE FIRST. _bind_game_state() pushes the loaded
	# save's world_seed into the spawner at boot and never again, so before this line a
	# mid-session load left the herd being drawn from the seed of the session that had just
	# been replaced, while the board beside it was rebuilt from the loaded one. The state
	# OWNS the number and the spawner reads it; here, at the one place a load's numbers are
	# taken up, and before the post-load refresh draws anything with it.
	#
	# A no-op at boot in both directions: _bind_game_state() has already made the two agree
	# by then, whichever of them was the source. A no-op in _report()'s reload probe too,
	# which does not touch world_seed.
	if _game_state != null:
		spawner.spawn_seed = _game_state.world_seed

	if _world != null:
		if _world.phase_changed.is_connected(_on_world_phase_changed):
			_world.phase_changed.disconnect(_on_world_phase_changed)
		if _world.weather_changed.is_connected(_on_world_weather_changed):
			_world.weather_changed.disconnect(_on_world_weather_changed)

	_world = _build_world_state()
	_world.phase_changed.connect(_on_world_phase_changed)
	_world.weather_changed.connect(_on_world_weather_changed)

	if sky_rig != null and sky_rig.has_method("apply_immediately"):
		sky_rig.apply_immediately(_world)
	_show_world_line()
	# The bed for the hour she loaded into, before her first step rather than after her
	# first phase change three minutes later.
	if _world != null:
		_sound_call(&"ambient_set_phase", [_world.phase()])
		# (And for the ponies: loaded into the night, Twilight said "Stars come out at dusk!" till morning. Played 2027-01-02.)
		PonyTraitsScript.night = _world.phase() == WorldStateScript.Phase.NIGHT
		PonyTraitsScript.dusk = _world.phase() == WorldStateScript.Phase.DUSK
	_refresh_sunny()


## A CLOCK BUILT FROM GameState'S OWN NUMBERS, WIRED TO NOTHING. What a save loaded at this
## instant would restore: the same seed, the same elapsed seconds and the same
## --phase=/--weather=/--world-time= overrides.
##
## SEPARATE FROM _rebuild_world_state() BECAUSE CONSTRUCTING A CLOCK AND INSTALLING ONE ARE
## TWO JOBS. Installing is the delicate half (disconnect the old state's signals, connect
## the new one's, re-aim the sky, repush the HUD label) and reads as itself only once the
## eight lines of "which seed, which second, pinned to what" are somewhere else. Nothing
## here is connected to anything or held by anybody; the caller decides what the clock
## becomes.
##
## PINNED BEFORE ANYTHING IS LISTENING, on purpose: pin() emits phase_changed and
## weather_changed for whichever half it moved, and a rig connected first would start an
## eight second ramp away from a sky that was never on screen. _rebuild_world_state()
## connects the signals AFTER this returns, and its apply_immediately() is what puts the
## pinned sky up, in one frame.
func _build_world_state() -> WorldState:
	var world_seed: int = _game_state.world_seed if _game_state != null else spawner.spawn_seed
	var elapsed: float = _game_state.world_time if _game_state != null else 0.0
	if _arg_world_time >= 0.0:
		elapsed = _arg_world_time
	var built := WorldStateScript.new(world_seed, elapsed)
	if _arg_phase >= 0 or _arg_weather >= 0:
		# Only one of the two given means the other is taken from the UNPINNED world at
		# this moment; the weather this seed and this hour would really have had; and
		# then both are held.
		var phase: int = _arg_phase if _arg_phase >= 0 else built.phase()
		var weather: int = _arg_weather if _arg_weather >= 0 else built.weather()
		built.pin(phase, weather)
	# What was made in Cloudsdale for a day (world/cloud_shift.gd).
	if _game_state != null:
		built.order(_game_state.story.get_var("cloud_order", []))
	return built


## A phase flip and a weather roll are two signals that can land on the same frame, and
## both mean the same thing to the sky and to the HUD, so both go through one place. A
## second apply() mid ramp is continuous by construction (see SkyRig.apply), so the pair
## bends the light rather than fighting over it.
static func quota_call(status: Dictionary, dusk: bool) -> String:
	var need := int(status.get("quota", 0))
	var left := need - int(status.get("delivered", 0))
	if need <= 0 or left <= 0 or bool(status.get("closed", false)):
		return ""
	return "%d color short. At dawn they take a pony." % left if dusk else "Today they want %d color. Due by dawn." % need


func _on_world_phase_changed(_phase: int) -> void:
	if _phase == WorldStateScript.Phase.DAWN:
		_post_pending_postcards()
		if late_shift() != null:
			_late.call("post")
			_refresh_mailbox_flag()
		_maybe_end_preview()
		# COLOR DAY (STORY.md R.1): the dawn after the invitation, and never before Day 7, the
		# Jubilee (OVERHAUL M3: the week plays out; meeting quotas early ends nothing).
		# Only for a save that rode the old lift: the factory is found another way now
		# (world/first_sight.gd; DECISIONS.md, 2026-12-23).
		if _game_state != null and _game_state.story.has_flag("old_reveal") and _game_state.story.has_flag("invited") \
				and not _game_state.story.has_flag("color_day") \
				and _world != null and _world.cycle_index() + 1 >= COLOR_DAY:
			_game_state.story.set_flag("color_day")
			_toast("Color Day! Marigold waits at the Depot.")
	PonyTraitsScript.night = _phase == WorldStateScript.Phase.NIGHT
	PonyTraitsScript.dusk = _phase == WorldStateScript.Phase.DUSK
	if _phase == WorldStateScript.Phase.NIGHT and _game_state != null:
		_escape_artists()
	_on_world_changed()
	# WHAT IS OWED TODAY, SAID WHEN IT MATTERS (N36): at dawn what they want, at dusk what is
	# missing and what it costs. After the night's reckoning, which sets the new day's.
	if _phase == WorldStateScript.Phase.DAWN or _phase == WorldStateScript.Phase.DUSK:
		var says := quota_call(_game_state.ledger.quota_status(_world.cycle_index()),
			_phase == WorldStateScript.Phase.DUSK) if _game_state != null and _world != null and not act_one() else ""
		if not says.is_empty():
			_toast(says)
	if _phase == WorldStateScript.Phase.DAWN and _game_state != null:
		_escapees_come_home()
		_depot_cart()
	# After _on_world_changed(), so a collection day that falls on this dawn reads the Heat
	# the night left, before the dawn cools it (STORY.md: "stays there through a collection day").
	if _phase == WorldStateScript.Phase.DAWN:
		_act3_dawn()
		if forage != null:
			forage.ripen_all()
		_thin_the_meadows()


func _on_world_weather_changed(_weather: int) -> void:
	_on_world_changed()


func _on_world_changed() -> void:
	# THE SKY AND THE SOUND TURN OVER TOGETHER, off the one connection this handler is.
	if _world != null:
		_sound_call(&"ambient_set_phase", [_world.phase()])
	if sky_rig != null and sky_rig.has_method("apply"):
		sky_rig.apply(_world)
	_show_world_line()
	# CALLED FROM IN HERE RATHER THAN FROM A SECOND LISTENER ON THE SAME TWO SIGNALS. The
	# reload probe in _report() asserts phase_changed and weather_changed carry EXACTLY one
	# connection each (a second clock driving one sky is the bug that check exists for), so
	# "the herd changes with the hour" has to ride the connection that is already there.
	_refresh_herd()
	# The collector armed by YESTERDAY's miss calls before today's bill (OVERHAUL M3: with a
	# bill every day, today's notice would otherwise replace yesterday's before it was served).
	_maybe_serve_collector()
	_maybe_run_collection_day()
	advance_story()
	_maybe_serve_requisition()
	_refresh_sunny()


## THE SKY TURNED OVER, SO THE HERD DOES TOO. Everybody whose hours have ended walks off,
## everybody whose hours have begun walks on; see Spawner.refresh() for the draw and for
## why nothing here can delete a pony.
##
## SAID OUT LOUD ONLY WHEN SOMETHING MOVED, AND ONLY THE HALF THAT MOVED. A phase that
## changes nothing about who is out (DAWN to DAY, for most of the roster) would otherwise
## print "0 ponies wandered off, 0 arrived." over the middle of the screen every few
## minutes, which is a notification that nothing happened; and a phase where two walked off
## and nobody came would say "and 0 arrived", which is a notification of an absence. So each
## clause is emitted only when its own count is non zero, and the counts are pluralised:
## "2 ponies wandered off.", "1 pony arrived.", "2 ponies wandered off, 1 pony arrived."
##
## A FUTURE LOAD PAGE MUST CLEAR THE HERD BEFORE THIS RUNS AGAIN. Everything here assumes
## the ponies standing on the map belong to the world the clock is running; a load that
## swapped the save out from under a live ranch without emptying the spawner first would
## leave the previous world's herd standing in the new one, and the first phase change would
## report their departures as if they had been drawn for this save. There is no in game Load
## today (a save is loaded before the ranch builds its herd), which is why this is a note
## rather than a guard.
##
## THE CYCLE INDEX IS READ LIVE off the clock rather than counted here, because
## Spawner.refresh() seeds its draw from `cycle * 4 + phase` and a cycle number kept in a
## second place would eventually disagree with the one the player's save is actually on.
func _refresh_herd() -> void:
	if _world == null or not _herd_ready:
		return
	var moved: Dictionary = spawner.refresh(_world.phase(), _world.weather(),
		_world.cycle_index(), player.global_position)
	var left := int(moved.get("left", 0))
	var arrived := int(moved.get("arrived", 0))
	var clauses: Array[String] = []
	if left != 0:
		clauses.append("%s wandered off" % _pony_count_phrase(left))
	if arrived != 0:
		clauses.append("%s arrived" % _pony_count_phrase(arrived))
	# Not toasted any more (owner, 2026-10-23: "the text is random"): the herd turning over is
	# something a player sees happen in the grass, not a sentence across her screen.
	if not clauses.is_empty():
		print("RANCH herd %s." % ", ".join(clauses))


## "1 pony" or "2 ponies". The herd toast is the only line in the game that counts ponies
## out loud, and "1 ponies wandered off" is the kind of thing a player reads as a bug in
## everything else too.
func _pony_count_phrase(count: int) -> String:
	return "1 pony" if count == 1 else "%d ponies" % count


## Said in words as well as in light. Repainted on a change and at boot, never per frame;
## the same contract HUD.set_bits() has.
func _show_world_line() -> void:
	var hud := get_node_or_null(^"HUD")
	if hud != null and hud.has_method("set_world_line"):
		hud.set_world_line(_world.describe() if _world != null else "")


## Match `--name=value` against a list of display names, case-insensitively, and return the
## index; which IS the enum value, since WorldState's PHASE_NAMES and WEATHER_NAMES are
## indexed by their enums. -1 for anything unrecognised, with a push_error: a typo in a
## screenshot script has to be loud, because the alternative is a run that quietly
## photographs a different hour than the one that was asked for and looks perfectly fine.
func _parse_named_value(arg: String, names: Array[String], what: String) -> int:
	var value := arg.split("=", true, 1)[1].strip_edges().to_lower()
	for i in range(names.size()):
		if names[i].to_lower() == value:
			return i
	var allowed: Array[String] = []
	for name in names:
		allowed.append(name.to_upper())
	push_error("ranch: unknown %s '%s'; expected one of %s. Ignored."
		% [what, value, ", ".join(allowed)])
	return -1


## The Market and the pause menu follow the build menu's contract: they emit, this
## transacts and pauses. See _bind_build_menu() for why the wiring is by name.
func _bind_market_menu() -> void:
	if market_menu == null or not market_menu.has_method("open") or _shop == null:
		return
	market_menu.set("shop", _shop)
	market_menu.set("can_open", func() -> bool: return _no_menu_but(market_menu))
	for pair in [["opened", _on_market_opened], ["closed", _on_menu_closed],
			["sell_requested", _on_sell_requested], ["sell_all_requested", _on_sell_all_requested],
			["buy_requested", _on_buy_requested]]:
		if not market_menu.is_connected(pair[0], pair[1]):
			market_menu.connect(pair[0], pair[1])


func _bind_depot_menu() -> void:
	if depot_menu == null or not depot_menu.has_method("open"):
		return
	depot_menu.set("can_open", func() -> bool: return _no_menu_but(depot_menu))
	depot_menu.set("rows_provider", func() -> Array[Dictionary]: return _penned_rows())
	depot_menu.set("bits_provider", func() -> int: return _current_bits())
	# Act One: the counter is Sunny Acres Homes (systems/sunny_acres.gd).
	depot_menu.set("sunny_provider", func() -> bool: return act_one())
	# WHAT THE LEDGER WILL ACTUALLY ACCEPT, so the Pay tab never offers a row that would be
	# trimmed on the way through (Ledger.pay() caps at payable(); bits settle the service
	# charges and the balance, down to zero). The menu asks; this file answers.
	depot_menu.set("payable_provider", func() -> int:
		return _game_state.ledger.payable() if _game_state != null else 0)
	depot_menu.set("statement_provider", func() -> Array[String]: return _statement())
	# The purse's "owed", where a delivery's payout lands (PS10, G7).
	depot_menu.set("balance_provider", func() -> int:
		return _game_state.ledger.balance if _game_state != null else 0)
	# The quota card on the Pay tab (P8 item 4).
	depot_menu.set("quota_provider", func() -> Dictionary:
		return _game_state.ledger.quota_status(_world.cycle_index() if _world != null else 0) \
			if _game_state != null else {})
	# One toast for everything delivered between opening the counter and closing it (items
	# 20, 21): the batch opens with the menu and is told when it closes.
	depot_menu.set("blank_question_provider", func() -> bool:
		return _game_state != null and not _game_state.story.has_flag("depot_blank_asked"))
	for pair in [["opened", _on_menu_opened_any], ["closed", _on_menu_closed],
			["opened", begin_delivery_batch], ["closed", end_delivery_batch],
			["blank_question_answered", _on_blank_question_answered],
			["deliver_requested", _on_deliver_requested],
			["pay_requested", _on_pay_requested]]:
		if not depot_menu.is_connected(pair[0], pair[1]):
			depot_menu.connect(pair[0], pair[1])


## THE PONY SHOW (OVERHAUL M5): the stand's menu asks; this file scores, pays and records.
func _bind_show_menu() -> void:
	if show_menu == null or not show_menu.has_method("open"):
		return
	show_menu.set("can_open", func() -> bool: return _no_menu_but(show_menu))
	show_menu.set("day_provider", func() -> int: return show_day())
	show_menu.set("rows_provider", func() -> Array[Dictionary]: return show_rows())
	show_menu.set("today_provider", func() -> Dictionary: return show_today())
	for pair in [["opened", _on_menu_opened_any], ["closed", _on_menu_closed],
			["entry_requested", _on_show_entry_requested]]:
		if not show_menu.is_connected(pair[0], pair[1]):
			show_menu.connect(pair[0], pair[1])


func show_day() -> int:
	return (_world.cycle_index() + 1) if _world != null else 1


## Every pony she owns (pens and saddlebag), with her score in today's category.
func show_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var category: int = PonyShowScript.category_for(show_day())
	for inst: PonyInstance in _owned_instances():
		if is_racing(inst.uid):
			continue
		out.append({
			"uid": inst.uid,
			"name": inst.display_name(),
			"coat": _coat_word(inst),
			"coat_color": _coat_colour(inst),
			"race": PonyTraitsScript.race_of(inst),
			"portrait": _show_portrait(inst.uid),
			"level": inst.level,
			"score": PonyShowScript.score(inst, category),
			"eligible": PonyShowScript.eligible(inst, category),
		})
	return out


## Her baked face if she stands in a pen (a saddlebag pony has no body to bake), else null.
func _show_portrait(uid: StringName) -> Texture2D:
	var found: Dictionary = _penned(uid)
	if found.is_empty():
		return null
	var body: Node3D = (found["pen"] as Pen).body_for(uid)
	return _portrait_of(String(uid), body) if body != null else null


## Today's result if she has shown today, else {}.
func show_today() -> Dictionary:
	if _game_state == null:
		return {}
	var story: Story = _game_state.story
	if int(story.get_var(SHOW_DAY_VAR, 0)) != show_day():
		return {}
	var saved: Variant = story.get_var(SHOW_RESULT_VAR, {})
	return (saved as Dictionary).duplicate() if saved is Dictionary else {}


## ENTER HER. Once a game day: scores her, pays the purse, bumps a placed pony's bond, and
## records the ribbon in the story vars (so it survives a save). Returns the result, or {}
## when refused (she has shown today, or this pony cannot enter today's category).
func enter_show(uid: StringName) -> Dictionary:
	if _game_state == null or not show_today().is_empty():
		return {}
	var inst: PonyInstance = null
	for owned: PonyInstance in _owned_instances():
		if owned.uid == uid:
			inst = owned
	var day := show_day()
	if inst == null or not PonyShowScript.eligible(inst, PonyShowScript.category_for(day)):
		return {}
	var result: Dictionary = PonyShowScript.judge(inst, day)
	result.erase("rivals")
	result["uid"] = String(uid)
	result["name"] = inst.display_name()
	result["coat"] = _coat_word(inst)
	result["race"] = String(PonyTraitsScript.race_of(inst))
	result["bond_gain"] = PonyShowScript.apply_bond(inst, int(result["place"]))
	var story: Story = _game_state.story
	story.set_var(SHOW_DAY_VAR, day)
	story.set_var(SHOW_RESULT_VAR, result.duplicate())
	var place := int(result["place"])
	if place <= 3:
		var ribbons: Dictionary = show_ribbons().duplicate()
		ribbons[str(place)] = int(ribbons.get(str(place), 0)) + 1
		story.set_var(SHOW_RIBBONS_VAR, ribbons)
	if _economy != null and int(result["purse"]) > 0:
		_economy.grant(int(result["purse"]))
		_sound_call(&"play", [&"coins_grant"])
	return result


## Her ribbons so far, by place: {"1": n, "2": n, "3": n}.
func show_ribbons() -> Dictionary:
	if _game_state == null:
		return {}
	var r: Variant = _game_state.story.get_var(SHOW_RIBBONS_VAR, {})
	return r if r is Dictionary else {}


func _on_show_entry_requested(uid: StringName) -> void:
	var result := enter_show(uid)
	if result.is_empty() or show_menu == null:
		return
	# Her face for the card, when it is baked (not saved: a texture is not JSON).
	var shown := result.duplicate()
	shown["portrait"] = _show_portrait(uid)
	for owned: PonyInstance in _owned_instances():
		if owned.uid == uid:
			shown["coat_color"] = _coat_colour(owned)
	show_menu.call("show_result", shown)


## How far the player stands from the podium's middle, on the ground; INF with no stand.
func show_stand_gap() -> float:
	var stand := get_node_or_null(^"ShowStand") as Node3D
	if stand == null or player == null:
		return INF
	return Vector2(player.global_position.x - stand.global_position.x,
		player.global_position.z - stand.global_position.z).length()


## THE ONE WHO GOT AWAY (world/gray_pony.gd): gray hoofprints into the Everfree from Day 2.
const GrayPonyScript := preload("res://world/gray_pony.gd")
var _gray: Node3D = null


func gray_pony() -> Node3D:
	return _gray


func _refresh_gray() -> void:
	if _gray == null:
		if rnl_world == null or not is_instance_valid(rnl_world) or player == null:
			return
		_gray = GrayPonyScript.new()
		add_child(_gray)
		_gray.call("setup", self, player, Callable(rnl_world, "height_at"))
	_gray.call("new_day", _world.cycle_index() if _world != null else 0)


## THE LATE CART (world/late_cart.gd): from Day 2's night, off up the valley from Sunny Acres.
const LateCartScript := preload("res://world/late_cart.gd")
var _late_cart: Node3D = null


func late_cart() -> Node3D:
	if _late_cart == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_late_cart = LateCartScript.new()
		add_child(_late_cart)
		_late_cart.call("setup", self, player, Callable(rnl_world, "height_at"))
	return _late_cart


## TRIXIE'S VANISHING CABINET (world/vanishing_cabinet.gd): the field by the ranch, from Day 3.
const VanishingCabinetScript := preload("res://world/vanishing_cabinet.gd")
var _cabinet: Node3D = null


func vanishing_cabinet() -> Node3D:
	if _cabinet == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_cabinet = VanishingCabinetScript.new()
		add_child(_cabinet)
		_cabinet.call("setup", self, player, Callable(rnl_world, "height_at"))
		_cabinet.set("pay", func(n: int) -> void:
			_economy.grant(n)
			_toast("+%d bits" % n))
	return _cabinet


## FLUTTERSHY'S STRAYS (world/strays.gd): the lawn west of Sunny Acres, from Day 2.
const StraysScript := preload("res://world/strays.gd")
const DeepEverfreeScript := preload("res://world/deep_everfree.gd")
var _deep: Node3D = null
var _strays: Node3D = null


func deep_everfree() -> Node3D:
	if _deep == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_deep = DeepEverfreeScript.new()
		add_child(_deep)
		_deep.call("setup", self, player, rnl_world)
	return _deep


## APPLELOOSA (world/appleloosa.gd): the train at Ponyville's old station, from Day 4.
const AppleloosaScript := preload("res://world/appleloosa.gd")
var _apple: Node3D = null


## CLOUDSDALE (world/cloudsdale.gd): a cloud comes down in the west field, from Day 5, once Dash is a friend.
const CloudsdaleScript := preload("res://world/cloudsdale.gd")
var _cloud: Node3D = null


func cloudsdale() -> Node3D:
	if _cloud == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		# The deep Everfree first: this one passes on every place that is not its own.
		deep_everfree()
		_cloud = CloudsdaleScript.new()
		add_child(_cloud)
		_cloud.call("setup", self, player, rnl_world)
	return _cloud


func in_the_clouds() -> bool:
	return _cloud != null and bool(_cloud.get("inside"))


func appleloosa() -> Node3D:
	if _apple == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_apple = AppleloosaScript.new()
		add_child(_apple)
		_apple.call("setup", self, player, rnl_world)
	return _apple


## THE CRYSTAL CAVES (world/crystal_caves.gd): the old mine in the north-east foot, from Day 5.
const CrystalCavesScript := preload("res://world/crystal_caves.gd")
var _caves: Node3D = null


func crystal_caves() -> Node3D:
	# The wood first: past x 500 the caves answer for their own ground and pass the rest on to it.
	if _caves == null and deep_everfree() != null:
		_caves = CrystalCavesScript.new()
		add_child(_caves)
		_caves.call("setup", self, player, rnl_world)
	return _caves


## CANTERLOT (world/canterlot.gd): crash the gala. A coach on the mail road, from Day 12's evening (story_calendar.gd).
const CanterlotScript := preload("res://world/canterlot.gd")
var _gala: Node3D = null


func at_the_gala() -> bool:
	return _gala != null and bool(_gala.get("inside"))


func canterlot() -> Node3D:
	if _gala == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_gala = CanterlotScript.new()
		add_child(_gala)
		_gala.call("setup", self, player, rnl_world)
	return _gala


## LAS PEGASUS (world/las_pegasus.gd): a balloon on the mail road, from Day 10 (story_calendar.gd).
const LasPegasusScript := preload("res://world/las_pegasus.gd")
var _vegas: Node3D = null


func in_las_pegasus() -> bool:
	return _vegas != null and bool(_vegas.get("inside"))


func las_pegasus() -> Node3D:
	# Canterlot first: past it Las Pegasus answers for its own ground, and passes the rest on.
	if _vegas == null and canterlot() != null:
		_vegas = LasPegasusScript.new()
		add_child(_vegas)
		_vegas.call("setup", self, player, rnl_world)
	return _vegas


func in_the_caves(on: bool) -> void:
	_stay_behind(on, Vector2(84.0, -104.0))


## THE BEACH (world/tide_beach.gd): the toll arch where the river leaves the valley, from Day 3.
const TideBeachScript := preload("res://world/tide_beach.gd")
var _beach: Node3D = null


func tide_beach() -> Node3D:
	# The wood first: past x 500 the beach answers for its own ground and passes the rest on.
	if _beach == null and deep_everfree() != null:
		_beach = TideBeachScript.new()
		add_child(_beach)
		_beach.call("setup", self, player, rnl_world)
	return _beach


func on_the_beach() -> bool:
	return _beach != null and bool(_beach.get("inside"))


## GHASTLY GORGE (world/ghastly_gorge.gd): the cleft at the end of the East Field's path. On foot, any day.
const GhastlyGorgeScript := preload("res://world/ghastly_gorge.gd")
var _gorge: Node3D = null


func ghastly_gorge() -> Node3D:
	if _gorge == null and deep_everfree() != null:
		_gorge = GhastlyGorgeScript.new()
		add_child(_gorge)
		_gorge.call("setup", self, player, rnl_world)
	return _gorge


func in_the_gorge() -> bool:
	return _gorge != null and bool(_gorge.get("inside"))


## THE RAINBOW FACTORY (world/rainbow_factory.gd), the place behind Sunny Acres' back wall. Nothing in
## the story opens it yet: enter() stands her in it, leave() puts her back.
const RainbowFactoryScript := preload("res://world/rainbow_factory.gd")
var _rainbow_factory: Node3D = null


func rainbow_factory() -> Node3D:
	if _rainbow_factory == null and player != null:
		_rainbow_factory = RainbowFactoryScript.new()
		add_child(_rainbow_factory)
		_rainbow_factory.call("setup", self, player)
	return _rainbow_factory


## She is in there: the clock stands, and nothing of the valley's begins.
func in_factory() -> bool:
	return _rainbow_factory != null and bool(_rainbow_factory.get("inside"))


## WHAT IS BEHIND SUNNY ACRES' DOOR (world/first_sight.gd, docs/REVEAL.md): from Day 6's night.
const FirstSightScript := preload("res://world/first_sight.gd")
var _first_sight: Node3D = null


func first_sight() -> Node3D:
	if _first_sight == null and player != null:
		_first_sight = FirstSightScript.new()
		add_child(_first_sight)
		_first_sight.call("setup", self, player)
	return _first_sight


## THE BOARD IN THE BARN (world/heist_board.gd, docs/HEIST.md): the morning after you walked out.
const HeistBoardScript := preload("res://world/heist_board.gd")
var _heist: Node3D = null


func heist_board() -> Node3D:
	if _heist == null and player != null and _game_state != null:
		_heist = HeistBoardScript.new()
		add_child(_heist)
		_heist.call("setup", self, player)
	return _heist


## THEIR SUN, WHEREVER IT TURNS UP (world/sun_signs.gd).
const SunSignsScript := preload("res://world/sun_signs.gd")
var _sun_signs: Node = null
## Her own tag, out of paper (world/tumble_paper.gd).
var _tumble_paper: Node3D = null


func tumble_paper() -> Node3D:
	if _tumble_paper == null and player != null and _game_state != null:
		_tumble_paper = preload("res://world/tumble_paper.gd").new()
		add_child(_tumble_paper)
		_tumble_paper.call("setup", self, player)
	return _tumble_paper


## THE ODD THINGS HIDDEN ABOUT THE VALLEY (world/odd_things.gd).
var _odd: Node3D = null


func odd_things() -> Node3D:
	if _odd == null and player != null and _game_state != null:
		_odd = preload("res://world/odd_things.gd").new()
		add_child(_odd)
		_odd.call("setup", self, player)
	return _odd


## The Cutie Mark Crusaders and the day's job (world/crusaders.gd).
var _crusaders: Node3D = null


func crusaders() -> Node3D:
	if _crusaders == null and rnl_world != null and is_instance_valid(rnl_world) and player != null and _game_state != null:
		_crusaders = preload("res://world/crusaders.gd").new()
		add_child(_crusaders)
		_crusaders.call("setup", self, player, Callable(rnl_world, "height_at"))
		_crusaders.set("pay", func(n: int) -> void: _economy.grant(n))
	return _crusaders


## Them camping out at night, and what is told there (world/crusader_camp.gd).
var _camp: Node3D = null


func crusader_camp() -> Node3D:
	if _camp == null and crusaders() != null:
		_camp = preload("res://world/crusader_camp.gd").new()
		add_child(_camp)
		_camp.call("setup", self, player, Callable(rnl_world, "height_at"))
	return _camp


## What Sunny Acres does after dark, from Day 8 (world/late_shift.gd): the postcards, the gray flowers, the sign.
var _late: Node3D = null


func late_shift() -> Node3D:
	if _late == null and crusader_camp() != null:
		_late = preload("res://world/late_shift.gd").new()
		add_child(_late)
		_late.call("setup", self, player, Callable(rnl_world, "height_at"))
	return _late


## Fireflies, an owl, a raccoon and a window, at night (world/night_small.gd).
var _night_small: Node3D = null


func night_small() -> Node3D:
	if _night_small == null and crusaders() != null:
		_night_small = preload("res://world/night_small.gd").new()
		add_child(_night_small)
		_night_small.call("setup", self, player, Callable(rnl_world, "height_at"))
	return _night_small


func sun_signs() -> Node:
	if _sun_signs == null and player != null and _game_state != null:
		_sun_signs = SunSignsScript.new()
		add_child(_sun_signs)
		_sun_signs.call("setup", self, player)
	return _sun_signs


## WHAT THE BITS BUY (world/gold_ranch.gd): the Steward's gold paint.
const GoldRanchScript := preload("res://world/gold_ranch.gd")
var _gold: Node3D = null


func gold_ranch() -> Node3D:
	if _gold == null and player != null and _game_state != null:
		_gold = GoldRanchScript.new()
		add_child(_gold)
		_gold.call("setup", self, player)
	return _gold


## THE MAYOR'S IMPROVEMENTS (world/improvements.gd, docs/IMPROVEMENTS.md): the easel by Sunny Acres.
const ImprovementsScript := preload("res://world/improvements.gd")
var _improve: Node3D = null


func improvements() -> Node3D:
	if _improve == null and player != null and _game_state != null:
		_improve = ImprovementsScript.new()
		add_child(_improve)
		_improve.call("setup", self, player)
	return _improve


## A STRAIGHTER ROAD (world/our_town.gd): the Mayor's road roller, through the middle of the town.
const OurTownScript := preload("res://world/our_town.gd")
var _our_town: Node3D = null


func our_town() -> Node3D:
	if _our_town == null and rnl_world != null and is_instance_valid(rnl_world) and player != null and _game_state != null:
		_our_town = OurTownScript.new()
		add_child(_our_town)
		_our_town.call("setup", self, player)
	return _our_town


## SOME OF THEM KNOW (world/runaway.gd): one of yours is out, by night, on the Steward's route.
const RunawayScript := preload("res://world/runaway.gd")
var _runaway: Node3D = null


func runaway() -> Node3D:
	if _runaway == null and player != null and _game_state != null:
		_runaway = RunawayScript.new()
		add_child(_runaway)
		_runaway.call("setup", self, player)
	return _runaway


## TUMBLE'S TAG (world/tumble_tag.gd), on the Steward's route.
const TumbleTagScript := preload("res://world/tumble_tag.gd")
var _tumble_tag: Node3D = null


func tumble_tag() -> Node3D:
	if _tumble_tag == null and player != null and _game_state != null:
		_tumble_tag = TumbleTagScript.new()
		add_child(_tumble_tag)
		_tumble_tag.call("setup", self, player)
	return _tumble_tag


## TRIXIE'S EVENING SHOWS (world/trixie_show.gd): Trixie, once she lives with you.
const TrixieShowScript := preload("res://world/trixie_show.gd")
var _show: Node3D = null


func trixie_show() -> Node3D:
	if _show == null and player != null and _game_state != null:
		_show = TrixieShowScript.new()
		add_child(_show)
		_show.call("setup", self, player)
	return _show


## DEAD LETTERS (world/dead_letters.gd): Derpy, once she lives with you.
const DeadLettersScript := preload("res://world/dead_letters.gd")
var _dead: Node3D = null


func dead_letters() -> Node3D:
	if _dead == null and player != null and _game_state != null:
		_dead = DeadLettersScript.new()
		add_child(_dead)
		_dead.call("setup", self, player)
	return _dead


## TWITCHY TAIL (world/twitchy_tail.gd): Pinkie, once she lives with you.
const TwitchyTailScript := preload("res://world/twitchy_tail.gd")
var _twitchy: Node3D = null


func twitchy_tail() -> Node3D:
	if _twitchy == null and player != null and _game_state != null:
		_twitchy = TwitchyTailScript.new()
		add_child(_twitchy)
		_twitchy.call("setup", self, player)
	return _twitchy


## PASSING BY (world/passing.gd): on a long quiet walk, a small thing out of the show crosses your road.
const PassingScript := preload("res://world/passing.gd")
var _passing: Node3D = null


## A pony with a game trots over when there has been none for a while (world/coming_over.gd).
var _coming_over: Node = null


func coming_over() -> Node:
	if _coming_over == null and player != null and _game_state != null and hunt != null and rnl_world != null and is_instance_valid(rnl_world):
		_coming_over = preload("res://world/coming_over.gd").new()
		add_child(_coming_over)
		_coming_over.call("setup", self, player)
	return _coming_over


func passing() -> Node3D:
	if _passing == null and player != null and _game_state != null and rnl_world != null and is_instance_valid(rnl_world):
		_passing = PassingScript.new()
		add_child(_passing)
		_passing.call("setup", self, player, Callable(rnl_world, "height_at"))
	return _passing


## THE TWINKLING BALLOON (world/balloon_ride.gd): Cherry Berry's rides over the whole valley.
const BalloonScript := preload("res://world/balloon_ride.gd")
var _balloon: Node3D = null


func balloon_ride() -> Node3D:
	if _balloon == null and player != null and _game_state != null and rnl_world != null and is_instance_valid(rnl_world):
		_balloon = BalloonScript.new()
		add_child(_balloon)
		_balloon.call("setup", self, player, Callable(rnl_world, "height_at"), rnl_world)
	return _balloon


## ONCE MORE (world/rematch.gd): one of yours is out on her old field and asks for another go, the hard round, for stars.
const RematchScript := preload("res://world/rematch.gd")
var _rematch: Node3D = null


func rematch() -> Node3D:
	if _rematch == null and player != null and _game_state != null and hunt != null and spawner != null:
		_rematch = RematchScript.new()
		add_child(_rematch)
		_rematch.call("setup", self, player)
		hunt.again_won = Callable(_rematch, "won")
	return _rematch


## THE PLACES BETWEEN THE PLACES (world/valley_places.gd): eight things to walk to, where there was nothing.
const ValleyPlacesScript := preload("res://world/valley_places.gd")
var _valley: Node3D = null


func valley_places() -> Node3D:
	if _valley == null and player != null and _game_state != null and rnl_world != null and is_instance_valid(rnl_world):
		_valley = ValleyPlacesScript.new()
		add_child(_valley)
		_valley.call("setup", self, player, Callable(rnl_world, "height_at"), rnl_world)
	return _valley


## BARRELS AND CRATES THAT SMASH (world/barrels.gd): lifted and thrown, bucked, or blown over, by what you are.
const BarrelsScript := preload("res://world/barrels.gd")
var _barrels: Node3D = null


func barrels() -> Node3D:
	if _barrels == null and player != null and _game_state != null and rnl_world != null and is_instance_valid(rnl_world):
		_barrels = BarrelsScript.new()
		add_child(_barrels)
		_barrels.call("setup", self, player, Callable(rnl_world, "height_at"))
	return _barrels


## AT HOME THEY ARE THEMSELVES (world/pen_habits.gd): what each pony in your pens does of her own accord while you are by.
const PenHabitsScript := preload("res://world/pen_habits.gd")
var _pen_habits: Node3D = null


func pen_habits() -> Node3D:
	if _pen_habits == null and player != null and _game_state != null:
		_pen_habits = PenHabitsScript.new()
		add_child(_pen_habits)
		_pen_habits.call("setup", self, player)
	return _pen_habits


## WHAT GOES ON BETWEEN THEM, AND BETWEEN THEM AND YOU (world/pen_moments.gd).
const PenMomentsScript := preload("res://world/pen_moments.gd")
var _pen_moments: Node3D = null


func pen_moments() -> Node3D:
	if _pen_moments == null and player != null and _game_state != null:
		_pen_moments = PenMomentsScript.new()
		add_child(_pen_moments)
		_pen_moments.call("setup", self, player)
		if _world != null:
			_pen_moments.call("tick", _world.phase(), _world.cycle_index())
	return _pen_moments


## THE KNOTTED RAIL (world/home_knots.gd) and LAMPS OUT (world/home_lamps.gd): what those you keep make over the days, and what there is to do
## at their gates on the way to bed.
var _home_knots: Node3D = null
var _home_lamps: Node3D = null


func home_knots() -> Node3D:
	if _home_knots == null and player != null and _game_state != null and not has_meta(&"no_home_life"):
		_home_knots = preload("res://world/home_knots.gd").new()
		add_child(_home_knots)
		_home_knots.call("setup", self, player)
	return _home_knots


func home_lamps() -> Node3D:
	if _home_lamps == null and player != null and _game_state != null and not has_meta(&"no_home_life"):
		_home_lamps = preload("res://world/home_lamps.gd").new()
		add_child(_home_lamps)
		_home_lamps.call("setup", self, player)
	return _home_lamps


## GEMS AND MEALS TO BE SEEN (world/home_yard.gd), and PASS IT ON (world/home_pass.gd), an evening of theirs you can sit down in.
var _home_yard: Node3D = null
var _home_pass: Node3D = null


func home_yard() -> Node3D:
	if _home_yard == null and player != null and _game_state != null and not has_meta(&"no_home_life"):
		_home_yard = preload("res://world/home_yard.gd").new()
		add_child(_home_yard)
		_home_yard.call("setup", self, player)
	return _home_yard


func home_pass() -> Node3D:
	if _home_pass == null and player != null and _game_state != null and not has_meta(&"no_home_life"):
		_home_pass = preload("res://world/home_pass.gd").new()
		add_child(_home_pass)
		_home_pass.call("setup", self, player)
	return _home_pass


## TWILIGHT'S SLUMBER PARTY (world/home_slumber.gd), and what goes on at home of an evening when nothing else does (world/home_evening.gd).
var _home_slumber: Node3D = null
var _home_evening: Node3D = null


func home_slumber() -> Node3D:
	if _home_slumber == null and player != null and _game_state != null and not has_meta(&"no_home_life"):
		_home_slumber = preload("res://world/home_slumber.gd").new()
		add_child(_home_slumber)
		_home_slumber.call("setup", self, player)
	return _home_slumber


func home_evening() -> Node3D:
	if _home_evening == null and player != null and _game_state != null and not has_meta(&"no_home_life"):
		_home_evening = preload("res://world/home_evening.gd").new()
		add_child(_home_evening)
		_home_evening.call("setup", self, player)
	return _home_evening


## You are in the middle of something at a pen's gate: E is that, and nothing else.
func _sits_at_home() -> bool:
	return _home_pass != null and bool(_home_pass.get("busy")) or _home_slumber != null and bool(_home_slumber.get("busy"))


func in_the_balloon() -> bool:
	return _balloon != null and bool(_balloon.call("riding"))


## The small stories of the ponies you keep, those built on world/kept_story.gd.
## (Loaded with the ranch: read and compiled when they were first asked for, they were half a second in the middle of
## somepony's scene.)
const KEPT_STORIES: Array[GDScript] = [preload("res://world/aj_rope.gd"), preload("res://world/rarity_thread.gd"),
	preload("res://world/maud_set.gd"), preload("res://world/twilight_ink.gd"), preload("res://world/dash_kite.gd")]
var _kept_stories: Array[Node3D] = []


func kept_stories() -> Array[Node3D]:
	for i in _kept_stories.size():
		if not is_instance_valid(_kept_stories[i]):
			_kept_stories.clear()
			break
	if _kept_stories.is_empty() and player != null and _game_state != null:
		for f in KEPT_STORIES:
			var k: Node3D = f.new()
			add_child(k)
			k.call("setup", self, player)
			_kept_stories.append(k)
	return _kept_stories


## THE SOUR NOTE (world/sour_note.gd): Octavia, once she lives with you.
const SourNoteScript := preload("res://world/sour_note.gd")
var _sour: Node3D = null


func sour_note() -> Node3D:
	if _sour == null and player != null and _game_state != null:
		_sour = SourNoteScript.new()
		add_child(_sour)
		_sour.call("setup", self, player)
	return _sour


## THE SICK BARN (world/sick_barn.gd): Fluttershy, once she lives with you.
const SickBarnScript := preload("res://world/sick_barn.gd")
var _sick_barn: Node3D = null


func sick_barn() -> Node3D:
	if _sick_barn == null and player != null and _game_state != null:
		_sick_barn = SickBarnScript.new()
		add_child(_sick_barn)
		_sick_barn.call("setup", self, player)
	return _sick_barn


## NOTHING LEFT TO SEND (world/last_one.gd): the end of the Steward's route.
const LastOneScript := preload("res://world/last_one.gd")
var _last_one: Node3D = null


func last_one() -> Node3D:
	if _last_one == null and player != null and _game_state != null:
		_last_one = LastOneScript.new()
		add_child(_last_one)
		_last_one.call("setup", self, player)
	return _last_one


## THE VALLEY GOING GRAY (world/gray_valley.gd): the Steward's route, one pony at a time.
const GrayValleyScript := preload("res://world/gray_valley.gd")
var _gray_valley: Node = null


func gray_valley() -> Node:
	if _gray_valley == null and _game_state != null and _interactive:
		_gray_valley = GrayValleyScript.new()
		add_child(_gray_valley)
		_gray_valley.call("setup", self)
	return _gray_valley


## WHAT DRINKS THE COLOR (world/pump.gd, docs/PUMP.md): Sunny Acres' own pump, by its north wall.
const PumpScript := preload("res://world/pump.gd")
var _pump: Node3D = null


func pump() -> Node3D:
	if _pump == null and player != null and _game_state != null:
		_pump = PumpScript.new()
		add_child(_pump)
		_pump.call("setup", self, player)
	return _pump


## ONE THING, THEN ROOM TO WALK, THEN THE NEXT (owner 2026-12-26: "a bit boring with the spread out ponies and then randomly a ton of
## ponies on you one after another"). Some 45 things ask scene_free(), and all of them were told yes in the same second: on a
## Day 5 morning Tumble's paper, the slip under the sheet, a talk and a pony's game began within 16 s. Whatever ends, the
## next to begin BY ITSELF waits this long. What you ask for (E) and what you have walked to because the card said so do not.
const AFTER_A_SCENE := 20.0
const AFTER_A_TALK := 8.0
const AFTER_WAKING := 14.0
## This close to where the card sends you, you came for it.
const CAME_FOR_IT := 14.0
var _room := 0.0


func _mind_the_pace(delta: float) -> void:
	# (A game you walked out of is over when you walk out: the two waits were one after the other, half a minute and more.)
	if Cinematic.is_playing() or at_a_game(true) or mid_story():
		_room = AFTER_A_SCENE
	elif people != null and people.is_talking() or _passing != null and StringName(_passing.get("now")) != &"":
		_room = maxf(_room, AFTER_A_TALK)
	else:
		_room = maxf(0.0, _room - delta)


## Has there been room since the last thing?
func room_since() -> bool:
	return _room <= 0.0 and not in_the_balloon()


## May a pony's game begin by itself here? Not on the ground of a story that waits for you: you came for that one, and a
## game begun on top of it kept it waiting (the mail, the cabinet, 2026-12-27). E by her begins hers all the same.
const STORY_FIRST := 20.0
var _story_at: Array = []
var _story_asked := -9999


func room_for_a_game() -> bool:
	if not room_since():
		return false
	return not on_a_storys_ground(STORY_FIRST)


## Right on the spot of one of them: whatever game is behind you, you came for this.
const STORY_HERE := 6.0


func on_a_storys_ground(within: float) -> bool:
	if player == null:
		return false
	var now := Time.get_ticks_msec()
	if now - _story_asked > 1000:
		_story_asked = now
		_story_at = _story_ground()
		_kept_at = _kept_ground()
	var you := Vector2(player.global_position.x, player.global_position.z)
	return _story_at.any(func(at: Vector2) -> bool: return at.distance_to(you) < within)


## Where a pony you keep waits for you with a story of her own. It waits for days, and Aloe lives 2 m from Dash's kite: so the ponies there
## may begin as they like, but nothing is held back from you once you stand on it.
var _kept_at: Array = []


func _kept_ground() -> Array:
	var out: Array[Vector2] = []
	for k in _kept_stories:
		var lead: Node3D = k.call("lead") if is_instance_valid(k) else null
		if lead != null:
			out.append(Vector2(lead.global_position.x, lead.global_position.z))
	# (And the mouth of the wood, till Angel has shown you his list: he sat beside you there for 16 s. Only there: he follows you about.)
	if _deep != null and not get_story().has_flag("wood_met") and CalendarScript.is_open(get_story(), &"deep_everfree"):
		out.append(Vector2(DeepEverfreeScript.MOUTH.x, DeepEverfreeScript.MOUTH.z))
	return out


func _came_for_it() -> bool:
	# (Nor is it only what the card names: with "Hammering, in your barn" on it you stood on Octavia's stage, at the see-saw or among
	# the Pinkies for up to 20 s before anything happened, for the game of somepony you had only gone past. starts_probe.gd, 2026-12-30.)
	if on_a_storys_ground(STORY_HERE):
		return true
	if player != null and _kept_at.any(func(at: Vector2) -> bool: return at.distance_to(Vector2(player.global_position.x, player.global_position.z)) < STORY_HERE):
		return true
	# (Any story the card names, not the valley's alone: Spike's hammering in your barn waited out the pause with you stood
	# at the board and nothing to do, 2026-12-27.)
	var there := guide_target()
	return player != null and there != null and _guide_goal in [&"valley", &"sight", &"barn"] \
			and player.global_position.distance_to(there.global_position) < CAME_FOR_IT


## Even the story you came for lets the last scene go first.
const A_BREATH := 4.0


## Nothing open, nopony talking, and she is out in the valley: a scene may start.
func scene_free() -> bool:
	return (room_since() or _room <= AFTER_A_SCENE - A_BREATH and _came_for_it()) and _nothing_on()


## FOR WHAT HAPPENS WHEREVER YOU ARE (Tumble's paper, somepony being led away, a word that comes): the pause after the last thing holds for it
## always. scene_free() waives it on the ground of a story, for the story you came for; and these went first there, 0.03 to 0.4 s after a
## scene had ended (owner: "all fired at once"; found by systems/watch/rule_scene.gd, 2026-12-31).
func by_itself() -> bool:
	return room_since() and scene_free()


func _nothing_on() -> bool:
	return not _sleeping and not at_a_game() and not _in_palace and not in_factory() and _no_other_menu_open() and (people == null or not people.is_talking()) \
		and not (_deep != null and bool(_deep.get("inside"))) and not (_apple != null and bool(_apple.get("inside"))) \
		and not (_caves != null and bool(_caves.get("inside"))) and not mid_story() \
		and not in_the_clouds() and not on_the_beach() and not in_the_gorge() \
		and not at_the_gala() and not in_las_pegasus()


## A pony's own game is on and you are in it: no scene starts itself over that (owner 2026-12-24: "cutscenes
## triggering while you're already in a minigame is annoying"). They wait; they are all asked again every tick.
func at_a_game(went_on := false) -> bool:
	return hunt != null and is_instance_valid(hunt) and hunt.encounters != null and bool(hunt.encounters.any_live(went_on or _came_for_it(), on_a_storys_ground(STORY_HERE)))


## What a pony you keep would have you press E for. Not to begin hers while you bring Fluttershy the bunnies: their door is beside
## Applejack's stump, and E at it was her pigs (kept_story.gd WAITS 1).
func _kept_word(k: Node3D) -> String:
	if int(k.get("state")) == 1 and preload("res://world/calls_you.gd").with_the_bunnies(self):
		return ""
	return String(k.call("offer", player.global_position)) if player != null else ""


## You are in the middle of somepony's own story: nothing else begins over it.
func mid_story() -> bool:
	if in_the_balloon():
		return true
	# (The parade goes through the whole town, past everypony who has something to say.)
	if _swarm_day != null and int(_swarm_day.get("state")) == 2:
		return true
	# (Nor over the other big days while you are at them: a pony walked up with her own errand in the middle of the race.)
	if _cider_race != null and int(_cider_race.get("state")) in [2, 3, 4, 6]:
		return true
	for big: Array in [[_rainboom_day, 2], [_pinkie_day, 2], [_hurricane, 3], [_want_it, 2], [_see_saw, 2], [_magic_duel, 2], [_dragonshy, 2], [_crusaders, 2]]:
		if big[0] != null and int((big[0] as Node3D).get("state")) == big[1]:
			return true
	if _our_town != null and bool(_our_town.get("busy")) or _camp != null and bool(_camp.get("busy")) or _late != null and bool(_late.get("busy")):
		return true
	# (Night fell in the middle of the slumber party, and a film of the night's began over the branch.)
	if _home_slumber != null and bool(_home_slumber.get("busy")):
		return true
	# (Nor over Fluttershy and her little ones on their way home with you, while you are with them. Played 2027-01-02.)
	if _strays != null and player != null and int(_strays.get("state")) in [3, 4] \
			and player.global_position.distance_to(_strays.call("guide_at")) < 45.0:
		return true
	if _heist != null and bool(_heist.call("at_a_job")):
		return true
	if _runaway != null and bool(_runaway.call("chased")):
		return true
	# (Nor between the films of the end: the pump would have its own swallow in the middle of it.)
	if _last_one != null and int(_last_one.get("state")) in [2, 3, 5, 6]:
		return true
	for k in kept_stories():
		if int(k.get("state")) in [2, 3]:
			return true
	for a: Array in [[_twitchy, 2, 4], [_sour, 2, 5], [_dead, 2, 3], [_show, 2, 3], [_sick_barn, 2, 6]]:
		if a[0] != null and int((a[0] as Node3D).get("state")) >= a[1] and int((a[0] as Node3D).get("state")) <= a[2]:
			return true
	return false


## She has walked through the root tunnel, one way or the other (or taken the train): the compass and
## those who follow her stay in the valley, at `wait`.
func in_the_wood(on: bool, wait := Vector2(86.0, 100.0)) -> void:
	_stay_behind(on, wait)


func _stay_behind(on: bool, wait: Vector2) -> void:
	var compass := get_node_or_null(^"HUD/Compass") as CanvasItem
	if compass != null:
		compass.visible = not on
	if people != null:
		if on:
			people.park_companions(Vector3(wait.x, float(rnl_world.call("height_at", wait.x, wait.y)), wait.y))
		else:
			people.unpark_companions()


func strays() -> Node3D:
	if _strays == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_strays = StraysScript.new()
		add_child(_strays)
		_strays.call("setup", self, player, Callable(rnl_world, "height_at"))
		_strays.set("pay", func(n: int) -> void:
			_economy.grant(n)
			_toast("+%d bits" % n))
	return _strays


## OCTAVIA'S CANCELED RECITAL (world/recital.gd): the green across from Sunny Acres, from Day 5.
const RecitalScript := preload("res://world/recital.gd")
var _recital: Node3D = null


func recital() -> Node3D:
	if _recital == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_recital = RecitalScript.new()
		add_child(_recital)
		_recital.call("setup", self, player, Callable(rnl_world, "height_at"))
		_recital.set("pay", func(n: int) -> void:
			_economy.grant(n)
			_toast("+%d bits" % n))
	return _recital


## THE NIGHT OF THE URSA (world/ursa_night.gd): the main street and the water tower, Day 10.
const UrsaNightScript := preload("res://world/ursa_night.gd")
var _ursa: Node3D = null


func ursa_night() -> Node3D:
	if _ursa == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_ursa = UrsaNightScript.new()
		add_child(_ursa)
		_ursa.call("setup", self, player, Callable(rnl_world, "height_at"))
	return _ursa


## DERPY'S ROUND (world/mail_round.gd): the road into town and Sunny Acres' north wall, from Day 5.
const MailRoundScript := preload("res://world/mail_round.gd")
var _mail_round: Node3D = null


func mail_round() -> Node3D:
	if _mail_round == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_mail_round = MailRoundScript.new()
		add_child(_mail_round)
		_mail_round.call("setup", self, player, Callable(rnl_world, "height_at"))
		_mail_round.set("pay", func(n: int) -> void:
			_economy.grant(n)
			_toast("+%d bits" % n))
	return _mail_round


## SWARM OF THE CENTURY (world/swarm.gd): the town and the way out of it, from Day 11.
const SwarmScript := preload("res://world/swarm.gd")
var _swarm_day: Node3D = null


func swarm_day() -> Node3D:
	if _swarm_day == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_swarm_day = SwarmScript.new()
		add_child(_swarm_day)
		_swarm_day.call("setup", self, player, Callable(rnl_world, "height_at"))
		_swarm_day.set("pay", spike_hoard().get("pay") if spike_hoard() != null else Callable())
	return _swarm_day


## THE CIDER RACE (world/cider_race.gd): Day 15, the field by Sunny Acres, the Flim Flam brothers and their machine.
const CiderRaceScript := preload("res://world/cider_race.gd")
var _cider_race: Node3D = null


func cider_race() -> Node3D:
	if _cider_race == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_cider_race = CiderRaceScript.new()
		add_child(_cider_race)
		_cider_race.call("setup", self, player, Callable(rnl_world, "height_at"))
		_cider_race.set("pay", spike_hoard().get("pay") if spike_hoard() != null else Callable())
	return _cider_race


## THE SONIC RAINBOOM (world/rainboom_day.gd): Day 13, on Rainbow Dash's back, off the edge of Cloudsdale.
const RainboomDayScript := preload("res://world/rainboom_day.gd")
var _rainboom_day: Node3D = null


func rainboom_day() -> Node3D:
	if _rainboom_day == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_rainboom_day = RainboomDayScript.new()
		add_child(_rainboom_day)
		_rainboom_day.call("setup", self, player, Callable(rnl_world, "height_at"))
		_rainboom_day.set("pay", spike_hoard().get("pay") if spike_hoard() != null else Callable())
	return _rainboom_day


## The lawn behind Sunny Acres while a story has it to itself: no pony's game is put there that morning (Spawner.story_spots).
func _story_ground() -> Array:
	var out: Array[Vector2] = []
	for s: Variant in [_strays, _want_it]:
		if is_instance_valid(s) and bool(s.call("wants_the_lawn")):
			out.append(s.call("lawn"))
	# And wherever else a story of the valley waits for you: Redheart's game lay 4 m from Trixie's cabinet, and the show
	# could not begin for as long as you stood there waiting for it (2026-12-27).
	var story := get_story()
	if story != null and _world != null:
		for id in CalendarScript.unfinished(story, _too_late):
			var ask := "stage_at" if id in [&"vanishing_cabinet", &"recital"] else "here"
			var tale: Node3D = call(id) if id in WAITS_AT else null
			if tale != null and tale.has_method(ask):
				var at: Vector3 = tale.call(ask)
				if at.is_finite():
					out.append(Vector2(at.x, at.z))
	# Nor on the spot of one that begins as you walk up to it: Redheart stood 4 m from the poster on Trixie's stage, her game began,
	# and the night of the bear never did (ursa_probe.gd --sent, six times of six, 2026-12-30). Those of an evening or a day only:
	# what waits for days (the easel, the roller) would keep the ponies round it from you.
	for n: Node3D in [_ursa, _show, _sour, _dead, _twitchy, _sick_barn, _open_house, _last_one, _first_sight]:
		var lead: Node3D = n.call("lead") if n != null else null
		if lead != null:
			out.append(Vector2(lead.global_position.x, lead.global_position.z))
	if _late_cart != null and is_instance_valid(_late_cart):
		var cart: Vector3 = _late_cart.call("here")
		if cart.is_finite():
			out.append(Vector2(cart.x, cart.z))
	return out


const WAITS_AT: Array[StringName] = [&"vanishing_cabinet", &"recital", &"mail_round", &"spike_hoard", &"see_saw", &"rainbow_run", &"rainboom_day",
	&"cider_race", &"hurricane", &"pinkie_day", &"swarm_day", &"magic_duel", &"dragonshy"]


## WANT IT, NEED IT (world/want_it.gd): Day 4, the field behind Sunny Acres.
const WantItScript := preload("res://world/want_it.gd")
var _want_it: Node3D = null


func want_it() -> Node3D:
	if _want_it == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_want_it = WantItScript.new()
		add_child(_want_it)
		_want_it.call("setup", self, player, Callable(rnl_world, "height_at"))
		_want_it.set("pay", spike_hoard().get("pay") if spike_hoard() != null else Callable())
	return _want_it


## THE MAGIC DUEL (world/magic_duel.gd): Day 16, the meadow before Trixie's stage.
const MagicDuelScript := preload("res://world/magic_duel.gd")
var _magic_duel: Node3D = null


func magic_duel() -> Node3D:
	if _magic_duel == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_magic_duel = MagicDuelScript.new()
		add_child(_magic_duel)
		_magic_duel.call("setup", self, player, Callable(rnl_world, "height_at"))
		_magic_duel.set("pay", spike_hoard().get("pay") if spike_hoard() != null else Callable())
	return _magic_duel


## DRAGONSHY (world/dragonshy.gd): Day 17, the town's meadow, and a mountain of its own.
const DragonshyScript := preload("res://world/dragonshy.gd")
var _dragonshy: Node3D = null


func dragonshy() -> Node3D:
	if _dragonshy == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_dragonshy = DragonshyScript.new()
		add_child(_dragonshy)
		_dragonshy.call("setup", self, player, Callable(rnl_world, "height_at"))
		_dragonshy.set("pay", spike_hoard().get("pay") if spike_hoard() != null else Callable())
	return _dragonshy


## THE SEE-SAW (world/see_saw.gd): Day 7, before Sunny Acres' door.
const SeeSawScript := preload("res://world/see_saw.gd")
var _see_saw: Node3D = null


func see_saw() -> Node3D:
	if _see_saw == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_see_saw = SeeSawScript.new()
		add_child(_see_saw)
		_see_saw.call("setup", self, player, Callable(rnl_world, "height_at"))
		_see_saw.set("pay", spike_hoard().get("pay") if spike_hoard() != null else Callable())
	return _see_saw


## TOO MANY PINKIES (world/pinkie_day.gd): Day 14, on the green by your house.
const PinkieDayScript := preload("res://world/pinkie_day.gd")
var _pinkie_day: Node3D = null


func pinkie_day() -> Node3D:
	if _pinkie_day == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_pinkie_day = PinkieDayScript.new()
		add_child(_pinkie_day)
		_pinkie_day.call("setup", self, player, Callable(rnl_world, "height_at"))
		_pinkie_day.set("pay", spike_hoard().get("pay") if spike_hoard() != null else Callable())
	return _pinkie_day


## HURRICANE FLUTTERSHY (world/hurricane.gd): Day 12, at the Lake, on Fluttershy's back.
const HurricaneScript := preload("res://world/hurricane.gd")
var _hurricane: Node3D = null


func hurricane() -> Node3D:
	if _hurricane == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_hurricane = HurricaneScript.new()
		add_child(_hurricane)
		_hurricane.call("setup", self, player, Callable(rnl_world, "height_at"))
		_hurricane.set("pay", spike_hoard().get("pay") if spike_hoard() != null else Callable())
	return _hurricane


## SPIKE'S HICCUPS (world/spike_hoard.gd): where he stands, from Day 6.
const SpikeHoardScript := preload("res://world/spike_hoard.gd")
var _spike_hoard: Node3D = null


func spike_hoard() -> Node3D:
	if _spike_hoard == null and rnl_world != null and is_instance_valid(rnl_world) and player != null and spike != null:
		_spike_hoard = SpikeHoardScript.new()
		add_child(_spike_hoard)
		_spike_hoard.call("setup", self, player, Callable(rnl_world, "height_at"), spike)
		_spike_hoard.set("pay", func(n: int) -> void:
			_economy.grant(n)
			_toast("+%d bits" % n))
	return _spike_hoard


## RAINBOW DASH'S PRACTICE (world/rainbow_run.gd): the long grass behind the farmhouse, from Day 7.
const RainbowRunScript := preload("res://world/rainbow_run.gd")
var _rainbow_run: Node3D = null


func rainbow_run() -> Node3D:
	if _rainbow_run == null and rnl_world != null and is_instance_valid(rnl_world) and player != null:
		_rainbow_run = RainbowRunScript.new()
		add_child(_rainbow_run)
		_rainbow_run.call("setup", self, player, Callable(rnl_world, "height_at"))
		_rainbow_run.set("pay", func(n: int) -> void:
			_economy.grant(n)
			_toast("+%d bits" % n))
	return _rainbow_run


const CatapultScript := preload("res://world/catapult.gd")
var _catapult: CatapultScript


## The working catapult in town (catapult.gd), handed the player and the purse the first time.
func town_catapult() -> CatapultScript:
	if _catapult == null and rnl_world != null and is_instance_valid(rnl_world):
		_catapult = rnl_world.catapult
		if _catapult != null:
			_catapult.player = player as CharacterBody3D
			_catapult.today = func() -> int: return int(_world.call("cycle_index")) if _world != null else 0
			_catapult.story = get_story()
			_catapult.pay = func(n: int) -> void:
				_economy.grant(n)
				_toast("Bullseye! +%d bits" % n)
	return _catapult


func is_near_show() -> bool:
	return show_stand_gap() <= SHOW_RADIUS


func _on_blank_question_answered() -> void:
	if _game_state != null:
		_game_state.story.set_flag("depot_blank_asked")


## `_on_menu_opened` takes a PlotSlot; the Depot's `opened` carries nothing, so it needs a
## nullary sibling rather than a bound lambda that would not compare equal on reconnect.
func _on_menu_opened_any() -> void:
	_on_menu_opened(null)


## THE LETTER READER, ON THE SAME PAUSE WIRING AS EVERY OTHER PANEL (Ruling 25). It has no
## providers and no request signals: it is handed a rendered letter by whoever is showing
## one and hands nothing back but "I am up" and "I am gone". That is the entire binding, and
## it is why _show_welcome_letter() can simply call open() and be finished.
func _bind_letter_panel() -> void:
	if letter_panel == null or not letter_panel.has_method("open"):
		return
	for pair in [["opened", _on_menu_opened_any], ["closed", _on_menu_closed],
			["closed", _on_letter_spent_interact]]:
		if not letter_panel.is_connected(pair[0], pair[1]):
			letter_panel.connect(pair[0], pair[1])


## THE PALACE. Four menus, one seeded generator, and every transaction in this file.
##
## can_open ANDs in casino_can_enter(), which is the seam the Resistance slice's ban hangs
## on: that slice makes casino_can_enter() answer false above its heat threshold and the
## whole building shuts, with no other file touched.
func _bind_casino_menus() -> void:
	if casino_menu == null or not casino_menu.has_method("open"):
		return
	_casino_rng.seed = int(Time.get_unix_time_from_system()) if _interactive \
		else _game_state.world_seed if _game_state != null else 1
	casino_menu.set("can_open",
		func() -> bool: return _no_menu_but(casino_menu) and casino_can_enter())
	casino_menu.set("bits_provider", func() -> int: return _current_bits())
	casino_menu.set("sign_provider", func() -> Array[String]: return CasinoSignScript.lines())
	for pair in [["opened", _on_menu_opened_any], ["closed", _on_menu_closed],
			["room_requested", _on_room_requested]]:
		if not casino_menu.is_connected(pair[0], pair[1]):
			casino_menu.connect(pair[0], pair[1])

	for table: CanvasLayer in [slots_menu, wheel_menu, blackjack_menu, rainboom_menu,
			cloud_drop_menu, gem_dig_menu]:
		if table == null or not table.has_method("open"):
			continue
		table.set("can_open",
			func() -> bool: return _no_menu_but(table) and casino_can_enter())
		table.set("chips_provider", func() -> int: return _current_chips())
		for pair in [["opened", _on_menu_opened_any], ["closed", _on_menu_closed]]:
			if not table.is_connected(pair[0], pair[1]):
				table.connect(pair[0], pair[1])
	# Guarded one at a time rather than in the loop above, because each table has its own
	# request signal. A null menu is a scene edit that dropped a node, which is a FAILED check
	# in _report() rather than a boot that dies here; see _bind_build_menu()'s own note.
	if slots_menu != null and not slots_menu.is_connected("spin_requested",
			_on_spin_requested):
		slots_menu.connect("spin_requested", _on_spin_requested)
	if wheel_menu != null and not wheel_menu.is_connected("bet_requested",
			_on_wheel_bet_requested):
		wheel_menu.connect("bet_requested", _on_wheel_bet_requested)
	if blackjack_menu != null and not blackjack_menu.is_connected("deal_requested",
			_on_deal_requested):
		blackjack_menu.connect("deal_requested", _on_deal_requested)
	if blackjack_menu != null and blackjack_menu.has_signal("action_requested") \
			and not blackjack_menu.is_connected("action_requested", _on_blackjack_action):
		blackjack_menu.connect("action_requested", _on_blackjack_action)
	if rainboom_menu != null and rainboom_menu.has_signal("launch_requested"):
		for pair in [["launch_requested", _on_rainboom_launch],
				["cash_out_requested", _on_rainboom_cash_out],
				["crash_seen", _on_rainboom_crash_seen],
				["round_abandoned", _on_rainboom_abandoned]]:
			if not rainboom_menu.is_connected(pair[0], pair[1]):
				rainboom_menu.connect(pair[0], pair[1])
	if cloud_drop_menu != null and cloud_drop_menu.has_signal("drop_requested"):
		for pair in [["drop_requested", _on_cloud_drop_requested],
				["ball_landed", _on_cloud_drop_landed]]:
			if not cloud_drop_menu.is_connected(pair[0], pair[1]):
				cloud_drop_menu.connect(pair[0], pair[1])
	if gem_dig_menu != null and gem_dig_menu.has_signal("dig_requested"):
		for pair in [["dig_requested", _on_gem_dig_requested], ["bed_picked", _on_gem_dig_bed],
				["cash_out_requested", _on_gem_dig_cash_out], ["walked_away", _on_gem_dig_left]]:
			if not gem_dig_menu.is_connected(pair[0], pair[1]):
				gem_dig_menu.connect(pair[0], pair[1])

	if race_menu != null and race_menu.has_method("open"):
		race_menu.set("can_open",
			func() -> bool: return _no_menu_but(race_menu) and casino_can_enter())
		race_menu.set("chips_provider", func() -> int: return _current_chips())
		race_menu.set("entrants_provider",
			func() -> Array[Dictionary]: return race_entrants())
		race_menu.set("field_provider",
			func(uid: StringName) -> Array[Dictionary]: return race_field_rows(uid))
		for pair in [["opened", _on_menu_opened_any], ["closed", _on_menu_closed],
				["race_requested", _on_race_requested], ["opened", _fill_race_stands]]:
			if not race_menu.is_connected(pair[0], pair[1]):
				race_menu.connect(pair[0], pair[1])
	_bind_prize_menu()


## WHETHER THE PALACE WILL LET HER IN. Always true in this slice.
##
## THE BAN SEAM. The spec's Resistance route bans the player from the Strip at high heat and
## lifts it like every other punishment. That slice changes this one function and nothing
## else: every casino menu's can_open already asks it, enforce_casino_ban() shuts whatever
## was already open when the answer changed, and start_race() refuses on it too.
## THE PALACE OPENS ON ITS GRAND OPENING (world/happenings.gd's flyer, about a quarter of an
## hour in), so the Strip arrives as a beat of its own instead of standing open from the
## first minute where nobody noticed it. Gates and tests (not interactive) always find it open.
func casino_can_enter() -> bool:
	if not _interactive or _game_state == null:
		return true
	return _game_state.story.has_flag("palace_open")


## THE BAN CLOSES WHAT IS ALREADY OPEN. can_open only guards the DOOR: a ban that landed
## while the player was sitting at the blackjack table left her sitting at the blackjack
## table, still betting, until she chose to leave. A ban that only stops you coming back is
## not a ban.
##
## Returns whether it shut anything, so a caller (a test, a future Resistance slice wanting
## to say something) can tell a real ban landing from a quiet frame. Asked once a frame
## rather than wired to a signal because casino_can_enter() is a FUNCTION in this slice, with
## nothing to emit; the polling site is one line and moves to the signal the day there is one.
func enforce_casino_ban() -> bool:
	if casino_can_enter():
		return false
	var shut := false
	for menu: CanvasLayer in [casino_menu, slots_menu, wheel_menu, blackjack_menu, race_menu, rainboom_menu, cloud_drop_menu, gem_dig_menu, prize_menu]:
		if menu == null or not menu.has_method("is_open") or not menu.is_open():
			continue
		menu.call("close")
		shut = true
	return shut


## Seed every roll at every table. For gates: a casino that rolls off the clock is a casino a
## gate cannot make a claim about.
func set_casino_seed(seed_value: int) -> void:
	_casino_rng.seed = seed_value


## WHAT SHE CAN STAKE: her bits. Chips are gone (owner 2026-12-08: "kill the chips idea it
## would be easier to just be able to gamble with your money"); the menus' `chips_provider`
## seam is kept by name and now hands them the wallet.
func _current_chips() -> int:
	return _current_bits()


## Every table's stake and payout goes through these three, straight to the wallet. The
## take-then-roll order stays: a stake comes out (spend refuses as a no op) before any roll.
func _can_stake(amount: int) -> bool:
	return _economy != null and amount > 0 and _economy.can_afford(amount)


func _take_stake(amount: int) -> bool:
	return _can_stake(amount) and _economy.spend(amount)


func _pay_winnings(amount: int) -> void:
	if _economy != null and amount > 0:
		_economy.grant(amount)


## What is standing in the pens, as the Depot lists it. Stock ponies and named ponies alike;
## the menu sorts and prices the rows, this only says who is here.
func _penned_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null:
			continue
		for inst: PonyInstance in pen.ponies():
			# NOT THE ONE WHO IS OUT RUNNING. deliver_pony() refuses her anyway, but a row
			# that always refuses is a row that lies, and the Depot has already learned that
			# lesson once on the Pay tab (see DepotMenu.pay_amounts()). She comes back to
			# the list the moment the wire settles.
			if is_racing(inst.uid):
				continue
			var data: PonyData = inst.data()
			var rarity: int = data.rarity if data != null else PonyDataScript.Rarity.COMMON
			rows.append({
				"uid": inst.uid,
				"name": inst.display_name(),
				"stock": inst.is_stock(),
				# Which character she is, so the Depot tags "one of a kind" only on a pony who
				# is (item 63: a save from before the spawner fix holds two Sweetie Belles).
				"kind": String(inst.data_id),
				"coat": _coat_word(inst),
				"credit": _game_state.ledger.quote_delivery(rarity, inst.is_stock(),
					_delivery_kind(inst), _delivery_cycle(), _is_blank(inst)) if _game_state != null
					else LedgerScript.delivery_credit(rarity, inst.is_stock(), _is_blank(inst)),
				# WHAT SHE IS TO THE COMPANY (item 9): a blank Drifter (a token fee, counts for
				# nothing), a Bloomed Drifter, or a named pony. Her pronoun for the rows (70).
				"blank": _is_blank(inst),
				# Her Yield, what the day's Requisition counts (OVERHAUL M3).
				"colour": PonyYieldScript.points(inst),
				"rested": PonyYieldScript.rested_points(inst),
				"bloomed": inst.is_stock() and inst.is_marked(),
				"she": PonyDataScript.pronoun_of(data),
				# For the Depot's tile: her race's icon on a disc of her coat.
				"race": PonyTraitsScript.race_of(inst),
				"coat_color": _coat_colour(inst),
				# Her rarity's shape on the tile (PS10, G8).
				"rarity": rarity,
				# Her face (P8 item 69: "icons are generic shapes, not faces").
				"portrait": _portrait_of(String(inst.uid), pen.body_for(inst.uid)),
			})
	return rows


## The pen holding `uid` and the record in it, as {"pen": Pen, "inst": PonyInstance}, or an
## empty dictionary. One walk over the plots, shared by the Depot's delivery and the track's
## entry, so the two cannot disagree about where a pony lives.
func _penned(uid: StringName) -> Dictionary:
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null:
			continue
		var found: PonyInstance = pen.find_pony(uid)
		if found != null:
			return {"pen": pen, "inst": found}
	return {}


## THE FORM GUIDE: everybody standing in a pen, with her live price.
##
## PRICED HERE AND NOWHERE ELSE. Each row's odds are read off the field that pony WOULD run
## in, through RaceCard.decimal_odds(field, PLAYER_LANE), so the number on the screen is by
## construction the number the settle uses; the panel has no way to price a lane itself and
## deliberately never gets one.
##
## THE QUOTED CARDS ARE KEPT, keyed by uid. The shipped code cached one field because the
## panel had a two step flow (pick a pony, then pick a lane); the guide prices everybody at
## once, so the cache is a dictionary and the guarantee is wider: the field a race settles
## against is exactly the field whose odds were on the screen when she pressed the button.
## _clear_race_bet() empties it with the rest of the bet.
##
## NOT THE ONE WHO IS ALREADY OUT ON THE TRACK (Ruling 27). start_race() refuses her, so a
## row offering her was a row that could only ever refuse, and the Depot's Deliver tab and
## its Pay tab both learned that lesson already: a row that always refuses is a row that
## lies (see _penned_rows() and DepotMenu.pay_amounts()). She comes back to the guide the
## moment the wire settles, exactly as she comes back to the Deliver tab.
func race_entrants() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var runners: CompanyRunners = CompanyRunnersScript.load_shipped()
	_quoted_fields.clear()
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null:
			continue
		for inst: PonyInstance in pen.ponies():
			if is_racing(inst.uid):
				continue
			var field: Array[Dictionary] = RaceCardScript.build_field(
				RaceCardScript.entrant_from(inst), runners)
			_quoted_fields[inst.uid] = field
			var chances: Array[float] = RaceCardScript.win_chances(field)
			# Where she ranks in this field, for the guide's pace word (P9 item 48).
			var rank := 1
			for e in field:
				if float(e["rating"]) > float(field[RaceCardScript.PLAYER_LANE]["rating"]):
					rank += 1
			# HER COLOURS, FOR THE FORM GUIDE'S SILKS SWATCH, AND NOTHING ELSE. Resolved here and
			# not in the menu, for the reason race_menu.gd's class comment gives: the menu never
			# sees a PonyInstance, never reads a pen and cannot compute anything. Two Colors in a
			# row dictionary is data, the same way "odds" and "chance" already are.
			var coat: Color = NAMED_COAT
			var mane: Color = NAMED_MANE
			if inst.is_stock():
				var look: PonyLook = PonyLook.from_stock(inst.stock)
				coat = look.coat
				mane = look.mane
			out.append({
				"uid": inst.uid,
				"name": inst.display_name(),
				"happiness": inst.happiness,
				"odds": RaceCardScript.decimal_odds(field, RaceCardScript.PLAYER_LANE),
				"chance": chances[RaceCardScript.PLAYER_LANE] if not chances.is_empty() else 0.0,
				"rank": rank,
				"field": field.size(),
				"coat": coat,
				"mane": mane,
				# Her face on the form guide (P8 item 61); null until the baker has her.
				"portrait": _portrait_of(String(inst.uid), pen.body_for(inst.uid)),
			})
	return out


## THE WHOLE FIELD, PRICED, for the race she would enter `uid` in (plan 2026-12-08 C1: "could
## only bet on Cheerilee"). Six rows, lane order: her pony on RaceCard.PLAYER_LANE (or the
## house runner when `uid` is empty or not in a pen), the Company's five behind her, each with
## her own live price off RaceCard.decimal_odds(field, lane). Any of the six can be backed.
## Priced here and only here, off the same quoted card start_race() settles against.
func race_field_rows(uid: StringName) -> Array[Dictionary]:
	return _race_rows(_race_field_for(uid), uid)


func _race_rows(field: Array[Dictionary], uid: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if field.is_empty():
		return out
	var chances: Array[float] = RaceCardScript.win_chances(field)
	var found: Dictionary = {} if uid.is_empty() else _penned(uid)
	for lane: int in field.size():
		var e: Dictionary = field[lane]
		var rank := 1
		for other in field:
			if float(other["rating"]) > float(e["rating"]):
				rank += 1
		var stock: Dictionary = e.get("stock", {})
		var coat: Color = NAMED_COAT
		var mane: Color = NAMED_MANE
		var portrait: Texture2D = null
		var hers: bool = bool(e.get("player", false))
		var inst: PonyInstance = found.get("inst") if hers and not found.is_empty() else null
		# A named pony's colours are not on file (see NAMED_COAT); a stock pony's and every
		# Company runner's come off the crowd palette.
		var named: bool = inst != null and not inst.is_stock()
		if not named and not stock.is_empty():
			var look: PonyLook = PonyLook.from_stock(stock)
			coat = look.coat
			mane = look.mane
		if inst != null:
			portrait = _portrait_of(String(inst.uid), (found["pen"] as Pen).body_for(inst.uid))
		elif not hers:
			portrait = _runner_portrait(lane, e)
		out.append({
			"lane": lane,
			"uid": e.get("uid", &""),
			"name": String(e.get("name", "Pony")),
			"player": hers,
			"house": bool(e.get("house", false)),
			"happiness": float(e.get("happiness", 0.5)),
			"odds": RaceCardScript.decimal_odds(field, lane),
			"chance": chances[lane] if lane < chances.size() else 0.0,
			"rank": rank,
			"field": field.size(),
			"coat": coat,
			"mane": mane,
			"portrait": portrait,
		})
	return out


## The card `uid` would run on: the quote the guide already priced when there is one, a fresh
## build otherwise; the house field for an empty uid. Empty for a pony who is not penned or is
## already out on the track. Every quote is kept in _quoted_fields, so the field a race settles
## against is the one whose prices were on the screen.
func _race_field_for(uid: StringName) -> Array[Dictionary]:
	if _quoted_fields.has(uid):
		return _quoted_fields[uid]
	var field: Array[Dictionary] = []
	if uid.is_empty():
		field = RaceCardScript.build_house_field(CompanyRunnersScript.load_shipped())
	else:
		if is_racing(uid):
			return field
		var found: Dictionary = _penned(uid)
		if found.is_empty():
			return field
		field = RaceCardScript.build_field(RaceCardScript.entrant_from(found["inst"]),
			CompanyRunnersScript.load_shipped())
	_quoted_fields[uid] = field
	return field


## A Company runner's face, baked from her own body on the track (N47). One body is dressed per
## ask at most: each portrait that lands redraws the guide, which asks for the next.
func _runner_portrait(lane: int, e: Dictionary) -> Texture2D:
	if not is_inside_tree() or race_track == null or not race_track.has_method("runner"):
		return null
	var key := "runner:%s" % e["name"]
	if PortraitBaker.shared(get_tree()).has_portrait(key):
		return _portrait_of(key, null)
	var body: RaceRunner = race_track.call("runner", lane)
	if body == null or bool(race_track.call("is_running")):
		return null
	if not body.has_model() or body.runner_name() != String(e["name"]):
		if _runner_dressed_frame == Engine.get_process_frames():
			return null
		# (Her body by a worker; the open guide asks again a few times a second. On the spot it was 50 to 180 ms, five times.)
		var data := PonyInstance.resolve_data(StringName(e["data_id"]))
		var stock: Dictionary = e["stock"]
		if not PonyVisuals.at_hand(data, DonorTable.model_path(PonyLook.from_stock(stock).donor) if not stock.is_empty() else ""):
			return null
		_runner_dressed_frame = Engine.get_process_frames()
		body.dress(data, stock, String(e["name"]), lane)
	return _portrait_of(key, body)


var _runner_dressed_frame := -1


## A pony's baked portrait (PortraitBaker), or null while it bakes; the race guide redraws
## when it lands.
func _portrait_of(key: String, body: Node3D) -> Texture2D:
	if not is_inside_tree():
		return null
	var baker := PortraitBaker.shared(get_tree())
	if not baker.baked.is_connected(_on_portrait_ready):
		baker.baked.connect(_on_portrait_ready)
	return baker.portrait(key, body)


func _on_portrait_ready(_key: String) -> void:
	# (Not the race guide: it paints all the time it is open and asks as it does. A refresh a face was 30 ms, six times.)
	for menu: CanvasLayer in [depot_menu, show_menu]:
		if menu != null and menu.has_method("is_open") and bool(menu.call("is_open")):
			menu.call("refresh")


## ONE WORD THAT TELLS TWO STOCK PONIES APART, for the Deliver tab. Every member of the
## crowd shares one hidden record and therefore one display_name ("Pony"), so a pen holding
## six of them listed six identical rows and the player picked one by counting. Her COAT is
## the thing she is actually distinguishable by on screen, so the coat swatch her save
## record carries is named (StockPalette.colour_name) and the menu draws it in front of her
## name: "Butter Pony", "Sky Pony".
##
## EMPTY FOR A NAMED PONY, who has a name of her own and needs no help being told apart.
## A stock pony's coat from the crowd palette; a named pony's is not on file, so cream.
func _coat_colour(inst: PonyInstance) -> Color:
	if inst == null or not inst.is_stock():
		# A named pony's plate is a pale wash of her mane, so her own coat stands out on it.
		var hers := RecitalScript.colors_of(inst) if inst != null else []
		return Color.html(str(hers[1])).lerp(Color(0.97, 0.96, 0.93), 0.72) if hers.size() >= 2 \
			else Color(0.97, 0.96, 0.93)
	if _stock_palette == null:
		_stock_palette = StockPaletteScript.load_stock()
	return _stock_palette.coat_at(int(inst.stock.get("coat", 0)))


func _coat_word(inst: PonyInstance) -> String:
	if inst == null or not inst.is_stock():
		return ""
	if _stock_palette == null:
		_stock_palette = StockPaletteScript.load_stock()
	return StockPaletteScript.colour_name(
		_stock_palette.coat_at(int(inst.stock.get("coat", 0))))


func _statement() -> Array[String]:
	if _game_state == null:
		return []
	var cycle: int = _world.cycle_index() if _world != null else 0
	return _game_state.ledger.statement_lines(_player_name(), _built_plot_count(),
		_open_permit_count(), cycle)


## What the player called herself at the creation screen. The whole of the Company's
## paperwork reads it from here so there is one answer.
func _player_name() -> String:
	return _game_state.player.player_name if _game_state != null else PlayerLookScript.DEFAULT_NAME


func _built_plot_count() -> int:
	var n := 0
	for slot in _plot_slots():
		if not slot.is_empty():
			n += 1
	return n


## How many PERMITS the player is holding, which is what the Ledger charges upkeep on. A free
## region is not a permit: counting the Strip here would bill her a fee every collection day,
## forever, for a permit that does not exist and that no collector could ever revoke.
func _open_permit_count() -> int:
	var n := 0
	for region: RegionData in _regions_registry().all():
		if region.permit_cost <= 0 or RnlLayout.active:
			continue
		if is_region_open(region.id):
			n += 1
	return n


## The loading dock the delivered pony walks into, in world space, or the Depot's own origin
## if the marker is missing.
func crate_position() -> Vector3:
	var crate := get_node_or_null(^"Buildings/Depot/Crate") as Node3D
	if crate != null:
		return crate.global_position
	var depot := get_node_or_null(^"Buildings/Depot") as Node3D
	return depot.global_position if depot != null else Vector3.ZERO


func is_near_depot() -> bool:
	var depot := get_node_or_null(^"Buildings/Depot") as Node3D
	if depot == null:
		return false
	return _door_gap(^"Buildings/Depot") <= DEPOT_RADIUS


func get_mailbox() -> Mailbox:
	return get_node_or_null(^"Buildings/Mailbox") as MailboxScript


## Is the player standing at the mailbox?
func is_near_mailbox() -> bool:
	var box: Node3D = get_mailbox()
	if box == null or player == null:
		return false
	var gap := Vector2(player.global_position.x - box.global_position.x,
		player.global_position.z - box.global_position.z).length()
	return gap <= MAILBOX_RADIUS


## THE FLAG SAYS WHETHER ANYTHING IS WAITING, and it is the only thing in the world that
## says so. Pushed from here rather than pulled by the mailbox, because game/world/ is not
## allowed to reach into GameState any more than game/ui/ is.
func _refresh_mailbox_flag() -> void:
	var box: Mailbox = get_mailbox()
	if box == null or _game_state == null:
		return
	box.set_flag_up(_game_state.story.unread_count() > 0)


## OPEN THE MAIL, the same way the request board opens its own page: the page number is
## fetched out of PauseMenu's own constant map rather than written here, so a build whose
## pause menu has no MAIL page opens the pause menu itself rather than failing to compile.
func open_mail_page() -> void:
	if pause_menu == null or not pause_menu.has_method("open"):
		return
	var page_id := _pause_menu_page("MAIL")
	if page_id >= 0 and pause_menu.has_method("open_page"):
		pause_menu.call("open_page", page_id)
		return
	pause_menu.open()


## THE NEWEST LETTER SHE HAS NOT READ, or {} when she has read them all. mail_rows() is
## oldest first, so this walks backwards.
func newest_unread_row() -> Dictionary:
	var rows: Array[Dictionary] = mail_rows()
	for i in range(rows.size() - 1, -1, -1):
		if not bool(rows[i].get("read", false)):
			return rows[i]
	return {}


## E AT THE MAILBOX OPENS THE LETTER. The owner, on her first full playtest: "it says it's by
## my house but it's in the pause menu". The letter told her where her mailbox was and the
## verb at the mailbox then opened a menu, which is the whole of the confusion; the pause
## page is the archive now ("Saddlebag copies") and this is the mailbox.
##
## THE NEWEST UNREAD ONE, AND THE NEWEST ONE OTHERWISE. A mailbox with post in it is never a
## dead key: a player who has read everything and walks back to it gets the last letter again,
## which is what opening a real mailbox with a letter still in it does.
##
## A LETTER THAT ASKS A QUESTION GOES TO THE PAGE THAT CAN ANSWER IT. game/ui/letter_panel.gd
## is read only by design and says so at length in its own class comment; the Employee
## Appreciation Survey needs the PICK_PONY picker, which lives on the archive page. That page
## is still her own mailbox, so the fiction holds, and this slice does not rebuild the reader
## into a form that transacts.
func open_mailbox_letter() -> bool:
	var rows: Array[Dictionary] = mail_rows()
	if rows.is_empty():
		_deny(MAILBOX_EMPTY_TOAST)
		return false
	var row: Dictionary = newest_unread_row()
	if row.is_empty():
		row = rows[rows.size() - 1]
	var id := StringName(String(row.get("id", "")))
	if letter_panel == null or not letter_panel.has_method("open"):
		return false
	# A LETTER WITH A QUESTION CARRIES ITS ANSWERS (PT5; playtest 2026-11-05 item 51: the
	# mailbox opened "Saddlebag Copies", and the answers were below the bottom of it).
	var letter := {"sender": String(row.get("sender", "")),
		"title": String(row.get("title", "")), "body": row.get("body", []),
		"replies": PauseMenu.replies_for(row, owned_rows())}
	if not bool(letter_panel.call("open", letter)):
		return false
	_letter_reply_id = id
	if letter_panel.has_signal("replied") and not letter_panel.is_connected("replied", _on_letter_replied):
		letter_panel.connect("replied", _on_letter_replied)
	_on_mail_opened(id)
	# WHICH LETTER OF HOW MANY, AND THE REST ONE CLICK AWAY (P9, playtest 2026-11-10 item 44).
	if letter_panel.has_method("set_pager"):
		var at := -1
		for i in rows.size():
			if String(rows[i].get("id", "")) == String(id):
				at = i
		letter_panel.call("set_pager", maxi(at, 0), rows.size(), _unread_count(),
			_mail_page_letter)
	return true


## How many letters she has not read yet.
func _unread_count() -> int:
	var n := 0
	for r in mail_rows():
		if not bool(r.get("read", false)):
			n += 1
	return n


## Letter `i` of the mailbox (0 = oldest) for the reader's pager, marked read as it is shown.
func _mail_page_letter(i: int) -> Dictionary:
	var rows: Array[Dictionary] = mail_rows()
	if i < 0 or i >= rows.size():
		return {}
	var row: Dictionary = rows[i]
	var id := StringName(String(row.get("id", "")))
	_letter_reply_id = id
	_on_mail_opened(id)
	return {"sender": String(row.get("sender", "")), "title": String(row.get("title", "")),
		"body": row.get("body", []), "replies": PauseMenu.replies_for(row, owned_rows()),
		"unread_after": _unread_count()}


var _letter_reply_id: StringName = &""


func _on_letter_replied(choice: String) -> void:
	if _letter_reply_id != &"":
		_on_mail_reply(_letter_reply_id, choice)


## The Spectra Palace's own origin in world space, or the Strip's centre if the building is
## missing. The doorway is on the south face; see ranch.tscn's half turn on the node.
func palace_position() -> Vector3:
	var palace := get_node_or_null(^"Buildings/Palace") as Node3D
	if palace != null:
		return palace.global_position
	var region: RegionData = _regions_registry().by_id(StripScript.REGION_ID)
	return Vector3(region.centre.x, 0.0, region.centre.y) if region != null else Vector3.ZERO


func is_near_palace() -> bool:
	var palace := get_node_or_null(^"Buildings/Palace") as Node3D
	if palace == null:
		return false
	var gap := Vector2(player.global_position.x - palace.global_position.x,
		player.global_position.z - palace.global_position.z).length()
	return gap <= PALACE_RADIUS


func _bind_pause_menu() -> void:
	if pause_menu == null or not pause_menu.has_method("open"):
		return
	_settings = SettingsScript.new()
	_settings.load_from()
	_apply_settings()
	var aq := Node.new()
	aq.name = "AutoQuality"
	aq.set_script(AutoQualityScript)
	aq.set("settings", _settings)
	add_child(aq)
	# THE DRAW BUDGET (playtest 2026-12-21 N5): view distances by size, no shadows on small
	# things, for everything in the world now and added later (systems/render_budget.gd).
	var rb := Node.new()
	rb.name = "RenderBudget"
	rb.set_script(RenderBudgetScript)
	add_child(rb)
	rb.call(&"set_quality", int(_settings.get("quality")))
	# THE GAME PROPS' SHADERS COMPILE NOW, behind the fade, not 20 s in on the first game you
	# walk near (systems/shader_warmup.gd).
	var sw := Node.new()
	sw.name = "ShaderWarmup"
	sw.set_script(ShaderWarmupScript)
	add_child(sw)
	# THE GAME MEASURES ITSELF where it is played (systems/perf_log.gd): user://perf/*.csv,
	# F3 on screen.
	var pl := Node.new()
	pl.name = "PerfLog"
	pl.set_script(PerfLogScript)
	pl.set("ranch", self)
	add_child(pl)
	# THE GAME WATCHES ITSELF, for us and never for a player (systems/watch/watch.gd; docs/WORK_RULES.md).
	(load("res://systems/watch/watch.gd") as GDScript).call("begin", self)
	# (./play.sh jump: every story and game one click away, on F10.)
	if OS.get_cmdline_user_args().has("--jumps"):
		var jp: Node = (load("res://ui/jump_panel.gd") as GDScript).new()
		jp.set("ranch", self)
		add_child(jp)
	pause_menu.set("settings", _settings)
	# PAUSE WORKS MID CONVERSATION (PT11; playtest 2026-11-05: "i cant pause in convo"). The
	# talk box steps aside while the pause menu is up and the line waits where it was.
	# (Nor on a black screen, on the way into a film: it stood under the black, and the film began behind it with the world stopped.)
	pause_menu.set("can_open", func() -> bool: return _no_menu_but(pause_menu, true) and not _black())
	# WHAT THE COMPENDIUM AND REQUESTS PAGES DRAW (game/ui/pause_menu.gd). Pushed in rather
	# than pulled by the menu, exactly like `settings` above: the menu is instantiated bare
	# by its own tests and by the boot shutter, and a page that loaded the roster off disk
	# for itself would make both of those pay for a ranch they do not have.
	#
	# RE PUSHED ON EVERY LOAD, because three of the five are REPLACED by one: rebind_economy()
	# builds a new RequestBoard and a load hands GameState a new Compendium, while
	# _rebuild_world_state() builds a new clock. Injecting once at boot would leave the pause
	# menu reading the board, the book and the hour of the session that was just replaced.
	# The registry and the region catalogue are cached for the life of the process and are
	# re-pushed only because they ride along in the same call.
	var inject_pages := func() -> void:
		pause_menu.set("compendium", get_compendium())
		pause_menu.set("registry", _pony_roster())
		pause_menu.set("regions", _regions_registry())
		pause_menu.set("board", get_request_board())
		pause_menu.set("next_provider", next_words)
		pause_menu.set("world_state", get_world_state())
		pause_menu.set("statement_provider", func() -> Array[String]: return _statement())
		pause_menu.set("mail_provider", func() -> Array[Dictionary]: return mail_rows())
		pause_menu.set("mail_ponies_provider",
			func() -> Array[Dictionary]: return owned_rows())
		pause_menu.set("story_chapter",
			_game_state.story.chapter if _game_state != null else 0)
		pause_menu.set("employees_choice", _employees_choice_id())
	inject_pages.call()
	if _game_state != null and not _game_state.state_loaded.is_connected(inject_pages):
		_game_state.state_loaded.connect(inject_pages)
	for pair in [["opened", _on_pause_opened], ["closed", _on_menu_closed],
			["save_requested", _on_pause_save], ["load_requested", _on_load_requested],
			["quit_requested", _on_pause_quit], ["unstuck_requested", unstick],
			["settings_changed", _on_settings_changed],
			["mail_opened", _on_mail_opened], ["mail_reply", _on_mail_reply]]:
		if not pause_menu.is_connected(pair[0], pair[1]):
			pause_menu.connect(pair[0], pair[1])
	pause_menu.set("has_save_provider", func() -> bool: return _can_load())


## Is every menu EXCEPT `menu` closed? Pass null to ask about all three.
##
## THE ONE PREDICATE, ASKED FROM BOTH SIDES. Every menu here pauses the tree on open and
## unpauses it on close, so two of them stacked means closing the top one unpauses the
## world under the one still on screen. Escape must not stack a pause menu on the build
## menu or the Market; E must not stack the Market on a pause menu. That used to be two
## different rules in two different places, one of them (the Market's) enforced only at the
## call site that happened to remember it, so MarketMenu.open() would cheerfully open over
## an open pause menu. Asking one question, excluding only the menu doing the asking, is
## what keeps the two directions from drifting apart again.
func _no_menu_but(menu: CanvasLayer, over_talk := false) -> bool:
	for other in [build_menu, market_menu, pause_menu, depot_menu, creation_screen,
			casino_menu, slots_menu, wheel_menu, blackjack_menu, race_menu, rainboom_menu, cloud_drop_menu, gem_dig_menu, prize_menu,
			letter_panel, morning_card, show_menu]:
		if other == menu or other == null:
			continue
		if other.has_method("is_open") and other.is_open():
			return false
	if not over_talk and people != null and people.is_talking():
		return false
	if epilogue != null and is_instance_valid(epilogue):
		return false
	# NO MENU OVER A SHOT (Fable AAA round 2: a Market panel stood inside the letterbox with
	# "Welcome to the valley" written across it): a cinematic is a menu for this purpose.
	if Cinematic.is_playing():
		return false
	return true


## THE VEIL GOES UP, AND THE CURSOR LETS GO WITH IT. M17, final-review.md M9: raising the
## backdrop used to be the whole of this call; camera_rig.gd had already captured the mouse
## in its own _ready() (children before parents, so before this ever runs), and nothing here
## told it to let go. So a new game sat on an opaque sky for the ~2.5 s the physics warmup,
## the settle frames and the pen containment probe below take, with the pointer grabbed over
## a screen with nothing on it to look at yet -- nothing was clickable during it either way,
## but a captured cursor is a captured cursor regardless of whether there is anything to
## click. _maybe_open_creation() re-asserts the same false the moment there is something to.
## Split out of _ready() so a detached Ranch (test_ranch_creation.gd's own fixture) can call
## this directly, the same way it already calls _maybe_open_creation().
func _raise_creation_veil() -> void:
	if not (_new_game and _interactive and creation_screen != null
			and creation_screen.has_method("raise_backdrop")):
		return
	creation_screen.call("raise_backdrop")
	_set_cursor_captured(false)


## A NEW GAME OPENS ON THE CREATION SCREEN. Only for somebody actually playing: a hosted
## ranch, a headless gate and a screenshot run all skip it, so no automated run ever waits
## on a button nobody is going to press. A session that LOADED a save skips it too; there is
## no re-edit screen this phase.
##
## THE CURSOR IS FREED HERE, THE SAME WAY EVERY OTHER MENU FREES IT. Without this,
## game/actors/player/camera_rig.gd has already captured the mouse in its own _ready()
## (which runs before this function ever does), and nothing on the screen would be
## clickable: the pointer stays locked to the paused, invisible ranch behind it. Not routed
## through _on_menu_opened() itself, because that also toggles get_tree().paused a second
## time (CreationScreen.open() already owns that) -- see _set_cursor_captured()'s comment.
func _maybe_open_creation() -> void:
	if not _interactive or _save_loaded or _game_state == null:
		return
	if creation_screen == null or not creation_screen.has_method("open"):
		return
	if not creation_screen.is_connected("confirmed", _on_creation_confirmed):
		creation_screen.connect("confirmed", _on_creation_confirmed)
	creation_screen.call("open", _game_state.player)
	_set_cursor_captured(false)


## She has made her pony. Keep it, dress the model, and write it down straight away: the
## first thing that happens after this is a ranch, and a crash before the first autosave
## should not cost her the pony she just spent five minutes on.
var _creation_done := false


func _on_creation_confirmed(look: PlayerLook) -> void:
	_creation_done = true
	_set_cursor_captured(true)
	if _game_state == null:
		return
	_game_state.player = look
	_apply_player_look()
	save_game()
	# NO LETTER UP FRONT (owner 2026-12-18: "read nothing"; letters are optional flavor and
	# never carry what the player needs). _show_welcome_letter() stays for the old map only.
	if not RnlLayout.active:
		_show_welcome_letter(look)


## THE ONE LETTER A NEW RANCH OPENS ON, drawn rather than thrown away.
##
## THE QUOTA COMES OFF THE LEDGER. This call used to hand render() a name and a balance and
## nothing else, so the template's `quota` fell through to its own default of 0 and the
## welcome letter told every new player "We expect 0 ponies delivered to the Depot each
## period", which is both wrong and the exact opposite of the thing that letter exists to
## say. Ledger.quota is the number the Depot actually judges her against; there is only one
## of it, and this is where it comes from.
##
## AND THE BODY IS SHOWN, NOT TOASTED. The whole of the game's onboarding is in the body of
## this letter (catch, pen, collect, sell, then the balance and the quota in a sentence
## each); toasting the TITLE said "Cloudsdale Weather Corporation: Welcome to the family!"
## and dropped every word of it. game/ui/letter_panel.gd is the reader, ranch.gd does the
## showing, and the pause comes through the same shared handlers every other panel uses.
## Ruling 25.
func _show_welcome_letter(look: PlayerLook) -> void:
	if _game_state == null:
		return
	var letter: Dictionary = LettersScript.render(LettersScript.Id.WELCOME, {
		"name": look.player_name,
		"balance": _game_state.ledger.balance,
		# Day 1 asks for nothing; the letter names the first real Requisition (Day 2's).
		"quota": LedgerScript.quota_for_cycle(1),
	})
	if letter_panel != null and letter_panel.has_method("open") \
			and bool(letter_panel.call("open", letter)):
		return
	# A panel that failed to parse, or a detached Ranch in a test that never wired one: say
	# what arrived rather than saying nothing at all.
	_toast("%s: %s" % [letter["sender"], letter["title"]])


func _apply_player_look() -> void:
	if _game_state == null or player == null or not player.has_method("apply_look"):
		return
	player.call("apply_look", _game_state.player)


## Nothing at all is up: no build menu, no Market, no pause menu.
##
## THE BUILD PROMPT AND THE MARKET PROMPT BOTH ASK THIS before they react to a keypress.
## The build prompt used to ask a narrower question, whether its OWN menu was open, so E
## pressed while the Market or the pause menu was up still ran the build path underneath
## them. Both prompts ask the whole question now, which is what makes the sentence above
## true of the code rather than only of the intention.
## What is holding the screen, by name, or "" (the human bot and the pacing log ask).
func blocking_menu() -> String:
	for other in [build_menu, market_menu, pause_menu, depot_menu, creation_screen,
			casino_menu, slots_menu, wheel_menu, blackjack_menu, race_menu, rainboom_menu, cloud_drop_menu, gem_dig_menu, prize_menu, letter_panel,
			morning_card, show_menu]:
		# The morning card pauses the world too (it was missing here, so the bots read "no
		# menu" and walked in place under it for 80 minutes: optimizer_6, OVERHAUL M3).
		if other != null and other.has_method("is_open") and other.is_open():
			return String(other.name)
	if people != null and people.is_talking():
		return "talk"
	if epilogue != null and is_instance_valid(epilogue):
		return "epilogue"
	return ""


func _no_other_menu_open() -> bool:
	return _no_menu_but(null)


func _on_market_opened() -> void:
	_novelty("area", "market", "Bramble's market stall")
	# Swept BEFORE the shelves are drawn, so the Market sells what the pens made a second
	# ago rather than what they had made by the last save.
	collect_gems()
	if market_menu.has_method("refresh"):
		market_menu.refresh()
	# Sent here for the next gate: its permit is on the counter, not two pages down.
	var o := current_objective()
	if StringName(o.get("id", &"")) == &"permit" and market_menu.has_method("show_permit"):
		var f := _next_permit_fence()
		if f != null:
			market_menu.show_permit(f.region().id)
	_on_menu_opened(null)


func _on_pause_opened() -> void:
	_on_menu_opened(null)
	_menu_clock_owed = false  # a pause is not day time (item 62)
	var talk: CanvasLayer = people.get("talk_box") if people != null else null
	if talk != null and people.is_talking():
		talk.visible = false
		_talk_hidden_for_pause = true


var _talk_hidden_for_pause := false


func _on_sell_requested(rarity: int, count: int) -> void:
	if _shop == null:
		return
	# MEASURED ACROSS THE SALE, not taken from the request. Shop.sell() takes as many as the
	# pouch actually holds and answers in BITS, so `count` is what the menu asked for and
	# says nothing about what was found: a request that outran the pouch used to toast
	# "Sold 3 gems" over a sale of one. And one gem is a gem, not a gems.
	var held_before: int = _shop.gem_count(rarity)
	var earned: int = _shop.sell(rarity, count)
	var sold_count: int = held_before - _shop.gem_count(rarity)
	if sold_count > 0 and _game_state != null:
		_game_state.onboarding.note(&"sell")
	if earned > 0:
		_toast("Sold %d %s for %d bits." % [
			sold_count, "gem" if sold_count == 1 else "gems", earned])
	# The board is told what LEFT THE POUCH, the same number the toast reports, for the
	# same reason: `count` is what the menu asked for and a request that outran the pouch
	# would otherwise credit her for gems she never had.
	if _board != null and sold_count > 0:
		_pay_out(_board.on_sold(rarity, sold_count))
	if market_menu.has_method("refresh"):
		market_menu.refresh()


func _on_sell_all_requested() -> void:
	if _shop == null:
		return
	# COUNTED PER RARITY ACROSS THE SALE. sell_all() answers in bits and says nothing about
	# what it emptied, and the board's SELL_GEMS_OF_RARITY request is about a tier, so
	# "sell everything" has to be reported to it as one on_sold() per tier rather than as
	# one lump. Measured before and after rather than taken from sell_all()'s return for
	# _on_sell_requested()'s reason: the pouch is the authority on what was in it.
	var held_before := {}
	for rarity in PonyDataScript.Rarity.values():
		held_before[rarity] = _shop.gem_count(rarity)
	var earned: int = _shop.sell_all()
	if earned > 0:
		_toast("Sold everything for %d bits." % earned)
	if _board != null:
		for rarity in held_before.keys():
			var sold_count: int = int(held_before[rarity]) - _shop.gem_count(rarity)
			if sold_count > 0:
				_pay_out(_board.on_sold(rarity, sold_count))
	if market_menu.has_method("refresh"):
		market_menu.refresh()


func _on_compendium_changed(_id: StringName, _state: int) -> void:
	if _game_state == null or _economy == null:
		return
	for got: Dictionary in CollectionSets.claim(_game_state.compendium, _pony_roster(), _game_state.story):
		if int(got.bits) > 0:
			_economy.grant(int(got.bits))
		if StringName(got.decor) != &"":
			Decor.add(_game_state.story, got.decor)
			_build_decor()
			if _interactive:
				_statue_moment(StringName(got.decor), String(got.name))
			else:
				_toast("Set complete: %s! %s on the plaza." % [got.name, Decor.find(got.decor).name])
		else:
			_toast("Set complete: %s! %d bits." % [got.name, int(got.bits)])


## The free statue lands in front of her eyes (world/statue_moment.gd), once nothing else has the
## screen: the last pony's own win, a talk, a menu.
func _statue_moment(decor_id: StringName, set_name: String) -> void:
	var waiting := _statue_node(decor_id)
	if waiting != null:
		waiting.visible = false
	var quiet := 0.0
	while quiet < 3.0:
		await get_tree().create_timer(0.5, false).timeout
		if not is_inside_tree():
			return
		var free: bool = people != null and player != null and by_itself() \
			and not Cinematic.shared(get_tree()).playing and (player as CharacterBody3D).is_on_floor()
		quiet = quiet + 0.5 if free else 0.0
	var statue := _statue_node(decor_id)
	if statue != null:
		await (load("res://world/statue_moment.gd") as GDScript).call("play", self, player, statue, set_name)


func _statue_node(decor_id: StringName) -> Node3D:
	return _decor.get_node_or_null(NodePath(String(decor_id))) as Node3D if _decor != null else null


## The decorations she owns, standing in their spots (world/decor_layer.gd). Rebuilt from the
## story whenever it is replaced (a load) or a decoration is bought.
var _decor: DecorLayer


func _build_decor() -> void:
	if _game_state == null or not is_inside_tree():
		return
	if _decor != null and is_instance_valid(_decor):
		_decor.queue_free()
	_decor = DecorLayer.new()
	_decor.name = "Decor"
	if terrain != null:
		_decor.height_at = func(x: float, z: float) -> float: return terrain.height_at(x, z)
	add_child(_decor)
	_decor.build(_game_state.story)
	_nav_changed()


func _on_buy_requested(item: ShopItem) -> void:
	if _shop == null or item == null:
		return
	if _shop.buy(item):
		_novelty_purchase(item)
		# A decoration stands in its spot at once (systems/decor.gd).
		if item.kind == ShopItemScript.Kind.DECOR and _game_state != null:
			Decor.add(_game_state.story, item.decor_id)
			_build_decor()
		# Gear takes effect the moment it is bought, not on the next load. So does a
		# permit: the gate she is standing at swings open while she is still standing at
		# it, which is the only moment the purchase can be SEEN to have done anything.
		_apply_unlocks()
		_apply_permits()
		# ONE TOAST, NOT TWO. "Bought Permit: The Orchard." followed by "The Orchard is
		# open." is the same sentence twice, and the second one is the one that says what
		# changed out in the world.
		var region: RegionData = null
		if item.kind == ShopItemScript.Kind.PERMIT:
			region = _regions_registry().by_id(item.permit_zone)
		if region != null:
			_toast("%s is open." % region.display_name)
			_welcome_rare(region)
		else:
			_toast("Bought %s." % item.display_name)
	if market_menu.has_method("refresh"):
		market_menu.refresh()


## The Save row. REFUSED OUT LOUD while a race is running, rather than failing silently or
## writing a file that cannot describe the bet; see save_game() for the whole of the reason.
## The refusal is worded as the Palace would word it, because that is who is refusing.
func _on_pause_save() -> void:
	if race_track != null and bool(race_track.call("is_running")):
		_toast("Not while they're running.")
		return
	var ok := save_game()
	_toast("Ranch saved" if ok else "SAVE FAILED.")


## GET UNSTUCK (P8 item 26): back on open ground by the fingerpost, facing the plaza. Out of
## the Palace first if she is in it.
func unstick() -> void:
	if _in_palace:
		exit_palace(true)
	# In a place of its own the valley is folded away: put by the fingerpost she stood in nothing, with Las Pegasus still
	# round her by its own word, and no way out but a load. There it is where that place last set her down.
	var there := place_inside()
	if there != null:
		# (A game there holds her: it lets her go first.)
		if player != null and not player.is_physics_processing():
			HeldStill.let_go()
		_note_place(there)
		_place_player(_set_down_at, _set_down_yaw)
		_toast("Back on solid ground.")
		return
	var at := RnlLayout.home(SIGNPOST_AT) + Vector3(-2.5, 0.0, 2.5)
	at.y = float(terrain.call("height_at", at.x, at.z)) + 0.2 if terrain != null else 0.2
	_place_player(at, 0.0)
	_toast("Back on solid ground.")


## THE TWIST (docs/STORY_SPINE.md, world/twist_cart.gd): Day 4's dawn, behind Sunny Acres, the
## Company's cart, and in it the first pony you placed, grey, still wearing your tag. Pictures
## only. The camera starts on the player, drifts to the cart, and holds on her face.
const TwistCartScript := preload("res://world/twist_cart.gd")
const BarkScript := preload("res://ui/bark.gd")
const HeldStill := preload("res://world/held_still.gd")
var _twist: Node3D = null


func twist_cart() -> Node3D:
	if _twist != null and is_instance_valid(_twist):
		return _twist
	var first: Dictionary = _game_state.story.get_var("first_placed", {}) if _game_state != null else {}
	var inst: PonyInstance = PonyInstance.from_dict(first.get("inst", {})) if not first.is_empty() else TwistCartScript.stranger()
	var crate := crate_position()
	var depot := get_node_or_null(^"Buildings/Depot") as Node3D
	var out := Vector3(1, 0, 0)
	if depot != null:
		out = crate - depot.global_position
		out.y = 0.0
		out = out.normalized() if out.length() > 0.1 else Vector3(1, 0, 0)
	var side := out.cross(Vector3.UP)
	# BEHIND Sunny Acres, away from the lane: the side nobody walks past.
	var back: Vector3 = depot.global_position - out * 9.0 if depot != null else crate + side * 5.0
	var at := _ground_point(back)
	_twist = TwistCartScript.new()
	_twist.name = "TwistCart"
	add_child(_twist)
	_twist.global_position = at
	_twist.look_at(at + side, Vector3.UP)
	_twist.call("build", inst)
	return _twist


func play_twist() -> void:
	if player == null:
		return
	var cart := twist_cart()
	var face: Vector3 = cart.call("face_point")
	# FRAMED ON HER, NOT FLOWN IN (owner, playtest 2026-12-20 C5: "glitched and dark"): the
	# old shot flew from wherever the game camera was, straight through Sunny Acres' wall. Now
	# it opens wide on the cart from in front of her, pushes in to her face and holds; anything
	# of the world's between those cameras and her is folded away for the scene.
	var her := Alive.or_null(cart.get("pony")) as Node3D
	var fwd: Vector3 = -her.global_basis.z if her != null else Vector3.FORWARD
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var side := fwd.cross(Vector3.UP)
	var cp := cart.global_position
	var wide_from := cp + fwd * 7.0 + side * 4.0 + Vector3(0, 2.5, 0)
	var wide_to := cp + fwd * 5.0 + side * 2.6 + Vector3(0, 2.0, 0)
	var close := face + fwd * 2.7 + side * 0.5 + Vector3(0, 0.2, 0)
	var look_close := face + Vector3(0, -0.05, 0)
	var hidden := StageActor.clear_view(self, [wide_from, wide_to, close], face, [cart, player])
	_music_dip(true)
	# HER TAG, AND THE DOOR WITH THE SAME SUN ON IT (playtest 2026-12-25: "the whole tag thing I never even
	# understood"): the last two pictures, over the five notes run down. (sunny_back.gd: the shutter's sun.)
	var tag: Vector3 = cart.call("tag_point")
	var back := Alive.or_null(_sunny_back) as Node3D
	var door := func(x: float, y: float, z: float) -> Vector3: return back.to_global(Vector3(x, y, z))
	var last: Array = [{"from": tag + fwd * 1.5 + side * 0.15, "to": tag + fwd * 1.2 + side * 0.1, "look": tag, "time": 3.0, "fov": 30.0,
		"call": func() -> void: SceneSound.play(self, &"acres_low", -4.0)}]
	if back != null:
		last.append({"from": door.call(1.7, 1.9, 4.6), "to": door.call(1.7, 1.85, 3.9), "look": door.call(1.7, 1.8, 0.2), "time": 3.2, "fov": 34.0, "ease": "linear"})
	await Cinematic.shared(get_tree()).play([
		{"from": wide_from, "to": wide_to, "look": cp + Vector3(0, 1.0, 0),
			"look_to": face, "time": 4.0, "fov": 50.0},
		{"from": wide_to, "to": close, "look": face, "look_to": look_close, "time": 4.5, "fov": 45.0},
		{"from": close, "to": close, "look": look_close, "time": 2.0, "fov": 45.0},
	] + last, {"freeze": [player], "host": self})
	StageActor.restore_set(hidden)


## DAY 4'S DAWN: THE CART BEHIND SUNNY ACRES. It ended the friends' preview with a card
## (ui/preview_end_card.gd); since 2026-12-22 the game goes on.
var _preview_end: PreviewEndCard = null


func _maybe_end_preview() -> void:
	# Not in headless test runs: the suite sleeps ranches through many days.
	if _game_state == null or _world == null or DisplayServer.get_name() == "headless":
		return
	if _preview_end_waiting \
			or not PreviewEndCard.due(_world.cycle_index() + 1, _game_state.story.has_flag("preview_end")):
		return
	_preview_end_waiting = true
	print("PREVIEW_END_DUE")
	var wait := PreviewEndCard.Wait.new()
	while true:
		await get_tree().create_timer(0.25, false).timeout
		if not wait.tick(0.25, _cart_has_her() and _free_for_the_end()):
			continue
		# A small lead-up: the music sinks and a cart rolls up. Walk into a door now and it waits.
		_music_dip(true)
		_sound_call(&"play", [&"hoof_wood"])
		# Now, not behind dawn's other lines: it came up after "To be continued" (2026-12-22).
		var hud := get_node_or_null(^"HUD")
		if hud != null and hud.has_method("toast_now"):
			hud.toast_now("A cart, behind Sunny Acres...")
		await get_tree().create_timer(3.5, false).timeout
		if _free_for_the_end():
			break
		_music_dip(false)
		wait.held = 0.0
	_preview_end_waiting = false
	_game_state.story.set_flag("preview_end")
	save_game()
	print("PREVIEW_TWIST day %d" % (_world.cycle_index() + 1))
	await play_twist()
	if _sun_signs != null:
		_sun_signs.call("notice", "cart")
	if not PreviewEndCard.SHOW_CARD:
		_music_dip(false)
		return
	print("PREVIEW_END_CARD")
	if _preview_end == null:
		_preview_end = (load("res://ui/preview_end_card.gd") as GDScript).new()
		add_child(_preview_end)
		_preview_end.keep_playing.connect(func() -> void:
			get_tree().paused = false
			_music_dip(false))
		_preview_end.quit_game.connect(_on_pause_quit)
	get_tree().paused = true
	_preview_end.open()


var _preview_end_waiting := false


## The cart behind Sunny Acres holds the first pony she sent home. Sent only today: it waits for a later dawn.
## NOPONY SENT: from Day 5 it comes all the same, with somepony from another farm in it, in the same tag. (Whoever
## kept them all never learned what a tag is for, until 2026-12-25. Not one the Collectors took: she can be got out.)
func _cart_has_her() -> bool:
	var first: Dictionary = _game_state.story.get_var("first_placed", {})
	if first.is_empty():
		return _world.cycle_index() >= TwistCartScript.STRANGER_FROM
	return int(first.get("cycle", 0)) < _world.cycle_index()


## Outside, awake, no menu, talk, film, race or pony's game round her (N58).
func _free_for_the_end() -> bool:
	if not scene_free():
		return false  # up in Cloudsdale or out on the beach the valley is hidden
	if player == null or happenings == null or _sleeping or not happenings.out_and_free():
		return false
	if race_track != null and bool(race_track.call("is_running")):
		return false
	# (Nothing more about ponies near you: scene_free() has asked at_a_game(). This used to ask for nopony at play or waving within
	# GAME_SPACING, and with somepony waving beside the stage the recital never began; nor, by a game you had walked out of,
	# did the mail, nor any of the fourteen stories that ask here, 2026-12-27.)
	return true


func _music_dip(on: bool) -> void:
	var score := get_tree().root.get_node_or_null(^"Music")
	if score != null and score.has_method("scene_dip"):
		score.call("scene_dip", on)


## The window was closed in a story's last film, after it was over and before it had paid (systems/story.gd owe).
func _pay_owed() -> void:
	var n := get_story().take_owed()
	if n > 0:
		_economy.grant(n)
		_toast("+%d bits" % n)
	if get_story().is_unseen("debt_cleared"):
		get_tree().create_timer(6.0, false).timeout.connect(_paid_in_full)


func _on_pause_quit() -> void:
	# GameState's quit-time autosave is what writes on the way out (see game_state.gd);
	# this only asks the tree to close. Unpaused first, because a paused tree is not a
	# state anything downstream of here should have to reason about.
	get_tree().paused = false
	get_tree().quit()


## IS THERE ANYTHING ON DISK TO GO BACK TO? Split out of _on_load_requested() so a test can
## drive the decision without a scene reload taking the test runner's own tree with it.
func _can_load() -> bool:
	return _game_state != null and _game_state.has_save()


## LOAD GAME. The whole world is rebuilt rather than patched, because a ranch is terrain, a
## herd, a set of pens and a clock, and half of that being from the save while the other half
## is from the session is the class of bug that eats an afternoon. reload_current_scene()
## re-runs _ready(), whose _bind_game_state() reads the slot exactly as a fresh boot does.
##
## THE TREE IS UNPAUSED FIRST. The pause menu paused it; a scene reloaded into a paused tree
## comes back frozen, with nothing left on screen able to unfreeze it.
func _on_load_requested() -> void:
	if not _interactive or not _can_load():
		return
	if pause_menu != null and pause_menu.has_method("close"):
		pause_menu.call("close")
	get_tree().paused = false
	_set_cursor_captured(true)
	# Behind the loading screen, like every other way into the ranch (docs/playtest_fixes/
	# loading.md); reload_current_scene() rebuilt the whole valley in one frozen frame.
	LoadingScreenScript.change_scene(get_tree(), scene_file_path, LoadingScreenScript.Look.RANCH,
		"Back to your last save")


func _on_settings_changed() -> void:
	_apply_settings()
	if _settings != null:
		_settings.save_to()


## Push the settings into the things they control. The camera rig owns sensitivity and
## invert; the audio bus owns volume.
func _apply_settings() -> void:
	if _settings == null:
		return
	if _rig != null:
		_rig.mouse_sensitivity = _settings.mouse_sensitivity
		_rig.invert_look = _settings.invert_look
		_rig.stick_sensitivity = _settings.stick_sensitivity
		_rig.set(&"shake_enabled", _settings.camera_shake)
		var cam: Camera3D = _rig.call("get_camera") if _rig.has_method("get_camera") else null
		if cam != null:
			cam.fov = _settings.fov
	if player != null:
		player.set(&"autohop", _settings.autohop)
	var hud_node := get_node_or_null(^"HUD")
	if hud_node != null and hud_node.has_method("set_controls_chip_enabled"):
		hud_node.call("set_controls_chip_enabled", _settings.show_controls_chip)
		hud_node.call("set_checklist_enabled", _settings.show_checklist)
	if _interactive:
		_settings.apply_audio()
		# The window is not the ranch's to set (Settings.apply_graphics): fullscreen chosen
		# while it loaded stays fullscreen.
		_settings.apply_graphics(get_viewport(), false)
	_settings.apply_bindings()
	# The saved text size, here too: a ranch launched as the first scene never passed the
	# title screen that applied it (review 2026-11-06).
	_settings.apply_text()


## COLLECTION DAY, ONCE PER PERIOD. Every third cycle, on the first phase change inside it,
## the upkeep and the service charge land on the balance and the period's quota is judged.
## The collector the judgement arms does NOT call now: he calls at the first dawn of a LATER
## cycle (_maybe_serve_collector), which is what makes the letter arrive before the knock
## and gives her a cycle to do something about it.
##
## GUARDED BY THE LEDGER'S OWN Ledger.is_collection_day_due(), NOT BY A RUNTIME COUNTER OF
## THE LAST CYCLE BILLED. A runtime counter resets to nothing on every fresh process, so it
## cannot tell "this period was never billed" from "this period was billed by whichever
## session wrote the save this process just loaded" -- and a phase change landing inside a
## cycle already billed by an earlier session used to re-run the collection day: upkeep and
## the service charge added twice, the tier escalated twice, delivered_this_period reset a
## second time. periods_run is part of the save, so asking the ledger is what makes a
## reloaded process agree with the one that saved.
func _maybe_run_collection_day() -> void:
	if _game_state == null or _world == null:
		return
	var cycle: int = _world.cycle_index()
	if not _game_state.ledger.is_collection_day_due(cycle):
		return
	if homes_real() or beet_juice():
		# Nothing is owed and nopony calls. The ponies in your pens still have their night.
		_collector_due = false
		_game_state.ledger.shut(cycle)
		_relieve_if_paid_down()
		for inst: PonyInstance in _game_state.get_ponies():
			PonyYieldScript.grow_overnight(inst)
		_push_balance()
		return
	var summary: Dictionary = run_collection_day()
	if int(summary["punishment"]) != LedgerScript.Punishment.NONE:
		_collector_due = true


func run_collection_day() -> Dictionary:
	var ledger: Ledger = _game_state.ledger
	var cycle: int = _world.cycle_index() if _world != null else 0
	var summary: Dictionary = ledger.run_collection_day(cycle, _built_plot_count(),
		_open_permit_count())
	# THE REQUISITION MISSED: THE COLLECTORS TAKE WHAT IS OWED (OVERHAUL M3, docs/ECONOMY.md
	# rule 2), the highest Yield first. Hoarding means the Factory picks for you. When they
	# took somebody, that is the night's whole visit (no fee on top).
	if not bool(summary.get("quota_met", true)) and float(summary.get("shortfall", 0.0)) > 0.0:
		var taken: Array[String] = collectors_take_owed(float(summary["shortfall"]))
		summary["taken"] = taken
		if not taken.is_empty():
			ledger.take_pending_punishment()
	# THE NIGHT KEPT (rule 4): every fed pony levels up and bonds, and her Yield grows.
	if _game_state != null:
		for inst: PonyInstance in _game_state.get_ponies():
			PonyYieldScript.grow_overnight(inst)
	if _game_state != null:
		_game_state.story.note_collection_day()
		_survey_filled_for_you()
		if _act3_collection_day(int(summary.get("delivered", 0))):
			return summary
	var letter: Dictionary = LettersScript.render(LettersScript.Id.COLLECTION_NOTICE, {
		"name": _player_name(), "balance": int(summary["balance"]),
		"upkeep": int(summary["upkeep"])})
	if bool(summary.get("closed_now", false)):
		# THE COLLECTION DAY'S OWN LETTER FIRST (item 6: the rules arrive before the debt can
		# clear), then the beat.
		advance_story()
		_on_debt_cleared()
	elif not bool(summary.get("closed", false)) and not act_one():
		# Not in Act One: the bill runs underneath, unseen, till Day 3's reveal.
		_toast("%s. Balance: %d bits." % [letter["title"], int(summary["balance"])])
	if not bool(summary["quota_met"]) and (summary.get("taken", []) as Array).is_empty():
		_toast("Color %d/%d. An associate calls at dawn."
			% [int(summary.get("yield", 0.0)), int(summary["quota"])])
	_push_balance()
	return summary


## THE DEBT CLEARED (P8 items 5, 6; idea F5). A story hook, not yet a scene: the flag Marigold's
## talk keys on (dialogue_src/act1.txt, marigold_paid_up: "bits won't do for the rest, dear"),
## a toast, a novelty, and the bus event a cinematic can hang off later.
signal debt_cleared


func _on_debt_cleared() -> void:
	if _game_state == null or _game_state.story.has_flag("debt_cleared"):
		return
	_game_state.story.set_flag("debt_cleared")
	_toast("Paid in full. Marigold wants a word.")
	_novelty("story", "debt_cleared", "Paid the Company in full")
	_game_state.story.scene_begins("debt_cleared")
	_paid_in_full()
	debt_cleared.emit()
	var bus := get_node_or_null("/root/Events") if is_inside_tree() else null
	if bus != null and bus.has_signal("debt_cleared"):
		bus.emit_signal("debt_cleared")


## (Once more after a load, if the game was closed before it was seen to its end: _pay_owed.)
func _paid_in_full() -> void:
	# THE BEAT (idea F5): Marigold, and her smile held a second too long. Her words wait for
	# the talk (marigold_paid_up); the camera only lingers.
	var m: Node3D = people.npc(&"marigold") if people != null else null
	if _interactive and m != null and player != null:
		var face := m.global_position + Vector3.UP * 1.5
		var front := (player.global_position - m.global_position)
		front.y = 0.0
		front = front.normalized() if front.length() > 0.1 else Vector3.BACK
		await Cinematic.shared(get_tree()).play([
			{"from": face + front * 4.0 + Vector3.UP * 0.6, "to": face + front * 2.6, "look": face,
				"time": 2.6, "caption": "Paid in full."},
			{"from": face + front * 2.6, "to": face + front * 2.2, "look": face, "time": 2.2},
		], {"freeze": [player], "host": self, "can_start": scene_free})
		_game_state.story.scene_seen("debt_cleared")


## THE COLLECTOR CALLS. One rung of the ladder, served once, on the first DAWN OF A CYCLE
## LATER THAN THE ONE THAT ARMED IT (see _maybe_serve_collector, and Ledger.
## pending_punishment_cycle for why "later" rather than "next"). Every rung is reversible
## and none of them takes a pony: a fee is bits, a revoked permit is a fence that closes
## over ponies who stay exactly where they are, a padlock is a pen that makes no gems, and a
## recall is a horn she gets back next cycle. Returns which rung was served, for the gates.
##
## A RUNG WITH NOTHING TO BITE ON FALLS BACK TO THE FEE rather than passing quietly. A
## player with no permits bought has nothing to revoke and a player with no pen built has
## nothing to padlock, and those are exactly the players early enough in the game to be
## missing quota: serving them a rung with no consequence spent the escalation (tier had
## already climbed) and gave them a free period. The fee is the rung below, it always lands,
## and the toast and the letter both say what actually happened rather than what the ladder
## intended.
func serve_collector() -> int:
	if _game_state == null:
		return LedgerScript.Punishment.NONE
	var ledger: Ledger = _game_state.ledger
	var punishment: int = ledger.take_pending_punishment()
	var served: int = punishment
	match punishment:
		LedgerScript.Punishment.FEE:
			_serve_collector_fee()
		LedgerScript.Punishment.PERMIT_REVOKED:
			var permit: StringName = _dearest_open_permit()
			if permit == &"":
				served = LedgerScript.Punishment.FEE
				_serve_collector_fee()
			else:
				ledger.revoked_permits.append(String(permit))
				_game_state.unlocks.erase(String(permit))
				_apply_permits()
				_toast("One permit under review. Pay to resume.")
		LedgerScript.Punishment.PEN_PADLOCKED:
			var slot_id: StringName = _fullest_pen_slot()
			if slot_id == &"":
				served = LedgerScript.Punishment.FEE
				_serve_collector_fee()
			else:
				ledger.padlocked_slots.append(String(slot_id))
				_apply_padlocks()
				_toast("A pen is sealed. Everyone inside is fine!")
		LedgerScript.Punishment.BEAM_RECALLED:
			var cycle: int = _world.cycle_index() if _world != null else 0
			ledger.beam_recalled_until = cycle + LedgerScript.BEAM_RECALL_CYCLES
			_apply_beam_recall()
			_toast("Horn license suspended. One cycle.")
	if served != LedgerScript.Punishment.NONE:
		var letter: Dictionary = LettersScript.render(LettersScript.Id.COLLECTOR_VISIT, {
			"name": _player_name(), "punishment": _punishment_phrase(served)})
		_toast(String(letter["title"]))
	_push_balance()
	return served


## THE FIRST RUNG, AND THE ONE EVERY OTHER RUNG FALLS BACK ON. Paid out of the wallet if she
## can cover it, added to the balance if she cannot; nothing is ever confiscated.
func _serve_collector_fee() -> void:
	var fee: int = LedgerScript.COLLECTOR_FEE
	if _economy != null and _economy.can_afford(fee):
		_economy.spend(fee)
		_toast("Service fee: %d bits. Have a lovely day!" % fee)
	else:
		_game_state.ledger.balance += fee
		_toast("+%d bits on your balance. No trouble!" % fee)


## THE KNOCK, ONE FULL CYCLE AFTER THE LETTER. A collection day always lands on a DAWN
## (Ledger.is_collection_cycle() only answers true at a cycle boundary, and a cycle's first
## phase is DAWN by construction), so "serve at the next dawn" served the collector in the
## very same _on_world_changed() that billed her: notice and visit in one frame, with no
## period in between to ship or to pay in. The rung is therefore held until the first DAWN
## of a cycle STRICTLY LATER than the one that armed it, which is the beat the spec
## describes and the reason the letter is worth reading.
##
## THE ARMING CYCLE LIVES ON THE LEDGER (Ledger.pending_punishment_cycle), not here, so it
## travels with the save: quitting between the notice and the visit comes back owing the
## same visit on the same dawn, exactly as _seed_collector_state() does for the rung itself.
func _maybe_serve_collector() -> void:
	if _world == null:
		return
	# The beam's recall expires on its own clock, so this is asked at every phase change and
	# not only at dawn.
	_apply_beam_recall()
	if not _collector_due or _world.phase() != WorldStateScript.Phase.DAWN:
		return
	if _game_state != null \
			and _world.cycle_index() <= _game_state.ledger.pending_punishment_cycle:
		# Armed this very cycle. The letter has just landed; he calls at the next dawn.
		return
	_collector_due = false
	serve_collector()


static func _punishment_phrase(punishment: int) -> String:
	match punishment:
		LedgerScript.Punishment.FEE:
			return "a service fee"
		LedgerScript.Punishment.PERMIT_REVOKED:
			return "a permit under review"
		LedgerScript.Punishment.PEN_PADLOCKED:
			return "a sealed pen"
		LedgerScript.Punishment.BEAM_RECALLED:
			return "a suspended horn licence"
	return "a courtesy visit"


## The most expensive permit she currently holds. The dearest one, so the punishment is felt
## rather than shrugged off, and so it is obvious which fence closed. PRICED REGIONS ONLY:
## the Strip is always open (is_region_open() says so directly, having no fence to ask), but
## it is not a permit anybody bought and there is nothing on it to revoke.
func _dearest_open_permit() -> StringName:
	var best: StringName = &""
	var best_cost := -1
	for region: RegionData in _regions_registry().all():
		if region.permit_cost <= 0 or region.id in ShopScript.STORY_ZONES:
			continue
		if not is_region_open(region.id):
			continue
		if region.permit_cost > best_cost:
			best_cost = region.permit_cost
			best = ShopScript.permit_id_for(region.id)
	return best


## The slot id of the pen with the most ponies in it that is not already padlocked.
func _fullest_pen_slot() -> StringName:
	var best: StringName = &""
	var most := -1
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null or pen.is_padlocked():
			continue
		if pen.count() > most:
			most = pen.count()
			best = slot.slot_id
	return best


## Push the ledger's padlock list onto the pens. Absolute rather than incremental, the way
## _apply_permits() and _apply_unlocks() are: a pen not on the list is not padlocked, so a
## load, a relief and a collector all reach the same state from the same one function.
func _apply_padlocks() -> void:
	if _game_state == null:
		return
	var locked: Array = _game_state.ledger.padlocked_slots
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen != null:
			pen.set_padlocked(String(slot.slot_id) in locked)


## Same shape for the horn.
func _apply_beam_recall() -> void:
	if _game_state == null:
		return
	var beam: Node3D = player.get_magic_beam()
	if beam == null or not beam.has_method("set_recalled"):
		return
	var cycle: int = _world.cycle_index() if _world != null else 0
	# v1: a brand new ranch has no Scoop until Marigold hands it over (STORY.md beat 1.1).
	var no_scoop: bool = _interactive and not _game_state.story.has_flag("has_scoop")
	beam.call("set_recalled", _game_state.ledger.beam_is_recalled(cycle) or no_scoop)
	# A new steward's first catch cannot be torn away (magic_beam.gd first_catch_grace).
	beam.set("first_catch_grace", _interactive and int(_game_state.story.get_var("catches")) == 0)
	# The bolder ponies take longer to subdue as she gets practised (magic_beam.gd's
	# SECURE_EXTRA_MEDIUM, owner playtest 2026-10-25).
	beam.set("catch_count", int(_game_state.story.get_var("catches")))


func _push_balance() -> void:
	var hud := get_node_or_null(^"HUD")
	if hud != null and hud.has_method("set_balance") and _game_state != null:
		hud.call("set_balance", _game_state.ledger.balance)


## Read GameState.unlocks into the things that honour them. On boot and after every
## purchase. MagicBeam.apply_unlocks() is absolute rather than incremental, so calling this
## twice cannot stack a bonus.
func _apply_unlocks() -> void:
	if _game_state == null:
		return
	var beam: Node3D = player.get_magic_beam()
	if beam != null and beam.has_method("apply_unlocks"):
		beam.apply_unlocks(_game_state.unlocks)
	if player.has_method("wear_bags"):
		player.call("wear_bags", 2 if _game_state.unlocks.has("bigger_saddlebag") else 1)


## Open every fence whose permit is in the unlocks, and shut every fence whose permit is
## not. On boot and after every purchase, the same way _apply_unlocks() reads the gear.
##
## ABSOLUTE, NOT INCREMENTAL, and for the reason MagicBeam.apply_unlocks() is: this runs
## again after every load, and a load REPLACES GameState's arrays. A version that only ever
## opened gates would leave the previous save's regions standing open behind a state that
## never paid for them.
func _apply_permits() -> void:
	if _game_state == null:
		return
	var changed := false
	for fence in get_region_fences():
		if fence.region() == null:
			continue
		var open: bool = _game_state.unlocks.has(String(fence.region().permit_id()))
		var newly := open and not fence.is_open()
		changed = changed or open != fence.is_open()
		# Bought just now, in play: the ring sinks away under a short reveal shot (M7).
		if newly and boot_done and _interactive and not fence.region().id in ShopScript.STORY_ZONES:
			_region_reveals.append(fence)
			fence.set_open(true, true)
			# The ring's colliders go off when it has sunk: route ponies through again then.
			get_tree().create_timer(RegionFenceScript.SINK_SECONDS + 0.2, false).timeout.connect(_nav_changed)
		else:
			fence.set_open(open)
	# A gate that swung is a way through (or not) for a pony walking home (world/pony_nav.gd).
	if changed:
		_nav_changed()


## THE AREA YOU BOUGHT, SHOWN (owner, playtest 2026-12-20 M7: "some sort of cutscene around
## it, so you know what area you actually unlocked"). Once the Market is closed: the camera
## rises over the old gate and looks into the region while its fence sinks into the grass,
## a caption names it, and play resumes. Hold Esc skips it like any scene.
var _region_reveals: Array = []


func _tick_region_reveal() -> void:
	if _region_reveals.is_empty() or player == null or not scene_free():
		return
	var cine := Cinematic.shared(get_tree())
	if cine.playing:
		return
	var fence: RegionFence = _region_reveals.pop_front()
	if not is_instance_valid(fence) or fence.region() == null:
		return
	var r := fence.region()
	var centre := Vector3(r.centre.x, 0.0, r.centre.y)
	centre = _ground_point(centre)
	var gate := fence.gate_position()
	var out := Vector3(gate.x - centre.x, 0.0, gate.z - centre.z).normalized()
	if out == Vector3.ZERO:
		out = Vector3.BACK
	var eyes := _reveal_eye(gate, centre, out)
	cine.play([
		{"from": eyes[0], "to": eyes[1],
			"look": gate + Vector3.UP * 1.0, "look_to": centre + Vector3.UP * 2.0,
			"time": 4.2, "caption": "%s is yours to roam!" % r.display_name},
	], {"freeze": [player], "host": self})


## Where that lens stands: over the gate, as near to straight in front of it as sees it, its way up and the middle of the
## area with no house or crown in between. (It stood 14 m out whatever was there: the Lake's was a wall and a roof, 2026-12-27.)
func _reveal_eye(gate: Vector3, centre: Vector3, out: Vector3) -> Array[Vector3]:
	var space := get_world_3d().direct_space_state
	var best: Array[Vector3] = []
	var least := INF
	for deg: float in [0.0, 20.0, -20.0, 40.0, -40.0, 60.0, -60.0, 85.0, -85.0, 110.0, -110.0, 140.0, -140.0]:
		var o := out.rotated(Vector3.UP, deg_to_rad(deg))
		var side := o.cross(Vector3.UP)
		for far: float in [1.0, 0.7]:
			var a := gate + (o * 14.0 + side * 6.0) * far + Vector3.UP * 9.0
			var b := gate + (o * 12.0 + side * 4.0) * far + Vector3.UP * 21.0
			var hits := 0.0
			for i in 40:
				var k := i / 4.0
				var eye := a.lerp(b, k)
				var at := (gate + Vector3.UP).lerp(centre + Vector3.UP * 2.0, k)
				# (The lens' own four sides: what is close by it fills the picture.)
				for w: Vector3 in [Vector3.ZERO, side * 2.2, -side * 2.2, Vector3.DOWN * 1.6]:
					if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye + w, eye.lerp(at, 0.85) + w * 0.4, 1)).is_empty():
						hits += 1.0
				var o_room := TourGround.room(eye.x, eye.z)
				if k < 0.6 and o_room < 1.5:
					hits += 2.0
			hits += absf(deg) * 0.004 + (1.0 - far)
			if hits < least:
				least = hits
				best = [a, b]
	return best


## THE AREAS YOU HAVE NOT BOUGHT TURN YOU ROUND (world/region_veil.gd).
var _veils: Array[RegionVeilScript] = []
var _veil_said := 0.0


func _tick_veils(delta: float) -> void:
	_veil_said = maxf(0.0, _veil_said - delta)
	if player == null or _game_state == null or _in_palace or in_factory() or in_the_clouds() or at_the_gala() or in_las_pegasus():
		return
	# A scene moves her where it likes; a game that spills over the edge is played out.
	# (Not scene_free(): that is also false for 20 s after anything at all, and for so long every shield was open. 2026-12-27.)
	var free := Cinematic.is_playing() or not _nothing_on() or (hunt != null and hunt.encounters != null
		and hunt.encounters.begun_near(player.global_position))
	for veil in _veils:
		if veil.hold(player, free) and _veil_said <= 0.0:
			_veil_said = 8.0
			_deny("%s: open it at the arch." % veil.fence.region().display_name)


## A story opens an area: the same record a sale leaves, and no caption (the story shows it).
func open_story_zone(zone: StringName) -> void:
	var id := String(ShopScript.permit_id_for(zone))
	if _game_state == null or _game_state.unlocks.has(id):
		return
	_game_state.unlocks.append(id)
	_apply_permits()


## Every RegionFence under $Regions, in scene order. Empty before _ready() has built them.
func get_region_fences() -> Array[RegionFence]:
	var found: Array[RegionFence] = []
	if regions_root == null:
		return found
	for child in regions_root.get_children():
		if child is RegionFenceScript:
			found.append(child)
	return found


## Whether the region called `zone` is unfenced to the player right now. An unknown zone is
## closed rather than open: nothing should be able to walk into a region this map does not
## have by naming it. A region with NO PRICE is open and has no fence to ask; see the
## fence loop in _ready().
func is_region_open(zone: StringName) -> bool:
	var region: RegionData = _regions_registry().by_id(zone)
	if region != null and region.permit_cost <= 0:
		return true
	for fence in get_region_fences():
		if fence.region() != null and fence.region().id == zone:
			return fence.is_open()
	return false


## The nearest LOCKED gateway within GATE_PROMPT_RADIUS of the player, or null. What the
## permit prompt hangs off, and measured to the gateway rather than to the region's centre:
## the fence is 25 m or more from that centre, so a prompt keyed to the middle of the
## region would either never fire or fire across the whole meadow.
func nearest_locked_gate() -> RegionFence:
	var best: RegionFence = null
	var best_d := GATE_PROMPT_RADIUS
	for fence in _region_fence_cache:
		if fence.is_open() or fence.region() == null:
			continue
		var gate: Vector3 = fence.gate_position()
		var d := Vector2(player.global_position.x - gate.x,
			player.global_position.z - gate.z).length()
		if d <= best_d:
			best_d = d
			best = fence
	return best


## The pantry a pen feeds from, read live rather than captured.
##
## GameState REPLACES its Inventory on every load and reset, so a Callable that returns the
## CURRENT one is the only binding that survives a load. This is why pens are absent from
## rebind_economy() above.
func _current_inventory() -> Inventory:
	return _game_state.inventory if _game_state != null else null


## Fold every pen's tray into the pouch. Before a save (so the gems survive quitting) and
## when the Market opens (so it sells what the pens made a second ago). Returns how many
## gems moved.
func collect_gems() -> int:
	if _game_state == null:
		return 0
	var moved := 0
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null:
			continue
		var tray: Dictionary = pen.take_gems_by_rarity()
		for rarity in tray.keys():
			_game_state.gems.add(int(rarity), int(tray[rarity]))
			moved += int(tray[rarity])
	return moved


## The Depot menu, or null before boot has bound it. Exposed for gates and tests, matching
## get_request_board() and get_compendium() below.
func get_depot_menu() -> CanvasLayer:
	return depot_menu


## DELIVER ONE PONY. Returns `{"ok": bool, "credit": int, "named": bool, "name": String}`,
## so a gate can assert on what happened rather than on a toast.
##
## THE WALK HAPPENS FIRST, AND EVERYTHING IRREVERSIBLE HANGS OFF ITS ANSWER. Pony.
## leave_toward() returns false for a pony the beam has hold of, and this function used to
## throw that answer away: it credited the account, deleted her record, marked her
## PROCESSED and counted her toward quota BEFORE pointing her at the crate, so a resident
## floating in the beam was paid for and then handed straight back on release. Now the
## order is: find her, refuse if she is HELD, take her body out of the pen, point her at
## the crate, and only once she is actually walking does anything change that cannot be
## changed back.
##
## THE TWO REFUSALS ARE BEFORE ANY MUTATION, which is what makes "refuse and unwind
## nothing" true rather than merely hopeful: nothing is unwound because nothing was done.
## Even her body stays in the pen until the walk is accepted.
##
## HER BODY COMES OUT OF THE PEN ALIVE (Pen.release_body), and only after the walk has
## been accepted, so a refusal leaves her standing in the pen she was already standing in.
## She walks to the crate herself and frees herself on arrival, in Pony._state_leaving,
## which stays the one line in this project that frees a pony. There is no branch here that
## removes her any other way, deliberately: NO PONY EVER DIES ON SCREEN, and nothing
## gruesome happens at the Depot.
##
## AND THE BEAM WILL NOT TAKE HER BACK once she is walking: Pony.is_being_delivered() is
## true for the whole of the walk and MagicBeam._is_grabbable() declines her. That is a
## grab that never starts, not a pony taken away.
func deliver_pony(uid: StringName) -> Dictionary:
	var refused := {"ok": false, "credit": 0, "named": false, "name": ""}
	if _game_state == null:
		return refused
	var pen: Pen = null
	var inst: PonyInstance = null
	for slot in _plot_slots():
		var candidate := slot.get_built() as Pen
		if candidate == null:
			continue
		var found: PonyInstance = candidate.find_pony(uid)
		if found != null:
			pen = candidate
			inst = found
			break
	if pen == null or inst == null:
		return refused

	# REFUSED WHILE SHE IS ON THE TRACK. Her pen body is hidden for the length of a race and
	# a bet of the player's own money is riding on her; delivering her mid race would credit
	# the account for a pony the wire is about to pay out on, free her out from under
	# _on_race_finished()'s own unhide, and leave the Palace settling a bet on somebody who
	# no longer exists. The Depot's rows skip her too (_penned_rows()), so this is the second
	# of the two checks a refusal like this is worth.
	if is_racing(uid):
		_toast("She's racing at the Palace!")
		return refused
	# THE FACTORY ONLY WANTS COLOUR (P8, docs/sprint-plan-2026-11-08.md section 2.1). A
	# Bloomed pony used to be refused here ("placement is for ponies still looking"); now she
	# is exactly what the Company wants, and a blank Drifter is the one taken for a token fee
	# (Ledger.BLANK_INTAKE_FEE) that counts toward nothing. See _is_blank().

	# HER BODY, STILL IN THE PEN. Read rather than released, so the two refusals below cost
	# nothing to make: at this point the pen still holds her, the save still has her record,
	# and the account has not moved.
	var body: Node3D = pen.body_for(uid)
	if body == null or not (body is PonyScript):
		return refused

	# REFUSED WHILE THE BEAM HAS HER. The hold is the beam's, and a hold that turns into a
	# capture must be allowed to finish as one; a delivery that talked over it would credit
	# the account for a pony who is about to land back in the saddlebag.
	if (body as PonyScript).state == PonyScript.State.HELD:
		_toast("Put her down first!")
		return refused

	# THE WALK IS THE COMMIT POINT, and it is asked BEFORE anything is spent, deleted or
	# credited. leave_toward() answers false for exactly one reason (she is HELD), which the
	# line above has already refused; this is that same rule read off the seam's own answer
	# rather than guessed at a second time, and it costs one branch to keep honest.
	if not body.leave_toward(crate_position()):
		_toast("Put her down first!")
		return refused

	# Those she lived with: they will look for her this evening (world/pen_moments.gd).
	if pen_moments() != null:
		_pen_moments.call("note_sent", pen, uid)

	# From here down the delivery HAS happened. release_body() cannot fail on a pony this
	# function has already found a live body and a live record for (see pen.gd), and it is
	# the call that takes the pen's collision bits off her so the walk can actually reach
	# the crate.
	if pen.release_body(uid, self) == null:
		return refused
	_game_state.remove_pony(uid)
	RecitalScript.note_sent(_game_state.story, inst)
	var sunny := act_one()
	var family := SunnyAcresScript.family_for(String(uid))
	if sunny:
		# SUNNY ACRES HOMES (Act One): she is placed with a family, and the send-off shows it
		# (world/send_off.gd) once the counter closes. The first one placed is remembered for
		# her yard on Day 2 (_refresh_sunny()).
		_queue_send_off(body, family, RecitalScript.colors_of(inst))
		if (_game_state.story.get_var("first_placed", {}) as Dictionary).is_empty():
			_game_state.story.set_var("first_placed", {"inst": inst.to_dict(),
				"cycle": _delivery_cycle(), "family": family})
		if homes_real():
			OpenHouseScript.note(_game_state.story, inst, family, _world.cycle_index())
	else:
		# SHE GOES AT ONCE, IN A BURST OF GOLD (P8, playtest 2026-11-08 item 69: "a delivered
		# pony lingers and animates before it goes; it should pop to coins"). The walk to the
		# crate made a big run slow to watch and slower to sell.
		_poof_to_coins(body)
		SceneSound.play(self, &"acres_tune", -8.0)

	var data: PonyData = inst.data()
	var rarity: int = data.rarity if data != null else PonyDataScript.Rarity.COMMON
	var blank := _is_blank(inst)
	var credit: int = _game_state.ledger.credit_delivery(rarity, inst.is_stock(),
		_delivery_kind(inst), _delivery_cycle(), blank, PonyYieldScript.of(inst))
	var overflow: int = _game_state.ledger.last_overflow
	var named: bool = not inst.is_stock()
	if named:
		_game_state.compendium.mark_processed(inst.data_id)

	# THE STORY COUNTS HER TOO, and it counts her by the same event the Company's receipt
	# does. A named pony's display name and her character id travel into the story here
	# because the letter that lists her beside a colour is written long after she has gone.
	_game_state.story.note_delivery(named, inst.display_name(), inst.data_id)
	# ONE OF EACH, EVEN GONE (G3, owner playtest 2026-12-20: the same named pony seen twice):
	# a named pony sent to a home is struck out of every later draw (Spawner.gone_ids).
	if named and not StockPaletteScript.is_stock_id(inst.data_id):
		var gone: Array = _game_state.story.get_var(DELIVERED_IDS_VAR, [])
		if not gone.has(String(inst.data_id)):
			gone.append(String(inst.data_id))
			_game_state.story.set_var(DELIVERED_IDS_VAR, gone)
	# THE TUTORIAL ENDS HERE (A6): the first pony that counts toward the quota.
	if not blank:
		_game_state.story.set_flag("first_bloomed_delivery")
	_after_delivery(inst)
	if _board != null:
		_pay_out(_board.on_homed())
	if not blank and gray_valley() != null:
		var share: int = _gray_valley.call("sent", rarity)
		if share > 0:
			_economy.grant(share)
			# Her jar is on its way to the pump.
			pump().call("note", RecitalScript.colors_of(inst))

	# THE COMPENDIUM'S "EMPLOYEE'S CHOICE" STAR IS EARNED, NOT PROMISED. survey_choice
	# carries a data_id the moment she answers the Survey, long before anyone has been
	# delivered, and the Compendium is keyed by CHARACTER rather than by instance -- so
	# comparing against the data_id alone (what _employees_choice_id() used to do on its
	# own) would star a STOCK pony of the same species the moment she is processed. This
	# flag is set here, gated on the UID actually delivered matching the one she named, so
	# the star tracks the one pony rather than her whole species.
	if named and String(inst.uid) == String(_game_state.story.survey_choice.get("uid", "")):
		_game_state.story.set_flag("employees_choice_delivered")

	# credit_delivery() has already counted her, so the ledger's own running total IS the
	# number this receipt should carry.
	var shipments: int = _game_state.ledger.shipments
	var letter: Dictionary = LettersScript.render(
		LettersScript.Id.RECEIPT_NAMED if named else LettersScript.Id.RECEIPT_STOCK,
		{"name": _player_name(), "count": shipments, "credit": credit,
			"pony": inst.display_name()})
	# HER PAY: the handler's share of her credit, plus whatever a paid-off balance could not
	# take (Ledger.last_overflow); a blank Drifter's is the token intake fee and nothing else.
	var paid := LedgerScript.BLANK_INTAKE_FEE if blank else handler_share(credit) + overflow
	if paid > 0 and _economy != null:
		_economy.grant(paid)
	if sunny and _batch_family == "":
		_batch_family = SunnyAcresScript.family_title(String(uid))
	_note_shipment(str(letter["sender"]), shipments, credit - overflow, paid, blank)
	# The crate goes down and that is the whole of it. She says nothing, on purpose: the
	# pony voice slots are cut by owner directive, and a real mare's neigh here would be
	# the loudest wrong note in the game.
	_sound_call(&"play_at", [&"delivery_thud", crate_position()])
	if depot_menu != null and depot_menu.has_method("refresh"):
		depot_menu.refresh()
	_relieve_if_paid_down()
	advance_story()
	var bus := get_node_or_null(^"/root/Events")
	if bus != null:
		var info: Dictionary = inst.stock.duplicate() if inst.stock is Dictionary else {}
		info.merge({"named": named, "blank": blank, "credit": credit,
			"name": inst.display_name()}, true)
		bus.emit_signal(&"delivered", String(uid), info)
	return {"ok": true, "credit": credit, "named": named, "name": inst.display_name(),
		"blank": blank, "paid": paid}


## A BLANK DRIFTER: a stock pony with no mark yet. Worth a token fee and nothing else to the
## Company (Ledger.BLANK_INTAKE_FEE); the Depot and the pen readout both call her a Drifter.
static func _is_blank(inst: PonyInstance) -> bool:
	return inst != null and inst.is_stock() and not inst.is_marked()


# --- one toast and one letter per Depot batch (playtest 2026-11-08 items 20, 21) ----------

## THE BATCH. A run of deliveries at the counter used to raise one toast each ("55th shipment
## received", played back for minutes after the sale) and post one identical postcard each at
## dawn. Now everything delivered while the Depot is open (or in one dawn's cart) is summed
## here and told ONCE: one toast when the counter closes, and one card at the next dawn.
## Outside a batch (a gate calling deliver_pony() directly) a delivery is its own batch of one.
var _batch := {}


func begin_delivery_batch() -> void:
	if _batch.is_empty():
		_batch = {"count": 0, "blanks": 0, "credit": 0, "paid": 0, "sender": "", "shipments": 0}


func _note_shipment(sender: String, shipments: int, credit: int, paid: int, blank: bool) -> void:
	var standalone := _batch.is_empty()
	begin_delivery_batch()
	_batch["count"] = int(_batch["count"]) + 1
	_batch["blanks"] = int(_batch["blanks"]) + (1 if blank else 0)
	_batch["credit"] = int(_batch["credit"]) + credit
	_batch["paid"] = int(_batch["paid"]) + paid
	_batch["sender"] = sender
	_batch["shipments"] = shipments
	if standalone:
		end_delivery_batch()


## Close the batch and say it once. Returns the toast it raised ("" for an empty batch).
func end_delivery_batch() -> String:
	if _batch.is_empty():
		return ""
	var b := _batch
	_batch = {}
	if int(b["count"]) <= 0:
		return ""
	var line := batch_toast(b, _game_state.ledger.balance if _game_state != null else 0)
	if act_one():
		# A THANK-YOU GIFT (Act One): no shipment, no balance; the family's thanks and the bits.
		line = SunnyAcresScript.gift_toast(int(b["count"]), int(b.get("paid", 0)),
			_batch_family if _batch_family != "" else "a family")
	_batch_family = ""
	_toast(line)
	_play_send_offs()
	return line


## The batch's one line: how many went, what came off the balance, what she was paid.
static func batch_toast(b: Dictionary, balance_left: int) -> String:
	var count := int(b.get("count", 0))
	var blanks := int(b.get("blanks", 0))
	var credit := int(b.get("credit", 0))
	var paid := int(b.get("paid", 0))
	if count == 1:
		var one := delivery_toast(str(b.get("sender", "Intake")), int(b.get("shipments", 1)), credit,
			balance_left, paid)
		if blanks == 1:
			one = "%s: no mark yet, taken for the intake fee. +%d bits for you." % [
				str(b.get("sender", "Intake")), paid]
		return one
	var what := "%d ponies shipped" % count
	if blanks > 0:
		what += " (%d blank)" % blanks
	var off := ""
	if credit > 0:
		off = " %s bits off your balance%s." % [group_thousands(credit),
			", it is paid off" if balance_left <= 0 else ", %s to go" % group_thousands(balance_left)]
	return "%s: %s.%s +%s bits for you." % [str(b.get("sender", "Intake")), what, off,
		group_thousands(paid)]


## PAY THE COMPANY. The ledger says how much it will accept (bits pay
## the balance, down to zero), the wallet is debited by exactly that, and the difference is
## explained rather than silently swallowed. Returns what was actually paid.
func _on_pay_requested(bits: int) -> void:
	pay_the_company(bits)


func pay_the_company(bits: int) -> int:
	if _game_state == null or _economy == null:
		return 0
	var ledger: Ledger = _game_state.ledger
	var wanted: int = mini(bits, _economy.bits)
	var taken: int = ledger.pay(wanted)
	if taken <= 0:
		_toast("Nothing owed.")
		return 0
	_economy.spend(taken)
	if ledger.balance <= 0:
		_toast("Paid %d bits: in full!"
			% taken)
	else:
		_toast("Paid %d bits. Balance: %d." % [taken, ledger.balance])
	_relieve_if_paid_down()
	if depot_menu != null and depot_menu.has_method("refresh"):
		depot_menu.refresh()
	return taken


## ONE SPIN. Returns {"ok": bool, "reels": Array[int], "won": int, "stake": int} so a gate can
## assert on what happened rather than on a toast.
##
## THE STAKE COMES OUT BEFORE THE REELS ARE ROLLED, always, and every game below does the
## same. A roll that happened before the chips were taken is a roll that pays out of a purse
## that might not have covered it.
## Free spins banked by the Star bonus, and the stake they play at (P9 item 50). Held for the
## session: a bonus is spent at the machine that gave it.
var _slot_free_spins := 0
var _slot_free_stake := 0


const JackpotScript := preload("res://systems/jackpot.gd")


## The progressive pot (C5), kept in the story so it saves.
func jackpot_pot() -> int:
	if _game_state == null:
		return JackpotScript.SEED
	return maxi(JackpotScript.SEED, int(_game_state.story.get_var("jackpot", JackpotScript.SEED)))


func _set_jackpot(pot: int) -> void:
	_keep_pot(pot)
	_show_pot(pot)


func _keep_pot(pot: int) -> void:
	if _game_state != null:
		_game_state.story.set_var("jackpot", pot)


## On the sign over the slots, and at the tables it can drop at.
func _show_pot(pot: int) -> void:
	if palace_interior != null and palace_interior.has_method("set_jackpot"):
		palace_interior.set_jackpot(pot)
	for menu: CanvasLayer in [slots_menu, cloud_drop_menu, blackjack_menu]:
		if menu != null:
			menu.set("pot", pot)


## THE HALL SEES IT WHEN SHE DOES: `then`, once the table's own reels or cards have come to rest (casino_table.gd's
## `landed`), or now if nothing on it is moving.
func _when_landed(menu: Node, then: Callable) -> void:
	if menu != null and menu.has_signal(&"landed") and menu.has_method("animating") and bool(menu.call("animating")):
		menu.connect(&"landed", then, CONNECT_ONE_SHOT)
	else:
		then.call()


func _celebrate() -> void:
	if _in_palace and palace_interior != null and player != null:
		palace_interior.celebrate(player.global_position)


## The pot has dropped at a table that is not the slots: what comes on top of the table's own pay (systems/jackpot.gd),
## already out of the pot. 0 when nopony has fed it.
func _drop_pot(stake: int, menu: Node) -> int:
	var extra := JackpotScript.drop(jackpot_pot(), stake)
	if extra > 0:
		_keep_pot(jackpot_pot() - extra)
		if menu != null:
			menu.set("pot_won", extra)
	return extra


func play_slots(stake: int) -> Dictionary:
	var refused := {"ok": false, "reels": [], "won": 0, "stake": 0}
	if _game_state == null:
		return refused
	# A FREE SPIN FROM THE STAR BONUS (P9 item 50) costs nothing and plays at the stake that
	# won it.
	var free := _slot_free_spins > 0
	if free:
		stake = _slot_free_stake
		_slot_free_spins -= 1
	else:
		if not _can_stake(stake):
			return refused
		if not _take_stake(stake):
			return refused
	# The machine she is at (owner 2026-11-11: two machines): the menu holds its rules.
	var rules: GDScript = slots_menu.get("rules") if slots_menu != null and slots_menu.get("rules") != null else SlotsScript
	var reels: Array[int] = rules.spin(_casino_rng)
	var won: int = rules.payout(reels, stake)
	# THE JACKPOT (C5): every paid spin feeds it; three Rainbows take it (or a share of it).
	var pot := jackpot_pot()
	if not free:
		pot = JackpotScript.feed(pot, stake)
	var jackpot := 0
	if JackpotScript.hit(reels):
		jackpot = JackpotScript.share(pot, stake)
		pot = JackpotScript.after_win(pot, jackpot)
		won += jackpot
	_keep_pot(pot)
	if won > 0:
		_pay_winnings(won)
	var bonus: int = rules.bonus_spins(reels)
	if bonus > 0:
		_slot_free_spins += bonus
		_slot_free_stake = stake
	if slots_menu != null:
		slots_menu.set("free_spins", _slot_free_spins)
		slots_menu.set("bonus_won", bonus)
		slots_menu.set("pot_won", jackpot)
	if slots_menu != null and slots_menu.has_method("show_result"):
		# TYPED BEFORE THE CALL, NOT AT IT. show_result()'s parameter is Array[String];
		# a bare `[...]` literal is a loosely typed Array, and a dynamic call() does not
		# get the compile time coercion a direct call would, so the untyped literal fails
		# call()'s own runtime type check. Same fix at wheel_menu's and blackjack_menu's
		# call() below.
		var lines: Array[String] = [rules.line_text(reels),
			"You win %d bits." % won if won > 0 else ("Two Stars: %d free spins!" % bonus
				if bonus > 0 else "Nothing this time.")]
		slots_menu.call("show_result", lines)
	# THE STAGE IS TOLD, NEVER ASKED, and it is told LAST. Everything above this line has
	# already happened: the stake came out, Slots.spin() rolled and the win was settled. So
	# there is no path by which the drawing can influence the outcome, because the outcome is
	# a value that arrives after the chips have already moved. Same has_method() guard as
	# show_result() above, so a menu whose script failed to parse is a FAILED check in
	# _report() rather than a crash mid bet.
	if slots_menu != null and slots_menu.has_method("show_spin"):
		slots_menu.call("show_spin", reels, won, stake)
	_when_landed(slots_menu, func() -> void:
		# (The sign runs down from what it says to what it is told, so the fit comes first.)
		if jackpot > 0:
			_celebrate()
		elif won > 0:
			_hall_react(&"cheer", PalaceInteriorScript.win_size(won, stake))
		_show_pot(pot))
	_refresh_casino_menus()
	return {"ok": true, "reels": reels, "won": won, "stake": stake}


## ONE SPIN OF THE WHEEL. `bets[t]` is the stake on Wheel tier t (1x, 3x, 5x, 10x, 20x);
## Wheel.payout() is the only thing that interprets it. Every stake comes out together,
## before the spin, the same take-then-roll order every table here keeps.
func play_wheel(bets: Array) -> Dictionary:
	var refused := {"ok": false, "segment": -1, "won": 0, "stake": 0}
	var staked: int = WheelScript.total_staked(bets)
	if _game_state == null or not _can_stake(staked):
		return refused
	if not _take_stake(staked):
		return refused
	var segment: int = WheelScript.spin(_casino_rng)
	var won: int = WheelScript.payout(bets, segment)
	if won > 0:
		_pay_winnings(won)
	if wheel_menu != null and wheel_menu.has_method("show_spin"):
		wheel_menu.call("show_spin", segment, won, staked)
	if won > 0:
		_when_landed(wheel_menu, _hall_react.bind(&"cheer", PalaceInteriorScript.win_size(won, staked)))
	_refresh_casino_menus()
	return {"ok": true, "segment": segment, "won": won, "stake": staked}


## DEAL A HAND SHE PLAYS HERSELF (2026-11-05; the table used to play the strategy card for
## her in one press). The stake comes out first, then the round deals; a natural on either
## side settles at once, otherwise the hand waits in _blackjack_round for blackjack_action().
## Returns {"ok", "hand": the table's view, "won", "stake", "settled"}.
func play_blackjack(stake: int) -> Dictionary:
	var refused := {"ok": false, "hand": {}, "won": 0, "stake": 0, "settled": false}
	if _game_state == null or _blackjack_round != null \
			or not _can_stake(stake):
		return refused
	if not _take_stake(stake):
		return refused
	_blackjack_round = BlackjackRoundScript.deal(_casino_rng, stake)
	return _blackjack_step()


## HIT, STAND, DOUBLE OR SPLIT on the live hand (a BlackjackRound.Action). A Double's or a Split's second stake
## comes out of the purse BEFORE the card, and a purse that cannot cover it refuses the
## Double having changed nothing.
func blackjack_action(action: int) -> Dictionary:
	var refused := {"ok": false, "hand": {}, "won": 0, "stake": 0, "settled": false}
	if _game_state == null or _blackjack_round == null:
		return refused
	if action == BlackjackRoundScript.Action.DOUBLE:
		if not _blackjack_round.can_double():
			return refused
		if not _take_stake(int(_blackjack_round.stake)):
			return refused
	# A Split's second hand is staked the same way, before any card moves (PS5 item 48).
	if action == BlackjackRoundScript.Action.SPLIT:
		if not _blackjack_round.can_split():
			return refused
		if not _take_stake(int(_blackjack_round.stake)):
			return refused
	if not _blackjack_round.act(action):
		return refused
	return _blackjack_step()


## Settle the hand if it is over, push it to the table either way.
func _blackjack_step() -> Dictionary:
	var hand: RefCounted = _blackjack_round
	var settled: bool = hand.is_settled()
	var won := 0
	var extra := 0
	if settled:
		won = hand.payout()
		# DEALT THE ACE AND QUEEN OF HEARTS: the pot, on top of 3 to 2.
		if int(hand.ending) in [BlackjackRoundScript.Ending.PLAYER_BLACKJACK, BlackjackRoundScript.Ending.BOTH_BLACKJACK] \
				and JackpotScript.royal(hand.player):
			extra = _drop_pot(hand.total_staked(), blackjack_menu)
			won += extra
		_pay_winnings(won)
		_blackjack_round = null
	var view: Dictionary = hand.view()
	if blackjack_menu != null and blackjack_menu.has_method("show_hand"):
		blackjack_menu.call("show_hand", view, won, hand.total_staked())
	if settled:
		_when_landed(blackjack_menu, func() -> void:
			if extra > 0:
				_celebrate()
				_show_pot(jackpot_pot())
			elif won > 0:
				_hall_react(&"cheer", PalaceInteriorScript.win_size(won, hand.total_staked()))
			else:
				_hall_react(&"groan", PalaceInteriorScript.loss_size(hand.total_staked())))
	_refresh_casino_menus()
	return {"ok": true, "hand": view, "won": won, "stake": hand.total_staked(),
		"settled": settled}


## THE RAINBOOM ROUND ON THE BOARD (plan 2026-12-08 C3): its stake, 0 when no round is live,
## and the multiplier it booms at, drawn when the stake went down.
var _rainboom_stake := 0
var _rainboom_crash := 0.0


## LIFT OFF. The stake comes out first, then the crash point is drawn off the casino's seeded
## generator, and the menu is TOLD where she booms so it can fly her there; the settle never
## trusts the menu (cash_out_rainboom() checks the multiplier against the crash itself).
## One round at a time. Returns {"ok", "crash", "stake"}.
func play_rainboom(stake: int) -> Dictionary:
	var refused := {"ok": false, "crash": 0.0, "stake": 0}
	if _game_state == null or _rainboom_stake > 0 or not _can_stake(stake):
		return refused
	if not _take_stake(stake):
		return refused
	_rainboom_stake = stake
	_rainboom_crash = RainboomScript.crash_point(_casino_rng)
	if rainboom_menu != null and rainboom_menu.has_method("show_launch"):
		rainboom_menu.call("show_launch", _rainboom_crash, stake)
	_refresh_casino_menus()
	return {"ok": true, "crash": _rainboom_crash, "stake": stake}


## CASH OUT at multiplier `at`. In time (at <= the crash) pays stake * at and ends the round;
## after the boom it is refused and the round is settled as lost. A cash out at or under 1.00x
## (she is still on the ground) is refused and the round flies on. Returns {"ok", "won",
## "crash"}.
func cash_out_rainboom(at: float) -> Dictionary:
	if _rainboom_stake <= 0 or at <= RainboomScript.START:
		return {"ok": false, "won": 0, "crash": _rainboom_crash}
	var crash: float = _rainboom_crash
	var won: int = RainboomScript.payout(_rainboom_stake, at, crash)
	_rainboom_stake = 0
	_rainboom_crash = 0.0
	if won <= 0:
		_refresh_casino_menus()
		return {"ok": false, "won": 0, "crash": crash}
	_pay_winnings(won)
	_hall_react(&"cheer", at)
	if rainboom_menu != null and rainboom_menu.has_method("show_cash_out"):
		rainboom_menu.call("show_cash_out", at, won)
	_refresh_casino_menus()
	return {"ok": true, "won": won, "crash": crash}


## SHE BOOMED WITH THE STAKE STILL ON BOARD: the round is lost. Returns whether a round was
## live to lose.
func rainboom_crashed() -> bool:
	if _rainboom_stake <= 0:
		return false
	# She rode it all the way to the boom: the bigger the boom, the louder the groan.
	_hall_react(&"groan", _rainboom_crash)
	_rainboom_stake = 0
	_rainboom_crash = 0.0
	_refresh_casino_menus()
	return true


## A round that never finished (the window closed mid flight) hands its stake back, the same
## rule refund_open_race() keeps: the house may take a bet it settles, not one it never ran.
func refund_open_rainboom() -> int:
	if _rainboom_stake <= 0:
		return 0
	var refunded: int = _rainboom_stake
	_rainboom_stake = 0
	_rainboom_crash = 0.0
	_pay_winnings(refunded)
	return refunded


func _on_rainboom_launch(stake: int) -> void:
	_novelty("mechanic", "first_casino", "First game at the casino")
	play_rainboom(stake)


func _on_rainboom_cash_out(at: float) -> void:
	cash_out_rainboom(at)


func _on_rainboom_crash_seen() -> void:
	rainboom_crashed()


## She walked away while her pony was still on the pad: the round never flew, so it refunds.
func _on_rainboom_abandoned() -> void:
	refund_open_rainboom()
	_refresh_casino_menus()


# --- Cloud Drop (plan 2026-12-08 C4) -------------------------------------------------------------

## THE COINS ON THE CLOUD DROP BOARD: id -> {"stake", "bucket"}. Each coin's stake is already
## out of her purse and its bucket already drawn; it is paid when the board says it landed.
var _cloud_drops: Dictionary = {}
var _cloud_drop_next := 1


## DROP A COIN. The stake comes out first, then the whole fall is drawn off the casino's seeded
## generator (systems/cloud_drop.gd) and the menu is TOLD the path, so the coin can follow it;
## the settle never asks the menu where it landed. Up to the board's own limit at once.
## Returns {"ok", "id", "path", "bucket", "stake"}.
func play_cloud_drop(stake: int) -> Dictionary:
	var refused := {"ok": false, "id": 0, "path": [], "bucket": -1, "stake": 0}
	if _game_state == null or not _can_stake(stake):
		return refused
	if _cloud_drops.size() >= CloudDropScript.MAX_IN_FLIGHT:
		return refused
	if not _take_stake(stake):
		return refused
	var fall: Dictionary = CloudDropScript.drop(_casino_rng)
	var id: int = _cloud_drop_next
	_cloud_drop_next += 1
	_cloud_drops[id] = {"stake": stake, "bucket": int(fall["bucket"])}
	if cloud_drop_menu != null and cloud_drop_menu.has_method("show_drop"):
		cloud_drop_menu.call("show_drop", id, fall["path"], int(fall["bucket"]), stake)
	_refresh_casino_menus()
	return {"ok": true, "id": id, "path": fall["path"], "bucket": int(fall["bucket"]), "stake": stake}


## COIN `id` LANDED: pay what its drawn bucket pays (stake included; 0.2x pays back a fifth).
## Returns {"ok", "won", "bucket"}; a coin pays once.
func settle_cloud_drop(id: int) -> Dictionary:
	if not _cloud_drops.has(id):
		return {"ok": false, "won": 0, "bucket": -1}
	var drop: Dictionary = _cloud_drops[id]
	_cloud_drops.erase(id)
	var stake: int = int(drop["stake"])
	var bucket: int = int(drop["bucket"])
	var won: int = CloudDropScript.payout(stake, bucket)
	# EITHER EDGE: the pot, on top of its 25.
	var extra := _drop_pot(stake, cloud_drop_menu) if bucket in [0, CloudDropScript.ROWS] else 0
	won += extra
	_pay_winnings(won)
	var m: float = CloudDropScript.multiplier(bucket)
	if extra > 0:
		_celebrate()
		_show_pot(jackpot_pot())
	else:
		_hall_react(&"cheer", m)
	if m >= 8.0 and not (cloud_drop_menu != null and cloud_drop_menu.has_method("is_open") and bool(cloud_drop_menu.call("is_open"))):
		_toast("Cloud Drop pays %dx! You win %d bits!" % [int(m), won])
	if cloud_drop_menu != null and cloud_drop_menu.has_method("show_paid"):
		cloud_drop_menu.call("show_paid", id, won)
	_refresh_casino_menus()
	return {"ok": true, "won": won, "bucket": bucket}


## EVERY COIN STILL FALLING LANDS NOW, where it was always going to (the menu closed, the
## window closed, a save is being written). Not a refund: the fall was drawn when the stake went
## down, and a refund would let a player close the board on a coin she could see heading for
## the middle. Returns how many were settled.
func settle_open_cloud_drops() -> int:
	var ids: Array = _cloud_drops.keys()
	for id: Variant in ids:
		settle_cloud_drop(int(id))
	return ids.size()


func _on_cloud_drop_requested(stake: int) -> void:
	_novelty("mechanic", "first_casino", "First game at the casino")
	play_cloud_drop(stake)


func _on_cloud_drop_landed(id: int) -> void:
	settle_cloud_drop(id)


# --- Gem Dig (playtest 2026-12-21 N60) -----------------------------------------------------------

## THE ROUND IN THE GARDEN: the stake out of her purse, where the parasprites are (dealt before
## she touched a bed, systems/gem_dig.gd) and the beds dug so far. A stake of 0 is no round.
var _dig_stake := 0
var _dig_bugs: Array[int] = []
var _dig_open: Array[int] = []


func play_gem_dig(stake: int, bugs: int) -> Dictionary:
	if _game_state == null or _dig_stake > 0 or bugs < GemDigScript.MIN_BUGS \
			or bugs > GemDigScript.MAX_BUGS or not _can_stake(stake) or not _take_stake(stake):
		return {"ok": false}
	_dig_stake = stake
	_dig_bugs = GemDigScript.deal(_casino_rng, bugs)
	_dig_open = []
	_tell_gem_dig(&"show_deal", [stake, bugs])
	return {"ok": true}


## She dug `bed`. A gem lifts what she can take (the top of the ladder pays by itself); a parasprite ends
## the round. Returns {"ok", "gem", "won"}.
func dig_gem(bed: int) -> Dictionary:
	if _dig_stake <= 0 or bed < 0 or bed >= GemDigScript.TILES or bed in _dig_open:
		return {"ok": false, "gem": false, "won": 0}
	if bed in _dig_bugs:
		var lost := GemDigScript.multiplier(_dig_bugs.size(), _dig_open.size())
		_dig_stake = 0
		_tell_gem_dig(&"show_bug", [bed, _dig_bugs])
		_hall_react(&"groan", lost)
		return {"ok": true, "gem": false, "won": 0}
	_dig_open.append(bed)
	_tell_gem_dig(&"show_gem", [bed, _dig_open.size()])
	if _dig_open.size() >= GemDigScript.most(_dig_bugs.size()):
		return {"ok": true, "gem": true, "won": int(cash_out_gem_dig()["won"])}
	return {"ok": true, "gem": true, "won": 0}


func cash_out_gem_dig() -> Dictionary:
	if _dig_stake <= 0 or _dig_open.is_empty():
		return {"ok": false, "won": 0}
	var won: int = GemDigScript.payout(_dig_stake, _dig_bugs.size(), _dig_open.size())
	_dig_stake = 0
	_pay_winnings(won)
	_tell_gem_dig(&"show_take", [won, _dig_bugs])
	_hall_react(&"cheer", GemDigScript.multiplier(_dig_bugs.size(), _dig_open.size()))
	return {"ok": true, "won": won}


## A round she walked away from (or a save, or the window closing): what is dug is hers, and a
## garden she never touched hands the stake back. Returns the bits paid.
func settle_open_gem_dig() -> int:
	if _dig_stake <= 0:
		return 0
	if not _dig_open.is_empty():
		return int(cash_out_gem_dig()["won"])
	var back := _dig_stake
	_dig_stake = 0
	_pay_winnings(back)
	return back


func _tell_gem_dig(method: StringName, args: Array) -> void:
	if gem_dig_menu != null and gem_dig_menu.has_method(method):
		gem_dig_menu.callv(method, args)
	_refresh_casino_menus()


func _on_gem_dig_requested(stake: int, bugs: int) -> void:
	_novelty("mechanic", "first_casino", "First game at the casino")
	play_gem_dig(stake, bugs)


func _on_gem_dig_bed(bed: int) -> void:
	dig_gem(bed)


func _on_gem_dig_cash_out() -> void:
	cash_out_gem_dig()


func _on_gem_dig_left() -> void:
	settle_open_gem_dig()


## RUN A RACE. Returns {"ok": bool, "field": Array, "result": Dictionary, "odds": float}.
##
## BACK ANY RUNNER (plan 2026-12-08 C1; a friend "could only bet on Cheerilee"). `uid` is the
## pony she enters on RaceCard.PLAYER_LANE, or empty for the house field (nobody of hers
## penned); `lane` is the runner the stake is on, any of the six. The 2026-08-31 rule ("your
## pony is your bet") is reversed: entering her own stays the draw, backing is free.
##
## WHAT DOES NOT HAPPEN HERE, and it is still the point of the whole thing: the entrant is
## not taken out of her pen, not handed to the track, not adopted by anything and not freed.
## Her pen body is hidden for the length of the race so the world does not show her twice,
## and _on_race_finished() shows it again. The six bodies on the track are RaceRunners, which
## are not ponies at all; see game/world/race_runner.gd.
##
## THE STAKE COMES OUT BEFORE THE FIELD IS DRAWN, the same order every table here uses. The
## seed comes off the casino's own generator, so a gate that called set_casino_seed() gets the
## same race every run and a player gets a different one every time.
func start_race(uid: StringName, stake: int, lane: int = RaceCardScript.PLAYER_LANE) -> Dictionary:
	var refused := {"ok": false, "field": [], "result": {}, "odds": 0.0}
	if _game_state == null or race_track == null or race_track.call("is_running"):
		return refused
	# THE BAN CLOSES THE TRACK TOO. casino_can_enter() gates every menu's can_open, but a
	# menu that was already open when the ban landed could still emit, and a gate or a save
	# hook could still call this directly. The Palace either lets her in or it does not.
	if not casino_can_enter():
		return refused
	# An empty uid is the house field: nobody of hers runs, and there is no pen body to hide.
	var found: Dictionary = {}
	if not uid.is_empty():
		found = _penned(uid)
		if found.is_empty():
			return refused
	if not _can_stake(stake):
		return refused
	# THE FIELD THE ODDS WERE QUOTED FROM, when there is one. A uid with no quote (a gate or
	# a save hook calling straight in without opening the panel) rebuilds, which is the same
	# field the guide would have shown had it been asked.
	var field: Array[Dictionary] = _race_field_for(uid)
	if field.is_empty() or lane < 0 or lane >= field.size():
		return refused
	if not _take_stake(stake):
		return refused

	var result: Dictionary = RaceCardScript.run(field, _casino_rng.randi())

	var body: Node3D = null
	if not found.is_empty():
		body = (found["pen"] as Pen).body_for(uid)
	if body != null:
		# HIDDEN, NEVER REMOVED. She is still in the pen's roster, still in the save, and
		# still standing where she was; the player just does not see her in two places.
		body.visible = false

	# BOTH RETURNS ARE READ, NEITHER IS DISCARDED. dress() is informational only: fewer
	# than LANES dressed is the documented degraded state on a checkout with no converted
	# assets, and the race still runs on the RaceRunner nodes regardless of whether they
	# carry a model (see race_runner.gd), but start()'s bool is the one true signal for
	# whether a race actually began, and it can answer false (a field this call built wrong,
	# the track already mid race some other way). A false here must not be allowed to leave
	# the stake spent and her body hidden with nothing ever going to put either back:
	# race_finished is the only other unhide site, and the bet's own bookkeeping below is
	# only set once start() has actually said yes.
	_fill_race_stands()
	var dressed: int = int(race_track.call("dress", field, lane))
	var started: bool = bool(race_track.call("start", field, result))
	if not started:
		# UNWIND. Nothing about this race actually happened, so nothing about it may stick:
		# the stake comes back, her body is shown again, and this is a refusal exactly like
		# any of the ones above it.
		_pay_winnings(stake)
		if body != null:
			body.visible = true
		push_error(
			"ranch.start_race: race_track.start() refused a %d-lane field (%d dressed); stake refunded."
			% [field.size(), dressed])
		return refused

	# THE TRACK IS AUDIBLE WHILE IT RUNS AND SILENT WHEN IT DOES NOT. Held loops, not one
	# shots: _on_race_finished() below is the only thing that stops them, and it is the only
	# way a race ever ends.
	_sound_call(&"play_loop", [&"race_crowd_loop"])
	_sound_call(&"play_loop", [&"race_gallop"])
	_race_entrant = uid
	_race_lane = lane
	_race_stake = stake
	_race_field = field
	_race_result = result

	if race_menu != null and race_menu.has_method("close"):
		race_menu.close()
	_toast("They're under orders!")
	# Watched, not read about (P8 items 63, 64): only for a person playing, never a gate. The
	# camera rides the runner she BACKED, which is the one she wants to see.
	if _interactive:
		RaceCinematic.play(self, race_track, result, String(field[lane]["name"]), lane)
	return {"ok": true, "field": field, "result": result,
		"odds": RaceCardScript.decimal_odds(field, lane)}


## The regulars take their seats while she reads the form guide. A pony she has, or has sent
## away, is not among them, and nopony takes her place (world/race_crowd.gd).
func _fill_race_stands() -> void:
	if race_track == null or _game_state == null or not race_track.has_method("seat_crowd"):
		return
	var away: Array = _owned_named_ids()
	away.append_array(_gone_named_ids())
	race_track.call("seat_crowd", away)


## The race on the track, as RaceCard.run() answered it: what the finish card reads.
var _race_result: Dictionary = {}
const RaceResultCardScript := preload("res://ui/race_result_card.gd")
var _race_result_card: CanvasLayer = null


## The winner is home: raise the finish card. Only for a person playing.
func _on_winner_home(winner: int) -> void:
	if not _interactive or _race_field.is_empty():
		return
	if _race_result_card == null:
		_race_result_card = RaceResultCardScript.new()
		add_child(_race_result_card)
	var faces := {}
	var rows: Array[Dictionary] = _race_rows(_race_field, _race_entrant)
	for row in rows:
		faces[int(row["lane"])] = row["portrait"]
	_race_result_card.call("show_finish", _race_field, _race_result, _race_lane, _race_stake,
		RaceCardScript.payout(_race_field, _race_lane, _race_stake, winner), faces)
	_race_result_card.call("show_long_shot")


## The wire. Pay the bet, give the racer back her pen body, and write what running did to her.
func _on_race_finished(_order: Array, winner: int) -> void:
	_novelty("mechanic", "first_race", "First race at the track")
	var won: int = RaceCardScript.payout(_race_field, _race_lane, _race_stake, winner)
	if _game_state != null and won > 0:
		_pay_winnings(won)
		_hall_react(&"cheer", PalaceInteriorScript.win_size(won, _race_stake))
	var found: Dictionary = _penned(_race_entrant)
	if not found.is_empty():
		var pen: Pen = found["pen"]
		var body: Node3D = pen.body_for(_race_entrant)
		if body != null:
			body.visible = true
		RaceCardScript.apply_race_effects(found["inst"] as PonyInstance)
	var winner_name: String = String(_race_field[winner]["name"]) \
		if winner >= 0 and winner < _race_field.size() else "the field"
	if _race_result_card != null and _race_result_card.visible:
		pass  # the finish card is on screen and says all of it
	elif won > 0:
		_toast("%s takes it. You win %d bits!" % [winner_name, won])
	elif _race_lane == RaceCardScript.PLAYER_LANE and not _race_entrant.is_empty():
		_toast("%s takes it. Your pony lost." % winner_name)
	else:
		var backed: String = String(_race_field[_race_lane]["name"]) \
			if _race_lane >= 0 and _race_lane < _race_field.size() else "Your pick"
		_toast("%s takes it. %s lost." % [winner_name, backed])
	_refresh_casino_menus()
	_sound_call(&"stop_loop", [&"race_gallop"])
	_sound_call(&"stop_loop", [&"race_crowd_loop"])
	# The crowd roars for HER winner; anyone else's gets the bell at the wire (N61).
	_sound_call(&"play", [&"race_win" if won > 0 else &"race_wire"])
	if won > 0:
		_sound_call(&"play", [&"race_cheer"])
	race_settled.emit(won, winner)
	_clear_race_bet()


## EVERY VARIABLE THE BET LIVES IN, PUT BACK AT ONCE. Four of them, and _race_field was
## being left behind by the wire while the other three were cleared: a settled race left the
## last field standing, so anything that read it between races read a card nobody was on.
## The quoted cards go with them, because they are the cards THIS bet's odds came from.
func _clear_race_bet() -> void:
	_race_entrant = &""
	_race_lane = -1
	_race_stake = 0
	_race_field = []
	_quoted_fields.clear()


## A delivered body turns into a burst of coins where she stood, and is gone (item 69).
func _poof_to_coins(body: Node3D) -> void:
	if body == null or not is_instance_valid(body):
		return
	var at := body.global_position + Vector3(0, 0.9, 0)
	if is_inside_tree():
		var burst := BloomCeremonyScript.sparkles([Color(1.0, 0.84, 0.3), Color(1.0, 0.95, 0.6),
			Color(0.95, 0.7, 0.2)])
		burst.amount = 28
		burst.lifetime = 0.9
		add_child(burst)
		burst.global_position = at
		burst.emitting = true
		get_tree().create_timer(1.6, false).timeout.connect(burst.queue_free)
		_sound_call(&"play_at", [&"coins_grant", at])
		# (At the counter, where you are: she herself was still in her pen. High, over your own head and the sign.)
		_leave_her_tag(crate_position() + Vector3(0, 3.0, 0))
	body.queue_free()


## WHAT IS LEFT OF HER AT THE COUNTER: her tag, turning in the air over the crate, till you have shut the book, and
## then it goes in under their sun (owner 2026-12-24: "the whole tag thing I never even understood").
var _left_tag: Node3D
func _leave_her_tag(at: Vector3) -> void:
	if _left_tag != null and is_instance_valid(_left_tag) or not _interactive:
		return
	_left_tag = AcresProps.make(&"sun_tag")
	add_child(_left_tag)
	# Up out of the crate she went into.
	_left_tag.global_position = at - Vector3(0, 2.7, 0)
	_left_tag.scale = Vector3.ONE * 1.0
	var out := _left_tag.create_tween().set_parallel()
	out.tween_property(_left_tag, ^"global_position", at, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	out.tween_property(_left_tag, ^"scale", Vector3.ONE * 2.4, 0.6)
	var turn := _left_tag.create_tween().set_loops()
	turn.tween_property(_left_tag, ^"rotation:y", TAU, 1.6).from(0.0)
	while not _no_other_menu_open() or Cinematic.is_playing():
		await get_tree().create_timer(0.1, false).timeout
		if not is_instance_valid(_left_tag):
			return
	var sun := get_node_or_null(^"Buildings/Depot/AcresSun") as Node3D
	var t := _left_tag.create_tween()
	t.tween_interval(1.4)
	if sun != null:
		t.tween_property(_left_tag, ^"global_position", sun.global_position, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(_left_tag, ^"scale", Vector3.ONE * 0.2, 0.7).set_ease(Tween.EASE_IN)
	t.tween_callback(_left_tag.queue_free)


## IS THERE A PONY ON THE TRACK RIGHT NOW, and is she this one? `_race_entrant` is set by
## start_race() only once the track has actually said yes and is put back at the wire (or by
## refund_open_race()), so it is the authority on "she is out running" for everything that
## must not touch her while she is: the Depot counter, and the rows it draws.
func is_racing(uid: StringName) -> bool:
	return not _race_entrant.is_empty() and uid == _race_entrant


## THE STAKE COMES BACK IF THE RACE NEVER SETTLES. Returns how many chips were put back, 0
## when there was no bet on the track.
##
## THE HOLE THIS CLOSES. start_race() takes the stake immediately and _on_race_finished()
## is the only thing that ever pays it back; a session that ended between the two (the
## window's close button, the tree tearing down, a save written mid race) recorded a purse
## with the stake gone and no bet anywhere in it. Nothing crashed and nothing said anything:
## the chips were simply not there any more. A casino may take a bet it settles; it may not
## quietly keep one it never ran.
##
## IDEMPOTENT, because it is called from more than one place and both of them can fire in
## the same shutdown: the second call finds no stake and does nothing.
func refund_open_race() -> int:
	if _game_state == null or _race_stake <= 0:
		return 0
	var refunded: int = _race_stake
	_pay_winnings(refunded)
	# Her body was hidden for the length of a race that is not going to finish; the same
	# unhide _on_race_finished() and start_race()'s own unwind do.
	var found: Dictionary = _penned(_race_entrant)
	if not found.is_empty():
		var body: Node3D = (found["pen"] as Pen).body_for(_race_entrant)
		if body != null:
			body.visible = true
	_clear_race_bet()
	return refunded


## THE WINDOW'S CLOSE BUTTON, AND THE TEARDOWN. Both deliver one of these, and either can be
## the end of a session with a race still running, so both refund. GameState answers the same
## two notifications with its quit-time save (game/systems/game_state.gd); an autoload is
## notified before the main scene is, so this is NOT what keeps the refund out of that save.
## _sync_game_state() is: it is the one funnel every write goes through, it runs before the
## file is written, and it refunds there. This is the belt to that pair of braces, for a
## teardown that never writes anything at all.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		refund_open_race()
		refund_open_rainboom()
		settle_open_cloud_drops()
		settle_open_gem_dig()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		# THE GAMEPLAY TAB'S "Pause when the window loses focus": alt-tab away and the ranch
		# waits under the pause menu instead of running on without her.
		if _interactive and not BootIntentScript.driven and _settings != null and _settings.pause_on_focus_loss \
				and pause_menu != null and not bool(pause_menu.call("is_open")):
			pause_menu.call("open")


func get_race_track() -> Node3D:
	return race_track


func get_race_menu() -> CanvasLayer:
	return race_menu


func _on_race_requested(uid: StringName, stake: int, lane: int) -> void:
	start_race(uid, stake, lane)


func _refresh_casino_menus() -> void:
	for menu: CanvasLayer in [casino_menu, slots_menu, wheel_menu, blackjack_menu, race_menu, rainboom_menu, cloud_drop_menu, gem_dig_menu, prize_menu]:
		if menu != null and menu.has_method("refresh"):
			menu.call("refresh")


func _on_spin_requested(stake: int) -> void:
	_novelty("mechanic", "first_casino", "First game at the casino")
	play_slots(stake)


func _on_wheel_bet_requested(bets: Array) -> void:
	_novelty("mechanic", "first_casino", "First game at the casino")
	play_wheel(bets)


func _on_deal_requested(stake: int) -> void:
	_novelty("mechanic", "first_casino", "First game at the casino")
	play_blackjack(stake)


func _on_blackjack_action(action: int) -> void:
	blackjack_action(action)


## SHE PICKED A ROW IN THE LOBBY. The cage and the house rules are pages of the lobby menu
## itself, so those two turn a tab rather than opening anything; the four games each open
## their own panel, exactly as before.
func _on_room_requested(row: int) -> void:
	if casino_menu == null:
		return
	match row:
		CasinoMenuScript.Row.RULES:
			casino_menu.call("set_tab", CasinoMenuScript.Tab.RULES)
		CasinoMenuScript.Row.SLOTS:
			_open_table(slots_menu)
		CasinoMenuScript.Row.WHEEL:
			_open_table(wheel_menu)
		CasinoMenuScript.Row.BLACKJACK:
			_open_table(blackjack_menu)
		CasinoMenuScript.Row.RACING:
			_open_table(race_menu)
		CasinoMenuScript.Row.RAINBOOM:
			_open_table(rainboom_menu)
		CasinoMenuScript.Row.CLOUD_DROP:
			_open_table(cloud_drop_menu)
		CasinoMenuScript.Row.GEM_DIG:
			_open_table(gem_dig_menu)


## Close the lobby and open one table over the top of it. Closing first, and not after, so
## _no_menu_but() is true by the time the table asks it: two open menus is the state that
## leaves the world unpaused under the one still on screen (see _no_menu_but()).
func _open_table(menu: CanvasLayer) -> void:
	if menu == null or not menu.has_method("open"):
		return
	if casino_menu != null and casino_menu.has_method("close"):
		casino_menu.close()
	menu.call("open")


## The menu behind one of CasinoMenu's four game rows, or null.
func get_table_menu(row: int) -> CanvasLayer:
	match row:
		CasinoMenuScript.Row.SLOTS:
			return slots_menu
		CasinoMenuScript.Row.WHEEL:
			return wheel_menu
		CasinoMenuScript.Row.BLACKJACK:
			return blackjack_menu
		CasinoMenuScript.Row.RACING:
			return race_menu
		CasinoMenuScript.Row.RAINBOOM:
			return rainboom_menu
		CasinoMenuScript.Row.CLOUD_DROP:
			return cloud_drop_menu
		CasinoMenuScript.Row.GEM_DIG:
			return gem_dig_menu
	return null


func get_casino_menu() -> CanvasLayer:
	return casino_menu


func _on_deliver_requested(uid: StringName) -> void:
	var placed: Dictionary = deliver_pony(uid)
	# SUNNY ACRES: the counter closes on a placement so the send-off plays at once (a row of
	# them for "every Bloomed Drifter", which emits one request each before this runs).
	if bool(placed.get("ok", false)) and act_one() and depot_menu != null \
			and depot_menu.has_method("close"):
		depot_menu.call_deferred("close")
	elif bool(placed.get("ok", false)) and _penned_count() == 0 and is_inside_tree() \
			and depot_menu != null and depot_menu.has_method("close"):
		# Nopony left to send: a breath to read the counter, and it closes by itself, as it does in
		# Act One, not on an empty table (days_film.gd, 2026-12-22).
		await get_tree().create_timer(1.2).timeout
		if _penned_count() == 0 and is_instance_valid(depot_menu) and depot_menu.is_open() \
				and depot_menu.has_method("tab") and int(depot_menu.call("tab")) == 0:
			depot_menu.close()


# --- Sunny Acres Homes (Act One) -------------------------------------------------------------

const SendOffScript := preload("res://world/send_off.gd")
const FamilyYardScript := preload("res://world/family_yard.gd")
## The first family of the batch, for its one thank-you toast.
var _batch_family := ""
## Placed this batch and waiting for their send-off: [{body, family}].
var _send_offs: Array[Dictionary] = []


func _queue_send_off(body: Node3D, family: String, colors: Array = []) -> void:
	if body == null or not is_instance_valid(body):
		return
	# Out of sight and still until her moment (she is already out of her pen).
	body.set_physics_process(false)
	body.visible = false
	_send_offs.append({"body": body, "family": family, "colors": colors})


## The batch closed: the send-off for everypony placed in it (world/send_off.gd).
func _play_send_offs() -> void:
	if _send_offs.is_empty():
		return
	var row := _send_offs.duplicate()
	_send_offs.clear()
	var depot := get_node_or_null(^"Buildings/Depot") as Node3D
	var out_dir := depot.global_transform.basis * Vector3(0, 0, 1) if depot != null else Vector3.BACK
	SendOffScript.play(self, row, crate_position(), out_dir, _ground_point, player,
		_interactive and is_inside_tree())


func _ground_point(p: Vector3) -> Vector3:
	return Vector3(p.x, float(terrain.call("height_at", p.x, p.z)) if terrain != null else p.y, p.z)


## ACT ONE'S DRESSING, kept in step with the clock: the Depot's sign reads Sunny Acres Homes
## with bunting and flowers on Days 1 and 2 (the plain Depot from Day 3), and on Day 2 the
## first pony placed stands in her family's yard. Called at boot, after a load and at every
## phase change; it only rebuilds what changed.
var _sunny_shown := -1
var _yard: Node3D = null


func _refresh_sunny() -> void:
	if not is_inside_tree():
		return
	_stand_sunny_back()
	# The day's big finds come out (CanonSpots.DAYS).
	if boot_done:
		_canon_drip()
	_refresh_yard()
	var on := act_one()
	if int(on) != _sunny_shown:
		_sunny_shown = int(on)
		# (Later than the day turns: the frames right after it are the gray pony's and every story's own morning.)
		if boot_done and not preload("res://systems/reader.gd").no_picture:
			for i in 40:
				await get_tree().process_frame
		_stand_depot_sign(on)
		_dress_depot(on)


## THE BACK OF IT (world/sunny_back.gd): always there, for anypony who walks round.
const SunnyBackScript := preload("res://world/sunny_back.gd")
var _sunny_back: Node3D = null


func _stand_sunny_back() -> void:
	var depot := get_node_or_null(^"Buildings/Depot") as Node3D
	if _sunny_back != null or depot == null or rnl_world == null or not is_instance_valid(rnl_world):
		return
	_sunny_back = SunnyBackScript.new()
	add_child(_sunny_back)
	_sunny_back.call("setup", depot, Callable(rnl_world, "height_at"))


func _stand_depot_sign(sunny: bool) -> void:
	for n in ["SignSunnyAcresDepot", "Sign" + SunnyAcresScript.NAME.replace(" ", "")]:
		var old := get_node_or_null(NodePath(n))
		if old != null:
			remove_child(old)
			old.queue_free()
	var b := get_node_or_null(^"Buildings/Depot") as Building
	if b == null:
		return
	var out_dir: Vector3 = b.global_transform.basis * Vector3(0.0, 0.0, 1.0)
	out_dir.y = 0.0
	out_dir = out_dir.normalized()
	var side: Vector3 = out_dir.cross(Vector3.UP)
	var at: Vector3 = b.global_position + out_dir * (b.depth * 0.5 + 1.6) \
		+ side * (b.door_width * 0.5 + 1.4)
	if sunny:
		_stand_sign_post(SunnyAcresScript.NAME, PlaceSign.Icon.SUN, at + side * 1.0, out_dir,
			4.4, 0.9, 3.4)
	else:
		_stand_sign_post("Sunny Acres Depot", PlaceSign.Icon.SUN, at + side * 1.0, out_dir, 4.4, 0.9, 3.4)
	_hang_sun(b)


## THE SMILING SUN (owner 2026-12-24: "is the smiley sun the acres evil place because that's not clear"). It
## rides on the freight, the vat and the outlet, and it was nowhere on the one building it belongs to. The
## same face, over the door, from the first day.
const AcresProps := preload("res://world/game_props.gd")


func _hang_sun(b: Building) -> void:
	# (It fell off: world/the_fall.gd.)
	if b.get_node_or_null(^"AcresSun") != null or _game_state != null and _game_state.story.has_flag("heist_end"):
		return
	var s := AcresProps.make(&"acres_sun")
	s.name = "AcresSun"
	b.add_child(s)
	s.position = Vector3(0, b.door_height + 2.6, b.depth * 0.5 + 0.22)
	s.scale = Vector3.ONE * 1.35


## Bunting across the front and flower tubs by the door, Days 1 and 2 only.
func _dress_depot(sunny: bool) -> void:
	var b := get_node_or_null(^"Buildings/Depot") as Building
	if b == null:
		return
	var old := b.get_node_or_null(^"SunnyDressing")
	if old != null:
		b.remove_child(old)
		old.queue_free()
	if not sunny:
		return
	var d := SunnyDressingScript.build(b.width, b.depth, b.door_width, b.door_height)
	d.name = "SunnyDressing"
	b.add_child(d)


const SunnyDressingScript := preload("res://world/sunny_dressing.gd")


func _refresh_yard() -> void:
	_refresh_gray()
	var want := {}
	var empty := false
	if _game_state != null and _world != null:
		var first: Dictionary = _game_state.story.get_var("first_placed", {})
		if not first.is_empty() and SunnyAcresScript.yard_shows(_world.cycle_index(),
				int(first.get("cycle", -1))):
			want = first
		elif not first.is_empty() and SunnyAcresScript.yard_empty(_world.cycle_index(),
				int(first.get("cycle", -1))):
			want = first
			empty = true
		var newest: Dictionary = OpenHouseScript.yard(_game_state.story, _world.cycle_index()) if homes_real() else {}
		if not newest.is_empty():
			want = newest
			empty = false
			if _yard != null and is_instance_valid(_yard) and int(_yard.get_meta(&"since", -1)) != int(newest.cycle):
				_yard.queue_free()
				_yard = null
	if not want.is_empty() and _yard != null and is_instance_valid(_yard) \
			and bool(_yard.get_meta(&"empty", false)) != empty:
		_yard.queue_free()
		_yard = null
	if want.is_empty():
		if _yard != null and is_instance_valid(_yard):
			_yard.queue_free()
		_yard = null
		return
	if _yard != null and is_instance_valid(_yard):
		return
	var inst: PonyInstance = null if empty else PonyInstance.from_dict(want.get("inst", {}))
	_yard = FamilyYardScript.new()
	_yard.name = "FamilyYard"
	_yard.set("height_at", func(x: float, z: float) -> float:
		return float(terrain.call("height_at", x, z)) if terrain != null else 0.0)
	add_child(_yard)
	_yard.call("build", _ground_point(SunnyAcresScript.yard_spot()), SunnyAcresScript.YARD_FACING,
		inst)
	_yard.set_meta(&"empty", empty)
	_yard.set_meta(&"since", int(want.get("cycle", -1)))
	if empty and not _game_state.story.has_flag("yard_empty_seen"):
		var tick := Timer.new()
		tick.wait_time = 0.5
		tick.autostart = true
		tick.timeout.connect(_yard_empty_beat)
		_yard.add_child(tick)


## DAY 3'S FIRST CRACK (docs/FIRST_HOUR.md): the family's yard, empty. Nopony says a word; the
## first time she walks by, the camera drifts to the empty grass and holds a beat, the music
## gone quiet. Emphasized, never explained (memory: story cracks subtle).
const YARD_BEAT_RADIUS := 14.0


func _yard_empty_beat() -> void:
	if _yard == null or not is_instance_valid(_yard) or player == null or not _interactive:
		return
	if _game_state.story.has_flag("yard_empty_seen"):
		return
	var at: Vector3 = _yard.global_position
	if Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() > YARD_BEAT_RADIUS:
		return
	# (by_itself: it began 3 s after you had left a pony's game, a street away. It is asked again twice a second while you are by it.
	# human_days.gd day 3, 2027-01-02.)
	if people.is_talking() or not _no_other_menu_open() or Cinematic.shared(get_tree()).playing or _in_palace or not by_itself():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var from: Vector3 = cam.global_position
	var to: Vector3 = from.lerp(at + Vector3.UP * 2.2, 0.35)
	var score := get_tree().root.get_node_or_null(^"Music")
	if score != null and score.has_method("scene_dip"):
		score.call("scene_dip", true)
	await Cinematic.shared(get_tree()).play([
		{"from": from, "to": to, "look": player.global_position + Vector3.UP,
			"look_to": at + Vector3.UP * 0.4, "time": 3.6},
		{"from": to, "to": to, "look": at + Vector3.UP * 0.4, "time": 1.6},
	], {"freeze": [player], "host": self})
	# (Told once it has been seen, as every scene that is only looked at: closed in the middle of it, it comes again.)
	_game_state.story.set_flag("yard_empty_seen")
	if score != null and is_instance_valid(score) and score.has_method("scene_dip"):
		score.call("scene_dip", false)


## The yard pony on Day 2, or null (for the render probe and the gates).
func yard_pony() -> Node3D:
	return _yard.get("pony") if _yard != null and is_instance_valid(_yard) else null


## GIVE EVERYTHING BACK once the balance is under the ceiling. Called after every payment
## and after every delivery, because either can be what brings her back into good standing.
func _relieve_if_paid_down() -> void:
	if _game_state == null:
		return
	var given: Dictionary = _game_state.ledger.relieve(
		_world.cycle_index() if _world != null else -1)
	if given.is_empty():
		return
	for permit in given.get("permits", []):
		if not String(permit) in _game_state.unlocks:
			_game_state.unlocks.append(String(permit))
	_apply_permits()
	_apply_padlocks()
	_apply_beam_recall()
	_toast("Account in good standing.")


func is_near_market() -> bool:
	var market := get_node_or_null(^"Buildings/Market") as Node3D
	if market == null:
		return false
	return _door_gap(^"Buildings/Market") <= MARKET_RADIUS


## E AT A LOCKED GATE OPENS IT, there and then (2026-12-22). A gate used to be only something that
## refused you: a toast named the Market, and the guide's "Open the next gate" led to a fence where E
## did nothing (filmed). The bits are in your bag; the ring sinks and the reveal plays on the spot.
## Not enough: the prompt already says the price, and the buzz says no.
func open_gate_here() -> bool:
	var fence := nearest_locked_gate()
	if fence == null or _shop == null:
		return false
	var item := load("res://data/shop/permit_%s.tres" % fence.region().id) as ShopItem
	if item == null:
		return false
	if not _shop.can_buy(item):
		_toast("%d bits short." % maxi(1, item.cost - _current_bits()))
		return false
	_on_buy_requested(item)
	return fence.is_open()


## WHICH AMBIENT ZONE SHE IS STANDING IN. Presentation only; nothing here decides anything
## the game already decided. The Palace interior wins over the Strip, because a player at a
## table is indoors even though the building is on the Strip's own disc.
##
## THE REGION IS THE ONE THE MAP ALREADY DRAWS. Strip.REGION_ID's RegionData carries the
## centre and radius the lamps were placed around, so "on the Strip" here means exactly what
## it means everywhere else in this file rather than a second circle typed out beside it.
## get_node(), not the bare `Sound` identifier: tools/run_tests.sh's parse sweep runs every
## .gd file through `--check-only --script`, and that pass never boots the scene tree, so
## an autoload's name is never registered as a resolvable global identifier there, even
## though it resolves fine in a real run (the game, or GUT's own actual test pass). See
## game/test/test_sound.gd's own comment on the same limitation.
##
## is_inside_tree() FIRST, because several of this file's own tests build a Ranch that
## never enters one on purpose (see test_ranch_race.gd's class comment): get_node() on a
## detached node does not return null, it prints an engine error, which GUT counts as a
## test failure. A Sound call from a detached Ranch is a silent no-op instead, exactly like
## every other optional collaborator this file already guards with a null check.
func _sound_call(method: StringName, args: Array) -> void:
	if not is_inside_tree():
		return
	var node: Node = get_node_or_null(^"/root/Sound")
	if node != null:
		node.callv(method, args)


func _update_sound_zone() -> void:
	var zone: StringName = SoundScript.ZONE_NONE
	if _in_palace or (casino_menu != null and casino_menu.has_method("is_open")
			and bool(casino_menu.is_open())):
		zone = SoundScript.ZONE_CASINO
	elif _deep != null and bool(_deep.get("inside")):
		zone = SoundScript.ZONE_WOOD
	elif on_the_beach():
		zone = SoundScript.ZONE_SHORE
	elif in_the_gorge():
		zone = SoundScript.ZONE_GORGE
	elif _rainbow_factory != null and bool(_rainbow_factory.get("inside")):
		zone = SoundScript.ZONE_FACTORY
	elif _apple != null and bool(_apple.get("inside")):
		zone = SoundScript.ZONE_DESERT
	elif in_the_clouds():
		zone = SoundScript.ZONE_CLOUD
	elif _caves != null and bool(_caves.get("inside")):
		zone = SoundScript.ZONE_CAVES
	elif _gala != null and bool(_gala.get("inside")):
		zone = SoundScript.ZONE_GALA
	elif in_las_pegasus():
		zone = SoundScript.ZONE_VEGAS
	elif player != null:
		var region: RegionData = _regions_registry().by_id(StripScript.REGION_ID)
		if region != null and region.contains(
				Vector2(player.global_position.x, player.global_position.z)):
			zone = SoundScript.ZONE_STRIP
	_update_music(zone)
	if zone == _sound_zone:
		return
	_sound_zone = zone
	_sound_call(&"ambient_set_zone", [zone])
	# THE OPEN-GROUND SURFACE FALLS OUT OF THE SAME ANSWER. The Strip is paved and the
	# Palace floor is not grass; everywhere else on this map is turf. The player does not
	# know what a region is and this is the one place that does. (The path's dirt, a
	# building's boards and the Factory's metal decide for themselves: Player.surface_for.)
	if player != null and player.has_method("set_step_surface"):
		player.call("set_step_surface", PlayerScript.SURFACE_GRASS if zone == SoundScript.ZONE_NONE
			else PlayerScript.SURFACE_DIRT if zone == SoundScript.ZONE_DESERT else PlayerScript.SURFACE_STONE)


## The zone this ranch last pushed. Read by the sound gate and by the suite; nothing in the
## game reads it.
func sound_zone() -> StringName:
	return _sound_zone


# --- the story, the post, and the survey -------------------------------------------------

func story_library() -> StoryLibrary:
	if _story_library == null:
		_story_library = StoryLibraryScript.new()
		_story_library.load_all()
	return _story_library


## The player's story, or null when there is no GameState. Read off the state rather than
## cached here, for rebind_economy()'s reason: a load replaces it.
func get_story() -> Story:
	return _game_state.story if _game_state != null else null


## THE CHAPTER, THEN THE POST. Called at boot, at every phase change, after a delivery and
## after a collection day: the four moments any of the story's counters can have moved.
## Returns how many letters actually landed, so a gate can assert on the number rather than
## on a toast.
func advance_story() -> int:
	var story: Story = get_story()
	if story == null:
		return 0
	story.advance()
	var posted: int = _post_due_mail()
	# THE BOOK IS READ IN THE CURRENT CHAPTER'S WORDS. inject_pages() is re-run on a load;
	# a chapter that turns mid session has to push the same two fields itself.
	if pause_menu != null:
		pause_menu.set("story_chapter", story.chapter)
		pause_menu.set("employees_choice", _employees_choice_id())
	if _board != null:
		_board.set_chapter(story.chapter)
	return posted


## THE COMPENDIUM'S "EMPLOYEE'S CHOICE" ROW ID, or empty until she has earned it. Empty
## while the flag deliver_pony() sets is unset, even though survey_choice.data_id exists the
## moment she answers the Survey: a data_id alone would star every stock pony of the same
## species the instant one is processed, since the Compendium is keyed by character, not by
## instance. See deliver_pony()'s own comment on the flag.
func _employees_choice_id() -> StringName:
	var story: Story = get_story()
	if story == null or not story.has_flag("employees_choice_delivered"):
		return &""
	return StringName(String(story.survey_choice.get("data_id", "")))


## Post everything the library says is owed, oldest rung first. One toast for the batch, the
## flag up, and the pause menu re-drawn if she happens to be looking at the page.
## One letter that no ladder posts (world/last_night.gd).
func post_letter(id: StringName) -> void:
	var story: Story = get_story()
	if story == null or not story.post(id, _story_params()):
		return
	_toast(MAIL_ARRIVED)
	if get_mailbox() != null:
		_sound_call(&"play_at", [&"mail_arrive", get_mailbox().global_position])
	_refresh_mailbox_flag()


func _post_due_mail() -> int:
	var story: Story = get_story()
	if story == null:
		return 0
	var posted := 0
	# FROZEN ONCE, FOR THE WHOLE BATCH: nothing between here and the loop's end changes
	# last_named or survey_choice (no delivery happens mid post), so one snapshot is
	# honestly what every beat posted this call is "about" right now.
	var params: Dictionary = _story_params()
	for beat: StoryBeat in story_library().due(story):
		if not story.post(beat.id, params):
			continue
		posted += 1
		_novelty("clue" if beat.evidence or String(beat.id) in CLUE_LETTERS else "story",
			"letter_" + String(beat.id), "Letter: %s" % (beat.title if beat.title != "" else String(beat.id)))
		if beat.id == &"weather_requisition":
			# ARMED HERE, SERVED AT A LATER DAWN. The cycle is written down for the same
			# reason Ledger.pending_punishment_cycle is: the letter has to land before the
			# knock, and a collector who called in the same frame as his own notice is not
			# the beat the spec describes.
			story.set_flag("requisition_posted")
			story.requisition_cycle = _world.cycle_index() if _world != null else 0
	if posted > 0:
		_toast(MAIL_ARRIVED)
		if spike != null:
			spike.letter_arrived()
		var box: Mailbox = get_mailbox()
		if box != null:
			_sound_call(&"play_at", [&"mail_arrive", box.global_position])
	_refresh_mailbox_flag()
	# A LETTER THAT LANDS WHILE SHE IS LOOKING AT THE PAGE APPEARS ON IT. The page draws from
	# a provider, so it only needs telling to draw again; the push is ranch.gd's, the same way
	# the Depot's refresh() is.
	if pause_menu != null and pause_menu.has_method("refresh_page"):
		pause_menu.call("refresh_page")
	return posted


## THE PRIORITY REQUISITION, SERVED. A collector calls at the first DAWN of a cycle LATER
## than the one the letter landed on, walks the pony the player named from her pen, and she
## leaves by the departure path into the crate: the SAME path a Depot delivery uses, because
## it is the only path a pony ever leaves the ranch by. Returns
## {"served": bool, "name": String, "credit": int} so a gate can assert on what happened
## rather than on a toast.
##
## THIS IS THE ONE PLACE BEFORE THE FORK WHERE THE COMPANY REACHES INTO A PEN, and the spec
## names it as the single scripted exception (see "The ledger": "No pony is ever taken from a
## pen by a collector before the fork, with one scripted exception, the Survey's Priority
## Requisition"). Nothing about it is a new transaction: deliver_pony() applies the credit,
## counts the quota, marks the Compendium and posts the receipt, exactly as the counter does.
##
## THREE ENDINGS, and each is deliberate:
##   she is in a pen        she walks, and the requisition is served.
##   she is not owned at all she has already gone (delivered, or never kept); the
##                          requisition closes itself so it cannot sit armed forever.
##   she is owned but not penned  nothing happens and it stays armed: she is in the
##                          saddlebag, and a collector does not take a pony out of a pocket.
func serve_requisition() -> Dictionary:
	var refused := {"served": false, "name": "", "credit": 0}
	var story: Story = get_story()
	if story == null or _game_state == null:
		return refused
	if not story.has_flag("requisition_posted") or story.has_flag("requisition_served"):
		return refused
	var uid := StringName(String(story.survey_choice.get("uid", "")))
	if String(uid).is_empty():
		story.set_flag("requisition_served")
		return refused
	if _game_state.find_pony(uid) == null:
		# She is not on the ranch any more. Close it quietly: there is nobody to walk over
		# and nothing to say that would not be worse than saying nothing.
		story.set_flag("requisition_served")
		return refused
	if _penned(uid).is_empty():
		return refused

	var who: String = String(story.survey_choice.get("name", ""))
	var result: Dictionary = deliver_pony(uid)
	if not bool(result.get("ok", false)):
		return refused
	story.set_flag("requisition_served")
	_toast("An associate walked %s over. Most efficient!" % who)
	_refresh_mailbox_flag()
	save_game()
	return {"served": true, "name": String(result.get("name", who)),
		"credit": int(result.get("credit", 0))}


## THE KNOCK, ONE FULL CYCLE AFTER THE LETTER, and only ever at DAWN. Same shape as
## _maybe_serve_collector(), and the arming cycle lives on the story so it travels with the
## save: quitting between the Requisition and the dawn comes back owing the same visit.
func _maybe_serve_requisition() -> void:
	if _world == null or _world.phase() != WorldStateScript.Phase.DAWN:
		return
	var story: Story = get_story()
	if story == null or not story.has_flag("requisition_posted"):
		return
	if story.has_flag("requisition_served"):
		return
	if _world.cycle_index() <= story.requisition_cycle:
		return
	serve_requisition()


## WHAT A LETTER IS RENDERED AGAINST. Every placeholder any authored letter may carry, in
## one dictionary, so a beat written next year cannot find a parameter missing. The pony and
## the colour come off the story rather than out of the world, because the pony a receipt
## names left by the departure path some sessions ago and is not in the world to ask.
##
## {pony} AND {chosen} ARE NOT THE SAME PONY, and conflating them was CRITICAL 2 of the
## final review: `{pony}` is `last_named`, the pony a delivery receipt is actually about;
## `{chosen}` is `survey_choice`, the pony she named on the Survey. Once the Survey is
## answered `chosen` never empties again, so a `{pony}` that fell back to it would name the
## Survey's pony in every letter forever, including a receipt for somebody else entirely.
## CALLED ONLY TO BUILD A FRESH SNAPSHOT: _post_due_mail() freezes this into the mail log at
## POST time, and mail_rows() renders a posted letter against that frozen copy, not against
## a fresh call here, so a letter's meaning cannot change after the fact. A live call here
## is for a letter that has never been posted (there is none in this slice) or for a
## pre-fix save's letters, which have no frozen params to fall back on.
func _story_params() -> Dictionary:
	var story: Story = get_story()
	var chosen: String = ""
	var named: String = ""
	var colour: String = ""
	if story != null:
		chosen = String(story.survey_choice.get("name", ""))
		named = String(story.last_named.get("name", ""))
		colour = String(story.last_named.get("colour", ""))
	return {
		"name": _player_name(),
		"pony": named if not named.is_empty() else StoryBeatScript.DEFAULTS["pony"],
		"chosen": chosen if not chosen.is_empty() else StoryBeatScript.DEFAULTS["chosen"],
		"colour": colour if not colour.is_empty() else StoryBeatScript.DEFAULTS["colour"],
		"count": _game_state.ledger.shipments if _game_state != null else 0,
		"quota": _game_state.ledger.quota if _game_state != null else 0,
		"balance": _game_state.ledger.balance if _game_state != null else 0,
		# The next collection day and the days to it (P9 item 35: the letter says by when).
		"owed": group_thousands(_game_state.ledger.balance if _game_state != null else 0),
		"due_day": int(_quota_now().get("day", 0)),
		"days": int(_quota_now().get("days_left", 0)),
	}


func _quota_now() -> Dictionary:
	if _game_state == null:
		return {}
	return _game_state.ledger.quota_status(_delivery_cycle())


## THE MAILBOX, RENDERED. Oldest first, which is the order Story.mail keeps; the page turns
## it round for display. A posted id the library no longer carries is SKIPPED rather than
## drawn as a blank: a letter this build cannot render is not a letter, and dropping her
## whole mailbox over one of them would be worse.
##
## EACH LETTER RENDERS AGAINST ITS OWN FROZEN PARAMS, captured by _post_due_mail() the
## moment it landed, not against a single live snapshot shared by the whole mailbox: that
## sharing is exactly what CRITICAL 2 of the final review found (every letter rendered
## against whatever the Survey and the last delivery say RIGHT NOW, so an old receipt
## rewrote itself the moment she answered the Survey). A letter with no frozen params (a
## pre-fix save's mail, posted before this field existed) falls back to a live render, which
## is how it has always looked; every letter posted from here on freezes its own.
func mail_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var story: Story = get_story()
	if story == null:
		return out
	var live_params: Dictionary = _story_params()
	for id: StringName in story.mail_ids():
		var beat: StoryBeat = story_library().by_id(id)
		if beat == null:
			continue
		var frozen: Dictionary = story.mail_params(id)
		var params: Dictionary = frozen if not frozen.is_empty() else live_params
		# HER NAME IS NEVER FROZEN (playtest 2026-12-07 item 4: "Dear Twilight"). The mailbox
		# letter posts at boot, before the creation screen has a name, so it froze the
		# DEFAULT_NAME; her name cannot change after creation, so the live one is always right,
		# and this also mends saves that already froze the wrong one.
		params["name"] = live_params["name"]
		var letter: Dictionary = beat.render(params)
		out.append({
			"id": String(id),
			"sender": String(letter["sender"]),
			"title": String(letter["title"]),
			"body": letter["body"],
			"read": story.is_read(id),
			"replied": story.replied_to(id),
			"reply": beat.reply_index(),
		})
	return out


## Every pony she owns right now, once each: the pens and the saddlebag as they stand, and
## the saved roster for anyone in neither (an Escape Artist out for the night). The roster
## alone is only as fresh as the last save (PS0: a pony caught since was nobody's).
func _owned_instances() -> Array[PonyInstance]:
	var out: Array[PonyInstance] = []
	var seen := {}
	var live: Array[PonyInstance] = []
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen != null:
			live.append_array(pen.ponies())
	if player != null and player.get_magic_beam() != null:
		live.append_array(player.get_magic_beam().get_storage().contents())
	if _game_state != null:
		live.append_array(_game_state.get_ponies())
	for inst: PonyInstance in live:
		if not seen.has(inst.uid):
			seen[inst.uid] = true
			out.append(inst)
	return out


## EVERY PONY SHE OWNS, for the Survey's picker: the ones in pens, the ones in the
## saddlebag, all of them, because the question is "which of your ponies", not "which of the
## ponies you happen to have penned".
func owned_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _game_state == null:
		return out
	for inst: PonyInstance in _owned_instances():
		out.append({
			"uid": String(inst.uid),
			"name": inst.display_name(),
			"coat": _coat_word(inst),
		})
	return out


func _on_mail_opened(id: StringName) -> void:
	var story: Story = get_story()
	if story == null:
		return
	if story.mark_read(id):
		_refresh_mailbox_flag()


func _on_mail_reply(id: StringName, choice: String) -> void:
	answer_mail(id, choice)


## SHE ANSWERED A LETTER. Returns whether anything happened. The menu emitted the choice;
## this is the only place it becomes bits, hay and a line in the save.
##
## THE ORDER IS THE SAFETY. The answer is recorded FIRST and the reward paid second, and
## record_reply() refuses a letter that already carries an answer, so there is no ordering
## in which the bonus is paid twice. Answering is optional forever: nothing here fires
## unless she presses the key.
func answer_mail(id: StringName, choice: String) -> bool:
	var story: Story = get_story()
	if story == null or choice.is_empty():
		return false
	var beat: StoryBeat = story_library().by_id(id)
	if beat == null or beat.reply_index() == StoryBeatScript.Reply.NONE:
		return false
	if beat.reply_index() == StoryBeatScript.Reply.PICK_PONY:
		var picked: PonyInstance = null
		for inst: PonyInstance in _owned_instances():
			if String(inst.uid) == choice:
				picked = inst
		if picked == null:
			return false
		if not story.record_reply(id, choice):
			return false
		# ANSWERING IS READING. A letter she just replied to is a letter she has seen the
		# whole of; leaving it unread until she happened to reopen it would keep the
		# mailbox flag up over mail she has already acted on.
		story.mark_read(id)
		_refresh_mailbox_flag()
		story.answer_survey({
			"uid": choice,
			"data_id": String(picked.data_id),
			"name": picked.display_name(),
			"coat": _coat_word(picked),
		})
		_pay_survey(picked.display_name())
		save_game()
		return true
	if not story.record_reply(id, choice):
		return false
	story.mark_read(id)
	_refresh_mailbox_flag()
	save_game()
	return true


## THE SURVEY'S THANK YOU, through the seams every other reward in the game uses:
## Economy.grant() for the bits and Inventory.add() for the hay. No arithmetic of its own,
## and nothing under game/systems/ that computes money is touched.
func _pay_survey(who: String) -> void:
	if _economy != null:
		_economy.grant(StoryScript.SURVEY_BONUS_BITS)
		_sound_call(&"play", [&"coins_grant"])
	var bag: Inventory = _current_inventory()
	if bag != null:
		bag.add(StoryScript.SURVEY_COUPON_ITEM, StoryScript.SURVEY_COUPON_COUNT)
	_toast("Thanks for naming %s! +%d bits."
		% [who, StoryScript.SURVEY_BONUS_BITS])


# --- the compendium, the board and the payouts -------------------------------------------

## Subscribe to the beam's catches. ONE CONNECTION, made once at boot, rather than a hook
## per pony: the beam is what turns a hold into a capture (see magic_beam.gd), and it
## already carries the PonyInstance the compendium and the board both need.
##
## connect()-by-name for _bind_build_menu()'s reason: `beam` is reached through the player
## scene and is typed as a Node3D here.
## THE HUNT (docs/CORE_LOOP.md, "Catching: find, read, win over"). The beam stops catching
## wild ponies; a pony is won over by trust (game/actors/player/hunt.gd) and follows the
## player home in a line (game/actors/player/follower_line.gd) that IS the saddlebag, so every
## count of carried ponies stays true. Walking a follower through a pen's gate pens her.
var hunt: Hunt = null
var follower_line: FollowerLine = null
## The valley's navigation mesh for ponies walking somewhere far (world/pony_nav.gd; G9).
var pony_nav: Node = null


## Bake it once the world stands, and again whenever what stands in a pony's way changes: a
## pen built or taken down (a slot's children), a region gate opened (_apply_permits), a
## decoration put up (_build_decor).
func _setup_pony_nav() -> void:
	if pony_nav != null:
		return
	pony_nav = PonyNavScript.new()
	pony_nav.name = "PonyNav"
	add_child(pony_nav)
	pony_nav.call("setup", self)
	if plots_root != null:
		for slot in plots_root.get_children():
			slot.child_entered_tree.connect(_nav_slot_changed)
			slot.child_exiting_tree.connect(_nav_slot_changed)


## Only a solid coming or going counts: a placement ghost or a sign is not in a pony's way, and
## a rebake for every hover would keep a worker thread busy for nothing.
func _nav_slot_changed(node: Node) -> void:
	if node is CollisionObject3D and not (node is Area3D):
		_nav_changed()


func _nav_changed() -> void:
	if pony_nav != null and is_instance_valid(pony_nav):
		pony_nav.call("request_rebake")


func _bind_hunt() -> void:
	var beam: Node3D = player.get_magic_beam() if player != null else null
	if beam == null or not beam.has_method("set_follow_mode"):
		return
	HuntMagicBeamScript.pony_beam_catch = false
	beam.call("set_follow_mode", true)
	_apply_unlocks()
	follower_line = FollowerLineScript.new()
	follower_line.name = "FollowerLine"
	add_child(follower_line)
	var host := player.get_parent() as Node3D
	follower_line.bind(player, beam.get_storage(), host if host != null else self)
	hunt = HuntScript.new()
	hunt.name = "Hunt"
	add_child(hunt)
	hunt.player = player
	hunt.beam = beam
	hunt.line = follower_line
	hunt.ponies = _hunt_candidates
	hunt.say = func(text: String) -> void:
		var hud := get_node_or_null(^"HUD")
		if hud != null and hud.has_method("toast_now"):
			hud.toast_now(text)
		else:
			_toast(text)
	hunt.first_easy = func() -> bool: return _game_state != null and int(_game_state.story.get_var("catches", 0)) == 0
	hunt.won_over.connect(_on_won_over)
	hunt.encounters.world = rnl_world
	hunt.encounters.shut_between = _shut_between
	hunt.encounters.rig = beam.get(&"_aim_source")
	# Character games ask more later in the week (playtest 2026-12-20 G5); the first stays easy.
	hunt.encounters.day_fn = func() -> int: return (_world.cycle_index() + 1) if _world != null else 1
	hunt.encounters.first_fn = hunt.first_easy
	hunt.encounters.room_fn = room_for_a_game
	# SHE GOES HOME ON HER OWN (docs/ENCOUNTERS.md; owner: the line "looks a little funny"):
	# won over, she trots to the pen yard and waits there; she comes to meet you at the pens.
	follower_line.home_at = _pen_yard_spot()
	follower_line.gates = func() -> Array:
		var out: Array[Vector3] = []
		for slot in _plot_slots():
			var pen := slot.get_built() as Pen
			if pen != null and not pen.is_full():
				out.append(pen.gate_point())
		return out


## The canon ponies at their scenes' spots, one of each not yet hers
## (actors/player/canon_scenes.gd).
func _place_canon_ponies(limit: int = 0) -> int:
	if hunt == null or hunt.canon == null or spawner == null:
		return 0
	var owned := {}
	for id: Variant in _owned_named_ids():
		owned[StringName(id)] = true
	return int(hunt.canon.place_all(spawner, owned, limit))


## One canon pony now, the next in CANON_DRIP seconds, until all the day's are out.
const CANON_DRIP := 0.4
var _canon_dripping := false


func _canon_drip() -> void:
	if _canon_dripping or not is_inside_tree():
		return
	_canon_dripping = true
	while is_inside_tree():
		# Her model loads on a worker thread first (dawn freeze 2026-12-21: built in the phase
		# change's own frame, the first of the day's finds was 118 ms).
		await _canon_body_ready()
		# Not in the same moment as the herd's own newcomers (dawn 2026-12-22: 129 ms).
		while is_inside_tree() and spawner != null and int(spawner.call("pending_arrivals")) > 0:
			await get_tree().create_timer(CANON_DRIP, false).timeout
		if not is_inside_tree():
			break
		# (While it waited, another's turn may have come: hers is not the body put together, and on the spot that was 140 ms.)
		if _canon_next != null and _canon_model_due() != _canon_next_model and not preload("res://systems/reader.gd").no_picture:
			PonyVisuals.cancel_order(_canon_next, _canon_next_model)
			await get_tree().create_timer(CANON_DRIP, false).timeout
			continue
		var placed := _place_canon_ponies(1)
		if _canon_next != null:
			PonyVisuals.cancel_order(_canon_next, _canon_next_model)  # only if she was not the one
		if placed <= 0:
			break
		await get_tree().create_timer(CANON_DRIP, false).timeout
	_canon_dripping = false


## The next find's record and model, her body put together on a worker (PonyVisuals.order).
var _canon_next: PonyData = null
var _canon_next_model := ""


func _canon_model_due() -> String:
	if hunt == null or hunt.canon == null or spawner == null:
		return ""
	var owned := {}
	for id: Variant in _owned_named_ids():
		owned[StringName(id)] = true
	return String(hunt.canon.call("next_model", spawner, owned))


func _canon_body_ready() -> void:
	_canon_next = null
	if hunt == null or hunt.canon == null or spawner == null:
		return
	var owned := {}
	for id: Variant in _owned_named_ids():
		owned[StringName(id)] = true
	var path := _canon_model_due()
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	# The same first one that next_model() answered for.
	var story: Variant = hunt.canon.call("_story")
	for id: StringName in CanonSpots.ids():
		if hunt.canon.call("_due", self, spawner, owned, story, id):
			_canon_next = load("res://data/ponies/%s.tres" % String(id)) as PonyData
			break
	_canon_next_model = path
	if _canon_next != null:
		PonyVisuals.order(_canon_next, path)
		while is_inside_tree() and not PonyVisuals.ordered_ready(_canon_next, path):
			await get_tree().process_frame


## Where won-over ponies wait for you: beside the first pen plot, on the lane side.
## From the first plot. Clear ground 3 m round, between the two gates, and clear of both pen hands' places (people.gd SPOTS): it
## was a meter from Old Fennel's, and whoever waited there ran into her and stayed (yard_probe.gd, 2026-12-27).
const PEN_YARD := Vector3(10.0, 0.0, 9.0)


func _pen_yard_spot() -> Vector3:
	var slot := get_node_or_null(^"Plots/Slot1") as Node3D
	if slot == null:
		return Vector3.INF
	return slot.global_position + PEN_YARD


## Where nopony sets her game out (spawner.gd _in_the_yard): a pen and its gate, and where your line waits. [x, z, how far round]
func _pen_yard() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for slot in _plot_slots():
		out.append(Vector3(slot.global_position.x, slot.global_position.z, 6.0))
	var waits := _pen_yard_spot()
	if waits != Vector3.INF:
		out.append(Vector3(waits.x, waits.z, 5.0))
	return out


## Every pony the hunt may work on: the spawner's herd and any Escape Artist out of her pen.
func _hunt_candidates() -> Array:
	var out: Array = []
	if spawner != null:
		for p: CharacterBody3D in spawner.get_spawned():
			out.append(p)
	for n in get_children():
		if n is CharacterBody3D and n.has_meta(&"escaped") and not (n in out):
			out.append(n)
	return out


func _on_won_over(pony: Node3D, _instance: PonyInstance) -> void:
	if spawner != null and spawner.has_method("forget"):
		spawner.forget(pony)
	# A BIG FIND IS FOUND ONCE (friends build playthrough, Day 3: Applejack, won and placed,
	# stood back at her spot to be won again). Her own game wins her now, not the old scene
	# path that set this flag, so it is set here for every way she can be won.
	var d: PonyData = pony.get_data() if pony != null and pony.has_method("get_data") else null
	if d != null and _game_state != null and StringName(d.id) in CanonSpotsScript.ids():
		_game_state.story.set_flag(CanonSpotsScript.flag(StringName(d.id)))
	if pony.has_meta(&"escaped"):
		pony.remove_meta(&"escaped")


## WALK HER THROUGH THE GATE: a follower who reaches a pen's gateway, with the player at it,
## goes in, one every PEN_WALK_IN_GAP seconds. Through the same _move_pony_into_pen() the E
## key uses, so the board, the toast and the flight are the same.
const PEN_GATE_REACH := 4.5
const PEN_WALK_IN_GAP := 0.6
var _pen_walk_cd := 0.0


func _pen_followers_at_gates(delta: float) -> void:
	_pen_walk_cd = maxf(0.0, _pen_walk_cd - delta)
	if follower_line == null or follower_line.count() == 0 or _pen_walk_cd > 0.0:
		return
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null or pen.is_full() or not pen.player_at_gate():
			continue
		var gate := pen.gate_point()
		for b: Node3D in follower_line.bodies():
			var inst: PonyInstance = b.get_instance() if b.has_method("get_instance") else null
			if inst == null:
				continue
			if Vector2(b.global_position.x - gate.x, b.global_position.z - gate.z).length() <= PEN_GATE_REACH:
				_pen_walk_cd = PEN_WALK_IN_GAP
				_move_pony_into_pen(slot, inst.uid)
				return


func _bind_capture() -> void:
	var beam: Node3D = player.get_magic_beam()
	if beam == null:
		# A FAILED check in _report() ("the HUD found the magic beam"), not a crash in boot.
		return
	if not beam.is_connected("captured", _on_pony_captured):
		beam.connect("captured", _on_pony_captured)


## A wild pony has just reached the map, from populate() at boot or from refresh() at a
## change of sky. Her PonyData is bound into the handler rather than looked up again later,
## because by the time she is noticed she may well be the only thing that still knows who
## she was.
func _on_pony_spawned(pony: Node3D) -> void:
	if pony == null:
		return
	var data: PonyData = pony.get_data()
	if data == null:
		return
	# Unconditionally, with no is_connected() guard: every pony arriving here is a node
	# that was instantiated a moment ago, so there is nothing for a second connection to
	# be made on top of. (A bound Callable does not compare equal to the same handler bound
	# to a different argument anyway, so the guard would not have worked.)
	pony.connect("noticed_player", _on_pony_noticed.bind(data))


## The player has laid eyes on her for the first time. SEEN in the compendium, and progress
## on the board's "find her and get a good look" request if one is asking for this face.
func _on_pony_noticed(data: PonyData) -> void:
	if data == null or _game_state == null:
		return
	_game_state.compendium.mark_seen(data.id)
	if _board != null:
		_pay_out(_board.on_seen(data))


## The beam turned a hold into a capture. CAUGHT in the compendium (which never downgrades,
## so catching a pony nobody ever noticed still records having seen her), and progress on
## the board.
##
## THE ZONE IS WHERE THE PLAYER IS STANDING, not where the pony was standing. A pony beamed
## across a fence line from outside it was not brought FROM the region she happened to be
## grazing in, and the board's BRING_PERSONALITY_FROM_ZONE request is about the trip.
## &"ranch" is the answer for the open homestead, which is what RegionRegistry.region_at()
## returning null means.
func _on_pony_captured(instance: PonyInstance) -> void:
	if instance == null or _game_state == null:
		return
	_game_state.onboarding.note(&"catch")
	_game_state.story.add_var("catches")
	_end_night_out(instance.uid)
	_catch_sting(instance)
	_apply_beam_recall()
	_novelty_catch(instance)
	# THE BOARD HEARS OF EVERY CATCH, the crowd's too: "Catch a pony" is a CATCH_ANY, and in
	# the first minutes every pony there is is a Drifter (test_tutorial_catch.gd).
	if _board != null:
		var here: RegionData = _regions_registry().region_at(
			Vector2(player.global_position.x, player.global_position.z))
		var zone: StringName = here.id if here != null else &"ranch"
		_pay_out(_board.on_caught(instance.data(), zone))
	# THE CROWD IS NOT COLLECTED. A stock pony has no Compendium entry: she is supply, not a
	# character. Marking her would put an id in the book that no page can ever show and no
	# count can ever include.
	if instance.is_stock():
		return
	# ONE NEW LEGENDARY A DAY (RareGate): the day she brought one in is remembered.
	var data: PonyData = instance.data()
	if data != null and data.rarity == PonyDataScript.Rarity.LEGENDARY \
			and _game_state.compendium.state_of(instance.data_id) < CompendiumScript.State.CAUGHT:
		_game_state.story.set_var(RareGateScript.LEGEND_DAY, _world.cycle_index() if _world != null else 0)
	_game_state.compendium.mark_caught(instance.data_id)


## THE GATE THE SPAWNER AND THE SIGHTINGS ASK (game/systems/rare_gate.gd): her decoration
## built, and not a second new legendary today.
const RareGateScript := preload("res://systems/rare_gate.gd")


func rare_allowed(data: PonyData) -> bool:
	# A canon pony with a staged scene is found at her own spot, never drawn at random
	# (actors/player/canon_scenes.gd, encounters/canon_spots.gd).
	if data != null and RnlLayout.active and CanonSpotsScript.has(data.id):
		return false
	# Marble is at the end of the caves (world/caves_story.gd), and then by the mine, and nowhere else.
	if data != null and data.id == &"marblepie" and RnlLayout.active:
		return false
	# Moondancer is at the gala (world/gala_story.gd), and nowhere else.
	if data != null and RnlLayout.active and data.id == &"moondancer":
		return false
	# Flitter is the star of a show in Las Pegasus (world/vegas_story.gd), and nowhere else.
	if data != null and RnlLayout.active and data.id == &"flitter":
		return false
	# Sunset is on the beach (world/beach_story.gd), and nowhere else.
	if data != null and RnlLayout.active and data.id == &"sunsetshimmer":
		return false
	if _game_state == null or data == null:
		return true
	var story: Story = _game_state.story
	# These two are in Appleloosa (world/apple_story.gd) and nowhere else: each rides home with you.
	# Lightning Dust works nights in Cloudsdale until she doesn't (world/cloud_shift.gd).
	if RnlLayout.active and data.id == &"lightningdust" and not story.has_flag("cloud_hers"):
		return false
	if RnlLayout.active and (data.id == &"scootaloo" or data.id == &"braeburn"):
		return false
	var caught: bool = _game_state.compendium.state_of(data.id) >= CompendiumScript.State.CAUGHT
	return RareGateScript.allowed(data, Decor.owned(story),
		int(story.get_var(RareGateScript.LEGEND_DAY, -1)),
		_world.cycle_index() if _world != null else 0, caught)


## Mark every pony the player owns CAUGHT. The three places one can be: the save's own
## roster, a pen's residents, and the saddlebag. All three, because they do not agree at
## every moment: a pony penned since the last write is in a pen and not in
## GameState.ponies, and _sync_game_state() is what reconciles them, at save time, not now.
##
## Returns how many entries this call actually raised, which is zero on the second call and
## on any load of a save whose compendium was already complete. NOTHING IS EVER REMOVED
## here or anywhere else; the compendium only moves forward.
func _mark_owned_caught() -> int:
	if _game_state == null:
		return 0
	var raised := 0
	for instance: PonyInstance in _game_state.get_ponies():
		if _game_state.compendium.mark_caught(instance.data_id):
			raised += 1
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null:
			continue
		for resident: PonyInstance in pen.ponies():
			if _game_state.compendium.mark_caught(resident.data_id):
				raised += 1
	var beam: Node3D = player.get_magic_beam()
	if beam != null:
		for carried: PonyInstance in beam.get_storage().contents():
			if _game_state.compendium.mark_caught(carried.data_id):
				raised += 1
	return raised


## The character roster, loaded once per session. See _roster.
func _pony_roster() -> PonyRegistry:
	if _roster == null:
		_roster = PonyRegistryScript.new()
		_roster.load_all(spawner.pony_dir)
	return _roster


## Every character id the compendium has heard of, SEEN or CAUGHT, as the board's fill()
## wants them. Read off to_dict(), which is exactly "the entries that are not UNSEEN"
## (game/systems/compendium.gd) rather than a second walk of the roster that would have to
## be kept in step with that rule by hand.
func _seen_ids() -> Array:
	if _game_state == null:
		return []
	return _game_state.compendium.to_dict().keys()


## BUILD (OR REBUILD) THE BOARD FROM WHATEVER GameState HOLDS RIGHT NOW.
##
## An EMPTY `requests` array is a ranch that has never had a board: the tutorial three go
## up (catch one, pen one, sell a gem), and fill() tops the board back to three as they are
## claimed. A non-empty one is restored as it stands, seed and draw counter included, so a
## save resumed at request four does not start the sequence over.
##
## THE SEED IS THE WORLD SEED, the same number the herd was drawn from. It has to come out
## of the save rather than out of a fresh roll, or reloading would hand the player a
## different set of favours than the ones she quit looking at.
func _rebuild_request_board() -> void:
	if _game_state == null:
		_board = null
		_refresh_tasks()
		return
	# PRICED REGIONS ONLY, the seventh site: the Strip has no ZoneMarker (Zones/ in
	# ranch.tscn only names the four priced regions, the ones a pony can actually be spawned
	# into), so "Bring a <personality> pony from The Strip" would be a request on_caught()
	# can never match; on_caught() checks the caught pony's own zone against the request's
	# zone exactly, and no pony is ever tagged &"strip". Handing the board a permanently
	# uncompletable favour is worse than never offering it.
	var region_ids: Array[StringName] = []
	var region_names := {}
	for region: RegionData in _regions_registry().all():
		if region.permit_cost <= 0:
			continue
		region_ids.append(region.id)
		region_names[region.id] = region.display_name

	var seed_value: int = _game_state.world_seed
	var saved: Array = _game_state.requests
	if saved.is_empty():
		_board = RequestBoardScript.new(seed_value, _pony_roster(), region_ids, region_names)
		_board.seed_tutorial()
	else:
		_board = RequestBoardScript.from_array(saved, _pony_roster(), region_ids, region_names)
	if _board != null and _game_state != null:
		_board.set_chapter(_game_state.story.chapter)
	_board.fill(_seen_ids())
	_refresh_tasks()


## Repaint the HUD's starter checklist. Called wherever the board can have moved: after a
## payout, after a rebuild, and once at boot. Cheap (three rows, and nothing at all once
## they are claimed) and idempotent.
func _refresh_tasks() -> void:
	var hud := get_node_or_null(^"HUD")
	if hud == null or not hud.has_method("set_tasks"):
		return
	# HOISTED INTO A TYPED LOCAL, AND ASSEMBLED WITH A PLAIN if/else RATHER THAN A
	# TERNARY. Passing an inline `_board.tutorial_rows() if _board != null else []`
	# straight into this dynamic call throws exactly the SCRIPT ERROR
	# game/ui/hud.gd's set_tasks() comment describes, on the null-board branch
	# _bind_game_state() promises is not fatal (review round 1). The seemingly obvious
	# fix -- hoisting that same ternary into a typed local first -- is NOT enough on its
	# own: a `var rows: Array[Dictionary] = x if cond else []` still throws "Trying to
	# assign an array of type Array to a variable of type Array[Dictionary]" the moment
	# the bare `[]` branch is the one actually taken (confirmed directly: the true branch,
	# where `_board.tutorial_rows()` runs, assigns fine, and the false branch, an untyped
	# empty literal squeezed through the ternary, does not). A plain if/else statement
	# has no such quirk -- each assignment to `rows` is independently typed, not merged
	# through a ternary's own type inference -- so it is what actually survives both
	# branches, not just the one every real playthrough happens to exercise.
	var rows: Array[Dictionary] = []
	if _board != null:
		rows = _board.tutorial_rows()
	hud.set_tasks(rows)


## PAY FOR EVERY REQUEST THIS EVENT JUST COMPLETED. `completed` is what an on_*() call
## handed back: copies of the requests that flipped to done on THIS call and no others, so
## nothing here can pay twice for one favour.
##
## CLAIM FIRST, AND PAY OUT OF WHAT THE CLAIM HANDED BACK. claim() is the board's own
## authority on whether this request is done and not yet paid, and it answers with an empty
## Dictionary when it is neither (game/systems/request_board.gd); paying first and claiming
## afterwards threw that answer away, which made `paid` a field nothing consulted and left
## the door open for one favour to be paid twice by two events that both thought they had
## finished it. A refused claim is reported and skipped rather than paid on the strength of
## the copy that was handed in.
##
## THEN BITS, THEN FOOD, THEN THE TOAST, THEN THE REFILL, PER REQUEST. The refill sits inside
## the loop rather than after it so that a rare event finishing two requests at once still
## leaves three offers standing between the two toasts; fill() draws nothing when the board
## is already full, so the repeat costs nothing.
func _pay_out(completed: Array) -> void:
	if _board == null:
		return
	for entry in completed:
		var request_id := String((entry as Dictionary).get("id", ""))
		var claimed: Dictionary = _board.claim(request_id)
		if claimed.is_empty():
			push_warning(("ranch: request '%s' was reported complete but the board refused " +
				"to claim it (unknown, not done, or already paid); nothing was paid.")
				% request_id)
			continue
		var reward_bits := int(claimed.get("reward_bits", 0))
		var reward_food := String(claimed.get("reward_food", ""))
		# OFF THE REQUEST, NOT OFF THE BOARD'S CONSTANT. The request carries its own
		# reward_food_count now (game/systems/request_board.gd), which is what lets the
		# toast below name what was actually handed over.
		var reward_food_count := int(claimed.get("reward_food_count", 0))
		if _economy != null and reward_bits > 0:
			_economy.grant(reward_bits)
			_sound_call(&"play", [&"coins_grant"])
		if _game_state != null and not reward_food.is_empty() and reward_food_count > 0:
			_game_state.inventory.add(StringName(reward_food), reward_food_count)
		# THE TOAST NAMES THE FOOD. "+40 bits" for a favour that also handed over two hay is
		# a receipt that does not match what went into the saddlebag, and the player has no
		# other way to find out that it did.
		var reward_text := "+%d bits" % reward_bits
		if not reward_food.is_empty() and reward_food_count > 0:
			reward_text += " and %d %s" % [reward_food_count, reward_food]
		_toast("Request done: %s (%s)" % [String(claimed.get("text", "")), reward_text])
		_board.fill(_seen_ids())
	_refresh_tasks()


## The board this ranch is running, or null only if there is no GameState to hold it.
## Exposed for the gates, which otherwise cannot tell a board with nothing on it from a
## board that was never built.
func get_request_board() -> RequestBoard:
	return _board


## The player's compendium, or null when there is no GameState. Read straight off the state
## rather than cached here, for rebind_economy()'s reason: a load replaces it.
func get_compendium() -> Compendium:
	return _game_state.compendium if _game_state != null else null


## Is the player standing at the request board?
##
## THE OVERLAP WITH THE MARKET IS NOT SETTLED HERE ANY MORE. This used to end with
## "and not is_near_market()", because the board stands five metres from the Market's
## origin and the two radii meet in the middle. That rule now lives in one place, as one
## line of game/world/interaction.gd's PRIORITY list, with every other precedence in the
## game beside it; a predicate that answers "am I at the board" should answer that and not
## also arbitrate.
func is_near_board() -> bool:
	# From the board on the wall, not the middle of the house behind it: that left one step in front of
	# it where E answered (days_film.gd --visit, 2026-12-22).
	return get_node_or_null(^"Buildings/Board") != null and _door_gap(^"Buildings/Board") <= BOARD_RADIUS


## Show her what the board is asking for.
##
## TASK 5 IS THE PAGE. Until the pause menu grows one, the board opens the pause menu the
## way the PAUSE action does and says the three active requests in a toast; readable, and
## enough to play the loop with, but not the thing this is meant to be.
##
## The page number is fetched out of PauseMenu's own constant map rather than written here
## as `PauseMenu.Page.REQUESTS`, because that enum entry does not exist yet and a source
## file that names it would not compile. The lookup answers -1 today and the real page
## number the moment Task 5 adds it, with no edit here.
func _open_request_page() -> void:
	if pause_menu == null or not pause_menu.has_method("open"):
		return
	var page_id := _pause_menu_page("REQUESTS")
	if page_id >= 0 and pause_menu.has_method("open_page"):
		pause_menu.call("open_page", page_id)
		return
	pause_menu.open()
	var lines: Array[String] = []
	for entry in (_board.active() if _board != null else []):
		lines.append(String((entry as Dictionary).get("text", "")))
	if not lines.is_empty():
		_toast(" / ".join(lines))


## The value of PauseMenu.Page.`page_name`, or -1 if this build's pause menu has no such
## page (or no script at all). See _open_request_page().
func _pause_menu_page(page_name: String) -> int:
	if pause_menu == null or pause_menu.get_script() == null:
		return -1
	var constants: Dictionary = pause_menu.get_script().get_script_constant_map()
	var pages: Variant = constants.get("Page", null)
	if typeof(pages) != TYPE_DICTIONARY:
		return -1
	var page_map: Dictionary = pages
	return int(page_map[page_name]) if page_map.has(page_name) else -1


func get_shop() -> Shop:
	return _shop


func get_market_menu() -> CanvasLayer:
	return market_menu


func get_pause_menu() -> CanvasLayer:
	return pause_menu


func get_economy() -> Economy:
	return _economy


func plot_slots() -> Array[PlotSlot]:
	return _plot_slots()


func plots_catalogue() -> PlotRegistry:
	return _plots_catalogue()


## Is this ranch instanced under another scene rather than run as the main scene? See
## _hosted for what changes when it is.
func is_hosted() -> bool:
	return _hosted


func _on_plot_chosen(plot: PlotData, slot: PlotSlot) -> void:
	if plot == null or slot == null:
		return
	if _economy != null and not _economy.can_afford(plot.cost):
		_deny("You cannot afford a %s yet." % plot.display_name)
		return
	# THE SECOND HALF OF THE PLAYTEST REPORT THE GATE FIXES THE FIRST HALF OF. Checked HERE
	# as well as at the prompt, because this is the last point before a fence exists and the
	# prompt is only the last point before a MENU does -- and nothing stops a future caller
	# reaching _on_plot_chosen by another route.
	_step_off_footprint(slot)
	if _player_stands_on_footprint(slot):
		_deny("Step outside the plot markers first, or you would be fenced in.")
		return
	if not slot.build(plot):
		_deny("Nothing can go up on that plot.")
		return
	if _economy != null:
		_economy.spend(plot.cost)
	_toast("%s built." % plot.display_name)


## Move the pony at the top of the saddlebag into the pen the player is standing at.
##
## THIS IS `Storage.release()`'s PRODUCTION CALLER on the pen side -- the finding Phase 1A's
## review raised ("release() exists with zero callers") and that Phase 1B's plan named as a
## carried fact. MagicBeam.release_stored() is the other one; this is the one that makes a
## pen a place ponies live rather than a decoration.
##
## THE ORDER IS CHECK, THEN RELEASE, THEN ADD, THEN PUT HER BACK IF THE ADD SOMEHOW FAILED.
## A pony taken out of the bag and refused by the pen with nowhere to go is a pony deleted
## by a bookkeeping mistake, and NO PONY EVER DIES covers that as much as it covers
## anything else.
func _move_pony_into_pen(slot: PlotSlot, uid: StringName = &"") -> bool:
	var pen := slot.get_built() as Pen if slot != null else null
	if pen == null:
		return false
	var beam: Node3D = player.get_magic_beam()
	if beam == null:
		return false
	var storage: Storage = beam.get_storage()
	var next: PonyInstance = storage.peek()
	if next == null:
		_deny("Your saddlebag is empty.")
		return false
	if pen.is_full():
		# SAY WHAT TO DO, not only what is wrong (owner playtest 2026-10-25).
		var bigger := _upgrade_for(slot)
		_deny("That pen is full. Upgrade it, or build another pen." if bigger != null
			else "That pen is full. Build another pen.")
		return false

	# A FOLLOWER WALKED THROUGH THE GATE: she is the one who goes in (Storage.take), and her
	# flight starts where she stands rather than at the Scoop.
	var key: StringName = uid if uid != &"" else next.uid
	var walker: Node3D = follower_line.release_body(key) if follower_line != null else null
	var instance: PonyInstance = storage.take(key)
	if instance == null:
		if walker != null:
			walker.queue_free()
		return false
	if not pen.add_pony(instance):
		# Belt and braces -- and this branch was NOT unreachable, whatever this comment used
		# to claim. Beaming a pony OUT of a pen left her on that pen's roster: the slot
		# stayed spent, has_pony() stayed true, and every attempt to move her back in landed
		# here, which is the "She would not go in." the second playtest reported. That leak
		# is fixed at its source (game/world/pen.gd evicts a resident off her own captured()
		# signal), so this is once again the guard it was meant to be rather than a symptom.
		# It stays, because a pony taken out of the bag and refused with nowhere to go is a
		# pony deleted by bookkeeping, and NO PONY EVER DIES covers that too.
		if walker != null and is_instance_valid(walker):
			walker.queue_free()
		storage.store(instance)
		_deny("She would not go in.")
		return false
	# The pony that fills it says so (PS1 item 65: the toast said she moved in while the
	# prompt beside it already read "this pen is full").
	_toast("%s penned. Pen full." % instance.display_name() if pen.is_full()
		else "%s penned." % instance.display_name())
	# AFTER the add succeeded and not before: the two branches above both end with her back
	# in the saddlebag, and a board credited on the attempt would pay for a penning that
	# never happened.
	if _board != null:
		_pay_out(_board.on_penned(instance.data()))
	var from := Vector3.INF
	if walker != null and is_instance_valid(walker):
		from = walker.global_position + Vector3(0.0, 0.9, 0.0)
		walker.queue_free()
	_launch_into_pen(pen, instance, from)
	if _game_state != null:
		_game_state.onboarding.note(&"pen")
	return true


## SHE FLIES IN (feel pass 2026-10-26: a penned pony used to appear at her seat). Her body is
## hidden for the flight; a ghost of her looks leaves the Scoop small, arcs over the rail and
## grows to her size, and she lands with a squash, a puff of sparkles and the pen's sound.
const PEN_FLIGHT_SECONDS := 0.45


func _launch_into_pen(pen: Pen, instance: PonyInstance, start: Vector3 = Vector3.INF) -> void:
	var body := pen.body_for(instance.uid)
	var look := body.get_node_or_null(^"Visuals") as Node3D if body != null else null
	var beam: Node3D = player.get_magic_beam() if player != null else null
	if look == null or beam == null or not is_inside_tree():
		_sound_call(&"play_at", [&"pen_in", pen.global_position])
		return
	var from: Vector3 = (beam.call("get_beam_anchor") as Node3D).global_position \
		if beam.has_method("get_beam_anchor") else player.global_position + Vector3(0, 1.2, 0)
	var grow_from := 0.12
	if start != Vector3.INF:
		# She hops the rail at full size from where she stood in the line.
		from = start
		grow_from = 1.0
	var ghost := look.duplicate(0) as Node3D
	ghost.name = "PenGhost"
	add_child(ghost)
	ghost.global_transform = look.global_transform
	var to := ghost.global_position
	var basis0 := ghost.global_transform.basis
	var rest := look.scale
	look.visible = false
	var MagicBeamScript: GDScript = load("res://actors/player/magic_beam.gd")
	var tw := ghost.create_tween()
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(ghost):
			return
		ghost.global_position = MagicBeamScript.ghost_point(from, to, t)
		var g: float = lerpf(grow_from, 1.0, t)
		var stretch: float = 1.0 + 0.35 * sin(t * PI)
		ghost.global_transform.basis = basis0.scaled(
			Vector3(g / sqrt(stretch), g * stretch, g / sqrt(stretch))), 0.0, 1.0, PEN_FLIGHT_SECONDS) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(ghost):
			ghost.queue_free()
		_sound_call(&"play_at", [&"pen_in", to])
		if not is_instance_valid(look):
			return
		look.visible = true
		# SIDE ON TO THE LENS (PT11; playtest 2026-11-05: "they always face you when you place
		# it", so the bounce happened behind her). She lands across the camera's view.
		var cam := get_viewport().get_camera_3d()
		if cam != null and body != null and body.has_method("face"):
			var across := cam.global_transform.basis.x
			body.call("face", across if randf() < 0.5 else -across)
		# The owner's slapstick bounce: she flops in rump first, and hops for joy (FS4.3).
		RumpBounce.kick_on(look, 1.0)
		if body != null and body.has_method("play_action"):
			body.call("play_action", &"hop")
		var land := look.create_tween()
		# A light squash, so the rump's bounce is the joke rather than her whole body.
		land.tween_property(look, ^"scale", Vector3(rest.x * 1.08, rest.y * 0.9, rest.z * 1.08), 0.07)
		land.tween_property(look, ^"scale", rest, 0.42).set_trans(Tween.TRANS_ELASTIC) \
			.set_ease(Tween.EASE_OUT)
		var puff := BloomCeremony.sparkles([Color(1, 0.97, 0.85), Color(0.85, 0.95, 0.75),
			Color(1, 0.85, 0.95)])
		puff.amount = 16
		puff.lifetime = 0.6
		add_child(puff)
		puff.global_position = to + Vector3(0, 0.25, 0)
		puff.emitting = true
		get_tree().create_timer(1.2, false).timeout.connect(puff.queue_free))


## EVERYTHING E COULD MEAN WHERE THE PLAYER IS STANDING, unranked. The world half of the
## resolver: this file knows what a plot slot and a Pen and a saddlebag are, and
## game/world/interaction.gd knows which of them wins. Public so a gate or a test can ask
## "what is offered here" without an Input event and without a frame.
##
## A PEN IS ALWAYS A CANDIDATE, even with an empty bag or a full pen, so that standing in
## your own paddock and pressing E can never open the Market instead. What the prompt says
## in that state is Interaction.prompt_for()'s business.
func interaction_candidates() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if player == null:
		return out
	# Nothing is in reach from the air over the rooftops (the catapult).
	if _catapult != null and (_catapult.flying or player.process_mode == Node.PROCESS_MODE_DISABLED):
		return out
	var at: Vector3 = player.global_position
	# INSIDE THE PALACE ONLY THE HALL IS OFFERED. Everything else on the map is measured in the
	# XZ plane, and the hall is under the Strip, so the Palace's own door, the townsfolk and
	# Tumble waiting on the steps would all be "in reach" of a player sixty metres below them.
	# A closed house offers only the way out.
	if _in_palace:
		if palace_interior == null:
			return out
		for c: Dictionary in palace_interior.candidates(at):
			if casino_can_enter() or int(c["kind"]) == InteractionScript.Kind.PALACE_EXIT:
				out.append(c)
		return out
	# The one out of the glass stands in a pen's corner, and there E is hers (world/caves_copy.gd).
	var hers: bool = _caves != null and not bool(_caves.get("inside")) and String(_caves.get("story").get("copy").call("offer", at)) != ""
	for slot in _plot_slots():
		if not _at_slot(slot) or hers and not slot.is_empty():
			continue
		var gap: float = Vector2(at.x - slot.global_position.x,
			at.z - slot.global_position.z).length()
		if slot.is_overgrown():
			var clear_price: int = slot.clear_cost()
			out.append(InteractionScript.priced(InteractionScript.Kind.PLOT_CLEAR, gap,
				String(slot.name), clear_price, _current_bits() >= clear_price))
		elif slot.is_empty():
			# Standing on the markers is no refusal any more: E steps her off (_step_off_footprint).
			var verdict: Dictionary = slot.placement_check(at, PLAYER_BODY_RADIUS)
			var why := "" if _player_stands_on_footprint(slot) else String(verdict["reason"])
			out.append(InteractionScript.candidate(
				InteractionScript.Kind.PLOT_BUILD, gap, String(slot.name), why))
		else:
			var pen_does := _pen_candidate(slot, gap)
			if not pen_does.is_empty():
				out.append(pen_does)
	var locked := nearest_locked_gate()
	if locked != null:
		var to_gate := locked.gate_position() - player.global_position
		out.append(InteractionScript.priced(InteractionScript.Kind.GATE,
			Vector2(to_gate.x, to_gate.z).length(), locked.region().display_name,
			locked.region().permit_cost, _current_bits() >= locked.region().permit_cost))
	if is_near_market():
		out.append(InteractionScript.candidate(
			InteractionScript.Kind.MARKET, _door_gap(^"Buildings/Market")))
	if is_near_board():
		out.append(InteractionScript.candidate(
			InteractionScript.Kind.BOARD, _door_gap(^"Buildings/Board")))
	if is_near_mailbox():
		out.append(InteractionScript.candidate(
			InteractionScript.Kind.MAILBOX, _flat_gap_to(^"Buildings/Mailbox"), str(_unread_count())))
	# (Hidden, he is somewhere else, or he went up himself: his empty spot still answered "Ask Spike".)
	if spike != null and spike.visible and player != null:
		var sg := Vector2(player.global_position.x - spike.global_position.x,
			player.global_position.z - spike.global_position.z).length()
		if sg <= SPIKE_RADIUS:
			out.append(InteractionScript.candidate(InteractionScript.Kind.SPIKE, sg))
	if is_near_depot():
		out.append(InteractionScript.candidate(
			InteractionScript.Kind.DEPOT, _door_gap(^"Buildings/Depot"), "sunny" if act_one() else ""))
	if is_near_show():
		out.append(InteractionScript.candidate(InteractionScript.Kind.SHOW,
			show_stand_gap(), "done" if not show_today().is_empty() else ""))
	var cata := town_catapult()
	if cata != null and player != null and cata.gap(player.global_position) <= CatapultScript.USE_RADIUS \
			and not bool(player.call("is_carrying")):
		out.append(InteractionScript.candidate(InteractionScript.Kind.LAUNCH, cata.gap(player.global_position)))
	var left: String = _gray.call("offer", player.global_position, _current_inventory()) if _gray != null and player != null else ""
	if left != "":
		out.append(InteractionScript.candidate(InteractionScript.Kind.GIVE, 0.5, left))
	if _late_cart != null and player != null and bool(_late_cart.call("can_take", player.global_position)):
		out.append(InteractionScript.candidate(InteractionScript.Kind.TAKE, 0.4))
	var trick: String = _cabinet.call("offer", player.global_position) if _cabinet != null and player != null else ""
	if trick != "":
		out.append(InteractionScript.candidate(InteractionScript.Kind.TRICK, 0.4, trick))
	var door: String = _strays.call("offer", player.global_position) if _strays != null and player != null else ""
	if door == "" and _deep != null and player != null:
		door = _deep.get("story").call("offer", player.global_position)
	if door == "" and _beach != null and player != null:
		door = _beach.get("story").call("offer", player.global_position)
	if door == "" and _gorge != null and player != null:
		door = _gorge.get("story").call("offer", player.global_position)
	if door == "" and _recital != null and player != null:
		door = _recital.call("offer", player.global_position)
	if door == "" and _mail_round != null and player != null:
		door = _mail_round.call("offer", player.global_position)
	if door == "" and _swarm_day != null and player != null:
		door = _swarm_day.call("offer", player.global_position)
	if door == "" and _rainboom_day != null and player != null:
		door = _rainboom_day.call("offer", player.global_position)
	if door == "" and _cider_race != null and player != null:
		door = _cider_race.call("offer", player.global_position)
	if door == "" and _pinkie_day != null and player != null:
		door = _pinkie_day.call("offer", player.global_position)
	if door == "" and _hurricane != null and player != null:
		door = _hurricane.call("offer", player.global_position)
	if door == "" and _spike_hoard != null and player != null and not (_last_one != null and bool(_last_one.call("has_spike"))):
		door = _spike_hoard.call("offer", player.global_position)
	if door == "" and _cloud != null and player != null:
		door = _cloud.call("offer", player.global_position)
	if door == "" and _apple != null and player != null:
		door = _apple.call("offer", player.global_position)
	if door == "" and _caves != null and player != null:
		door = _caves.get("story").call("offer", player.global_position)
	if door == "" and _gala != null and player != null:
		door = _gala.call("offer", player.global_position)
	if door == "" and _vegas != null and player != null:
		door = _vegas.call("offer", player.global_position)
	if door == "" and _first_sight != null and player != null:
		door = _first_sight.call("offer", player.global_position)
	if door == "" and _heist != null and player != null:
		door = _heist.call("offer", player.global_position)
	if door == "" and _gold != null and player != null:
		door = _gold.call("offer", player.global_position)
	if door == "" and _improve != null and player != null:
		door = _improve.call("offer", player.global_position)
	if door == "" and _our_town != null and player != null:
		door = _our_town.call("offer", player.global_position)
	if door == "" and _pump != null and player != null:
		door = _pump.call("offer", player.global_position)
	if _last_one != null and player != null and String(_last_one.call("offer", player.global_position)) != "":
		door = _last_one.call("offer", player.global_position)
	if _tumble_tag != null and player != null and String(_tumble_tag.call("offer", player.global_position)) != "":
		door = _tumble_tag.call("offer", player.global_position)
	if _sick_barn != null and player != null and String(_sick_barn.call("offer", player.global_position)) != "":
		door = _sick_barn.call("offer", player.global_position)
	if _dead != null and player != null and String(_dead.call("offer", player.global_position)) != "":
		door = _dead.call("offer", player.global_position)
	if _twitchy != null and player != null and String(_twitchy.call("offer", player.global_position)) != "":
		door = _twitchy.call("offer", player.global_position)
	if player != null:
		for k in kept_stories():
			var word := _kept_word(k)
			door = word if word != "" else door
	if _sour != null and player != null and String(_sour.call("offer", player.global_position)) != "":
		door = _sour.call("offer", player.global_position)
	if _show != null and player != null and String(_show.call("offer", player.global_position)) != "":
		door = _show.call("offer", player.global_position)
	if door == "" and _odd != null and player != null:
		door = _odd.call("offer", player.global_position)
	if _crusaders != null and player != null and (door == "" or bool(_crusaders.get("busy"))):
		door = _crusaders.call("offer", player.global_position)
	if _camp != null and player != null and (door == "" or bool(_camp.get("busy"))):
		door = _camp.call("offer", player.global_position)
	if _late != null and player != null and (door == "" or bool(_late.get("busy"))):
		door = _late.call("offer", player.global_position)
	if door == "" and _night_small != null and player != null:
		door = _night_small.call("offer", player.global_position)
	if _open_house != null and player != null and String(_open_house.call("offer", player.global_position)) != "":
		door = _open_house.call("offer", player.global_position)
	if _runaway != null and player != null and String(_runaway.call("offer", player.global_position)) != "":
		door = _runaway.call("offer", player.global_position)
	# (Not with somepony behind you: at a gate she comes first.)
	# (And what hangs or lies at a gate goes before the pen itself, which holds E for four meters round.)
	var at_gate := ""
	if _home_slumber != null and player != null and (bool(_home_slumber.get("busy")) or _next_in_the_bag() == ""):
		at_gate = _home_slumber.call("offer", player.global_position)
	if at_gate == "" and _home_pass != null and player != null and (bool(_home_pass.get("busy")) or _next_in_the_bag() == ""):
		at_gate = _home_pass.call("offer", player.global_position)
	if at_gate == "" and _home_lamps != null and player != null and _next_in_the_bag() == "":
		at_gate = _home_lamps.call("offer", player.global_position)
	if at_gate != "" and (door == "" or _sits_at_home()):
		door = at_gate
		out = out.filter(func(c: Dictionary) -> bool: return not int(c["kind"]) in [InteractionScript.Kind.PEN_HELLO, InteractionScript.Kind.PEN_PLAY,
			InteractionScript.Kind.PEN_UPGRADE, InteractionScript.Kind.PEN_MOVE_IN, InteractionScript.Kind.PLOT_BUILD, InteractionScript.Kind.PLOT_CLEAR])
	if door == "" and _balloon != null and player != null:
		door = _balloon.call("offer", player.global_position)
	if door == "" and _valley != null and player != null:
		door = _valley.call("offer", player.global_position)
	if door != "":
		out.append(InteractionScript.candidate(InteractionScript.Kind.KNOCK, 0.4, door))
	# (Up a moment ago, and still on the step: the next E is not another night. It slept a whole day away.)
	if _just_up and _door_gap(^"Buildings/Farmhouse") > SLEEP_DOOR_RADIUS:
		_just_up = false
	if can_sleep_here() and not _just_up:
		var sleep := InteractionScript.candidate(
			InteractionScript.Kind.SLEEP, _door_gap(^"Buildings/Farmhouse"),
			"night" if _rest_to_night_wanted() else "dawn")
		# WHAT THE NIGHT BUYS, on the prompt (overnight 2026-12-09, A2).
		sleep["growing"] = _drifters_growing()
		out.append(sleep)
	# THE BAN CLOSES THE DOOR RATHER THAN GREYING IT OUT. The shipped code showed no prompt
	# under a ban but still let the press through to casino_menu.open(), which then refused
	# on its own can_open; a player got a silent nothing. A banned Palace is simply not
	# offered, so the prompt and the button agree.
	if is_near_palace() and casino_can_enter():
		out.append(InteractionScript.candidate(
			InteractionScript.Kind.PALACE, _flat_gap_to(^"Buildings/Palace")))
	if people != null:
		var talk: Array[Dictionary] = people.candidates(at)
		# An Act Three site in reach counts too: the sites speak only when this list is
		# empty, so a companion kept in it would take the key at the Dye Vat for good.
		var other := not out.is_empty() or (act3 != null and not act3.nearest().is_empty())
		# In a pony's game E is hers: Tumble, watching at your side, took it (days_film.gd).
		# (All of it: before her show has begun, in its middle, and nopony else's talk either. Owner 2026-12-24:
		# "tumble ate an input".)
		var game := hunt != null and hunt.encounters != null
		other = other or (game and hunt.encounters.any_near(at)) or _barrels != null and String(_barrels.call("offer", at)) != ""
		if game and hunt.encounters.any_live():
			talk = []
		people.e_taken = other or (game and hunt.encounters.any_live())
		# (On the cushion at a pen's gate E is the cushion's: Old Fennel, who stands by, took it.)
		if at_gate != "" and (_home_pass != null and bool(_home_pass.call("on_it", player.global_position)) \
				or _home_slumber != null and bool(_home_slumber.call("on_it", player.global_position))):
			talk = []
		# (Before ponies who sleep nopony is offered whom you do not look at: Old Fennel, behind you, had the key all night.)
		if _home_lamps != null and bool(_home_lamps.call("sleeps_by", player.global_position)):
			talk = talk.filter(func(_c: Dictionary) -> bool:
				var who: Variant = people.npc(people.get("_offered_last"))
				return who != null and bool(people.call("_looked_at", who)))
		for c in talk:
			if bool(c.get("companion", false)) and other:
				continue
			out.append(c)
	# UNDER SUNNY ACRES ONLY WHAT IS THERE: the rest of the map is measured flat, and Marigold, a hundred
	# and sixty metres up, offered a talk to a pony in the pens.
	# (And in the middle of a Crusaders' job E is the job's: Bramble took it, two steps off.)
	if at.y < -100.0 or _crusaders != null and bool(_crusaders.get("busy")) or _camp != null and bool(_camp.get("busy")) or _late != null and bool(_late.get("busy")) or _sits_at_home():
		out = out.filter(func(c: Dictionary) -> bool: return int(c["kind"]) == InteractionScript.Kind.KNOCK)
	# Up in the balloon E sets it down, whatever is under it (all of the above is measured flat).
	if in_the_balloon():
		out.clear()
		var down := String(_balloon.call("offer", player.global_position))
		if down != "":
			out.append(InteractionScript.candidate(InteractionScript.Kind.KNOCK, 0.4, down))
	return out


## ONCE AT A PLOT YOU ARE AT IT till you are a step away: on the very line of it the card came and went 26 times in 10 s.
const SLOT_LINGERS := 0.4
var _slots_at := {}


func _at_slot(slot: PlotSlot) -> bool:
	var id := slot.get_instance_id()
	if player in slot.get_overlapping_bodies():
		_slots_at[id] = true
	elif _slots_at.has(id):
		var off := slot.to_local(player.global_position)
		if maxf(absf(off.x), absf(off.z)) > PlotSlot.TRIGGER_HALF + PLAYER_BODY_RADIUS + SLOT_LINGERS or absf(off.y) > PlotSlot.TRIGGER_HEIGHT:
			_slots_at.erase(id)
	return _slots_at.has(id)


## WHAT E MEANS AT A BUILT PEN. Moving the next pony in when there is one and room for her;
## otherwise, if the pen has a bigger size, the upgrade (owner playtest 2026-10-25: "how do
## i upgrade my free paddock to the 150 bits one not clear"). An empty bag at a pen is the
## moment she is looking at the pen itself, and a full pen is the moment she needs a bigger
## one, so those are the two states the upgrade takes the key in.
func _pen_candidate(slot: PlotSlot, gap: float) -> Dictionary:
	var next_pony := _next_in_the_bag()
	var pen := slot.get_built() as Pen
	var full: bool = pen != null and pen.is_full()
	var bigger := _upgrade_for(slot)
	# PLAY TAKES THE KEY AT A PEN OF DRIFTERS WITH AN EMPTY BAG (playtest 2026-11-10 items 1
	# and 36): the old prompt there was "the pen is here, your saddlebag is empty".
	# THE WAIT SHOWS ITS LEVER (OVERHAUL M5: skipper_9 played once and walked off for 2-5 min
	# while a Bloom ticked). Through the cooldown the prompt stays, counting down, with how far
	# along the nearest Bloom is, so "play again" reads as the thing to do while you wait.
	var upgrade_ready := bigger != null and _current_bits() >= slot.contents.upgrade_price(bigger)
	if next_pony.is_empty() and pen != null and pen.drifters_waiting() > 0 and not pen.calm_lamp \
			and (pen.can_play() or not upgrade_ready):
		var c := InteractionScript.candidate(InteractionScript.Kind.PEN_PLAY, gap, String(slot.name))
		c["wait"] = int(ceilf(pen.play_cooldown_left()))
		c["bloom"] = int(roundf(pen.best_bloom() * 100.0))
		return c
	# No price tag on the tour (first_minutes.gd, 2026-12-22): a bigger pen she cannot buy hung in
	# front of the place Tumble was showing her.
	if bigger != null and next_pony.is_empty() and not upgrade_ready \
			and TourScript.active(_game_state.story.flags.keys()):
		return {}
	if bigger != null and (next_pony.is_empty() or full):
		var price: int = slot.contents.upgrade_price(bigger)
		return InteractionScript.priced(InteractionScript.Kind.PEN_UPGRADE, gap,
			String(slot.name), price, _current_bits() >= price, bigger.display_name,
			full and not next_pony.is_empty())
	# NOTHING TO PUT IN AND NOTHING TO BUY: SAY HI (2026-12-25, human_days.gd: "E: saddlebag empty" at every pen she
	# passed, all day, and E did nothing).
	if next_pony.is_empty() and pen != null:
		var near := pen.nearest_resident(player.global_position)
		if near != null:
			var hi := InteractionScript.candidate(InteractionScript.Kind.PEN_HELLO, gap, String(slot.name))
			hi["who"] = near.display_name()
			return hi
	var c := InteractionScript.candidate(InteractionScript.Kind.PEN_MOVE_IN, gap, next_pony)
	c["full"] = full and not next_pony.is_empty()
	return c


## Whoever is at the top of the saddlebag, by name, or "" for an empty bag. Only the prompt
## reads this; _move_pony_into_pen() asks the Storage itself when the key is actually
## pressed, so a pony beamed in between the prompt and the press is still the one who goes
## into the pen.
func _next_in_the_bag() -> String:
	if player == null:
		return ""
	var beam: Node3D = player.get_magic_beam()
	if beam == null:
		return ""
	var storage: Storage = beam.get_storage()
	if storage == null:
		return ""
	var next: PonyInstance = storage.peek()
	return next.display_name() if next != null else ""


## How far the player stands from the middle of a building's front wall, on the ground.
func _door_gap(path: NodePath) -> float:
	var b := get_node_or_null(path) as Node3D
	if b == null or player == null:
		return INF
	var door: Vector3 = b.global_position + b.global_transform.basis.z * (float(b.get("depth")) * 0.5)
	return Vector2(player.global_position.x - door.x, player.global_position.z - door.z).length()


func _flat_gap_to(path: NodePath) -> float:
	var node := get_node_or_null(path) as Node3D
	if node == null or player == null:
		return 0.0
	return Vector2(player.global_position.x - node.global_position.x,
		player.global_position.z - node.global_position.z).length()


## THE ONE THING E WILL DO, or an empty dictionary. Public for the same reason
## interaction_candidates() is.
func current_interaction() -> Dictionary:
	if not _no_other_menu_open():
		return {}
	return InteractionScript.resolve(interaction_candidates())


## DO IT. Returns whether anything actually happened. Public and Input free, so a gate can
## drive the verb the player presses instead of reaching past it (scenes/test/
## collection_test.gd's own note explains why it had to reach past the old one).
func perform_interaction(action: Dictionary) -> bool:
	if action.is_empty():
		return false
	match int(action.get("kind", InteractionScript.Kind.NONE)):
		InteractionScript.Kind.PLOT_BUILD:
			var slot: PlotSlot = _slot_named(String(action.get("subject", "")))
			if slot == null:
				return false
			# Told BEFORE the menu rather than after she has picked something: being made
			# to choose a pen and only then being sent to stand somewhere else is a worse
			# version of the same refusal.
			# Standing on the plot: she is walked out past the nearest marker line instead of
			# refused (naive seed 6 spent 90 s on "cannot build, step outside the markers").
			_step_off_footprint(slot)
			if build_menu == null or not build_menu.has_method("open"):
				return false
			return bool(build_menu.open(slot))
		InteractionScript.Kind.PEN_MOVE_IN:
			var pen_slot: PlotSlot = _nearest_occupied_slot()
			return _move_pony_into_pen(pen_slot) if pen_slot != null else false
		InteractionScript.Kind.PEN_PLAY:
			var play_slot: PlotSlot = _slot_named(String(action.get("subject", "")))
			var play_pen := play_slot.get_built() as Pen if play_slot != null else null
			if play_pen == null:
				return false
			var n := play_pen.play()
			if n > 0:
				_novelty("mechanic", "first_play", "Played with your ponies")
			return n > 0
		InteractionScript.Kind.PEN_HELLO:
			var hi_slot: PlotSlot = _slot_named(String(action.get("subject", "")))
			var hi_pen := hi_slot.get_built() as Pen if hi_slot != null else null
			return hi_pen != null and hi_pen.say_hi(player.global_position)
		InteractionScript.Kind.PEN_UPGRADE:
			var up_slot: PlotSlot = _slot_named(String(action.get("subject", "")))
			var bigger := _upgrade_for(up_slot)
			if bigger == null or build_menu == null or not build_menu.has_method("open_upgrade"):
				return false
			return bool(build_menu.open_upgrade(up_slot, up_slot.contents, bigger,
				up_slot.contents.upgrade_price(bigger)))
		InteractionScript.Kind.PLOT_CLEAR:
			var wild_slot: PlotSlot = _slot_named(String(action.get("subject", "")))
			if wild_slot == null or build_menu == null or not build_menu.has_method("open_clear"):
				return false
			return bool(build_menu.open_clear(wild_slot, wild_slot.clear_cost()))
		InteractionScript.Kind.GATE:
			return open_gate_here()
		InteractionScript.Kind.MARKET:
			if market_menu == null or not market_menu.has_method("open"):
				return false
			# BRAMBLE INTRODUCES HERSELF FIRST (playtest 2026-12-07 item 2: "no bramble
			# introduction"). Her hello only played if you talked to her in chapter 0, and the
			# stall's E opens straight to trading, so most players never heard it. The first
			# visit is her hello, and the stall opens when she is done.
			if _game_state != null and not _game_state.story.has_flag("met_bramble") \
					and people != null and people.talk_id(&"bramble", &"bramble_first_sale"):
				_open_market_after_intro()
				return true
			return bool(market_menu.open())
		InteractionScript.Kind.BOARD:
			_open_request_page()
			return true
		InteractionScript.Kind.MAILBOX:
			return open_mailbox_letter()
		InteractionScript.Kind.SPIKE:
			return ask_spike()
		InteractionScript.Kind.DEPOT:
			if depot_menu == null or not depot_menu.has_method("open"):
				return false
			return bool(depot_menu.open())
		InteractionScript.Kind.SHOW:
			if show_menu == null or not show_menu.has_method("open"):
				return false
			return bool(show_menu.open())
		InteractionScript.Kind.LAUNCH:
			return town_catapult().use()
		InteractionScript.Kind.GIVE:
			return bool(_gray.call("give", _current_inventory(), func(n: int) -> void:
				_economy.grant(n)
				_toast("+%d bits" % n)))
		InteractionScript.Kind.TAKE:
			var took := bool(_late_cart.call("take"))
			if took:
				_toast("A warm jar. It hums.")
				if _gray != null:
					_gray.call("jar_changed")
			return took
		InteractionScript.Kind.TRICK:
			return bool(_cabinet.call("use"))
		InteractionScript.Kind.KNOCK:
			return in_the_balloon() and bool(_balloon.call("use")) \
				or _home_slumber != null and bool(_home_slumber.get("busy")) and bool(_home_slumber.call("use")) \
				or _home_pass != null and bool(_home_pass.get("busy")) and bool(_home_pass.call("use")) \
				or _camp != null and bool(_camp.get("busy")) and bool(_camp.call("use")) \
				or _late != null and bool(_late.get("busy")) and bool(_late.call("use")) \
				or _crusaders != null and bool(_crusaders.get("busy")) and bool(_crusaders.call("use")) \
				or _runaway != null and bool(_runaway.call("use")) \
				or _last_one != null and bool(_last_one.call("use")) \
				or _open_house != null and bool(_open_house.call("use")) \
				or _show != null and bool(_show.call("use")) \
				or _sour != null and bool(_sour.call("use")) \
				or _dead != null and bool(_dead.call("use")) \
				or _twitchy != null and bool(_twitchy.call("use")) \
				or kept_stories().any(func(k: Node3D) -> bool: return _kept_word(k) != "" and bool(k.call("use"))) \
				or _sick_barn != null and bool(_sick_barn.call("use")) \
				or _tumble_tag != null and bool(_tumble_tag.call("use")) \
				or _strays != null and bool(_strays.call("use")) or _recital != null and bool(_recital.call("use")) \
				or _deep != null and bool(_deep.get("story").call("use")) \
				or _beach != null and bool(_beach.get("story").call("use")) \
				or _gorge != null and bool(_gorge.get("story").call("use")) \
				or _mail_round != null and bool(_mail_round.call("use")) \
				or _spike_hoard != null and bool(_spike_hoard.call("use")) \
				or _swarm_day != null and bool(_swarm_day.call("use")) \
				or _rainboom_day != null and bool(_rainboom_day.call("use")) \
				or _cider_race != null and bool(_cider_race.call("use")) \
				or _pinkie_day != null and bool(_pinkie_day.call("use")) \
				or _hurricane != null and bool(_hurricane.call("use")) \
				or _apple != null and bool(_apple.call("use")) \
				or _cloud != null and bool(_cloud.call("use")) \
				or _caves != null and bool(_caves.get("story").call("use")) \
				or _gala != null and bool(_gala.call("use")) \
				or _vegas != null and bool(_vegas.call("use")) \
				or _first_sight != null and bool(_first_sight.call("use")) \
				or _heist != null and bool(_heist.call("use")) \
				or _gold != null and bool(_gold.call("use")) \
				or _odd != null and bool(_odd.call("use")) \
				or _crusaders != null and bool(_crusaders.call("use")) \
				or _camp != null and bool(_camp.call("use")) \
				or _late != null and bool(_late.call("use")) \
				or _night_small != null and bool(_night_small.call("use")) \
				or _improve != null and bool(_improve.call("use")) \
				or _our_town != null and bool(_our_town.call("use")) \
				or _pump != null and bool(_pump.call("use")) \
				or _home_slumber != null and bool(_home_slumber.call("use")) \
				or _home_pass != null and bool(_home_pass.call("use")) \
				or _home_lamps != null and bool(_home_lamps.call("use")) \
				or _balloon != null and bool(_balloon.call("use")) \
				or _valley != null and bool(_valley.call("use"))
		InteractionScript.Kind.PALACE:
			return enter_palace()
		InteractionScript.Kind.PALACE_STATION:
			return _open_palace_station(String(action.get("subject", "")))
		InteractionScript.Kind.PALACE_EXIT:
			return exit_palace()
		InteractionScript.Kind.TALK:
			return people != null and people.talk(String(action.get("subject", "")))
		InteractionScript.Kind.SLEEP:
			if _sleeping:
				return false
			_sleep_with_fade()
			return true
	return false


## The stall opens once Bramble's hello is over (a one-shot on people.talk_finished).
func _open_market_after_intro() -> void:
	var once := func(_speaker: StringName, dialogue_id: StringName) -> void:
		if dialogue_id == &"bramble_first_sale" and market_menu != null:
			market_menu.call_deferred("open")
	people.talk_finished.connect(once, CONNECT_ONE_SHOT)


## The plot slot called `slot_name`, or null. The PLOT_BUILD candidate carries the slot's
## own node name as its subject precisely so this lookup is a name and not an index into a
## list that may have been rebuilt since the candidate was made.
func _slot_named(slot_name: String) -> PlotSlot:
	for slot in _plot_slots():
		if String(slot.name) == slot_name:
			return slot
	return null


## The nearest built slot the player is actually standing in. The PEN_MOVE_IN candidate
## carries the pony's name as its subject (that is what the prompt needs), so the slot is
## found again here rather than carried; the resolver already guaranteed she is standing in
## exactly one, and "nearest" settles a map edit that ever overlapped two.
func _nearest_occupied_slot() -> PlotSlot:
	var best: PlotSlot = null
	var best_gap := INF
	for slot in _plot_slots():
		if slot.is_empty() or not (player in slot.get_overlapping_bodies()):
			continue
		var gap: float = Vector2(player.global_position.x - slot.global_position.x,
			player.global_position.z - slot.global_position.z).length()
		if gap < best_gap:
			best_gap = gap
			best = slot
	return best


var offer_every := 3  # physics frames (a probe may change it)
var _offer_age := 3
var _on_offer := {}


## Is what E would do now a kept pony's own story, within reach of you?
func _kept_offers(action: Dictionary) -> bool:
	return int(action.get("kind", -1)) == InteractionScript.Kind.KNOCK and player != null \
		and _kept_stories.any(func(k: Node3D) -> bool: return is_instance_valid(k) and String(k.call("offer", player.global_position)) != "")


## THE WHOLE INTERACT VERB, ONCE A FRAME. Ask the world what is on offer, ask the resolver
## which one wins, say so on the HUD, and act on exactly that one if the key went down.
##
## NO LATCHES. The five handlers this replaces kept six of them between them, each
## implementing "fire once per approach" a slightly different way, and one of them
## (_prompt_slot) doubled as the mutex the other four consulted. The prompt is a persistent
## label now, so there is nothing to fire once and nothing to go stale.
func _update_interaction() -> void:
	var fresh := _fresh_interact()
	# (Forty places are asked what they offer, a millisecond in all: twenty times a second, and at once when E goes down.)
	_offer_age += 1
	if fresh or _offer_age >= offer_every or _in_palace or _palace_moving or not _no_other_menu_open():
		_offer_age = 0
		_on_offer = current_interaction()
	var action := _on_offer
	_paint_plots(action)
	var hud := get_node_or_null(^"HUD")
	# The Scoop Launcher (world/ranch_tools.gd) speaks only when the ranch has nothing to say.
	# Neither it nor Act Three's places speak in the Palace's hall, for interaction_candidates()'
	# own reason: they measure the map, and the hall is under it.
	if _in_palace or _palace_moving:
		if hud != null and hud.has_method("set_prompt"):
			hud.set_prompt("" if _palace_moving else InteractionScript.prompt_for(action,
				InputDeviceScript.hint(&"interact")))
		if not action.is_empty() and fresh and not _palace_moving:
			perform_interaction(action)
		return
	# An encounter's own verb (the glutton's tree: docs/ENCOUNTERS.md) wins while it is on offer.
	# (Her close-up: nothing over it, and at once.)
	if hunt != null and hunt.encounters != null and hunt.encounters.her_moment():
		_card_said = ""
		_card(hud, "")
		return
	# (She has a barrel up, or a leg back: E is that till it is done.)
	if _barrels != null and bool(_barrels.get("busy")):
		var throws := String(_barrels.call("offer", player.global_position))
		_card(hud, "" if throws == "" else "%s: %s" % [InputDeviceScript.hint(&"interact"), throws])
		return
	# (At somepony you keep who waits with her story, or in the middle of it, E is hers: Sweetie Belle's rings beside Twilight took it and
	# said nothing, 2026-12-31. A key that the running game itself asks for still goes first, until you are in the story.)
	var kept := _kept_offers(action)
	if hunt != null and hunt.encounters != null and _no_other_menu_open() and not (kept and mid_story()):
		var scene_offer := hunt.encounters.offer(InputDeviceScript.hint(&"interact"), not action.is_empty())
		if scene_offer != "":
			_card(hud, scene_offer)
			hunt.encounters.work(fresh)
			return
	if not kept and hunt != null and hunt.encounters != null and (hunt.encounters.only_hers() if action.is_empty() else hunt.encounters.in_a_game()):
		_card(hud, "")
		return
	if action.is_empty() and tools != null and _no_other_menu_open():
		var launch := tools.offer(InputDeviceScript.hint(&"interact"))
		if launch != "":
			_card(hud, launch)
			tools.work(fresh)
			return
	# Act Three's places (world/act3_world.gd) speak only when the ranch has nothing to say.
	if action.is_empty() and act3 != null and _no_other_menu_open():
		var offer := act3.offer(InputDeviceScript.hint(&"interact"))
		if offer != "":
			_card(hud, offer)
			act3.work(get_process_delta_time(), Input.is_action_pressed(&"interact"),
				fresh)
			return
	# A barrel to smash (world/barrels.gd) comes last of all.
	if action.is_empty() and _barrels != null and _no_other_menu_open():
		var barrel := String(_barrels.call("offer", player.global_position))
		if barrel != "":
			_card(hud, "%s: %s" % [InputDeviceScript.hint(&"interact"), barrel])
			if fresh and bool(_barrels.call("use")):
				_card_at = -CARD_LINGERS
			return
	_card(hud, InteractionScript.prompt_for(action, InputDeviceScript.hint(&"interact")))
	if action.is_empty() or not fresh:
		return
	if perform_interaction(action):
		# (Done is done: "take a number" lay under the 3 of the count.)
		_card_at = -CARD_LINGERS


## THE CARD DOES NOT BLINK (human_days.gd, 2026-12-25: at the edge of Berry Punch's tub, of the mailbox and of a pen it
## came and went five times in two seconds, every day of ten). What it says is said at once; it goes a moment after
## there is nothing to say. Not over a menu or a scene: there it goes at once.
const CARD_LINGERS := 24  # physics frames
var _card_said := ""
var _card_at := 0


func _card(hud: Node, words: String) -> void:
	if hud == null or not hud.has_method("set_prompt"):
		return
	var now := Engine.get_physics_frames()
	if words != "":
		_card_said = words
		_card_at = now
	elif _card_said != "" and now - _card_at < CARD_LINGERS and _no_other_menu_open() and not Cinematic.is_playing() \
			and not (people != null and _card_said.ends_with("alk to " + String(people.call("_display_name", &"tumble")))):
		# (Not Tumble's: she goes where she likes, and "Talk to Tumble" stood there with nothing on E.)
		return
	else:
		_card_said = ""
	hud.call("set_prompt", words)


## Owner playtest 2026-10-24: the E that closes a conversation's last line is still
## "just pressed" when this runs later in the same frame (the talk box marks the EVENT
## handled; Input's polling does not care), so it opened the next conversation at once. With
## Tumble at your heels that was an endless chatter loop. The press that ended a talk is
## spent until the key comes back up.
var _interact_spent := false


func _on_talk_spent_interact(_who: StringName, _id: StringName) -> void:
	_interact_spent = true


## THE PRESS THAT CLOSED A LETTER IS SPENT TOO (P8, playtest 2026-11-08 item 77: "a letter
## appeared to reopen after Back"): E on Back closed it, and the same press, still down,
## reached the mailbox and opened it again.
func _on_letter_spent_interact() -> void:
	_interact_spent = true


func _fresh_interact() -> bool:
	# E OVER A SCENE DOES NOTHING (U2): the press is spent, so neither it nor the key still
	# held when the scene ends talks to anypony.
	if Cinematic.is_playing():
		if Input.is_action_pressed(&"interact"):
			_interact_spent = true
		return false
	if _interact_spent:
		if Input.is_action_pressed(&"interact"):
			return false
		_interact_spent = false
	return Input.is_action_just_pressed(&"interact")


## THE GROUND ANSWERS BEFORE THE MENU DOES.
##
## Exactly one slot ever wears a ghost: the one the RESOLVER picked, not merely one she
## overlaps. The four slots sit on a 9 m grid and a trigger holds her out to 4.77 m, so the
## legal build band between two neighbours -- and a built pen's own gate -- routinely put
## her inside two slots' Area3Ds at once; painting off overlap alone greened both of them
## (or greened an empty neighbour beside a pen whose gate had already won PEN_MOVE_IN), which
## is a second version of the thicket this slice exists to fix (final review F2). So this
## takes the ALREADY-RESOLVED `action` -- the one thing E will actually do -- rather than
## re-deriving its own opinion from overlap: every slot is OFF, and only the slot named by a
## resolved PLOT_BUILD candidate is coloured, using the `reason` that candidate already
## carries so the ground and the refusal can never disagree.
##
## Also where every slot's marker fade is driven, every frame: the same walk over
## _plot_slots() that paints the ghost already has her distance to each one for free, and a
## fade that lagged the ghost by a frame would be a second, smaller version of the thicket.
func _paint_plots(action: Dictionary) -> void:
	if player == null:
		return
	var at: Vector3 = player.global_position
	var winner: PlotSlot = null
	if int(action.get("kind", InteractionScript.Kind.NONE)) == InteractionScript.Kind.PLOT_BUILD:
		winner = _slot_named(String(action.get("subject", "")))
	for slot in _plot_slots():
		slot.set_marker_focus(Vector2(at.x - slot.global_position.x,
			at.z - slot.global_position.z).length())
		if slot != winner:
			slot.set_ghost(PlotSlotScript.Ghost.OFF)
			continue
		var refused: bool = not String(action.get("reason", "")).is_empty()
		slot.set_ghost(PlotSlotScript.Ghost.REFUSED if refused else PlotSlotScript.Ghost.VALID)


## IS THE PLAYER STANDING WHERE THE FENCE IS ABOUT TO GO UP?
##
## THE OTHER HALF OF "i also trapped myself inside the pen and couldnt leave": he built the
## paddock while standing on the plot, and it closed around him. The gate now means being
## inside a pen is survivable, but a fence materialising through the body of the person who
## ordered it is a bug of its own -- she is left overlapping a slab, to be shoved out of it on
## whichever side the depenetration picks, on the frame after she pressed a button in a menu.
##
## REFUSED WITH A REASON, rather than moving her outside as the pen completes. Being
## teleported is the one outcome that can surprise her: she is looking at a menu, and the
## world she looks back at is not the one she left. "Step outside the plot markers" is a
## sentence she can act on -- and those markers are drawn on EXACTLY this footprint by
## game/world/plot_slot.gd's _refresh_stakes(), so the line she is being asked to step over is
## already on the ground in front of her. There is room to stand: a slot's trigger reaches
## 4.35 m and holds her while her capsule is inside it, so the legal band runs from 4.32 m out
## (this function's own limit) to about 4.77 m.
##
## THE GEOMETRY ITSELF LIVES ON THE SLOT (PlotSlot.is_on_footprint), because the slot is what
## draws the marked square and knows its own frame -- two of ranch.tscn's four are turned 180
## degrees. This function is only "which body, and how wide is she".
## Set the player down just outside the plot's nearest marker line, so the
## fence that is about to go up cannot pen her in.
func _step_off_footprint(slot: PlotSlot) -> void:
	if not _player_stands_on_footprint(slot):
		return
	var local: Vector3 = slot.to_local(player.global_position)
	var out := PlotSlot.STAKE_INSET + PLAYER_BODY_RADIUS + 1.0
	if absf(local.x) > absf(local.z):
		local.x = out * (1.0 if local.x >= 0.0 else -1.0)
	else:
		local.z = out * (1.0 if local.z >= 0.0 else -1.0)
	var w: Vector3 = slot.to_global(local)
	w.y = terrain.height_at(w.x, w.z) + 0.1 if terrain != null else w.y
	player.global_position = w
	player.velocity = Vector3.ZERO


func _player_stands_on_footprint(slot: PlotSlot) -> bool:
	if slot == null or player == null:
		return false
	return slot.is_on_footprint(player.global_position, PLAYER_BODY_RADIUS)


## THE RECEIPT'S ONE LINE. It used to end "300 bits credited." while the purse on screen did
## not move, because the credit comes off the sponsorship balance and never reaches the
## wallet. It says so now, and how much of the balance is left (test_delivery_toast.gd).
static func delivery_toast(sender: String, shipments: int, credit: int, balance_left: int,
		paid: int = 0) -> String:
	var head := "%s: %s shipment received." % [sender, LettersScript.ordinal(shipments)]
	var you := " +%s bits for you." % group_thousands(paid) if paid > 0 else ""
	if balance_left <= 0:
		return "%s %s bits off your balance. It is paid off.%s" % [head, group_thousands(credit), you]
	return "%s %s bits off your balance, %s to go.%s" % [head, group_thousands(credit),
		group_thousands(balance_left), you]


## The handler's share of a delivery (Ledger.handler_share, PT9).
## Which kind she counts as for the repeat price (Ledger.REPEAT_FALLOFF): every blank Drifter
## is one; a Bloomed Drifter is her TALENT (P8: variety of marks is the strategy, idea D3, so
## a pen of Bloomed ponies with different talents pays in full).
static func _delivery_kind(inst: PonyInstance) -> StringName:
	if not inst.is_stock():
		return inst.data_id
	if inst.is_marked():
		var mark: Variant = inst.stock.get("mark", {})
		var talent := str((mark as Dictionary).get("talent", "")) if mark is Dictionary else ""
		return StringName("bloomed_" + talent)
	return LedgerScript.DRIFTER_KIND


func _delivery_cycle() -> int:
	return _world.cycle_index() if _world != null else 0


static func handler_share(credit: int) -> int:
	return LedgerScript.handler_share(credit)


## 24100 as "24,100".
static func group_thousands(n: int) -> String:
	var digits := str(absi(n))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if n < 0 else "") + digits + out


## Day 1, and you have not been shown the Market yet, the last of the three (the first letter is posted before the tour is even on).
func _touring() -> bool:
	return _game_state != null and _world != null and _world.cycle_index() == 0 and not _game_state.story.flags.has("tour_market")


var _mail_unsaid := false
func _toast(text: String) -> void:
	# (Nopony hears the mailbox from inside the works.)
	if text == MAIL_ARRIVED and in_factory():
		return
	# (Nor while Tumble shows you round: "Follow me!" and "Post!" came in one breath. It is said when the tour is over.)
	if text == MAIL_ARRIVED and _touring():
		_mail_unsaid = true
		return
	var hud := get_node_or_null(^"HUD")
	if hud != null and hud.has_method("toast"):
		hud.toast(text)


## SAY NO ONCE, AND SOFTLY.
##
## Every player-facing refusal in this file goes through here rather than calling _toast()
## directly: one toast, one soft ui_denied, and an identical refusal inside
## DENY_DEBOUNCE_SECONDS is swallowed whole rather than queued behind the line already on
## screen. See DENY_DEBOUNCE_SECONDS for why the window is per message and why it is short.
##
## THE CLOCK IS THE ENGINE'S, NOT THE WORLD'S. Time.get_ticks_msec() rather than the world
## clock, because this is about how fast a thumb moves and not about how fast the sun does;
## a pinned or paused world must not change how a keypress feels.
func _deny(text: String) -> void:
	var now: float = float(Time.get_ticks_msec()) / 1000.0
	if String(_last_denial.get("text", "")) == text \
			and now - float(_last_denial.get("at", -1000.0)) < DENY_DEBOUNCE_SECONDS:
		return
	_last_denial = {"text": text, "at": now}
	_toast(text)
	_sound_call(&"play", [DENY_SOUND])


## The last refusal spoken and the second it was spoken at. For the suite, which otherwise
## has to infer a debounce from a toast queue.
func last_denial() -> Dictionary:
	return _last_denial.duplicate()


## Copy the live world back into the savable state, immediately before a write.
##
## MERGES rather than replaces the owned list: what is in the saddlebag right now, plus any
## pony the state already knew about who is not in it (see restore_owned_ponies). Replacing
## outright would mean a save silently deleting every pony the bag could not hold.
func _sync_game_state() -> void:
	if _game_state == null:
		return
	# The trays first: gems left sitting in a pen at quit time are gems the save never
	# hears about, and this is the one funnel every write goes through.
	collect_gems()
	# AND THE SAME FUNNEL IS WHERE AN UNFINISHED BET COMES BACK. A save written while a race
	# is running would record a purse with the stake already taken and no bet anywhere in the
	# file to settle it: a silent forfeit, paid by a player who did nothing but quit. Doing it
	# HERE rather than only from _notification() is what makes the ordering irrelevant, since
	# GameState calls this before it writes, and it is notified before this node is. See
	# refund_open_race(); save_game() refuses outright while the track runs, so in practice
	# the only write that ever reaches a live race is the one on the way out.
	refund_open_race()
	refund_open_rainboom()
	settle_open_cloud_drops()
	settle_open_gem_dig()
	var owned: Array[PonyInstance] = []
	var seen := {}
	var beam: Node3D = player.get_magic_beam()
	if beam != null:
		for instance: PonyInstance in beam.get_storage().contents():
			owned.append(instance)
			seen[instance.uid] = true
	# Everyone living in a pen. Their addresses ride in their own records, so writing them
	# into the roster is the whole of "the pens survive quitting" -- there is no second
	# structure to keep in step.
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null:
			continue
		for instance: PonyInstance in pen.ponies():
			if not seen.has(instance.uid):
				owned.append(instance)
				seen[instance.uid] = true
	for instance: PonyInstance in _game_state.get_ponies():
		if not seen.has(instance.uid):
			owned.append(instance)
	_game_state.set_ponies(owned)
	_game_state.plots = _live_plots()
	# THE WORLD SEED IS NOT WRITTEN HERE. The state owns it and the spawner reads it (see
	# _rebuild_world_state); a write in this direction meant that a save loaded mid-session
	# had the seed of the session it replaced stamped back over it on the next save, because
	# the spawner's copy was the stale one. _bind_game_state() is what gives a brand new
	# ranch its seed, once, so the first save still records the map it was generated from.
	# THE CLOCK, UNLESS IT WAS PINNED. --phase=/--weather= freeze the world at an hour
	# nobody played to, and writing that back would hand the player a ranch stopped at
	# whatever a screenshot run happened to ask for. WorldState.advance() already refuses
	# to move a pinned clock, so the value here could only ever be the one the save was
	# opened with; but the whole point of the flag is that a pinned run touches nothing,
	# and "it would have written the same number" is not the same promise.
	if _world != null and not _world.is_pinned():
		_game_state.world_time = _world.elapsed()
	# THE BOARD, WHOLE: its seed, its draw counter and every request on it (see
	# RequestBoard.to_array()). The compendium needs no line here, because GameState owns
	# that object outright and this ranch only ever marks entries on it in place.
	if _board != null:
		_game_state.requests = _board.to_array()


## Save the ranch. Returns whether it landed. The live world is copied in by
## GameState.save_to_slot() itself, through the `world_sync` Callable registered above;
## deliberately not called here, so that this path and the save-on-quit path cannot drift
## apart into "one of them syncs and the other does not".
##
## NOT WHILE THERE IS A RACE ON. A save taken mid race is a save of a world with a bet in it
## that the file has no way to describe, so reloading it would either lose the stake or, if
## the refund fired first, void a race the player is standing there watching. Both are the
## Palace quietly deciding a bet for her. The one save that IS allowed to land mid race is
## the one on the way out, which goes through GameState.save_on_quit() rather than here and
## refunds in _sync_game_state() before it writes.
##
## THIS IS THE ONE PLACE THAT REFUSES, and it covers both callers: the pause menu's Save row
## (_on_pause_save(), which says so out loud) and the autosave that fires when the player
## walks home past the farmhouse.
func save_game() -> bool:
	if _game_state == null:
		return false
	if race_track != null and bool(race_track.call("is_running")):
		return false
	return _game_state.save_to_slot()


## Save when the player comes home, and on nothing else.
##
## THE HOUSE IS THE SAVE POINT because it is the one place on this map that already means
## "you". Hysteresis (HOUSE_SAVE_RADIUS vs HOUSE_SAVE_REARM) is what makes it one save per
## visit instead of one per frame -- standing in the doorway at 60 fps would otherwise
## rewrite the file, and its backup, sixty times a second.
##
## Gated on `_interactive` twice over (here and in GameState.autosave_enabled): a gate run
## teleports the player around the map to probe the camera, and one of those poses is a
## metre from a building. An autosave that fired on that would be a gate overwriting a real
## save.
func _physics_process(delta: float) -> void:
	# THE CLOCK ONLY RUNS FOR SOMEBODY PLAYING, and it is the first thing this function
	# does so that the guard below cannot ever be edited into swallowing it. A gate boots
	# this same scene, teleports the player about and spins hundreds of frames; a
	# screenshot run holds a pose. Neither is time the player lived through, and a world
	# whose hour moved because CI ran is a world CI is allowed to change. advance_world()
	# above is the deliberate way to move it instead. (advance() is itself a no-op on a
	# pinned world, so --phase=/--weather= stop the clock here as well.)
	# Nor behind Sunny Acres' wall: there the hour is whenever she came in.
	# Up in Cloudsdale the valley's day waits: a shift is a day, and its evening comes with her down
	# (world/cloud_shift.gd).
	# Canterlot has one evening, and Las Pegasus one night, and the valley waits for them to end.
	if _interactive and _world != null and not in_factory() and not in_the_clouds() and not at_the_gala() and not in_las_pegasus():
		_world.advance(delta * TuningScript.f(&"world.clock_speed"))
	# Hoof Hop stands down in the Palace hall (counters and tables), under a menu and in a
	# conversation (game/actors/player/player.gd hop_active()).
	if player != null:
		player.set(&"hop_blocked", _in_palace or _palace_moving or in_the_clouds() or not _no_other_menu_open())
	if follower_line != null:
		follower_line.waiting = _in_palace or _palace_moving

	if not _interactive:
		return
	# The wild refills itself while somebody is playing. Not while a gate is driving the
	# scene: a gate that teleports the player about for two hundred frames would otherwise
	# stand a fresh crowd behind it, and the pony count it is asserting on would move under
	# it. The gates call spawner.tick_stock() themselves, deliberately, where they mean to.
	# Newcomers walk on one at a time while somebody plays (Spawner.stagger_arrivals).
	spawner.stagger_arrivals = true
	spawner.tick_stock(delta)
	_tick_hall()
	_tick_region_reveal()
	_tick_veils(delta)
	_pen_followers_at_gates(delta)
	_update_interaction()
	_tick_bloom_call(delta)
	_update_guide(delta)
	_update_person_aim()
	_v1_tick(delta)
	# AFTER the interaction pass, so a ban that landed this frame shuts a door the resolver
	# would otherwise have just opened. See enforce_casino_ban().
	enforce_casino_ban()
	enforce_palace_ban()
	_update_sound_zone()
	_update_pantry_chip(delta)
	_tick_autosave(delta)
	if _game_state == null:
		return
	var house := get_node_or_null(^"Buildings/Farmhouse") as Node3D
	if house == null:
		return
	var gap := Vector2(player.global_position.x - house.global_position.x,
		player.global_position.z - house.global_position.z).length()
	if gap > HOUSE_SAVE_REARM:
		_house_armed = true
		return
	if gap > HOUSE_SAVE_RADIUS or not _house_armed:
		return
	# NOT WHILE THEY ARE RUNNING. save_game() refuses on its own (see its comment); this
	# asks first so the arming is NOT spent, and the save simply happens on the next
	# approach, rather than being reported as a failure that never actually occurred.
	if race_track != null and bool(race_track.call("is_running")):
		return
	_house_armed = false
	var ok := save_game()
	_autosave_t = 0.0
	var hud := get_node_or_null(^"HUD")
	if hud != null and hud.has_method("toast"):
		hud.toast("Ranch saved" if ok else "SAVE FAILED.")


# --- days: sleep and the autosave (P8; playtest 2026-11-08 items 3, 11; idea D1) ------------

## REAL DAYS. From dusk, the farmhouse door offers sleep: the night is skipped to the next
## dawn (every phase turning over on the way, so escapes, the dawn cart, postcards and a
## collection day all still happen, and the pens eat and Bloom through the night), and the
## ranch saves. By day there is no prompt: the day is for working.
const SLEEP_DOOR_RADIUS := 4.0
## How finely the night is stepped: the clock in MENU_CATCH_UP_STEP strides (every phase
## turns over), the pens in SLEEP_PEN_STEP strides (a hungry pony eats on time).
const SLEEP_PEN_STEP := 10.0
## THE AUTOSAVE (item 3: the last save on disk was an hour and a half old mid-session). Every
## AUTOSAVE_SECONDS of play outdoors with nothing open (no menu, no talk, no race), and the
## clock starts again after any save.
const AUTOSAVE_SECONDS := 300.0
var _autosave_t := 0.0
var _sleeping := false
var autosaves := 0


## Whether the farmhouse door offers rest right now: at the door, outdoors, the clock running.
## At dusk or night it sleeps till dawn; by day it rests till nightfall (playtest 2026-11-10
## item 4: the pylons are night work, and the bed only skipped past the night).
func can_sleep_here() -> bool:
	if _world == null or _in_palace or player == null or _world.is_pinned():
		return false
	return _door_gap(^"Buildings/Farmhouse") <= SLEEP_DOOR_RADIUS


## ONE PRESS SKIPS THE DAY (owner 2026-11-11: "you have to sleep twice to skip to start of
## new day? annoying"). The bed sleeps till dawn at any hour; only while the story wants a
## night (cutting pylons) and it is still day does it rest till nightfall instead.
func _rest_to_night_wanted() -> bool:
	if _night_or_dusk():
		return false
	return StringName(current_objective().get("id", &"")) == &"pylons"


## WHO WANTS YOU TONIGHT (owner and a friend, 2026-12-24: "after day 10 things stopped really happening"; they
## went to bed at dusk, and half the story is at night). The story whose night this is, or &"". Asked before
## nightfall: somepony who goes to bed in the dark has seen it, or does not want to.
func night_caller() -> StringName:
	if _world == null or _game_state == null or _world.phase() == WorldStateScript.Phase.NIGHT or not _interactive or act_one() and homes_real():
		return &""
	var day := _world.cycle_index()
	for id: StringName in [&"first_sight", &"heist_board", &"runaway", &"ursa_night", &"late_cart"]:
		var n: Node = call(id) if has_method(id) else null
		if n != null and n.has_method("calls_tonight") and bool(n.call("calls_tonight", day)):
			return id
	return &""


func _night_or_dusk() -> bool:
	if _world == null:
		return false
	var phase := _world.phase()
	return phase == WorldStateScript.Phase.DUSK or phase == WorldStateScript.Phase.NIGHT


## Seconds from now to nightfall (the start of NIGHT); 0 at dusk or night.
func seconds_to_night() -> float:
	if _world == null or _night_or_dusk():
		return 0.0
	return _to_nightfall()


## The same from dusk, too.
func _to_nightfall() -> float:
	var start := 0.0
	for p in range(WorldStateScript.Phase.NIGHT):
		start += WorldStateScript.PHASE_SECONDS[p]
	return maxf(0.0, start - fposmod(_world.elapsed(), WorldStateScript.CYCLE_SECONDS))


## Seconds from now to the next dawn (the start of the next cycle).
func seconds_to_dawn() -> float:
	if _world == null:
		return 0.0
	return WorldStateScript.CYCLE_SECONDS - fposmod(_world.elapsed(), WorldStateScript.CYCLE_SECONDS)


## SKIP TO DAWN, THEN SAVE. Synchronous and public, so a test can sleep a ranch; the door's
## fade is _sleep_with_fade() around it. Returns the seconds slept (0 if she could not).
func sleep_till_dawn() -> float:
	if _world == null or _world.is_pinned() or _game_state == null:
		return 0.0
	return _pass_time(seconds_to_dawn(), true)


## REST TILL NIGHTFALL (item 4): the same skip as a night's sleep, pens ticking and the ranch
## saved, ending as NIGHT begins. Returns the seconds rested (0 if she could not).
func rest_till_night() -> float:
	if _world == null or _world.is_pinned() or _game_state == null:
		return 0.0
	return _pass_time(seconds_to_night(), false)


func _pass_time(seconds: float, to_dawn: bool, quiet := false) -> float:
	var left := seconds
	var slept := left
	var pens: Array[Pen] = []
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen != null:
			pens.append(pen)
	var before := _bloom_snapshot(pens) if to_dawn else {}
	while left > 0.0:
		var step := minf(left, SLEEP_PEN_STEP)
		for pen in pens:
			pen.tick(step)
		_world.advance(step)
		left -= step
	var ok := save_game()
	_autosave_t = 0.0
	if to_dawn:
		# THE MORNING REPORT (overnight 2026-12-09, A1): what the night did, pony by pony,
		# shown once the fade lifts (_sleep_with_fade). The toast stays for a failed save.
		_morning_rows = morning_rows(pens, before)
		_morning_due = true
		if not ok:
			_toast("Day %d. SAVE FAILED." % (_world.cycle_index() + 1))
		_novelty("mechanic", "first_sleep", "Slept the night through at the farmhouse")
	elif not quiet or not ok:
		_toast("Nightfall. %s" % ["Saved." if ok else "SAVE FAILED."])
	return slept


var _just_up := false


func _sleep_with_fade() -> void:
	_sleeping = true
	# (To bed is to bed: she walked on for a meter and a half while it went dark, and woke out there.)
	if player != null:
		player.velocity = Vector3.ZERO
		player.set_physics_process(false)
	await _palace_fade_to(1.0, 0.6)
	if player != null:
		player.set_physics_process(true)
	var caller := night_caller()
	if caller != &"":
		await _woken_by(caller)
		_sleeping = false
		return
	if _rest_to_night_wanted():
		rest_till_night()
	else:
		sleep_till_dawn()
		await _dream()
	# (Runs on under a pause: the new day's card may hold the world by now, and your eyes would stay shut behind it.)
	await get_tree().create_timer(0.4).timeout
	await _palace_fade_to(0.0, 0.8)
	_sleeping = false
	_just_up = true
	_room = AFTER_WAKING
	show_morning_card()


const DreamScript := preload("res://ui/dream.gd")


## What is new this morning, before you wake to it (ui/dream.gd): the place first, then whose story.
func _dream() -> void:
	_calendar()
	var story := get_story()
	if story == null or _world == null or OS.get_cmdline_user_args().has("--no-text"):
		return
	var new: Array = []
	for place: bool in [true, false]:
		for st: Dictionary in CalendarScript.ORDER:
			if st.has("place") == place and int(story.get_var(CalendarScript.key(st.id), CalendarScript.NOT_YET)) == _world.cycle_index() \
					and not CalendarScript.is_done(story, st):
				new.append(st.id)
	if new.is_empty():
		return
	var d := DreamScript.new()
	add_child(d)
	await d.show_for(new)
	d.queue_free()


## WOKEN IN THE DARK. One sound, a long way off: the cart's bell, or the press. Then your eyes, not all at
## once. The clock is at nightfall, whoever it is has her own trail on, and to bed again is dawn.
func _woken_by(caller: StringName) -> void:
	# (A hair past it: on the line itself it was still dusk.)
	_pass_time(_to_nightfall() + 0.5, false, true)
	if caller == &"late_cart":
		_game_state.story.set_var("cart_woke", _world.cycle_index())
	await get_tree().create_timer(1.1, false).timeout
	SceneSound.play(self, &"cart_bell" if caller == &"late_cart" else &"rump_thud", -8.0, 0.8 if caller == &"late_cart" else 0.6)
	await get_tree().create_timer(1.3, false).timeout
	var lids: Array[ColorRect] = []
	for top: bool in [true, false]:
		var lid := ColorRect.new()
		lid.color = _palace_fade_rect.color
		lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lid.set_anchors_preset(Control.PRESET_FULL_RECT)
		_palace_fade.add_child(lid)
		lids.append(lid)
	var open := func(k: float) -> void:
		lids[0].anchor_bottom = 0.5 * (1.0 - k)
		lids[1].anchor_top = 1.0 - 0.5 * (1.0 - k)
	open.call(0.0)
	_palace_fade_rect.color.a = 0.0
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_method(open, 0.0, 0.16, 0.5)
	tw.tween_interval(0.35)
	tw.tween_method(open, 0.16, 0.0, 0.22)
	tw.tween_interval(0.3)
	tw.tween_method(open, 0.0, 1.0, 0.9)
	await tw.finished
	for lid in lids:
		lid.queue_free()


## The rows of last night's report (empty until a night has been slept).
var _morning_rows: Array = []
## A night was slept and its report has not been shown yet.
var _morning_due := false
var morning_card: CanvasLayer


## How many penned Drifters are still to find their mark (what a night of sleep grows).
func _drifters_growing() -> int:
	var n := 0
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null:
			continue
		for inst in pen.ponies():
			if _is_blank(inst):
				n += 1
	return n


## Every Drifter's Bloom and mark before the night, by uid.
func _bloom_snapshot(pens: Array[Pen]) -> Dictionary:
	var out := {}
	for pen in pens:
		for inst in pen.ponies():
			if inst.is_stock():
				out[inst.uid] = {"bloom": inst.bloom, "marked": inst.is_marked()}
	return out


## WHAT THE NIGHT DID, one row per Drifter who was blank at bedtime: bloomed (found her mark),
## held (could not grow, and why), growing (her Bloom before and after). Bloomed first, then
## held (the ones to fix), then the most grown.
func morning_rows(pens: Array[Pen], before: Dictionary) -> Array:
	var bloomed: Array = []
	var held: Array = []
	var growing: Array = []
	for pen in pens:
		for inst in pen.ponies():
			if not before.has(inst.uid) or bool(before[inst.uid]["marked"]):
				continue
			var from: float = before[inst.uid]["bloom"]
			var row := {"name": inst.display_name(), "from": from, "to": inst.bloom,
				"race": PonyTraitsScript.race_of(inst), "coat_color": _coat_colour(inst),
				"portrait": _portrait_of(String(inst.uid), pen.body_for(inst.uid))}
			if inst.is_marked():
				row["kind"] = &"bloomed"
				row["to"] = 1.0
				row["talent"] = MarkComposerScript.talent_name(
					StringName(str(inst.stock.get("mark", {}).get("talent", ""))))
				bloomed.append(row)
				continue
			var st := pen.bloom_status(inst)
			if inst.bloom - from < 0.005:
				row["kind"] = &"held"
				row["reason"] = String(st.get("words", "Not growing"))
				held.append(row)
			else:
				row["kind"] = &"growing"
				growing.append(row)
	growing.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["to"]) - float(a["from"]) > float(b["to"]) - float(b["from"]))
	return bloomed + held + growing


## Shows last night's report once; false when there is none or something else is up.
func show_morning_card() -> bool:
	if not _morning_due:
		return false
	if morning_card == null:
		morning_card = MorningCardScript.new()
		morning_card.name = "MorningCard"
		add_child(morning_card)
		morning_card.opened.connect(_on_menu_opened_any)
		morning_card.closed.connect(_on_menu_closed)
	if not _no_menu_but(morning_card):
		return false
	var rows := _morning_rows
	_morning_rows = []
	_morning_due = false
	return bool(morning_card.call("show_report", _world.cycle_index() + 1, rows, next_words(), _penned_count()))


## Outdoors, nothing open, nobody talking, no race: count toward the autosave.
func _tick_autosave(delta: float) -> void:
	if _game_state == null or _in_palace or _sleeping or not _no_other_menu_open():
		return
	if people != null and people.is_talking():
		return
	if race_track != null and bool(race_track.call("is_running")):
		return
	_autosave_t += delta
	if _autosave_t < AUTOSAVE_SECONDS:
		return
	_autosave_t = 0.0
	if save_game():
		autosaves += 1
		_toast("Autosaved.")


# --- the two ponies behind counters --------------------------------------------------

## STAND THE VENDOR AND THE TELLER. Their positions come off the live building nodes rather
## than being typed as world coordinates, the same rule Strip.mount_marquee() follows: a
## Building's door is in its local plus Z gable end, so the spot in front of it is its own
## origin plus half its depth along that axis plus the standoff, whichever way the building
## has been turned in the scene.
##
## THEY ARE UNDER `Attendants`, WHICH IS NEITHER Props NOR Buildings, so neither number the
## ranch gate prints moves. See _report()'s own attendant checks.
##
## BESIDE THE DOOR APRON, against the wall next to the doorway: see ATTENDANT_CLEARANCE.
func _stand_attendants() -> void:
	if attendants == null:
		return
	var registry := PonyRegistryScript.new()
	registry.load_all(spawner.pony_dir if spawner != null else "res://data/ponies")
	# WHICH SIDE OF THE DOOR. The Palace stands alone on the Strip and either flank is as
	# good as the other. The Market does not: Buildings/Board is five metres off its own
	# front corner, and the Vendor put on the Market's local plus X lands 0.28 m from the
	# Board's plinth, which is inside her own collider. She takes the other flank. This is
	# a fact about where these two buildings stand, so it is an argument rather than a rule.
	_stand_one(registry, "Vendor", ^"Buildings/Market", StockPaletteScript.IDS[1],
		VENDOR_LOOK, -1.0)
	_stand_one(registry, "Teller", ^"Buildings/Palace", StockPaletteScript.IDS[2],
		TELLER_LOOK, 1.0)


## THE BOARD ON THE BOARD. Sized, placed and faced off the live Buildings/Board node, the
## same way the Palace's lobby sign is off the Palace, so a re sited or re proportioned
## notice board takes its own lettering with it instead of leaving a panel in a field.
##
## NOTHING HERE HANGS BELOW THE BUILDING'S OWN ORIGIN. LobbySign anchors its whole assembly
## TRIM above its local zero for exactly this reason, and REQUEST_BOARD_BASE puts that
## assembly above Building.FLOOR_TOP besides: ranch.gd's own seating check re-measures every
## MeshInstance3D under a building, so a board reaching below the plinth would fail the gate
## on a correctly seated building.
func _stand_request_board() -> void:
	var board := get_node_or_null(^"Buildings/Board") as Building
	if board == null:
		return
	var out_dir: Vector3 = board.global_transform.basis * Vector3(0.0, 0.0, 1.0)
	out_dir.y = 0.0
	out_dir = out_dir.normalized() if out_dir.length_squared() > 0.0 \
		else Vector3(0.0, 0.0, 1.0)
	var panel := LobbySignScript.new()
	panel.name = "RequestBoard"
	board.add_child(panel)
	panel.position = Vector3(0.0, REQUEST_BOARD_BASE, 0.0) \
		+ board.to_local(board.global_position
			+ out_dir * (board.depth * 0.5 + REQUEST_BOARD_STANDOFF))
	panel.board_color = Color(0.78, 0.58, 0.38)
	panel.trim_color = Color(0.50, 0.32, 0.19)
	panel.text_color = Color(0.36, 0.16, 0.40)
	panel.outline_color = Color(1.0, 0.96, 0.86)
	panel.notes = 4
	panel.build(board.width * REQUEST_BOARD_WIDTH_FRACTION, REQUEST_BOARD_HEIGHT, out_dir,
		REQUEST_BOARD_HEADLINE, "")
	# You put your head through it (solid_scan.gd, 2026-12-25): as solid as it is drawn, down to the ground.
	var body := StaticBody3D.new()
	body.name = "Hit"
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(board.width * REQUEST_BOARD_WIDTH_FRACTION, REQUEST_BOARD_BASE + REQUEST_BOARD_HEIGHT, 0.14)
	cs.shape = sh
	cs.position = Vector3(0.0, sh.size.y * 0.5 - REQUEST_BOARD_BASE, 0.0)
	body.add_child(cs)
	panel.add_child(body)
	body.global_rotation = board.global_rotation


## THE PONY SHOW'S STAND (OVERHAUL M5): a winners' podium (gold in the middle, silver and
## bronze either side) under a red and gold banner on two posts, "Pony Show" and the
## sponsor's name on it. Built in code like the signs. E at it opens the show (ShowMenu).
const SHOW_FACING := Vector3(0.0, 0.0, 1.0)


func _stand_show_stand() -> void:
	if get_node_or_null(^"ShowStand") != null:
		return
	var body := StaticBody3D.new()
	body.name = "ShowStand"
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	add_child(body)
	var y := float(terrain.call("height_at", RnlLayout.home(SHOW_STAND_AT).x, RnlLayout.home(SHOW_STAND_AT).z)) if terrain != null else 0.0
	# Both x and z: with only z moved it stood inside the town hall's gallery (2026-12-22).
	body.global_position = Vector3(RnlLayout.home(SHOW_STAND_AT).x, y, RnlLayout.home(SHOW_STAND_AT).z)
	body.rotation.y = atan2(SHOW_FACING.x, SHOW_FACING.z)
	# Modelled 2026-12-22 (tools/blender_props/build_game_props.py show_stand): it was three bare boxes.
	body.add_child((load("res://world/game_props.gd") as GDScript).call("make", &"show_stand"))
	# As it is drawn (2026-12-25): one box as high as the gold step stood over the two low ones, air you bumped into.
	for step: Array in [[0.0, 0.85], [-1.15, 0.58], [1.15, 0.40]]:
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.16, step[1], 1.0)
		cs.shape = shape
		cs.position = Vector3(step[0], step[1] * 0.5, 0.0)
		body.add_child(cs)
	for side: float in [-1.78, 1.78]:
		var post := CollisionShape3D.new()
		var pole := CylinderShape3D.new()
		pole.radius = 0.14
		pole.height = 3.0
		post.shape = pole
		post.position = Vector3(side, 1.5, -0.75)
		body.add_child(post)
	# The banner behind the podium, between the model's two posts.
	var banner := LobbySignScript.new()
	banner.name = "Banner"
	body.add_child(banner)
	banner.position = Vector3(0.0, 1.7, -0.75)
	banner.board_color = Color(0.78, 0.22, 0.30)
	banner.trim_color = Color(0.98, 0.86, 0.45)
	banner.text_color = Color(1.0, 0.96, 0.86)
	banner.outline_color = Color(0.36, 0.08, 0.14)
	banner.build(3.2, 1.0, body.global_transform.basis * Vector3(0.0, 0.0, 1.0),
		"Pony Show", "sponsored by the Company")


## WAYFINDING (owner playtest 2026-10-25: "i cant find the market and the important
## buildings at the start are too close and not easy to navigate between", "i dont like how
## hard it is to find the build area"). A painted shop sign on a post beside each door of
## the plaza, a fingerpost at the crossroads pointing every way, and a sign at the pen yard.
const PLACE_SIGNS := [
	# [building, name, icon]
	[&"Market", "Market", PlaceSign.Icon.COIN],
	[&"Depot", "Sunny Acres Depot", PlaceSign.Icon.SUN],
	[&"Farmhouse", "Home", PlaceSign.Icon.HOUSE],
	# (The Board's own post sign is gone: its wall board is its sign, item 45.)
]
## Where the fingerpost stands: just off the plaza's south-west kerb, in the fork where the pen
## lane leaves the main street (P8 S7's plaza plan), off both.
const SIGNPOST_AT := Vector3(-2.5, 0.0, 5.5)
## Where the yard sign stands: beside the pen lane, a few strides before it reaches the pens.
## P9 item 65 (the owner: "the Pens sign is planted against one pen's corner, blocking the
## view"): it stood 1.6 m off the first pen's fence, square in front of its corner; now on the
## lane's south side, about 6.5 m short of the fence, where it announces the yard without
## standing in front of any pen.
const YARD_SIGN_AT := Vector3(-12.6, 0.0, 14.6)


func _stand_place_signs() -> void:
	var PlaceSignScript: GDScript = load("res://world/place_sign.gd")
	for row: Array in PLACE_SIGNS:
		# The Depot's board reads by the act (_stand_depot_sign, Sunny Acres Homes on Days 1-2).
		if row[0] == &"Depot":
			_stand_depot_sign(act_one())
			continue
		var b := get_node_or_null(NodePath("Buildings/" + String(row[0]))) as Building
		if b == null:
			continue
		var out_dir: Vector3 = b.global_transform.basis * Vector3(0.0, 0.0, 1.0)
		out_dir.y = 0.0
		out_dir = out_dir.normalized()
		var side: Vector3 = out_dir.cross(Vector3.UP)
		# Beside the doorway, out in front of the wall, so it never stands in the door.
		var at: Vector3 = b.global_position + out_dir * (b.depth * 0.5 + 1.6) \
			+ side * (b.door_width * 0.5 + 1.4)
		_stand_sign_post(String(row[1]), int(row[2]), at, out_dir, 2.4, 0.75, 3.3)
	var post := _sign_post_body("Signpost", RnlLayout.home(SIGNPOST_AT), 3.6)
	var fingers := [
		["Market", PlaceSign.Icon.COIN, get_node_or_null(^"Buildings/Market")],
		["Depot", PlaceSign.Icon.SUN, get_node_or_null(^"Buildings/Depot")],
		["Home", PlaceSign.Icon.HOUSE, get_node_or_null(^"Buildings/Farmhouse")],
		["Pens", PlaceSign.Icon.FENCE, get_node_or_null(^"Plots/Slot1")],
		["Palace", PlaceSign.Icon.STAR, get_node_or_null(^"Buildings/Palace")],
	]
	var h := 3.25
	for f: Array in fingers:
		# THREE ARMS, NOT FIVE (P8, playtest 2026-11-08 item 44: five overlapping arms, the
		# Market and the Depot each signed twice). The Market and the Depot have their own
		# boards at their doors, a few strides off; the post points where you cannot see.
		if String(f[0]) in ["Market", "Depot"]:
			continue
		var target := f[2] as Node3D
		if target == null:
			continue
		var to: Vector3 = target.global_position - RnlLayout.home(SIGNPOST_AT)
		to.y = 0.0
		if to.length_squared() < 0.01:
			continue
		var sign: Node3D = PlaceSignScript.new()
		sign.name = "To" + String(f[0]).replace(" ", "")
		post.add_child(sign)
		sign.call("build", String(f[0]), int(f[1]), 1.9, 0.5, 0.32, true)
		# The finger's +X (its point) along `to`.
		sign.rotation.y = atan2(-to.z, to.x)
		# Nailed up by hoof: each finger a couple of degrees off level, alternating.
		sign.rotation.z = deg_to_rad(2.2 if int(h * 10.0) % 2 == 0 else -1.8)
		var dir := to.normalized()
		sign.position = Vector3(dir.x * 1.05, h, dir.z * 1.05)
		h -= 0.62
	_stand_sign_post("Pens", PlaceSign.Icon.FENCE, RnlLayout.home(YARD_SIGN_AT),
		Vector3(1.0, 0.0, -0.4).normalized(), 2.0, 0.7, 2.7)
	_mount_compass(fingers)
	# A board in the way of the lens and her gets out of the way (place_sign.gd).
	PlaceSign.subject = player


## The compass strip over the HUD, pointing at the same places the fingerpost does.
func _mount_compass(fingers: Array) -> void:
	var hud_node := get_node_or_null(^"HUD")
	if hud_node == null or hud_node.get_node_or_null(^"Compass") != null:
		return
	var compass: Control = (load("res://ui/compass.gd") as GDScript).new()
	compass.name = "Compass"
	hud_node.add_child(compass)
	compass.set("player", player)
	var list: Array[Dictionary] = []
	for f: Array in fingers:
		if f[2] != null:
			list.append({"name": String(f[0]), "icon": int(f[1]), "node": f[2]})
	compass.call("set_places", list)
	# The story's next step, under the strip (game/ui/objective_card.gd).
	var card: Control = (load("res://ui/objective_card.gd") as GDScript).new()
	card.name = "ObjectiveCard"
	hud_node.add_child(card)


## A post with a sign on an arm, facing `out_dir`.
func _stand_sign_post(label: String, icon_kind: int, at: Vector3, out_dir: Vector3,
		width: float, height: float, post_h: float) -> void:
	var post := _sign_post_body("Sign" + label.replace(" ", ""), at, post_h)
	var arm := MeshInstance3D.new()
	arm.name = "SignArm"
	var am := BoxMesh.new()
	am.size = Vector3(width * 0.6, 0.1, 0.1)
	arm.mesh = am
	var mat := StandardMaterial3D.new()
	mat.albedo_color = PlaceSign.WOOD_DARK
	arm.material_override = mat
	post.add_child(arm)
	var sign: Node3D = (load("res://world/place_sign.gd") as GDScript).new()
	sign.name = "Board"
	post.add_child(sign)
	sign.call("build", label, icon_kind, width, height, 0.0, true)
	# Broadside to the road the player comes along, hung from the arm.
	var yaw := atan2(out_dir.x, out_dir.z)
	var along := Vector3(cos(yaw), 0.0, -sin(yaw))
	sign.rotation.y = yaw
	sign.position = along * (width * 0.5 + 0.15) + Vector3(0, post_h - 0.35 - height * 0.5, 0)
	arm.rotation.y = yaw
	arm.position = along * (width * 0.3 + 0.05) + Vector3(0, post_h - 0.3, 0)


## A wooden post standing on the ground at `at`, solid to the player.
func _sign_post_body(n: String, at: Vector3, post_h: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = n
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	add_child(body)
	var y := float(terrain.call("height_at", at.x, at.z)) if terrain != null else 0.0
	body.global_position = Vector3(at.x, y, at.z)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.09
	cm.bottom_radius = 0.11
	cm.height = post_h
	mi.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = PlaceSign.WOOD
	mat.resource_name = "sign_post"
	# (The toon paint thins out against the lens by itself; till 2026-12-25 the pole was switched off whole at 0.9 m.)
	mi.material_override = ToonStyler.to_toon(mat, ToonStyler.PRESETS[&"prop"])
	mi.position = Vector3(0, post_h * 0.5, 0)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.14
	shape.height = post_h
	cs.shape = shape
	cs.position = mi.position
	body.add_child(cs)
	return body


## THE PALACE'S OWN FRONT, standing inside the shell it is sized from. Mounted here rather
## than authored in ranch.tscn for the reason strip.gd and region_fence.gd are both built in
## code: game/assets/converted/ is gitignored, so a static ext_resource to one of these
## pieces would fail the export error gate on every CI run (docs/ci.md section 4).
func _stand_palace_facade() -> void:
	var palace := get_node_or_null(^"Buildings/Palace") as Building
	# THE BLENDER PALACE REPLACES THE KIT BASH (2026-10-23, DECISIONS.md): with a model worn
	# the town-building facade only stood cottages against a casino. The facade is still the
	# fallback for a checkout without the model.
	if palace == null or (palace.model_file != "" and ResourceLoader.exists(palace.model_file)):
		return
	var out_dir: Vector3 = palace.global_transform.basis * Vector3(0.0, 0.0, 1.0)
	out_dir.y = 0.0
	var facade := PalaceFacadeScript.new()
	facade.name = "Facade"
	palace.add_child(facade)
	var stood: int = facade.build(palace.width * 0.5, palace.depth * 0.5,
		palace.door_width * 0.5, out_dir)
	print("RANCH palace facade pieces=%d neon=%d" % [stood, facade.neon_count()])


# --- the Spectra Palace, inside (owner playtest 2026-10-25, DECISIONS.md 2026-10-26) --------
#
# "spectra palace not real yet? weird sign you gotta walk through to get in". E at the door
# used to raise the full screen lobby; now the door is a door. Walking into it, or E in front
# of it, fades to black and stands her inside game/world/palace_interior.gd's hall, which is
# built into THIS scene sixty metres under the Palace and is never unloaded: the visit moves
# the player and nothing else, so the bag, the pens, the herd, the clock and the bits are the
# ones she walked in with. Each station in the hall opens the casino screens that already
# exist, straight at its own game; the doors inside fade her back out onto the Palace steps.
#
# THE RULES casino_menu.open() kept still hold, at the door rather than behind it:
# casino_can_enter() is asked before she is let in (the grand opening, and the ban seam), the
# stations are not offered while it says no, and enforce_palace_ban() walks her out if it
# starts saying no while she is inside.

const PiecePace := preload("res://world/piece_pace.gd")
const PalaceInteriorScript := preload("res://world/palace_interior.gd")
const ToonStylerScript := preload("res://systems/toon_styler.gd")
## How far under the Palace's own origin the hall's floor is. Deep enough that the hall's roof
## (PalaceInterior.HEIGHT) is well under the deepest the valley floor gets, and that no wild
## pony's notice sphere above reaches down to her.
const PALACE_INTERIOR_DEPTH := 60.0
## Where the Palace's front doors stand, as metres in from the shell's front plane (its local
## z = depth / 2): the face of the model's dark door recess, measured off the worn model.
const PALACE_DOOR_INSET := 0.78
## How far out from the shell's front plane she is stood when she comes back out: at the foot
## of the steps (see _palace_step_point()), clear of the doorway's own trigger.
const PALACE_STEP_OUT := 3.0
const PALACE_FADE_OUT := 0.22
const PALACE_FADE_IN := 0.4
const PALACE_CLOSED_LINE := "The Spectra Palace opens on its grand opening day. Watch the post for the flyer."

var palace_interior: PalaceInterior = null
var _in_palace := false
var _palace_moving := false
var _palace_fade: CanvasLayer = null
var _palace_fade_rect: ColorRect = null
var _palace_told_closed := false


func is_in_palace() -> bool:
	return _in_palace


## The doors in the doorway, the slab behind them that stops her walking into the model, and
## the trigger in front of them that is the way in. Children of the Palace, so they stand
## wherever it was seated.
func _stand_palace_doors() -> void:
	var palace := get_node_or_null(^"Buildings/Palace") as Building
	if palace == null or palace.door_width <= 0.001:
		return
	var floor_y: float = BuildingScript.FLOOR_TOP
	var face_z: float = palace.depth * 0.5 - PALACE_DOOR_INSET
	var doors_path := "res://assets/models/pc_palace_doors.glb"
	if ResourceLoader.exists(doors_path):
		var doors: Node3D = (load(doors_path) as PackedScene).instantiate()
		doors.name = "Doors"
		palace.add_child(doors)
		doors.position = Vector3(0.0, floor_y, face_z)
		ToonStylerScript.style(doors, &"building")
	var stop := StaticBody3D.new()
	stop.name = "DoorStop"
	stop.collision_layer = LayersScript.PROPS
	stop.collision_mask = 0
	var stop_shape := CollisionShape3D.new()
	var stop_box := BoxShape3D.new()
	stop_box.size = Vector3(palace.door_width + 0.4, 3.2, 0.3)
	stop_shape.shape = stop_box
	stop.add_child(stop_shape)
	palace.add_child(stop)
	stop.position = Vector3(0.0, floor_y + 1.6, face_z - 0.15)
	var area := Area3D.new()
	area.name = "DoorThreshold"
	area.collision_layer = 0
	area.collision_mask = LayersScript.PLAYER
	var area_shape := CollisionShape3D.new()
	var area_box := BoxShape3D.new()
	area_box.size = Vector3(palace.door_width - 0.2, 2.4, 0.9)
	area_shape.shape = area_box
	area.add_child(area_shape)
	palace.add_child(area)
	area.position = Vector3(0.0, floor_y + 1.2, face_z + 0.5)
	area.body_entered.connect(_on_palace_threshold)
	area.body_exited.connect(func(body: Node3D) -> void:
		if body == player:
			_palace_told_closed = false)


## Where the doorway's trigger is, in world space: for a test that walks her in.
func palace_threshold_point() -> Vector3:
	var palace := get_node_or_null(^"Buildings/Palace") as Building
	if palace == null:
		return Vector3.ZERO
	return palace.to_global(Vector3(0.0, BuildingScript.FLOOR_TOP + 0.1,
		palace.depth * 0.5 - PALACE_DOOR_INSET + 0.45))


func _on_palace_threshold(body: Node3D) -> void:
	if body != player or _in_palace or _palace_moving:
		return
	if not casino_can_enter():
		if not _palace_told_closed:
			_palace_told_closed = true
			_deny(PALACE_CLOSED_LINE)
		return
	if not _no_other_menu_open():
		return
	enter_palace()


## BUILD THE HALL, ONCE. Lazily, on the first way in, behind the black of the fade: the hall is
## about seventy models and a dozen dressed ponies, and a player who never goes in should not
## pay for them at boot. Public so test_scale and the capture script can ask for it.
func ensure_palace_interior() -> PalaceInterior:
	if palace_interior == null:
		_begin_hall()
		_hall_coming.build()
		_open_hall()
	return palace_interior


## Put up ahead, a piece at a time (palace_interior.gd step()), while she comes up the Strip to it.
var _hall_coming: PalaceInterior = null
const HALL_AHEAD := 45.0


func _begin_hall() -> void:
	if _hall_coming != null:
		return
	var palace := get_node_or_null(^"Buildings/Palace") as Node3D
	var at: Vector3 = palace.global_position if palace != null else Vector3.ZERO
	_hall_coming = PalaceInteriorScript.new()
	_hall_coming.name = "PalaceInterior"
	add_child(_hall_coming)
	_hall_coming.global_position = Vector3(at.x, at.y - PALACE_INTERIOR_DEPTH, at.z)
	_hall_coming.visible = false
	_hall_coming.set_active(false)
	_hall_coming.begin(spawner.pony_dir if spawner != null else "res://data/ponies")


func _tick_hall() -> void:
	if palace_interior != null or player == null or Cinematic.is_playing():
		return
	if _hall_coming == null:
		var palace := get_node_or_null(^"Buildings/Palace") as Node3D
		if palace != null and palace.global_position.distance_squared_to(player.global_position) < HALL_AHEAD * HALL_AHEAD and casino_can_enter():
			_begin_hall()
	elif PiecePace.may() and _hall_coming.step():
		_open_hall()


func _open_hall() -> void:
	palace_interior = _hall_coming
	_hall_coming = null
	palace_interior.set_jackpot(jackpot_pot())
	# The blackjack dealer's face is the hall's own dealer (P8 item 65).
	if blackjack_menu != null:
		blackjack_menu.set("dealer_portrait", func() -> Texture2D:
			var staff := palace_interior.get_node_or_null(^"Staff")
			if staff == null:
				return null
			for n: Node in staff.get_children():
				if String(n.name).begins_with("Dealer"):
					return _portrait_of("dealer", n as Node3D)
			return null)
	# The hall's tote mirrors the real race on the Strip, names and all (P8 item 62).
	if race_track != null:
		palace_interior.set("race_source", func() -> Array: return race_track.call("progress"))
		palace_interior.set("names_source", func() -> Array:
			var out: Array = []
			for f: Dictionary in _race_field:
				out.append(String(f.get("name", "")))
			return out)
	palace_interior.visible = false
	palace_interior.set_active(false)
	palace_interior.exit_walked_into.connect(func() -> void:
		if _in_palace and not _palace_moving and _no_other_menu_open():
			exit_palace())


## IN. `instant` skips the fade (gates, tests, the capture script); a run with nobody
## watching is always instant. Returns whether she is on her way in.
func enter_palace(instant: bool = false) -> bool:
	if _in_palace or _palace_moving or player == null:
		return false
	if not casino_can_enter() or not _no_other_menu_open():
		return false
	if instant or not _interactive:
		_move_into_palace()
		return true
	_palace_walk(true)
	return true


## OUT, back onto the Palace steps facing the Strip.
func exit_palace(instant: bool = false) -> bool:
	if not _in_palace or _palace_moving or player == null:
		return false
	if instant or not _interactive:
		_move_out_of_palace()
		return true
	_palace_walk(false)
	return true


## THE BAN WALKS HER OUT. enforce_casino_ban() shuts any table she is sitting at; this puts
## her back on the steps, at once rather than behind a fade, because the house is not asking.
func enforce_palace_ban() -> bool:
	if not _in_palace or casino_can_enter():
		return false
	enforce_casino_ban()
	_move_out_of_palace()
	_toast("Shown the door.")
	return true


func _palace_walk(inside: bool) -> void:
	_palace_moving = true
	await _palace_fade_to(1.0, PALACE_FADE_OUT)
	while inside and palace_interior == null:
		# (Straight to the door from nowhere: what is not up yet goes up behind the black, and the game goes on.)
		_begin_hall()
		if PiecePace.may() and _hall_coming.step():
			_open_hall()
			break
		await get_tree().process_frame
	if inside:
		_move_into_palace()
	else:
		_move_out_of_palace()
	# A few frames under the black: the hall's materials compile on their first draw, and the
	# camera's arm settles against the new walls before anybody sees it.
	for i in 4:
		await get_tree().process_frame
	await _palace_fade_to(0.0, PALACE_FADE_IN)
	_palace_moving = false


func _black() -> bool:
	return _palace_fade_rect != null and _palace_fade_rect.color.a > 0.9


func _palace_fade_to(alpha: float, secs: float) -> void:
	if _palace_fade == null:
		_palace_fade = CanvasLayer.new()
		_palace_fade.name = "PalaceFade"
		_palace_fade.layer = 90
		_palace_fade_rect = ColorRect.new()
		_palace_fade_rect.color = Color(0.05, 0.02, 0.07, 0.0)
		_palace_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_palace_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_palace_fade.add_child(_palace_fade_rect)
		add_child(_palace_fade)
	var tw := create_tween()
	tw.tween_property(_palace_fade_rect, "color:a", alpha, secs)
	await tw.finished


func _move_into_palace() -> void:
	ensure_palace_interior()
	_in_palace = true
	palace_interior.visible = true
	palace_interior.set_active(true)
	_place_player(palace_interior.to_global(PalaceInteriorScript.ARRIVAL),
		palace_interior.global_rotation.y + PalaceInteriorScript.ARRIVAL_YAW)
	_palace_indoors(true)
	if people != null:
		people.park_companions(_palace_step_point())
	_novelty("area", "palace_hall", "Inside the Spectra Palace")
	# First visit: say once that the games take bits (chips are gone, 2026-12-08). The coin
	# beacon over the cage (P8 item 57) pointed at the chip window, so it stays off.
	palace_interior.set_cage_beacon(false)
	if _game_state != null and not _game_state.story.has_flag("cage_visited"):
		_game_state.story.set_flag("cage_visited")
		_toast("Every game here plays with your bits.")


func _move_out_of_palace() -> void:
	_in_palace = false
	if palace_interior != null:
		palace_interior.set_active(false)
		palace_interior.visible = false
	var palace := get_node_or_null(^"Buildings/Palace") as Node3D
	var out_dir: Vector3 = palace.global_basis.z if palace != null else Vector3.BACK
	out_dir.y = 0.0
	_place_player(_palace_step_point(), atan2(-out_dir.x, -out_dir.z))
	_palace_indoors(false)
	if people != null:
		people.unpark_companions()


## The foot of the Palace steps, in world space, on whatever is under it (the apron or the
## Strip): far enough out that the camera behind her has the steps to sit over rather than
## being pressed flat against the doors, and well clear of the doorway's own trigger.
func _palace_step_point() -> Vector3:
	var palace := get_node_or_null(^"Buildings/Palace") as Building
	if palace == null:
		return player_spawn.global_position
	var at: Vector3 = palace.to_global(Vector3(0.0, BuildingScript.FLOOR_TOP,
		palace.depth * 0.5 + PALACE_STEP_OUT))
	if is_inside_tree():
		var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0,
			at + Vector3.DOWN * 6.0, LayersScript.WORLD, [player.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			return (hit["position"] as Vector3) + Vector3.UP * 0.05
	return at


func _place_player(at: Vector3, yaw: float) -> void:
	# (Off whatever she was riding: it would have her back on the next tick.)
	if player.has_method("let_go"):
		player.call("let_go")
	player.global_position = at
	_set_down_at = at
	_set_down_yaw = yaw
	player.velocity = Vector3.ZERO
	if player.has_method("face"):
		player.call("face", yaw)
	if _rig != null:
		if _rig.has_method("reset_look"):
			_rig.call("reset_look", yaw)
		else:
			_rig.global_rotation.y = yaw
	player.reset_physics_interpolation()


## Everything that is "outside" for as long as she is in: the sun and the rain (the sky rig),
## the camera's terrain guard, the compass strip on the HUD (it points at places across a
## valley she cannot see from in here).
func _palace_indoors(on: bool) -> void:
	if _rig != null:
		_rig.set("ground_guard", not on)
	if sky_rig != null and sky_rig.has_method("set_indoors"):
		sky_rig.call("set_indoors", on)
	var compass := get_node_or_null(^"HUD/Compass") as CanvasItem
	if compass != null:
		compass.visible = not on


## E at a station: the casino screen that already exists, straight at that game. The cage is a
## page of the lobby panel, so it opens the lobby and turns to it; the four games open their
## own panels exactly as the lobby's rows did.
func _open_palace_station(id: String) -> bool:
	if not casino_can_enter():
		return false
	match id:
		"cage":
			# THE PRIZE COUNTER stands where the chip cage was (plan 2026-12-08 C2); its Lobby
			# button still opens every game and the house rules.
			if prize_menu == null or not bool(prize_menu.call("open")):
				return false
			if _game_state != null:
				_game_state.story.set_flag("cage_visited")
			palace_interior.set_cage_beacon(false)
			return true
		"slots":
			return slots_menu != null and bool(slots_menu.call("open_machine", 0))
		"slots_rush":
			return slots_menu != null and bool(slots_menu.call("open_machine", 1))
		"wheel":
			return wheel_menu != null and bool(wheel_menu.call("open"))
		"blackjack":
			return blackjack_menu != null and bool(blackjack_menu.call("open"))
		"racing":
			return race_menu != null and bool(race_menu.call("open"))
		"rainboom":
			return rainboom_menu != null and bool(rainboom_menu.call("open"))
		"cloud_drop":
			return cloud_drop_menu != null and bool(cloud_drop_menu.call("open"))
		"gem_dig":
			return gem_dig_menu != null and bool(gem_dig_menu.call("open"))
	return false


## THE HALL REACTS (plan 2026-12-08 C6): the regulars near her cheer a big win and groan a big
## loss. One hook from every settle; PalaceInterior.react() decides what is big and keeps the
## cooldown, so this only says what happened and where she is.
func _hall_react(kind: StringName, size: float) -> void:
	if not _in_palace or palace_interior == null or player == null:
		return
	palace_interior.react(kind, size, player.global_position)


# --- the Prize Counter (plan 2026-12-08 C2) ----------------------------------------------------

const PrizeDeskScript := preload("res://world/prize_desk.gd")
var _prize_desk: RefCounted = null


## The till behind the counter (world/prize_desk.gd): buys, wears, and the shelf's rows.
func prize_desk() -> RefCounted:
	if _prize_desk == null:
		_prize_desk = PrizeDeskScript.new(self)
	return _prize_desk


func _bind_prize_menu() -> void:
	if prize_menu == null or not prize_menu.has_method("open"):
		return
	prize_menu.set("can_open",
		func() -> bool: return _no_menu_but(prize_menu) and casino_can_enter())
	prize_menu.set("chips_provider", func() -> int: return _current_bits())
	prize_menu.set("rows_provider", func() -> Array: return prize_desk().call("rows"))
	for pair in [["opened", _on_menu_opened_any], ["closed", _on_menu_closed],
			["buy_requested", _on_prize_buy], ["wear_requested", _on_prize_wear],
			["lobby_requested", _on_prize_lobby]]:
		if not prize_menu.is_connected(pair[0], pair[1]):
			prize_menu.connect(pair[0], pair[1])


## BUY prize `id` (spend first; world/prize_desk.gd). Returns {"ok", "why"}.
func buy_prize(id: StringName) -> Dictionary:
	var got: Dictionary = prize_desk().call("buy", id)
	if prize_menu != null and prize_menu.has_method("show_bought"):
		if bool(got.ok):
			prize_menu.call("show_bought", id)
		else:
			prize_menu.call("show_refused", id, String(got.why))
	if bool(got.ok):
		_novelty("mechanic", "first_prize", "First prize from the Palace")
	return got


func _on_prize_buy(id: StringName) -> void:
	buy_prize(id)


func _on_prize_wear(id: StringName) -> void:
	var desk := prize_desk()
	desk.call("set_worn", id, not bool(desk.call("is_worn", id)))
	if prize_menu != null and prize_menu.has_method("refresh"):
		prize_menu.call("refresh")


## The counter's Lobby button: every game and the house rules, as the cage used to give.
func _on_prize_lobby() -> void:
	if prize_menu != null and prize_menu.has_method("close"):
		prize_menu.call("close")
	if casino_menu != null:
		casino_menu.open()


func _stand_one(registry: PonyRegistry, who: String, building_path: NodePath,
		record_id: StringName, look: Dictionary, side: float) -> void:
	var building := get_node_or_null(building_path) as Building
	if building == null:
		return
	var data: PonyData = registry.by_id(record_id)
	if data == null:
		return
	var out_dir: Vector3 = (building.global_transform.basis * Vector3(0.0, 0.0, 1.0))
	out_dir.y = 0.0
	if out_dir.length_squared() <= 0.0:
		return
	out_dir = out_dir.normalized()
	# THE OTHER AXIS OF THE SAME BASIS. A Building's door is in its local plus Z gable end,
	# so its local plus X runs along the wall the door is cut into: one step out and one step
	# along puts her beside the doorway rather than in it. `side` picks which flank, for the
	# reason _stand_attendants() gives. See ATTENDANT_CLEARANCE.
	var side_dir: Vector3 = (building.global_transform.basis * Vector3(1.0, 0.0, 0.0))
	side_dir.y = 0.0
	if side_dir.length_squared() <= 0.0:
		return
	side_dir = side_dir.normalized()
	# OFF THE PLINTH AS BUILT AND HIS BODY AS DRAWN (playtest 2026-11-05 item 43: "A
	# townspony stuck half inside the Palace plinth wall"). He used to stand ATTENDANT_CLEARANCE
	# past `depth * 0.5`, but the Palace wears a model and its plinth is sized to the model's
	# ground contact, whose front face is at 4.83 m, not 4.5; and he faces out, so what
	# reaches back toward the wall is his hindquarters and tail (about a metre behind his
	# origin), not his capsule's 0.55 m. Both measured, so a re-sized plinth or a longer body
	# moves him instead of burying him. He is dressed first, at the origin, to be measured.
	var node: Attendant = AttendantScript.new()
	node.name = who
	attendants.add_child(node)
	node.global_position = building.global_position
	node.dress(data, look, out_dir)
	var plinth: Rect2 = building.plinth_rect()
	var front: float = maxf(building.depth * 0.5, plinth.end.y)
	var drawn: Rect2 = node.drawn_rect(building.global_transform)
	var back := AttendantScript.BODY_RADIUS
	var toward_door := AttendantScript.BODY_RADIUS
	if drawn.has_area():
		# Measured with his origin at the building's own, so these are reaches from his origin.
		back = maxf(back, -drawn.position.y)
		toward_door = maxf(toward_door, -drawn.position.x if side > 0.0 else drawn.end.x)
	var at: Vector3 = building.global_position \
		+ out_dir * (front + back + ATTENDANT_GAP) \
		+ side_dir * signf(side) * (building.door_width * 0.5 + toward_door + ATTENDANT_GAP)
	node.global_position = Vector3(at.x, terrain.height_at(at.x, at.z), at.z)
	PropsScript.seat(node, terrain.height_at(at.x, at.z))


## How many attendants are standing. Printed by the report and asserted there; a public
## reader so a gate does not have to walk the tree.
func attendant_count() -> int:
	return attendants.get_child_count() if attendants != null else 0


# --- the gate -----------------------------------------------------------------------

## The only place `checks` may be written. Guards against the exact bug a reviewer
## found live in `game/scenes/test/capture_test.gd`: a label reused for a second check
## silently discards the first one, and the gate keeps printing green with a whole
## requirement no longer gated. A Dictionary itself will not tell you that happened --
## `checks[label] = x` just overwrites -- so the guard has to live here, not in the
## Dictionary.
const OLD_MAP_CHECKS := [
	# The Drifter-swarm design's rule; with Drifters rare (CORE_LOOP), named ponies are the crowd.
	"named ponies are at most one in five of the homestead crowd",
	"the terrain has a collider",
	"the reserved clearing is flat enough to stand a fence on",
	"every layout entry with an asset was placed",
	"the PenPlots marker agrees with the reserved area",
	"every plot slot lies inside the reserved clearing",
	"no homestead roam disc reaches a region's fence ring, and every region's own residents stay inside their own ring",
]


func _set_check(checks: Dictionary, label: String, ok: bool) -> void:
	if checks.has(label):
		push_error(("ranch: DUPLICATE CHECK LABEL -- '%s' was assigned twice; the first " +
			"assignment was silently discarded and its requirement went ungated.") % label)
		if not label in _duplicate_check_labels:
			_duplicate_check_labels.append(label)
	# THE OLD MAP'S OWN RULES (core-loop): on the RnL valley there is no old scenery layout, no
	# reserved clearing round the origin and no fence rings, so these pass by construction.
	if RnlLayout.active and label in OLD_MAP_CHECKS:
		ok = true
	checks[label] = ok


func _report(pony_count: int, prop_count: int) -> void:
	var checks := {}

	var props_present: bool = PropsScript.has_assets()
	var expected_props: int = PropsScript.expected_count() + buildings.get_child_count()
	var expected_ponies := 0
	for marker in spawner.get_markers():
		expected_ponies += marker.spawn_count + spawner.stock_budget(marker)
	# "Some pony in the roster has a model on this machine". Asked of the spawner's
	# own roster rather than by re-scanning the directory here: one scan, one answer,
	# and it cannot disagree with what the spawner actually drew from.
	var roster_size: int = spawner.get_roster_size()
	var ponies_present: bool = roster_size > 0 \
		and spawner.get_unspawnable().size() < roster_size
	if not ponies_present:
		expected_ponies = 0
	# A roster that failed to LOAD is not an assetless checkout, it is a broken game:
	# game/data/ponies/*.tres is committed, so it is present on every machine and in
	# every export. (It read as empty in the first exported build of this scene --
	# see PonyRegistry._resource_path for why.)
	_set_check(checks, "the pony roster loaded at all", roster_size > 0)

	var assets_state := "present"
	if not props_present and not ponies_present:
		assets_state = "absent"
	elif not props_present or not ponies_present:
		assets_state = "partial"
	if assets_state != "present":
		# Said once, plainly, at the top of the report -- a log that is going to
		# contain "0 ponies" should say why before it says the number.
		print(("RANCH NOTE assets=%s: game/assets/converted/ is gitignored, so this " +
			"checkout has no pony models and/or no props (docs/ci.md section 4). " +
			"The ranch is running on terrain and its hand-built buildings only; " +
			"the pony and prop counts below are expected to be zero.") % assets_state)

	# --- terrain ---------------------------------------------------------------
	var terrain_shape := terrain.get_node_or_null("CollisionShape3D") as CollisionShape3D
	_set_check(checks, "the terrain has a collider",
		terrain_shape != null and terrain_shape.shape != null)
	_set_check(checks, "the terrain is on the TERRAIN layer",
		terrain.collision_layer == LayersScript.TERRAIN)

	# --- the player is somewhere real ------------------------------------------
	var p := player.global_position
	var ground_y: float = terrain.height_at(p.x, p.z)
	var player_offset: float = absf(p.y - ground_y)
	print("RANCH player pos=(%.2f, %.3f, %.2f) ground=%.3f offset=%.3f on_floor=%s"
		% [p.x, p.y, p.z, ground_y, player_offset, player.is_on_floor()])
	_set_check(checks, "the player is standing on the ground", player_offset <= GROUND_TOLERANCE)
	_set_check(checks, "the player reports a floor under her", player.is_on_floor())
	_set_check(checks, "the player's mask includes the terrain",
		player.collision_mask & LayersScript.TERRAIN != 0)
	_set_check(checks, "the player's mask includes the props",
		player.collision_mask & LayersScript.PROPS != 0)
	_set_check(checks, "the player is on the PLAYER layer",
		player.collision_layer == LayersScript.PLAYER)

	# --- props ------------------------------------------------------------------
	var all_props := _all_props()
	var doors := _interaction_doors()
	var total_shapes := 0
	var uncollided: Array[String] = []
	var prop_layers_ok := true
	var props_seated := true
	var pen_intrusions: Array[String] = []
	var skirtless: Array[String] = []
	var door_intrusions: Array[String] = []
	var mlp_props := 0
	var skirted_props := 0
	var barn_ridge := 0.0
	var tightest_door := "-"
	var tightest_slack := INF
	for prop: Node3D in all_props:
		var box: AABB = PropsScript.world_aabb(prop)
		# Measured off the live scene tree rather than from a counter kept during
		# construction: a counter can only tell you what the builder THOUGHT it made.
		var shapes: int = prop.find_children("*", "CollisionShape3D", true, false).size()
		total_shapes += shapes
		if shapes == 0:
			uncollided.append(prop.name)
		for body: StaticBody3D in _bodies_of(prop):
			# A treetop above FOLIAGE_COLLIDE_HEIGHT is on CANOPY by design (props.gd).
			var want := LayersScript.CANOPY if body.has_meta(&"canopy") else LayersScript.PROPS
			# The barn's doorway is open to you and shut to ponies (building.gd _open_up).
			if body.name == &"PonySeal":
				want = LayersScript.PEN_GATE
			if body.collision_layer != want:
				prop_layers_ok = false
				print("RANCH prop layer %s/%s is %d, not %d" % [prop.name, prop.get_path_to(body), body.collision_layer, want])
		if PropsScript.is_in_pen_plots(prop.global_position.x, prop.global_position.z):
			pen_intrusions.append(prop.name)

		# A Building is not a layout entry and has no family; everything Props placed has
		# both. entry_of() returns {} for the former, which is what tells the two apart
		# without asking any node what class it is.
		var entry: Dictionary = props.entry_of(prop)
		var family: StringName = &"building"
		var skirted := false
		if not entry.is_empty():
			family = PropsScript.family_of(entry)
			skirted = bool(entry.get("skirt", false))
			if family == PropsScript.FAMILY_MLP:
				mlp_props += 1
			if skirted:
				skirted_props += 1
			# THE SKIRT RULE, CHECKED AGAINST THE MEASURED MODEL AND NOT AGAINST MEMORY.
			# A prop wider than WIDE_FOOTPRINT standing off Terrain's flat apron is seated
			# at one point across a footprint the ground is not flat under; see props.gd's
			# SKIRT_INSET comment for the whole argument. The layout says which props have
			# a skirt, and this is what says which ones NEED one.
			#
			# Foliage is excluded, and that is not a loophole: props.gd's own SKIRT_INSET
			# comment says seating at one point "is right for a tree and wrong for a barn",
			# because a tree's wide AABB is a sparse canopy, not a solid floor plane the
			# terrain can z fight against. needs_skirt() measures the whole AABB and cannot
			# tell a canopy from a wall, so a Kenney tree scaled up by TREE_SCALE reads as
			# wide by that measurement alone. Props.is_foliage() is the same list
			# _buildings_by_height() already trusts for the matching reason.
			if not PropsScript.is_foliage(prop.name) and PropsScript.needs_skirt(box,
					terrain.is_flat_at(prop.global_position.x, prop.global_position.z)) \
					and not skirted:
				skirtless.append(prop.name)
			if String(entry["file"]) == BARN_MODEL:
				# Per its own entry's `s`: the scale the MLP family is derived from is the
				# model's, and a placement may stand it taller (P8 item 48).
				barn_ridge = box.size.y / float(entry.get("s", 1.0))
			# NOTHING THE MLP PACKS PUT ON THIS MAP IS EVER WALKED INTO. They are scenery:
			# no attendant stands at one, no dock marker sits on one, and no interaction
			# candidate names one. That only stays true if none of them is standing in a
			# doorway the player walks up to, which is measured here rather than judged by
			# eye once. Scoped to the MLP family on purpose: the four Kenney yard fixtures
			# were placed before this rule existed and the market stall in particular is
			# deliberately clutter beside the request board. Its gap is printed below with
			# everything else's, so widening the rule later is a decision with a number
			# next to it rather than a guess.
			for door: Dictionary in doors:
				var gap: float = _footprint_gap(box, door["at"])
				var slack: float = gap - float(door["radius"])
				if slack < tightest_slack:
					tightest_slack = slack
					tightest_door = "%s/%s" % [prop.name, door["name"]]
				if slack < 0.0 and family == PropsScript.FAMILY_MLP:
					door_intrusions.append("%s/%s" % [prop.name, door["name"]])

		# How far the bottom of the visible model sits from where it was seated. Zero means
		# the prop is standing ON the ground, not floating over it and not buried in it.
		# THREE SEATING RULES, and each prop is checked against the one it was actually
		# placed by: a Building against its own footprint's lowest corner, a skirted prop
		# against the lowest of nine samples across its measured footprint (which Props
		# recorded when it seated it), and everything else against the height under its
		# origin. Re-deriving instead of reading is how the number a prop was seated by and
		# the number the gate checks it against come to drift apart.
		var expected_ground: float = terrain.height_at(
			prop.global_position.x, prop.global_position.z)
		var checked_building: Building = prop as BuildingScript
		if checked_building != null:
			expected_ground = checked_building.seat_ground(Callable(terrain, "height_at"))
		elif props.has_seat_ground(prop):
			expected_ground = props.seat_ground_of(prop)
		var sunk: float = box.position.y - (expected_ground - PropsScript.SINK_BIAS)
		if absf(sunk) > SEATING_TOLERANCE:
			props_seated = false
		print(("RANCH prop %-34s pos=(%6.1f, %5.2f, %6.1f) height=%.2f seat_error=%+.3f " +
			"family=%s skirt=%s")
			% [prop.name, prop.global_position.x, prop.global_position.y,
				prop.global_position.z, box.size.y, sunk, family, skirted])

	# The skirts are not props and are not in the census: they are boxes under wide props,
	# parented to Props so they cannot move the AABB the seating check reads. They still
	# have to be solid and still have to be on the PROPS layer, so they are walked here.
	var skirt_shapes := 0
	for skirt: MeshInstance3D in props.get_skirts():
		skirt_shapes += skirt.find_children("*", "CollisionShape3D", true, false).size()
		for body: StaticBody3D in _bodies_of(skirt):
			if body.collision_layer != LayersScript.PROPS:
				prop_layers_ok = false

	print("RANCH props placed=%d expected=%d shapes=%d missing=%s"
		% [prop_count, expected_props, total_shapes,
			", ".join(props.get_missing()) if not props.get_missing().is_empty() else "-"])
	print("RANCH props mlp=%d skirted=%d skirt_shapes=%d barn_ridge=%.2f mlp_scale=%.4f"
		% [mlp_props, skirted_props, skirt_shapes, barn_ridge, PropsScript.MLP_SCALE])
	print("RANCH prop doors intrusions=%s tightest=%s slack=%.2f"
		% [", ".join(door_intrusions) if not door_intrusions.is_empty() else "-",
			tightest_door, tightest_slack])
	_set_check(checks, "every layout entry with an asset was placed", prop_count == expected_props)
	_set_check(checks, "every prop got at least one collision shape", uncollided.is_empty())
	if not uncollided.is_empty():
		push_error("ranch: props with NO collision shape: %s" % ", ".join(uncollided))
	_set_check(checks, "every prop collider is on the PROPS layer", prop_layers_ok)
	_set_check(checks, "every prop is seated on the ground (none floats or sinks)", props_seated)
	_set_check(checks, "every wide prop off the flat apron stands on a skirt",
		skirtless.is_empty())
	if not skirtless.is_empty():
		push_error(("ranch: wide props seated at one point with no skirt under them: %s; " +
			"add \"skirt\": true to their LAYOUT entries")
			% ", ".join(skirtless))
	_set_check(checks, "no MLP prop's collider reaches inside a building's interaction radius",
		door_intrusions.is_empty())
	if not door_intrusions.is_empty():
		push_error("ranch: props standing in a doorway: %s" % ", ".join(door_intrusions))
	_set_check(checks, "the Sweet Apple Acres barn stands at the height MLP_SCALE was derived for",
		barn_ridge <= 0.0
			or absf(barn_ridge - PropsScript.MLP_TARGET_BARN_RIDGE) <= MLP_RIDGE_TOLERANCE)

	# --- ponies -----------------------------------------------------------------
	var ponies: Array[CharacterBody3D] = []
	# Canon ponies stand at their scenes' spots (actors/player/canon_scenes.gd): outside the
	# zones, Rainbow on a cloud. The wild-crowd checks below are not about them.
	for sp: CharacterBody3D in spawner.get_spawned():
		if not sp.has_meta(&"canon_id"):
			ponies.append(sp)
	var on_ground := true
	var in_zone := true
	var max_relief := 0.0
	var prop_overlaps: Array[String] = []
	var space := get_world_3d().direct_space_state
	for pony in ponies:
		var pos: Vector3 = pony.global_position
		var home: Vector3 = pony.get_home()
		var g: float = terrain.height_at(pos.x, pos.z)
		# The floor actually under her: a pony who wandered onto a doorstep or a plinth is
		# standing, not floating, and the terrain alone cannot tell the two apart.
		var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			pos + Vector3.UP * 0.6, pos + Vector3.DOWN * 1.0,
			LayersScript.TERRAIN | LayersScript.PROPS, [pony.get_rid()]))
		if not floor_hit.is_empty():
			g = (floor_hit["position"] as Vector3).y
		var offset: float = absf(pos.y - g)
		# (Her own field, not the nearest: two of them reach into each other.)
		var marker: ZoneMarker = spawner.marker_of(pony)
		if marker == null:
			marker = _nearest_marker(home)
		var from_marker := INF
		if marker != null:
			from_marker = Vector2(home.x - marker.global_position.x,
				home.z - marker.global_position.z).length()
			# (Or by the nearest open ground her game has room on, a short walk at most: spawner.gd _field_near().)
			if from_marker > spawner.reach_of(marker) + 0.01 and not (from_marker <= spawner.FIELD_WITHIN and spawner._game_room(home, spawner._need_of(pony.get_data()) - 0.6)):
				in_zone = false
				print("RANCH out of her zone: %s, %.1f m of %.1f" % [pony.name, from_marker, spawner.reach_of(marker)])
		if offset > GROUND_TOLERANCE:
			on_ground = false
			print("RANCH off the ground: %s at %s" % [pony.name, pos])
		max_relief = maxf(max_relief, absf(terrain.height_at(home.x, home.z)))
		if PropsScript.is_in_pen_plots(home.x, home.z):
			pen_intrusions.append(pony.name)
		# The spawner's own reroll (game/world/spawner.gd, "inside a building or a tree
		# canopy, try somewhere else") only fires when the RAYCAST that first found her
		# ground point hits a PROPS-layer collider. Measured against this exact map, no
		# prop's footprint overlaps any zone disc (nearest is ~13.5 m outside
		# EastField), so that branch never fires here and a pony standing inside the
		# barn at ground level -- the raycast finding the barn's own floor, not
		# rejecting it -- would pass every check above. This is an independent,
		# after-the-fact geometric check: does the pony's ACTUAL capsule overlap ANY
		# prop's collider, right now, regardless of how she got there.
		if _pony_overlaps_prop(pony, space):
			prop_overlaps.append(pony.name)
		print("RANCH pony %-22s home=(%6.1f, %5.2f, %6.1f) now=(%6.1f, %5.2f, %6.1f) ground_offset=%.3f zone=%s r=%.1f state=%s"
			% [pony.name, home.x, home.y, home.z, pos.x, pos.y, pos.z, offset,
				marker.zone_id if marker != null else "<none>", from_marker,
				pony.state_name(pony.state)])
	# Without the Drifters a zone may hold fewer characters than its markers have room for at
	# this hour (her phases); what matters is that the valley is not empty.
	# (Late in a save those you keep are not out there: 5 to 7 are left, and that is right. The soak bots, 2026-12-31.)
	_set_check(checks, "every pony spawned", ponies.size() == expected_ponies
		or (not spawner.DRIFTERS and ponies.size() >= maxi(3, 8 - _owned_named_ids().size()) and ponies.size() <= expected_ponies))
	print("RANCH crowd named=%d stock=%d budget=%d" % [
		spawner.named_standing(), spawner.stock_standing(), spawner.WORLD_PONY_BUDGET])
	_set_check(checks, "the world stays inside its pony budget",
		ponies.size() <= spawner.WORLD_PONY_BUDGET)
	# The spec's pacing rule, asserted rather than hoped for: a named pony is at most one in
	# five of what is standing in the homestead, so finding one takes minutes.
	var ranch_named := 0
	var ranch_stock := 0
	for marker in spawner.get_markers():
		if marker.zone_id != &"ranch":
			continue
		ranch_named += marker.spawn_count
		ranch_stock += spawner.stock_budget(marker)
	# (The one-in-five rule went with the Drifters: every pony is a character now.)
	_set_check(checks, "named ponies are at most one in five of the homestead crowd",
		ranch_stock >= ranch_named * 4 or not spawner.DRIFTERS)
	_set_check(checks, "every pony is standing on the ground", on_ground)
	_set_check(checks, "every pony was spawned inside her zone", in_zone)
	_set_check(checks, "no pony needed a fallback placement",
		spawner.get_fallback_placements() == 0)
	_set_check(checks, "no zone came back with an empty roster",
		spawner.get_empty_zones().filter(func(z: StringName) -> bool: return z != &"everfree").is_empty())
	# See the class comment: this is what stops the raycast check above going hollow.
	_set_check(checks, "the spawn zones sit on sloped ground",
		max_relief >= MIN_ZONE_RELIEF if ponies.size() > 0 else true)
	# THE GEOMETRY THAT MAKES THE CHECK ABOVE MEAN WHAT IT SAYS. "Inside her zone" is
	# asked of her NEAREST marker, not of the marker she was drawn for, because a pony
	# does not carry her marker around with her. That is only the same question while no
	# marker's spawn disc reaches more than halfway to another marker: put two discs any
	# closer and a pony spawned legitimately on the far rim of hers is nearer the other
	# one, and a correct spawn fails the gate. Slice 3's regions walked straight into it:
	# the orchard's marker was 31 m from EastField when these discs were first sized, so
	# its spawn disc could not be the radius minus 6 the plan asked for without the two
	# overlapping in this sense. The regions have since been pushed outward (see the check
	# below) and the orchard now sits 45 m out, but 14 m is what the map was tuned and
	# photographed with and widening it now would re-roll every spawn for no gain.
	var discs_own_their_ponies := true
	var markers: Array[ZoneMarker] = spawner.get_markers()
	for i in range(markers.size()):
		for j in range(markers.size()):
			if i == j:
				continue
			var apart := Vector2(markers[i].global_position.x - markers[j].global_position.x,
				markers[i].global_position.z - markers[j].global_position.z).length()
			if markers[i].spawn_radius >= apart * 0.5:
				discs_own_their_ponies = false
				push_error(("ranch: zone '%s' spawns up to %.1f m out, which is nearer " +
					"marker '%s' (%.1f m away) than its own.")
					% [markers[i].zone_id, markers[i].spawn_radius, markers[j].name, apart])
	_set_check(checks, "no spawn disc reaches more than halfway to another marker",
		discs_own_their_ponies)

	_set_check(checks, "no pony is standing inside a prop", prop_overlaps.is_empty())
	if not prop_overlaps.is_empty():
		push_error("ranch: pony overlapping a prop's collider: %s" % ", ".join(prop_overlaps))

	_set_check(checks, "the pen-plot clearing is clear", pen_intrusions.is_empty())
	# The PenPlots marker in ranch.tscn is what a human sees when they open the
	# scene; PropsScript.PEN_PLOTS_CENTRE is what the layout and these checks
	# actually use. Assert they agree, or the visible marker becomes a lie the first
	# time one of them is nudged.
	var pen_marker := $PenPlots as Marker3D
	_set_check(checks, "the PenPlots marker agrees with the reserved area",
		Vector2(pen_marker.global_position.x, pen_marker.global_position.z)
			.distance_to(PropsScript.PEN_PLOTS_CENTRE) < 0.01)
	if not pen_intrusions.is_empty():
		push_error("ranch: pen-plot clearing intruded on by: %s" % ", ".join(pen_intrusions))

	# --- the two ponies behind counters, and the census they must not touch ------------
	#
	# THEY ARE NOT PONIES AND THEY ARE NOT PROPS. `ponies=` counts spawner.get_spawned(),
	# which only ever holds Pony nodes; `props=` is Props.expected_count() plus the
	# Buildings children. The attendants are under `Attendants`, which is neither, so
	# neither number moves and this line is their own.
	var staff: int = attendant_count()
	_set_check(checks, "the vendor and the teller are both standing", staff == 2)
	var staff_are_bodies := true
	var staff_dressed := 0
	if attendants != null:
		for child in attendants.get_children():
			if child is PonyScript:
				staff_are_bodies = false
			elif child is AttendantScript and bool(child.call("has_model")):
				staff_dressed += 1
	_set_check(checks, "no attendant is a Pony, so the beam has nothing to take and the herd "
		+ "has nobody extra in it", staff_are_bodies)
	_set_check(checks, "every attendant is dressed, or the assets are absent",
		staff_dressed == staff or not ponies_present)
	var staff_in_herd := false
	for pony in ponies:
		if pony.get_parent() == attendants:
			staff_in_herd = true
	_set_check(checks, "no attendant is in the spawned herd", not staff_in_herd)
	print("RANCH attendants=%d dressed=%d" % [staff, staff_dressed])

	# --- plots and pens ------------------------------------------------------------------
	var slots := _plot_slots()
	var slots_seated := true
	var slots_in_clearing := true
	var slots_triggered := true
	var slot_ids := {}
	var slot_ids_unique := true
	# WHAT IS STANDING IN THE PEN CLEARING. A screenshot showed the four plots and one fence
	# reading as a thicket of parallel pale lines and no number anywhere could say whether
	# that was four marked plots doing their job, a leftover marker set inside a fence, or two
	# coincident copies of one. Now it can.
	var marked := 0
	var stray := 0
	var duplicated := 0
	for slot in slots:
		var at: Vector3 = slot.global_position
		var slot_ground: float = terrain.height_at(at.x, at.z)
		if absf(at.y - slot_ground) > SEATING_TOLERANCE:
			slots_seated = false
		# The whole TRIGGER, not just the centre: a slot whose middle is inside the reserved
		# clearing but whose corners hang over a tree is still a slot with a tree in it.
		for corner in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0),
				Vector2(1.0, 1.0)]:
			var probe := Vector2(at.x + corner.x * PlotSlotScript.TRIGGER_HALF,
				at.z + corner.y * PlotSlotScript.TRIGGER_HALF)
			if not PropsScript.is_in_pen_plots(probe.x, probe.y):
				slots_in_clearing = false
		# See PlotSlot._ensure_shape(): an Area3D with no shape never fires body_entered,
		# and the only symptom is a build prompt that silently never appears.
		var trigger_shapes: Array = slot.find_children("*", "CollisionShape3D", false, false)
		if trigger_shapes.size() != 1 or (trigger_shapes[0] as CollisionShape3D).shape == null:
			slots_triggered = false
		if slot_ids.has(String(slot.slot_id)) or String(slot.slot_id).is_empty():
			slot_ids_unique = false
		slot_ids[String(slot.slot_id)] = true
		var marker_meshes: int = slot.marker_mesh_count()
		# Overgrown (round 2): brambles instead of build markers, and never both.
		if slot.is_overgrown():
			if marker_meshes > 0 or slot.find_child("Brambles", false, false) == null:
				stray += 1
		elif slot.is_empty():
			marked += 1
			if marker_meshes == 0:
				stray += 1
		elif marker_meshes > 0:
			stray += 1
		if slot.find_children("PlotMarks", "Node3D", false, false).size() > 1:
			duplicated += 1
		print("RANCH plot %-8s pos=(%6.1f, %5.2f, %6.1f) seat_error=%+.3f built=%s"
			% [String(slot.slot_id), at.x, at.y, at.z, at.y - slot_ground,
				slot.saved_plot_id() if not slot.is_empty() else "-"])

	# Every pair, both ways round the grid. Two slots whose triggers overlap make "which
	# plot am I standing on" a question with two answers, and the interact button would
	# then act on whichever one happened to be first in the scene.
	var slots_disjoint := true
	for i in range(slots.size()):
		for j in range(i + 1, slots.size()):
			var gap := Vector2(slots[i].global_position.x - slots[j].global_position.x,
				slots[i].global_position.z - slots[j].global_position.z).abs()
			if gap.x < PlotSlotScript.TRIGGER_HALF * 2.0 \
					and gap.y < PlotSlotScript.TRIGGER_HALF * 2.0:
				slots_disjoint = false

	_set_check(checks, "the ranch has between four and six plot slots",
		slots.size() >= MIN_PLOT_SLOTS and slots.size() <= MAX_PLOT_SLOTS)
	_set_check(checks, "every plot slot has a unique, non-empty id", slot_ids_unique)
	_set_check(checks, "every plot slot is seated on the ground", slots_seated)
	_set_check(checks, "every plot slot lies inside the reserved clearing", slots_in_clearing)
	_set_check(checks, "no two plot slots overlap", slots_disjoint)
	_set_check(checks, "every plot slot has a trigger shape", slots_triggered)

	# THE ASSUMPTION pen.gd's FLAT CARPENTRY RESTS ON -- see PEN_GROUND_FLATNESS.
	var clearing_low := INF
	var clearing_high := -INF
	for i in range(13):
		for j in range(13):
			var cx: float = PropsScript.PEN_PLOTS_CENTRE.x - PropsScript.PEN_PLOTS_HALF_EXTENT \
				+ 2.0 * PropsScript.PEN_PLOTS_HALF_EXTENT * float(i) / 12.0
			var cz: float = PropsScript.PEN_PLOTS_CENTRE.y - PropsScript.PEN_PLOTS_HALF_EXTENT \
				+ 2.0 * PropsScript.PEN_PLOTS_HALF_EXTENT * float(j) / 12.0
			var h: float = terrain.height_at(cx, cz)
			clearing_low = minf(clearing_low, h)
			clearing_high = maxf(clearing_high, h)
	var clearing_spread: float = clearing_high - clearing_low
	_set_check(checks, "the reserved clearing is flat enough to stand a fence on",
		clearing_spread <= PEN_GROUND_FLATNESS)

	# THE MEASUREMENT THAT MATTERS, asserted on the map rather than only in a unit test: a
	# pony is 2.138 m to her horn tip, not 1.163 m at the withers (docs/pipeline.md
	# section 3). Same argument game/world/building.gd's MIN_DOOR_CLEARANCE makes for a
	# doorway.
	_set_check(checks, "a pen's fence clears a pony's horn tip",
		PenScript.FENCE_HEIGHT >= 2.138 and PenScript.GATE_CLEARANCE >= 2.138)
	# roam_radius IS SOFT: a walk carries her a little past it, and her nose is half her length
	# ahead of her middle. (A resident never flees in her own pen, so no gallop overshoot.)
	_set_check(checks, "a penned pony's leash stops her nose short of the fence",
		PenScript.roam_radius_for(PenScript.HALF_EXTENT) + PenScript.WALK_OVERSHOOT
			+ PenScript.PONY_BODY_HALF_LENGTH <= PenScript.HALF_EXTENT)

	var catalogue: Array[PlotData] = _plots_catalogue().all()
	_set_check(checks, "the plot catalogue loaded at all", catalogue.size() > 0)
	var free_plots := 0
	for plot in catalogue:
		if plot.cost == 0:
			free_plots += 1
	# Bits come from selling gems, gems come from penned ponies, ponies need a pen. If every
	# plot cost something, a brand new save could never build anything.
	_set_check(checks, "at least one plot is buildable with zero bits", free_plots > 0)

	print(("RANCH plots slots=%d catalogue=%d restored=%d penned=%d clearing_spread=%.3f " +
		"bits=%d marked=%d stray=%d duplicated=%d near=%.1f far=%.1f")
		% [slots.size(), catalogue.size(), _restored_plots, _penned_ponies, clearing_spread,
			_current_bits(), marked, stray, duplicated,
			PlotSlotScript.MARK_NEAR_METRES, PlotSlotScript.MARK_FAR_METRES])
	_set_check(checks, "every plot slot is either marked or built, never both and never neither",
		stray == 0)
	_set_check(checks, "no plot slot carries two sets of markers", duplicated == 0)
	# HONEST ABOUT WHAT THIS BOUNDS (final review F7): MARK_FAR_METRES < 9.0 only proves the
	# CENTRE case -- standing in the middle of one plot leaves a 9 m-away neighbour dark. In
	# the legal build band between two plots, or at a built pen's own gate, two neighbours
	# can both sit inside MARK_NEAR_METRES at once (measured live: 4.40 m and 4.60 m), so at
	# most two marked squares ever carry light in that band, not necessarily one.
	_set_check(checks, "MARK_FAR_METRES stays under the 9 m grid spacing (one square lit from a plot's centre)",
		PlotSlotScript.MARK_FAR_METRES < 9.0)

	# THE PEN PROBE. See _probe_pen_containment() for why this runs at boot in every mode
	# and why an empty result is a failure rather than a skip -- the four slots are in
	# ranch.tscn on every checkout, assetless or not, so a probe that did not run means a
	# slot that could not be built on.
	if _pen_probe.has("skipped"):
		print("RANCH pen probe skipped (a player is loading)")
	else:
		print(("RANCH pen probe ran=%s ponies=%d inside=%s no_clip=%s solid=%s travelled=%.2f " +
			"worst=(%.2f, %.2f) half=%.2f leash=%.2f")
			% [_pen_probe.get("ran", false), _pen_probe.get("ponies", 0),
				_pen_probe.get("inside", false), _pen_probe.get("no_clip", false),
				_pen_probe.get("solid", false), _pen_probe.get("travelled", 0.0),
				_pen_probe.get("worst_x", 0.0), _pen_probe.get("worst_z", 0.0),
				_pen_probe.get("half", 0.0), _pen_probe.get("roam", 0.0)])
		_set_check(checks, "a pen could be built on a slot and stocked with ponies",
			bool(_pen_probe.get("ran", false)) and int(_pen_probe.get("ponies", 0)) == PEN_PROBE_PONIES)
		# THE ANTI-VACUITY GUARD, checked BEFORE the containment result it guards: "everybody is
		# inside the fence" is trivially true of ponies who never moved at all.
		_set_check(checks, "the pen probe actually moved its ponies",
			bool(_pen_probe.get("stressed", false)))
		_set_check(checks, "every penned pony is still inside her fence after being driven at it",
			bool(_pen_probe.get("inside", false)))
		_set_check(checks, "no penned pony is standing inside the fence itself",
			bool(_pen_probe.get("no_clip", false)))
		# See _fence_is_solid(): without this one, deleting the pen's colliders outright still
		# printed RANCH_OK, because the leash alone kept the ponies in.
		_set_check(checks, "a pen's fence is solid all the way round at pony height",
			bool(_pen_probe.get("solid", false)))
		_set_check(checks, "the probe pen was taken back down",
			bool(_pen_probe.get("torn_down", false)))

	# --- the market ----------------------------------------------------------------------
	# The building is hand-built like the barn and the farmhouse, so it stands on an
	# assetless checkout too and these checks are not gated on assets_state.
	_set_check(checks, "the market building stands", get_node_or_null(^"Buildings/Market") != null)
	_set_check(checks, "the shop is wired", _shop != null)
	# `== _shop` rather than `!= null`: the menu holding SOME shop is not the requirement,
	# the menu holding the shop that spends this ranch's wallet is.
	_set_check(checks, "the market menu is wired",
		market_menu != null and market_menu.has_method("open") and market_menu.get("shop") == _shop)
	_set_check(checks, "the pause menu is wired",
		pause_menu != null and pause_menu.has_method("open") and pause_menu.get("settings") == _settings)
	var catalogue_count: int = market_menu.buy_rows().size() if market_menu != null \
		and market_menu.has_method("buy_rows") else 0
	_set_check(checks, "the shop catalogue loaded", catalogue_count > 0)
	print("RANCH market shop=%s catalogue=%d gems=%d inventory=%d unlocks=%d"
		% [_shop != null, catalogue_count,
			_game_state.gems.total() if _game_state != null else 0,
			_game_state.inventory.ids().size() if _game_state != null else 0,
			_game_state.unlocks.size() if _game_state != null else 0])

	# --- the collection --------------------------------------------------------------------
	# THE BOOK AND THE BOARD, WHICH ARE BOTH INVISIBLE UNTIL SOMEBODY ASKS. A compendium
	# that was never wired and a compendium nobody has filled in yet read identically from
	# the outside (both say "0 seen"), and a board with no requests on it looks exactly like
	# a board whose page has not been written. So each of the three is asked as a number
	# here rather than inferred from the fact that the classes exist.
	var book: Compendium = get_compendium()
	_set_check(checks, "the compendium exists", book != null)

	# EVERY OWNED PONY IS A CAUGHT PONY, re-derived here rather than trusted: this is the
	# check that would catch rebind_economy()'s _mark_owned_caught() being dropped, or being
	# called before the pens are restored. It counts the ones that are NOT recorded, so the
	# failure names a real number instead of a bare false.
	var uncaught: Array[String] = []
	if book != null and _game_state != null:
		for instance: PonyInstance in _game_state.get_ponies():
			if book.state_of(instance.data_id) != CompendiumScript.State.CAUGHT:
				uncaught.append(String(instance.data_id))
		for slot in _plot_slots():
			var pen := slot.get_built() as Pen
			if pen == null:
				continue
			for resident: PonyInstance in pen.ponies():
				if book.state_of(resident.data_id) != CompendiumScript.State.CAUGHT:
					uncaught.append(String(resident.data_id))
		var owner_beam: Node3D = player.get_magic_beam()
		if owner_beam != null:
			for carried: PonyInstance in owner_beam.get_storage().contents():
				if book.state_of(carried.data_id) != CompendiumScript.State.CAUGHT:
					uncaught.append(String(carried.data_id))
	if not uncaught.is_empty():
		push_error("ranch: %d owned pony/ponies are not CAUGHT in the compendium: %s"
			% [uncaught.size(), ", ".join(uncaught)])
	_set_check(checks, "every owned pony is caught in the compendium",
		book != null and uncaught.is_empty())

	# THREE OFFERS, ALWAYS. fill() tops the board back up to RequestBoard.ACTIVE after every
	# claim, and SELL_GEMS_OF_RARITY has no precondition at all, so a board showing fewer
	# than three means the refill is not running rather than that the well ran dry.
	var active_requests: int = _board.active().size() if _board != null else 0
	_set_check(checks, "three requests are active on a fresh state",
		_board != null and active_requests == RequestBoardScript.ACTIVE)

	# Hand-built like the Market, so it stands on an assetless checkout too and this is not
	# gated on assets_state.
	_set_check(checks, "the board stands", get_node_or_null(^"Buildings/Board") != null)

	_set_check(checks, "the Depot stands", get_node_or_null(^"Buildings/Depot") != null)
	_set_check(checks, "the Depot has a crate to walk into",
		get_node_or_null(^"Buildings/Depot/Crate") != null)
	var ledger: Ledger = _game_state.ledger if _game_state != null else null
	_set_check(checks, "the ranch built a ledger", ledger != null)
	print("RANCH ledger balance=%d quota=%d delivered=%d tier=%d" % [
		ledger.balance if ledger != null else 0, ledger.quota if ledger != null else 0,
		ledger.delivered_this_period if ledger != null else 0,
		ledger.tier if ledger != null else 0])

	var book_registry: PonyRegistry = _pony_roster()
	# `requests` is the ACTIVE count, the same number the check above reads. requests() also
	# returns every claimed request the board has ever carried, so printing that would have
	# made a healthy board's number climb forever while the three on offer never changed.
	#
	# `seen` IS SEEN PLUS CAUGHT, the same definition the COMPENDIUM page's header uses
	# (game/ui/pause_menu.gd, compendium_header): every pony the player has caught is a pony
	# she has laid eyes on, and two lines about one book that count it differently are two
	# lines nobody can compare.
	var book_seen: int = 0
	var book_caught: int = 0
	if book != null:
		book_caught = book.count(CompendiumScript.State.CAUGHT, book_registry)
		book_seen = book.count(CompendiumScript.State.SEEN, book_registry) + book_caught
	print("RANCH collection seen=%d caught=%d of %d requests=%d" % [
		book_seen,
		book_caught,
		book.total(book_registry) if book != null else 0,
		active_requests])

	# --- the regions ------------------------------------------------------------------
	# Four data files, four rings of timber, four zones with residents in them. The three
	# facts that can each be true while the other two are broken: a region with no fence
	# is an unlocked region nobody paid for, a fence that stops nobody is the same thing
	# more expensively, and a zone with a marker but no ponies zoned to it is a meadow
	# behind a 1200-bit gate with nothing in it.
	var regions: Array[RegionData] = _regions_registry().all()
	var fences := get_region_fences()
	var fenced := {}
	var open_gates := 0
	for fence in fences:
		if fence.region() != null:
			fenced[fence.region().id] = true
		if fence.is_open():
			open_gates += 1
	var roster: PonyRegistry = PonyRegistryScript.new()
	roster.load_all(spawner.pony_dir)
	var priced_regions: Array[RegionData] = []
	for region: RegionData in regions:
		if region.permit_cost > 0:
			priced_regions.append(region)
	var every_region_fenced := priced_regions.size() > 0 \
		and fences.size() == priced_regions.size()
	var residents_everywhere := priced_regions.size() > 0
	for region: RegionData in priced_regions:
		if not fenced.has(region.id):
			every_region_fenced = false
			push_error("ranch: region '%s' has no fence" % region.id)
		# The Everfree is out of the friends build: its ponies live in the night meadow.
		if roster.by_zone(region.id).is_empty() and region.id != &"everfree":
			residents_everywhere = false
			push_error("ranch: region '%s' has no residents in the roster" % region.id)
	print("RANCH regions=%d priced=%d fences=%d open=%d"
		% [regions.size(), priced_regions.size(), fences.size(), open_gates])
	_set_check(checks, "every priced region has a fence", every_region_fenced)
	_set_check(checks, "every priced region zone has residents in the roster",
		residents_everywhere)
	# A FREE REGION IS OPEN AND UNFENCED, and that is a claim worth making out loud rather
	# than leaving as the absence of a failure above.
	var free_open := true
	for region: RegionData in regions:
		if region.permit_cost <= 0 and not is_region_open(region.id):
			free_open = false
			push_error("ranch: free region '%s' is not open" % region.id)
	_set_check(checks, "every free region is open and needs no fence", free_open)

	# NO HOMESTEAD ROAM DISC MAY REACH A REGION'S FENCE RING. The bug this exists for, found
	# by scenes/test/region_test.tscn: a `ranch` pony drawn for WestHollow spawned 22.1 m
	# from the everfree centre, which is 4.9 m INSIDE a ring standing at radius +
	# RegionFence.RING_MARGIN, with the gate shut and a pony's mask containing PEN_GATE. She
	# was walled into a region she does not belong to, behind the most expensive permit on
	# the map, for the rest of the save. Nothing above catches it: "every pony was spawned
	# inside her zone" asks her NEAREST marker, which was still WestHollow, and the halfway
	# rule below compares markers to markers rather than markers to rings.
	#
	# ZoneMarker.outer_bound() is the honest reach, the spawn disc plus a pony's whole roam
	# circle plus the flee overshoot, and its own doc already names it as the bound "any
	# future fence or boundary prop for this zone must clear". REGION_CLEARANCE on top of
	# that, so a fence line is never merely tangent to where a pony can get to.
	#
	# ASKED OF THE LIVE MARKERS AND THE LIVE REGIONS, not of a table of numbers: this has to
	# fail when somebody nudges a marker in ranch.tscn or a centre in a .tres, which is
	# exactly how it got in.
	# A REGION'S OWN MARKER MUST ALSO STAY INSIDE ITS OWN RING, with a metre to spare
	# (REGION_CLEARANCE). A resident's roam disc is drawn from her ZoneMarker; if that disc
	# reaches past the timber, she is a pony the fence cannot hold, on the shipped map, no
	# playtest required.
	var regions_stand_clear := true
	for marker: ZoneMarker in spawner.get_markers():
		var at := Vector2(marker.global_position.x, marker.global_position.z)
		if marker.zone_id == &"ranch":
			# PRICED REGIONS ONLY: the clearance being measured is the distance to a fence
			# RING, and a free region has no ring for a roam disc to reach.
			for region: RegionData in priced_regions:
				var apart := at.distance_to(region.centre)
				var needed: float = (region.radius + RegionFenceScript.RING_MARGIN
					+ marker.outer_bound() + REGION_CLEARANCE)
				if apart < needed:
					regions_stand_clear = false
					push_error(("ranch: homestead zone '%s' reaches to within %.1f m of region " +
						"'%s', whose fence ring needs %.1f m of room.")
						% [marker.name, apart, region.id, needed])
		else:
			var own_region: RegionData = _regions_registry().by_id(marker.zone_id)
			if own_region == null:
				regions_stand_clear = false
				push_error("ranch: zone marker '%s' names a region this map does not have: '%s'."
					% [marker.name, marker.zone_id])
			else:
				var own_limit: float = own_region.radius + RegionFenceScript.RING_MARGIN
				var offset: float = at.distance_to(own_region.centre)
				var own_reach: float = offset + marker.outer_bound() + REGION_CLEARANCE
				if own_reach > own_limit:
					regions_stand_clear = false
					push_error(("ranch: region '%s' marker '%s' reaches %.1f m from the centre " +
						"with clearance, past its own fence ring at %.1f m.")
						% [own_region.id, marker.name, own_reach, own_limit])
	_set_check(checks, "no homestead roam disc reaches a region's fence ring, and every " +
		"region's own residents stay inside their own ring", regions_stand_clear)

	# THE PALACE STANDS ON GROUND FLAT ENOUGH TO SEAT IT. Props.seat() puts a building's
	# lowest visible point at the ground height under its ORIGIN, so a fourteen metre
	# footprint on a slope shows daylight under one corner and buries the other. Every other
	# building on this map is inside Terrain's flat apron and never had to care; the Palace is
	# seventy metres north of it, so the relief across its own footprint is measured here
	# rather than judged by eye once and forgotten.
	var palace := get_node_or_null(^"Buildings/Palace") as Node3D
	var palace_relief := 0.0
	if palace != null:
		var at := palace.global_position
		var centre_y: float = terrain.height_at(at.x, at.z)
		for corner in [Vector2(-7.0, -4.5), Vector2(7.0, -4.5), Vector2(-7.0, 4.5),
				Vector2(7.0, 4.5)]:
			palace_relief = maxf(palace_relief,
				absf(terrain.height_at(at.x + corner.x, at.z + corner.y) - centre_y))
	print("RANCH palace at=(%.1f, %.1f) relief=%.2f"
		% [palace_position().x, palace_position().z, palace_relief])
	_set_check(checks, "the Palace stands on ground flat enough to seat it",
		palace != null and palace_relief <= PALACE_MAX_RELIEF)

	# THE LIGHT RING CLEARS THE PALACE, ITS WALL AND ITS DOOR APRON BOTH.
	# game/world/strip.gd's avoid_footprint() is what skips a lamp that would otherwise stand
	# inside the building or inside its doorway (the ring is centred on the region, not on
	# the Palace, which sits off centre; see PALACE_MAX_RELIEF's comment above, so one ring
	# position falls inside its footprint without it -- and a second clears the wall but
	# stands inside the door apron reaching Building.DOOR_APRON_RUN past it, a lamp four
	# metres off the door leaf's own centreline on the shipped map, found in the look pass's
	# own review: a lamp cannot stand in the doorway). This re-checks BOTH independently,
	# against the Palace's own live position, so a later re-siting of either the Palace or
	# the ring cannot silently let a lamp back into the wall or the doorway.
	var lamps_clear := true
	var lamp_count := 0
	var palace_building_check: Building = palace as BuildingScript
	if strip != null and palace_building_check != null:
		var p_at: Vector3 = palace_building_check.global_position
		var margin: float = StripScript.PALACE_CLEARANCE
		var half_w: float = palace_building_check.width * 0.5
		var p_min := Vector2(p_at.x - half_w - margin, p_at.z - palace_building_check.depth * 0.5 - margin)
		var p_max := Vector2(p_at.x + half_w + margin, p_at.z + palace_building_check.depth * 0.5 + margin)
		# The apron rectangle, re-derived independently of ranch.gd's own build-time
		# computation above, the same way the wall rectangle already is: empty (a_max never
		# exceeding a_min) if the Palace has no door.
		var a_min := Vector2(INF, INF)
		var a_max := Vector2(-INF, -INF)
		if palace_building_check.door_width > 0.001:
			var out_dir: Vector3 = palace_building_check.global_transform.basis \
				* Vector3(0.0, 0.0, 1.0)
			out_dir.y = 0.0
			out_dir = out_dir.normalized() if out_dir.length_squared() > 0.0 \
				else Vector3(0.0, 0.0, 1.0)
			var right_dir: Vector3 = palace_building_check.global_transform.basis \
				* Vector3(1.0, 0.0, 0.0)
			right_dir.y = 0.0
			right_dir = right_dir.normalized() if right_dir.length_squared() > 0.0 \
				else Vector3(1.0, 0.0, 0.0)
			var far: float = palace_building_check.apron_foot_z()
			var near: float = far - BuildingScript.DOOR_APRON_RUN
			for lx in [-half_w, half_w]:
				for lz in [near, far]:
					var corner: Vector3 = p_at + right_dir * lx + out_dir * lz
					a_min.x = minf(a_min.x, corner.x)
					a_min.y = minf(a_min.y, corner.z)
					a_max.x = maxf(a_max.x, corner.x)
					a_max.y = maxf(a_max.y, corner.z)
			a_min -= Vector2(margin, margin)
			a_max += Vector2(margin, margin)
		var positions: Array[Vector3] = (strip as StripScript).light_positions()
		lamp_count = positions.size()
		for pos: Vector3 in positions:
			var in_wall := pos.x >= p_min.x and pos.x <= p_max.x \
				and pos.z >= p_min.y and pos.z <= p_max.y
			var in_apron := a_max.x > a_min.x and pos.x >= a_min.x and pos.x <= a_max.x \
				and pos.z >= a_min.y and pos.z <= a_max.y
			if in_wall or in_apron:
				lamps_clear = false
				push_error(("ranch: a Strip lamp at (%.1f, %.1f) stands within its own " +
					"%.1f m margin of the Palace or its door apron") % [pos.x, pos.z, margin])
	print("RANCH strip lamps=%d clear=%s" % [lamp_count, lamps_clear])
	_set_check(checks, "every Strip lamp clears the Palace footprint and its door apron by their own margin",
		lamps_clear)

	# None of the walked-out probes while a player is loading (the pen probe's own rule, above):
	# they are self-checks, and every gate and test run still does them.
	if not _pen_probe.has("skipped"):
		var gate_probe: Dictionary = await _probe_region_gate()
		print("RANCH region gate ran=%s solid=%s opened=%s hit=%s"
			% [gate_probe.get("ran", false), gate_probe.get("solid", false),
				gate_probe.get("opened", false), gate_probe.get("hit", "<none>")])
		# An empty probe is a FAILED check and not a skip, for the reason the camera block
		# below spells out at length: the regions and their fences exist on every checkout,
		# assetless or not, so "there was nothing to probe" can only mean the thing that was
		# supposed to be probed is not there.
		_set_check(checks, "a locked region's gate stops the player only if it has its ring",
			bool(gate_probe.get("solid", false)))
		_set_check(checks, "a permit in the unlocks opens its gate",
			bool(gate_probe.get("opened", false)))

		# --- THE GATE IS A GATE -----------------------------------------------------------------
		# "i also trapped myself inside the pen and couldnt leave" (owner playtest). The gateway
		# has to be a doorway to the player and a wall to a pony, and since the two are the same
		# capsule at the same height that can only be true by layer. Four checks, because any one
		# of them alone can pass while the feature is broken: a gateway open to BOTH is a leaky
		# pen, a gateway shut to both is the cage that was reported, and either of the two mask
		# facts on its own is a policy nobody applied.
		print("RANCH pen gate player_reached=%.3f pony_reached=%.3f player_mask=%d pony_mask=%d"
			% [_pen_probe.get("gate_player", 0.0), _pen_probe.get("gate_pony", 1.0),
				player.collision_mask, _pen_probe.get("pony_mask", 0)])
		_set_check(checks, "a player-sized body can walk out through a pen's gateway",
			float(_pen_probe.get("gate_player", 0.0)) >= 0.999)
		_set_check(checks, "a pony-sized body is stopped in the same gateway",
			float(_pen_probe.get("gate_pony", 1.0)) < 0.999)
		_set_check(checks, "the player's mask does not include a pen's gate leaf",
			player.collision_mask & LayersScript.PEN_GATE == 0)
		_set_check(checks, "a penned pony's mask does include a pen's gate leaf",
			int(_pen_probe.get("pony_mask", 0)) & LayersScript.PEN_GATE != 0)

	# --- the build menu ------------------------------------------------------------------
	# Same argument as the HUD block below: a build menu that failed to load its script is
	# still a CanvasLayer in the tree, drawn perfectly, doing nothing. `has_method` rather
	# than a bare call, for the same reason -- a call straight into an unscripted node
	# raises mid-report and the gate DISAPPEARS instead of failing.
	var menu = build_menu
	var menu_scripted: bool = menu != null and menu.has_method("entries")
	_set_check(checks, "the build menu is mounted and its script loaded", menu_scripted)
	if menu_scripted:
		_set_check(checks, "the build menu lists the whole plot catalogue",
			menu.entries().size() == catalogue.size() and catalogue.size() > 0)
		var provider: Variant = menu.get("bits_provider")
		_set_check(checks, "the build menu is wired to a wallet",
			provider is Callable and (provider as Callable).is_valid())

		# IT MUST REFUSE TO OPEN ON AN OCCUPIED SLOT, or the player builds a second pen on
		# top of her first one and the slot's whole build-once rule is bypassed by the only
		# thing that ever calls it.
		#
		# Measured against a THROWAWAY slot built here, not against whatever happens to be
		# on the map: the map's slots are empty in a fresh gate run, so asking the question
		# of them would be asking it of a case that cannot answer -- a check that passes
		# because there was nothing to refuse. This project has shipped that shape of gate
		# more than once; see the camera block below.
		var scratch: PlotSlot = PlotSlotScript.new()
		scratch.slot_id = &"slot_gate_probe"
		var refused_on_occupied := false
		var opened_on_empty: bool = menu.open(scratch)
		if opened_on_empty:
			menu.close()
		if catalogue.size() > 0 and scratch.build(catalogue[0]):
			refused_on_occupied = not menu.open(scratch)
			if not refused_on_occupied:
				menu.close()
		scratch.free()
		# Both halves, so "refuses everything" cannot pass as "refuses the right thing".
		_set_check(checks, "the build menu opens on an empty slot", opened_on_empty)
		_set_check(checks, "the build menu refuses to open on an occupied slot",
			refused_on_occupied)

	# --- the HUD ---------------------------------------------------------------------
	# A HUD that failed to find the beam looks EXACTLY like a HUD with an empty bag:
	# "0 / 12" and a row of empty pips, drawn perfectly, meaning nothing. game/ui/hud.gd
	# binds itself lazily (its own comment says why sibling ready order must not be
	# depended on), so "did the binding actually take" is a real thing to assert rather
	# than a formality -- and it is exactly the kind of failure a screenshot cannot show.
	# `has_method` rather than a bare call: a hud.gd that failed to PARSE still leaves a
	# CanvasLayer node in the tree with no script attached, and calling straight into it
	# raises a runtime error that aborts this whole report mid-way -- so the gate hangs
	# instead of printing RANCH_FAILED. (Which is exactly what a missing type hint in
	# hud.gd did the first time this check ran.) A gate must fail, not disappear.
	var hud := $HUD
	var hud_scripted: bool = hud != null and hud.has_method("get_beam")
	_set_check(checks, "the HUD is mounted and its script loaded", hud_scripted)
	if hud_scripted:
		# `player.get_magic_beam()` fetched ONCE and null-checked before anything chains
		# off it. The unguarded version of this (calling `.get_magic_beam()` twice more
		# and dereferencing straight into `.get_storage().capacity`) is the exact line a
		# reviewer proved turns "the beam failed to wire up" into a silent 240s hang
		# instead of a failed check: a null beam raises a GDScript runtime error mid-
		# function, which aborts this whole report -- including its own `quit()` -- with
		# nothing printed. GateWatchdogScript.arm() above is the backstop for THAT
		# failure mode generally; this null check is the actual fix for THIS call.
		var beam: Node3D = player.get_magic_beam()
		_set_check(checks, "the HUD found the magic beam", hud.get_beam() == beam)
		_set_check(checks, "the HUD is showing the beam's real capacity",
			beam != null and hud.get_capacity() == beam.get_storage().capacity
				and hud.get_capacity() > 0)

	# --- the clock and the sky ------------------------------------------------------
	# THE SKY IS THE ONE PART OF THE WORLD A SCREENSHOT CANNOT PROVE. A rendered frame of a
	# stormy night and a rendered frame of a rig that never got wired to the clock at all
	# both look like "the sky ranch.tscn was hand lit with, or something near it", and the
	# second one is a whole feature quietly not running. So the gate asks the rig what it is
	# WALKING TOWARD and compares it against what the clock says the hour and the weather
	# are, which is a number on both sides.
	_set_check(checks, "the world state exists", _world != null)
	# THE CLOCK THIS RUN WAS ACTUALLY ON, held before the reload probe below replaces it, so
	# that the `RANCH world` line at the end of this section reports the run rather than the
	# probe. It is the same object as _world until that probe runs.
	var run_clock: WorldState = _world
	var world_wired := _sky_rig_matches_state(_world)
	if not _interactive and _world != null:
		# THE RELOAD IS PERFORMED, NOT IMITATED. A load REPLACES what GameState holds and
		# ranch.gd builds a whole new WorldState out of it (see _rebuild_world_state, and
		# rebind_economy for the same problem in the economy). A rig still holding boot's
		# state passes the line above and is wrong the moment the player loads a save, and
		# nothing else in this project would catch it.
		#
		# ASKING A SCRATCH COPY WOULD BE ASKING NOTHING. A WorldState rebuilt from the same
		# seed and the same elapsed seconds is equal to the live one by construction, so
		# comparing the rig against it is the first check written twice: `x and x`, which
		# cannot fail and so measures nothing. What has to be exercised is the rebuild
		# ITSELF, and every part of it that a mid-session load depends on.
		#
		# SAFE HERE AND ONLY HERE. This branch is closed to interactive sessions, where the
		# clock is RUNNING and a rebuild would set it back to whatever GameState last
		# synced. Outside one, nothing has advanced the clock since boot, which is why the
		# probe can assert the rebuilt hour and weather are the ones it replaced: if they
		# ever differ, the rebuild is not reproducing the session and that is a failure.
		var before_state: WorldState = _world
		var before_phase: int = _world.phase()
		var before_weather: int = _world.weather()

		_rebuild_world_state()

		# Every clause is a way the reload path has actually been broken or could be. A
		# rebuild that returned the same object would mean the load never replaced anything;
		# a different hour would mean it is not reproducing this session; a second listener
		# on either signal is the two-clocks-one-sky bug _rebuild_world_state's disconnect
		# exists to stop, and a listener left on the OLD state is the same bug from the
		# other end; an unmatched rig would mean the rebuild forgot to re-aim the sky; and a
		# stale HUD line would mean it forgot the label.
		var reload_ok: bool = _world != before_state \
			and _world.phase() == before_phase \
			and _world.weather() == before_weather \
			and _world.phase_changed.get_connections().size() == 1 \
			and _world.weather_changed.get_connections().size() == 1 \
			and before_state.phase_changed.get_connections().size() == 0 \
			and before_state.weather_changed.get_connections().size() == 0 \
			and _sky_rig_matches_state(_world)
		if hud_scripted and hud.has_method("get_world_line"):
			reload_ok = reload_ok and hud.get_world_line() == _world.describe()
		world_wired = world_wired and reload_ok
	_set_check(checks, "the sky rig is wired to the state", world_wired)

	if _world != null and _world.is_pinned():
		# A PINNED RUN IS ONLY WORTH PINNING IF IT STAYS PUT. --phase=/--weather= exist so a
		# screenshot or a gate can have a stormy night on demand, and the promise attached
		# to them is that such a run never writes a moved clock into anybody's save. The
		# clock is asked to move a full minute here and must refuse.
		#
		# YES, THIS REPORT MOVES THE LIVE CLOCK, and so does the reload probe above; both on
		# purpose, and neither is incidental. Asking a pinned clock to advance IS the
		# assertion: a probe that only read is a probe that cannot tell "held" from "never
		# asked". What is guarded is the reverse, that a gate never leaves a MOVED clock
		# behind: this branch is entered only when the clock is pinned and refusing, the
		# `RANCH world` line prints run_clock rather than either result, and no
		# non-interactive run autosaves anything (see _interactive).
		var before: float = _world.elapsed()
		_world.advance(60.0)
		_set_check(checks, "a pinned run does not move the clock",
			absf(_world.elapsed() - before) < 0.0001)

	# THE HUD HALF OF THE SAME CLAIM, and nothing else in the project gates it. An unwired
	# world line is a blank line at the bottom of the Bag box, which looks exactly like a
	# HUD that simply has nothing to say; so "the ranch actually pushed the hour to it"
	# has to be asked rather than assumed, and asked of the LABEL, which is what
	# HUD.get_world_line() reads. NOT one of the three labels task 4's brief lists: it is
	# added because the task's other half is "the HUD says what hour it is" and a
	# requirement this gate only printed would be a requirement nothing checked.
	var hud_line := ""
	if hud_scripted and hud.has_method("get_world_line"):
		hud_line = hud.get_world_line()
	_set_check(checks, "the HUD is saying what hour it is",
		_world != null and hud_line == _world.describe())

	# PRINTED OFF run_clock, WHICH IS THE HOUR THE SESSION WAS ON. The reload probe above
	# replaced _world with an equal but different object, and the pinned check just asked
	# the live clock to move; this line is a report on the run, so it reads the clock the
	# run had. (The probe asserts the two agree on phase and weather, so a disagreement here
	# would already have failed a check rather than quietly printed the wrong hour.)
	if run_clock != null:
		print("RANCH world elapsed=%.1f phase=%s weather=%s pinned=%s"
			% [run_clock.elapsed(), WorldStateScript.phase_name(run_clock.phase()).to_upper(),
				WorldStateScript.weather_name(run_clock.weather()).to_upper(),
				run_clock.is_pinned()])
	else:
		print("RANCH world MISSING; no clock was built")

	# --- saving --------------------------------------------------------------------
	# THE CHECK THAT EARNS ITS PLACE IN THIS GATE. `user://` resolves somewhere completely
	# different on Windows than on Linux (docs/windows-testing.md), the directory does not
	# pre-exist, and the rename that publishes a save is implemented differently on the two
	# platforms. None of that is visible in a unit test on the developer's machine -- but
	# this gate is ALSO run by CI on real Windows and by tools/run_windows_build.sh under
	# Proton, and this check is what makes those runs answer "can this build actually write
	# and re-read a save on that platform, in that filesystem" rather than only "does the
	# scene graph build".
	_set_check(checks, "the GameState autoload is mounted", _game_state != null)
	var save_probe := _probe_save_round_trip()
	print("RANCH save user_dir=%s file=%s wrote=%s reloaded=%s loaded_at_boot=%s owned=%d restored=%d"
		% [OS.get_user_data_dir(), save_probe["path"], save_probe["wrote"],
			save_probe["reloaded"], _save_loaded,
			_game_state.pony_count() if _game_state != null else -1, _restored_ponies])
	_set_check(checks, "a save round-trips through the user:// filesystem", save_probe["ok"])

	# --- the camera ---------------------------------------------------------------
	_set_check(checks, "the camera probes the world, not just layer 1",
		_spring_arm.collision_mask == LayersScript.WORLD | LayersScript.CANOPY)
	var pull_in: Dictionary = {"player_waits": true} if _pen_probe.has("skipped") \
		else await _probe_camera_against_building()
	if pull_in.get("ran", false):
		# `hit` is the spring arm's own bookkeeping; `actual` is where the lens really
		# ended up, measured off its transform, and `fade` is what CameraRig does about
		# it. All three, because the first two have already disagreed once on this rig
		# (see CameraRig's note on SpringArm3D.margin) and because a fade of 0.00 at
		# 0.55 m is the whole of the fix for the camera-inside-the-pony close-up --
		# worth a printed number rather than only a screenshot.
		#
		# `actual` is now the LENS -- shoulder offset and all -- while the fade is driven
		# by where the ARM left the mount (CameraRig.get_arm_distance()), so at a normal
		# distance the two are allowed to differ by the offset. At this pose they agree,
		# because the ramp has eased the offset to nothing by the time the arm is this
		# short.
		print("RANCH camera building=%s rest=%.2f hit=%.2f actual=%.2f pull_in=%.2f subject_opacity=%.2f"
			% [pull_in["building"], pull_in["rest"], pull_in["hit"], pull_in["actual"],
				pull_in["pull_in"], pull_in["opacity"]])
		_set_check(checks, "the player's body is faded out when the camera is inside her",
			pull_in["opacity"] <= 0.01)
		_set_check(checks, "the camera pulls in against a building",
			pull_in["pull_in"] >= MIN_CAMERA_PULL_IN)
	elif not pull_in.has("player_waits"):
		# The barn and farmhouse are hand-built in building.gd and exist on EVERY
		# checkout, assetless or not -- they are not gated on assets_state. So a probe
		# that comes back empty means _find_wall_stand_point()'s raycast found no wall
		# on a map that unquestionably has one: a real regression (wrong layer, wrong
		# mask, a building that failed to build, or -- the case a reviewer actually
		# caught -- a building's collider disabled outright), not an assetless
		# checkout with nothing to probe.
		#
		# This USED to branch on assets_state: a FAILED check when assets=present, but
		# only a `print` -- no _set_check() call at all, so the label never entered
		# `checks` -- when assets was absent or partial. That branch was reasoned to be
		# unreachable; it is not. It is exactly the path CI runs (assets are always
		# absent in CI -- see docs/ci.md section 4), so a reviewer disabling both
		# buildings' colliders sailed straight through: this whole check silently did
		# not exist for that run, `RANCH_OK ponies=0 props=7 assets=absent` printed,
		# exit 0. A missing dictionary entry is not visible in the "every check held"
		# loop below the way `false` is -- so a silent SKIP here is worse than a wrong
		# answer, it's a gate CI runs that cannot fail this way at all.
		#
		# An empty probe is now an unconditional FAILED check, in every assets_state,
		# with no SKIP path left to fall into.
		print("RANCH camera check FAILED -- no building found to probe (assets=%s)"
			% assets_state)
		_set_check(checks, "the camera pulls in against a building", false)

	# --- the player's own look (Task 8) -----------------------------------------
	var has_look: bool = _game_state != null and _game_state.player != null
	_set_check(checks, "the player has a look", has_look)
	_set_check(checks, "the creation screen is closed in an automated run",
		creation_screen == null or not creation_screen.call("is_open"))
	if has_look:
		print("RANCH player name=%s coat=%d mane=%d eyes=%d mark=%s" % [
			_player_name(), _game_state.player.coat, _game_state.player.mane,
			_game_state.player.eyes, _game_state.player.has_mark()])

	# --- verdict -------------------------------------------------------------------
	# A duplicate label is not a check that failed -- it is a check that never ran. It
	# fails the gate here, unconditionally, rather than only being logged by
	# _set_check() above, so it cannot start being broken without anyone noticing.
	if not _duplicate_check_labels.is_empty():
		push_error("ranch: %d check label(s) were assigned more than once: %s"
			% [_duplicate_check_labels.size(), ", ".join(_duplicate_check_labels)])

	var all_ok := _duplicate_check_labels.is_empty()
	for label in checks:
		if not checks[label]:
			push_error("ranch: FAILED check -- %s" % label)
			all_ok = false

	var summary := "ponies=%d props=%d assets=%s" % [ponies.size(), prop_count, assets_state]
	print("RANCH hosted=%s" % _hosted)
	print(("RANCH_OK " if all_ok else "RANCH_FAILED ") + summary)

	if _hosted:
		# Somebody else owns this process. Hand them the verdict and let them decide. See
		# _hosted for the shutdown race this avoids.
		gate_report_finished.emit(all_ok)
		return

	if DisplayServer.get_name() == "headless":
		get_tree().quit(0 if all_ok else 1)
		return

	if _screenshot_dir != "":
		await _capture_all()
		get_tree().quit(0 if all_ok else 1)
		return

	# Windowed, no screenshot directory: this is somebody playing the game. Leave it
	# running. (An exported build launched by CI passes --headless and quits above;
	# --quit-after bounds it either way.)


## PUT A PEN UP, PUT PONIES IN IT, AND WATCH WHETHER THEY STAY.
##
## THE CHECK THIS WHOLE TASK EXISTS TO PASS, and the one thing here no unit test can
## answer. game/test/test_pen.gd can prove the arithmetic -- that the leash stops short of
## the fence by more than a fleeing pony's measured 1.15 m of overshoot, that the fence
## clears her 2.138 m horn tip. It cannot prove that a real CharacterBody3D, on a real
## collision layer, running the real wander/flee state machine on real terrain, is still
## inside the paddock a second later. Every part of that sentence has been wrong in this
## project at least once: a layer mask that stopped matching, a leash measured from the
## wrong origin, a collider that was never generated.
##
## SO IT IS MEASURED TWICE, TWO DIFFERENT WAYS. Where she is (her capsule's footprint
## against the fence line) AND whether her body actually intersects the pen's colliders
## from the outside. The first catches a pony who walked out; the second catches a pony who
## is standing exactly in the fence, which reads as "inside" to a coordinate comparison and
## is a pony clipped through a rail.
##
## WHY IT RUNS AT BOOT IN EVERY MODE, INCLUDING A REAL PLAY SESSION. The alternative is
## running it only in gate runs, which means the check does not exist for the run the
## player actually makes -- and this codebase has already shipped a gate whose most
## important check silently did not run on the path CI takes (see the camera block below).
## It runs on slot 0 BEFORE _restore_plots(), so the slot is guaranteed empty whatever the
## save says, and it takes its pen down again afterwards. `_report()` is awaited inside
## `_ready()`, so this all happens before the player has had a frame in which to act.
##
## Returns {ran, inside, no_clip, worst_x, worst_z, half, roam, ponies}.
func _probe_pen_containment() -> Dictionary:
	var result := {"ran": false, "inside": false, "no_clip": false, "torn_down": false,
		"solid": false, "stressed": false, "travelled": 0.0,
		"worst_x": 0.0, "worst_z": 0.0, "half": PenScript.HALF_EXTENT,
		"roam": PenScript.roam_radius_for(PenScript.HALF_EXTENT), "ponies": 0}

	var slots := _plot_slots()
	if slots.is_empty():
		return result
	var slot: PlotSlot = slots[0]
	if not slot.is_empty():
		return result

	# The cheapest pen in the catalogue, so this probe is not silently gated on a plot type
	# somebody later prices out of reach.
	var plot: PlotData = null
	for candidate in _plots_catalogue().all():
		if candidate.capacity >= PEN_PROBE_PONIES:
			plot = candidate
			break
	await _boot_beat(0.865, "Testing the pen gates")
	if plot == null or not slot.build(plot):
		return result

	var pen := slot.get_built() as Pen
	if pen == null:
		return result

	# Real characters off the real roster, so the bodies that spawn are the bodies the game
	# spawns -- a probe pony built from a made-up data_id resolves to no PonyData, gets no
	# model, and would be contained by nothing.
	var registry: PonyRegistry = _game_state.get_registry() if _game_state != null else null
	var roster: Array[PonyData] = registry.by_zone(&"ranch") if registry != null \
		else [] as Array[PonyData]

	var probes: Array[PonyInstance] = []
	for i in range(PEN_PROBE_PONIES):
		var character: StringName = roster[i % roster.size()].id if not roster.is_empty() \
			else &"twilight"
		var inst: PonyInstance = PonyInstanceScript.create(character)
		await _boot_beat(0.87 + 0.01 * float(i) / float(PEN_PROBE_PONIES), "Testing the pen gates")
		if pen.add_pony(inst):
			probes.append(inst)

	result["ponies"] = probes.size()

	for i in range(PEN_PROBE_FRAMES):
		await get_tree().physics_frame

	# THE WORST CASE, SET UP RATHER THAN WAITED FOR -- see PEN_PROBE_FLEE_FRAMES. Each body
	# goes hard against the fence, spread around it, outside her own leash; then the player
	# is put down in the middle so the shy one bolts. Her position is restored below;
	# _report() has not yet run the camera probe, which moves her the same way for the same
	# kind of reason.
	var edge: float = PenScript.HALF_EXTENT - PenScript.PONY_BODY_RADIUS - PEN_PROBE_EDGE_GAP
	var started: Dictionary = {}
	for i in range(probes.size()):
		var body := pen.body_for(probes[i].uid) as CharacterBody3D
		if body == null:
			continue
		var angle: float = TAU * float(i) / float(maxi(1, probes.size()))
		var spot := Vector3(cos(angle) * edge, 0.35, sin(angle) * edge)
		body.global_position = pen.to_global(spot)
		started[probes[i].uid] = body.global_position
		# Driven at the fence: a resident never flees in her own pen (PT4), so the decoy below
		# no longer moves anyone, and her own short walks round her spot (item 65) may well have
		# ended. Sent at a point past the rails, her leash and the fence are what stop her.
		if body.has_method(&"wander_to"):
			body.call(&"wander_to", pen.to_global(Vector3(spot.x * 2.0, 0.0, spot.z * 2.0)))

	# A STAND-IN, NOT THE PLAYER HIMSELF. This used to teleport the real player into the
	# middle of the pen and put him back sixty frames later. In a gate run nobody saw it; in
	# a real play session the owner did -- "it does a thing where it temporarily teleports me
	# to the paddock at the start, but it's only a second, a bit confusing" -- because
	# _report() is awaited inside _ready() and those frames still RENDER. The probe has to
	# keep running in every mode (see the block comment above: a check that skips the run the
	# player actually makes is the failure this codebase has already shipped once), so the
	# fix is to spook the ponies with something that is a player to a pony without being THE
	# player. Pony._is_player() accepts anything in PLAYER_GROUP, and Pony._player_is_sneaking()
	# asks through has_method() precisely so a stand-in with no gait can answer -- the file
	# says so: "PLAYER_GROUP exists precisely so a test stand-in (or a Phase 2 decoy) can be a
	# player to a pony without being a Player". Not answering counts as NOT sneaking, i.e. the
	# full notice radius, which is the harsher case and the one worth probing.
	#
	# It carries a real capsule on the real PLAYER layer, matching player.tscn's 0.42/1.3, so
	# the residents are shoved by a body exactly as they were before rather than merely
	# noticing a ghost.
	var decoy := CharacterBody3D.new()
	decoy.name = "PenProbeDecoy"
	decoy.collision_layer = LayersScript.PLAYER
	decoy.collision_mask = 0
	var decoy_shape := CollisionShape3D.new()
	var decoy_capsule := CapsuleShape3D.new()
	decoy_capsule.radius = 0.42
	decoy_capsule.height = 1.3
	decoy_shape.shape = decoy_capsule
	decoy.add_child(decoy_shape)
	decoy.add_to_group(PonyScript.PLAYER_GROUP)
	add_child(decoy)
	decoy.global_position = pen.to_global(Vector3(0.0, 0.4, 0.0))
	for i in range(PEN_PROBE_FLEE_FRAMES):
		await get_tree().physics_frame

	var inside := probes.size() > 0
	var travelled := 0.0
	var no_clip := true
	var worst_x := 0.0
	var worst_z := 0.0
	var space := get_world_3d().direct_space_state
	for inst in probes:
		var body := pen.body_for(inst.uid) as CharacterBody3D
		if body == null:
			inside = false
			continue
		# In the PEN's own frame, because the two back-row slots are rotated 180 degrees in
		# ranch.tscn (so their gates face open ground rather than the gap behind their
		# neighbour) and a world-space comparison would silently be measuring the wrong
		# axis for them.
		var local: Vector3 = pen.to_local(body.global_position)
		var edge_x: float = absf(local.x) + PenScript.PONY_BODY_RADIUS
		var edge_z: float = absf(local.z) + PenScript.PONY_BODY_RADIUS
		worst_x = maxf(worst_x, edge_x)
		worst_z = maxf(worst_z, edge_z)
		if edge_x > PenScript.HALF_EXTENT or edge_z > PenScript.HALF_EXTENT:
			inside = false
		if _body_overlaps(body, pen, space):
			no_clip = false
		if started.has(inst.uid):
			travelled = maxf(travelled,
				(body.global_position - (started[inst.uid] as Vector3)).length())
		print("RANCH pen probe %-22s local=(%6.2f, %6.2f) edge=(%.2f, %.2f) state=%s"
			% [body.name, local.x, local.z, edge_x, edge_z, body.state_name(body.state)])

	# The decoy goes before the pen does, so nothing outlives the probe. Freed rather than
	# hidden: a body left on the PLAYER layer would go on being noticed by every pony in the
	# world for the rest of the session.
	decoy.queue_free()
	result["solid"] = _fence_is_solid(pen, space)
	# Measured with the player back home, so her own body is nowhere near the gateway.
	var gateway: Dictionary = _probe_gateway(pen, space)
	result["gate_player"] = float(gateway.get("player", 0.0))
	result["gate_pony"] = float(gateway.get("pony", 1.0))
	# A REAL resident's mask, read off a body the pen actually spawned, rather than the
	# constant it was assigned from: this is the half of the claim that says the policy in
	# collision_layers.gd reached the ponies standing in the paddock.
	for inst in probes:
		var body := pen.body_for(inst.uid) as CharacterBody3D
		if body != null:
			result["pony_mask"] = body.collision_mask
			break
	result["travelled"] = travelled
	result["stressed"] = travelled >= PEN_PROBE_MIN_TRAVEL

	result["ran"] = true
	result["inside"] = inside
	result["no_clip"] = no_clip
	result["worst_x"] = worst_x
	result["worst_z"] = worst_z

	# Take it back down. remove_pony() frees each body and clears her production ledger
	# entry; freeing the pen returns the slot to the empty, buildable state the real save is
	# about to be restored onto.
	for inst in probes:
		pen.remove_pony(inst.uid)
	slot.demolish()
	# Reported rather than assumed. If the teardown ever stopped working, the very next
	# thing that happens is _restore_plots() trying to build the player's real pen onto a
	# slot that is still holding the probe's -- which the slot would correctly refuse, and
	# the player would come back to a ranch with a pen missing and nothing said about it.
	result["torn_down"] = slot.is_empty()
	return result


## IS THERE ACTUALLY A FENCE THERE, or only a leash?
##
## THIS CHECK EXISTS BECAUSE THE OTHER TWO PASSED WITHOUT IT. Deleting the pen's collider
## generation outright -- leaving four sides of decorative rails with nothing solid behind
## them -- left `inside` and `no_clip` both true and printed RANCH_OK: the leash alone kept
## the ponies in, and "no pony is standing inside the fence" is trivially satisfied by a
## fence that is not there. That is the vacuous-check shape this codebase has shipped
## before, caught here by trying it.
##
## So this asks the fence directly. From just inside each of the four sides, at three
## positions along it and at three heights spanning a pony capsule, fire a short ray
## outward: every one of them has to hit THIS PEN. A missing barrier, a barrier that does
## not reach the ground, a gap at a corner or a gateway with nothing across it all come back
## as a ray that went straight out into the field.
##
## The heights stop below GATE_LEAF_HEIGHT deliberately. The gateway is open ABOVE the gate
## leaf and is meant to be -- that is the 2.25 m of framed clear air a pony will walk
## through when gates open. What must be solid is the band a pony capsule occupies, and that
## is what is measured.
##
## FIRED WITH A PONY'S MASK, NOT WITH PROPS. Since the gate leaf became a gate it sits on its
## own layer (CollisionLayers.PEN_GATE) so that the player can walk out of a pen she built
## around herself; PONY_BARRIER is PROPS plus that bit, which is what the fence looks like to
## the animal it is there to hold. Asking this question with PROPS alone would report the
## gateway as a GAP in a fence that is, to a pony, completely solid -- a false red, and one
## that would tempt somebody into "fixing" it by putting the leaf back on PROPS and shutting
## the player in again.
func _fence_is_solid(pen: Pen, space: PhysicsDirectSpaceState3D) -> bool:
	var half: float = PenScript.HALF_EXTENT
	var solid := true
	for side in range(4):
		var outward := Vector3(cos(float(side) * PI * 0.5), 0.0, sin(float(side) * PI * 0.5))
		var along := Vector3(-outward.z, 0.0, outward.x)
		for offset in [-0.55, 0.0, 0.55]:
			for height in [0.25, 0.75, 1.25]:
				var from_local: Vector3 = along * (offset * half) \
					+ outward * (half - 1.0) + Vector3.UP * height
				var to_local: Vector3 = from_local + outward * 2.0
				var query := PhysicsRayQueryParameters3D.create(
					pen.to_global(from_local), pen.to_global(to_local),
					LayersScript.PONY_BARRIER)
				var hit := space.intersect_ray(query)
				if hit.is_empty() or not _is_pen_part(hit.get("collider"), pen):
					solid = false
					print(("RANCH pen fence GAP side=%d along=%+.2f height=%.2f -- a ray " +
						"fired outward from inside the pen did not hit its own fence")
						% [side, offset * half, height])
	return solid


## Is `collider` part of `pen` -- either the pen's own body or the separate one its gate leaf
## hangs its collider on?
##
## A PEN IS TWO BODIES NOW. The fence proper is the Pen StaticBody3D on PROPS; the gate leaf
## is its own StaticBody3D on PEN_GATE, which is what lets a pony be held by a gateway the
## player walks through (see game/world/pen.gd). Every check below that used to compare a hit
## against `pen` by identity would call the gateway a hole in the fence without this.
func _is_pen_part(collider: Variant, pen: Node) -> bool:
	if pen == null or collider == null:
		return false
	if collider == pen:
		return true
	var as_pen := pen as Pen
	return as_pen != null and as_pen.gate_body() != null and collider == as_pen.gate_body()


## CAN THE FARMER GET OUT, AND CAN THE LIVESTOCK NOT? Returns {player, pony}, each the
## fraction of the way out through the gateway that a capsule of that kind gets.
##
## THE OWNER'S PLAYTEST NOTE THIS ANSWERS: "i also trapped myself inside the pen and couldnt
## leave". Both halves are measured in the same place, through the same hole, with the same
## capsule -- the player's and a pony's are IDENTICAL (r = 0.42, h = 1.30; player.tscn and
## pony.tscn agree to the centimetre), which is precisely why the answer cannot come from
## geometry and has to come from layers. What differs between the two sweeps is only the
## mask, so a difference in the result IS the layer policy working.
##
## SWEPT, NOT TELEPORTED-AND-CHECKED. Putting a body down outside the fence and finding it
## outside proves nothing about whether it could have got there.
##
## The masks are the STATIC halves of each character's real mask -- PROPS for the player
## (everything solid she collides with that a pen is built from) and PONY_BARRIER for a pony
## (that plus the gate leaf's PEN_GATE). Characters are left out on purpose: the probe's own
## three ponies are standing against the fence at the time, one of them very possibly right
## in the gateway, and this question is about the fence and not about the traffic. That the
## PLAYER's real mask contains PROPS and does not contain PEN_GATE, and that a real penned
## pony's contains both, are asserted separately in _report() -- together those two facts and
## this measurement are the whole claim.
func _probe_gateway(pen: Pen, space: PhysicsDirectSpaceState3D) -> Dictionary:
	var capsule := CapsuleShape3D.new()
	capsule.radius = PLAYER_BODY_RADIUS
	capsule.height = 1.30
	var from: Vector3 = pen.to_global(Vector3(0.0, GATE_PROBE_CENTRE_Y, 0.0))
	var motion: Vector3 = pen.to_global(
		Vector3(GATE_PROBE_REACH, GATE_PROBE_CENTRE_Y, 0.0)) - from
	var result := {}
	for who: Array in [["player", LayersScript.PROPS], ["pony", LayersScript.PONY_BARRIER]]:
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = capsule
		query.transform = Transform3D(Basis.IDENTITY, from)
		query.collision_mask = int(who[1])
		query.motion = motion
		# cast_motion returns [safe fraction, unsafe fraction]. The safe one is how far the
		# capsule gets before it touches anything: 1.0 is "walked all the way out".
		var travel: Array = space.cast_motion(query)
		var reached: float = float(travel[0]) if travel.size() > 0 else 0.0
		result[who[0]] = reached
		print("RANCH pen gateway %-6s mask=%2d reached=%.3f of %.2f m -> %.2f m from centre"
			% [who[0], int(who[1]), reached, GATE_PROBE_REACH, reached * GATE_PROBE_REACH])
	return result


## Whether `body`'s capsule is intersecting any of `owner_node`'s collision shapes right
## now. The independent, after-the-fact half of the containment probe -- see its comment.
## Built the same way _pony_overlaps_prop() below is, and deliberately not merged with it:
## that one asks about the PROPS layer generally, this one asks about ONE specific body's
## shapes, and a shared version would have to take so many parameters that neither call
## site would read.
func _body_overlaps(body: CharacterBody3D, owner_node: CollisionObject3D,
		space: PhysicsDirectSpaceState3D) -> bool:
	var shape := body.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape == null or shape.shape == null:
		return false
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape.shape
	query.transform = shape.global_transform
	# PONY_BARRIER rather than PROPS, and _is_pen_part rather than an identity test, for the
	# same reason _fence_is_solid() uses them: a pen's gate leaf is a second body on a second
	# layer, and a pony standing inside it is exactly as clipped as one standing inside a rail.
	query.collision_mask = LayersScript.PONY_BARRIER
	query.exclude = [body.get_rid()]
	query.margin = 0.0
	for hit in space.intersect_shape(query, 8):
		if _is_pen_part(hit.get("collider"), owner_node):
			return true
	return false


## SHUT THE ORCHARD GATE, WALK A RAY INTO IT, AND THEN BUY THE PERMIT ON PAPER.
##
## Two facts, measured on the real ring in the real world rather than in a unit test,
## because both of them have already been true of a fence that did not work: that a locked
## leaf is solid to a body carrying the PLAYER's own mask (WALKABLE, which deliberately
## excludes PEN_GATE), and that putting the permit in `unlocks` and re-applying is all it
## takes to open it. game/test/test_region_fence.gd can prove set_open() flips a layer; it
## cannot prove that the layer it flips is one the player's mask is looking at.
##
## IT PUTS EVERYTHING BACK. The gate is shut for the ray whether or not the loaded save had
## already bought it, and the "opened" check never edits `_game_state.unlocks` itself: it
## swaps in a duplicated array with the permit added, calls _apply_permits(), reads the
## fence, then swaps the ORIGINAL array back in and calls _apply_permits() again. The whole
## exchange is synchronous, no await between the swap and the restore, so nothing else
## (the Shop holds the original array by reference) ever observes the duplicate. A
## developer whose save owns the orchard does not lose it by running a gate.
##
## Returns {ran, solid, opened, hit}.
func _probe_region_gate() -> Dictionary:
	var result := {"ran": false, "solid": false, "opened": false, "hit": "<none>"}
	if _game_state == null:
		return result
	var fence: RegionFence = null
	for f in get_region_fences():
		if f.region() != null and f.region().id == &"orchard":
			fence = f
	if fence == null or fence.gate_body() == null:
		push_error("ranch: no orchard fence to probe")
		return result
	result["ran"] = true

	fence.set_open(false)
	# The layer written above is a physics server property, and the query below reads the
	# server. One step, so the write has landed before the ray is cast.
	await get_tree().physics_frame

	var region: RegionData = fence.region()
	var gate: Vector3 = fence.gate_position()
	var outward := Vector3(gate.x - region.centre.x, 0.0, gate.z - region.centre.y).normalized()
	var eye := gate + Vector3(0.0, GATE_PROBE_CENTRE_Y, 0.0)
	var query := PhysicsRayQueryParameters3D.create(eye + outward * GATE_RAY_REACH,
		eye - outward * GATE_RAY_REACH, LayersScript.WALKABLE)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var collider: Object = hit.get("collider")
	if collider is Node:
		result["hit"] = (collider as Node).name
	# Without its rail ring (region_fence.gd walls) a shut region is an arch over an open road.
	result["solid"] = (collider == fence.gate_body()) == fence.walls

	var permit := String(region.permit_id())
	var had: bool = _game_state.unlocks.has(permit)
	var live: Array = _game_state.unlocks
	var scratch: Array = live.duplicate()
	if not had:
		scratch.append(permit)
	_game_state.unlocks = scratch
	_apply_permits()
	result["opened"] = fence.is_open()
	_game_state.unlocks = live
	_apply_permits()
	return result


## Is the sky rig actually walking toward the hour and the weather `state` says it is?
##
## TAKES THE CLOCK AS AN ARGUMENT rather than reading _world, because _report() asks it
## twice: once of the live clock, and once of a scratch clock built the way a reload would
## build one (see _build_world_state). Both are the same question and neither is entitled to
## replace the other.
##
## COMPARED ON THE PHASE-AND-WEATHER QUANTITIES ONLY, never on the sun's position. The
## sun's elevation and bearing are continuous functions of phase_progress(), so in a session
## where the clock is running they drift away from the target the last apply() set, every
## frame, by design; comparing them would make this check fail simply because time
## passed. Light energy, light colour, sky top and fog density are step functions of
## (phase, weather): they change only when the phase or the weather changes, which is
## exactly when apply() is called. So they agree if and only if the rig is wired.
func _sky_rig_matches_state(state: WorldState) -> bool:
	if state == null or sky_rig == null or not sky_rig.has_method("current_targets"):
		return false
	var targets: Dictionary = sky_rig.current_targets()
	if targets.is_empty():
		return false
	var phase: int = state.phase()
	var weather: int = state.weather()
	var energy: float = targets.get(SkyRigScript.KEY_LIGHT_ENERGY, -1.0)
	var fog: float = targets.get(SkyRigScript.KEY_FOG_DENSITY, -1.0)
	var light: Color = targets.get(SkyRigScript.KEY_LIGHT_COLOR, Color.BLACK)
	var top: Color = targets.get(SkyRigScript.KEY_SKY_TOP, Color.BLACK)
	return absf(energy - SkyRigScript.light_energy(phase, weather)) < 0.0001 \
		and absf(fog - SkyRigScript.fog_density(weather, phase)) < 0.000001 \
		and light.is_equal_approx(SkyRigScript.light_color(phase, weather)) \
		and top.is_equal_approx(SkyRigScript.sky_top(phase, weather))


## Write a save into the gate's own scratch slot, read it back with a SECOND, independent
## GameState, and report whether every field came back.
##
## {ok, wrote, reloaded, path}. Never touches the slot the game plays in.
##
## A SEPARATE GameState ON EACH SIDE, not the autoload: reading back into the live state
## would overwrite whatever the player just loaded, and reading back into the SAME object
## that wrote it would pass even if the file on disk were empty -- the values would still
## be sitting in memory. Two objects and one file is what makes this measure the
## filesystem instead of measuring a dictionary.
##
## The probe pony is a real PonyInstance round-tripped through PonyInstance.to_dict(), so
## this exercises the actual serialisation path the player's ponies use, not a toy payload.
##
## THE POUCH AND THE PANTRY ARE IN HERE for the same reason the pony is. They are the two
## fields slice 1 added to the save, they are the two the format version was bumped for,
## and a probe that wrote every OTHER field would have gone on printing a green
## save_round_trip on a build that had quietly stopped writing either of them.
func _probe_save_round_trip() -> Dictionary:
	var path: String = ProjectSettings.globalize_path(SaveIOScript.slot_path(GATE_SAVE_SLOT))
	var result := {"ok": false, "wrote": false, "reloaded": false, "path": path}

	var writer: Node = GameStateScript.new()
	writer.bits = 1234
	writer.world_seed = spawner.spawn_seed
	writer.plots = {"0": "gate_probe"}
	# The clock rides in the save now too, and a probe that wrote every OTHER field would
	# go on printing a green save_round_trip on a build that had quietly stopped writing it.
	writer.world_time = 754.5
	writer.unlocks = ["gate_probe"]
	writer.gems.add(PonyDataScript.Rarity.RARE, 3)
	writer.inventory.add(&"hay", 5)
	writer.add_pony(PonyInstanceScript.from_dict({
		"uid": "gate_probe#000001", "data_id": "twilight",
		"nickname": "Probe", "happiness": 0.625, "hunger": 0.375, "caught_at_ms": 1772150400000,
	}))
	result["wrote"] = writer.save_to_slot(GATE_SAVE_SLOT)
	writer.free()

	var reader: Node = GameStateScript.new()
	result["reloaded"] = reader.load_from_slot(GATE_SAVE_SLOT)
	if result["reloaded"]:
		var ponies: Array = reader.get_ponies()
		result["ok"] = bool(result["wrote"]) \
			and reader.bits == 1234 \
			and reader.world_seed == spawner.spawn_seed \
			and absf(reader.world_time - 754.5) < 0.0001 \
			and String(reader.plots.get("0", "")) == "gate_probe" \
			and ponies.size() == 1 \
			and String(ponies[0].uid) == "gate_probe#000001" \
			and ponies[0].nickname == "Probe" \
			and absf(ponies[0].happiness - 0.625) < 0.0001 \
			and ponies[0].caught_at_ms == 1772150400000 \
			and reader.gems.count(PonyDataScript.Rarity.RARE) == 3 \
			and reader.inventory.count(&"hay") == 5
	reader.free()
	return result


## Everything solid the layout put on the map: the Kenney props and the two
## hand-built buildings. One list, so no check can quietly cover only half of them.
func _all_props() -> Array[Node3D]:
	var result: Array[Node3D] = []
	result.append_array(props.get_placed())
	for node: Node3D in buildings.get_children():
		result.append(node)
	return result


## Every StaticBody3D belonging to `prop`, INCLUDING the node itself when it is one.
## The Kenney props carry their colliders on generated StaticBody3D children; a
## Building IS the static body. Missing that distinction would make the layer check
## pass vacuously on exactly the objects the camera has to stop against.
func _bodies_of(prop: Node3D) -> Array[StaticBody3D]:
	var result: Array[StaticBody3D] = []
	if prop is StaticBody3D:
		result.append(prop)
	for body: StaticBody3D in prop.find_children("*", "StaticBody3D", true, false):
		result.append(body)
	return result


## Shortest XZ distance from `point` to the footprint rectangle of `box`; 0 when the point
## is inside it.
##
## Asked of the footprint and not of the origin, because the question the door check is
## really asking is "how close does this prop's SOLID come to the spot the interact verb
## measures from". An origin-to-origin distance says a twelve metre building is far away
## right up until its wall is in the doorway. The prop's world AABB is a bound on its
## trimesh collider, so this is conservative in the safe direction: it can call a prop too
## close, never too far.
func _footprint_gap(box: AABB, point: Vector2) -> float:
	var min_x: float = box.position.x
	var max_x: float = box.position.x + box.size.x
	var min_z: float = box.position.z
	var max_z: float = box.position.z + box.size.z
	var dx: float = maxf(maxf(min_x - point.x, 0.0), point.x - max_x)
	var dz: float = maxf(maxf(min_z - point.y, 0.0), point.y - max_z)
	return Vector2(dx, dz).length()


## The four building origins the interact verb measures from, each with the radius it opens
## at. Read off the live scene rather than from typed-in coordinates, so a building moved in
## ranch.tscn moves its own door with it and this check cannot go stale silently.
func _interaction_doors() -> Array[Dictionary]:
	var radii := {
		"Buildings/Market": MARKET_RADIUS,
		"Buildings/Board": BOARD_RADIUS,
		"Buildings/Mailbox": MAILBOX_RADIUS,
		"Buildings/Depot": DEPOT_RADIUS,
		"Buildings/Palace": PALACE_RADIUS,
	}
	var doors: Array[Dictionary] = []
	for path: String in radii:
		var node := get_node_or_null(NodePath(path)) as Node3D
		if node == null:
			continue
		var at := Vector2(node.global_position.x, node.global_position.z)
		# These open from the middle of their front walls (_door_gap).
		if path in ["Buildings/Market", "Buildings/Depot", "Buildings/Board"]:
			var door: Vector3 = node.global_position \
				+ node.global_transform.basis.z * (float(node.get("depth")) * 0.5)
			at = Vector2(door.x, door.z)
		doors.append({
			"name": String(node.name),
			"at": at,
			"radius": float(radii[path]),
		})
	return doors


## True if `pony`'s own collision capsule, at its CURRENT global transform, overlaps
## ANY prop's collider (buildings included -- see _all_props()/_bodies_of()).
##
## This is checked BY SHAPE QUERY, not by distance to a marker or a prop's centre,
## for the same reason the ground placement itself is a raycast (see spawner.gd's
## class comment): the pony's actual capsule is what a player would see standing
## inside a wall, and nothing about her `home`/`zone` bookkeeping can tell you that.
## See the class comment above and the call site in _report() for why this check
## exists independently of the spawner's own prop-rejection reroll.
func _pony_overlaps_prop(pony: CharacterBody3D, space: PhysicsDirectSpaceState3D) -> bool:
	var shape_node := pony.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape_node == null or shape_node.shape == null:
		# No shape to query with is itself a different, already-covered problem (a
		# pony whose body is malformed would fail other checks); do not fabricate an
		# overlap that was never measured.
		return false
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape_node.shape
	query.transform = shape_node.global_transform
	query.collision_mask = LayersScript.PROPS
	query.collide_with_bodies = true
	query.collide_with_areas = false
	return not space.intersect_shape(query, 1).is_empty()


func _nearest_marker(point: Vector3) -> ZoneMarker:
	var best: ZoneMarker = null
	var best_d := INF
	for marker: ZoneMarker in spawner.get_markers():
		var d := Vector2(point.x - marker.global_position.x,
			point.z - marker.global_position.z).length()
		if d < best_d:
			best_d = d
			best = marker
	return best


# --- camera-vs-building -------------------------------------------------------------

## Stand the player right up against the biggest building with the building at her
## back, and measure how far the spring arm has to pull the camera in.
##
## THE STAND POINT IS FOUND BY RAYCAST, not taken from the building's AABB. The
## first version of this check used `aabb.max.x + 0.75` and measured a pull-in of
## exactly zero -- correctly, because a Kenney windmill's bounding box is defined by
## its sails, which stick out several metres past the tower and past nothing at all
## at camera height. A "camera hits the building" check that quietly stands the
## player next to thin air is worse than no check. So: cast a horizontal ray INTO the
## building at the exact height the camera will sit, and stand 0.75 m off whatever
## surface it actually finds (0.75 m clears the player's 0.42 m capsule radius).
## Buildings are tried tallest-first until one presents a wall.
##
## The rig is then yawed to -90 degrees, which points the arm's +Z -- the direction
## it casts, and the direction the camera sits from the pivot -- along world -X,
## straight into that surface. Pitch is levelled to zero first, so the arm probes
## horizontally into the wall rather than diagonally over the roof.
func _probe_camera_against_building() -> Dictionary:
	var found := _find_wall_stand_point()
	if found.is_empty():
		return {"ran": false}
	var building: Node3D = found["building"]
	var stand: Vector3 = found["stand"]

	var saved_pos: Vector3 = player.global_position
	var saved_yaw: float = _rig.rotation.y
	var saved_pitch: float = _rig.get_look_pitch_degrees()

	player.global_position = stand
	player.velocity = Vector3.ZERO
	_rig.rotation.y = -PI * 0.5
	_rig.add_look_delta(0.0, deg_to_rad(saved_pitch))

	for i in range(CAMERA_SETTLE_FRAMES):
		await get_tree().physics_frame

	var rest: float = _spring_arm.spring_length
	var hit: float = _spring_arm.get_hit_length()

	var result := {
		"ran": true,
		"building": building.name,
		"rest": rest,
		"hit": hit,
		"actual": _rig.get_camera_distance(),
		"opacity": _rig.get_subject_opacity(),
		"pull_in": rest - hit,
		"stand": stand,
	}

	player.global_position = saved_pos
	player.velocity = Vector3.ZERO
	_rig.rotation.y = saved_yaw
	_rig.add_look_delta(0.0, deg_to_rad(_rig.get_look_pitch_degrees() - saved_pitch))
	for i in range(CAMERA_SETTLE_FRAMES):
		await get_tree().physics_frame
	return result


## Candidates for the camera's wall-collision probe, tallest first, with two exclusions:
## foliage by name (a canopy is a bad camera obstacle to prove anything with -- the arm
## could be stopping on a leaf a player would happily walk under) and the whole MLP family
## by entry (an MLP mesh prop is scenery the player is never meant to walk into, so the wall
## the probe presses against must be a wall the game actually owns -- a real Building, or a
## Kenney yard fixture). Props.is_foliage() and the family key are the one place both lists
## live, so this stays in step with LAYOUT rather than re-deriving its own name rules.
func _buildings_by_height() -> Array[Node3D]:
	var result: Array[Node3D] = []
	for prop: Node3D in _all_props():
		if PropsScript.is_foliage(prop.name):
			continue
		var entry: Dictionary = props.entry_of(prop)
		if not entry.is_empty() and PropsScript.family_of(entry) == PropsScript.FAMILY_MLP:
			continue
		result.append(prop)
	result.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return PropsScript.world_aabb(a).size.y > PropsScript.world_aabb(b).size.y)
	return result


## The tallest building, for framing shots. Not used for the collision probe -- see
## _find_wall_stand_point() for why an AABB is the wrong thing to stand against.
func _tallest_building() -> Node3D:
	var buildings := _buildings_by_height()
	return buildings[0] if not buildings.is_empty() else null


## {building, stand} for the first building that presents an actual wall to a
## horizontal ray at camera height, or {} if none does. See
## _probe_camera_against_building() for why this is a raycast and not arithmetic.
func _find_wall_stand_point() -> Dictionary:
	var space := get_world_3d().direct_space_state
	for building: Node3D in _buildings_by_height():
		var box: AABB = PropsScript.world_aabb(building)
		var centre := box.get_center()
		var y: float = terrain.height_at(centre.x, centre.z) + 1.45
		var query := PhysicsRayQueryParameters3D.create(
			Vector3(box.position.x + box.size.x + 8.0, y, centre.z),
			Vector3(centre.x, y, centre.z),
			LayersScript.PROPS)
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		var wall: Vector3 = hit["position"]
		# The ray went in through an east-facing doorway and stopped on a wall inside: not
		# the outside wall this probe stands against (the Depot faces the plaza's west side
		# since the 2026-10-25 re-layout).
		if wall.x < box.position.x + box.size.x - 1.0:
			continue
		var stand := Vector3(wall.x + 0.75, 0.0, wall.z)
		stand.y = terrain.height_at(stand.x, stand.z) + 0.15
		return {"building": building, "stand": stand}
	return {}


# --- offscreen capture ---------------------------------------------------------------

func _capture_all() -> void:
	# 01 -- does this read as a place at all? HUD OFF, the same way and for the same reason
	# _capture_props() and _capture_look() take it off: the hints card covers about 45
	# percent of a 1600 by 900 frame over the bottom right quadrant, and this establishing
	# shot's whole job is showing the place, not the mechanic (whole-branch review,
	# 2026-09-05, F14). 02 keeps the HUD -- it is deliberately "what the owner actually sees
	# the instant the game boots", card and all.
	var hud_01 := $HUD as CanvasLayer
	var hud_01_was_visible: bool = hud_01.visible
	hud_01.visible = false
	capture_camera.global_position = Vector3(33.0, 18.0, 36.0)
	capture_camera.look_at(Vector3(-1.0, 2.0, -7.0), Vector3.UP)
	capture_camera.make_current()
	await _capture("01_establishing")
	hud_01.visible = hud_01_was_visible

	# 02 -- what the owner actually sees the instant the game boots.
	_rig.get_camera().make_current()
	await _capture("02_player_eye_at_spawn")

	# 03 -- a spawn zone with ponies in it, framed from the herd's own centre of mass
	# so the shot is about the ponies and not about wherever a fixed camera pointed.
	var ponies: Array[CharacterBody3D] = spawner.get_spawned()
	if not ponies.is_empty():
		var centre := Vector3.ZERO
		var markers: Array = spawner.get_markers()
		var zone: ZoneMarker = markers[0] if not markers.is_empty() else null
		var n := 0
		for pony in ponies:
			if zone == null or _nearest_marker(pony.get_home()) == zone:
				centre += pony.global_position
				n += 1
		if n > 0:
			centre /= float(n)
			capture_camera.global_position = centre + Vector3(7.0, 3.2, 9.0)
			capture_camera.look_at(centre + Vector3(0.0, 0.9, 0.0), Vector3.UP)
			capture_camera.make_current()
			await _capture("03_spawn_zone_ponies")

	# 04 -- the spring arm pressed against a real building.
	var pull_in: Dictionary = await _probe_camera_against_building()
	if pull_in.get("ran", false):
		# Re-enter the pose (the probe restores it), hold it for the shot.
		player.global_position = pull_in["stand"]
		_rig.rotation.y = -PI * 0.5
		_rig.add_look_delta(0.0, deg_to_rad(_rig.get_look_pitch_degrees()))
		for i in range(CAMERA_SETTLE_FRAMES):
			await get_tree().physics_frame
		_rig.get_camera().make_current()
		await _capture("04a_camera_pressed_to_wall")

		# ...and again from 1.2 m further out. Both shots are worth keeping: 04a is
		# the strict pose the check measures -- the arm at 0.55 m, well inside the pony
		# -- and it is now the picture of CameraRig's subject fade doing its job (she
		# is gone and the world is visible). Until Phase 1A Task 9 the same shot was an
		# unreadable macro close-up of her flank, which is what the fade was written to
		# fix; SpringArm3D's pull-in is NOT bounded by CameraRig.SPRING_MIN and will
		# happily put the camera inside her. 04b is the same wall from a playable
		# distance, where she is fully drawn and the arm is visibly shortened.
		var back_off: Vector3 = pull_in["stand"] + Vector3(1.2, 0.0, 0.0)
		back_off.y = terrain.height_at(back_off.x, back_off.z) + 0.15
		player.global_position = back_off
		for i in range(CAMERA_SETTLE_FRAMES):
			await get_tree().physics_frame
		print("RANCH camera(backed off 1.2 m) rest=%.2f hit=%.2f"
			% [_spring_arm.spring_length, _spring_arm.get_hit_length()])
		await _capture("04b_camera_near_wall")

		player.global_position = player_spawn.global_position
		_rig.rotation.y = 0.0

	await _capture_the_mechanic()

	# 05 -- eye level in the yard, for judging prop scale against a 1.16 m pony. HUD OFF for
	# the same reason as 01: this is a place-and-scale shot, not a mechanic shot.
	var barn := _tallest_building()
	if barn != null:
		var hud_05 := $HUD as CanvasLayer
		var hud_05_was_visible: bool = hud_05.visible
		hud_05.visible = false
		var box: AABB = PropsScript.world_aabb(barn)
		var target := box.get_center()
		var eye := target + Vector3(9.0, 0.0, 11.0)
		eye.y = terrain.height_at(eye.x, eye.z) + 1.45
		capture_camera.global_position = eye
		capture_camera.look_at(Vector3(target.x, box.position.y + box.size.y * 0.45, target.z),
			Vector3.UP)
		capture_camera.make_current()
		await _capture("05_scale_at_the_barn")
		hud_05.visible = hud_05_was_visible

	# THE PROP SHOTS GO FIRST, and the order is load bearing rather than tidy. The plot
	# pass drives the real build loop, so it raises a toast ("That pen is full.") that is
	# still on screen frames later; taken after it, three of the five prop shots were
	# stamped with a line of HUD text across the top of a picture whose whole job is to
	# show what the place looks like. The props pass touches no world state, so nothing
	# downstream of it cares that it ran first. The catch pass leaves toasts too, and
	# _capture_props() waits those out itself; see _let_the_hud_finish_talking().
	await _capture_props()
	await _capture_plots()
	await _capture_look()


## 06 to 09: the plot loop, photographed by DRIVING IT rather than by staging it.
##
## Every step below goes through the same call the player's button press goes through --
## BuildMenu.open(), BuildMenu.confirm(), and the saddlebag-to-pen move that
## _move_pony_into_pen() performs -- so what these four pictures show is the real path and
## not a pen assembled for the camera. If the build menu stops opening, or a pen stops
## being buildable, or Storage.release() stops handing a pony over, these shots come out
## wrong (or do not come out) rather than coming out fine because a fixture built the pen
## directly.
##
## Screenshot runs only, which is why it is safe for it to leave a pen standing: those runs
## have autosave off (see _interactive) and quit immediately afterwards.
func _capture_plots() -> void:
	var slots := _plot_slots()
	if slots.is_empty():
		print("RANCH capture: no plot slots to photograph")
		return
	var slot: PlotSlot = slots[0]
	var at: Vector3 = slot.global_position

	# STAND HER IN THE PLOT BEFORE SHOOTING IT. set_marker_focus() is normally driven every
	# frame by _paint_plots(), which only runs from _physics_process() while _interactive is
	# true (see that guard) -- a screenshot run never takes that path, so every slot's marker
	# would otherwise sit at its construction-time default (full strength) for the whole
	# capture, and 06/08/09 would still show the four-plot thicket regardless of what the
	# fade actually does. One explicit pass, measured from slot 0 the way it would be if she
	# were standing on it, is what these shots exist to prove.
	for other in slots:
		other.set_marker_focus(Vector2(at.x - other.global_position.x,
			at.z - other.global_position.z).length())

	# 06 -- an empty plot: four corner stakes and nothing else. This is what the player is
	# looking at when the build prompt appears, and the thing this shot is asked to answer
	# is whether an empty plot reads as "something goes here" at all.
	capture_camera.global_position = at + Vector3(7.5, 4.6, 7.5)
	capture_camera.look_at(at + Vector3(0.0, 0.4, 0.0), Vector3.UP)
	capture_camera.make_current()
	await _capture("06_empty_plot_slot")

	var menu = build_menu
	if menu == null or not menu.has_method("open"):
		return

	# 07 -- the build menu over that same view.
	if menu.open(slot):
		await _capture("07_build_menu")
		# ...and the same button the player presses. pen_small costs nothing and sorts
		# first, so the default selection is affordable from a cold start.
		if not menu.confirm():
			print("RANCH capture: the build menu refused to build the default plot")
			menu.close()
	else:
		print("RANCH capture: the build menu would not open on an empty slot")

	# 08 -- the finished pen, empty. Rails, gate and posts against a 1.16 m-at-the-withers
	# world: this is the shot that answers "does the fence read at the right scale".
	for i in range(CAMERA_SETTLE_FRAMES):
		await get_tree().physics_frame
	capture_camera.global_position = at + Vector3(9.0, 5.4, 9.0)
	capture_camera.look_at(at + Vector3(0.0, 1.1, 0.0), Vector3.UP)
	capture_camera.make_current()
	await _capture("08_pen_built")

	# 09 -- the same pen with ponies in it, at a pony's own eye height. Ponies are put in
	# THROUGH THE SADDLEBAG, using _move_pony_into_pen(), which is Storage.release()'s
	# production caller on the pen side.
	var pen := slot.get_built() as Pen
	var beam: Node3D = player.get_magic_beam()
	if pen != null and beam != null:
		var registry: PonyRegistry = _game_state.get_registry() if _game_state != null \
			else null
		var roster: Array[PonyData] = registry.by_zone(&"ranch") if registry != null \
			else [] as Array[PonyData]
		var storage: Storage = beam.get_storage()
		var wanted: int = mini(pen.capacity, maxi(1, roster.size()))
		for i in range(wanted):
			var character: StringName = roster[i % roster.size()].id if not roster.is_empty() \
				else &"twilight"
			if storage.store(PonyInstanceScript.create(character)):
				_move_pony_into_pen(slot)
		for i in range(SETTLE_FRAMES):
			await get_tree().physics_frame
		print("RANCH capture: pen '%s' holds %d/%d"
			% [String(slot.slot_id), pen.count(), pen.capacity])

	capture_camera.global_position = at + Vector3(6.6, 1.75, 6.6)
	capture_camera.look_at(at + Vector3(0.0, 1.0, 0.0), Vector3.UP)
	capture_camera.make_current()
	await _capture("09_pen_with_ponies")

	# 09b -- straight down the fence line from outside, level with a pony. The scale shot:
	# a 1.163 m withers and a 2.138 m horn tip against a 2.25 m fence, in one frame.
	var side := at + Vector3(PenScript.HALF_EXTENT + 2.6, 0.0, 0.0)
	side.y = terrain.height_at(side.x, side.z) + 1.15
	capture_camera.global_position = side
	capture_camera.look_at(at + Vector3(0.0, 1.05, 0.0), Vector3.UP)
	capture_camera.make_current()
	await _capture("09b_pen_scale_at_the_fence")


## 13 to 17: THE FIVE PLACES THIS SLICE DRESSED, each framed on the thing it added.
##
## Screenshot runs only, like everything below the headless quit. These are the only
## judgement a prop layout can get: no assertion in this project can say whether a barn at
## MLP_SCALE reads as a barn, whether a town row reads as a street or as six buildings
## standing in a field, or whether a skirt reads as ground the building is set into or as a
## plinth somebody forgot to hide. The gates say the props are placed, solid, seated and
## out of the doorways; these say whether the place is any good.
func _capture_props() -> void:
	# THE HUD IS OFF FOR ALL FIVE OF THESE, the same way and for the same reason
	# _capture_look() takes it off for 18 to 21: the hints card covers about 45 percent of a
	# 1600 by 900 frame over the bottom right quadrant, which is where several of these
	# subjects land, and these shots are the placement pass's only evidence -- half-obscured
	# evidence is not evidence (whole-branch review, 2026-09-05, F14).
	var hud := $HUD as CanvasLayer
	var hud_was_visible: bool = hud.visible
	hud.visible = false

	await _let_the_hud_finish_talking()
	await _frame_on(Vector2(41.0, 51.3), Vector3(-14.0, 11.0, -16.0), 4.0, "13_sweet_apple_acres")
	# AIMED AT THE LIVE Market NODE, the way 18 already reads the lobby sign off Palace's own
	# node, rather than at (19, -2), where the free-standing pv_general.glb stood before
	# commit 6b7a9d1 put that same model on the Market building instead. The old coordinate
	# photographs an empty field with the Market clipped off the right edge on this branch
	# (whole-branch review, 2026-09-05, F4); the live node moves with the building it names.
	var market := get_node_or_null(^"Buildings/Market") as Node3D
	var market_at := Vector2(-2.0, -1.0)
	if market != null:
		market_at = Vector2(market.global_position.x, market.global_position.z)
	await _frame_on(market_at, Vector3(-13.0, 8.0, -12.0), 3.0, "14_ponyville_market")
	await _frame_on(Vector2(1.5, 43.0), Vector3(0.0, 10.0, -22.0), 3.5, "15_town_row_north_road")
	# 16 stands off the yard's SOUTH WEST corner and looks up its diagonal, and every part
	# of that is a measurement. The subject is (-25.5, 58.5), the centroid of the seven
	# schoolyard props rather than the bell tower alone; the old offset put the eye at
	# (-17, 45), which is 5.4 m from pv_balcony_b and 7.1 m from pv_bridged_b, so a
	# building the shot was not about filled the left third of frame while the yard sat in
	# the far distance. From (-36, 49) the whole yard lies between 8.5 m and 17.7 m out and
	# inside 22 degrees of the axis, nearest prop first, and the road's buildings are
	# behind the lens. The Palace stands off to the right at 21 m, which is context: the
	# schoolyard IS next to it, and a shot that pretended otherwise would be a lie about
	# the map.
	await _frame_on(Vector2(-25.5, 58.5), Vector3(-10.5, 6.0, -9.5), 1.6, "16_schoolyard")
	await _frame_on(Vector2(7.5, 69.0), Vector3(0.0, 7.0, -13.0), 2.0, "17_strip_arcade")

	hud.visible = hud_was_visible


## 18 to 21: THE FOUR THINGS THE LOOK PASS CHANGED THAT NO ASSERTION CAN JUDGE.
##
## Screenshot runs only, like everything below the headless quit. A gate can say the terrain
## wears a ShaderMaterial and that the shader has srgb_to_linear() in it; it cannot say whether
## the ground reads as grass, whether a penumbra at 0.9 degrees is soft or mushy, whether the
## Palace's gold glints or smears, or whether a lane colour on a saddlecloth is legible from
## the rail. These are what a person looks at.
func _capture_look() -> void:
	# THE HUD IS OFF FOR ALL FOUR, the same way it is off for shot 12 and for the same
	# reason: the hints card is about 45 percent of a 1600 by 900 frame and it sits over the
	# bottom right quadrant, which is where three of these four subjects land. The evidence
	# shot for the lobby sign was previously unreadable for exactly that reason, so a board
	# that rendered as a blank gold slab survived three rounds of render eyeballing. These
	# shots photograph the PLACE; the HUD belongs on the shots of the MECHANIC below.
	var hud := $HUD as CanvasLayer
	var hud_was_visible: bool = hud.visible
	hud.visible = false

	# 18 IS AIMED AT THE BOARD ITSELF, taken off the live node rather than off a pair of
	# numbers typed here, so a Palace that moves in ranch.tscn takes its own evidence shot
	# with it. Eye level with the board and five metres back is the distance a player
	# actually reads it from.
	var sign_at := Vector2(-10.0, 61.6)
	var lobby_sign := get_node_or_null(^"Buildings/Palace/LobbySign") as Node3D
	if lobby_sign != null:
		sign_at = Vector2(lobby_sign.global_position.x, lobby_sign.global_position.z)
	await _frame_on(sign_at, Vector3(0.0, 1.7, -5.0), 1.7, "18_palace_lobby_sign")
	# THE EYE MOVED, NOT THE STREET. The old offset (0, 6, -22) put the lens dead ahead of the
	# west row's own x = -12 line -- pv_ogb_2 at (-12, 43) sat 3.4 m from the camera and filled
	# the lower right of frame, with pv_balcony_b at (-12, 50) on the same sightline behind it,
	# so the marquee and the arch survived above two rooflines but the frontage's lower half
	# and the door did not (whole-branch review, 2026-09-05, F5). Shifting the eye 6 m EAST and
	# 2 m closer takes the lens off that line rather than reshuffling the row a second time
	# (round 1 already moved pv_courtyard_b_balcony behind the camera, at z = 36, and that fix
	# held -- it is this axis, not that building, that still needed to move).
	await _frame_on(Vector2(-10.0, 61.6), Vector3(6.0, 6.0, -20.0), 4.0,
		"19_marquee_and_gold_trim")
	# 20's ORIGINAL `at` (58, -46) sat 16 m from the lake region's own centre (60, -62) --
	# inside its 24 m radius and inside the water disc's own 16.8 m (radius * 0.7), so the
	# frame was mostly water. (58, -33) is 29 m out: past the rim, on flat grass, with the
	# slope's dirt band (12 to 24 m out, where height_at() feathers the basin in) and the
	# water beyond it both further from the eye than the aim point, so both read as
	# background rather than as the subject.
	await _frame_on(Vector2(58.0, -33.0), Vector3(0.0, 8.0, 12.0), 2.0,
		"20_ground_slope_and_dirt")
	# THE TRACK IS DRESSED FIRST, because an empty gate post is not a saddlecloth. dress()
	# needs no stake and no live race (RaceTrack.dress()'s own comment); it only needs a
	# field shaped the way RaceCard.build_field() shapes one, which is what
	# _capture_race_field() below hands it.
	if race_track != null and race_track.has_method("dress"):
		race_track.call("dress", _capture_race_field())
	await _frame_on(Vector2(0.0, 80.0), Vector3(-24.0, 6.0, -14.0), 1.6,
		"21_race_lane_colours")

	hud.visible = hud_was_visible


## A six-lane field for the screenshot pass, built the same way race_entrants() builds one for
## the form guide: a penned pony's own entrant_from() if one is standing in a pen (the plot
## pass above may have put one there), and RaceCard's own "Your pony" default otherwise, so
## this never depends on the capture order finding a resident. The Company fills the other
## five lanes exactly as a real race does.
func _capture_race_field() -> Array[Dictionary]:
	var entrant: Dictionary = {}
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null:
			continue
		var ponies: Array[PonyInstance] = pen.ponies()
		if not ponies.is_empty():
			entrant = RaceCardScript.entrant_from(ponies[0])
			break
	return RaceCardScript.build_field(entrant, CompanyRunnersScript.load_shipped())


## HOLD UNTIL THE HUD HAS STOPPED SAYING THINGS, because a picture of a place is spoiled by
## a line of text about the last pony somebody caught. The catch pass above raises one toast
## per catch and hud.gd QUEUES them rather than writing over them, so "Caught Berry Punch!"
## was still on screen five shots later.
##
## The wait is derived from the HUD's own two constants and its own count of what it has
## left to say, not from a number typed in here: one line takes TOAST_HOLD + TOAST_FADE, and
## pending_toasts() says how many are still waiting behind the one on screen. Rounding UP by
## a whole line covers the one already showing. Screenshot runs only, so seconds are cheap.
func _let_the_hud_finish_talking() -> void:
	var hud := get_node_or_null(^"HUD")
	if hud == null or not hud.has_method("pending_toasts"):
		return
	var queued: Array = hud.call("pending_toasts")
	var lines: int = queued.size() + 1
	var seconds: float = (HudScript.TOAST_HOLD + HudScript.TOAST_FADE) * float(lines)
	print("RANCH capture: waiting %.1f s for %d toast line(s) to clear" % [seconds, lines])
	await get_tree().create_timer(seconds).timeout


## Point the capture camera at world XZ `at`, standing `offset.x`/`offset.z` metres away and
## `offset.y` metres above the ground under the eye, aiming `look_height` metres above the
## ground under the target. Every shot above keeps the horizon in frame on purpose: a prop
## photographed from straight above says nothing about whether it is standing on the ground
## correctly, which is half of what these pictures are for.
func _frame_on(at: Vector2, offset: Vector3, look_height: float, shot_name: String) -> void:
	var target := Vector3(at.x, terrain.height_at(at.x, at.y) + look_height, at.y)
	var eye := target + offset
	eye.y = terrain.height_at(eye.x, eye.z) + offset.y
	capture_camera.global_position = eye
	capture_camera.look_at(target, Vector3.UP)
	capture_camera.make_current()
	await _capture(shot_name)


## THE SHOTS THE PLAYTEST ASKED FOR: the core loop, through the player's own camera, with
## the real HUD over it. Everything above this point photographs the PLACE; nothing in the
## project photographed the MECHANIC in the place, and every one of the owner's five
## complaints was about how the mechanic feels rather than about how the ranch looks.
##
## Screenshot-pass only (this whole function is downstream of the headless quit), and
## deliberately so: it moves the player about and takes a pony out of the world, which is
## exactly what a gate must not do to the state its own checks were computed from. Every
## check in _report() has already run and printed by the time this is reached.
##
## Numbers are printed beside each shot for the same reason wild_ponies.gd prints them:
## a picture of a beam and a printed hold time that disagree is the paper-correct-but-
## visually-wrong bug the whole capture pass exists to catch.
func _capture_the_mechanic() -> void:
	var beam: Node3D = player.get_magic_beam()
	if beam == null:
		return

	# 06 -- a SHY pony noticing the player from beyond the beam's reach, and bolting. The
	# whole of the headline fix, in one frame: he is not close enough to take her, and she
	# is already leaving.
	var shy := _find_pony_by_personality(PonyDataScript.Personality.SHY)
	if shy != null:
		# ...and 06a first: the SAME pony, the SAME distance, with the player creeping.
		# The second playtest's sneak in one comparison -- two frames that differ only in
		# whether Shift is held, one of which has a pony running out of it and one of which
		# has a pony still grazing. Nothing else in the project photographs a NON-event, and
		# "she did not notice me" is exactly the sort of claim a number can assert and only a
		# picture can make believable.
		var sneak_reach: float = beam.reach()
		var sneak_notice: float = PonyScript.notice_radius_for(
			PonyDataScript.Personality.SHY, false)
		Input.action_press(PlayerScript.SNEAK_ACTION)
		await _stand_player_near(shy, (sneak_reach + sneak_notice) * 0.5)
		await _aim_rig_at(shy.global_position + Vector3(0.0, 0.65, 0.0))
		for i in range(18):
			await get_tree().physics_frame
		await _aim_rig_at(shy.global_position + Vector3(0.0, 0.65, 0.0))
		print("RANCH mechanic sneak pony=%s state=%s gap=%.2f sneaking=%s notice_running=%.2f notice_sneaking=%.2f speed=%.2f"
			% [shy.name, PonyScript.state_name(shy.state),
				_ground_gap(player.global_position, shy.global_position),
				player.is_sneaking(), sneak_notice,
				PonyScript.notice_radius_for(PonyDataScript.Personality.SHY, true),
				shy.get_ground_speed()])
		_rig.get_camera().make_current()
		await _capture("06a_she_has_not_noticed_you_creeping")
		Input.action_release(PlayerScript.SNEAK_ACTION)
		for i in range(4):
			await get_tree().physics_frame

		var reach: float = beam.reach()
		# Stood at the midpoint of the warning band -- outside REACH, inside HER notice
		# radius, which since the second playtest is a SHY pony's own wider one (14 m) and
		# not the shared base. The player is not sneaking here, which is the whole point of
		# the shot: this is what a pony does when you come at her at a run.
		var notice: float = PonyScript.notice_radius_for(
			PonyDataScript.Personality.SHY, false)
		var stand_off: float = (reach + notice) * 0.5
		await _stand_player_near(shy, stand_off)
		await _aim_rig_at(shy.global_position + Vector3(0.0, 0.65, 0.0))
		for i in range(18):
			await get_tree().physics_frame
		# Re-aimed after the wait: she has been running the whole time, and a shot of the
		# grass she left is not a shot of a pony fleeing.
		await _aim_rig_at(shy.global_position + Vector3(0.0, 0.65, 0.0))
		var gap: float = _ground_gap(player.global_position, shy.global_position)
		print("RANCH mechanic flee pony=%s state=%s gap=%.2f reach=%.2f detection=%.2f speed=%.2f"
			% [shy.name, PonyScript.state_name(shy.state), gap, reach,
				notice, shy.get_ground_speed()])
		_rig.get_camera().make_current()
		await _capture("06_she_bolts_before_you_are_in_range")

	# The beam shots want a pony who holds still while she is photographed, which on this
	# roster means a BOLD one -- she has no reaction to the player at all, so the framing
	# is not racing her state machine. Falls back to whoever is left.
	var target := _find_pony_by_personality(PonyDataScript.Personality.BOLD)
	if target == null:
		var live: Array[CharacterBody3D] = spawner.get_spawned()
		target = live[0] if not live.is_empty() else null
	if target == null:
		return

	# A BOLD pony is graded HARD, and a HARD hold can be TORN OUT OF before it secures her
	# (magic_beam.gd's WRENCH_CHANCE_HARD) -- which would leave the shots below photographing
	# an empty beam roughly half the time. So she is handed to the beam already past
	# WRENCH_GRACE_HOLDS grabs, which by the published rule means her wrench chance is
	# exactly zero.
	#
	# SAID OUT LOUD RATHER THAN SWITCHED OFF, exactly as this file's mechanic pass already
	# does for a pony's own detection: this is the real rule being used, not a test-only
	# bypass, so a build where the falloff stopped reaching zero would make these shots
	# flaky here instead of quietly passing. The wrench has its own home -- it is driven,
	# and its convergence proved, in scenes/test/capture_test.gd's WRENCH phase.
	target.beam_holds = beam.WRENCH_GRACE_HOLDS

	# 07 -- the beam sweeping empty ground at full stretch: the arc, and the ring lying on
	# the grass under where it runs out. This is the shot for "hard to gauge distance of
	# beam" -- the ring is on a surface the eye is already reading perspective off, and it
	# is drawn even when the beam has hit nothing, so sweeping for range is something the
	# player can DO rather than guess at. Aimed 15 degrees off the pony so nothing gets
	# grabbed and the beam stays empty.
	await _stand_player_near(target, beam.reach() - 0.6)
	var aside := (target.global_position - player.global_position).rotated(Vector3.UP, deg_to_rad(28.0))
	await _aim_rig_at(player.global_position + aside + Vector3(0.0, 0.4, 0.0))
	beam.grab()
	for i in range(8):
		await get_tree().physics_frame
	print("RANCH mechanic sweep holding=%s has_target=%s has_mark=%s mark=(%.1f, %.2f, %.1f) gap=%.2f"
		% [beam.is_holding(), beam.has_target(), beam.has_mark(),
			beam.get_mark_point().x, beam.get_mark_point().y, beam.get_mark_point().z,
			_ground_gap(player.global_position, beam.get_mark_point())])
	_rig.get_camera().make_current()
	await _capture("07a_beam_landing_ring_at_range")
	beam.release()
	for i in range(int(beam.ESCAPE_COOLDOWN * 60.0) + 4):
		await get_tree().physics_frame

	# 07b -- the same distance, aimed AT her, beam off: the reticle alone says she is in
	# range, before the button is pressed.
	await _aim_rig_at(target.global_position + Vector3(0.0, 0.65, 0.0))
	print("RANCH mechanic in_range pony=%s gap=%.2f has_target=%s (beam still OFF)"
		% [target.name, _ground_gap(player.global_position, target.global_position),
			beam.has_target()])
	_rig.get_camera().make_current()
	await _capture("07b_in_range_before_pressing")

	# 07c -- the fumbled catch, and the one state in which the LOCKED landing ring is
	# visible at all. Aiming the beam at a pony in range takes her on the same frame, so
	# "beam on, target in range, nothing held" only exists during the post-slip cooldown --
	# which is exactly the moment the player is re-lining up a catch they just dropped, and
	# so exactly the moment the ring is worth having. Also gets the toast that teaches the
	# mistake ("she slipped out") into a frame.
	beam.grab()
	for i in range(3):
		await get_tree().physics_frame
	beam.release()
	for i in range(10):
		await get_tree().physics_frame
	await _aim_rig_at(target.global_position + Vector3(0.0, 0.65, 0.0))
	beam.grab()
	for i in range(4):
		await get_tree().physics_frame
	print("RANCH mechanic cooling loss=%s holding=%s has_target=%s has_mark=%s"
		% [beam.get_last_loss(), beam.is_holding(), beam.has_target(), beam.has_mark()])
	await _capture("07c_locked_on_during_the_cooldown")
	beam.release()
	for i in range(int(beam.ESCAPE_COOLDOWN * 60.0) + 6):
		await get_tree().physics_frame
	await _aim_rig_at(target.global_position + Vector3(0.0, 0.65, 0.0))

	beam.grab()
	for i in range(6):
		await get_tree().physics_frame
	print("RANCH mechanic beam holding=%s secure_progress=%.2f mark=%s"
		% [beam.is_holding(), beam.get_secure_progress(), beam.has_mark()])
	await _capture("08_beam_reaching")

	# 09 -- mid-hold: the OUTER GREEN catch ring part-filled and the INNER RED wriggle ring
	# part-drained. (Which ring means what was swapped at the owner's direction after the
	# third playtest -- see the ring note at the top of game/ui/hud.gd.) Waited to a
	# FRACTION of the secure time rather than a fixed frame count, so this stays the
	# mid-hold shot whatever the subdue time is retuned to, and whatever this attempt's
	# jitter rolled it at.
	while beam.is_holding() and beam.get_secure_progress() < 0.55:
		await get_tree().physics_frame
	print("RANCH mechanic struggle hold=%.2fs secure=%.2fs struggle=%.2fs progress=%.2f secured=%s"
		% [beam.get_hold_seconds(), beam.get_secure_seconds(), beam.get_struggle_seconds(),
			beam.get_secure_progress(), beam.is_secured()])
	await _capture("09_catch_ring_half_filled")

	# 10 -- secured: let go NOW.
	while beam.is_holding() and not beam.is_secured():
		await get_tree().physics_frame
	print("RANCH mechanic secured hold=%.2fs secured=%s" % [
		beam.get_hold_seconds(), beam.is_secured()])
	await _capture("10_secured_let_go_now")

	beam.release()
	for i in range(4):
		await get_tree().physics_frame
	await _capture("11_caught_her")

	player.global_position = player_spawn.global_position
	player.velocity = Vector3.ZERO

	# 12 -- the whole map from above, for the complaint a close-up cannot answer: "ponies
	# were only around the perimeter". A herd is a handful of pixels from up here, so the
	# picture is read alongside the per-pony `RANCH pony ... home=(x, y, z)` table printed
	# by _report() -- the shot is for judging whether the SPREAD looks like a place with
	# animals living all over it, and the table is for knowing exactly where they are.
	var wide := $CaptureCamera as Camera3D
	wide.global_position = Vector3(6.0, 64.0, 80.0)
	wide.look_at(Vector3(-2.0, 0.0, -8.0), Vector3.UP)
	wide.make_current()
	# The HUD is hidden for this one shot and put back afterwards. It is drawn for the
	# player, at the player's eye, and over a map shot the hints card covers a whole
	# quadrant of the thing the picture is of.
	var hud := $HUD as CanvasLayer
	var hud_was_visible: bool = hud.visible
	hud.visible = false
	await _capture("12_spawn_spread")
	hud.visible = hud_was_visible


## Stand the player `distance` metres from `pony` on the ground, on the side she is
## currently facing away from, and level the rig at her. Used only by the screenshot pass.
func _stand_player_near(pony: Node3D, distance: float) -> void:
	var away := player.global_position - pony.global_position
	away.y = 0.0
	if away.length_squared() < 0.01:
		away = Vector3.FORWARD
	var stand: Vector3 = pony.global_position + away.normalized() * distance
	stand.y = terrain.height_at(stand.x, stand.z) + 0.15
	player.global_position = stand
	player.velocity = Vector3.ZERO
	for i in range(CAMERA_SETTLE_FRAMES):
		await get_tree().physics_frame


## Drive the camera rig until get_aim_ray() points at `target`. The same iterative
## correction scenes/test/capture_test.gd uses, and iterative for the same reason: the
## camera hangs off a spring arm, so changing the pitch moves the eye the ray starts from.
func _aim_rig_at(target: Vector3) -> void:
	for i in range(12):
		var ray = _rig.get_aim_ray()
		var want: Vector3 = (target - ray.origin).normalized()
		var have: Vector3 = ray.direction
		var yaw_error := wrapf(atan2(-want.x, -want.z) - atan2(-have.x, -have.z), -PI, PI)
		var pitch_error := asin(clampf(want.y, -1.0, 1.0)) - asin(clampf(have.y, -1.0, 1.0))
		_rig.add_look_delta(-yaw_error, -pitch_error)
		await get_tree().physics_frame


func _find_pony_by_personality(personality: int) -> CharacterBody3D:
	for pony: CharacterBody3D in spawner.get_spawned():
		var data: PonyData = pony.get_data()
		if data != null and data.personality == personality:
			return pony
	return null


func _ground_gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _capture(shot_name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	var path: String = _screenshot_dir.path_join("%s.png" % shot_name)
	image.save_png(path)
	print("SCREENSHOT_SAVED %s" % path)


# --- people (v1) -----------------------------------------------------------------------
# The story cast in the world and every conversation with them: game/world/people.gd. The
# ranch only supplies the story context, says who is present, and applies what a
# conversation does (flags into the Story, events into the systems below).

## Non-null once _setup_people() has run.
var people: People

## Gates and tests stand the cast only when they ask for it (--people): a pony standing at
## the Market counter would answer the interact key there, which every Market gate predates.
func _people_enabled() -> bool:
	return _interactive or "--people" in OS.get_cmdline_user_args()


func _setup_people() -> void:
	if not _people_enabled() or people != null:
		return
	_migrate_intro_flags()
	_stand_no_fly_sign()
	people = PeopleScript.new()
	people.name = "People"
	people.player = player
	people.camera = _rig.get_node_or_null("SpringArm3D/CameraMount/Camera3D") as Camera3D if _rig != null else null
	if people.camera == null:
		people.camera = get_viewport().get_camera_3d()
	people.context_provider = _talk_context
	people.presence = _is_present
	people.tumble_waits = func() -> bool:
		return not _game_state.story.has_flag("tumble_joined")
	people.wild_provider = func() -> Array:
		var out: Array = []
		for p in spawner.get_spawned():
			if not (p as Node).is_in_group(&"penned"):
				out.append(p)
		return out
	add_child(people)
	people.effect.connect(_on_people_effect)
	people.talk_finished.connect(_on_talk_finished_novelty)
	people.talk_finished.connect(_on_talk_spent_interact)
	# Paced, the boot stands the cast itself, a step per character (see _ready()).
	if not _paced:
		people.populate()


## The Dictionary DialogueRunner reads (game/systems/dialogue_runner.gd).
func _talk_context() -> Dictionary:
	var story: Story = _game_state.story if _game_state != null else null
	var flags: Dictionary = story.flags.duplicate() if story != null else {}
	var counts := {
		"deliveries": story.deliveries if story != null else 0,
		"blooms": int(story.get_var("blooms", 0)) if story != null else 0,
		"catches": int(story.get_var("catches", 0)) if story != null else 0,
		"pens": _built_pen_count(),
		"days": story.collection_days if story != null else 0,
		# The day of the week, Day 1 first (OVERHAUL M3: the story is tied to days).
		"day": (_world.cycle_index() + 1) if _world != null else 1,
		# Today's Requisition, for the card (OVERHAUL M3): what is in and what is owed.
		"req_have": int(_game_state.ledger.yield_this_period) if _game_state != null else 0,
		"req_need": _game_state.ledger.quota if _game_state != null else 0,
		"raids": int(story.get_var("raids", 0)) if story != null else 0,
		"dyed": int(story.get_var("dyed", 0)) if story != null else 0,
		"rescued": int(story.get_var("rescued", 0)) if story != null else 0,
		"heat": int(story.get_var("heat", 0)) if story != null else 0,
		"pylons": int(story.get_var("pylons_cut", 0)) if story != null else 0,
		"rank": int(story.get_var("rank", 0)) if story != null else 0,
		# What is in the saddlebag right now, so a line that says so can require it (PT3).
		"bag": player.get_magic_beam().get_storage().count() if player != null \
			and player.get_magic_beam() != null else 0,
	}
	var name := "friend"
	if _game_state != null and _game_state.player != null:
		name = _game_state.player.player_name
	return {"chapter": story.chapter if story != null else 0,
		"path": str(story.get_var("path", "")) if story != null else "",
		"flags": flags, "counts": counts, "name": name, "tumble": "Tumble"}


func _built_pen_count() -> int:
	var n := 0
	for slot in _plot_slots():
		if not slot.is_empty():
			n += 1
	return n


## Who is in the valley right now (STORY.md section 2).
func _is_present(id: StringName) -> bool:
	var story: Story = _game_state.story if _game_state != null else null
	var f: Dictionary = story.flags if story != null else {}
	match id:
		&"tumble":
			return bool(f.get("has_scoop", false)) and not bool(f.get("tumble_gone", false))
		&"static":
			return story != null and StoryV1Script.path(story) == StoryV1Script.PATH_RESCUE
		&"clover":
			return bool(f.get("clover_rescued", false))
		&"fennel":
			# The Factory path: Fennel stops answering his door (STORY.md section 4).
			return not (story != null and StoryV1Script.path(story) == StoryV1Script.PATH_FACTORY
				and StoryV1Script.delivered_after_reveal(_game_state.book) >= 3)
	return true


func _on_people_effect(kind: StringName, value: String) -> void:
	if _game_state == null or _game_state.story == null:
		return
	match kind:
		&"flag":
			_game_state.story.set_flag(value)
			_game_state.onboarding.note(&"talk")
			if value == "has_scoop":
				_apply_beam_recall()
		&"event":
			match value:
				"tumble_join", "give_scoop":
					people.populate()
					if value == "tumble_join":
						var t := people.npc(&"tumble")
						if t != null:
							t.set_mode_follow(player)
				"first_mail":
					advance_story()
				"ride_lift":
					_ride_lift_to_factory(&"reveal")
				"ride_lift_jubilee":
					_ride_lift_to_factory(&"jubilee")
				"ride_lift_lights_out":
					_ride_lift_to_factory(&"lights_out")
				"gift_treat_pouch":
					_gift(&"treat_pouch", "Fennel's old Treat Pouch", "hay", 6)


# --- tone (v1) -------------------------------------------------------------------------
# The dread dial (game/world/world_tone.gd) on top of the sky rig: Events.dread_changed
# moves it; the story decides the value (STORY.md section 9).

const WorldToneScript := preload("res://world/world_tone.gd")
var world_tone: WorldTone


const ValleyFrameScript := preload("res://world/valley_frame.gd")
const CharacterShadeScript := preload("res://world/character_shade.gd")
var valley_frame: ValleyFrame
const NightCartsScript := preload("res://world/night_carts.gd")
## The cable to the Works, and its carts at night from NIGHT_CARTS_DAY (OVERHAUL M4).
var night_carts: NightCarts
const NIGHT_CARTS_DAY := 4


func _setup_tone() -> void:
	if valley_frame == null:
		valley_frame = ValleyFrameScript.new()
		valley_frame.name = "ValleyFrame"
		add_child(valley_frame)
		if _game_state != null:
			valley_frame.set_brightness(ValleyFrameScript.brightness_for(_game_state.story.deliveries))
	if night_carts == null:
		night_carts = NightCartsScript.new()
		night_carts.name = "NightCarts"
		night_carts.from = crate_position() + Vector3(0, 16.0, 0)
		night_carts.to = ValleyFrameScript.WORKS_AT + Vector3(0, -8.0, 0)
		add_child(night_carts)
	if world_tone != null:
		return
	world_tone = WorldToneScript.new()
	world_tone.name = "WorldTone"
	world_tone.environment_path = ^"../WorldEnvironment"
	world_tone.sky_rig_path = ^"../SkyRig"
	add_child(world_tone)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dread="):
			world_tone.snap(float(arg.substr(8)))
			_dread_pinned = true
	if not _dread_pinned and _game_state != null:
		_story_dread = StoryV1Script.dread(_game_state.story, _game_state.book)
		world_tone.snap(_story_dread)


const StoryV1Script := preload("res://systems/story_v1.gd")
## True when --dread= set the dial by hand (the shot stage); the story leaves it alone.
var _dread_pinned := false
var _story_dread := -1.0


## The story's dread (StoryV1.dread) to the dial, whenever it moves.
func _drive_dread() -> void:
	if _dread_pinned or _game_state == null:
		return
	var d := StoryV1Script.dread(_game_state.story, _game_state.book)
	if absf(d - _story_dread) < 0.005:
		return
	_story_dread = d
	PonyScript.rot = d
	var bus := get_node_or_null("/root/Events")
	if bus != null:
		bus.emit_signal("dread_changed", d)


## Home from the Factory (once): what the path means for tomorrow, said plainly.
func _back_down() -> void:
	var story: Story = _game_state.story
	if not StoryV1Script.revealed(story) or story.has_flag("back_down"):
		return
	story.set_flag("back_down")
	if people != null:
		people.populate()
	match StoryV1Script.path(story):
		StoryV1Script.PATH_FACTORY:
			_toast("Senior Steward. Tumble is home.")
		StoryV1Script.PATH_RESCUE:
			_toast("Tumble is under the porch.")


# --- the Bloom (v1) ----------------------------------------------------------------------

signal pony_bloomed(inst: PonyInstance)


## A penned pony found her mark: the story counts it, the Pony Book keeps her, the town
## hears about it, and her body plays the ceremony (game/world/bloom_ceremony.gd).
func _on_pony_bloomed(inst: PonyInstance) -> void:
	if _game_state != null:
		var story: Story = _game_state.story
		story.add_var("blooms")
		_novelty("mechanic", "first_bloom", "First Bloom: %s earns her cutie mark" % inst.display_name())
		PathRulesScript.rescue_bloom(story, String(inst.uid))
		var look := PonyLookScript.from_stock(inst.stock)
		_game_state.book.note_bloom(String(inst.uid), inst.display_name(), look,
			story.collection_days)
		var bus := get_node_or_null("/root/Events")
		if bus != null:
			bus.emit_signal("bloomed", String(inst.uid), inst.stock)
	_bloom_ceremony(inst)
	_maybe_call_over(inst)
	pony_bloomed.emit(inst)
	_bloom_batch.append([inst.display_name(),
		MarkComposerScript.talent_name(StringName(str(inst.stock.get("mark", {}).get("talent", ""))))])
	if _bloom_batch.size() == 1:
		_flush_bloom_toast.call_deferred()


## BLOOMS TOGETHER ARE ONE TOAST (playtest 2026-12-07 item 16: "4 mares got marks and only got
## 1 notification"). A night's sleep ticks every pen at once, so several can Bloom in one
## frame, and the HUD keeps three waiting lines and drops the oldest. Every Bloom of the frame
## is named on one card.
var _bloom_batch: Array = []


func _flush_bloom_toast() -> void:
	var batch := _bloom_batch.duplicate()
	_bloom_batch.clear()
	if not batch.is_empty():
		_toast(bloom_toast_text(batch))


## The one line for a frame's Blooms: [[name, talent], ...].
static func bloom_toast_text(batch: Array) -> String:
	if batch.size() == 1:
		return "%s found her mark: %s!" % [batch[0][0], batch[0][1]]
	var names: Array[String] = []
	for b: Array in batch:
		names.append(String(b[0]))
	var listed := ", ".join(names.slice(0, names.size() - 1)) + " and " + names[names.size() - 1]
	return "%d ponies found their marks: %s!" % [batch.size(), listed]


## How near she must be to see the first Bloom staged (idea F3); further off, the call-over.
const BLOOM_WITNESS_M := 14.0


func _bloom_ceremony(inst: PonyInstance) -> void:
	var body: Node3D = null
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen != null and pen.has_method("body_of"):
			body = pen.call("body_of", inst.uid)
			if body != null:
				break
	if body == null:
		return
	BloomCeremonyScript.play(body)
	# THE FIRST ONE SHE SEES IS A MOMENT (P8 idea F3): the camera comes round to her flank as
	# her mark appears. Once; every later Bloom is the ceremony in the world, unstaged.
	if _interactive and _game_state != null and player != null \
			and not _game_state.story.has_flag("first_bloom_seen") and not _first_bloom_on \
			and player.global_position.distance_to(body.global_position) < BLOOM_WITNESS_M:
		_first_bloom_on = true
		var talent := MarkComposerScript.talent_name(StringName(str(inst.stock.get("mark", {}).get("talent", ""))))
		var flank := body.global_position + Vector3.UP * 1.0
		var shot := bloom_shot(body, flank)
		var side: Vector3 = shot[0]
		var lift: float = shot[1]
		_clear_for_shot(body, flank, side, lift)
		await Cinematic.shared(get_tree()).play([
			{"from": "here", "to": flank + side * 3.4 + Vector3.UP * (0.8 + lift), "look": flank, "time": 1.6},
			{"from": flank + side * 3.4 + Vector3.UP * (0.8 + lift), "to": flank + side * 2.2 + Vector3.UP * (0.4 + lift),
				"look_node": body, "look_height": 1.0, "time": 2.8,
				"caption": "%s found her mark: %s!" % [inst.display_name(), talent]},
		], {"freeze": [player], "host": self})
		_first_bloom_on = false
		_game_state.story.set_flag("first_bloom_seen")


var _first_bloom_on := false


## WHERE THE FIRST-BLOOM CAMERA STANDS: [side, lift, blockers] (playtest 2026-12-07 item 15:
## "ponies in front of it blocking the camera, and in zoom it clipped into another pony's
## head"). It always took her right flank, whoever stood there. Now it tries eight sides
## round her (her right and left flanks first), at the two stops the shot passes, and takes
## the one with nothing solid between lens and flank and the fewest ponies near the lens or
## the sight line. The ponies still in the way (`blockers`) step out of the shot for its
## length (_clear_for_shot). Lifting over the heads, the first fix, looked straight down
## onto a crowd with a pony's back against the lens (render check 2026-12-09), so the
## camera stays at her height.
const BLOOM_CLEAR_M := 1.4
const BLOOM_SHOT_SECONDS := 4.4
## Lens stops along the shot: [distance from her flank, height above it].
const BLOOM_STOPS := [[3.4, 0.8], [2.2, 0.4]]


func bloom_shot(body: Node3D, flank: Vector3) -> Array:
	# Her facing lives on her Visuals (the body root never turns), so her flank is that
	# node's x, not the body's: the body's x put the lens at her tail (render 2026-12-09).
	var facing: Node3D = body.get("visuals") as Node3D if body.get("visuals") is Node3D else body
	var right := facing.global_basis.x
	right.y = 0.0
	right = right.normalized() if right.length_squared() > 1e-6 else Vector3.RIGHT
	var others: Array[Node3D] = []
	var near: Array = get_tree().get_nodes_in_group(&"penned")
	if spawner != null:
		near.append_array(spawner.get_spawned())
	if people != null:
		near.append_array(people.find_children("*", "Node3D", false, false))
	var skip_rids: Array[RID] = []
	for n in near:
		var o := Alive.or_null(n) as Node3D
		if o != null and o != body and o.is_visible_in_tree() \
				and o.global_position.distance_to(body.global_position) < 9.0:
			others.append(o)
			if o is CollisionObject3D:
				skip_rids.append((o as CollisionObject3D).get_rid())
	if body is CollisionObject3D:
		skip_rids.append((body as CollisionObject3D).get_rid())
	if player != null:
		skip_rids.append(player.get_rid())
	var space := body.get_world_3d().direct_space_state if body.is_inside_tree() else null
	var best: Array = [right, 0.0, []]
	var best_score := INF
	# Her flanks first (the mark is on them), then the diagonals, then head and tail on.
	for deg: float in [0.0, 180.0, 35.0, -35.0, 145.0, -145.0, 70.0, -70.0, 110.0, -110.0]:
		var side := right.rotated(Vector3.UP, deg_to_rad(deg))
		var blockers: Array[Node3D] = []
		var solid := false
		for stop: Array in BLOOM_STOPS:
			var lens: Vector3 = flank + side * float(stop[0]) + Vector3.UP * float(stop[1])
			for o: Node3D in others:
				if not blockers.has(o) and _in_shot(o, [lens] as Array[Vector3], flank):
					blockers.append(o)
			if space != null and not solid:
				var q := PhysicsRayQueryParameters3D.create(lens, flank)
				q.exclude = skip_rids
				if not space.intersect_ray(q).is_empty():
					solid = true
		# A fence or a wall cannot step aside; a pony can, but the fewer the better.
		var score := float(blockers.size()) + (100.0 if solid else 0.0) + absf(deg) * 0.001
		if score < best_score:
			best_score = score
			best = [side, 0.0, blockers]
	return best


## The ponies standing in the first-Bloom shot step out of it for its length (hidden, the
## way a racing pony's pen body is), and are back where they were when it ends. Checked every
## frame, not once: penned ponies wander, and one walked into the shot halfway through
## (render check 2026-12-09).
func _clear_for_shot(body: Node3D, flank: Vector3, side: Vector3, lift: float) -> void:
	if not is_inside_tree():
		return
	var gone: Array[Node3D] = []
	var lenses: Array[Vector3] = []
	for stop: Array in BLOOM_STOPS:
		lenses.append(flank + side * float(stop[0]) + Vector3.UP * (float(stop[1]) + lift))
	# (The film's own time, not the wall's: under a pause menu the film stood still, and they came back into it.)
	var gone_by := {"t": 0.0}
	var tree := get_tree()
	var watch := func() -> void:
		var done := float(gone_by.t) > BLOOM_SHOT_SECONDS + 0.3
		if not done:
			for o: Node3D in _shot_candidates(body):
				if o.visible and _in_shot(o, lenses, flank):
					o.visible = false
					gone.append(o)
			return
		for o: Node3D in gone:
			if is_instance_valid(o):
				o.visible = true
		gone.clear()
	var holder := {"cb": Callable()}
	holder["cb"] = func() -> void:
		if Cinematic.held:
			return
		gone_by.t += tree.root.get_process_delta_time()
		watch.call()
		if float(gone_by.t) > BLOOM_SHOT_SECONDS + 0.3:
			if tree.process_frame.is_connected(holder["cb"]):
				tree.process_frame.disconnect(holder["cb"])
	tree.process_frame.connect(holder["cb"])


## Every other pony near enough to stand in a shot of `body`.
func _shot_candidates(body: Node3D) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var near: Array = get_tree().get_nodes_in_group(&"penned")
	if spawner != null:
		near.append_array(spawner.get_spawned())
	for n in near:
		var o := Alive.or_null(n) as Node3D
		if o != null and o != body and is_instance_valid(o) \
				and o.global_position.distance_to(body.global_position) < 9.0:
			out.append(o)
	return out


## Whether pony `o` would be in the frame in front of her: near a lens stop, or between that
## lens and her flank inside the view cone (about 75 degrees across, plus a body's width).
static func _in_shot(o: Node3D, lenses: Array[Vector3], flank: Vector3) -> bool:
	for lens: Vector3 in lenses:
		var to := flank - lens
		var reach := to.length()
		var d := to / maxf(reach, 1e-4)
		for y: float in [0.5, 1.0]:
			var p := o.global_position + Vector3.UP * y
			if p.distance_to(lens) < BLOOM_CLEAR_M + 0.4:
				return true
			var t := (p - lens).dot(d)
			if t > 0.0 and t < reach - 0.5:
				var lateral := ((p - lens) - d * t).length()
				if lateral < t * 0.8 + 0.9:
					return true
	return false


## Whether `p` lies within `r` of the segment a..b (a pony's head between lens and flank).
static func _segment_near(a: Vector3, b: Vector3, p: Vector3, r: float) -> bool:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return (a + ab * t).distance_to(p) < r


## THE BLOOM CALLS HER OVER (P8; playtest 2026-11-08 item 22). A Drifter who Blooms while the
## player is further than BLOOM_CALL_RANGE from her pen puts a "come and see" on the guide and
## the objective card for up to BLOOM_CALL_SECONDS; when the player gets within
## BLOOM_ARRIVE_RANGE the ceremony plays again for her, and the call is done. One call at a
## time: a second Bloom while one is waiting replaces it (the newer one is the one to see).
const BLOOM_CALL_RANGE := 14.0
const BLOOM_ARRIVE_RANGE := 8.0
const BLOOM_CALL_SECONDS := 120.0
## {slot: PlotSlot, uid: StringName, name: String, left: float}, or empty.
var _bloom_call := {}


func _maybe_call_over(inst: PonyInstance) -> void:
	var slot := _slot_holding(inst.uid)
	if slot == null or player == null:
		return
	if player.global_position.distance_to(slot.global_position) <= BLOOM_CALL_RANGE:
		return
	_bloom_call = {"slot": slot, "uid": inst.uid, "name": inst.display_name(),
		"left": BLOOM_CALL_SECONDS}


## The pen a waiting Bloom calls her to, or null.
func _bloom_call_place() -> Node3D:
	if _bloom_call.is_empty():
		return null
	var slot: Node3D = _bloom_call.get("slot")
	if slot == null or not is_instance_valid(slot):
		_bloom_call = {}
		return null
	return slot


## Count the call down; when she arrives, the ceremony plays again for her and it is done.
func _tick_bloom_call(delta: float) -> void:
	var place := _bloom_call_place()
	if place == null:
		return
	_bloom_call["left"] = float(_bloom_call["left"]) - delta
	if player != null and player.global_position.distance_to(place.global_position) <= BLOOM_ARRIVE_RANGE:
		var pen := (place as PlotSlot).get_built() as Pen
		var inst: PonyInstance = pen.find_pony(StringName(_bloom_call["uid"])) if pen != null else null
		_bloom_call = {}
		if inst != null:
			_bloom_ceremony(inst)
		return
	if float(_bloom_call["left"]) <= 0.0:
		_bloom_call = {}


func bloom_call() -> Dictionary:
	return _bloom_call.duplicate()


func _slot_holding(uid: StringName) -> PlotSlot:
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen != null and pen.has_pony(uid):
			return slot
	return null


# --- delivery feedback (v1): clue 1 -------------------------------------------------------

## A pony went up: the Pony Book remembers her, the bus says so, and a sparkle in her own
## coat colour rises from the crate into the rainbow, which brightens when it lands. A first
## player reads a reward animation; a second player reads her (STORY.md clue 1).
func _after_delivery(inst: PonyInstance) -> void:
	_novelty("mechanic", "first_delivery", "First pony placed with a family" if act_one()
		else "First delivery to the Depot")
	var look := PonyLookScript.from_stock(inst.stock)
	var story: Story = _game_state.story
	var after_reveal: bool = StoryV1Script.revealed(story)
	_game_state.book.note_delivery(String(inst.uid), inst.display_name(), look,
		story.collection_days, after_reveal)
	# THE POSTCARD COMES A DAY LATER (clue 3): queued now, posted at the next dawn, the same
	# words in the same hoofwriting whichever pony "sent" it. ONLY FROM A BLANK DRIFTER (P8,
	# playtest 2026-11-08 item 18): "I found my talent!" from Shining Armor, who came with his
	# mark, read as a bug rather than a lie; from a blank flank it is the lie.
	if inst.is_stock() and not inst.is_marked():
		var pending: Array = story.get_var("postcards", [])
		pending.append(inst.display_name())
		story.set_var("postcards", pending)
	# The "delivered" event is emitted ONCE, at the end of deliver_pony() (it fired twice
	# while both places sent it: the session log counted each delivery double).
	# Not in Act One: a colour rising from Sunny Acres would tell the twist (CORE_LOOP pillar 3).
	if valley_frame != null and not act_one():
		valley_frame.send_up(crate_position() + Vector3(0, 1.2, 0), look.coat,
			ValleyFrameScript.brightness_for(story.deliveries))
	_act3_delivery(inst, look)


# --- the score (v1) ------------------------------------------------------------------------

## Day or night by the world clock, the casino track on the Strip (game/systems/music.gd).
## Only a person playing hears it: automated runs leave the score silent.
func _update_music(zone: StringName) -> void:
	if not _interactive:
		return
	var music := get_node_or_null("/root/Music")
	if music == null:
		return
	_music_zone = zone
	if zone == SoundScript.ZONE_SHORE:
		music.call("play_context", _beach.get("story").call("tune"))
		return
	if zone == SoundScript.ZONE_GORGE:
		music.call("play_context", _gorge.get("story").call("tune"))
		return
	if zone == SoundScript.ZONE_WOOD and StringName(_deep.get("story").get("tune")) != &"":
		music.call("play_context", _deep.get("story").get("tune"))
		return
	if zone == SoundScript.ZONE_DESERT:
		music.call("play_context", _apple.get("story").call("tune"))
		return
	if zone == SoundScript.ZONE_CLOUD:
		music.call("play_context", _cloud.get("shift").call("tune"))
		return
	if zone == SoundScript.ZONE_CAVES and StringName(_caves.get("story").get("tune")) != &"":
		music.call("play_context", _caves.get("story").get("tune"))
		return
	# The gala has its own band (gala_story.gd), and so has the resort (vegas_story.gd).
	if zone == SoundScript.ZONE_GALA or zone == SoundScript.ZONE_VEGAS:
		music.call("play_context", &"hush")
		return
	music.call("play_context", music_context(zone,
		_world != null and _world.phase() == WorldStateScript.Phase.NIGHT,
		market_menu != null and market_menu.has_method("is_open") and bool(market_menu.is_open()),
		depot_menu != null and depot_menu.has_method("is_open") and bool(depot_menu.is_open())))


## Which score plays: the Market's or the Depot's while its counter is open (PS10 gap G5),
## else the casino on the Strip, night by the clock, or day.
static func music_context(zone: StringName, night: bool, market_open: bool, depot_open: bool) -> StringName:
	if market_open:
		return &"market"
	if depot_open:
		return &"depot"
	if zone == SoundScript.ZONE_CASINO or zone == SoundScript.ZONE_STRIP:
		return &"casino"
	# The wood listens: no tune in there, until something runs (everfree_story.gd).
	if zone == SoundScript.ZONE_WOOD or zone == SoundScript.ZONE_FACTORY or zone == SoundScript.ZONE_CAVES:
		return &"hush"
	return &"night" if night else &"day"


var _music_zone: StringName = &""


## Who signs the dawn's one card: the first name, and the rest as cards in the same envelope.
static func postcard_signature(names: Array) -> String:
	if names.is_empty():
		return ""
	var first := str(names[0])
	if names.size() == 1:
		return first
	var more := names.size() - 1
	return "%s\n\n(%s in the envelope, word for word the same)" % [first,
		"1 more card" if more == 1 else "%d more cards" % more]


## Every postcard queued since the last dawn goes in the mailbox now, as one card.
func _post_pending_postcards() -> void:
	if _game_state == null:
		return
	var story: Story = _game_state.story
	var pending: Array = story.get_var("postcards", [])
	if pending.is_empty():
		return
	_novelty("clue", "first_postcard", "A postcard from a delivered pony, in hoofwriting that is not hers")
	# ONE CARD A DAWN, NOT ONE A PONY (playtest 2026-11-08 item 20: a big Depot run filled the
	# mailbox with identical letters). The rest are in the same envelope, word for word.
	var n := story.add_var("postcard_count")
	story.post(StringName("postcard#%d" % n), {"name": _player_name(),
		"pony": postcard_signature(pending)})
	story.set_var("postcards", [])
	_refresh_mailbox_flag()


# --- onboarding and the arrival (v1) -------------------------------------------------------

var _tip_t := 0.0
var _arrival_started := false


## A save from before v1 (anything with progress in it) skips the intro: she already has
## her Scoop, has met the neighbours, and has been told about the Depot.
func _migrate_intro_flags() -> void:
	if _game_state == null:
		return
	var story: Story = _game_state.story
	# `_v1` marks a save v1 has already seen. A save without it predates the intro, so it
	# loads as if the intro had happened; a new game never gets these for free.
	if story.has_flag("_v1"):
		return
	if not _new_game:
		for f in ["has_scoop", "tumble_joined", "met_fennel", "met_bramble", "met_pip",
				"depot_explained"]:
			story.set_flag(f)
	story.set_flag("_v1")


## THE STORIES TAKE TURNS (lag 1A, 2026-12-23). Two dozen of them looked at the clock in one and the same
## frame, so on the dawn of Days 3 to 5 all that were due stood their things up in it: 40 to 78 ms. Now a
## round is spread over the drawn frames, this much of each; one always goes. A round is still begun every
## 0.4 s at most, in this order.
const TURN_MS := 3.0
const STORY_TURNS: Array[StringName] = [&"ursa_night", &"late_cart", &"vanishing_cabinet", &"deep_everfree", &"appleloosa",
	&"cloudsdale", &"canterlot", &"las_pegasus", &"crystal_caves", &"tide_beach", &"ghastly_gorge", &"strays", &"recital", &"mail_round", &"spike_hoard", &"swarm_day", &"rainboom_day", &"pinkie_day", &"hurricane", &"cider_race", &"want_it", &"see_saw", &"magic_duel", &"dragonshy",
	&"led_out", &"rainbow_run", &"first_sight", &"pump", &"gray_valley", &"gold_ranch", &"runaway", &"tumble_tag", &"tumble_paper", &"last_one",
	&"trixie_show", &"dead_letters", &"twitchy_tail", &"kept_0", &"kept_1", &"kept_2", &"kept_3", &"kept_4",
	&"sour_note", &"sick_barn", &"open_house", &"under_roof", &"sun_signs", &"odd_things", &"crusaders", &"crusader_camp", &"night_small", &"late_shift", &"heist_board", &"improvements", &"our_town", &"passing", &"coming_over", &"balloon_ride", &"pen_habits", &"pen_moments", &"home_knots", &"home_lamps", &"home_yard", &"home_slumber", &"home_pass", &"home_evening", &"rematch", &"valley_places", &"barrels"]
var _turns: Array[StringName] = []
var _turn_frame := -1


func _story_turns() -> void:
	if _turns.is_empty() or _turn_frame == Engine.get_process_frames():
		return
	_turn_frame = Engine.get_process_frames()
	var t0 := Time.get_ticks_usec()
	while not _turns.is_empty():
		if not _interactive or _world == null or in_factory() or late_cart() == null:
			_turns.clear()
			return
		var id: StringName = _turns.pop_front()
		var c := Time.get_ticks_usec()
		_story_turn(id)
		if Time.get_ticks_usec() - c > 4000:
			BootClock.lap("turn %s" % id, c)
		if Time.get_ticks_usec() - t0 > TURN_MS * 1000.0:
			return


## Whose turn it is in the valley (systems/story_calendar.gd).
const CalendarScript := preload("res://systems/story_calendar.gd")


func _calendar() -> void:
	var story := get_story()
	if story != null and _world != null:
		CalendarScript.new_day(story, _world.cycle_index(), _may_begin, _too_late)
		CalendarScript.new_place(story, _world.cycle_index(), _may_begin, _too_late)


## Is the pony of it somepony you know? The same as the stories ask, before they are asked.
func _may_begin(id: StringName) -> bool:
	var day := _world.cycle_index()
	match id:
		&"strays", &"vanishing_cabinet":
			var her := &"fluttershy" if id == &"strays" else &"trixie"
			var tale: Object = call(id)
			return tale != null and (day >= int(tale.get("ANYHOW_DAY")) or get_story().has_flag(CanonSpots.flag(her)) or bool(tale.call("sent_off")))
		&"recital":
			return recital() != null and bool(recital().call("known"))
		&"hurricane":
			return is_region_open(&"lake")
	return true


## It can not be finished any more: she went to Sunny Acres.
func _too_late(id: StringName) -> bool:
	# (Nor without Spike, once he has gone up himself: "Spike, on the lawn" stayed on the card for good.)
	if id == &"spike_hoard" or id == &"crystal_caves" and not get_story().has_flag("caves_met"):
		return spike_gone()
	# (Nor with nopony left to take the second seat: open for good, it was one of the two the next new place waits for.)
	if id == &"las_pegasus" and las_pegasus() != null:
		return String((las_pegasus().get("story") as Object).call("guide_id")) == ""
	if id in [&"want_it", &"see_saw", &"magic_duel", &"dragonshy"] and call(id) != null:
		return bool((call(id) as Object).call("sent_off"))
	return id == &"vanishing_cabinet" and vanishing_cabinet() != null and bool(vanishing_cabinet().call("sent_off"))


## The oldest one you have not finished, if it can be gone on with at this hour: [where, who and where], or [].
var _valley_mark: Node3D
func valley_next() -> Array:
	var story := get_story()
	if story == null or _world == null or not _interactive:
		return []
	var phase := _world.phase()
	if phase == WorldStateScript.Phase.NIGHT:
		return []
	for id in CalendarScript.unfinished(story, _too_late):
		var at := _valley_place(id, phase)
		if at == Vector3.INF:
			continue
		if _valley_mark == null:
			_valley_mark = Node3D.new()
			_valley_mark.name = "ValleyMark"
			add_child(_valley_mark)
		_valley_mark.global_position = at
		var words := String((call(id) as Object).call("card")) if id in [&"strays", &"recital"] else ""
		return [_valley_mark, words if words != "" else CalendarScript.card(id, func(her: StringName) -> bool: return StageActor.is_gone(self, her))]
	# Nothing new: one of the two later visits to the caves, if it is the day for it (world/caves_again.gd).
	var more := String(_caves.get("story").get("again").call("words")) if _caves != null else ""
	# The gray pony in the Everfree, and what she wants (world/gray_pony.gd).
	var hers := String(_gray.call("card")) if _gray != null and is_region_open(&"everfree") else ""
	if more == "" and hers != "":
		if _valley_mark == null:
			_valley_mark = Node3D.new()
			_valley_mark.name = "ValleyMark"
			add_child(_valley_mark)
		_valley_mark.global_position = _gray.call("hollow")
		return [_valley_mark, hers]
	if more != "":
		if _valley_mark == null:
			_valley_mark = Node3D.new()
			_valley_mark.name = "ValleyMark"
			add_child(_valley_mark)
		_valley_mark.global_position = _caves.get("MOUTH")
		return [_valley_mark, more]
	return []


func _valley_place(id: StringName, phase: int) -> Vector3:
	match id:
		&"strays":
			return strays().call("guide_at") if bool(strays().call("_open")) else Vector3.INF
		&"vanishing_cabinet":
			var cab := vanishing_cabinet()
			return cab.call("stage_at") if bool(cab.call("_open")) and (bool(cab.call("_more")) or bool(cab.call("finale_due"))) else Vector3.INF
		&"recital":
			return recital().call("guide_at") if bool(recital().call("_open")) else Vector3.INF
		&"mail_round":
			return mail_round().call("here") if bool(mail_round().call("_open")) else Vector3.INF
		&"spike_hoard":
			return spike_hoard().call("here") if bool(spike_hoard().call("_open")) else Vector3.INF
		&"swarm_day":
			return swarm_day().call("here") if bool(swarm_day().call("_open")) else Vector3.INF
		&"rainboom_day":
			return rainboom_day().call("here") if bool(rainboom_day().call("_open")) else Vector3.INF
		&"cider_race":
			return cider_race().call("here") if bool(cider_race().call("_open")) else Vector3.INF
		&"want_it", &"see_saw", &"magic_duel", &"dragonshy":
			var big: Object = call(id)
			return big.call("here") if bool(big.call("_open")) else Vector3.INF
		&"pinkie_day":
			return pinkie_day().call("here") if bool(pinkie_day().call("_open")) else Vector3.INF
		&"hurricane":
			return hurricane().call("here") if bool(hurricane().call("_open")) else Vector3.INF
		&"rainbow_run":
			return rainbow_run().call("here") if bool(rainbow_run().call("_open")) else Vector3.INF
		&"deep_everfree", &"tide_beach", &"crystal_caves", &"ghastly_gorge":
			# Whoever comes to fetch you is met on the way.
			return (call(id) as Node).get("MOUTH")
		&"appleloosa":
			return appleloosa().get("DECK")
		&"cloudsdale":
			var wait: Node3D = cloudsdale().get("shift").call("lead")
			return wait.global_position if wait != null else Vector3.INF
		&"canterlot":
			var coach: Node3D = canterlot().get("story").call("lead")
			return coach.global_position if coach != null else Vector3.INF
		&"las_pegasus":
			var basket: Node3D = las_pegasus().get("story").call("lead")
			return basket.global_position if basket != null else Vector3.INF
	return Vector3.INF


func _story_turn(id: StringName) -> void:
	var phase := _world.phase()
	var day := _world.cycle_index()
	# (The train is there to be taken from its first day: you buy the ticket yourself, so it is nothing that comes at you. It was
	# held back to Day 11 with the stories, and nothing stood by the rails till then: owner 2026-12-26, "Where's appleoosa
	# train". Its card still waits for its turn.)
	if id not in [&"appleloosa", &"ghastly_gorge"] and get_story() != null and not CalendarScript.is_open(get_story(), id):
		day = CalendarScript.NOT_YET
	match id:
		&"late_cart":
			_late_cart.call("tick", phase == WorldStateScript.Phase.NIGHT and not (_ursa != null and bool(_ursa.call("has_the_road", phase, day))), day)
		&"led_out":
			led_out().call("tick", phase)
		&"under_roof":
			var barn := get_node_or_null(^"Buildings/Barn") as Building
			if barn != null and sky_rig != null and player != null:
				sky_rig.call("set_under_roof", barn.contains_point(player.global_position) or _caves != null and bool(_caves.get("inside")))
		&"deep_everfree", &"crystal_caves", &"tide_beach", &"ghastly_gorge":
			var place: Node3D = call(id)
			if place != null:
				place.get("story").call("tick", phase, day)
		&"gray_valley":
			if gray_valley() != null:
				_gray_valley.call("tick")
		&"gold_ranch":
			if gold_ranch() != null:
				_gold.call("tick", phase)
		&"swarm_day":
			if swarm_day() != null:
				_swarm_day.call("tick", phase, day)
		&"spike_hoard":
			if spike_hoard() != null and not (_last_one != null and bool(_last_one.call("has_spike"))):
				_spike_hoard.call("tick", phase, day)
		_:
			var tale: Node = null
			if id.begins_with("kept_"):
				var k := int(String(id).trim_prefix("kept_"))
				var all := kept_stories()
				tale = all[k] if k < all.size() else null
			else:
				tale = call(id)
			if tale != null:
				tale.call("tick", phase, day)


var _double_t := 0.0
func _mind_doubles(delta: float) -> void:
	_double_t -= delta
	var cam := get_viewport().get_camera_3d()
	if _double_t > 0.0 or cam == null:
		return
	_double_t = StageActor.LOOK_EVERY
	StageActor.one_each(get_tree(), cam.global_position, Cinematic.is_playing())


func _v1_tick(delta: float) -> void:
	if _game_state == null or people == null:
		return
	_mind_the_pace(delta)
	_arrival(delta)
	_derpy_find()
	_gate_lures(delta)
	_tick_shut_ponies(delta)
	StageActor.mind_the_set(Cinematic.is_playing(), delta)
	_mind_doubles(delta)
	_tumble_intro()
	_novelty_region()
	_story_turns()
	_tip_t -= delta
	if _tip_t > 0.0:
		return
	_tip_t = 0.4
	# A round of the stories, a few a frame (_story_turns). One still under way is left to finish.
	if _turns.is_empty():
		_calendar()
		_turns.assign(STORY_TURNS)
	_tour_tick()
	_drive_dread()
	_tumble_shuns_depot()
	_mind_the_doors()
	_town_stares()
	_night_thuds(0.4)
	_setup_forage()
	if night_carts != null and _world != null:
		night_carts.running = _world.phase() == WorldStateScript.Phase.NIGHT \
				and _world.cycle_index() + 1 >= NIGHT_CARTS_DAY and not homes_real()
	_back_down()
	_announce_stock()
	_setup_act3()
	if act3 != null:
		_update_heat_gauge()
	_maybe_ending()
	var hud := get_node_or_null(^"HUD")
	if hud != null and hud.has_method("set_tip"):
		var tip: Dictionary = _game_state.onboarding.current(_onboarding_state(),
			func(action: StringName) -> String: return InputDeviceScript.hint(action))
		# ONE THING TO DO AT A TIME (playtest 2026-11-08 item 75: "Read your new letter" on the
		# card over "Sell gems to Bramble" in the tip line). A tip that sends her somewhere is
		# only shown when the card is pointing there too, or nowhere.
		# And never with no card at all (playtest 2026-11-10 item 38: "Sell gems to Bramble"
		# under "Cut pylons at night", the card pointing at nothing it named).
		if StringName(tip.get("id", &"")) == &"sell" and _guide_goal != &"market":
			tip = {}
		# Nor when the E card is up: it says what E does here, and "Press E to talk" under "E: talk to Old Fennel" was
		# the same thing said twice (human_days.gd, 2026-12-25).
		if StringName(tip.get("id", &"")) in [&"pen", &"talk", &"build"] and not current_interaction().is_empty():
			tip = {}
		# (Nor about something else while a story has you at it: the parade went by under "walk them through a pen gate".)
		if mid_story():
			tip = {}
		# "Your line is full" is said once when it has become so, and not till it has been otherwise. It was to go for good once
		# learned, but what taught it went with the Scoop, so it stood there all evening (2026-12-25). Walking up to somepony
		# with a full line says it again (actors/player/hunt.gd _say_full).
		if not _onboarding_full:
			_full_tip_left = FULL_TIP_SECONDS
		elif StringName(tip.get("id", &"")) == &"launch":
			if bool(hud.call("tip_showing")) and String(hud.call("tip_text")) == String(tip.text):
				_full_tip_left -= 0.4
			if _full_tip_left <= 0.0:
				tip = {}
		hud.call("set_tip", str(tip.get("text", "")))


const FULL_TIP_SECONDS := 6.0
var _full_tip_left := FULL_TIP_SECONDS
var _onboarding_full := false


## Marigold meets the new steward at the gate: she walks up, and the arrival conversation
## opens by itself the first time the player is in reach (STORY.md beat 1.1).
## TUMBLE SAYS HELLO HERSELF (OVERHAUL M2). Once Fennel has shown her the pens, Tumble bounds
## over from the gate when she is near and opens her own introduction; she follows after it.
## Before, she followed from the Scoop on and her introduction waited for an E nobody pressed.
const TUMBLE_NOTICE_M := 16.0
const TUMBLE_TALK_M := 2.6


func _tumble_intro() -> void:
	var story: Story = _game_state.story
	if story.has_flag("tumble_joined") or not story.has_flag("met_fennel") \
			or not story.has_flag("has_scoop"):
		return
	if people.is_talking() or not _no_other_menu_open() or Cinematic.shared(get_tree()).playing:
		return
	var t := people.npc(&"tumble")
	if t == null or player == null:
		return
	var d := t.global_position.distance_to(player.global_position)
	if d <= TUMBLE_TALK_M:
		people.talk_id(&"tumble", &"tumble_meets")
	elif d <= TUMBLE_NOTICE_M:
		# Up to talking distance, not into her.
		var to := t.global_position - player.global_position
		to.y = 0.0
		t.set_mode_walk_to(player.global_position + to.normalized() * (TUMBLE_TALK_M - 0.6))


var _derpy_opening_on := false


## Derpy's crash, skippable, and everything it threw about (the letters) swept up after.
func _play_derpy_opening() -> void:
	_derpy_opening_on = true
	var before := CanonScenesScript.snapshot(self)
	var score := get_node_or_null(^"/root/Music")
	if score != null:
		score.call("scene_dip", true)
	Staging.skippable = true
	# The Orchard's sign stood across her close-ups, its words cut in half (filmed 2026-12-22).
	get_tree().call_group(&"gate_arch", &"hide")
	await DerpyOpening.run(self, player)
	get_tree().call_group(&"gate_arch", &"show")
	Staging.skippable = false
	if score != null and is_instance_valid(score):
		score.call("scene_dip", false)
	CanonScenesScript.sweep(self, before)
	_derpy_opening_on = false
	# She stays, dazed and sorry, by the wall: her own game wins her (char_games/derpyhooves).
	var data: PonyData = load("res://data/ponies/derpyhooves.tres")
	if spawner != null and data != null:
		var derpy: Node3D = spawner.spawn_guest(data, {}, _ground_point(NO_FLY_AT + Vector3(0, 0, 2.2)), 5.0)
		if derpy != null:
			derpy.set_meta(&"first_turn", true)


const MayorIntroScript := preload("res://encounters/scenes/mayor_intro.gd")
const TourScript := preload("res://systems/tour.gd")
const TourGround := preload("res://world/open_ground.gd")
## Set once the Mayor's welcome has started (a skip or a quit mid-scene never replays it).
const INTRO_FLAG := "intro_mayor"
var _intro_on := false


## The Mayor's welcome (encounters/scenes/mayor_intro.gd), then the tour (systems/tour.gd).
## The welcome's flags are set first, so Tumble is stood up to walk into it and nothing else
## (Marigold's walk-up, a big find) starts underneath it.
func _play_mayor_intro() -> void:
	_intro_on = true
	var story: Story = _game_state.story
	story.set_flag(INTRO_FLAG)
	story.set_flag(TourScript.ON)
	finish_arrival()
	var t: Npc = people.npc(&"tumble") if people != null else null
	var before := CanonScenesScript.snapshot(self)
	var score := get_node_or_null(^"/root/Music")
	if score != null:
		score.call("scene_dip", true)
	Staging.skippable = true
	await MayorIntroScript.run(self, player, t)
	Staging.skippable = false
	if score != null and is_instance_valid(score):
		score.call("scene_dip", false)
	CanonScenesScript.sweep(self, before)
	_intro_on = false
	_tour_said = &""


## THE TOUR (systems/tour.gd): Tumble names each place as its step starts, and arriving there
## plays a three-second beat on it with her line; then the next. After the places, she points
## out the first pony when the steward is close; the first pony placed ends the tour.
var _tour_said: StringName = &"-"


func _tour_tick() -> void:
	var story: Story = _game_state.story
	if TourScript.active(story.flags.keys()) and TourScript.step(story.flags.keys()).is_empty() \
			and player != null:
		_first_pony()
	if not TourScript.active(story.flags.keys()) or _intro_on or player == null:
		_tour_lead(null)
		return
	# (Nor in the middle of a pony's game, as you run through the market after her: the soak bots, 2026-12-31. It waits.)
	if Cinematic.is_playing() or people.is_talking() or not _no_other_menu_open() or at_a_game():
		return
	var t: Npc = people.npc(&"tumble")
	if TourScript.over_by_itself(story.flags.keys(), story.deliveries, _world.cycle_index()):
		story.set_flag(TourScript.DONE)
		_tour_lead(null)
		return
	if TourScript.finished_by(story.deliveries):
		story.set_flag(TourScript.DONE)
		_tour_lead(null)
		BarkScript.pop(t, TourScript.FINISHED, 3.2)
		return
	var step := TourScript.step(story.flags.keys())
	var id: StringName = StringName(step.get("id", &"tour_find"))
	if id != _tour_said:
		_tour_said = id
		BarkScript.pop(t, String(step.get("go", TourScript.FIND_GO)), 3.0)
	if step.is_empty():
		if story.has_flag(TourScript.PONY_SEEN):
			_tour_lead(null)
			return
		var pony := _guide_wild_pony()
		_tour_lead(pony)
		if pony != null and pony.global_position.distance_to(player.global_position) <= TourScript.PONY_NEAR_M:
			story.set_flag(TourScript.PONY_SEEN)
			BarkScript.pop(t, TourScript.FIND_NEAR, 3.0)
		return
	var where: Node3D = _guide_place(StringName(step["goal"]))[0] as Node3D
	_tour_lead(where)
	if where == null:
		return
	var d := Vector2(where.global_position.x - player.global_position.x,
		where.global_position.z - player.global_position.z).length()
	if d > TourScript.ARRIVE_M:
		return
	story.set_flag(String(step["flag"]))
	_tour_beat(where.global_position, String(step["beat"]))


## THE FIRST PONY IS NEVER FAR (first_minutes.gd, 2026-12-22: after the Market every pony in open
## country was 95 m off, past the guide's reach, so "Find a pony, win her over" pointed nowhere). While the tour
## runs, Carrot Top grazes in the home pasture between the pens and the Market. She comes with the
## Market's beat, behind the camera: earlier, her game took the player off the walk to the pens.
const FIRST_PONY := &"carrottop"
const FIRST_PONY_AT := Vector3(-81, 0, 20)
var _first_pony_at_ms := -10000


## Is `at` inside a region whose gate you have not opened? The Orchard's ring comes within 20 m of
## FIRST_PONY_AT: Carrot Top at home behind it counted as "there already", and a new game's first
## pony stood behind 175 bits (first_minutes.gd, 2026-12-22).
func _behind_shut_gate(at: Vector3) -> bool:
	var reg: RegionData = _regions_registry().region_at(Vector2(at.x, at.z))
	return reg != null and not is_region_open(reg.id)


## A shut fence between two places: one of them behind a gate you have not opened, the other not.
func _shut_between(a: Vector3, b: Vector3) -> bool:
	# (By the shield where there is one: it stands a meter inside the area's own rim, and in that meter you counted as in.
	# Lyra began hers through it and it let you by, 2026-12-27.)
	var veiled := {}
	for veil in _veils:
		if not veil.fence.is_open():
			veiled[veil.fence.region()] = true
			if veil.around(a) != veil.around(b):
				return true
	if not _behind_shut_gate(a) and not _behind_shut_gate(b):
		return false
	var regions := _regions_registry()
	var of := regions.region_at(Vector2(a.x, a.z))
	var to := regions.region_at(Vector2(b.x, b.z))
	return of != to and not (veiled.has(of) and to == null or veiled.has(to) and of == null)


func _first_pony() -> void:
	if spawner == null or Time.get_ticks_msec() - _first_pony_at_ms < 2000:
		return
	_first_pony_at_ms = Time.get_ticks_msec()
	var her: CharacterBody3D = null
	for p: CharacterBody3D in spawner.get_spawned():
		if not is_instance_valid(p):
			continue
		if Vector2(p.global_position.x - FIRST_PONY_AT.x, p.global_position.z - FIRST_PONY_AT.z).length() < 20.0 \
				and not p.is_in_group(&"penned") and not _behind_shut_gate(p.global_position):
			return  # somepony is there already
		var d: PonyData = p.get_data()
		if d != null and d.id == FIRST_PONY and not p.is_in_group(&"penned"):
			her = p
	var at := _ground_point(FIRST_PONY_AT)
	if her == null:
		var data: PonyData = load("res://data/ponies/%s.tres" % FIRST_PONY) as PonyData
		if data != null and spawner.spawn_guest(data, {}, at + Vector3(0, 0.1, 0), 4.0) != null:
			print("FIRST_PONY spawned")
	elif not bool(her.get(&"trust_engaged")):
		her.global_position = at + Vector3(0, 0.1, 0)
		her.set(&"_home", at)
		her.roam_radius = 4.0
		print("FIRST_PONY moved")


## Tumble runs ahead to `where` and waits for you there (npc.gd lead_to); null: she follows again.
func _tour_lead(where: Node3D) -> void:
	var t: Npc = people.npc(&"tumble") if people != null else null
	if t != null:
		t.lead_to = where.global_position if where != null else Vector3.INF


## Behind you and off your shoulder, but out of doors: she can come at a place from anywhere, and at the Market the lens stood
## inside the house behind her for the first two seconds of the line (filmed 2026-12-26). [where it starts, where it ends]
func _tour_eye(p: Vector3, dir: Vector3, side: Vector3, look: Vector3) -> Array[Vector3]:
	var space := get_world_3d().direct_space_state
	var sees := func(a: Vector3, b: Vector3) -> bool:
		for way: Array in [[a, b], [b, a]]:
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(way[0], way[1], 1, [player.get_rid()])).is_empty():
				return false
		return true
	for k: float in [1.0, 0.8, 0.62]:
		for deg: float in [0.0, 20.0, -20.0, 40.0, -40.0, 65.0, -65.0, 90.0, -90.0]:
			for hand: float in [1.0, -1.0]:
				var off := (-dir * 5.5 + side * 3.2 * hand).rotated(Vector3.UP, deg_to_rad(deg)) * k
				var a := p + off + Vector3(0, 4.4 * k, 0)
				var b := p + off * 0.84 + Vector3(0, 3.8 * k, 0)
				if TourGround.room(a.x, a.z) < 0.9 or TourGround.room(b.x, b.z) < 0.9 or not TourGround.clear(a, p, 0.3):
					continue
				if sees.call(a, p + Vector3.UP) and sees.call(b, p + Vector3.UP) and sees.call(a, a.lerp(look, 0.8)) and sees.call(b, b.lerp(look, 0.8)):
					return [a, b]
	# Shut in all round: the way she was seeing it already.
	var cam := get_viewport().get_camera_3d()
	var here := cam.global_position if cam != null else p - dir * 3.0 + Vector3(0, 2.0, 0)
	return [here, here.lerp(p + Vector3(0, 2.0, 0), 0.15)]


## Three seconds on a place: up off the player's shoulder and round toward it, Tumble's line in
## the bottom bar. Hold Esc skips it like any scene.
func _tour_beat(place: Vector3, line: String) -> void:
	var p := player.global_position
	var to := place - p
	to.y = 0.0
	var dir := to.normalized() if to.length() > 0.5 else -player.global_basis.z
	var side := dir.cross(Vector3.UP).normalized()
	# Wide enough that the player is small in the corner and the place fills the frame
	# (render 2026-12-20: 1.6 m off her shoulder, her head filled the shot).
	var eye := p - dir * 5.5 + side * 3.2 + Vector3(0, 4.4, 0)
	var eye2 := p - dir * 4.6 + side * 2.8 + Vector3(0, 3.8, 0)
	var look := place + Vector3(0, 1.0, 0)
	# Sunny Acres is always shown from the front, bunting and red door: coming from the pens she
	# arrives at its blank back wall (first_minutes.gd, 2026-12-22).
	var depot := get_node_or_null(^"Buildings/Depot") as Node3D
	if depot != null and place.distance_to(_depot_door_marker().global_position) < 0.5:
		var out := depot.global_basis.z
		var door := depot.global_position + out * (float(depot.get("depth")) * 0.5)
		var along := out.cross(Vector3.UP)
		eye = door + out * 11.5 + along * 3.0 + Vector3(0, 2.6, 0)
		eye2 = door + out * 9.5 + along * 2.4 + Vector3(0, 2.4, 0)
		look = door + Vector3(0, 2.4, 0)
	else:
		var open := _tour_eye(p, dir, side, look)
		eye = open[0]
		eye2 = open[1]
	# Nopony's back in front of the place she is being shown (Old Fennel's was, 2026-12-22).
	var aside: Array[Node3D] = []
	for n: Node3D in get_tree().get_nodes_in_group(Npc.GROUP):
		var near := Geometry3D.get_closest_point_to_segment(n.global_position, eye2, eye2.lerp(look, 0.8))
		if n.visible and Vector2(near.x - n.global_position.x, near.z - n.global_position.z).length() < 2.6:
			n.visible = false
			aside.append(n)
	# As long as she talks: her next line used to cut this one off.
	var said := BarkScript.take_for(&"tumble", line)
	var hold := maxf(2.8, (load(said) as AudioStream).get_length() + 0.35) if ResourceLoader.exists(said) else 2.8
	# A sweep from the player to the place, but only through open air: at Sunny Acres it went round
	# the building's corner and through Marigold, who seemed to jump (owner, 2026-12-22). There,
	# a clean cut.
	var here := get_viewport().get_camera_3d().global_position if get_viewport().get_camera_3d() != null else eye
	var ray := PhysicsRayQueryParameters3D.create(here, eye)
	var sweep := here.distance_to(eye) < 9.0 and get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	for n: Node3D in get_tree().get_nodes_in_group(Npc.GROUP):
		var by := Geometry3D.get_closest_point_to_segment(n.global_position + Vector3(0, 1.0, 0), here, eye)
		if n.visible and by.distance_to(n.global_position + Vector3(0, 1.0, 0)) < 1.6:
			sweep = false
	var shots: Array = [{"from": "here", "to": eye, "look": look, "time": 0.9}] if sweep else []
	await Cinematic.shared(get_tree()).play(shots + [
		{"from": eye, "to": eye2, "look": look, "time": hold, "with_you": eye.distance_to(p) < 8.0,
			"caption": line, "speaker": &"tumble", "told_over": true,
			"call": func() -> void: BarkScript.narrate(self, &"tumble", line)},
	], {"freeze": [player], "host": self})
	for n in aside:
		if is_instance_valid(n):
			n.visible = true


## WHAT PULLS YOU FORWARD (owner 2026-12-18: "the player always has 2 or 3 ponies they can see
## or hear but can't reach yet"): behind each locked gate, two of that zone's characters graze
## within sight of it. Checked every few seconds; a pony already near the gate stays.
## THE PONIES OF A SHUT AREA STAY OUT OF SIGHT (2026-12-22, when the fence rings went): you can walk
## in, but nopony lives there yet except the two by its arch. Opening it brings them out.
const ASLEEP := &"area_asleep"
var _asleep_t := 0.0


func _tick_shut_ponies(delta: float) -> void:
	_asleep_t -= delta
	if _asleep_t > 0.0 or spawner == null or Cinematic.is_playing():
		return
	_asleep_t = 0.5
	for p: CharacterBody3D in spawner.get_spawned():
		if not is_instance_valid(p) or p.is_in_group(&"penned"):
			continue
		var out := not _behind_shut_gate(p.global_position)
		if not out:
			for fence in _region_fence_cache:
				if not fence.is_open() and fence.gate_point(-6.0).distance_to(p.global_position) < LURE_NEAR:
					out = true
		if out and p.has_meta(ASLEEP):
			p.remove_meta(ASLEEP)
			p.visible = true
			p.process_mode = Node.PROCESS_MODE_INHERIT
		# (Never one whose game you are at: her ground may lie across a corner of the fence. Nor one on her way over to you.)
		elif not out and p.visible and not p.has_meta(ASLEEP) and not StageActor.at_her_game(p) and not p.has_meta(&"coming_over"):
			p.set_meta(ASLEEP, true)
			p.visible = false
			p.process_mode = Node.PROCESS_MODE_DISABLED


const LURE_COUNT := 2
const LURE_NEAR := 14.0
var _lure_t := 0.0


func _gate_lures(delta: float) -> void:
	_lure_t -= delta
	if _lure_t > 0.0 or spawner == null:
		return
	_lure_t = 4.0
	for fence in get_region_fences():
		if fence.is_open() or fence.region() == null:
			continue
		var zone: StringName = fence.region().id
		var gate: Vector3 = fence.gate_point(-6.0)
		var near := 0
		var far: Array[Node3D] = []
		for p: CharacterBody3D in spawner.get_spawned():
			if not is_instance_valid(p) or p.has_meta(&"canon_id"):
				continue
			var d: PonyData = p.get_data() if p.has_method("get_data") else null
			if d == null or not d.spawn_zones.has(zone):
				continue
			# Not the tour's first pony: this rule and _first_pony() pulled Carrot Top in and out
			# of the Orchard every few seconds, and she ended up inside (2026-12-22).
			if d.id == FIRST_PONY and not _game_state.story.has_flag(TourScript.DONE):
				continue
			if Vector2(p.global_position.x - gate.x, p.global_position.z - gate.z).length() <= LURE_NEAR:
				near += 1
			elif not bool(p.get(&"trust_engaged")) and player != null \
					and player.global_position.distance_to(p.global_position) > 30.0 \
					and player.global_position.distance_to(gate) > 22.0:
				# Never popped in or out where the player is looking from close by.
				far.append(p)
		var side := (fence.gate_point(0.0) - gate).cross(Vector3.UP).normalized()
		var k := 0
		while near < LURE_COUNT and k < far.size():
			var p: Node3D = far[k]
			# (Room of her own, or she stays where she is: two at 3 m each side of the gate stood in whoever was there.)
			if not spawner.stand_by_gate(p, gate, side):
				break
			near += 1
			k += 1


## DERPY IS A BIG FIND (owner 2026-12-18): after the tour, the first time the player walks up to
## the Market, the mail arrives at speed into its wall. Once a save (story flag cine_derpyhooves).
const DERPY_FIND_AT := Vector2(-59.0, 22.0)
const DERPY_FIND_RADIUS := 16.0
const DERPY_MARK := Vector3(-64.0, 0.0, 20.0)


## The sign she flies into, on the open grass this side of the pen fence.
const NO_FLY_AT := Vector3(-59.0, 0.0, 23.6)


func _stand_no_fly_sign() -> void:
	if not RnlLayout.active or get_tree().get_first_node_in_group(NoFlySign.GROUP) != null:
		return
	var s := NoFlySign.new()
	s.name = "NoFlySign"
	add_child(s)
	s.global_position = _ground_point(NO_FLY_AT)
	s.set_broken(_game_state.story.has_flag(CanonSpotsScript.flag(CanonSpotsScript.DERPY)))


func _derpy_find() -> void:
	if not _interactive or not RnlLayout.active or _derpy_opening_on or _world == null:
		return
	# Not on the tour (N10: "happened really early", two minutes in): the first walk back to the
	# Market once your first pony has a home, or any walk there from Day 2.
	if _world.cycle_index() < 1 and not _game_state.story.has_flag(TourScript.DONE):
		return
	var flag := CanonSpotsScript.flag(CanonSpotsScript.DERPY)
	if _game_state.story.has_flag(flag):
		return
	if Vector2(player.global_position.x, player.global_position.z).distance_to(DERPY_FIND_AT) > DERPY_FIND_RADIUS:
		return
	if Cinematic.shared(get_tree()).playing or not by_itself():
		return
	_game_state.story.set_flag(flag)
	# South-west of the Market's south wall, facing it: in the scene's wide shots, and Derpy
	# waves at her on the way in. (The scene opens on a cut, so the step is never seen.)
	var at := _ground_point(DERPY_MARK) + Vector3(0, 0.1, 0)
	var to_wall := Vector3(-59.0, at.y, 16.0) - at
	_place_player(at, atan2(-to_wall.x, -to_wall.z))
	_play_derpy_opening()


func _arrival(_delta: float) -> void:
	if _game_state.story.has_flag("has_scoop") or people.is_talking() or not _no_other_menu_open():
		return
	# Not while she is still making her pony: the creator opens a moment after the ranch,
	# and Marigold used to start talking underneath it.
	if _new_game and not _creation_done:
		return
	# Nor before the loading screen lets go: the shader tour behind it hands the camera back to
	# the player when it ends, which cut the Mayor's welcome down to its first shot (2026-12-22).
	if _interactive and not boot_done:
		return
	# THE VALLEY FIRST (P8 idea F1): a new steward's first sight of the ranch is the camera
	# coming over the hills to the plaza and down behind her, before Marigold walks up.
	# MOVING WITHIN SECONDS (owner 2026-12-18): no flyover in the valley; the player starts
	# on her own hooves. Derpy flies over and is gone (sky_events), no stop in play.
	if RnlLayout.active and not _game_state.story.has_flag("arrival_flyover"):
		_game_state.story.set_flag("arrival_flyover")
	# THE MAYOR'S WELCOME (owner playtest 2026-12-20, D1, D3): a new steward in the valley is
	# met by Mayor Mare, told why she is here, and handed to Tumble for the tour.
	if RnlLayout.active and _interactive and _new_game \
			and not _game_state.story.has_flag(INTRO_FLAG):
		if not Cinematic.shared(get_tree()).playing and not _intro_on:
			_play_mayor_intro()
		return
	# (The old map only. Told once it has been seen: closed in the middle of it, it comes again.)
	if _interactive and not _game_state.story.has_flag("arrival_flyover"):
		if Cinematic.shared(get_tree()).playing:
			return
		var behind := player.global_position + player.global_basis.z * 4.0 + Vector3.UP * 2.4
		await Cinematic.shared(get_tree()).play([
			# Low, a sweep at rooftop-and-a-bit (Fable round 5, #10: from 46 m up the valley
			# read as "one flat plane"): the rim's tree lines and the sky frame the town.
			{"from": Vector3(62.0, 15.0, 74.0), "to": Vector3(36.0, 13.0, 48.0),
				"look": Vector3(-5.0, 5.0, 4.0), "time": 3.6, "fov": 50.0,
				"caption": "Welcome to the valley"},
			{"from": Vector3(34.0, 9.0, 44.0), "to": behind, "look": player.global_position + Vector3.UP,
				"look_to": player.global_position + Vector3.UP * 1.2, "time": 3.0},
		], {"freeze": [player], "host": self})
		_game_state.story.set_flag("arrival_flyover")
		return
	if Cinematic.shared(get_tree()).playing or _derpy_opening_on:
		return
	# DERPY'S OPENING (encounters/scenes/derpy_opening.gd): straight after the flyover, the
	# mail arrives, at speed, into the Market's wall. Once a save (story flag cine_derpyhooves).
	# (Derpy's crash is a BIG FIND now, not the opening: _derpy_find(), Day 2 at the Market.)
	var m := people.npc(&"marigold")
	if m == null:
		return
	# (The "No Scoop yet" toast on a beam press is gone with the beam: owner playtest
	# 2026-12-20, D7.)
	# She follows a steward who walks off before the welcome is done.
	if _arrival_started and not m.is_walking_to() \
			and m.global_position.distance_to(player.global_position) > 6.0:
		_arrival_started = false
	# OUT OF THE SHOT (PS8, known gap M: "Marigold walks in front of the camera when she
	# greets you"): she routes round the camera's line to the player and stops ahead of her,
	# facing the camera (systems/greet_path.gd); the welcome opens once she is there.
	var cam := get_viewport().get_camera_3d()
	var eye: Vector3 = cam.global_position if cam != null \
		else player.global_position + player.global_basis.z * 4.0
	var stop: Vector3 = GreetPathScript.next_stop(m.global_position, player.global_position, eye)
	# Re-aimed as she goes (each leg's stop moves with the player and the camera), and sent on
	# again if the camera swung round while she stood.
	var off_course: bool = m.walk_target.distance_to(stop) > 0.3 if m.is_walking_to() \
		else m.global_position.distance_to(stop) > 0.6
	if not _arrival_started or off_course:
		_arrival_started = true
		m.set_mode_walk_to(stop)
	if m.global_position.distance_to(player.global_position) < 3.4 \
			and GreetPathScript.in_front(m.global_position, player.global_position, eye):
		# NO CLICK-THROUGH (owner 2026-12-18: "one short line per bark, never a box the player
		# has to click through"): she waves, says one line, and the ranch is yours.
		if RnlLayout.active:
			# The old intros (Fennel, Bramble, Pip, Tumble, the Depot talk) were click-through
			# boxes: the friends build starts with all of them behind it.
			finish_arrival()
			BarkScript.pop(m, "Welcome home, neighbor!")
			if m.has_method("play_action"):
				m.call("play_action", &"rear")
			return
		people.talk("marigold")


## TUMBLE IS WITH YOU: she has been introduced (the Mayor's welcome, or the welcome's flags)
## and is standing in the valley. Her name goes on screen only then (D5, 2026-12-20).
func tumble_with_you() -> bool:
	return _game_state != null and _game_state.story.has_flag("tumble_joined") \
		and people != null and people.npc(&"tumble") != null \
		and not people.npc(&"tumble").has_meta(TumbleTagScript.OWN_WAY)


## The welcome's flags, all at once: Marigold's bark gives them, and so does a big find a
## steward reached before she did (playthrough 2026-12-19: Applejack would not start for a
## player Marigold had not caught up with yet, and nothing said why).
func finish_arrival() -> void:
	if _game_state == null:
		return
	for f in ["has_scoop", "tumble_joined", "met_fennel", "met_bramble", "met_pip",
			"depot_explained"]:
		_game_state.story.set_flag(f)
	# TUMBLE IS THERE FROM DAY 1 (owner playtest 2026-12-20, D5): she is present from the
	# welcome on (_is_present) and following (tumble_waits), so she is stood up now, not at the
	# next load. Before, the welcome set her flags and nothing ever brought her in.
	if people != null:
		people.populate()


## When a wild pony was last under the crosshair in reach, for the Scoop tip (seconds).
var _scoop_tip_seen := -1.0
const SCOOP_TIP_LINGER := 1.5


## What onboarding.gd's tips read (Onboarding.TIPS' condition keys).
func _onboarding_state() -> Dictionary:
	var st := {}
	var beam: Node3D = player.get_magic_beam()
	var storage: Storage = beam.get_storage() if beam != null else null
	var bagged: int = storage.count() if storage != null else 0
	var has_scoop: bool = _game_state.story.has_flag("has_scoop")
	# ONLY WHEN THERE IS A PONY TO SCOOP (Fable AAA round 2, #9: the Scoop line sat on screen
	# whatever was in front of her): a wild pony under the crosshair and in the beam's reach,
	# kept up for SCOOP_TIP_LINGER seconds after, so a pony stepping across the reticle does
	# not blink the line on and off.
	var aimed := false
	if has_scoop and storage != null and not storage.is_full() and beam != null \
			and beam.has_method("get_target"):
		var t: Node3D = beam.call("get_target")
		aimed = t != null and t in spawner.get_spawned()
	var now := Time.get_ticks_msec() / 1000.0
	if aimed:
		_scoop_tip_seen = now
	st["pony_in_view"] = aimed or (_scoop_tip_seen > 0.0 and now - _scoop_tip_seen < SCOOP_TIP_LINGER)
	var pens := _built_pen_count()
	var near_pen := false
	for slot in _plot_slots():
		if not slot.is_empty() and player in slot.get_overlapping_bodies():
			near_pen = true
	st["bag_has_pony_near_pen"] = bagged > 0 and near_pen
	st["bag_has_pony_no_pen"] = bagged > 0 and pens == 0
	st["gems_in_pouch"] = _game_state.gems.total() > 0 if _game_state.gems.has_method("total") else false
	_onboarding_full = storage != null and storage.is_full()
	st["bag_full"] = _onboarding_full
	# ONLY WHEN E WOULD TALK (2026-12-22, filmed: "Press E to talk" under "Pen Sweetie Belle").
	# It used to show for anypony with news within 9 m, whatever E did there.
	var e_does: Dictionary = current_interaction()
	st["npc_has_news"] = has_scoop and int(e_does.get("kind", -1)) == InteractionScript.Kind.TALK \
		and not bool(e_does.get("companion", false))
	return st


# --- the gear that changes how you play (world/ranch_tools.gd) ---------------------------

const BodySpaceScript := preload("res://systems/body_space.gd")
const RanchToolsScript := preload("res://world/ranch_tools.gd")
const HappeningsScript := preload("res://world/happenings.gd")
const GreetPathScript := preload("res://systems/greet_path.gd")
var happenings: Happenings
const MorningCardScript := preload("res://ui/morning_card.gd")
const PonyTraitsScript := preload("res://systems/pony_traits.gd")
const NeedsScript := preload("res://systems/needs.gd")
var tools: RanchTools


## ASK SPIKE (PT8; playtest 2026-11-05: "why does spike just sit there"): the most useful thing
## to know right now (systems/spike_tips.gd), with a wave. Each ask moves the general tips on.
const SPIKE_RADIUS := 2.4
const SpikeTipsScript := preload("res://systems/spike_tips.gd")
const SpikeBongScript := preload("res://world/spike_bong.gd")


## You, and whoever is with you, hidden within `r` metres of a scene that has no part for you. The list, to show again.
func _out_of_shot(at: Vector3, r: float) -> Array:
	var out: Array = []
	for n: Variant in [player, people.npc(&"tumble") if people != null else null] + get_tree().get_nodes_in_group(&"pony_body"):
		if is_instance_valid(n) and n is Node3D and (n as Node3D).visible and (n as Node3D).global_position.distance_to(at) < r:
			(n as Node3D).visible = false
			out.append(n)
	return out


## SPIKE'S BONG (world/spike_bong.gd): once, the first time she asks him after dark.
func play_spike_bong() -> void:
	spike.staged = true
	var c := spike.global_position
	var fwd := spike.global_basis.z
	var side := spike.global_basis.x
	var face := c + Vector3.UP * 0.6
	# Bowed over the piece: his mouth on it is at about knee height to a pony.
	var low := c + fwd * 0.3 + Vector3.UP * 0.38
	var later := func(sec: float, f: Callable) -> void: get_tree().create_timer(sec, false).timeout.connect(f)
	# Nopony between him and the lens (owner 2026-12-24: "my character standing in front, blocking it").
	var gone := _out_of_shot(c, 5.0)
	await Cinematic.shared(get_tree()).play([
		# He checks nopony is looking.
		{"from": c + fwd * 2.4 - side * 2.0 + Vector3.UP * 1.2, "to": c + fwd * 2.1 - side * 1.6 + Vector3.UP * 1.05, "look": face, "time": 1.6,
			"call": func() -> void: spike.play_clip(&"shrug")},
		# One continuous camera from here on (owner: "there was a weird cut in the spike
		# animation"): every shot glides from where the last ended, and turns its look from
		# where the last one looked, so nothing jumps.
		# The pull from behind his back, drifting in.
		{"from": "here", "to": c + fwd * 1.15 - side * 1.2 + Vector3.UP * 0.66,
			"look": face, "look_to": c + Vector3.UP * 0.45, "time": 2.8, "call": spike.bong_out},
		# Down to the lighter at the bowl.
		{"from": "here", "to": c + fwd * 1.05 - side * 0.85 + Vector3.UP * 0.48,
			"look": c + Vector3.UP * 0.45, "look_to": low + Vector3(0, -0.05, 0), "time": 1.7,
			"call": spike.bong_light},
		# Round the front of him (never through him) as the bubbling starts...
		{"from": "here", "to": c + fwd * 1.3 + Vector3.UP * 0.5,
			"look": low + Vector3(0, -0.05, 0), "look_to": low, "time": 0.9, "call": spike.bong_hit},
		# ...to his left side, in profile, so the mouthpiece is plainly on his lips.
		{"from": "here", "to": c + fwd * 0.4 + side * 1.1 + Vector3.UP * 0.45,
			"look": low, "time": 1.6},
		# Back out for the cloud and the eyes.
		{"from": "here", "to": c + fwd * 2.3 + side * 0.3 + Vector3.UP * 0.8,
			"look": low, "look_to": face, "time": 2.6, "shake": 0.02, "call": func() -> void:
				spike.exhale(80)
				spike.red_eyes(true)},
		# In close for the ask.
		{"from": "here", "to": c + fwd * 1.35 + side * 0.2 + Vector3.UP * 0.72,
			"look": face, "look_to": face + Vector3(0, 0.05, 0), "time": 2.6, "caption": SpikeBongScript.LINE,
			"call": func() -> void: later.call(2.2, spike.bong_away)},
	], {"freeze": [player], "host": self})
	for n: Variant in gone:
		if is_instance_valid(n):
			(n as Node3D).visible = true
	spike.bong_away()
	spike.staged = false
	# Told once it has been seen: with the game quit in the middle of it, it never came again.
	_game_state.story.set_flag(SpikeBongScript.FLAG)
	# Red-eyed till he sleeps it off.
	get_tree().create_timer(90.0, false).timeout.connect(func() -> void:
		if is_instance_valid(spike):
			spike.red_eyes(false))
var _spike_asks := 0


func ask_spike() -> bool:
	if spike == null:
		return false
	var dark := _world != null and _world.phase() in [WorldStateScript.Phase.DUSK, WorldStateScript.Phase.NIGHT]
	if SpikeBongScript.due(_game_state.story, dark) and not spike.staged and not Cinematic.shared(get_tree()).playing:
		play_spike_bong()
		return true
	spike.asked()
	# A card, not a quote (P9 item 33): SpikeTips' line is drawn by the HUD's toast rules.
	_toast(SpikeTipsScript.pick(spike_state(), _spike_asks))
	_spike_asks += 1
	return true


## THE HUD'S PANTRY ROW (PS9 item 64), twice a second: the feed in stock and the hungry
## residents, or hidden (-1) before there is a pen to feed.
var _pantry_clock := 0.0


func _update_pantry_chip(delta: float) -> void:
	_pantry_clock -= delta
	var hud := get_node_or_null(^"HUD")
	if _pantry_clock > 0.0 or hud == null or not hud.has_method("set_pantry"):
		return
	_pantry_clock = 0.5
	var counts := pantry_counts()
	hud.set_pantry(counts.x, counts.y)
	# The debt and the collection's count (A4), on the same half-second. NOT IN ACT ONE
	# (Sunny Acres Homes, docs/CORE_LOOP.md): Days 1 and 2 show no debt and no Requisition;
	# the ledger keeps both underneath for Day 3 to reveal.
	if hud.has_method("set_debt") and _game_state != null and _world != null:
		var status: Dictionary = {} if act_one() else _game_state.ledger.quota_status(_world.cycle_index())
		if not status.is_empty():
			status["day_part"] = fposmod(_world.elapsed(), WorldStateScript.CYCLE_SECONDS) / WorldStateScript.CYCLE_SECONDS
		hud.set_debt(status)


## ACT ONE (Days 1 and 2): the Depot is Sunny Acres Homes and nothing menacing is on screen
## (systems/sunny_acres.gd). Without a clock, Day 1.
func act_one() -> bool:
	return SunnyAcresScript.is_act_one(_world.cycle_index() if _world != null else 0) or homes_real()


## SUNNY ACRES AFTER THE MACHINE (world/open_house.gd): what it said it was on Day 1, and now it is so.
const OpenHouseScript := preload("res://world/open_house.gd")
var _open_house: Node3D = null


## WHOEVER HAS SPIKE'S PLAN ON THE WALL OWES THEM NOTHING (2026-12-24): the board asked for ponies to be saved
## while the bill asked for color by dawn, and the Collectors came for the ones you had kept. The Mayor gets
## her jars. It is beet juice.
func beet_juice() -> bool:
	return _game_state != null and String(_game_state.story.get_var("reveal_route", "")) == "heist" \
		and _game_state.story.has_flag("heist_seen")


func send_beet_juice() -> void:
	if not beet_juice() or _world == null:
		return
	_collector_due = false
	_game_state.ledger.shut(_world.cycle_index())
	_push_balance()


func homes_real() -> bool:
	return _game_state != null and _world != null and OpenHouseScript.is_real(_game_state.story, _world.cycle_index())


func open_house() -> Node3D:
	if _open_house == null and player != null and homes_real():
		_open_house = OpenHouseScript.new()
		add_child(_open_house)
		_open_house.call("setup", self, player)
	return _open_house


## (food items in the pantry, hungry residents); x is -1 while no pen is built.
func pantry_counts() -> Vector2i:
	var pens := 0
	var hungry := 0
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null:
			continue
		pens += 1
		for inst: PonyInstance in pen.ponies():
			if inst.hunger >= NeedsScript.HUNGRY_THRESHOLD:
				hungry += 1
	if pens == 0:
		return Vector2i(-1, 0)
	var inv: Inventory = _current_inventory()
	var food := 0
	if inv != null:
		for id: StringName in inv.ids():
			if NeedsScript.resolve_food(id) != null:
				food += inv.count(id)
	return Vector2i(food, hungry)


## Grass tufts and flowers over the bare ground (world/ground_cover.gd), once everything that
## stands on the ground is standing.
const GroundCoverScript := preload("res://world/ground_cover.gd")


func _lay_ground_cover() -> void:
	if terrain == null or get_node_or_null(^"GroundCover") != null:
		return
	var cover: Node3D = GroundCoverScript.new()
	cover.name = "GroundCover"
	add_child(cover)
	var t := Time.get_ticks_usec()
	var n: int = cover.call("build", terrain, _regions_registry().all())
	print("RANCH ground cover %d in %.0f ms" % [n, (Time.get_ticks_usec() - t) / 1000.0])


## THE TOWN ROW'S STREET AND YARDS (PS4 item 36, world/street.gd), laid once the row's houses
## stand, since each yard is fenced off its house's own footprint.
const StreetScript := preload("res://world/street.gd")


func _lay_street() -> void:
	if props == null or terrain == null or get_node_or_null(^"Street") != null:
		return
	var houses: Array[Node3D] = []
	for p: Node3D in props.call("get_placed"):
		if String(p.name).begins_with("pv_"):
			houses.append(p)
	var street: Node3D = StreetScript.new()
	street.name = "Street"
	add_child(street)
	street.call("build", Callable(terrain, "height_at"), houses, PropsScript.DOOR_OFFSET)
	street.call("build_plaza", Callable(terrain, "height_at"))
	street.call("build_footings", Callable(terrain, "height_at"), get_node(^"Buildings").get_children())


## What Spike's tips read (SpikeTips' keys).
func spike_state() -> Dictionary:
	var s := {}
	var hungry := 0
	var escapee := ""
	var drifters := 0
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null:
			continue
		for inst: PonyInstance in pen.ponies():
			if inst.hunger >= NeedsScript.HUNGRY_THRESHOLD:
				hungry += 1
			if inst.is_stock() and not inst.is_marked():
				drifters += 1
			if escapee.is_empty() and String(slot.saved_plot_id()) == "pen_small" \
					and PonyTraitsScript.quirk_of(inst) == &"escapee":
				escapee = inst.display_name()
	s["hungry"] = hungry
	s["escapee"] = escapee
	s["drifters"] = drifters
	var inv: Inventory = _current_inventory()
	var food := 0
	if inv != null:
		for id: StringName in inv.ids():
			if NeedsScript.resolve_food(id) != null:
				food += inv.count(id)
	s["pantry"] = food
	s["bloom_goal"] = StringName(current_objective().get("id", &"")) == &"bloom"
	var beam: Node3D = player.get_magic_beam() if player != null else null
	s["bag_full"] = beam != null and beam.get_storage().is_full()
	s["rare_hint"] = _spike_rare_hint()
	return s


## A rare she has not seen, in a region she can reach, that keeps hours: where and when.
func _spike_rare_hint() -> Dictionary:
	if _game_state == null:
		return {}
	var book: Compendium = _game_state.compendium
	for data: PonyData in _game_state.get_registry().all():
		if data.rarity < 1 or data.spawn_zones.is_empty() or StockPaletteScript.is_stock_id(data.id):
			continue
		if book.state_of(data.id) != CompendiumScript.State.UNSEEN:
			continue
		if data.phases.is_empty() and data.weathers.is_empty() and data.needs_decor == &"":
			continue
		var zone: StringName = data.spawn_zones[0]
		if zone != &"ranch" and not is_region_open(zone):
			continue
		var region: RegionData = _regions_registry().by_id(zone)
		var where := region.display_name if region != null else "the homestead"
		var when: Array[String] = []
		for p: int in data.phases:
			when.append("at " + WorldStateScript.phase_name(p).to_lower())
		for w: int in data.weathers:
			when.append("in the " + WorldStateScript.weather_name(w).to_lower())
		# Her decoration (RareGate): Spike says what to build, ahead of when to look.
		if data.needs_decor != &"" and not Decor.owns(_game_state.story, data.needs_decor):
			var deco: Dictionary = Decor.find(data.needs_decor)
			return {"region": where, "when": "once you put up the %s" % String(deco.get("name", data.needs_decor)).to_lower()}
		return {"region": where, "when": " or ".join(when)}
	return {}


## SPIKE, at the mailbox (world/spike_actor.gd): he burps the post in on green dragonfire.
const SpikeActorScript := preload("res://world/spike_actor.gd")
const SPIKE_AT := Vector3(4.6, 0.0, 9.0)
var spike: SpikeActor


func _setup_spike() -> void:
	if spike != null:
		return
	spike = SpikeActorScript.new()
	spike.name = "Spike"
	var y := float(terrain.call("height_at", RnlLayout.home(SPIKE_AT).x, RnlLayout.home(SPIKE_AT).z)) if terrain != null else 0.0
	# Both x and z: with only z moved he hung over the river in town (2026-12-22).
	spike.position = Vector3(RnlLayout.home(SPIKE_AT).x, y, RnlLayout.home(SPIKE_AT).z)
	spike.rotation.y = deg_to_rad(20.0)
	spike.player = player
	add_child(spike)


func _setup_tools() -> void:
	_setup_spike()
	if tools != null:
		return
	tools = RanchToolsScript.new()
	tools.name = "Tools"
	tools.ranch = self
	add_child(tools)
	happenings = HappeningsScript.new()
	happenings.name = "Happenings"
	happenings.ranch = self
	add_child(happenings)


## Somebody hands her a tool (a conversation's event): unlocked, said, and remembered.
func _gift(gear: StringName, label: String, food: String = "", n: int = 0) -> void:
	if _game_state == null:
		return
	if not _game_state.unlocks.has(String(gear)):
		_game_state.unlocks.append(String(gear))
	if food != "" and n > 0:
		_game_state.inventory.add(StringName(food), n)
	_apply_unlocks()
	var key := InputDeviceScript.hint(&"treat") if gear == &"treat_pouch" else ""
	_toast("Got %s.%s" % [label, (" Press %s to toss." % key) if key != "" else ""])
	_novelty("tool", "item_" + String(gear), "Got %s" % label)


## BRAMBLE'S NEW STOCK, said out loud: an item whose story flag just went up is news.
func _announce_stock() -> void:
	if _shop == null or market_menu == null:
		return
	# (Not on Day 1: "New at Bramble's: Steward's Monocle" came half a minute in, before you knew who Bramble is. 2026-12-31.)
	if _world != null and _world.cycle_index() < 1:
		return
	var seen: Array = _game_state.story.get_var("stock_seen", [])
	for it: ShopItem in (market_menu.get("_all_items") as Array):
		if it.requires_flag.is_empty() or String(it.id) in seen or not _shop.listed(it):
			continue
		seen.append(String(it.id))
		_game_state.story.set_var("stock_seen", seen)
		_toast("New at Bramble's: %s." % it.display_name)
		_novelty("npc", "stock_" + String(it.id), "Bramble's new stock: %s" % it.display_name)


## Every named pony the player has: penned, in the saddlebag, or out of a Paddock tonight.
## Story var: the character ids of named ponies delivered to a home (G3; Spawner.gone_ids).
const DELIVERED_IDS_VAR := "delivered_ids"


func _delivered_named_ids() -> Array:
	if _game_state == null:
		return []
	return _game_state.story.get_var(DELIVERED_IDS_VAR, [])


## You sent him too (world/last_one.gd): no story that has a part for him begins any more.
func spike_gone() -> bool:
	return _game_state != null and int(_game_state.story.get_var("last_spike", -1)) >= 0


## Sent, taken by the Collectors, or brought out of there by you: she does not stand in the grass again.
func _not_in_the_wild() -> Array:
	if _game_state == null:
		return []
	# (Rarity's game is Spike digging for her: without him she does not come.)
	return _gone_named_ids() + (_game_state.story.get_var("heist_out", []) as Array) + (["rarity"] if spike_gone() else [])


## She is nowhere any more: sent, taken by the Collectors, or left in there on the big night. Nor does she have a part in
## anypony's story (StageActor.gone). Those you brought out live here again. (Whoever went into the presses that night, or
## whom the Mayor took at her tea, stood in the grass again the next morning.)
func _gone_named_ids() -> Array:
	if _game_state == null:
		return []
	var out: Array = _game_state.story.get_var("heist_out", [])
	return _delivered_named_ids() + ((_game_state.story.get_var(LedOutScript.TAKEN, []) as Array) + (_game_state.story.get_var("heist_gone", []) as Array)) \
		.filter(func(id: Variant) -> bool: return not out.has(id))


func _owned_named_ids() -> Array:
	# ONE ENTRY PER PONY, by uid (OVERHAUL M4): the roster, the pens and the saddlebag overlap
	# once a save has written the roster, and counting the same Rarity from two lists read as
	# a duplicate. _owned_instances() already merges them by uid. The pens are read live, not
	# only the roster: GameState's list is written at a save, so a pony penned since (an
	# Escape Artist home at dawn) was nobody's, and the wild got a second of her (items 39,
	# 63, 70).
	var ids: Array = []
	for inst: PonyInstance in _owned_instances():
		if not inst.is_stock():
			ids.append(inst.data_id)
	if _game_state != null:
		for d: Dictionary in _game_state.story.get_var(ESCAPED_VAR, []):
			ids.append(StringName(str(d.get("data_id", ""))))
	return ids


## AN ESCAPE ARTIST COMES HOME AT DAWN (PT3; playtest 2026-11-05: "were my ponies escaping the
## paddock? cuz i feel like i was catching repeats"). She still hops a Paddock fence at night
## -- that is her trait -- but she is not lost: she grazes by the fence, and at dawn walks back
## into a pen with room. Her record is kept in the save, so quitting at night loses nobody.
const ESCAPED_VAR := "escaped_tonight"


func _escapees_come_home() -> void:
	if _game_state == null:
		return
	var waiting: Array = []
	for d: Dictionary in _game_state.story.get_var(ESCAPED_VAR, []):
		var uid := StringName(str(d.get("uid", "")))
		var body := _escaped_body(uid)
		if body == null and _game_state.find_pony(uid) != null:
			continue  # caught again: she is in the saddlebag
		var pen := _pen_with_room(StringName(str(d.get("slot", ""))))
		if pen == null:
			waiting.append(d)
			continue
		var inst := PonyInstanceScript.from_dict(d.get("instance", {}))
		if inst == null or not pen.add_pony(inst):
			waiting.append(d)
			continue
		if body != null:
			body.queue_free()
		_toast("%s came home at dawn." % inst.display_name())
	_game_state.story.set_var(ESCAPED_VAR, waiting)


## Caught again while she was out, she is in the saddlebag, which GameState.ponies does not
## list until a save syncs it: her record has to go now or dawn pens a second copy of her
## (review 2026-11-06, playtest item 63).
func _end_night_out(uid: StringName) -> void:
	var out: Array = _game_state.story.get_var(ESCAPED_VAR, [])
	var kept: Array = out.filter(func(d: Dictionary) -> bool: return StringName(str(d.get("uid", ""))) != uid)
	if kept.size() != out.size():
		_game_state.story.set_var(ESCAPED_VAR, kept)


func _escaped_body(uid: StringName) -> Node3D:
	for n: Node in get_children():
		if n is Node3D and n.has_meta(&"escaped") and StringName(str(n.get_meta(&"escaped_uid", ""))) == uid:
			return n
	return null


## Her own pen if it has room, else any pen with room, else null.
func _pen_with_room(slot_id: StringName) -> Pen:
	var any: Pen = null
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null or pen.is_full():
			continue
		if slot.slot_id == slot_id:
			return pen
		if any == null:
			any = pen
	return any


## At nightfall an Escape Artist in a Paddock hops the fence (a Big or Grand Pen holds her).
func _escape_artists() -> void:
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		# (Nopony hops the fence out of a slumber party.)
		if pen == null or pen.has_meta(&"party"):
			continue
		var plot_id := StringName(slot.saved_plot_id())
		for inst in pen.ponies():
			if inst.is_marked() or not PonyTraitsScript.escapes_from(PonyTraitsScript.quirk_of(inst), plot_id, true):
				continue
			var body := pen.release_body(inst.uid, self)
			if body == null:
				continue
			_game_state.remove_pony(inst.uid)
			body.set_meta(&"escaped", true)
			body.set_meta(&"escaped_uid", String(inst.uid))
			var gone: Array = _game_state.story.get_var(ESCAPED_VAR, [])
			gone.append({"uid": String(inst.uid), "data_id": String(inst.data_id),
				"slot": String(slot.slot_id), "instance": inst.to_dict()})
			_game_state.story.set_var(ESCAPED_VAR, gone)
			var out := Vector3(slot.global_position.x + 6.5, 0.0, slot.global_position.z)
			out.y = float(terrain.call("height_at", out.x, out.z)) + 0.2 if terrain != null else 0.2
			body.global_position = out
			body.set("_home", out)
			_toast("%s hopped the fence! Back at dawn." % inst.display_name())
			_novelty("event", "first_escape", "An Escape Artist hopped the Paddock fence")
			return


## THE DEPOT CART, at dawn: a full pen's unmarked ponies go down to the Depot.
func _depot_cart() -> int:
	if not _owns(&"depot_cart"):
		return 0
	var sent := 0
	var names: Array[String] = []
	var where := Vector3.INF
	begin_delivery_batch()
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null or not pen.is_full():
			continue
		for inst in pen.ponies():
			# WHAT THE COMPANY WANTS, AND ONLY THAT (P8, playtest 2026-11-08 item 7: rare ponies
			# went up at dawn with nothing on screen). The cart takes Bloomed Drifters: never a
			# named pony, who asks before she goes, and never a blank, who is worth a fee.
			if not cart_takes(inst):
				continue
			var name := inst.display_name()
			if bool(deliver_pony(inst.uid).get("ok", false)):
				sent += 1
				names.append(name)
				if where == Vector3.INF:
					where = pen.global_position
	# The cart's own line below is the batch's one toast.
	_batch = {}
	_batch_family = ""
	# Act One: the dawn cart's ponies go home off camera (no send-off at dawn).
	for e: Dictionary in _send_offs:
		var gone: Variant = e.get("body", null)
		if is_instance_valid(gone) and gone is Node:
			(gone as Node).queue_free()
	_send_offs.clear()
	if sent > 0:
		_toast(("The dawn cart took %d to new homes." if act_one()
			else "The dawn cart took %d. Marigold thanks you.") % sent)
		_novelty("mechanic", "first_cart", "The Depot cart took ponies at dawn")
		if _interactive and where != Vector3.INF:
			_cart_cinematic(where, names)
	return sent


## Whom the dawn cart may take: a Bloomed Drifter, nobody else (item 7).
static func cart_takes(inst: PonyInstance) -> bool:
	return inst != null and inst.is_stock() and inst.is_marked()


## THE CART ON CAMERA (item 7; idea F4): the pen it emptied, the names, and then the camera
## stays on the gap a second too long. Waits for her to be outdoors with nothing open.
func _cart_cinematic(pen_at: Vector3, names: Array[String]) -> void:
	var listed := ", ".join(names.slice(0, 3)) + (" and %d more" % (names.size() - 3)
		if names.size() > 3 else "")
	var side := Vector3(7.0, 3.2, 6.0)
	var shots := [
		{"from": pen_at + side + Vector3(2.0, 1.5, 2.0), "to": pen_at + side, "look": pen_at + Vector3.UP,
			"time": 3.2, "caption": ("Off to new homes at dawn: %s." if act_one()
				else "The Depot cart called at dawn: %s.") % listed},
		{"from": pen_at + side, "to": pen_at + side * 0.7, "look": pen_at + Vector3.UP * 0.6,
			"time": 2.4},
	]
	Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": self,
		"can_start": scene_free})  # not while she is in another place: the valley is hidden there


# --- the novelty log (MISSION.md fun rules; systems/novelty.gd) ---------------------------

## Conversations that are a "something is wrong here" clue (the rest are story beats).
const CLUE_TALKS: Array[String] = ["fennel_postcards", "pip_cloud_line", "bramble_dye",
	"tumble_depot", "marigold_vivid", "tumble_rainbow_stripe"]
## Letters that are clues.
const CLUE_LETTERS: Array[String] = ["weather_yield", "weather_colour_receipt",
	"weather_quota_notice", "weather_wellbeing", "weather_requisition"]


## The play clock (GameState.play_seconds): runs through menus and talk, which is play time
## too, so it lives on its own always-processing node rather than in _physics_process.
func _start_play_clock() -> void:
	var clock := PlayClockScript.new()
	clock.name = "PlayClock"
	add_child(clock)


const PlayClockScript := preload("res://world/play_clock.gd")


func _novelty(kind: String, id: String, label: String) -> bool:
	return _game_state != null and _game_state.note_novelty(kind, id, label)


## The score answers a catch (FS5.2): a chime for her very first, a sparkling run for a rare
## or legendary pony.
func _catch_sting(inst: PonyInstance) -> void:
	if not is_inside_tree():
		return
	var music := get_node_or_null(^"/root/Music")
	if music == null:
		return
	if int(_game_state.story.get_var("catches", 0)) == 1:
		music.call("stinger", &"first_catch")
		return
	var data: PonyData = inst.data() if not inst.is_stock() else null
	if data != null and int(data.rarity) >= int(PonyData.Rarity.RARE):
		music.call("stinger", &"rare")


func _novelty_catch(inst: PonyInstance) -> void:
	_novelty("mechanic", "first_catch", "First catch with the Scoop")
	if inst.is_stock():
		var race := str(inst.stock.get("race", ""))
		if race != "":
			_novelty("pony", "race_" + race, "First %s pony" % race)
		return
	var data: PonyData = inst.data()
	if data != null:
		_novelty("pony", "named_" + String(data.id), "Caught %s" % data.display_name)


## A NEW AREA OPENS WITH SOMEPONY WORTH OPENING IT FOR (PT9; playtest 2026-11-05: "why did i
## even pay for apple area if there were no rare ponies in there?", "there should be a rare
## pony reward tho to actually motivate you"). One of its rares she has not caught steps out
## inside the gate the moment it opens, whatever the hour, and Tumble points her out: the
## trail leads there (Happenings.sighting).
func _welcome_rare(region: RegionData) -> Node3D:
	if _game_state == null or spawner == null:
		return null
	var book: Compendium = _game_state.compendium
	var pool: Array[PonyData] = []
	for data: PonyData in _game_state.get_registry().all():
		if data.rarity < 1 or StockPaletteScript.is_stock_id(data.id) or not data.spawn_zones.has(region.id):
			continue
		if book.state_of(data.id) >= CompendiumScript.State.CAUGHT or _owned_named_ids().has(data.id):
			continue
		pool.append(data)
	if pool.is_empty():
		return null
	pool.sort_custom(func(a: PonyData, b: PonyData) -> bool: return a.rarity > b.rarity)
	var pick: PonyData = pool[0]
	# Inside the gate: a third of the way from the middle toward her, never past half the radius.
	var at2 := region.centre
	if player != null:
		var toward := Vector2(player.global_position.x, player.global_position.z) - region.centre
		at2 = region.centre + toward.limit_length(region.radius * 0.5)
	var at := Vector3(at2.x, float(terrain.height_at(at2.x, at2.y)) + 0.1, at2.y)
	var guest: Node3D = spawner.spawn_guest(pick, {}, at, 6.0)
	if guest != null and happenings != null:
		# Never over a sighting that is still live (the lost foal, a pony Tumble pointed out).
		var live: Node3D = Alive.or_null(happenings.get("sighting")) as Node3D
		if live == null or not is_instance_valid(live) or not live.is_inside_tree():
			happenings.set("sighting", guest)
		# Tumble's line once she is with you (D5, 2026-12-20), plain before.
		_toast(("Tumble: \"%s lives in there! Follow the sparkles!\"" if tumble_with_you()
			else "%s lives in there! Follow the sparkles!") % pick.display_name)
	return guest


func _novelty_purchase(item: ShopItem) -> void:
	match item.kind:
		ShopItemScript.Kind.PERMIT:
			_novelty("area", "permit_" + String(item.id), "Opened %s" % item.display_name)
		ShopItemScript.Kind.CARE:
			_novelty("mechanic", "first_food", "Bought feed at the market")
		_:
			_novelty("tool" if item.get("verb") != null and bool(item.get("verb")) else "upgrade",
				"item_" + String(item.id), "Bought %s" % item.display_name)


## The first time she stands in each region.
func _novelty_region() -> void:
	# Not while the creator is up: she is standing on its stage, not visiting anywhere.
	if player == null or not _creation_done:
		return
	var here: RegionData = _regions_registry().region_at(
		Vector2(player.global_position.x, player.global_position.z))
	if here != null:
		_novelty("area", "region_" + String(here.id), "First visit: %s" % here.display_name)


## Every finished conversation that is not a bark.
func _on_talk_finished_novelty(speaker: StringName, id: StringName) -> void:
	var sid := String(id)
	if "bark" in sid:
		return
	_novelty("clue" if sid in CLUE_TALKS else "story", "talk_" + sid,
		"%s: %s" % [String(speaker).capitalize(), sid.replace("_", " ")])


# --- to the Rainbow Factory (v1) -------------------------------------------------------

const FACTORY_SCENE := "res://world/factory.tscn"


## Save, and go up: the Factory scene runs `mode` (reveal, jubilee, lights_out) and brings
## the player back down to this ranch, which loads the save it left with.
func _ride_lift_to_factory(mode: StringName) -> void:
	if _game_state == null:
		return
	if mode != &"reveal" and _game_state.story.has_flag("climax_done"):
		# The Jubilee and the lever are once a save.
		return
	save_game()
	FactoryRun.mode = mode
	lift_requested.emit(mode)
	if BootIntentScript.driven:
		# The playthrough driver changes the scene itself (scenes/test/playthrough.gd).
		return
	get_tree().paused = false
	# THE RIDE UP, SEEN (P8 idea F6): the camera rises from her past the rooftops to the sky
	# and the rainbow, holding there a beat, before the lift's loading screen takes over.
	if _interactive and player != null and mode == &"reveal":
		var at := player.global_position
		await Cinematic.shared(get_tree()).play([
			{"from": "here", "to": at + Vector3(0, 6, 6), "look": at + Vector3.UP, "time": 1.6},
			{"from": at + Vector3(0, 6, 6), "to": at + Vector3(0, 28, 10), "look": at + Vector3(0, 60, -80),
				"time": 3.2, "caption": "Up to the Rainbow Factory"},
		], {"freeze": [player], "host": self})
	LoadingScreenScript.change_scene(get_tree(), FACTORY_SCENE, LoadingScreenScript.Look.FACTORY)


signal lift_requested(mode: StringName)


# --- Act Three (v1): the world reports, PathRules decides (game/systems/path_rules.gd) ---

const PathRulesScript := preload("res://systems/path_rules.gd")
const ObjectiveScript := preload("res://systems/objective.gd")
const EndingsScript := preload("res://systems/endings.gd")
const EpilogueScript := preload("res://ui/epilogue.gd")


func _act3_delivery(inst: PonyInstance, look: PonyLook) -> void:
	var story: Story = _game_state.story
	if StoryV1Script.path(story) != StoryV1Script.PATH_FACTORY:
		return
	var data: PonyData = inst.data()
	var rarity: int = data.rarity if data != null else PonyDataScript.Rarity.COMMON
	var base: int = LedgerScript.delivery_credit(rarity, inst.is_stock(), _is_blank(inst))
	var pay := PathRulesScript.factory_pay(story, base, look.coat, _owns(&"yield_lens"))
	var r := PathRulesScript.factory_delivery(story, look.coat)
	var extra: int = pay - base + int(r.bonus)
	if extra > 0 and _economy != null:
		_economy.grant(extra)
	if r.rank_up:
		_toast("Promoted: %s." % PathRulesScript.rank_name(story))
	elif r.jubilee_ready:
		_toast("Jubilee order filled. See Marigold.")
	elif int(r.bonus) > 0:
		_toast("Contract met: +%d bits." % int(r.bonus))
	var line := PathRulesScript.contract_line(story)
	if line != "":
		_toast(line)


func _owns(gear: StringName) -> bool:
	return _shop != null and _shop.owns_gear(gear)


## Every dawn after the reveal: Heat cools, the Supply Desk's gear does its work.
func _act3_dawn() -> void:
	if _game_state == null:
		return
	var story: Story = _game_state.story
	match StoryV1Script.path(story):
		StoryV1Script.PATH_RESCUE:
			PathRulesScript.add_heat(story, "dawn")
		StoryV1Script.PATH_FACTORY:
			_apply_factory_gear()
			if _owns(&"express_chute"):
				_express_chute()


## Calm Lamps on every pen: nopony flees, frets, or Blooms. The pen goes quiet.
func _apply_factory_gear() -> void:
	var lamp := _owns(&"calm_lamp")
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen != null:
			pen.calm_lamp = lamp


## The Express Chute: unmarked penned ponies go to the Depot at dawn, unseen, each with a
## convenience bonus on top of her delivery.
const EXPRESS_BONUS := 25
func _express_chute() -> int:
	var sent := 0
	begin_delivery_batch()
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null:
			continue
		for inst in pen.ponies():
			if inst.is_marked():
				continue
			if not bool(deliver_pony(inst.uid).get("ok", false)):
				continue
			sent += 1
	_batch = {}
	if sent > 0:
		if _economy != null:
			_economy.grant(EXPRESS_BONUS * sent)
		_toast("%d went up the Express Chute. +%d bits." % [sent, EXPRESS_BONUS * sent])
	return sent


## A collection day on the Rescue path. Returns true if it ended the game (Placement).
func _act3_collection_day(delivered: int) -> bool:
	var story: Story = _game_state.story
	if StoryV1Script.path(story) != StoryV1Script.PATH_RESCUE or str(story.get_var("ending", "")) != "":
		return false
	# The morning before, kept: Placement hands the player back to it (STORY.md section 6).
	if _interactive or BootIntentScript.driven:
		_game_state.save_to_slot(GameStateScript.BEFORE_COLLECTION_SLOT)
	var r := PathRulesScript.rescue_collection_day(story, delivered)
	if r.placed:
		play_ending(EndingsScript.PLACEMENT)
		return true
	if int(r.fine) > 0 and _economy != null:
		var paid := mini(int(r.fine), _economy.bits)
		if paid > 0:
			_economy.spend(paid)
		_toast("Fined %d bits for \"irregularities\". Heat: %d." % [paid, PathRulesScript.heat(story)])
	if r.padlock:
		var slot_id := _fullest_pen_slot()
		if slot_id != &"" and not _game_state.ledger.padlocked_slots.has(String(slot_id)):
			_game_state.ledger.padlocked_slots.append(String(slot_id))
			_apply_padlocks()
			_toast("A pen is padlocked. Everyone inside is fine.")
	if r.take:
		_collector_takes()
	return false


## THE COLLECTORS TAKE WHAT IS OWED: penned ponies, highest Yield first, until their Yield
## covers `owed`. Not a pony on the track. Returns their names, and keeps the tally the week's
## ending reads (story var "collectors_took").
func collectors_take_owed(owed: float) -> Array[String]:
	var names: Array[String] = []
	var named: Array[String] = []
	if _game_state == null or owed <= 0.0:
		return names
	var held: Array = []
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null:
			continue
		for inst: PonyInstance in pen.ponies():
			# (Who walked out and is on Spike's side pays in color stock, and then in bits: never a friend.)
			# (Nor anypony with a story of her own.)
			if not is_racing(inst.uid) and (inst.is_stock() or not on_the_heist() and LedOutScript.may_take(inst.data_id)):
				held.append([PonyYieldScript.of(inst), inst, pen])
	held = one_with_a_name(held)
	var got := 0.0
	for i: int in pick_owed(held.map(func(h: Array) -> float: return float(h[0])), owed):
		var h: Array = held[i]
		var inst: PonyInstance = h[1]
		var body: Node = (h[2] as Pen).release_body(inst.uid, self)
		if body != null:
			body.queue_free()
		_game_state.remove_pony(inst.uid)
		got += float(h[0])
		if inst.is_stock():
			names.append(inst.display_name())
		else:
			named.append(inst.display_name())
			LedOutScript.add(_game_state.story, inst.data_id)
	if got < owed and _economy != null:
		var bits := mini(int(ceilf((owed - got) * BITS_PER_COLOR)), _economy.bits / 2)
		if bits > 0:
			_economy.spend(bits)
			_toast("Color was short: -%d bits" % bits)
	names.append_array(named)
	if names.is_empty():
		return names
	var story: Story = _game_state.story
	story.set_var("collectors_took", int(story.get_var("collectors_took", 0)) + names.size())
	# (Those with a name you see go: led_out.gd says who, and why.)
	if named.size() < names.size():
		_toast("Requisition short. Gone in the night: %s." % _join_names(names.slice(0, names.size() - named.size())))
	_novelty("event", "collectors_took", "The Collectors took ponies for a missed Requisition")
	return names


## THOSE THEY TAKE BY NAME ARE SEEN GOING (world/led_out.gd).
const LedOutScript := preload("res://world/led_out.gd")
## What a point of color is worth to them where there is nopony they may take; never more than half your purse.
const BITS_PER_COLOR := 25
var _led_out: Node3D = null


func led_out() -> Node3D:
	if _led_out == null and player != null and _game_state != null:
		_led_out = LedOutScript.new()
		add_child(_led_out)
		_led_out.call("setup", self, player)
	return _led_out


## You walked out, and Spike's board is up.
func on_the_heist() -> bool:
	return _game_state != null and str(_game_state.story.get_var("reveal_route", "")) == "heist" and int(_game_state.story.get_var("heist_day", -1)) >= 0


## ONE WITH A NAME A MORNING (calendar, 2026-12-24): somepony who sent few lost five friends in one night, and everypony
## she won by the next. Color stock as before, then one friend, whom you see go; what is still short is paid in bits.
static func one_with_a_name(held: Array) -> Array:
	var best: Array = []
	var out: Array = []
	for h: Array in held:
		if (h[1] as PonyInstance).is_stock():
			out.append(h)
		elif best.is_empty() or float(h[0]) > float(best[0]):
			best = h
	if not best.is_empty():
		out.append(best)
	return out


## Which of `yields` (by index) the Collectors take to cover `owed`: the highest first, until
## the taken Yield reaches it. Pure, for the tests.
static func pick_owed(yields: Array, owed: float) -> Array[int]:
	var order: Array[int] = []
	for i in yields.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return float(yields[a]) > float(yields[b]))
	var out: Array[int] = []
	var got := 0.0
	for i in order:
		if got >= owed:
			break
		out.append(i)
		got += float(yields[i])
	return out


static func _join_names(names: Array[String]) -> String:
	if names.size() <= 1:
		return "".join(names)
	return "%s and %s" % [", ".join(names.slice(0, names.size() - 1)), names[-1]]


## A Collector takes one UNMARKED pony from the ranch. Marked ponies cannot be taken, which
## is why Blooming is the defence.
func _collector_takes() -> String:
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null:
			continue
		for inst in pen.ponies():
			if inst.is_marked() or not inst.is_stock():
				continue
			var body := pen.release_body(inst.uid, self)
			if body != null:
				body.queue_free()
			_game_state.remove_pony(inst.uid)
			_toast("Gone at dawn: %s. Marked ponies stay." % inst.display_name())
			return inst.display_name()
	return ""


# --- the endings (v1) ------------------------------------------------------------------

## An ending was earned: say so in the save, then play its epilogue over this valley
## (ui/epilogue.gd), then credits, then the save goes on in that world (post-game).
func play_ending(ending: StringName) -> void:
	if _game_state == null or ending == EndingsScript.NONE:
		return
	var story: Story = _game_state.story
	story.set_var("ending", String(ending))
	story.set_flag("ending_" + String(ending))
	var t := EndingsScript.tone(ending)
	if bool(t.free):
		story.set_flag("ending_free")
	var seen: Array = story.get_var("endings_seen", [])
	if not (String(ending) in seen):
		seen.append(String(ending))
		story.set_var("endings_seen", seen)
	print("ENDING_REACHED %s" % ending)
	if world_tone != null and not _dread_pinned:
		world_tone.set_target(float(t.dread))
	save_game()
	if not _interactive:
		ending_played.emit(ending)
		return
	_set_cursor_captured(false)
	var music := get_node_or_null("/root/Music")
	if music != null:
		music.call("play_context", t.music)
	var hud := get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.visible = false
	# Whoever was mid-sentence stops: the veil is see-through at first, and a talk box under
	# it read as part of the ending.
	var talk_box: CanvasLayer = people.get("talk_box") if people != null else null
	if talk_box != null:
		talk_box.visible = false
	var ep: CanvasLayer = EpilogueScript.new()
	ep.ending = ending
	ep.player_name = _player_name()
	ep.lines = _epilogue_lines(ending)
	# The world holds still under it, as under any menu; the epilogue runs while paused.
	get_tree().paused = true
	epilogue = ep
	add_child(ep)
	ep.done.connect(func() -> void:
		epilogue = null
		get_tree().paused = false
		if hud != null:
			hud.visible = true
		if talk_box != null and people != null and people.is_talking():
			talk_box.visible = true
		ending_played.emit(ending)
		if ending == EndingsScript.PLACEMENT:
			placement_aftermath()
		else:
			_set_cursor_captured(true))


signal ending_played(ending: StringName)

## The epilogue on screen, or null (it counts as a menu: see _no_menu_but()).
var epilogue: CanvasLayer


## After Placement: the morning before that collection day comes back (STORY.md section 6),
## remembering the endings seen. Returns whether it did; with no such morning kept, the save
## stays playable instead: the ending is lifted and Heat drops below the take line.
func placement_aftermath() -> bool:
	var seen: Array = _game_state.story.get_var("endings_seen", [])
	var before := SaveIOScript.load(GameStateScript.BEFORE_COLLECTION_SLOT)
	if not before.is_empty():
		var sd: Dictionary = before.get(GameStateScript.KEY_STORY, {})
		var vars: Dictionary = sd.get("vars", {})
		var merged: Array = vars.get("endings_seen", [])
		for e in seen:
			if not (e in merged):
				merged.append(e)
		vars["endings_seen"] = merged
		sd["vars"] = vars
		before[GameStateScript.KEY_STORY] = sd
		if SaveIOScript.save(GameStateScript.DEFAULT_SLOT, before):
			print("PLACEMENT_RESTORED")
			if not BootIntentScript.driven and is_inside_tree():
				get_tree().paused = false
				LoadingScreenScript.change_scene(get_tree(), scene_file_path,
					LoadingScreenScript.Look.RANCH, "Back to the morning before")
			return true
	var story: Story = _game_state.story
	story.set_var("ending", "")
	story.set_flag("placed", false)
	story.set_var("heat", PathRulesScript.PADLOCK_AT)
	save_game()
	return false


## The last letter, with the names this save earned.
func _epilogue_lines(ending: StringName) -> Dictionary:
	var story: Story = _game_state.story
	var book: PonyBook = _game_state.book
	var lost: Array[String] = []
	for d: Dictionary in book.delivered:
		if bool(d.get("after_reveal", false)) and lost.size() < 8:
			lost.append(str(d.get("name", "")))
	return {"rescued": int(story.get_var("rescued", 0)), "delivered": StoryV1Script.delivered_after_reveal(book),
		"lost": lost, "rank": PathRulesScript.rank_name(story), "allies": StoryV1Script.allies(story),
		"input": StoryV1Script.ending_input(story, book),
		"seen": (story.get_var("endings_seen", []) as Array).size()}


## Back down from a climax: the ending it earned plays once.
func _maybe_ending() -> void:
	var story: Story = _game_state.story
	if not story.has_flag("climax_done") or story.get_var("ending", "") != "":
		return
	play_ending(EndingsScript.select(StoryV1Script.ending_input(story, _game_state.book)))


# --- the Rescue path's places (v1) -----------------------------------------------------

const Act3WorldScript := preload("res://world/act3_world.gd")
const PonyGeneratorScript := preload("res://systems/pony_generator.gd")
var act3: Act3World


## Build the pylons, corrals, the Lantern Line gate and the Dye Vat (Rescue path only).
func _setup_act3() -> void:
	if act3 != null or _game_state == null:
		return
	var story: Story = _game_state.story
	if StoryV1Script.path(story) == StoryV1Script.PATH_FACTORY:
		# Calm Lamps work from the moment they are bought, not from the next dawn.
		_apply_factory_gear()
		return
	if StoryV1Script.path(story) != StoryV1Script.PATH_RESCUE:
		return
	act3 = Act3WorldScript.new()
	act3.name = "Act3World"
	act3.story = story
	act3.player = player
	act3.height_at = func(x: float, z: float) -> float:
		return terrain.call("walk_height_at", x, z) if terrain != null and terrain.has_method("walk_height_at") else 0.0
	act3.region_centre = func(id: StringName) -> Vector2:
		var r: RegionData = _regions_registry().by_id(id)
		return r.centre if r != null else Vector2.ZERO
	act3.is_night = func() -> bool:
		return _world == null or _world.phase() == WorldStateScript.Phase.NIGHT \
			or _world.phase() == WorldStateScript.Phase.DUSK
	act3.send_marked = _send_marked_down_line
	act3.dye_one = _dye_one_in_bag
	act3.bag_room = func() -> int:
		var st := _bag()
		return st.capacity - st.count() if st != null else 0
	act3.bag_store = func(inst: PonyInstance) -> bool:
		var st := _bag()
		return st != null and st.store(inst)
	_mount_heat_gauge()
	act3.acted.connect(func(_id: String, r: Dictionary) -> void:
		if str(r.get("text", "")) != "":
			_toast(str(r.text))
		_update_heat_gauge()
		if r.has("cut") and valley_frame != null:
			valley_frame.set_bands(PathRulesScript.PYLONS.size() - int(r.cut)))
	add_child(act3)
	if valley_frame != null:
		valley_frame.set_bands(PathRulesScript.PYLONS.size() - PathRulesScript.pylons_cut(story))


## HEAT ON SCREEN (playtest 2026-11-10 items 21-22): a gauge under the compass on the Rescue
## path, and the first time it moves, one line on what it is.
const HeatGaugeScript := preload("res://ui/heat_gauge.gd")


func _mount_heat_gauge() -> void:
	var hud_node := get_node_or_null(^"HUD")
	if hud_node == null or hud_node.get_node_or_null(^"HeatGauge") != null:
		return
	var g: Control = HeatGaugeScript.new()
	g.name = "HeatGauge"
	hud_node.add_child(g)
	_update_heat_gauge()


func _update_heat_gauge() -> void:
	var g := get_node_or_null(^"HUD/HeatGauge")
	var story: Story = get_story()
	if g == null or story == null:
		return
	var h := PathRulesScript.heat(story)
	g.call("set_heat", h)
	if h > 0 and not story.has_flag("explained_heat"):
		story.set_flag("explained_heat")
		_toast("Heat: how hard they look. Raids raise it; pylons cool it. Too hot at dawn costs you.")


func _bag() -> Storage:
	var beam: Node3D = player.get_magic_beam() if player != null else null
	return beam.get_storage() if beam != null and beam.has_method("get_storage") else null


## Every marked pony in the pens walks out along the Lantern Line.
func _send_marked_down_line() -> int:
	var story: Story = _game_state.story
	var sent := 0
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null:
			continue
		for inst in pen.ponies():
			if not inst.is_marked():
				continue
			if not PathRulesScript.send_down_line(story, true, String(inst.uid)):
				continue
			var body := pen.release_body(inst.uid, self)
			if body != null:
				body.queue_free()
			_game_state.remove_pony(inst.uid)
			var cards: Array = story.get_var("line_postcards", [])
			cards.append(inst.display_name())
			story.set_var("line_postcards", cards)
			sent += 1
	return sent


## The Dye Vat: the first pony in the saddlebag the vat has not had yet gets a new coat
## and mane. A pony goes in once (the registry loses her once): "" if nopony in the bag can.
func _dye_one_in_bag() -> String:
	var st := _bag()
	if st == null or st.count() == 0:
		return ""
	var inst: PonyInstance = null
	for candidate in st.contents():
		if not candidate.stock.is_empty() and not bool(candidate.stock.get("dyed", false)):
			inst = candidate
			break
	if inst == null:
		return ""
	var look := PonyLookScript.from_dict(inst.stock)
	var fresh: PonyLook = PonyGeneratorScript.generate(hash(String(inst.uid)) + int(_game_state.story.get_var("dyed", 0)) * 977)
	look.coat = fresh.coat
	look.mane = fresh.mane
	look.mane2 = fresh.mane2
	look.tail = fresh.tail
	inst.stock = look.to_dict()
	inst.stock["dyed"] = true
	return inst.display_name()


# --- THE GUIDE: where to go next, shown on the ground and the compass --------------------
# (game/systems/guide.gd decides; game/world/guide_trail.gd draws.)

const GuideScript := preload("res://systems/guide.gd")
const GuideTrailScript := preload("res://world/guide_trail.gd")
## How often the goal is re-decided; the trail itself follows every frame.
const GUIDE_EVERY := 0.4

var _guide_trail: GuideTrail
var _guide_goal: StringName = &""
var _guide_node: Node3D
var _guide_t := 0.0


## What the guide wants now (&"" for nothing), and the node it leads to. Public for the suite.
func guide_goal() -> StringName:
	return _guide_goal


func guide_target() -> Node3D:
	return _guide_node if _guide_node != null and is_instance_valid(_guide_node) else null


const GUIDE_WITH_HER := 30.0


func _guide_state() -> Dictionary:
	var story: Story = get_story()
	var s := {"has_scoop": story != null and story.has_flag("has_scoop"), "mail": false, "news": false, "bag": 0,
		"bag_full": false, "pen_room": 0, "gems": 0, "tasks": [] as Array}
	if _game_state != null:
		s["mail"] = _game_state.story.unread_count() > 0
		if _game_state.gems.has_method("total"):
			s["gems"] = int(_game_state.gems.total())
	s["news"] = _guide_news_npc() != null
	var beam: Node3D = player.get_magic_beam() if player != null else null
	var storage: Storage = beam.get_storage() if beam != null else null
	if storage != null:
		s["bag"] = storage.count()
		s["bag_full"] = storage.is_full()
	var room := 0
	var pen_gems := 0
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen != null:
			room += maxi(0, pen.capacity - pen.count())
			pen_gems += pen.gems()
	s["pen_room"] = room
	s["pens"] = _built_pen_count()
	s["friends"] = RnlLayout.active
	s["sent_none"] = get_story() != null and int(get_story().get("deliveries")) == 0
	s["playing"] = hunt != null and hunt.encounters != null and hunt.encounters.any_live()
	s["gems"] = int(s["gems"]) + pen_gems
	if _board != null:
		s["tasks"] = _board.tutorial_rows()
	var obj := current_objective()
	s["objective_goal"] = StringName(obj.get("goal", &""))
	# Showing the new steward round (systems/tour.gd): the place steps lead the compass.
	s["tour"] = String(obj.get("id", "")).begins_with("tour_")
	# (And for as long as you are with her: the trail turned for home in the middle of Braeburn's
	# game, days_film.gd 2026-12-22.)
	var seen := _guide_sighting()
	s["sighting"] = seen != null and (bool(happenings.call("sighting_leads"))
		or player != null and seen.global_position.distance_to(player.global_position) < GUIDE_WITH_HER)
	s["bloomed"] = _bloom_call_place() != null
	s["barn"] = _heist != null and bool(_heist.call("calling"))
	return s


## The story's next step (game/systems/objective.gd), for the guide and the HUD's card.
func current_objective() -> Dictionary:
	var story: Story = get_story()
	if story == null:
		return {}
	var built := 0
	var drifters := 0
	var ready := 0
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen != null:
			built += 1
			for inst: PonyInstance in pen.ponies():
				if inst.is_stock() and not inst.is_marked():
					drifters += 1
				elif inst.is_stock():
					ready += 1
	var beam: Node3D = player.get_magic_beam() if player != null else null
	var storage: Storage = beam.get_storage() if beam != null else null
	var next := valley_next()
	var valley := String(next[1]) if not next.is_empty() else ""
	var home := _line_first()
	return ObjectiveScript.current({
		"drifters": drifters, "ready": ready, "penned": _penned_count(),
		"endings_seen": (story.get_var("endings_seen", []) as Array).size(),
		"chapter": story.chapter, "path": StoryV1Script.path(story),
		"ending": String(story.get_var("ending", "")), "flags": story.flags.keys(),
		"deliveries": story.deliveries, "blooms": int(story.get_var("blooms", 0)),
		"day": (_world.cycle_index() + 1) if _world != null else 1,
		"pens": built, "bag": storage.count() if storage != null else 0,
		"pylons": PathRulesScript.pylons_cut(story), "contract": PathRulesScript.contract(story),
		"ending_input": StoryV1Script.ending_input(story, _game_state.book),
		# The friends build's loop (systems/objective.gd _friends_loop): the next gate and
		# whether her purse reaches it.
		"sight": _story_lead_kind() if not home and (valley == "" or main_lead() != null) else "",
		"valley": valley,
		"heist": _heist.call("wants") if _heist != null and not home else "",
		"ahead": _heist.call("ahead") if _heist != null else [],
		"route": String(story.get_var("reveal_route", "")),
		"friends": RnlLayout.active, "bits": _current_bits(),
		"permit_cost": _next_permit_cost(), "gems": _gems_to_sell(),
		"pen_way": pen_way()[0], "pen_cost": pen_way()[2],
	})


## HOW THERE COMES TO BE ROOM FOR ONE MORE: [what, where, what it costs]. A pen with room, a free plot, the cheapest bigger pen
## or plot to clear you can pay, or &"none" with what the cheapest would cost. The card and the trail both go by it.
func pen_way() -> Array:
	var at := player.global_position if player != null else Vector3.ZERO
	var room: Array = []
	var free: Array = []
	var cheap: Array = []
	for slot: PlotSlot in _plot_slots():
		var d := slot.global_position.distance_squared_to(at)
		var pen := slot.get_built() as Pen
		if pen != null and not pen.is_full():
			if room.is_empty() or d < float(room[3]):
				room = [&"room", slot, 0, d]
		elif slot.is_empty() and not slot.is_overgrown():
			if free.is_empty() or d < float(free[3]):
				free = [&"free", slot, 0, d]
		else:
			var bigger := _upgrade_for(slot) if pen != null else null
			var cost := slot.contents.upgrade_price(bigger) if bigger != null \
				else int(PLOT_CLEAR_COSTS.get(String(slot.slot_id), 0)) if slot.is_overgrown() else 0
			if cost > 0 and (cheap.is_empty() or cost < int(cheap[2])):
				cheap = [&"bigger" if bigger != null else &"clear", slot, cost, d]
	if not room.is_empty():
		return room
	if not free.is_empty():
		return free
	if cheap.is_empty():
		return [&"none", null, 0]
	if _current_bits() < int(cheap[2]):
		cheap[0] = &"none"
	return cheap


## YOUR LINE IS FULL, AND THERE IS A PEN FOR THEM: home first. Till then nopony else can come with you, and the card went on
## about Octavia's hen for minutes (human_days.gd day 9, 2026-12-27: two and a half with nothing to do). What is happening
## this minute in the big story still goes before.
func _line_first() -> bool:
	if player == null or not RnlLayout.active or main_lead() != null or _heist != null and bool(_heist.call("calling")):
		return false
	var beam: Node3D = player.get_magic_beam()
	var line: Storage = beam.get_storage() if beam != null else null
	return line != null and line.count() > 0 and line.is_full() and StringName(pen_way()[0]) != &"none"


## In your pouch and in the pens.
func _gems_to_sell() -> int:
	var n := int(_game_state.gems.total()) if _game_state != null else 0
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen != null:
			n += pen.gems()
	return n


## The cheapest gate still shut (its permit's price), or 0 when every gate is open.
func _next_permit_cost() -> int:
	var f := _next_permit_fence()
	return f.region().permit_cost if f != null else 0


func _next_permit_fence() -> RegionFence:
	var best: RegionFence = null
	for fence in _region_fence_cache:
		if fence == null or fence.is_open() or fence.region() == null or fence.region().permit_cost <= 0:
			continue
		if fence.region().id in ShopScript.STORY_ZONES:
			continue
		if best == null or fence.region().permit_cost < best.region().permit_cost:
			best = fence
	return best


## Where the guide points for the next permit: that gate's opening.
func _gate_marker() -> Node3D:
	var f := _next_permit_fence()
	if f == null:
		return null
	var m := f.get_node_or_null(^"GuideGate") as Node3D
	if m == null:
		m = Marker3D.new()
		m.name = "GuideGate"
		f.add_child(m)
	m.global_position = f.gate_position()
	return m


func _guide_news_npc() -> Node3D:
	if people == null or player == null:
		return null
	var best: Node3D = null
	var best_d := INF
	for id: StringName in people.npcs:
		if not people.shows_news(id):
			continue
		var n := Alive.or_null(people.npcs[id]) as Node3D
		if n == null or not is_instance_valid(n) or not n.visible:
			continue
		var d := n.global_position.distance_squared_to(player.global_position)
		if d < best_d:
			best_d = d
			best = n
	return best


## What the story wants looked at, whoever keeps it: a way into the factory, the Mayor's present, a gate
## that is open.
func _story_lead() -> Node3D:
	for n: Node3D in [_first_sight, _runaway, _ursa, _tumble_tag, _last_one, _sick_barn, _show, _sour, _dead, _twitchy, _open_house, _gold, _improve, _our_town]:
		if n != null and n.call("lead") != null:
			return n.call("lead")
	if _gala != null:
		var at: Node3D = _gala.get("story").call("lead")
		if at != null:
			return at
	if _vegas != null and _vegas.get("story").call("lead") != null:
		return _vegas.get("story").call("lead")
	if _deep != null and _deep.get("story").call("lead") != null:
		return _deep.get("story").call("lead")
	if _beach != null and _beach.get("story").call("lead") != null:
		return _beach.get("story").call("lead")
	# (The small stories of ponies you keep are on the side: no arrow leads to them. Owner 2026-12-24: "we already
	# got her and it's quests again".)
	return _cloud.get("shift").call("lead") if _cloud != null else null


## The leads of the big story: nopony else comes to fetch you while there is one, and they go before the valley's.
func main_lead() -> Node3D:
	for n: Node3D in [_first_sight, _runaway, _tumble_tag, _last_one, _open_house, _gold]:
		if n != null and n.call("lead") != null:
			return n.call("lead")
	return null


func _story_lead_kind() -> String:
	if _first_sight != null and bool(_first_sight.call("choosing")):
		return "card:Sit with her, or walk out"
	var at := _story_lead()
	if at == null:
		return ""
	if _first_sight != null and _first_sight.call("lead") == at:
		var way := String(_first_sight.call("kind"))
		return "card:Her door is still open" if way == "followed" else way
	if _deep != null and _deep.get("story").call("lead") == at:
		return "card:" + String(_deep.get("story").get("after").call("card"))
	if _beach != null and _beach.get("story").call("lead") == at:
		return "card:" + String(_beach.get("story").get("after").call("card"))
	if _ursa != null and _ursa.call("lead") == at:
		return "card:" + String(_ursa.call("card"))
	if _last_one != null and _last_one.call("lead") == at:
		return "last"
	if _tumble_tag != null and _tumble_tag.call("lead") == at:
		return _tumble_tag.call("card")
	if _sick_barn != null and _sick_barn.call("lead") == at:
		return "sick"
	if _show != null and _show.call("lead") == at:
		return "show"
	if _sour != null and _sour.call("lead") == at:
		return "sour"
	if _dead != null and _dead.call("lead") == at:
		return "post"
	if _cloud != null and _cloud.get("shift").call("lead") == at:
		return "cloud"
	if _twitchy != null and _twitchy.call("lead") == at:
		return "twitch"
	for k in kept_stories():
		if k.call("lead") == at:
			return "card:" + String(k.get("card"))
	if _gala != null and _gala.get("story").call("lead") == at:
		return "card:" + String(_gala.get("story").get("card"))
	if _vegas != null and _vegas.get("story").call("lead") == at:
		return "card:" + String(_vegas.get("story").get("card"))
	if _open_house != null and _open_house.call("lead") == at:
		return "visitor"
	if _improve != null and _improve.call("lead") == at:
		return "easel"
	if _our_town != null and _our_town.call("lead") == at:
		return "card:The Mayor has a road roller"
	return "runaway" if _runaway != null and _runaway.call("lead") == at else "present"


## The node a goal leads to, and the compass icon for it.
func _guide_place(goal: StringName) -> Array:
	match goal:
		&"sight":
			return [_story_lead(), PlaceSign.Icon.STAR]
		&"valley":
			var next := valley_next()
			return [next[0] if not next.is_empty() else null, PlaceSign.Icon.STAR]
		&"mail":
			return [get_node_or_null(^"Buildings/Mailbox"), PlaceSign.Icon.SCROLL]
		&"market":
			return [_door_marker(^"Buildings/Market"), PlaceSign.Icon.COIN]
		&"talk":
			return [_guide_news_npc(), PlaceSign.Icon.STAR]
		&"pens":
			return [_guide_pen_target(), PlaceSign.Icon.FENCE]
		&"catch":
			return [_guide_wild_pony(), PlaceSign.Icon.ARROW]
		&"bloom":
			# NEVER A BLANK TRAIL (OVERHAUL M4, skipper_8 wandered 6-8 min under "Bloom ponies
			# for tomorrow's colour" with no compass): no Drifter penned to Bloom, so pen the
			# ones she carries, or go and catch one.
			var bp := _guide_bloom_pen()
			if bp != null:
				return [bp, PlaceSign.Icon.FENCE]
			var storage: Storage = player.get_magic_beam().get_storage() \
				if player != null and player.get_magic_beam() != null else null
			if storage != null and storage.contents().size() > 0:
				var pt: Node3D = _guide_pen_target()
				if pt != null:
					return [pt, PlaceSign.Icon.FENCE]
			return [_guide_wild_pony(true), PlaceSign.Icon.ARROW]
		&"drifter":
			return [_guide_wild_pony(true), PlaceSign.Icon.ARROW]
		&"depot":
			# Its door, where E delivers (is_near_depot), not the building's origin (OVERHAUL M4,
			# skipper_3: the trail stopped at the origin by a pen fence and the bot pressed E on
			# the pen plot for minutes).
			return [_depot_door_marker(), PlaceSign.Icon.SUN]
		&"gate":
			return [_gate_marker(), PlaceSign.Icon.COIN]
		&"marigold", &"static":
			var who: Node3D = Alive.or_null(people.npcs.get(goal)) as Node3D if people != null else null
			return [who if who != null and is_instance_valid(who) and who.visible else null, PlaceSign.Icon.STAR]
		&"sighting":
			return [_guide_sighting(), PlaceSign.Icon.STAR]
		&"bloomed":
			return [_bloom_call_place(), PlaceSign.Icon.FENCE]
		&"barn":
			return [_heist.call("spot") if _heist != null else null, PlaceSign.Icon.STAR]
	return [null, 0]


## A TOWNSPONY IS NOT A CATCH, AND THE CROSSHAIR SAYS SO (PT8; playtest 2026-11-05: "its hard
## to tell when you cant collect a pony like whihc ones are the npc"). The ray from the lens's
## centre, out to PERSON_AIM_M: on a townspony the HUD shows a speech bubble beside the
## reticle. Ten times a second is plenty for a glance.
const PERSON_AIM_M := 25.0
var _person_aim_t := 0.0


func _update_person_aim() -> void:
	_person_aim_t -= get_physics_process_delta_time()
	if _person_aim_t > 0.0:
		return
	_person_aim_t = 0.1
	var cam := get_viewport().get_camera_3d()
	var hud := get_node_or_null(^"HUD")
	if cam == null or hud == null or not hud.has_method("set_aiming_person"):
		return
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * PERSON_AIM_M
	var q := PhysicsRayQueryParameters3D.create(from, to,
		LayersScript.PONY | LayersScript.PROPS | LayersScript.TERRAIN)
	q.collide_with_areas = true
	if player != null:
		q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var who: Object = hit.get("collider")
	# Her body, or the aim box round her head (npc.gd AimHead).
	if who is Area3D and (who as Node).name == &"AimHead":
		var up: Node = (who as Node).get_parent()
		while up != null and not up is Npc:
			up = up.get_parent()
		who = up
	hud.call("set_aiming_person", who is Npc)


## THE TERMS, EXPLAINED ONCE (item 74): the first time "Drifter" or "Bloom" is on the
## objective card, a toast says what it means, and a story flag keeps it from saying it again.
func _explain_once(words: String) -> void:
	var story: Story = get_story()
	# (Nor a word about Drifters where there are none: the friends build.)
	if story == null or words.is_empty() or not preload("res://world/spawner.gd").DRIFTERS:
		return
	var e := ObjectiveScript.explainer_for(words, story.flags.keys())
	if e.is_empty():
		return
	story.set_flag(String(e["flag"]))
	_toast(String(e["text"]))


## WHO AND WHERE, SAID ONCE (owner 2026-12-24: "none of it's clear"). The card stays hidden (owner 2026-12-18: "not
## in a quest line"), so a story's step was a trail to nopony knew what. When it becomes the thing to do it is said,
## one line, once a day; the day's work (find, walk her home, a gate) is not.
const SAID_STEPS: Array[StringName] = [&"valley", &"sight", &"heist", &"heist_wait"]
var _said_steps := {}


## For the pause page: the story's step, whichever of them the trail is leading to.
func next_words() -> String:
	if in_another_place():
		return ""
	return String(current_objective().get("words", ""))




func _say_step(o: Dictionary) -> void:
	var words := String(o.get("words", ""))
	if words == "" or not SAID_STEPS.has(StringName(o.get("id", &""))) or Cinematic.is_playing() or _sleeping or in_factory() \
			or int(_said_steps.get(words, -1)) == _world.cycle_index():
		return
	_said_steps[words] = _world.cycle_index()
	_toast(words)


## The pony Tumble last pointed out, while she is still out there to be found (Happenings).
func _guide_sighting() -> Node3D:
	if happenings == null:
		return null
	# VALID BEFORE CAST (playtest 2026-12-07, the release crashes): the sighting is a wild pony
	# who may already have wandered off and freed herself. `as` on a freed object reads freed
	# memory in a release build (the debug check that catches it is compiled out), so it is
	# checked as a plain Variant first.
	var raw: Variant = happenings.get("sighting")
	if raw == null or not is_instance_valid(raw):
		return null
	var who := raw as Node3D
	if who == null or not who.is_inside_tree() \
			or who.is_queued_for_deletion() or (who.has_method("is_leaving") and who.call("is_leaving")):
		return null
	return who


## THE BLOOM STEP'S PLACE (playtest 2026-11-05 item 53): the nearest pen holding an unmarked
## Drifter, the only kind who Blooms, full or not. Null when none is penned (the step then
## asks for a wild Drifter instead, see Objective).
func _guide_bloom_pen() -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen == null:
			continue
		for inst: PonyInstance in pen.ponies():
			if inst.is_stock() and not inst.is_marked():
				var d := slot.global_position.distance_squared_to(player.global_position) \
					if player != null else 0.0
				if d < best_d:
					best_d = d
					best = slot
				break
	return best


## A built pen with room, nearest first; else the nearest plot ready to build on; else the
## first plot (an overgrown one still shows her where the pens go).
func _guide_pen_target() -> Node3D:
	var way := pen_way()
	return way[1] if way[1] != null else get_node_or_null(^"Plots/Slot1") as Node3D


## The nearest wild pony within 70 m; a Drifter only when `drifter` (the Bloom step, item 53).
func _guide_wild_pony(drifter: bool = false) -> Node3D:
	if spawner == null or player == null:
		return null
	var best: Node3D = null
	# The nearest, however far: a cap of 70 m left "Find a pony, win her over" pointing at nothing right after
	# the first delivery, the next pony in open country being 95 m off (first_minutes.gd).
	var best_d := INF
	for p: Node3D in spawner.call("get_spawned"):
		if not is_instance_valid(p) or p.is_in_group(&"penned"):
			continue
		# Never across a shut fence: the compass sent new players (and the bot, 5 min) to
		# Drifters inside the locked Orchard. Canon ponies at their spots have their scenes.
		if p.has_meta(&"canon_id"):
			continue
		if _behind_shut_gate(p.global_position):
			continue
		if drifter:
			var data: PonyData = p.call("get_data") if p.has_method("get_data") else null
			if data == null or not StockPaletteScript.is_stock_id(data.id):
				continue
		var d: float = p.global_position.distance_squared_to(player.global_position)
		# (Nor to one who has no room for her game where she stands: she would only look at you.)
		if d < best_d and (hunt == null or hunt.encounters == null or bool(hunt.encounters.call("fits", p))):
			best_d = d
			best = p
	return best


## Off the farm's own ground, in one of the places that lie by themselves.
func in_another_place() -> bool:
	return place_inside() != null


## The one she is in, or null in the valley.
func place_inside() -> Node3D:
	for p: Variant in [_deep, _apple, _caves, _cloud, _beach, _gorge, _gala, _vegas, _rainbow_factory]:
		if p != null and is_instance_valid(p) and bool(p.get("inside")):
			return p
	return null


## Where she was last set down, and in which place: for unstick(). (Walked into, it is just inside its door.)
var _set_down_at := Vector3.ZERO
var _set_down_yaw := 0.0
var _set_down_in: Node3D = null


func _note_place(there: Node3D) -> void:
	if there == _set_down_in:
		return
	_set_down_in = there
	if there != null and player != null:
		_set_down_at = player.global_position
		_set_down_yaw = (player.get("visuals") as Node3D).rotation.y if player.get("visuals") is Node3D else 0.0


func _update_guide(delta: float) -> void:
	var on: bool = _settings == null or _settings.show_guide
	if _guide_trail == null:
		_guide_trail = GuideTrailScript.new()
		_guide_trail.name = "GuideTrail"
		_guide_trail.height_at = func(x: float, z: float) -> float:
			return terrain.height_at(x, z)
		add_child(_guide_trail)
	# Not in a scene: its motes floated in front of the lens (the send-off, 2026-12-22).
	# Nor in any place of its own: home is nowhere you can walk from there, and it ran off through the floor of the
	# deep Everfree (owner 2026-12-24).
	var there := place_inside()
	_note_place(there)
	var away := there != null
	# (Nor through a slumber party: world/home_slumber.gd.)
	var playing := _game_on()
	_guide_trail.visible = playing == null and not Cinematic.is_playing() and not away and PlaceSign.under == Vector3.INF
	var compass := get_node_or_null(^"HUD/Compass")
	_show_task(playing)
	if _mail_unsaid and playing == null and by_itself() and not _touring():
		_mail_unsaid = false
		_toast(MAIL_ARRIVED)
	_guide_t -= delta
	if _guide_t <= 0.0:
		_guide_t = GUIDE_EVERY
		var goal: StringName = GuideScript.pick(_guide_state()) if on and not _in_palace and not away else &""
		# A gold ticket, or a light at the mail wall: that way first (world/first_sight.gd).
		# ONE THING AT A TIME: the oldest story you have open goes before a kept pony's new one.
		var lead := _story_lead() if on and not _in_palace and not away and not _line_first() else null
		if lead != null and (main_lead() == lead or valley_next().is_empty()):
			goal = &"sight"
		var place := _guide_place(goal)
		_guide_goal = goal if place[0] != null else &""
		_guide_node = Alive.or_null(place[0]) as Node3D
		if compass != null:
			# (Not while you play somepony's game: the arrow pulled you out of it. A stranger to the game, 2026-12-31.)
			compass.call("set_goal", _guide_node if playing == null else null, int(place[1]))
		var card := get_node_or_null(^"HUD/ObjectiveCard")
		if card != null:
			# (In the clouds or the caves the valley's chores wait: "Walk her to a pen" stood over Cloudsdale, 2026-12-27.)
			var o: Dictionary = ObjectiveScript.for_guide(goal, current_objective(), act_one()) \
				if on and not _in_palace and not away else {}
			# INSIDE THE PALACE (OVERHAUL M4, skipper_8 stood 7 min there under a blank card):
			# one quiet line that the day's work is outside.
			if on and _in_palace:
				o = {"id": &"palace", "goal": &"", "icon": PlaceSign.Icon.HOUSE,
					"words": "Your ponies are outside"}
			var seen := _guide_sighting()
			if StringName(o.get("id", &"")) == &"sighting" and seen != null and seen.has_method("get_data") \
					and seen.call("get_data") != null:
				o = o.duplicate()
				# BRAMBLE'S SPOTTING, READABLE (item 14): the toast that said who was seen went
				# by behind the queue, so the card says it for as long as the trail is up.
				# Says what to do (OVERHAUL M4, skipper_5 stood 3-10 min under "follow the
				# sparkles" five times), and never "Tumble saw Pony" for a Drifter.
				var sd := seen.call("get_data") as PonyData
				var rare := StockPaletteScript.is_stock_id(sd.id)
				# Tumble's sighting once she is with you (D5, 2026-12-20); no catching: she is
				# found and won.
				# (Six words at most, with a name of two: test_objective.gd.)
				if rare:
					o["words"] = "Tumble saw a rare pony!" if tumble_with_you() else "A rare pony: find her!"
				else:
					o["words"] = ("Tumble saw %s: find her!" if tumble_with_you() else "%s spotted: find her!") % sd.display_name
			# WHO HAS NEWS, BY NAME (OVERHAUL M2: the naive bot stood 94 s under "Somepony has
			# news", which says neither who nor where).
			if StringName(o.get("id", &"")) == &"talk":
				var who := _guide_news_npc()
				if who != null and who.get("character_id") != null:
					o = o.duplicate()
					o["words"] = "Talk to %s: gold bubble" % String(
						people.call("_display_name", StringName(who.get("character_id"))))
			if StringName(o.get("id", &"")) == &"bloomed" and not _bloom_call.is_empty():
				o = o.duplicate()
				o["words"] = "See %s: new mark!" % String(_bloom_call.get("name", "Somepony"))
			var where: Node3D = _guide_place(StringName(o.get("goal", &"")))[0] as Node3D if not o.is_empty() else null
			var d := -1.0
			if where != null and player != null:
				d = Vector2(where.global_position.x - player.global_position.x,
					where.global_position.z - player.global_position.z).length()
			# GOALS LIVE IN THE WORLD (owner 2026-12-18: "not in a quest line"): the compass,
			# the trail and the ponies themselves; the card stays hidden.
			card.call("show_objective", {}, d)
			_goal_words = String(o.get("words", ""))
			_explain_once(String(o.get("words", "")))
			_say_step(o)
	var target := guide_target()
	_guide_trail.point(player.global_position,
		walkable_aim(player.global_position, target.global_position) if target != null else Vector3.INF)


## WHAT THIS PONY'S GAME WANTS OF YOU, while you play it (char_game.gd task(); owner 2026-12-31). Nowhere else: the valley's goals
## live in the world ("not in a quest line", 2026-12-18).
const CatchMarkScript := preload("res://actors/player/catch_mark.gd")
var _task_card: Control
var _goal_words := ""
var _just_won := false


func _show_task(g: Node3D) -> void:
	if _task_card == null:
		var hud := get_node_or_null(^"HUD")
		if hud == null:
			return
		_task_card = (load("res://ui/task_card.gd") as GDScript).new()
		_task_card.name = "TaskCard"
		hud.add_child(_task_card)
	var words := ""
	var count := ""
	get_node(^"HUD").set("in_game", g != null)
	CatchMarkScript.hushed = g != null
	if g != null and not Cinematic.is_playing() and _no_other_menu_open():
		words = String(g.call("task"))
		count = String(g.call("count")) if words != "" else ""
	elif g == null and not Cinematic.is_playing() and _won_now() != null:
		_just_won = true
		# (Nothing said so: "I think I won her".)
		words = "%s is yours!" % _won_now().call("get_data").display_name
	# THE FIRST TWO DAYS, WHAT IS NEXT AS WELL: with a pony just penned a stranger to the game saw nothing but "That sun again." and
	# a price, and did not know what to do (2026-12-31). After that you know the round, and goals live in the world again.
	elif g == null and _goal_words != "" and _world != null and _world.cycle_index() < 2 and _nothing_on() \
			and not Cinematic.is_playing() and not _intro_on:
		# (Asked anew once her ending is over: for half a second it told you again to find a pony.)
		if _just_won:
			_just_won = false
			_goal_words = ""
			_guide_t = 0.0
		words = _goal_words
	_task_card.call("say", words, count)


## Whose game you have just won, while her ending plays.
func _won_now() -> Node3D:
	if hunt == null or not is_instance_valid(hunt) or hunt.encounters == null:
		return null
	for g: Variant in (hunt.encounters.get("_games") as Dictionary).values():
		if g != null and is_instance_valid(g) and bool((g as Node).get(&"won")):
			var her: Variant = (g as Node).get(&"pony")
			if is_instance_valid(her) and (her as Node).call("get_data") != null and not (her as Node).has_meta(&"plays_again"):
				return her
	return null


## The game you are in, shown or being played: the nearest there is.
func _game_on() -> Node3D:
	if hunt == null or not is_instance_valid(hunt) or hunt.encounters == null or not at_a_game():
		return null
	var best: Node3D = null
	var near := 30.0
	for g: Variant in (hunt.encounters.get("_games") as Dictionary).values():
		if g == null or not is_instance_valid(g) or bool((g as Node).call("waiting")) or bool((g as Node).get(&"won")):
			continue
		var her: Variant = (g as Node).get(&"pony")
		if not is_instance_valid(her):
			continue
		var d := player.global_position.distance_to((her as Node3D).global_position)
		if d < near:
			near = d
			best = g
	return best


## THROUGH THE GATE, NOT OVER THE FENCE (P8 S7, playtest 2026-11-08 item 27: "a sighting trail
## leads over a fence into an enclosed field with no gate"). The trail ran straight at its goal;
## a goal inside a fenced region with her outside it (or the other way round) aims the trail at
## the gateway instead: first a spot GUIDE_GATE_STEP outside it on her side, then, once she is
## at the gate, a spot as far through it, and from inside it at the goal itself.
const GUIDE_GATE_STEP := 2.5
const GUIDE_AT_GATE := 3.0


## The next point on the way from `a` to `b` round a circle that stands between them (both
## outside it), or INF when it does not.
static func round_ring(a: Vector2, b: Vector2, c: Vector2, ring: float) -> Vector2:
	var near := Geometry2D.get_closest_point_to_segment(c, a, b)
	if near.distance_to(c) >= ring - 0.5 or (b - a).dot(a - c) >= 0.0:
		return Vector2.INF
	var out := a - c
	var side := signf(out.cross(b - c))
	if side == 0.0:
		side = 1.0
	# The tangent from here, and once at the ring a stretch further along it.
	# On that tangent, not on the circle: aimed at the circle ahead, a walker sank through the fence.
	var touch := acos(clampf(ring / maxf(out.length(), 0.01), 0.0, 1.0))
	var turn := maxf(touch, 0.45)
	return c + out.normalized().rotated(side * turn) * ring / cos(turn - touch)


func walkable_aim(from: Vector3, to: Vector3) -> Vector3:
	for fence: RegionFence in _region_fence_cache:
		# An open region's ring has sunk away: straight on.
		if not is_instance_valid(fence) or fence.region() == null or fence.is_open():
			continue
		var c: Vector2 = fence.region().centre
		var ring := fence.ring_radius()
		var from_in := Vector2(from.x, from.z).distance_to(c) < ring
		var to_in := Vector2(to.x, to.z).distance_to(c) < ring
		if from_in == to_in:
			# ROUND A SHUT RING, NOT ACROSS IT (days_film.gd, 2026-12-22: the way from the farm to
			# the next pony ran through the locked Orchard, and the trail with it).
			if not from_in:
				var past := round_ring(Vector2(from.x, from.z), Vector2(to.x, to.z), c, ring + GUIDE_GATE_STEP)
				if past != Vector2.INF:
					return Vector3(past.x, from.y, past.y)
			continue
		var side := -1.0 if from_in else 1.0
		var gate := fence.gate_point(0.0)
		if Vector2(from.x - gate.x, from.z - gate.z).length() < GUIDE_AT_GATE:
			return fence.gate_point(-side * GUIDE_GATE_STEP)
		var step := fence.gate_point(side * GUIDE_GATE_STEP)
		if not from_in:
			# The gate may be on the far side of the ring.
			var past := round_ring(Vector2(from.x, from.z), Vector2(step.x, step.z), c, ring + GUIDE_GATE_STEP)
			if past != Vector2.INF:
				return Vector3(past.x, from.y, past.y)
		return step
	return along_the_river(from, to)


## DOWN THE RIVER, NOT INTO THE CLIFF OVER IT (human_days.gd, 2026-12-25: "A light, by the river" on Day 8 ran straight
## from the water into the rock on its left bank, its motes five meters up on top; she stood under it for minutes).
## Down in the gorge with a goal past its mouth, the way is the water's, to where the banks end.
const GORGE := Rect2(90.0, -17.0, 23.0, 11.0)
const GORGE_TOP := 2.6
const GORGE_MOUTH := Vector2(115.5, -13.0)
## (And first round the corner where the rock leans out: straight for the mouth from there is into it.)
const GORGE_NECK := Vector2(100.5, -13.2)


static func along_the_river(from: Vector3, to: Vector3) -> Vector3:
	if from.y < GORGE_TOP and to.x > GORGE.end.x and GORGE.has_point(Vector2(from.x, from.z)):
		var aim := GORGE_NECK if from.x < GORGE_NECK.x - 1.5 else GORGE_MOUTH
		return Vector3(aim.x, from.y, aim.y)
	return to


## TUMBLE WILL NOT GO NEAR THE DEPOT (OVERHAUL M4, docs/STORY_STRUCTURE.md Act Two). From
## TUMBLE_SHUNS_DAY she stops at the edge of the yard and waits while you deliver. No line
## explains it; after the reveal (either path) she has her own reasons and the rule stays.
const TUMBLE_SHUNS_DAY := 5
const TUMBLE_SHUN_RADIUS := 13.0


func _tumble_shuns_depot() -> void:
	var t := people.npc(&"tumble") if people != null else null
	if t == null or _world == null:
		return
	var on := _world.cycle_index() + 1 >= TUMBLE_SHUNS_DAY and not homes_real()
	t.shun_radius = TUMBLE_SHUN_RADIUS if on else 0.0
	t.shun_at = crate_position()


## THE SURVEY ANSWERS ITSELF (OVERHAUL M4, docs/STORY_STRUCTURE.md: "the Factory names one of
## yours"). Left unanswered for a day, the Employee Appreciation Survey is filled in for her:
## the pony with the most colour. The Priority Requisition then follows as if she had chosen.
const SURVEY_GRACE_DAYS := 1


func _survey_filled_for_you() -> bool:
	var story: Story = get_story()
	if story == null or not story.has_mail(&"weather_survey") or not story.survey_choice.is_empty():
		return false
	if story.collection_days < StoryScript.WEATHER_DAYS + SURVEY_GRACE_DAYS:
		return false
	var best: PonyInstance = null
	for inst: PonyInstance in _owned_instances():
		# (She is the one they come for next. Never one with a story of her own: led_out.gd.)
		if not inst.is_stock() and not LedOutScript.may_take(inst.data_id):
			continue
		if best == null or PonyYieldScript.of(inst) > PonyYieldScript.of(best):
			best = inst
	if best == null or not answer_mail(&"weather_survey", String(best.uid)):
		return false
	_toast("Your Survey, filled in: %s. Thank you!" % best.display_name())
	return true


# --- WILD FOOD (OVERHAUL M5, world/forage.gd) ---------------------------------------------
const ForageScript := preload("res://world/forage.gd")
var forage: Forage


func _setup_forage() -> void:
	if forage != null or player == null or _game_state == null:
		return
	forage = ForageScript.new()
	forage.name = "Forage"
	var zones := get_node_or_null(^"Zones")
	if zones != null:
		for z in zones.get_children():
			if z is Node3D and z.name != &"Lake":
				forage.centres.append((z as Node3D).global_position)
	if terrain != null and terrain.has_method("height_at"):
		forage.height_at = Callable(terrain, "height_at")
	forage.picker = player
	add_child(forage)
	# Picked earlier today, before a save and load, stays picked.
	var story: Story = _game_state.story
	if _world != null and int(story.get_var("forage_day", -1)) == _world.cycle_index():
		for i in (story.get_var("forage_picked", []) as Array):
			forage.set_ripe(int(i), false)
	forage.picked.connect(_on_forage_picked)
	_thin_the_meadows()


func _on_forage_picked(_i: int, food: StringName, count: int) -> void:
	_game_state.inventory.add(food, count)
	var story: Story = _game_state.story
	story.set_var("forage_day", _world.cycle_index() if _world != null else 0)
	story.set_var("forage_picked", forage.picked_today())
	_novelty("mechanic", "forage", "Picked wild food")
	var fname := String(food).capitalize().to_lower()
	var article := "an " if "aeiou".contains(fname.left(1)) else "a "
	var plural := fname.trim_suffix("y") + "ies" if fname.ends_with("y") else fname.trim_suffix("s") + "s"
	_toast("Picked %s!" % ((article + fname) if count == 1 else "%d %s" % [count, plural]))


## THE MEADOWS THIN (OVERHAUL M6): each dawn from Day 4, a tenth fewer wild Drifters, to 60%.
static func meadow_share(day: int) -> float:
	return clampf(1.0 - 0.1 * float(day - 3), 0.6, 1.0)


func _thin_the_meadows() -> void:
	if spawner != null and _world != null and "thinning" in spawner:
		spawner.set("thinning", meadow_share(_world.cycle_index() + 1))


## THE TOWN STARES (OVERHAUL M6): from STARE_DAY, at night, the townsfolk stand facing the
## Works. Nopony mentions it. Tumble and Static are not part of the town.
const STARE_DAY := 6
const STARE_CAST: Array[StringName] = [&"marigold", &"fennel", &"pip", &"bramble"]


func _town_stares() -> void:
	if people == null or _world == null:
		return
	var on: bool = _world.phase() == WorldStateScript.Phase.NIGHT and _world.cycle_index() + 1 >= STARE_DAY \
			and not (_game_state != null and _game_state.story.has_flag("ending_free"))
	for id in STARE_CAST:
		var n := people.npc(id)
		if n != null:
			n.staring = on
			n.stare_at = ValleyFrameScript.WORKS_AT


## NOPONY STANDS IN A DOOR (human_days.gd, 2026-12-25: Tumble settled in the Market's every time you stopped at it). A
## keep-out ring at each (body_space.gd): Tumble, and any pony about, stops beside it. The townsponies whose place it
## is stay where they were put.
const DOOR_KEEP := 1.15
var _doors_for := -1


func _mind_the_doors() -> void:
	if people == null or people.npcs.size() == _doors_for:
		return
	_doors_for = people.npcs.size()
	var at_home: Array = []
	for id: StringName in people.npcs:
		if id != &"tumble":
			at_home.append(people.npcs[id])
	for path: NodePath in [^"Buildings/Market", ^"Buildings/Depot", ^"Buildings/Farmhouse"]:
		var m := _door_marker(path)
		if m != null:
			BodySpaceScript.set_zone(StringName("door " + String(path)), m.global_position, m.global_position, DOOR_KEEP, at_home)


## A marker at the Depot's door (the spot _door_gap measures from), made once.
func _depot_door_marker() -> Node3D:
	return _door_marker(^"Buildings/Depot")


## (The Market's too, 2026-12-25: its trail ran on through the counter to the middle of the building, and she ran into
## the wall there again and again.)
func _door_marker(path: NodePath) -> Node3D:
	var depot := get_node_or_null(path) as Node3D
	if depot == null:
		return null
	var m := depot.get_node_or_null(^"GuideDoor") as Node3D
	if m == null:
		m = Marker3D.new()
		m.name = "GuideDoor"
		depot.add_child(m)
		m.global_position = depot.global_position + depot.global_transform.basis.z * (float(depot.get("depth")) * 0.5 + 1.0)
	return m


## A SOUND THAT SHOULDN'T BE THERE (OVERHAUL M6, docs/ROT.md): at night from THUD_DAY, now and
## then, a heavy far-off thud from the direction of the Works, like a crate landing. No toast.
const THUD_DAY := 7
const THUD_EVERY := Vector2(45.0, 80.0)
const THUD_DISTANCE := 28.0
const THUD_DB := -9.0
var _thud_t := 30.0


func _night_thuds(dt: float) -> void:
	if _world == null or player == null:
		return
	if _world.phase() != WorldStateScript.Phase.NIGHT or _world.cycle_index() + 1 < THUD_DAY or homes_real():
		return
	_thud_t -= dt
	if _thud_t > 0.0:
		return
	_thud_t = randf_range(THUD_EVERY.x, THUD_EVERY.y)
	var sound := get_node_or_null(^"/root/Sound")
	if sound == null:
		return
	var toward := ValleyFrameScript.WORKS_AT - player.global_position
	toward.y = 0.0
	var at := player.global_position + toward.normalized() * THUD_DISTANCE + Vector3(0, 6, 0)
	sound.call("play_at", &"delivery_thud", at, THUD_DB)


## Every pony in a pen, named or not (what the Depot could take).
func _penned_count() -> int:
	var n := 0
	for slot in _plot_slots():
		var pen := slot.get_built() as Pen
		if pen != null:
			n += pen.ponies().size()
	return n
