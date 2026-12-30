extends GutTest
## Zap apples (world/everfree_zap.gd): which day it is, what it pays, and that the trees are where a pony can get at them.

const Zap := preload("res://world/everfree_zap.gd")
const Tale := preload("res://world/everfree_story.gd")
const Deep := preload("res://world/deep_everfree.gd")


func test_another_kind_of_day_each_day_you_come() -> void:
	assert_eq(Zap.kind(0, -1, 9), Zap.PLAIN, "the first time, plain")
	assert_eq(Zap.kind(1, 9, 9), Zap.PLAIN, "and all that day")
	assert_eq(Zap.kind(1, 9, 10), Zap.BUNNIES)
	assert_eq(Zap.kind(2, 10, 10), Zap.BUNNIES)
	assert_eq(Zap.kind(2, 10, 15), Zap.BIG)
	assert_eq(Zap.kind(3, 15, 16), Zap.STRUCK)
	assert_eq(Zap.kind(4, 16, 17), Zap.PLAIN, "and round again")


func test_small_bits_once_a_day() -> void:
	assert_eq(Zap.worth(0, true), 0)
	assert_eq(Zap.worth(9, true), 45)
	assert_eq(Zap.worth(60, true), Zap.MOST)
	assert_lt(Zap.worth(60, false), Zap.worth(9, true))


func test_the_trees_stand_on_the_way_and_off_the_heaps() -> void:
	for t in Zap.TREES:
		var w := Deep.way_at(t.x, t.y)
		assert_lt(w.x, w.y - 0.6, "%s is up the bank" % t)
		assert_gt(w.x, 1.8, "%s stands in the middle of the way" % t)
		for i in 6:
			assert_gt(t.distance_to(Tale.WOLVES[i]), 2.4, "%s on a heap" % t)
		for l in Tale.LANTERNS:
			assert_gt(t.distance_to(l), 2.0, "%s on a lantern" % t)


func test_no_tree_is_out_of_reach_of_its_own_rainbow() -> void:
	for t in Zap.TREES:
		assert_lt(t.distance_to(Zap.BASKET) / 5.2, Zap.BEARS, "%s: a run from the basket gets there" % t)


func test_every_line_is_short() -> void:
	var src := FileAccess.get_file_as_string("res://world/everfree_zap.gd")
	var re := RegEx.create_from_string("\"([A-Z][^\"]*[.!?])\"")
	for m in re.search_all(src):
		assert_lt(m.get_string(1).length(), 33, m.get_string(1))
