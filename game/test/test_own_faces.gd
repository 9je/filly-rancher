extends GutTest
## A box of the map is lit face by face (world/rnl_world.gd OWN_FACES), and nothing round or rolling is.
const Rnl := preload("res://world/rnl_world.gd")


func _lit(called: String) -> bool:
	var rnl: Node = autofree(Rnl.new())
	var src := StandardMaterial3D.new()
	src.resource_name = called
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/toon.gdshader")
	rnl.call("_own_faces", src, mat)
	return mat.get_shader_parameter(&"own_face") == true


func test_boxes_by_their_own_way() -> void:
	for n: String in ["materials/pool/rnl_ponyville_poolflat03", "materials/turbo/white", "materials/cp_manor/wood_floor01"]:
		assert_true(_lit(n), n)
	for n: String in ["materials/grass/rnl_ponyville_grass03", "materials/rnl_ponyville_tree_brightgreen", "materials/mytextures/custom_ponyville_water"]:
		assert_false(_lit(n), n)


func test_a_boards_letters_carry_smaller_copies_of_themselves() -> void:
	var on_a_sign := preload("res://ui/menu_style.gd").sign_font()
	assert_true((on_a_sign.base_font as FontFile).generate_mipmaps)
	assert_false((preload("res://ui/menu_style.gd").title_font().base_font as FontFile).generate_mipmaps, "the menus' own are as they were")
