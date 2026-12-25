extends GutTest
## Her coat is one mesh and so is her shadow (actors/pony/pony_parts.gd), and she is still painted, dressed and found.
const PonyParts := preload("res://actors/pony/pony_parts.gd")


func _body(model: String) -> Node3D:
	var body: Node3D = (load("res://assets/converted/ponies/%s.glb" % model) as PackedScene).instantiate()
	add_child_autofree(body)
	return body


func _named(body: Node, part: String) -> Array[Node]:
	return body.find_children("*%s*" % part, "MeshInstance3D", true, false)


func test_her_coat_is_the_bodys_own_node() -> void:
	var body := _body("lyra")
	PonyParts.wear(body, "res://assets/converted/ponies/lyra.glb", true)
	assert_eq(_named(body, "_bodies_").size(), 1, "whoever looks for the body finds it")
	assert_eq(_named(body, "_ears_").size() + _named(body, "_hooves_").size(), 0)
	var coat := _named(body, "_bodies_")[0] as MeshInstance3D
	assert_eq(coat.mesh.get_surface_count(), 1)
	assert_not_null(coat.mesh.surface_get_material(0))
	assert_true(coat.mesh.has_meta(PonyParts.DONE))


func test_one_shadow_and_nothing_casts_twice() -> void:
	var body := _body("lyra")
	PonyParts.wear(body, "res://assets/converted/ponies/lyra.glb", true)
	var shade := PonyParts.shade_on(body)
	assert_not_null(shade)
	assert_eq(shade.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta(PonyParts.SHADED):
			assert_eq(mi.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, mi.name)


func test_somepony_elses_mane_keeps_her_own_shadows() -> void:
	var body := _body("lyra")
	PonyParts.wear(body, "res://assets/converted/ponies/lyra.glb", false)
	assert_null(PonyParts.shade_on(body))


func test_a_rig_of_its_own_is_left_alone() -> void:
	var body := _body("mane_allgood")
	PonyParts.wear(body, "res://assets/converted/ponies/mane_allgood.glb", true)
	assert_eq(_named(body, "_hooves_").size(), 1)
