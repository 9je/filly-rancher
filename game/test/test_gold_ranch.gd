extends GutTest
## THE STEWARD'S GOLD (world/gold_ranch.gd): what can be had, and for how much.

const Gold := preload("res://world/gold_ranch.gd")


func test_each_costs_more_than_the_last() -> void:
	assert_eq(Gold.PRICES.size(), Gold.THINGS.size())
	for i in range(1, Gold.PRICES.size()):
		assert_gt(Gold.price_after(i), Gold.price_after(i - 1))


func test_the_statue_waits_for_the_ranch_and_the_sun_for_the_statue() -> void:
	var got: Array = []
	for id: String in Gold.THINGS:
		if not Gold.LAST.has(id):
			assert_true(Gold.open_now(id, got))
			assert_false(Gold.open_now("statue", got))
			got.append(id)
			assert_false(Gold.open_now(id, got), "once")
	assert_true(Gold.open_now("statue", got))
	assert_false(Gold.open_now("sun", got))
	assert_true(Gold.open_now("sun", got + ["statue"]))


func test_spike_has_a_word_for_each_and_it_fits() -> void:
	for id: String in Gold.THINGS:
		assert_between(String(Gold.SPIKE[id]).length(), 4, 32)
