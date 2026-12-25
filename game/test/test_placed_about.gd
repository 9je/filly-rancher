extends GutTest
## Who a film looks for (systems/placed.gd about()): everypony wherever a pony can be, and nothing that hangs in the
## valley's own scenery. And a picture nobody drew ahead is drawn when it is taken (systems/pictures.gd).
const Placed := preload("res://systems/placed.gd")
const Pictures := preload("res://systems/pictures.gd")


func _hang(on: Node, node: Node, called: String) -> Node:
	node.name = called
	on.add_child(node)
	return node


func test_finds_bodies_at_any_depth_but_not_in_the_scenery() -> void:
	var world: Node = add_child_autofree(Node3D.new())
	for i in 32:
		_hang(world, Node3D.new(), "Thing%d" % i)
	var spawner := _hang(world, Node3D.new(), "Spawner")
	var a := _hang(spawner, CharacterBody3D.new(), "A")
	var deep := _hang(_hang(_hang(world, Node3D.new(), "Story"), Node3D.new(), "Set"), CharacterBody3D.new(), "Deep")
	var b := _hang(world, CharacterBody3D.new(), "B")
	_hang(_hang(world, Node3D.new(), "Rnl"), CharacterBody3D.new(), "Never")
	var found := Placed.about(world.get_parent(), "CharacterBody3D").filter(func(n: Node) -> bool: return world.is_ancestor_of(n))
	assert_eq(found.size(), 3)
	for n: Node in [a, deep, b]:
		assert_has(found, n)


func test_finds_screens() -> void:
	var world: Node = add_child_autofree(Node3D.new())
	var hud := _hang(world, CanvasLayer.new(), "HUD")
	var inner := _hang(hud, CanvasLayer.new(), "CatchLayer")
	var found := Placed.about(world, "CanvasLayer")
	assert_has(found, hud)
	assert_has(found, inner)


func test_a_picture_not_drawn_ahead_is_drawn_when_taken() -> void:
	var drawn := [0]
	var draw := func() -> Array:
		drawn[0] += 1
		return [Image.create_empty(2, 2, false, Image.FORMAT_RGBA8)]
	Pictures.ahead({"test_placed": draw})
	var got := Pictures.take("test_placed", draw)
	assert_eq(got.size(), 1)
	assert_eq(drawn[0], 1)
