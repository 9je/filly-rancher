extends GutTest
## The doll everypony wants (world/want_it.gd, want_play.gd) and the see-saw (world/see_saw.gd): what you play ends whatever
## you do, nopony who was sent is in it, and what is remembered is right.
const WantScript := preload("res://world/want_it.gd")
const PlayScript := preload("res://world/want_play.gd")
const SawScript := preload("res://world/see_saw.gd")
const Calendar := preload("res://systems/story_calendar.gd")
const Pinkies := preload("res://test/test_pinkie_day.gd")
const DT := 1.0 / 30.0

var home: Pinkies.Home
var you: CharacterBody3D


func before_each() -> void:
	seed(5)
	home = Pinkies.Home.new()
	add_child_autofree(home)
	you = CharacterBody3D.new()
	home.add_child(you)


func after_each() -> void:
	for a: StringName in [&"move_left", &"move_right", &"move_forward", &"move_back", &"jump", &"interact"]:
		Input.action_release(a)


func _stand(script: GDScript) -> Node3D:
	var s := script.new() as Node3D
	home.add_child(s)
	s.call("setup", home, you, func(_x: float, _z: float) -> float: return 0.0)
	return s


func _until(what: Callable) -> void:
	for i in 900:
		if what.call():
			return
		await get_tree().process_frame
	fail_test("never made ready")


func _want(town := 5) -> PlayScript:
	var p: PlayScript = _stand(WantScript).get("play")
	p.small = [&"applebloom"]
	p.cast = WantScript.TOWN.slice(0, town)
	await _until(p.ready_up)
	await _until(p.ready_cast)
	return p


func test_the_chase_ends_with_no_keys() -> void:
	var p := await _want()
	p.start()
	p.set_process(false)
	var t := 0.0
	while not p.over and t < 200.0:
		p._process(DT)
		t += DT
	assert_true(p.over)
	assert_lt(t, PlayScript.LAST + 1.0)
	assert_gt(p.rolled, 0, "it rolls over whoever stands still")
	p.strike()
	assert_null(p._set)
	assert_false(p.is_processing())


func test_nothing_leaves_the_field_whatever_you_press() -> void:
	var p := await _want()
	p.start()
	p.set_process(false)
	var keys: Array[StringName] = [&"move_left", &"move_forward", &"move_right", &"move_back"]
	for i in 2400:
		if p.over:
			break
		if i % 20 == 0:
			for a in keys:
				Input.action_release(a)
			Input.action_press(keys[randi() % 4])
		p._process(DT)
		if not PlayScript.FIELD.grow(0.1).has_point(p._p) or not PlayScript.FIELD.grow(0.1).has_point(p.b):
			fail_test("you at %s, it at %s" % [p._p, p.b])
			return
	pass_test("all in it")
	p.strike()


func test_hearts_are_given_back() -> void:
	var a := StageActor.spawn(home, &"lyra", Vector3.ZERO)
	var had := []
	for mi: MeshInstance3D in a.body.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			had.append(mi.get_surface_override_material(i))
	PlayScript.smitten(a)
	PlayScript.smitten(a)
	PlayScript.smitten(a, false)
	var now := []
	for mi: MeshInstance3D in a.body.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			now.append(mi.get_surface_override_material(i))
	assert_eq(now, had)


func test_whose_spell_and_nopony_sent() -> void:
	var s := _stand(WantScript)
	assert_eq(s.call("caster_id"), &"twilight")
	home.sent = ["twilight", "lyra", "applebloom"]
	assert_eq(s.call("caster_id"), &"starlightglimmer")
	assert_false(s.call("sent_off"))
	assert_false((s.call("_left", WantScript.TOWN) as Array).has(&"lyra"))
	assert_eq((s.call("_left", WantScript.FILLIES) as Array).size(), 2)
	home.sent = ["twilight", "starlightglimmer", "trixie"]
	assert_true(s.call("sent_off"))


func test_the_see_saw_ends_with_no_keys() -> void:
	var s := _stand(SawScript)
	s.call("_lay")
	await _until(func() -> bool: return s.call("_ready_up"))
	s.call("start")
	s.set_process(false)
	var t := 0.0
	while not s.get("over") and t < 200.0:
		s.call("_process", DT)
		t += DT
	assert_true(s.get("over"))
	assert_lt(t, 100.0)
	assert_gt(int(s.get("misses")), 0, "nopony shoved it")
	s.call("_send_home")
	assert_eq(s.get("state"), SawScript.CLOSED)


func test_no_see_saw_without_either() -> void:
	var s := _stand(SawScript)
	assert_false(s.call("sent_off"))
	for id in ["applejack", "rainbowdash"]:
		home.sent = [id]
		assert_true(s.call("sent_off"), id)


func test_their_days() -> void:
	assert_eq(int(Calendar.of(&"want_it").day), WantScript.FIRST_DAY)
	assert_eq(int(Calendar.of(&"see_saw").day), SawScript.FIRST_DAY)
