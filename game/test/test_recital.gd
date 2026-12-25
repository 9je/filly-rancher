extends GutTest
## OCTAVIA'S CANCELED RECITAL (world/recital.gd): the days, how a page is caught and a hen seated,
## what a save keeps at every step, and that no way of playing it leaves it stuck.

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
	var mine: Array = []
	var _recital: Node3D = null

	func _owned_named_ids() -> Array:
		return mine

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
	_story().set_flag("cine_octavia")
	_stand()


func after_each() -> void:
	await _skip_until(func() -> bool: return not Cinematic.is_playing(), 6.0)


func _stand() -> void:
	it = Recital.new()
	ranch.add_child(it)
	it.setup(ranch, player, func(_x: float, _z: float) -> float: return 0.0)
	it.pay = func(n: int) -> void: paid += n
	player.global_position = it.stage_at() + Vector3(20, 0, 0)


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


func test_by_day_and_dusk_from_day_four() -> void:
	it.tick(DAY, 2)
	assert_null(it._root)
	for phase: int in [DAWN, NIGHT]:
		it.tick(phase, 3)
		assert_not_null(it._root, "the stage is there")
		assert_eq(it.state, Recital.CLOSED)
	it.tick(DAY, 3)
	assert_eq(it.state, Recital.READY)
	assert_not_null(it.cellist.her)
	assert_eq(it.pages.size(), 0, "not before you have met")


func test_hello_lets_the_pages_out() -> void:
	it.tick(DAY, 3)
	it._intro()
	await _skip_to(Recital.READY)
	assert_eq(it.pages.size(), 4)


func _chase(p: Object, jump: bool) -> bool:
	player.global_position = p.at + Vector3(4, 0, 0)
	for i in 3600:
		var d: Vector3 = (p.at - player.global_position) * Vector3(1, 0, 1)
		player.global_position += d.normalized() * minf(5.2 / 60.0, d.length())
		player.global_position.y = 0.9 if jump and p.high > 1.7 else 0.0
		it._ride(p, 1.0 / 60.0)
		if not it.pages.has(p.i):
			return true
	return false


func test_every_page_is_caught_with_or_without_a_jump() -> void:
	_story().set_flag("rec_met")
	it.tick(DAY, 3)
	for i in 4:
		assert_true(_chase(it.pages[i], i % 2 == 0), "page %d" % i)
	assert_true(it.all_pages())


func test_a_page_stays_near_its_home() -> void:
	_story().set_flag("rec_met")
	it.tick(DAY, 3)
	var p: Object = it.pages[1]
	for i in 6000:
		player.global_position = p.at + Vector3(2.0, 40, 0)
		it._ride(p, 1.0 / 60.0)
		assert(it._flat(p.at, p.home) < 12.0)
	assert_lt(it._flat(p.at, p.home), 12.0)


func test_a_hen_run_at_from_any_side_ends_in_her_chair() -> void:
	_story().set_flag("rec_met")
	_story().set_var("rec_pages", 15)
	for side: Vector3 in [Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 2), Vector3(0, 0, -2)]:
		_story().set_var("rec_hens", 0)
		it._send_home()
		it.tick(DAY, 3)
		while not it.hens.is_empty():
			var h: Object = it.hens[0]
			var left := 3600
			while it.hens.has(h) and left > 0:
				player.global_position = h.node.global_position + side
				it._run_hen(h, 1.0 / 60.0)
				left -= 1
			assert_gt(left, 0, "hen %d from %s" % [h.i, side])
			if left <= 0:
				return
		assert_eq(it.hens_in(), 3)
		for n: Node in it.seated:
			n.queue_free()
		it.seated.clear()


func test_a_save_keeps_pages_and_hens() -> void:
	_story().set_flag("rec_met")
	it.tick(DAY, 3)
	it._catch(it.pages[2])
	await _reload()
	it.tick(DAY, 3)
	assert_eq(it.pages.keys(), [0, 1, 3])
	assert_not_null(it._root.get_node_or_null(^"Stand/Leaf2"))
	_story().set_var("rec_pages", 15)
	await _reload()
	it.tick(DAY, 3)
	assert_eq(it.hens.size(), 3)
	it._hop_up(it.hens[1], it._s(Recital.HEN_SEATS[1]))
	await _reload()
	it.tick(DAY, 3)
	assert_eq(it.hens.size(), 2)
	assert_true(it.hen_in(1))
	assert_eq(it.seated.size(), 1)
	# Walk off and come back.
	player.global_position += Vector3(200, 0, 0)
	it.tick(DAY, 3)
	assert_eq(it.state, Recital.CLOSED)
	assert_eq(it.seated.size(), 1, "she keeps her seat")


func _sit() -> void:
	_story().set_flag("rec_met")
	_story().set_var("rec_pages", 15)
	_story().set_var("rec_hens", 7)
	it.tick(DAY, 3)
	it._be_seated()
	await _skip_to(Recital.SEAT)
	assert_eq(it.offer(it.stage_at() + Vector3(0, 0, 30)), "")
	player.global_position = it.seat_mark()
	assert_eq(it.offer(player.global_position), "sit down")
	assert_true(it.use())
	assert_false(it.use(), "once")


func test_the_recital_then_every_dusk() -> void:
	await _sit()
	assert_true(await _skip_until(func() -> bool: return paid > 0, 8.0))
	assert_eq(paid, Recital.PAY)
	assert_true(it.done())
	assert_almost_eq(player.global_position.y, 0.05, 0.02, "off the chair")
	it.tick(DAY, 3)
	assert_not_null(it.cellist, "she stays until you go")
	for i in 90:
		it._process(0.1)
	assert_eq(it.state, Recital.READY, "and does not ask you to sit again")
	player.global_position = it.stage_at() + Vector3(40, 0, 0)
	it.tick(DAY, 3)
	assert_null(it.cellist)
	await _reload()
	it.tick(DAY, 4)
	assert_eq(it.state, Recital.CLOSED, "not by day")
	assert_eq(it.seated.size(), 3)
	it.tick(DUSK, 4)
	it.state = Recital.HOME
	it._call = 0.0
	it._evening(0.016)
	assert_true(it.cellist.playing)
	it._song = 0.0
	it._evening(0.016)
	assert_true(it._clapped)
	player.global_position = it.stage_at() + Vector3(25, 0, 0)
	it.tick(NIGHT, 4)
	assert_eq(it.state, Recital.CLOSED)


func test_quitting_in_the_middle_of_it_leaves_it_done() -> void:
	await _sit()
	await _reload()
	it.tick(DAY, 3)
	assert_true(it.done())
	assert_eq(it.seated.size(), 3)


func test_a_chair_for_each_you_sent() -> void:
	it.tick(DAY, 3)
	assert_eq(it.ribbons().size(), 0)
	assert_not_null(it._root.get_node_or_null(^"Empty4"), "chairs, all the same")
	ranch.gone = ["pinkiepie", "derpyhooves", "lyra", "trixie", "rarity", "applejack"]
	it.tick(DAY, 3)
	assert_eq(it.ribbons().size(), 6)
	assert_not_null(it._root.get_node_or_null(^"Empty5"))
	# As ranch.gd tells it: one of the crowd, and a named one it already knows of.
	var look := PonyLook.new()
	look.coat = Color.html("102030")
	look.mane = Color.html("405060")
	var inst := PonyInstance.new()
	inst.stock = look.to_dict()
	Recital.note_sent(_story(), inst)
	assert_eq(it.ribbons()[0], ["102030", "405060"])
	assert_eq(it.ribbons().size(), 7)
	inst = PonyInstance.new()
	inst.data_id = &"lyra"
	Recital.note_sent(_story(), inst)
	assert_eq(it.ribbons().size(), 7, "one chair each")
	await _reload()
	assert_eq(it.ribbons().size(), 7)


func test_with_octavia_sent_to_sunny_acres() -> void:
	ranch.gone = ["octavia"]
	it.tick(DAY, 3)
	assert_null(it.cellist.her)
	assert_not_null(it.cellist.cello)
	it._intro()
	await _skip_to(Recital.READY)
	for i in 4:
		it._catch(it.pages[i])
	it._audience()
	await _skip_to(Recital.READY)
	_story().set_var("rec_hens", 7)
	it._be_seated()
	await _skip_to(Recital.SEAT)
	player.global_position = it.seat_mark()
	assert_true(it.use())
	assert_true(await _skip_until(func() -> bool: return paid > 0, 8.0))
	it.state = Recital.HOME
	it._call = 0.0
	it._evening(0.016)
	assert_false(it.cellist.playing)


# --- owner playtest 2026-12-24: the last hen, the set that went, the lost bow -------------------

func _hens_out() -> void:
	_story().set_flag("rec_met")
	_story().set_var("rec_pages", 15)
	it.tick(DAY, 3)


func _box(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 2
	var s := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = size
	s.shape = x
	b.add_child(s)
	ranch.add_child(b)
	b.global_position = at
	return b


func test_a_hen_goes_round_a_wall_and_never_far() -> void:
	_hens_out()
	var h: Object = it.hens[0]
	h.node.global_position = it._s(Vector3(5.5, 0, 9.0))
	# A long wall behind her, and you run at her from the stage's side, away from the chairs, and on and on.
	var wall := it._s(Vector3(5.5, 0, 11.0)) as Vector3
	var w := _box(wall, Vector3(12, 3, 0.4))
	w.rotation.y = Recital.YAW
	await wait_physics_frames(2)
	var seen := 0.0
	for i in 1500:
		if not it.hens.has(h):
			break
		player.global_position = h.node.global_position - (Basis(Vector3.UP, Recital.YAW) * Vector3(0.3, 0, 1)) * 2.0
		it._run_hen(h, 1.0 / 60.0)
		var local: Vector3 = w.global_transform.affine_inverse() * h.node.global_position
		assert(not (absf(local.x) < 6.0 and absf(local.z) < 0.2))
		if absf(local.x) < 6.0 and absf(local.z) < 0.2:
			fail_test("in the wall")
			return
		seen = maxf(seen, it._flat(h.node.global_position, it.stage_at()))
	assert_lt(seen, Recital.HEN_ROAM + 0.6)


func test_a_hen_hops_up_from_a_little_way_off() -> void:
	_hens_out()
	var h: Object = it.hens[0]
	h.node.global_position = it._s(Recital.HEN_SEATS[0] + Vector3(0, 0, 3.4))
	player.global_position = h.node.global_position + Vector3(5.0, 0, 0)
	it._run_hen(h, 0.016)
	assert_false(it.hens.has(h))


func test_a_hen_can_be_seen_and_heard_from_afar() -> void:
	_hens_out()
	player.global_position = it.hens[0].node.global_position + Vector3(50, 0, 0)
	it._process(0.016)
	var m: MeshInstance3D = it.hens[0].mark
	assert_true(m.visible)
	assert_gt(m.scale.x, 3.0)
	assert_gt(m.global_position.y, 1.5)
	assert_lte(it.hens[0].squawk, 5.5)
	it._send_home()
	await wait_process_frames(2)
	assert_false(is_instance_valid(m))


## Nopony lifts a hoof: they are all in their chairs before long.
func test_left_alone_they_seat_themselves() -> void:
	_hens_out()
	player.global_position = it.stage_at() + Vector3(40, 0, 0)
	var secs := 0.0
	while not it.hens.is_empty() and secs < 200.0:
		it._process(0.05)
		secs += 0.05
		if it.hens.size() == 3 and secs > 30.0 and secs < 38.0:
			assert_false(it.hens.any(func(h: Object) -> bool: return h.going), "not before their time")
	assert_eq(it.hens_in(), 3)
	assert_lt(secs, 130.0)
	assert_gt(secs, 40.0)


## The owner's save: two in, one nowhere, days later. And one shut in on every side.
func test_a_stuck_save_comes_right() -> void:
	_story().set_flag("rec_met")
	_story().set_var("rec_pages", 15)
	_story().set_var("rec_hens", 5)
	await _reload()
	it.tick(DAY, 9)
	assert_eq(it.hens.size(), 1)
	assert_true(it.hens[0].going, "she has waited long enough")
	var at: Vector3 = it.hens[0].node.global_position
	for side: Vector3 in [Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0)]:
		_box(at + side, Vector3(0.4, 3, 3))
		_box(at + Vector3(side.z, 0, side.x), Vector3(3, 3, 0.4))
	await wait_physics_frames(2)
	for i in 600:
		it._process(0.05)
	assert_eq(it.hens_in(), 3)


func test_the_next_day_they_walk_there_themselves() -> void:
	_hens_out()
	assert_false(it.hens[0].going)
	it._send_home()
	it.tick(DAY, 4)
	assert_true(it.hens.all(func(h: Object) -> bool: return h.going))


func test_a_set_that_went_is_laid_again() -> void:
	_story().set_flag("rec_met")
	_story().set_var("rec_pages", 15)
	_story().set_var("rec_hens", 5)
	it.tick(DAY, 3)
	assert_true(it.whole())
	# Everything but the hens hidden, as she comes back the next day.
	it._send_home()
	for c: Node in it._root.get_children():
		if c is Node3D and not c in it.seated:
			c.visible = false
	assert_false(it.whole())
	it.tick(DAY, 4)
	assert_true(it.whole(), "when the cast is called")
	assert_eq(it.seated.size(), 2)
	# Freed, with the cast out.
	it._root.get_node(^"Yours").free()
	for i in 3:
		it.tick(DAY, 4)
	assert_true(it.whole())
	assert_not_null(it._root.get_node_or_null(^"Yours"))


func test_she_is_there_every_open_day_till_it_is_done() -> void:
	_story().set_flag("rec_met")
	_story().set_var("rec_pages", 15)
	_story().set_var("rec_hens", 5)
	for day in range(3, 12):
		for phase: int in [DAY, DUSK]:
			player.global_position = it.stage_at() + Vector3(20, 0, 0)
			it.tick(phase, day)
			assert_not_null(it.cellist, "day %d" % day)
			assert_true(it.cellist.her.is_visible_in_tree())
		if day == 6:
			it.cellist.free()
			it.tick(DAY, day)
			assert_true(is_instance_valid(it.cellist), "called again")
		it.tick(NIGHT, day)
		player.global_position += Vector3(200, 0, 0)
		it.tick(NIGHT, day)
		assert_null(it.cellist)


func test_not_before_her_bow() -> void:
	_story().flags.erase("cine_octavia")
	assert_false(_story().has_flag("cine_octavia"))
	it.tick(DAY, 3)
	assert_null(it._root, "nothing of it before you have met")
	assert_false(it.cast_out())
	# She is yours, or went up, or you met her, or the save is in the middle of it.
	ranch.mine = [&"octavia"]
	it.tick(DAY, 3)
	assert_true(it.cast_out())
	ranch.mine = []
	it.tick(DAY, 3)
	assert_false(it.known())
	_story().set_var("rec_pages", 2)
	it.tick(DAY, 3)
	assert_true(it.cast_out(), "it goes on as it is")
	# And she is not by the lake as well.
	ranch._recital = it
	assert_true(CanonScenes.on_her_stage(ranch, &"octavia"))
	assert_false(CanonScenes.on_her_stage(ranch, &"trixie"))
	it._send_home()
	assert_false(CanonScenes.on_her_stage(ranch, &"octavia"), "her bow is still to be looked for")


func test_the_trail_goes_to_a_page_then_a_hen_then_to_her() -> void:
	it.tick(DAY, 3)
	assert_eq(it.guide_at(), it.stage_at())
	_story().set_flag("rec_met")
	await _reload()
	it.tick(DAY, 3)
	assert_true(it.pages.values().any(func(p: Object) -> bool: return p.node.global_position == it.guide_at()))
	assert_eq(it.card(), "Catch the pages")
	_story().set_var("rec_pages", 15)
	await _reload()
	it.tick(DAY, 3)
	assert_true(it.hens.any(func(h: Object) -> bool: return h.node.global_position == it.guide_at()))
	assert_eq(it.card(), "Chickens, to their chairs")
	_story().set_var("rec_hens", 7)
	await _reload()
	it.tick(DAY, 3)
	assert_eq(it.guide_at(), it.stage_at())
	assert_eq(it.card(), "")
