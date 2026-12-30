extends GutTest
## The night of the Ursa (world/ursa_night.gd, ursa_play.gd, ursa_bear.gd).

const Night := preload("res://world/ursa_night.gd")
const Play := preload("res://world/ursa_play.gd")
const Bear := preload("res://world/ursa_bear.gd")
const Cal := preload("res://systems/story_calendar.gd")
const Room := preload("res://world/open_ground.gd")
const Talk := preload("res://actors/pony/home_talk.gd")


var _was := false


func before_each() -> void:
	_was = RnlLayout.active
	RnlLayout.active = true


func after_each() -> void:
	RnlLayout.active = _was


class Yard extends Node3D:
	var st := Story.new()
	var board: Node3D = null
	func get_story() -> Object:
		return st
	func heist_board() -> Node3D:
		return board
	func _delivered_named_ids() -> Array:
		return []


class Board extends Node3D:
	func calls_tonight(_d: int) -> bool:
		return true


func _night() -> Array:
	var r: Yard = add_child_autofree(Yard.new())
	var n: Node3D = autofree(Night.new())
	n.set("ranch", r)
	return [r, n]


func test_her_night_is_day_twelve_and_nopony_elses() -> void:
	var a := _night()
	var r: Yard = a[0]
	var n: Night = a[1]
	assert_eq(int(Cal.of(&"ursa_night").day), 9)
	assert_false(n.calls_tonight(11), "the calendar has not said so")
	r.st.set_var(Cal.key(&"ursa_night"), 11)
	assert_true(n.calls_tonight(11))
	r.st.set_var("heist_job_day", 11)
	assert_false(n.calls_tonight(11), "a job today")
	assert_true(n.calls_tonight(12), "the next free one")
	r.board = add_child_autofree(Board.new())
	assert_false(n.calls_tonight(12), "a heist tonight")
	r.board = null
	r.st.set_flag("ursa_done")
	assert_false(n.calls_tonight(12), "once")


class State extends RefCounted:
	var story: Story


class Town extends Yard:
	var _game_state := State.new()
	var fs: Node3D
	var run: Node3D
	func first_sight() -> Node3D:
		return fs
	func runaway() -> Node3D:
		return run


## Derpy was kicking at the wall of Sunny Acres, and a minute later the bear was in town.
func test_not_the_night_somepony_breaks_in() -> void:
	var r: Town = add_child_autofree(Town.new())
	r._game_state.story = r.st
	r.fs = autofree(preload("res://world/first_sight.gd").new())
	r.fs.set("ranch", r)
	var n: Night = autofree(Night.new())
	n.set("ranch", r)
	r.st.set_var(Cal.key(&"ursa_night"), 11)
	r.st.set_var("reveal_way", "broke_in")
	r.st.set_var("fs_night", 11)
	r.fs.set("step", 1)
	assert_false(n.calls_tonight(11), "tonight is Derpy's")
	assert_true(n.calls_tonight(12), "the way in stands open: that alone keeps nopony waiting")
	r.st.set_flag("first_sight")
	assert_false(n.calls_tonight(11), "nor the night you have been in there")


func test_nor_the_night_somepony_runs() -> void:
	var r: Town = add_child_autofree(Town.new())
	r._game_state.story = r.st
	r.run = autofree(preload("res://world/runaway.gd").new())
	r.run.set("ranch", r)
	var n: Night = autofree(Night.new())
	n.set("ranch", r)
	r.st.set_var(Cal.key(&"ursa_night"), 11)
	assert_true(n.calls_tonight(11))
	r.run.set("state", 1)
	assert_false(n.calls_tonight(11), "she is behind a bush")
	r.run.set("state", 0)
	r.st.set_var("run_day", 11)
	assert_false(n.calls_tonight(11), "and has just been caught")
	assert_true(n.calls_tonight(12))


func test_she_does_not_get_you_out_of_bed_for_ever() -> void:
	var a := _night()
	var r: Yard = a[0]
	r.st.set_var(Cal.key(&"ursa_night"), 11)
	r.st.set_var("ursa_calls", 3)
	var n := 0
	for d in range(12, 21):
		n += int((a[1] as Night).calls_tonight(d))
	assert_eq(n, 3, "one night in three")


func test_the_street_has_room_for_you() -> void:
	var p: Play = autofree(Play.new())
	assert_gt(p.way().get_baked_length(), Play.OUT + 12.0)
	for s in range(int(Play.TURN) - 2, int(Play.OUT) + 1):
		p.set("_dir", 1.0)
		var w := p.wide_at(s)
		assert_gt(w.y - w.x, 1.9, "%d m along" % s)


func test_a_hop_clears_a_table_and_there_is_time_between() -> void:
	var high := Play.HOP * Play.HOP / (2.0 * Play.FALL)
	assert_gt(high, 0.7)
	for leg: Array in Play.LEGS:
		var last := -9.0
		for x: Array in leg:
			assert_gt(float(x[0]) - last, 4.5, "a breath")
			last = x[0]
	assert_lt(float(Play.LEGS[0][-1][0]), Play.START - Play.TURN)
	assert_lt(float(Play.LEGS[1][-1][0]), Play.OUT - Play.TURN)


func test_you_can_be_out_from_under_her_paw() -> void:
	# It stops following you .4 s in; a person needs .35 to see that.
	assert_gt((Play.WARN - 0.4 - 0.35) * Play.STEER + 0.4, Play.PAW)


func test_the_barrels_and_the_tower_are_on_open_grass() -> void:
	assert_true(Room.ready())
	for b in Play.BARRELS:
		assert_gt(Room.room(b.x, b.y), 1.0, str(b))
		assert_true(Play.FIELD.has_point(b))
	assert_true(Play.FIELD.grow(0.9).has_point(Play.LIFT))
	assert_lt(Room.room(Play.TOWER.x, Play.TOWER.y), 0.2, "nothing else is put where the tower is")
	assert_gt(Room.room(Night.SQUARE.x, Night.SQUARE.y), 2.3, "the print")


func test_her_feet_are_down_and_a_slam_lands_where_it_was_told() -> void:
	var b: Bear = Bear.make()
	b.picky = false
	add_child_autofree(b)
	b.stand_at(Vector3.ZERO, 0.0)
	var got := []
	b.landed.connect(func(paw: int, at: Vector3, force: float) -> void: got.append([paw, at, force]))
	for i in 240:
		b.global_position.z += 5.0 / 60.0
		b.act(1.0 / 60.0)
		assert_lte(int(b.lifted(0)) + int(b.lifted(1)) + int(b.lifted(2)) + int(b.lifted(3)), 2, "two on the ground at least")
	assert_gt(got.size(), 12, "she walks")
	got.clear()
	var to := b.global_position + Vector3(1.0, 0, 8.0)
	b.slam(0, to, 1.0)
	for i in 70:
		b.act(1.0 / 60.0)
	var hard := got.filter(func(x: Array) -> bool: return x[2] > 1.5)
	assert_eq(hard.size(), 1)
	assert_almost_eq((hard[0][1] as Vector3).x, to.x, 0.01)
	assert_almost_eq((hard[0][1] as Vector3).z, to.z, 0.01)


func test_every_pose_goes_into_every_other() -> void:
	var b: Bear = Bear.make()
	b.picky = false
	add_child_autofree(b)
	b.stand_at(Vector3.ZERO, 0.0)
	for id: StringName in Bear.POSES:
		b.pose = id
		for i in 40:
			b.act(1.0 / 30.0)
		assert_true(b.mouth().is_finite() and b.grip().is_finite(), String(id))
		assert_lt(b.mouth().length(), 25.0, String(id))


func test_the_lullaby_has_a_phrase_for_every_push() -> void:
	for i in Play.NEEDED:
		assert_not_null(Play.stream("lull_%d" % (i + 1)))
	for id: String in ["chase", "homeward", "stars", "step", "slam", "far_step", "cups", "roar", "huff", "sniff", "wail", "whimper", "giggle", "yawn", "snore", "mother",
			"bat", "crash", "hay", "roll", "glug", "gulp", "valve", "hoist"]:
		assert_not_null(Play.stream(id), id)
	assert_gt(Play.TRIES, Play.NEEDED)


func test_they_tell_it_afterwards() -> void:
	Talk.forget()
	for i in 3:
		Talk.next_line(&"trixie")
	Talk.ursa = true
	var her: Node3D = add_child_autofree(Node3D.new())
	Talk.tick(her, &"trixie", 4.0, true, 0)
	Talk.ursa = false
	Talk.forget()
	var said := her.find_children("*", "Label3D", true, false).map(func(l: Label3D) -> String: return l.text)
	assert_has(said, "Trixie said MINOR. Minor!")
	for id: StringName in Talk.TOLD:
		assert_true(Talk.has_lines(id))
		assert_lte(String(Talk.TOLD[id]).length(), 32, String(id))
