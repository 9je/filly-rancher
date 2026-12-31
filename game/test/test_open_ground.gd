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


## THE OPEN PLACES ARE OPEN: a list made once and read off nothing had things put up in it (2026-12-24, and again 2026-12-31).
func test_every_field_has_the_room() -> void:
	RnlLayout.active = true
	for f in Ground.FIELDS:
		assert_gt(Ground.room(f.x, f.y), 6.0, str(f))
		assert_false(Ground.kept(f.x, f.y, 1.0), str(f))


## A house's inside, and the hollow of the hill, are not open ground (scenes/test/solid_probe.gd).
func test_no_room_under_a_roof() -> void:
	RnlLayout.active = true
	for at: Vector2 in [Vector2(-96, -31), Vector2(-63.5, -1), Vector2(-89, -1), Vector2(-75, -33), Vector2(-68, -117), Vector2(-59, -25.7)]:
		assert_lt(Ground.room(at.x, at.y), 0.5, str(at))
