extends GutTest
## THE MAP OF OPEN GROUND (world/open_ground.gd): a pony whose own quarter has no room for her game is put on the nearest
## ground that has it. The lanes behind the hospital have 3.5 m; Lyra's strings went through a picnic table (2026-12-27).

const Ground := preload("res://world/open_ground.gd")
const LANES := Vector3(48, 0, -44)


func before_all() -> void:
	RnlLayout.active = true


func test_the_lanes_have_no_room_and_the_nearest_that_has_is_found() -> void:
	assert_true(Ground.ready())
	assert_false(Ground.roomy(LANES, 6.6), "the lanes are tight")
	var p := Ground.nearest(LANES, 6.6, 85.0)
	assert_ne(p, Vector3.INF)
	assert_gte(Ground.room(p.x, p.z), 6.6)
	assert_false(Ground.kept(p.x, p.z, 6.6))


func test_what_is_taken_is_passed_over() -> void:
	var first := Ground.nearest(LANES, 6.6, 85.0)
	var second := Ground.nearest(LANES, 6.6, 85.0, func(p: Vector3) -> bool: return p.distance_to(first) > 14.0)
	assert_ne(second, Vector3.INF)
	assert_gt(second.distance_to(first), 14.0)
	assert_gte(second.distance_to(LANES), first.distance_to(LANES))
	assert_eq(Ground.nearest(LANES, 6.6, 85.0, func(_p: Vector3) -> bool: return false), Vector3.INF)
