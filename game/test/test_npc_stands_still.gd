extends GutTest
## NO SHAKING ON THE SPOT (systems/watch/rule_body.gd, 2026-12-31: Tumble, Old Fennel and Marigold on most days): sent to a place
## she can never stand on, since somebody is on it, she took a step in and was pushed a step out, and her heading went with it.

const NpcScript := preload("res://actors/npc/npc.gd")
const LayersScript := preload("res://world/collision_layers.gd")
var you: CharacterBody3D


func before_each() -> void:
	var ground := StaticBody3D.new()
	ground.collision_layer = LayersScript.TERRAIN
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	cs.shape = box
	cs.position.y = -0.5
	ground.add_child(cs)
	add_child_autofree(ground)
	you = CharacterBody3D.new()
	you.collision_layer = LayersScript.PLAYER
	var c2 := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.4
	c2.shape = cap
	c2.position.y = 0.7
	you.add_child(c2)
	add_child_autofree(you)
	you.position = Vector3(30, 0, 30)


func _npc(at: Vector3) -> CharacterBody3D:
	var n: CharacterBody3D = NpcScript.new()
	n.position = at + Vector3(0, 0.02, 0)
	add_child_autofree(n)
	n.watch = you
	return n


## The most times in any second and a half that one of her turns or steps went back on the one before (the watch's own sums).
func _shakes(n: CharacterBody3D, secs := 5.0) -> int:
	var was := [n._yaw, n.position.x, n.position.z]
	var way := [0.0, 0.0, 0.0]
	var times := [[], [], []]
	var most := 0
	for i in int(secs * 60.0):
		await wait_physics_frames(1)
		var now := [n._yaw, n.position.x, n.position.z]
		for k in 3:
			var by: float = angle_difference(was[k], now[k]) if k == 0 else now[k] - was[k]
			was[k] = now[k]
			if absf(by) > (0.006 if k == 0 else 0.004):
				if way[k] != 0.0 and signf(by) != way[k]:
					times[k].append(i)
				way[k] = signf(by)
			while not times[k].is_empty() and i - times[k][0] > 90:
				times[k].pop_front()
			most = maxi(most, times[k].size())
	gut.p("shakes %d, ends at %s mode %d" % [most, n.position.snapped(Vector3.ONE * 0.01), n.mode])
	return most


func test_sent_to_where_another_stands() -> void:
	_npc(Vector3.ZERO)
	var n := _npc(Vector3(6, 0, 0.3))
	n.set_mode_walk_to(Vector3.ZERO)
	assert_lt(await _shakes(n), 5)
	assert_ne(n.mode, NpcScript.Mode.WALK_TO, "up to her is there")


func test_sent_to_where_you_stand() -> void:
	you.position = Vector3.ZERO
	var n := _npc(Vector3(6, 0, 0.3))
	n.set_mode_walk_to(Vector3.ZERO)
	assert_lt(await _shakes(n), 5)
	assert_ne(n.mode, NpcScript.Mode.WALK_TO)


func test_you_stand_on_her_spot() -> void:
	var n := _npc(Vector3(3, 0, 0.2))
	you.position = Vector3.ZERO
	n.set_mode_stand(Vector3.ZERO)
	assert_lt(await _shakes(n), 5)


func test_you_stand_at_the_edge_of_her_spot() -> void:
	var n := _npc(Vector3(0, 0, 0))
	n.set_mode_stand(Vector3.ZERO)
	you.position = Vector3(0.5, 0, 0.2)
	assert_lt(await _shakes(n), 5)


func test_at_your_heels_with_another_on_her_side_of_you() -> void:
	for at: Vector3 in [Vector3(2.1, 0, 0), Vector3(1.5, 0, 1.0), Vector3(3.2, 0, 0)]:
		you.position = Vector3.ZERO
		var other := _npc(at)
		other.set_mode_stand(at)
		var n := _npc(Vector3(9, 0, 0.4))
		n.set_mode_follow(you)
		assert_lt(await _shakes(n, 5.0), 5, str(at))
		n.free()
		other.free()


func test_at_your_heels_as_you_stroll_by_another() -> void:
	var other := _npc(Vector3(2, 0, -6))
	other.set_mode_stand(Vector3(2, 0, -6))
	var n := _npc(Vector3(1.5, 0, 3))
	n.set_mode_follow(you)
	you.position = Vector3.ZERO
	you.velocity = Vector3(0, 0, -1.2)
	var walk := func() -> void: if is_instance_valid(you): you.position += you.velocity / 60.0
	get_tree().physics_frame.connect(walk)
	var most := await _shakes(n, 7.0)
	get_tree().physics_frame.disconnect(walk)
	assert_lt(most, 5)
