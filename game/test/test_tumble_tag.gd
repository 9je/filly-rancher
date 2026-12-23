extends GutTest
## TUMBLE'S TAG (world/tumble_tag.gd): when there is one on her, and that it never locks the last one.

const Tag := preload("res://world/tumble_tag.gd")
const Last := preload("res://world/last_one.gd")


func test_from_six_or_when_the_pens_are_empty() -> void:
	assert_false(Tag.due(5, 2, -1, 9))
	assert_true(Tag.due(6, 2, -1, 9))
	assert_true(Tag.due(3, 0, -1, 9))
	assert_false(Tag.due(2, 0, -1, 9))


func test_taken_off_there_is_another_in_two_days() -> void:
	assert_false(Tag.due(8, 0, 9, 9))
	assert_false(Tag.due(8, 0, 9, 10))
	assert_true(Tag.due(8, 0, 9, 11))


func test_whenever_spike_waits_for_her_she_has_one_coming() -> void:
	for sent in range(Last.ENOUGH, 30):
		assert_true(Tag.due(sent, 0, 5, 5 + Tag.AGAIN))


func test_her_words_fit() -> void:
	for w in Tag.WORDS:
		assert_lt(w.length(), 34)
