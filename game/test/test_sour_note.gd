extends GutTest
## OCTAVIA TUNES THE VALLEY (world/sour_note.gd): when, and that every note can be reached.

const Sour := preload("res://world/sour_note.gd")


func test_one_a_day_three_in_all() -> void:
	assert_true(Sour.due(1, 6, 0, -1, false))
	assert_false(Sour.due(1, 6, 1, 6, false), "one a day")
	assert_false(Sour.due(2, 6, 0, -1, false), "by day")
	assert_false(Sour.due(1, 6, 3, 5, false), "three")
	assert_false(Sour.due(1, 6, 0, -1, true), "not for the Steward")


func test_the_hen_has_every_note_in_her() -> void:
	for half in Sour.VANE_NOTES:
		assert_between(half * 0.5, Sour.vane_note(0.02), Sour.vane_note(0.98))
	assert_gt(absf(Sour.vane_note(0.9) - Sour.VANE_NOTES[0] * 0.5) * 100.0, Sour.CLOSE_VANE * 4.0, "she starts sour")


## A second at least before each is there, and room after it before the jug is full.
func test_every_jug_can_be_filled_to_its_note() -> void:
	for half in Sour.JUG_NOTES:
		var f := Sour.fill_for(half)
		assert_almost_eq(Sour.note_of(f), half, 0.001)
		assert_gt(f * Sour.POUR, 0.9)
		assert_lt(f, 0.92)
		# Long enough to let go in.
		assert_gt(2.0 * Sour.CLOSE_JUG / 100.0 / (Sour.JUG_HIGH - Sour.JUG_LOW) * Sour.POUR, 0.28)
