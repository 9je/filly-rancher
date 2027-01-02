extends GutTest
## Tumble stood on ponies' backs for up to six seconds at a time (the soak's "tumble: floats", 2027-01-01): whoever comes down on
## somepony slides off her (systems/steps.gd off_a_back()).
const NpcScript := preload("res://actors/npc/npc.gd")
const LayersScript := preload("res://world/collision_layers.gd")


func _ground() -> void:
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.TERRAIN
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	cs.shape = box
	b.add_child(cs)
	add_child_autofree(b)
	b.position = Vector3(300, -0.5, 300)


func _somepony(at: Vector3) -> CharacterBody3D:
	var b := CharacterBody3D.new()
	b.collision_layer = LayersScript.PONY
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.4
	cs.shape = cap
	cs.position.y = 0.7
	b.add_child(cs)
	add_child_autofree(b)
	b.position = at
	return b


func _down_from(x: float, still: bool) -> int:
	_ground()
	_somepony(Vector3(300, 0, 300))
	var n: CharacterBody3D = NpcScript.new()
	add_child_autofree(n)
	n.set("home", Vector3(300, 0, 300))
	n.set("hold_still", still)
	n.global_position = Vector3(300.0 + x, 1.6, 300)
	n.velocity = Vector3.ZERO
	var s := 0
	while s < 200 and (n.global_position.y > 0.1 or s < 20):
		await get_tree().physics_frame
		s += 1
	gut.p("down after %d ticks, at %s" % [s, n.global_position])
	return s


func test_who_lands_on_a_back_is_on_the_ground_soon() -> void:
	assert_lt(await _down_from(0.02, false), 75, "a little to one side")
	assert_lt(await _down_from(0.0, false), 75, "right in the middle")


func test_in_a_talk_too() -> void:
	assert_lt(await _down_from(0.02, true), 75, "a little to one side")
	assert_lt(await _down_from(0.0, true), 75, "right in the middle")
