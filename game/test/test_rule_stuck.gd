extends GutTest
## systems/watch/rule_stuck.gd: each way of being stuck is said, and the same thing with a way out of it is not.
const Rule := preload("res://systems/watch/rule_stuck.gd")
const Yard := preload("res://test/watch_ranch.gd")
const KEYS: Array[StringName] = [&"move_forward", &"move_left", &"move_back", &"move_right"]

var r: Yard


func before_each() -> void:
	r = Yard.new()
	add_child_autofree(r)


func after_each() -> void:
	for k in KEYS:
		Input.action_release(k)
	Input.action_release(&"interact")


func _push(t: float) -> void:
	for i in 4:
		if int(t / 2.5) % 4 == i:
			Input.action_press(KEYS[i])
		else:
			Input.action_release(KEYS[i])


func test_held_and_nothing_goes_on() -> void:
	r.you.set_physics_process(false)
	r.watch(Rule.new(), 19.0)
	assert_eq(r.lines.said, [] as Array[String])
	r.watch(Rule.new(), 21.0)
	assert_eq(r.lines.said, ["nothing goes on: she is held"] as Array[String])


func test_held_and_taken_along_is_not_stuck() -> void:
	r.you.set_physics_process(false)
	r.watch(Rule.new(), 40.0, func(t: float) -> void: r.you.position.x = t)
	assert_eq(r.lines.said, [] as Array[String])


func test_the_world_left_standing_still() -> void:
	get_tree().paused = true
	r.watch(Rule.new(), 21.0)
	get_tree().paused = false
	assert_eq(r.lines.said, ["nothing goes on: the world stands still, no menu up"] as Array[String])


func test_pushing_every_way_against_what_does_not_let_go() -> void:
	r.watch(Rule.new(), 21.0, _push)
	assert_eq(r.lines.said, ["she pushes every way and can not go"] as Array[String])


func test_left_in_the_air_by_a_ride_that_is_over() -> void:
	r.you.carried = Vector3(0, 5, 0)
	r.watch(Rule.new(), 21.0, _push)
	assert_eq(r.lines.said, ["she pushes every way and can not go (held by something)"] as Array[String])


func test_pushing_at_a_wall_one_way_is_her_own_doing() -> void:
	Input.action_press(&"move_forward")
	r.watch(Rule.new(), 40.0)
	assert_eq(r.lines.said, [] as Array[String])


func test_walking_is_not_stuck() -> void:
	r.watch(Rule.new(), 40.0, func(t: float) -> void:
		_push(t)
		r.you.position.x = t * 2.0)
	assert_eq(r.lines.said, [] as Array[String])


func _mash(t: float) -> void:
	if int(t * 2.0) % 2 == 0:
		Input.action_press(&"interact")
	else:
		Input.action_release(&"interact")


func test_a_talk_no_key_gets_on_with() -> void:
	r.people.talking = true
	r.watch(Rule.new(), 25.0, _mash)
	assert_eq(r.lines.said, ["the keys do nothing in talk"] as Array[String])


func test_a_talk_that_waits_for_her_and_one_that_goes_on() -> void:
	r.people.talking = true
	r.watch(Rule.new(), 60.0)
	r.watch(Rule.new(), 40.0, func(t: float) -> void:
		_mash(t)
		r.people.runner.text = "line %d" % int(t / 4.0))
	assert_eq(r.lines.said, [] as Array[String])


## Twilight's slumber party holds her in the pen, a picture for every beat, and goes on without her too (day 4, 2026-12-31). The same with
## nothing going on is stuck, whoever's lens it is.
func test_held_in_a_story_with_a_lens_of_its_own() -> void:
	var lens: Camera3D = add_child_autofree(Camera3D.new())
	lens.make_current()
	r.you.carried = Vector3(0, 0, 0)
	r.watch(Rule.new(), 60.0, func(t: float) -> void:
		_push(t)
		lens.position.x = floorf(t / 10.0))
	assert_eq(r.lines.said, [] as Array[String])
	r.watch(Rule.new(), 22.0, _push)
	assert_eq(r.lines.said, ["nothing goes on: she is held"] as Array[String])


class Paddock extends Node3D:
	func gate_point() -> Vector3:
		return global_position + Vector3(3.9, 0, 0)


class Slot extends RefCounted:
	var pen: Node3D
	func get_built() -> Node3D:
		return pen


## A way somewhere begins outside the gate she walks out by: the mesh has a pen as an island.
func test_a_way_out_of_a_pen_begins_at_its_gate() -> void:
	var slot := Slot.new()
	slot.pen = add_child_autofree(Paddock.new())
	slot.pen.position = Vector3(20, 0, 0)
	assert_eq(Rule.starts_from(Vector3(21, 0, 1), [slot]), Vector3(26.4, 0, 0))
	assert_eq(Rule.starts_from(Vector3(30, 0, 1), [slot]), Vector3(30, 0, 1))
	slot.pen = null
	assert_eq(Rule.starts_from(Vector3(21, 0, 1), [slot]), Vector3(21, 0, 1))


## Gladmane goes to and fro and brags for as long as she holds the button; lens and she stand still (Las Pegasus, 2026-12-31).
func test_held_while_somepony_goes_about() -> void:
	r.you.set_physics_process(false)
	var him: Node3D = add_child_autofree(Node3D.new())
	him.add_to_group(StageActor.CAST)
	r.watch(Rule.new(), 60.0, func(t: float) -> void: him.position.x = 1.9 * sin(t * 0.6))
	assert_eq(r.lines.said, [] as Array[String])
	him.position.x = 300.0
	r.watch(Rule.new(), 22.0, func(t: float) -> void: him.position.x = 300.0 + t)
	assert_eq(r.lines.said, ["nothing goes on: she is held"] as Array[String], "far off is not here")


## The soak's bots ran against one tree for 8 s with five ways open beside it (-50.8, 23.0): that is no trap. Between walls it is.
func test_against_a_tree_and_between_walls() -> void:
	r.watch(Rule.new(), 12.0, _push)
	assert_eq(r.lines.said, [] as Array[String], "every way is open: she may yet take one")
	if r.you.get_child_count() == 0 or r.you.find_children("*", "CollisionShape3D", true, false).is_empty():
		var c := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.42
		cap.height = 1.3
		c.shape = cap
		c.position.y = 0.65
		r.you.add_child(c)
	for i in 4:
		var b := StaticBody3D.new()
		b.collision_layer = r.you.collision_mask
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		(c.shape as BoxShape3D).size = Vector3(3, 6, 0.2)
		b.add_child(c)
		r.add_child(b)
		b.rotation.y = TAU * i / 4
		b.global_position = r.you.global_position + Vector3(sin(TAU * i / 4), 0, cos(TAU * i / 4)) * 0.7
	await wait_physics_frames(3)
	r.watch(Rule.new(), 10.0, _push)
	assert_eq(r.lines.said, ["she pushes every way and can not go"] as Array[String])
