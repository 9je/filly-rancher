extends GutTest
## systems/watch/rule_pause.gd, and the pause menu over a scene (ui/pause_menu.gd, systems/cinematic.gd).
const Rule := preload("res://systems/watch/rule_pause.gd")
const SeenScript := preload("res://systems/seen.gd")
const Yard := preload("res://test/watch_ranch.gd")
const PauseMenuScene := preload("res://ui/pause_menu.tscn")

var r: Yard


func before_each() -> void:
	r = Yard.new()
	add_child_autofree(r)


func after_each() -> void:
	Input.action_release(&"pause")
	Input.action_release(&"ui_cancel")
	get_tree().paused = false
	Cinematic.held = false


func _tap(t: float) -> void:
	if t > 0.5 and t < 0.6:
		Input.action_press(&"pause")
	else:
		Input.action_release(&"pause")


func test_a_press_that_does_nothing() -> void:
	r.watch(Rule.new(), 2.0, _tap)
	assert_eq(r.lines.said, ["a press of pause did nothing (in the world)"] as Array[String])


func test_a_press_that_does_nothing_in_a_talk() -> void:
	r.people.talking = true
	r.watch(Rule.new(), 2.0, _tap)
	assert_eq(r.lines.said, ["a press of pause did nothing (in talk)"] as Array[String])


func _opens(t: float) -> void:
	_tap(t)
	r.pm.up = t > 0.6 and t < 3.0
	get_tree().paused = r.pm.up


func test_a_press_that_is_answered() -> void:
	r.watch(Rule.new(), 5.0, _opens)
	assert_eq(r.lines.said, [] as Array[String])


func test_the_world_that_goes_on_under_it() -> void:
	r.watch(Rule.new(), 5.0, func(t: float) -> void:
		_opens(t)
		r._world.now += 1.0 / 30.0
		get_tree().paused = false)
	assert_has(r.lines.said, "the pause menu is up and the world runs")
	assert_has(r.lines.said, "the clock runs under the pause menu")


## Shut, and up again a quarter of a second later: two pauses, and the world ran between them.
func test_shut_and_up_again_at_once() -> void:
	r.watch(Rule.new(), 5.0, func(t: float) -> void:
		_tap(t)
		r.pm.up = t > 0.6 and t < 2.0 or t > 2.3 and t < 4.0
		get_tree().paused = r.pm.up
		if not r.pm.up:
			r._world.now += 1.0 / 30.0)
	assert_eq(r.lines.said, [] as Array[String])


func test_the_world_that_does_not_come_back() -> void:
	r.watch(Rule.new(), 5.0, func(t: float) -> void:
		_opens(t)
		get_tree().paused = t > 0.6)
	assert_eq(r.lines.said, ["the world stays still after the pause menu"] as Array[String])


## The real menu over a real scene (till 2026-12-31 a press of Esc in one did nothing at all).
func _key(down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.physical_keycode = KEY_ESCAPE
	e.pressed = down
	Input.parse_input_event(e)


func test_esc_tapped_in_a_scene_is_a_pause_and_the_scene_waits() -> void:
	var pm: PauseMenu = PauseMenuScene.instantiate()
	add_child_autofree(pm)
	pm.can_open = func() -> bool: return not Cinematic.is_playing()
	pm.opened.connect(func() -> void: get_tree().paused = true)
	pm.closed.connect(func() -> void: get_tree().paused = false)
	var c := Cinematic.shared(get_tree())
	var over := [false]
	c.finished.connect(func(_s: bool) -> void: over[0] = true, CONNECT_ONE_SHOT)
	c.play([{"from": Vector3(0, 2, 5), "to": Vector3(3, 2, 5), "look": Vector3.ZERO, "time": 1.2}], {"host": r})
	await get_tree().create_timer(0.4).timeout
	_key(true)
	await get_tree().create_timer(0.1).timeout
	assert_false(pm.is_open(), "it may still be a hold")
	_key(false)
	await get_tree().create_timer(0.1).timeout
	assert_true(pm.is_open(), "a tap is a pause")
	assert_true(get_tree().paused)
	assert_gt(pm.layer, c.layer, "over the bars")
	var at: Vector3 = c._camera.global_position
	await get_tree().create_timer(1.6).timeout
	assert_false(over[0], "it waits")
	assert_eq(c._camera.global_position, at, "and the picture stands")
	_key(true)
	_key(false)
	await get_tree().create_timer(0.2).timeout
	assert_false(pm.is_open())
	assert_true(c.playing)
	assert_lt(pm.layer, c.layer)
	await get_tree().create_timer(1.8).timeout
	assert_true(over[0], "it goes on to its end")


func test_esc_held_in_a_scene_still_skips_and_does_not_pause() -> void:
	var pm: PauseMenu = PauseMenuScene.instantiate()
	add_child_autofree(pm)
	var c := Cinematic.shared(get_tree())
	c.play([{"from": Vector3(0, 2, 5), "look": Vector3.ZERO, "time": 8.0}], {"host": r})
	await get_tree().create_timer(0.4).timeout
	_key(true)
	await get_tree().create_timer(Cinematic.SKIP_HOLD + 0.8).timeout
	assert_false(c.playing)
	_key(false)
	await get_tree().create_timer(0.1).timeout
	assert_false(pm.is_open())


## Esc while asleep, or at a door: the black sheet (layer 90, and a story's own up to 91) stood still over the menu, a black screen with no way out.
func test_a_pause_is_seen_over_any_black_sheet() -> void:
	var pm: PauseMenu = PauseMenuScene.instantiate()
	add_child_autofree(pm)
	var was := pm.layer
	for at: int in [80, 90, 91]:
		var sheet: CanvasLayer = add_child_autofree(CanvasLayer.new())
		sheet.layer = at
		var black := ColorRect.new()
		black.color = Color(0.05, 0.02, 0.07, 0.896)
		black.set_anchors_preset(Control.PRESET_FULL_RECT)
		sheet.add_child(black)
		await get_tree().process_frame
		assert_ne(SeenScript.over(pm), "", "shut, it is under it: the look itself works")
		assert_true(pm.open())
		assert_eq(SeenScript.over(pm), "", "on %d" % at)
		assert_gt((pm.settings_menu().get_parent() as CanvasLayer).layer if pm.settings_menu() != null else pm.layer + 1, pm.layer)
		pm.close()
		assert_eq(pm.layer, was)
		sheet.visible = false


func test_the_rule_says_when_it_can_not_be_seen() -> void:
	var pm: PauseMenu = PauseMenuScene.instantiate()
	add_child_autofree(pm)
	var sheet: CanvasLayer = add_child_autofree(CanvasLayer.new())
	sheet.layer = 100
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.add_child(black)
	pm.open()
	await get_tree().process_frame
	assert_string_contains(SeenScript.over(pm), "1.00 on 100")
	black.color.a = 0.2
	assert_eq(SeenScript.over(pm), "")
	assert_string_contains(FileAccess.get_file_as_string("res://systems/watch/rule_pause.gd"), "SeenScript.over(")


## Her line in a film was heard on under the pause menu, and the film ended early by as much (her voice hangs under a layer that runs through pauses).
func test_a_voice_in_a_film_waits_under_the_pause() -> void:
	var bark := load("res://ui/bark.gd") as GDScript
	var c := Cinematic.shared(get_tree())
	assert_ne(String(bark.call("narrate", c, &"rarity", "The worst possible thing!")), "")
	var v: AudioStreamPlayer = bark.get("_narrating")
	await get_tree().process_frame
	assert_true(v.can_process())
	get_tree().paused = true
	assert_false(v.can_process(), "her voice")
	var left := float(bark.call("talk_left"))
	await get_tree().create_timer(0.4).timeout
	assert_almost_eq(float(bark.call("talk_left")), left, 0.05, "and how long she has still to say")
	get_tree().paused = false
	bark.call("stop_narrating")
	bark.call("nopony_talks")


class Shore extends Node3D:
	func local(p: Vector3) -> Vector3: return p
	func place(p: Vector3) -> Vector3: return p
	func h(_x: float, _z: float) -> float: return 0.0
	func at(x: float, z: float, up := 0.0) -> Vector3: return Vector3(x, up, z)


class Swimmer extends CharacterBody3D:
	func carry_to(p: Vector3, _b := false) -> void: global_position = p
	func let_go() -> void: pass
	func reset_tick_blend() -> void: pass


func test_the_tide_stands_still_with_her_on_it() -> void:
	var shore: Shore = add_child_autofree(Shore.new())
	var her: Swimmer = add_child_autofree(Swimmer.new())
	var tide: Node3D = add_child_autofree((load("res://world/beach_tide.gd") as GDScript).new())
	tide.set_process(false)
	tide.set_physics_process(false)
	tide.set("beach", shore)
	tide.set("player", her)
	her.global_position = Vector3(0, 0, 70)
	tide.call("carry_in")
	await get_tree().create_timer(0.3).timeout
	get_tree().paused = true
	await get_tree().physics_frame
	var at := her.global_position
	assert_lt(at.z, 70.0, "she is on her way in")
	await get_tree().create_timer(0.4).timeout
	assert_eq(her.global_position, at)
	get_tree().paused = false
	await get_tree().create_timer(2.2).timeout
	assert_false(bool(tide.get("carrying")), "and then all the way")


func _body(file: String, head: String) -> String:
	var src := FileAccess.get_file_as_string("res://world/%s.gd" % file)
	var at := src.find(head)
	var end := src.find("\nfunc ", at + 5)
	return "" if at < 0 else src.substr(at, end - at if end > 0 else -1)


## A flag that only says "seen" stands after the film: closed in the middle of it, it comes again.
func test_a_scene_is_told_after_it_has_been_seen() -> void:
	for row: Array in [["ranch", "func play_spike_bong(", "set_flag(SpikeBongScript.FLAG)", ".play(["], ["gorge_story", "func _first_look(", 'set_flag("gorge_seen")', "_scene(["], ["rainboom_day", "func _meet(", '_set_flag("boom_met")\n\tstate = WAIT', ".play(["],
			["ranch", "func _yard_empty_beat(", 'set_flag("yard_empty_seen")', ".play(["], ["ranch", "func _arrival(", '\n\t\t], {"freeze": [player], "host": self})\n\t\t_game_state.story.set_flag("arrival_flyover")', "await Cinematic"], ["gala_story", "func _meeting(", 'set_flag("gala_sunset")', "film("],
			["gorge_story", "func _meet(", 'set_flag("gorge_met")', "_scene(["], ["cider_race", "func _meet(", '_set_flag("cider_met")', ".play("], ["pump", "func _first_time(", "PRIMED)", ".play(["], ["pump", "func _first_time(", "\t_mark()", ".play(["], ["pump", "func _film(", "TUMBLES)", ".play("],
			["gray_pony", "func _meet(", 'set_flag", "gray_seen")', ".play(["], ["ursa_night", "func _boast(", '"ursa_boast")', "await _film("], ["ursa_night", "func _morning(", '"ursa_seen")', "await _film("],
			["late_cart", "func _set_off(", '"set_flag", "late_cart_seen")', ".play(["], ["sick_barn", "func _meet(", '"sick_met")', ".play(["], ["open_house", "func _first(", '"came_back")', ".play(["],
			["pinkie_day", "func _see(", '"pk_seen")', "await _film("], ["sky_events", "func sonic_rainboom(", '"set_flag", "sky_rainboom")', ".play("]]:
		var body := _body(row[0], row[1])
		assert_gt(body.find(row[3]), -1, "%s %s" % [row[0], row[1]])
		assert_gt(body.find(row[2]), body.find(row[3]), "%s %s: told before it was seen" % [row[0], row[1]])


## Where the flag is something won, it is written as the scene begins, and "not seen yet" with it, which its end takes away.
func test_what_was_won_is_kept_and_the_scene_comes_again() -> void:
	for row: Array in [["vegas_story", "vegas_flim"], ["vegas_story", "vegas_flam"], ["vegas_story", "vegas_rode"], ["vegas_story", "vegas_last"], ["gorge_story", "gorge_win"], ["cider_race", "cider_word"], ["ranch", "debt_cleared"]]:
		var src := FileAccess.get_file_as_string("res://world/%s.gd" % row[0])
		var begins := src.find('"scene_begins", "%s"' % row[1]) if row[0] != "ranch" else src.find('scene_begins("%s")' % row[1])
		assert_gt(begins, -1, "%s begins" % row[1])
		assert_gt(maxi(src.find('"scene_seen", "%s"' % row[1]), src.find('scene_seen("%s")' % row[1])), begins, "%s seen, after it begins" % row[1])
	var s := Story.new()
	s.scene_begins("a")
	s.scene_begins("a")
	s.scene_begins("b")
	var t := Story.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_true(t.is_unseen("a"), "kept in the save")
	t.scene_seen("a")
	assert_false(t.is_unseen("a"))
	assert_true(t.is_unseen("b"))
	assert_false(Story.new().is_unseen("a"), "an old save plays nothing again")


## The light at the mail wall is shown to who has come to it, after a pause: it came 23 m off in the middle of a run, 0.07 s after the late cart
## had driven away (the watch, day 10).
func test_the_mail_wall_waits_for_her() -> void:
	assert_lt(float((load("res://world/sight_broke_in.gd") as GDScript).get_script_constant_map().COME), 15.0)
	assert_string_contains(_body("sight_broke_in", "func _comes_to_it("), '"by_itself"')
	assert_string_contains(_body("sight_broke_in", "func use("), '"scene_seen", SHOWN')
