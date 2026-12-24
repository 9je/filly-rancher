extends MeshInstance3D
## WRITING IN THE SAND, lying on the sand as it is: every corner of every letter at the ground's own height (owner
## 2026-12-24, "Moondancer's name in sand is glitched": it was one flat card, and the bumps came up through it).

const MenuStyleScript := preload("res://ui/menu_style.gd")
const LIFT := 0.035
const COLOR := Color(0.36, 0.20, 0.13, 0.9)

## As Label3D's, so that it fades as one does.
var modulate := COLOR:
	set(c):
		modulate = c
		if _mat != null:
			_mat.albedo_color = c
			visible = c.a > 0.01
var _mat: StandardMaterial3D


## `text` with letters `h` metres high, its middle at `at` (x, z), read by somepony who looks out to sea.
## `ground`: func(x, z) -> height; this node stands at the parent's origin.
func write(text: String, h: float, at: Vector2, ground: Callable) -> void:
	var t := TextMesh.new()
	t.text = text
	t.font = MenuStyleScript.title_font()
	t.font_size = 96
	t.pixel_size = h / 60.0
	t.depth = 0.0
	t.curve_step = 1.5
	var a := t.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		for i in v.size():
			idx.append(i)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, idx.size(), 3):
		_lay(st, v[idx[i]], v[idx[i + 1]], v[idx[i + 2]], at, ground, 0)
	mesh = st.commit()
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.albedo_color = modulate
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A long triangle bridges a dip: halved till no side is over 0.2 m.
func _lay(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, at: Vector2, ground: Callable, deep: int) -> void:
	var ab := a.distance_to(b)
	var bc := b.distance_to(c)
	var ca := c.distance_to(a)
	var most := maxf(ab, maxf(bc, ca))
	if most > 0.2 and deep < 8:
		if ab == most:
			_lay(st, a, (a + b) * 0.5, c, at, ground, deep + 1)
			_lay(st, (a + b) * 0.5, b, c, at, ground, deep + 1)
		elif bc == most:
			_lay(st, a, b, (b + c) * 0.5, at, ground, deep + 1)
			_lay(st, a, (b + c) * 0.5, c, at, ground, deep + 1)
		else:
			_lay(st, a, b, (c + a) * 0.5, at, ground, deep + 1)
			_lay(st, (c + a) * 0.5, b, c, at, ground, deep + 1)
		return
	for p: Vector3 in [a, b, c]:
		var x := at.x - p.x
		var z := at.y + p.y
		st.add_vertex(Vector3(x, float(ground.call(x, z)) + LIFT, z))
