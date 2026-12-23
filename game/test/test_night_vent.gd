extends GutTest
## THE CHIMNEY (world/night_vent.gd): when the lump of steam gets to the valve.

const Vent := preload("res://world/night_vent.gd")


func test_it_sets_out_at_the_wall_and_arrives_when_it_says() -> void:
	for n in 14:
		var l := Vent.lump(n)
		assert_almost_eq(Vent.where(0.0, l), 0.0, 0.001)
		assert_almost_eq(Vent.where(l.x + l.y, l), 1.0, 0.001)
		var was := -1.0
		for i in 60:
			var k := Vent.where((l.x + l.y) * i / 59.0, l)
			assert_gte(k, was)
			was = k


func test_in_time_is_when_it_is_there() -> void:
	for n in 14:
		var l := Vent.lump(n)
		assert_true(Vent.in_time(l.x + l.y, l))
		assert_false(Vent.in_time(l.x * 0.5, l))
		assert_false(Vent.in_time(l.x + l.y + 0.5, l))
		if l.y > 0.0:
			assert_false(Vent.in_time(l.x * 0.55 + l.y * 0.5, l), "it has only stopped to think")


func test_they_come_quicker() -> void:
	assert_gt(Vent.lump(0).x, Vent.lump(12).x)
