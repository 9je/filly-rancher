extends GutTest
## OVERHAUL M2 (fresh-eyes review #2): a townspony is pushed out of the player, never inside.

const NpcScript := preload("res://actors/npc/npc.gd")


func test_pushed_out_of_the_player() -> void:
	var player := Node3D.new()
	add_child_autofree(player)
	var n: Npc = NpcScript.new()
	n.character_id = &"marigold"
	add_child_autofree(n)
	n.watch = player
	n.global_position = Vector3(0.3, 0, 0)
	var push: Vector3 = n.call("_player_keep_out")
	assert_gt(push.x, 0.0, "pushed away from the player")
	n.global_position = Vector3(2.0, 0, 0)
	assert_eq(n.call("_player_keep_out"), Vector3.ZERO, "no push at a talking distance")
