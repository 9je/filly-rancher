extends GutTest
## THE PLACES BETWEEN THE PLACES (world/valley_places.gd): eleven, each with one thing on E; paid for once; none on ground the ponies'
## games need; and whatever has hold of you lets go.

const Valley := preload("res://world/valley_places.gd")
const Ground := preload("res://world/open_ground.gd")
const Leaves := preload("res://world/place_leaves.gd")
const Hearts := preload("res://world/place_hearts.gd")
const Number := preload("res://world/flank_number.gd")
const Ice := preload("res://world/place_ice.gd")
const Dogs := preload("res://world/place_dogs.gd")
const Frogs := preload("res://world/place_frogs.gd")


class FakeStory extends RefCounted:
	var vars := {}
	func get_var(k: String, d: Variant = null) -> Variant: return vars.get(k, d)
	func set_var(k: String, v: Variant) -> void: vars[k] = v


class FakeRanch extends Node3D:
	var paid := 0
	var hunt: Variant = null
	var gone: Array = []
	var owned: Array = []
	var tale := FakeStory.new()
	var playing := false
	var toasts: Array[String] = []
	func get_story() -> Object: return tale
	func at_a_game() -> bool: return playing
	func _not_in_the_wild() -> Array: return gone
	func _owned_named_ids() -> Array: return owned
	func _pay_winnings(n: int) -> void: paid += n
	func _toast(t: String) -> void: toasts.append(t)


class You extends CharacterBody3D:
	var held := false
	func carry_to(at: Vector3, _still := false) -> void:
		held = true
		global_position = at
	func carried_facing(_y: float, _t := 0.0, _p := &"") -> void: pass
	func let_go() -> void: held = false


## (What stood here before these did.)
const OLD := 11
var ranch: FakeRanch
var v: Node3D
var you: You
var _was := false


func before_each() -> void:
	_was = RnlLayout.active
	RnlLayout.active = true
	ranch = add_child_autofree(FakeRanch.new())
	you = You.new()
	ranch.add_child(you)
	v = Valley.new()
	ranch.add_child(v)
	v.call("setup", ranch, you, func(_x: float, _z: float) -> float: return 0.0)
	while not bool(v.call("ready_all")):
		await get_tree().process_frame


func after_each() -> void:
	RnlLayout.active = _was


func _at(x: float, z: float, y := 0.0) -> void:
	you.global_position = Vector3(x, y, z)
	v.call("tick", 1, 0)


func _place(id: String) -> Node3D:
	return (v.get("up") as Dictionary)[id]


func _run(id: String, secs: float) -> void:
	for i in int(secs * 60.0):
		for f: String in ["_physics_process", "_process"]:
			if _place(id).has_method(f):
				_place(id).call(f, 1.0 / 60.0)


func test_there_are_eleven_and_each_offers_one_thing() -> void:
	assert_eq((v.get("up") as Dictionary).size(), 11)
	for at: Array in [[5.5, 53.5, "ask what's wrong"], [-69.0, 87.0, "take a number"], [59.5, -124.8, "skate"], [0.0, -119.0, "drink"],
			[100.0, 5.0, "bounce"], [-72.4, -87.6, "look"], [109.0, -72.5, "say hello"], [-115.3, 109.5, "take it", 0.3],
			[126.0, 79.0, "wash"], [-106.5, -106.0, "dig"], [-3.4, 101.0, "pick up"]]:
		_at(at[0], at[1], at[3] if at.size() > 3 else 0.0)
		assert_eq(String(v.call("offer", you.global_position)), at[2])


func test_nothing_is_offered_during_a_game_or_from_afar() -> void:
	_at(109.0, -72.5)
	ranch.playing = true
	assert_eq(String(v.call("offer", you.global_position)), "")
	assert_false(bool(v.call("use")))
	ranch.playing = false
	_at(80.0, -60.0)
	assert_eq(String(v.call("offer", you.global_position)), "")


func test_a_place_is_paid_for_once() -> void:
	_at(109.0, -72.5)
	assert_true(bool(v.call("use")))
	assert_eq(ranch.paid, Valley.PAY)
	_run("tom", 5.0)
	assert_true(bool(v.call("use")))
	assert_eq(ranch.paid, Valley.PAY)
	assert_eq(ranch.tale.vars.valley_seen, ["tom"])


func test_the_last_one_pays_for_all() -> void:
	ranch.tale.vars.valley_seen = ["river", "leaves", "temple", "ice", "hearts", "cloud", "star", "falls", "dogs", "frogs"]
	_at(109.0, -72.5)
	v.call("use")
	assert_eq(ranch.paid, Valley.PAY_ALL)


func test_the_games_keep_their_open_ground() -> void:
	for f: Vector2 in Ground.FIELDS:
		for t: Vector3 in Ground.SINCE.slice(OLD):
			assert_gt(Vector2(t.x, t.y).distance_to(f) - t.z, 6.0, "%s stands in the open spot at %s" % [t, f])


## (Loaded again, the wish, the idol and the figure eight all paid once more: the day was only in the place's own head.)
func test_what_paid_today_does_not_pay_again_after_a_load() -> void:
	_place("ice").call("_bow")
	_place("temple").call("_got_it")
	_at(-69.0, -85.4)
	v.call("tick", 3, 0)
	assert_eq(String(v.call("offer", you.global_position)), "make a wish")
	v.call("use")
	var paid := ranch.paid
	assert_gt(paid, 60)
	v.free()
	v = Valley.new()
	ranch.add_child(v)
	v.call("setup", ranch, you, func(_x: float, _z: float) -> float: return 0.0)
	while not bool(v.call("ready_all")):
		await get_tree().process_frame
	_place("ice").call("_bow")
	v.call("tick", 3, 0)
	assert_ne(String(v.call("offer", you.global_position)), "make a wish")
	_at(-115.3, 109.5, 0.3)
	assert_ne(String(v.call("offer", you.global_position)), "take it")
	assert_eq(ranch.paid, paid)
	v.call("tick", 1, 1)
	assert_eq(String(v.call("offer", you.global_position)), "take it", "and in the morning it is there again")


func test_he_gets_his_mustache_and_the_river_a_crossing() -> void:
	_at(5.5, 53.5)
	var p := _place("river")
	var humps: Array = p.get("_humps")
	assert_false((humps[2] as Node3D).visible)
	v.call("use")
	assert_eq(String(v.call("offer", you.global_position)), "", "he is busy wailing")
	_run("river", 5.0)
	assert_eq(String(v.call("offer", you.global_position)), "give him some of your tail")
	v.call("use")
	_run("river", 4.0)
	assert_eq(int(ranch.tale.vars.valley_steven), 2)
	assert_true((humps[2] as Node3D).visible)
	await get_tree().process_frame
	for b: CollisionShape3D in (humps[2] as Node3D).find_children("*", "CollisionShape3D", true, false):
		assert_false(b.disabled)
	assert_eq(String(v.call("offer", you.global_position)), "say hello")


func test_walk_off_while_he_puts_it_on_and_he_has_it_all_the_same() -> void:
	_at(5.5, 53.5)
	v.call("use")
	_run("river", 5.0)
	v.call("use")
	_at(100.0, -100.0)
	assert_eq(int(ranch.tale.vars.valley_steven), 2)


func test_the_leaves_come_down_for_a_gallop_only_and_are_back_in_the_morning() -> void:
	_at(-97.0, 80.0)
	var p := _place("leaves")
	you.velocity = Vector3(2, 0, 0)
	_run("leaves", 0.5)
	assert_eq((p.get("bare") as Dictionary).size(), 0)
	you.velocity = Vector3(6, 0, 0)
	_run("leaves", 0.5)
	assert_gt((p.get("bare") as Dictionary).size(), 0)
	v.call("tick", 0, 1)
	assert_eq((p.get("bare") as Dictionary).size(), 0)


func test_the_race_is_timed_and_pays_once_a_day() -> void:
	_at(Leaves.LINE[0].x, Leaves.LINE[0].y)
	v.call("use")
	_run("leaves", 3.0)
	var p := _place("leaves")
	var s := 0.0
	while s < Leaves.long():
		var at := Leaves.along(s)
		you.global_position = Vector3(at.x, 0, at.y)
		p.call("_process", 1.0 / 60.0)
		s += 0.1
	assert_gt(float(ranch.tale.vars.valley_run_best), 3.0)
	assert_eq(ranch.paid, Valley.PAY + Leaves.PAY)


func test_those_who_were_sent_are_withdrawn() -> void:
	ranch.gone = [&"derpyhooves"]
	_place("leaves").call("_write")
	var t: String = (_place("leaves").get("_list") as Label3D).text
	assert_string_contains(t, "Derpy  withdrawn")
	assert_string_contains(t, "Applejack  running late")


## At the line, with these caught; then round at `pace`, till a while after you are in.
func _race(owned: Array, pace: float, arrow_right: bool) -> Node3D:
	ranch.owned = owned
	_at(Leaves.LINE[0].x, Leaves.LINE[0].y)
	var p := _place("leaves")
	p.set("_right_way", arrow_right)
	v.call("use")
	_run("leaves", 1.0)
	assert_true(you.held, "held to the line while it counts")
	_run("leaves", 2.2)
	assert_false(you.held)
	assert_eq((p.get("pack") as Array).size(), owned.filter(func(id: StringName) -> bool: return not ranch.gone.has(id)).size())
	var s := 0.0
	while int(p.get("state")) == Leaves.RUN:
		s += pace / 60.0
		var at := Leaves.along(s)
		you.global_position = Vector3(at.x, 0, at.y)
		_run("leaves", 0.0167)
	return p


func _how(p: Node3D, id: StringName) -> Dictionary:
	return p.call("_one", id)


func test_the_two_of_them_tie_for_last() -> void:
	var p := _race([&"applejack", &"rainbowdash", &"twilight"], 7.4, true)
	assert_eq(int(p.call("place")), 1, "you ran it well")
	_run("leaves", 7.0)
	var aj := _how(p, &"applejack")
	var rd := _how(p, &"rainbowdash")
	assert_eq(float(aj.home), float(rd.home))
	assert_gt(float(rd.home), float(_how(p, &"twilight").home))


func test_leave_the_arrow_wrong_and_nopony_holds_her() -> void:
	var p := _race([&"applejack", &"rainbowdash"], 7.4, false)
	_run("leaves", 3.0)
	assert_eq(String(_how(p, &"applejack").how), "lost")
	assert_gt(float(_how(p, &"rainbowdash").home), 0.0)


func test_a_pony_who_was_sent_does_not_run() -> void:
	ranch.gone = [&"applejack"]
	var p := _race([&"applejack", &"twilight"], 7.4, true)
	assert_eq(_how(p, &"applejack"), {})


func test_beating_the_time_pays_more() -> void:
	_race([], 7.4, true)
	assert_eq(ranch.paid, Valley.PAY + Leaves.PAY + Leaves.PAY_FAST)


func test_her_number_lies_on_both_her_flanks() -> void:
	for id: StringName in [&"applejack", &"lyra", &"caramel"]:
		var a := StageActor.spawn(ranch, id, Vector3.ZERO)
		var n := Number.put_on(a, 8)
		assert_not_null(n, "%s" % id)
		if n != null:
			assert_gt(n.get_aabb().size.x, 0.35, "one on either side")
		a.free()


func test_smitten_you_go_to_it_and_are_let_go() -> void:
	_at(0.0, -119.0)
	v.call("use")
	var near := INF
	for i in int((Hearts.EVERY * 4 + 1.0) * 60.0):
		_run("hearts", 0.0167)
		near = minf(near, Vector2(you.global_position.x, you.global_position.z).distance_to(Hearts.DEAR))
	assert_lt(near, 1.0)
	assert_false(you.held)
	assert_false(bool(_place("hearts").get("busy")))


func test_out_of_the_temple_in_time_you_are_paid() -> void:
	_at(-115.3, 109.5, 0.3)
	v.call("use")
	var had := ranch.paid
	you.global_position = Vector3(-104.0, 0, 109.5)
	_run("temple", 5.2)
	assert_eq(ranch.paid - had, 40)
	_run("temple", 7.0)
	assert_eq(float(_place("temple").get("_t")), -1.0)


func test_too_slow_and_it_lets_you_out_with_nothing() -> void:
	_at(-115.3, 109.5, 0.3)
	v.call("use")
	var had := ranch.paid
	_run("temple", 5.2)
	await get_tree().process_frame
	assert_false((_place("temple").get("_bar") as CollisionShape3D).disabled)
	_run("temple", 7.0)
	await get_tree().process_frame
	assert_true((_place("temple").get("_bar") as CollisionShape3D).disabled)
	assert_eq(ranch.paid, had)
	assert_true((_place("temple").get("_idol") as Node3D).visible)


func test_you_never_leave_the_ice_till_you_stop() -> void:
	_at(59.5, -124.8)
	v.call("use")
	assert_true(bool(_place("ice").get("busy")))
	for i in 900:
		_place("ice").call("glide", Vector3(sin(i * 0.013), 0, cos(i * 0.021)), 1.0 / 60.0)
		assert_true(bool(_place("ice").call("inside", _place("ice").get("_pos"), 1.001)) if i % 60 == 0 else true)
	assert_eq(String(v.call("offer", you.global_position)), "stop")
	v.call("use")
	assert_false(you.held)
	assert_false(bool(_place("ice").get("busy")))


func test_a_figure_eight_is_seen_and_a_circle_is_not() -> void:
	_at(59.5, -124.8)
	v.call("use")
	var p := _place("ice")
	var had := ranch.paid
	for i in 400:
		p.call("_eight", 0.03)
	assert_eq(ranch.paid, had)
	for i in 220:
		p.call("_eight", -0.03)
	assert_eq(ranch.paid, had + 25)


func test_the_clouds_throw_you_up_and_let_go() -> void:
	_at(100.0, 5.0)
	v.call("use")
	assert_true(bool(_place("cloud").get("busy")))
	_run("cloud", 5.0)
	assert_false(you.held)
	assert_gt(you.global_position.y, 14.0)
	assert_eq(String(v.call("offer", you.global_position)), "hop off")
	v.call("use")
	_run("cloud", 5.0)
	assert_lt(you.global_position.y, 1.0)
	assert_false(you.held)


func test_her_house_is_to_let_once_she_is_sent() -> void:
	assert_false((_place("cloud").get("_let") as Node3D).visible)
	ranch.gone = [&"rainbowdash"]
	v.call("tick", 2, 0)
	assert_true((_place("cloud").get("_let") as Node3D).visible)


func test_the_telescope_gives_you_back() -> void:
	_at(-72.4, -87.6)
	v.call("use")
	assert_true(bool(_place("star").get("busy")))
	_run("star", 0.2)
	assert_true(you.held)
	_at(100.0, 100.0)
	assert_false(bool(_place("star").get("busy")))
	assert_false(you.held)


func test_a_wish_is_for_the_night_and_one_a_day() -> void:
	_at(-69.0, -85.4)
	assert_eq(String(v.call("offer", you.global_position)), "take a cookie")
	v.call("tick", 3, 0)
	assert_eq(String(v.call("offer", you.global_position)), "make a wish")
	v.call("use")
	assert_eq(String(v.call("offer", you.global_position)), "")


func test_three_times_he_is_dug_for_and_then_whined_at() -> void:
	_at(-106.5, -106.0)
	v.call("use")
	var p := _place("dogs")
	var had := ranch.paid
	for n in 3:
		var secs := 0.0
		while String(v.call("offer", you.global_position)) != "dig":
			_run("dogs", 0.1)
			secs += 0.1
			assert_lt(secs, 6.0, "he stops somewhere")
			if secs > 6.0:
				return
			var h: Vector2 = Dogs.HOLES[int(p.get("_hole"))]
			_at(h.x + 1.0, h.y)
		v.call("use")
	assert_eq(String(v.call("offer", you.global_position)), "whine")
	v.call("use")
	p.call("_yours")
	assert_eq(ranch.paid - had, Dogs.PAY)
	p.call("stop")
	_at(-106.5, -106.0)
	assert_eq(String(v.call("offer", you.global_position)), "", "one a day")
	v.call("tick", 1, 1)
	assert_eq(String(v.call("offer", you.global_position)), "dig")


func test_too_slow_and_he_goes_on() -> void:
	_at(-106.5, -106.0)
	v.call("use")
	_run("dogs", 40.0)
	assert_eq(int(_place("dogs").get("caught")), 0)


func test_you_can_get_from_hole_to_hole_before_he_leaves() -> void:
	for a in Dogs.HOLES:
		for b in Dogs.HOLES:
			assert_lt(a.distance_to(b) / 5.2, Dogs.STAYS[Dogs.STAYS.size() - 1] + a.distance_to(b) / Dogs.PACE)


func test_five_frogs_are_picked_up_and_the_sixth_comes_down() -> void:
	var p := _place("frogs")
	var had := ranch.paid
	for q in Frogs.FROGS:
		_at(q.x, q.y + 1.0)
		assert_eq(String(v.call("offer", you.global_position)), "pick up")
		v.call("use")
	assert_eq(int(p.get("got")), 5)
	_run("frogs", 2.6)
	assert_eq(int(p.get("got")), 6)
	_at(Frogs.CART.x + 2.0, Frogs.CART.y)
	assert_eq(String(v.call("offer", you.global_position)), "all aboard")
	v.call("use")
	await get_tree().create_timer(2.4).timeout
	assert_eq(ranch.paid - had, Valley.PAY + Frogs.PAY)
	assert_eq(String(v.call("offer", you.global_position)), "")


func test_a_frog_hops_for_a_run_and_not_for_a_walk() -> void:
	var p := _place("frogs")
	var q := Frogs.FROGS[0]
	_at(q.x, q.y + 1.0)
	you.velocity = Vector3(1.8, 0, 0)
	_run("frogs", 0.1)
	assert_eq((p.get("_is") as Array)[0], 0)
	you.velocity = Vector3(6, 0, 0)
	_run("frogs", 0.1)
	assert_eq((p.get("_is") as Array)[0], 1)


func test_you_leave_a_rainbow_only_at_a_gallop() -> void:
	_at(126.0, 79.0)
	v.call("use")
	var w := ranch.find_child("RainbowWake*", true, false)
	assert_not_null(w)
	for i in 20:
		you.global_position.x -= 0.03
		you.velocity = Vector3(-1.8, 0, 0)
		w.call("_process", 1.0 / 60.0)
	assert_eq((w.get("_way") as Array).size(), 0)
	for i in 60:
		you.global_position.x -= 0.12
		you.velocity = Vector3(-7.0, 0, 0)
		w.call("_process", 1.0 / 60.0)
	assert_gt((w.get("_way") as Array).size(), 8)
	assert_lte((w.get("_way") as Array).size(), 31)


func test_what_the_new_boards_say_is_short_and_plain() -> void:
	for f: String in ["falls", "dogs", "frogs"]:
		var src := FileAccess.get_file_as_string("res://world/place_%s.gd" % f)
		assert_false(src.contains(char(0x2014)), f)
