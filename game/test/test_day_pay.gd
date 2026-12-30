extends GutTest
## systems/day_pay.gd: a day pays for the best go of it, and never much more.
const DayPay := preload("res://systems/day_pay.gd")

var vars := {}


func _go(day: int, full: int) -> int:
	return DayPay.take(func(k: String, d: Variant) -> Variant: return vars.get(k, d), func(k: String, v: Variant) -> void: vars[k] = v,
		"x", day, full, full / 5)


func before_each() -> void:
	vars = {}


func test_a_poor_first_go_does_not_use_up_the_day() -> void:
	assert_eq(_go(3, 5), 5)
	assert_eq(_go(3, 100), 95, "the rest of a full day's pay")
	assert_eq(_go(3, 100), 20, "and then a repeat")
	assert_eq(_go(3, 40), 8, "a worse one too")
	assert_eq(_go(4, 100), 100, "a new day")


func test_a_go_begun_before_dawn_does_not_open_the_day_again() -> void:
	assert_eq(_go(4, 100), 100)
	assert_eq(_go(3, 100), 20)
	assert_eq(_go(4, 100), 20)


func test_it_lives_through_a_save() -> void:
	_go(2, 30)
	vars = JSON.parse_string(JSON.stringify(vars))
	assert_eq(_go(2, 50), 20)
