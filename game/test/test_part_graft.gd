extends GutTest
## MIX AND MATCH (character customization 2026-12-11): a part from one model on another's body.

const PartGraftScript := preload("res://systems/part_graft.gd")
const PlayerLookScript := preload("res://systems/player_look.gd")
const ScreenScene := preload("res://ui/creation_screen.tscn")


## The creator pauses the world when it opens; never leave the next test file paused
## (a paused tree hung the full suite at test_babble.gd's wait_seconds).
func after_each() -> void:
	get_tree().paused = false

func _body(id: StringName) -> Node3D:
	var b: Node3D = (load(DonorTable.model_path(id)) as PackedScene).instantiate()
	autofree(b)
	return b


func test_a_grafted_mane_replaces_the_old_one_and_binds_by_name() -> void:
	var b := _body(&"pokeypierce")
	assert_true(PartGraftScript.graft(b, &"mane", &"pinkiepie"))
	var manes := PartGraftScript.parts_of(b, &"mane")
	assert_eq(manes.size(), 1, "the old mane is gone")
	assert_eq(StringName(manes[0].get_meta(&"grafted_from")), &"pinkiepie")
	var sk: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]
	for i in manes[0].skin.get_bind_count():
		assert_gte(sk.find_bone(manes[0].skin.get_bind_name(i)), 0, "every bind finds its bone")


## Pokey Pierce and Pinkie both have a jiggle_hair3 with different rests: Pinkie's mane bound
## to his came out as shards (render 2026-12-11).
func test_its_hair_bones_never_reuse_the_body_s_own() -> void:
	var b := _body(&"pokeypierce")
	var sk: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]
	var own_rest := sk.get_bone_rest(sk.find_bone("jiggle_hair3"))
	PartGraftScript.graft(b, &"mane", &"pinkiepie")
	assert_gte(sk.find_bone("jiggle_hair3@pinkiepie"), 0)
	assert_eq(sk.get_bone_rest(sk.find_bone("jiggle_hair3")), own_rest, "the body's bone is untouched")
	var m := PartGraftScript.parts_of(b, &"mane")[0]
	var binds := []
	for i in m.skin.get_bind_count():
		binds.append(String(m.skin.get_bind_name(i)))
	assert_false("jiggle_hair3" in binds)
	assert_true("Head" in binds, "rig bones keep their names, so the mane follows her head")


func test_an_unknown_donor_leaves_the_body_alone() -> void:
	var b := _body(&"lyra")
	assert_false(PartGraftScript.graft(b, &"mane", &"nobody"))
	assert_eq(PartGraftScript.parts_of(b, &"mane").size(), 1)


func test_the_catalog_offers_every_mane_and_tail() -> void:
	assert_gte(PartGraftScript.catalog(&"mane").size(), 30)
	assert_gte(PartGraftScript.catalog(&"tail").size(), 30)


func test_parts_survive_both_saves() -> void:
	var look: PlayerLook = PlayerLookScript.default_look()
	look.mane_part = &"pinkiepie"
	look.tail_part = &"sunsetshimmer"
	var back: PlayerLook = PlayerLookScript.from_dict(look.to_dict())
	assert_eq(back.mane_part, &"pinkiepie")
	assert_eq(back.tail_part, &"sunsetshimmer")
	var pl: PonyLook = back.to_pony_look(StockPalette.load_player())
	assert_eq(pl.parts, {&"mane": &"pinkiepie", &"tail": &"sunsetshimmer"})
	assert_eq(PonyLook.from_dict(pl.to_dict()).build_key(), pl.build_key())
	var d := look.to_dict()
	d["mane_part"] = "not_a_pony"
	assert_eq(PlayerLookScript.from_dict(d).mane_part, &"", "a bad id falls back to her own")


func test_the_creator_gallery_puts_the_mane_on_her() -> void:
	var screen: Node = ScreenScene.instantiate()
	add_child_autofree(screen)
	await get_tree().process_frame
	screen.call("open", PlayerLookScript.default_look())
	await get_tree().process_frame
	var grid: SwatchGrid = screen.call("part_grid", &"mane")
	assert_eq(grid.cell_count(), PartGraftScript.catalog(&"mane").size())
	grid.cell(3).pressed.emit()
	var want: StringName = PartGraftScript.catalog(&"mane")[3]
	assert_eq(screen.get("_look").mane_part, want)
	var model: Node3D = screen.get("_model")
	var manes := PartGraftScript.parts_of(model, &"mane")
	assert_eq(manes.size(), 1)
	if want != screen.get("_look").to_pony_look(StockPalette.load_player()).donor:
		assert_eq(StringName(manes[0].get_meta(&"grafted_from", &"")), want)
	assert_eq(grid.selected(), 3)


## N2, "more hair in customization": the Crusaders, Kerfuffle and the Mane Six.
func test_the_new_hair_is_offered_with_a_picture_each() -> void:
	for kind: StringName in [&"mane", &"tail"]:
		var ids := PartGraftScript.catalog(kind)
		for id: StringName in DonorTable.HAIR_ONLY + ([&"applebloom", &"scootaloo", &"sweetiebelle",
				&"kerfuffle"] as Array[StringName]):
			assert_has(ids, id)
			assert_true(ResourceLoader.exists("res://assets/ui/style_icons/part_%s_%s.png" % [kind, id]),
				"%s %s has a picture" % [id, kind])


func test_mane_six_hair_sits_on_the_donor_rig() -> void:
	for id: StringName in DonorTable.HAIR_ONLY:
		var hair: Node = autofree((load(DonorTable.part_path(id)) as PackedScene).instantiate())
		var b := _body(&"bonbon")
		var sk: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]
		var from: Skeleton3D = hair.find_children("*", "Skeleton3D", true, false)[0]
		for bone: String in ["Head", "Neck", "Pelvis"]:
			# The file's bind poses were taken against its own rests: they must be the donor's.
			var want := sk.get_bone_global_rest(sk.find_bone(bone))
			var got := from.get_bone_global_rest(from.find_bone(bone))
			for p: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.UP]:
				assert_lt((got * p).distance_to(want * p), 0.002, "%s keeps %s's rest" % [id, bone])
		for kind: StringName in [&"mane", &"tail"]:
			assert_true(PartGraftScript.graft(b, kind, id), "%s %s" % [id, kind])
			var part := PartGraftScript.parts_of(b, kind)[0]
			for i in part.skin.get_bind_count():
				assert_gte(sk.find_bone(part.skin.get_bind_name(i)), 0)


## Hair is all they lend: a body built on one would be a canon pony, and a longer list would
## move every saved and seeded body index.
func test_hair_only_donors_are_never_bodies() -> void:
	var table := DonorTable.load_table()
	for id: StringName in DonorTable.HAIR_ONLY:
		assert_true(table.find(id).is_empty())
		assert_false(id in table.for_race(&"earth"))
	var look: PlayerLook = PlayerLookScript.default_look()
	look.mane_part = &"rarity"
	assert_eq(PlayerLookScript.from_dict(look.to_dict()).mane_part, &"rarity", "but her hair is saved")


## The second mane color's row follows the mane she wears, not the body under it.
func test_the_streak_row_follows_the_worn_mane() -> void:
	var screen: Node = ScreenScene.instantiate()
	add_child_autofree(screen)
	await get_tree().process_frame
	screen.call("open", PlayerLookScript.default_look())
	await get_tree().process_frame
	screen.call("set_part", &"tail", &"rarity")
	for pair: Array in [[&"twilight", true], [&"rarity", false], [&"trixie", true], [&"applebloom", false]]:
		screen.call("set_part", &"mane", pair[0])
		assert_eq(screen.call("style_has_streak"), pair[1], String(pair[0]))
	screen.call("set_part", &"tail", &"rainbowdash")
	assert_true(screen.call("style_has_streak"), "her tail's stripes take it too")


## The step ran off the bottom of the screen, "This is me" with it, whenever a mane had streaks.
func test_the_hair_step_fits_the_screen_with_the_streak_row() -> void:
	var screen: Node = ScreenScene.instantiate()
	add_child_autofree(screen)
	await get_tree().process_frame
	screen.call("open", PlayerLookScript.default_look())
	screen.call("set_step", CreationScreen.Step.HAIR)
	screen.call("set_part", &"mane", &"twilight")
	for i in 3:
		await get_tree().process_frame
	var panel := screen.get_node(^"Layout/Panel") as Control
	assert_true((screen.find_child("Mane2Grid", true, false) as Control).visible)
	assert_lte(panel.get_combined_minimum_size().y, 1080.0)
