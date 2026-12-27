extends "res://world/valley_place.gd"
## THE RUNNING OF THE LEAVES. "Fall Weather Friends" (mlp.fandom.com gallery, looked at 2026-12-27): red, orange and mustard trees with
## near-black trunks, orange and yellow on the ground, a white start with pennants over it and a banner of leaves, number tags on
## flanks, and an arrow Rainbow Dash turned the wrong way. The leaves only come down if somepony runs. So run past them.
## The board at the end says who was to run with you.

const LINE: Array[Vector2] = [Vector2(-102.2, 67.4), Vector2(-101.5, 73), Vector2(-95.5, 79), Vector2(-88, 84), Vector2(-79, 86), Vector2(-69, 87.5)]
## (The first of it is past the basket of carrots, which was here before.)
const WIDE := 4.4
const GALLOP := 4.6
const COLORS: Array[Color] = [Color(0.93, 0.42, 0.10), Color(0.82, 0.18, 0.14), Color(0.95, 0.72, 0.18)]
const KINDS: Array[StringName] = [&"vp_fall_a", &"vp_fall_b", &"vp_fall_c"]
## Who was down to run, and what the board says when she is out.
const RUNNERS := [[&"applejack", "Applejack"], [&"rainbowdash", "Rainbow Dash"], [&"twilight", "Twilight"], [&"pinkiepie", "Pinkie Pie"], [&"derpy", "Derpy"]]
const PAY := 20

enum { IDLE, SET, RUN }
var state := IDLE
var trees: Array[Node3D] = []
var bare := {}
var _t := 0.0
var _count := 0
var _paid_day := -1
var _arrow: Node3D
var _right_way := false
var _list: Label3D
var _drops: Array[CPUParticles3D] = []
var _drop_n := 0
static var _leaf_mats: Array[StandardMaterial3D] = []


func mid() -> Vector2:
	return Vector2(-92.0, 78.0)


static func along(s: float) -> Vector2:
	for i in LINE.size() - 1:
		var d := LINE[i].distance_to(LINE[i + 1])
		if s <= d or i == LINE.size() - 2:
			return LINE[i].lerp(LINE[i + 1], clampf(s / d, 0.0, 1.0))
		s -= d
	return LINE[-1]


static func long() -> float:
	var s := 0.0
	for i in LINE.size() - 1:
		s += LINE[i].distance_to(LINE[i + 1])
	return s


## Two rows of them, none in the way of what grew here before.
func spots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var had: Array = world.get("tree_spots") if world != null else []
	var s := 5.0
	var k := 0
	while s < long() - 3.0:
		var p := along(s)
		var d := (along(s + 0.5) - along(s - 0.5)).normalized()
		var side := Vector2(-d.y, d.x) * (WIDE + 0.5 * sin(k * 2.3))
		for w: int in [-1, 1]:
			var at := p + side * w + d * (1.4 * w)
			if not had.any(func(t: Vector3) -> bool: return Vector2(t.x, t.z).distance_to(at) < 3.0) and not out.any(func(o: Vector2) -> bool: return o.distance_to(at) < 3.8):
				out.append(at)
		s += 6.2
		k += 1
	return out


func pieces() -> Array[Callable]:
	var out: Array[Callable] = [_start, _finish, _sign, _drop_ready]
	var at := spots()
	for i in at.size():
		out.append(_tree.bind(at[i], i))
	for c in 3:
		out.append(_litter.bind(c))
	return out


func _facing(s: float) -> float:
	var d := along(s + 0.5) - along(s - 0.5)
	return atan2(d.x, d.y)


func _start() -> void:
	var a := LINE[0]
	put(&"vp_start", g(a.x, a.y), _facing(0.6) + PI)
	# The line itself, on the grass.
	var st := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(6.6, 0.35)
	st.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.97, 0.96, 0.92)
	st.material_override = m
	add_child(st)
	st.position = g(a.x, a.y) + Vector3(0, 0.06, 0)
	st.rotation.y = _facing(0.6)
	var n := put(&"vp_numbers", g(a.x + 4.4, a.y - 1.0), PI + 0.3)
	letters(n, "5", Vector3(0, 1.31, 0.116), 0.26, Color(0.75, 0.13, 0.16), 0.0, -0.17)
	small(n)


func _finish() -> void:
	var e := along(long() - 2.0)
	put(&"vp_start", g(e.x, e.y), _facing(long() - 2.0) + PI)
	var b := put(&"vp_board", g(-69.0, 82.6), -PI * 0.5 + 0.4)
	letters(b, "RUNNING OF THE LEAVES", Vector3(0, 1.68, 0.06), 0.105, Color(0.70, 0.25, 0.08))
	_list = letters(b, "", Vector3(0, 1.23, 0.06), 0.105)
	_write()


func _write() -> void:
	if _list == null:
		return
	var t := ""
	for r: Array in RUNNERS:
		t += "%s  %s\n" % [r[1], "withdrawn" if sent(r[0]) else "running late"]
	var best := float(story("run_best", 0.0))
	_list.text = t + ("YOU  %.1f s" % best if best > 0.0 else "5  (you?)")


func _sign() -> void:
	var p := along(26.0)
	var d := (along(26.5) - along(25.5)).normalized()
	var at := p + Vector2(d.y, -d.x) * 3.0
	_arrow = put(&"vp_turnsign", g(at.x, at.y), atan2(-d.x, -d.y))
	_turn(true)


func _turn(at_once := false) -> void:
	var b := _arrow.find_child("Board", true, false) as Node3D
	var to := PI if not _right_way else 0.0
	if at_once:
		b.rotation.z = to
	else:
		create_tween().tween_property(b, "rotation:z", to, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _tree(at: Vector2, i: int) -> void:
	var t := GameProps.make(KINDS[(i * 7 + i / 3) % 3])
	add_child(t)
	t.position = g(at.x, at.y)
	t.rotation.y = i * 2.1
	t.scale = Vector3.ONE * (0.86 + 0.2 * absf(sin(i * 1.7)))
	t.set_meta(&"kind", (i * 7 + i / 3) % 3)
	var body := StaticBody3D.new()
	body.collision_layer = CollisionLayers.PROPS
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.34
	cyl.height = 3.0
	cs.shape = cyl
	cs.position.y = 1.4
	body.add_child(cs)
	t.add_child(body)
	trees.append(t)


## What has fallen before you came.
func _litter(c: int) -> void:
	var src := GameProps.make(&"vp_leaf")
	GameProps.tint(src, COLORS[c])
	var mi := src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mi.mesh
	mm.instance_count = 170
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + c
	for i in mm.instance_count:
		var s := rng.randf() * long()
		var p := along(s) + Vector2(rng.randfn(0.0, 2.7), rng.randfn(0.0, 2.7))
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.35, 0.35))
		mm.set_instance_transform(i, Transform3D(b * rng.randf_range(1.0, 1.9), g(p.x, p.y) + Vector3(0, 0.07, 0)))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = mi.get_active_material(0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 60.0
	add_child(m)
	src.free()


## Six showers, used in turn.
func _drop_ready() -> void:
	if _leaf_mats.is_empty():
		for c in COLORS:
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = c
			_leaf_mats.append(m)
	var src := GameProps.make(&"vp_leaf")
	var mesh := (src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	for i in 6:
		var p := CPUParticles3D.new()
		p.mesh = mesh
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.72
		p.amount = 46
		p.lifetime = 3.2
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 1.9
		p.direction = Vector3.UP
		p.spread = 80.0
		p.initial_velocity_min = 0.5
		p.initial_velocity_max = 1.9
		p.gravity = Vector3(0.35, -2.1, 0.1)
		p.damping_min = 0.4
		p.damping_max = 0.9
		p.angular_velocity_min = -260.0
		p.angular_velocity_max = 260.0
		p.angle_max = 360.0
		p.scale_amount_min = 1.1
		p.scale_amount_max = 2.0
		add_child(p)
		_drops.append(p)
	src.free()


## Down it all comes.
func shed(t: Node3D) -> void:
	if bare.has(t):
		return
	bare[t] = true
	var c := t.find_child("Crown", true, false) as MeshInstance3D
	var p := _drops[_drop_n % _drops.size()]
	_drop_n += 1
	p.material_override = _leaf_mats[int(t.get_meta(&"kind"))]
	p.global_position = t.global_position + Vector3(0, 4.4, 0)
	p.restart()
	p.emitting = true
	snd("everfree/leaves_%d" % (1 + _drop_n % 4), p.global_position, 0.0, randf_range(0.95, 1.2))
	var tw := c.create_tween()
	tw.tween_method(func(k: float) -> void: c.set_instance_shader_parameter(&"dither_fade", k), 1.0, 0.0, 0.7)
	tw.tween_callback(c.hide)


## Leaves the lens is in are not drawn (it goes through the valley's own crowns too, and is not stopped by them).
func _clear_lens() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for t in trees:
		if not is_instance_valid(t) or bare.has(t):
			continue
		var k := smoothstep(2.3, 3.3, cam.global_position.distance_to(t.global_position + Vector3(0, 4.4, 0)))
		if k != float(t.get_meta(&"seen", 1.0)):
			t.set_meta(&"seen", k)
			(t.find_child("Crown", true, false) as MeshInstance3D).set_instance_shader_parameter(&"dither_fade", k)


func new_day() -> void:
	for t: Node3D in bare:
		if not is_instance_valid(t):
			continue
		var c := t.find_child("Crown", true, false) as MeshInstance3D
		c.show()
		c.set_instance_shader_parameter(&"dither_fade", 1.0)
	bare.clear()
	_right_way = false
	if _arrow != null:
		_turn(true)
	_write()


func offer(p: Vector3) -> String:
	if state != IDLE:
		return ""
	if Vector2(p.x, p.z).distance_to(LINE[0]) < 3.4:
		return "take a number"
	if _arrow != null and _arrow.global_position.distance_to(p) < 1.9:
		return "turn it"
	return ""


func use() -> bool:
	var p := player.global_position
	if state != IDLE:
		return false
	if Vector2(p.x, p.z).distance_to(LINE[0]) < 3.4:
		new_day()
		state = SET
		_t = 0.0
		_count = 0
		return true
	_right_way = not _right_way
	_turn()
	snd("strays/creak", _arrow.global_position, -3.0, 1.3)
	if _right_way:
		say(_arrow, "There. Somepony turned it.", 2.4, 0.3)
	return true


func stop() -> void:
	state = IDLE


func _process(delta: float) -> void:
	var p := Vector2(player.global_position.x, player.global_position.z)
	var v: Vector3 = player.velocity
	if near:
		_clear_lens()
	if Vector2(v.x, v.z).length() > GALLOP and state != SET:
		for t in trees:
			if is_instance_valid(t) and Vector2(t.position.x, t.position.z).distance_to(p) < 6.2 and not bare.has(t):
				shed(t)
				break
	match state:
		SET:
			_t += delta
			if _count < 4 and _t > 0.4 + 0.75 * _count:
				say(player, ["3", "2", "1", "Run!"][_count], 0.65)
				snd("gorge/tick" if _count < 3 else "rainboom/cheer", player.global_position, -3.0, 1.0)
				_count += 1
				if _count == 4:
					state = RUN
					_t = 0.0
		RUN:
			_t += delta
			if p.distance_to(along(long() - 2.0)) < 4.2:
				_won()
			elif _t > 60.0 or p.distance_to(_nearest(p)) > 16.0:
				state = IDLE


func _nearest(p: Vector2) -> Vector2:
	var best := LINE[0]
	for i in LINE.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, LINE[i], LINE[i + 1])
		if q.distance_to(p) < best.distance_to(p):
			best = q
	return best


func _won() -> void:
	state = IDLE
	var best := float(story("run_best", 0.0))
	if best <= 0.0 or _t < best:
		keep("run_best", snappedf(_t, 0.1))
	_write()
	var at := player.global_position
	burst(&"star", at + Vector3(0, 1.5, 0), Color(1.0, 0.8, 0.3), 12, 2.2, 1.8, 1.3, 0.7)
	snd("rainboom/cheer", at, -2.0)
	say(player, "First! Out of one.", 3.0)
	if _paid_day != day:
		_paid_day = day
		ranch.call("_pay_winnings", PAY)
		ranch.call("_toast", "%.1f seconds. +%d bits" % [_t, PAY])
	else:
		ranch.call("_toast", "%.1f seconds" % _t)
