extends GutTest
## Swarm of the Century (world/swarm.gd), Pinkie sent: the whole of it on a flat field, the way a player does it.
const SwarmScript := preload("res://world/swarm.gd")
const WorldStateScript := preload("res://systems/world_state.gd")


class Tale:
	var flags := {}
	func has_flag(f: String) -> bool:
		return flags.has(f)
	func set_flag(f: String) -> void:
		flags[f] = true


class State:
	var story := Tale.new()


class Home extends Node3D:
	var _game_state := State.new()
	func _delivered_named_ids() -> Array:
		return ["pinkiepie"]


class You extends CharacterBody3D:
	func is_floor() -> bool:
		return true


var home: Home
var you: CharacterBody3D
var s: Node3D


func before_each() -> void:
	home = Home.new()
	add_child_autofree(home)
	var floor_ := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	floor_.add_child(shape)
	home.add_child(floor_)
	you = CharacterBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = SphereShape3D.new()
	c.position.y = 0.5
	you.add_child(c)
	home.add_child(you)
	s = SwarmScript.new()
	home.add_child(s)
	s.call("setup", home, you, func(_x: float, _z: float) -> float: return 0.0)


func _settle(at: Vector3) -> void:
	you.global_position = at
	you.velocity = Vector3.DOWN
	you.move_and_slide()


func _to(at: Vector3, speed: float) -> void:
	var guard := 0
	while Vector2(you.global_position.x - at.x, you.global_position.z - at.z).length() > 0.6 and s.get("state") == s.MARCH and guard < 3000:
		guard += 1
		var d := (at - you.global_position) * Vector3(1, 0, 1)
		you.velocity = d.normalized() * speed + Vector3.DOWN
		var v := you.velocity
		you.move_and_slide()
		you.velocity = v
		s.call("_physics_process", 1.0 / 30.0)
		s.call("_process", 1.0 / 30.0)
		you.global_position += d.normalized() * speed * (1.0 / 30.0 - 1.0 / 60.0)


func test_not_before_its_day_and_not_at_night() -> void:
	_settle(s.call("here"))
	s.call("tick", WorldStateScript.Phase.DAY, 9)
	assert_eq(s.get("state"), s.CLOSED)
	s.call("tick", WorldStateScript.Phase.NIGHT, 10)
	assert_eq(s.get("state"), s.CLOSED)


func test_the_whole_of_it_with_pinkie_gone() -> void:
	var got := []
	s.set("pay", func(n: int) -> void: got.append(n))
	_settle(s.call("here"))
	s.call("tick", WorldStateScript.Phase.DAY, 15)
	assert_eq(s.get("state"), s.WAIT)
	s.call("tick", WorldStateScript.Phase.DAY, 15)
	assert_eq(s.get("state"), s.MARCH)
	assert_true(home._game_state.story.has_flag("swarm_met"))
	s.set_physics_process(false)
	s.set_process(false)
	for i in SwarmScript.LAID.size():
		# (Off they fly with it, once or twice.)
		for flit in 4:
			_to(s.call("next_at"), 5.2)
			for f in 60:
				_to(s.call("next_at"), 5.2)
				s.call("_physics_process", 1.0 / 30.0)
			if s.call("offer", you.global_position) != "":
				break
		assert_ne(s.call("offer", you.global_position), "", "an instrument here")
		assert_true(s.call("use"))
		assert_eq((s.get("has") as Array).size(), i + 1)
	assert_eq(s.get("slips"), 0, "nopony slips at a plain run")
	var crowd: Node3D = s.get("crowd")
	for t: Vector2 in SwarmScript.TABLES:
		_to(s.call("_g", t), 5.2)
	assert_eq(crowd.get("joined"), crowd.call("total"), "every one of them is in line")
	# Standing about loses the last cloud, and going by its table brings it back.
	var last: int = crowd.call("last")
	_to(you.global_position + Vector3(12, 0, 0), 7.8)
	assert_eq(s.get("slips"), 0, "nor at a gallop")
	you.velocity = Vector3.ZERO
	for i in 130:
		s.call("_physics_process", 1.0 / 30.0)
	assert_gt(s.get("slips"), 0)
	assert_false(crowd.call("has_joined", last))
	_to(s.call("_g", SwarmScript.TABLES[last - SwarmScript.LAID.size() - 1]), 5.2)
	for f in 100:
		_to(s.call("_g", SwarmScript.TABLES[last - SwarmScript.LAID.size() - 1]) + Vector3(2.0 * (f % 2), 0, 0), 5.2)
	assert_true(crowd.call("has_joined", last), "it falls in again")
	s.set_process(true)
	_to(s.call("next_at"), 5.2)
	assert_eq(s.get("state"), s.BUSY, "the end begins by itself")
	Cinematic.shared(get_tree()).skip()
	for i in 900:
		if home._game_state.story.has_flag("swarm_done"):
			break
		await get_tree().process_frame
	assert_true(home._game_state.story.has_flag("swarm_done"))
	assert_eq(got, [SwarmScript.PAY])
	assert_eq(s.get("state"), s.CLOSED)
	s.call("tick", WorldStateScript.Phase.DAY, 16)
	assert_eq(s.get("state"), s.HOME, "one asleep in a hat")


func test_night_falls_on_half_a_line() -> void:
	_settle(s.call("here"))
	for i in 2:
		s.call("tick", WorldStateScript.Phase.DAY, 15)
	s.call("tick", WorldStateScript.Phase.NIGHT, 15)
	assert_eq(s.get("state"), s.CLOSED)
	s.call("tick", WorldStateScript.Phase.DAY, 16)
	assert_eq(s.get("state"), s.WAIT, "there again in the morning")


## Started, and walked away from (2026-12-31: it marched on till dusk, and no other story could begin).
func test_walked_off_it_ends_by_itself_and_can_be_had_again() -> void:
	var got := []
	s.set("pay", func(n: int) -> void: got.append(n))
	_settle(s.call("here"))
	for i in 2:
		s.call("tick", WorldStateScript.Phase.DAY, 15)
	assert_eq(s.get("state"), s.MARCH)
	s.set_physics_process(false)
	s.set_process(false)
	_settle(Vector3(90, 0, 30))
	var t := 0.0
	while s.get("state") == s.MARCH and t < 30.0:
		s.call("_physics_process", 0.1)
		t += 0.1
	assert_between(t, 3.0, 10.0, "let go, but not for one step too far")
	for i in 40:
		s.call("_physics_process", 0.1)
		s.call("tick", WorldStateScript.Phase.DAY, 15)
	assert_ne(s.get("state"), s.MARCH)
	await get_tree().process_frame
	assert_eq(get_tree().get_nodes_in_group(&"swarm_band").size(), 0, "nothing left on a back")
	assert_false(home._game_state.story.has_flag("swarm_done"))
	assert_eq(got, [])
	_settle(s.call("_g", s.SPOT + Vector2(20, 0)))
	s.call("tick", WorldStateScript.Phase.DAY, 15)
	assert_eq(s.get("state"), s.WAIT, "there again")
	_settle(s.call("here"))
	s.call("tick", WorldStateScript.Phase.DAY, 15)
	assert_eq(s.get("state"), s.MARCH, "and again")


## Stood about in the middle of it, or gone about your own things in town: the same, only later.
func test_nothing_done_for_two_minutes_lets_go() -> void:
	_settle(s.call("here"))
	for i in 2:
		s.call("tick", WorldStateScript.Phase.DAY, 15)
	s.set_physics_process(false)
	s.set_process(false)
	var t := 0.0
	while s.get("state") == s.MARCH and t < 200.0:
		s.call("_physics_process", 0.1)
		t += 0.1
	assert_between(t, 100.0, 130.0)
	for i in 40:
		s.call("_physics_process", 0.1)
		s.call("tick", WorldStateScript.Phase.DAY, 15)
	assert_ne(s.get("state"), s.MARCH, "nor does it begin again over your head")
