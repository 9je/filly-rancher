extends GutTest
## One greeting a visit, one pony at a time, the odd line on the third (actors/pony/home_talk.gd).
const Talk := preload("res://actors/pony/home_talk.gd")


func before_each() -> void:
	Talk._hush_until = 0
	Talk._visits = {}


func _said(n: Node3D) -> String:
	var out := ""
	for c in n.get_children():
		if c is Label3D and not c.is_queued_for_deletion():
			out = c.text
	return out


func test_every_line_fits_a_bark() -> void:
	for id: StringName in Talk.LINES:
		for t: String in Talk.LINES[id]:
			assert_lte(t.length(), 32, t)


func test_once_a_visit() -> void:
	var her: Node3D = add_child_autofree(Node3D.new())
	assert_true(Talk.tick(her, &"maudpie", 8.0, true, 0), "not from across the yard")
	assert_eq(_said(her), "")
	assert_false(Talk.tick(her, &"maudpie", 4.0, true, 0))
	assert_eq(_said(her), "Hello. I was watching gravel.")
	assert_false(Talk.tick(her, &"maudpie", 8.0, false, 1), "stepping back is not leaving")
	assert_true(Talk.tick(her, &"maudpie", 12.0, false, 1), "that is")


func test_a_full_yard_takes_turns_and_the_odd_line_comes_third() -> void:
	var a: Node3D = add_child_autofree(Node3D.new())
	var b: Node3D = add_child_autofree(Node3D.new())
	Talk.tick(a, &"trixie", 4.0, true, 0)
	assert_true(Talk.tick(b, &"rarity", 4.0, true, 0), "she waits, and still means to")
	assert_eq(_said(b), "")
	for i in 2:
		Talk._hush_until = 0
		Talk.tick(a, &"trixie", 4.0, true, 0)
	assert_eq(_said(a), "Do NOT mention the Ursa.")
