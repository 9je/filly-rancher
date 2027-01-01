extends GutTest
## SHE GOES STEADILY (the night's soak, 2027-01-01: "tumble: shakes" in 29 runs of 29, up to 14 degrees to and fro in one frame; "floats"
## in 21: every one a jump of hers drawn as a standing pony, half of them in the middle of your talk with somepony else).

const NpcScript := preload("res://actors/npc/npc.gd")
const PeopleScript := preload("res://world/people.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const RuleBody := preload("res://systems/watch/rule_body.gd")


class Runner:
	extends CharacterBody3D
	func _physics_process(delta: float) -> void:
		position += velocity * delta


func _box(size: Vector3, at: Vector3, layer: int) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	b.add_child(cs)
	add_child_autofree(b)
	b.position = at


func _two(her: Vector3) -> Array:
	_box(Vector3(120, 1, 160), Vector3(0, -0.5, 0), LayersScript.TERRAIN)
	var you := Runner.new()
	add_child_autofree(you)
	var n: CharacterBody3D = NpcScript.new()
	n.position = her
	add_child_autofree(n)
	n.watch = you
	n.set_mode_follow(you)
	await wait_physics_frames(5)
	return [n, you]


## You steer by eight keys with the lens coming round after: your way goes to and fro by 45 degrees several times a second.
## As the watch counts it (rule_body.gd _shaking).
func test_your_steering_does_not_shake_her() -> void:
	for speed: float in [4.8, 8.0]:
		var two: Array = await _two(Vector3(1.5, 0.02, 3.0))
		var n: CharacterBody3D = two[0]
		var you: CharacterBody3D = two[1]
		you.position = Vector3(0, 0.02, 60)
		n.position = Vector3(1.5, 0.02, 63)
		var rule: RefCounted = RuleBody.new()
		var w := {}
		var most := 0
		var wide := 0.0
		for i in 600:
			var way := 0.5 * sin(i * 0.012) + (0.39 if (i / 7) % 2 == 0 else -0.39)
			you.velocity = Vector3(0, 0, -speed).rotated(Vector3.UP, way) * (0.5 if i % 40 > 34 else 1.0)
			await get_tree().physics_frame
			rule.set("_t", float(rule.get("_t")) + 1.0 / 60.0)
			most = maxi(most, int(rule.call("_to_and_fro", w, "yaw", float(n.get("_yaw")), 0.006, true)))
			if w.yaw[2].size() > 0:
				wide = maxf(wide, rad_to_deg(float(w.yaw[3])))
		gut.p("at %.1f m/s: %d times in 1.5 s, widest step %.1f degrees, ends %.1f m off" % [speed, most, wide, n.position.distance_to(you.position)])
		assert_lt(most, 5, "at %.1f m/s" % speed)
		assert_lt(n.position.distance_to(you.position), 6.0, "and keeps up")
		n.queue_free()
		you.queue_free()
		await wait_physics_frames(2)


## Held still for your talk and wanting to be nearer, she took it for a fence and jumped, again and again.
func test_she_does_not_jump_about_in_your_talk() -> void:
	var two: Array = await _two(Vector3(0, 0.02, 9.0))
	var n: CharacterBody3D = two[0]
	n.hold_still = true
	var high := 0.0
	for i in 240:
		await get_tree().physics_frame
		high = maxf(high, n.position.y)
	assert_lt(high, 0.3)
	n.hold_still = false
	await wait_physics_frames(240)
	assert_lt(n.position.distance_to((two[1] as Node3D).position), 5.0, "and comes when it is over")


## Never between the lens and you for the length of a talk.
func test_she_steps_out_of_the_talks_picture() -> void:
	var two: Array = await _two(Vector3(0.1, 0.02, 2.2))
	var n: CharacterBody3D = two[0]
	var cam := Camera3D.new()
	add_child_autofree(cam)
	cam.position = Vector3(0, 2, 6)
	cam.make_current()
	n.hold_still = true
	await wait_physics_frames(120)
	assert_gt(absf(n.position.x), 0.7)
	var at := n.position
	await wait_physics_frames(60)
	assert_lt(n.position.distance_to(at), 0.05, "and then she stands")


## You come to rest with her head in yours (out of the Palace, up from your bed): she gives you room.
func test_beside_you_at_rest_she_has_her_own_room() -> void:
	var two: Array = await _two(Vector3(0.4, 0.02, 0.8))
	await wait_physics_frames(90)
	assert_gt((two[0] as Node3D).position.length(), 1.15)
	assert_lt((two[0] as Node3D).position.length(), 2.0, "no further than that: you may want to talk to her")


func _tumble(at: Vector3) -> Array:
	_box(Vector3(80, 1, 80), Vector3(0, -0.5, 0), LayersScript.TERRAIN)
	var world := Node3D.new()
	add_child_autofree(world)
	var you := Runner.new()
	world.add_child(you)
	var people: People = PeopleScript.new()
	people.player = you
	people.context_provider = func() -> Dictionary:
		return {"chapter": 0, "path": "", "flags": {"invited": true, "tumble_joined": true}, "counts": {}, "name": "Juniper", "tumble": "Tumble"}
	people.presence = func(id: StringName) -> bool: return id == &"tumble"
	world.add_child(people)
	people.populate()
	var t: Npc = people.npc(&"tumble")
	t.set_mode_follow(you)
	t.global_position = at
	await wait_physics_frames(3)
	return [t, you]


## In the air she is seen to jump, and she comes down on the ground, though you were up in the air where she makes for.
func test_a_jump_is_drawn_as_one() -> void:
	var two: Array = await _tumble(Vector3(0, 0.02, 9))
	var t: Npc = two[0]
	var anim: AnimationPlayer = t.get_animation_player()
	assert_true(anim.has_animation(&"jump"))
	_box(Vector3(30, 1.2, 0.3), Vector3(0, 0.6, 5), LayersScript.PROPS)
	var clips := {}
	var air := 0
	for i in 400:
		await get_tree().physics_frame
		if float(t.get("_leap_t")) >= 0.0:
			air += 1
			clips[String(anim.current_animation if anim.current_animation != "" else anim.assigned_animation)] = true
	gut.p("%d frames in the air as %s" % [air, clips.keys()])
	assert_gt(air, 10)
	assert_eq(clips.keys(), ["jump"])


func test_she_lands_on_the_ground() -> void:
	var two: Array = await _two(Vector3(0, 0.02, 9.0))
	var n: CharacterBody3D = two[0]
	n.call("_start_leap", Vector3(3, 1.7, 9))
	for i in 120:
		await get_tree().physics_frame
		if float(n.get("_leap_t")) < 0.0:
			break
	assert_lt(n.position.y, 0.2)


## Both put out of a new pen's wall at one place.
func test_put_out_of_a_wall_she_is_not_put_into_you() -> void:
	var two: Array = await _two(Vector3(0.1, 0.02, 0.0))
	_box(Vector3(1, 3, 12), Vector3(1.6, 1.5, 0), LayersScript.PROPS)
	await wait_physics_frames(1)
	var n: CharacterBody3D = two[0]
	n.position = Vector3(0.1, 0.02, 0.0)
	n.call("_not_into_you")
	assert_almost_eq(Vector2(n.position.x, n.position.z).length(), 2.0, 0.1)
	assert_lt(n.position.x, 1.0, "on this side of the wall")


## She stands by you and you look about: the lens goes round past her, to and fro.
func test_the_lens_going_by_does_not_spin_her() -> void:
	var two: Array = await _two(Vector3(0, 0.02, 3.0))
	var n: CharacterBody3D = two[0]
	var cam := Camera3D.new()
	add_child_autofree(cam)
	cam.make_current()
	await wait_physics_frames(60)
	var rule: RefCounted = RuleBody.new()
	var w := {}
	var most := 0
	var wide := 0.0
	for i in 400:
		cam.position = Vector3(0, 2, 6).rotated(Vector3.UP, 0.25 * sin(i * 0.35))
		await get_tree().physics_frame
		rule.set("_t", float(rule.get("_t")) + 1.0 / 60.0)
		most = maxi(most, int(rule.call("_to_and_fro", w, "yaw", float(n.get("_yaw")), 0.006, true)))
		wide = maxf(wide, rad_to_deg(float(w.yaw[3])))
	gut.p("the lens: %d times, widest %.1f degrees" % [most, wide])
	assert_lt(most, 4)


## You push at a wall: as fast as ever by your legs, and not a step on.
class Pusher:
	extends CharacterBody3D


func test_in_her_place_beside_you_she_is_still() -> void:
	_box(Vector3(120, 1, 160), Vector3(0, -0.5, 0), LayersScript.TERRAIN)
	var you := Pusher.new()
	add_child_autofree(you)
	you.velocity = Vector3(0, 0, -5.2)
	var n: CharacterBody3D = NpcScript.new()
	n.position = Vector3(1.0, 0.02, 9.0)
	add_child_autofree(n)
	n.watch = you
	n.set_mode_follow(you)
	var rule: RefCounted = RuleBody.new()
	var w := {}
	var most := 0
	for i in 600:
		you.velocity = Vector3(0, 0, -5.2).rotated(Vector3.UP, 0.1 * sin(i * 0.15))
		await get_tree().physics_frame
		rule.set("_t", float(rule.get("_t")) + 1.0 / 60.0)
		if i > 240:
			most = maxi(most, int(rule.call("_to_and_fro", w, "yaw", float(n.get("_yaw")), 0.006, true)))
	gut.p("in her place: %d times" % most)
	assert_lt(most, 4)


## She stands at the rim of a game, and you run up to her and back and about: what pushes her out of your way comes and goes.
func test_stood_somewhere_your_passing_does_not_shake_her() -> void:
	var two: Array = await _two(Vector3(0, 0.02, 0))
	var n: CharacterBody3D = two[0]
	var you: CharacterBody3D = two[1]
	you.position = Vector3(0.3, 0.02, 3.5)
	n.set_mode_stand(Vector3.ZERO)
	var rule: RefCounted = RuleBody.new()
	var w := {}
	var most := 0
	for i in 480:
		var at := Vector3(0.3, 0, 2.3 + 1.0 * cos(i * 0.06))
		you.position = Vector3(at.x, 0.02, at.z)
		you.velocity = Vector3(0, 0, -4.8 if sin(i * 0.06) > 0.0 else 4.8).rotated(Vector3.UP, 0.4 if (i / 2) % 2 == 0 else -0.4)
		await get_tree().physics_frame
		rule.set("_t", float(rule.get("_t")) + 1.0 / 60.0)
		most = maxi(most, int(rule.call("_to_and_fro", w, "yaw", float(n.get("_yaw")), 0.006, true)))
	gut.p("stood: %d times" % most)
	assert_lt(most, 5)
