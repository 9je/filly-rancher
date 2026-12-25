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


func test_a_sheet_from_day_three_and_whoever_sat_down_can_pull_it_off() -> void:
	var m := _made("")
	m[1].call("tick", 1, 1)
	assert_false(m[1].call("covered"), "Day 2: nothing yet")
	m[1].call("tick", 1, 2)
	assert_true(m[1].call("covered"))
	assert_false(m[1].call("calling"), "a thing to find, not a thing to do")
	var story: Object = m[0]._game_state.story
	story.vars["reveal_route"] = "steward"
	story.vars["gray_sent"] = 1
	assert_false(m[1].call("calling"))
	story.vars["gray_sent"] = 3
	assert_eq(m[1].call("wants"), "cover")
	story.vars["gray_sent"] = 0
	m[1].call("tick", 1, 4)
	assert_false(m[1].call("calling"), "you only just sat down")
	m[1].call("tick", 1, 6)
	assert_eq(m[1].call("wants"), "cover", "two days on")
	# Later he asks every morning: heard once, he is quiet till the next.
	m[1].call("tick", 1, 4 + int(m[1].get("CALL_ALWAYS")))
	assert_eq(m[1].call("wants"), "cover")
	story.vars["cover_called"] = 4 + int(m[1].get("CALL_ALWAYS"))
	assert_false(m[1].call("calling"))
	m[1].call("tick", 1, 5 + int(m[1].get("CALL_ALWAYS")))
	assert_eq(m[1].call("wants"), "cover", "and the next day")
	# Off it comes: the plan is on, and hangs in the sheet's place.
	story.vars["reveal_route"] = "heist"
	story.vars["heist_day"] = 8
	m[1].call("tick", 1, 9)
	assert_false(m[1].call("covered"))
	assert_true(m[1].get("up"))


func test_the_color_comes_back_a_job_at_a_time() -> void:
	const Gray := preload("res://world/gray_valley.gd")
	assert_eq(Gray.left_after(0, false), 1.0)
	assert_between(Gray.left_after(6, false), 0.1, 0.4)
	assert_eq(Gray.left_after(3, true), 0.0)


## ranch.gd mid_story() asks this: no film of the pump's own begins between the ladder and the tunnel.
func test_nothing_else_begins_in_the_middle_of_a_job() -> void:
	var b: Node3D = _made("heist")[1]
	assert_false(bool(b.call("at_a_job")))
	for j: Node3D in b.get("_jobs"):
		var all: Dictionary = (j.get_script() as Script).get_script_constant_map()
		for s: String in ["OFF", "WAIT", "DONE", "BUSY"]:
			j.set("state", all[s])
			assert_eq(bool(b.call("at_a_job")), s == "BUSY", "%s %s" % [j.name, s])
		j.set("state", all["OFF"])


## Playtest 2026-12-25: "I don't know how we're supposed to get the good ending". Nothing led a player who had not been
## up there to the sheet in the barn.
func test_the_sheet_slips_once_for_whoever_has_not_been_up_there() -> void:
	var made := _made("")
	var b: Node3D = made[1]
	b.call("tick", 0, 2)
	assert_true(b.call("covered"))
	assert_eq(b.call("wants"), "", "Day 3: two taps, no more")
	b.call("tick", 1, 4)
	assert_true(b.call("calling"))
	assert_eq(b.call("wants"), "slips")
	b.call("tick", 3, 4)
	assert_eq(b.call("wants"), "", "at night he sleeps")
	(made[0].get("_game_state") as FakeState).story.set_flag("sheet_slipped")
	b.call("tick", 1, 5)
	assert_eq(b.call("wants"), "", "once")
	var early := _made("")
	(early[0].get("_game_state") as FakeState).story.set_flag("preview_end")
	(early[1] as Node3D).call("tick", 1, 3)
	assert_eq(early[1].call("wants"), "slips", "the cart has been seen")
	var sat: Node3D = _made("steward")[1]
	sat.call("tick", 1, 4)
	assert_ne(sat.call("wants"), "slips")
