class_name PalaceInterior
extends Node3D
## THE SPECTRA PALACE, INSIDE (owner playtest 2026-10-25: "spectra palace not real yet? weird
## sign you gotta walk through to get in"). The door used to open a full screen lobby menu; it
## opens onto this hall now, and every game in the house has a place on its floor.
##
## WHERE IT IS. Inside the ranch scene, sixty metres under the Palace's own footprint, sealed
## on all six sides. Going in moves the player, it does not change the scene, so the wallet,
## the pens, the herd, the clock and the saddlebag are exactly where they were: nothing is
## unloaded, saved or rebuilt by a visit (DECISIONS.md 2026-10-26). Under the map rather than
## off its edge because a room off the edge is a room somebody on the valley rim can see; under
## the ground the terrain itself hides the roof. Ranch.enter_palace() turns the camera's
## terrain guard off while she is here, because that guard would otherwise lift the lens up to
## the grass sixty metres overhead.
##
## THE FLOOR PLAN, in this node's own metres (+Z is the door, -Z the far end):
##
##   z +16   the doors back out, a red mat, a rope lane, the arrival spot
##   east    the cashier's cage near the door, the racing window at the far end
##   west    a wall row of slot machines and an island of six more
##   middle  two blackjack tables, four columns, three chandeliers down the runner
##   z -12   the prize wheel on a lit round stage, neon stars either side
##
## EVERY PIECE IS A BLENDER MODEL (tools/blender_props/build_props.py, the pc_* kit), styled by
## ToonStyler like the Factory's kit, and every one is named in SCALE.md so test_scale measures
## it. The colliders are plain boxes and cylinders, because a pony bumping a slot machine
## wants a slab, not the machine's own lever.
##
## THE STATIONS. Each game has one or more spots on the floor (STATION_SPOTS) and E within
## STATION_RADIUS of one is Interaction.Kind.PALACE_STATION with the station's id as the
## subject. What that opens is ranch.gd's business (it owns the menus and the money); this file
## only knows where things stand.
##
## THE STAFF ARE ATTENDANTS, NOT PONIES (game/world/attendant.gd says why): a cashier, a race
## clerk, two dealers, a wheel host, and a few regulars at the machines and the tables. Their
## colours come from the random generator's own look draw, seeded, so the house is the same
## house on every visit.

const ReaderScript := preload("res://systems/reader.gd")
const PiecePace := preload("res://world/piece_pace.gd")
const PonyVisualsScript := preload("res://actors/pony/pony_visuals.gd")
const ParaspritesScript := preload("res://world/parasprites.gd")
const KIT := "res://assets/models/"
const ToonStylerScript := preload("res://systems/toon_styler.gd")
const JackpotScript := preload("res://systems/jackpot.gd")
const MenuStyleScript := preload("res://ui/menu_style.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const AttendantScript := preload("res://world/attendant.gd")
const PonyRegistryScript := preload("res://systems/pony_registry.gd")
const StockPaletteScript := preload("res://systems/stock_palette.gd")
const InteractionScript := preload("res://world/interaction.gd")
const BabbleScript := preload("res://systems/babble.gd")

## The hall's inside faces: x in [-HALF_WIDTH, HALF_WIDTH], z in [-HALF_DEPTH, HALF_DEPTH],
## floor at y = 0, ceiling at HEIGHT. tools/blender_props/build_props.py's PC_HW, PC_HD and
## PC_H are the same three numbers.
const HALF_WIDTH := 12.0
const HALF_DEPTH := 16.0
const HEIGHT := 7.5

## Where she stands on the way in, and the way she faces: two metres inside the doors, looking
## down the runner at the wheel.
const ARRIVAL := Vector3(0.0, 0.05, 12.8)
const ARRIVAL_YAW := 0.0

## The games, in the order the old lobby listed them. Ids, not menu rows: ranch.gd maps them.
const STATIONS: Array[StringName] = [&"cage", &"slots", &"slots_rush", &"wheel", &"blackjack", &"racing",
	&"rainboom", &"cloud_drop", &"gem_dig"]
## THE RAINBOOM CABINET (plan 2026-12-08 C3): back left of the hall, between the slot wall and
## the wheel stage, facing down the room. Built from primitives here (there is no pc_* model
## for it yet): a plum console, a screen with a rainbow climbing it, and a rainbow arch on top.
const RAINBOOM_AT := Vector3(-7.4, 0.0, -11.4)
const RAINBOOM_YAW := 20.0
## THE CLOUD DROP BOARD (plan 2026-12-08 C4): a tall cabinet against the east wall halfway down
## the hall, between the two neon signs there, facing the blackjack tables. Clear of the cage
## and the racing window (their spots are nine metres either way), the Rainboom corner and the
## jackpot sign on the opposite wall.
const CLOUD_DROP_AT := Vector3(11.25, 0.0, 0.0)
const CLOUD_DROP_YAW := -90.0
## THE GEM DIG GARDEN (playtest 2026-12-21 N60): on the same wall, between the board and the cage.
const GEM_DIG_AT := Vector3(11.25, 0.0, 4.8)
const GEM_DIG_YAW := -90.0
## The island's machines (SLOT_ROW from here on) are Rainbow Rush, the second machine
## (owner 2026-11-11); the wall row is the classic one.
const RUSH_FROM := 8
## How near a spot she has to be for E to mean that game. Wide enough that "in front of the
## machine" is enough, narrow enough that two machines 1.3 m apart are both the slots anyway.
const STATION_RADIUS := 1.9
const EXIT_RADIUS := 1.6

## THE SLOT MACHINES, wall row then island: [x, z, yaw degrees]. A machine is 0.92 m across, so
## a 1.3 m pitch leaves a pony's shoulder between two of them.
const SLOT_ROW: Array = [
	[-11.55, -8.0, 90.0], [-11.55, -6.7, 90.0], [-11.55, -5.4, 90.0], [-11.55, -4.1, 90.0],
	[-11.55, -2.8, 90.0], [-11.55, -1.5, 90.0], [-11.55, -0.2, 90.0], [-11.55, 1.1, 90.0],
	[-6.95, -5.2, -90.0], [-6.95, -3.9, -90.0], [-6.95, -2.6, -90.0],
	[-5.95, -5.2, 90.0], [-5.95, -3.9, 90.0], [-5.95, -2.6, 90.0],
]
## The machines a regular is already playing (indices into SLOT_ROW); E is not offered at those.
const SLOT_TAKEN: Array[int] = [1, 4, 12]
const TABLES: Array[Vector3] = [Vector3(5.6, 0.0, 2.6), Vector3(5.6, 0.0, -3.6)]
const CAGE_AT := Vector3(11.7, 0.0, 9.4)
const BOOTH_AT := Vector3(11.7, 0.0, -9.6)
const STAGE_AT := Vector3(0.0, 0.0, -11.8)
const WHEEL_AT := Vector3(0.0, 0.27, -12.6)
## The wheel's hub over its stand's origin (pc_wheel_stand's own `hub`).
const WHEEL_HUB := 2.7
const EXIT_AT := Vector3(0.0, 0.0, 15.95)
const COLUMNS: Array[Vector3] = [Vector3(-3.4, 0, 7.5), Vector3(3.4, 0, 7.5),
	Vector3(-3.4, 0, -6.5), Vector3(3.4, 0, -6.5)]
const CHANDELIERS: Array[Vector3] = [Vector3(0, HEIGHT - 0.44, 8.0),
	Vector3(0, HEIGHT - 0.44, 0.0), Vector3(0, HEIGHT - 0.44, -7.0),
	Vector3(-8.6, HEIGHT - 0.44, -3.4), Vector3(8.6, HEIGHT - 0.44, -0.6)]
## How fast the wheel idles round while nobody is betting on it, in radians a second: slow
## enough to read the numbers, fast enough to say it is a wheel.
const WHEEL_IDLE_SPIN := 0.22

## The spots E is offered from, in this node's space. Built in build() from the furniture above
## rather than typed twice.
var _spots: Dictionary = {}
var _exit_spot := Vector3.ZERO
var _wheel: Node3D = null
var _staff: Node3D = null
var _pieces: Node3D = null
var _cache: Dictionary = {}
var _built := false

## Emitted when the player walks into the doors, the same as E at them.
signal exit_walked_into()


func is_built() -> bool:
	return _built


## Build the hall. `pony_dir` is where the stock pony records live (the spawner's own
## pony_dir), for the staff. Safe to call twice: the second call does nothing.
func build(pony_dir: String = "res://data/ponies") -> void:
	begin(pony_dir)
	while not _built:
		_step()


## THE SAME, A PIECE AT A TIME (lag 1A, 2026-12-25): seventy models and eleven dressed ponies in one frame were most of
## a second of black at the door. begin() has the models read and the ponies put together on workers; step() as often
## as there is time (true once it is all there).
var _steps: Array[Callable] = []
var _asked: Array[String] = []


func begin(pony_dir: String = "res://data/ponies") -> void:
	if _built or not _steps.is_empty():
		return
	_pieces = Node3D.new()
	_pieces.name = "Pieces"
	add_child(_pieces)
	set_process(false)
	_staff = Node3D.new()
	_staff.name = "Staff"
	add_child(_staff)
	for f in ResourceLoader.list_directory(KIT):
		if f.begins_with("pc_") and f.ends_with(".glb") and ReaderScript.ask(KIT + f) == OK:
			_asked.append(KIT + f)
	_steps = [_shell]
	for i in range(0, SLOT_ROW.size(), 2):
		_steps.append(_slots.bind(i))
	_steps.append_array([_the_wheel, _tables, _counters, _rainboom_cabinet, _cloud_drop_cabinet, _gem_dig_cabinet, _cabinets_solid,
		_doors, _columns, _neon, _chandeliers, _build_jackpot_sign, _stand_tote, _collect_pulses, _lights, _triggers])
	var cast := _cast(pony_dir)
	for i in cast.size():
		_steps.append(_stand_one.bind(cast[i], i))
	_steps.append(func() -> void: _built = true)


## One more piece, if what it needs has come.
func step() -> bool:
	while not _asked.is_empty():
		if ReaderScript.status(_asked[0]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		_cache[_asked[0]] = ReaderScript.take(_asked[0])
		_asked.remove_at(0)
		return false
	if not _built:
		var next: Callable = _steps[0]
		if next.get_method() == &"_stand_one":
			var who: Dictionary = next.get_bound_arguments()[0]
			if not PonyVisualsScript.at_hand(who.data, AttendantScript.model_of(who.look)):
				return false
		_step()
	return _built


func _step() -> void:
	var next: Callable = _steps.pop_front()
	var t0 := Time.get_ticks_usec()
	next.call()
	PiecePace.took(t0, next)


## Whether the wheel idles round. On while she is inside, off while she is not, so a hall
## nobody is in costs nothing.
##
## OFF MEANS OFF (playtest 2026-12-20 P2: "after he left the casino the game was like 10 frames
## worse", for good). Hiding the hall stopped its own _process only; the staff and regulars
## under it are ponies whose AnimationPlayers, spring bones and face modifiers run on the
## engine's internal process, which neither visibility nor set_process touches, so every pony
## in the hall went on animating 60 m under the Strip after the first visit. Disabling the
## subtree stops all of it; entering turns it back on where it left off.
func set_active(on: bool) -> void:
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	set_process(on and _wheel != null)


## THE FIRST VISIT GOES TO THE CAGE (P8, playtest 2026-11-08 item 57): a bobbing coin over
## the cashier's window, until she has changed bits for chips there once.
var _cage_beacon: Sprite3D


func set_cage_beacon(on: bool) -> void:
	if on and _cage_beacon == null:
		_cage_beacon = Sprite3D.new()
		_cage_beacon.name = "CageBeacon"
		_cage_beacon.texture = IconSet.texture("coin", 128)
		_cage_beacon.pixel_size = 0.009
		_cage_beacon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_cage_beacon.no_depth_test = true
		_cage_beacon.shaded = false
		add_child(_cage_beacon)
		_cage_beacon.position = CAGE_AT + Vector3(-1.2, 3.6, 0.0)
	if _cage_beacon != null:
		_cage_beacon.visible = on


func cage_beacon_shown() -> bool:
	return _cage_beacon != null and _cage_beacon.visible


func _process(delta: float) -> void:
	tick_patrons(delta)
	_t += delta
	if _cage_beacon != null and _cage_beacon.visible:
		_cage_beacon.position.y = 3.6 + sin(_t * 2.6) * 0.18
	if _wheel != null:
		_wheel.rotate_object_local(Vector3.FORWARD, -WHEEL_IDLE_SPIN * delta)
	# The bulbs breathe, each model's set a beat off the next, so a row of machines reads as
	# lit rather than painted.
	for k in _pulse.size():
		var entry: Array = _pulse[k]
		(entry[0] as ShaderMaterial).set_shader_parameter(&"emission_energy",
			float(entry[1]) * (0.72 + 0.32 * sin(_t * BULB_PULSE + float(k) * 1.7)))
	_run_tote(delta)


# --- life ----------------------------------------------------------------------------------

## How fast the bulbs breathe, radians a second.
const BULB_PULSE := 4.2
## The tote board's lane colours: game/ui/casino_paint.gd's own six, so the board over the
## window and the race screen behind it agree.
const LANE_COLOURS: Array[Color] = [Color(0.85, 0.24, 0.26), Color(0.93, 0.55, 0.20),
	Color(0.95, 0.82, 0.28), Color(0.33, 0.68, 0.36), Color(0.27, 0.52, 0.86),
	Color(0.60, 0.38, 0.82)]
## Where the lanes are on pc_race_booth's board, in the booth's own space (build_props.py:
## bz + bh / 2 - 0.2 - i * 0.27, from x -1.4 to the chequers at 1.72).
const LANE_TOP := 4.3
const LANE_PITCH := 0.27
const LANE_FROM := -1.4
const LANE_TO := 1.72

var _t := 0.0
var _pulse: Array = []
var _tokens: Array[MeshInstance3D] = []
var _token_speed: Array[float] = []
var _token_at: Array[float] = []
var _tote_hold := 0.0
var _tote_rng := RandomNumberGenerator.new()


## THE TOTE BOARD RUNS A RACE OF LIGHTS: one bead per lane creeping toward the chequers at its
## own pace, a pause on the winner, and off again. Decoration only; the real race is the
## race menu's.
func _stand_tote() -> void:
	var tote := Node3D.new()
	tote.name = "Tote"
	tote.position = BOOTH_AT
	tote.rotation.y = deg_to_rad(-90.0)
	add_child(tote)
	_tote_rng.seed = 6
	var sphere := SphereMesh.new()
	sphere.radius = 0.075
	sphere.height = 0.15
	for i in LANE_COLOURS.size():
		var bead := MeshInstance3D.new()
		bead.name = "Bead%d" % i
		bead.mesh = sphere
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.98, 0.9)
		m.emission_enabled = true
		m.emission = LANE_COLOURS[i].lightened(0.6)
		m.emission_energy_multiplier = 2.6
		bead.material_override = m
		bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tote.add_child(bead)
		bead.position = Vector3(LANE_FROM, LANE_TOP - i * LANE_PITCH, 0.26)
		_tokens.append(bead)
		_token_at.append(0.0)
		_token_speed.append(_tote_rng.randf_range(0.07, 0.13))
		var tag := Label3D.new()
		tag.name = "Name%d" % i
		tag.font_size = 48
		tag.pixel_size = 0.004
		tag.outline_size = 8
		tag.modulate = Color(1.0, 0.97, 0.9)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tag.position = Vector3(LANE_FROM - 0.12, LANE_TOP - i * LANE_PITCH, 0.27)
		tag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tote.add_child(tag)
		_tote_names.append(tag)


## THE BOARD SHOWS THE REAL RACE (P8, playtest 2026-11-08 item 62: "the race board runs on
## its own loop, one race then another, with no names"). Injected by the ranch: each lane's
## progress (RaceTrack.progress()) and the runners' names; empty when nothing runs, and then
## the beads wait at the gate and the board says when the next race goes.
var race_source := Callable()
var names_source := Callable()
var _tote_names: Array[Label3D] = []


func _run_tote(delta: float) -> void:
	if _tokens.is_empty():
		return
	if race_source.is_valid():
		var prog: Array = race_source.call()
		var names: Array = names_source.call() if names_source.is_valid() else []
		for i in _tokens.size():
			var t: float = float(prog[i]) if i < prog.size() else 0.0
			_tokens[i].position.x = lerpf(LANE_FROM, LANE_TO, t)
			if i < _tote_names.size():
				_tote_names[i].text = String(names[i]) if i < names.size() and not prog.is_empty() \
					else ("Next race: when a bet goes down" if i == 0 else "")
		return
	if _tote_hold > 0.0:
		_tote_hold -= delta
		if _tote_hold <= 0.0:
			for i in _tokens.size():
				_token_at[i] = 0.0
				_token_speed[i] = _tote_rng.randf_range(0.07, 0.13)
		return
	for i in _tokens.size():
		# A little surge and stumble on top of each bead's own pace, so the order changes.
		var pace: float = _token_speed[i] * (0.7 + 0.6 * absf(sin(_t * 1.3 + float(i) * 2.1)))
		_token_at[i] = minf(1.0, _token_at[i] + pace * delta)
		_tokens[i].position.x = lerpf(LANE_FROM, LANE_TO, _token_at[i])
		if _token_at[i] >= 1.0:
			_tote_hold = 2.0


## Every glowing bulb material on the machines, the cage and the booth, once each.
func _collect_pulses() -> void:
	var seen: Dictionary = {}
	for piece: Node in _pieces.get_children():
		var asset := String(piece.get_meta(&"asset", ""))
		if not (asset in ["pc_slot", "pc_slot_b", "pc_cage", "pc_race_booth", "pc_wheel"]):
			continue
		for mi: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null:
				continue
			for s in mi.mesh.get_surface_count():
				var mat := mi.get_surface_override_material(s) as ShaderMaterial
				if mat == null or seen.has(mat) or not mat.resource_name.contains("glow_bulb"):
					continue
				seen[mat] = true
				_pulse.append([mat, float(mat.get_shader_parameter(&"emission_energy"))])


# --- what is offered -----------------------------------------------------------------------

## Every station spot and the door within reach of world point `at`, as Interaction candidates.
func candidates(at: Vector3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var local := to_local(at)
	var flat := Vector2(local.x, local.z)
	for id: StringName in STATIONS:
		var best := INF
		for p: Vector3 in _spots.get(id, []):
			best = minf(best, flat.distance_to(Vector2(p.x, p.z)))
		if best <= STATION_RADIUS:
			out.append(InteractionScript.candidate(InteractionScript.Kind.PALACE_STATION, best,
				String(id)))
	var gap := flat.distance_to(Vector2(_exit_spot.x, _exit_spot.z))
	if gap <= EXIT_RADIUS:
		out.append(InteractionScript.candidate(InteractionScript.Kind.PALACE_EXIT, gap))
	return out


## The first spot for station `id` (or &"exit" for the doors), in WORLD space. For tests, the
## capture script and the real-input driver: where a person would walk to.
func station_point(id: StringName) -> Vector3:
	if id == &"exit":
		return to_global(_exit_spot)
	var spots: Array = _spots.get(id, [])
	return to_global(spots[0]) if not spots.is_empty() else global_position


## All the spots for `id`, world space.
func station_points(id: StringName) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Vector3 in _spots.get(id, []):
		out.append(to_global(p))
	return out


## WHICH MACHINE EACH SLOT REGULAR IS AT (an index into SLOT_ROW), live: they move.
var _regular_slot := {}
var _move_rng := RandomNumberGenerator.new()
var _until_move := 45.0


## The machines a regular is at right now; E is not offered at these.
func slots_taken() -> Array[int]:
	var out: Array[int] = []
	for n in _regular_slot:
		out.append(int(_regular_slot[n]))
	out.sort()
	return out


## The rows a regular may walk along: the wall row and each side of the island.
static func _slot_group(i: int) -> int:
	return 0 if i < 8 else (1 if i < 11 else 2)


## Every 30 to 90 s a slot regular walks to a free machine in her own row. Public so the
## suite can step two minutes of the hall at once; the staff tick themselves the same way.
func tick_patrons(delta: float) -> void:
	if _staff == null:
		return
	for n in _staff.get_children():
		if n.has_method("tick"):
			n.call("tick", delta)
	_until_move -= delta
	if _until_move > 0.0:
		return
	if _move_rng.seed == 0:
		_move_rng.seed = 3082026
	_until_move = _move_rng.randf_range(30.0, 90.0)
	var who: Array = _regular_slot.keys().filter(func(n) -> bool: return not n.call("is_walking"))
	if who.is_empty():
		return
	var mover: Node3D = who[_move_rng.randi_range(0, who.size() - 1)]
	var from: int = int(_regular_slot[mover])
	var free: Array[int] = []
	for i in SLOT_ROW.size():
		if _slot_group(i) == _slot_group(from) and not (i in slots_taken()):
			free.append(i)
	if free.is_empty():
		return
	var to: int = free[_move_rng.randi_range(0, free.size() - 1)]
	var row: Array = SLOT_ROW[to]
	var at := Vector3(float(row[0]), 0.0, float(row[1]))
	_regular_slot[mover] = to
	mover.call("walk_to", at + _facing(float(row[2])) * 1.35, at)
	_refresh_slot_spots()


## The slots station's spots: in front of every machine nobody is playing.
func _refresh_slot_spots() -> void:
	var spots: Array[Vector3] = []
	var rush: Array[Vector3] = []
	var taken := slots_taken()
	for i in SLOT_ROW.size():
		if not (i in taken):
			var row: Array = SLOT_ROW[i]
			(rush if i >= RUSH_FROM else spots).append(Vector3(float(row[0]), 0.0, float(row[1])) + _facing(float(row[2])) * 1.45)
	_spots[&"slots"] = spots
	_spots[&"slots_rush"] = rush


func staff_count() -> int:
	return _staff.get_child_count() if _staff != null else 0


## A camera pose for a named view, [eye, target] in this node's space, for
## scenes/test/palace_shot.gd.
func view_pose(view: StringName) -> Array:
	match view:
		&"hall":
			return [Vector3(-1.5, 3.4, 14.6), Vector3(0.6, 2.2, -8.0)]
		&"slots":
			return [Vector3(-3.0, 2.6, 4.0), Vector3(-10.5, 1.4, -4.5)]
		&"wheel":
			return [Vector3(1.2, 2.4, -3.0), Vector3(0.0, 2.6, -12.6)]
		&"tables":
			return [Vector3(-1.0, 3.0, -1.0), Vector3(6.8, 0.9, 0.0)]
		&"cage":
			return [Vector3(6.4, 2.6, 5.2), Vector3(11.0, 2.2, 9.4)]
		&"racing":
			return [Vector3(6.2, 2.7, -4.4), Vector3(11.0, 3.0, -9.6)]
		&"door":
			return [Vector3(0.5, 2.6, 2.0), Vector3(0.0, 2.4, 16.0)]
	return [Vector3(0, 3, 10), Vector3(0, 2, 0)]


# --- building ------------------------------------------------------------------------------

func _piece(file: String, at: Vector3, yaw_deg: float = 0.0, parent: Node3D = null) -> Node3D:
	var path := KIT + file + ".glb"
	if not ResourceLoader.exists(path):
		push_error("PalaceInterior: no %s" % path)
		return null
	var scene: PackedScene = _cache.get(path)
	if scene == null:
		scene = load(path)
		_cache[path] = scene
	var inst: Node3D = scene.instantiate()
	inst.name = "%s_%d" % [file, _pieces.get_child_count()]
	inst.set_meta(&"asset", file)
	inst.position = at
	inst.rotation.y = deg_to_rad(yaw_deg)
	(parent if parent != null else _pieces).add_child(inst)
	ToonStylerScript.style(inst, &"building")
	return inst


func _box_body(layer: int, size: Vector3, at: Vector3, yaw_deg: float = 0.0,
		surface: StringName = &"") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	if surface != &"":
		body.set_meta(&"step_surface", surface)
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	body.add_child(shape)
	body.position = at
	body.rotation.y = deg_to_rad(yaw_deg)
	add_child(body)
	return body


func _round_body(radius: float, height: float, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = radius
	c.height = height
	shape.shape = c
	body.add_child(shape)
	body.position = at + Vector3(0, height * 0.5, 0)
	add_child(body)
	return body


## The room: its model, and six slabs on the TERRAIN layer the camera probes and her hooves
## stand on. The floor names its own sound: parquet, so her steps are the timber set
## (player.gd SURFACE_META), carpet or not.
func _shell() -> void:
	_piece("pc_hall", Vector3.ZERO)
	var w := HALF_WIDTH * 2.0
	var d := HALF_DEPTH * 2.0
	# Top face exactly at y = 0, the model's floor (playtest 2026-12-07 item 6): at -0.15 it
	# stood 5 cm proud and she hovered over the carpet the staff stood on.
	_box_body(LayersScript.TERRAIN, Vector3(w + 1.0, 0.4, d + 1.0), Vector3(0, -0.2, 0), 0.0,
		&"hoof_wood").name = "Floor"
	_box_body(LayersScript.TERRAIN, Vector3(w + 1.0, 0.4, d + 1.0), Vector3(0, HEIGHT + 0.2, 0)) \
		.name = "Ceiling"
	for side in [-1.0, 1.0]:
		_box_body(LayersScript.TERRAIN, Vector3(0.4, HEIGHT + 1.0, d + 1.0),
			Vector3(side * (HALF_WIDTH + 0.2), HEIGHT * 0.5, 0)).name = "WallX"
		_box_body(LayersScript.TERRAIN, Vector3(w + 1.0, HEIGHT + 1.0, 0.4),
			Vector3(0, HEIGHT * 0.5, side * (HALF_DEPTH + 0.2))).name = "WallZ"


## The slots, two at a time. Every machine is a station spot unless a regular is already at it.
func _slots(from: int) -> void:
	if from == 0:
		_spots[&"slots"] = [] as Array[Vector3]
		_spots[&"slots_rush"] = [] as Array[Vector3]
	for i in range(from, mini(from + 2, SLOT_ROW.size())):
		var row: Array = SLOT_ROW[i]
		var at := Vector3(float(row[0]), 0.0, float(row[1]))
		var yaw := float(row[2])
		_piece("pc_slot_b" if i >= RUSH_FROM else "pc_slot", at, yaw)
		_box_body(LayersScript.PROPS, Vector3(0.92, 2.1, 0.86), at + Vector3(0, 1.05, 0), yaw)
		if not (i in SLOT_TAKEN):
			(_spots[&"slots_rush" if i >= RUSH_FROM else &"slots"] as Array).append(at + _facing(yaw) * 1.45)


## The wheel on its stage, the clapper at the top, a spot in front of the stage.
func _the_wheel() -> void:
	_piece("pc_stage", STAGE_AT)
	_round_body(3.2, 0.3, STAGE_AT)
	var stand := _piece("pc_wheel_stand", WHEEL_AT)
	_box_body(LayersScript.PROPS, Vector3(4.6, 5.0, 1.2), WHEEL_AT + Vector3(0, 2.5, -0.4))
	_wheel = _piece("pc_wheel", WHEEL_AT + Vector3(0, WHEEL_HUB, 0))
	if _wheel != null:
		_wheel.name = "WheelDisc"
	if stand != null:
		stand.name = "WheelStand"
	_spots[&"wheel"] = [STAGE_AT + Vector3(0, 0, 4.4), STAGE_AT + Vector3(-2.6, 0, 3.8),
		STAGE_AT + Vector3(2.6, 0, 3.8)] as Array[Vector3]


## Two blackjack tables, the players' curve toward the room's middle.
func _tables() -> void:
	var table_spots: Array[Vector3] = []
	for t: Vector3 in TABLES:
		_piece("pc_blackjack", t, -90.0)
		_round_body(1.75, 1.0, t + Vector3(0.2, 0, 0))
		table_spots.append(t + Vector3(-2.55, 0, 0))
	_spots[&"blackjack"] = table_spots


## The cage by the door and the racing window at the far end, both on the east wall.
func _counters() -> void:
	_piece("pc_cage", CAGE_AT, -90.0)
	_box_body(LayersScript.PROPS, Vector3(5.6, 4.5, 2.9), CAGE_AT + Vector3(-1.35, 2.25, 0), -90.0)
	_spots[&"cage"] = [CAGE_AT + Vector3(-3.6, 0, 0)] as Array[Vector3]
	_piece("pc_race_booth", BOOTH_AT, -90.0)
	_box_body(LayersScript.PROPS, Vector3(5.2, 4.9, 2.9), BOOTH_AT + Vector3(-1.35, 2.45, 0), -90.0)
	_spots[&"racing"] = [BOOTH_AT + Vector3(-3.6, 0, 0)] as Array[Vector3]


func _cabinets_solid() -> void:
	_box_body(LayersScript.PROPS, Vector3(1.7, 2.8, 1.1), RAINBOOM_AT + Vector3(0, 1.4, -0.1),
		RAINBOOM_YAW)
	_spots[&"rainboom"] = [RAINBOOM_AT + _facing(RAINBOOM_YAW) * 1.5] as Array[Vector3]
	_box_body(LayersScript.PROPS, Vector3(1.7, 3.4, 1.0), CLOUD_DROP_AT + Vector3(0, 1.7, 0),
		CLOUD_DROP_YAW)
	_spots[&"cloud_drop"] = [CLOUD_DROP_AT + _facing(CLOUD_DROP_YAW) * 1.6] as Array[Vector3]
	_box_body(LayersScript.PROPS, Vector3(1.7, 2.6, 1.0), GEM_DIG_AT + Vector3(0, 1.3, 0), GEM_DIG_YAW)
	_spots[&"gem_dig"] = [GEM_DIG_AT + _facing(GEM_DIG_YAW) * 1.6] as Array[Vector3]


## The doors back out, and the rope lane up to them.
func _doors() -> void:
	_piece("pc_exit_door", EXIT_AT, 180.0)
	_exit_spot = EXIT_AT + Vector3(0, 0, -1.4)
	for x in [-2.0, 2.0]:
		_piece("pc_rope", Vector3(x, 0, 11.6), 90.0)
		_box_body(LayersScript.PROPS, Vector3(0.12, 1.0, 2.7), Vector3(x, 0.5, 11.6))


func _columns() -> void:
	for c: Vector3 in COLUMNS:
		_piece("pc_column", c)
		_round_body(0.62, HEIGHT, c)
	for p: Vector3 in [Vector3(-10.6, 0, 14.6), Vector3(10.6, 0, 14.6), Vector3(-10.6, 0, -14.6),
			Vector3(10.6, 0, -14.6)]:
		_piece("pc_palm", p)
		_round_body(0.45, 1.6, p)


func _neon() -> void:
	for x in [-6.5, 6.5]:
		_piece("pc_neon_star", Vector3(x, 4.4, -HALF_DEPTH + 0.1))
	_piece("pc_neon_shoe", Vector3(-HALF_WIDTH + 0.12, 3.5, -2.0), 90.0)
	_piece("pc_neon_shoe", Vector3(HALF_WIDTH - 0.12, 3.5, 2.0), -90.0)
	_piece("pc_neon_star", Vector3(HALF_WIDTH - 0.12, 3.5, -2.0), -90.0)


func _chandeliers() -> void:
	for c: Vector3 in CHANDELIERS:
		_piece("pc_chandelier", c)


## RAINBOOM'S CABINET, from boxes and ribbons: the console and its backboard toon styled like
## the kit, the screen, the rainbow climbing it and the arch over the top lit (unshaded, so
## they glow in the hall's low light the way the bulbs do).
const RAINBOW: Array[Color] = [Color(0.93, 0.25, 0.28), Color(0.97, 0.58, 0.20),
	Color(0.98, 0.86, 0.30), Color(0.36, 0.78, 0.40), Color(0.30, 0.58, 0.95),
	Color(0.62, 0.38, 0.86)]


func _rainboom_cabinet() -> void:
	var root := Node3D.new()
	root.name = "RainboomCabinet"
	root.position = RAINBOOM_AT
	root.rotation.y = deg_to_rad(RAINBOOM_YAW)
	_pieces.add_child(root)
	var solid := Node3D.new()
	solid.name = "Body"
	root.add_child(solid)
	_cab_box(solid, Vector3(1.5, 1.1, 0.9), Vector3(0, 0.55, 0), Color(0.36, 0.16, 0.42))
	_cab_box(solid, Vector3(1.56, 0.08, 0.96), Vector3(0, 1.12, 0), Color(0.98, 0.80, 0.36))
	_cab_box(solid, Vector3(1.7, 1.7, 0.3), Vector3(0, 2.0, -0.32), Color(0.16, 0.08, 0.22))
	_cab_box(solid, Vector3(1.78, 0.08, 0.36), Vector3(0, 2.86, -0.32), Color(0.98, 0.80, 0.36))
	ToonStylerScript.style(solid, &"building")
	# The screen: a night sky with the rainbow trail climbing it to a white star.
	var screen := _glow_quad(Vector2(1.44, 1.36), Color(0.10, 0.10, 0.28))
	screen.position = Vector3(0, 2.0, -0.165)
	root.add_child(screen)
	var trail := PackedVector2Array()
	for i in 13:
		var f := float(i) / 12.0
		trail.append(Vector2(-0.6 + 1.1 * f, -0.5 + 0.95 * f * f))
	for k in RAINBOW.size():
		var band := _ribbon(trail, 0.035, Vector2(0, 0.17 - 0.035 * float(k)), RAINBOW[k])
		band.position = Vector3(0, 2.0, -0.16 + 0.002 * float(k))
		root.add_child(band)
	var star := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.07
	ball.height = 0.14
	star.mesh = ball
	star.material_override = _glow_material(Color(1.0, 0.98, 0.86), 3.0)
	star.position = Vector3(0.5, 2.0 + 0.45 + 0.02, -0.14)
	root.add_child(star)
	# The arch: six half rings over the top.
	for k in RAINBOW.size():
		var arc := PackedVector2Array()
		var r: float = 0.92 - 0.075 * float(k)
		for i in 25:
			var a := PI * float(i) / 24.0
			arc.append(Vector2(cos(a) * r, sin(a) * r))
		var ring := _ribbon(arc, 0.075, Vector2.ZERO, RAINBOW[k])
		ring.position = Vector3(0, 2.9, -0.32)
		root.add_child(ring)
	# Its name on the console front, gold on plum.
	var plate := Label3D.new()
	plate.name = "RainboomSign"
	plate.text = "RAINBOOM"
	plate.font_size = 64
	plate.pixel_size = 0.004
	plate.outline_size = 12
	plate.modulate = Color(1.0, 0.88, 0.42)
	plate.outline_modulate = Color(0.2, 0.05, 0.25)
	plate.position = Vector3(0, 0.78, 0.456)
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(plate)
	# Its own light, rainbow warm, so the corner reads from the door.
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.7, 0.9)
	lamp.light_energy = 1.4
	lamp.omni_range = 4.5
	lamp.position = Vector3(0, 2.4, 1.2)
	root.add_child(lamp)


## CLOUD DROP'S CABINET: a plum console, a tall dusk board over it with rows of little white
## cloud pegs, a gold bit on its way down, the buckets along the foot in their heat colours
## (hot at the edges, as on the screen), and a cloud on the crown. Primitives, like Rainboom's.
func _cloud_drop_cabinet() -> void:
	var root := Node3D.new()
	root.name = "CloudDropCabinet"
	root.position = CLOUD_DROP_AT
	root.rotation.y = deg_to_rad(CLOUD_DROP_YAW)
	_pieces.add_child(root)
	var solid := Node3D.new()
	solid.name = "Body"
	root.add_child(solid)
	_cab_box(solid, Vector3(1.5, 1.0, 0.8), Vector3(0, 0.5, 0), Color(0.36, 0.16, 0.42))
	_cab_box(solid, Vector3(1.56, 0.08, 0.86), Vector3(0, 1.02, 0), Color(0.98, 0.80, 0.36))
	# (Its sides stop inside the gold ones: flush with them, the two flickered. Owner, 2026-12-24.)
	_cab_box(solid, Vector3(1.58, 2.29, 0.24), Vector3(0, 2.195, -0.28), Color(0.16, 0.08, 0.22))
	for x in [-0.79, 0.79]:
		_cab_box(solid, Vector3(0.08, 2.3, 0.3), Vector3(x, 2.2, -0.26), Color(0.98, 0.80, 0.36))
	_cab_box(solid, Vector3(1.70, 0.08, 0.34), Vector3(0, 3.37, -0.26), Color(0.98, 0.80, 0.36))
	ToonStylerScript.style(solid, &"building")
	var face := _glow_quad(Vector2(1.5, 2.2), Color(0.30, 0.16, 0.50))
	face.position = Vector3(0, 2.2, -0.155)
	root.add_child(face)
	# The pegs: nine rows of soft white puffs, the board's triangle, down to the buckets.
	var puff := SphereMesh.new()
	puff.radius = 0.05
	puff.height = 0.08
	var peg_mat := _glow_material(Color(1.0, 0.98, 1.0), 1.6)
	var pitch := 0.155
	for r in 9:
		for j in r + 3:
			var x: float = (float(j) - float(r + 2) * 0.5) * pitch
			if absf(x) > 0.68:
				continue
			var peg := MeshInstance3D.new()
			peg.mesh = puff
			peg.material_override = peg_mat
			peg.scale = Vector3(1.3, 1.0, 0.8)
			peg.position = Vector3(x, 3.1 - 0.18 * float(r), -0.13)
			peg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(peg)
	# The buckets along the foot, hot at the edges.
	var heat: Array[Color] = [Color(0.96, 0.22, 0.42), Color(0.98, 0.48, 0.20),
		Color(0.98, 0.76, 0.24), Color(0.55, 0.78, 0.30), Color(0.36, 0.30, 0.62),
		Color(0.55, 0.78, 0.30), Color(0.98, 0.76, 0.24), Color(0.98, 0.48, 0.20),
		Color(0.96, 0.22, 0.42)]
	var bw: float = 1.44 / float(heat.size())
	for k in heat.size():
		var bucket := _glow_quad(Vector2(bw - 0.02, 0.18), heat[k])
		bucket.material_override = _glow_material(heat[k], 1.2)
		bucket.position = Vector3(-0.72 + bw * (float(k) + 0.5), 1.36, -0.15)
		root.add_child(bucket)
	# A gold bit on its way down, with a faint trail.
	var coin_mesh := CylinderMesh.new()
	coin_mesh.top_radius = 0.07
	coin_mesh.bottom_radius = 0.07
	coin_mesh.height = 0.03
	for k in 3:
		var coin := MeshInstance3D.new()
		coin.mesh = coin_mesh
		coin.material_override = _glow_material(Color(1.0, 0.82, 0.34), 2.2 - 0.7 * float(k))
		coin.rotation.x = PI * 0.5
		coin.scale = Vector3.ONE * (1.0 - 0.25 * float(k))
		coin.position = Vector3(0.09 - 0.05 * float(k), 2.34 + 0.12 * float(k), -0.12 - 0.002 * float(k))
		root.add_child(coin)
	# A cloud on the crown.
	var crown_mat := _glow_material(Color(1.0, 0.97, 1.0), 1.5)
	for c: Array in [[-0.34, 3.5, 0.2], [0.0, 3.58, 0.27], [0.34, 3.5, 0.2]]:
		var ball := SphereMesh.new()
		ball.radius = float(c[2])
		ball.height = float(c[2]) * 1.6
		var cloud := MeshInstance3D.new()
		cloud.mesh = ball
		cloud.material_override = crown_mat
		cloud.position = Vector3(float(c[0]), float(c[1]), -0.28)
		root.add_child(cloud)
	var plate := Label3D.new()
	plate.name = "CloudDropSign"
	plate.text = "CLOUD DROP"
	plate.font_size = 64
	plate.pixel_size = 0.0036
	plate.outline_size = 12
	plate.modulate = Color(1.0, 0.88, 0.42)
	plate.outline_modulate = Color(0.2, 0.05, 0.25)
	plate.position = Vector3(0, 0.72, 0.406)
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(plate)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.9, 0.8, 1.0)
	lamp.light_energy = 1.3
	lamp.omni_range = 4.5
	lamp.position = Vector3(0, 2.6, 1.3)
	root.add_child(lamp)


## GEM DIG'S TABLE: a planter of raked beds tipped toward her with gems shining out of it, a
## garden sign behind it, and one parasprite sitting on top. Primitives, like the two above.
func _gem_dig_cabinet() -> void:
	var root := Node3D.new()
	root.name = "GemDigCabinet"
	root.position = GEM_DIG_AT
	root.rotation.y = deg_to_rad(GEM_DIG_YAW)
	_pieces.add_child(root)
	var solid := Node3D.new()
	solid.name = "Body"
	root.add_child(solid)
	_cab_box(solid, Vector3(1.5, 0.9, 0.8), Vector3(0, 0.45, 0), Color(0.36, 0.16, 0.42))
	_cab_box(solid, Vector3(1.56, 0.08, 0.86), Vector3(0, 0.92, 0), Color(0.98, 0.80, 0.36))
	_cab_box(solid, Vector3(1.64, 1.49, 0.2), Vector3(0, 1.745, -0.34), Color(0.16, 0.08, 0.22))
	_cab_box(solid, Vector3(1.74, 0.08, 0.28), Vector3(0, 2.52, -0.34), Color(0.98, 0.80, 0.36))
	for x in [-0.83, 0.83]:
		_cab_box(solid, Vector3(0.08, 1.5, 0.26), Vector3(x, 1.75, -0.34), Color(0.98, 0.80, 0.36))
	ToonStylerScript.style(solid, &"building")
	var lawn := _glow_quad(Vector2(1.5, 1.4), Color(0.20, 0.42, 0.32))
	lawn.position = Vector3(0, 1.75, -0.235)
	root.add_child(lawn)
	var pitch := 0.27
	var gems := {1: 0, 3: 4, 7: 2, 10: 5, 13: 3, 16: 1, 19: 4, 22: 0}
	for b in 25:
		var at := Vector3((float(b % 5) - 2.0) * pitch, 1.75 + (2.0 - float(b / 5)) * pitch, -0.225)
		var bed := _glow_quad(Vector2(0.235, 0.235), Color(0.20, 0.11, 0.17) if gems.has(b) else Color(0.50, 0.31, 0.29))
		bed.position = at
		root.add_child(bed)
		if not gems.has(b):
			continue
		var stone := MeshInstance3D.new()
		var cut := SphereMesh.new()
		cut.radius = 0.08
		cut.height = 0.18
		cut.radial_segments = 6
		cut.rings = 1
		stone.mesh = cut
		stone.material_override = _glow_material(RAINBOW[int(gems[b])], 1.7)
		stone.position = at + Vector3(0, 0, 0.05)
		stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(stone)
	# The parasprite on the crown: the very one that comes in swarms.
	var sprite: MeshInstance3D = ParaspritesScript.one(5)
	sprite.position = Vector3(0, 2.80, -0.30)
	sprite.scale = Vector3.ONE * 1.4
	root.add_child(sprite)
	var plate := Label3D.new()
	plate.name = "GemDigSign"
	plate.text = "GEM DIG"
	plate.font_size = 64
	plate.pixel_size = 0.004
	plate.outline_size = 12
	plate.modulate = Color(1.0, 0.88, 0.42)
	plate.outline_modulate = Color(0.2, 0.05, 0.25)
	plate.position = Vector3(0, 0.62, 0.406)
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(plate)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.85, 1.0, 0.85)
	lamp.light_energy = 1.3
	lamp.omni_range = 4.5
	lamp.position = Vector3(0, 2.3, 1.3)
	root.add_child(lamp)


func _cab_box(parent: Node3D, size: Vector3, at: Vector3, colour: Color) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	box.material = m
	mi.mesh = box
	mi.position = at
	parent.add_child(mi)


static func _glow_material(colour: Color, energy: float = 1.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = colour
	m.emission_enabled = true
	m.emission = colour
	m.emission_energy_multiplier = energy
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _glow_quad(size: Vector2, colour: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = _glow_material(colour, 0.6)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A flat strip `width` wide along `points` (XY, metres), shifted by `offset`, in one lit colour.
static func _ribbon(points: PackedVector2Array, width: float, offset: Vector2,
		colour: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size() - 1:
		var a: Vector2 = points[i] + offset
		var b: Vector2 = points[i + 1] + offset
		var n: Vector2 = (b - a).normalized().orthogonal() * width * 0.5
		var quad := [a - n, a + n, b + n, b - n]
		for idx in [0, 1, 2, 0, 2, 3]:
			var p: Vector2 = quad[idx]
			st.add_vertex(Vector3(p.x, p.y, 0.0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _glow_material(colour)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## The unit vector a piece turned `yaw_deg` faces, in this node's XZ.
static func _facing(yaw_deg: float) -> Vector3:
	var r := deg_to_rad(yaw_deg)
	return Vector3(sin(r), 0.0, cos(r))


## THE LIGHT IS THE ROOM'S OWN. ranch.gd's sky rig puts the sun out while she is in here
## (SkyRig.set_indoors()), so these are all there is: a warm pool under every chandelier, a
## pink wash and a spot on the wheel, a cool fill along the slots, a lamp over each counter.
## No shadows on any of them; the toon bands come from the lights, the depth from the
## colours.
func _lights() -> void:
	for c: Vector3 in CHANDELIERS:
		_omni(c + Vector3(0, -2.4, 0), Color(1.0, 0.84, 0.66), 1.7, 12.0)
	_omni(Vector3(0, 4.2, -9.0), Color(1.0, 0.45, 0.75), 1.6, 9.0)
	_omni(Vector3(-9.0, 3.2, -3.4), Color(0.55, 0.8, 1.0), 1.0, 8.0)
	_omni(Vector3(8.4, 3.4, 9.4), Color(1.0, 0.86, 0.6), 1.2, 7.0)
	_omni(Vector3(8.4, 3.4, -9.6), Color(1.0, 0.86, 0.6), 1.2, 7.0)
	_omni(Vector3(0, 3.0, 13.0), Color(1.0, 0.8, 0.7), 1.0, 7.0)
	var spot := SpotLight3D.new()
	spot.name = "WheelSpot"
	spot.light_color = Color(1.0, 0.95, 0.85)
	spot.light_energy = 2.4
	spot.spot_range = 14.0
	spot.spot_angle = 24.0
	spot.shadow_enabled = false
	add_child(spot)
	spot.position = Vector3(0, HEIGHT - 0.6, -5.0)
	spot.look_at_from_position(spot.position, WHEEL_AT + Vector3(0, WHEEL_HUB, 0), Vector3.UP)


func _omni(at: Vector3, colour: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = colour
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 0.8
	l.shadow_enabled = false
	l.position = at
	add_child(l)


## Walking into the doors is leaving, the same as E at them: an Area3D just in front of the
## leaves that watches for the player only.
func _triggers() -> void:
	var area := Area3D.new()
	area.name = "ExitTrigger"
	area.collision_layer = 0
	area.collision_mask = LayersScript.PLAYER
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(2.6, 2.2, 0.8)
	shape.shape = b
	area.add_child(shape)
	area.position = EXIT_AT + Vector3(0, 1.1, -0.55)
	add_child(area)
	area.body_entered.connect(func(body: Node3D) -> void:
		if body.is_in_group(&"player"):
			exit_walked_into.emit())


## How high the cashier and the race clerk stand behind their counters.
const COUNTER_STEP := 0.45


func _step_block(top_centre: Vector3) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = Vector3(1.6, COUNTER_STEP, 2.4)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.16, 0.3)
	box.material = mat
	var m := MeshInstance3D.new()
	m.name = "CounterStep"
	m.mesh = box
	m.position = Vector3(top_centre.x, COUNTER_STEP * 0.5, top_centre.z)
	return m


## THE HOUSE STAFF AND ITS REGULARS. [where, facing (a point to look at), stock record index].
## Each: role, at, to, data, look, slot (the machine she plays, or -1).
func _cast(pony_dir: String) -> Array:
	var registry := PonyRegistryScript.new()
	registry.load_all(pony_dir)
	var palette: StockPalette = StockPaletteScript.load_stock()
	var rng := RandomNumberGenerator.new()
	rng.seed = 26102026
	var cast: Array = [
		["Cashier", CAGE_AT + Vector3(-1.0, 0, 0), CAGE_AT + Vector3(-6, 0, 0)],
		["RaceClerk", BOOTH_AT + Vector3(-1.0, 0, 0), BOOTH_AT + Vector3(-6, 0, 0)],
		["WheelHost", STAGE_AT + Vector3(3.6, 0, 2.6), STAGE_AT + Vector3(0, 0, 8)],
	]
	for t: Vector3 in TABLES:
		cast.append(["Dealer", t + Vector3(1.3, 0, 0), t + Vector3(-4, 0, 0)])
	for i: int in SLOT_TAKEN:
		var row: Array = SLOT_ROW[i]
		var at := Vector3(float(row[0]), 0.0, float(row[1]))
		cast.append(["Regular", at + _facing(float(row[2])) * 1.35, at, i])
	cast.append(["Regular", TABLES[1] + Vector3(-1.6, 0, -2.0), TABLES[1]])
	cast.append(["Regular", Vector3(-1.8, 0, 3.4), Vector3(4.0, 0, 2.6)])
	var out: Array = []
	for i in cast.size():
		var who: Array = cast[i]
		var data: PonyData = registry.by_id(StockPaletteScript.IDS[i % StockPaletteScript.IDS.size()])
		if data != null:
			out.append({"name": "%s%d" % [who[0], i], "role": who[0], "at": who[1], "to": who[2], "data": data, "seed": 7100 + i * 13,
				"look": palette.draw_look(rng) if palette != null else {}, "slot": who[3] if who.size() > 3 else -1})
	return out


func _stand_one(who: Dictionary, _i: int) -> void:
	var node: Attendant = AttendantScript.new()
	node.name = who.name
	_staff.add_child(node)
	node.position = who.at
	if who.role in ["Cashier", "RaceClerk"]:
		# Behind a 1.08 m counter a pony is only a head between the bars (item 6): she
		# serves from a step, like a bartender, and the step is a block in the counter's plum.
		node.position.y = COUNTER_STEP
		add_child(_step_block(node.position))
	var to: Vector3 = (who.to as Vector3) - (who.at as Vector3)
	to.y = 0.0
	node.dress(who.data, who.look, global_transform.basis * to.normalized())
	# NOT A STATUE (PS5 item 44): every one runs a routine on her own seeded timing; the
	# regulars at the slots also move between machines (tick_patrons()).
	var clips: Array[StringName] = [&"look", &"nod", &"talk"]
	if who.role == "Regular":
		clips = [&"look", &"nod", &"laugh", &"talk", &"shake", &"hop"]
	node.start_routine(clips, who.seed)
	if int(who.slot) >= 0:
		_regular_slot[node] = int(who.slot)


# --- the regulars react (plan 2026-12-08 C6) ------------------------------------------------------

## A win counts as big at CHEER_AT times the stake (or JACKPOT_BITS outright); a loss at
## GROAN_AT (a Rainboom boom at 3x she rode all the way, or a lost blackjack hand on the top
## stake, BIG_STAKE). Only the regulars within REACT_RANGE of her react, and the room reacts at
## most once every REACT_COOLDOWN seconds, so it is a moment and not every spin.
const CHEER_AT := 5.0
## The regulars turn and call out at CHEER_AT; the whole crowd's recorded roar is kept for this
## (N61, playtest 2026-12-21: "casino cheer happens at too many other points").
const ROAR_AT := 10.0
const GROAN_AT := 3.0
const JACKPOT_BITS := 2000
const BIG_STAKE := 200
const REACT_RANGE := 10.0
const REACT_COOLDOWN := 8.0
## What the babble says: the words only shape the syllables (Babble), nothing is shown.
const CHEERS: Array[String] = ["Woo hoo!", "Yes yes yes!", "Look at that!", "Ha! Again!"]
const GROANS: Array[String] = ["Ohhh no...", "Awww...", "Ooof.", "Not again..."]

## Seconds, for the cooldown. Real time by default (the tree is paused under a casino menu, so
## a process clock would stand still); tests hand in their own.
var clock := Callable()
var _last_react := -INF
var _babble: Node = null
var _react_rng := RandomNumberGenerator.new()


## How big a win is, in stakes: won / stake, lifted to ROAR_AT when the pot alone is a
## jackpot's worth.
static func win_size(won: int, stake: int) -> float:
	if won <= 0:
		return 0.0
	var size: float = float(won) / float(maxi(1, stake))
	if won >= JACKPOT_BITS:
		size = maxf(size, ROAR_AT)
	return size


## How big a lost hand is, on the same scale: the top stake lost is GROAN_AT.
static func loss_size(staked: int) -> float:
	return GROAN_AT * float(staked) / float(BIG_STAKE)


## Whether a `kind` moment of `size` is big enough for the room to notice.
static func is_big(kind: StringName, size: float) -> bool:
	match kind:
		&"cheer":
			return size >= CHEER_AT
		&"groan":
			return size >= GROAN_AT
	return false


func _now() -> float:
	return float(clock.call()) if clock.is_valid() else Time.get_ticks_msec() / 1000.0


## The regulars (not the staff), wherever they stand now.
func regulars() -> Array[Attendant]:
	var out: Array[Attendant] = []
	if _staff == null:
		return out
	for n: Node in _staff.get_children():
		if String(n.name).begins_with("Regular") and n is Attendant:
			out.append(n)
	return out


## THE ROOM REACTS to a `kind` (&"cheer" or &"groan") moment of `size` (see win_size() and
## loss_size()), with the player at world point `player_at`: every regular within REACT_RANGE
## turns to her and cheers (a hop, a bounce, a burst of stars) or groans (a head shake, a sag,
## a little rain cloud), and babbles. Returns how many reacted: 0 for a small moment, inside the
## cooldown, or with nobody near.
## THE JACKPOT SIGN (plan 2026-12-08 C5): over the slot wall, facing the hall, the word in
## gold and the pot in big glowing numerals. ranch.gd sets the number (set_jackpot).
const JACKPOT_AT := Vector3(-HALF_WIDTH + 0.08, 4.5, -6.2)
var _jackpot_word: Label3D
var _jackpot_pot: Label3D
var _jackpot_lamp: OmniLight3D
var _jackpot_flash := 0.0


func _build_jackpot_sign() -> void:
	var root := Node3D.new()
	root.name = "JackpotSign"
	root.position = JACKPOT_AT
	root.rotation.y = PI * 0.5
	add_child(root)
	var back := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(5.2, 1.9)
	back.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.16, 0.04, 0.2)
	back.material_override = mat
	back.position = Vector3(0, 0, -0.02)
	root.add_child(back)
	_jackpot_word = _sign_label("JACKPOT", 72, Color(1.0, 0.45, 0.85), Vector3(0, 0.55, 0))
	root.add_child(_jackpot_word)
	_jackpot_pot = _sign_label(JackpotScript.sign_text(JackpotScript.SEED), 150,
		Color(1.0, 0.86, 0.35), Vector3(0, -0.25, 0))
	root.add_child(_jackpot_pot)
	_jackpot_lamp = OmniLight3D.new()
	_jackpot_lamp.light_color = Color(1.0, 0.75, 0.45)
	_jackpot_lamp.light_energy = 1.2
	_jackpot_lamp.omni_range = 6.0
	_jackpot_lamp.position = Vector3(0, -0.6, 1.4)
	root.add_child(_jackpot_lamp)


func _sign_label(text: String, px: int, colour: Color, at: Vector3) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = px
	l.pixel_size = 0.006
	l.outline_size = 18
	l.modulate = colour
	l.outline_modulate = Color(0.25, 0.04, 0.3)
	l.position = at
	l.shaded = false
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.font = MenuStyleScript.sign_font(px <= 100)
	return l


func set_jackpot(pot: int) -> void:
	if _jackpot_pot != null:
		_jackpot_pot.text = JackpotScript.sign_text(pot)


func jackpot_text() -> String:
	return _jackpot_pot.text if _jackpot_pot != null else ""


## THE ROOM STOPS: the sign flashes and the lamp blazes for a few seconds after a jackpot.
## A tween that runs through the pause, since the slot menu pauses the world.
func flash_jackpot(seconds := 4.0) -> void:
	if _jackpot_lamp == null:
		return
	_jackpot_flash = seconds
	var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var hot := Color(1.0, 0.95, 0.5)
	var cool := Color(1.0, 0.45, 0.85)
	for i in int(seconds / 0.3):
		t.tween_callback(func() -> void:
			_jackpot_lamp.light_energy = 4.0
			_jackpot_word.modulate = hot)
		t.tween_interval(0.15)
		t.tween_callback(func() -> void:
			_jackpot_lamp.light_energy = 1.2
			_jackpot_word.modulate = cool)
		t.tween_interval(0.15)


func react(kind: StringName, size: float, player_at: Vector3) -> int:
	if not is_big(kind, size):
		return 0
	var now := _now()
	if now - _last_react < REACT_COOLDOWN:
		return 0
	var here := to_local(player_at)
	var who: Array[Attendant] = []
	for r: Attendant in regulars():
		if Vector2(r.position.x - here.x, r.position.z - here.z).length() <= REACT_RANGE:
			who.append(r)
	if who.is_empty():
		return 0
	_last_react = now
	for i in who.size():
		who[i].react(kind, here, 0.12 * float(i))
	_say(kind, size)
	return who.size()


## One voice for the room (Babble is heard only with Settings' pony chatter on); a crowd's cheer
## under it on a big win.
func _say(kind: StringName, size := 0.0) -> void:
	if _babble == null:
		_babble = BabbleScript.new()
		_babble.name = "CrowdBabble"
		_babble.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_babble)
		_react_rng.seed = 12092026
	var lines: Array[String] = CHEERS if kind == &"cheer" else GROANS
	_babble.call("set_voice", _react_rng.randf_range(1.05, 1.35) if kind == &"cheer" else
		_react_rng.randf_range(0.8, 0.95), _react_rng.randi_range(0, 2))
	_babble.call("stop")
	_babble.call("say", lines[_react_rng.randi_range(0, lines.size() - 1)])
	if kind == &"cheer" and size >= ROAR_AT and is_inside_tree():
		var sound: Node = get_node_or_null(^"/root/Sound")
		if sound != null:
			sound.call("play", &"race_cheer")
