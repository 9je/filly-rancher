extends Node3D
## THE GRASS THAT STANDS, round the lens only (owner, 2026-12-25). One square of clumps, laid as SIDE x SIDE tiles that
## go with the camera; shaders/meadow_grass.gdshader puts every blade on its ground, in the ground's own color. The near
## tiles are full, the others thinner; a tile out of the picture is not drawn. No shadows of its own, no collider.
const MAP := "res://data/grass_map.bytes"      # webp: the painted color, a = grass grows here
const HEIGHT := "res://data/grass_height.bytes"  # half floats, a cell each
const CELL := 0.25
const TILE := 8.0
const SIDE := 9
const CLUMPS := 1150     # a full tile's: 18 to the square metre
const BLADES := 6
const REACH := [0.0, 22.0, 32.0]   # by quality: Low has none
const SHADER := preload("res://shaders/meadow_grass.gdshader")
var world: Object
var mat: ShaderMaterial
var _tiles: Array[MultiMeshInstance3D] = []
var _full: MultiMesh
var _thin: MultiMesh
var _was := Vector2i(99999, 0)
var _reach := 32.0
## WHAT IS PUT DOWN LATER (the strays' house, a set, a rug): low things lie ON the grass. Mesh id -> [where it was when
## last seen, the cells under it]. A few are looked at each frame; what moves off lets the grass up again.
var _low := {}
var _ids: Array[int] = []
var _turn := 0
var _under := PackedByteArray()   # how many things lie on a cell
var _mown: ImageTexture
var _dirty := false
var _up := false   # the valley itself has been gone through
var _wait := 0.0
var _wide := 0
var _deep := 0
var _grows := PackedByteArray()   # the map as it lies, four bytes a cell: the last says whether grass grows
var _high := PackedFloat32Array()


static func there() -> bool:
	return FileAccess.file_exists(MAP) and FileAccess.file_exists(HEIGHT) and RnlLayout.active


func _init(rnl: Object = null) -> void:
	world = rnl
	name = "MeadowGrass"


func _ready() -> void:
	add_to_group(&"meadow_grass")
	if not there() or DisplayServer.get_name() == "headless":
		set_process(false)
		return
	var t0 := Time.get_ticks_usec()
	var b: Rect2 = RnlLayout.BOUNDS
	var pic := Image.new()
	pic.load_webp_from_buffer(FileAccess.get_file_as_bytes(MAP))
	var high := Image.create_from_data(pic.get_width(), pic.get_height(), false, Image.FORMAT_RH, FileAccess.get_file_as_bytes(HEIGHT))
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"paint", ImageTexture.create_from_image(pic))
	mat.set_shader_parameter(&"ground", ImageTexture.create_from_image(high))
	_wide = pic.get_width()
	_deep = pic.get_height()
	_under.resize(_wide * _deep)
	var only := pic.duplicate() as Image
	only.convert(Image.FORMAT_RGBA8)
	_grows = only.get_data()
	var full := high.duplicate() as Image
	full.convert(Image.FORMAT_RF)
	_high = full.get_data().to_float32_array()
	_mown = ImageTexture.create_from_image(Image.create_from_data(_wide, _deep, false, Image.FORMAT_L8, _under))
	mat.set_shader_parameter(&"mown", _mown)
	get_tree().node_added.connect(_came)
	for m in get_parent().find_children("*", "MeshInstance3D", true, false):
		_came(m)
	_up = true
	mat.set_shader_parameter(&"bounds", Vector4(b.position.x, b.position.y, b.size.x, b.size.y))
	var clump := _clump()
	_full = _square(clump, CLUMPS)
	_thin = _square(clump, CLUMPS * 2 / 5)
	for i in SIDE * SIDE:
		var m := MultiMeshInstance3D.new()
		m.name = "Grass%d" % i
		m.multimesh = _thin
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.custom_aabb = AABB(Vector3(-0.4 - TILE / 2, -5, -0.4 - TILE / 2), Vector3(TILE + 0.8, 10, TILE + 0.8))
		m.set_meta(&"budget_skip", true)
		add_child(m)
		_tiles.append(m)
	var st: Object = get_parent().get("_settings") if get_parent() != null else null
	set_quality(int(st.get("quality")) if st != null else 2)
	print("MEADOW_GRASS ready in %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))


func set_quality(q: int) -> void:
	_reach = REACH[clampi(q, 0, 2)]
	visible = _reach > 0.0
	if mat != null:
		mat.set_shader_parameter(&"reach", _reach)
	_was = Vector2i(99999, 0)


## Short, a little bent, a point at the top: three triangles a blade.
func _clump() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in BLADES:
		var a := TAU * i / BLADES + rng.randf_range(-0.5, 0.5)
		var root := Vector2(cos(a), sin(a)) * rng.randf_range(0.02, 0.15)
		var lean := Vector2(cos(a), sin(a)).rotated(rng.randf_range(-0.8, 0.8)) * rng.randf_range(0.03, 0.09)
		var across := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.011, 0.016)
		var high := rng.randf_range(0.65, 1.1)
		var luck := rng.randf()
		var pts := []
		for row: Array in [[0.0, 1.0], [0.55, 0.78], [1.0, 0.0]]:
			for s: float in ([-1.0, 1.0] if row[1] > 0.0 else [0.0]):
				var o: Vector2 = lean * row[0] * row[0] + across * s * row[1]
				pts.append([Vector3(root.x + o.x, high * row[0], root.y + o.y), Vector2(s * 0.5 + 0.5, row[0])])
		for k: int in [0, 1, 2, 1, 3, 2, 2, 3, 4]:
			st.set_color(Color(luck, 0, 0))
			st.set_uv(pts[k][1])
			st.set_uv2(root)
			st.set_normal(Vector3.UP)
			st.add_vertex(pts[k][0])
	st.index()
	return st.commit()


func _square(clump: Mesh, many: int) -> MultiMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = clump
	mm.instance_count = many
	# One to a cell, somewhere in it: no bald spot and no row.
	var n := ceili(sqrt(float(many)))
	for i in many:
		var c := i * n * n / many
		var at := Vector2((c % n + rng.randf()) / n - 0.5, (c / n + rng.randf()) / n - 0.5) * TILE
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1, 1, 1) * rng.randf_range(0.85, 1.2)),
			Vector3(at.x, 0, at.y)))
		mm.set_instance_custom_data(i, Color(rng.randf(), 0, 0))
	return mm


func _came(n: Node) -> void:
	if n is MeshInstance3D and n.get_viewport() == get_viewport():
		_ids.append(n.get_instance_id())
		if _up:
			_fresh[n.get_instance_id()] = LOOKS


## The cells under a low thing: those whose ground, a hand up, is inside its box, whichever way it is turned.
func cells_under(m: MeshInstance3D) -> PackedInt32Array:
	var out: Array[PackedInt32Array] = [PackedInt32Array()]
	_rows_under(m, 0, INF, out)
	return out[0]


## From its row `row` on, for about `ms`; the row to go on from, or -1 when that is all. (A rug of 24 metres is nine
## thousand cells: a frame of its own.)
func _rows_under(m: MeshInstance3D, row: int, ms: float, into: Array[PackedInt32Array]) -> int:
	var till := Time.get_ticks_usec() + ms * 1000.0
	var out := into[0]
	var box := m.get_aabb()
	var all := m.global_transform * box
	if all.size.y > 1.0 or all.size.x * all.size.z < 0.2 or maxf(all.size.x, all.size.z) > 24.0:
		return -1
	var b: Rect2 = RnlLayout.BOUNDS
	var from := Vector2i(((Vector2(all.position.x, all.position.z) - b.position) / CELL).floor())
	var to := Vector2i(((Vector2(all.end.x, all.end.z) - b.position) / CELL).ceil())
	if from.x < 0 or from.y < 0 or to.x > _wide or to.y > _deep or absf(m.global_basis.determinant()) < 1e-9:
		return -1
	var back := m.global_transform.affine_inverse()
	for y in range(from.y + row, to.y):
		if Time.get_ticks_usec() > till and y > from.y + row:
			into[0] = out
			return y - from.y
		for x in range(from.x, to.x):
			var k := y * _wide + x
			if _grows[k * 4 + 3] < 128:
				continue
			var at := Vector3(b.position.x + (x + 0.5) * CELL, _high[k], b.position.y + (y + 0.5) * CELL)
			for up: float in [0.03, 0.12, 0.24]:
				if box.has_point(back * (at + Vector3.UP * up)):
					out.append(k)
					break
	into[0] = out
	return -1


## The one being gone through: [id, its row, what was found].
var _at_it: Array = []
const LOOK_MS := 1.0


## Just put down: looked at before their turn, a few times (Trixie's rug lay under the grass for some seconds, 2026-12-27).
const LOOKS := 90
var _fresh := {}   # id -> looks left
enum {ON, FOUND, MORE}


func _look_under() -> void:
	var till := Time.get_ticks_usec() + LOOK_MS * 1000.0
	for id: int in _fresh.keys().slice(0, 12):
		var got := _look_at(id)
		_fresh[id] -= 1
		if got == FOUND or _fresh[id] <= 0 or not is_instance_id_valid(id):
			_fresh.erase(id)
		elif got != MORE:
			# To the back of the line. (One half gone through stays in front.)
			var left: int = _fresh[id]
			_fresh.erase(id)
			_fresh[id] = left
		if got != ON or Time.get_ticks_usec() > till:
			return
	for i in mini(40, _ids.size()):
		if _ids.is_empty() or i > 0 and Time.get_ticks_usec() > till:
			return
		_turn = (_turn + 1) % _ids.size()
		var id := _ids[_turn]
		if not is_instance_id_valid(id) or (instance_from_id(id) as Node).is_queued_for_deletion():
			_lift(id)
			_low.erase(id)
			_ids[_turn] = _ids[-1]
			_ids.pop_back()
			continue
		var got := _look_at(id)
		if got == MORE:
			_turn -= 1
		if got != ON:
			return


func _look_at(id: int) -> int:
	if not is_instance_id_valid(id):
		return ON
	var m := instance_from_id(id) as MeshInstance3D
	if not m.is_inside_tree() or not m.is_visible_in_tree() or m.mesh == null or m.skin != null:
		_lift(id)
		return ON
	var was: Array = _low.get(id, [Transform3D(), PackedInt32Array(), false])
	if m.global_transform != was[0]:
		# Seen somewhere new: it presses the grass down once it lies still.
		_lift(id)
		_at_it = []
		_low[id] = [m.global_transform, PackedInt32Array(), false]
	elif not was[2]:
		var found: Array[PackedInt32Array] = [PackedInt32Array()]
		var row := 0
		if not _at_it.is_empty() and _at_it[0] == id:
			row = _at_it[1]
			found = _at_it[2]
		row = _rows_under(m, row, LOOK_MS, found)
		_at_it = [id, row, found] if row >= 0 else []
		if row >= 0:
			return MORE
		for k in found[0]:
			_under[k] = mini(_under[k] + 1, 255)
		_low[id] = [was[0], found[0], true]
		if not found[0].is_empty():
			_dirty = true
			return FOUND
	return ON


func _lift(id: int) -> void:
	var was: Array = _low.get(id, [])
	if was.is_empty() or not was[2]:
		return
	for k: int in was[1]:
		_under[k] = maxi(_under[k] - 1, 0)
		_dirty = true
	_low[id] = [was[0], PackedInt32Array(), false]


func _process(delta: float) -> void:
	if _reach <= 0.0:
		return
	_look_under()
	_wait -= delta
	if _dirty and _wait <= 0.0:
		_dirty = false
		_wait = 0.25
		_mown.update(Image.create_from_data(_wide, _deep, false, Image.FORMAT_L8, _under))
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var from := cam.global_position
	var on: bool = RnlLayout.BOUNDS.grow(TILE).has_point(Vector2(from.x, from.z)) and absf(from.y) < 90.0
	if on != visible:
		visible = on
	if not on:
		return
	var here := Vector2i(roundi(from.x / TILE), roundi(from.z / TILE))
	if here == _was:
		return
	_was = here
	for i in _tiles.size():
		var c := here + Vector2i(i % SIDE, i / SIDE) - Vector2i.ONE * (SIDE / 2)
		var m := _tiles[i]
		var mid := Vector2(c) * TILE
		var far := maxf(0.0, (mid - Vector2(here) * TILE).length() - TILE)
		m.visible = far < _reach
		m.multimesh = _full if far < 5.0 else _thin
		m.global_transform = Transform3D(Basis(Vector3.UP, PI / 2 * (absi(c.x * 7 + c.y * 3) % 4)), Vector3(mid.x, float(world.call("surface_at", mid.x, mid.y)), mid.y))
