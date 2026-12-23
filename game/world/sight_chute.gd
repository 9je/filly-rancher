extends Node3D
## DOWN THE MAIL CHUTE (world/sight_broke_in.gd): twelve seconds on your behind in the pipe behind the
## letter slot, with Derpy in front of you. Lean left and right (the pipe swings you back). Great rubber
## stamps come down in it, first on her and then for you: be on the other side. One that gets you leaves a
## stamp on you, and that is all it does.
## It is a scene you play in, like Derpy's round: systems/cinematic.gd holds the camera on a rig.

const GameProps := preload("res://world/game_props.gd")
const Paper := preload("res://world/mail_paper.gd")
const RecitalScript := preload("res://world/recital.gd")

const WAY: Array[Vector3] = [Vector3(0, 0, 0), Vector3(0, -2.6, 9), Vector3(4, -6.4, 18), Vector3(12, -9.6, 24), Vector3(21, -12.6, 22),
	Vector3(26, -15.8, 13), Vector3(22, -19.4, 4), Vector3(12, -22.6, 1), Vector3(3, -25.6, 7), Vector3(0, -29.0, 17), Vector3(3, -32.6, 27),
	Vector3(3, -35.6, 38), Vector3(0, -37.4, 48), Vector3(0, -38.4, 58)]
## The pipe, and how high on its wall she can swing.
const R := 1.1
const MOST := 1.25
const SLOW := 7.0
const FAST := 13.5
const AHEAD := 5.4
## Stamps: how far along, and which side of the pipe they land on (radians from its foot).
const STAMPS: Array[Vector2] = [Vector2(0.2, -0.62), Vector2(0.34, 0.62), Vector2(0.47, -0.62), Vector2(0.61, 0.62), Vector2(0.72, -0.62), Vector2(0.85, 0.0)]
const WIDE := 0.5
const DROP := 2.45

var mode: Node3D
var player: CharacterBody3D
## Derpy, or nopony.
var her: StageActor
var hits := 0
var done := false
var s := 0.0
var a := 0.0
var _av := 0.0
var _speed := SLOW
var _curve := Curve3D.new()
var _stamps: Array[Dictionary] = []
var _rig: Node3D
var _aim: Node3D
var _t := 0.0
var _stuck: Array[Node3D] = []
var _her_stuck: Array[Node3D] = []
var _hiss: AudioStreamPlayer


func length() -> float:
	return _curve.get_baked_length()


## Where the pipe is `at` metres along: its middle, its way and its up.
func frame_at(at: float) -> Transform3D:
	at = clampf(at, 0.0, length() - 0.05)
	var p := _curve.sample_baked(at, true)
	var f := (_curve.sample_baked(minf(at + 0.6, length()), true) - _curve.sample_baked(maxf(at - 0.6, 0.0), true)).normalized()
	var right := f.cross(Vector3.UP).normalized()
	return Transform3D(Basis(right, right.cross(f), -f), p)


## How hard it turns there: + to the right.
func bend_at(at: float) -> float:
	var f := frame_at(at)
	return (-frame_at(at + 2.0).basis.z).dot(f.basis.x) * 0.5


func build() -> void:
	_curve.bake_interval = 0.4
	for i in WAY.size():
		var t := (WAY[mini(i + 1, WAY.size() - 1)] - WAY[maxi(i - 1, 0)]) * 0.17
		_curve.add_point(WAY[i], -t, t)
	_pipe()
	var n := int(length() / 7.0)
	for i in n:
		var f := frame_at(3.0 + 7.0 * i)
		var rib := GameProps.make(&"sight_rib")
		add_child(rib)
		rib.transform = f
		if i % 2 == 0:
			var l := OmniLight3D.new()
			l.light_color = [Color(1.0, 0.8, 0.45), Color(1.0, 0.5, 0.55), Color(0.6, 0.75, 1.0)][i / 2 % 3]
			l.light_energy = 1.5
			l.omni_range = 9.0
			add_child(l)
			l.position = f * Vector3(0, 2.2, 0)
	for e in STAMPS:
		var f := frame_at(e.x * length())
		var st := GameProps.make(&"sight_stamper")
		add_child(st)
		st.transform = f * Transform3D(Basis(Vector3.BACK, e.y), Vector3.ZERO)
		_stamps.append({"at": e.x * length(), "side": e.y, "head": st.get_node(^"Head"), "her": false, "you": false})
	# The dark it goes down through is full of post.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 46:
		var f := frame_at(rng.randf() * length())
		var c: Array = RecitalScript.COLORS.values()[rng.randi() % RecitalScript.COLORS.size()]
		var e := Paper.envelope(c, rng.randf() < 0.5)
		add_child(e)
		var out := rng.randf_range(-1.0, 1.0)
		e.position = f * Vector3(signf(out) * (3.4 + 5.0 * absf(out)), rng.randf_range(-2.0, 5.0), 0)
		e.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		e.scale = Vector3.ONE * rng.randf_range(1.0, 2.2)


## Sunny sheet metal, rolled into the lower two thirds of a pipe, with a red lip.
func _pipe() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var swatch := func(i: int) -> Vector2: return Vector2((i % 16 + 0.5) / 16.0, (i / 16 + 0.5) / 8.0)
	var sun: Vector2 = swatch.call(93)
	var pale: Vector2 = swatch.call(94)
	var red: Vector2 = swatch.call(16)
	var under: Vector2 = swatch.call(95)
	const SEG := 16
	const HALF := 1.92
	var steps := int(length() / 0.8)
	var ring := func(k: int, r: float) -> Array:
		var f := frame_at(length() * k / steps)
		var pts := []
		for i in SEG + 1:
			var g := lerpf(-HALF, HALF, float(i) / SEG)
			pts.append(f * (Vector3(sin(g), -cos(g), 0) * r))
		return pts
	for k in steps:
		var a0: Array = ring.call(k, R)
		var a1: Array = ring.call(k + 1, R)
		var b0: Array = ring.call(k, R + 0.09)
		var b1: Array = ring.call(k + 1, R + 0.09)
		for i in SEG:
			var uv := red if i in [0, SEG - 1] else (sun if (k / 3) % 2 == 0 else pale)
			_quad(st, a0[i], a0[i + 1], a1[i + 1], a1[i], uv)
			_quad(st, b0[i], b1[i], b1[i + 1], b0[i + 1], under)
		_quad(st, a0[0], a1[0], b1[0], b0[0], red)
		_quad(st, a0[SEG], b0[SEG], b1[SEG], a1[SEG], red)
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Pipe"
	mi.mesh = st.commit()
	mi.material_override = GameProps.palette()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


static func _quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, uv: Vector2) -> void:
	for p: Vector3 in [p0, p2, p1, p0, p3, p2]:
		st.set_uv(uv)
		st.add_vertex(p)


## All the way down. Comes back when you are out of the end of it (or Esc was held).
func ride() -> void:
	_rig = Node3D.new()
	_aim = Node3D.new()
	add_child(_rig)
	add_child(_aim)
	var vis := player.get_node(^"Visuals") as Node3D
	var was := vis.transform
	var an: AnimationPlayer = player.call("get_animation_player")
	if an != null and an.has_animation(&"sit"):
		an.speed_scale = 1.0
		an.play(&"sit", 0.0)
	for m in player.find_children("HoofPlanter", "SkeletonModifier3D", true, false):
		(m as SkeletonModifier3D).active = false
	if her != null:
		her.clip(&"sit", 0.0)
		her.express(&"laugh", 0.0)
	_hiss = SceneSound.bed(self, &"chute", 0.0, 0.2)
	_step(0.0)
	await Cinematic.shared(get_tree()).play([
		{"follow": _rig, "from": Vector3.ZERO, "to": Vector3.ZERO, "look_node": _aim, "look_height": 0.0, "time": 60.0, "fov": 72.0,
			"until": func() -> bool: return done,
			"caption": "%s  %s" % [_key(&"move_left"), _key(&"move_right")],
			"call": func() -> void: set_meta(&"go", true)},
	], {"freeze": [player], "host": mode.ranch})
	set_meta(&"go", false)
	done = true
	vis.transform = was
	for m in player.find_children("HoofPlanter", "SkeletonModifier3D", true, false):
		(m as SkeletonModifier3D).active = true
	SceneSound.stop(_hiss, 0.2)


static func _key(action: StringName) -> String:
	return "" if DisplayServer.get_name() == "headless" else (preload("res://systems/input_device.gd")).hint(action)


func _process(delta: float) -> void:
	if bool(get_meta(&"go", false)) and not done:
		_step(minf(delta, 0.05))


func _step(delta: float) -> void:
	_t += delta
	if _t > 2.4 and not has_meta(&"hushed"):
		set_meta(&"hushed", true)
		Cinematic.shared(get_tree()).line("")
	_speed = lerpf(SLOW, FAST, smoothstep(0.0, 3.0, _t))
	s += _speed * delta
	if _hiss != null:
		_hiss.pitch_scale = lerpf(0.7, 1.25, (_speed - SLOW) / (FAST - SLOW))
	if s >= length() - 0.4:
		done = true
	mode.fs._veil.color.a = clampf((s - length() + 4.5) / 4.0, 0.0, 1.0) if s > 20.0 else mode.fs._veil.color.a
	var steer := Input.get_axis(&"move_left", &"move_right") if InputMap.has_action(&"move_left") else 0.0
	# Heavy at the foot of the pipe, thrown to the outside of a bend, and yours to lean.
	_av += (steer * 11.0 - sin(a) * 9.0 - bend_at(s) * _speed * _speed * 0.42) * delta
	_av *= exp(-2.4 * delta)
	a = clampf(a + _av * delta, -MOST, MOST)
	if absf(a) >= MOST:
		_av = 0.0
	_sit(player, s, a, player.get_node(^"Visuals") as Node3D)
	if her != null:
		var hs := minf(s + AHEAD, length() - 0.1)
		_sit(her, hs, _her_side(hs), her)
	var f := frame_at(s - 3.9)
	var lean := a * 0.35
	_rig.position = f * Vector3(sin(lean) * 0.8, 1.35, 0)
	var g := frame_at(s + 5.0)
	_aim.position = g * Vector3(sin(lean) * 0.6, -0.25, 0)
	for e in _stamps:
		_stamp(e)


## She never misses one.
func _her_side(at: float) -> float:
	var side := 0.0
	for e in _stamps:
		var d: float = at - float(e.at)
		side += float(e.side) * exp(-d * d / 9.0)
	return side + 0.12 * sin(_t * 3.0)


func _sit(n: Node3D, at: float, side: float, turned: Node3D) -> void:
	var f := frame_at(at)
	var b := f.basis * Basis(Vector3.BACK, side)
	n.global_position = global_transform * (f.origin - b.y * (R - 0.02))
	turned.global_basis = global_basis * b
	if n == player:
		turned.position = Vector3.ZERO
		player.call("reset_tick_blend")


## Down on her, up, down for you.
func _stamp(e: Dictionary) -> void:
	var to_her: float = float(e.at) - (s + AHEAD)
	var to_you: float = float(e.at) - s
	var k := 0.0
	if her != null:
		k = _fall(to_her)
	k = maxf(k, _fall(to_you))
	(e.head as Node3D).position.y = 2.3 - DROP * k
	if her != null and not e.her and to_her <= 0.0:
		e.her = true
		_land(e, her)
	if not e.you and to_you <= 0.0:
		e.you = true
		if absf(a - float(e.side)) < WIDE:
			hits += 1
			_land(e, player)
			_speed = SLOW
			_t = minf(_t, 0.6)
			Cinematic.shared(get_tree()).kick(0.3)
		else:
			mode.snd("sight/stamp.wav", player.global_position, -2.0, 0.9)


## 0 up, 1 down: it drops in the last metre and a half and is up again three metres on.
static func _fall(d: float) -> float:
	if d > 1.6:
		return 0.0
	if d > 0.0:
		return pow(1.0 - d / 1.6, 2.0)
	return clampf(1.0 + (d + 0.6) / 2.2, 0.0, 1.0) if d < -0.6 else 1.0


func _land(e: Dictionary, on: Node3D) -> void:
	mode.snd("sight/stamp.wav", on.global_position, 1.0, 1.0)
	var mark := Paper.envelope(Paper.DERPY if on == her else RecitalScript.COLORS.values()[hits % RecitalScript.COLORS.size()], true)
	if on == her:
		on.squash(Vector3.UP, 0.4, 0.5)
		her.express(&"dazed_goofy" if _her_stuck.size() % 2 == 0 else &"laugh", 0.05)
		her.add_child(mark)
		var i := _her_stuck.size()
		mark.position = Vector3([0.22, -0.24, 0.05, 0.28, -0.2, 0.0][i % 6], [0.95, 0.82, 1.12, 0.6, 0.62, 1.7][i % 6], [0.42, 0.45, 0.4, 0.4, 0.43, 0.05][i % 6])
		mark.rotation = Vector3(-0.3, 0, [0.3, -0.4, 0.1, -0.2, 0.5, 0.0][i % 6])
		mark.scale = Vector3.ONE * 0.62
		_her_stuck.append(mark)
	else:
		var vis := player.get_node(^"Visuals") as Node3D
		vis.add_child(mark)
		var i := _stuck.size()
		mark.position = Vector3([0.0, 0.2, -0.2][i % 3], [1.0, 0.8, 0.75][i % 3], 0.5)
		mark.rotation = Vector3(-0.3, 0, [0.2, -0.3, 0.4][i % 3])
		mark.scale = Vector3.ONE * 0.62
		_stuck.append(mark)
		var tw := vis.create_tween()
		vis.scale = Vector3(1.25, 0.55, 1.25)
		tw.tween_property(vis, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	mode.confetti(self, frame_at(float(e.at)) * Vector3(0, 0, 0), Vector3.UP, 24, 5.0)


## What is stuck to you comes off when you are caught, or when it is over.
func unstick() -> void:
	for m in _stuck:
		if is_instance_valid(m):
			m.queue_free()
	_stuck.clear()
