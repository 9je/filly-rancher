extends "res://world/improve.gd"
## A FRIEND FOR THE CHIMNEY (docs/IMPROVEMENTS.md): the lawn behind Sunny Acres, a crane, a wind, and nine rings of
## brick with a crown to go on them.
##   E   let go
## It stands as straight as you put it, and it stands like that for good. One that misses altogether lies on the
## lawn and there is another. Tumble is helping. She is so proud of it.
## It smokes in the color of whoever went last.

const FOOT := Vector3(3.4, 0, 4.1)
const RINGS := 10
const HIGH := 1.15
const BASE := 0.8
const SWING := 3.6
const ON := 0.98
const DEAD := 0.13
const ENOUGH := 100.0

var offs: Array[float] = []
var _f := Transform3D.IDENTITY
var _hung: Node3D
var _hook: Node3D
var _x := 0.0
var _phase := 0.0
var _fall := -1.0
var _fall_x := 0.0
var _fall_v := 0.0
var _wait := 0.0
var _sway := 0.0
var _sway_v := 0.0
var _rings: Array[Node3D] = []
var _tower: Node3D
var _cable: Node3D
var _row := 0
var _lost := 0
var _up := 0.0
var _friend: Npc
var _gust := 0.0


func id() -> StringName:
	return &"stack"


func may() -> bool:
	return _sunny() != null


func keys() -> String:
	return "%s  let go" % key(&"interact")


var _back_of: Node3D


func _sunny() -> Node3D:
	if _back_of == null or not is_instance_valid(_back_of):
		_back_of = ranch.find_child("SunnyBack", true, false) as Node3D
	return _back_of


## The back wall's own frame, at the chimney's foot, level with its lawn.
func _site() -> Transform3D:
	var b := _sunny()
	var at := b.global_transform * FOOT
	at.y = ground(at.x, at.z)
	return Transform3D(b.global_transform.basis.orthonormalized(), at)


func _top() -> float:
	return BASE + HIGH * offs.size()


func _top_x() -> float:
	return offs[-1] if not offs.is_empty() else 0.0


func _lay() -> void:
	_f = _site()
	offs.clear()
	_rings.clear()
	_phase = 0.4
	_fall = -1.0
	_wait = 0.4
	_sway = 0.0
	_sway_v = 0.0
	_row = 0
	_lost = 0
	_up = 0.0
	fov = 46.0
	_tower = Node3D.new()
	_set.add_child(_tower)
	_tower.global_transform = _f
	prop(&"imp_base", _f.origin, 0.0)
	_hook = prop(&"imp_hook", _f.origin)
	_cable = prop(&"imp_link", _f.origin)
	for k: Array in [[&"brick", &"imp_bit_chunk", Color("c8443c")], [&"star", &"spark_star", Color("ffd35a")]]:
		if ResourceLoader.exists("res://assets/models/games/%s.glb" % k[1]):
			smash.call("kind", k[0], k[1], k[2], 40)
	_new_ring()
	she(_lawn(-3.6, 2.2), _f * Vector3(0, 0, 0))
	_friend = tumble(_lawn(3.6, 1.6), _f.origin)
	player.visible = false
	_move(0.0)
	_camera(1.0)


## A place by the tower, on the grass. (g() puts what it is given on TOP of the ground: _f stands on it already, and the
## Mayor and Tumble looked on from two meters up in the air.)
func _lawn(x: float, z: float) -> Vector3:
	var p := _f * Vector3(x, 0, z)
	return Vector3(p.x, ground(p.x, p.z), p.z)


func _new_ring() -> void:
	_hung = prop(&"imp_ring_top" if offs.size() == RINGS - 1 else &"imp_ring", _f.origin)
	_hung.global_basis = _f.basis
	_fall = -1.0


func _hello() -> Array:
	return [
		{"from": _f * Vector3(8.5, 2.2, 8.0), "to": _f * Vector3(7.0, 2.6, 8.6), "look": _f * Vector3(-3.0, 7.5, -2.0), "look_to": _f * Vector3(-1.0, 4.0, -1.0), "time": 3.8, "fov": 52.0,
			"call": func() -> void: says("It looks so lonely up there.", 0.5)},
	]


func _step(dt: float) -> void:
	var n := offs.size()
	# It blows harder up there.
	var pace := 1.35 + 0.085 * n
	_phase += dt * pace
	_gust = 0.35 * sin(t * 0.83) * clampf(n / 6.0, 0.0, 1.0)
	_x = sin(_phase) * (SWING - 0.06 * n) + _gust
	# What stands there gives a little.
	_sway_v += (-22.0 * _sway - 1.7 * _sway_v) * dt
	_sway += _sway_v * dt
	if n >= RINGS:
		_move(dt)
		_camera(dt)
		return
	if _fall < 0.0:
		_wait -= dt
		if _wait <= 0.0 and pressed(&"interact"):
			_fall = _ring_y()
			_fall_x = _x
			_fall_v = 0.0
			snd("chain", _hung.global_position, -6.0, 1.3)
	else:
		_fall_v += 26.0 * dt
		_fall -= _fall_v * dt
		if _fall <= _top():
			_lands()
	if t > ENOUGH and n < RINGS and _fall < 0.0 and absf(_x - _top_x()) < 0.5 and _wait <= 0.0:
		# The wind drops, and so does the ring.
		_fall = _ring_y()
		_fall_x = _x
		_fall_v = 0.0
	_move(dt)
	_camera(dt)


func _ring_y() -> float:
	return _top() + 2.3


## How it comes down on what is there: 2 dead on, 1 on, 0 beside it.
static func lands(off: float) -> int:
	return 2 if absf(off) < DEAD else (1 if absf(off) < ON else 0)


func _lands() -> void:
	var top := _top_x() + _sway * offs.size() * 0.1
	var how := lands(_fall_x - top)
	var at := _f * Vector3(_fall_x, _top(), 0)
	_wait = 0.55
	if how == 0:
		_lost += 1
		_row = 0
		snd("clunk_2", at, 2.0)
		smash.call("burst", &"brick", at, 10, _f.basis.x * signf(_fall_x - top) * 3.0, 2.5, 0.7)
		smash.call("chuck", _hung, _f.basis.x * signf(_fall_x - top) * 4.5 + _f.basis.z * 1.5 + Vector3(0, 2.5, 0), _f.basis.z * -signf(_fall_x - top) * 3.0, true)
		kick(0.3)
		_sway_v += signf(top - _fall_x) * 1.2
		if _lost in [1, 3]:
			calls("We bought spares." if _lost == 1 else "Bricks are cheap, dear.", 2.0)
		_new_ring()
		return
	var x := top if how == 2 else _fall_x
	var off := x - _top_x()
	offs.append(x)
	_hung.reparent(_tower)
	_rings.append(_hung)
	_hung.rotation.z = -off * 0.045
	kick(0.34 if how == 2 else 0.26)
	snd("clunk_%d" % (1 + offs.size() % 2), at, 3.0, 1.0 + 0.03 * offs.size())
	smash.call("dust", at, 0.9)
	smash.call("burst", &"brick", at, 5, Vector3.ZERO, 3.0, 0.4, 0.8)
	_sway_v += off * 1.6
	if how == 2:
		_row += 1
		snd("ding", at, -2.0, 1.0 + 0.12 * mini(_row, 7))
	else:
		_row = 0
	if _friend != null and is_instance_valid(_friend):
		_friend.act(&"happy", &"jump" if how == 2 else &"nod")
	match offs.size():
		3:
			calls("Up, up!", 1.6)
		6:
			_tumble_says("I'm HELPING!")
		8:
			calls("Is it meant to lean?" if absf(_top_x()) > 0.6 else "Straight as a pony!", 2.0)
	if offs.size() >= RINGS:
		var crooked := 0.0
		for i in offs.size():
			crooked += absf(offs[i] - (offs[i - 1] if i > 0 else 0.0))
		well = clampf(1.0 - crooked / 4.0 - 0.08 * _lost, 0.0, 1.0)
		_hook.visible = false
		_cable.visible = false
		snd("claps", mayor.global_position, 2.0)
		Cinematic.shared(get_tree()).line("")
		after(1.6, func() -> void: done_ = true)
	else:
		_new_ring()


func _tumble_says(text: String) -> void:
	if _friend != null and is_instance_valid(_friend):
		BarkScript.pop(_friend, text, 2.0, &"tumble")


func _move(_dt: float) -> void:
	var y := _ring_y()
	_up = y if _dt <= 0.0 else lerpf(_up, y, 1.0 - exp(-_dt * 4.0))
	var tilt := cos(_phase) * 0.10
	var eye := _f * Vector3(_x, _up + 3.1, 0)
	_hook.global_transform = Transform3D(_f.basis * Basis(Vector3.BACK, tilt), eye)
	_cable.global_transform = Transform3D(_f.basis * Basis(Vector3.BACK, tilt).scaled(Vector3(0.8, 30.0, 0.8)), eye + _f.basis * Basis(Vector3.BACK, tilt) * Vector3(0, 7.6, 0))
	if is_instance_valid(_hung) and _hung.get_parent() != _tower:
		if _fall < 0.0:
			_hung.global_transform = Transform3D(_f.basis * Basis(Vector3.BACK, tilt), eye + _f.basis * Basis(Vector3.BACK, tilt) * Vector3(0, -3.1, 0))
			_hung.scale = Vector3.ONE * (1.0 if _wait <= 0.0 else clampf(1.0 - _wait * 1.6, 0.05, 1.0))
		else:
			_hung.global_transform = Transform3D(_f.basis, _f * Vector3(_fall_x, _fall, 0))
	for i in _rings.size():
		# The higher, the further it goes.
		var bend := _sway * float(i + 1) * 0.1
		_rings[i].position = Vector3(offs[i] + bend, BASE + HIGH * i, 0)


func _camera(dt: float) -> void:
	var mid := maxf(3.2, _top() + 0.6)
	var at := _f * Vector3(_top_x() * 0.4, mid, 0)
	_aim.global_position = at if dt >= 1.0 else _aim.global_position.lerp(at, 1.0 - exp(-dt * 2.2))
	_rig.global_position = _aim.global_position + _f.basis * Vector3(1.2, 1.0, 13.2)


func _bye() -> Array:
	var c := _last_colors()
	var puff := _smoke_on(_tower, _f * Vector3(_top_x(), _top() + 0.35, 0), c[0], c[1])
	puff.emitting = false
	# She asks who it is: it has to be a cloud of somepony, not a wisp.
	var big := puff.process_material as ParticleProcessMaterial
	big.scale_min = 2.2
	big.scale_max = 3.6
	big.initial_velocity_min = 1.6
	big.initial_velocity_max = 2.4
	puff.amount = 60
	var sign_at := _f * Vector3(offs[0], BASE + 0.75, 1.15)
	return [
		{"from": _f * Vector3(4.5, 1.5, 13.0), "to": _f * Vector3(5.0, 1.4, 14.5), "look": _f * Vector3(0, 6.0, 0), "look_to": _f * Vector3(_top_x(), 9.6, 0), "time": 5.0, "fov": 58.0,
			"call": func() -> void:
				after(1.5, func() -> void:
					snd("puff", _f * Vector3(0, _top(), 0), 6.0)
					puff.emitting = true
					kick(0.18))
				says("What a lovely color. Who is it?", 2.4)},
		{"from": sign_at + _f.basis * Vector3(1.0, 0.5, 3.4), "to": sign_at + _f.basis * Vector3(0.7, 0.3, 2.7), "look": sign_at + _f.basis * Vector3(0.3, -0.15, 0), "time": 4.4, "fov": 40.0,
			"call": func() -> void: _sign(sign_at)},
	] if _friend != null else [
		{"from": _f * Vector3(4.5, 1.5, 13.0), "to": _f * Vector3(5.0, 1.4, 14.5), "look": _f * Vector3(0, 6.0, 0), "look_to": _f * Vector3(_top_x(), 9.6, 0), "time": 5.0, "fov": 58.0,
			"call": func() -> void:
				after(1.5, func() -> void:
					snd("puff", _f * Vector3(0, _top(), 0), 6.0)
					puff.emitting = true)
				says("What a lovely color. Who is it?", 2.4)}]


## Her hoof, in paint, on the lowest ring.
func _sign(at: Vector3) -> void:
	if _friend == null or not is_instance_valid(_friend):
		return
	_friend.global_position = _lawn(offs[0] + 1.25, 1.9)
	turn_npc(_friend, at)
	after(0.9, func() -> void:
		snd("stamp_1", at, -4.0)
		_hoofprint(_set, at)
		_friend.act(&"happy", &"jump"))
	after(1.7, func() -> void:
		var cin := Cinematic.shared(get_tree())
		cin.line("I helped build it!", &"tumble")
		BarkScript.narrate(cin, &"tumble", "I helped build it!"))


func _hoofprint(on: Node3D, at: Vector3) -> void:
	var q := MeshInstance3D.new()
	var m := QuadMesh.new()
	m.size = Vector2(0.42, 0.42)
	q.mesh = m
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.albedo_texture = preload("res://world/ground_cue.gd").picture(&"hoof")
	s.albedo_color = Color("fff3d0")
	q.material_override = s
	on.add_child(q)
	q.global_transform = Transform3D(_site().basis * Basis(Vector3.BACK, 0.3), at + _site().basis.z * 0.04)


func _strike() -> void:
	if done_:
		var out: Array = []
		for x in offs:
			out.append(snappedf(x, 0.001))
		imp.call("story").call("set_var", "imp_stack_x", out)
	_friend = null
	_rings.clear()


# --- for good -----------------------------------------------------------------------------------------------------

func _last_colors() -> Array[Color]:
	var ids: Array = imp.call("story").call("get_var", "delivered_ids", [])
	return colors_of(str(ids[-1]) if not ids.is_empty() else "")


func _smoke_on(on: Node3D, at: Vector3, a: Color, b: Color) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 30
	p.lifetime = 7.0
	p.visibility_aabb = AABB(Vector3(-8, -1, -8), Vector3(16, 14, 16))
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0.25, 1.0, 0.1)
	m.spread = 8.0
	m.initial_velocity_min = 0.8
	m.initial_velocity_max = 1.15
	m.gravity = Vector3(0.10, 0.0, 0.03)
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.scale_min = 0.9
	m.scale_max = 1.8
	var c := Curve.new()
	c.max_value = 2.0
	for v: Vector2 in [Vector2(0, 0.45), Vector2(0.4, 1.1), Vector2(0.75, 1.5), Vector2(1, 0.0)]:
		c.add_point(v)
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	var gr := Gradient.new()
	gr.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	gr.offsets = PackedFloat32Array([0.0, 0.62])
	gr.colors = PackedColorArray([a, b])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	m.color_initial_ramp = gt
	p.process_material = m
	p.draw_pass_1 = SmashScript.lump()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(p)
	p.global_position = at
	return p


var _smokes: GPUParticles3D
var _whose := ""
var _yard: Node3D


func left(on: Node3D) -> void:
	_yard = on
	var f := _site()
	var xs: Array = imp.call("story").call("get_var", "imp_stack_x", [])
	prop(&"imp_base", f.origin, 0.0, 1.0, on)
	var was := 0.0
	for i in RINGS:
		var x := float(xs[i]) if i < xs.size() else 0.12 * sin(i * 1.9) * i * 0.4
		var r := prop(&"imp_ring_top" if i == RINGS - 1 else &"imp_ring", f * Vector3(x, BASE + HIGH * i, 0), 0.0, 1.0, on)
		r.global_basis = f.basis * Basis(Vector3.BACK, -(x - was) * 0.045)
		was = x
	solid(on, f.origin, Vector3(2.6, 6.0, 2.6), 0.0)
	if not bool(imp.call("has", "tumble_gone")) or bool(imp.call("has", "imp_stack")):
		_hoofprint(on, f * Vector3(float(xs[0]) if not xs.is_empty() else 0.0, BASE + 0.75, 1.15))
	var tm := Timer.new()
	tm.wait_time = 4.0
	tm.timeout.connect(_who_is_up)
	on.add_child(tm)
	tm.start()
	_whose = ""
	_who_is_up()


## Whoever went last.
func _who_is_up() -> void:
	if _yard == null or not is_instance_valid(_yard):
		return
	var ids: Array = imp.call("story").call("get_var", "delivered_ids", [])
	var who := str(ids[-1]) if not ids.is_empty() else "-"
	if who == _whose:
		return
	_whose = who
	if _smokes != null and is_instance_valid(_smokes):
		_smokes.queue_free()
	var xs: Array = imp.call("story").call("get_var", "imp_stack_x", [])
	var c := _last_colors()
	_smokes = _smoke_on(_yard, _site() * Vector3(float(xs[-1]) if not xs.is_empty() else 0.0, BASE + HIGH * RINGS + 0.3, 0), c[0], c[1])


func views() -> Array:
	var f := _site()
	return [[f * Vector3(6.0, 3.0, 15.0), f * Vector3(0, 6.5, 0)], [Vector3(-60, ground(-60, 12) + 3.0, 12), f * Vector3(0, 7.0, 0)]]
