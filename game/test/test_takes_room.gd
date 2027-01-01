extends GutTest
## A TOWNSPONY SAT DOWN AS A PIECE OF THE SET TAKES ROOM (2026-12-31: a wild Cheerilee walked through one of the house at Trixie's
## cabinet, (-59,-28)). Such a body has no collider, or one half her length, and nopony knew of it (actors/pony/takes_room.gd).

const TakesRoom := preload("res://actors/pony/takes_room.gd")


func _sitter(at: Vector3) -> Node3D:
	var s := Node3D.new()
	s.add_child(PonyVisuals.build(load("res://data/ponies/bonbon.tres")))
	add_child_autofree(s)
	s.global_position = at
	return s


func _nearest(room: bool) -> float:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(60, 1, 60)
	shape.position.y = -0.5
	body.add_child(shape)
	body.collision_layer = 0xFFFF
	add_child_autofree(body)
	var s := _sitter(Vector3(4, 0, 0.1))
	if room:
		TakesRoom.on(s)
	var p: Pony = (load("res://actors/pony/pony.tscn") as PackedScene).instantiate()
	p.setup(load("res://data/ponies/cheerilee.tres"))
	add_child(p)
	p.position = Vector3(0, 0.05, 0)
	await wait_physics_frames(5)
	p.dash_to(Vector3(8, 0, 0), 2.6)
	var near := INF
	for i in 420:
		await get_tree().physics_frame
		near = minf(near, Vector2(p.position.x - 4.0, p.position.z - 0.1).length())
	assert_lt(Vector2(p.position.x - 8.0, p.position.z).length(), 1.2, "she gets to where she was going")
	assert_eq(s.position, Vector3(4, 0, 0.1), "and the one who sits is not shoved")
	p.free()
	s.free()
	body.free()
	return near


func test_walked_round_and_not_through() -> void:
	var through := await _nearest(false)
	var round_her := await _nearest(true)
	gut.p("SEAT nearest %.2f m without, %.2f m with" % [through, round_her])
	assert_lt(through, 0.3, "(without it she walks through)")
	assert_gt(round_her, 0.65)
