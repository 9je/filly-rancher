extends GutTest
## THEIR SUN, WHEREVER IT TURNS UP (world/sun_signs.gd).

const Signs := preload("res://world/sun_signs.gd")
const Props := preload("res://world/game_props.gd")


func test_you_have_to_look_at_it() -> void:
	var eye := Transform3D(Basis.IDENTITY, Vector3.ZERO)
	assert_true(Signs.looked_at(eye, Vector3(0, 0, -12)))
	assert_false(Signs.looked_at(eye, Vector3(0, 0, 12)), "behind you")
	assert_false(Signs.looked_at(eye, Vector3(12, 0, -4)), "off to the side")
	assert_false(Signs.looked_at(eye, Vector3(0, 0, -60)), "too far")


func test_the_props_with_a_sun_say_so() -> void:
	for id: StringName in [&"ap_tank", &"ap_box", &"ap_engine", &"bch_pipe"]:
		var n := Props.make(id)
		add_child_autofree(n)
		assert_true(n.is_in_group(&"acres_suns"), id)
	var plain := Props.make(&"ap_flat")
	add_child_autofree(plain)
	assert_false(plain.is_in_group(&"acres_suns"))


func test_both_tunes_are_there() -> void:
	for cue: StringName in [&"acres_tune", &"acres_low"]:
		assert_true(ResourceLoader.exists(SceneSound.ROOT + String(SceneSound.CUES[cue].path)), cue)


class Clock extends RefCounted:
	var day := 0
	func cycle_index() -> int:
		return day


class Away extends Node3D:
	var _world: Object = null
	var vars := {}
	var said: Array = []
	func get_story() -> Object:
		return self
	func get_var(k: String, d: Variant = null) -> Variant:
		return vars.get(k, d)
	func set_var(k: String, v: Variant) -> void:
		vars[k] = v
	## You are on the beach, on the train or in the clouds.
	func scene_free() -> bool:
		return false
	func _no_other_menu_open() -> bool:
		return true
	func at_a_game() -> bool:
		return false
	func _toast(t: String) -> void:
		said.append(t)


## Owner 2026-12-24: "he didn't remember that when he saw it on the train or on the thing in the water".
func test_it_is_said_where_the_suns_are() -> void:
	var ranch := Away.new()
	add_child_autofree(ranch)
	var cam := Camera3D.new()
	add_child_autofree(cam)
	cam.global_position = Vector3(0, 2.4, 0)
	cam.make_current()
	var signs: Node = Signs.new()
	add_child_autofree(signs)
	signs.call("setup", ranch, cam)
	var pipe := Props.make(&"bch_pipe")
	add_child_autofree(pipe)
	pipe.global_position = Vector3(0, 0, -12)
	signs.call("tick", 1, 6)
	assert_eq(ranch.said, ["That sun again."])
	signs.call("tick", 1, 6)
	assert_eq(ranch.said.size(), 1, "once a place")
	pipe.free()
	var tank := Props.make(&"ap_tank")
	add_child_autofree(tank)
	tank.global_position = Vector3(0, 0, -12)
	signs.call("tick", 1, 9)
	assert_eq(ranch.said, ["That sun again.", "And here."])


## Playtest 2026-12-25: their front door is always the first picture.
func test_the_strip_starts_with_their_own_door() -> void:
	var strip := load("res://ui/sun_strip.gd") as GDScript
	assert_eq(strip.call("pictures", ["train"]), ["house", "train"] as Array[String])
	assert_eq((strip.call("pictures", ["train", "wreck", "pipe", "vat", "back", "cart"]) as Array).size(), 6, "the door and the five latest")
	for place: String in ["house", "train", "wreck", "pipe", "vat", "back", "cart"]:
		assert_true(ResourceLoader.exists("res://assets/ui/suns/%s.png" % place), place)


func test_not_on_the_first_day() -> void:
	var ranch := Away.new()
	add_child_autofree(ranch)
	ranch._world = Clock.new()
	var signs: Node = load("res://world/sun_signs.gd").new()
	signs.set("ranch", ranch)
	ranch.add_child(signs)
	signs.call("notice", "barn")
	assert_eq(ranch.said, [], "Day 1: nopony has looked at a sun yet")
	ranch._world.day = 1
	signs.call("notice", "barn")
	assert_eq(ranch.said, ["That sun again."])
