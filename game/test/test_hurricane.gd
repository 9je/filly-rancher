extends GutTest
## Hurricane Fluttershy (world/hurricane.gd) on a flat shore: it always ends, nopony you sent is in it, and what stays, stays.
const WindScript := preload("res://world/hurricane.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const Spout := preload("res://world/hurricane_spout.gd")
const DT := 1.0 / 30.0


class Tale:
	var flags := {}
	var vars := {}
	func has_flag(f: String) -> bool:
		return flags.has(f)
	func set_flag(f: String) -> void:
		flags[f] = true
	func set_var(k: String, v: Variant) -> void:
		vars[k] = v


class State:
	var story := Tale.new()


class Home extends Node3D:
	var _game_state := State.new()
	var sent: Array = []
	func _delivered_named_ids() -> Array:
		return sent


var home: Home
var you: CharacterBody3D
var s: Node3D


func before_each() -> void:
	home = Home.new()
	add_child_autofree(home)
	you = CharacterBody3D.new()
	home.add_child(you)
	s = WindScript.new()
	home.add_child(s)
	s.call("setup", home, you, func(_x: float, _z: float) -> float: return 1.0)


func after_each() -> void:
	for a: StringName in [&"move_left", &"move_right", &"move_forward", &"move_back", &"jump"]:
		Input.action_release(a)


func test_nopony_you_sent_and_nopony_twice() -> void:
	home.sent = ["fluttershy", "rainbowdash"]
	var c: Dictionary = s.call("cast")
	assert_eq(c.lead, [&"spitfire"] as Array[StringName])
	assert_eq(c.back, [&"derpyhooves"] as Array[StringName])
	var all: Array = c.lead + c.back + c.wings
	for i in all.size():
		assert_eq(all.find(all[i]), i, "%s is in it once" % all[i])
		assert_false(home.sent.has(String(all[i])))


func test_all_of_them_sent() -> void:
	home.sent = ["fluttershy", "rainbowdash", "spitfire", "derpyhooves", "cloudchaser", "flitter", "soarin", "lightningdust"]
	var c: Dictionary = s.call("cast")
	assert_eq(c.lead.size() + c.back.size() + c.wings.size(), 0)


## The ring and the push without anypony, and without a hoof on a key.
func test_it_ends_whatever_you_do() -> void:
	home.sent = ["fluttershy", "rainbowdash", "spitfire", "derpyhooves", "cloudchaser", "flitter", "soarin", "lightningdust"]
	s.set("_root", Node3D.new())
	s.add_child(s.get("_root"))
	s.call("_lay_gauge")
	s.call("_lay_spout")
	s.call("_make_ready")
	s.call("_start_ring")
	var t := 0.0
	while s.get("mode") == s.RING and t < 400.0:
		s.call("_ring", DT)
		t += DT
	assert_eq(s.get("mode"), s.NONE, "the ring is over")
	assert_lt(t, 200.0, "in good time, with no key touched (%.0f s)" % t)
	gut.p("ring, no key touched: %.0f s, %.0f in the wake, %d knocks" % [t, s.get("in_secs"), s.get("knocks")])
	s.call("_start_fall")
	s.call("_start_push")
	t = 0.0
	while s.get("mode") == s.PUSH and t < 60.0:
		s.call("_push", DT)
		t += DT
	assert_eq(float(s.get("power")), s.FULL)
	assert_between(t, 8.0, 25.0, "she does it by herself, slowly")
	s.call("_let_go")


func test_it_stays_done() -> void:
	home._game_state.story.set_flag("wind_done")
	you.global_position = s.call("here")
	s.call("tick", WorldStateScript.Phase.NIGHT, 20)
	assert_eq(s.get("state"), s.LAYING)
	for i in 6:
		s.call("_process", DT)
	assert_eq(s.get("state"), s.HOME)
	assert_not_null(s.get("_pipe"))
	assert_null(s.get("lead"))
	assert_eq(s.call("offer", you.global_position), "")


func test_nopony_begins_a_game_among_them() -> void:
	var E := WindScript.EncountersScript
	you.global_position = s.call("here") + Vector3(60, 0, 0)
	s.call("tick", WorldStateScript.Phase.DAY, WindScript.FIRST_DAY)
	assert_eq(s.get("state"), s.LAYING)
	assert_true(E.on_taken_ground(s.call("here")))
	assert_false(E.on_taken_ground(s.call("here") + Vector3(20, 0, 0)))
	s.call("_send_home")
	assert_false(E.on_taken_ground(s.call("here")))


func test_before_its_day_there_is_nothing() -> void:
	you.global_position = s.call("here")
	s.call("tick", WorldStateScript.Phase.DAY, WindScript.FIRST_DAY - 1)
	assert_eq(s.get("state"), s.CLOSED)
