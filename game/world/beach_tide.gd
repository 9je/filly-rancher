extends Node3D
## THE TIDE (world/tide_beach.gd; docs/AREA_BEACH.md): the one new way to play. The sea goes out and the
## flats lie bare; then it comes in. Be on something high, or it carries you back up the beach. It costs
## the ground you had made and nothing else.
##
## NO CLOCK ON THE SCREEN. What tells you: the bell buoy, which lies on its side when the sea is out and
## rings as the first water lifts it; the gulls, who are down on the sand while there is time and get up
## a little before there is not; the sound of it; and the foam, which is really where the water is.

signal turned(coming_in: bool)
signal took_her

const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")

## One round: out, bare, the gulls go up, in, high.
const OUT := 15.0
const BARE := 34.0
const IN := 24.0
const HIGH := 15.0
const WARN := 5.0
const LOW_AT := -2.95
const HIGH_AT := -0.75
## Deeper than this over her hooves and she is off them.
const FLOATS := 0.72
const BUOY := Vector2(-2.0, 128.0)

var beach: Node3D
var player: CharacterBody3D
## The sea now, in the beach's own height.
var level := HIGH_AT
## Seconds into the round.
var clock := 0.0
## Probes and scenes: hold it at 0 (out) to 1 (in). NAN: it runs.
var hold := NAN
## A scene's own sea: NAN, or a height it is going to.
var _goal := NAN
var _goal_v := 1.0
## Nopony is carried off while a scene says so.
var gentle := false
## The wall of water: its foot's z, how high its lip is. Under 0: none.
var wall_z := 1000.0
var wall_h := 0.0
var wall_level := -0.45
var carrying := false
## Where it sets her down.
var dry_z := 39.0
var _wet := HIGH_AT
var _was_out := false
var _warned := false


func setup(beach_: Node3D, player_: CharacterBody3D) -> void:
	name = "Tide"
	beach = beach_
	player = player_
	clock = OUT + BARE + IN


# --- the clock ------------------------------------------------------------------------------------

## The sea at `t` seconds into a round.
static func at_time(t: float) -> float:
	t = fposmod(t, OUT + BARE + IN + HIGH)
	if t < OUT:
		return lerpf(HIGH_AT, LOW_AT, smoothstep(0.0, 1.0, t / OUT))
	if t < OUT + BARE:
		return LOW_AT
	if t < OUT + BARE + IN:
		return lerpf(LOW_AT, HIGH_AT, smoothstep(0.0, 1.0, (t - OUT - BARE) / IN))
	return HIGH_AT


func is_out() -> bool:
	return level < LOW_AT + 0.35


func is_in() -> bool:
	return level > HIGH_AT - 0.2


## The gulls know.
func turning() -> bool:
	return is_nan(hold) and is_nan(_goal) and clock > OUT + BARE - WARN and clock < OUT + BARE + IN


## A scene moves the sea: to this height, over about these seconds, and it stays till let_run().
func go(to: float, secs: float) -> void:
	_goal = to
	_goal_v = maxf(absf(to - level) / maxf(secs, 0.01), 0.01)


## Back to its round: from high water, or from low.
func let_run(from_low := false) -> void:
	_goal = NAN
	clock = OUT if from_low else OUT + BARE + IN + HIGH - 4.0


## Somepony is where she needs to be for it: out no longer than it takes to ring the bell.
func turn_soon() -> void:
	if is_nan(hold) and is_nan(_goal) and clock > OUT and clock < OUT + BARE - WARN - 1.0:
		clock = OUT + BARE - WARN - 1.0


func going() -> bool:
	return not is_nan(_goal) and not is_equal_approx(level, _goal)


## Where the water's edge is, straight out from the camp.
func edge_z() -> float:
	var z := 30.0
	while z < 300.0 and float(beach.call("h", 9.0, z)) > level:
		z += 2.0
	return z


func depth(x: float, z: float) -> float:
	var y := level
	if wall_h > 0.0 and z > wall_z:
		y = maxf(y, wall_level)
	return y - float(beach.call("h", x, z))


func arrived(on: bool) -> void:
	set_physics_process(true)
	if on:
		# Never into rising water: she comes in as it starts to go out.
		if is_nan(_goal) and is_nan(hold):
			clock = OUT + BARE + IN + HIGH - 9.0
			level = HIGH_AT
	else:
		for a: AudioStreamPlayer in [_surf, _lap, _roar]:
			if a != null:
				a.stop()


func _physics_process(delta: float) -> void:
	if player == null or beach.get("root") == null or not bool(beach.get("inside")):
		return
	var was := level
	if not is_nan(hold):
		level = lerpf(LOW_AT, HIGH_AT, hold)
	elif not is_nan(_goal):
		level = move_toward(level, _goal, _goal_v * delta)
	else:
		clock = fposmod(clock + delta, OUT + BARE + IN + HIGH)
		var want := at_time(clock)
		level = move_toward(level, want, delta * 1.2)
		var warn := clock > OUT + BARE - WARN and clock < OUT + BARE + IN
		if warn and not _warned:
			_ring_bell()
			_gulls_up()
			turned.emit(true)
		elif clock < WARN and _warned or clock > 1.0 and clock < 1.0 + delta * 1.5:
			turned.emit(false)
		_warned = warn
	# How far up it lately was: that dries, slowly.
	_wet = maxf(level + 0.05, _wet - delta * 0.012)
	if wall_h > 0.0:
		_wet = maxf(_wet, wall_level if wall_z < 60.0 else _wet)
	_show()
	_sweep(delta)
	_move_buoy(delta, level - was)
	_move_gulls(delta)
	_hear(delta, (level - was) / maxf(delta, 0.001))


## Three who may be standing in it: x, z and how much ring they have.
var ringed: Array[Node3D] = []


func _show() -> void:
	for m: ShaderMaterial in beach.call("mats"):
		m.set_shader_parameter(&"sea", level)
		m.set_shader_parameter(&"wet_to", _wet)
		m.set_shader_parameter(&"wall", Vector4(wall_z, wall_h, wall_level, 0.0))
	var who: Array[Vector4] = []
	var all: Array[Node3D] = [player]
	all.append_array(ringed)
	for i in 4:
		if i < all.size() and is_instance_valid(all[i]) and all[i].is_visible_in_tree():
			var l: Vector3 = beach.call("local", all[i].global_position)
			who.append(Vector4(l.x, l.z, 0.62, 1.0))
		else:
			who.append(Vector4(0, 0, 0, 0))
	(beach.get("sea_mat") as ShaderMaterial).set_shader_parameter(&"who", who)
	(beach.get("river_mat") as ShaderMaterial).set_shader_parameter(&"who", who)


# --- it takes her -----------------------------------------------------------------------------------

func _sweep(delta: float) -> void:
	if carrying or gentle or Cinematic.is_playing():
		return
	var l: Vector3 = beach.call("local", player.global_position)
	if l.z < 34.0:
		return
	var y := level
	if wall_h > 0.0 and l.z > wall_z + 0.5 and l.z > 41.0:
		y = maxf(y, wall_level + 1.0)
	var deep := y - l.y
	if deep > FLOATS and (player.is_on_floor() or deep > FLOATS + 0.35):
		took_her.emit()
		if not carrying:
			carry_in()
	elif deep > 0.05 and Vector2(player.velocity.x, player.velocity.z).length() > 1.0:
		_splash_t -= delta
		if _splash_t <= 0.0 and player.is_on_floor():
			_splash_t = 0.27
			_drops(player.global_position + Vector3(0, deep, 0), 5, 1.4)
	if deep > 0.03 and l.z > 34.0:
		player.call("set_step_surface", &"hoof_water")
	else:
		player.call("set_step_surface", &"hoof_dirt")


var _splash_t := 0.0


## Up on its back and all the way in, to dry sand. It is not a punishment, it is a ride.
func carry_in(to_x := NAN) -> void:
	if carrying:
		return
	carrying = true
	var a: Vector3 = beach.call("local", player.global_position)
	var end := Vector2(clampf(a.x if is_nan(to_x) else to_x, -30.0, 24.0), dry_z)
	var secs := clampf((a.z - end.y) / 26.0, 1.3, 3.6)
	snd("splash", player.global_position, 2.0)
	snd("ride", player.global_position, 0.0)
	_drops(player.global_position + Vector3(0, 0.6, 0), 26, 3.4)
	player.velocity = Vector3.ZERO
	var k := {"t": 0.0}
	var spray := 0.0
	while k.t < 1.0:
		await get_tree().physics_frame
		if not is_inside_tree() or not is_instance_valid(player):
			return
		var d := get_physics_process_delta_time()
		k.t = minf(k.t + d / secs, 1.0)
		var u: float = k.t
		var e := u * u * (3.0 - 2.0 * u) * 0.4 + u * 0.6
		var q := Vector2(lerpf(a.x, end.x, e) + sin(u * 9.0) * 1.1 * (1.0 - u), lerpf(a.z, end.y, e))
		var on := maxf(float(beach.call("h", q.x, q.y)), level - 0.28 + 0.22 * sin(u * 17.0) + 0.5 * sin(PI * minf(u * 3.0, 1.0)) * (1.0 - u))
		on = lerpf(a.y, on, minf(u * 7.0, 1.0))
		player.call("carry_to", beach.call("place", Vector3(q.x, on, q.y)), true)
		var vis := player.get_node_or_null(^"Visuals") as Node3D
		if vis != null:
			vis.rotation.y = lerp_angle(vis.rotation.y, PI * 0.5 + sin(u * 9.0) * 0.7, 0.2)
		spray -= d
		if spray <= 0.0:
			spray = 0.09
			_drops(player.global_position + Vector3(0, 0.3, 0), 4, 2.0)
	player.call("let_go")
	player.global_position = beach.call("at", end.x, end.y, 0.12)
	player.call("reset_tick_blend")
	snd("shake", player.global_position, 0.0)
	_drops(player.global_position + Vector3(0, 0.9, 0), 18, 2.2)
	carrying = false


var _drop_mesh: SphereMesh
## Drops of it, thrown up.
func _drops(at: Vector3, n: int, up: float) -> void:
	if _drop_mesh == null:
		_drop_mesh = SphereMesh.new()
		_drop_mesh.radius = 0.07
		_drop_mesh.height = 0.14
		_drop_mesh.radial_segments = 8
		_drop_mesh.rings = 4
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.93, 0.97, 1.0)
		_drop_mesh.material = m
	var p := CPUParticles3D.new()
	p.mesh = _drop_mesh
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = n
	p.lifetime = 0.8
	p.direction = Vector3.UP
	p.spread = 48.0
	p.initial_velocity_min = up * 0.7
	p.initial_velocity_max = up * 1.5
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)


# --- the bell and the gulls --------------------------------------------------------------------------

var buoy: Node3D
var _bell: Node3D
var _tilt := 1.0
var _swing := 0.0
var _swing_v := 0.0
var _toll := 0.0


func pieces() -> Array[Callable]:
	return [_lay_buoy, _lay_gulls, _lay_sound]


func _lay_buoy() -> void:
	buoy = GameProps.make(&"bch_buoy")
	(beach.get("root") as Node3D).add_child(buoy)
	_bell = buoy.find_child("Bell", true, false)
	ringed.append(buoy)
	_move_buoy(0.0, 0.0)


func _ring_bell() -> void:
	_toll = 5.0


func _move_buoy(delta: float, _d: float) -> void:
	if buoy == null:
		return
	var bed := float(beach.call("h", BUOY.x, BUOY.y))
	var water := level if wall_h <= 0.0 or wall_z > BUOY.y else wall_level
	var up := clampf((water - bed - 0.35) / 0.35, 0.0, 1.0)
	_tilt = lerpf(_tilt, 1.0 - up, clampf(delta * 2.0, 0.0, 1.0)) if delta > 0.0 else 1.0 - up
	var t := Time.get_ticks_msec() * 0.001
	var nod := up * 0.10 * sin(t * 1.3) + (0.22 * sin(t * 4.2) * clampf(_toll / 4.0, 0.0, 1.0))
	buoy.position = Vector3(BUOY.x, maxf(water - 0.05 + 0.05 * sin(t * 1.1) * up, bed + 0.72 - 0.05 * _tilt), BUOY.y)
	buoy.rotation = Vector3(0.05 * up * sin(t * 0.9), 0.4, 0.62 * _tilt + nod)
	if _toll > 0.0:
		_toll -= delta
		_swing_v -= delta
		if _swing_v <= 0.0:
			_swing_v = 0.85
			_swing = 1.0
			snd("bell", buoy.global_position + Vector3(0, 2.2, 0), 4.0)
	elif up > 0.8:
		# And now and then, all through high water.
		_swing_v -= delta
		if _swing_v <= 0.0:
			_swing_v = 7.0
			_swing = 0.6
			snd("bell", buoy.global_position + Vector3(0, 2.2, 0), -7.0)
	_swing = move_toward(_swing, 0.0, delta * 0.7)
	if _bell != null:
		_bell.rotation.z = 0.7 * _swing * sin(t * 7.4) - 0.5 * _tilt


## Each: n, wings, home on the ground (a Vector2), state, t.
var gulls: Array[Dictionary] = []
## Where the story has laid something down: they stand about it (Vector2s).
var drawn_to: Array[Vector2] = []
const GULLS := 9


func _lay_gulls() -> void:
	for i in GULLS:
		var n := GameProps.make(&"bch_gull")
		(beach.get("root") as Node3D).add_child(n)
		n.scale = Vector3.ONE * 1.15
		gulls.append({"n": n, "l": n.find_child("WingL", true, false), "r": n.find_child("WingR", true, false),
			"up": 1.0, "fly": true, "seat": Vector2.ZERO, "ph": i * 1.7, "peck": 0.0})


func _gulls_up() -> void:
	for g in gulls:
		if not bool(g.fly):
			g.fly = true
			if randf() < 0.6:
				snd("gull_%d" % (1 + randi() % 3), (g.n as Node3D).global_position, 0.0)


func _seat(i: int) -> Vector2:
	if not drawn_to.is_empty():
		var a := drawn_to[i % drawn_to.size()]
		return a + Vector2.from_angle(i * 2.3) * (1.6 + 0.5 * (i % 3))
	return Vector2(-26.0 + 7.0 * i, 62.0 + 9.0 * ((i * 5) % 8))


func _move_gulls(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var her: Vector2 = beach.call("here")
	var down := is_out() and not turning() and wall_h <= 0.0
	for i in gulls.size():
		var g := gulls[i]
		var n: Node3D = g.n
		var seat := _seat(i)
		if bool(g.fly):
			if down and clock > OUT + 1.0 + i * 0.7 and seat.distance_to(her) > 6.0:
				g.fly = false
				g.seat = seat
		elif not down or (g.seat as Vector2).distance_to(her) < 3.4 or (g.seat as Vector2).distance_to(seat) > 9.0:
			g.fly = true
			g.up = maxf(float(g.up), 0.02)
			if randf() < 0.4:
				snd("gull_%d" % (1 + randi() % 3), n.global_position, -4.0)
		g.up = move_toward(float(g.up), 1.0 if bool(g.fly) else 0.0, delta * (0.55 if bool(g.fly) else 0.4))
		var k := smoothstep(0.0, 1.0, float(g.up))
		var ph: float = g.ph
		# In the air: a slow wheel over whatever lies there, or over the shallows.
		var c := Vector2(0.0, clampf(edge_z_soft() - 12.0, 52.0, 130.0)) if not is_out() else seat
		g.c = (g.get("c", c) as Vector2).lerp(c, clampf(delta * 0.5, 0.0, 1.0))
		var r := 8.0 + 2.2 * (i % 4)
		var w := t * (0.42 + 0.03 * (i % 3)) + ph
		var air := Vector3((g.c as Vector2).x + cos(w) * r, 6.0 + 1.3 * (i % 4) + sin(t * 0.7 + ph), (g.c as Vector2).y + sin(w) * r)
		var s: Vector2 = g.seat
		var ground := Vector3(s.x, float(beach.call("h", s.x, s.y)), s.y)
		var was := n.position
		n.position = ground.lerp(air, k) if float(g.up) < 0.999 else was.lerp(air, clampf(delta * 3.0, 0.0, 1.0))
		var d := n.position - was
		if k > 0.02 and Vector2(d.x, d.z).length() > 0.002:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.z), clampf(delta * 5.0, 0.0, 1.0))
		var glide := smoothstep(-0.3, 0.6, sin(t * 0.8 + ph * 2.0)) if k > 0.95 else 0.0
		var flap := sin(t * 13.0 + ph) * 0.75 * (1.0 - glide) + 0.12 * glide
		var spread := smoothstep(0.0, 0.10, k)
		(g.l as Node3D).rotation.z = lerpf(-1.25, flap, spread)
		(g.r as Node3D).rotation.z = lerpf(1.25, -flap, spread)
		(g.l as Node3D).scale.x = lerpf(0.42, 1.0, spread)
		(g.r as Node3D).scale.x = lerpf(0.42, 1.0, spread)
		n.rotation.z = -0.25 * k * (1.0 if k > 0.9 else 0.0)
		# On its feet: a peck, a look round.
		n.rotation.x = 0.55 * maxf(0.0, sin(t * 2.1 + ph * 3.0) - 0.75) * 4.0 * (1.0 - spread)


var _edge := 60.0
func edge_z_soft() -> float:
	if Engine.get_physics_frames() % 20 == 0:
		_edge = edge_z()
	return _edge


# --- the sound of it --------------------------------------------------------------------------------

var _surf: AudioStreamPlayer
var _lap: AudioStreamPlayer
var _roar: AudioStreamPlayer
## A scene can take it all away.
var quiet := 0.0


func _lay_sound() -> void:
	_surf = _loop("surf")
	_lap = _loop("lap")
	_roar = _loop("roar")


func _loop(id: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var path := "res://assets/audio/scenes/beach/%s.wav" % id
	if ResourceLoader.exists(path):
		var s := (load(path) as AudioStreamWAV).duplicate() as AudioStreamWAV
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
		p.stream = s
	p.volume_db = -60.0
	p.bus = &"Ambient" if AudioServer.get_bus_index(&"Ambient") >= 0 else &"Master"
	add_child(p)
	return p


## Near the edge it is loud; far out it is a hush; coming in, it has a floor under it.
func _hear(delta: float, v: float) -> void:
	if _surf == null or _surf.stream == null:
		return
	for a: AudioStreamPlayer in [_surf, _lap, _roar]:
		if not a.playing:
			a.play()
	var z: float = (beach.call("here") as Vector2).y
	var away := maxf(absf(edge_z_soft() - z) if z < edge_z_soft() else 0.0, 0.0)
	var near := 1.0 / (1.0 + away / 16.0)
	var cut := 1.0 - quiet
	var wall := 0.0 if wall_h <= 0.0 else clampf(1.0 - (wall_z - z - 4.0) / 70.0, 0.25, 1.0)
	_level(_surf, (0.16 + 0.55 * near) * cut * clampf(0.2 + z / 30.0, 0.2, 1.0), delta)
	_level(_lap, 0.5 * near * cut, delta)
	_level(_roar, maxf(0.30 * smoothstep(0.02, 0.12, v) * cut, wall), delta)


func _level(p: AudioStreamPlayer, amp: float, delta: float) -> void:
	p.volume_db = linear_to_db(maxf(move_toward(db_to_linear(p.volume_db), amp, delta * 0.7), 0.0008))


func snd(id: String, at: Vector3, db := 0.0) -> void:
	var path := ("res://assets/audio/scenes/%s.wav" if "/" in id else "res://assets/audio/scenes/beach/%s.wav") % id
	if not ResourceLoader.exists(path) or not is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = load(path)
	p.volume_db = db
	p.unit_size = 11.0
	p.max_distance = 130.0
	p.pitch_scale = randf_range(0.96, 1.05)
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()
