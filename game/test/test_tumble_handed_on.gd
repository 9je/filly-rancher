extends GutTest
## WHAT ONE PART OF HER LEAVES FOR THE NEXT (second review of test_tumble_steady.gd's fixes, 2027-01-01): a step aside, a turn or a jump
## begun as she follows you, and then a game, a talk or a scene has her. And her gait beside you as you dawdle.

const NpcScript := preload("res://actors/npc/npc.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const RuleBody := preload("res://systems/watch/rule_body.gd")


class Runner:
	extends CharacterBody3D
	func _physics_process(delta: float) -> void:
		position += velocity * delta


## (Eight times as fast, each step as long as ever: in real time it waited four minutes.)
const FASTER := 8
var _most_steps := 0


func before_all() -> void:
	_most_steps = Engine.max_physics_steps_per_frame
	Engine.physics_ticks_per_second = 60 * FASTER
	Engine.time_scale = FASTER
	Engine.max_physics_steps_per_frame = 4 * FASTER


func after_all() -> void:
	Engine.physics_ticks_per_second = 60
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = _most_steps


func _box(size: Vector3, at: Vector3, layer: int) -> Node3D:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	b.add_child(cs)
	add_child_autofree(b)
	b.position = at
	return b


func _two(her: Vector3, floor_x := 200.0) -> Array:
	_box(Vector3(floor_x, 1, 300), Vector3(0, -0.5, 0), LayersScript.TERRAIN)
	var you := Runner.new()
	add_child_autofree(you)
	var n: CharacterBody3D = NpcScript.new()
	n.position = her
	add_child_autofree(n)
	n.watch = you
	n.set_mode_follow(you)
	await wait_physics_frames(5)
	return [n, you]


func _lens(at: Vector3) -> Camera3D:
	var cam := Camera3D.new()
	add_child_autofree(cam)
	cam.position = at
	cam.make_current()
	return cam


func _speed(n: CharacterBody3D) -> float:
	return Vector2(n.velocity.x, n.velocity.z).length()


## Frames of `frames` in which she goes with her tail first.
func _backward(n: CharacterBody3D, frames: int) -> int:
	var out := 0
	for i in frames:
		await get_tree().physics_frame
		var yaw := float(n.get("_yaw"))
		out += int(_speed(n) > 0.6 and Vector3(-sin(yaw), 0, -cos(yaw)).dot(Vector3(n.velocity.x, 0, n.velocity.z).normalized()) < -0.3)
	return out


func test_out_of_a_step_aside_she_goes_nose_first() -> void:
	for how: String in ["route", "walk", "lead"]:
		var two: Array = await _two(Vector3(0, 0.02, 3.0))
		var n: CharacterBody3D = two[0]
		_lens(Vector3(0, 2, 6))
		await wait_physics_frames(16)
		assert_gt(float(n.get("_aside_t")), 0.0, "in the shot")
		match how:
			"route":
				var way: Array[Vector3] = [Vector3(0, 0, 14), Vector3(0, 0, 30)]
				n.set_mode_walk_route(way)
			"walk":
				n.set_mode_walk_to(Vector3(0, 0, 30))
			"lead":
				n.lead_to = Vector3(0, 0, 60)
		var back: int = await _backward(n, 300)
		gut.p("BENCH 1 backward, %s: %d of 300" % [how, back])
		assert_lt(back, 30, how)
		n.queue_free()
		await wait_physics_frames(2)


## Mid-turn into a talk, and out of it again.
func test_a_talk_ends_and_she_does_not_swing() -> void:
	var two: Array = await _two(Vector3(0, 0.02, 3.0))
	var n: CharacterBody3D = two[0]
	var you: Node3D = two[1]
	await wait_physics_frames(90)
	you.position = Vector3(3.0, 0, 3.0)
	await wait_physics_frames(4)
	n.hold_still = true
	await wait_physics_frames(150)
	var was := float(n.get("_yaw"))
	n.hold_still = false
	var swing := 0.0
	for i in 60:
		await get_tree().physics_frame
		swing = maxf(swing, absf(rad_to_deg(angle_difference(was, float(n.get("_yaw"))))))
	gut.p("BENCH 2 swing after a talk: %.1f degrees" % swing)
	assert_lt(swing, 1.5)


func test_turned_by_a_scene_she_stays_turned() -> void:
	var n: CharacterBody3D = NpcScript.new()
	_box(Vector3(60, 1, 60), Vector3(0, -0.5, 0), LayersScript.TERRAIN)
	add_child_autofree(n)
	n.position = Vector3(0, 0.02, 0)
	n.set_mode_walk_to(Vector3(20, 0, 0))
	await wait_physics_frames(8)
	n.set_mode_stand(n.position)
	n.velocity = Vector3.ZERO
	n.set("_yaw", 2.0)
	var off := 0.0
	for i in 60:
		await get_tree().physics_frame
		off = maxf(off, absf(rad_to_deg(angle_difference(2.0, float(n.get("_yaw"))))))
	gut.p("BENCH 2 drift from a yaw set for her: %.1f degrees" % off)
	assert_lt(off, 1.5)


## Times she sets off, in `frames`.
func _starts(n: CharacterBody3D, frames: int, each := Callable()) -> int:
	var out := 0
	var still := true
	for i in frames:
		if each.is_valid():
			each.call(i)
		await get_tree().physics_frame
		var v := _speed(n)
		if still and v > 0.45:
			out += 1
			still = false
		elif v < 0.15:
			still = true
	return out


func test_in_a_narrow_place_she_does_not_pace_through_your_talk() -> void:
	for how: Array in [["walls", 1.3], ["walls", 1.45], ["walls", 1.6], ["walls", 0.9], ["ledge", 1.1], ["ledge", 1.6], ["ledge", 2.4]]:
		for z: float in [2.2, 1.5]:
			var wide: float = how[1]
			var walls: bool = how[0] == "walls"
			var two: Array = await _two(Vector3(0.1, 0.02, z), 200.0 if walls else wide)
			var n: CharacterBody3D = two[0]
			var made: Array[Node3D] = []
			if walls:
				for side: float in [1.0, -1.0]:
					made.append(_box(Vector3(0.2, 3, 30), Vector3(side * (wide + 0.1), 1.5, 0), LayersScript.PROPS))
			_lens(Vector3(0, 2, 6))
			n.hold_still = true
			var starts: int = await _starts(n, 300)
			gut.p("BENCH 3 %s %.1f, %.1f m off: %d starts in 5 s, ends at x %.2f" % [how[0], wide, z, starts, n.position.x])
			assert_lt(starts, 3, "%s %.1f" % how)
			assert_gt(n.position.y, -0.2, "and she is still on it")
			n.queue_free()
			for c in get_children():
				if c is StaticBody3D:
					c.queue_free()
			await wait_physics_frames(2)


## A pen's wall put both of you out, and there is a fence close by: not to the other side of that.
func test_not_put_down_behind_a_fence() -> void:
	for off: float in [0.6, 1.0, 1.4]:
		for high: float in [0.9, 2.5]:
			var two: Array = await _two(Vector3(0.0, 0.02, 0.2))
			var n: CharacterBody3D = two[0]
			var fence := _box(Vector3(30, high, 0.1), Vector3(0, high / 2.0, off), LayersScript.PROPS)
			await wait_physics_frames(1)
			n.position = Vector3(0, 0.02, 0.2)
			n.call("_not_into_you")
			assert_lt(n.position.z, off, "a fence %.1f m high %.1f m off" % [high, off])
			assert_gt(Vector2(n.position.x, n.position.z).length(), 1.9)
			n.queue_free()
			fence.queue_free()
			await wait_physics_frames(2)


## You dawdle, or go by sharp turns: she goes with you, and does not stop and start.
func test_she_does_not_stop_and_go_beside_you() -> void:
	for row: Array in [[1.2, "steering", 4], [2.5, "steering", 4], [2.5, "sharp", 4], [4.8, "sharp", 4], [1.2, "about", 4], [2.5, "about", 6], [4.8, "about", 6]]:
		var two: Array = await _two(Vector3(1.5, 0.02, 2.0))
		var n: CharacterBody3D = two[0]
		var you: CharacterBody3D = two[1]
		var v: float = row[0]
		var sharp: bool = row[1] == "sharp"
		var starts: int = await _starts(n, 900, func(i: int) -> void:
			# ("about": right round to one side and the other, every 0.8 s and 1.3 s.)
			if row[1] == "about":
				var turns := i / 48 + i / 78
				you.velocity = Vector3(0, 0, -v).rotated(Vector3.UP, 2.4 * float((turns * 7) % 5))
				return
			var way := (PI / 2.0) * float((i / 75) % 4) if sharp else 0.6 * sin(i * 0.03) + (0.39 if (i / 7) % 2 == 0 else -0.39)
			you.velocity = Vector3(0, 0, -v).rotated(Vector3.UP, way))
		gut.p("BENCH 5 %.1f m/s, %s: %d starts in 15 s, ends %.1f m off" % [v, row[1], starts, n.position.distance_to(you.position)])
		assert_lt(starts, int(row[2]), "%.1f m/s %s" % [v, row[1]])
		n.queue_free()
		await wait_physics_frames(2)


func test_shakes_at_every_pace() -> void:
	for v: float in [1.2, 2.5, 4.8, 8.0, 12.0]:
		var two: Array = await _two(Vector3(1.5, 0.02, 2.0))
		var n: CharacterBody3D = two[0]
		var you: CharacterBody3D = two[1]
		var rule: RefCounted = RuleBody.new()
		var w := {}
		var most := 0
		var wide := 0.0
		for i in 600:
			you.velocity = Vector3(0, 0, -v).rotated(Vector3.UP, 0.5 * sin(i * 0.012) + (0.39 if (i / 7) % 2 == 0 else -0.39))
			await get_tree().physics_frame
			rule.set("_t", i / 60.0)
			most = maxi(most, int(rule.call("_to_and_fro", w, "yaw", float(n.get("_yaw")), 0.006, true)))
			wide = maxf(wide, rad_to_deg(float(w.yaw[3])))
		gut.p("BENCH shakes at %.1f m/s: %d in 1.5 s, widest %.1f degrees" % [v, most, wide])
		assert_lt(most, 5, "at %.1f m/s" % v)
		n.queue_free()
		await wait_physics_frames(2)


## Mid-jump a scene has her (its set_physics_process(false)), stands her elsewhere or not, and lets her go.
func test_a_jump_ends_when_a_scene_takes_her() -> void:
	for moved: bool in [true, false]:
		var two: Array = await _two(Vector3(0, 0.02, 4.0))
		var n: CharacterBody3D = two[0]
		n.set_mode_stand(Vector3(0, 0, 4))
		n.call("_start_leap", Vector3(6, 0, 4))
		await wait_physics_frames(12)
		assert_gt(float(n.get("_leap_t")), 0.0)
		n.set_physics_process(false)
		if moved:
			n.position = Vector3(-5, 0.02, 4)
			n.set_mode_stand(n.position)
		await wait_physics_frames(20)
		n.set_physics_process(true)
		var from := n.position
		await wait_physics_frames(3)
		assert_lt(float(n.get("_leap_t")), 0.0, "over")
		assert_lt(Vector2(n.position.x - from.x, n.position.z - from.z).length(), 0.3, "moved" if moved else "where she was")
		n.queue_free()
		await wait_physics_frames(2)


## Put somewhere by somebody in the middle of it, with no scene about it.
func test_a_jump_ends_when_she_is_put_elsewhere() -> void:
	var two: Array = await _two(Vector3(0, 0.02, 4.0))
	var n: CharacterBody3D = two[0]
	n.set_mode_stand(Vector3(0, 0, 4))
	n.call("_start_leap", Vector3(6, 0, 4))
	await wait_physics_frames(12)
	n.position = Vector3(-5, 0.02, 4)
	n.set_mode_stand(n.position)
	await wait_physics_frames(10)
	assert_lt(n.position.x, -4.0)


## The pause menu is no scene: her jump goes on after it.
func test_a_pause_does_not_end_her_jump() -> void:
	var two: Array = await _two(Vector3(0, 0.02, 4.0))
	var n: CharacterBody3D = two[0]
	n.process_mode = Node.PROCESS_MODE_PAUSABLE
	n.set_mode_stand(Vector3(6, 0, 4))
	n.call("_start_leap", Vector3(6, 0, 4))
	await wait_physics_frames(12)
	get_tree().paused = true
	for i in 30:
		await get_tree().physics_frame
	get_tree().paused = false
	await wait_physics_frames(3)
	assert_gt(float(n.get("_leap_t")), 0.0)
	await wait_physics_frames(60)
	assert_almost_eq(n.position.x, 6.0, 0.8)
