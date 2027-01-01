extends GutTest
## "PONIES SHAKING BACK AND FORTH WHEN YOU STAND IN A SPECIFIC SPOT" (playtest; found again by systems/watch/rule_body.gd on 2026-12-31:
## Rainbow Dash and Lotus Blossom, at their games). A pony sent to a place somebody stands on: she comes up to them and stands, she does
## not start and stop on every other tick.

const Rule := preload("res://systems/watch/rule_body.gd")


class Stander:
	extends CharacterBody3D
	func is_sneaking() -> bool:
		return false


const Faster := preload("res://test/faster.gd")
var _clock := []


func before_all() -> void:
	_clock = Faster.start()


func after_all() -> void:
	Faster.stop(_clock)


func _floor() -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	body.collision_layer = 0xFFFF
	add_child_autofree(body)


func _you(at: Vector3) -> void:
	var b: CharacterBody3D = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
	add_child_autofree(b)
	b.global_position = at


## The most turns to and fro in a second and a half, as the rule counts them, while she is sent to `to` again and again (a game does).
func _shakes(p: Pony, to: Vector3, secs: float, again: bool) -> int:
	var r := Rule.new()
	var w := {}
	var most := 0
	p.dash_to(to, 3.0)
	for i in int(secs * 60.0):
		await get_tree().physics_frame
		if again and not p.is_dashing():
			p.dash_to(to, 3.0)
		r.set("_t", i / 60.0)
		var g := p.visuals.global_transform
		most = maxi(most, r.call("_to_and_fro", w, "x", g.origin.x, 0.004, false))
		most = maxi(most, r.call("_to_and_fro", w, "z", g.origin.z, 0.004, false))
		most = maxi(most, r.call("_to_and_fro", w, "yaw", atan2(g.basis.z.x, g.basis.z.z), 0.006, true))
	return most


func test_somebody_stands_on_her_spot() -> void:
	_floor()
	for case: Array in [[Vector3(5, 0, 0), false], [Vector3(5, 0, 0), true], [Vector3(5, 0, 0.35), true], [Vector3(5, 0, -0.7), true]]:
		var p: Pony = (load("res://actors/pony/pony.tscn") as PackedScene).instantiate()
		p.setup(load("res://data/ponies/lotusblossom.tres"))
		add_child(p)
		p.position = Vector3(0, 0.05, 0)
		_you(Vector3(5, 0.05, 0))
		await wait_physics_frames(10)
		var n := await _shakes(p, case[0], 8.0, case[1])
		assert_lt(n, Rule.SHAKES, "sent to %s, again %s: %d times to and fro" % [case[0], case[1], n])
		p.free()
		for c in get_children():
			if c is CharacterBody3D:
				c.free()


## Lyra in the line behind you, 2026-12-31: her place in it is where your body or another's will not let her stand.
func test_her_place_in_the_line_is_taken() -> void:
	_floor()
	var you: CharacterBody3D = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
	add_child_autofree(you)
	you.global_position = Vector3(5, 0.05, 0)
	var worst := {}
	for off: Vector3 in [Vector3(-0.4, 0, 0), Vector3(-0.9, 0, 0.3), Vector3(-1.3, 0, 0), Vector3(-1.7, 0, -0.4), Vector3(0.9, 0, 0.9)]:
		for other: bool in [false, true]:
			var p: Pony = (load("res://actors/pony/pony.tscn") as PackedScene).instantiate()
			p.setup(load("res://data/ponies/lyra.tres"))
			add_child(p)
			p.position = Vector3(0, 0.05, 0.4)
			var q: Pony = null
			if other:
				q = (load("res://actors/pony/pony.tscn") as PackedScene).instantiate()
				q.setup(load("res://data/ponies/bonbon.tres"))
				add_child(q)
				q.position = Vector3(5, 0.05, 0) + off * 1.5 + Vector3(0, 0, 0.5)
				q.scene_hold = true
			await wait_physics_frames(5)
			p.start_following(you)
			var r := Rule.new()
			var w := {}
			var most := 0
			for i in 420:
				# (You are not a post: you shift your weight.)
				p.follow_point(you.global_position + off + Vector3(0.05 * sin(i * 0.05), 0, 0), 0.0)
				await get_tree().physics_frame
				r.set("_t", i / 60.0)
				var g := p.visuals.global_transform
				most = maxi(most, r.call("_to_and_fro", w, "x", g.origin.x, 0.004, false))
				most = maxi(most, r.call("_to_and_fro", w, "z", g.origin.z, 0.004, false))
				most = maxi(most, r.call("_to_and_fro", w, "yaw", atan2(g.basis.z.x, g.basis.z.z), 0.006, true))
			worst["%s %s" % [off, other]] = most
			p.free()
			if q != null:
				q.free()
	gut.p("LINE %s" % [worst])
	for k: String in worst:
		assert_lt(int(worst[k]), Rule.SHAKES, "her place %s from you: %d times to and fro" % [k, worst[k]])


## Nurse Redheart, 2026-12-31 (days 2 and 9): her game turned her to the patient every frame, and she turned herself to you every tick.
func test_turned_by_her_game_she_does_not_turn_back() -> void:
	_floor()
	var you: CharacterBody3D = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
	you.add_to_group(&"player")
	add_child_autofree(you)
	you.global_position = Vector3(4, 0.05, 0)
	var p: Pony = (load("res://actors/pony/pony.tscn") as PackedScene).instantiate()
	p.setup(load("res://data/ponies/redheart.tres"))
	add_child_autofree(p)
	p.position = Vector3(0, 0.05, 0)
	p.scene_hold = true
	# (Won over from the start: else she bolts from you, and this is of one who stands.)
	p.trust_engaged = true
	await wait_physics_frames(5)
	p.set(&"_player", you)
	var r := Rule.new()
	var w := {}
	var most := 0
	for i in 180:
		p.face(Vector3(-1, 0, 2))
		r.set("_t", i / 60.0)
		most = maxi(most, r.call("_to_and_fro", w, "yaw", p.visuals.rotation.y, 0.006, true))
		await get_tree().physics_frame
		r.set("_t", (i + 0.5) / 60.0)
		most = maxi(most, r.call("_to_and_fro", w, "yaw", p.visuals.rotation.y, 0.006, true))
	gut.p("REDHEART %d" % most)
	assert_eq(p.state, Pony.State.IDLE, "she stands")
	assert_lt(most, Rule.SHAKES, "to and fro %d times" % most)
	await wait_physics_frames(150)
	var to_you := absf(angle_difference(p.visuals.rotation.y, atan2(-4.0, 0.0)))
	assert_lt(to_you, 0.2, "left to herself again she keeps an eye on you")


## Sent on again each time she stops, with another on her spot. (Never seen to fail: it was a wrong guess at why Mane Allgood and
## Applejack shook in their games on day 5, 2026-12-31, which is still open. Kept as a guard.)
func test_sent_again_and_again_to_a_place_that_is_taken() -> void:
	_floor()
	var worst := {}
	for far: float in [0.7, 1.0, 1.5]:
		for side: float in [0.0, 0.5]:
			var you: CharacterBody3D = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
			add_child(you)
			you.global_position = Vector3(3, 0.05, 0)
			var p: Pony = (load("res://actors/pony/pony.tscn") as PackedScene).instantiate()
			p.setup(load("res://data/ponies/mane_allgood.tres"))
			add_child(p)
			p.position = Vector3(0, 0.05, 0)
			p.scene_hold = true
			p.trust_engaged = true
			await wait_physics_frames(5)
			p.set(&"_player", you)
			var spot := Vector3(3.0 - far * 0.5, 0, side + far * 0.5)
			var r := Rule.new()
			var w := {}
			var most := 0
			for i in 300:
				if not p.is_dashing() and (spot - p.global_position).slide(Vector3.UP).length() > 0.6:
					p.dash_to(spot, 2.8)
				await get_tree().physics_frame
				r.set("_t", i / 60.0)
				var g := p.visuals.global_transform
				most = maxi(most, r.call("_to_and_fro", w, "x", g.origin.x, 0.004, false))
				most = maxi(most, r.call("_to_and_fro", w, "z", g.origin.z, 0.004, false))
				most = maxi(most, r.call("_to_and_fro", w, "yaw", atan2(g.basis.z.x, g.basis.z.z), 0.006, true))
			worst["%s %s" % [far, side]] = most
			p.free()
			you.free()
	gut.p("AGAIN %s" % [worst])
	for k: String in worst:
		assert_lt(int(worst[k]), Rule.SHAKES, "%s: %d times to and fro" % [k, worst[k]])


## Applejack, 2026-12-31 (days 5 and 9, her_shakes.gd): her game turns her to the tree with each apple she kicks, 27 ticks apart, and in
## between she turned herself back to you. Turned to you, she goes on following you with her eyes.
func test_turned_by_her_game_now_and_then_she_stays_turned() -> void:
	_floor()
	var you: CharacterBody3D = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
	add_child_autofree(you)
	you.global_position = Vector3(4, 0.05, 0)
	var p: Pony = (load("res://actors/pony/pony.tscn") as PackedScene).instantiate()
	p.setup(load("res://data/ponies/applejack.tres"))
	add_child_autofree(p)
	p.position = Vector3(0, 0.05, 0)
	p.scene_hold = true
	p.trust_engaged = true
	await wait_physics_frames(5)
	p.set(&"_player", you)
	var tree := Vector3(2, 0, 2)
	var off := 0.0
	for i in 190:
		if i % 27 == 0:
			p.face(tree)
		await get_tree().physics_frame
		off = maxf(off, absf(angle_difference(p.visuals.rotation.y, atan2(-tree.x, -tree.z))))
	gut.p("KICKS %.2f rad off the tree at the most" % off)
	assert_lt(off, 0.05, "she stays turned to the tree")
	p.face(you.global_position - p.global_position)
	for i in 60:
		you.global_position = Vector3(4, 0.05, i * 0.05)
		await get_tree().physics_frame
	var way := you.global_position - p.global_position
	assert_lt(absf(angle_difference(p.visuals.rotation.y, atan2(-way.x, -way.z))), 0.25, "turned to you, she goes on looking at you")
