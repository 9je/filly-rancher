extends GutTest
## DRAGONSHY (world/dragonshy.gd, dragon_play.gd): nopony who was sent is in it, every part ends by itself, the smoke goes when
## he does, and what is left stays.

const Dragonshy := preload("res://world/dragonshy.gd")
const Play := preload("res://world/dragon_play.gd")
const Dragon := preload("res://world/dragon.gd")
const Calendar := preload("res://systems/story_calendar.gd")
const ALL := ["twilight", "applejack", "rainbowdash", "rarity", "pinkiepie", "fluttershy"]


class FakeStory extends RefCounted:
	var flags := {}
	var vars := {}
	func has_flag(f: Variant) -> bool: return flags.has(str(f))
	func set_flag(f: Variant, on := true) -> void:
		if on: flags[str(f)] = true
		else: flags.erase(str(f))
	func get_var(k: Variant, d: Variant = null) -> Variant: return vars.get(str(k), d)
	func set_var(k: Variant, v: Variant) -> void: vars[str(k)] = v


class FakeState extends RefCounted:
	var story := FakeStory.new()



class FakeRanch extends Node3D:
	var _game_state := FakeState.new()
	var sent: Array = []
	func _delivered_named_ids() -> Array: return sent


var ranch: FakeRanch
var you: CharacterBody3D
var w: Node3D


func before_each() -> void:
	ranch = add_child_autofree(FakeRanch.new())
	you = CharacterBody3D.new()
	var v := Node3D.new()
	v.name = "Visuals"
	you.add_child(v)
	ranch.add_child(you)
	w = Dragonshy.new()
	ranch.add_child(w)
	w.call("setup", ranch, you, func(_x: float, _z: float) -> float: return 0.0)


func _gone_are(ids: Array) -> void:
	ranch.sent = ids


## All of it built, with bodies that are only names.
func _built() -> Play:
	var dp: Play = w.get("dp")
	for i in 4000:
		if dp.ready_up():
			break
		await wait_frames(1)
	assert_true(is_instance_valid(dp.him), "he is there")
	assert_true(is_instance_valid(dp.ash), "and all the rest")
	return dp


func _run(dp: Play, begin: Callable, most: float) -> float:
	begin.call()
	dp.set_process(false)
	var t := 0.0
	while not dp.over and t < most:
		dp._process(1.0 / 30.0)
		t += 1.0 / 30.0
	return t


func test_its_day() -> void:
	assert_eq(int(Calendar.of(&"dragonshy").day), Dragonshy.R_FIRST_DAY)


func test_it_comes_while_one_of_them_is_left() -> void:
	assert_false(w.call("sent_off"))
	_gone_are(ALL.slice(0, 5))
	assert_false(w.call("sent_off"), "Fluttershy alone")
	_gone_are(["fluttershy"])
	assert_false(w.call("sent_off"), "without her")
	_gone_are(ALL)
	assert_true(w.call("sent_off"))


func test_the_smoke() -> void:
	var st: FakeStory = ranch._game_state.story
	w.set("_phase", 1)
	for phase in 6:
		w.set("_phase", phase)
		w.set("_day", 15)
		assert_false(w.call("smoky"), "not before its day")
	w.set("_phase", w.WorldStateScript.Phase.DAY)
	w.set("_day", 16)
	assert_true(w.call("smoky"))
	w.set("_day", 19)
	assert_true(w.call("smoky"), "till somepony goes up there")
	_gone_are(ALL)
	st.set_var("dragon_first", 16)
	assert_false(w.call("smoky"), "a day, with nopony left")
	_gone_are([])
	st.set_flag("dragon_done")
	assert_false(w.call("smoky"))


func test_the_smoke_drifts_in_and_off() -> void:
	w.set_process(false)
	w.set("_day", 16)
	w.set("_phase", w.WorldStateScript.Phase.DAWN)
	w.call("_mind_the_smoke")
	for on: bool in [true, false]:
		w.set("_phase", w.WorldStateScript.Phase.DAY if on else w.WorldStateScript.Phase.DUSK)
		w.call("_mind_the_smoke")
		assert_not_null(w.get("_lid"), "it is not gone at once")
		var was := float(w.get("_lid").there)
		assert_almost_eq(was, 0.0 if on else 1.0, 0.001, "nor there at once")
		var t := 0.0
		while t < 12.0 and w.get("_lid") != null:
			w._process(1.0 / 30.0)
			t += 1.0 / 30.0
			if w.get("_lid") != null:
				assert_lt(absf(float(w.get("_lid").there) - was), 0.02)
				was = w.get("_lid").there
	assert_null(w.get("_lid"), "and then it is")


func test_a_day_loaded_in_the_middle_of_it_has_its_smoke() -> void:
	w.set_process(false)
	w.call("tick", w.WorldStateScript.Phase.DAY, 16)
	assert_eq(float(w.get("_lid").there), 1.0)


func test_where_the_pipe_is_is_asked_once() -> void:
	var a: Vector3 = w.call("roof")
	w.ground_fn = func(_x: float, _z: float) -> float: return 50.0
	assert_eq(w.call("roof"), a)


func test_nopony_sent_is_in_it() -> void:
	for id: String in ALL:
		_gone_are([id])
		w.call("_lay")
		assert_false((w.get("_list") as Array).has(StringName(id)), id)
		assert_eq((w.get("_list") as Array).size(), 5)
		w.call("_send_home")


func test_every_part_ends_if_you_do_nothing() -> void:
	var dp := await _built()
	for part: Array in [["start_way", 70.0], ["start_snore", 40.0], ["start_fight", 30.0], ["start_climb", 40.0], ["start_stare", 20.0]]:
		var t := _run(dp, Callable(dp, part[0]), part[1])
		assert_true(dp.over, "%s ends (%.1f s)" % [part[0], t])
		gut.p("%s idle: %.1f s" % [part[0], t])
		dp.quit_part()
		assert_false(dp.is_processing())
	assert_eq(dp.saved, 0)


func test_he_is_as_large_as_he_should_be() -> void:
	var dp := await _built()
	dp.up_him()
	assert_gt(dp.him.head_now().origin.y - Play.h(0, 0).y, 25.0, "his head, over the ledge")
	var line_: Transform3D = dp.him.on_line(-30.0)
	assert_true(line_.origin.is_finite())
	# Up his tail from under the edge.
	dp.turn_him()
	assert_lt(dp.him.on_line(-30.5).origin.y, Play.h(0, 0).y - 8.0, "his tail hangs down")
	assert_gt(dp.him.on_line(-1.5).origin.y, Play.h(0, 0).y + 5.0)


func test_what_is_left() -> void:
	(ranch._game_state.story as FakeStory).set_flag("dragon_done")
	you.global_position = Vector3(-60, 0, -10)
	w.call("tick", w.WorldStateScript.Phase.DAY, 17)
	assert_true(is_instance_valid(w.get("_mark")), "his scale")
	assert_true(is_instance_valid(w.get("_line_n")), "and that smoke")
	you.global_position = Vector3(300, 0, 0)
	w.call("tick", w.WorldStateScript.Phase.DAY, 17)
	assert_null(w.get("_mark"))
	assert_null(w.get("_lid"))


## While it lies there the town talks of it, each once; on the Factory's side Pip has nothing to joke about.
func test_the_town_talks_of_the_smoke() -> void:
	var lib := TalkLibrary.new()
	lib.load_all()
	for who: StringName in [&"pip", &"fennel", &"bramble"]:
		var d := lib.by_id(StringName("%s_smoke" % who))
		assert_not_null(d, "%s has a word on it" % who)
		assert_true(d.once)
		assert_true(DialogueRunner.matches(d, {"path": "rescue", "flags": {"smoke_in_air": true}}))
		assert_false(DialogueRunner.matches(d, {"path": "rescue", "flags": {}}), "no smoke, no word")
	assert_false(DialogueRunner.matches(lib.by_id(&"pip_smoke"), {"path": "factory", "flags": {"smoke_in_air": true}}))
