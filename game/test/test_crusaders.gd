extends GutTest
## The Cutie Mark Crusaders (world/crusaders.gd, crusade_jobs.gd): every attempt ends whatever you do, nopony who was sent
## is in it, there is never two of one, and what is remembered is right.
const Host := preload("res://world/crusaders.gd")
const Jobs := preload("res://world/crusade_jobs.gd")
const Pinkies := preload("res://test/test_pinkie_day.gd")
const DT := 1.0 / 30.0
const DAY := 1
const NIGHT := 3


class You extends CharacterBody3D:
	var carried := Vector3.INF
	func carry_to(p: Vector3, _still := false) -> void:
		carried = p
		global_position = p
	func carried_facing(_y: float, _t := 0.0, _p := &"") -> void:
		pass
	func let_go() -> void:
		carried = Vector3.INF


class Home extends Pinkies.Home:
	var open := {&"orchard": true, &"lake": true}
	func is_region_open(z: StringName) -> bool:
		return bool(open.get(z, false))


var home: Home
var you: You
var s: Host
var bits := 0


func before_each() -> void:
	seed(5)
	bits = 0
	home = Home.new()
	add_child_autofree(home)
	you = You.new()
	home.add_child(you)
	_stand()


func _stand() -> void:
	s = Host.new()
	home.add_child(s)
	s.setup(home, you, func(_x: float, _z: float) -> float: return 0.0)
	s.pay = func(n: int) -> void: bits += n


func _vars() -> Dictionary:
	return home._game_state.story.vars


## Up to where they stand that day, till all of it is there.
func _come(day: int, id := "") -> void:
	if id != "":
		_vars()["cmc_day"] = day
		_vars()["cmc_job"] = id
	var at: Vector2 = Jobs.PLACES[String(s.today(day))].spots[0][0]
	you.global_position = Vector3(at.x + 1.0, 0, at.y + 14.0)
	for i in 900:
		s.tick(DAY, day)
		if s.job != null and s.job.laid:
			return
		await get_tree().process_frame
	fail_test("never laid")


func _play(most := 90.0) -> float:
	s.set_process(false)
	var t := 0.0
	while s.state in [Host.PLAY, Host.WRONG] and t < most:
		s._run(DT)
		t += DT
	return t


func test_every_attempt_ends_with_no_keys_and_is_crossed_off() -> void:
	var day := 1
	for id in Jobs.ORDER:
		await _come(day, id)
		assert_eq(s.state, Host.WAIT, id)
		assert_eq(s.crew.size(), 3, id)
		you.global_position = s.job.door()
		assert_ne(s.offer(you.global_position), "", id)
		s.use()
		assert_eq(s.state, Host.PLAY, id)
		var t := _play()
		assert_eq(s.state, Host.OVER, "%s after %.0f s" % [id, t])
		assert_lt(t, Host.MOST + 10.0, id)
		assert_true(s.done().has(id), id)
		assert_eq(you.carried, Vector3.INF, id)
		assert_gt(s.job.litter.size() + int(id == "mind"), 0, "%s leaves something" % id)
		# And again, for the fun of it: nothing more is written down for it.
		you.global_position = s.crew[0].global_position
		var had := bits
		assert_eq(s.offer(you.global_position), "again!", id)
		s.use()
		assert_eq(s.state, Host.PLAY, id)
		_play()
		assert_eq(bits, had, id)
		assert_eq(s.done().count(id), 1, id)
		day += 1
	assert_eq(s.done().size(), Jobs.ORDER.size())
	assert_eq(int(_vars()["cmc_paid"]), 9)
	assert_eq(bits, Host.JOINED * 9 + 60 + 120 + 300)


func test_another_one_every_day_and_all_of_them() -> void:
	var had: Array[String] = []
	for day in range(1, 10):
		var id := String(s.today(day))
		assert_eq(String(s.today(day)), id, "the same all day")
		assert_false(had.has(id), id)
		had.append(id)
		_vars()["cmc_done"] = had.duplicate()
	assert_eq(had.size(), Jobs.ORDER.size())
	var was := had[-1]
	for day in range(10, 20):
		var id := String(s.today(day))
		assert_ne(id, "")
		assert_ne(id, was)
		was = id


func test_never_joining_is_still_another_one_every_day() -> void:
	var had: Array[String] = []
	for day in range(1, 1 + Jobs.ORDER.size()):
		var id := String(s.today(day))
		assert_false(had.has(id), id)
		had.append(id)
	assert_eq(String(s.today(20)), had[0], "and round again")


func test_what_was_missed_comes_before_what_was_done() -> void:
	_vars()["cmc_done"] = Jobs.ORDER.filter(func(id: String) -> bool: return id != "table")
	_vars()["cmc_job"] = "zip"
	assert_eq(String(s.today(9)), "table")


func test_nothing_behind_a_fence() -> void:
	home.open = {}
	for day in range(1, 25):
		var id := String(s.today(day))
		assert_false(Jobs.PLACES[id].has("zone"), id)
		var l: Array = s.done().duplicate()
		if not l.has(id):
			l.append(id)
		_vars()["cmc_done"] = l


func test_who_was_sent_is_not_in_it() -> void:
	home.sent = ["scootaloo"]
	await _come(1, "cannon")
	assert_eq(s.crew.map(func(a: StageActor) -> StringName: return a.id), [&"applebloom", &"sweetiebelle"])
	s.begin()
	_play()
	assert_eq(s.state, Host.OVER)


func test_one_of_them_goes_on_with_every_one_of_the_jobs() -> void:
	home.sent = ["scootaloo", "applebloom"]
	var day := 1
	for id in Jobs.ORDER:
		await _come(day, id)
		assert_eq(s.crew.size(), 1, id)
		s.begin()
		_play()
		assert_eq(s.state, Host.OVER, id)
		day += 1


func test_then_the_wagon_and_nopony() -> void:
	home.sent = ["scootaloo", "applebloom", "sweetiebelle"]
	await _come(4)
	assert_eq(s.crew.size(), 0)
	assert_not_null(s._wagon)
	assert_not_null(s._board)
	you.global_position = s.job.door()
	assert_eq(s.offer(you.global_position), "")
	s.set_process(false)
	for i in 900:
		s._run(DT)
	assert_eq(s._calls, 0, "nopony calls")


func test_not_while_one_is_in_a_story_elsewhere() -> void:
	var busy := StageActor.spawn(home, &"scootaloo", Vector3(20, 0, 0))
	busy.only_one()
	var at: Vector2 = Jobs.PLACES[String(s.today(1))].spots[0][0]
	you.global_position = Vector3(at.x, 0, at.y + 10.0)
	for i in 60:
		s.tick(DAY, 1)
		await get_tree().process_frame
	assert_eq(s.state, Host.CLOSED)


func test_gone_at_night_and_at_the_end() -> void:
	await _come(1)
	s.tick(NIGHT, 1)
	assert_eq(s.state, Host.CLOSED)
	home._game_state.story.set_flag("tumble_gone")
	for i in 60:
		s.tick(DAY, 1)
	assert_eq(s.state, Host.CLOSED)


func test_you_go_off_and_they_wait() -> void:
	await _come(1, "pigs")
	s.begin()
	s.set_process(false)
	you.global_position += Vector3(60, 0, 0)
	for i in 240:
		s._run(DT)
	assert_eq(s.state, Host.WAIT)
	assert_eq(s.done().size(), 0)


func test_reloaded_after_it_was_played_it_lies_there() -> void:
	await _come(2, "table")
	s.begin()
	_play()
	var had := bits
	s.queue_free()
	await get_tree().process_frame
	_stand()
	await _come(2)
	assert_eq(s.state, Host.OVER)
	assert_gt(s.job.litter.size(), 0)
	assert_eq(bits, had)


func _box_day() -> void:
	_vars()["cmc_done"] = Jobs.ORDER.slice(0, 5)
	_vars()["cmc_paid"] = 3
	await _come(Host.BOX_DAY, "mind")
	assert_eq(s.state, Host.BOX)
	s.set_process(false)
	you.global_position = s._box.box.global_position + Vector3(0, 0, 2.0)


func test_the_box_if_you_let_them() -> void:
	await _box_day()
	for i in int(40.0 / DT):
		s._run(DT)
	assert_eq(s.box(), "took")
	assert_eq(bits, Host.BOX_PAY)
	s._box_done()
	assert_eq(s.state, Host.WAIT)
	assert_true(s.shout().begins_with("Sunny Acres"))
	s.begin()
	_play()
	assert_eq(_vars()["cmc_suns"], ["mind"])
	assert_false(s.box_due(), "once")


func test_the_box_if_you_do_not() -> void:
	await _box_day()
	for i in int(6.0 / DT):
		s._run(DT)
	assert_eq(s.offer(you.global_position), "take it away")
	s.use()
	assert_eq(s.box(), "kept")
	s._box_done()
	assert_eq(s.state, Host.WAIT)
	assert_true((s._board.find_child("You", true, false) as Node3D).visible)
	assert_eq(bits, 0)


func test_the_box_waits_for_you_to_come_up() -> void:
	await _box_day()
	you.global_position += Vector3(0, 0, 30)
	for i in int(60.0 / DT):
		s._run(DT)
	assert_eq(s.state, Host.BOX)
	assert_eq(s.box(), "")


## They end up in the burst mattress: on it, not over it nor through it (the watch, 2026-12-31: Sweetie Belle 0.41 m over the ground there).
func test_they_sit_on_the_burst_mattress() -> void:
	var jobs := load("res://world/crusade_jobs.gd") as GDScript
	var gun: GDScript = jobs.get_script_constant_map()["Cannon"]
	var c := gun.get_script_constant_map()
	var bed: Node3D = add_child_autofree((load("res://world/game_props.gd") as GDScript).call("make", &"tw_mattress"))
	bed.scale = Vector3(1.05, float(c.get("FLAT", 0.35)), 1.0)
	bed.position.y = 0.02
	var m := bed.find_child("Bed*", true, false) as MeshInstance3D
	var top := (m.global_transform * m.get_aabb()).end.y
	var src := FileAccess.get_file_as_string("res://world/crusade_jobs.gd")
	var ends := RegEx.create_from_string("2\\.6, (at\\(0, 9\\), &\"sit\", &\"dazed_goofy\", )?([A-Z_0-9.]+)\\)[,)\\n]")
	var seen := 0
	for hit in ends.search_all(src.substr(src.find("class Cannon"), src.find("class Taffy") - src.find("class Cannon"))):
		var up := float(c[hit.get_string(2)]) if c.has(hit.get_string(2)) else float(hit.get_string(2))
		if up > 0.1 and up < 0.6:
			seen += 1
			assert_almost_eq(up, top, 0.05)
	assert_eq(seen, 2, "thrown there, and put there")


## Apple Bloom stood with her legs through the front of the recital's stage (day 12 whole, 2027-01-01), and the late one's flowers would stand
## in its chairs: the stage is there every day, and which of them is laid first is chance.
func test_no_place_in_the_recitals_rows() -> void:
	var recital: Script = load("res://world/recital.gd")
	var rows: Vector2 = recital.STAGE - Vector2(0, 3.5).rotated(-recital.YAW - PI)
	var all := {"flowers": load("res://world/late_beds.gd").SPOTS, "camp": load("res://world/crusader_camp.gd").SPOTS}
	for id: String in Jobs.PLACES:
		all[id] = Jobs.PLACES[id].spots
	for id: String in all:
		for spot: Array in all[id]:
			assert_gt(minf(recital.STAGE.distance_to(spot[0]), rows.distance_to(spot[0])), 8.0, "%s %s" % [id, spot[0]])


## A deck 0.4 m high is something too.
func test_a_low_stage_is_no_bare_ground() -> void:
	var at: Vector2 = Jobs.PLACES["pigs"].spots[0][0]
	you.global_position = Vector3(at.x + 1.0, 0, at.y + 14.0)
	assert_eq(s._at(&"pigs")[0], at)
	var b := StaticBody3D.new()
	b.collision_layer = CollisionLayers.PROPS
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = Vector3(4.6, 0.4, 3.4)
	b.add_child(c)
	home.add_child(b)
	b.global_position = Vector3(at.x - 0.5, 0.2, at.y + 3.0)
	await wait_physics_frames(3)
	assert_eq(s._at(&"pigs"), [])


## Scootaloo waited for the mind readers with her legs in their own wagon (the soak bots, 2026-12-31). One of them may sit ON it.
func test_nopony_waits_in_the_wagon() -> void:
	var day := 1
	for id: String in Jobs.ORDER:
		day += 1
		if s != null:
			s.queue_free()
			_stand()
		await _come(day, id)
		for a: Node3D in s.live():
			var q: Vector3 = (s.get("_wagon") as Node3D).global_position - a.global_position
			if a.global_position.y < 0.2:
				assert_gt(Vector2(q.x, q.z).length(), 1.05, "%s, %s" % [id, a.get("id")])


## P138 ("invisible things you walk around"): the present puts a job's things out of sight, and a hidden body is as solid as ever.
func test_what_the_present_puts_out_of_sight_is_not_in_your_way() -> void:
	await _come(DAY, "taffy")
	var job: Jobs.Job = s.job
	var n := 0
	for away: bool in [true, false]:
		job.stow(away)
		for b: Node3D in job.find_children("*", "StaticBody3D", true, false):
			n += int(not b.is_visible_in_tree())
			assert_eq(b.can_process(), b.is_visible_in_tree(), "%s, away %s" % [b.get_parent().name, away])
	assert_gt(n, 0)


func test_they_call_twice_and_then_they_wait() -> void:
	await _come(DAY, "taffy")
	# (From afar, then from right there.)
	for off: float in [30.0, 4.0]:
		you.global_position = s.job.here() + Vector3(0, 0, off)
		var was: int = s._calls
		for i in 400:
			s._shout(0.25)
		assert_eq(s._calls - was, 2, "%.0f m off, for 100 s" % off)
