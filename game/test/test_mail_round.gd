extends GutTest
## DERPY'S ROUND (world/mail_round.gd): the days, the boxes and what they do with a letter, the slot
## and its answers, what a save keeps at every step, and that no way of playing it leaves it stuck.

const Mail := preload("res://world/mail_round.gd")
const Paper := preload("res://world/mail_paper.gd")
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
	for a: StringName in [&"move_left", &"move_right", &"interact"]:
		Input.action_release(a)
	await _skip_until(func() -> bool: return not Cinematic.is_playing(), 6.0)


func _stand() -> void:
	it = Mail.new()
	ranch.add_child(it)
	it.setup(ranch, player, func(_x: float, _z: float) -> float: return 0.0)
	it.pay = func(n: int) -> void: paid += n
	player.global_position = it.here() + Vector3(20, 0, 0)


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


func test_from_day_five_by_day_and_dusk() -> void:
	it.tick(DAY, 3)
	assert_eq(it.state, Mail.CLOSED)
	assert_not_null(it._flap, "the slot was always there")
	assert_eq(it._boxes.size(), 0)
	it.tick(DAWN, 4)
	assert_eq(it.state, Mail.CLOSED)
	it.tick(NIGHT, 4)
	assert_eq(it.state, Mail.CLOSED)
	it.tick(DUSK, 4)
	assert_eq(it.state, Mail.WAIT)
	assert_not_null(it.her)
	assert_eq(it._boxes.size(), 4)
	player.global_position += Vector3(200, 0, 0)
	it.tick(DAY, 4)
	assert_eq(it.state, Mail.CLOSED)


func test_her_letters_are_to_those_you_sent() -> void:
	assert_eq(it.letters_to(), Mail.STRANGERS, "nopony yet: strangers")
	ranch.gone = ["pinkiepie", "derpyhooves"]
	assert_eq(it.letters_to()[0], ["edb5cb", "eb458b"])
	assert_eq(it.letters_to()[1], Mail.STRANGERS[0], "never one to herself")
	ranch.gone = ["pinkiepie", "lyra", "trixie", "rarity", "applejack", "octavia"]
	var to: Array = it.letters_to()
	assert_eq(to.size(), 4)
	assert_eq(to[0], ["edb5cb", "eb458b"], "the first")
	assert_eq(to[3], ["b5b5ab", "323433"], "and the latest")


func test_hello_then_she_waits_for_you() -> void:
	it.tick(DAY, 4)
	it._intro()
	await _skip_to(Mail.GRAB)
	assert_true(_story().has_flag("mail_met"))
	assert_eq(it.offer(it.spot_at() + Vector3(9, 0, 0)), "")
	assert_eq(it.offer(it.spot_at()), "hold on tight")
	await _reload()
	it.tick(DAY, 4)
	assert_eq(it.state, Mail.GRAB)


func _start_round() -> void:
	_story().set_flag("mail_met")
	it.tick(DAY, 4)
	player.global_position = it.spot_at()
	assert_true(it.use())
	assert_false(it.use(), "once")
	var end := Time.get_ticks_msec() + 4000
	while not it.flying and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	assert_true(it.flying)


func test_a_box_is_tried_twice_and_only_after_the_others() -> void:
	await _start_round()
	assert_eq(it._lap(), 1)
	var b: Dictionary = it._boxes[0]
	it._let_fall(Vector3(0, 8, 0), b.at, b)
	assert_eq(it.drops, 1)
	assert_eq(int(b.n), 1)
	assert_eq(it._lap(), 1, "three more to try")
	it._let_fall(Vector3(0, 8, 0), Vector3(9, 0, 9), {})
	assert_eq(it.drops, 1, "a miss is only a letter in the road")
	for i in [1, 2, 3]:
		it._let_fall(Vector3(0, 8, 0), it._boxes[i].at, it._boxes[i])
	assert_eq(it._lap(), 2, "they may be home now")


func test_the_round_ends_even_if_you_do_nothing() -> void:
	await _start_round()
	it._fly_t = Mail.HELP_AFTER + 1.0
	var steps := 0
	while it.drops < 8 and steps < 12000:
		it._fly(1.0 / 60.0)
		steps += 1
	assert_eq(it.drops, 8, "after %d steps" % steps)
	assert_true(await _skip_until(func() -> bool: return it.state == Mail.SLOT_OPEN and not Cinematic.is_playing(), 8.0))
	assert_true(_story().has_flag("mail_flown"))


func test_every_box_can_be_reached() -> void:
	it.tick(DAY, 4)
	for b: Dictionary in it._boxes:
		var best := INF
		for i in 400:
			for off: float in [-Mail.WIDE, -2.0, 0.0, 2.0, Mail.WIDE]:
				best = minf(best, it._flat(it._along(i * 0.4, off)[0], b.at))
		assert_lt(best, Mail.HIT * 0.8)


func test_skipping_the_round_still_finds_the_slot() -> void:
	await _start_round()
	await _skip_to(Mail.SLOT_OPEN)
	assert_true(_story().has_flag("mail_flown"))
	assert_true(_story().has_flag("mail_dent"))
	assert_lt(it._flat(player.global_position, it._w(Mail.SLOT)), 3.4, "you are at it")
	assert_false(it.flying)


func _post_three() -> void:
	_story().set_flag("mail_met")
	_story().set_flag("mail_flown")
	_story().set_flag("mail_dent")
	player.global_position = it._w(Mail.YOUR_MARK)
	it.tick(DAY, 4)
	for i in 3:
		assert_eq(it.offer(player.global_position), "post a letter")
		assert_true(it.use())
		assert_eq(it.offer(player.global_position), "", "one at a time")
		assert_eq(it.posted(), i + 1)
		var end := Time.get_ticks_msec() + 9000
		while it.state != Mail.SLOT_OPEN and Time.get_ticks_msec() < end:
			await get_tree().process_frame
		assert_eq(it.state, Mail.SLOT_OPEN)


func test_the_answers_come_quicker_and_a_save_keeps_them() -> void:
	assert_gt(Mail.ANSWERS[0], Mail.ANSWERS[1])
	assert_gt(Mail.ANSWERS[1], Mail.ANSWERS[2])
	await _post_three()
	await _reload()
	it.tick(DAY, 4)
	assert_eq(it.posted(), 3)
	assert_eq(it.state, Mail.SLOT_OPEN)
	assert_false(it.done())


func test_quitting_between_a_letter_and_its_answer() -> void:
	_story().set_flag("mail_met")
	_story().set_flag("mail_flown")
	player.global_position = it._w(Mail.YOUR_MARK)
	it.tick(DAY, 4)
	it.use()
	await _reload()
	it.tick(DAY, 4)
	assert_eq(it.posted(), 1)
	assert_eq(it.state, Mail.SLOT_OPEN, "the next one")


func _finish() -> void:
	_story().set_var("mail_posted", 3)
	player.global_position = it._w(Mail.YOUR_MARK)
	it.tick(DAY, 4)
	assert_true(it.use())
	assert_true(await _skip_until(func() -> bool: return paid > 0, 8.0))


func test_the_last_letter_then_one_more_pinned_up_every_day() -> void:
	for f in ["mail_met", "mail_flown", "mail_dent"]:
		_story().set_flag(f)
	await _finish()
	assert_eq(paid, Mail.PAY)
	assert_true(it.done())
	assert_eq(it.state, Mail.HOME)
	assert_eq(it.pins(), 0)
	it.tick(DAY, 5)
	it.tick(DAY, 5)
	assert_eq(it.pins(), 1, "one a day")
	await _reload()
	it.tick(DAY, 6)
	assert_eq(it.pins(), 2)
	assert_eq(it.state, Mail.HOME)
	for d in range(7, 30):
		it.tick(DAY, d)
	assert_eq(it.pins(), Mail.MOST_PINS)
	it._call = 0.0
	it._every_day(0.016)
	assert_gt(it._call, 5.0, "and she posts another")


func test_quitting_in_the_middle_of_the_end_leaves_it_done() -> void:
	for f in ["mail_met", "mail_flown", "mail_dent"]:
		_story().set_flag(f)
	_story().set_var("mail_posted", 3)
	player.global_position = it._w(Mail.YOUR_MARK)
	it.tick(DAY, 4)
	it.use()
	await wait_process_frames(3)
	await _skip_until(func() -> bool: return not Cinematic.is_playing(), 6.0)
	await _reload()
	it.tick(DAY, 4)
	assert_eq(it.state, Mail.HOME)


func test_with_derpy_sent_to_sunny_acres() -> void:
	ranch.gone = ["derpyhooves"]
	player.global_position = it._w(Vector3(0, 0, 14))
	it.tick(DAY, 4)
	assert_null(it.her)
	assert_eq(it.state, Mail.WAIT)
	assert_true(it._at_wall())
	it._find_sack()
	await _skip_to(Mail.SLOT_OPEN)
	assert_not_null(it._bump, "the plaster has moved")
	var was: float = it._bump.scale.z
	player.global_position = it._w(Mail.YOUR_MARK)
	it.use()
	assert_true(await _skip_until(func() -> bool: return it.state == Mail.SLOT_OPEN, 9.0))
	assert_gt(it._bump.scale.z, was)
	await _finish()
	assert_true(it.done())
	it.tick(DAY, 6)
	assert_eq(it.pins(), 0, "nopony to pin them")
	it._call = 0.0
	it._every_day(0.016)
	assert_gt(it._call, 5.0)


func test_sending_her_half_way_through_goes_on_without_her() -> void:
	_story().set_flag("mail_met")
	it.tick(DAY, 4)
	assert_eq(it.state, Mail.GRAB)
	ranch.gone = ["derpyhooves"]
	player.global_position = it._w(Mail.YOUR_MARK)
	it.tick(DAY, 4)
	assert_null(it.her)
	assert_eq(it.state, Mail.SLOT_OPEN)
	assert_eq(it.offer(player.global_position), "post a letter")


func test_an_envelope_has_a_picture_for_any_coat() -> void:
	var e := Paper.envelope(["ffffff", "000000"], true)
	add_child_autofree(e)
	var m := (e.get_node(^"Picture") as MeshInstance3D).material_override as StandardMaterial3D
	assert_gt(m.albedo_texture.get_width(), 200)


## 2026-12-24: the pictures are of the ponies themselves, from the fullest record the save has.
func test_a_letter_knows_whose_picture_it_wants() -> void:
	assert_eq(Paper.who(["edb5cb", "eb458b"]), {"id": "pinkiepie"})
	assert_eq(Paper.who(Paper.DERPY), {"id": "derpyhooves"})
	var inst := PonyInstance.new()
	inst.stock = {"v": 2, "donor": "minuette", "race": "unicorn", "coat": "f7d6e4", "mane": "58b8a8", "mane2": "e8f4a0", "mark_png": "x"}
	var recital := preload("res://world/recital.gd")
	recital.note_sent(_story(), inst)
	await _reload()
	assert_eq(it.letters_to()[0], ["f7d6e4", "58b8a8"])
	it.tick(DAY, 3)
	var look: Dictionary = Paper.who(["f7d6e4", "58b8a8"]).look
	assert_eq(look.donor, "minuette")
	assert_eq(look.mane2, "e8f4a0")
	assert_false(look.has("mark_png"), "the save does not keep her mark twice")
	# An older game kept only the colors: still a whole pony, the same one every time.
	look = Paper.who(["30406a", "e05050"]).look
	assert_eq(look.coat, "30406a")
	assert_eq(look, Paper.who(["30406a", "e05050"]).look)
	for s: Array in Mail.STRANGERS:
		assert_true(Paper.STRANGERS.has("%s %s" % s))
	# An older game's first pony, by her own record.
	var old := Story.new()
	old.set_var("first_placed", {"inst": inst.to_dict()})
	assert_eq(recital.sent_records(old)["f7d6e4 58b8a8"].donor, "minuette")


func test_a_letter_has_no_picture_till_it_comes_and_then_only_the_stamp_changes() -> void:
	var blank := Paper.sheet(false)
	assert_eq(blank.get_size(), Vector2i(720, 496))
	var red := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	red.fill(Color.RED)
	var with := Paper.compose(blank, red)
	assert_true(with.has_mipmaps())
	assert_eq(with.get_pixel(486, 248), Color.RED, "the stamp")
	assert_eq(with.get_pixel(100, 400), blank.get_pixel(100, 400), "the paper")
	assert_eq(Paper.paper(["edb5cb", "eb458b"], true), Paper.paper(["edb5cb", "eb458b"], true), "one of each")


func test_the_same_smile_comes_back_from_everypony() -> void:
	var baker := preload("res://world/stamp_baker.gd")
	var pose := func(id: String, thanks: bool) -> Array: return baker.pose_of([id, id], {"id": id}, thanks)
	assert_eq(pose.call("trixie", true), pose.call("fluttershy", true))
	assert_ne(pose.call("trixie", false), pose.call("fluttershy", false))
