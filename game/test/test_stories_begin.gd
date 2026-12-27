extends GutTest
## A STORY YOU STAND IN FRONT OF BEGINS (2026-12-27): fourteen of them ask ranch.gd _free_for_the_end(), and it said no for as long
## as anypony waved, or had a game you had walked out of, within 24 m of you. What is asked now is whether YOU are at a game.


func test_only_a_game_you_are_in_holds_a_story_back() -> void:
	var src := FileAccess.get_file_as_string("res://world/ranch.gd")
	var body := src.substr(src.find("func _free_for_the_end"))
	body = body.substr(0, body.find("\n\n\n"))
	var code := "\n".join(Array(body.split("\n")).filter(func(l: String) -> bool: return not l.strip_edges().begins_with("#")))
	assert_true(code.contains("scene_free()"))
	assert_false(code.contains("busy_near"), "a waving pony holds back every story")
	assert_false(code.contains("begun_near"), "a game you left holds back every story")


func test_no_game_starts_itself_on_a_storys_ground() -> void:
	var src := FileAccess.get_file_as_string("res://world/ranch.gd")
	assert_true(src.contains("hunt.encounters.room_fn = room_for_a_game"))
