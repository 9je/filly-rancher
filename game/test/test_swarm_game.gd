extends GutTest
## The game in the machine in Las Pegasus (world/swarm_game.gd, vegas_machine.gd).

const Game := preload("res://world/swarm_game.gd")
const Screen := preload("res://world/swarm_screen.gd")
const Machine := preload("res://world/vegas_machine.gd")


func _play(seed_: int, how: Callable, secs := 900.0) -> Game:
	var g := Game.new()
	g.begin(seed_)
	var t := 0.0
	while not g.over and t < secs:
		var w: Array = how.call(g, t)
		g.step(1.0 / 30.0, w[0], w[1])
		g.heard.clear()
		t += 1.0 / 30.0
	gut.p("seed %d: %d points, wave %d, parade %d, %d s" % [seed_, g.points, g.wave, g.parade.size(), t])
	return g


func test_it_ends_whoever_plays() -> void:
	for i in 3:
		var idle := _play(i, func(_g: Game, _t: float) -> Array: return [0.0, false])
		assert_true(idle.over, "nopony playing: they eat everything")
		assert_eq(idle.points, 0)


func test_the_better_player_gets_further() -> void:
	var best := 0
	var plain := 0
	for i in 6:
		best += _play(i, func(g: Game, _t: float) -> Array: return [Game.aim(g), true]).points
		# (One who goes up and down and never lets go of the key.)
		plain += _play(i, func(_g: Game, t: float) -> Array: return [1.0 if fmod(t, 3.0) < 1.5 else -1.0, true]).points
	assert_gt(best, plain, "aiming is worth something")


func test_what_eats_an_apple_coughs_up_two() -> void:
	var g := Game.new()
	g.begin(1)
	g.bugs.assign([{"x": 80.0, "y": Game.FOOD_Y - 2.0, "k": 1, "dive": true, "up": 0.0, "n": 0}])
	g.step(0.03, 0.0, false)
	assert_eq(g.left(), Game.LIVES - 1)
	assert_eq(g.bugs.size(), 2)


func test_a_note_makes_one_follow() -> void:
	var g := Game.new()
	g.begin(1)
	g.bugs[0].y = 50.0
	g.notes.append(Vector2(g.bugs[0].x, 51.0))
	g.step(0.01, 0.0, false)
	assert_eq(g.parade.size(), 1)
	assert_gt(g.points, 0)


func test_the_fourth_wave_eats_words() -> void:
	var g := Game.new()
	g.begin(1)
	g.food[2] = false
	for i in 3:
		g.next_wave()
	assert_true(g.words())
	assert_eq(g.left(), Game.LIVES, "words, all of them")
	assert_true("spell" in g.heard)


func test_the_board_pays_each_name_once() -> void:
	assert_eq(Machine.pays(0, 499), 0)
	assert_eq(Machine.pays(0, 1600), 15)
	assert_eq(Machine.pays(1600, 1600), 0)
	assert_eq(Machine.pays(1600, 20000), 110)


func test_a_name_goes_when_its_pony_has() -> void:
	var rows := Machine.names(2000, func(id: StringName) -> bool: return id == &"lyra")
	assert_eq(rows.map(func(r: Array) -> String: return r[0]), ["PINKIE", "DASH", "FLIM", "YOU", "-----", "DERPY"])


func test_the_pictures_are_square_and_every_letter_is_there() -> void:
	for art: Array in [Screen.BUG, Screen.BUG_2, Screen.PINKIE, Screen.APPLE, Screen.NOTE]:
		for r: String in art:
			assert_eq(r.length(), String(art[0]).length(), r)
			for ch in r:
				assert_true(ch in ".A" or Screen.INK.has(ch), ch)
	for text: String in ["SHE CAST A SPELL", "THEY WON'T EAT", "APPLES NOW", "BEST BANDS", "2 BITS", "-----", "0123456789", "PARADE", "+", "PINKIE DASH FLIM LYRA DERPY YOU"]:
		for ch in text:
			assert_true(ch == " " or Screen.FONT.has(ch), ch)
	for ch: String in Screen.FONT:
		assert_eq(String(Screen.FONT[ch]).length(), 15, ch)
