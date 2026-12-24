extends GutTest
## RAINBOW DASH'S PRACTICE (world/rainbow_run.gd): the days, the race (fast, slow, standing still),
## who runs beside you, the clouds (and missing them), what a save keeps, skipping, and the sky after.

const Run := preload("res://world/rainbow_run.gd")
const Herd := preload("res://world/herd.gd")
const Frame := preload("res://world/valley_frame.gd")
const DAY := 1
const DUSK := 2
const NIGHT := 3


class StateFake extends RefCounted:
	var story := Story.new()


class FrameFake extends Node3D:
	var looks: Array = []

	func set_herd(l: Array, _on := true) -> void:
		looks = l

	func herd_moment(_c: float, _s := false, _f := 8.0) -> void:
		pass

	func set_brightness(_b: float) -> void:
		pass

	static func brightness_for(_n: int) -> float:
		return 1.0

	func on_arc(t: float) -> Vector3:
		return Vector3(-80.0 - 100.0 * t, 150.0 - 100.0 * t, -160.0 + 20.0 * t)


class RanchFake extends Node3D:
	var _game_state := StateFake.new()
	var valley_frame: Node3D
	var gone: Array = []

	func _delivered_named_ids() -> Array:
		return gone


class PlayerFake extends CharacterBody3D:
	pass


var ranch: RanchFake
var player: PlayerFake
var it: Node3D
var paid := 0


func before_each() -> void:
	paid = 0
	ranch = RanchFake.new()
	ranch.valley_frame = FrameFake.new()
	add_child_autofree(ranch)
	ranch.add_child(ranch.valley_frame)
	player = PlayerFake.new()
	ranch.add_child(player)
	_stand()


func after_each() -> void:
	await _skip_until(func() -> bool: return not Cinematic.is_playing(), 6.0)


func _stand() -> void:
	it = Run.new()
	ranch.add_child(it)
	it.setup(ranch, player, func(_x: float, _z: float) -> float: return 0.0)
	it.pay = func(n: int) -> void: paid += n
	player.global_position = it._g(-88, -20)


## Saved, quit, loaded: only what the save file holds comes back.
func _reload() -> void:
	it.queue_free()
	await wait_process_frames(2)
	ranch._game_state.story = Story.from_dict(JSON.parse_string(JSON.stringify(_story().to_dict())))
	_stand()


func _story() -> Story:
	return ranch._game_state.story


func _skip_until(f: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if f.call():
			return true
		if Cinematic.is_playing():
			Cinematic.shared(get_tree()).skip()
		await get_tree().process_frame
	return false


func _skip_to(want: int) -> void:
	assert_true(await _skip_until(func() -> bool: return it.state == want and not Cinematic.is_playing(), 8.0), "state %d" % want)


func _at_line(flags: Array = ["dash_met"]) -> void:
	for f: String in flags:
		_story().set_flag(f)
	it.tick(DAY, 6)


## Round the lane at `speed` for `secs`.
func _go(speed: float, secs: float) -> void:
	var m: float = it._m(it._q_at(player.global_position), Run.LANE)
	var t := 0.0
	while t < secs and it.state == Run.RACE:
		m += speed * 0.05
		player.global_position = it._at(it._q_of_m(m, Run.LANE), Run.LANE)
		player.velocity = it._way(it._q_of_m(m, Run.LANE)) * speed
		it._t += 0.05
		it._race(0.05)
		t += 0.05


func test_from_day_seven_by_day_and_dusk() -> void:
	it.tick(DAY, 5)
	assert_eq(it.state, Run.CLOSED)
	it.tick(NIGHT, 6)
	assert_eq(it.state, Run.CLOSED)
	it.tick(DUSK, 6)
	assert_eq(it.state, Run.WAIT)
	assert_not_null(it.her)
	assert_not_null(it._kite, "a loose end over the roof")
	assert_eq((ranch.valley_frame as FrameFake).looks, [], "the sky is as it was")


func test_the_track_comes_round() -> void:
	for off: float in [Run.IN_IT, Run.LANE, Run.HERS]:
		for i in 80:
			var q := i * 0.05 + 0.01
			assert_almost_eq(it._q_at(it._at(q, off)), q, 0.01)
			assert_almost_eq(it._q_of_m(it._m(q, off), off), q, 0.01)
	assert_almost_eq(it._at(3.999, Run.LANE).distance_to(it._at(0.0, Run.LANE)), 0.0, 0.1)


func test_who_is_in_it() -> void:
	assert_eq(it.who().size(), 4, "strangers")
	ranch.gone = ["trixie", "rainbowdash", "lyra"]
	assert_eq(it.who()[0][2], Herd.DASH, "she goes first")
	assert_eq(Herd.ROWS[it.who()[1][2]], "trixie")
	assert_eq(it.who().size(), 3)
	ranch.gone = ["trixie", "applejack", "lyra", "octavia", "rarity"]
	assert_eq(it.who().map(func(l: Array) -> String: return Herd.ROWS[l[2]]), ["trixie", "lyra", "octavia", "rarity"])
	assert_has(Herd.PLAIN, Herd.look(["123456", "654321"])[2], "a pony of no name has a plain shape")
	assert_eq(Herd.ROWS[Herd.DASH], "rainbowdash")
	for id: String in Herd.RecitalScript.COLORS:
		assert_has(Herd.ROWS, Herd.LIKE.get(id, id))
	assert_eq(Herd.SHEET.get_size(), Vector2(128 * Herd.CELLS, 112 * Herd.ROWS.size()))


func test_hello_and_a_reload_after_it() -> void:
	it.tick(DAY, 6)
	it._intro()
	await _skip_to(Run.RACE)
	assert_true(_story().has_flag("dash_met"))
	await _reload()
	it.tick(DAY, 6)
	assert_eq(it.state, Run.RACE)
	assert_false(it._started, "from the line again")


func test_the_race_and_who_runs_beside_you() -> void:
	_at_line()
	player.global_position = it._g(-86.5, -38.8)
	_go(8.0, 1.0)
	assert_true(it._started)
	_go(8.0, 9.0)
	assert_eq(it._shown, 0, "once round there is only the two of you")
	_go(8.0, 6.0)
	assert_eq(it._shown, 1)
	var q: float = it._q_at(player.global_position)
	assert_almost_eq(wrapf(it._who[0][0] - it._band_m(q + 0.035), -40.0, 40.0), 0.0, 1.5, "next to you")
	_go(0.0, 2.0)
	assert_eq(it._who[0][1], float(Herd.CELLS - 1), "you stop, she stops, and looks")
	_go(8.0, 40.0)
	assert_eq(it.state, Run.BUSY)
	await _skip_to(Run.STAIR)
	assert_true(_story().has_flag("dash_raced"))
	await _reload()
	it.tick(DAY, 6)
	assert_eq(it.state, Run.STAIR)


func test_if_you_are_slow_she_has_a_nap() -> void:
	_at_line()
	player.global_position = it._g(-86.5, -38.8)
	_go(6.0, 5.0)
	_go(0.5, 5.0)
	assert_gt(it._nap, 0.0)
	_go(6.0, 4.0)
	assert_eq(it._nap, 0.0, "and is off again when you get there")
	_go(3.4, 130.0)
	assert_eq(it.state, Run.BUSY, "a walk gets there too")


func test_the_wrong_way_round_wins_nothing() -> void:
	_at_line()
	player.global_position = it._g(-86.5, -38.8)
	_go(6.0, 2.0)
	_go(-6.0, 60.0)
	assert_eq(it._lap, 0)
	assert_eq(it.state, Run.RACE)


func _up() -> void:
	_at_line(["dash_met", "dash_raced"])
	it._climb()
	var end := Time.get_ticks_msec() + 4000
	while not it.climbing and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	assert_true(it.climbing)
	it.set_process(false)


func test_up_the_clouds_missing_every_one() -> void:
	await _up()
	for i in 6000:
		if it._over:
			break
		if it._falling < 0.0 and not it._caught:
			it._x = -200.0
		it._bounce(1.0 / 30.0)
	assert_true(it._over, "she always has you")
	assert_gt(it.saves, 5)
	it.set_process(true)
	await _skip_to(Run.HOME)


func test_a_spring_skips_a_cloud() -> void:
	await _up()
	it.step = 3
	it._x = it._step_now(3).x
	it._pressed = it._climb_t
	it._land(it._step_now(3))
	assert_eq(it.step, 5)
	it._land(it._step_now(5))
	assert_eq(it.step, 6)
	it.set_process(true)
	await _skip_to(Run.HOME)


func test_skipping_up_pays_once_and_changes_the_sky() -> void:
	ranch.gone = ["trixie"]
	_at_line(["dash_met", "dash_raced"])
	it._climb()
	await _skip_to(Run.HOME)
	assert_true(it.done())
	assert_eq(paid, Run.PAY)
	assert_eq((ranch.valley_frame as FrameFake).looks.size(), 1, "a stripe for her")
	assert_not_null(it._band, "and hers stays in the grass")
	ranch.gone = ["trixie", "lyra"]
	it.tick(DAY, 7)
	assert_eq((ranch.valley_frame as FrameFake).looks.size(), 2, "and one for the next")
	(ranch.valley_frame as FrameFake).looks = []
	await _reload()
	it.tick(NIGHT, 7)
	assert_eq((ranch.valley_frame as FrameFake).looks.size(), 2, "from the save, before you go near")


func test_quitting_half_way_up() -> void:
	await _up()
	var saved := JSON.stringify(_story().to_dict())
	it.set_process(true)
	await _skip_to(Run.HOME)
	ranch._game_state.story = Story.from_dict(JSON.parse_string(saved))
	await _reload()
	it.tick(DAY, 6)
	assert_eq(it.state, Run.STAIR)


func test_they_run_with_you_every_day_after() -> void:
	ranch.gone = ["trixie", "lyra"]
	_at_line(["dash_met", "dash_raced", "dash_done"])
	assert_eq(it.state, Run.HOME)
	assert_eq(it._shown, 2)
	for i in 100:
		player.global_position = it._at(0.6 + 0.006 * i, Run.LANE)
		it._every_day(0.05)
	assert_almost_eq(wrapf(it._who[0][0] - it._band_m(1.194 + 0.035), -40.0, 40.0), 0.0, 1.5)


func test_if_she_was_sent_the_whole_thing_plays_without_her() -> void:
	ranch.gone = ["rainbowdash"]
	it.tick(DAY, 6)
	assert_null(it.her)
	it._intro()
	await _skip_to(Run.RACE)
	player.global_position = it._g(-86.5, -38.8)
	_go(8.0, 60.0)
	assert_eq(it.state, Run.BUSY)
	await _skip_to(Run.STAIR)
	it._climb()
	await _skip_to(Run.HOME)
	assert_eq(paid, Run.PAY)


func test_the_real_rainbow_takes_them() -> void:
	var f: Node3D = Frame.new()
	add_child_autofree(f)
	assert_not_null(f.get("rainbow"))
	f.call("set_herd", it.who())
	var m: ShaderMaterial = f.get("_rainbow_mat")
	assert_eq(m.get_shader_parameter(&"more"), 4)
	assert_eq(m.get_shader_parameter(&"herd_on"), 1.0)
	f.call("set_herd", [], false)
	assert_eq(m.get_shader_parameter(&"more"), 0)


func test_captions() -> void:
	var src := FileAccess.get_file_as_string("res://world/rainbow_run.gd")
	var lines := RegEx.create_from_string("_line\\(\"\\w+\", \"([^\"]+)\"\\)").search_all(src)
	assert_gt(lines.size(), 8)
	for m in lines:
		assert_lt(m.get_string(1).length(), 33, m.get_string(1))
