extends GutTest
## THE STEWARD'S ROUTE (world/gray_valley.gd): the pay, and the color it costs.

const Gray := preload("res://world/gray_valley.gd")


func test_each_one_takes_more_and_it_is_never_quite_all_gone() -> void:
	assert_eq(Gray.gone_for(0), 0.0)
	var was := 0.0
	for n in range(1, 40):
		var k: float = Gray.gone_for(n)
		assert_gt(k, was, "%d" % n)
		was = k
	assert_lt(Gray.gone_for(500), 0.981)
	assert_between(Gray.gone_for(11), 0.6, 0.7)
