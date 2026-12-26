extends GutTest
## EIGHT SCENES TO COME ACROSS (world/show_finds.gd).

const Finds := preload("res://world/show_finds.gd")
const Odd := preload("res://world/odd_things.gd")
const Ground := preload("res://world/open_ground.gd")


func test_each_has_a_place_a_side_and_a_reach() -> void:
	for id: String in Finds.AT:
		assert_true(Finds.YAW.has(id), id)
		assert_true(Finds.REACH.has(id), id)


func test_none_is_in_the_way_of_another() -> void:
	for a: String in Finds.AT:
		for b: String in Finds.AT:
			if a < b:
				assert_gt(Finds.AT[a].distance_to(Finds.AT[b]), 9.0, "%s and %s" % [a, b])
		for b: String in Odd.AT:
			assert_gt(Finds.AT[a].distance_to(Odd.AT[b]), 6.0, "%s and the odd %s" % [a, b])


## Whoever looks for room is told of the solid ones; and there is room to walk round every one of them.
func test_the_solid_ones_are_on_the_map() -> void:
	var was := RnlLayout.active
	RnlLayout.active = true
	for id: String in ["night", "apples", "sponges", "stare", "dizzy", "glass"]:
		var p: Vector2 = Finds.AT[id]
		assert_eq(Ground.room(p.x, p.y), 0.0, id)
		var free := 0
		for k in 12:
			var q := p + Vector2.from_angle(TAU * k / 12.0) * 4.5
			free += int(Ground.room(q.x, q.y) > 0.5)
		assert_gte(free, 4, "%s: ways to it" % id)
	RnlLayout.active = was


func test_the_tortoise_is_a_little_further_every_day_and_wins() -> void:
	assert_lt(Finds.got_to(0), 1.0)
	for d in 12:
		assert_lte(Finds.got_to(d), Finds.got_to(d + 1))
	assert_lt(Finds.got_to(5), Finds.COURSE)
	assert_gt(Finds.got_to(6), Finds.COURSE)


func test_they_say_little() -> void:
	for two: Array in Finds.PROMISE:
		for t: String in two:
			assert_lte(t.length(), 32, t)


func test_the_statue_is_one_light_piece() -> void:
	var m := load("res://assets/models/finds/nightmare.res") as ArrayMesh
	assert_between(m.get_aabb().size.y, 2.5, 4.0)
	for i in m.get_surface_count():
		assert_true(Finds.TONES.has(m.surface_get_name(i)), m.surface_get_name(i))
