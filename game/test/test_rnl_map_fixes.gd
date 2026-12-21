extends GutTest
## Map fixes from the owner's playtest 2026-12-20 (docs/playtest-2026-12-20.md, "Map and world"):
## the data and the material rules in world/rnl_world.gd. The renders are the evidence (see the
## commit); these keep the numbers from sliding back.


## M4, "floating trees in the sky": valley_dress_bake.gd seated belt trees on the tops of the
## valley's boundary walls (terrain.gd, tops at y = 70). No dressing row stands there now.
func test_no_dressing_on_the_boundary_walls() -> void:
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(RnlWorld.DRESSING))
	assert_gt(rows.size(), 1000, "the dressing is all still there")
	var rnl := RnlWorld.new()
	rnl._load_heights()
	var b: Rect2 = RnlLayout.BOUNDS
	var on_walls := []
	for r: Array in rows:
		var p := Vector2(float(r[1]), float(r[2]))
		var d := minf(minf(absf(p.x - b.position.x), absf(p.x - b.end.x)),
			minf(absf(p.y - b.position.y), absf(p.y - b.end.y)))
		var y := rnl.height_at(p.x, p.y) + float(r[3])
		if d < 3.0 and y > 66.0 and y < 71.0:
			on_walls.append(r)
	rnl.free()
	assert_eq(on_walls, [], "rows seated on a boundary wall's top")


## M2: the medium purple Everfree tree's crown has no texture of its own; it borrows its twin's.
func test_texture_donor_names_a_real_material() -> void:
	assert_true(RnlWorld.TEXTURE_DONOR.has("rnl_everfree_tree3_medium_multicolor"))
	for key: String in RnlWorld.TEXTURE_DONOR:
		assert_true(String(RnlWorld.TEXTURE_DONOR[key]).begins_with("materials/"), key)


## M3: tents, banners and leaf cards are drawn from both sides.
func test_two_sided_rules() -> void:
	assert_true(RnlWorld._is_two_sided("rnl_ponyville_tent_friagram_red", "materials/rnl_ponyville_tent_friagram_red1"))
	assert_true(RnlWorld._is_two_sided("rnl_appleacres_tree_new1_revamp", "materials/rnl_appleacres_tree_new13"))
	assert_false(RnlWorld._is_two_sided("rnl_ogb_1_revamp", "materials/rnl_ogb_1_revamp1"))
	var sh := RnlWorld.two_sided_shader()
	assert_true(sh.code.contains("render_mode cull_disabled,"))
	assert_false(sh.code.contains("cull_back"))
