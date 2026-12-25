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
	var b: Rect2 = RnlLayout.BOUNDS
	var pic := Image.new()
	pic.load_webp_from_buffer(FileAccess.get_file_as_bytes(MAP))
	var high := Image.create_from_data(pic.get_width(), pic.get_height(), false, Image.FORMAT_RH, FileAccess.get_file_as_bytes(HEIGHT))
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"paint", ImageTexture.create_from_image(pic))
	mat.set_shader_parameter(&"ground", ImageTexture.create_from_image(high))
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


func _process(_delta: float) -> void:
	if _reach <= 0.0:
		return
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
