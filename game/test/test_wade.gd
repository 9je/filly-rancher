extends GutTest
## THE VALLEY'S WATER IS WADED, NOT WALKED ON (world/wade.gd). On the booted ranch: nobody
## stands on the water's surface, nobody spawns in it, and from the middle of the canal and the
## Lake a walker is knee deep and gets out over any bank.

const RanchScene := preload("res://world/ranch.tscn")
## The Lake, the canal by the town, the canal south of the square, the narrow arm.
const SPOTS := [Vector2(66, -26), Vector2(30, -3), Vector2(2, 40), Vector2(62, 45)]

var _ranch: Node


func before_all() -> void:
	_ranch = RanchScene.instantiate()
	add_child(_ranch)
	await wait_physics_frames(30)


func after_all() -> void:
	_ranch.free()


func test_no_wild_pony_is_set_down_in_the_water() -> void:
	var n := 0
	for p: Node3D in _ranch.spawner.get_spawned():
		n += 1
		assert_false(Wade.wet_at(p.global_position.x, p.global_position.z), "%s is on dry ground" % p.name)
	assert_gt(n, 5)


func test_a_walker_is_knee_deep_and_gets_out_every_way() -> void:
	for at: Vector2 in SPOTS:
		assert_gt(Wade.depth_at(at.x, at.y), 0.2, "%s is in the water" % at)
		for k in 8:
			var body := CharacterBody3D.new()
			body.collision_mask = CollisionLayers.TERRAIN
			var col := CollisionShape3D.new()
			var cap := CapsuleShape3D.new()
			cap.radius = 0.35
			cap.height = 1.2
			col.shape = cap
			col.position.y = 0.6
			body.add_child(col)
			_ranch.add_child(body)
			var floor_y: float = _ranch.rnl_world.height_at(at.x, at.y)
			body.global_position = Vector3(at.x, floor_y + 0.1, at.y)
			var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 8.0)
			var out := false
			# (Steps of a sixtieth only inside a physics frame: on a fast frame she got 17 m in her 700, tw59.)
			await get_tree().physics_frame
			for f in 700:
				body.velocity = Vector3(dir.x * 5.0, body.velocity.y - 0.3, dir.z * 5.0)
				body.move_and_slide()
				if f == 6:
					var under: float = _ranch.rnl_world.surface_at(body.global_position.x, body.global_position.z) - body.global_position.y
					assert_between(under, -0.1, Wade.DEPTH + 0.1, "%s: legs in the water" % at)
				if not Wade.wet_at(body.global_position.x, body.global_position.z):
					out = true
					break
			# Straight along the canal is a long walk with no bank ahead: moving is enough.
			out = out or Vector2(body.global_position.x, body.global_position.z).distance_to(at) > 18.0
			assert_true(out, "%s: out of the water heading %d (stopped at %s)" % [at, k * 45, body.global_position.snapped(Vector3.ONE * 0.1)])
			assert_gt(body.global_position.y, 0.0, "never through the floor")
			body.free()
