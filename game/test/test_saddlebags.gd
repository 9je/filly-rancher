extends GutTest
## What the game counts is on her back: her saddlebags, and the shop's bigger pair.
const Accessories := preload("res://systems/accessories.gd")


func _bags(p: Node) -> Node3D:
	return Accessories._skeleton(p.get_node("Visuals").get_child(0)).get_node_or_null(NodePath(Accessories.BAGS)) as Node3D


func _wide(n: Node3D) -> float:
	return (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_aabb().size.x


func test_she_wears_them_and_the_bigger_ones_are_bigger() -> void:
	var p: CharacterBody3D = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
	add_child_autofree(p)
	p.call("apply_look", PlayerLook.new())
	assert_null(_bags(p), "none until the ranch says so: the creator shows her without")
	p.call("wear_bags", 1)
	var small := _wide(_bags(p))
	p.call("wear_bags", 2)
	assert_gt(_wide(_bags(p)), small * 1.15)
	p.call("apply_look", PlayerLook.new())
	assert_not_null(_bags(p), "a new look keeps them")


func test_a_copy_of_her_has_them_too() -> void:
	var l := PonyLook.new()
	l.bags = 2
	assert_eq(l.copy().bags, 2)
	assert_false(PonyLook.new().to_dict().has("bags"), "nopony else carries the word")
