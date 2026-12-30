extends GutTest
## WHAT GOES ON BETWEEN THEM (world/pen_moments.gd), with real ponies in a real pen: every one of them runs to its end inside the
## rails, and can be broken off at any point by whatever a player does, with everypony given back and nothing left behind.

const Moments := preload("res://world/pen_moments.gd")
const Habits := preload("res://world/pen_habits.gd")
const PenScript := preload("res://world/pen.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")
const STEP := 1.0 / 30.0
const LONE: Array[StringName] = [&"hello", &"meet", &"race", &"sit_by", &"lie_by", &"two_look", &"look_road", &"half"]


class FakeSlot extends Node:
	var pen: Node3D
	func get_built() -> Node3D: return pen


class FakeStory extends RefCounted:
	var vars := {}
	func get_var(k: String, d: Variant = null) -> Variant: return vars.get(k, d)
	func set_var(k: String, v: Variant) -> void: vars[k] = v


class FakeRanch extends Node3D:
	var slot := FakeSlot.new()
	var story := FakeStory.new()
	var habits: Node3D
	var free := true
	func _plot_slots() -> Array: return [slot]
	func get_story() -> Object: return story
	func pen_habits() -> Node3D: return habits
	func crate_position() -> Vector3: return Vector3(40, 0, 0)
	func _nothing_on() -> bool: return free
	func _exit_tree() -> void: slot.free()


var ranch: FakeRanch
var pen: Pen
var you: Node3D
var m: Node3D


func before_each() -> void:
	PonyTraits.quirks_enabled = false
	(preload("res://ui/bark.gd") as GDScript).call("nopony_talks")  # (Its clock is the real one; these tests run faster.)
	ranch = add_child_autofree(FakeRanch.new())
	pen = PenScript.new()
	pen.capacity = 8
	pen.slot_id = &"slot_1"
	ranch.add_child(pen)
	pen.set_physics_process(false)
	ranch.slot.pen = pen
	you = Node3D.new()
	ranch.add_child(you)
	you.global_position = Vector3(0, 0, 7)
	ranch.habits = Habits.new()
	ranch.add_child(ranch.habits)
	ranch.habits.call("setup", ranch, you)
	ranch.habits.set_process(false)
	m = Moments.new()
	ranch.add_child(m)
	m.call("setup", ranch, you)
	m.set_physics_process(false)
	m.call("tick", 1, 3)


func after_each() -> void:
	PonyTraits.quirks_enabled = true


func _put(ids: Array) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for id: StringName in ids:
		var inst := PonyInstanceScript.create(id)
		assert_true(pen.add_pony(inst))
		var p := pen.body_for(inst.uid)
		p.set_physics_process(false)
		out.append(p)
	return out


func _run(secs: float, each := Callable()) -> void:
	for i in int(secs / STEP):
		m.call("_physics_process", STEP)
		if each.is_valid():
			each.call()


## You, up and down at a walk, by the test's own clock. (By the PC's it was a jitter of up to 24 m/s: somepony could race it,
## which is no turn of theirs, and the suite of 2026-12-30 called that "chase" twice running.)
func _pace() -> Callable:
	var t := [0.0]
	return func() -> void:
		t[0] += STEP
		you.global_position.x = 0.4 * sin(2.5 * t[0])


## Her record of it, and what else it takes.
func _start(kind: StringName, ps: Array[Node3D]) -> bool:
	match kind:
		&"meet": return m.call("begin", kind, pen, [ps[1], ps[0]], {"friends": true})
		&"race": return m.call("begin", kind, pen, [ps[0]], {"way": Vector3.RIGHT, "rail": Vector3(0, 0, 2.5)})
		&"half": return m.call("begin", kind, pen, [ps[0]], {"mid": Vector3(1.5, 0, 1.0), "muffin": false})
		&"sit_by", &"lie_by": return m.call("begin", kind, pen, [ps[0]])
		&"hello", &"look_road", &"two_look": return m.call("begin", kind, pen, ps.slice(0, 2))
	return m.call("begin", kind, pen, ps.slice(0, 2))


func _who(kind: StringName) -> Array:
	return (Moments.PAIRS[kind][0] as Array) + [&"cheerilee"] if Moments.PAIRS.has(kind) else [&"applejack", &"berrypunch", &"cheerilee"]


func _kinds() -> Array:
	return Moments.PAIRS.keys() + Moments.ANY.keys() + LONE


func _free(p: Node3D) -> bool:
	return not bool(p.get("scene_hold")) and not bool(p.get("posed")) and p.get("scene_pose") == &""


func _empty(kind: StringName) -> void:
	for inst in pen.ponies():
		pen.remove_pony(inst.uid)
	await wait_seconds(0.35)
	await wait_process_frames(2)
	assert_eq(m.get_child_count(), 0, "%s leaves nothing" % kind)


func test_the_pairs_are_ponies_you_can_catch_and_their_things_exist() -> void:
	for kind: StringName in Moments.PAIRS:
		for id: StringName in Moments.PAIRS[kind][0]:
			assert_true(ResourceLoader.exists("res://data/ponies/%s.tres" % id), "%s: %s" % [kind, id])
	for kind: StringName in Moments.PAIRS.keys() + Moments.ANY.keys():
		for prop: StringName in Moments.row_of(kind)[4]:
			assert_true(ResourceLoader.exists("res://assets/models/games/%s.glb" % prop), "%s: %s" % [kind, prop])


## Three to a pen, which is what you have first, and one of them stands in the middle of it.
func test_each_runs_to_its_end_inside_the_rails() -> void:
	for kind: StringName in _kinds():
		var ps := _put(_who(kind))
		assert_true(_start(kind, ps), "%s begins" % kind)
		var most := [0.0, false]
		var see := func() -> void:
			if not (m.get("now") as Dictionary).is_empty() and bool(m.get("now").on):
				most[1] = true
			for p in ps:
				most[0] = maxf(most[0], maxf(absf(p.global_position.x), absf(p.global_position.z)))
		_run(5.0, see)
		assert_true(most[1], "%s gets going" % kind)
		m.set("_look", 1.0e9)
		_run(50.0, see)
		m.set("_look", 0.0)
		assert_true((m.get("now") as Dictionary).is_empty(), "%s ends" % kind)
		assert_lt(most[0], 2.8, "%s stays inside" % kind)
		for p in ps:
			assert_true(_free(p), "%s gives %s back" % [kind, p.name])
		await _empty(kind)


## Halfway through each of them, everything a player can do to it.
func test_every_one_can_be_broken_off_halfway() -> void:
	for kind: StringName in _kinds():
		for how: String in ["lifted", "led", "sent", "hello", "bloom", "gone", "night", "scene"]:
			var ps := _put(_who(kind))
			m.set("_look", 1.0e9)
			assert_true(_start(kind, ps), "%s begins" % kind)
			_run(1.5 + 0.5 * float(Moments.row_of(kind)[2] if not Moments.row_of(kind).is_empty() else minf(Moments.YOU[kind], 12.0)))
			var now: Dictionary = m.get("now")
			assert_false(now.is_empty(), "%s is on" % kind)
			if now.is_empty():
				await _empty(kind)
				continue
			var her: Node3D = now.cast[0]
			match how:
				"lifted": her.call("set_held", true)
				"led": her.call("start_following", you)
				"sent": pen.remove_pony(her.call("get_instance").uid)
				"hello":
					var was := you.global_position
					you.global_position = her.global_position + Vector3(0.1, 0, 0.1)
					assert_true(pen.say_hi(you.global_position))
					assert_true((m.get("now") as Dictionary).is_empty(), "%s: said hi to, she is yours at once" % kind)
					you.global_position = was
				"bloom": pen.call("_wanted", her)
				"gone": you.global_position = Vector3(0, 0, 60)
				"night": m.call("tick", 3, 3)
				"scene":
					ranch.free = false
					m.set("_look", 0.0)
			m.call("_physics_process", STEP)
			assert_true((m.get("now") as Dictionary).is_empty(), "%s, %s: over at once" % [kind, how])
			for p in ps:
				if is_instance_valid(p) and not p.is_queued_for_deletion():
					assert_true(_free(p), "%s, %s: %s given back" % [kind, how, p.name])
			you.global_position = Vector3(0, 0, 7)
			m.call("tick", 1, 3)
			ranch.free = true
			if is_instance_valid(her) and how == "lifted":
				her.call("set_held", false)
			await _empty(kind)


func test_the_pair_is_waited_for_and_never_the_same_twice_running() -> void:
	var ps := _put([&"derpyhooves", &"drwhooves", &"cheerilee"])
	m.get("_pens")[pen.get_instance_id()] = {"uids": pen.ponies().map(func(i: PonyInstance) -> StringName: return i.uid),
		"gone_at": INF, "day": 3, "new": &"", "near_at": 0.0}
	ranch.habits.call("begin", ps[0], pen)
	m.set("_next", 0.0)
	# (You pace about: whoever stands still is sat with.)
	var step := _pace()
	_run(3.0, step)
	assert_true((m.get("now") as Dictionary).is_empty(), "she is at her own things")
	assert_true((ranch.habits.get("quiet") as Array).has(pen), "and the pen is kept for them")
	assert_eq((m.get("_due") as Dictionary).kind, &"muffin")
	ranch.habits.call("end_all")
	_run(1.0, step)
	assert_eq((m.get("now") as Dictionary).get("kind"), &"muffin")
	var had: Array[StringName] = [&"muffin"]
	for i in 6:
		m.call("stop")
		m.set("_next", 0.0)
		_run(5.0, step)
		assert_false((m.get("now") as Dictionary).is_empty())
		assert_eq((m.get("now") as Dictionary).get("kind"), m.get("last"), "a turn of theirs, not something to do with you")
		assert_ne(m.get("last"), had[-1], str(had))
		had.append(m.get("last"))


func test_you_come_home_and_only_the_first_time_that_day() -> void:
	_put([&"applejack", &"berrypunch"])
	_run(0.5)
	assert_eq((m.get("now") as Dictionary).get("kind"), &"hello")
	m.call("stop")
	_run(2.0)
	assert_true((m.get("now") as Dictionary).is_empty())
	m.call("tick", 1, 4)
	_run(0.5)
	assert_eq((m.get("now") as Dictionary).get("kind"), &"hello", "a new day")


func test_one_you_bring_in_is_looked_over() -> void:
	_put([&"lyra"])
	_run(0.5)
	m.call("stop")
	var her := _put([&"bonbon"])[0]
	_run(1.0)
	var now: Dictionary = m.get("now")
	assert_eq(now.get("kind"), &"meet")
	assert_same(now.cast[0], her)
	assert_true(now.friends)


func test_you_gallop_by_and_you_stand_about() -> void:
	_put([&"rainbowdash", &"cheerilee"])
	_run(0.5)
	m.call("stop")
	var kinds := {}
	for i in 4:
		m.set("_pass_again", 0.0)
		m.set("_look", 0.0)
		m.set("_you_were", Vector3(-1.0 - 7.8 * STEP, 0, 6))
		you.global_position = Vector3(-1, 0, 6)
		m.call("_physics_process", STEP)
		kinds[m.get("_last_you").get("pass")] = true
		if (m.get("_last_you") as Dictionary).get("pass") == &"race":
			assert_eq((m.get("now") as Dictionary).get("kind"), &"race")
			assert_eq(Moments.id_of(m.get("now").cast[0]), &"rainbowdash", "she cannot let it go by")
		m.call("stop")
	assert_eq(kinds.size(), 2, "one, and then the other")
	var before: Variant = null
	for i in 3:
		you.global_position = Vector3(0.5 * float(i), 0, 5)
		m.set("_next", 100.0)
		_run(8.0)
		var kind: Variant = (m.get("_last_you") as Dictionary).get("stand")
		assert_not_null(kind, "still %s stood %s talk %s now %s free %d" % [m.get("_still"), m.get("_stood_for"), preload("res://ui/bark.gd").talk_left(), m.get("now").get("kind"), (m.call("_free_ones", pen, 2) as Array).size()])
		assert_ne(kind, before, "never the same twice running")
		before = kind
		m.call("stop")


func test_that_evening_they_look_down_the_road_and_nothing_else_goes_on() -> void:
	var ps := _put([&"rarity", &"sweetiebelle", &"cheerilee"])
	_run(0.5)
	m.call("stop")
	var uid: StringName = ps[1].call("get_instance").uid
	m.call("note_sent", pen, uid)
	pen.remove_pony(uid)
	_run(0.5)
	assert_eq((m.get("now") as Dictionary).get("kind"), &"look_road")
	var step := _pace()
	var had := {}
	_run(90.0, func() -> void:
		step.call()
		var n: Dictionary = m.get("now")
		if not n.is_empty():
			had[n.kind] = Moments.id_of(n.cast[0]))
	assert_eq(had.keys(), [&"look_road", &"half"])
	assert_eq(had[&"half"], &"rarity", "it is her sister who begins")
	assert_true((ranch.habits.get("quiet") as Array).has(pen), "and nopony is at her own things")
	# The next morning is a day like any other.
	m.call("tick", 1, 4)
	_run(0.5, step)
	assert_eq((m.get("now") as Dictionary).get("kind"), &"hello")


## The biggest pen, all eight at home: there is still room for some of it.
func test_a_full_pen_has_room() -> void:
	var ps := _put([&"rainbowdash", &"scootaloo", &"rarity", &"sweetiebelle", &"lyra", &"bonbon", &"trixie", &"starlightglimmer"])
	var can: Array = []
	for i in ps.size():
		for j in ps.size():
			if i < j and (m.call("room_for", pen, [ps[i], ps[j]], 1.1) != Vector3.INF or not (m.call("_make_room", pen, [ps[i], ps[j]], 1.1) as Array).is_empty()):
				can.append([i, j])
	gut.p("room for a pair of eight: %d of 28" % can.size())
	assert_gt(can.size(), 0)
