extends GutTest
## TUMBLE KEEPS UP AND HOLDS STILL (playtest 2026-12-21 N17: talking to her was impossible,
## "they dodge and move so much"; N38: "a teleporting mess" as you bhop). Beside you she stays
## put however you turn or step up to her; behind you she gallops your own path at your speed,
## jumps a fence in her way, and never jumps across the screen. A companion is never offered
## on E while a wild pony is in the aim.

const NpcScript := preload("res://actors/npc/npc.gd")
const PeopleScript := preload("res://world/people.gd")
const FollowScript := preload("res://actors/npc/companion_follow.gd")


func _box(size: Vector3, at: Vector3, layer: int) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	var c := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	c.shape = sh
	b.add_child(c)
	add_child_autofree(b)
	b.global_position = at


## A Tumble following `player` on a wide floor.
func _tumble(player: CharacterBody3D) -> CharacterBody3D:
	_box(Vector3(200, 1, 200), Vector3(0, -0.5, 0), 1)
	add_child_autofree(player)
	var people: People = PeopleScript.new()
	people.player = player
	people.presence = func(id: StringName) -> bool: return id == &"tumble"
	add_child_autofree(people)
	people.populate()
	await wait_physics_frames(2)
	var t: CharacterBody3D = people.npc(&"tumble")
	t.global_position = player.global_position + Vector3(2.0, 0.05, 0.6)
	t.call("set_mode_follow", player)
	return t


func test_you_can_walk_up_to_her_and_she_stays() -> void:
	var player := CharacterBody3D.new()
	var t := await _tumble(player)
	await wait_physics_frames(20)
	var was := t.global_position
	# Step up to her from 2 m to talking distance, and stand there.
	for i in 60:
		player.global_position = player.global_position.move_toward(was + Vector3(-1.1, 0, 0), 0.03)
		await wait_physics_frames(1)
	await wait_physics_frames(30)
	assert_lt(t.global_position.distance_to(was), 0.25, "she holds still to be talked to")


func test_she_keeps_up_with_a_hop_and_never_teleports() -> void:
	var player := CharacterBody3D.new()
	var t := await _tumble(player)
	# A fence right across the way, too high to walk over.
	_box(Vector3(60, 1.1, 0.2), Vector3(0, 0.55, -12.0), 2)
	await wait_physics_frames(10)
	var last := t.global_position
	var biggest := 0.0
	var worst_gap := 0.0
	for i in 420:
		# 10 m/s for four seconds, then he stops.
		if i < 240:
			player.velocity = Vector3(0, 0, -10)
			player.global_position += player.velocity / 60.0
		else:
			player.velocity = Vector3.ZERO
		await wait_physics_frames(1)
		biggest = maxf(biggest, t.global_position.distance_to(last))
		last = t.global_position
		worst_gap = maxf(worst_gap, t.global_position.distance_to(player.global_position))
	assert_lt(biggest, 0.6, "no step of hers is a teleport")
	assert_lt(worst_gap, 22.0, "she keeps up with a 10 m/s hop, fence and all")
	assert_lt(t.global_position.distance_to(player.global_position), 5.0, "and is beside him when he stops")


func test_only_blocking_the_lens_moves_her_when_settled() -> void:
	var at := Vector3.ZERO
	var lens := Vector3(0, 2, 4.5)
	assert_true(FollowScript.blocks(Vector3(0.2, 0, 2.0), lens, at))
	assert_false(FollowScript.blocks(Vector3(2.0, 0, 0.6), lens, at))
	assert_false(FollowScript.blocks(Vector3(0, 0, -2.0), lens, at), "in front of you is fine: you may be looking at her")


func test_at_catch_time_e_is_not_hers() -> void:
	var player := Node3D.new()
	add_child_autofree(player)
	var people: People = PeopleScript.new()
	people.player = player
	people.context_provider = func() -> Dictionary:
		return {"chapter": 0, "path": "", "flags": {}, "counts": {}, "name": "Juniper", "tumble": "Tumble"}
	people.presence = func(id: StringName) -> bool: return id == &"tumble"
	add_child_autofree(people)
	people.populate()
	await wait_physics_frames(2)
	var tumble := people.npc(&"tumble")
	tumble.global_position = player.global_position + Vector3(1.0, 0, -1.0)
	var at := player.global_position
	# OVERHAUL M3 (owner 2026-12-13: "we kept accidentally talking to them"): a following
	# companion takes E only with news AND looked at; with no camera she is not looked at.
	assert_eq(people.candidates(at).size(), 0, "at her heels and not looked at, E is not hers")
	var wild := Node3D.new()
	add_child_autofree(wild)
	wild.global_position = player.global_position + Vector3(0, 0, -6.0)
	people.wild_provider = func() -> Array: return [wild]
	assert_eq(people.candidates(at).size(), 0, "a wild pony in the aim: no prompt for her, news or none")


## N17 ("not happening accidentally but legit impossible"): with no news she takes E from someone
## who stands still and looks straight at her, and from nobody walking by or looking elsewhere.
func test_she_is_talked_to_on_purpose_only() -> void:
	var player := Node3D.new()
	add_child_autofree(player)
	var people: People = PeopleScript.new()
	people.player = player
	var flags := {}
	people.context_provider = func() -> Dictionary:
		return {"chapter": 0, "path": "", "flags": flags, "counts": {}, "name": "Juniper", "tumble": "Tumble"}
	people.presence = func(id: StringName) -> bool: return id == &"tumble"
	add_child_autofree(people)
	people.set_process(false)
	people.populate()
	var tumble := people.npc(&"tumble")
	tumble.set_physics_process(false)
	tumble.global_position = Vector3(0, 0, -1.8)
	var cam := Camera3D.new()
	add_child_autofree(cam)
	cam.make_current()
	cam.look_at_from_position(Vector3(0, 1.6, 4.0), Vector3(0, 1.0, -1.8))
	# Hear whatever she has to say first, so that nothing is news.
	for i in 30:
		if not people.has_news(&"tumble"):
			break
		people.library.mark_heard(people.library.pick(&"tumble", people.context_provider.call()).id)
	assert_false(people.has_news(&"tumble"), "nothing new to say")
	for i in 60:
		player.global_position.x = 0.1 * (i % 2)
		people._track_still(1.0 / 60.0)
	assert_eq(people.candidates(player.global_position).size(), 0, "on the move: never by accident")
	for i in 60:
		people._track_still(1.0 / 60.0)
	assert_eq(people.candidates(player.global_position).size(), 1, "stood still, looking at her: she takes E")
	cam.look_at_from_position(Vector3(0, 1.6, 4.0), Vector3(4.0, 1.0, -1.8))
	assert_eq(people.candidates(player.global_position).size(), 0, "looking past her: E is not hers")


## A hopping player touches down every six metres; the way he went between is his path too, or she
## cuts the corner through the house he hopped round (tumble_chase.gd, 2026-12-22).
func test_a_hop_leaves_a_whole_path() -> void:
	var f := FollowScript.new()
	f.land(Vector3.ZERO)
	for i in 10:
		f.mark_air(Vector3(0.7 * (i + 1), 1.2, 0))
	f.land(Vector3(7.7, 1.0, 0))
	assert_gt(f.trail.size(), 9, "the air is part of the path")
	for i in range(1, f.trail.size()):
		assert_lt(FollowScript.flat(f.trail[i] - f.trail[i - 1]).length(), 1.5)
		assert_between(f.trail[i].y, 0.0, 1.0, "laid on the ground, not in the air")


func test_a_blocked_landing_tries_the_next() -> void:
	var f := FollowScript.new()
	for i in 12:
		f.land(Vector3(i * 0.8, 0, 0))
	var past_wall := func(p: Vector3) -> bool: return p.x > 5.0
	assert_gt(f.leap_to(Vector3.ZERO, Vector3(20, 0, 0), past_wall).x, 5.0)
	assert_eq(f.leap_to(Vector3.ZERO, Vector3(20, 0, 0), func(_p: Vector3) -> bool: return false), Vector3.INF)
