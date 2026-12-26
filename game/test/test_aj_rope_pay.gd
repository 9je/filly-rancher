extends GutTest
## Owner, 2026-12-26: "pig game dumb, too complex for no reward", "and we got nothing". Each day of Applejack's rope
## pays into the real purse and pantry, once, at its end.
const Rope := preload("res://world/aj_rope.gd")


class FakeState extends RefCounted:
	var inventory := Inventory.new()


class FakeRanch extends Node3D:
	var _economy := Economy.new()
	var _game_state := FakeState.new()
	var said: Array[String] = []
	var cabinet := {}

	func _init() -> void:
		cabinet["pay"] = func(n: int) -> void: _economy.grant(n)

	func vanishing_cabinet() -> Variant:
		return cabinet

	func _toast(t: String) -> void:
		said.append(t)


func test_each_day_reaches_the_purse_and_the_pantry() -> void:
	for day in 3:
		var r := FakeRanch.new()
		add_child_autofree(r)
		var s := Rope.new()
		r.add_child(s)
		s.set("ranch", r)
		s.set("n", day)
		var had := int(r._economy.bits)
		s.call("_paid")
		assert_eq(int(r._economy.bits) - had, Rope.BITS[day], "day %d's bits" % (day + 1))
		assert_gte(Rope.BITS[day], 150, "as much as another day of this size pays")
		assert_eq(int((r._game_state.inventory).count(&"apple")), Rope.APPLES[day], "her apples")
		assert_true(r.said.any(func(t: String) -> bool: return t.contains("apples")), "and it is said")


func test_every_ending_shows_it_and_pays_it() -> void:
	var src := FileAccess.get_file_as_string("res://world/aj_rope.gd") + "\nfunc "
	for f: String in ["func _supper_time(", "func _out(", "func _told("]:
		var at := src.find(f)
		var body := src.substr(at, src.find("\nfunc ", at + 5) - at)
		assert_eq(body.count("_paid()"), 1, f + " pays once")
		assert_gt(body.find("_paid()"), body.find("_hand_over("), f + " after you saw it handed over")
		assert_lt(body.find("_paid()"), body.find("_done()"), f)


## One press and it is caught: nothing to hold, let go of or wait for.
func test_the_rope_is_one_press() -> void:
	var src := FileAccess.get_file_as_string("res://world/aj_rope.gd")
	var at := src.find("func _lasso(")
	assert_false(src.substr(at, src.find("# --- day two", at) - at).contains("is_action_pressed"))
