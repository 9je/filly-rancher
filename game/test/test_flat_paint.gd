extends GutTest
## A model's plain paints are one surface, and look as they did (systems/flat_paint.gd).
const FlatPaint := preload("res://systems/flat_paint.gd")
const ToonStyler := preload("res://systems/toon_styler.gd")
const DIR := "res://assets/converted/rnl/"


func _mat(file: String, called: String, tint := Color.WHITE) -> ShaderMaterial:
	var tex := ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGB8))
	tex.take_over_path(DIR + file)
	var src := StandardMaterial3D.new()
	src.resource_name = called
	src.albedo_texture = tex
	src.albedo_color = tint
	return ToonStyler.to_toon(src, ToonStyler.PRESETS[&"prop"])


func _mesh(many: int) -> ArrayMesh:
	var out := ArrayMesh.new()
	for i in many:
		var box := BoxMesh.new()
		box.size = Vector3.ONE * (i + 1)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box.get_mesh_arrays())
	return out


func _keep(_part: String, _key: String, make: Callable) -> Variant:
	return make.call()


func test_plain_paints_are_laid_together_and_the_rest_left() -> void:
	var names: Array = FlatPaint.colors().keys()
	var a := _mat(names[0], "one")
	var b := _mat(names[1], "two", Color(0.5, 0.5, 0.5))
	var pictured := _mat("not_flat.png", "three")
	var mats: Array[Material] = [a, pictured, b]
	var fp := FlatPaint.new()
	var was := _mesh(3)
	var out: ArrayMesh = fp.join(was, mats, _keep, func(_m: Mesh) -> String: return "x")
	assert_eq(out.get_surface_count(), 2)
	assert_eq(out.surface_get_material(1), pictured)
	var m := out.surface_get_material(0) as ShaderMaterial
	assert_eq(m.get_shader_parameter(&"ahead_swatches"), Vector2(FlatPaint.SIZE))
	var arr := out.surface_get_arrays(0)
	assert_eq((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), 48)
	assert_eq((arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), 72)
	assert_eq(out.get_aabb(), was.get_aabb())
	var paint: Image = fp.get("_paint")
	for q: Array in [[a, 0], [b, 24]]:
		var uv: Vector2 = (arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[q[1]]
		var cell := Vector2i(uv * Vector2(FlatPaint.SIZE))
		var got := paint.get_pixelv(cell)
		var want := Color(String(FlatPaint.colors()[names[0] if q[1] == 0 else names[1]])).srgb_to_linear() * (q[0].get_shader_parameter(&"albedo") as Color).srgb_to_linear()
		want = want.linear_to_srgb()
		for k in 3:
			assert_almost_eq(got[k], want[k], 0.005, "its own color")
		var place := 0.001 * float(cell.y * FlatPaint.SIZE.x + cell.x) / float(FlatPaint.SIZE.x * FlatPaint.SIZE.y)
		assert_almost_eq(place, float(q[0].get_shader_parameter(&"ahead")), 0.000002, "and its place in line")


func test_what_shines_or_has_holes_stays_by_itself() -> void:
	var names: Array = FlatPaint.colors().keys()
	var fp := FlatPaint.new()
	assert_ne(fp.call("_like", _mat(names[0], "a")), "")
	assert_eq(fp.call("_like", _mat(names[0], "a")), fp.call("_like", _mat(names[1], "b")))
	var lit := _mat(names[0], "a")
	lit.set_shader_parameter(&"emission", Color.WHITE)
	assert_eq(fp.call("_like", lit), "", "a lantern's glass is lit by name")
	var boxy := _mat(names[0], "a")
	boxy.set_shader_parameter(&"own_face", true)
	assert_ne(fp.call("_like", boxy), fp.call("_like", _mat(names[0], "a")), "lit another way: another surface")
