extends GutTest
## systems/watch/rule_pause.gd, and the pause menu over a scene (ui/pause_menu.gd, systems/cinematic.gd).
const Rule := preload("res://systems/watch/rule_pause.gd")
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
