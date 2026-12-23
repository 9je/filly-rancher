extends GutTest
## THE LANTERN (world/job_lantern.gd): where they walk, who can be reached, who sees you.

const Job := preload("res://world/job_lantern.gd")


func _guard(way: Array, speed := 1.0, ring := false) -> Dictionary:
	var c := Curve3D.new()
	for p: Vector3 in way:
		c.add_point(p)
	var n: Node3D = add_child_autofree(Node3D.new())
	return {"node": n, "at": 0.0, "back": false, "up": 0.0, "next": 99.0, "stamped": false, "way": c, "ring": ring, "speed": speed}


func test_every_guard_can_be_reached_from_the_air() -> void:
	for r: Dictionary in Job.ROUNDS:
		var ok := false
		for at: Vector2 in r.way:
			for i in 180:
				var a := TAU * i / 180.0
				for o in 24:
					# As far in as she may be a second before.
					var off := lerpf(Job.inmost(a - 0.8), Job.WIDE, o / 23.0)
					ok = ok or at.distance_to(Vector2(cos(a) * (Job.RX + off), sin(a) * (Job.RZ + off))) < float(r.get("hit", Job.HIT)) * 0.8
		assert_true(ok, str(r.way))


func test_she_never_flies_into_the_house() -> void:
	for i in 180:
		var a := TAU * i / 180.0
		var at := Vector2(cos(a) * (Job.RX + Job.inmost(a)), sin(a) * (Job.RZ + Job.inmost(a)))
		var clear := Vector2(maxf(absf(at.x) - 7.7, 0.0), maxf(absf(at.y) - 3.5, 0.0)).length()
		assert_gt(clear, 1.2, str(at))


func test_he_turns_round_at_the_end_of_his_way() -> void:
	var j: Node3D = autofree(Job.new())
	var g := _guard([Vector3.ZERO, Vector3(4, 0, 0)])
	assert_almost_eq((j.call("ahead", g, 3.0) as Vector3).x, 3.0, 0.05)
	assert_almost_eq((j.call("ahead", g, 5.0) as Vector3).x, 3.0, 0.05)
	g.up = 2.0
	assert_almost_eq((j.call("ahead", g, 1.0) as Vector3).x, 0.0, 0.05)


func test_he_sees_in_front_and_hears_behind() -> void:
	var j: Node3D = autofree(Job.new())
	var g := _guard([Vector3.ZERO, Vector3(0, 0, -9)])
	assert_true(j.call("sees", g, Vector3(0, 0, -3), false))
	assert_false(j.call("sees", g, Vector3(0, 0, 2), false))
	assert_true(j.call("sees", g, Vector3(0, 0, 2), true))
	assert_false(j.call("sees", g, Vector3(0, 0, -8), true))
	g.stamped = true
	assert_false(j.call("sees", g, Vector3(0, 0, -3), true))
