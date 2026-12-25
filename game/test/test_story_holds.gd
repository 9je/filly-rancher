extends GutTest
## DAYS 8 TO 20 HOLD TOGETHER (owner and a friend, 2026-12-24): one check for each place the story could wait
## for ever. The days themselves: scenes/test/calendar_probe.gd.

const Board := preload("res://world/heist_board.gd")
const Night := preload("res://world/night_heist.gd")
const Tea := preload("res://world/tea_morning.gd")
const Last := preload("res://world/last_night.gd")
const Tag := preload("res://world/tumble_tag.gd")
const Cart := preload("res://world/late_cart.gd")
const Led := preload("res://world/led_out.gd")
const Helper := preload("res://char_games/tumble_helper.gd")


class Tale extends RefCounted:
	var vars := {}
	var flags := {}
	func get_var(id: String, d: Variant = null) -> Variant:
		return vars.get(id, d)
	func set_var(id: String, v: Variant) -> void:
		vars[id] = v
	func has_flag(id: String) -> bool:
		return flags.has(id)
	func set_flag(id: String) -> void:
		flags[id] = true


class State extends RefCounted:
	var story := Tale.new()


class Valley extends Node3D:
	var _game_state := State.new()
	var sent: Array = []
	var owned: Array = []
	func _delivered_named_ids() -> Array:
		return sent
	func _owned_named_ids() -> Array:
		return owned
	func get_story() -> Object:
		return _game_state.story


var ranch: Valley
var tale: Tale


func before_each() -> void:
	ranch = Valley.new()
	add_child_autofree(ranch)
	tale = ranch._game_state.story


func _board() -> Node3D:
	var b: Node3D = Board.new()
	ranch.add_child(b)
	b.call("setup", ranch, null)
	return b


func _with(b: Node3D, script: GDScript) -> Node3D:
	var n: Node3D = script.new()
	b.add_child(n)
	n.set("board", b)
	n.set("ranch", ranch)
	return n


func test_one_job_a_day() -> void:
	var b := _board()
	b.set("day", 6)
	assert_false(b.call("rests"))
	b.call("finish", &"cake")
	assert_true(b.call("rests"), "the others wait for the morning")
	b.set("day", 7)
	assert_false(b.call("rests"))


func test_came_home_alone_you_can_go_again_and_then_it_ends() -> void:
	var b := _board()
	var night := _with(b, Night)
	for j in ["key", "hole", "cake"]:
		tale.set_flag("heist_" + j)
	assert_true(night.call("ready_for_it", 3))
	tale.set_flag("heist_night")
	tale.vars["heist_out"] = []
	tale.vars["heist_tries"] = 1
	assert_false(night.call("ready_for_it", 3), "she comes for tea first")
	tale.set_flag("heist_tea")
	assert_true(night.call("ready_for_it", 3), "once more")
	tale.vars["heist_tries"] = Night.TRIES
	assert_false(night.call("ready_for_it", 3))
	assert_true(_with(b, Last).call("ready_for_it", 3), "and the last night comes either way")


func test_no_night_of_either_kind_on_the_day_of_a_job() -> void:
	var b := _board()
	b.set("night", _with(b, Night))
	b.set("last", _with(b, Last))
	b.set("_phase", 3)
	b.set("day", 9)
	for f in ["heist_seen", "heist_key", "heist_hole", "heist_cake", "heist_night", "heist_tea"]:
		tale.set_flag(f)
	tale.vars["heist_tries"] = Night.TRIES
	assert_true(b.call("tonight"), "the last night")
	b.call("finish", &"cello")
	assert_false(b.call("tonight"), "not after a day's job")


func test_brought_somepony_home_there_is_no_second_night() -> void:
	var night := _with(_board(), Night)
	for f in ["heist_key", "heist_hole", "heist_cake", "heist_night", "heist_tea"]:
		tale.set_flag(f)
	tale.vars["heist_out"] = ["lyra"]
	assert_false(night.call("ready_for_it", 3))


func test_the_tea_comes_though_nopony_came_out() -> void:
	var tea := _with(_board(), Tea)
	tale.set_flag("heist_night")
	tale.vars["heist_night_day"] = 8
	tale.vars["heist_out"] = []
	assert_false(tea.call("due", 0, 8))
	assert_true(tea.call("due", 0, 9))


func test_the_cart_wakes_you_till_you_have_seen_it_then_now_and_then() -> void:
	var cart: Node3D = Cart.new()
	ranch.add_child(cart)
	cart.set("ranch", ranch)
	assert_false(cart.call("calls_tonight", 0))
	assert_true(cart.call("calls_tonight", 1))
	assert_true(cart.call("calls_tonight", 2))
	tale.set_flag("late_cart_seen")
	tale.vars["cart_woke"] = 2
	assert_false(cart.call("calls_tonight", 3))
	assert_true(cart.call("calls_tonight", 2 + Cart.WAKES_EVERY))
	tale.set_flag("color_jar")
	assert_false(cart.call("calls_tonight", 9))


func test_a_game_does_not_take_tumble_off_her_way() -> void:
	var t := Node3D.new()
	add_child_autofree(t)
	var h: Object = Helper.new()
	h.set("tumble", t)
	assert_true(h.call("_ok"))
	t.set_meta(Tag.OWN_WAY, true)
	assert_false(h.call("_ok"))
	assert_eq(Tag.OWN_WAY, Helper.OWN_WAY)


func test_those_they_take_are_written_down_till_you_have_seen_them_go() -> void:
	Led.add(tale, &"lyra")
	Led.add(tale, &"bonbon")
	assert_eq(tale.vars["led_out"], ["lyra", "bonbon"])
	assert_eq(Led.card(["Lyra"]), "Color was short. They took Lyra.")
	assert_eq(Led.card(["Lyra", "Bon Bon"]), "Color was short. They took Lyra and 1 more.")
	assert_lt(Led.WHY.length(), 33)
	assert_lt(Led.HERS.length(), 33)


## Owner 2026-12-24: "how are we supposed to get the good ending if we have to kill ponies".
func test_whom_they_took_you_can_bring_home() -> void:
	var tale := Tale.new()
	Led.add(tale, &"milkyway")
	Led.add(tale, &"milkyway")
	assert_eq(tale.vars["taken_ids"], ["milkyway"])
	var night: GDScript = load("res://world/night_heist.gd")
	var up: Array = night.call("who", ["lyra"], [], tale.vars["taken_ids"])
	assert_eq(up[0], &"milkyway", "she is the first at the chute")
	assert_eq(up.count(&"milkyway"), 1)
	assert_false(up.has(&"lyra"), "whom you sent is gone")


func test_nopony_with_a_story_is_taken() -> void:
	for id: StringName in [&"fluttershy", &"trixie", &"octavia", &"derpyhooves", &"pinkiepie", &"rainbowdash", &"rarity", &"twilight",
			&"applejack", &"maudpie", &"marblepie", &"braeburn", &"sunsetshimmer", &"scootaloo"]:
		assert_false(Led.may_take(id), id)
	for id: StringName in [&"lyra", &"minuette", &"berrypunch", &"carrottop"]:
		assert_true(Led.may_take(id), id)


func test_one_friend_a_morning() -> void:
	var held: Array = []
	for r: Array in [[4.0, "octavia"], [9.0, "derpyhooves"], [2.0, "trixie"]]:
		var i := PonyInstance.new()
		i.data_id = StringName(r[1])
		held.append([r[0], i, null])
	var left: Array = (load("res://world/ranch.gd") as Script).call("one_with_a_name", held)
	assert_eq(left.size(), 1)
	assert_eq((left[0][1] as PonyInstance).data_id, &"derpyhooves")
