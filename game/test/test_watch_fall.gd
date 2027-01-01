extends GutTest
## systems/watch/rule_fall.gd: under the ground and falling is said; down a gap that is there to be jumped is not (the gorge's,
## told as a hole in the floor by the soak of 2027-01-01).
const Rule := preload("res://systems/watch/rule_fall.gd")


class Watch extends Node:
	var said: Array[String] = []
	func bad(_rule: Object, what: String, _at: Variant = null, _more := {}, _hold := 0.0) -> void:
		said.append(what)


func test_a_fall_through_the_ground_is_said_and_one_down_a_gap_is_not() -> void:
	var was := Pony.ground_height
	Pony.ground_height = func(_x: float, _z: float) -> float: return 0.0
	var you := CharacterBody3D.new()
	add_child_autofree(you)
	you.position = Vector3(0, -8, 0)
	you.velocity = Vector3(0, -20, 0)
	var w := Watch.new()
	add_child_autofree(w)
	var rule: Object = Rule.new()
	rule.set("watch", w)
	rule.set("player", you)
	you.set_meta(&"meant_to_fall", Engine.get_physics_frames())
	rule.call("look", 0.1)
	assert_eq(w.said.size(), 0, "the gap is there to be fallen down")
	you.remove_meta(&"meant_to_fall")
	rule.call("look", 0.1)
	assert_eq(w.said.size(), 1, "a hole in the ground is not")
	Pony.ground_height = was
