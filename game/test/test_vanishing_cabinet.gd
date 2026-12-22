extends GutTest
## TRIXIE'S VANISHING CABINET (world/vanishing_cabinet.gd): the days, what is remembered through a
## save at every step, and that no way of playing it leaves it stuck.

const Cabinet := preload("res://world/vanishing_cabinet.gd")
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
	signal hoofstep(surface: StringName, rear: bool)


var ranch: RanchFake
var player: PlayerFake
var cab: Node3D
var paid := 0


func before_each() -> void:
	paid = 0
	ranch = RanchFake.new()
	add_child_autofree(ranch)
	player = PlayerFake.new()
	ranch.add_child(player)
	_stand()


func _stand() -> void:
	cab = Cabinet.new()
	ranch.add_child(cab)
	cab.setup(ranch, player, func(_x: float, _z: float) -> float: return 0.0)
	cab.pay = func(n: int) -> void: paid += n
	player.global_position = cab._p(Vector2(2.2, 4.0))


## Saved, quit, loaded: only what the save file holds comes back.
func _reload() -> void:
	cab.queue_free()
	await wait_process_frames(2)
	ranch._game_state.story = Story.from_dict(JSON.parse_string(JSON.stringify(ranch._game_state.story.to_dict())))
	_stand()


func _cast() -> void:
	while not cab._cast_queue.is_empty():
		cab._build_one()


## Every scene skipped, until `f` says so.
func _skip_until(f: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if f.call():
			return true
		if Cinematic.is_playing():
			Cinematic.shared(get_tree()).skip()
		await get_tree().process_frame
	return false


func test_it_comes_on_day_three_once_you_have_met_her_or_a_day_later() -> void:
	cab.tick(DAY, 1)
	assert_null(cab._set, "nothing there on Day 2")
	cab.tick(DAY, 2)
	assert_not_null(cab._set)
	assert_eq(cab.state, Cabinet.CLOSED, "not before you have met her")
	cab.tick(DAY, 3)
	assert_eq(cab.state, Cabinet.READY)
	cab._send_cast_home()
	ranch._game_state.story.set_flag("cine_trixie")
	cab.tick(NIGHT, 2)
	assert_eq(cab.state, Cabinet.CLOSED, "nor at night")
	cab.tick(DAY, 2)
	assert_eq(cab.state, Cabinet.READY)


func test_things_go_gray_one_at_a_time_and_a_save_keeps_them() -> void:
	cab.tick(DAY, 3)
	_cast()
	cab._ask()
	assert_eq(cab.offer(player.global_position), "the apple")
	assert_eq(cab.offer(player.global_position + Vector3(9, 0, 9)), "", "only from beside it")
	assert_true(cab.use())
	assert_false(cab.use(), "not twice")
	assert_eq(cab.items(), 1)
	# Quit in the middle of the trick.
	await _reload()
	cab.tick(DAY, 3)
	_cast()
	assert_eq(cab.items(), 1)
	assert_eq(cab._given.size(), 1, "the gray apple is on the stage")
	assert_false(cab.finale_due(), "not while there is daylight")
	cab._ask()
	assert_eq(cab.offer(player.global_position), "the daffodil")
	cab.tick(DAY, 4)
	assert_true(cab.finale_due(), "one thing is enough, and it waits for you till tomorrow")
	cab.tick(DAY, 3)


func test_that_same_evening_she_vanishes_herself() -> void:
	cab.tick(DAY, 3)
	_cast()
	cab._ask()
	ranch._game_state.story.set_var("cab_items", 2)
	ranch._game_state.story.set_var("cab_day", 3)
	assert_not_null(cab._next)
	player.global_position = cab.stage_at() + Vector3(-20, 0.5, 20)
	cab.tick(DUSK, 3)
	assert_true(cab.finale_due())
	assert_eq(cab.state, Cabinet.READY)
	assert_null(cab._next, "the stool is cleared")
	assert_eq(cab.offer(cab.stage_at()), "")


func test_the_bird_scene_can_be_skipped_and_ends_the_day() -> void:
	ranch._game_state.story.set_var("cab_items", 2)
	ranch._game_state.story.set_var("cab_day", 3)
	cab.tick(DAY, 3)
	_cast()
	cab._ask()
	assert_true(cab.use())
	assert_true(await _skip_until(func() -> bool: return cab.state == Cabinet.REST, 6.0))
	assert_eq(cab.items(), 3)
	assert_eq(cab._given.size(), 3)
	assert_eq(paid, Cabinet.TIP)
	assert_eq(cab.offer(player.global_position), "")


func _finale() -> void:
	ranch._game_state.story.set_var("cab_items", 3)
	ranch._game_state.story.set_var("cab_day", 2)
	cab.tick(DAY, 3)
	_cast()
	cab._finale()
	assert_true(await _skip_until(func() -> bool: return cab.state == Cabinet.RAM, 6.0), "the finale begins")


func test_too_late_costs_her_color_and_comes_round_again() -> void:
	await _finale()
	cab.level = 1.0
	assert_true(await _skip_until(func() -> bool: return cab.state == Cabinet.REST, 6.0))
	assert_false(cab.broken())
	assert_true(cab.her.visible, "she is back on her stage")
	assert_false(cab.finale_due(), "once a day")
	await _reload()
	cab.tick(DAY, 3)
	assert_false(cab.finale_due())
	cab.tick(DAY, 4)
	assert_true(cab.finale_due(), "tomorrow, again")
	assert_eq(int(ranch._game_state.story.get_var("cab_gray", 0)), 1)


func test_walking_away_in_the_middle_is_not_a_dead_end() -> void:
	await _finale()
	player.global_position = cab.cabinet_at() + Vector3(50, 0, 0)
	assert_true(await _skip_until(func() -> bool: return cab.state != Cabinet.RAM and cab.state != Cabinet.BUSY, 3.0))
	assert_false(Cinematic.is_playing(), "no film of what you were not there for")
	player.global_position = cab.cabinet_at() + Vector3(120, 0, 0)
	cab.tick(DAY, 3)
	assert_eq(cab.state, Cabinet.CLOSED)
	cab.tick(DAY, 4)
	assert_true(cab.finale_due())


func test_quitting_in_the_middle_starts_it_over() -> void:
	await _finale()
	await _reload()
	cab.tick(DAY, 3)
	assert_true(cab.finale_due())


func test_it_takes_a_run_not_a_walk() -> void:
	await _finale()
	var at: Vector3 = cab.cabinet_at() + cab._front() * 1.4
	player.global_position = at
	for i in 60:
		player.velocity = -cab._front() * 1.4
		cab._physics_process(1.0 / 60.0)
	assert_eq(cab.hits, 0)
	player.velocity = -cab._front() * 5.0
	cab._physics_process(1.0 / 60.0)
	assert_eq(cab.hits, 1)


func test_it_breaks_and_stays_broken() -> void:
	await _finale()
	for i in Cabinet.HITS:
		cab.ram(-cab._front())
	assert_true(await _skip_until(func() -> bool: return cab.state == Cabinet.REST, 6.0))
	assert_true(cab.broken())
	assert_eq(paid, Cabinet.SAVED)
	await _reload()
	cab.tick(DAY, 5)
	assert_not_null(cab._splash, "the color is on the grass for good")
	assert_eq(cab.state, Cabinet.CLOSED)
	assert_false(cab.finale_due())
	cab.tick(DUSK, 5)
	assert_eq(cab.state, Cabinet.READY, "her fireworks, at dusk")


func test_with_trixie_sent_to_sunny_acres() -> void:
	ranch.gone = ["trixie"]
	cab.tick(DAY, 3)
	assert_eq(cab.state, Cabinet.CLOSED, "nopony comes")
	assert_not_null(cab._hat, "her hat is there")
	for i in Cabinet.HITS:
		cab.ram(-cab._front())
	assert_true(await _skip_until(func() -> bool: return cab.state == Cabinet.CLOSED, 6.0))
	assert_true(cab.broken())
