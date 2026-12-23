extends Node3D
## A TIMBERWOLF (docs/AREA_EVERFREE.md): a heap of dead branches that hears you.
##
## wake runs 0 to 1. Run, gallop, jump or splash near it and it climbs; walk softly or stand and it
## falls. The heap shows it: twigs tremble, a leg stands up, the back, the head, and last the eyes.
## At 1 it is up and comes for you. It hears; it does not see. Stand quite still and it loses you,
## casts about, and comes apart. Reach you and `caught` is sent: it has you by the scruff.

signal caught
signal rose

## What she is standing on, set by the place (everfree_story.gd): leaves and water are loud however
## softly she goes (above 0, how loud), a lily pad is quiet however hard she lands (-1).
static var underhoof := 0.0

const GameProps := preload("res://world/game_props.gd")
const TuningScript := preload("res://systems/tuning.gd")
enum { HEAP, UP, SEEK, FALL, GONE }
const HEARS := 11.0
const REACH := 1.5
## The order it puts itself together in.
const ORDER: Array[String] = ["ShinBL", "LegBL", "ShinBR", "LegBR", "Hip", "ShinFL", "LegFL", "ShinFR", "LegFR", "Belly", "Chest", "Tail", "Neck", "Head", "Jaw", "Eyes"]

var player: CharacterBody3D
var ground: Callable
var state := HEAP
var wake := 0.0
var home := Vector3.ZERO
## Set false once the wood is safe.
var hears := true
## A hunt: it is not listening any more, it is coming. Set by the bridge.
var hunting := false
## Where to put its feet next on the way to her (the bridge is narrow); empty: straight at her.
var steer: Callable
var parts := {}
var _stand := {}
var _heap := {}
var _quiet := 0.0
var _chase := 0.0
var _stride := 0.0
var pace := 1.0
var _speed := 0.0
var _rattle := 0.0
var _was_air := false
var _hop_left := 0.0
var _shake := 0.0
var _t := 0.0


func setup(player_: CharacterBody3D, ground_: Callable, at: Vector3, seed_: int) -> void:
	player = player_
	ground = ground_
	home = at
	global_position = at
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	rotation.y = rng.randf() * TAU
	var m := GameProps.make(&"ef_wolf")
	add_child(m)
	for id in ORDER:
		var n := m.find_child(id, true, false) as Node3D
		parts[id] = n
		_stand[id] = n.transform
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.95
		_heap[id] = Transform3D(Basis.from_euler(Vector3(rng.randf_range(1.1, 1.9) * (1 if rng.randf() < 0.5 else -1), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))),
			Vector3(cos(a) * r, rng.randf_range(0.12, 0.45), sin(a) * r))
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
			mi.visibility_range_end = 70.0
	_pose()


## How loud she is: 0 still or softly, 1 at a run, more at a gallop.
func _noise(delta: float) -> float:
	var v := Vector2(player.velocity.x, player.velocity.z).length()
	var air := not player.is_on_floor()
	if _was_air and not air:
		_hop_left = 0.35
	_was_air = air
	_hop_left = maxf(0.0, _hop_left - delta)
	var n := 0.0
	if v > 0.5 and not bool(player.call("is_sneaking")):
		n = clampf(v / 6.0, 0.35, 1.0) * (1.6 if bool(player.call("is_sprinting")) else 1.0)
	if _hop_left > 0.0:
		n = maxf(n, 1.5)
	if underhoof < 0.0:
		return 0.0
	if underhoof > 0.0 and v > 0.3 and not air:
		n = maxf(n, underhoof)
	return n


func _physics_process(delta: float) -> void:
	if player == null:
		return
	var d := player.global_position - global_position
	var far := Vector2(d.x, d.z).length()
	if far > 60.0 and state == HEAP:
		return
	_t += delta
	var n := _noise(delta) if hears and not Cinematic.is_playing() else 0.0
	_quiet = _quiet + delta if n <= 0.0 else 0.0
	match state:
		HEAP:
			var was := wake
			if n > 0.0 and far < HEARS:
				wake += n * (1.0 - far / HEARS) * 0.85 * delta
			else:
				wake -= 0.4 * delta
			wake = clampf(wake, 0.0, 1.0)
			_shake = lerpf(_shake, 1.0 if wake > was else 0.0, delta * 6.0)
			_clatter(delta, wake > was, was)
			if wake >= 1.0:
				state = UP
				_chase = 0.0
				rose.emit()
				_cry("howl", -2.0)
			_pose()
		UP:
			_chase += delta
			var run := TuningScript.f(&"player.run_speed")
			var to := Vector3(d.x, 0, d.z)
			if steer.is_valid():
				to = (steer.call(global_position) as Vector3) - global_position
				to.y = 0.0
			to = to.normalized()
			if _chase < 0.45:
				_speed = 0.0
			else:
				_speed = lerpf(_speed, run * (pace if hunting else 1.1), delta * 3.0)
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(delta * 6.0, 0.0, 1.0))
			_go(delta)
			if far < REACH:
				state = FALL
				caught.emit()
			elif not hunting and (_quiet > 0.8 and far > REACH + 0.3 or _chase > 9.0 or far > 26.0 or home.distance_to(global_position) > 34.0):
				state = SEEK
				_chase = 0.0
		SEEK:
			# Where did you go?
			_chase += delta
			_speed = lerpf(_speed, 0.0, delta * 5.0)
			_go(delta)
			(parts["Head"] as Node3D).rotation.y = sin(_chase * 3.2) * 0.6
			(parts["Eyes"] as Node3D).rotation.y = sin(_chase * 3.2) * 0.6
			if n > 0.0 and far < 14.0 and _chase > 0.4:
				state = UP
				_chase = 0.45
			elif _chase > 2.3:
				state = FALL
				_cry("fall", 0.0)
		FALL:
			wake = maxf(0.0, wake - 1.7 * delta)
			_shake = 0.0
			_pose()
			if wake <= 0.0:
				state = HEAP


## Up, now, whatever she does.
func hunt(pace_: float) -> void:
	hunting = true
	pace = pace_
	wake = 1.0
	state = UP
	_chase = 0.0
	_cry("rise", 2.0)


## Flung off the bridge, in pieces.
func fling() -> void:
	state = GONE
	hunting = false
	_cry("fall", 3.0)
	for id in ORDER:
		var n: Node3D = parts[id]
		var tw := n.create_tween().set_parallel()
		var side := randf_range(-1.0, 1.0)
		tw.tween_property(n, "position", n.position + Vector3(side * 5.0, -26.0, randf_range(-4.0, 4.0)), 2.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_property(n, "rotation", n.rotation + Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), 2.1)
	create_tween().tween_callback(func() -> void: visible = false).set_delay(2.2)


## Straight back to where it lay.
func reset() -> void:
	hunting = false
	state = HEAP
	wake = 0.0
	_speed = 0.0
	_quiet = 0.0
	global_position = home
	_pose()


## A stir, from something small going by.
func stir(to: float) -> void:
	if state == HEAP:
		wake = maxf(wake, to)
		_shake = 1.0
		_wood(1.3, -6.0)


func _go(delta: float) -> void:
	var f := global_basis.z
	var p := global_position + f * _speed * delta
	p.y = float(ground.call(p.x, p.z))
	if absf(p.y - global_position.y) < 0.9:
		global_position = p
	_stride += _speed * delta * 1.5
	_pose()


## Every stick where wake says it is.
func _pose() -> void:
	var k := ORDER.size()
	var moving := state == UP or state == SEEK
	for i in k:
		var id := ORDER[i]
		var n: Node3D = parts[id]
		var u := clampf((wake * 1.25 - float(i) / k * 0.95) / 0.3, 0.0, 1.0)
		u = u * u * (3.0 - 2.0 * u)
		var a: Transform3D = _heap[id]
		var b: Transform3D = _stand[id]
		if moving:
			b = _gait(id, b)
		var t := a.interpolate_with(b, u)
		t.origin.y += sin(PI * u) * 0.35
		if _shake > 0.02 and not moving:
			var j := _shake * 0.03 * (0.4 + wake)
			t.origin += Vector3(sin(_t * 47.0 + i * 3.1), sin(_t * 53.0 + i), sin(_t * 41.0 + i * 2.2)) * j
			t.basis = t.basis.rotated(Vector3.UP, sin(_t * 39.0 + i * 1.7) * j * 2.0)
		n.transform = t
		if id == "Eyes":
			n.visible = wake > 0.82


func _gait(id: String, b: Transform3D) -> Transform3D:
	var bob := absf(sin(_stride)) * 0.12 * clampf(_speed / 5.0, 0.0, 1.0)
	b.origin.y += bob
	var amp := 0.75 * clampf(_speed / 5.0, 0.0, 1.0)
	for leg: String in ["FL", "FR", "BL", "BR"]:
		if not id.ends_with(leg):
			continue
		# A bound: front pair together, back pair after.
		var ph := _stride + (0.0 if leg[0] == "F" else 2.2) + (0.35 if leg[1] == "L" else 0.0)
		var s := sin(ph) * amp
		var hip: Vector3 = (_stand["Leg" + leg] as Transform3D).origin + Vector3(0, bob, 0)
		if id.begins_with("Leg"):
			return Transform3D(Basis(Vector3.RIGHT, -s), hip)
		var knee: Vector3 = (_stand["Shin" + leg] as Transform3D).origin + Vector3(0, bob, 0) - hip
		var fold := maxf(0.0, cos(ph)) * amp * 1.1
		return Transform3D(Basis(Vector3.RIGHT, -s + fold), hip + Basis(Vector3.RIGHT, -s) * knee)
	if id in ["Head", "Neck", "Jaw", "Eyes"]:
		b.origin.z += 0.05 * sin(_stride)
		if id == "Jaw":
			b.basis = Basis(Vector3.RIGHT, 0.35 + 0.15 * sin(_t * 9.0))
	return b


# --- its sound: dry wood ---------------------------------------------------------------------

func _clatter(delta: float, rising: bool, was: float) -> void:
	_rattle -= delta
	if rising and wake > 0.06 and _rattle <= 0.0:
		_rattle = lerpf(0.34, 0.09, wake)
		_wood(randf_range(1.2, 1.9) - wake * 0.5, lerpf(-14.0, -3.0, wake))
	if wake > 0.55 and was <= 0.55:
		_cry("rise", 0.0)


func _wood(pitch: float, db: float) -> void:
	_sound("world/hoof_wood_%d" % (1 + randi() % 4), pitch, db)


func _cry(id: String, db: float) -> void:
	_sound("scenes/everfree/" + id, randf_range(0.92, 1.08), db)


func _sound(id: String, pitch: float, db: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://assets/audio/%s.wav" % id)
	p.pitch_scale = maxf(0.2, pitch)
	p.volume_db = db
	p.unit_size = 7.0
	p.max_distance = 45.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = global_position + Vector3(0, 0.8, 0)
	p.finished.connect(p.queue_free)
	p.play()
