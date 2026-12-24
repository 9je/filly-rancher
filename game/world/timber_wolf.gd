extends Node3D
## A TIMBERWOLF (docs/AREA_EVERFREE.md): a heap of dead branches that hears you.
##
## wake runs 0 to 1. Run, gallop, jump or splash near it and it climbs; walk softly or stand and it
## falls. The heap shows it: twigs tremble, a leg stands up, the back, the head, and last the eyes.
## At 1 it is up, and a second later it comes for you, no faster than you run. It hears; it does not
## see. Stand still and it slows, noses about, and comes apart; run and you leave it behind. Reach
## you while you are moving and `caught` is sent: it has you by the scruff. One comes at a time.

signal caught
signal rose
## It has heard you and is only a heap yet: the warning.
signal stirred

## What she is standing on, set by the place (everfree_story.gd): leaves and water are loud however
## softly she goes (above 0, how loud), a lily pad is quiet however hard she lands (-1).
static var underhoof := 0.0

const GameProps := preload("res://world/game_props.gd")
const TuningScript := preload("res://systems/tuning.gd")
enum { HEAP, UP, SEEK, FALL, GONE }
## Runs over a heap at full tilt and it is most of the way up, no further: dawdling there wakes it.
const HEARS := 8.0
const WAKES := 0.58
const SETTLES := 0.4
const LANDING := 1.0
## Its bite is where its head is: this near to the line from its middle to its mouth, no wider.
const MOUTH := 1.7
const REACH := 0.75
## Up on its feet, head down, before it moves.
const WINDUP := 1.0
## Of her run (not her sprint): run and it stays on your heels, dawdle or turn back and it has you.
const CHASE := 1.0
## You are still: it comes on at a prowl, and never nearer than its nose.
const PROWL := 1.2
const NOSE := 2.8
const LOSES := 0.7
const CHASE_FOR := 7.0
const LEASH := 22.0
const GIVES_UP := 16.0
## Before it can wake again.
const RESTS := 4.0
const EYES_AT := 0.25

## The one that is after you, if any.
static var chaser: Node3D = null
static var _glow: StandardMaterial3D = null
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
## Not a heap: whole, lying asleep with its head on the ground, by her fire (everfree_story.gd).
var dozes := false
var _doze_yaw := 0.0
## Its front foot held up, 0 to 1: there is something in it (everfree_after.gd).
var paw := 0.0
var _quiet := 0.0
var _chase := 0.0
## Seconds of chase it has left, over its short stops to listen.
var _breath := CHASE_FOR
var _rest := 0.0
var _heard_again := 0.0
var _look := 0.0
var _low := 0.0
var _open := 0.0
var _wag := 0.0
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
		_heap[id] = _lies(id, rng)
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
			mi.visibility_range_end = 70.0
			if id == "Eyes":
				mi.material_override = _eye_glow()
				for s: float in [-1.0, 1.0]:
					var halo := MeshInstance3D.new()
					halo.mesh = _halo_quad()
					halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					halo.visibility_range_end = 70.0
					n.add_child(halo)
					halo.position = Vector3(s * 0.2, 0.17, 0.33)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pose()


## Where a piece lies in the heap: the big logs flat at the bottom, the legs fallen across them, the
## head face down in the middle where it does not show.
static func _lies(id: String, rng: RandomNumberGenerator) -> Transform3D:
	var a := rng.randf() * TAU
	var r := rng.randf_range(0.35, 0.75)
	var flat := rng.randf_range(-0.22, 0.22)
	var y := 0.3
	match id:
		"Chest":
			r = 0.25
			y = 0.32
		"Hip", "Belly":
			r = 0.7
			y = 0.26
		"Head", "Jaw":
			r = 0.15
			y = 0.2
			flat = 1.0
		"Neck", "Tail":
			y = 0.5
		_:
			# A leg hangs down from its joint: tipped over, it lies along.
			flat += 1.45
			y = rng.randf_range(0.2, 0.75)
	return Transform3D(Basis.from_euler(Vector3(flat, rng.randf() * TAU, rng.randf_range(-0.3, 0.3))), Vector3(cos(a) * r, y, sin(a) * r))


## Yellow-green, and lit from inside: the same in any dark.
static func _eye_glow() -> StandardMaterial3D:
	if _glow == null:
		_glow = StandardMaterial3D.new()
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.albedo_color = Color(0.86, 1.0, 0.36)
		_glow.emission_enabled = true
		_glow.emission = Color(0.6, 1.0, 0.12)
		_glow.emission_energy_multiplier = 1.6
	return _glow


## The soft light round an eye.
static var _halo: QuadMesh = null
static func _halo_quad() -> QuadMesh:
	if _halo == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(0.62, 1.0, 0.2, 0.5), Color(0.5, 1.0, 0.15, 0.16), Color(0.4, 1.0, 0.1, 0.0)])
		g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.albedo_texture = t
		_halo = QuadMesh.new()
		_halo.size = Vector2(0.62, 0.62)
		_halo.material = m
	return _halo


## Is another of them after you?
func _another() -> bool:
	return is_instance_valid(chaser) and chaser != self and chaser.is_inside_tree() and int(chaser.get("state")) in [UP, SEEK]


func _on_floor() -> bool:
	return player.is_on_floor()


## How loud she is: 0 still or softly, 1 at a run, more at a gallop.
func _noise(delta: float) -> float:
	var v := Vector2(player.velocity.x, player.velocity.z).length()
	var air := not _on_floor()
	if _was_air and not air:
		_hop_left = 0.35
	_was_air = air
	_hop_left = maxf(0.0, _hop_left - delta)
	var n := 0.0
	if v > 0.5 and not bool(player.call("is_sneaking")):
		n = clampf(v / 6.0, 0.35, 1.0) * (1.6 if bool(player.call("is_sprinting")) else 1.0)
	if _hop_left > 0.0:
		n = maxf(n, LANDING)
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
	_rest = maxf(0.0, _rest - delta)
	match state:
		HEAP:
			var was := wake
			if n > 0.0 and far < HEARS and _rest <= 0.0:
				wake += n * (1.0 - far / HEARS) * WAKES * delta
				if _another():
					wake = minf(wake, maxf(was, 0.6))
			else:
				wake -= SETTLES * delta
			wake = clampf(wake, 0.0, 1.0)
			_shake = lerpf(_shake, 1.0 if wake > was else 0.0, delta * 6.0)
			_clatter(delta, wake > was, was)
			if wake > EYES_AT and was <= EYES_AT:
				stirred.emit()
			if wake >= 1.0:
				_rise()
				_breath = CHASE_FOR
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
			var still := _quiet > 0.0 and not hunting
			if _chase < WINDUP:
				_speed = 0.0
			elif hunting:
				_speed = lerpf(_speed, run * pace * hunt_pace(far), delta * 3.0)
			elif still:
				_speed = lerpf(_speed, PROWL if far > NOSE else 0.0, clampf(delta * 14.0, 0.0, 1.0))
				if far < NOSE:
					_speed = 0.0
			else:
				_speed = lerpf(_speed, run * CHASE, delta * 3.0)
				_breath -= delta
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(delta * (2.0 if still else 6.0), 0.0, 1.0))
			_go(delta)
			if _bites() and not still and _chase >= WINDUP:
				state = FALL
				_rest = RESTS
				caught.emit()
			elif not hunting and _chase >= WINDUP and (_quiet > LOSES or _breath <= 0.0 or far > GIVES_UP or home.distance_to(global_position) > LEASH):
				state = SEEK
				_chase = 0.0
				_heard_again = 0.0
		SEEK:
			# Where did you go?
			_chase += delta
			_speed = lerpf(_speed, 0.0, delta * 5.0)
			_look = sin(_chase * 3.2) * 0.6
			_go(delta)
			_heard_again = _heard_again + n * delta if far < HEARS else 0.0
			if _heard_again > 0.4 and _breath > 0.5 and home.distance_to(global_position) < LEASH:
				_rise()
				_chase = WINDUP * 0.5
			elif _chase > 1.9:
				state = FALL
				_rest = RESTS
				_cry("fall", 0.0)
		FALL:
			wake = maxf(0.0, wake - 1.7 * delta)
			_shake = 0.0
			_pose()
			if wake <= 0.0:
				state = HEAP


func _bites() -> bool:
	var me := Vector2(global_position.x, global_position.z)
	var her := Vector2(player.global_position.x, player.global_position.z)
	var f := Vector2(global_basis.z.x, global_basis.z.z).normalized()
	return Geometry2D.get_closest_point_to_segment(her, me, me + f * MOUTH).distance_to(her) < REACH


func _rise() -> void:
	chaser = self
	state = UP
	_chase = 0.0
	_speed = 0.0


## How a hunt goes over the bridge: hard on her heels when she is well ahead, and a shade slower than
## her when it is near, so it is always just behind and only has her if she stops.
static func hunt_pace(far: float) -> float:
	return lerpf(0.93, 1.35, clampf((far - 3.0) / 6.0, 0.0, 1.0))


## Up, now, whatever she does.
func hunt(pace_: float) -> void:
	hunting = true
	pace = pace_
	wake = 1.0
	_rise()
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
	_look = 0.0
	_rest = RESTS
	global_position = home
	if dozes:
		rotation.y = _doze_yaw
	_pose()


## Let go of it, where it stands.
func settle() -> void:
	if state == UP or state == SEEK:
		state = FALL
	_rest = RESTS


## A stir, from something small going by.
func stir(to: float) -> void:
	if state == HEAP:
		if wake <= EYES_AT and to > EYES_AT:
			stirred.emit()
		wake = maxf(wake, to)
		_shake = 1.0
		_wood(1.3, -6.0)


func _go(delta: float) -> void:
	var f := global_basis.z
	var p := global_position + f * _speed * delta
	p.y = float(ground.call(p.x, p.z))
	if absf(p.y - global_position.y) < 0.9:
		global_position = p
	if _speed > 0.1:
		_stride += delta * (2.5 + _speed * 0.95)
	# Down on its haunches, then low and long; the head comes up to look about.
	_low = lerpf(_low, 1.0 if state == UP else 0.0, clampf(delta * 5.0, 0.0, 1.0))
	_open = lerpf(_open, 1.0 if state == UP and (_speed > 1.5 or _chase < WINDUP) else 0.25, clampf(delta * 8.0, 0.0, 1.0))
	_wag = lerpf(_wag, sin(_stride - 1.1) * clampf(_speed / 5.0, 0.0, 1.0), clampf(delta * 9.0, 0.0, 1.0))
	if state != SEEK:
		_look = lerpf(_look, 0.0, clampf(delta * 8.0, 0.0, 1.0))
	_pose()


## Every stick where wake says it is.
func _pose() -> void:
	var k := ORDER.size()
	var moving := state == UP or state == SEEK
	var live := _gait() if moving else _stand
	if paw > 0.0:
		live = live.duplicate()
		live["LegFR"] = (live["LegFR"] as Transform3D) * Transform3D(Basis(Vector3.RIGHT, -0.85 * paw), Vector3.ZERO)
		live["ShinFR"] = _on(live, "LegFR", "ShinFR", Basis(Vector3.RIGHT, 0.75 * paw))
	var head := Transform3D.IDENTITY
	var head_u := 0.0
	for i in k:
		var id := ORDER[i]
		var n: Node3D = parts[id]
		var u := clampf((wake * 1.25 - float(i) / k * 0.95) / 0.3, 0.0, 1.0)
		u = u * u * (3.0 - 2.0 * u)
		var a: Transform3D = _heap[id]
		if id == "Eyes":
			if not dozes:
				a = _peek()
			n.visible = wake > EYES_AT
		var t := a.interpolate_with(live[id], u)
		t.origin.y += sin(PI * u) * 0.35
		if id == "Head":
			head = t
			head_u = u
		elif id == "Eyes":
			# They go where the head goes, once there is one.
			t = a.interpolate_with(head * (live["Head"] as Transform3D).affine_inverse() * (live["Eyes"] as Transform3D),
				1.0 if dozes else smoothstep(0.55, 0.95, head_u))
		elif dozes and wake < 0.5 and id in ["Chest", "Belly"]:
			t.basis = t.basis.scaled(Vector3.ONE * (1.0 + 0.012 * sin(_t * 1.7)))
		if _shake > 0.02 and not moving:
			var j := _shake * 0.05 * (0.5 + wake)
			t.origin += Vector3(sin(_t * 47.0 + i * 3.1), absf(sin(_t * 53.0 + i)), sin(_t * 41.0 + i * 2.2)) * j * (0.3 if id == "Eyes" else 1.0)
			t.basis = t.basis.rotated(Vector3.UP, sin(_t * 39.0 + i * 1.7) * j * 2.0)
		n.transform = t


## It lies down where it is, in one piece, paws out before it. It still hears.
func doze(yaw: float) -> void:
	dozes = true
	rotation.y = yaw
	_doze_yaw = yaw
	_heap = _lying()
	_pose()


func _lying() -> Dictionary:
	var out := {}
	var body := Transform3D(Basis.IDENTITY, Vector3(0, -0.8, 0))
	for id: String in ["Chest", "Belly", "Hip"]:
		out[id] = body * (_stand[id] as Transform3D)
	out["Neck"] = body * (_stand["Neck"] as Transform3D) * Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3.ZERO)
	out["Head"] = _on(out, "Neck", "Head", Basis(Vector3.RIGHT, -0.62) * Basis(Vector3.FORWARD, 0.2))
	out["Jaw"] = _on(out, "Head", "Jaw", Basis(Vector3.RIGHT, 0.02))
	out["Eyes"] = _on(out, "Head", "Eyes", Basis.IDENTITY)
	out["Tail"] = _on(out, "Hip", "Tail", Basis(Vector3.UP, 0.9) * Basis(Vector3.RIGHT, -0.75))
	for leg: String in ["FL", "FR", "BL", "BR"]:
		var front := leg[0] == "F"
		var side := 0.12 if leg[1] == "L" else -0.12
		var hip := body * (_stand["Leg" + leg] as Transform3D).origin
		out["Leg" + leg] = Transform3D(Basis(Vector3.UP, side) * Basis(Vector3.RIGHT, -1.16 if front else -1.0), hip) \
			* Transform3D((_stand["Leg" + leg] as Transform3D).basis, Vector3.ZERO)
		out["Shin" + leg] = _on(out, "Leg" + leg, "Shin" + leg, Basis(Vector3.RIGHT, -0.12 if front else 1.95))
	return out


## Taken where somepony else wants it (everfree_turn.gd): turned to `dir`, at `speed`, for this tick.
func led(dir: Vector3, speed: float, delta: float, turns := 9.0) -> void:
	state = SEEK
	wake = 1.0
	_t += delta
	if dir.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), clampf(delta * turns, 0.0, 1.0))
	_speed = lerpf(_speed, speed, clampf(delta * 8.0, 0.0, 1.0))
	_go(delta)


## Put exactly here, legs going at `speed`, `up` of it put together (0 a heap, 1 whole): for whoever moves it
## themselves (char_games/mane_allgood.gd, where you are on its back).
func posed(at: Vector3, turn: Vector3, speed: float, up: float, delta: float) -> void:
	state = SEEK
	_chase = 0.0
	wake = up
	_t += delta
	global_position = at
	rotation = turn
	_speed = speed
	_stride += delta * (2.5 + speed * 0.95) if speed > 0.1 else 0.0
	_open = lerpf(_open, 1.0 if speed > 1.5 else 0.25, clampf(delta * 8.0, 0.0, 1.0))
	_wag = lerpf(_wag, sin(_stride - 1.1) * clampf(speed / 5.0, 0.0, 1.0), clampf(delta * 9.0, 0.0, 1.0))
	_all_of_it()
	_pose()


## Only its eyes, `open` 0 to 1: the rest of it is in the bush.
func peep(at: Vector3, yaw: float, open: float) -> void:
	global_position = at
	rotation = Vector3(0, yaw, 0)
	for id in ORDER:
		(parts[id] as Node3D).visible = id == "Eyes" and open > 0.05
	(parts["Eyes"] as Node3D).transform = Transform3D(Basis.from_scale(Vector3(1.35, 1.35 * open, 1.35)), Vector3(0, 0.95, 0))


## Down on its belly in one piece, `k` of the way, its tail going.
func lies_down(k: float, delta: float) -> void:
	_t += delta
	var down := _lying()
	for id in ORDER:
		(parts[id] as Node3D).transform = (_stand[id] as Transform3D).interpolate_with(down[id], k)
	var tail: Node3D = parts["Tail"]
	tail.transform = tail.transform * Transform3D(Basis(Vector3.UP, 0.5 * sin(_t * 11.0) * k), Vector3.ZERO)


func _all_of_it() -> void:
	for id in ORDER:
		(parts[id] as Node3D).visible = true


## Two eyes in the heap, turned to whoever woke it. They open as it wakes, and blink.
func _peek() -> Transform3D:
	var yaw := 0.0
	if player != null and is_inside_tree():
		var d := player.global_position - global_position
		yaw = atan2(d.x, d.z) - rotation.y
	var lid := clampf((wake - EYES_AT) / 0.1, 0.1, 1.0)
	if fposmod(_t, 1.7) < 0.12:
		lid *= 0.1
	var b := Basis(Vector3.UP, yaw)
	return Transform3D(b * Basis.from_scale(Vector3(1.35, 1.35 * lid, 1.35)), Vector3(0, 0.85 - 0.2 * lid, 0) + b * Vector3(0, 0, 0.75))


## Standing or going, every part where its joint carries it. The back rocks as it bounds, the head
## hangs low and steady on the hunt, the jaw is open, and the tail comes after.
func _gait() -> Dictionary:
	var out := {}
	var fast := clampf(_speed / 4.5, 0.0, 1.0)
	var amp := clampf(_speed * 0.36, 0.0, 0.8)
	# Gathering itself before it goes: down at the front.
	var crouch := sin(PI * clampf(_chase / WINDUP, 0.0, 1.0)) * _low if state == UP and _chase < WINDUP else 0.0
	var pitch := sin(_stride + 0.9) * 0.17 * fast + crouch * 0.16
	var up := (0.5 + 0.5 * sin(_stride * 2.0 + 0.4)) * 0.16 * fast - crouch * 0.12
	var hub := Vector3(0, 1.3, -0.3)
	var body := Transform3D(Basis.IDENTITY, Vector3(0, up, 0) + hub) * Transform3D(Basis(Vector3.RIGHT, pitch), -(Basis(Vector3.RIGHT, pitch) * hub))
	out["Chest"] = body * (_stand["Chest"] as Transform3D)
	# It folds in the middle when the legs come together.
	var fold := cos(_stride + 0.9) * 0.14 * fast
	out["Belly"] = body * (_stand["Belly"] as Transform3D) * Transform3D(Basis(Vector3.RIGHT, fold * 0.5), Vector3.ZERO)
	out["Hip"] = body * (_stand["Hip"] as Transform3D) * Transform3D(Basis(Vector3.RIGHT, fold), Vector3.ZERO)
	out["Neck"] = body * (_stand["Neck"] as Transform3D) * Transform3D(Basis(Vector3.RIGHT, 0.62 * _low - pitch * 0.7) * Basis(Vector3.UP, _look * 0.5), Vector3.ZERO)
	out["Head"] = _on(out, "Neck", "Head", Basis(Vector3.UP, _look) * Basis(Vector3.RIGHT, -0.5 * _low - pitch * 0.4))
	out["Jaw"] = _on(out, "Head", "Jaw", Basis(Vector3.RIGHT, 0.08 + _open * (0.34 + 0.08 * sin(_t * 9.0))))
	out["Eyes"] = _on(out, "Head", "Eyes", Basis.IDENTITY)
	out["Tail"] = _on(out, "Hip", "Tail", Basis(Vector3.RIGHT, _wag * 0.45 + 0.25 * _low) * Basis(Vector3.UP, _look * -0.5 + sin(_t * 2.3) * 0.12))
	for leg: String in ["FL", "FR", "BL", "BR"]:
		# A bound: the front pair together, the back pair after.
		var ph := _stride + (0.0 if leg[0] == "F" else 2.4) + (0.4 if leg[1] == "L" else 0.0)
		var s := sin(ph) * amp + crouch * (0.25 if leg[0] == "F" else -0.1)
		var bend := maxf(0.0, cos(ph)) * amp * 1.35 + crouch * 0.3
		var hip := body * (_stand["Leg" + leg] as Transform3D).origin
		out["Leg" + leg] = Transform3D(Basis(Vector3.RIGHT, -s), hip) * Transform3D((_stand["Leg" + leg] as Transform3D).basis, Vector3.ZERO)
		out["Shin" + leg] = _on(out, "Leg" + leg, "Shin" + leg, Basis(Vector3.RIGHT, bend))
	return out


## `id` carried by `by`, as they stand, and turned by `turn` at its own joint.
func _on(out: Dictionary, by: String, id: String, turn: Basis) -> Transform3D:
	return (out[by] as Transform3D) * (_stand[by] as Transform3D).affine_inverse() * (_stand[id] as Transform3D) * Transform3D(turn, Vector3.ZERO)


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
