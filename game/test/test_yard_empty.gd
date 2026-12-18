extends GutTest
## Day 3's crack: the family yard stands empty once Act One is over (docs/FIRST_HOUR.md).

const SunnyAcresScript := preload("res://systems/sunny_acres.gd")


func test_the_yard_is_full_in_act_one_and_empty_after() -> void:
	var last: int = SunnyAcresScript.LAST_CYCLE
	assert_true(SunnyAcresScript.yard_shows(last, 0), "Day 2: she is home")
	assert_false(SunnyAcresScript.yard_empty(last, 0), "not empty in Act One")
	assert_false(SunnyAcresScript.yard_shows(last + 1, 0), "Day 3: she is not there")
	assert_true(SunnyAcresScript.yard_empty(last + 1, 0), "and the yard stands empty")


func test_nothing_without_a_placed_pony_or_placed_today() -> void:
	var last: int = SunnyAcresScript.LAST_CYCLE
	assert_false(SunnyAcresScript.yard_empty(last + 1, -1), "never placed: no yard")
	assert_false(SunnyAcresScript.yard_empty(last + 1, last + 1), "placed today: no empty yard yet")
