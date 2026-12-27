extends GutTest
## THE BALLOON (world/balloon_ride.gd): in with E, steered by the stick, never under a roof, down only where there is room and
## no shut gate, and you are always let go of.

const Balloon := preload("res://world/balloon_ride.gd")
const Ground := preload("res://world/open_ground.gd")


class FakeRanch extends Node3D:
	var paid := 0
	var hunt: Variant = null
	var shut := false
	func blocking_menu() -> String: return ""
	func _behind_shut_gate(p: Vector3) -> bool: return shut and p.x > 0.0
	func _not_in_the_wild() -> Array: return [&"rainbowdash"]
	func _owned_named_ids() -> Array: return []
	func _pay_winnings(n: int) -> void: paid += n
	func _toast(_t: String) -> void: pass


class You extends CharacterBody3D:
	var held := false
	func carry_to(at: Vector3, _still := false) -> void:
		held = true
		global_position = at
	func carried_facing(_y: float, _t := 0.0, _p := &"") -> void: pass
	func let_go() -> void: held = false


var ranch: FakeRanch
var b: Node3D
var you: You
var _was := false


func before_each() -> void:
	_was = RnlLayout.active
	RnlLayout.active = true
	ranch = add_child_autofree(FakeRanch.new())
	you = You.new()
	ranch.add_child(you)
	b = Balloon.new()
	ranch.add_child(b)
	b.call("setup", ranch, you, func(_x: float, _z: float) -> float: return 0.0)
	b.set_physics_process(false)
	b.set("_her_ordered", true)
	b.call("tick", 1, 0)
	you.global_position = Vector3(Balloon.HOME.x + 3.0, 0, Balloon.HOME.y)


func after_each() -> void:
	RnlLayout.active = _was


func _steps(secs: float) -> void:
	for i in int(secs * 60.0):
		b.call("_physics_process", 1.0 / 60.0)


func test_you_get_in_and_it_goes_up_by_itself() -> void:
	assert_eq(b.call("offer", you.global_position), "balloon ride")
	assert_eq(b.call("offer", you.global_position + Vector3(9, 0, 0)), "")
	assert_true(b.call("use"))
	assert_true(b.call("riding"))
	_steps(5.0)
	assert_eq(int(b.get("state")), Balloon.UP)
	assert_true(you.held)
	assert_gt(you.global_position.y, 11.0)


func test_it_comes_down_where_there_is_room_and_lets_you_go() -> void:
	b.call("use")
	_steps(5.0)
	assert_eq(b.call("offer", you.global_position), "land here")
	b.call("use")
	assert_eq(b.call("offer", you.global_position), "", "E does nothing on the way down")
	_steps(14.0)
	assert_false(b.call("riding"))
	assert_false(you.held)
	assert_almost_eq(you.global_position.y, 0.0, 0.3)
	assert_gt(Ground.room(you.global_position.x, you.global_position.z), 0.4)


func test_from_anywhere_it_finds_ground_and_never_behind_a_shut_gate() -> void:
	ranch.shut = true
	for x in range(-110, 111, 20):
		for z in range(-110, 101, 20):
			var s: Vector3 = b.call("spot_near", Vector3(x, 20, z))
			if s == Vector3.INF:
				continue
			assert_true(s.x <= 0.0, "spot %s" % s)
			assert_gte(Ground.room(s.x, s.z), Balloon.NEED)


func test_at_home_there_is_room_for_it() -> void:
	assert_gte(Ground.room(Balloon.HOME.x, Balloon.HOME.y), Balloon.NEED)


func test_every_cloud_pays_once_and_all_of_them_more() -> void:
	b.call("use")
	_steps(2.0)
	for c: Vector3 in Balloon.CLOUDS:
		(b.get("bag") as Node3D).global_position = c - Vector3(0, 4, 0)
		b.call("_burst_clouds")
		b.call("_burst_clouds")
	assert_eq(int(b.get("popped")), Balloon.CLOUDS.size())
	assert_eq(ranch.paid, Balloon.CLOUDS.size() * Balloon.A_CLOUD + Balloon.ALL_OF_THEM)


func test_in_the_morning_it_is_home_and_the_clouds_are_back() -> void:
	b.call("use")
	_steps(5.0)
	(b.get("bag") as Node3D).global_position = Vector3(60, 20, 57)
	b.call("use")
	_steps(16.0)
	assert_false(b.call("riding"))
	you.global_position = Vector3(-110, 0, 0)
	b.call("tick", 0, 1)
	var at: Vector3 = (b.get("bag") as Node3D).global_position
	assert_almost_eq(Vector2(at.x, at.z).distance_to(Balloon.HOME), 0.0, 0.1)
	assert_eq(int(b.get("popped")), 0)
