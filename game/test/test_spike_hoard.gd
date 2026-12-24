extends GutTest
## SPIKE'S HICCUPS (world/spike_hoard.gd): the days, catching (and missing), the cord and what pulls
## back, what a save keeps at every step, and that no way of playing it leaves it stuck.

const Hoard := preload("res://world/spike_hoard.gd")
const Recital := preload("res://world/recital.gd")
const DAWN := 0
const DAY := 1
const DUSK := 2
const NIGHT := 3


class StateFake extends RefCounted:
	var story := Story.new()


class RanchFake extends Node3D:
	var _game_state := StateFake.new()
	var gone: Array = []

	func _delivered_named_ids() -> Array:
		return gone


class PlayerFake extends CharacterBody3D:
	pass


var ranch: RanchFake
var player: PlayerFake
var spike: SpikeActor
var it: Node3D
var paid := 0


func before_each() -> void:
	paid = 0
	ranch = RanchFake.new()
	add_child_autofree(ranch)
	player = PlayerFake.new()
	ranch.add_child(player)
	spike = SpikeActor.new()
	ranch.add_child(spike)
	spike.global_position = Vector3(-72.4, 0, 11.0)
	_stand()


func after_each() -> void:
	await _skip_until(func() -> bool: return not Cinematic.is_playing(), 6.0)


func _stand() -> void:
	it = Hoard.new()
	ranch.add_child(it)
	it.setup(ranch, player, func(_x: float, _z: float) -> float: return 0.0, spike)
	it.pay = func(n: int) -> void: paid += n
	player.global_position = it._s(Vector3(0, 0, 12))


## Saved, quit, loaded: only what the save file holds comes back.
func _reload() -> void:
	it.queue_free()
	await wait_process_frames(2)
	ranch._game_state.story = Story.from_dict(JSON.parse_string(JSON.stringify(ranch._game_state.story.to_dict())))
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


func test_from_day_six_by_day_and_dusk() -> void:
	it.tick(DAY, 4)
	assert_eq(it.state, Hoard.CLOSED)
	assert_not_null(it._root, "the pipe was always there")
	assert_false(spike.staged)
	it.tick(NIGHT, 5)
	assert_eq(it.state, Hoard.CLOSED)
	it.tick(DUSK, 5)
	assert_eq(it.state, Hoard.WAIT)
	assert_true(spike.staged)
	it.tick(NIGHT, 5)
	assert_eq(it.state, Hoard.CLOSED)
	assert_false(spike.staged, "his night is his own")


func test_what_comes_up_is_theirs() -> void:
	assert_eq(it.colors(), Hoard.STRANGERS, "nopony yet: strangers")
	assert_eq(it.thing(0)[0], &"ribbon_bow")
	ranch.gone = ["trixie", "rainbowdash", "lyra"]
	assert_eq(it.thing(0)[0], &"wizard_hat")
	assert_eq(it.thing(1)[0], &"lyre")
	assert_eq(it.thing(2)[0], &"ribbon_bow")
	assert_eq(it.on_cord(1), Recital.COLORS["rainbowdash"], "theirs first")
	for i in 40:
		assert_eq(it.on_cord(i).size(), 2)
	for id: String in Hoard.THINGS:
		assert_true(ResourceLoader.exists("res://assets/models/games/%s.glb" % Hoard.THINGS[id][0]), id)


func test_hello_and_a_reload_after_it() -> void:
	it.tick(DAY, 5)
	it._intro()
	await _skip_to(Hoard.CATCH)
	assert_true(_story().has_flag("burp_met"))
	await _reload()
	it.tick(DAY, 5)
	assert_eq(it.state, Hoard.CATCH)


func test_catching_and_picking_up_what_you_missed() -> void:
	_story().set_flag("burp_met")
	it.tick(DAY, 5)
	it._up(Vector2(3, 5), true)
	player.global_position = it._s(Vector3(-8, 0, -8))
	for i in 200:
		it._fly_things(0.02)
	it._catch(0.0)
	assert_eq(it.got(), 0, "past you, and on the grass")
	assert_true(it._air[0].down)
	player.global_position = it._s(Vector3(3, 0, 5))
	it._next = 9.0
	it._catch(0.0)
	assert_eq(it.got(), 1)
	assert_eq(it._stack.size(), 1)
	await _reload()
	it.tick(DAY, 5)
	assert_eq(it._stack.size(), 1, "still on your back")


func test_all_of_them_and_then_something_is_stuck() -> void:
	_story().set_flag("burp_met")
	_story().set_var("burp_got", Hoard.CATCHES - 1)
	it.tick(DAY, 5)
	it._up(Vector2(0, 1), true)
	it._got(it._air.pop_back().node)
	assert_eq(it.state, Hoard.BUSY)
	await _skip_to(Hoard.GRAB)
	assert_true(_story().has_flag("burp_caught"))
	assert_eq(it.offer(it._s(Vector3(0, 0, 9))), "")
	assert_eq(it.offer(it._s(Vector3(0, 0, 1))), "grab on")
	await _reload()
	it.tick(DAY, 5)
	assert_eq(it.state, Hoard.GRAB)


## Saved with the last one caught and its scene not played: it still goes on.
func test_quitting_on_the_last_catch() -> void:
	_story().set_flag("burp_met")
	_story().set_var("burp_got", Hoard.CATCHES)
	it.tick(DAY, 5)
	await _skip_to(Hoard.GRAB)


func _grab() -> void:
	for f in ["burp_met", "burp_caught"]:
		_story().set_flag(f)
	_story().set_var("burp_got", Hoard.CATCHES)
	it.tick(DAY, 5)
	player.global_position = it._s(Vector3(0, 0, 1))
	assert_true(it.use())
	assert_false(it.use(), "once")
	var end := Time.get_ticks_msec() + 4000
	while not it.pulling and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	assert_true(it.pulling)


func test_a_heave_is_worth_more_when_he_is_full() -> void:
	await _grab()
	var was: float = it.out
	it._full = 0.1
	it._heave()
	assert_almost_eq(it.out - was, Hoard.SLIP, 0.01)
	was = it.out
	it._full = 1.0
	it._heave()
	assert_almost_eq(it.out - was, Hoard.HEAVE, 0.01)


func test_it_ends_even_if_you_do_nothing_and_it_pulls_back() -> void:
	await _grab()
	it._pull_t = Hoard.HELP_AFTER + 1.0
	for i in 4000:
		if it._stuck_t >= 0.0:
			break
		it._pull(1.0 / 30.0)
	assert_eq(it.out, Hoard.LONG)
	it._stuck_t = 5.1
	it._against(0.01, false)
	assert_eq(it._asks, 1)
	it._stuck_t = 5.1
	it._against(0.01, false)
	it._stuck_t = 5.1
	it._against(0.01, false)
	assert_eq(it._asks, 2, "and no more")
	var end := Time.get_ticks_msec() + 6000
	while not it._over and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	assert_true(it._over)
	assert_eq(it.tugs, 3, "one for one, two for two")
	await _skip_to(Hoard.HOME)


func test_skipping_the_pull_pays_and_leaves_the_hoard() -> void:
	await _grab()
	await _skip_to(Hoard.HOME)
	assert_true(it.done())
	assert_eq(paid, Hoard.PAY)
	assert_true(spike.visible)
	assert_false(spike.staged, "he gives tips again")
	assert_false(it.pulling)
	it.tick(DAY, 6)
	it.tick(DAY, 6)
	assert_eq(it.more(), 3, "more every day")
	await _reload()
	for d in range(7, 30):
		it.tick(DAY, d)
	assert_eq(it.more(), Hoard.MOST_MORE)
	assert_eq(it.state, Hoard.HOME)
	it._t = 0.0
	it._next = 0.0
	it._process(0.016)
	assert_gt(it._next, 5.0, "and he still has them")


func test_quitting_in_the_middle_of_the_pull() -> void:
	await _grab()
	var saved := JSON.stringify(_story().to_dict())
	await _skip_until(func() -> bool: return not Cinematic.is_playing() and it.state == Hoard.HOME, 8.0)
	ranch._game_state.story = Story.from_dict(JSON.parse_string(saved))
	await _reload()
	it.tick(DAY, 5)
	assert_eq(it.state, Hoard.GRAB, "from the end of the cord again")


func test_his_mouth_and_captions() -> void:
	spike.express(&"grin")
	spike.swell(1.0)
	for i in 30:
		spike._act(0.03)
	assert_gt(spike._face_now["big_grin"], 0.5)
	assert_gt(spike._face_now["mouth_full"], 0.9)
	var src := FileAccess.get_file_as_string("res://world/spike_hoard.gd")
	var re := RegEx.create_from_string("_say\\(\"\\w+\", \"([^\"]+)\"\\)")
	var lines := re.search_all(src)
	assert_gt(lines.size(), 6)
	for m in lines:
		assert_lt(m.get_string(1).length(), 33, m.get_string(1))
