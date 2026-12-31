extends "res://test/test_remade_games.gd"
## Redheart's, Apple Bloom's, Cheerilee's, Scootaloo's, Berry Punch's, Caramel's and Carrot
## Top's as they are since 2026-12-30: a second part, never the same one twice
## running, and the rule each hangs on. And whoever a game hid is there again when it is over.
const REDHEART := preload("res://char_games/redheart.gd")
const BLOOM := preload("res://char_games/applebloom.gd")
const CHEERILEE := preload("res://char_games/cheerilee.gd")
const SCOOTALOO := preload("res://char_games/scootaloo.gd")
const BERRY := preload("res://char_games/berrypunch.gd")
const CARAMEL := preload("res://char_games/caramel.gd")
const CARROT := preload("res://char_games/carrottop.gd")
const SUNSET := preload("res://char_games/sunsetshimmer.gd")
const ALL: Array[GDScript] = [REDHEART, BLOOM, CHEERILEE, SCOOTALOO, BERRY, CARAMEL, CARROT]


func test_never_the_same_turn_twice_running() -> void:
	for script in ALL:
		var was: StringName = &""
		for i in 4:
			var g := _game(script)
			g.begin()
			assert_ne(g.turn_kind, was, script.resource_path)
			was = g.turn_kind


func test_out_for_a_rematch_after_a_load_it_is_not_the_first_one_again() -> void:
	for script in ALL:
		script.set("_last_turn", -1)
		var g := _game(script)
		g.begin()
		var first: StringName = g.turn_kind
		script.set("_last_turn", -1)
		g = _game(script)
		g.pony.set_meta(&"plays_again", true)
		g.begin()
		assert_ne(g.turn_kind, first, script.resource_path)


func test_a_pony_her_game_hid_is_seen_again_when_it_is_put_away() -> void:
	var g := _game(SUNSET)
	var her: Node3D = g.pony
	her.visible = false
	g.free()
	assert_true(her.visible, "you walked off while she was behind a glass")


func test_the_quiz_is_never_the_same_kind_twice_and_ends_mixed_up() -> void:
	for i in 6:
		var g := _game(CHEERILEE)
		g.tier = i % 3
		g.begin()
		assert_eq(g.quiz.size(), 4)
		assert_eq(g.quiz[-1], &"mixed")
		for k in 3:
			assert_ne(g.quiz[k], g.quiz[k + 1])


## The shapes: no dot stands in the way between two others that follow each other, or you would be rubbed out for running straight.
func test_the_chalk_goes_from_dot_to_dot_past_no_other() -> void:
	for shape: Array in CHEERILEE.EASY + CHEERILEE.HARDER + CHEERILEE.HARDEST:
		var n := shape.size()
		for i in n:
			var a: Vector2 = shape[i] * CHEERILEE.BIG
			var b: Vector2 = shape[(i + 1) % n] * CHEERILEE.BIG
			assert_gt(a.distance_to(b), CHEERILEE.NEAR * 1.35, "two dots are apart")


func test_you_part_them_only_when_you_stand_in_between() -> void:
	var g := _game(CHEERILEE)
	g.begin()
	g.lover = StageActor.new()
	g.add_child(g.lover)
	g.pony.global_position = Vector3(-3, 0, 0)
	g.lover.global_position = Vector3(3, 0, 0)
	g.player.global_position = Vector3(0.5, 0, 0.3)
	assert_true(g.between())
	g.player.global_position = Vector3(0.5, 0, 1.4)
	assert_false(g.between(), "beside the line they see past you")
	g.player.global_position = Vector3(-4, 0, 0)
	assert_false(g.between(), "behind her is not between")


func test_she_goes_the_way_you_push_her() -> void:
	var g := _game(REDHEART)
	g.begin()
	g.c = Vector3.ZERO
	g._bed_cue = g.ground_cue(Vector3.ZERO, Color.WHITE, 1.0, 1.0)
	var bunny := Node3D.new()
	g.add_child(bunny)
	g.patients.append({"node": bunny, "at": Vector3(5, 0, 0)} as Dictionary)
	var a := StageActor.spawn(g, &"lyra", Vector3(8, 0, 0))
	var q := {"a": a, "st": &"come", "t": 0.0, "to": 0, "from": Vector3.ZERO, "land": Vector3.ZERO, "at": Vector3(8, 0, 0), "horn": Node3D.new(), "pram": null}
	autofree(q.horn)
	g.pests.append(q)
	g._shoved(q, Vector3.RIGHT)
	assert_eq(g.pushes, 1)
	assert_gt((q.land as Vector3).x, 13.0, "out")
	q.at = Vector3(8, 0, 0)
	q.st = &"come"
	g._shoved(q, Vector3.LEFT)
	assert_eq(g.pushes, 1, "from behind her she goes in, and that is no push")
	assert_true(q["in"])


## Planks: no step in them, and at the end nearly straight up.
func test_the_half_pipe_is_one_curve() -> void:
	var was: Vector3 = SCOOTALOO.plank(-4.94)
	for i in range(1, 100):
		var p: Vector3 = SCOOTALOO.plank(-4.94 + i * 0.0998)
		assert_almost_eq(Vector2(p.x - was.x, p.y - was.y).length(), 0.0998, 0.004)
		was = p


func test_a_pin_takes_the_one_behind_it_along() -> void:
	var g := _game(SCOOTALOO)
	g.begin()
	for at: Vector3 in [Vector3(0, 0, 0), Vector3(0.3, 0, 0.8), Vector3(4, 0, 0)]:
		var n := Node3D.new()
		g.add_child(n)
		g.pins.append({"n": n, "home": at, "at": at, "down": false, "v": Vector2.ZERO} as Dictionary)
	g._rolling = Vector3(0, 0, -0.6)
	g._knock(g.pins[0], Vector3(0, 0, 1), 0)
	assert_true(g.pins[1].down)
	assert_false(g.pins[2].down)


func test_a_plate_that_falls_comes_back_and_costs_a_little() -> void:
	var g := _game(BLOOM)
	g.begin()
	g.part_now = &"pox"
	g.st = &"spin"
	g.yard = Vector3.ZERO
	g._another_plate()
	g.grown = 0.5
	g.plates[0].down = 0.0
	g._falls(g.plates[0])
	assert_almost_eq(g.grown, 0.38, 0.001)
	assert_eq(g.misses, 1)
	assert_gt(float(g.plates[0].down), 0.0)


func test_a_hiccup_is_to_be_left_alone_and_a_stomp_is_not() -> void:
	var g := _game(BERRY)
	g.begin()
	g.beat = 0.8
	g.window = 0.17
	g.echoing = true
	g.e_state = &"answer"
	g.e_line = 1
	g.e_i = 3
	assert_true(g._is_hic(2.0))
	assert_false(g._is_hic(1.0))
	assert_lt(g._slack() * 2.0, g._e_beat() * 0.5, "two stomps half a beat apart are two")
	for i in BERRY.HICS.size():
		for at: float in BERRY.HICS[i]:
			assert_true(at in BERRY.LINES[i], "a hiccup is one of the line")


func test_she_hears_a_gallop_and_not_a_walk() -> void:
	var g := _game(CARAMEL)
	g.begin()
	g.turn_kind = &"seeds"
	g.gladys = Node3D.new()
	g.add_child(g.gladys)
	g.gladys.global_position = Vector3(0, 0, 6)
	g.g_state = &"hear"
	for i in 60:
		g.player.global_position.x = i * 2.0 / 60.0
		g._hears(1.0 / 60.0)
	assert_lt(g.heard, 0.05, "at a walk")
	for i in 40:
		g.player.global_position.x = 2.0 + i * 6.0 / 60.0
		g._hears(1.0 / 60.0)
	assert_gt(g.heard, 0.3, "at a gallop")


func test_whoever_stands_on_the_spot_has_the_bed_under_it() -> void:
	var g := _game(REDHEART)
	g.begin()
	g.bed = Node3D.new()
	g.add_child(g.bed)
	g._have_bed = true
	g.st = &"catch"
	var land := Vector3(3, 0, 2)
	g.ill.append({"st": &"sway", "secs": 2.0, "t": 0.0, "land": land} as Dictionary)
	for from: Vector3 in [Vector3.ZERO, Vector3(1.4, 0, 0), Vector3(-1.2, 0, 1.0)]:
		g.player.global_position = land + from
		for i in 40:
			g._bed(1.0 / 60.0)
		assert_lt(Vector2(g.bed_at.x - land.x, g.bed_at.z - land.z).length(), REDHEART.REACH, str(from))
	g.player.global_position = land + Vector3(4, 0, 0)
	for i in 40:
		g._bed(1.0 / 60.0)
	assert_gt(Vector2(g.bed_at.x - land.x, g.bed_at.z - land.z).length(), REDHEART.REACH, "four metres off is not under it")


func test_a_step_of_drifting_is_still_in_the_tub() -> void:
	var g := _game(BERRY)
	g.begin()
	g.my_tub = Vector3(2, 0, 2)
	g.player.global_position = g.my_tub + Vector3(1.3, 0, 0)
	assert_false(g._in_tub(), "not in it before you have been in it")
	g.player.global_position = g.my_tub + Vector3(0.5, 0, 0)
	assert_true(g._in_tub())
	g.player.global_position = g.my_tub + Vector3(1.3, 0, 0)
	assert_true(g._in_tub(), "drifted")
	g.player.global_position = g.my_tub + Vector3(1.7, 0, 0)
	assert_false(g._in_tub(), "walked off")
