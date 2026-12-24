extends GutTest
## NEIGHBORS (world/saved_homes.gd): a house a day for those who got out.

const Homes := preload("res://world/saved_homes.gd")
const Ground := preload("res://world/open_ground.gd")


func test_two_to_a_house_and_these_two_together() -> void:
	assert_eq(Homes.pairs(["caramel", "bonbon", "flitter", "lyra", "minuette"]), [["lyra", "bonbon"], ["caramel", "flitter"], ["minuette"]])


func test_nopony_out_no_house() -> void:
	assert_eq(Homes.pairs([]), [])


func test_there_is_a_lot_for_everypony() -> void:
	var many: Array = range(12).map(func(i: int) -> String: return "p%d" % i)
	assert_eq(Homes.pairs(many).size(), Homes.LOTS.size())


func test_in_time_is_on_the_beat() -> void:
	assert_true(Homes.in_time(Homes.BEAT * 3.0 + 0.1))
	assert_true(Homes.in_time(Homes.BEAT * 3.0 - 0.1))
	assert_false(Homes.in_time(Homes.BEAT * 3.5))
	assert_false(Homes.in_time(0.1), "not before they have begun")


func test_every_lot_has_room_for_a_house() -> void:
	for l in Homes.LOTS:
		assert_gt(Ground.room(l.x, l.y), 4.9, str(l))
