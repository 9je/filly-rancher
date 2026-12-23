extends GutTest
## THE SICK BARN (world/sick_barn.gd): one patient a morning, and how the gray one comes along.

const Sick := preload("res://world/sick_barn.gd")


func test_one_a_morning_and_four_in_all() -> void:
	assert_true(Sick.due(0, 5, 6, 0))
	assert_false(Sick.due(0, 5, 5, 0), "not the day she moved in")
	assert_false(Sick.due(1, 6, 7, 2), "mornings and days only")
	assert_false(Sick.due(4, 6, 9, 0))


func test_the_gray_one_gets_better_a_day_at_a_time() -> void:
	assert_lt(Sick.healed(0), 0.2)
	for d in 6:
		assert_gt(Sick.healed(d + 1), Sick.healed(d) - 0.001)
	assert_eq(Sick.healed(9), 1.0)


func test_one_ear_of_it() -> void:
	var a := Sick.WoodScript._bunny(Sick.ASH)
	add_child_autofree(a)
	var l: Variant = _color(a.get_node(^"EarL"))
	Sick._ear(a, Sick.FUR)
	assert_ne(_color(a.get_node(^"EarL")), l)
	assert_eq(_color(a.get_node(^"EarR")), l)


func _color(ear: Node) -> Variant:
	var all: Array[Node] = ear.find_children("*", "MeshInstance3D", true, false)
	if ear is MeshInstance3D:
		all.append(ear)
	var m := (all[0] as MeshInstance3D).get_surface_override_material(0)
	return (m as ShaderMaterial).get_shader_parameter(&"albedo") if m is ShaderMaterial else (m as BaseMaterial3D).albedo_color


func test_every_word_fits() -> void:
	for r: Array in Sick.SAYS + Sick.DONE_SAYS:
		assert_lt(String(r[1]).length(), 33)
