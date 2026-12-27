extends GutTest
## THE STEWARD'S ROUTE (world/gray_valley.gd): the pay, and the color it costs.

const Gray := preload("res://world/gray_valley.gd")


func test_each_one_takes_more_and_it_is_never_quite_all_gone() -> void:
	assert_eq(Gray.gone_for(0), 0.0)
	var was := 0.0
	for n in range(1, 40):
		var k: float = Gray.gone_for(n)
		assert_gt(k, was, "%d" % n)
		was = k
	assert_lt(Gray.gone_for(500), 0.981)
	assert_between(Gray.gone_for(11), 0.6, 0.7)


## Her line keeps its color as her coat does; a prop's does not (2026-12-22: brown fences in a gray valley).
func test_a_pony_keeps_her_line_and_a_prop_does_not() -> void:
	for id: StringName in [&"pony", &"critter", &"prop", &"building"]:
		var m := ToonStyler.to_toon(StandardMaterial3D.new(), ToonStyler.PRESETS[id])
		var keeps := id in [&"pony", &"critter"]
		assert_eq(m.get_shader_parameter(&"keeps_color") == true, keeps, id)
		assert_eq((m.next_pass as ShaderMaterial).get_shader_parameter(&"keeps_color") == true, keeps, "%s line" % id)


class Yard:
	extends Node3D


func test_plain_paint_goes_gray_and_comes_back() -> void:
	var yard := Yard.new()
	add_child_autofree(yard)
	var post := MeshInstance3D.new()
	post.mesh = BoxMesh.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.5, 0.25, 0.1)
	post.material_override = paint
	yard.add_child(post)
	var g: Node = Gray.new()
	g.set("ranch", yard)
	g.call("_find_plain")
	g.call("_show", 0.98)
	assert_lt(paint.albedo_color.s, 0.15)
	g.call("_show", 0.0)
	assert_true(paint.albedo_color.is_equal_approx(Color(0.5, 0.25, 0.1)))
	g.free()


## The player and the crowd are painted by pony_paint.gd, not by the preset.
func test_a_painted_pony_keeps_her_color() -> void:
	var Paint := preload("res://systems/pony_paint.gd")
	var m: ShaderMaterial = Paint._toon(Color.PINK, Paint.Role.COAT)
	assert_true(m.get_shader_parameter(&"keeps_color"))
	assert_true((m.next_pass as ShaderMaterial).get_shader_parameter(&"keeps_color"))
	assert_true((m.get_meta(ToonStyler.BARE_META) as ShaderMaterial).get_shader_parameter(&"keeps_color"))


## Owner 2026-12-24: "the whole tag thing I never even understood". In a gray valley the tag's sun was gray.
func test_their_sun_never_goes_gray() -> void:
	var Props := preload("res://world/game_props.gd")
	var was := ToonStyler.shading_enabled
	ToonStyler.shading_enabled = true
	for id: StringName in [&"sun_tag", &"sun_card", &"acres_sun", &"present"]:
		var n := Props.make(id)
		add_child_autofree(n)
		var m := (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_active_material(0) as ShaderMaterial
		assert_eq(m.get_shader_parameter(&"keeps_color") == true, id != &"present", id)
	ToonStyler.shading_enabled = was
