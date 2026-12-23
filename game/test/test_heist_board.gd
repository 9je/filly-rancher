extends GutTest
## THE BOARD IN THE BARN (world/heist_board.gd): when it goes up, and who is on it.

const Board := preload("res://world/heist_board.gd")


class FakeStory:
	extends RefCounted
	var vars := {}
	var flags := {}
	func get_var(id: String, d: Variant = null) -> Variant:
		return vars.get(id, d)
	func set_var(id: String, v: Variant) -> void:
		vars[id] = v
	func has_flag(id: String) -> bool:
		return flags.has(id)
	func set_flag(id: String) -> void:
		flags[id] = true


class FakeState:
	extends RefCounted
	var story := FakeStory.new()


class FakeRanch:
	extends Node3D
	var _game_state := FakeState.new()
	var gone: Array = []
	func _delivered_named_ids() -> Array:
		return gone
	func get_story() -> Object:
		return _game_state.story


func _made(route: String) -> Array:
	var r := FakeRanch.new()
	add_child_autofree(r)
	var bs := Node3D.new()
	bs.name = "Buildings"
	r.add_child(bs)
	var barn := Node3D.new()
	barn.name = "Barn"
	bs.add_child(barn)
	r._game_state.story.vars["reveal_route"] = route
	r.gone = ["octavia", "rainbowdash", "maudpie", "derpyhooves", "pinkiepie", "trixie"]
	var b: Node3D = Board.new()
	r.add_child(b)
	b.call("setup", r, null)
	return [r, b]


func test_it_goes_up_the_morning_after_and_only_if_you_walked_out() -> void:
	var sat: Node3D = _made("steward")[1]
	sat.call("tick", 0, 9)
	assert_false(sat.get("up"))
	var b: Node3D = _made("heist")[1]
	b.call("tick", 3, 5)
	assert_false(b.get("up"), "the same night")
	b.call("tick", 3, 6)
	assert_false(b.get("up"), "still dark")
	b.call("tick", 0, 6)
	assert_true(b.get("up"))
	assert_true(b.call("calling"))


func test_a_pony_you_sent_has_no_string() -> void:
	var m := _made("heist")
	m[1].call("tick", 3, 5)
	m[1].call("tick", 0, 6)
	var board: Node3D = m[1].get("_board")
	for job: StringName in Board.JOBS:
		assert_false((board.find_child("String_%s" % job, true, false) as Node3D).visible, job)
		assert_false((board.find_child("Done_%s" % job, true, false) as Node3D).visible, job)
	m[1].call("finish", &"key")
	assert_true((board.find_child("Done_key", true, false) as Node3D).visible)
	assert_eq(m[1].call("jobs_done"), 1)
