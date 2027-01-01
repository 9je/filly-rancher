extends GutTest
## NO CLIP IS THROWN AWAY HALF WAY (2026-12-31). scenes/test/clip_watch.gd measures it in the game itself (FILLY_CLIPS=1 on any
## probe); here is what it found, held.

const Moving := preload("res://systems/gait.gd").MOVING


class Legs extends Node:
	var mine: StringName = &""
	func took(clip: StringName) -> bool:
		return clip != &"" and clip == mine


func _actor() -> StageActor:
	var a := StageActor.new()
	add_child_autofree(a)
	a.anim = AnimationPlayer.new()
	a.add_child(a.anim)
	var lib := AnimationLibrary.new()
	for id: StringName in [&"idle", &"gallop", &"sprint", &"trot", &"rear"]:
		var an := Animation.new()
		an.length = 1.0
		an.loop_mode = Animation.LOOP_NONE if id == &"rear" else Animation.LOOP_LINEAR
		lib.add_animation(id, an)
	a.anim.add_animation_library(&"", lib)
	a.life = Legs.new()
	a.add_child(a.life)
	return a


## The duel asked for a gallop in every frame, her own legs made it the sprint that covers the ground, and so on, for ever.
func test_asked_for_the_same_gait_in_every_frame() -> void:
	var a := _actor()
	a.clip(&"gallop")
	a.life.mine = &"sprint"
	a.anim.play(&"sprint")
	a.clip(&"gallop")
	assert_eq(a.anim.current_animation, "sprint", "her legs know better, and are left alone")
	a.clip(&"trot")
	assert_eq(a.anim.current_animation, "trot", "another gait is another matter")
	a.clip(&"rear")
	a.clip(&"gallop")
	assert_eq(a.anim.current_animation, "gallop", "and after something else she does as she is told")


## stop() forgets the pose, and the blend of the play() after it blends from nothing: up to a meter in one frame.
func test_nopony_is_stopped_only_to_be_started() -> void:
	var bad := []
	var re := RegEx.create_from_string("\\b(\\w*anim|an|ap)\\.stop\\(\\)\\s*\\n(\\s*#[^\\n]*\\n)*\\s*(\\w+\\.)*\\1\\.play\\(")
	var dirs: Array[String] = ["res://world", "res://encounters", "res://actors", "res://char_games", "res://systems"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d):
			dirs.append(d.path_join(sub))
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd") and re.search(FileAccess.get_file_as_string(d.path_join(f))) != null:
				bad.append(f)
	# (Sunset at the beach packs the sand: hers is over before the next one begins, REAR_PACE.)
	bad.erase("beach_story.gd")
	assert_eq(bad, [])


## A gait picked from one bare limit each frame is trot, gallop, trot on the edge of it: systems/steps.gd has the slack.
func test_no_gait_hangs_on_one_bare_limit() -> void:
	var bad := []
	var re := RegEx.create_from_string("&\"gallop\" if [^&]*> *[0-9]")
	var dirs: Array[String] = ["res://world", "res://encounters", "res://actors"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d):
			dirs.append(d.path_join(sub))
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd") and re.search(FileAccess.get_file_as_string(d.path_join(f))) != null:
				bad.append(f)
	bad.sort()
	# (At one speed all the way: Appleloosa's townsfolk and the leaves' runner. The climb of the dragon: `_v.y` is a key held. The parade's
	# Pinkie has slack of her own.)
	assert_eq(bad, ["apple_fun.gd", "dragon_play.gd", "place_leaves.gd", "swarm.gd"])
