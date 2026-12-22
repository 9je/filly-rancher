extends GutTest
## N58 (playtest 2026-12-21): "We got to be continued randomly in the casino what the fuck".

const CardScript := preload("res://ui/preview_end_card.gd")


func test_it_is_due_once_after_the_last_day() -> void:
	assert_false(CardScript.due(CardScript.LAST_DAY, false))
	assert_true(CardScript.due(CardScript.LAST_DAY + 1, false))
	assert_true(CardScript.due(CardScript.LAST_DAY + 3, false), "a save made while it waited still ends")
	assert_false(CardScript.due(CardScript.LAST_DAY + 1, true))


func test_it_never_starts_while_she_is_busy() -> void:
	var wait = CardScript.Wait.new()
	for i in 4000:
		assert_false(wait.tick(0.25, false)) if i % 1000 == 0 else wait.tick(0.25, false)
	assert_eq(wait.held, 0.0)


func test_it_starts_after_she_has_been_free_for_a_while_on_end() -> void:
	var wait = CardScript.Wait.new()
	assert_false(wait.tick(CardScript.Wait.HOLD - 0.5, true))
	assert_false(wait.tick(0.25, false), "back into a menu: the count starts again")
	assert_false(wait.tick(CardScript.Wait.HOLD - 0.5, true))
	assert_true(wait.tick(0.5, true))
