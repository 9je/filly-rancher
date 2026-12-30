extends GutTest
## A film can be skipped at any moment. What a shot started on the story itself ("the light goes down over two seconds")
## goes with the film only when it was made with Cinematic.cue(): a plain create_tween() goes on after it, and the valley
## was left black after the train ride, or you were pulled back into a place you had left.

## Kept by name and killed by hand.
const KEPT := ["_up = create_tween()", "_ring_tween = create_tween()"]
## Not this suite's.
const NOT_HERE := ["vegas", "gorge", "valley_place", "pen_moments"]


func test_no_shot_starts_something_on_the_story_that_outlives_it() -> void:
	var bad: Array[String] = []
	var bare := RegEx.create_from_string("(^|[^._A-Za-z])create_tween\\(\\)")
	for file in DirAccess.get_files_at("res://world"):
		if not file.ends_with(".gd") or NOT_HERE.any(func(w: String) -> bool: return file.contains(w)):
			continue
		var deep := -1
		var n := 0
		for line in FileAccess.get_file_as_string("res://world/" + file).split("\n"):
			n += 1
			if line.strip_edges() == "":
				continue
			var tabs := line.length() - line.lstrip("\t").length()
			if deep >= 0 and tabs <= deep:
				deep = -1
			if deep < 0 and (line.contains("\"call\": func") or line.contains("\"setup\": func")):
				deep = tabs
			if deep >= 0 and bare.search(line) != null and not KEPT.any(func(k: String) -> bool: return line.contains(k)):
				bad.append("%s:%d" % [file, n])
	assert_eq(bad, [] as Array[String])


## What a shot's `setup` gives back is laid over the shot (cinematic.gd _shot). The rides to Appleloosa and Cloudsdale gave an
## empty "call" back with it, and nothing of what those shots had to say or do ever happened.
func test_a_ride_does_not_take_the_shots_own_call_away() -> void:
	for file: String in ["appleloosa", "cloud_shift", "gala_story"]:
		var s := FileAccess.get_file_as_string("res://world/%s.gd" % file)
		var from := s.find("\nfunc _aboard(")
		assert_gt(from, 0, file)
		assert_false(s.substr(from, s.find("\n\n\n", from) - from).contains("\"call\""), file)
