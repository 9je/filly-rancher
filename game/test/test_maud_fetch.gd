extends GutTest
## Maud's game of fetch (char_games/maudpie.gd), played whole by somepony quick and somepony
## clumsy (0.4 s late to see, to turn and to press; 4 m/s), and by somepony who drops him.

const Game := preload("res://char_games/maudpie.gd")
const PonyScene := preload("res://actors/pony/pony.tscn")
const DT := 1.0 / 30.0

var game: Node3D
var you: CharacterBody3D
var her: Node3D


func before_each() -> void:
	her = PonyScene.instantiate()
	her.position = Vector3(0, 0, -4)
	add_child_autofree(her)
	her.call("setup", load("res://data/ponies/maudpie.tres"))
	her.set(&"trust_engaged", true)
	her.set(&"scene_hold", true)
	you = CharacterBody3D.new()
	add_child_autofree(you)
	you.global_position = Vector3(0, 0, 8)
	game = Game.new()
	game.pony = her
	game.player = you
	game.say_fn = func(_s: String) -> void: pass
	add_child_autofree(game)
	game.begin()


## Plays till it is won or `limit` is up; `late` seconds behind on everything. `each` is called every frame.
func _play(late: float, speed: float, limit: float, each := Callable()) -> float:
	var seen: Array[Dictionary] = []
	var t := 0.0
	var pressed := 0.0
	while t < limit and not game.done:
		# (No physics here: where she is going, she is.)
		if her.call("is_dashing"):
			her.global_position = her.get(&"_dash_point")
			her.call("_transition_to", 0)
		seen.append(game.bot(true) if game.phase == &"play" else ({"to": her.global_position} if game.waiting() else {}))
		var b: Dictionary = seen[maxi(0, seen.size() - 1 - int(late / DT))]
		var to: Vector3 = b.get("to", Vector3.INF)
		if to != Vector3.INF:
			var d := (to - you.global_position) * Vector3(1, 0, 1)
			if d.length() > 0.25:
				you.global_position += d.limit_length(speed * DT)
				you.look_at(you.global_position + d, Vector3.UP)
		pressed -= DT
		if bool(b.get("act", false)) and pressed <= 0.0 and game.can_act():
			pressed = 0.4
			game.act()
		if each.is_valid():
			each.call()
		game._process_game(DT, game.flat(you.global_position, her.global_position))
		t += DT
	return t


func test_quick_wins_first_try() -> void:
	var t := _play(0.0, 5.2, 90.0)
	gut.p("quick: %.1f s" % t)
	assert_true(game.won, "won")
	assert_eq(game.misses, 0)


func test_clumsy_wins() -> void:
	var t := _play(0.4, 4.0, 90.0)
	gut.p("clumsy: %.1f s, misses %d" % [t, game.misses])
	assert_true(game.won, "won")
	assert_lt(game.misses, 2, "at the first or second try")
	assert_lt(t, 75.0)


## Clear, and not a gift (owner 2026-12-24): who does not keep an eye on the shadow drops him.
func test_it_takes_some_doing() -> void:
	var t := _play(1.3, 4.0, 90.0)
	gut.p("asleep: %.1f s, misses %d" % [t, game.misses])
	assert_true(game.won, "won in the end")
	assert_gt(game.misses, 0, "but he was dropped")


func test_a_wrong_rock_is_a_joke_and_not_a_reset() -> void:
	var tried := [false]
	_play(0.0, 5.2, 90.0, func() -> void:
		if not tried[0] and game.st == &"lie" and game.good == 1:
			tried[0] = true
			var at: Vector3 = game.boulder.global_position
			var far: Node3D = game.others[0]
			for o: Node3D in game.others:
				if game.flat(o.global_position, at) > game.flat(far.global_position, at):
					far = o
			you.global_position = far.global_position
			assert_true(game.can_act())
			game.act()
			assert_eq(game.misses, 1)
			assert_eq(game.st, &"lie", "he is still lying where he was")
			assert_eq(game.good, 1, "nothing is taken back")
			assert_false(game.can_act(), "one long look at a time"))
	assert_true(tried[0])
	assert_true(game.won)


func test_dropped_he_is_kicked_back_up() -> void:
	var dropped := [false]
	_play(0.0, 5.2, 90.0, func() -> void:
		if not dropped[0] and game.st == &"fall" and game.caught == 1:
			dropped[0] = true
			you.global_position = game._mp_to + Vector3(3, 0, 0)
			game.st_t = 5.0
			game._falling()
			assert_eq(game.st, &"down")
			assert_eq(game.caught, 1, "the one you caught still counts"))
	assert_true(dropped[0])
	assert_true(game.won)


func test_he_lies_clear_of_the_others_and_wears_the_collar() -> void:
	var looked := [0]
	_play(0.0, 5.2, 90.0, func() -> void:
		if game.st == &"lie":
			looked[0] += 1
			for o: Node3D in game.others:
				assert_gt(game.flat(o.global_position, game.boulder.global_position), 0.8))
	assert_gt(looked[0], 0)


func test_her_lines_are_recorded_but_two() -> void:
	var src := FileAccess.get_file_as_string("res://char_games/maudpie.gd")
	var none: Array[String] = []
	var re := RegEx.create_from_string("say\\(\"([^\"]+)\"\\)")
	for m in re.search_all(src):
		if not ResourceLoader.exists(load("res://ui/bark.gd").take_for(&"maudpie", m.get_string(1))):
			none.append(m.get_string(1))
	assert_eq(none, ["Fetch.", "He is thinking."] as Array[String])
