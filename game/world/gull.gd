extends Node3D
## A GULL THAT FLIES (owner 2026-12-24: "the seagull you follow has shitty animations sound and movement"). It was slid
## from place to place with two stiff boards going up and down at one rate. Now it has a speed and a heading, and can
## only turn and climb so fast: it wheels, it leans into the turn, it beats when it has to and glides when it need not,
## and it comes down along a curve, feet out, wings up, and shuts them.
##
## Whoever owns it says where: go(point, speed), wheel(middle, radius), land(spot), up(). Then step(delta), each frame.
## Model: critter_gull.glb (tools/blender_props/build_critters.py), facing -Z. Sounds: tools/cut_gull_sounds.py.

const MODEL := preload("res://assets/models/critter_gull.glb")

enum { FLY, LAND, STAND }

const TURN := 2.1
const TURN_EASE := 4.5
const CLIMB := 3.0
const EASE := 1.75

## How high the ground is: func(x, z) -> float.
var ground: Callable
## func(id, at, db).
var snd: Callable
var state := FLY
var vel := Vector3.ZERO
## Where whoever leads it wants it looking, when it stands (INF: about).
var look := Vector3.INF
## Wing beats are heard from this near.
var ears := Vector3.INF

var _p := {}
var _yaw := 0.0
var _turn := 0.0
var _bank := 0.0
var _pitch := 0.0
var _goal := Vector3.ZERO
var _want_v := 7.0
var _wheel_r := 0.0
var _wheel_way := 1.0
var _phase := 0.0
var _power := 1.0
var _bout := 1.5
var _beats := true
var _open := 1.0
var _legs := 0.0
var _flare := 0.0
var _curve: Array[Vector3] = []
var _u := 0.0
var _secs := 1.0
var _t := 0.0
var _head := Vector3.ZERO
var _head_to := Vector3.ZERO
var _idle := 1.0
var _peck := 0.0
var _call := 0.0
var _voice := ""
var _last_beat := 0
var _lift := 0.0
var _rng := RandomNumberGenerator.new()


func setup(ground_: Callable, snd_: Callable, size: float) -> void:
	ground = ground_
	snd = snd_
	_rng.seed = get_instance_id()
	_t = _rng.randf() * 10.0
	_phase = _rng.randf() * TAU
	_wheel_way = 1.0 if _rng.randf() < 0.5 else -1.0
	var m := MODEL.instantiate() as Node3D
	add_child(m)
	m.scale = Vector3.ONE * size
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
			# (Plain white reads gray under the toon light.)
			if src != null and src.resource_name in ["m_body", "m_belly", "m_tail"]:
				var w := src.duplicate() as StandardMaterial3D
				w.emission_enabled = true
				w.emission = src.albedo_color
				w.emission_energy_multiplier = 0.16
				mi.set_surface_override_material(i, w)
	ToonStyler.style(m, &"critter", {})
	for n: String in ["Body", "Head", "Tail", "ArmL", "ArmR", "HandL", "HandR", "FoldL", "FoldR", "LegL", "LegR"]:
		_p[n] = m.find_child(n, true, false)
	_p["m"] = m
	# The hand hangs on the arm, whatever the arm does.
	for s: String in ["L", "R"]:
		(_p["Hand" + s] as Node3D).reparent(_p["Arm" + s], true)
	for n: String in ["Head", "Tail", "ArmL", "ArmR", "FoldL", "FoldR"]:
		(_p[n] as Node3D).reparent(_p["Body"], true)


## The head, for a hat (its origin is the neck).
func head() -> Node3D:
	return _p["Head"]


func start(at: Vector3, yaw: float) -> void:
	global_position = at
	_yaw = yaw
	vel = _fwd() * 6.0


func is_down() -> bool:
	return state == STAND


func go(to: Vector3, speed := 7.0) -> void:
	_goal = to
	_want_v = speed
	_wheel_r = 0.0
	if state == STAND:
		up()


## Round and round a place, this wide, this high.
func wheel(mid: Vector3, r: float, speed := 6.0) -> void:
	go(mid, speed)
	_wheel_r = r


func up() -> void:
	if state != STAND:
		return
	state = FLY
	_beats = true
	_bout = 1.6
	_phase = PI * 0.5
	_last_beat = -1
	vel = _fwd() * 1.6 + Vector3(0, 2.4, 0)


## Down to this spot on the ground, from wherever it is.
func land(spot: Vector3) -> void:
	if state != FLY:
		return
	var a := global_position
	var flat := (spot - a) * Vector3(1, 0, 1)
	var far := maxf(flat.length(), 0.5)
	var into := (flat / far).lerp(_fwd(), clampf(1.2 - far / 9.0, 0.0, 0.8)).normalized()
	_secs = maxf(1.1, (far * 1.12 + absf(a.y - spot.y)) / maxf(vel.length() * 0.5, 2.4))
	# In on the way it is already going, out of it low and slow.
	_curve = [a, a + vel * _secs / (3.0 * EASE), spot - into * minf(far * 0.3, 1.5) + Vector3(0, 0.55, 0), spot]
	_u = 0.0
	state = LAND


func call_out(id: String, db := 0.0) -> void:
	_call = 1.0
	_voice = id
	if snd.is_valid():
		snd.call(id, global_position, db)


func _fwd() -> Vector3:
	return Vector3(-sin(_yaw), 0, -cos(_yaw))


func step(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	var y0 := _yaw
	match state:
		FLY:
			_fly(delta)
		LAND:
			_come_down(delta)
		STAND:
			_stand(delta)
	var turn := wrapf(_yaw - y0, -PI, PI) / maxf(delta, 0.0001)
	var lean := clampf(atan(Vector2(vel.x, vel.z).length() * turn / 9.8) * 1.15, -0.85, 0.85) if state != STAND else 0.0
	_bank = lerpf(_bank, lean, 1.0 - exp(-5.0 * delta))
	_pose(delta)


func _fly(delta: float) -> void:
	var at := global_position
	var to := _goal
	if _wheel_r > 0.0:
		# A point a little ahead on the ring.
		var o := (at - _goal) * Vector3(1, 0, 1)
		var a := atan2(o.x, o.z) + _wheel_way * 0.7
		to = _goal + Vector3(sin(a), 0, cos(a)) * _wheel_r
	var d := (to - at) * Vector3(1, 0, 1)
	var speed := Vector2(vel.x, vel.z).length()
	if d.length() > 0.3:
		var off := wrapf(atan2(-d.x, -d.z) - _yaw, -PI, PI)
		_turn = lerpf(_turn, clampf(off * 2.2, -TURN, TURN), 1.0 - exp(-TURN_EASE * delta))
	_yaw += _turn * delta
	# Slower round a tight corner; never so slow it hangs there.
	var want := _want_v * (1.0 - 0.4 * absf(_turn) / TURN)
	speed = move_toward(speed, want, (4.5 if want > speed else 2.5) * delta)
	# Over what stands in the way.
	_lift = move_toward(_lift, 3.0 if _blocked() else 0.0, (7.0 if _blocked_was else 1.2) * delta)
	var floor_y := _under(at + _fwd() * 2.0) + 1.5
	var high := maxf(to.y, floor_y) + _lift
	var climb := clampf((high - at.y) * 1.1, -CLIMB * 0.8, CLIMB)
	vel.y = lerpf(vel.y, climb, 1.0 - exp(-2.6 * delta))
	var f := _fwd() * speed
	vel.x = f.x
	vel.z = f.z
	global_position = at + vel * delta
	global_position.y = maxf(global_position.y, _under(global_position) + minf(0.9, at.y - _under(at) + 2.0 * delta))
	_flare = move_toward(_flare, 0.0, delta * 1.5)
	_open = move_toward(_open, 1.0, delta * 5.0)
	_legs = move_toward(_legs, 0.0, delta * 1.6)
	# BEATS AND GLIDES: a few beats, then the wings out. It has to work to climb, and when it is slow.
	_bout -= delta
	var work := vel.y > 0.8 or speed < 3.8
	if _bout <= 0.0:
		_beats = not _beats
		_bout = _rng.randf_range(1.1, 2.0) if _beats else _rng.randf_range(0.9, 2.2)
	_power = move_toward(_power, (1.0 if work else 0.72) if _beats or work else 0.0, delta * 3.2)


var _blocked_was := false
var _look_t := 0.0
func _blocked() -> bool:
	# (A few times a second is enough.)
	if _t < _look_t:
		return _blocked_was
	_look_t = _t + 0.12
	_blocked_was = false
	if is_inside_tree() and get_world_3d() != null:
		var from := global_position - Vector3(0, 0.3, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + _fwd() * 2.6, CollisionLayers.PROPS | CollisionLayers.WORLD)
		_blocked_was = not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	return _blocked_was


func _under(p: Vector3) -> float:
	return float(ground.call(p.x, p.z)) if ground.is_valid() else 0.0


func _come_down(delta: float) -> void:
	var was := global_position
	_u = minf(_u + delta / _secs, 1.0)
	# Quick, then slower and slower: the wings take the way off it.
	var s := 1.0 - pow(1.0 - _u, EASE)
	global_position = _curve[0].bezier_interpolate(_curve[1], _curve[2], _curve[3], s)
	global_position.y = maxf(global_position.y, _under(global_position) + 0.02 * (1.0 - _u))
	vel = (global_position - was) / maxf(delta, 0.0001)
	var h := Vector2(vel.x, vel.z)
	if h.length() > 0.5:
		_yaw += clampf(wrapf(atan2(-h.x, -h.y) - _yaw, -PI, PI), -2.6 * delta, 2.6 * delta)
	_flare = smoothstep(0.38, 0.62, _u) * (1.0 - smoothstep(0.88, 1.0, _u))
	_legs = smoothstep(0.35, 0.7, _u)
	_power = move_toward(_power, 1.0 if _u > 0.5 else 0.0, delta * 4.0)
	if _u >= 1.0:
		global_position = _curve[3]
		vel = Vector3.ZERO
		_turn = 0.0
		_idle = 0.5
		state = STAND


func _stand(delta: float) -> void:
	_open = move_toward(_open, 0.0, delta * 2.3)
	_power = move_toward(_power, 0.0, delta * 5.0)
	_flare = move_toward(_flare, 0.0, delta * 3.0)
	_legs = 1.0
	# Its feet come round only when its head has gone as far as it goes.
	if look != Vector3.INF:
		var d := look - global_position
		var off := wrapf(atan2(-d.x, -d.z) - _yaw, -PI, PI)
		_turn = lerpf(_turn, clampf(off * 3.0, -2.2, 2.2) if absf(off) > 0.5 or absf(_turn) > 0.25 else 0.0, 1.0 - exp(-8.0 * delta))
		_yaw += _turn * delta
	_idle -= delta
	if _idle <= 0.0:
		_idle = _rng.randf_range(0.7, 2.4)
		var side := 0.0
		if look != Vector3.INF:
			var d := look - global_position
			side = clampf(wrapf(atan2(-d.x, -d.z) - _yaw, -PI, PI), -1.1, 1.1)
		# A quick look, one eye and then the other.
		_head_to = Vector3(_rng.randf_range(-0.12, 0.2), side + _rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.22, 0.22))
		if look == Vector3.INF and _rng.randf() < 0.35:
			_peck = 1.0


func _pose(delta: float) -> void:
	# The down stroke is the quick one.
	var hz := lerpf(2.7, 4.4, clampf(_flare + (1.0 if vel.y > 1.4 else 0.0) + (1.0 if state != STAND and vel.length() < 3.0 else 0.0), 0.0, 1.0))
	if _power > 0.01:
		_phase += TAU * hz * delta
	var ph := _phase + 0.32 * sin(_phase)
	var arm := 0.13 + sin(ph) * 0.62 * _power
	# THE TIP COMES AFTER: a sixth of a beat late, bent under on the way up, flat on the way down.
	var tip := -0.10 - 0.07 * (1.0 - _power) + sin(ph - 1.05) * 0.52 * _power
	var rising := cos(ph) * _power
	var sweep := 0.10 + 0.20 * maxf(rising, 0.0) + 0.10 * (1.0 - _power)
	var twist := -0.16 * cos(ph) * _power + 0.38 * _flare
	var gust := 0.03 * sin(_t * 2.3) * (1.0 - _power)
	var shut := smoothstep(0.0, 1.0, 1.0 - _open)
	for s: String in ["L", "R"]:
		var k := 1.0 if s == "R" else -1.0
		var a := _p["Arm" + s] as Node3D
		var h := _p["Hand" + s] as Node3D
		a.rotation = Vector3(twist, -k * (sweep + 1.05 * shut), k * (lerpf(arm + 0.25 * _flare + gust * k, 0.0, shut)))
		h.rotation = Vector3(0, k * (2.5 * shut) - k * 0.22 * maxf(rising, 0.0), k * lerpf(tip, 0.0, shut))
		a.scale = Vector3.ONE * lerpf(1.0, 0.55, smoothstep(0.5, 1.0, shut))
		a.visible = shut < 0.86
		(_p["Fold" + s] as Node3D).visible = shut >= 0.7
		# Feet: straight back under the tail in the air, forward and wide to land.
		(_p["Leg" + s] as Node3D).rotation = Vector3(lerpf(-1.75, 0.55 * _flare, _legs), 0, 0)
	if _power > 0.3 and int(floorf((_phase - PI * 0.5) / TAU)) != _last_beat:
		_last_beat = int(floorf((_phase - PI * 0.5) / TAU))
		# Heard getting up and coming down; going over, hardly.
		if snd.is_valid() and ears != Vector3.INF and ears.distance_to(global_position) < 16.0:
			snd.call("wing_%d" % _rng.randi_range(1, 4), global_position, -7.0 if hz > 3.6 else -17.0)
	var speed := vel.length()
	var climb := asin(clampf(vel.y / maxf(speed, 1.0), -0.9, 0.9)) if state != STAND else 0.0
	_pitch = lerpf(_pitch, climb * 0.55 * (1.0 - _flare) + 0.8 * _flare, 1.0 - exp(-6.0 * delta))
	var m := _p["m"] as Node3D
	var body := _p["Body"] as Node3D
	global_rotation = Vector3(0, _yaw, 0)
	# (About its middle, which is over its feet.)
	var mid := Vector3(0, 0.29, 0) * m.scale.x
	m.basis = Basis.from_euler(Vector3(_pitch, 0, _bank)).scaled(Vector3.ONE * m.scale.x)
	m.position = mid - m.basis * Vector3(0, 0.29, 0)
	# Down go the wings, up goes the bird.
	m.position.y -= arm * 0.075 * _power * m.scale.x
	# The head stays level while all that goes on under it.
	_peck = maxf(0.0, _peck - delta * 1.5)
	_call = maxf(0.0, _call - delta * (0.42 if _voice in ["gull_3", "gull_4"] else 0.9))
	var out := Vector3(-_pitch * 0.8, _turn * 0.22, -_bank * 0.65)
	if state == STAND:
		out = _head_to * (1.0 - minf(_peck * 4.0, 1.0)) - Vector3(1.15 * sin(clampf(_peck * 1.3, 0.0, 1.0) * PI), 0, 0)
	var cry := sin(clampf(_call * 1.2, 0.0, 1.0) * PI)
	out.x += 0.42 * cry + 0.10 * cry * sin(_t * 26.0)
	_head = _head.lerp(out, 1.0 - exp(-(16.0 if state == STAND else 9.0) * delta))
	(_p["Head"] as Node3D).rotation = _head
	body.rotation.x = -0.55 * sin(clampf(_peck * 1.3, 0.0, 1.0) * PI) if state == STAND else 0.0
	body.position.y = 0.29 * (1.0 - cos(body.rotation.x)) if state == STAND else 0.0
	(_p["Tail"] as Node3D).rotation = Vector3(-0.35 * _flare - 0.06 * _power * sin(ph + 0.6), 0, _bank * 0.35)
	(_p["Tail"] as Node3D).scale = Vector3(1.0 + 0.7 * _flare + 0.25 * absf(_turn), 1, 1)
