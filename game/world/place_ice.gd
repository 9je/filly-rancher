extends "res://world/valley_place.gd"
## THE LAST POND OF WINTER. "Winter Wrap Up" (mlp.fandom.com gallery, looked at 2026-12-27): blue ice with pale scratches, Pinkie
## cutting it, white mounds, snow on the trees, the green plow with yellow spokes and its yellow flag with an apple;
## the banks a hoof high, blue in their folds; round trees up the slope behind with the snow still on them, and the slope half cleared; Rarity's heap of nests with
## ribbon in them, and Twilight's, which "needs to be condemned". Everything on the list is ticked but one. So: one corner of winter, and you may skate on it. You have no brakes. Twilight had none either.

const MID := Vector2(58.5, -127.6)
## (No further back and no further east: rocks and the foot of the hill come up through it there.)
const HALF := Vector2(9.2, 2.6)
const PUSH := 7.5
const TOP := 9.5
const DRAG := 0.32
const MARKS := 260
const DRIFTS := [["b", 46.6, -131.4, 1.4, 1.0], ["b", 71.6, -129.0, 1.6, 1.0], ["c", 47.0, -123.6, 0.7, 0.8], ["c", 71.6, -125.6, -0.9, 0.8],
	["b", 53.6, -123.5, 0.15, 0.55], ["c", 56.6, -123.3, -0.2, 0.5], ["b", 65.6, -123.9, -0.25, 0.42], ["a", 57.5, -132.6, 0.1, 0.75], ["a", 65.6, -130.5, -0.5, 0.62]]
## The slope behind: half of its snow is cleared. What still lies there: [x, z, half as wide, half as deep]; and its trees: [x, z, size]
const PATCHES := [[47.5, -134.0, 3.3, 1.3], [54.9, -134.8, 2.7, 1.4], [62.6, -134.2, 3.0, 1.2], [70.4, -134.8, 2.8, 1.4], [51.0, -139.6, 3.4, 1.6], [60.4, -139.0, 4.0, 1.6], [67.6, -140.4, 3.4, 1.7], [56.0, -144.0, 3.6, 1.6],
	# (And over the foot of the hill and the rocks at the northeast end, that came up through the ice and the bank; the last number: how much thicker.)
	[62.9, -131.2, 2.1, 1.8, 1.1], [65.6, -130.9, 1.9, 1.2, 1.3], [72.4, -130.6, 2.8, 2.7, 1.8]]
const TREES := [[50.8, -131.9, 0.8], [55.4, -132.3, 0.9], [60.6, -132.2, 0.8], [45.0, -133.4, 0.95], [50.6, -134.6, 1.05], [57.6, -134.3, 0.85], [61.2, -136.8, 1.15], [66.4, -134.6, 1.0], [72.4, -134.6, 1.05], [53.2, -138.4, 1.2], [47.6, -138.6, 1.1], [64.8, -139.6, 1.2], [70.4, -139.0, 1.1], [58.0, -142.6, 1.2]]
const ON_AT := Vector2(61.0, -124.6)
var ice: float
var on := false
var vel := Vector3.ZERO
var _yaw := 0.0
var _pos := Vector3.ZERO
var _marks: MultiMesh
var _mark_n := 0
var _last := Vector3.INF
## How far round you have gone, all told, and the furthest it has been each way since the last loop.
var _turned := 0.0
var _least := 0.0
var _most := 0.0
var _first_loop := 0
var _flag: Node3D
var _t := 0.0


func mid() -> Vector2:
	return MID


func pieces() -> Array[Callable]:
	var out: Array[Callable] = [_sheet]
	for i in BANK.size():
		out.append(_bank_ring.bind(i))
	out.append_array([_shore, _woods, _plow, _things, _path])
	for i in TREES.size():
		out.append(_foot.bind(i))
	out.append(_feet)
	for d: Array in PATCHES:
		out.append(_patch.bind(d))
	for d: Array in DRIFTS:
		out.append(_drift.bind(d))
	return out


func _sheet() -> void:
	# (Over the highest of the ground under it: it came up green through the edge.)
	ice = g(MID.x, MID.y + 4.2).y + 0.02
	for i in 48:
		var a := TAU * i / 48
		for k: float in [0.7, 1.0]:
			ice = maxf(ice, g(MID.x + cos(a) * (HALF.x + 0.9) * k, MID.y + sin(a) * (HALF.y + 1.1) * k).y + 0.02)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var n := 40
	for i in n:
		for k: int in [-1, i, i + 1]:
			var a := TAU * k / n
			st.add_vertex(Vector3.ZERO if k < 0 else Vector3(cos(a) * (HALF.x + 1.9), 0, sin(a) * (HALF.y + 1.8)))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = paint(Color(0.40, 0.72, 0.95), "valley_ice")
	add_child(m)
	m.position = Vector3(MID.x, ice, MID.y)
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
	q.size = Vector2(0.085, 1.0)
	_marks.mesh = q
	_marks.instance_count = MARKS
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = _marks
	mm.material_override = paint(Color(1.0, 1.0, 1.0), "valley_scratch")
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


## A bank of snow all round it, a hoof high: a blue lip over the ice, white and round on top, and blue again where it ends. [how far
## out, how high, blue below it]
## (A row every 0.4 m: where the hill comes down to the ice a green ridge of it stood a meter out of the snow between two rows.)
const BANK := [[0.0, -0.02], [0.04, 0.30], [0.16, 0.50], [0.29, 0.56], [0.42, 0.58], [0.56, 0.50], [0.70, 0.40], [0.81, 0.30], [0.90, 0.20], [1.0, -0.16]]
## Northeast it goes on up over the foot of the hill: grass and a rock lay between the end of the snow and the slope.
const NE := -0.62

const ROUND := 96
var _bank := PackedVector3Array()
func _bank_ring(r: int) -> void:
	for i in ROUND:
		var a := TAU * i / ROUND
		var out := Vector2(cos(a) / (HALF.x + 0.9), sin(a) / (HALF.y + 1.1)).normalized()
		var wide := 2.5 + 0.65 * sin(a * 5.0 + 1.0) + 0.4 * sin(a * 11.0) + 0.25 * sin(a * 17.0 + 2.0) + 2.6 * exp(-pow(angle_difference(NE, a) / 0.42, 2.0))
		var k: float = BANK[r][0]
		var h: float = BANK[r][1]
		var p := Vector2(MID.x + cos(a) * (HALF.x + 0.9), MID.y + sin(a) * (HALF.y + 1.1)) + out * wide * k
		if h > 0.0:
			# (Trodden down where you go on.)
			h *= (1.0 + 0.26 * sin(a * 9.0 + k * 3.0) + 0.16 * sin(a * 21.0 + 1.0)) * (1.0 - 0.72 * smoothstep(2.6, 0.9, p.distance_to(ON_AT + Vector2(0, 0.6))))
		# (Up over the foot of the hill, where that comes down to the ice.)
		var lies := _on_hill(p.x, p.y).y if p.y < -128.5 else g(p.x, p.y).y
		_bank.append(Vector3(p.x, maxf(lies, ice) + h, p.y))


func _shore() -> void:
	_snow(_bank, ROUND, BANK.size(), func(r: int, i: int) -> int:
		if r == 0 or r == BANK.size() - 2:
			return 1
		return 2 if sin(TAU * i / ROUND * 9.0 + float(BANK[r][0]) * 3.0 + 2.6) > 0.45 else 0)
	_bank = PackedVector3Array()


## Rings of `n` corners, from the inside out: white, and `tone` (ring, corner) says where it is 1: blue, out of the sun, or 2: a
## fold, a little blue.
func _snow(pts: PackedVector3Array, n: int, rings: int, tone: Callable) -> void:
	var into := [PackedVector3Array(), PackedVector3Array(), [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]]
	_heap(into, pts, n, rings, tone)
	_white(into)


## One more heap into [corners, which way each looks, the triangles of each of the three tones].
static func _heap(into: Array, pts: PackedVector3Array, n: int, rings: int, tone: Callable) -> void:
	var first: int = into[0].size()
	var up := PackedVector3Array()
	up.resize(pts.size())
	for r in rings:
		for i in n:
			var along := pts[r * n + (i + 1) % n] - pts[r * n + (i + n - 1) % n]
			var out := pts[mini(r + 1, rings - 1) * n + i] - pts[maxi(r - 1, 0) * n + i]
			var u := along.cross(out)
			up[r * n + i] = (u if u.y >= 0.0 else -u).normalized() if u.length_squared() > 1e-9 else Vector3.UP
	into[0].append_array(pts)
	into[1].append_array(up)
	for r in rings - 1:
		for i in n:
			var a := first + r * n + i
			var b := first + r * n + (i + 1) % n
			into[2][tone.call(r, i)].append_array(PackedInt32Array([a, a + n, b + n, a, b + n, b]))


func _white(from: Array) -> void:
	var ix: Array = from[2]
	var mesh := ArrayMesh.new()
	for k in 3:
		if ix[k].is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = from[0]
		arr[Mesh.ARRAY_NORMAL] = from[1]
		arr[Mesh.ARRAY_INDEX] = ix[k]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(mesh.get_surface_count() - 1, paint([Color(0.99, 0.99, 1.0), Color(0.60, 0.80, 0.97), Color(0.83, 0.91, 0.99)][k], ["valley_snow", "valley_snow_shade", "valley_snow_fold"][k]))
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## One lot the weather team has not got to: thick, and blue along its lower edge.
const PATCH_AT := [[0.0, 0.62], [0.36, 0.60], [0.66, 0.52], [0.88, 0.34], [1.0, -0.28]]
const PATCH_ROUND := 24
func _patch(d: Array) -> void:
	var pts := PackedVector3Array()
	for r: Array in PATCH_AT:
		for i in PATCH_ROUND:
			var a := TAU * i / PATCH_ROUND
			var k: float = r[0] * (1.0 + 0.13 * sin(a * 3.0 + d[0]) + 0.08 * sin(a * 7.0 + d[1]))
			pts.append(_on_hill(d[0] + cos(a) * d[2] * k, d[1] + sin(a) * d[3] * k) + Vector3(0, r[1] * (float(d[4]) if d.size() > 4 and r[1] > 0.0 else 1.0), 0))
	_snow(pts, PATCH_ROUND, PATCH_AT.size(), func(r: int, i: int) -> int:
		var low := sin(TAU * i / PATCH_ROUND)
		return 1 if r == 3 and low > -0.2 else 2 if r == 2 and low > 0.25 else 0)


func _woods() -> void:
	var src := GameProps.make(&"vp_snowtree")
	var mi := src.find_child("Tree", true, false) as MeshInstance3D
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mi.mesh
	mm.instance_count = TREES.size()
	var body := StaticBody3D.new()
	body.collision_layer = CollisionLayers.PROPS
	body.collision_mask = 0
	body.add_to_group(&"lens_passes")
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.28
	cyl.height = 3.4
	for i in TREES.size():
		# (Its roots go 0.8 m down and the slope falls 2 m in one: half a meter up, as it was, they hung in the air.)
		var at := _on_hill(TREES[i][0], TREES[i][1]) + Vector3(0, 0.1, 0)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.3).scaled(Vector3.ONE * float(TREES[i][2])), at))
		var cs := CollisionShape3D.new()
		cs.shape = cyl
		body.add_child(cs)
		cs.position = at + Vector3(0, 1.1, 0)
	add_child(body)
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = mi.get_active_material(0)
	add_child(m)
	src.free()


## Each of them has a heap of snow round its foot that lies on the slope as the slope is.
const FOOT_AT := [[0.0, 0.62], [0.42, 0.56], [0.74, 0.34], [1.0, -0.30]]
const FOOT_ROUND := 12
var _heaps := [PackedVector3Array(), PackedVector3Array(), [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]]
func _foot(k: int) -> void:
	var t: Array = TREES[k]
	var pts := PackedVector3Array()
	for r: Array in FOOT_AT:
		for i in FOOT_ROUND:
			var a := TAU * i / FOOT_ROUND
			var out: float = r[0] * float(t[2]) * (1.25 + 0.18 * sin(a * 3.0 + k))
			pts.append(_on_hill(t[0] + cos(a) * out, t[1] + sin(a) * out) + Vector3(0, r[1], 0))
	_heap(_heaps, pts, FOOT_ROUND, FOOT_AT.size(), func(r: int, i: int) -> int:
		return 1 if r == 2 and sin(TAU * i / FOOT_ROUND) > -0.2 else 2 if r == 1 and sin(TAU * i / FOOT_ROUND) > 0.3 else 0)


func _feet() -> void:
	_white(_heaps)
	_heaps = []


func _scratch(a: Vector3, b: Vector3) -> void:
	var d := b - a
	var basis_ := Basis(Vector3.UP, atan2(d.x, d.z)) * Basis.from_scale(Vector3(1, 1, d.length() * 1.05))
	_marks.set_instance_transform(_mark_n % MARKS, Transform3D(basis_, (a + b) * 0.5 + Vector3(0, 0.012, 0)))
	_mark_n += 1


func _drift(d: Array) -> void:
	var n := put(StringName("vp_drift_" + String(d[0])), _on_hill(d[1], d[2]) - Vector3(0, 0.1, 0), d[3], true, d[4])
	for b: Node in n.find_children("*", "StaticBody3D", true, false):
		b.add_to_group(&"lens_passes")


func _plow() -> void:
	put(&"vp_plow", g(45.2, -127.4), 0.9)
	_flag = put(&"vp_flag", g(43.2, -125.4), 0.0)


func _things() -> void:
	put(&"vp_nests", g(52.2, -121.4), 0.25)
	var l := put(&"vp_list", g(68.6, -123.4), 0.35)
	small(l)
	for i in 4:
		small(put(&"vp_skates", g(66.6 + 0.34 * (i % 2), -123.7 + 0.42 * (i / 2)) + Vector3(0, 0.05, 0), 0.4 + i * 0.7, false))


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
	_t_on = 0.0
	_turned = 0.0
	_least = 0.0
	_most = 0.0
	_first_loop = 0
	_last = _pos
	snd("gala/slide", _pos, -4.0, 1.4)
	return true


func stop() -> void:
	if not on:
		return
	on = false
	busy = false
	if rig() != null and rig().has_method("stand_back"):
		rig().call("stand_back", 0.0)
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
	player.call("carry_to", _pos, true)
	_lens(delta)
	player.call("carried_facing", _yaw, clampf(-_spin * 0.06, -0.22, 0.22))


## A little back and a little down: it is the ice you look at.
func _lens(delta: float) -> void:
	var r := rig()
	if r == null or not r.has_method("stand_back"):
		return
	r.call("stand_back", 8.5)
	if r.has_method("get_look_pitch_degrees") and _t_on < 1.2:
		_t_on += delta
		var up := (-22.0 - float(r.call("get_look_pitch_degrees"))) * (1.0 - exp(-4.0 * delta))
		r.call("add_look_delta", 0.0, deg_to_rad(up) * (1.0 if bool(r.get("invert_look")) else -1.0))


var _t_on := 0.0
var _quiet := 0.0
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
	_turned += d
	_least = minf(_least, _turned)
	_most = maxf(_most, _turned)
	# (A flat eight goes about 240 degrees round at each end.)
	var way := 1 if _turned - _least > TAU * 0.56 else -1 if _most - _turned > TAU * 0.56 else 0
	if way == 0:
		return
	_least = _turned
	_most = _turned
	if _first_loop == -way:
		_first_loop = 0
		_bow()
	else:
		_first_loop = way


func _bow() -> void:
	burst(&"star", _pos + Vector3(0, 1.4, 0), Color(1.0, 0.86, 0.35), 12, 2.0, 1.6, 1.2, 0.7)
	snd("gala/fanfare", _pos, -5.0)
	if int(story("eight_day", -1)) != day:
		keep("eight_day", day)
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
		if hard > 5.0 and _t > _quiet:
			_quiet = _t + 2.4
			say(player, ["Oof.", "Brakes!", "I meant to do that."][_mark_n % 3], 1.6)


func _process(delta: float) -> void:
	_t += delta
	if _flag != null:
		(_flag.find_child("Cloth", true, false) as Node3D).rotation.y = 0.5 + 0.22 * sin(_t * 1.7) + 0.1 * sin(_t * 4.1)
