extends GutTest
## D1, D3 (owner playtest 2026-12-20): a new game opens on Mayor Mare's welcome (encounters/
## scenes/mayor_intro.gd): why you are here (lost ponies, Sunny Acres finds them families, the
## Mayor hired you), why the town is easy about it, one off note, then Tumble. Few words.

const MayorIntroScript := preload("res://encounters/scenes/mayor_intro.gd")


func test_the_lines_are_short_spoken_and_dash_free() -> void:
	assert_lte(MayorIntroScript.LINES.size(), 9, "a handful of lines, not a wall of text")
	for k: StringName in MayorIntroScript.LINES:
		var row: Array = MayorIntroScript.LINES[k]
		var w := String(row[1])
		assert_true(row[0] in [&"mayor", &"tumble"], "a speaker with a caption color")
		assert_true(Cinematic.SPEAKER_COLORS.has(row[0]))
		assert_lte(w.split(" ").size(), 10, w)
		assert_false(w.contains("—"), "no em dash: " + w)
		for uk: String in ["colour", "favour", "neighbour"]:
			assert_false(w.to_lower().contains(uk), "US spelling: " + w)


func test_it_says_the_backstory() -> void:
	var all := ""
	for k: StringName in MayorIntroScript.LINES:
		all += String(MayorIntroScript.LINES[k][1]) + " "
	for must: String in ["steward", "lost their way home", "Sunny Acres", "families"]:
		assert_true(all.contains(must), must)


func test_the_mayor_is_a_scene_actor_in_her_own_look() -> void:
	var def := load("res://data/characters/mayor.tres") as CharacterDef
	assert_not_null(def)
	assert_eq(def.display_name, "Mayor Mare")
	var world := Node3D.new()
	add_child_autofree(world)
	var m: Npc = MayorIntroScript.make_mayor(world, Vector3.ZERO, null)
	assert_false(m.is_in_group(&"townsfolk"), "nopony steps round her")
	assert_eq(m.character_id, &"mayor")
	assert_gt(m.get_node(^"Visuals").get_child_count(), 0, "a real pony body, not a placeholder")
