extends GutTest
## Playtest 2026-12-26: "first pony standing in way still"; "teacher pony was blocking blackboard with object to go to";
## "nurse red heart game didn't trigger or is it that spinny thing and you have to go farther".

const NpcScript := preload("res://actors/npc/npc.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const Ground := preload("res://world/open_ground.gd")


func _floor() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.TERRAIN
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	cs.shape = box
	cs.position.y = -0.5
	body.add_child(cs)
	add_child_autofree(body)


func _npc(at: Vector3, you: Node3D) -> Npc:
	var n: Npc = NpcScript.new()
	n.position = at
	add_child_autofree(n)
	n.watch = you
	n.set_mode_stand(at)
	return n


func test_she_steps_across_your_way_and_comes_back() -> void:
	_floor()
	var you := CharacterBody3D.new()
	you.position = Vector3(0, 0.1, 2.0)
	add_child_autofree(you)
	var n := _npc(Vector3(0.2, 0.1, 0), you)
	await wait_physics_frames(30)
	assert_lt(absf(n.global_position.x - 0.2), 0.1, "you stand there to talk: she stays")
	you.velocity = Vector3(0, 0, -5)
	await wait_physics_frames(40)
	assert_gt(absf(n.global_position.x), 0.9, "walked at, she is out of the line")
	assert_lt(absf(n.global_position.z), 0.7, "and not driven along it")
	you.velocity = Vector3.ZERO
	you.position = Vector3(0, 0.1, -8)
	await wait_physics_frames(60 * 4)
	assert_lt(n.global_position.distance_to(Vector3(0.2, n.global_position.y, 0)), 0.8, "back on her spot")


func test_she_leads_from_beside_the_line() -> void:
	_floor()
	var you := CharacterBody3D.new()
	add_child_autofree(you)
	var n := _npc(Vector3(1.5, 0.1, 1.5), you)
	n.set_mode_follow(you)
	n.lead_to = Vector3(0, 0, -40)
	assert_almost_eq(absf(n.lead_spot(Vector3.ZERO).x), NpcScript.LEAD_LANE, 0.01, "what she leads you to is in plain sight")


func test_no_game_is_laid_out_round_the_dizzitron() -> void:
	var was := RnlLayout.active
	RnlLayout.active = true
	for m in Ground.middles(Vector3(-24, 0, -86), 6.5):
		assert_gt(Vector2(m.x + 24.0, m.z + 98.5).length(), 18.0, str(m))
	for f in Ground.FIELDS:
		assert_false(Ground.kept(f.x, f.y, 5.0), "a field for games: %s" % f)
	RnlLayout.active = was
