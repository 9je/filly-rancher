class_name Spawner
extends Node3D
## Fills the ranch's ZoneMarkers with wild ponies: for each marker, build a
## rarity-weighted SpawnTable from the registry entries zoned for that marker, draw
## `spawn_count` of them, and stand each one on the actual ground inside the
## marker's disc.
##
## THE GROUND IS FOUND BY RAYCAST, not assumed. game/world/terrain.gd is a rolling
## heightfield and the zone markers sit out past its flat apron on purpose, so
## `y = marker.y` would bury half a herd and float the other half. Each candidate
## point is probed with a downward ray and the pony is placed on what it hits. The
## ray also does a second job: a point that lands on a PROP is rejected and re-rolled,
## which is what stops a pony from spawning inside a tree trunk.
##
## RAYCASTS NEED A PHYSICS FRAME FIRST. The terrain's trimesh collider and the
## props' colliders are created in their own _ready(), and the physics server has
## not stepped since -- a space-state query made in the same frame sees an empty
## world and every ray misses. populate() must therefore be called AFTER at least
## one physics frame has elapsed; ranch.gd awaits two before calling it. Calling it
## too early does not fail silently: every ray misses, every placement falls back,
## and the fallback count is reported and asserted on.
##
## DETERMINISM. The draw is seeded, and the registry's entries are sorted BY THEIR
## id AS A STRING before the table is built. Both halves matter. PonyRegistry walks
## a directory, so its dictionary order is the filesystem's, not a guarantee; and
## StringName's `<` compares interned POINTERS rather than text, so sorting on the
## raw ids gives an order that is stable within one process and different between
## processes. That exact bug already shipped once in this project (game/scenes/test/
## wild_ponies.gd documents it) -- the String() casts below are the fix and must not
## be "simplified" away.
##
## COLLISION LAYERS ARE ASSIGNED HERE, per instance, rather than in pony.tscn. Not a
## style choice: the ranch is where the world's layer policy lives (see
## game/world/collision_layers.gd), and pony.tscn is shared with wild_ponies.tscn,
## which is a Phase 0-style test scene built entirely on the default layer 1. Setting
## the layers on the instance keeps that gate working untouched while the real world
## gets real layers.

## Emitted once for every wild pony this spawner puts on the map, from populate() AND from
## refresh(), after setup() has run so `pony.get_data()` already answers. THE ONE PLACE a
## caller can subscribe to "a new pony exists" without having to remember that ponies now
## arrive twice: at boot, and every time the sky turns over. ranch.gd wires each arrival's
## `noticed_player` off this, and a wiring done at the populate() call site only would have
## left every pony who walked in at dusk unable to enter the compendium.
signal pony_spawned(pony: CharacterBody3D)

const LayersScript := preload("res://world/collision_layers.gd")
const PonyScene := preload("res://actors/pony/pony.tscn")
const PonyRegistryScript := preload("res://systems/pony_registry.gd")
const SpawnTableScript := preload("res://systems/spawn_table.gd")
const ZoneMarkerScript := preload("res://world/zone_marker.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const StockPaletteScript := preload("res://systems/stock_palette.gd")
const PonyGeneratorScript := preload("res://systems/pony_generator.gd")
const DonorTableScript := preload("res://systems/donor_table.gd")
const RegionRegistryScript := preload("res://systems/region_registry.gd")
## Playtest tuning (F9): the Drifter return wait (STOCK_RESPAWN_SECONDS is the default).
const TuningScript := preload("res://systems/tuning.gd")

## Real seconds a marker waits before standing a replacement for a stock pony who was
## caught, delivered or otherwise left. Long enough that emptying a field feels like an
## achievement for the length of a walk back to the pens, short enough that the field is
## full again by the next visit. THE WILD MUST NEVER RUN DRY: this timer is the whole of
## the spec's repeatability promise. 90 s, not 45 (owner playtest 2026-10-25, "you can
## collect all the spots before you get upgrades"): at 45 the pasture by the yard refilled
## faster than she could carry ponies away (game/test/test_pacing_tuning.gd).
const STOCK_RESPAWN_SECONDS := 300.0  # CORE_LOOP: Drifters are few (1-2 a zone) and slow to return

## The most pony bodies this spawner will ever have standing at once, named and stock
## together. A ceiling rather than a target: it is what stops a future retune of
## stock_count from quietly tripling the frame cost, and ranch.gd's report fails on a world
## that exceeds it.
const WORLD_PONY_BUDGET := 60

## False holds the wild at the herd it has: the performance check counts the ponies it
## measures, and a refill wandering in mid-run measured 90 where it set up 60.
var restock := true

## How far above and below a candidate point the ground ray is cast. Generous
## against terrain.gd's ~+/-2.4 m of relief, and cheap.
const RAY_UP := 40.0
const RAY_DOWN := 60.0

## The most room anypony's game asks of a spot; a smaller game asks for its own size (Registry.size_of).
const GAME_ROOM := 6.8
## HOW FAR APART PONIES WITH GAMES STAND (owner 2026-12-24: "spawned ponies piling up on each other ... not have
## 2 ponies in that activation range"): twice the range a game begins at and a bit, asked for less only when a
## marker's ground has no such place left. The canon ponies' spots count too.
const APART: Array[float] = [16.0, 14.0, 12.0, 10.0, 8.0]
const APART_ATTEMPTS := 60
## A FULL REGION GIVES UP EVERYTHING ELSE BEFORE IT GIVES UP THIS (2026-12-25: with no place 8 m off left, she was put
## down anywhere 1.4 m off, and Cloudchaser stood on Octavia's spot, the very pair he had named). First a middle for
## her game a short walk away, then level ground; and of what is left the place farthest from anypony.
const CLOSE_APART := 8.0
const ROOMLESS_ATTEMPTS := 60
const ANYHOW_ATTEMPTS := 80
## From a pony whose scene plays as you walk up to her, always: her range (CanonSpots.TRIGGER_RADIUS) and a game's.
const SCENE_APART := 13.0
const CharGamesRegistry := preload("res://char_games/registry.gd")
const OpenGroundScript := preload("res://world/open_ground.gd")

## Minimum ground distance between two freshly-spawned ponies, in metres. Two 0.42 m
## capsules need 0.84 m not to interpenetrate; 1.4 m leaves them visibly separate on
## frame one rather than shoving each other apart.
const MIN_SEPARATION := 1.4

@export_group("Spawning")
## Directory of PonyData .tres records.
##
## READ EXACTLY ONCE, at the first _spawnable_entries() (which is populate()'s first act),
## and cached in `_entries` for every later refresh(). Re-pointing it after that would be a
## lie: the cache is not rebuilt, so the spawner would go on drawing out of the old
## directory while its inspector said otherwise. The setter therefore REFUSES the new value
## and says so, rather than accepting an assignment that does nothing.
@export_dir var pony_dir := "res://data/ponies":
	set(value):
		if _entries_loaded and value != pony_dir:
			push_error(("Spawner: pony_dir cannot be changed to '%s' after the roster has " +
				"been read (it is cached at the first populate()); the spawner is still " +
				"drawing from '%s'.") % [value, pony_dir])
			return
		pony_dir = value

## Fixed so the ranch is the same ranch every launch: same ponies, same spots, same
## wander targets. A collection game whose roster reshuffles every time you open it
## has no map to learn.
##
## AND SINCE THE SEED IS FIXED, WHICH HERD IT DRAWS IS A CONTENT DECISION, NOT A
## COIN TOSS, so it is searched for rather than left to whatever the first plausible
## number happened to produce. Three seeds have been retired that way. 20260827 drew 3
## Rainbow Dashes and 5 Fluttershies and NO Twilight, every launch, forever, back when
## the whole roster was three ponies. 20260839 replaced it; then slice 2 took the roster
## to 43 characters, and that number drew only 8 distinct ponies with Nurse Redheart
## standing in the field three times over. 20260874 replaced THAT, and drew ten distinct
## characters out of a 43-strong ranch pool. Slice 3 then re-zoned 30 of those 43 into
## four regions, which left 20260874 drawing from a 13-pony ranch pool it was never
## searched against. None of those draws was wrong. SpawnTable splits each tier's weight
## among that tier's members, so a repeat is an ordinary outcome. It is just an outcome
## nobody should be stuck with permanently.
##
## 20721716 DRAWS TWENTY-TWO DISTINCT CHARACTERS INTO TWENTY-TWO SLOTS at the hour the
## world boots into, which is the ceiling: nobody is standing in the field twice. That was
## true of the nine ZoneMarkers ranch.tscn held before Phase 3 slice 1 Task 2 (five on the
## homestead at spawn_count 2, one in each region at 3, no stock crowd yet).
##
##   ranch (10)       Lotus, Rarity, Sweetie Belle, Twilight Sparkle, Fluttershy,
##                    Derpy Hooves, Starlight Glimmer, Pinkie Pie, Nurse Redheart,
##                    Scootaloo
##   orchard (3)      Carrot Top, Berry Punch, Caramel
##   everfree (3)     Doctor Whooves, Pokey Pierce, Kerfuffle
##   lake (3)         Milky Way, Flitter, Minuette
##   nightmeadow (3)  Mane Allgood, Limestone Pie, Marble Pie
##
## TASK 2 CUT EVERY MARKER'S spawn_count TO 1 AND GAVE EACH ONE A STOCK BUDGET ON TOP: the
## pacing rule is a named pony is at most one in five of a wild draw in the homestead and
## rarer beyond it, and twenty two named slots on a nine marker map could not hold that
## ratio next to a crowd. The same nine markers now draw nine named slots, and 20721716
## was RE-MEASURED against that smaller draw rather than re-picked: it still rolls a clear
## dawn for cycle 0 (that condition is about the sky, not the marker count, so retuning
## spawn_count could not have moved it) and it still draws nine DISTINCT characters into
## the nine slots, which was the whole property being asked of it.
##
##   ranch        Lotus, Rarity, Sweetie Belle, Twilight Sparkle, Fluttershy
##   orchard      Berry Punch
##   everfree     Pokey Pierce
##   lake         Milky Way
##   nightmeadow  Mane Allgood
##
## "AT THE HOUR THE WORLD BOOTS INTO" IS NEW, AND IT IS WHY THIS SEED REPLACED 20295486.
## Slice 5 gave PonyData `phases` and `weathers`, so populate() no longer draws from a
## zone's whole roster: it draws from the characters available at the phase and weather it
## is handed. That is a smaller pool at every hour (the everfree edge and the night meadow
## are down to three each at DAWN under a clear sky), and 20295486 was searched against
## pools that no longer exist. The search below therefore had a second condition on it:
## the seed must also ROLL A CLEAR DAWN for cycle 0 (WorldState.weather_for(seed, 0,
## DAWN) == CLEAR), so the sky the player actually boots into is the sky the herd was
## drawn for. 20295486 rolls rain at that hour and always did; nothing noticed while the
## draw ignored weather.
##
## NO LEGENDARY IS DRAWN AT DAWN, and no seed can change that: all three legendaries keep
## other hours now (Sunset Shimmer at dusk, Trixie and Shining Armor at night), so at DAWN
## the tier is empty everywhere on the map. The old seed's "all four tiers in one draw"
## property has become impossible rather than unlucky, and losing it is the point of the
## feature: the rarest characters are things you go out at the right hour to find, not
## things standing in the first field you walk into. The nine slot draw is 5 COMMON,
## 2 UNCOMMON and 2 RARE, and the legendaries arrive through refresh() when the sky comes
## round. The stock crowd never touches this tier count either way: her personality and
## her colours are drawn off their own RNG, in _fill_stock(), not off this one.
##
## FOUND BY SEARCH, not by taste. A throwaway script replayed SpawnTable's own draw
## against every seed from 20260600 upward with the real roster, the real zones, the real
## conditions at DAWN and CLEAR, and the markers read out of ranch.tscn in scene order,
## scoring each seed by how many distinct characters its 22 draws contain. 461,117 seeds
## were tried. Exactly one before 20721716 reaches 22 at all (20357460), and that one
## rolls rain at dawn, so it fails the second condition. Re-pick the same way if the
## roster, the zoning or the conditions change, because the draw depends on all three.
##
## NINE SLOTS CANNOT SHOW 43 CHARACTERS, and no seed will change that either. What changed
## in slice 5 is that they no longer have to: refresh() below sends the ponies whose hour
## has passed off the map and draws whoever the new hour belongs to, so the rest of the
## roster arrives over a session rather than waiting for the save to be deleted. And nine
## slots was never meant to be the whole of what is standing in the field: Task 2's stock
## crowd is the other forty, so a named pony now takes minutes to find rather than being
## the first thing the boot draw puts in front of the player.
##
## KEEP THIS IN STEP WITH GameState.DEFAULT_WORLD_SEED. A save carries the seed its world
## was generated from, and a run with no save takes this one into the state; the two are
## asserted equal in game/test/test_spawner_seed.gd.
@export var spawn_seed := 20721716

## Node whose ZoneMarker children this spawner fills. Defaults to a sibling `Zones`.
@export var zones_path := NodePath("../Zones")

## Every PonyData the registry loaded, spawnable or not -- the roster as authored.
## Used to tell a mis-typed zone_id apart from an assetless checkout.
var _roster: Array = []

var _spawned: Array[CharacterBody3D] = []
var _fallback_placements := 0
var _empty_zones: Array[StringName] = []
var _unspawnable: Array[StringName] = []

## Which ZoneMarker each live pony was drawn for, keyed by her instance id. refresh()
## needs it to answer "how many of this marker's ponies are still staying", and there is
## nowhere else to keep it: a Pony knows her PonyData and her home POINT, not the marker
## the point came out of. Pruned in step with _spawned, in get_spawned().
var _marker_by_pony: Dictionary = {}

## Slot numbers are handed out once and never reused, across populate() AND every later
## refresh(). They feed the per pony wander RNG and the ground placement RNG (see
## _spawn_one and _ground_point), so reusing them would stand every replacement on the
## exact spot the pony she replaced was drawn onto, refresh after refresh.
var _next_slot := 0

## The registry, read once. _spawnable_entries() walks a directory and loads forty three
## resources; populate() does that at boot and refresh() would do it again on every phase
## and every weather change for the rest of the session. Cached here rather than inside
## PonyRegistry because the sort and the assetless filter are this node's own, and
## because _roster and _unspawnable are reported and must not re-accumulate.
var _entries: Array[PonyData] = []
var _entries_loaded := false

## THE SKY THE HERD WAS LAST DRAWN FOR: the (phase, weather) pair the last populate() or
## refresh() was handed, as WorldState enum ints. refresh() compares each candidate against
## it to tell a character whose hours have JUST OPENED apart from one who was already
## available at the previous hour and simply lost the draw. That distinction is the whole of
## the priority fill below: without it a freed slot went back into the rarity weighted draw,
## and a night only character could stand three cycles' worth of nights behind an
## unconditional common who was already eligible.
##
## NOT PERSISTED, on purpose. populate() sets the pair at boot, so a fresh run is honest
## from its first refresh. After a mid session load the remembered pair is the PRE LOAD
## hour, which is acceptable while there is no in game Load page (the only load a session
## does happens before the ranch builds its herd). The worst that mismatch can do is spend
## ONE refresh treating a newcomer as an old face, and the next hour puts it right.
var _last_phase: int = WorldStateScript.Phase.DAWN
var _last_weather: int = WorldStateScript.Weather.CLEAR

## Seconds a marker has been short of its stock budget, keyed by marker instance id. Reset
## the moment a replacement is stood.
var _stock_wait: Dictionary = {}

var _regions: RegionRegistry = null

## The registry hidden records resolve through, kept like _entries.
var _stock_registry: PonyRegistry = null


## Draw and place every zone's ponies. Returns how many actually reached the tree.
##
## Call after at least one physics frame -- see the class comment.
##
## `phase` and `weather` are WorldState enum ints and are the sky the world boots into: a
## character whose PonyData.available() says no for that pair is not in the pool at all,
## so the herd the player walks out into already keeps the hours it is meant to keep.
## They default to DAWN and CLEAR, which is what a fresh clock reads at elapsed zero, so
## every existing caller keeps exactly the draw it had.
func populate(phase: int = WorldStateScript.Phase.DAWN,
		weather: int = WorldStateScript.Weather.CLEAR) -> int:
	# The same body as populate_paced(), with no pace: it never awaits, so it runs to the end
	# inside this call. call() by name because the parser insists a function that CAN await
	# is always awaited, and every existing caller of populate() is synchronous.
	return int(call(&"populate_paced", phase, weather, Callable()))


## populate(), handing a frame back after each pony: `await pace.call(done, total)` (the
## ranch's boot behind the loading screen, docs/playtest_fixes/loading.md). The draw, the
## seeds and the order are populate()'s exactly; an invalid pace is populate() exactly.
func populate_paced(phase: int, weather: int, pace: Callable) -> int:
	# Before the early return below, so a spawner with no markers still remembers the hour
	# it was booted into rather than claiming DAWN forever.
	_last_phase = phase
	_last_weather = weather
	var slot := 0
	for pick: Array in draw_herd(phase, weather):
		var pony := _spawn_one(pick[0], pick[1], slot)
		if pony != null:
			_spawned.append(pony)
			_marker_by_pony[pony.get_instance_id()] = pick[1]
		slot += 1
		if pace.is_valid():
			await pace.call(_spawned.size(), WORLD_PONY_BUDGET)
	slot = int(await _fill_stock_paced(slot, pace)) if pace.is_valid() else _fill_stock(slot)
	_next_slot = slot
	return _spawned.size()


## WHO STANDS WHERE AT THIS HOUR, as [PonyData, ZoneMarker] in slot order; nobody is built. The
## same answer every time until somebody is, so the boot asks early and has their models read on
## worker threads while the valley goes up (lag 1A: 2 s of every start).
func draw_herd(phase: int, weather: int) -> Array[Array]:
	var picks: Array[Array] = []
	var markers := _from_home_out()
	var visiting := 0
	if markers.is_empty():
		push_error("Spawner: no ZoneMarker found under '%s' -- nothing to populate" % zones_path)
		return picks

	_answers.clear()
	var entries := _spawnable_entries()

	var rng := RandomNumberGenerator.new()
	rng.seed = spawn_seed

	var taken := _owned()
	for marker: ZoneMarker in markers:
		var pool := _pool_for(marker, entries, phase, weather)

		# TWO DIFFERENT FAILURES, KEPT APART ON PURPOSE. "This zone_id matches no
		# pony in the roster at all" is a content bug -- a typo'd zone name -- and
		# ranch.gd fails the gate on it. "The roster has ponies for this zone but
		# none of their models exist on this machine" is the ordinary assetless
		# checkout (CI, a fresh clone), and must NOT fail. Collapsing them made the
		# assetless run go red for the wrong reason.
		if _zoned_in_roster(marker.zone_id) == 0 and not marker.zone_id in _empty_zones:
			_empty_zones.append(marker.zone_id)

		# Struck out of what earlier markers drew; but a marker whose every candidate stands
		# elsewhere still fills from the old pool (owned ones out), never stands empty: the
		# ranch's gate counts every slot ("every pony spawned"), and an old save that owns
		# much of the roster leaves some zones nobody else.
		var fresh := _without(pool, taken)
		# Never a second of anybody: every pony is a character now (no Drifters to fill in).
		pool = fresh if not fresh.is_empty() or not DRIFTERS else _without(pool, _owned())
		var drawn_here := {}

		# NOBODY TWICE ACROSS MARKERS (P8 suite: two wild Sweetie Belles at boot). Each marker
		# drew from its own pool with nobody struck out of the next marker's, so a named pony
		# zoned in two places could be drawn in both. What a marker draws is struck out of every
		# LATER marker's pool (within one marker the table behaves as it always has).
		var table := SpawnTableScript.new(pool, rng) if not pool.is_empty() else null
		var missing := marker.spawn_count
		for i in range(marker.spawn_count if table != null else 0):
			var data: PonyData = table.draw()
			# NOBODY TWICE IN ONE MARKER EITHER (playtest 2026-12-07 item 20: three wild
			# Rainbow Dashes at once in the friend's log, two Red Hearts in a VM boot). The
			# table draws with replacement, so a named pony already drawn here is drawn
			# again from the pool without her; a marker left with nobody new leaves the
			# slot to the stock fill.
			if data != null and drawn_here.has(data.id):
				var rest := _without(pool, drawn_here)
				data = SpawnTableScript.new(rest, rng).draw() if not rest.is_empty() else null
				if data == null or drawn_here.has(data.id):
					continue
			if data != null and not StockPaletteScript.is_stock_id(data.id):
				drawn_here[data.id] = true
			if data == null:
				push_error("Spawner: SpawnTable.draw() returned null for zone '%s' slot %d"
					% [marker.zone_id, i])
				continue
			picks.append([data, marker])
			missing -= 1
		taken.merge(drawn_here)
		for i in missing:
			var guest := _visitor(marker, entries, phase, weather, taken, visiting, rng)
			if guest == null:
				break
			visiting += 1
			taken[guest.id] = true
			picks.append([guest, marker])
	return picks


## THE SKY CHANGED, so the herd changes with it. Every wild pony whose conditions no
## longer hold is told to leave() (she walks off and frees herself out of sight, see
## Pony.leave(); nothing owned is reachable from here, and nothing dies), and every marker
## left short is topped back up out of the pool that matches the new hour. Returns
## `{"left": n, "arrived": n, "unfilled": n, "made_room": n}`, the first two of which are
## what the caller puts on screen.
##
## WHOEVER THE HOUR HAS JUST OPENED FOR GOES FIRST, ahead of the weighted draw. A freed slot
## used to go straight back into SpawnTable, where a night only legendary competed on rarity
## weight against every unconditional common in the zone who was standing there a minute ago
## and is eligible again now; a measurement on this branch had a night only character take
## three extra cycles to appear that way. So each marker's free slots are offered first to
## its NEWCOMERS: the characters whose conditions hold now, did NOT hold at the pair this
## spawner last drew for (`_last_phase`, `_last_weather`), and who are standing nowhere on
## the map. Which newcomer takes which slot is still the seeded per refresh RNG's to say, so
## the draw is as deterministic as it ever was; what has changed is who is in the running.
## Only once the newcomers run out do the remaining slots go to the ordinary weighted draw.
##
## AND IF A MARKER IS FULL, ONE RESIDENT MAKES ROOM. A newcomer with nowhere to stand would
## otherwise wait for a departure that a full marker of unconditional residents will never
## produce, because the night only pool is exactly the pool with nobody to displace. So a
## marker with no free slot and nobody already on their way out sends ONE staying resident
## home (Pony.leave(), the same walk off any other departure makes; nothing dies, nothing
## owned is reachable from here) and gives the freed slot to the newcomer in the same
## refresh. The resident chosen is always an UNCONDITIONAL one (empty `phases` AND empty
## `weathers`), because she is the one character who can come back at any hour, so nothing
## is lost by sending her home. At most one eviction per marker per refresh, counted in
## "made_room"; she is counted in "left" as well, because from the player's side she
## wandered off like anybody else.
##
## DETERMINISTIC PER HOUR, NOT PER CALL. The draw RNG is seeded from the world seed, the
## cycle index and the phase, so the same save at the same hour of the same day draws the
## same replacements however often it is reloaded. `cycle * 4 + phase` is the phase
## counted from the start of play, which is the exact granularity weather is rolled at
## (game/systems/world_state.gd), so a phase and its weather always arrive together and
## the pair of them is one number.
##
## A LEAVING PONY DOES NOT COUNT toward her marker's tally, so her replacement is drawn in
## the same breath and the two of them are briefly both on the map. That overlap is what
## "one wanders off as another arrives" is supposed to look like.
##
## NOBODY STANDS IN THE FIELD TWICE, AND THE RULE IS MAP-WIDE RATHER THAN PER MARKER. The
## characters already standing anywhere on the map and staying are struck out of every
## marker's pool before it is drawn from, and each arrival is struck out for the rest of
## the call. Without it a refresh could put a second Caramel in the orchard next to the
## first one, which is the exact outcome the world seed was searched to avoid at boot; it
## would be odd to buy that property for the boot draw and then throw it away four minutes
## later. THE DRAW IS NOT ALLOWED TO CHEAT ITS WAY OUT: a marker whose pool empties leaves
## the slot EMPTY for that hour and counts it in the returned `unfilled`, rather than
## drawing a duplicate or raising an error. An unfilled slot is a legitimate reading of a
## quiet hour; on the shipped map it never happens, and
## game/test/test_roster_data.gd's "every zone can fill its markers" test is what keeps
## that true as the roster changes.
##
## IDEMPOTENT for a given (phase, weather, cycle): the second call finds every marker full
## of ponies who are all still available, and draws nothing. The priority fill does not
## break that and cannot: the remembered pair is set to (phase, weather) at the end of every
## refresh, so on the second call every candidate that is available now was available then
## too, the newcomer list is empty everywhere, and with it the eviction.
##
## AT (cycle 0, DAWN) THE REFRESH SEED IS THE PLAIN WORLD SEED, because `0 * 4 + 0` is
## zero, so the first refresh of a brand new save replays populate()'s own RNG stream. It
## does not replay populate()'s draw: the pools differ (the map is already full, so most
## markers ask for nothing) and the exclusion above is in force. Worth knowing when reading
## a trace of a first session, and not worth perturbing the seed to avoid.
##
## STOCK KEEPS NO HOURS. The hidden stock records carry empty `phases` and `weathers`, so
## `available()` answers true at every hour for every one of them; this function iterates
## get_spawned() and checks that same condition without caring whether a pony is stock or
## named, so a stock pony is never told to leave by a change of sky and is never touched
## here at all. Her field refills on its own timer instead; see tick_stock().
## ONE ARRIVAL AT A TIME (playtest 2026-12-20 P1: "it always stopped pretty hard" at every
## day/night switch). refresh() used to build every newcomer in the one frame the phase
## turned: five to seven ponies at 110-160 ms each (load, instance, rig), a 0.8-2 s freeze on
## a fast PC. With this on (the live game turns it on; tests keep the old all-at-once draw),
## refresh() draws exactly as before but queues the newcomers; their models load on a worker
## thread and they walk on one every ARRIVAL_GAP seconds from tick_stock(). A queued arrival
## already counts as standing at her marker and as present, so a second refresh cannot draw
## her twice or overfill the marker.
var stagger_arrivals := false
const ARRIVAL_GAP := 0.3
## Of a tick, for finding the next newcomer a place.
const GROUND_MS := 1.0
var _arrivals: Array[Dictionary] = []
var _arrival_wait := 0.0


## Her model is read when her turn comes (_tick_arrivals), not here: five to seven models read
## at once reached the graphics card in one frame, 55 MB of it (lag 1A, 2026-12-22).
func _queue_arrival(data: PonyData, marker: ZoneMarker, slot: int) -> void:
	_arrivals.append({"data": data, "marker": marker, "slot": slot})


func pending_arrivals() -> int:
	return _arrivals.size()


func _tick_arrivals(delta: float) -> void:
	if _arrivals.is_empty():
		return
	_arrival_wait -= delta
	if _arrival_wait > 0.0:
		return
	var q: Dictionary = _arrivals[0]
	var data: PonyData = q["data"]
	var marker: ZoneMarker = q["marker"]
	if not is_instance_valid(marker):
		PonyVisuals.cancel_order(data)
		_arrivals.pop_front()
		return
	# Her model is read and her body put together on workers (PonyVisuals.order); only her
	# standing there is this frame's.
	if not q.has("ordered"):
		q["ordered"] = true
		PonyVisuals.order(data)
		return
	# Where she comes in is looked for meanwhile, a little a tick.
	if not q.has("ground"):
		q["ground"] = _look_for_ground(marker, int(q["slot"]), _need_of(data))
	if not _looked(q["ground"], GROUND_MS):
		return
	if not PonyVisuals.ordered_ready(data):
		return
	_arrivals.pop_front()
	_arrival_wait = ARRIVAL_GAP
	var pony := _spawn_one(data, marker, int(q["slot"]), {}, q["ground"]["at"])
	if pony != null:
		_spawned.append(pony)
		_marker_by_pony[pony.get_instance_id()] = marker


func refresh(phase: int, weather: int, cycle: int, player_position: Vector3) -> Dictionary:
	var left := 0
	# (The ranch's word on each of them, asked once and not once for every field she is at home in.)
	_answers.clear()
	_kept_free = story_spots.call() if story_spots.is_valid() else []
	for pony in get_spawned():
		if pony.is_leaving():
			continue
		# A canon pony pinned to her scene's spot keeps no hours (actors/player/canon_scenes.gd).
		if pony.has_meta(&"pinned"):
			continue
		# A PONY MID-GAME FINISHES IT (playtest 2026-12-20 G7: "Trixie walked away in the
		# middle of her game when it turned to day... hard to get it again"). Her game or the
		# player winning her over holds her; she keeps her hours at the next change instead.
		if bool(pony.get(&"trust_engaged")) or bool(pony.get(&"scene_hold")):
			continue
		var data: PonyData = pony.get_data()
		# (Nor one who stands where a story is about to be: she goes home, the ground is free by the time you are there.)
		var in_the_way := _kept_free.any(func(at: Vector2) -> bool: return at.distance_to(Vector2(pony.global_position.x, pony.global_position.z)) < SCENE_APART + GAME_ROOM)
		# (Nor one whose area was shut when she came, with no room for her game in it: it is open now, and there is some near.)
		if data != null and data.available(phase, weather) and not in_the_way and not _cramped(pony, data):
			continue
		if pony.leave():
			left += 1

	var markers := _from_home_out()
	if markers.is_empty():
		_last_phase = phase
		_last_weather = weather
		return {"left": left, "arrived": 0, "unfilled": 0, "made_room": 0}

	var entries := _spawnable_entries()
	var rng := RandomNumberGenerator.new()
	rng.seed = spawn_seed + cycle * 4 + phase

	var staying := _staying_by_marker()
	var leaving := _leaving_by_marker()
	var taken := _standing_ids()
	var visiting := 0
	for pony in get_spawned():
		var there: ZoneMarker = _marker_by_pony.get(pony.get_instance_id())
		if not pony.is_leaving() and is_instance_valid(there) and there.zone_id == &"ranch" and pony.get_data() != null and _is_visitor(pony.get_data()):
			visiting += 1
	var arrived := 0
	var unfilled := 0
	var made_room := 0
	var slot := _next_slot
	for marker: ZoneMarker in markers:
		var pool := _pool_for(marker, entries, phase, weather)
		# Built once per marker and drained as it is drawn from, so a newcomer handed one
		# slot cannot be handed the next one as well.
		var newcomers := _newcomers(pool, taken)
		var wanted: int = marker.spawn_count - int(staying.get(marker.get_instance_id(), 0))

		if wanted <= 0:
			# THE ONE EVICTION. Only for a marker that is genuinely stuck: full, with nobody
			# already walking off it (a departure this same refresh is about to free a slot
			# on its own, and taking a second pony off the map for the same arrival would
			# empty the field), and with a newcomer who has nowhere else to go.
			if newcomers.is_empty() or int(leaving.get(marker.get_instance_id(), 0)) > 0:
				continue
			var resident := _evictable(marker, rng)
			if resident == null or not resident.leave():
				continue
			left += 1
			made_room += 1
			wanted = 1

		for i in range(wanted):
			var data: PonyData = null
			if not newcomers.is_empty():
				# One number off `rng` per pick, the same as a SpawnTable draw spends, so
				# which characters a slot is offered does not shift the rest of the stream.
				var pick := rng.randi_range(0, newcomers.size() - 1)
				data = newcomers[pick]
				newcomers.remove_at(pick)
			else:
				# Rebuilt per slot rather than once per marker, because the previous slot's
				# arrival is struck out of it. SpawnTable spends exactly one number from
				# `rng` per draw whatever it is handed, so the stream stays deterministic.
				var choices := _without(pool, taken)
				if choices.is_empty():
					data = _visitor(marker, entries, phase, weather, taken, visiting, rng)
					if data == null:
						unfilled += 1
						continue
					visiting += 1
				else:
					data = SpawnTableScript.new(choices, rng).draw()
				if data == null:
					push_error("Spawner: SpawnTable.draw() returned null for zone '%s' slot %d"
						% [marker.zone_id, i])
					continue
			taken[data.id] = true
			if stagger_arrivals:
				_queue_arrival(data, marker, slot)
				arrived += 1
			else:
				var pony := _spawn_one(data, marker, slot)
				if pony != null:
					_spawned.append(pony)
					_marker_by_pony[pony.get_instance_id()] = marker
					arrived += 1
			slot += 1

	_next_slot = slot
	_last_phase = phase
	_last_weather = weather
	# `player_position` is deliberately not read. Where a departing pony is discarded is her
	# own business: Pony.leave() measures the distance to the player she can actually see,
	# which is the same test her notice radius is stated against, and second-guessing it
	# from here would give two answers to one question. It is in the signature because the
	# caller has the position to hand and because a future "do not stand a replacement in
	# his face" rule belongs in this function and nowhere else.
	return {"left": left, "arrived": arrived, "unfilled": unfilled, "made_room": made_room}


## {id: true} for every pony standing on the map who is STAYING there. The set refresh()
## refuses to draw a second copy of.
## Named ponies the player already has -- in a pen, in the saddlebag, or out of a Paddock for
## the night -- as an Array of ids (the ranch sets it). None of them is ever drawn into the
## wild as well (PT3; playtest 2026-11-05: "2 sweetie belles sitting next to each other", and
## a Deliver list of one-of-a-kinds with two Scootaloos: an escaped pony stood unknown to this
## spawner, so it spawned her again).
var owned_ids: Callable
## Named ponies delivered to a home (the ranch sets it from the story's "delivered_ids"): gone
## from the save's roster, still nopony to meet a second of (G3).
var gone_ids: Callable
## Hands out a never-seen look for a new Drifter (GameState.uniqueness.next_look); unset in
## bare spawner tests, which fall back to the stream.
var unique_look: Callable


func _owned() -> Dictionary:
	var out := {}
	if owned_ids.is_valid():
		for id in owned_ids.call():
			if not StockPaletteScript.is_stock_id(StringName(id)):
				out[StringName(id)] = true
	out.merge(present_ids())
	return out


## ONE OF EACH, WHEREVER SHE IS (G3, owner playtest 2026-12-20: "same unique pony seen twice").
## Every named pony with a body anywhere in the tree (the wild, a canon spot, a pen, the
## follow line, a family yard, a cart: every Pony joins Pony.BODY_GROUP), and every named
## pony already delivered to a home (`gone_ids`, the ranch's), as a set of ids. None of them
## is ever stood up again by a draw or a guest.
func present_ids() -> Dictionary:
	var out := {}
	if is_inside_tree():
		for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
			if n.is_queued_for_deletion() or not n.has_method("get_data"):
				continue
			# Another spawner's herd is its own business (two side by side in the tests);
			# the game has one.
			if n.get_parent() is Spawner and n.get_parent() != self:
				continue
			var d: PonyData = n.call("get_data")
			if d != null and not StockPaletteScript.is_stock_id(d.id):
				out[d.id] = true
	for q: Dictionary in _arrivals:
		out[(q["data"] as PonyData).id] = true
	if gone_ids.is_valid():
		for id in gone_ids.call():
			if not StockPaletteScript.is_stock_id(StringName(id)):
				out[StringName(id)] = true
	return out


## WALKING OFF COUNTS (playtest 2026-11-05 item 39). A pony leaving the map can still be
## caught until she is gone, so a refresh that struck out only the ones staying could draw
## her again as the next hour's newcomer while she was still there, and two of her stood in
## the grass at once (a seeded ten-night run drew a second Bon Bon this way).
func _standing_ids() -> Dictionary:
	var ids := _owned()
	for q: Dictionary in _arrivals:
		ids[(q["data"] as PonyData).id] = true
	for pony in get_spawned():
		var data: PonyData = pony.get_data()
		if data != null:
			ids[data.id] = true
	return ids


## The characters in `pool`, already cut down to this marker's zone and to the hour being
## drawn for, whose hours have JUST OPENED: not available at the pair this spawner last
## drew for, and standing nowhere on the map. The list the priority fill offers slots to
## before anybody else. Empty whenever the sky has not actually changed, which is what makes
## a repeated refresh do nothing.
func _newcomers(pool: Array[PonyData], taken: Dictionary) -> Array[PonyData]:
	var out: Array[PonyData] = []
	for data: PonyData in pool:
		if taken.has(data.id):
			continue
		if data.available(_last_phase, _last_weather):
			continue
		out.append(data)
	return out


## The staying resident of `marker` to send home so a newcomer can have her slot, or null if
## this marker has nobody it would be honest to move.
##
## UNCONDITIONAL RESIDENTS ONLY: empty `phases` and empty `weathers`, so she is drawable at
## every hour in every weather and can walk back in on the next refresh that has room. A
## pony who keeps hours of her own might not get another chance this session, and the point
## of the whole feature is to show MORE of the roster, not to trade one rare sighting for
## another.
##
## Picked off `rng` rather than taking the first, so which of an interchangeable few goes
## home is the hour's own decision and is stable for a given save, cycle and phase.
## The field she was put in, or null.
func marker_of(pony: Node) -> ZoneMarker:
	return _marker_by_pony.get(pony.get_instance_id())


func _evictable(marker: ZoneMarker, rng: RandomNumberGenerator) -> CharacterBody3D:
	var candidates: Array[CharacterBody3D] = []
	for pony in get_spawned():
		if pony.is_leaving():
			continue
		var home: ZoneMarker = _marker_by_pony.get(pony.get_instance_id())
		if home != marker:
			continue
		var data: PonyData = pony.get_data()
		if data == null or not data.phases.is_empty() or not data.weathers.is_empty():
			continue
		# NEVER THE CROWD: the stock field keeps its own count on its own timer (refresh()'s
		# comment), and evicting a Drifter for a named newcomer emptied it at a change of sky
		# once more of the ranch's roster kept hours (P8, RareGate).
		if pony.has_method("is_stock") and pony.is_stock():
			continue
		candidates.append(pony)
	if candidates.is_empty():
		return null
	return candidates[rng.randi_range(0, candidates.size() - 1)]


## `pool` without the entries whose id is a key of `taken`.
func _without(pool: Array[PonyData], taken: Dictionary) -> Array[PonyData]:
	var result: Array[PonyData] = []
	for data: PonyData in pool:
		if not taken.has(data.id):
			result.append(data)
	return result


## The entries zoned for `marker` who can be drawn at this hour and in this weather.
func _pool_for(marker: ZoneMarker, entries: Array[PonyData], phase: int,
		weather: int) -> Array[PonyData]:
	var pool: Array[PonyData] = []
	for data: PonyData in entries:
		if not marker.zone_id in data.spawn_zones:
			continue
		if not data.available(phase, weather) or not _gated_in(data):
			continue
		pool.append(data)
	return pool


## WHO MAY BE DRAWN AT ALL BEYOND THE HOUR (P8; playtest 2026-11-08 items 6, 12; idea C1):
## the ranch's answer, if it gave one. It says no to a pony whose decoration is not built
## (PonyData.needs_decor) and to a new legendary on a day that already had one.
var gate: Callable


## NEAR HOME FIRST, AND COMPANY FROM OVER THE FENCE (owner 2026-12-26: "a bit boring with the spread out ponies"). On Day 1
## four ponies stood on ground you could walk to, two of them 165 m from your door: the five home fields share one short
## list, and the far ones had drawn it dry before the near ones were asked. Now the fields fill from `home` outward, those
## behind a shut fence last, and a field with nopony left of its own has everyday ponies over from the shut regions.
## (scenes/test/herd_map.gd prints who stands where.)
var home := Vector3.INF
## Can you walk into this zone yet? (the ranch's answer)
var open_zone: Callable
## So many at once: the regions keep the rest for when you get there.
const VISITORS := 5


func _is_open(zone: StringName) -> bool:
	return not open_zone.is_valid() or zone == &"ranch" or bool(open_zone.call(zone))


func _from_home_out() -> Array[ZoneMarker]:
	var all := get_markers()
	if home == Vector3.INF:
		return all
	var rank := {}
	for m in all:
		rank[m] = Vector2(m.global_position.x - home.x, m.global_position.z - home.z).length() + (0.0 if _is_open(m.zone_id) else 10000.0)
	all.sort_custom(func(a: ZoneMarker, b: ZoneMarker) -> bool: return rank[a] < rank[b])
	return all


func _is_visitor(data: PonyData) -> bool:
	return not data.spawn_zones.is_empty() and not data.spawn_zones.has(&"ranch")


## Somepony from a shut region for a home field, or null.
func _visitor(marker: ZoneMarker, entries: Array[PonyData], phase: int, weather: int, taken: Dictionary, out: int,
		rng: RandomNumberGenerator) -> PonyData:
	if marker.zone_id != &"ranch" or not open_zone.is_valid() or out >= VISITORS:
		return null
	var may: Array[PonyData] = []
	for data in entries:
		if data.rarity == PonyData.Rarity.COMMON and _is_visitor(data) and not taken.has(data.id) \
				and data.available(phase, weather) and _gated_in(data) \
				and data.spawn_zones.all(func(z: StringName) -> bool: return not _is_open(z)):
			may.append(data)
	return may[rng.randi_range(0, may.size() - 1)] if not may.is_empty() else null


func _gated_in(data: PonyData) -> bool:
	if not gate.is_valid():
		return true
	if not _answers.has(data):
		_answers[data] = bool(gate.call(data))
	return _answers[data]


## PonyData -> what the gate said, for the length of one refresh() or populate().
var _answers := {}


## {marker instance id: how many of its ponies are ALREADY on their way out}. The eviction
## fallback reads it: a marker with a departure in flight is about to have a free slot of its
## own, so it is not stuck and nobody there needs to be moved along.
func _leaving_by_marker() -> Dictionary:
	var counts := {}
	for pony in get_spawned():
		if not pony.is_leaving():
			continue
		var marker: ZoneMarker = _marker_by_pony.get(pony.get_instance_id())
		if marker == null or not is_instance_valid(marker):
			continue
		var key := marker.get_instance_id()
		counts[key] = int(counts.get(key, 0)) + 1
	return counts


## {marker instance id: how many of its ponies are alive and NOT on their way out}.
func _staying_by_marker() -> Dictionary:
	var counts := {}
	for q: Dictionary in _arrivals:
		var qm: ZoneMarker = q["marker"]
		if is_instance_valid(qm):
			counts[qm.get_instance_id()] = int(counts.get(qm.get_instance_id(), 0)) + 1
	for pony in get_spawned():
		if pony.is_leaving():
			continue
		var marker: ZoneMarker = _marker_by_pony.get(pony.get_instance_id())
		if marker == null or not is_instance_valid(marker):
			continue
		var key := marker.get_instance_id()
		counts[key] = int(counts.get(key, 0)) + 1
	return counts


## How many stock ponies belong at `marker`: its own `stock_count`, clamped into its
## region's authored band. A marker whose zone has no RegionData (the open homestead) uses
## its own number as it stands.
##
## THE UPPER BOUND IS RAISED TO THE LOWER ONE IF A DATA FILE HAS THEM THE WRONG WAY ROUND.
## clampi() with max below min returns the MAX, so an authoring slip of stock_min 4,
## stock_max 2 would quietly empty a region down to 2 while its own file asked for at least
## 4; taking maxi() of the pair means a bad band reads as "at least stock_min" rather than
## as a silently under-populated field. A region .tres is hand authored and this is the one
## place its two numbers are ever compared.
func stock_budget(marker: ZoneMarker) -> int:
	var full := _stock_budget_full(marker)
	if thinning >= 1.0 or full <= 0:
		return full
	# THE MEADOWS THIN (OVERHAUL M6, docs/ROT.md): fewer Drifters each dawn from Day 4,
	# never below THIN_FLOOR a zone, so there is always someone to catch.
	return maxi(mini(full, THIN_FLOOR), roundi(float(full) * thinning))


## Share of each zone's Drifters still about (1 = all). Set by the ranch at dawn.
var thinning := 1.0
const THIN_FLOOR := 1


## NO DRIFTERS IN THE FRIENDS BUILD (owner 2026-12-18: "Renaming them is not removing them.
## Take them out."). Every pony in the valley is a character with her own game.
const DRIFTERS := false


func _stock_budget_full(marker: ZoneMarker) -> int:
	if marker == null or not DRIFTERS:
		return 0
	if _regions == null:
		_regions = RegionRegistryScript.new()
		_regions.load_all()
	var region: RegionData = _regions.by_id(marker.zone_id)
	if region == null:
		return maxi(0, marker.stock_count)
	return clampi(marker.stock_count, region.stock_min,
		maxi(region.stock_min, region.stock_max))


func stock_standing() -> int:
	var n := 0
	for pony in get_spawned():
		if pony.is_stock() and not pony.is_leaving():
			n += 1
	return n


func named_standing() -> int:
	var n := 0
	for pony in get_spawned():
		if not pony.is_stock() and not pony.is_leaving():
			n += 1
	return n


## Stand one stock pony at `marker`. Her personality is one of the three hidden base
## records and her colours are a palette triple, both drawn off `rng`. The stream mixes in
## engine instance ids upstream (_fill_stock, tick_stock), so the crowd is stable within a
## boot but MAY reshuffle across boots; that is fine for anonymous stock, and the named
## draw is the one the world seed actually pins.
func _spawn_stock(marker: ZoneMarker, slot: int, rng: RandomNumberGenerator) -> CharacterBody3D:
	var id: StringName = StockPaletteScript.IDS[rng.randi_range(0,
		StockPaletteScript.IDS.size() - 1)]
	var data: PonyData = _registry_for_stock().by_id(id)
	if data == null:
		return null
	# EVERY DRIFTER IS GENERATED: a fresh look off the stream, built on whichever donor
	# body the generator picked. The body that loads is the donor's, so that is the path
	# the assetless guard checks (docs/ci.md section 4: one calm skip, no push_error).
	var opts := _drifter_opts(marker, rng)
	var look: PonyLook = unique_look.call(opts) if unique_look.is_valid() \
		else PonyGeneratorScript.generate(rng.randi(), opts)
	var path := DonorTableScript.model_path(look.donor)
	if not ResourceLoader.exists(path):
		return null
	return _spawn_one(data, marker, slot, look.to_dict())


## Wild Drifters: mostly adults, a few foals, rare variants by region.
func _drifter_opts(marker: ZoneMarker, rng: RandomNumberGenerator) -> Dictionary:
	var opts := {}
	if rng.randf() < 0.12:
		opts["foal"] = true
	var rare: StringName = _rare_variant_for(marker)
	if rare != &"" and rng.randf() < 0.06:
		opts["variant"] = rare
	return opts


## The rare variant a marker's region can turn up, if any (GDD 4.2).
func _rare_variant_for(marker: ZoneMarker) -> StringName:
	var zone := String(marker.zone_id) if marker != null else ""
	match zone:
		"lake":
			return &"pearl"
		"nightmeadow":
			return &"starry"
		"everfree":
			return &"ember"
	return &""


## The registry hidden records resolve through. Loaded once and kept, like _entries.
func _registry_for_stock() -> PonyRegistry:
	if _stock_registry == null:
		_stock_registry = PonyRegistryScript.new()
		_stock_registry.load_all(pony_dir)
	return _stock_registry


## Top every marker up to its stock budget. Returns the next free slot number.
##
## THE CROWD IS ALLOWED TO REPEAT ITSELF. The map wide no duplicates rule exists so that
## seeing a named character is an event (game/world/spawner.gd's refresh() comment); two
## stock ponies of the same personality standing in one field is not a duplicate, it is a
## field with two ponies in it, which is the entire point of the crowd.
func _fill_stock(from_slot: int) -> int:
	return int(call(&"_fill_stock_paced", from_slot, Callable()))


func _fill_stock_paced(from_slot: int, pace: Callable) -> int:
	var slot := from_slot
	for marker: ZoneMarker in get_markers():
		var want: int = stock_budget(marker) - _stock_at(marker)
		if want <= 0:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = spawn_seed * 131 + marker.get_instance_id() % 100003
		for i in range(want):
			if _spawned.size() >= WORLD_PONY_BUDGET:
				break
			var pony := _spawn_stock(marker, slot, rng)
			if pony != null:
				_spawned.append(pony)
				_marker_by_pony[pony.get_instance_id()] = marker
			slot += 1
			if pace.is_valid():
				await pace.call(_spawned.size(), WORLD_PONY_BUDGET)
	return slot


## How many stock ponies are standing at `marker` and staying.
func _stock_at(marker: ZoneMarker) -> int:
	var n := 0
	for pony in get_spawned():
		if not pony.is_stock() or pony.is_leaving():
			continue
		if _marker_by_pony.get(pony.get_instance_id()) == marker:
			n += 1
	return n


## THE FIELD FILLS ITSELF BACK UP. Called every physics frame by ranch.gd while somebody is
## playing, and directly by the tests and the gates. A marker that is short of its budget
## banks `delta`; once it has banked STOCK_RESPAWN_SECONDS it stands ONE replacement and
## starts again, so emptying a field of four takes four waits rather than one. A marker at
## its budget banks nothing, so the timer never runs ahead of the need for it.
##
## Returns how many arrived, which is what a caller puts in a report line.
func tick_stock(delta: float) -> int:
	_tick_arrivals(delta)
	if delta <= 0.0 or not restock:
		return 0
	var arrived := 0
	var slot := _next_slot
	# (One walk over the herd for all the markers, not one each.)
	var here := {}
	for pony in get_spawned():
		if pony.is_stock() and not pony.is_leaving():
			var at: Variant = _marker_by_pony.get(pony.get_instance_id())
			if at != null and is_instance_valid(at):
				here[(at as Node).get_instance_id()] = int(here.get((at as Node).get_instance_id(), 0)) + 1
	for marker: ZoneMarker in get_markers():
		var key := marker.get_instance_id()
		if stock_budget(marker) - int(here.get(key, 0)) <= 0:
			_stock_wait[key] = 0.0
			continue
		var waited: float = float(_stock_wait.get(key, 0.0)) + delta
		if waited < TuningScript.f(&"world.drifter_respawn"):
			_stock_wait[key] = waited
			continue
		_stock_wait[key] = 0.0
		if _spawned.size() >= WORLD_PONY_BUDGET:
			continue
		var rng := RandomNumberGenerator.new()
		# The slot number is in the seed, so consecutive replacements at one marker are not
		# the same pony over and over.
		rng.seed = spawn_seed * 131 + key % 100003 + slot * 7919
		var pony := _spawn_stock(marker, slot, rng)
		slot += 1
		if pony != null:
			_spawned.append(pony)
			_marker_by_pony[pony.get_instance_id()] = marker
			arrived += 1
	_next_slot = slot
	return arrived


func get_markers() -> Array[ZoneMarker]:
	var result: Array[ZoneMarker] = []
	var root := get_node_or_null(zones_path)
	if root == null:
		return result
	for child in root.get_children():
		if child is ZoneMarkerScript:
			result.append(child)
	return result


## The wild ponies that are STILL IN THE WORLD, oldest first.
##
## PRUNED, NOT RAW, and that is a bug fix rather than tidiness. A captured pony is freed
## by the magic beam (magic_beam.gd's _settle_pony: her record goes in the bag and her
## node is queue_free'd), and this array went on holding the dangling reference. Anything
## that iterated it afterwards -- `for pony: CharacterBody3D in spawner.get_spawned()`,
## which is how ranch.gd and the Phase 1A integration driver both read it -- hit
## "Trying to assign invalid previously freed instance" the moment the player caught
## anything, because GDScript performs the typed assignment BEFORE the loop body's own
## is_instance_valid() guard can run. Found by playing the game, not by a gate: nothing
## in the project captured a pony and then re-read this list until Task 9 did.
##
## Pruning here rather than making every caller defensive: "who is still out there" is
## this node's own question to answer, and there is exactly one right answer to it.
##
## Returns a COPY, not `_spawned` itself: a caller that appended to or cleared the
## array it got back would be silently corrupting this node's own bookkeeping of who
## is out there, rather than just reading it. `.duplicate()` is a shallow copy -- the
## CharacterBody3D elements themselves are shared (as they must be; callers need the
## real pony nodes), only the array container is independent.
## She is not the spawner's any more: won over, she follows the player
## (game/actors/player/hunt.gd). Dropped from the herd so a change of sky never sends her
## walking off the map out of the player's line, and so her slot at the marker refills.
func forget(pony: Node3D) -> void:
	_spawned.erase(pony)
	_marker_by_pony.erase(pony.get_instance_id())


## WHOEVER IS GONE IS NOT STANDING OUT HERE EITHER. Lyra grazed in the orchard the night you brought her out of Sunny
## Acres, and there were two of her next morning; or you did not, and there was one. (No draw takes a gone pony, but one
## who stood here already kept her place for as long as her hours went on.)
func strike_gone() -> int:
	var ids := {}
	if gone_ids.is_valid():
		for id: Variant in gone_ids.call():
			ids[StringName(str(id))] = true
	var n := 0
	for pony in get_spawned():
		var d: PonyData = pony.call("get_data")
		if d != null and ids.has(d.id) and not (pony.has_method("is_stock") and bool(pony.call("is_stock"))):
			forget(pony)
			pony.queue_free()
			n += 1
	for q: Dictionary in _arrivals.duplicate():
		if ids.has((q["data"] as PonyData).id):
			PonyVisuals.cancel_order(q["data"])
			_arrivals.erase(q)
	return n


func get_spawned() -> Array[CharacterBody3D]:
	# (Asked ten times a frame, and hardly ever is one of them gone.)
	var gone := _marker_by_pony.size() > _spawned.size()
	for i in _spawned.size():
		gone = gone or not is_instance_valid(_spawned[i])
	if not gone:
		return _spawned.duplicate()
	var live: Array[CharacterBody3D] = []
	var live_markers := {}
	for pony in _spawned:
		if not is_instance_valid(pony):
			continue
		live.append(pony)
		var key := pony.get_instance_id()
		if _marker_by_pony.has(key):
			live_markers[key] = _marker_by_pony[key]
	_spawned = live
	# Rebuilt rather than erased from, and in step with _spawned, so no stale entry can
	# outlive the pony it describes and hand refresh() a marker tally counting somebody who
	# is not out there any more.
	_marker_by_pony = live_markers
	return _spawned.duplicate()


## How many ponies had to be placed WITHOUT a ground hit. Must be zero: a non-zero
## count means the raycast is not finding the terrain (physics not stepped yet, wrong
## mask, or no collider at all), and the herd is standing at the marker's own height
## instead of on the ground.
func get_fallback_placements() -> int:
	return _fallback_placements


## Zone ids whose registry query returned nothing.
func get_empty_zones() -> Array[StringName]:
	return _empty_zones


## Ponies in the registry whose model_path does not resolve on this machine.
func get_unspawnable() -> Array[StringName]:
	return _unspawnable


## How many PonyData records the registry loaded, spawnable or not. Zero here means
## the roster itself could not be read -- a different and much worse problem than a
## roster whose models are missing.
func get_roster_size() -> int:
	return _roster.size()


## How many ponies the AUTHORED roster places in `zone`, regardless of whether their
## models exist on this machine.
func _zoned_in_roster(zone: StringName) -> int:
	var n := 0
	for data: PonyData in _roster:
		if zone in data.spawn_zones:
			n += 1
	return n


## Registry entries that can actually be built right now, sorted by id text.
##
## PonyRegistry deliberately KEEPS an entry whose model_path is broken (its own doc
## comment explains why: one bad path must not take a pony's stats and zones down
## with it), and PonyVisuals.build() is the choke point that refuses it -- loudly.
## Filtering here instead means an assetless checkout produces one calm report line
## rather than a push_error per pony per zone, which is what keeps the ranch's
## degraded mode legible in a CI log.
func _spawnable_entries() -> Array[PonyData]:
	if _entries_loaded:
		return _entries

	var registry := PonyRegistryScript.new()
	var by_id: Dictionary = registry.load_all(pony_dir)
	_roster = by_id.values()

	var result: Array[PonyData] = []
	for data: PonyData in by_id.values():
		if data.model_path.is_empty() or not ResourceLoader.exists(data.model_path):
			if not data.id in _unspawnable:
				_unspawnable.append(data.id)
			continue
		result.append(data)

	# See the class comment: String(), not the raw StringName. This is the fix for a
	# real nondeterminism bug, not a redundant cast.
	result.sort_custom(func(a: PonyData, b: PonyData) -> bool:
		return String(a.id) < String(b.id))
	_entries = result
	_entries_loaded = true
	return _entries


## One pony: drawn record, ground-found position, seeded RNG, layered collision. `look` is
## her palette triple plus her base model, or {} for a named pony whose look is her model.
func _spawn_one(data: PonyData, marker: ZoneMarker, slot: int,
		look: Dictionary = {}, ground := Vector3.INF) -> CharacterBody3D:
	var c := BootClock.now()
	var pony: CharacterBody3D = PonyScene.instantiate()
	c = BootClock.lap("spawn scene", c)
	pony.name = "Pony%02d_%s" % [slot, data.id]
	pony.roam_radius = marker.roam_radius

	# Each pony gets her own generator, seeded from the world seed plus her slot, so
	# the map is reproducible AND no two ponies pick their wander targets in lockstep.
	var pony_rng := RandomNumberGenerator.new()
	pony_rng.seed = spawn_seed + slot * 7919
	pony.set_rng(pony_rng)

	pony.collision_layer = LayersScript.PONY
	# PONY_WALKABLE, not WALKABLE: WALKABLE plus the PEN_GATE bit a pen's gate leaf sits on.
	# Every pony carries it whether or not she has ever seen a pen -- a pony who acquired it
	# only on moving into one would walk out of the first pen she was ever put in.
	pony.collision_mask = LayersScript.PONY_WALKABLE
	var detection := pony.get_node_or_null("DetectionArea") as Area3D
	if detection != null:
		detection.collision_layer = LayersScript.INTERACTION
		# She notices the player. Nothing else. Masking for PROPS here would make
		# every tree she walks past read as "the player is here".
		detection.collision_mask = LayersScript.PLAYER

	# Position BEFORE add_child: Pony._ready() records wherever she is standing at
	# that moment as her roaming anchor, and a pony added at the origin and moved
	# afterwards spends the rest of her life being leashed back to the origin
	# (pony.gd's setup() doc says so explicitly).
	c = BootClock.now()
	pony.position = to_local(ground if ground != Vector3.INF else _ground_point(marker, slot, _need_of(data)))
	_own_ground(pony, marker)
	c = BootClock.lap("spawn ground point", c)
	add_child(pony)
	c = BootClock.lap("spawn add", c)
	# BEFORE setup(), and that ordering is now load bearing. setup() is what builds the
	# body, and which base model it builds is a property of her look; set_stock() after the
	# fact could only re-tint a body that had already been built from the wrong mesh. It is
	# a no op for a named pony, who passes an empty look.
	if not look.is_empty():
		pony.set_stock(look)
	c = BootClock.now()
	pony.setup(data)
	c = BootClock.lap("spawn setup (all pony)", c)
	# AFTER setup(), so a listener may read get_data() straight off the signal's argument.
	pony_spawned.emit(pony)
	BootClock.lap("spawn signal", c)
	return pony


## A GUEST: one pony stood at `at` by something other than the herd's own draw (a rare
## sighting, a sun shower), built exactly as _spawn_one builds a marker's pony and tracked
## the same way, so the Scoop, the pens and the HUD treat her like any other wild pony.
## She belongs to no marker, so refresh() never evicts her.
##
## NEVER A SECOND OF ANYBODY (playtest 2026-11-05 item 39): a named guest the player already
## owns, or who is already standing on the map, is refused (null), the same rule the herd's
## own draw keeps. Drifters (stock) repeat freely, as the crowd always has.
## `body`: another model for her (Pony.wear_body), built once instead of swapped after.
func spawn_guest(data: PonyData, look: Dictionary, at: Vector3, roam: float = 7.0, body := "", yours := false) -> CharacterBody3D:
	if data == null:
		return null
	# (`yours`: she lives with you and is out for the day, and the one in the pen is put away: world/rematch.gd.)
	if not yours and not StockPaletteScript.is_stock_id(data.id) and _standing_ids().has(data.id):
		return null
	var pony: CharacterBody3D = PonyScene.instantiate()
	_guest_count += 1
	if body != "":
		pony.body_path = body
	pony.name = "Guest%02d_%s" % [_guest_count, data.id]
	pony.roam_radius = roam
	var pony_rng := RandomNumberGenerator.new()
	pony_rng.seed = spawn_seed + 100003 * _guest_count
	pony.set_rng(pony_rng)
	pony.collision_layer = LayersScript.PONY
	pony.collision_mask = LayersScript.PONY_WALKABLE
	var detection := pony.get_node_or_null("DetectionArea") as Area3D
	if detection != null:
		detection.collision_layer = LayersScript.INTERACTION
		detection.collision_mask = LayersScript.PLAYER
	pony.position = to_local(at)
	add_child(pony)
	if not look.is_empty():
		pony.set_stock(look)
	pony.setup(data)
	_spawned.append(pony)
	pony_spawned.emit(pony)
	return pony


var _guest_count := 0


## A random point inside `marker`'s disc, on the ground, clear of props and of the
## ponies already placed. Uniform over the disc's AREA -- sqrt() on the radius --
## because without it every draw crowds the centre and the herd spawns in a knot.
func _ground_point(marker: ZoneMarker, slot: int, need := GAME_ROOM) -> Vector3:
	var look := _look_for_ground(marker, slot, need)
	_look_on(look)
	return look["at"]


## THE SAME SEARCH, A LITTLE A FRAME (lag 1A, 2026-12-25): in a full valley it goes through a hundred draws and more, and
## a newcomer at dawn stopped the game for 20 to 60 ms with it. _look_on() with `ms` goes on for that long, and says
## whether it is through; then `at` has the place.
func _look_for_ground(marker: ZoneMarker, slot: int, need: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	# Derived from the world seed and the slot rather than shared with the draw RNG,
	# so a re-roll here cannot shift which pony the NEXT slot draws.
	rng.seed = spawn_seed * 31 + slot
	_kept_free = story_spots.call() if story_spots.is_valid() else []
	return {"marker": marker, "need": need, "rng": rng, "attempt": 0, "wide": _reach_of(marker), "at": Vector3.INF}


## Is it through? What `at` holds till then is only the best so far (ANYHOW_ATTEMPTS): the first that would do was taken for the answer,
## and three pairs of them stood 3 to 6 m apart every morning (2026-12-31).
func _looked(look: Dictionary, ms: float) -> bool:
	if not bool(look.get("through", false)):
		look["through"] = _look_on(look, ms)
	return look["through"]


func _look_on(look: Dictionary, ms := INF) -> bool:
	var t0 := Time.get_ticks_usec()
	var rng: RandomNumberGenerator = look["rng"]
	var marker: ZoneMarker = look["marker"]
	var need: float = look["need"]
	var wide: float = look["wide"]
	var space := get_world_3d().direct_space_state
	var centre := marker.global_position
	var last := centre
	# A marker in a lake's middle draws over the dry ring round the water, not the water.
	var inner := minf(_dry_from(centre), marker.spawn_radius)

	var picky := APART_ATTEMPTS * APART.size()
	while look["attempt"] < picky + ROOMLESS_ATTEMPTS + ANYHOW_ATTEMPTS:
		if Time.get_ticks_usec() - t0 > ms * 1000.0:
			return false
		var attempt: int = look["attempt"]
		look["attempt"] = attempt + 1
		if attempt == picky:
			var field := _field_near(centre, marker.zone_id, need)
			if field != Vector3.INF:
				look["at"] = field
				return true
		if attempt == picky + ROOMLESS_ATTEMPTS and look.has("roomiest"):
			look["at"] = look["roomiest"]
			return true
		var apart: float = APART[attempt / APART_ATTEMPTS] if attempt < picky else CLOSE_APART if attempt < picky + ROOMLESS_ATTEMPTS \
				else maxf(MIN_SEPARATION, float(look.get("far", 0.0)))
		# Her marker's own circle first; then as far as its region goes.
		var reach := marker.spawn_radius if attempt % 3 == 0 and attempt < picky else wide
		var angle := rng.randf() * TAU
		var radius := sqrt(lerpf(inner * inner, reach * reach, rng.randf()))
		var candidate := centre + Vector3(cos(angle), 0.0, sin(angle)) * radius
		last = candidate
		# (The map's one look-up first: a ray, and seventeen more, only where she could stand.)
		if OpenGroundScript.room(candidate.x, candidate.z) < 0.9 or OpenGroundScript.kept(candidate.x, candidate.z) or _too_close(candidate, apart) \
				or _by_a_scene(candidate) < (SCENE_APART if attempt < picky + ROOMLESS_ATTEMPTS else CLOSE_APART) or _dry_from(candidate) > 0.0:
			continue

		var query := PhysicsRayQueryParameters3D.create(
			candidate + Vector3.UP * RAY_UP,
			candidate + Vector3.DOWN * RAY_DOWN,
			LayersScript.WORLD)
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue

		var collider: Object = hit.get("collider")
		if collider is CollisionObject3D \
				and (collider as CollisionObject3D).collision_layer & LayersScript.PROPS != 0:
			# Inside a building or a tree canopy. Try somewhere else.
			continue

		var point: Vector3 = hit["position"]
		# Not on a steep bank: she slides down it and stands off the ground (night meadow rim).
		if (hit["normal"] as Vector3).y < 0.88:
			continue
		if attempt < picky and not _game_room(point, need) or attempt < picky + ROOMLESS_ATTEMPTS and not _level_round(point):
			continue
		# In a shut house, or in something that is drawn and not solid (Vinyl Scratch, 2026-12-24).
		if OpenGroundScript.room(point.x, point.z) < 0.9 or OpenGroundScript.kept(point.x, point.z):
			continue
		# A trunk or a standing stone beside the spot (a ray straight down misses one that
		# is not directly underneath): room for her whole body, or try again.
		if _blocked_by_prop(space, point):
			continue
		# NOWHERE HAS ALL OF IT: of the level places 8 m from anypony, the one with the most ground for her game, and not
		# the first that comes (Lyra was put behind an inn, 2026-12-27: 17 s of her game out of sight, and never won).
		if attempt >= picky and attempt < picky + ROOMLESS_ATTEMPTS:
			var has := _ground_near(point)
			if has > float(look.get("has", -1.0)):
				look["has"] = has
				look["roomiest"] = point
			if has < need:
				continue
			look["at"] = point
			return true
		look["at"] = point
		if attempt < picky or apart_from(point) >= CLOSE_APART:
			return true
		# The best so far; the draws that are left have to beat it.
		look["far"] = apart_from(point)

	if (look["at"] as Vector3) != Vector3.INF:
		return true
	# Every attempt was rejected or missed. Fall back to the last candidate at the
	# marker's own height and COUNT IT -- ranch.gd fails the gate on a non-zero
	# count, so this can never quietly become the normal path.
	_fallback_placements += 1
	look["at"] = Vector3(last.x, centre.y, last.z)
	return true


## LEVEL ENOUGH TO PLAY HER GAME ON (playtest 2026-12-21 N40, "game spawns on a mountain"): the
## ground 4 and 7 m round `point` stays near its height, 14 looks out of 16. A preference, not a
## rule: past ROOMLESS_ATTEMPTS draws more any dry, gentle spot will do.
func _level_round(point: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var off := 0
	for j in 16:
		var a := TAU * j / 16.0
		var r := 7.0 if j % 2 == 0 else 4.0
		var q := point + Vector3(cos(a), 0.0, sin(a)) * r
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			q + Vector3.UP * RAY_UP, q + Vector3.DOWN * RAY_DOWN, LayersScript.TERRAIN))
		if not hit.is_empty() and absf((hit["position"] as Vector3).y - point.y) > 0.2 * r + 0.25:
			off += 1
			if off > 2:
				return false
	return true


## NO ROOM FOR HER GAME ANYWHERE ROUND HER MARKER: the nearest open field that has it, and nopony on it. The lanes behind the
## hospital have 3.5 m at most, and Lyra, Cloudchaser and Pokey Pierce were put there day after day: strings through a picnic
## table, a cloud pushed along house walls (films, 2026-12-27). Not across the valley: she still lives over there.
const FIELD_WITHIN := 85.0


## THE PENS AND THE LANE BETWEEN THEM ARE FOR THOSE YOU BRING (ranch.gd _pen_yard): [flat x, flat z, how far round]. Berry Punch came over as
## you walked to a pen, set her tubs up in the lane, and was not won: her game was on again every time you led somepony by, eight times
## that day (human_days.gd --seed=12, 2027-01-02; owner 2026-12-26: "a ton of ponies on you one after another").
var pen_yard: Array[Vector3] = []


func _in_the_yard(at: Vector3, need: float) -> bool:
	return pen_yard.any(func(y: Vector3) -> bool: return Vector2(at.x - y.x, at.z - y.y).length() < y.z + need)


## In her own area, or in any that is open to you if hers is.
func _field_near(centre: Vector3, zone: StringName, need: float, within := FIELD_WITHIN) -> Vector3:
	if not is_inside_tree() or not RnlLayout.active:
		return Vector3.INF
	if _regions == null:
		_regions = RegionRegistryScript.new()
		_regions.load_all()
	var space := get_world_3d().direct_space_state
	var found := [Vector3.INF]
	OpenGroundScript.nearest(centre, need, within, func(p: Vector3) -> bool:
		if _dry_from(p) > 0.0 or _too_close(p, APART[2]) or _by_a_scene(p) < SCENE_APART or need > FOOTING and _in_the_yard(p, need):
			return false
		var of := _regions.region_at(Vector2(p.x, p.z))
		if (of == null or of.id != zone) and not (_is_open(zone) and (of == null or _is_open(of.id))):
			return false
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * RAY_UP, p + Vector3.DOWN * RAY_DOWN, LayersScript.WORLD))
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.88 or not _level_round(hit["position"]) or _blocked_by_prop(space, hit["position"]):
			return false
		found[0] = hit["position"]
		return true)
	return found[0]


## Room for this one's game within so far of `centre`, by the same rules (world/coming_over.gd); Vector3.INF if there is none.
func ground_for(pony: Node3D, centre: Vector3, within: float) -> Vector3:
	var m := marker_of(pony)
	# (A guest has no field of her own: anywhere you can walk to.)
	return _field_near(centre, m.zone_id if m != null else &"ranch", _need_of(pony.call("get_data")), within)


const FOOTING := 1.4


## Dry level ground to set off from, no more (world/coming_over.gd unseen_for).
func footing_near(centre: Vector3, within: float) -> Vector3:
	return _field_near(centre, &"ranch", FOOTING, within)


## BY A SHUT GATE, TO BE SEEN FROM THE OTHER SIDE OF IT (ranch.gd _gate_lures). She was set down 3 m to the left or the right of it,
## whoever stood there: two by every gate 6 m apart, each in the other's game, and once two on one spot (scenes/test/spawn_apart.gd,
## 2026-12-31; owner 2026-12-24: "spawned ponies piling up on each other"). On open ground behind the gate, never on your side of it
## (scenes/test/gates_eight.gd), near `along` of it first, as far from anypony as there is room for, and her stroll cut to her half of
## the way. `gate`: a few steps in from it. False: there is no such place now, and she stays where she is.
const LURE_ASIDE := 7.5
## No farther from the gate than ranch.gd counts one as standing by it.
const LURE_WITHIN := 13.5
const LURE_APART: Array[float] = [12.0, 10.0, 8.0]


func stand_by_gate(pony: Node3D, gate: Vector3, along: Vector3) -> bool:
	if not is_inside_tree() or not RnlLayout.active:
		return false
	if _regions == null:
		_regions = RegionRegistryScript.new()
		_regions.load_all()
	var behind := _regions.region_at(Vector2(gate.x, gate.z))
	if behind == null:
		return false
	for apart in LURE_APART:
		for way: float in [1.0, -1.0]:
			var at := _behind_gate(pony, behind.id, gate, gate + along * LURE_ASIDE * way, apart)
			if at == Vector3.INF:
				continue
			pony.global_position = at + Vector3(0, 0.1, 0)
			pony.set(&"_home", at)
			pony.set(&"velocity", Vector3.ZERO)
			pony.set(&"roam_radius", maxf(ROAM_LEAST, minf(float(pony.get(&"roam_radius")), apart_from(at, pony) * 0.5 - 3.5)))
			return true
	return false


func _behind_gate(pony: Node3D, zone: StringName, gate: Vector3, from: Vector3, apart: float) -> Vector3:
	var space := get_world_3d().direct_space_state
	var found := [Vector3.INF]
	OpenGroundScript.nearest(from, 1.4, 12.0, func(p: Vector3) -> bool:
		if Vector2(p.x - gate.x, p.z - gate.z).length() > LURE_WITHIN or _dry_from(p) > 0.0 or apart_from(p, pony) < apart:
			return false
		# (All of her on that side of the fence, not her middle.)
		for off: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var of := _regions.region_at(Vector2(p.x, p.z) + off * 1.2)
			if of == null or of.id != zone:
				return false
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * RAY_UP, p + Vector3.DOWN * RAY_DOWN, LayersScript.WORLD))
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.88 or _blocked_by_prop(space, hit["position"]):
			return false
		found[0] = hit["position"]
		return true)
	return found[0]


func _cramped(pony: Node3D, data: PonyData) -> bool:
	var m := marker_of(pony)
	if m == null or m.zone_id == &"ranch" or not open_zone.is_valid() or not _is_open(m.zone_id) or not RnlLayout.active:
		return false
	var need := _need_of(data)
	return not _game_room(pony.global_position, need) and _field_near(m.global_position, m.zone_id, need) != Vector3.INF


## ROOM FOR HER GAME within a short walk (playtest 2026-12-24, "pony games spawning in walls"). A preference too.
func _game_room(point: Vector3, need := GAME_ROOM) -> bool:
	if not OpenGroundScript.ready():
		return true
	for dj in range(-10, 11, 2):
		for di in range(-10, 11, 2):
			if di * di + dj * dj <= 100 and OpenGroundScript.room(point.x + di, point.z + dj) >= need \
					and not OpenGroundScript.kept(point.x + di, point.z + dj, need):
				return true
	return false


## The most room round any middle a short walk from `point`.
func _ground_near(point: Vector3) -> float:
	var most := 0.0
	for dj in range(-10, 11, 2):
		for di in range(-10, 11, 2):
			if di * di + dj * dj <= 100:
				var r := minf(GAME_ROOM, OpenGroundScript.room(point.x + di, point.z + dj))
				if r > most and not OpenGroundScript.kept(point.x + di, point.z + dj, r):
					most = r
	return most


## NO PONY IS SET DOWN IN A LAKE (playtest 2026-11-05 item 61). 0 if `point` is out of every
## lake's water (Terrain.build_water: the "lake_water" group, its "pony_keep_out" radius),
## else how far from that lake's middle the dry ground starts, which is also how far out a
## marker standing in the water draws from.
func _dry_from(point: Vector3) -> float:
	if not is_inside_tree():
		return 0.0
	# The valley's river and Lake have a depth map, not a middle and a radius.
	if RnlLayout.active and Wade.wet_at(point.x, point.z):
		return 0.75
	for water: Node in get_tree().get_nodes_in_group(&"lake_water"):
		var at := (water as Node3D).global_position
		var keep_out := float(water.get_meta(&"pony_keep_out", 0.0))
		var d := Vector2(point.x - at.x, point.z - at.z).length()
		if d < keep_out:
			return keep_out - d + 0.75
	return 0.0


func _blocked_by_prop(space: PhysicsDirectSpaceState3D, point: Vector3) -> bool:
	if _clearance_shape == null:
		_clearance_shape = SphereShape3D.new()
		_clearance_shape.radius = 0.75
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _clearance_shape
	params.transform = Transform3D(Basis(), point + Vector3(0, 0.85, 0))
	params.collision_mask = LayersScript.PROPS
	return not space.intersect_shape(params, 1).is_empty()


var _clearance_shape: SphereShape3D


func _too_close(point: Vector3, apart := MIN_SEPARATION) -> bool:
	return apart_from(point, null, apart) < apart


## How far from its middle a marker may stand a pony: to the edge of the region it fills, less a step.
static func reach_of(marker: ZoneMarker) -> float:
	var r := marker.spawn_radius
	if RnlLayout.active:
		var file := "res://data/regions/%s.tres" % marker.zone_id
		r = maxf(r, float(load(file).radius) - 1.5) if ResourceLoader.exists(file) else r + 6.0
	return r


func _reach_of(marker: ZoneMarker) -> float:
	return reach_of(marker)


## All that the biggest of them ask for. (At GAME_ROOM, 6.8, eleven that need 7 to 8 m were put where there was no room for
## their game a short walk off: spawn_sweep.gd, 2026-12-31.)
static var NEED_MOST := 7.2
## The room her own game wants (a little under its rim, as ever), and what anypony without one needs to stand.
func _need_of(data: PonyData) -> float:
	var r := CharGamesRegistry.size_of(data.id) if data != null else 0.0
	# (0: hers goes about the town, or lays out no ground: a roomy place, as before.)
	return clampf(r - 0.4, 2.5, NEED_MOST) if r > 0.0 else GAME_ROOM


## And neither strolls over to the other: each keeps to her half of the way between them.
func _own_ground(pony: Node3D, marker: ZoneMarker) -> void:
	var at := to_global(pony.position)
	# (A scene's spot counts as somepony standing there: she may not be out before tomorrow.)
	var near := _by_a_scene(at)
	for other in get_spawned():
		var d := Vector2(other.global_position.x - at.x, other.global_position.z - at.z).length()
		near = minf(near, d)
		other.set(&"roam_radius", minf(float(other.get(&"roam_radius")), maxf(ROAM_LEAST, d * 0.5 - 3.5)))
	pony.set(&"roam_radius", minf(marker.roam_radius, maxf(ROAM_LEAST, near * 0.5 - 3.5)))


const ROAM_LEAST := 2.5


## Flat metres from `point` to the nearest other pony, or canon pony's spot in the valley.
func apart_from(point: Vector3, me: Node3D = null, _within := INF) -> float:
	var best := INF
	# (Asked some hundred times for one newcomer: the list as it is, nothing copied. A staggered arrival can land after
	# a leaver is gone.)
	for other: Variant in _spawned:
		if is_instance_valid(other) and other != me:
			best = minf(best, Vector2(other.global_position.x - point.x, other.global_position.z - point.z).length())
	return minf(best, _by_a_scene(point, me.get_data().id if me != null and me.get_data() != null else &""))


## id -> has her scene been (ranch.gd)? Then her spot is a place like any other. (Octavia's was kept for good, and with it
## all but 6 of the 67 places by the Lake that have ground for a game: Lyra got one between two houses, 2026-12-27.)
var scene_over: Callable


## () -> Array[Vector2]: where a story will want the ground to itself (ranch.gd). Aloe's pool lay on Fluttershy's blanket, and
## the bunnies could not be brought to her (2026-12-27).
var story_spots: Callable
var _kept_free: Array = []


## Flat metres to the nearest spot a canon pony's scene has yet to play at, whether she is out or not.
func _by_a_scene(point: Vector3, but := &"") -> float:
	var best := INF
	if RnlLayout.active:
		for at: Vector2 in _kept_free:
			# (Her game is laid out up to 7 m to every side of her.)
			best = minf(best, maxf(0.0, at.distance_to(Vector2(point.x, point.z)) - GAME_ROOM))
		for id: StringName in CanonSpots.ids():
			if id != but and not (scene_over.is_valid() and bool(scene_over.call(id))):
				best = minf(best, CanonSpots.place_of(id).distance_to(Vector2(point.x, point.z)))
	return best
