extends GutTest
## The Rainbow Factory's place (world/rainbow_factory.gd): it stands, the presses keep the beat, and
## there is ground all along the way through.
const Works := preload("res://world/rainbow_factory.gd")
const Probe := preload("res://scenes/test/factory_place_probe.gd")


func test_a_press_never_goes_through_the_belt_and_never_jumps() -> void:
	var was := Works.face_at(0.0)
	var whole := Works.BEAT * Works.PRESS_Z.size()
	for i in int(whole * 120.0) + 2:
		var y := Works.face_at(i / 120.0)
		assert_between(y, 1.3, 4.7)
		assert_lt(absf(y - was), 0.5, "a jump at %f" % (i / 120.0))
		was = y
	assert_almost_eq(Works.face_at(whole), Works.face_at(0.0), 0.001)


func test_one_press_is_down_at_each_beat() -> void:
	for beat in 5:
		var down := 0
		for i in 5:
			down += int(Works.face_at((beat - i) * Works.BEAT + 0.4) < 1.5)
		assert_eq(down, 1)


func test_the_whole_way_has_ground() -> void:
	var works := Works.new()
	add_child_autofree(works)
	works.setup(null, null)
	works.build()
	await wait_physics_frames(2)
	assert_eq(works._rams.size(), 5)
	var space := works.get_world_3d().direct_space_state
	var foot := Works.IN_Y
	for k in Probe.WAY.size() - 1:
		for t in 8:
			var a: Vector3 = Probe.WAY[k].lerp(Probe.WAY[k + 1], t / 8.0)
			var q := PhysicsRayQueryParameters3D.create(works.at(a.x, foot + 1.0, a.z), works.at(a.x, foot - 1.5, a.z))
			var hit := space.intersect_ray(q)
			assert_false(hit.is_empty(), "no ground at %s" % a)
			if hit.is_empty():
				return
			foot = (hit["position"] as Vector3).y - Works.ORIGIN.y
	assert_almost_eq(foot, Works.OFFICE_Y, 0.1)


func test_rooms() -> void:
	assert_eq(Works.room_at(Vector3(2.5, 2.8, 3)), "hall")
	assert_eq(Works.room_at(Vector3(2.5, 2.8, 15)), "coats")
	assert_eq(Works.room_at(Vector3(9, 0, 40)), "press")
	assert_eq(Works.room_at(Vector3(9, 0, 75)), "jars")
	assert_eq(Works.room_at(Vector3(0, 8.2, 70)), "office")
