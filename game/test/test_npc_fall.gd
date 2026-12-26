extends GutTest
## A townspony who fell through the valley is set back; one who is with you 160 m down has not fallen (npc.gd).

const NpcScript := preload("res://actors/npc/npc.gd")


func _npc(home: Vector3, at: Vector3) -> CharacterBody3D:
	var n: CharacterBody3D = NpcScript.new()
	n.set_process(false)
	n.set_physics_process(false)
	add_child_autofree(n)
	n.set_process(false)
	n.set_physics_process(false)
	n.set("home", home)
	n.global_position = at
	return n


func test_one_who_fell_is_set_back() -> void:
	var n := _npc(Vector3(5, 2, 5), Vector3(5, -60, 5))
	n.call("_fall_rescue")
	assert_almost_eq(n.global_position.y, 2.3, 0.01)
	assert_engine_error("NPC_FALL_RESCUE")


func test_beside_you_in_the_factory_she_stays() -> void:
	var you: Node3D = add_child_autofree(Node3D.new())
	you.global_position = Vector3(0, -157, 0)
	var n := _npc(Vector3(5, 2, 5), Vector3(2, -157, 0))
	n.set("mode", NpcScript.Mode.FOLLOW)
	n.set("follow_target", you)
	n.call("_fall_rescue")
	assert_almost_eq(n.global_position.y, -157.0, 0.01, "not on its roof")
	n.global_position.y = -200.0
	n.call("_fall_rescue")
	assert_almost_eq(n.global_position.y, -156.7, 0.01, "she can fall there too, and comes to you")
	assert_engine_error("NPC_FALL_RESCUE")
