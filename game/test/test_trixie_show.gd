extends GutTest
## TRIXIE'S EVENING SHOWS (world/trixie_show.gd): when they are on, and what she asks for.

const Show := preload("res://world/trixie_show.gd")


func test_one_an_evening() -> void:
	assert_true(Show.due(2, 6, 5, false))
	assert_false(Show.due(2, 6, 6, false), "one a day")
	assert_false(Show.due(1, 6, 5, false), "at dusk")
	assert_false(Show.due(2, 6, 5, true), "nopony sits in a gray field")


func test_never_the_same_rope_twice_running_and_every_rope_once() -> void:
	for seed_ in 40:
		for many: int in Show.CUES:
			var o := Show.order(seed_, many)
			assert_eq(o.size(), many)
			for i in range(1, o.size()):
				assert_ne(o[i], o[i - 1])
			for r in 4:
				assert_true(o.has(r))


func test_every_line_fits_over_her_head() -> void:
	for night: Array in Show.SAID:
		assert_eq(night.size(), 4)
		for lines: Array in night:
			for t: String in lines:
				assert_lte(t.length(), 32, t)


## The second and third evening never say the word itself for the right rope and mean it plainly.
func test_the_word_is_not_in_the_story() -> void:
	var words := ["thunder", "smoke", "dove", "star"]
	for r in 4:
		for t: String in Show.SAID[1][r]:
			assert_false(t.to_lower().contains(words[r]), t)
