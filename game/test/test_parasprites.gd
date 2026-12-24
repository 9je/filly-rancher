extends GutTest
const Sprites := preload("res://world/parasprites.gd")


func _some() -> Node3D:
	var s: Node3D = Sprites.new()
	add_child_autofree(s)
	var places: Array[Dictionary] = [{"at": Vector3(5, 0, 0), "r": 2.0, "n": 600}, {"at": Vector3(20, 0, 0), "r": 2.0, "n": 600}]
	s.call("set_out", places)
	return s


func test_one_surface_and_light_enough_for_a_thousand() -> void:
	var m := Sprites.one_mesh()
	assert_eq(m.get_surface_count(), 2, "the ball and its wings")
	var tris := m.surface_get_array_index_len(0) / 3
	gut.p("triangles %d" % tris)
	assert_lt(tris, 420)


func test_a_clump_falls_in_once_at_the_tail() -> void:
	var s := _some()
	s.call("march", Vector3.ZERO, 0.0)
	s.call("join", 0)
	s.call("join", 0)
	assert_eq(s.get("joined"), 600)
	var first: float = s.call("tail")
	s.call("join", 1)
	assert_eq(s.get("joined"), s.call("total"))
	assert_gt(s.call("tail"), first)
	assert_lt(s.call("tail"), 512 * 0.5 - 20.0, "the way behind is remembered for as long as the line is")


func test_a_frame_of_marching_costs_next_to_nothing() -> void:
	var s := _some()
	s.call("join", 0)
	var t := Time.get_ticks_usec()
	for i in 600:
		s.call("march", Vector3(i * 0.06, 0, 0), i * 0.03)
	var each := (Time.get_ticks_usec() - t) / 600.0
	gut.p("%.1f us a frame" % each)
	assert_lt(each, 400.0)
	assert_almost_eq(float(s.get("lead")), 599 * 0.06, 0.05)
