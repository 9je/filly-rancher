class_name RaceTrack
extends Node3D
## SIX LANES BEHIND THE SPECTRA PALACE, and the rail the player watches from.
##
## THE TRACK HAS NO OPINION ABOUT WHO WINS. game/systems/race_card.gd decides the finish
## order and hands back a finishing time per lane; this node advances one clock and puts each
## runner at elapsed over her own time down her own lane. Because those times are strictly
## ordered by the finish order, the runner who crosses first IS the winner the arithmetic
## named, and race_finished carries the card's own order rather than anything measured off
## the screen. A dropped frame cannot settle a bet.
##
## THE SIX RUNNERS ARE BUILT ONCE AND KEPT. They are RaceRunners, not ponies (see that file's
## class comment), and they stand in the paddock between races. Nothing here creates or frees
## a Pony, and the pony the player entered is in her pen the whole time.
##
## BUILT IN CODE, seated on Terrain.height_at() like the fences and the Strip's lamps, for
## the reason game/world/region_fence.gd gives: the ground does not exist when ranch.tscn is
## loaded.

const RaceCardScript := preload("res://systems/race_card.gd")
const RaceRunnerScript := preload("res://world/race_runner.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const PaintScript := preload("res://ui/casino_paint.gd")

const GameProps := preload("res://world/game_props.gd")

const RaceCrowdScript := preload("res://world/race_crowd.gd")

const LANES := 6
const LANE_WIDTH := 2.2

## Read from the card rather than declared twice: the times the card computes are this length
## over a speed, so a track of a different length would be a track the race does not fit.
const LENGTH := RaceCardScript.TRACK_LENGTH

## Vars, not consts: the RnL valley moves the Strip (configure() adds RnlLayout.STRIP_SHIFT once).
static var CENTRE := Vector2(0.0, 80.0)
static var START_X := -20.0
static var FINISH_X := 20.0

## Where a runner stands when there is no race: two metres behind the gate, in her own lane.
static var PADDOCK_X := START_X - 2.0

const RAIL_HEIGHT := 1.05
const RAIL_THICKNESS := 0.12
const RAIL_SEGMENTS := 10
const RAIL_MARGIN := 1.2
const RAIL_COLOR := Color(0.86, 0.84, 0.90)
const POST_COLOR := Color(0.96, 0.95, 0.98)
## The racing surface: groomed dirt, white lane lines, a checked finish (owner review, 2026-10-24:
## the track was the Strip's bare grey paving with dark sticks).
const DIRT_COLOR := Color(0.74, 0.55, 0.36)
const LINE_COLOR := Color(0.98, 0.97, 0.94)
const FINISH_COLOR := Color(1.00, 0.84, 0.32)

signal race_finished(order: Array, winner: int)
## The winner is over the line; the rest are still coming.
signal winner_home(winner: int)

var _ground := Callable()
var _runners: Array[RaceRunner] = []
var _built := false
var _winner_told := false
var _crowd: Node3D = null
var _running := false
var _elapsed := 0.0
var _times: Array[float] = []
var _order: Array[int] = []


static var _shifted := false


func configure(ground_sampler: Callable) -> void:
	_ground = ground_sampler
	if RnlLayout.active and not _shifted:
		_shifted = true
		var d := RnlLayout.STRIP_SHIFT
		CENTRE += Vector2(d.x, d.z)
		START_X += d.x
		FINISH_X += d.x
		PADDOCK_X += d.x


## Lay the lanes, the rails and the wire, and stand six runners in the paddock. Idempotent.
func build() -> void:
	if _built:
		return
	_built = true
	for lane in LANES:
		var runner: RaceRunner = RaceRunnerScript.new()
		runner.name = "Lane%d" % lane
		add_child(runner)
		runner.global_position = _paddock_point(lane)
		_runners.append(runner)
	_surface()
	_rail(lane_z(0) - LANE_WIDTH * 0.5 - RAIL_MARGIN, "RailSouth")
	_rail(lane_z(LANES - 1) + LANE_WIDTH * 0.5 + RAIL_MARGIN, "RailNorth")
	_wire()
	_gate_posts()
	_dressing()


## Fill the stands, but for the ponies in `away` (character ids) and the six running.
func seat_crowd(away: Array) -> void:
	if _crowd != null:
		_crowd.call("seat", away)


func runner_count() -> int:
	return _runners.size()


func runner(lane: int) -> RaceRunner:
	if lane < 0 or lane >= _runners.size():
		return null
	return _runners[lane]


func is_running() -> bool:
	return _running


func lane_z(lane: int) -> float:
	return CENTRE.y + (float(lane) - (float(LANES) - 1.0) * 0.5) * LANE_WIDTH


## A point `t` of the way down `lane`, seated on the ground. t of 0 is the gate and t of 1 is
## the wire.
func lane_point(lane: int, t: float) -> Vector3:
	var x: float = lerpf(START_X, FINISH_X, clampf(t, 0.0, 1.0))
	var z: float = lane_z(lane)
	return Vector3(x, _y(x, z), z)


## Put the field's six bodies on the six lanes. Returns how many actually got a model; fewer
## than LANES on a checkout with no converted assets, which is the documented degraded state
## and not an error.
##
## A lane's data_id is resolved through PonyInstance.resolve_data(), which reaches the hidden
## stock records as well as the named roster (game/systems/pony_registry.gd's hidden index),
## so a Company runner built on stock_bold resolves exactly as the player's own stock pony
## does.
func dress(field: Array[Dictionary], backed := RaceCardScript.PLAYER_LANE) -> int:
	var dressed := 0
	for entry in field:
		var lane: int = int(entry["lane"])
		var body: RaceRunner = runner(lane)
		if body == null:
			continue
		var data: PonyData = PonyInstanceScript.resolve_data(StringName(entry["data_id"]))
		if body.dress(data, entry["stock"] as Dictionary, String(entry["name"]), lane):
			dressed += 1
		body.set_backed(lane == backed)
		body.set_pose(_paddock_point(lane), Vector3(1.0, 0.0, 0.0), 0.0)
	return dressed


## THEY'RE OFF. `result` is what RaceCard.run() answered for this exact field. Returns false
## for a field or a result that does not describe this track, having started nothing.
func start(field: Array[Dictionary], result: Dictionary) -> bool:
	if _running or field.size() != LANES:
		return false
	var times: Array = result.get("times", [])
	var order: Array = result.get("order", [])
	if times.size() != LANES or order.size() != LANES:
		return false
	_times = []
	for t in times:
		_times.append(maxf(float(t), 0.001))
	_order = order.duplicate()
	_elapsed = 0.0
	_running = true
	_winner_told = false
	for lane in LANES:
		var body: RaceRunner = runner(lane)
		if body != null:
			body.set_pose(lane_point(lane, 0.0), Vector3(1.0, 0.0, 0.0), 0.0)
	return true


## Metres past the wire the runner placed `place` (0 the winner) pulls up in.
static func run_out(place: int) -> float:
	return 1.0 + float(LANES - 1 - clampi(place, 0, LANES - 1)) * 0.7


## Each lane's way down the track, 0 at the gate to 1 at the wire, while a race runs; empty
## when none does. The hall's tote board mirrors this (P8 item 62).
func progress() -> Array[float]:
	var out: Array[float] = []
	if not _running:
		return out
	for lane in LANES:
		out.append(clampf(_elapsed / _times[lane], 0.0, 1.0) if lane < _times.size() else 0.0)
	return out


func _process(delta: float) -> void:
	if not _running:
		return
	_elapsed += delta
	var everybody_home := true
	for lane in LANES:
		var body: RaceRunner = runner(lane)
		if body == null:
			continue
		var speed: float = LENGTH / _times[lane]
		if _elapsed < _times[lane]:
			everybody_home = false
			body.set_pose(lane_point(lane, _elapsed / _times[lane]), Vector3(1.0, 0.0, 0.0), speed)
			continue
		# PAST THE WIRE SHE EASES UP, AND SHE PULLS UP AHEAD OF EVERYONE SHE BEAT (N59: all six
		# used to freeze in a row on the line, which read as a six way tie).
		var room: float = run_out(_order.find(lane))
		var past: float = _elapsed - _times[lane]
		var left: float = exp(-speed * past / room)
		var at: Vector3 = lane_point(lane, 1.0)
		at.x += room * (1.0 - left)
		at.y = _y(at.x, at.z)
		body.set_pose(at, Vector3(1.0, 0.0, 0.0), speed * left)
		if speed * left < 0.35:
			body.rest()
	if _crowd != null:
		var lead := 0.0
		for t in progress():
			lead = maxf(lead, t)
		_crowd.call("watch", lerpf(START_X, FINISH_X, lead), lead)
	if not _winner_told and not _order.is_empty() and _elapsed >= _times[int(_order[0])]:
		_winner_told = true
		winner_home.emit(int(_order[0]))
	if everybody_home:
		for lane in LANES:
			if runner(lane) != null:
				runner(lane).rest()
		_running = false
		if _crowd != null:
			_crowd.call("race_over")
		# The card's own order, not one measured off the screen: see the class comment.
		race_finished.emit(_order.duplicate(), int(_order[0]) if not _order.is_empty() else -1)


func _paddock_point(lane: int) -> Vector3:
	var z: float = lane_z(lane)
	return Vector3(PADDOCK_X, _y(PADDOCK_X, z), z)


func _y(x: float, z: float) -> float:
	return RnlLayout.ground_y(self, _ground, x, z)


## One rail along the whole length, in segments so it follows the ground. Solid, on the PROPS
## layer, so the player leans on it rather than wandering into lane three.
## Draw-only (no colliders: the runners and the player walk the ground beneath). Every piece is
## a sheet draped over the terrain, height-sampled each metre: the Strip rises toward the
## Palace, and one flat slab sank under it along half the track.
func _surface() -> void:
	var z0 := lane_z(0) - LANE_WIDTH * 0.5 - RAIL_MARGIN
	var z1 := lane_z(LANES - 1) + LANE_WIDTH * 0.5 + RAIL_MARGIN
	var x0 := PADDOCK_X - 2.5
	var x1 := FINISH_X + 5.0
	_sheet(x0, x1, z0, z1, 0.05, DIRT_COLOR, "Dirt")
	for lane in range(1, LANES):
		var z := lane_z(lane) - LANE_WIDTH * 0.5
		_sheet(START_X, FINISH_X, z - 0.05, z + 0.05, 0.07, LINE_COLOR, "Lane%d" % lane)
	for x: float in [START_X, FINISH_X]:
		_sheet(x - 0.14, x + 0.14, z0 + RAIL_MARGIN * 0.5, z1 - RAIL_MARGIN * 0.5, 0.07, LINE_COLOR, "Line")
	# The finish, checked: two rows of squares across every lane.
	var sq := 0.5
	var n := int((z1 - z0 - RAIL_MARGIN) / sq)
	for row in 2:
		for k in n:
			if (k + row) % 2 == 0:
				var zz := z0 + RAIL_MARGIN * 0.5 + k * sq
				var xx := FINISH_X + 0.2 + row * sq
				_sheet(xx, xx + sq, zz, zz + sq, 0.08, Color(0.12, 0.1, 0.14), "Check")


func _sheet(xa: float, xb: float, za: float, zb: float, lift: float, colour: Color, part: String) -> void:
	var nx := maxi(1, int(ceil((xb - xa) / 0.6)))
	var nz := maxi(1, int(ceil((zb - za) / 0.6)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in nx:
		for j in nz:
			var xs := [lerpf(xa, xb, float(i) / nx), lerpf(xa, xb, float(i + 1) / nx)]
			var zs := [lerpf(za, zb, float(j) / nz), lerpf(za, zb, float(j + 1) / nz)]
			var p00 := Vector3(xs[0], _y(xs[0], zs[0]) + lift, zs[0])
			var p10 := Vector3(xs[1], _y(xs[1], zs[0]) + lift, zs[0])
			var p01 := Vector3(xs[0], _y(xs[0], zs[1]) + lift, zs[1])
			var p11 := Vector3(xs[1], _y(xs[1], zs[1]) + lift, zs[1])
			for v in [p00, p10, p11, p00, p11, p01]:
				st.add_vertex(v)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 0.95
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	var mi := MeshInstance3D.new()
	mi.name = part
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_transform = Transform3D.IDENTITY


func _rail(z: float, rail_name: String) -> void:
	var body := StaticBody3D.new()
	body.name = rail_name
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	add_child(body)
	var step: float = (FINISH_X - START_X) / float(RAIL_SEGMENTS)
	# Posts on the grass side, the smooth rail to the runners.
	var turn := 0.0 if z < CENTRE.y else PI
	for i in RAIL_SEGMENTS:
		var x: float = START_X + step * (float(i) + 0.5)
		var ya := _y(x - step * 0.5, z)
		var yb := _y(x + step * 0.5, z)
		var piece := GameProps.make(&"track_rail")
		piece.name = "%s_%d" % [rail_name, i]
		body.add_child(piece)
		piece.global_position = Vector3(x, (ya + yb) * 0.5, z)
		piece.rotation = Vector3(0, turn, atan2(yb - ya, step) * (1.0 if turn == 0.0 else -1.0))
		_solid(body, Vector3(step, RAIL_HEIGHT, RAIL_THICKNESS), piece.global_position + Vector3(0, RAIL_HEIGHT * 0.5, 0))


## The wire: a bright post at each end of the finish line, so the eye knows where to look.
func _wire() -> void:
	var body := StaticBody3D.new()
	body.name = "Wire"
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	add_child(body)
	for side in [-1.0, 1.0]:
		var z: float = CENTRE.y + side * (float(LANES) * LANE_WIDTH * 0.5 + RAIL_MARGIN)
		_solid(body, Vector3(0.6, 3.0, 0.6), Vector3(FINISH_X, _y(FINISH_X, z) + 1.5, z))
	var arch := GameProps.make(&"track_finish")
	body.add_child(arch)
	arch.global_position = Vector3(FINISH_X, _y(FINISH_X, CENTRE.y), CENTRE.y)
	arch.rotation.y = PI / 2.0
	# Its posts stand 16 apart; the track's are where the rails end.
	arch.scale.x = (float(LANES) * LANE_WIDTH + RAIL_MARGIN * 2.0) / 16.0


## SIX STARTING STALLS, ONE PER LANE, EACH IN ITS LANE'S COLOUR. The colour on the pony matches
## the colour on the gate she left and the colour on her card in the form guide, which is the
## whole of what the six removed nameplates were carrying. See game/world/race_runner.gd.
const STALL_BACK := 1.9


func _gate_posts() -> void:
	# One body for the six, the same shape _rail() and _wire() have: a StaticBody3D on the
	# PROPS layer with mask 0, so the player leans on a gate post rather than walking through
	# it and nothing detects anything with it.
	var body := StaticBody3D.new()
	body.name = "GatePosts"
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	add_child(body)
	for lane in LANES:
		var z: float = lane_z(lane)
		var x: float = START_X - STALL_BACK
		var stall := GameProps.make(&"track_gate")
		stall.name = "Stall%d" % lane
		body.add_child(stall)
		stall.global_position = Vector3(x, _y(x, z), z)
		stall.rotation.y = PI / 2.0
		_silks(stall, PaintScript.race_silks(lane))
		if lane == 0:
			_solid(body, Vector3(1.8, 2.2, 0.2), stall.global_position + Vector3(0, 1.1, -LANE_WIDTH * 0.5))
		_solid(body, Vector3(1.8, 2.2, 0.2), stall.global_position + Vector3(0, 1.1, LANE_WIDTH * 0.5))


## The crowd's side: two awninged stands and pennants in the six silks, along the rail away from
## the Palace.
func _dressing() -> void:
	var body := StaticBody3D.new()
	body.name = "Stands"
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	add_child(body)
	var rail := lane_z(LANES - 1) + LANE_WIDTH * 0.5 + RAIL_MARGIN
	_crowd = RaceCrowdScript.new()
	_crowd.name = "Crowd"
	add_child(_crowd)
	for k in 2:
		var x := lerpf(START_X, FINISH_X, [0.55, 0.8][k])
		var z := rail + 4.6
		var stand := GameProps.make(&"track_stand")
		body.add_child(stand)
		stand.global_position = Vector3(x, _y(x, z), z)
		stand.rotation.y = PI
		_crowd.call("add_stand", stand)
		_solid(body, Vector3(6.0, 1.4, 2.9), stand.global_position + Vector3(0, 0.7, 0))
	for lane in LANES:
		var x := lerpf(START_X, FINISH_X, 0.02 + 0.07 * lane)
		var z := rail + 1.1
		var flag := GameProps.make(&"track_flag")
		body.add_child(flag)
		flag.global_position = Vector3(x, _y(x, z), z)
		_silks(flag, PaintScript.race_silks(lane))


static func _silks(n: Node3D, c: Color) -> void:
	GameProps.tint(n, c, 0.0)


## Something to bump into, with nothing drawn: the models above are the look.
func _solid(parent: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var c := CollisionShape3D.new()
	c.shape = shape
	parent.add_child(c)
	c.global_position = at
