extends GutTest
## Too many Pinkies (world/pinkie_day.gd, pinkie_play.gd): both parts end whatever you do, and what is remembered is right.
const DayScript := preload("res://world/pinkie_day.gd")
const PlayScript := preload("res://world/pinkie_play.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const DT := 1.0 / 30.0


class Tale:
	var flags := {}
	var vars := {}
	func has_flag(f: String) -> bool:
		return flags.has(f)
	func set_flag(f: String) -> void:
		flags[f] = true
	func get_var(k: String, d: Variant = null) -> Variant:
		return vars.get(k, d)
	func set_var(k: String, v: Variant) -> void:
		vars[k] = v


class State:
	var story := Tale.new()


class Home extends Node3D:
	var _game_state := State.new()
	var sent: Array = []
	func _delivered_named_ids() -> Array:
		return sent


var home: Home
var you: CharacterBody3D
var s: Node3D
var p: PlayScript


func before_each() -> void:
	seed(5)
	home = Home.new()
	add_child_autofree(home)
	you = CharacterBody3D.new()
	home.add_child(you)
	s = DayScript.new()
	home.add_child(s)
	s.call("setup", home, you, func(_x: float, _z: float) -> float: return 0.0)
	p = s.get("play")


func after_each() -> void:
	for a: StringName in [&"move_left", &"move_right", &"move_forward", &"move_back", &"jump", &"interact"]:
		Input.action_release(a)


func _ready_up(what: Callable) -> void:
	for i in 900:
		if what.call():
			return
		await get_tree().process_frame
	fail_test("never made ready")


func _run(most: float) -> float:
	p.set_process(false)
	var t := 0.0
	while not p.over and t < most:
		p._process(DT)
		t += DT
	return t


func test_the_round_ends_with_no_keys_and_counts_every_one() -> void:
	await _ready_up(p.ready_green)
	p.start_round()
	var t := _run(120.0)
	assert_true(p.over, "over after %.0f s" % t)
	assert_lt(t, PlayScript.LAST + 1.0)
	assert_eq(p._all.filter(func(c: PlayScript.Copy) -> bool: return c.is_ == PlayScript.IN).size(), PlayScript.MANY - p.left)
	assert_between(p.standing, 0, 4)
	p.strike()
	assert_null(p._set)
	assert_false(p.is_processing())


func test_nopony_leaves_the_green_but_by_the_tent() -> void:
	await _ready_up(p.ready_green)
	p.start_round()
	p.set_process(false)
	var ways: Array[StringName] = [&"move_left", &"move_forward", &"move_right", &"move_back"]
	for i in 1500:
		if i % 25 == 0:
			for a in ways:
				Input.action_release(a)
			Input.action_press(ways[randi() % 4])
		p._process(DT)
		for c in p._all:
			if c.is_ != PlayScript.IN and not PlayScript.FIELD.grow(6.0).has_point(c.p):
				fail_test("one is at %s, doing %d" % [c.p, c.is_])
				return
		assert_true(PlayScript.FIELD.grow(1.5).has_point(p._p))
	p.strike()


func test_the_wall_ends_with_no_keys_and_the_right_one_is_left() -> void:
	await _ready_up(p.ready_room)
	p.start_watch()
	var t := _run(200.0)
	assert_true(p.over, "over after %.0f s" % t)
	assert_eq(p._left_in(), 1)
	assert_lt(p.last_one().air, 0.0)
	p.strike()


func test_a_wrong_one_is_no_loss_and_the_right_one_goes_up() -> void:
	await _ready_up(p.ready_room)
	p.start_watch()
	p.set_process(false)
	p.point()
	assert_eq(p.wrong, 1)
	assert_eq(p._left_in(), PlayScript.MANY)
	var bad := p._all.filter(func(c: PlayScript.Copy) -> bool: return c.bad >= 0.0)
	p._at = p._all.find(bad[0])
	p.point()
	assert_eq(p.picked, 1)
	assert_gte((bad[0] as PlayScript.Copy).air, 0.0)
	p.strike()


func test_every_seat_can_be_come_to() -> void:
	await _ready_up(p.ready_room)
	p.sit_down()
	var seen := {0: true}
	var todo := [0]
	while not todo.is_empty():
		p._at = todo.pop_back()
		for w: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var to := p._next_seat(w)
			if to >= 0 and not seen.has(to):
				seen[to] = true
				todo.append(to)
	assert_eq(seen.size(), PlayScript.MANY)
	p.strike()


func test_night_lets_them_go_and_pays_nothing() -> void:
	var paid := [0]
	s.set("pay", func(n: int) -> void: paid[0] += n)
	s.set("state", s.HOLDING)
	s.call("_let_go", true)
	assert_true(home._game_state.story.has_flag("pk_done"))
	assert_false(home._game_state.story.has_flag("pk_sold"))
	assert_eq(paid[0], 0)
	assert_eq(s.get("state"), s.CLOSED)


func test_whose_paint_and_who_stands_in() -> void:
	assert_eq(s.call("paint_of"), DayScript.LAVENDER)
	assert_eq(s.call("host_id"), &"twilight")
	home.sent = ["twilight", "rarity", "pinkiepie"]
	assert_true(s.call("sent_off"))
	assert_eq(s.call("host_id"), &"applejack")
	home.sent = DayScript.HOSTS.map(func(i: StringName) -> String: return String(i))
	assert_eq(s.call("host_id"), &"")
