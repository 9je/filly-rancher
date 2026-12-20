extends GutTest
## Tumble, back from Day 1 (owner playtest 2026-12-20: she was "annoying and in the way", but the
## Day 6 Lottery landed). She never body-blocks the player, follows a little wider, waits
## outside under a roof, and is put away while a cutscene plays unless the scene casts her.

const NpcScript := preload("res://actors/npc/npc.gd")
const PeopleScript := preload("res://world/people.gd")


func test_she_is_parked_for_a_scene_unless_cast_in_it() -> void:
	assert_true(PeopleScript.parks_for_scene(true, false))
	assert_false(PeopleScript.parks_for_scene(true, true), "the Mayor's welcome casts her")
	assert_false(PeopleScript.parks_for_scene(false, false))


func test_she_never_blocks_the_player() -> void:
	var world := Node3D.new()
	add_child_autofree(world)
	var player := CharacterBody3D.new()
	world.add_child(player)
	var people: People = PeopleScript.new()
	people.player = player
	world.add_child(people)
	var t: Npc = NpcScript.new()
	world.add_child(t)
	people.call("_out_of_the_way", t)
	assert_true(t.get_collision_exceptions().has(player), "she passes through the player")
	assert_true(player.get_collision_exceptions().has(t), "and the player through her")
	assert_true(t.waits_outdoors)
	assert_gt(t.follow_distance, 2.6, "a little wider than a heel")


func test_she_waits_while_the_player_is_under_a_roof() -> void:
	var world := Node3D.new()
	add_child_autofree(world)
	var player := CharacterBody3D.new()
	world.add_child(player)
	var t: Npc = NpcScript.new()
	world.add_child(t)
	t.global_position = Vector3(6, 0, 0)
	t.waits_outdoors = true
	t.set_mode_follow(player)
	await get_tree().physics_frame
	assert_false(t.call("_waiting_outside", 1.0), "open sky: she follows")
	var roof := StaticBody3D.new()
	roof.collision_layer = 1 << 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8, 0.3, 8)
	cs.shape = box
	roof.add_child(cs)
	world.add_child(roof)
	roof.global_position = Vector3(0, 3.5, 0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(t.call("_waiting_outside", 1.0), "a roof over the player: she waits outside")
