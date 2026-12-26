extends Node3D
## PARASPRITES, ALL OF THEM (world/swarm.gd). One MultiMesh and one shader (shaders/parasprites.gdshader): they hang
## about what they are eating until the band goes by, then they fall in behind and bob along exactly the way it went.
## The main thread writes the band's way into a small picture, half a metre at a time, and two numbers a frame.

const GameProps := preload("res://world/game_props.gd")
const Ground := preload("res://world/open_ground.gd")
## The show's: blue, gold, pink, brown, lavender, orange. The eyes are green in every one of them.
const COATS: Array[Color] = [Color("e9bf3c"), Color("3f9fe0"), Color("8d7464"), Color("f094b0"), Color("ab8fe0"), Color("ef9440")]
const R := 0.165
const STEP := 0.5
const TRAIL := 512
## How the line is laid: so many abreast, a row every so far.
const ABREAST := 6
const ROW := 0.42
const HALF_WIDE := 1.7
const FIRST := 2.6

var lead := 0.0
var joined := 0

var _mm: MultiMesh
var _mat: ShaderMaterial
var _img: Image
var _wings: ShaderMaterial
var _tex: ImageTexture
var _last := Vector3.INF
var _written := 0
## Clump -> its instances [from, count].
var _clumps: Array[Vector2i] = []
var _in: Dictionary = {}


## `places`: {at: Vector3, r: metres about it, n: how many}. All of it is laid out here, at once.
func set_out(places: Array[Dictionary]) -> void:
	var n := 0
	for p in places:
		_clumps.append(Vector2i(n, int(p.n)))
		n += int(p.n)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = one_mesh().duplicate()
	_mm.instance_count = n
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	for i in places.size():
		var p := places[i]
		for k in int(p.n):
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * float(p.r)
			var at := (p.at as Vector3) + Vector3(cos(a) * r, rng.randf_range(0.2, 1.8), sin(a) * r)
			_mm.set_instance_transform(_clumps[i].x + k, Transform3D(Basis.IDENTITY, at))
			_mm.set_instance_custom_data(_clumps[i].x + k, Color(0, 0, rng.randf(), -1.0))
	_img = Image.create_empty(TRAIL, 1, false, Image.FORMAT_RGBAF)
	_tex = ImageTexture.create_from_image(_img)
	_mat = material()
	_wings = material("parasprites_wing")
	_tell(&"trail", _tex)
	_tell(&"trail_n", float(TRAIL))
	_tell(&"step_m", STEP)
	var mmi := MultiMeshInstance3D.new()
	_mm.mesh.surface_set_material(0, _mat)
	_mm.mesh.surface_set_material(1, _wings)
	mmi.multimesh = _mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 80, 400))
	add_child(mmi)


func _tell(what: StringName, v: Variant) -> void:
	_mat.set_shader_parameter(what, v)
	_wings.set_shader_parameter(what, v)


static func material(which := "parasprites") -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = which
	m.shader = load("res://shaders/%s.gdshader" % which)
	m.set_shader_parameter(&"coats", PackedColorArray(COATS))
	return m


## One by itself, `i` of its colors: .34 across, front +z, its origin in its middle.
static func one(i: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = one_mesh()
	var m := ShaderMaterial.new()
	m.resource_name = "parasprite"
	m.shader = load("res://shaders/parasprite.gdshader")
	m.set_shader_parameter(&"coat", COATS[i % COATS.size()])
	mi.set_surface_override_material(0, m)
	var w := ShaderMaterial.new()
	w.shader = load("res://shaders/parasprite_wing.gdshader")
	mi.set_surface_override_material(1, w)
	return mi


static var _mesh: ArrayMesh = null


## The animal, from the show's pictures of it (owner 2026-12-24: "those models look really bad": it was a ball of ten
## sides with slabs on). Surface 0: the ball and four thin legs (red of the color: 0 ball, 1 leg), its face painted by
## shaders/parasprite_look.gdshaderinc. Surface 1: four wings as long as it is wide.
static func one_mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ball(st, Transform3D(Basis.from_scale(Vector3.ONE * R), Vector3.ZERO), 26, 16, 0.0)
	for k in 4:
		var x := (k - 1.5) * 0.034
		var lean := Basis(Vector3(0, 0, 1), (k - 1.5) * 0.24) * Basis(Vector3(1, 0, 0), 0.25 if k % 2 == 0 else -0.05)
		_ball(st, Transform3D(lean * Basis.from_scale(Vector3(0.011, 0.040, 0.011)), Vector3(x * 1.35, -R - 0.022, 0.012)), 6, 6, 1.0)
	_mesh = st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		_wing(st, Vector3(0.050 * s, 0.075, -0.115), Vector3(0.265 * s, 0.275, -0.03), 0.088, s)
		_wing(st, Vector3(0.070 * s, 0.035, -0.125), Vector3(0.330 * s, 0.035, -0.03), 0.062, s)
	st.commit(_mesh)
	return _mesh


static func _ball(st: SurfaceTool, at: Transform3D, around: int, up: int, kind: float) -> void:
	var turn := at.basis.inverse().transposed()
	var on := func(i: int, j: int) -> Vector3:
		var a := TAU * i / around
		var b := PI * j / up
		return Vector3(sin(b) * sin(a), cos(b), sin(b) * cos(a))
	st.set_color(Color(kind, 0, 0))
	for j in up:
		for i in around:
			var q: Array[Vector3] = [on.call(i, j), on.call(i + 1, j), on.call(i + 1, j + 1), on.call(i, j + 1)]
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				if (j == 0 and t[1] == 1) or (j == up - 1 and t[1] == 2):
					continue
				for k: int in t:
					st.set_normal((turn * q[k]).normalized())
					st.set_uv(Vector2.ZERO)
					st.add_vertex(at * q[k])


## A leaf of gauze from `root` out along `along`, narrow at its root and round at its end.
static func _wing(st: SurfaceTool, root: Vector3, along: Vector3, wide: float, s: float) -> void:
	var side := Vector3(-along.y, along.x, 0).normalized() * wide * s
	var n := along.cross(side).normalized()
	st.set_color(Color(0, 1, 0))
	const N := 12
	for i in N:
		var p: Array[Vector3] = []
		var u: Array[Vector2] = []
		for k: int in [i, i + 1]:
			# (Closer together at the ends, where it is round.)
			var t := 0.5 - 0.5 * cos(PI * k / N)
			var fat := pow(maxf(sin(PI * pow(t, 1.35)), 0.0), 0.55)
			for e: float in [-1.0, 1.0]:
				p.append(root + along * t + side * fat * e)
				u.append(Vector2(t, e * fat))
		for k: int in [0, 1, 2, 1, 3, 2]:
			st.set_normal(n)
			st.set_uv(u[k])
			st.add_vertex(p[k])


## The band is here now (its hooves), on this beat.
## Nobody flies between the lens and `at`. (Vector3.INF: nowhere.)
func make_way(at: Vector3) -> void:
	_tell(&"you", Vector4(at.x, at.y, at.z, 1.0) if at != Vector3.INF else Vector4.ZERO)


func march(at: Vector3, beat: float) -> void:
	if _last == Vector3.INF:
		# The way behind her, before there was one: straight back.
		_last = at
		_put(0, at)
		_put(1, at)
		_tex.update(_img)
	var d := Vector2(at.x - _last.x, at.z - _last.z).length()
	if d > 0.001:
		lead += d
		_last = at
		var i := int(lead / STEP)
		while _written < i:
			_written += 1
			_put(_written, at)
		_put(i + 1, at)
		_tex.update(_img)
	_tell(&"lead", lead)
	_tell(&"beat", beat)


func _put(i: int, at: Vector3) -> void:
	# (And how much of its width the line has there: abreast in the open, single file by a wall or a rock.)
	_img.set_pixel(i % TRAIL, 0, Color(at.x, at.y, at.z, clampf((Ground.room(at.x, at.z) - 0.3) / HALF_WIDE, 0.1, 1.0)))


## From one place to another round by a third, as far along as `q`.
static func on_way(from: Vector3, by: Vector3, to: Vector3, q: float) -> Vector3:
	var a := from.distance_to(by)
	var all := maxf(a + by.distance_to(to), 0.001)
	var d := q * all
	return from.lerp(by, d / maxf(a, 0.001)) if d < a else by.lerp(to, (d - a) / maxf(all - a, 0.001))


## Clump `i` is off to another table, all of it, with what it is eating.
func fly(i: int, from: Vector3, by: Vector3, to: Vector3, secs: float) -> void:
	if _in.has(i):
		return
	var at: Array[Vector3] = []
	for k in _clumps[i].y:
		at.append(_mm.get_instance_transform(_clumps[i].x + k).origin)
	# (Only while it lasts, a hundred or so of them: 0.1 ms a frame.)
	create_tween().tween_method(func(q: float) -> void:
		var on := on_way(from, by, to, q) - from + Vector3(0, sin(q * PI) * 3.4, 0)
		# (Close together in the air, or half the cloud goes through the houses on either side.)
		var near := 1.0 - 0.65 * sin(q * PI)
		for k in at.size():
			_mm.set_instance_transform(_clumps[i].x + k, Transform3D(Basis.IDENTITY, from + (at[k] - from) * near + on)), 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE)


## Clump `i` falls in at the tail.
func join(i: int) -> void:
	if _in.has(i):
		return
	_in[i] = true
	for k in _clumps[i].y:
		var id := _clumps[i].x + k
		var c := _mm.get_instance_custom_data(id)
		var side := (joined % ABREAST + 0.5) / ABREAST * 2.0 - 1.0
		_mm.set_instance_custom_data(id, Color(FIRST + ROW * (joined / ABREAST) + 0.2 * c.b, (side + 0.2 * (c.b - 0.5)) * HALF_WIDE, c.b, lead))
		joined += 1


## The last clump in lets go and goes home to its table. (Only the last: the others keep their places.)
func leave(i: int) -> void:
	if not _in.has(i) or _in.keys()[-1] != i:
		return
	_in.erase(i)
	joined -= _clumps[i].y
	for k in _clumps[i].y:
		var c := _mm.get_instance_custom_data(_clumps[i].x + k)
		_mm.set_instance_custom_data(_clumps[i].x + k, Color(0, 0, c.b, -1.0))


## The one at the tail, or -1.
func last() -> int:
	return _in.keys()[-1] if not _in.is_empty() else -1


func has_joined(i: int) -> bool:
	return _in.has(i)


func total() -> int:
	return _mm.instance_count


## How far the line reaches back.
func tail() -> float:
	return FIRST + ROW * ceilf(float(joined) / ABREAST)


func fray(k: float) -> void:
	_tell(&"fray", k)


func up_and_away(secs: float) -> Tween:
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: _tell(&"gone", k), 0.0, 1.0, secs)
	return tw
