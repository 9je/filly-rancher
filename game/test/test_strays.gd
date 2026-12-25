extends GutTest
## FLUTTERSHY'S STRAYS (world/strays.gd): the days, how each one is caught, what a save keeps at
## every step, and that no way of playing it leaves it stuck.

const Strays := preload("res://world/strays.gd")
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
var it: Node3D
var paid := 0


func before_each() -> void:
	paid = 0
	ranch = RanchFake.new()
	add_child_autofree(ranch)
	player = PlayerFake.new()
	ranch.add_child(player)
	_stand()


func after_each() -> void:
	await _skip_until(func() -> bool: return not Cinematic.is_playing(), 6.0)


func _stand() -> void:
	it = Strays.new()
	ranch.add_child(it)
	it.setup(ranch, player, func(_x: float, _z: float) -> float: return 0.0)
	it.pay = func(n: int) -> void: paid += n
	player.global_position = it.camp_at() + Vector3(20, 0, 0)


## Saved, quit, loaded: only what the save file holds comes back.
func _reload() -> void:
	it.queue_free()
	await wait_process_frames(2)
	ranch._game_state.story = Story.from_dict(JSON.parse_string(JSON.stringify(ranch._game_state.story.to_dict())))
	_stand()


func _story() -> Story:
	return ranch._game_state.story


func _cast() -> void:
	while not it._queue.is_empty():
		it._build_one()


func _skip_until(f: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if f.call():
			return true
		if Cinematic.is_playing():
			Cinematic.shared(get_tree()).skip()
		await get_tree().process_frame
	return false


func _met() -> void:
	_story().set_flag("cine_fluttershy")
	_story().set_flag("stray_met")


func test_the_day_after_you_meet_her_or_a_day_later() -> void:
	it.tick(DAY, 0)
	assert_null(it._root, "nothing on Day 1")
	it.tick(DAY, 1)
	assert_not_null(it._house, "the cottage is there from Day 2")
	assert_eq(it.state, Strays.CLOSED, "not before you have met her")
	assert_eq(it.strays.size(), 0)
	it.tick(DAY, 2)
	assert_eq(it.state, Strays.READY, "met or not")
	it._send_home()
	_story().set_flag("cine_fluttershy")
	for phase: int in [DAWN, NIGHT]:
		it.tick(phase, 1)
		assert_eq(it.state, Strays.CLOSED, "nor in the dark")
	it.tick(DAY, 1)
	assert_eq(it.state, Strays.READY)
	assert_eq(it.strays.size(), 3)


func test_the_shy_one_runs_from_a_run_and_comes_to_a_walk() -> void:
	_met()
	it.tick(DAY, 1)
	var s: Object = it.strays[Strays.SHY]
	player.global_position = s.at + Vector3(4, 0, 0)
	player.velocity = Vector3(-5, 0, 0)
	it._wild(s, 0.016)
	assert_ne(s.goal, Vector3.INF, "off it goes")
	for i in 400:
		it._wild(s, 0.016)
		if s.goal == Vector3.INF:
			break
	assert_eq(s.goal, Vector3.INF)
	player.velocity = Vector3.ZERO
	player.global_position = s.at + Vector3(4, 0, 0)
	for i in 600:
		if s.mode != 0:
			break
		it._wild(s, 0.016)
	assert_eq(s.mode, Strays.FOLLOW, "stand still and it comes")


func test_however_badly_you_chase_it_the_shy_one_gives_in() -> void:
	_met()
	it.tick(DAY, 1)
	var s: Object = it.strays[Strays.SHY]
	player.velocity = Vector3(5, 0, 0)
	for i in 6000:
		if s.mode != 0:
			break
		player.global_position = s.at + Vector3(1.0, 0, 0)
		it._wild(s, 0.016)
	assert_eq(s.mode, Strays.FOLLOW)


func test_the_other_one_gives_in_even_if_you_never_look_away() -> void:
	_met()
	it.tick(DAY, 1)
	var s: Object = it.strays[Strays.OTHER]
	s.near = 50.0
	player.global_position = s.at + Vector3(5, 0, 0)
	for i in 600:
		if s.mode != 0:
			break
		it._wild(s, 0.016)
	assert_eq(s.mode, Strays.FOLLOW)


func test_the_other_one_never_freezes_at_your_tail() -> void:
	_met()
	it.tick(DAY, 1)
	var s: Object = it.strays[Strays.OTHER]
	var cam := Camera3D.new()
	add_child_autofree(cam)
	cam.make_current()
	player.global_position = s.at + Vector3(2.5, 0, 0)
	cam.look_at_from_position(player.global_position + Vector3(5, 2, 0), s.at)
	for i in 60:
		if s.mode != 0:
			break
		it._wild(s, 0.016)
	assert_eq(s.mode, Strays.FOLLOW)


func _bring(i: int) -> void:
	it._join(it.strays[i])
	player.global_position = it.camp_at() + Vector3(3, 0, 3)
	it._process(0.016)


func test_each_one_home_is_kept_and_one_on_the_way_is_not() -> void:
	_met()
	it.tick(DAY, 1)
	_cast()
	_bring(Strays.LUCKY)
	assert_true(it.has_home(Strays.LUCKY))
	player.global_position = it.camp_at() + Vector3(20, 0, 0)
	it._join(it.strays[Strays.SHY])
	await _reload()
	it.tick(DAY, 1)
	_cast()
	assert_true(it.has_home(Strays.LUCKY))
	assert_false(it.has_home(Strays.SHY), "it is back where you found it")
	assert_true(it.strays.has(Strays.SHY))
	assert_false(it.strays.has(Strays.LUCKY))
	assert_eq(it.homed.size(), 2)
	# Night: everypony in, and out again in the morning.
	it.tick(NIGHT, 1)
	assert_eq(it.strays.size(), 0)
	it.tick(DAY, 2)
	assert_eq(it.strays.size(), 2)


func test_all_home_then_told_then_the_way_there() -> void:
	_met()
	_story().set_var("stray_got", 3)
	it.tick(DAY, 1)
	_cast()
	_bring(Strays.OTHER)
	assert_true(it.all_home())
	it._told()
	assert_true(await _skip_until(func() -> bool: return it.state == Strays.READY, 6.0))
	await _reload()
	it.tick(DAY, 2)
	_cast()
	assert_eq(it.strays.size(), 0)
	it._set_out()
	assert_eq(it.state, Strays.LEAD)
	# Walk off: it goes home, and will set out again.
	player.global_position = it.house_at() + Vector3(120, 0, 0)
	it.tick(DAY, 2)
	assert_eq(it.state, Strays.CLOSED)
	await wait_process_frames(2)
	player.global_position = it.camp_at() + Vector3(5, 0, 0)
	it.tick(DAY, 2)
	_cast()
	it._set_out()
	_walk_there()
	assert_eq(it.state, Strays.DOOR)
	assert_eq(it.offer(it.door_mark()), "knock")
	assert_eq(it.offer(it.camp_at()), "")


## Walks along, and behind any that stray, as somepony who has the hang of it would.
func _walk_there() -> void:
	for i in 12000:
		if it.state != Strays.LEAD:
			break
		if it._astray.is_empty():
			player.global_position = it._lead.at + Vector3(2, 0, 2)
		else:
			var s: Object = it._astray[0]
			var out: Vector3 = (s.at - it._fold()) * Vector3(1, 0, 1)
			player.global_position = s.at + out.normalized() * 2.6
		it._leading(0.016)


func _set_out_with(there: Vector3) -> void:
	_met()
	_story().set_var("stray_got", 7)
	_story().set_flag("stray_told")
	it.tick(DAY, 1)
	_cast()
	it._set_out()
	player.global_position = there


func test_standing_about_does_not_bring_them_back() -> void:
	_set_out_with(it.camp_at() + Vector3(0, 0, -5))
	for i in 60 * 120:
		it._leading(0.016)
	assert_eq(it.state, Strays.LEAD)
	assert_eq(it._stop, 1, "still at the first one")
	assert_eq(it._astray.size(), 1)


func test_following_along_does_not_bring_them_back_either() -> void:
	_set_out_with(it.camp_at())
	for i in 60 * 120:
		player.global_position = it._lead.at + Vector3(1.5, 0, 1.5)
		player.velocity = Vector3(3, 0, 0)
		it._leading(0.016)
	assert_eq(it.state, Strays.LEAD)
	assert_eq(it._stop, 1)


func test_four_stray_and_every_one_is_walked_back() -> void:
	_set_out_with(it.camp_at())
	_walk_there()
	assert_eq(it.state, Strays.DOOR)
	assert_eq(it._stop, Strays.STOPS.size())
	assert_eq(it._astray.size(), 0)


func test_run_at_it_and_it_darts_but_never_out_of_reach() -> void:
	_set_out_with(it.camp_at())
	while it._astray.is_empty():
		player.global_position = it._lead.at
		it._leading(0.016)
	var s: Object = it._astray[0]
	player.velocity = Vector3(5.2, 0, 0)
	var most := 0.0
	for i in 60 * 40:
		if it._astray.is_empty():
			break
		player.global_position = s.at + (it._fold() - s.at).normalized() * 1.5
		it._leading(0.016)
		most = maxf(most, it._flat(s.at, it._fold()))
	assert_gt(s.bolts, 0)
	assert_lt(most, Strays.ASTRAY + 0.6)


func test_there_is_one_front_and_nothing_behind_it() -> void:
	_story().set_flag("stray_down")
	it.tick(DAY, 3)
	var fronts := 0
	for n: Node in it._root.find_children("*", "Node3D", true, false):
		fronts += 1 if n.name == &"Front" else 0
	assert_eq(fronts, 1)


func test_the_last_tag_goes_up_on_the_line_even_if_you_skip() -> void:
	_met()
	_story().set_var("stray_got", 3)
	it.tick(DAY, 1)
	_cast()
	_bring(Strays.OTHER)
	it._told()
	assert_true(await _skip_until(func() -> bool: return it.state == Strays.READY, 6.0))
	await wait_process_frames(2)
	assert_eq(it._tags_there().find_children("Tag*", "Node3D", false, false).size(), 4)
	for b: Node3D in it.homed:
		assert_null(b.get_node_or_null(^"Tag"))
		assert_not_null(b.get_node_or_null(^"Ribbon"))


func test_it_waits_for_you() -> void:
	_met()
	_story().set_var("stray_got", 7)
	_story().set_flag("stray_told")
	it.tick(DAY, 1)
	_cast()
	it._set_out()
	player.global_position = it.camp_at() + Vector3(0, 0, 14)
	for i in 600:
		it._leading(0.016)
	assert_lt(it._lead_s, 4.0)


func _knock_it() -> void:
	_met()
	_story().set_var("stray_got", 7)
	_story().set_flag("stray_told")
	it.tick(DAY, 1)
	_cast()
	it._set_out()
	_walk_there()
	player.global_position = it.door_mark()
	assert_true(it.use())
	assert_false(it.use(), "once")


func test_it_comes_down_and_stays_down() -> void:
	await _knock_it()
	assert_true(await _skip_until(func() -> bool: return it.state == Strays.HOME, 8.0))
	assert_true(it.down())
	assert_eq(paid, Strays.PAY)
	assert_null(it._root.get_node_or_null(^"FrontSolid"), "you can walk over it")
	assert_almost_eq(it._front.rotation.x, PI * 0.5, 0.01)
	await _reload()
	it.tick(DAY, 1)
	assert_eq(it.state, Strays.CLOSED)
	assert_eq(it.homed.size(), 4)
	it.tick(DAY, 3)
	assert_eq(it.homed.size(), 6, "one more each day")
	it.tick(DAY, 40)
	assert_eq(it.homed.size(), Strays.MOST)
	player.global_position = it.house_at() + Vector3(8, 0, 8)
	it.tick(DUSK, 40)
	assert_eq(it.state, Strays.READY, "she comes to say goodnight")


func test_quitting_in_the_middle_of_the_fall_leaves_it_down() -> void:
	await _knock_it()
	await _reload()
	it.tick(DAY, 1)
	assert_true(it.down())
	assert_eq(it.homed.size(), 4)


func test_with_fluttershy_sent_to_sunny_acres() -> void:
	ranch.gone = ["fluttershy"]
	_story().set_flag("stray_met")
	it.tick(DAY, 1)
	_cast()
	assert_null(it.her)
	assert_not_null(it.angel, "Angel waits")
	for i in 3:
		_bring(i)
	assert_true(it.all_home())
	it._told()
	assert_true(await _skip_until(func() -> bool: return it.state == Strays.READY, 6.0))
	it._set_out()
	_walk_there()
	player.global_position = it.door_mark()
	assert_true(it.use())
	assert_true(await _skip_until(func() -> bool: return it.state == Strays.CLOSED, 8.0))
	assert_true(it.down())


## Owner 2026-12-24: "we ran into the fake house before the scene so it kinda ruined the surprise".
func test_the_house_is_not_there_till_they_look_at_it() -> void:
	var s := FileAccess.get_file_as_string("res://world/strays.gd")
	var told := s.find("func _told()")
	assert_gt(s.find("_house_there(true)", told), told, "their looking up the lawn puts it there")
	assert_true(s.contains("_house_there(_flag(\"stray_told\"))"), "and it is hidden before that")
	var fall: float = (load("res://world/strays.gd") as GDScript).get_script_constant_map()["FALL"]
	assert_almost_eq(fall, 1.05, 0.001, "the crash is timed to this: remake it with tools/synth/house_fall.py")


## Owner 2026-12-24: "none of it's clear". She asks you for the bunnies, and the trail went on pointing at her.
func test_the_trail_goes_to_the_bunnies_and_then_back_to_her() -> void:
	it.tick(DAY, 1)
	_cast()
	assert_eq(it.guide_at(), it._spot(), "first to her")
	assert_eq(it.card(), "")
	_met()
	it.tick(DAY, 1)
	_cast()
	var loose: Array = it.strays.values().filter(func(s: Object) -> bool: return s.mode == Strays.WILD)
	assert_gt(loose.size(), 0)
	var at: Vector3 = it.guide_at()
	assert_true(loose.any(func(s: Object) -> bool: return s.at == at), "then to a loose one")
	assert_eq(it.card(), "Bring Fluttershy the bunnies")
	for s: Object in loose:
		s.mode = Strays.FOLLOW
	assert_eq(it.guide_at(), it._spot(), "all behind you: to her")
