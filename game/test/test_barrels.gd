extends GutTest
## BARRELS THAT SMASH (world/barrels.gd): the same things in them whoever breaks them, small money, back on another day, nopony who was
## sent, and E only when there is nothing else.

const Barrels := preload("res://world/barrels.gd")
const Ground := preload("res://world/open_ground.gd")


class FakeStory extends RefCounted:
	var v := {}
	func get_var(k: String, d: Variant = 0) -> Variant:
		return v.get(k, d)
	func set_var(k: String, x: Variant) -> void:
		v[k] = x


class Pouch extends RefCounted:
	var has := {}
	func add(id: StringName, n: int) -> void:
		has[id] = int(has.get(id, 0)) + n


class FakeRanch extends Node3D:
	var free := true
	var menu := ""
	var sent: Array = []
	var kept: Array = []
	var paid := 0
	var pouch := Pouch.new()
	var story := FakeStory.new()
	func _nothing_on() -> bool: return free
	func blocking_menu() -> String: return menu
	func get_story() -> Object: return story
	func _gone_named_ids() -> Array: return sent
	func _not_in_the_wild() -> Array: return sent
	func _owned_named_ids() -> Array: return kept
	func _current_inventory() -> Object: return pouch
	func _pay_winnings(n: int) -> void: paid += n
	func _toast(_t: String) -> void: pass


class You extends CharacterBody3D:
	var visuals := Node3D.new()
	var carried := Vector3.INF
	var holds := false
	var _visual_yaw := 0.0
	func _init() -> void:
		add_child(visuals)
	func is_carrying() -> bool: return holds
	func carry_to(at: Vector3, _still := false) -> void:
		carried = at
		global_position = at
	func carried_facing(_yaw: float) -> void: pass
	func let_go() -> void: carried = Vector3.INF


var ranch: FakeRanch
var b: Node3D
var you: You


func before_each() -> void:
	ranch = add_child_autofree(FakeRanch.new())
	you = You.new()
	ranch.add_child(you)
	you.add_child(preload("res://assets/models/games/sm_bit.glb").instantiate())
	b = Barrels.new()
	ranch.add_child(b)
	b.call("setup", ranch, you, func(_x: float, _z: float) -> float: return 0.0)
	b.set_process(false)
	b.set_physics_process(false)
	(b.get("_todo") as Array).clear()


func test_the_same_in_it_whoever_breaks_it_and_after_a_load() -> void:
	for i in Barrels.SPOTS.size():
		assert_eq(Barrels.inside(i, 9), Barrels.inside(i, 9))
	# Nothing in how it is settled knows what you are.
	assert_eq(Barrels.new().get_method_list().filter(func(m: Dictionary) -> bool: return m.name == "inside")[0].args.size(), 3)


func test_small_money() -> void:
	var most := 0
	var all := 0
	for day in range(1, 201):
		var today := 0
		for i in Barrels.SPOTS.size():
			var w := Barrels.inside(i, day)
			var n := 0
			if w[0] == &"bits":
				n = w[1]
			elif w[0] == &"again":
				var inner := Barrels.inside(i, day, 1)
				n = inner[1] if inner[0] == &"bits" else 0
			today += n
		most = maxi(most, today)
		all += today
	var mean := all / 200.0
	gut.p("all %d of them: %.1f bits on a day, %d at the most; half that a day in the long run" % [Barrels.SPOTS.size(), mean, most])
	assert_lt(mean, 65.0)
	assert_lt(most, 100)


func test_now_and_then_somepony() -> void:
	var days := 0
	for d in 90:
		if Barrels.hides_in(d) >= 0:
			days += 1
	assert_between(days, 45, 70)


func test_a_broken_one_is_back_on_another_day() -> void:
	b.call("tick", 1, 4)
	ranch.story.set_var(Barrels.VAR, {"3": 4})
	assert_false(b.call("_is_whole", 3))
	b.call("tick", 1, 5)
	assert_false(b.call("_is_whole", 3))
	b.call("tick", 1, 6)
	assert_true(b.call("_is_whole", 3))


func test_a_sent_pony_is_never_in_one() -> void:
	assert_true(b.call("_may_hide", &"berrypunch"))
	ranch.sent = ["berrypunch"]
	assert_false(b.call("_may_hide", &"berrypunch"))
	ranch.sent = []
	ranch.kept = [&"berrypunch"]
	assert_false(b.call("_may_hide", &"berrypunch"))


func test_everypony_who_hides_is_somepony_we_have_and_says_one_short_thing() -> void:
	for id: StringName in Barrels.LINES:
		assert_true(ResourceLoader.exists("res://data/ponies/%s.tres" % id), id)
		assert_lt(String(Barrels.LINES[id]).split(" ").size(), 6)


func _by(i: int) -> void:
	b.call("tick", 1, 1)
	b.call("_stand_up", i)
	var s: Array = Barrels.SPOTS[i]
	you.global_position = Vector3(s[0] + 1.4, 0, s[1])


func test_e_is_only_taken_when_nothing_else_is_on() -> void:
	_by(3)
	# (On the floor is what the engine says after a step; the rest is ours.)
	var on_floor := you.is_on_floor()
	ranch.free = false
	assert_eq(b.call("offer", you.global_position), "")
	ranch.free = true
	ranch.menu = "market"
	assert_eq(b.call("offer", you.global_position), "")
	ranch.menu = ""
	you.holds = true
	assert_eq(b.call("offer", you.global_position), "")
	assert_false(on_floor)


func test_words_are_few() -> void:
	b.set("state", 2)
	assert_lte(String(b.call("offer", Vector3.ZERO)).replace(":", "").split(" ").size(), 3)
	b.set("state", 0)


func test_it_flies_bursts_pays_and_is_gone_for_each_of_the_ways() -> void:
	var paid := []
	for how in [&"air", &"roll"]:
		ranch.story.v = {}
		ranch.paid = 0
		ranch.pouch.has = {}
		b.set("day", 1)
		b.call("_stand_up", 3)
		await wait_physics_frames(2)
		var u: Dictionary = (b.get("_up") as Array).back()
		b.call("_send", u, Vector3(8, 3, 0), Vector3(0, 0, -8), how)
		for k in 400:
			b.call("_process", 1.0 / 60.0)
		assert_true((b.get("_loose") as Array).is_empty())
		assert_true((b.get("_bits") as Array).is_empty(), "the pieces are swept")
		assert_true(b.call("broken").has("3"))
		paid.append([ranch.paid, ranch.pouch.has])
	assert_eq(paid[0], paid[1])


func test_they_stand_where_there_is_room() -> void:
	for s: Array in Barrels.SPOTS:
		assert_true(s[3] in [&"sm_barrel", &"sm_crate"])
	for i in Barrels.SPOTS.size():
		for j in i:
			var d := Vector2(Barrels.SPOTS[i][0] - Barrels.SPOTS[j][0], Barrels.SPOTS[i][1] - Barrels.SPOTS[j][1]).length()
			assert_gt(d, 1.1, "%d and %d stand in one another" % [i, j])


## No path, door or game is ever shut by one: they stand up against a wall, so what a game finds open round it is open still; what is
## thrown about has nothing solid in it.
func test_they_stand_against_a_wall_and_nothing_loose_is_solid() -> void:
	var was := RnlLayout.active
	RnlLayout.active = true
	if Ground.ready():
		for i in Barrels.SPOTS.size():
			var s: Array = Barrels.SPOTS[i]
			assert_lt(Ground.room(s[0], s[1]), 1.6, "%d stands out in the open: %.1f" % [i, Ground.room(s[0], s[1])])
	else:
		fail_test("no map of the open ground")
	RnlLayout.active = was
	b.set("day", 1)
	b.call("_smaller", 3, &"sm_barrel", 1.0, Vector3(4, 0.6, 4))
	b.call("_burst", (b.call("_stand_one", &"sm_barrel", Vector3.ZERO, 0.0, 3, 1.0) as Dictionary).n, &"sm_barrel", 3, 1.0, Vector3(0, 0.6, 0), Vector3.RIGHT, Vector3.ZERO)
	await wait_physics_frames(3)
	for c: CollisionObject3D in b.find_children("*", "CollisionObject3D", true, false):
		assert_eq(c.collision_layer, 0, "solid, and in the way")
