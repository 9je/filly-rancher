extends RefCounted
## THE PLAIN PAINTS OF A MODEL ARE ONE SURFACE (lag 1A, 2026-12-25). The map's houses came with a picture for every paint, and
## half of those pictures are one color from edge to edge (tools/flat_paints.py: world/data/flat_paints.json). Each was
## a surface of its own, three draws and one more in each square of the shadow; a house had up to twenty-nine. Here a
## mesh's surfaces that wear such a picture, and are painted alike in every other way, are laid together, each corner
## pointing at its color on one little palette. A picture for the paint, and one for its ink line.
##
## THE SAME PLACE IN LINE (shaders/ahead.gdshaderinc): a color stands on the palette where its material stood, so what lay
## before its neighbor in one plane still does.

const SIZE := Vector2i(64, 32)
const LIST := "res://world/data/flat_paints.json"
## Off with --no-flat-paint on the command line (the before/after look check).
static var enabled := not OS.get_cmdline_user_args().has("--no-flat-paint")
## One more when lay() changes: a mesh laid the old way is not taken from the bake.
const LAID := 1
## So many steps toward the distance, at most: every step holds the whole of its triangles.
const STEPS := 5
## [shader, ...everything but the paint] -> the one material; and what stands in each square of the palette.
var _mats := {}
var _cells := {}
var _paint := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)
var _ink := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)
var _paint_tex: ImageTexture
var _ink_tex: ImageTexture
var _done := {}
var joined := 0
var _names := {}
static var _colors := {}


static func colors() -> Dictionary:
	if _colors.is_empty():
		_colors = JSON.parse_string(FileAccess.get_file_as_string(LIST))
	return _colors


## Everything under `roots`. `keep` (part, key, make) is the caller's bake; `called` names a mesh the same at every start.
func join_all(roots: Array, keep: Callable, called: Callable) -> void:
	if not enabled:
		return
	for r: Node in roots:
		if r == null:
			continue
		for n: Node in r.find_children("*", "GeometryInstance3D", true, false):
			var mm := (n as MultiMeshInstance3D).multimesh if n is MultiMeshInstance3D else null
			var mi := n as MeshInstance3D
			var mesh := (mm.mesh if mm != null else (mi.mesh if mi != null else null)) as ArrayMesh
			if mesh == null or mesh.get_surface_count() < 2 or (mi != null and mi.skin != null):
				continue
			var mats: Array[Material] = []
			for i in mesh.get_surface_count():
				mats.append(mi.get_active_material(i) if mi != null else mesh.surface_get_material(i))
			var out := join(mesh, mats, keep, called)
			if out == null:
				continue
			if mm != null:
				mm.mesh = out
			else:
				for i in mesh.get_surface_count():
					mi.set_surface_override_material(i, null)
				mi.mesh = out
	if joined > 0:
		_paint_tex.update(_paint)
		_ink_tex.update(_ink)


## `mesh` with its plain paints as one, wearing its materials; null when there is nothing to join.
func join(mesh: ArrayMesh, mats: Array[Material], keep: Callable, called: Callable) -> ArrayMesh:
	var groups: Array = []
	var by := {}
	for i in mats.size():
		var like := _like(mats[i])
		if like == "" or mesh.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
			groups.append([i])
		elif by.has(like):
			(by[like] as Array).append(i)
		else:
			by[like] = [i]
			groups.append(by[like])
	if groups.size() == mats.size():
		return null
	var cells := {}
	for g: Array in groups:
		if g.size() > 1:
			for i: int in g:
				cells[i] = _cell(mats[i])
	var key := "%s %s" % [called.call(mesh), str([LAID, groups, cells]).md5_text().left(10)]
	if not _done.has(key):
		var out: ArrayMesh = keep.call("joined", key, func() -> ArrayMesh: return lay(mesh, groups, cells))
		for k in groups.size():
			var first := mats[groups[k][0]]
			out.surface_set_material(k, first if groups[k].size() == 1 else _one(_like(first), first as ShaderMaterial))
			joined += groups[k].size() - 1
		_done[key] = out
	return _done[key]


## The middle of a square of the palette.
static func at(cell: int) -> Vector2:
	return (Vector2(cell % SIZE.x, cell / SIZE.x) + Vector2(0.5, 0.5)) / Vector2(SIZE)


static func lay(mesh: ArrayMesh, groups: Array, cells: Dictionary) -> ArrayMesh:
	var out := ArrayMesh.new()
	for g: Array in groups:
		var parts: Array = []
		for i: int in g:
			parts.append([mesh.surface_get_arrays(i), _steps(mesh, i)])
		var flags := mesh.surface_get_format(g[0]) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		if g.size() == 1:
			out.add_surface_from_arrays(mesh.surface_get_primitive_type(g[0]), parts[0][0], [], parts[0][1], flags)
			continue
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var uv := PackedVector2Array()
		var first: Array[int] = []
		var near: Array[PackedInt32Array] = []
		var turns := {}
		for k in g.size():
			var a: Array = parts[k][0]
			var many := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			first.append(v.size())
			v.append_array(a[Mesh.ARRAY_VERTEX])
			n.append_array(a[Mesh.ARRAY_NORMAL])
			var here := PackedVector2Array()
			here.resize(many)
			here.fill(at(cells[g[k]]))
			uv.append_array(here)
			var ix := PackedInt32Array()
			if a[Mesh.ARRAY_INDEX] != null:
				ix = a[Mesh.ARRAY_INDEX]
			else:
				ix = PackedInt32Array(range(many))
			near.append(ix)
			for e: float in parts[k][1]:
				turns[e] = true
		# At each of a few distances every part is what it would have been by itself.
		var when: Array = turns.keys()
		when.sort()
		var pick: Array = when if when.size() <= STEPS else range(STEPS).map(func(q: int) -> float: return when[(q + 1) * when.size() / STEPS - 1])
		var lods := {}
		for e: float in pick:
			var ix := PackedInt32Array()
			for k in g.size():
				var best := -1.0
				for own: float in parts[k][1]:
					if own <= e and own > best:
						best = own
				ix.append_array(_moved(near[k] if best < 0.0 else parts[k][1][best], first[k]))
			lods[e] = ix
		var all := PackedInt32Array()
		for k in g.size():
			all.append_array(_moved(near[k], first[k]))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = all
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], lods)
	return out


static func _steps(mesh: ArrayMesh, i: int) -> Dictionary:
	return preload("res://systems/prop_detail.gd")._all_lods(RenderingServer.mesh_get_surface(mesh.get_rid(), i))


static func _moved(ix: PackedInt32Array, by: int) -> PackedInt32Array:
	if by == 0:
		return ix
	var out := ix.duplicate()
	for k in out.size():
		out[k] += by
	return out


## What a material is but for its paint; "" for one that is not a plain paint, or does more than lie there.
func _like(m: Material) -> String:
	var sm := m as ShaderMaterial
	if sm == null or sm.shader == null or sm.render_priority != 0:
		return ""
	if not _names.has(sm):
		_names[sm] = _work_out(sm)
	return _names[sm]


func _work_out(sm: ShaderMaterial) -> String:
	var tex := sm.get_shader_parameter(&"albedo_texture") as Texture2D
	if tex == null or not colors().has(tex.resource_path.get_file()) or sm.get_shader_parameter(&"use_texture") != true:
		return ""
	if not sm.shader.code.contains("place_in_line") or sm.shader.code.contains("#define CUT_OUT"):
		return ""
	var line := sm.next_pass as ShaderMaterial
	if (sm.next_pass != null and line == null) or (line != null and line.next_pass != null):
		return ""
	for k: StringName in [&"use_blend", &"use_windows", &"mark_sides_only"]:
		if sm.get_shader_parameter(k) == true:
			return ""
	for k: StringName in [&"emission", &"hue_remap", &"mouth_rect", &"use_ao"]:
		if sm.get_shader_parameter(k) != null:
			return ""
	if float(_or(sm, &"ground_var", 0.0)) > 0.0 or (_or(sm, &"ahead_swatches", Vector2.ZERO) as Vector2) != Vector2.ZERO:
		return ""
	var c := _shown(sm)
	if c.a < 1.0 or maxf(c.r, maxf(c.g, c.b)) > 1.0:
		return ""
	return str([sm.shader.get_instance_id(), _rest(sm), _rest(line) if line != null else ""]).md5_text()


func _rest(m: ShaderMaterial) -> Array:
	var out := []
	for u: String in _uniforms(m.shader):
		if not u in ["albedo", "albedo_texture", "ahead"]:
			out.append([u, m.get_shader_parameter(StringName(u))])
	return out


static var _of_shader := {}
static func _uniforms(s: Shader) -> Array:
	if not _of_shader.has(s):
		var re := RegEx.create_from_string("(?m)^uniform\\s+\\w+\\s+(\\w+)")
		var names := re.search_all(s.code).map(func(m: RegExMatch) -> String: return m.get_string(1))
		names.append_array(["ahead", "ahead_swatches", "ahead_spread"])
		_of_shader[s] = names
	return _of_shader[s]


static func _or(m: ShaderMaterial, k: StringName, d: Variant) -> Variant:
	var v: Variant = m.get_shader_parameter(k)
	return d if v == null else v


## Its picture's color times its own, as it lands on the screen.
static func _shown(m: ShaderMaterial) -> Color:
	var tex := m.get_shader_parameter(&"albedo_texture") as Texture2D
	var c: Color = _or(m, &"albedo", Color.WHITE)
	if tex == null:
		return c
	var lin := Color(String(colors()[tex.resource_path.get_file()])).srgb_to_linear() * c.srgb_to_linear()
	var s := lin.linear_to_srgb()
	return Color(s.r, s.g, s.b, c.a)


## Its square: where it stood in line, or the next that is free. (Two of one color and one place share it.)
func _cell(m: ShaderMaterial) -> int:
	var many := SIZE.x * SIZE.y
	var line := m.next_pass as ShaderMaterial
	var ink := _shown(line) if line != null else Color.BLACK
	var it := [_shown(m).to_html(false), ink.to_html(false)]
	var c := clampi(int(float(_or(m, &"ahead", 0.0)) / 0.001 * many), 0, many - 1)
	while _cells.has(c) and _cells[c] != it:
		c = (c + 1) % many
	if not _cells.has(c):
		_cells[c] = it
		_paint.set_pixel(c % SIZE.x, c / SIZE.x, _shown(m))
		_ink.set_pixel(c % SIZE.x, c / SIZE.x, ink)
	return c


func _one(like: String, from: ShaderMaterial) -> ShaderMaterial:
	if not _mats.has(like):
		if _paint_tex == null:
			_paint_tex = ImageTexture.create_from_image(_paint)
			_ink_tex = ImageTexture.create_from_image(_ink)
		var m := from.duplicate() as ShaderMaterial
		m.resource_name = "flat_paint"
		m.set_shader_parameter(&"albedo", Color.WHITE)
		m.set_shader_parameter(&"albedo_texture", _paint_tex)
		m.set_shader_parameter(&"ahead_swatches", Vector2(SIZE))
		m.set_shader_parameter(&"ahead_spread", 1.0)
		if m.next_pass != null:
			m.next_pass = m.next_pass.duplicate()
			(m.next_pass as ShaderMaterial).set_shader_parameter(&"albedo", Color.WHITE)
			(m.next_pass as ShaderMaterial).set_shader_parameter(&"albedo_texture", _ink_tex)
		if m.has_meta(&"bare_of_outline"):
			m.remove_meta(&"bare_of_outline")
		_mats[like] = m
	return _mats[like]
