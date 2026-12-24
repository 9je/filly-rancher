extends Node3D
## PARASPRITES, ALL OF THEM (world/swarm.gd). One MultiMesh and one shader (shaders/parasprites.gdshader): they hang
## about what they are eating until the band goes by, then they fall in behind and bob along exactly the way it went.
## The main thread writes the band's way into a small picture, half a metre at a time, and two numbers a frame.

const GameProps := preload("res://world/game_props.gd")
const COATS: Array[Color] = [Color("e8b04a"), Color("6fa8dc"), Color("8fc45a"), Color("e07a9a"), Color("a884d0"), Color("d8743c")]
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
	_mm.mesh = one_mesh()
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
	_img = Image.create_empty(TRAIL, 1, false, Image.FORMAT_RGBF)
	_tex = ImageTexture.create_from_image(_img)
	_mat = material()
	_mat.set_shader_parameter(&"trail", _tex)
	_mat.set_shader_parameter(&"trail_n", float(TRAIL))
	_mat.set_shader_parameter(&"step_m", STEP)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	mmi.material_override = _mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 80, 400))
	add_child(mmi)


static func material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = "parasprites"
	m.shader = load("res://shaders/parasprites.gdshader")
	m.set_shader_parameter(&"pal", load(GameProps.DIR + "palette.png"))
	m.set_shader_parameter(&"coats", PackedColorArray(COATS))
	return m


## The far model as one surface. Red of its vertex color: 0 its own picture, then coat, light, dark (thirds);
## green: how much of a wing it is.
static func one_mesh() -> ArrayMesh:
	var src := (load(GameProps.DIR + "sw_sprite_far.glb") as PackedScene).instantiate() as Node3D
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var c := PackedColorArray()
	var x := PackedInt32Array()
	for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		var to := Transform3D.IDENTITY
		var up: Node = mi
		while up != src and up is Node3D:
			to = (up as Node3D).transform * to
			up = up.get_parent()
		var wing := 1.0 if String(mi.name).begins_with("Wing") else 0.0
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var kind: float = {"m_tint": 1.0, "m_tint_l": 2.0, "m_tint_d": 3.0}.get(mi.mesh.surface_get_material(s).resource_name, 0.0)
			var base := v.size()
			var av: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var an: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var uv: Variant = a[Mesh.ARRAY_TEX_UV]
			for i in av.size():
				v.append(to * av[i])
				n.append((to.basis * an[i]).normalized())
				u.append((uv as PackedVector2Array)[i] if uv != null else Vector2.ZERO)
				c.append(Color(kind / 3.0, wing, 0))
			for i: int in a[Mesh.ARRAY_INDEX]:
				x.append(base + i)
	src.free()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_TEX_UV] = u
	out[Mesh.ARRAY_COLOR] = c
	out[Mesh.ARRAY_INDEX] = x
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return m


## The band is here now (its hooves), on this beat.
## Nobody flies between the lens and `at`. (Vector3.INF: nowhere.)
func make_way(at: Vector3) -> void:
	_mat.set_shader_parameter(&"you", Vector4(at.x, at.y, at.z, 1.0) if at != Vector3.INF else Vector4.ZERO)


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
	_mat.set_shader_parameter(&"lead", lead)
	_mat.set_shader_parameter(&"beat", beat)


func _put(i: int, at: Vector3) -> void:
	_img.set_pixel(i % TRAIL, 0, Color(at.x, at.y, at.z))


## Clump `i` is off to another table, all of it, with what it is eating.
func fly(i: int, from: Vector3, to: Vector3, secs: float) -> void:
	if _in.has(i):
		return
	var at: Array[Vector3] = []
	for k in _clumps[i].y:
		at.append(_mm.get_instance_transform(_clumps[i].x + k).origin)
	var by := to - from
	# (Only while it lasts, a hundred or so of them: 0.1 ms a frame.)
	create_tween().tween_method(func(q: float) -> void:
		var up := Vector3(0, sin(q * PI) * 3.4, 0)
		for k in at.size():
			_mm.set_instance_transform(_clumps[i].x + k, Transform3D(Basis.IDENTITY, at[k] + by * q + up)), 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE)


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
	_mat.set_shader_parameter(&"fray", k)


func up_and_away(secs: float) -> Tween:
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: _mat.set_shader_parameter(&"gone", k), 0.0, 1.0, secs)
	return tw
