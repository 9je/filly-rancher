extends GutTest
## Rainbow Dash's day (char_games/rainbowdash.gd): four events, a miss costs only the one you are at, and
## whatever she is in the middle of when you walk off, she is an ordinary pony again afterwards.
const PonyScene := preload("res://actors/pony/pony.tscn")
const GameScript := preload("res://char_games/rainbowdash.gd")
const DT := 1.0 / 30.0

class World extends Node3D:
	func height_at(_x: float, _z: float) -> float:
		return 0.0
	func tree_near(_p: Vector3, _r: float) -> Vector3:
		return Vector3.INF


var her: Node3D
var you: CharacterBody3D
var g: Node3D


func _game(turn: int, tier := 0) -> void:
	var w := World.new()
	add_child_autofree(w)
	her = PonyScene.instantiate()
	her.position = Vector3(0, 0, -4)
	w.add_child(her)
	her.call("setup", load("res://data/ponies/rainbowdash.tres"))
	her.set_process(false)
	you = CharacterBody3D.new()
	w.add_child(you)
	you.global_position = Vector3(0, 0, 8)
	GameScript.ask_seed = turn
	g = GameScript.new()
	g.pony = her
	g.player = you
	g.world = w
	g.tier = tier
	w.add_child(g)
	g.set_process(false)
	g.begin()
	var n := 0
	while n < 300 and not (g._set and g._jobs.is_empty()):
		n += 1
		_tick()
	# (She runs her lap by her own legs, and a test does not wait for that.)

	g.phase = &"play"
	g.start_play()
	assert_eq(g.phase, &"play", "she has shown it")


func after_each() -> void:
	GameScript.ask_seed = -1


func _tick() -> void:
	g._process_game(DT, Vector2(her.global_position.x - you.global_position.x, her.global_position.z - you.global_position.z).length())


func _at(st: StringName) -> void:
	g.stage_i = g.stages.find(st)
	g._enter(st)


func test_the_order_and_the_barrels_go_by_the_turn() -> void:
	var orders := {}
	var weaves := {}
	for turn in 6:
		_game(turn)
		orders[str(g.stages)] = true
		weaves[g._weave] = true
		assert_eq(g.stages[0], &"race", "it begins with what she showed")
		assert_eq(g.stages[3], &"last")
		g.queue_free()
	assert_eq(orders.size(), 2)
	assert_gt(weaves.size(), 1)


func test_a_miss_costs_the_event_and_not_the_day() -> void:
	_game(0)
	for st: StringName in [&"bell", &"rope", &"last"]:
		_at(st)
		for i in 20:
			_tick()
		var k: int = g.stage_i
		g.fail()
		assert_eq(g.stage_i, k, "still at " + st)
		assert_false(g.done)


func test_left_in_the_middle_she_is_herself_again() -> void:
	for st: StringName in [&"race", &"bell", &"rope", &"last"]:
		_game(1)
		var skel := her.find_children("*", "Skeleton3D", true, false)[0]
		_at(st)
		for i in 150:
			_tick()
		g.free()
		await wait_process_frames(2)
		assert_false(her.get("posed"), "%s: she walks by herself" % st)
		assert_true(her.visible)
		var pins := skel.get_children().filter(func(n: Node) -> bool: return n.has_meta(&"kit_pin"))
		assert_eq(pins, [], "%s: nothing left tied to her" % st)
