extends GutTest
## Pinkie Pie's, Starlight Glimmer's and Fluttershy's games (char_games/, 2026-12-25): wherever you walk off, she has all of
## herself again and stands on her own legs; and each turn of events is another one.
const PonyScene := preload("res://actors/pony/pony.tscn")
const DT := 1.0 / 30.0

class World extends Node3D:
	func height_at(_x: float, _z: float) -> float:
		return 0.0
	func tree_near(_p: Vector3, _r: float) -> Vector3:
		return Vector3.INF


var her: Node3D
var you: CharacterBody3D
var g: Node3D


func _game(id: String, turn: int) -> void:
	var script: GDScript = load("res://char_games/%s.gd" % id)
	var w := World.new()
	add_child_autofree(w)
	her = PonyScene.instantiate()
	her.position = Vector3(0, 0, -4)
	w.add_child(her)
	her.call("setup", load("res://data/ponies/%s.tres" % id))
	her.set_process(false)
	you = CharacterBody3D.new()
	w.add_child(you)
	you.global_position = Vector3(0, 0, 8)
	script.set(&"ask_seed", turn)
	g = script.new()
	g.pony = her
	g.player = you
	g.world = w
	w.add_child(g)
	g.set_process(false)
	g.begin()
	for i in 20:
		_tick()
	g.phase = &"play"
	g.start_play()
	script.set(&"ask_seed", -1)


func _tick() -> void:
	g._process_game(DT, 5.0)


func _herself(what: String) -> void:
	assert_false(her.get("posed"), what + ": she walks by herself")
	assert_true(her.visible, what + ": there she is")
	var sk := her.find_children("*", "Skeleton3D", true, false)[0]
	var tail := sk.find_child("Tail", true, false) as Node3D
	if tail != null:
		assert_true(tail.visible, what + ": tail and all")
	assert_eq(sk.get_children().filter(func(n: Node) -> bool: return n.has_meta(&"kit_pin")), [], what + ": nothing tied to her")


func test_pinkie_is_all_there_wherever_you_leave_her() -> void:
	for where: String in ["peek", "cups", "under", "cannon", "cake"]:
		_game("pinkiepie", 1)
		for i in 15:
			_tick()
		match where:
			"cups":
				g.stage = &"cups"
				g._cup(&"found")
			"under":
				g.stage = &"cups"
				g._lay_row()
				g.stage = &"under"
			"cannon":
				g._roll_in()
			"cake":
				g._roll_in()
				g._to = g.cake.global_position
				g._landed()
		for i in 75:
			_tick()
		g.free()
		await wait_process_frames(2)
		_herself(where)


## The cups never lose her: the one she is in is the one she went into, wherever it has gone.
func test_the_cups_play_fair() -> void:
	for turn in 4:
		_game("pinkiepie", turn)
		g.stage = &"cups"
		g._cup(&"found")
		var n := 0
		while g.cup != &"swap" and n < 400:
			n += 1
			_tick()
		var cup: Node3D = g.things[g.at]
		while g.cup != &"pick" and n < 1200:
			n += 1
			_tick()
		assert_eq(g.cup, &"pick")
		assert_eq(g.things[g.at], cup)
		for i in 3:
			assert_lt((g.things[i].global_position - g.spots[i]).length(), 0.05, "it stands where it is said to")
			for j in i:
				assert_gt((g.spots[i] - g.spots[j]).length(), 2.0, "and not in another")
		g.free()


func test_starlight_runs_it_backwards_to_where_it_began() -> void:
	_game("starlightglimmer", 0)
	g._mode = &"two"
	g.hits = g.need + g.twos - 1
	var here := you.global_position
	var hers: Vector3 = her.global_position
	g._vanish(g._far_from(here), 2.0)
	var spot: int = g.true_i
	for i in 60:
		you.global_position = here.lerp(g.spots[spot], minf(i / 50.0, 1.0))
		_tick()
		if g._mode == &"spell":
			break
	assert_eq(g._mode, &"spell", "you had her")
	var n := 0
	while g._mode == &"spell" and n < 400:
		n += 1
		_tick()
	assert_eq(g._mode, &"again")
	assert_lt(Vector2(her.global_position.x - hers.x, her.global_position.z - hers.z).length(), 1.5, "she is where she was")
	assert_eq(g.true_i, spot, "and will come out where she did")
	g.free()
	await wait_process_frames(2)
	_herself("again")


func test_starlight_left_in_the_air_comes_down() -> void:
	_game("starlightglimmer", 1)
	g._mode = &"spell"
	g._go(&"hush")
	for i in 70:
		_tick()
	assert_true(her.get("posed"), "she is up there")
	g.free()
	await wait_process_frames(2)
	_herself("spell")


func test_fluttershy_left_in_her_bush_comes_out_of_it() -> void:
	_game("fluttershy", 0)
	for i in 10:
		_tick()
	g._mode = &"beast"
	for st: StringName in [&"rises", &"round", &"stare", &"sorry"]:
		g._go(st)
		for i in 20:
			_tick()
	g.free()
	await wait_process_frames(2)
	_herself("beast")
