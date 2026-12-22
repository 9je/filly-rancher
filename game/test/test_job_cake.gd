extends GutTest
## THE CAKE (world/job_cake.gd): what stays when a layer lands.

const Job := preload("res://world/job_cake.gd")


func test_the_first_layer_stays_whole_on_the_board() -> void:
	var g: Dictionary = Job.land(0.0, Job.WIDE, -Job.BOARD / 2, Job.BOARD)
	assert_eq(g.wide, Job.WIDE)
	assert_eq(int(g.left) + int(g.right), 0)


func test_dead_on_loses_nothing() -> void:
	var g: Dictionary = Job.land(0.6 + Job.NEAR * 0.9, 10, -2, 10)
	assert_true(g.dead_on)
	assert_eq([g.from, g.wide], [-2, 10])


func test_what_hangs_over_falls_off_that_side() -> void:
	var g: Dictionary = Job.land(0.8, 10, -5, 10)
	assert_eq([g.from, g.wide, g.left, g.right], [-1, 6, 0, 4])
	g = Job.land(-0.6, 10, -5, 10)
	assert_eq([g.from, g.wide, g.left, g.right], [-5, 7, 3, 0])


func test_beside_it_nothing_stays() -> void:
	assert_eq(Job.land(3.0, 10, -5, 10).wide, 0)


func test_it_swings_past_both_ends_of_the_smallest_cake() -> void:
	assert_gt(Job.SWING, Job.BOARD * Job.CUT * 0.5 + 1.0)
