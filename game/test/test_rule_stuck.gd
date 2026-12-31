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
