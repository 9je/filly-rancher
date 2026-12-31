extends GutTest
## Every model and cue a pony's game names is on the list that has it read ahead (world/games_need.gd, tools/games_need.py).
const Need := preload("res://world/games_need.gd")
const GameProps := preload("res://world/game_props.gd")


func test_the_list_is_what_the_games_say() -> void:
	var name_ := RegEx.create_from_string("&\"(\\w+)\"")
	var note := RegEx.create_from_string("(^|\\s)#.*")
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
