extends "res://world/valley_place.gd"
## THE LAST POND OF WINTER. "Winter Wrap Up" (mlp.fandom.com gallery, looked at 2026-12-27): blue ice with pale scratches, Pinkie
## cutting it, white mounds, snow on the trees, the green plow with yellow spokes and its yellow flag with an apple. Everything on
## the list is ticked but one. So: one corner of winter, and you may skate on it. You have no brakes. Twilight had none either.

const MID := Vector2(62.5, -130.3)
const HALF := Vector2(9.6, 3.7)
const PUSH := 7.5
const TOP := 9.5
const DRAG := 0.32
const MARKS := 260
const DRIFTS := [["a", 62.0, -136.6, 0.0, 1.5], ["a", 72.5, -134.6, 0.4, 1.1], ["a", 52.0, -135.0, -0.4, 1.2], ["b", 49.6, -130.4, 1.4, 1.0], ["b", 75.6, -130.2, 1.6, 1.0],
	["c", 52.6, -126.8, 0.7, 1.0], ["b", 57.0, -123.9, 0.25, 0.8], ["c", 71.5, -125.8, -0.5, 1.0], ["c", 74.3, -126.8, -0.9, 0.8]]
const ON_AT := Vector2(65.0, -125.2)
var ice: float
var on := false
var vel := Vector3.ZERO
var _yaw := 0.0
var _pos := Vector3.ZERO
var _marks: MultiMesh
var _mark_n := 0
var _last := Vector3.INF
## How far round you have gone one way since you last went the other.
var _turned := 0.0
var _first_loop := 0
var _eight_day := -1
var _flag: Node3D
var _t := 0.0


func mid() -> Vector2:
	return MID


func pieces() -> Array[Callable]:
	var out: Array[Callable] = [_sheet, _plow, _things, _path]
	for d: Array in DRIFTS:
		out.append(_drift.bind(d))
	out.append(_caps)
	return out


func _sheet() -> void:
	ice = g(MID.x, MID.y + 5.4).y + 0.02
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var n := 40
	for i in n:
		for k: int in [-1, i, i + 1]:
			var a := TAU * k / n
			st.add_vertex(Vector3.ZERO if k < 0 else Vector3(cos(a) * (HALF.x + 2.6), 0, sin(a) * (HALF.y + 1.9)))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.albedo_color = Color(0.74, 0.90, 0.98)
	mat.roughness = 0.35
	m.material_override = mat
	add_child(m)
	m.position = Vector3(MID.x, ice, MID.y)
	_shore()
	var body := StaticBody3D.new()
	body.collision_layer = CollisionLayers.PROPS
	body.collision_mask = 0
	body.set_meta(&"step_surface", &"hoof_stone")
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(HALF.x * 2.0 + 1.0, 0.4, HALF.y * 2.0 + 1.0)
	cs.shape = box
	body.add_child(cs)
	add_child(body)
	body.position = Vector3(MID.x, ice - 0.2, MID.y)
	# The scratches: the old ones, then yours.
	_marks = MultiMesh.new()
	_marks.transform_format = MultiMesh.TRANSFORM_3D
	var q := PlaneMesh.new()
	q.size = Vector2(0.055, 1.0)
	_marks.mesh = q
	_marks.instance_count = MARKS
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = _marks
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color(0.92, 0.98, 1.0)
	mm.material_override = white
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mm)
	for i in MARKS:
		_marks.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(MID.x, ice - 1.0, MID.y)))
	for loop in 5:
		var c := MID + Vector2(sin(loop * 2.2) * 5.6, cos(loop * 3.7) * 1.5)
		var r := 1.1 + 0.35 * (loop % 3)
		for i in 15:
			var a := loop + i * 0.36
			var b := loop + (i + 1) * 0.36
			_scratch(Vector3(c.x + cos(a) * r * 1.5, ice, c.y + sin(a) * r * 0.8), Vector3(c.x + cos(b) * r * 1.5, ice, c.y + sin(b) * r * 0.8))


## Snow lying on the grass all round it, ragged at the edge.
func _shore() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 72
	var ring := func(i: int, k: float) -> Vector3:
		var a := TAU * (i % n) / n
		var wide := 1.02 + k * (0.42 + 0.10 * sin(a * 5.0 + 1.0) + 0.06 * sin(a * 11.0))
		var x := MID.x + cos(a) * (HALF.x + 0.9) * wide
		var z := MID.y + sin(a) * (HALF.y + 1.1) * (wide + k * 0.28)
		var h: float = maxf(g(x, z).y, ice) + (0.10 if k > 0.0 and k < 1.0 else (0.05 if k == 0.0 else -0.05))
		return Vector3(x, h, z)
	for i in n:
		for r in 3:
			var k0 := r / 3.0
			var k1 := (r + 1) / 3.0
			for v: Vector3 in [ring.call(i, k0), ring.call(i, k1), ring.call(i + 1, k1), ring.call(i, k0), ring.call(i + 1, k1), ring.call(i + 1, k0)]:
				st.set_smooth_group(0)
				st.add_vertex(v)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.97, 1.0)
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _scratch(a: Vector3, b: Vector3) -> void:
	var d := b - a
	var basis_ := Basis(Vector3.UP, atan2(d.x, d.z)) * Basis.from_scale(Vector3(1, 1, d.length() * 1.05))
	_marks.set_instance_transform(_mark_n % MARKS, Transform3D(basis_, (a + b) * 0.5 + Vector3(0, 0.012, 0)))
	_mark_n += 1


func _drift(d: Array) -> void:
	put(StringName("vp_drift_" + String(d[0])), g(d[1], d[2]) - Vector3(0, 0.1, 0), d[3], true, d[4])


func _plow() -> void:
	put(&"vp_plow", g(46.8, -127.0), 0.9)
	_flag = put(&"vp_flag", g(44.6, -125.0), 0.0)


func _things() -> void:
	var l := put(&"vp_list", g(68.6, -123.4), 0.35)
	small(l)
	for i in 4:
		small(put(&"vp_skates", g(66.6 + 0.34 * (i % 2), -123.7 + 0.42 * (i / 2)) + Vector3(0, 0.05, 0), 0.4 + i * 0.7, false))


## On the trees that stand by: from their tops down.
func _caps() -> void:
	if world == null or not is_inside_tree():
		return
	var space := get_world_3d().direct_space_state
	for t: Vector3 in world.get("tree_spots"):
		if Vector2(t.x - MID.x, t.z - MID.y).length() > 22.0 or absf(t.x - MID.x) > 21.0:
			continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(t + Vector3(0, 30, 0), t + Vector3(0, 1.5, 0), CollisionLayers.CANOPY | CollisionLayers.PROPS))
		if not hit.is_empty() and float(hit.position.y) - t.y > 3.0:
			put(&"vp_snowcap", hit.position + Vector3(0, 0.1, 0), t.x, false, 4.6)


func _path() -> void:
	put(&"vp_to_snow", g(44.0, -109.5), -1.1)
	stones([Vector2(45.5, -111.0), Vector2(52.0, -116.0), Vector2(60.0, -120.0), Vector2(64.5, -123.4)])


func inside(p: Vector3, slack := 1.0) -> bool:
	return Vector2((p.x - MID.x) / HALF.x, (p.z - MID.y) / HALF.y).length() < slack


func offer(p: Vector3) -> String:
	if on:
		return "stop"
	return "skate" if Vector2(p.x - ON_AT.x, p.z - ON_AT.y).length() < 3.6 or inside(p, 1.35) else ""


func use() -> bool:
	if on:
		stop()
		return true
	on = true
	busy = true
	var k := Vector2((player.global_position.x - MID.x) / HALF.x, (player.global_position.z - MID.y) / HALF.y)
	k = k.limit_length(0.85)
	_pos = Vector3(MID.x + k.x * HALF.x, ice, MID.y + k.y * HALF.y)
	var way := Vector3(MID.x - _pos.x, 0, MID.y - _pos.z).normalized()
	vel = way * 3.4
	_yaw = atan2(-way.x, -way.z)
	_turned = 0.0
	_first_loop = 0
	_last = _pos
	snd("gala/slide", _pos, -4.0, 1.4)
	return true


func stop() -> void:
	if not on:
		return
	on = false
	busy = false
	# Off, onto the grass by the list, if she is near it; else where she stands.
	player.call("carry_to", _pos + Vector3(0, 0.03, 0))
	player.call("let_go")


func _physics_process(delta: float) -> void:
	if not on:
		return
	if Cinematic.is_playing():
		stop()
		return
	var cam := get_viewport().get_camera_3d()
	var f := -cam.global_basis.z if cam != null else Vector3.FORWARD
	f = (f * Vector3(1, 0, 1)).normalized()
	var stick := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	glide(f * -stick.y + f.cross(Vector3.UP) * stick.x, delta)
	player.call("carry_to", _pos)
	player.call("carried_facing", _yaw, clampf(-_spin * 0.06, -0.22, 0.22))


var _spin := 0.0
## `wish`: where the stick pushes, in the world.
func glide(wish: Vector3, delta: float) -> void:
	vel += wish.limit_length(1.0) * PUSH * delta
	vel *= exp(-DRAG * delta)
	vel = vel.limit_length(TOP)
	var was := atan2(vel.x, vel.z)
	_pos += vel * delta
	var k := Vector2((_pos.x - MID.x) / HALF.x, (_pos.z - MID.y) / HALF.y)
	if k.length() > 1.0:
		_bump(k)
	if vel.length() > 0.8:
		var to := atan2(-vel.x, -vel.z)
		var d := angle_difference(_yaw, to)
		_yaw = lerp_angle(_yaw, to, 1.0 - exp(-7.0 * delta))
		_spin = lerpf(_spin, clampf(d * 7.0, -4.0, 4.0), 1.0 - exp(-6.0 * delta))
		_eight(angle_difference(_went, was))
	_went = was
	if _last.distance_to(_pos) > 0.32:
		if _last.distance_to(_pos) < 1.5:
			_scratch(_last, _pos)
		_last = _pos


var _went := 0.0
## Once round one way, then once round the other.
func _eight(d: float) -> void:
	if absf(d) > 0.6:
		return
	_turned = _turned + d if signf(d) == signf(_turned) or absf(d) < 0.002 else _turned * 0.985 + d
	if absf(_turned) > TAU * 0.8:
		var way := int(signf(_turned))
		_turned = 0.0
		if _first_loop == -way:
			_first_loop = 0
			_bow()
		else:
			_first_loop = way


func _bow() -> void:
	burst(&"star", _pos + Vector3(0, 1.4, 0), Color(1.0, 0.86, 0.35), 12, 2.0, 1.6, 1.2, 0.7)
	snd("gala/fanfare", _pos, -5.0)
	if _eight_day != day:
		_eight_day = day
		ranch.call("_pay_winnings", 25)
		ranch.call("_toast", "A figure eight! +25 bits")


## Into the snow, and out of it again.
func _bump(k: Vector2) -> void:
	var out := Vector3(k.x / HALF.x, 0, k.y / HALF.y).normalized()
	k = k.normalized() * 0.995
	_pos.x = MID.x + k.x * HALF.x
	_pos.z = MID.y + k.y * HALF.y
	var hard := vel.dot(out)
	vel -= out * hard * 1.45
	if hard > 2.6:
		burst(&"puff", _pos + out * 0.5 + Vector3(0, 0.7, 0), Color(1, 1, 1, 0.95), 14, 1.8, 1.8, 0.9, 0.8)
		snd("cloud/snow", _pos, 0.0, 0.9)
		if hard > 5.0:
			say(player, ["Oof.", "Brakes!", "I meant to do that."][_mark_n % 3], 1.6)


func _process(delta: float) -> void:
	_t += delta
	if _flag != null:
		(_flag.find_child("Cloth", true, false) as Node3D).rotation.y = 0.5 + 0.22 * sin(_t * 1.7) + 0.1 * sin(_t * 4.1)
