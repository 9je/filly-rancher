extends "res://world/valley_place.gd"
## THE RUNNING OF THE LEAVES. "Fall Weather Friends" (mlp.fandom.com gallery, looked at 2026-12-27): red, orange and mustard trees with
## near-black trunks, orange and yellow on the ground, a white start with pennants over it and a banner of leaves, number tags on
## flanks, and an arrow Rainbow Dash turned the wrong way. The leaves only come down if somepony runs. So run past them.
## Looked at again the same day for the race itself: they stand at a white line, Applejack 8, Rainbow Dash 11 with a rope three times
## round her wings, Twilight 42; Rainbow's rope comes loose and she flies for it; Applejack has her by the tail; the two of them come
## in together, and it is a tie, for last. Twilight ran as her book said and was fifth.
## Who you have caught runs with you. If the arrow is still wrong, Applejack goes the wrong way, and then nopony holds Rainbow Dash.

## (From the board to the west, round, and home along the top of the ridge. It began on the west end once, on a basket of carrots.)
const LINE: Array[Vector2] = [Vector2(-69, 87.5), Vector2(-79, 86), Vector2(-88, 84), Vector2(-95.5, 79), Vector2(-100.5, 74), Vector2(-98.0, 69.6), Vector2(-90, 69.4), Vector2(-79.5, 70.6)]
const BEND := 34.0
const WIDE := 4.4
const GALLOP := 4.6
const COLORS: Array[Color] = [Color(0.93, 0.42, 0.10), Color(0.82, 0.18, 0.14), Color(0.95, 0.72, 0.18)]
const KINDS: Array[StringName] = [&"vp_fall_a", &"vp_fall_b", &"vp_fall_c"]
## Who was down to run, and what the board says when she is out.
const RUNNERS := [[&"applejack", "Applejack"], [&"rainbowdash", "Rainbow Dash"], [&"twilight", "Twilight"], [&"pinkiepie", "Pinkie Pie"], [&"derpyhooves", "Derpy"]]
const BOARD := Vector2(-63.8, 85.0)
const PAY := 20
## The time to beat, and what it is worth, once a day.
const PAR := 8.0
const PAY_FAST := 25
const FlankNumber := preload("res://world/flank_number.gd")
## Who runs: her number, how far out she stands on the line, how she sets off (m/s).
const RACERS := {&"rainbowdash": [11, -2.5, 8.1], &"applejack": [8, -1.1, 7.9], &"twilight": [42, 2.3, 6.45]}
const YOURS := 0.7

enum { IDLE, SET, RUN }
var state := IDLE
var trees: Array[Node3D] = []
var bare := {}
var _t := 0.0
var _count := 0
var _arrow: Node3D
var _right_way := false
var _list: Label3D
var _drops: Array[CPUParticles3D] = []
var _drop_n := 0
## {id, n, m: how far along, side, pace, how, t, home: when she was in, or -1}
var pack: Array[Dictionary] = []
var _wait: Array[StringName] = []
var _worn := false
var _over := -1.0
var _asked := 0.0
var _hold := Vector3.ZERO
static var _leaf_mats: Array[StandardMaterial3D] = []


func mid() -> Vector2:
	return Vector2(-86.0, 78.0)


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
	while s < long() - 4.0:
		var p := along(s)
		var d := (along(s + 0.5) - along(s - 0.5)).normalized()
		var side := Vector2(-d.y, d.x) * (WIDE + 0.5 * sin(k * 2.3))
		for w: int in [-1, 1]:
			var at := p + side * w + d * (1.4 * w)
			if not had.any(func(t: Vector3) -> bool: return Vector2(t.x, t.z).distance_to(at) < 3.0) and not _on_course(at) and not out.any(func(o: Vector2) -> bool: return o.distance_to(at) < 3.8):
				out.append(at)
		s += 6.2
		k += 1
	return out


## (The way comes back past itself.)
static func _on_course(at: Vector2) -> bool:
	for i in LINE.size() - 1:
		if Geometry2D.get_closest_point_to_segment(at, LINE[i], LINE[i + 1]).distance_to(at) < WIDE - 0.9:
			return true
	return false


func pieces() -> Array[Callable]:
	var out: Array[Callable] = [_start, _finish, _board, _arrow_up, _drop_ready]
	var at := spots()
	for i in at.size():
		out.append(_tree.bind(at[i], i))
	for c in 3:
		out.append(_litter.bind(c))
	# (The big letters are drawn for the font a few at a time, ahead: all at the finish they were a hitch.)
	for few: String in ["012", "345", "678", "9.!", "RUN", "Fir", "stS", "eco", "ndT", "hou", ""]:
		out.append(_letters.bind(few))
	return out


func _letters(few: String) -> void:
	_on_top()
	_big.text = few
	_big.modulate.a = 0.01 if few != "" else 0.0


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
	var n := put(&"vp_numbers", g(a.x + 1.6, a.y - 4.0), 0.3)
	letters(n, "5", Vector3(0, 1.31, 0.116), 0.26, Color(0.75, 0.13, 0.16), 0.0, -0.17)
	small(n)


func _finish() -> void:
	var e := along(long() - 2.0)
	put(&"vp_start", g(e.x, e.y), _facing(long() - 2.0) + PI)


func _board() -> void:
	var b := put(&"vp_board", g(BOARD.x, BOARD.y), -0.35)
	letters(b, "RUNNING OF THE LEAVES", Vector3(0, 1.67, 0.06), 0.112, Color(0.70, 0.25, 0.08))
	_list = letters(b, "", Vector3(0, 1.165, 0.06), 0.112)
	_write()


func _write() -> void:
	if _list == null:
		return
	var t := ""
	var owned := _yours()
	for r: Array in RUNNERS:
		t += "%s  %s\n" % [r[1], "withdrawn" if sent(r[0]) else ("ready" if owned.has(r[0]) and RACERS.has(r[0]) else "running late")]
	var best := float(story("run_best", 0.0))
	_list.text = t + "TO BEAT %.1f" % PAR + ("   YOU %.1f" % best if best > 0.0 else "")


## Those you have caught, and still have.
func _yours() -> Array:
	return (ranch.call("_owned_named_ids") as Array).map(func(x: Variant) -> StringName: return StringName(String(x))) if ranch.has_method("_owned_named_ids") else []


func _arrow_up() -> void:
	var p := along(BEND - 1.0)
	var d := (along(BEND - 1.5) - along(BEND - 2.5)).normalized()
	var at := p + Vector2(d.y, -d.x) * 3.0 + d * 2.0
	_arrow = put(&"vp_turnsign", g(at.x, at.y), atan2(-d.x, -d.y))
	_turn(true)


func _turn(at_once := false) -> void:
	var b := _arrow.find_child("Board", true, false) as Node3D
	var to := 0.0 if _right_way else PI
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


## Eight showers, used in turn.
func _drop_ready() -> void:
	if _leaf_mats.is_empty():
		for c in COLORS:
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = c
			_leaf_mats.append(m)
	var src := GameProps.make(&"vp_leaf")
	var mesh := (src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	for i in 8:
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
	_grow()
	_right_way = false
	if _arrow != null:
		_turn(true)
	_write()


func _grow() -> void:
	for t: Node3D in bare:
		if not is_instance_valid(t):
			continue
		var c := t.find_child("Crown", true, false) as MeshInstance3D
		c.show()
		c.set_instance_shader_parameter(&"dither_fade", 1.0)
	bare.clear()


func hours() -> void:
	_write()


func offer(p: Vector3) -> String:
	if state != IDLE or not pack.is_empty() and _over < 3.0:
		return ""
	if Vector2(p.x, p.z).distance_to(LINE[0]) < 3.6 or Vector2(p.x, p.z).distance_to(BOARD) < 2.4:
		return "take a number"
	if _arrow != null and _arrow.global_position.distance_to(p) < 2.2:
		return "turn it"
	return ""


func use() -> bool:
	var p := player.global_position
	if offer(p) == "":
		return false
	if offer(p) == "take a number":
		_line_up()
		return true
	_right_way = not _right_way
	_turn()
	snd("strays/creak", _arrow.global_position, -3.0, 1.3)
	if _right_way:
		say(_arrow, "There. Somepony turned it.", 2.4, 0.3)
	return true


func stop() -> void:
	busy = false
	if state == SET:
		_lens_home()
		player.call("let_go")
	state = IDLE
	top_line("")
	_clear_pack()
	_wait.clear()
	if _worn:
		_worn = false
		FlankNumber.take_off(player)


func _lens_home() -> void:
	if rig() != null and rig().has_method("stand_back"):
		rig().call("stand_back", 0.0)


func _clear_pack() -> void:
	for r in pack:
		if is_instance_valid(r.n):
			(r.n as Node).queue_free()
	pack.clear()


# --- the race ---------------------------------------------------------------------------------------------------------

func _spot(m: float, side: float) -> Vector3:
	var p := along(m)
	var d := (along(m + 1.4) - along(m - 1.4)).normalized()
	return g(p.x - d.y * side, p.y + d.x * side)


func _way(m: float) -> float:
	var d := along(m + 1.0) - along(maxf(0.0, m - 0.4))
	return atan2(-d.x, -d.y)


## Read while everypony stands at the line: each was read from the disk in the stride it was first heard in.
const HEARD: Array[String] = ["everfree/leaves_1", "everfree/leaves_2", "everfree/leaves_3", "everfree/leaves_4", "gorge/tick", "gorge/go", "gala/tug", "gala/pop", "rainboom/bonk", "rainboom/cheer"]
var _sounds: Array[AudioStream] = []


func _line_up() -> void:
	if _sounds.is_empty():
		for f in HEARD:
			_sounds.append(load("res://assets/audio/scenes/%s.wav" % f))
	_clear_pack()
	_grow()
	state = SET
	busy = true
	_t = 0.0
	_count = 0
	_over = -1.0
	_hold = _spot(-0.6, YOURS)
	var d := along(1.0) - LINE[0]
	_hold -= Vector3(d.x, 0, d.y).normalized() * 0.9
	player.call("carry_to", _hold, true)
	player.call("carried_facing", _way(0.0))
	if rig() != null and rig().has_method("reset_look"):
		rig().call("reset_look", _way(0.0))
		rig().call("stand_back", 6.8)
	_worn = FlankNumber.put_on(player, 5) != null
	burst(&"puff", _hold + Vector3(0, 0.9, 0), Color(1.0, 0.98, 0.9, 0.9), 6, 0.8, 0.6, 0.5, 0.4)
	snd("beach/tag", _hold)
	_wait.assign(_who_runs())


func _who_runs() -> Array:
	var owned := _yours()
	return RACERS.keys().filter(func(id: StringName) -> bool: return owned.has(id) and not sent(id) and not StageActor.out_there(get_tree(), id))


## One a frame, once her body has been read (StageActor.at_hand).
func _stand_up() -> void:
	for id in _wait:
		if not StageActor.may_stand(id):
			continue
		_wait.erase(id)
		var side: float = RACERS[id][1]
		var a := StageActor.spawn(self, id, _behind(side)).only_one()
		a.rotation.y = _way(0.0)
		FlankNumber.put_on(a, RACERS[id][0])
		if id == &"rainbowdash":
			_rope(a)
		a.express(&"smug" if id != &"twilight" else &"happy")
		pack.append({"id": id, "n": a, "m": -0.9, "side": side, "at": side, "pace": float(RACERS[id][2]), "how": "run", "t": 0.0, "home": -1.0, "v": 0.0})
		return


func _behind(side: float) -> Vector3:
	var d := (along(1.0) - LINE[0]).normalized()
	return g(LINE[0].x - d.x * 0.9 - d.y * side, LINE[0].y - d.y * 0.9 + d.x * side)


## Three times round her, wings and all.
func _rope(a: StageActor) -> void:
	var sk := a.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var b := sk.find_bone("DEF_Hip")
	if b < 0:
		return
	var on := BoneAttachment3D.new()
	on.name = "Rope"
	on.bone_name = "DEF_Hip"
	sk.add_child(on)
	var m := paint(Color(0.93, 0.76, 0.36), "run_rope")
	var ring := TorusMesh.new()
	ring.inner_radius = 0.268
	ring.outer_radius = 0.304
	ring.rings = 28
	ring.ring_segments = 8
	for i in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = ring
		mi.material_override = m
		mi.set_meta(&"own_paint", true)
		on.add_child(mi)
		mi.transform = sk.get_bone_global_rest(b).affine_inverse() * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 + 0.10 * (i - 1)).scaled(Vector3(1.0, 0.86, 1.0)), Vector3(0, 0.905, -0.03 - 0.05 * i))


func _physics_process(delta: float) -> void:
	if state != SET:
		return
	# (She is held to the line, and hops on every number like the rest of them.)
	player.call("carry_to", _hold + Vector3(0, _hop(), 0), true)
	player.call("carried_facing", _way(0.0))


func _hop() -> float:
	var k := fmod(_t - 0.4, 0.8) / 0.34
	return 0.24 * sin(k * PI) if _count > 0 and _count < 4 and k >= 0.0 and k < 1.0 else 0.0


func _process(delta: float) -> void:
	var p := Vector2(player.global_position.x, player.global_position.z)
	var v: Vector3 = player.velocity
	_t += delta
	if near:
		_clear_lens()
		if state == IDLE and p.distance_to(LINE[0]) < 26.0:
			# (Asked for while you are still on your way to the line.)
			_asked -= delta
			if _asked < 0.0:
				_asked = 0.5
				for id: StringName in _who_runs():
					StageActor.may_stand(id)
	if Vector2(v.x, v.z).length() > GALLOP and state != SET:
		for t in trees:
			if is_instance_valid(t) and Vector2(t.position.x, t.position.z).distance_to(p) < 6.2 and not bare.has(t):
				shed(t)
				break
	match state:
		SET:
			if not _wait.is_empty():
				_stand_up()
			for r in pack:
				(r.n as Node3D).global_position.y = _behind(r.side).y + _hop()
			if _t > 0.4 + 0.8 * _count:
				big(["3", "2", "1", "RUN!"][_count], 0.75 if _count < 3 else 1.0)
				snd("gorge/tick" if _count < 3 else "gorge/go", player.global_position, 0.0, 1.0)
				_count += 1
				if _count == 4:
					state = RUN
					busy = false
					_t = 0.0
					_wait.clear()
					_lens_home()
					player.call("let_go")
					snd("rainboom/cheer", player.global_position, -6.0)
		RUN:
			top_line("%.1f" % _t + ("   %d / %d" % [place(), pack.size() + 1] if not pack.is_empty() else ""))
			if _far_on(p) > long() - 5.0 and p.distance_to(along(long() - 2.0)) < 4.2:
				_won()
			elif _t > 40.0 or p.distance_to(_nearest(p)) > 16.0:
				state = IDLE
				_over = 0.0
				top_line("")
	if not pack.is_empty() and state != SET:
		for r in pack:
			_go(r, p, delta)
		if _over >= 0.0:
			_over += delta
			_send_home(delta)
	elif _over >= 0.0 and _worn:
		_over += delta
		if _over > 12.0:
			_worn = false
			FlankNumber.take_off(player)


## Her place now: you before those who are further back.
func place() -> int:
	var you := _far_on(Vector2(player.global_position.x, player.global_position.z))
	return 1 + pack.filter(func(r: Dictionary) -> bool: return r.home >= 0.0 or r.m > you and r.how != "lost").size()


func _one(id: StringName) -> Dictionary:
	for r in pack:
		if r.id == id:
			return r
	return {}


func _go(r: Dictionary, you: Vector2, delta: float) -> void:
	if not is_instance_valid(r.n):
		return
	var a: StageActor = r.n
	r.t += delta
	var m: float = r.m
	var pace: float = r.pace
	var gap := m - _far_on(you)
	var up := 0.0
	var end := long() - 2.0
	var other := _one(&"applejack" if r.id == &"rainbowdash" else &"rainbowdash")
	match String(r.how):
		"run":
			if r.id != &"twilight":
				# A length or two ahead of you, neck and neck.
				pace *= clampf(1.0 - (gap - 3.5) * 0.06, 0.62, 1.18)
				if r.id == &"applejack" and m > BEND and not _right_way:
					r.how = "lost"
					r.t = 0.0
				elif r.id == &"rainbowdash" and m > end * 0.68:
					r.how = "fly"
					r.t = 0.0
					_untie(a)
				elif r.id == &"applejack" and m > end * 0.80 and not other.is_empty() and other.how == "fly":
					r.how = "bite"
					other.how = "bitten"
					r.t = 0.0
					other.t = 0.0
					say(a, "Mmmf! No WINGS!", 2.0)
					snd("gala/tug", a.global_position)
		"fly":
			pace = 8.6
			up = 1.15 * smoothstep(0.0, 0.5, float(r.t))
			if not other.is_empty() and other.how == "run":
				pace = 7.4
		"bite", "bitten":
			# One pulls, the other digs in; and in they come, when everypony else is.
			pace = 0.9 + 0.7 * sin(float(r.t) * 7.0)
			var first := r if r.how == "bitten" else other
			if r.how == "bite":
				m = lerpf(m, float(first.m) - 1.75, 1.0 - exp(-9.0 * delta))
				r.at = lerpf(r.at, first.at, 1.0 - exp(-7.0 * delta))
				pace = 0.0
				if fmod(float(r.t), 0.22) < delta:
					burst(&"puff", a.global_position + Vector3(0, 0.15, 0), Color(0.93, 0.86, 0.70, 0.8), 2, 0.7, 0.5, 0.6, 0.5)
			else:
				up = 0.75 + 0.15 * sin(float(r.t) * 9.0)
			if _over >= 0.0 and pack.all(func(o: Dictionary) -> bool: return o.home >= 0.0 or o.how in ["bite", "bitten", "lost"]):
				pace *= 3.4
			else:
				pace *= clampf((end - 1.5 - float(first.m)) * 0.5, 0.0, 1.0)
		"lost":
			_astray(r, a, delta)
			return
		"in":
			pace = lerpf(float(r.v), 0.0, 1.0 - exp(-2.6 * delta))
		"home":
			return
	r.v = pace
	m += pace * delta
	r.m = m
	if r.home < 0.0 and m > end:
		_home(r, a, other)
	# (Round you, not through you.)
	var at := _spot(minf(m, long() + 3.0), r.at)
	if m > long():
		var d := (LINE[-1] - LINE[-2]).normalized() * (m - long())
		at = g(along(long()).x + d.x - 0.12 * r.at, along(long()).y + d.y + r.at)
	var off := Vector2(at.x, at.z) - you
	var want: float = r.side
	if off.length() < 1.5 and r.how == "run":
		want += signf(r.side - YOURS) * 1.2
	r.at = lerpf(r.at, want, 1.0 - exp(-3.0 * delta)) if r.how != "bite" else r.at
	a.global_position = at + Vector3(0, up, 0)
	var yaw := _way(clampf(m, 0.0, long() - 1.1))
	a.rotation.y = lerp_angle(a.rotation.y, yaw, 1.0 - exp(-10.0 * delta))
	_legs(a, 0.0 if up > 0.4 else (3.2 if r.how == "bite" else pace))
	if up <= 0.0 and pace > GALLOP:
		for t in trees:
			if is_instance_valid(t) and not bare.has(t) and Vector2(t.position.x - at.x, t.position.z - at.z).length() < 5.0:
				shed(t)
				break


static func _legs(a: StageActor, speed: float) -> void:
	if a.anim == null:
		return
	var c := Gait.clip_for_speed(speed, speed > 4.0)
	if not a.anim.has_animation(c):
		c = &"gallop" if speed > 4.0 else &"trot"
	if a.anim.current_animation != c:
		a.anim.play(c, 0.18)
	a.anim.speed_scale = Gait.playback_scale_for_clip(c, speed)


func _untie(a: StageActor) -> void:
	for n: Node in a.find_children("Rope", "BoneAttachment3D", true, false):
		n.queue_free()
	burst(&"puff", a.global_position + Vector3(0, 1.0, 0), Color(0.95, 0.85, 0.55, 0.9), 7, 1.0, 0.8, 0.6, 0.4)
	snd("gala/pop", a.global_position)
	if a.flight != null:
		a.flight.take_off()
	say(a, "Oops. It slipped.", 1.8)


## Where the arrow said.
func _astray(r: Dictionary, a: StageActor, delta: float) -> void:
	var goes := clampf(7.4 - maxf(0.0, float(r.t) - 1.5) * 4.0, 0.0, 7.4)
	var d := Vector2(-0.93, -0.37)
	var q := Vector2(a.global_position.x, a.global_position.z) + d * goes * delta
	a.global_position = g(q.x, q.y)
	a.rotation.y = lerp_angle(a.rotation.y, atan2(-d.x, -d.y) if goes > 0.5 else atan2(d.x, d.y), 1.0 - exp(-6.0 * delta))
	_legs(a, goes)
	if goes <= 0.5 and not r.has("said"):
		r["said"] = true
		a.express(&"worried")
		say(a, "This ain't the way. Is it?", 2.6)


func _home(r: Dictionary, a: StageActor, other: Dictionary) -> void:
	r.home = _t
	if r.how == "bitten" or r.how == "fly":
		if a.flight != null:
			a.flight.land()
	if r.how == "bitten":
		other.how = "in"
		other.home = _t
		other.v = 1.0
		snd("rainboom/bonk", a.global_position, -4.0)
		burst(&"puff", a.global_position + Vector3(0, 0.4, 0), Color(0.93, 0.86, 0.70, 0.9), 10, 1.4, 1.0, 0.8, 0.8)
		a.express(&"grin")
		say(a, "We TIED!", 1.6)
		(other.n as StageActor).express(&"deadpan")
		create_tween().tween_callback(func() -> void:
			if is_instance_valid(other.n):
				say(other.n, "For last.", 2.2)).set_delay(1.9)
	elif r.how == "fly":
		a.express(&"smug")
		say(a, "What wings?", 2.2)
	elif r.id == &"twilight":
		a.express(&"happy")
		say(a, "Just like the book said!", 2.4)
	else:
		a.express(&"happy")
	r.how = "in"


## When it is all over they stand about, then trot off, and are gone once nopony looks.
func _send_home(delta: float) -> void:
	if _over < 9.0:
		return
	var cam := get_viewport().get_camera_3d()
	for r in pack.duplicate():
		if not is_instance_valid(r.n):
			pack.erase(r)
			continue
		var a: StageActor = r.n
		r.how = "home"
		var d := Vector3(0.97, 0, 0.22) if r.id != &"twilight" else Vector3(0.90, 0, -0.42)
		var q := a.global_position + d * 3.4 * delta
		a.global_position = g(q.x, q.z)
		a.rotation.y = lerp_angle(a.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-4.0 * delta))
		_legs(a, 3.4)
		var seen := cam != null and cam.is_position_in_frustum(a.global_position + Vector3(0, 0.8, 0))
		if _over > 11.0 and (not seen or cam.global_position.distance_to(a.global_position) > 34.0) or _over > 24.0:
			pack.erase(r)
			a.queue_free()
	if pack.is_empty() and _worn:
		_worn = false
		FlankNumber.take_off(player)


## How far along the course `p` is. (Where it runs past itself, by where you were.)
var _was_on := 0.0
func _far_on(p: Vector2) -> float:
	if state == SET:
		_was_on = 0.0
	var best := INF
	var out := _was_on
	var s := 0.0
	for i in LINE.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, LINE[i], LINE[i + 1])
		var on := s + LINE[i].distance_to(q)
		var far := q.distance_to(p) + (0.0 if absf(on - _was_on) < 14.0 else 30.0)
		if far < best:
			best = far
			out = on
		s += LINE[i].distance_to(LINE[i + 1])
	_was_on = out
	return out


func _nearest(p: Vector2) -> Vector2:
	var best := LINE[0]
	for i in LINE.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, LINE[i], LINE[i + 1])
		if q.distance_to(p) < best.distance_to(p):
			best = q
	return best


const PLACES: Array[String] = ["First", "Second", "Third", "Fourth"]


func _won() -> void:
	state = IDLE
	_over = 0.0
	top_line("")
	var secs := snappedf(_t, 0.1)
	var was := float(story("run_best", 0.0))
	if was <= 0.0 or secs < was:
		keep("run_best", secs)
	_write()
	var at := player.global_position
	var nth := 1 + pack.filter(func(r: Dictionary) -> bool: return r.home >= 0.0).size()
	big("%s! %.1f" % [PLACES[nth - 1], secs], 2.0)
	burst(&"star", at + Vector3(0, 1.5, 0), Color(1.0, 0.8, 0.3), 12 if secs <= PAR else 6, 2.2, 1.8, 1.3, 0.7)
	snd("rainboom/cheer", at, -2.0)
	var bits := 0
	if _once("run_paid"):
		bits += PAY
	if secs <= PAR and _once("run_fast"):
		bits += PAY_FAST
	if bits > 0:
		ranch.call("_pay_winnings", bits)
	var line := "%.1f seconds. " % secs + ("You beat the time!" if secs <= PAR else "%.1f to beat." % PAR)
	ranch.call("_toast", line + (" +%d bits" % bits if bits > 0 else ""))


func _once(key: String) -> bool:
	if int(story(key, -1)) == day:
		return false
	keep(key, day)
	return true
