extends RefCounted
## EVERY KIND OF PLAIN MATERIAL THE GAME DRAWS (lag 1A, 2026-12-25). Godot writes a shader for each combination of a
## StandardMaterial3D's switches and makes it the moment the first one like it is built, on the main thread: 100 to 220
## ms for a halo round a lantern, in the first frame of a scene. shader_warmup.gd makes one of each at load. Which there
## are is not guessed: data/std_looks.json is what the places and scenes were seen to use, written by any probe with
##   -- --hitches --looks-noted=<abs path of data/std_looks.json>       (scenes/test/frame_book.gd)
const FILE := "res://data/std_looks.json"
const SWITCHES: Array[StringName] = [&"transparency", &"blend_mode", &"cull_mode", &"depth_draw_mode", &"no_depth_test", &"shading_mode",
	&"diffuse_mode", &"specular_mode", &"disable_ambient_light", &"disable_fog", &"vertex_color_use_as_albedo", &"vertex_color_is_srgb",
	&"emission_enabled", &"emission_operator", &"normal_enabled", &"rim_enabled", &"clearcoat_enabled", &"ao_enabled", &"backlight_enabled",
	&"detail_enabled", &"uv1_triplanar", &"texture_filter", &"texture_repeat", &"disable_receive_shadows", &"shadow_to_opacity",
	&"billboard_mode", &"billboard_keep_scale", &"grow", &"fixed_size", &"use_point_size", &"proximity_fade_enabled", &"distance_fade_mode"]
static var _plain := StandardMaterial3D.new()


## The switches that are not as a new one has them.
static func of(m: BaseMaterial3D) -> Dictionary:
	var out := {}
	for k in SWITCHES:
		var v: Variant = m.get(k)
		if v != _plain.get(k):
			out[String(k)] = v
	return out


static func all() -> Array[StandardMaterial3D]:
	var out: Array[StandardMaterial3D] = []
	var list: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	for looks: Dictionary in (list if list is Array else []):
		if looks.has("puff") or looks.has("shader") or looks.has("flat"):
			continue
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1, 1, 1, 0.5 if looks.has("transparency") else 1.0)
		for k: String in looks:
			m.set(k, looks[k] if looks[k] is bool else int(looks[k]))
		out.append(m)
	return out


## The same for what moves sparks and smoke: a shader for each combination too, 170 to 210 ms for the first puff of a scene.
const PUFF_SWITCHES: Array[StringName] = [&"emission_shape", &"particle_flag_align_y", &"particle_flag_rotate_y", &"particle_flag_disable_z",
	&"particle_flag_damping_as_friction", &"turbulence_enabled", &"collision_mode", &"collision_use_scale", &"sub_emitter_mode", &"attractor_interaction_enabled"]


static func of_puff(m: ParticleProcessMaterial) -> Dictionary:
	var out := {"puff": true}
	var plain := ParticleProcessMaterial.new()
	for p in plain.get_property_list():
		var k: String = p.name
		if StringName(k) in PUFF_SWITCHES and m.get(k) != plain.get(k):
			out[k] = m.get(k)
		elif p.type == TYPE_OBJECT and String(p.hint_string).contains("Texture") and m.get(k) != null:
			out[k] = (m.get(k) as Object).get_class()
	return out


static func puffs() -> Array[ParticleProcessMaterial]:
	var out: Array[ParticleProcessMaterial] = []
	var list: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	for looks: Dictionary in (list if list is Array else []):
		if not looks.has("puff"):
			continue
		var m := ParticleProcessMaterial.new()
		for k: String in looks:
			if looks[k] is String:
				m.set(k, ClassDB.instantiate(looks[k]))
			elif k != "puff":
				m.set(k, looks[k] if looks[k] is bool else int(looks[k]))
		out.append(m)
	return out


## And the game's own shaders on the kinds of mesh they were seen on: a pipeline is made for each pair, at first sight, and
## a big shader's takes 0.7 to 1.1 s on a PC that has never made it. [[Shader, Mesh], ...]
const CORNERS := Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_TEX_UV2
## What Godot's own shapes have (boxes, sheets, balls).
const SHAPE := Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_TEX_UV


static func of_pair(m: ShaderMaterial, mesh: Mesh, surface: int) -> Dictionary:
	if m.shader == null or not m.shader.resource_path.begins_with("res://shaders/"):
		return {}
	var kind := corners_of(mesh, surface)
	return {"shader": m.shader.resource_path.get_file().get_basename(), "corners": kind.x, "packed": kind.y != 0}


## What is written to each corner of it, and whether it is packed small (1) or not.
static func corners_of(mesh: Mesh, surface: int) -> Vector2i:
	var f := int((mesh as ArrayMesh).surface_get_format(surface)) if mesh is ArrayMesh else int(SHAPE)
	return Vector2i(f & CORNERS, 1 if f & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES != 0 else 0)


static func pairs() -> Array:
	var out := []
	var meshes := {}
	var list: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	for looks: Dictionary in (list if list is Array else []):
		if not looks.has("shader"):
			continue
		var path := "res://shaders/%s.gdshader" % looks.shader
		if not ResourceLoader.exists(path):
			continue
		var key := "%d %s" % [int(looks.corners), looks.packed]
		if not meshes.has(key):
			meshes[key] = tile(int(looks.corners), looks.packed)
		out.append([load(path), meshes[key]])
	return out


## One small square with these to each corner.
static func tile(corners: int, packed: bool) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.1, -0.1, 0), Vector3(-0.1, 0.1, 0), Vector3(0.1, 0.1, 0), Vector3(0.1, -0.1, 0)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	if corners & Mesh.ARRAY_FORMAT_NORMAL:
		a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	if corners & Mesh.ARRAY_FORMAT_TANGENT:
		a[Mesh.ARRAY_TANGENT] = PackedFloat32Array([1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1])
	if corners & Mesh.ARRAY_FORMAT_COLOR:
		a[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	var uv := PackedVector2Array([Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)])
	if corners & Mesh.ARRAY_FORMAT_TEX_UV:
		a[Mesh.ARRAY_TEX_UV] = uv
	if corners & Mesh.ARRAY_FORMAT_TEX_UV2:
		a[Mesh.ARRAY_TEX_UV2] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if packed else 0)
	return m


## And words and pictures that hang in the air (Label3D, Sprite3D), which make their own plain material.
const FLAT_SWITCHES: Array[StringName] = [&"shaded", &"double_sided", &"no_depth_test", &"fixed_size", &"alpha_cut", &"alpha_antialiasing_mode", &"billboard", &"texture_filter", &"transparent"]


static func of_flat(g: GeometryInstance3D) -> Dictionary:
	var out := {"flat": g.get_class()}
	for k in FLAT_SWITCHES:
		if k in g:
			out[String(k)] = g.get(k)
	if g is Label3D:
		out["edge"] = (g as Label3D).outline_size > 0
	return out


static func flats() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var list: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	for looks: Dictionary in (list if list is Array else []):
		if looks.has("flat"):
			out.append(looks)
	return out


static func flat(looks: Dictionary) -> GeometryInstance3D:
	var g: GeometryInstance3D
	if looks.flat == "Label3D":
		var l := Label3D.new()
		l.text = "Aa"
		l.outline_size = 10 if looks.edge else 0
		l.pixel_size = 0.004
		g = l
	else:
		var s := Sprite3D.new()
		var img := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 1, 1, 0.8))
		s.texture = ImageTexture.create_from_image(img)
		s.pixel_size = 0.02
		g = s
	for k in FLAT_SWITCHES:
		if looks.has(String(k)):
			var v: Variant = looks[String(k)]
			g.set(k, v if v is bool else int(v))
	return g
