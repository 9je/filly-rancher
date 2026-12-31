extends GutTest
## A guest's body is painted while she waits (PonyVisuals.ordered_painted(), a bit at a time); painted in bits she looks as she
## does painted in one go, and a pony of the ranch who takes the same body gets it plain.
const ID := "res://data/ponies/%s.tres"


func _shaders(body: Node) -> Array:
	var out := []
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as ShaderMaterial
			out.append([mi.name, i, m.shader.resource_path if m != null else "", m.get_shader_parameter(&"albedo") if m != null else null,
				m.get_shader_parameter(&"albedo_texture") if m != null else null, m.get_shader_parameter(&"mark_sides_only") if m != null else null])
	return out


func test_bit_by_bit_is_the_same_paint() -> void:
	var was := ToonStyler.shading_enabled
	ToonStyler.shading_enabled = true
	for id in ["rarity", "marblepie", "vinylscratch"]:
		var data := load(ID % id) as PonyData
		var a := PonyVisuals.build(data)
		var b := PonyVisuals.build(data)
		add_child_autofree(a)
		add_child_autofree(b)
		ToonStyler.style(a, &"pony", {})
		var store := {}
		var calls := 1
		while ToonStyler.style(b, &"pony", store, -1.0, 1) < 0 and calls < 200:
			calls += 1
		assert_gt(calls, 3, id)
		assert_eq(_shaders(b), _shaders(a), id)
	ToonStyler.shading_enabled = was


func test_whoever_paints_herself_gets_it_plain() -> void:
	var was := ToonStyler.shading_enabled
	ToonStyler.shading_enabled = true
	var data := load(ID % "vinylscratch") as PonyData
	for on_stage: bool in [false, true]:
		PonyVisuals.order(data)
		for i in 900:
			if PonyVisuals.ordered_ready(data) and PonyVisuals.ordered_painted(data):
				break
			await get_tree().process_frame
		assert_true(PonyVisuals.ordered_painted(data))
		var body := PonyVisuals.build(data, "", {}, on_stage)
		add_child_autofree(body)
		var painted := _shaders(body).filter(func(r: Array) -> bool: return r[2] != "").size()
		if on_stage:
			assert_gt(painted, 3)
		else:
			assert_eq(painted, 0)
	ToonStyler.shading_enabled = was
