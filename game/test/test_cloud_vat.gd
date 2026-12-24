extends GutTest
## THE VAT IS YOURS TONIGHT (world/cloud_vat.gd).

const Vat := preload("res://world/cloud_vat.gd")


func test_a_push_counts_while_it_goes_away() -> void:
	var round := TAU / Vat.PACE
	assert_true(Vat.good_push(round))
	assert_true(Vat.good_push(round * 0.9))
	assert_false(Vat.good_push(round * 0.5), "coming back at you")


func test_five_good_ones_and_over_it_goes() -> void:
	assert_gt(0.06 + Vat.PUSH * 5.0, Vat.OVER)
	assert_lt(0.06 + Vat.PUSH * 2.0, Vat.OVER, "not two")


func test_the_letter_is_there_and_says_what_it_cost() -> void:
	var beat: StoryBeat = load("res://data/story/%s.tres" % Vat.LETTER)
	assert_eq(beat.id, Vat.LETTER)
	assert_string_contains("\n".join(beat.body), str(Vat.BILL))
