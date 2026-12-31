extends GutTest
## Every model and cue a pony's game names is on the list that has it read ahead (world/games_need.gd, tools/games_need.py).
const Need := preload("res://world/games_need.gd")
const GameProps := preload("res://world/game_props.gd")


func test_the_list_is_what_the_games_say() -> void:
	var name_ := RegEx.create_from_string("&\"(\\w+)\"")
	var note := RegEx.create_from_string("(^|\\s)#.*")
	var numbered := RegEx.create_from_string("\"(\\w+_)%d\"")
	var props := {}
	for id in GameProps.all_ids():
		props[id] = true
	for f in DirAccess.get_files_at("res://char_games"):
		if not f.ends_with(".gd") or f in ["char_game.gd", "registry.gd", "tumble_helper.gd"]:
			continue
		var want := {}
		for line in FileAccess.get_file_as_string("res://char_games/" + f).split("\n"):
			for m in name_.search_all(note.sub(line, "")):
				want[StringName(m.get_string(1))] = true
			for m in numbered.search_all(note.sub(line, "")):
				for i in 12:
					want[StringName(m.get_string(1) + str(i))] = true
		var me := StringName(f.get_basename())
		for id: StringName in want:
			if props.has(id):
				assert_has(Need.PROPS.get(me, []), id, "%s: python3 tools/games_need.py" % f)
			if SceneSound.CUES.has(id):
				assert_has(Need.CUES.get(me, []), id, "%s: python3 tools/games_need.py" % f)


func test_what_is_on_the_list_is_there() -> void:
	for me: StringName in Need.PROPS:
		for id: StringName in Need.PROPS[me]:
			assert_true(ResourceLoader.exists(GameProps.DIR + id + ".glb"), id)
	for me: StringName in Need.CUES:
		for id: StringName in Need.CUES[me]:
			assert_true(SceneSound.has(id), id)


## Dozens tinted alike wear the same paint; one tinted again gets its own, and the others keep theirs.
func test_alike_wear_the_same_paint_till_one_changes() -> void:
	var was := ToonStyler.shading_enabled
	ToonStyler.shading_enabled = true
	var all: Array[Node3D] = []
	for i in 3:
		all.append(GameProps.make(&"drop"))
		add_child_autofree(all[i])
		GameProps.tint_alike(all[i], Color.RED, 0.2)
	GameProps.tint_alike(all[2], Color.BLUE, 0.2)
	var wears := func(n: Node3D) -> ShaderMaterial:
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				var w := m.get_surface_override_material(i) as ShaderMaterial
				if w != null and w.resource_name == "m_tint":
					return w
		return null
	var worn := all.map(wears)
	assert_not_null(worn[0])
	assert_same(worn[0], worn[1])
	assert_ne(worn[2], worn[0])
	assert_eq(worn[0].get_shader_parameter(&"albedo"), Color.RED)
	assert_eq(worn[2].get_shader_parameter(&"albedo"), Color.BLUE)
	# (Switched back, it wears theirs again; what goes on changing gets its own.)
	GameProps.tint_alike(all[2], Color.RED, 0.2)
	assert_same(wears.call(all[2]), worn[0])
	for i in 5:
		GameProps.tint_alike(all[2], Color(0, 0.1 * i, 0), 0.0)
	var own: ShaderMaterial = wears.call(all[2])
	GameProps.tint_alike(all[2], Color.GREEN, 0.0)
	ToonStyler.shading_enabled = was
	assert_same(wears.call(all[2]), own)
	assert_eq(own.get_shader_parameter(&"albedo"), Color.GREEN, "its own, colored again")
	assert_eq(worn[0].get_shader_parameter(&"albedo"), Color.RED)
