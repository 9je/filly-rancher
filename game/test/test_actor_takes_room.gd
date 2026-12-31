extends GutTest
## SOMEPONY IN A STORY TAKES ROOM (encounters/stage_actor.gd, actor_solid.gd): the herd is slid out of her and never she off her mark,
## and you do not walk through her. Before 2026-12-31 she was in neither, and Scootaloo stood in you.

class You extends CharacterBody3D:
	var carried := Vector3.INF

	func _init() -> void:
		collision_layer = CollisionLayers.PLAYER
		collision_mask = CollisionLayers.WALKABLE
		var c := CollisionShape3D.new()
		var k := CapsuleShape3D.new()
		k.radius = 0.42
		k.height = 1.3
		c.shape = k
		c.position.y = 0.65
		add_child(c)

	func get_magic_beam() -> Node:
		return null

	func body_footprint() -> Dictionary:
		return BodySpace.default_footprint(self, 0.0)

	func _enter_tree() -> void:
		BodySpace.join(self)

	func _exit_tree() -> void:
		BodySpace.leave(self)

	func walk(way: Vector3) -> void:
		velocity = way
		move_and_slide()


var a: StageActor
var _ground: Callable


func before_each() -> void:
	_ground = Pony.ground_height
	Pony.ground_height = func(_x: float, _z: float) -> float: return 0.0
	a = StageActor.spawn(self, &"scootaloo", Vector3(3, 0, 0))


func after_each() -> void:
	a.free()
	Pony.ground_height = _ground


func test_the_herd_goes_round_her() -> void:
	var fp := a.body_footprint()
	var wild := {"at": Vector3(3.2, 0, 0), "y": 0.0, "heading": Vector3.FORWARD, "half": 0.5, "radius": 0.36, "weight": 1.0, "id": 1}
	assert_gt(BodySpace.push_between(wild, fp).x, 0.5, "out of her")
	assert_eq(BodySpace.push_between(fp, wild), Vector3.ZERO, "she keeps her mark")
	assert_true(BodySpace._members.has(a))


func test_no_room_where_she_is_not_to_be_seen_or_not_on_the_ground() -> void:
	a._show_body(false)
	assert_true(a.body_footprint().is_empty(), "hidden")
	a._show_body(true)
	a.global_position.y = 3.0
	assert_true(a.body_footprint().is_empty(), "up there")
	a.global_position.y = 0.0
	a.set_meta(&"meant_to_touch", true)
	assert_true(a.body_footprint().is_empty(), "a hug")


func test_you_do_not_walk_through_her() -> void:
	var you: You = add_child_autofree(You.new())
	await wait_physics_frames(3)
	for i in 90:
		you.walk(Vector3(4, 0, 0))
		await get_tree().physics_frame
	assert_lt(you.global_position.x, 2.4, "she is in the way")
	assert_eq(a.global_position, Vector3(3, 0, 0))


func test_she_never_shoves_you_nor_hems_you_in() -> void:
	var you: You = add_child_autofree(You.new())
	you.global_position = Vector3(2.8, 0, 0)
	for i in 20:
		you.walk(Vector3.ZERO)
		await get_tree().physics_frame
	assert_almost_eq(you.global_position.x, 2.8, 0.01, "set down in her: not thrown out")
	you.global_position = Vector3(0, 0, 0)
	for i in 5:
		await get_tree().physics_frame
	for i in 40:
		a.global_position.x = 3.0 - i * 0.075
		you.walk(Vector3.ZERO)
		await get_tree().physics_frame
	assert_almost_eq(you.global_position.x, 0.0, 0.05, "she comes to you: you are not pushed along")
	a.global_position.x = 3.0
	you.global_position = Vector3.ZERO
	Input.action_press(&"move_forward")
	for i in 420:
		you.walk(Vector3(2, 0, 0))
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
	assert_gt(you.global_position.x, 3.5, "leaned on long enough, she lets you by")
