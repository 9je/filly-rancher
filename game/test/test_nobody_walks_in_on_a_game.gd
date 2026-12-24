extends GutTest
## Marigold stood in the middle of Maud's game with "E Talk to Marigold" up (2026-12-24). While you are at a
## pony's game the townsfolk leave its ground and offer no talk; after it they go back (world/people.gd).

class Games extends RefCounted:
	var on: Array[Node3D] = []
	func live_others(_p: Node3D) -> Array[Node3D]:
		return on

class HuntStub extends Node:
	var encounters := Games.new()

class Town extends Node3D:
	var hunt: Node


func test_marigold_makes_way_and_comes_back() -> void:
	var town := Town.new()
	town.hunt = HuntStub.new()
	town.add_child(town.hunt)
	add_child_autofree(town)
	var player := Node3D.new()
	town.add_child(player)
	var floor_ := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	floor_.add_child(shape)
	town.add_child(floor_)
	var people: Node3D = (load("res://world/people.gd") as GDScript).new()
	people.set("player", player)
	people.set("context_provider", func() -> Dictionary:
		return {"chapter": 0, "path": "", "flags": {}, "counts": {}, "name": "Juniper", "tumble": "Tumble"})
	people.set("presence", func(id: StringName) -> bool: return id == &"marigold")
	town.add_child(people)
	people.call("populate")
	await wait_physics_frames(5)
	var her: Node3D = people.call("npc", &"marigold")
	var home := her.global_position
	player.global_position = home + Vector3(1.5, 0, 0)
	await wait_physics_frames(3)
	assert_eq((people.call("candidates", player.global_position) as Array).size(), 1, "she talks when there is no game")
	var maud := Node3D.new()
	town.add_child(maud)
	maud.global_position = home + Vector3(3.0, 0, 0)
	town.hunt.encounters.on = [maud] as Array[Node3D]
	await wait_physics_frames(3)
	assert_eq((people.call("candidates", player.global_position) as Array).size(), 0, "no talk in a game")
	await wait_seconds(5.0)
	assert_gt(her.global_position.distance_to(maud.global_position), 6.0, "she is off its ground")
	town.hunt.encounters.on = [] as Array[Node3D]
	await wait_seconds(6.0)
	assert_lt(Vector2(her.global_position.x - home.x, her.global_position.z - home.z).length(), 1.6, "and back where she stood")
	assert_eq((people.call("candidates", her.global_position) as Array).size(), 1, "and talks again")
