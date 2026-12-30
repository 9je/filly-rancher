extends GutTest
## TRIXIE'S EVENING SHOWS (world/trixie_show.gd): when they are on, and what she asks for.

const Show := preload("res://world/trixie_show.gd")


func test_one_an_evening() -> void:
	assert_true(Show.due(2, 6, 5, false))
	assert_false(Show.due(2, 6, 6, false), "one a day")
	assert_false(Show.due(1, 6, 5, false), "at dusk")
	assert_false(Show.due(2, 6, 5, true), "nopony sits in a gray field")


## The Pony Show keeps its own day under another name: entering a pony there cost you Trixie's evening.
func test_her_day_is_not_the_pony_shows() -> void:
	assert_ne(Show.DAY_VAR, (load("res://world/ranch.gd") as GDScript).get_script_constant_map()["SHOW_DAY_VAR"])


func test_never_the_same_rope_twice_running_and_every_rope_once() -> void:
	for seed_ in 40:
		for many: int in Show.CUES:
			var o := Show.order(seed_, many)
			assert_eq(o.size(), many)
			for i in range(1, o.size()):
				assert_ne(o[i], o[i - 1])
			for r in 4:
				assert_true(o.has(r))


func test_every_line_fits_over_her_head() -> void:
	for night: Array in Show.SAID:
		assert_eq(night.size(), 4)
		for lines: Array in night:
			for t: String in lines:
				assert_lte(t.length(), 32, t)


## The second and third evening never say the word itself for the right rope and mean it plainly.
func test_the_word_is_not_in_the_story() -> void:
	var words := ["thunder", "smoke", "dove", "star"]
	for r in 4:
		for t: String in Show.SAID[1][r]:
			assert_false(t.to_lower().contains(words[r]), t)


# --- one of her on that stage (playtest 2026-12-24) ------------------------------------------------------

class FakeCab:
	extends Node3D
	var state := 3
	var _set := Node3D.new()
	func _p(at: Vector2, up := 0.0) -> Vector3:
		return Vector3(at.x, up, at.y)
	func _exit_tree() -> void:
		_set.queue_free()


class FakeRanch:
	extends Node3D
	var cab: Node3D
	var asked := 0
	func vanishing_cabinet() -> Node3D:
		return cab
	func scene_free() -> bool:
		asked += 1
		return false


class FakeBoard:
	extends Node3D
	var ranch: Node3D
	func done(_job: StringName) -> bool:
		return false


## The Mayor's evening (job_key.gd) came on over her show, with a second Trixie on the same mark.
func test_the_key_waits_till_the_stage_is_free() -> void:
	var ranch := FakeRanch.new()
	add_child_autofree(ranch)
	ranch.cab = FakeCab.new()
	ranch.add_child(ranch.cab)
	var board := FakeBoard.new()
	board.ranch = ranch
	add_child_autofree(board)
	var key: Node3D = (load("res://world/job_key.gd") as GDScript).new()
	board.add_child(key)
	key.set("board", board)
	key.set("ranch", ranch)
	var you := CharacterBody3D.new()
	ranch.add_child(you)
	key.set("player", you)
	key.call("tick", 2)
	assert_eq(ranch.asked, 0, "her own show is on up there")
	ranch.cab.set("state", 0)
	key.call("tick", 2)
	assert_eq(ranch.asked, 1, "it is free: she may come")
