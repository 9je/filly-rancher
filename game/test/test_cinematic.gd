extends GutTest
## THE CINEMATIC PLAYER (P8 S9): a scene plays its shots on its own camera, gives the game its
## camera back, freezes and thaws who it was told to, waits for can_start, and can be skipped.


func _scene() -> Node3D:
	var world := Node3D.new()
	add_child_autofree(world)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.current = true
	return world


func test_it_plays_on_its_own_camera_and_hands_the_old_one_back() -> void:
	var world := _scene()
	var game_cam := get_viewport().get_camera_3d()
	var c := Cinematic.shared(get_tree())
	var body := Node3D.new()
	world.add_child(body)
	var seen := []
	c.started.connect(func() -> void: seen.append(get_viewport().get_camera_3d()), CONNECT_ONE_SHOT)
	var skipped: bool = await c.play([
		{"from": Vector3(0, 2, 5), "to": Vector3(1, 2, 5), "look": Vector3.ZERO, "time": 0.2},
		{"from": "here", "to": Vector3(2, 3, 5), "look": Vector3.ZERO, "time": 0.2,
			"caption": "A test"}], {"host": world, "freeze": [body]})
	assert_false(skipped)
	assert_ne(seen[0], game_cam, "the scene had its own camera")
	assert_eq(get_viewport().get_camera_3d(), game_cam, "and gave the game's back")
	assert_eq(body.process_mode, Node.PROCESS_MODE_INHERIT, "thawed")
	assert_false(c.playing)


func test_it_waits_for_can_start_and_can_be_skipped() -> void:
	var world := _scene()
	var c := Cinematic.shared(get_tree())
	var ok := [false]
	get_tree().create_timer(0.3).timeout.connect(func() -> void: ok[0] = true)
	get_tree().create_timer(0.8).timeout.connect(func() -> void: c.skip())
	var t0 := Time.get_ticks_msec()
	var skipped: bool = await c.play([{"from": Vector3(0, 2, 5), "look": Vector3.ZERO,
		"time": 30.0}], {"host": world, "can_start": func() -> bool: return ok[0]})
	assert_true(skipped, "a long shot ends early when skipped")
	assert_gte(Time.get_ticks_msec() - t0, 300, "it waited for can_start")
	assert_lt(Time.get_ticks_msec() - t0, 5000)


class JumpFake extends Node:
	var swallowed := 0

	func swallow_jump() -> void:
		swallowed += 1


## U2 (owner playtest 2026-12-20): Space skipped scenes, so jumping skipped them by accident.
## Only Esc (ui_cancel) held for SKIP_HOLD skips; Space and E held longer do nothing.
func test_only_a_held_esc_skips_and_space_or_e_never_do() -> void:
	assert_eq(Cinematic.SKIP_ACTIONS, [&"ui_cancel"] as Array[StringName])
	var world := _scene()
	var c := Cinematic.shared(get_tree())
	var body := JumpFake.new()
	world.add_child(body)
	var t0 := Time.get_ticks_msec()
	var done := [false, false]
	c.finished.connect(func(s: bool) -> void: done[0] = true; done[1] = s, CONNECT_ONE_SHOT)
	c.play([{"from": Vector3(0, 2, 5), "look": Vector3.ZERO, "time": 4.0}],
		{"host": world, "freeze": [body]})
	await wait_seconds(0.5)
	Input.action_press(&"jump")
	Input.action_press(&"interact")
	await wait_seconds(Cinematic.SKIP_HOLD + 0.4)
	assert_true(c.playing, "Space and E held past the hold time do not skip")
	assert_false(done[0])
	Input.action_release(&"jump")
	Input.action_release(&"interact")
	Input.action_press(&"ui_cancel")
	await wait_seconds(Cinematic.SKIP_HOLD * 0.5)
	assert_true(c.playing, "half a hold is not a skip")
	await wait_seconds(Cinematic.SKIP_HOLD * 0.5 + 0.8)
	Input.action_release(&"ui_cancel")
	assert_true(done[0], "a full Esc hold skips")
	assert_true(done[1], "and says it was skipped")
	assert_lt(Time.get_ticks_msec() - t0, 3900, "before the shot ran out")
	assert_eq(body.swallowed, 1, "a frozen body is told to forget the jump key on thaw")
	assert_false(c.playing)


## Maud's punchline starts a tenth of a second before a cut, and the cut wiped it (2026-12-22).
func test_a_line_being_said_keeps_its_caption_over_a_cut() -> void:
	var world := _scene()
	var c := Cinematic.shared(get_tree())
	var after := []
	await c.play([
		{"from": Vector3(0, 2, 5), "look": Vector3.ZERO, "time": 0.2, "call": func() -> void:
			c.line("That's a rock.")
			c.speaking = "That's a rock."},
		{"from": Vector3(1, 2, 5), "look": Vector3.ZERO, "time": 0.3, "call": func() -> void:
			after.append(c.get("_cap_target"))
			c.line("")},
		{"from": Vector3(2, 2, 5), "look": Vector3.ZERO, "time": 0.2, "call": func() -> void:
			after.append(c.get("_cap_target"))}], {"host": world})
	assert_eq(after, [1.0, 0.0], "kept while she says it, gone once she has")


class RunnerFake extends Node3D:
	var ap := AnimationPlayer.new()

	func _init() -> void:
		var lib := AnimationLibrary.new()
		for id in ["idle", "gallop"]:
			var a := Animation.new()
			a.loop_mode = Animation.LOOP_LINEAR
			lib.add_animation(id, a)
		ap.add_animation_library(&"", lib)
		add_child(ap)

	func get_animation_player() -> AnimationPlayer:
		return ap


func test_a_player_caught_running_stands_through_the_scene() -> void:
	var world := _scene()
	var c := Cinematic.shared(get_tree())
	var r := RunnerFake.new()
	world.add_child(r)
	r.ap.play(&"gallop")
	var seen := []
	await c.play([{"from": Vector3(0, 2, 5), "look": Vector3.ZERO, "time": 0.2, "call": func() -> void:
		seen.append(String(r.ap.current_animation))
		seen.append(r.ap.can_process())}], {"host": world, "freeze": [r]})
	assert_eq(seen, ["idle", true], "she stands, and breathes")
	assert_eq(r.ap.process_mode, Node.PROCESS_MODE_INHERIT, "handed back as it was")


## Owner 2026-12-24: "cutscenes glitching through your player model".
func test_you_are_out_of_a_shot_that_would_go_through_you() -> void:
	var you := Vector3.ZERO
	assert_true(Cinematic.in_the_way(Vector3(0.2, 1.2, 0.8), Vector3(0, 1, -6), you), "the camera is in you")
	assert_true(Cinematic.in_the_way(Vector3(0, 1.4, 4), Vector3(0, 1, -5), you), "square between it and her")
	assert_false(Cinematic.in_the_way(Vector3(0, 1.4, 4), Vector3(2.5, 1, -3), you), "at the edge of the picture")
	assert_false(Cinematic.in_the_way(Vector3(0, 1.3, 1.4), Vector3(0, 1.1, 0), you), "your own close-up")
	assert_false(Cinematic.in_the_way(Vector3(0, 1.4, 4), Vector3(0, 1, 1.8), you), "you are behind her")


class YouFake extends Node3D:
	func _init() -> void:
		var v := Node3D.new()
		v.name = "Visuals"
		add_child(v)

	func swallow_jump() -> void:
		pass


func test_you_come_back_for_the_next_shot_and_after() -> void:
	var world := _scene()
	var c := Cinematic.shared(get_tree())
	var p := YouFake.new()
	world.add_child(p)
	var body := p.get_node("Visuals") as Node3D
	var one := StageActor.new()
	world.add_child(one)
	one.position = Vector3(8, 0, 0)
	var seen := []
	var look := func(t: float) -> void:
		get_tree().create_timer(t).timeout.connect(func() -> void: seen.append(body.visible))
	await c.play([
		{"from": Vector3(0, 1.4, 4), "look": Vector3(0, 1, -5), "time": 0.3, "call": look.bind(0.12)},
		{"from": Vector3(3, 1.4, 4), "look": Vector3(0, 1, 0), "time": 0.3, "call": look.bind(0.12)},
		{"from": Vector3(12, 1.4, 4), "look": Vector3(8, 1, 0), "time": 0.3, "call": func() -> void:
			one.position = Vector3(0.2, 0, 0)
			look.call(0.12)},
	], {"host": world, "freeze": [p]})
	assert_eq(seen, [false, true, false], "in the way; of you; somepony standing in you")
	assert_true(body.visible, "and back when it is over")


func test_the_display_a_card_gives_back_in_the_middle_waits_for_the_end() -> void:
	var world := _scene()
	var hud := CanvasLayer.new()
	hud.name = "HUD"
	world.add_child(hud)
	var purse := Label.new()
	hud.add_child(purse)
	hud.visible = false
	var during := []
	get_tree().create_timer(0.15).timeout.connect(func() -> void: hud.visible = true)
	get_tree().create_timer(0.3).timeout.connect(func() -> void: during.append(hud.visible or purse.is_visible_in_tree()))
	await Cinematic.shared(get_tree()).play([{"from": Vector3(0, 2, 5), "look": Vector3.ZERO, "time": 0.6}], {"host": world})
	assert_eq(during, [false], "not over the picture")
	assert_true(hud.visible, "and there again after")
	hud.visible = false
	hud.visible = true
	assert_true(hud.visible, "and nobody minds it any more")


## A bark in a film is a caption in the bar: over her head it is out of a close picture (ui/bark.gd).
func test_a_bark_in_a_film_is_a_caption() -> void:
	var world := _scene()
	var c := Cinematic.shared(get_tree())
	var bark := load("res://ui/bark.gd") as GDScript
	var near := Node3D.new()
	world.add_child(near)
	var far := Node3D.new()
	world.add_child(far)
	far.position = Vector3(0, 0, -14)
	var got := {}
	await c.play([
		{"from": Vector3(0, 1.4, 2.5), "look": Vector3(0, 1.4, 0), "time": 0.5, "call": func() -> void:
			got["near"] = bark.call("pop", near, "It's so FLAT!", 0.1)
			got["said"] = (c.get("_caption") as Label).text
			got["near_seen"] = (got.near as Label3D).visible
			got["far_seen"] = (bark.call("pop", far, "Welcome.", 0.1) as Label3D).visible},
		{"from": Vector3(0, 1.4, 2.5), "look": Vector3(0, 1.4, 0), "time": 0.5, "until": func() -> bool: return got.has("played"), "call": func() -> void:
			got["played"] = (bark.call("pop", near, "Ooh, for us?", 0.1) as Label3D).visible}], {"host": world})
	assert_eq(got.said, "It's so FLAT!", "in the bar")
	assert_false(got.near_seen, "and not over her head as well")
	assert_true(got.far_seen, "a call from down the road is over whoever calls")
	assert_true(got.played, "and so is what is said while you play")


## Skipped, a scene's own tweens are still running when whoever staged it strikes the set: not one of them steps after that.
func test_no_tween_of_the_set_steps_once_it_is_struck() -> void:
	var world := _scene()
	var c := Cinematic.shared(get_tree())
	var set_piece := Node3D.new()
	world.add_child(set_piece)
	var struck := [false]
	var late := [0]
	set_piece.create_tween().tween_method(func(_k: float) -> void: late[0] += 1 if struck[0] else 0, 0.0, 1.0, 30.0)
	get_tree().create_timer(0.3).timeout.connect(func() -> void: c.skip())
	await c.play([{"from": Vector3(0, 2, 5), "look": Vector3.ZERO, "time": 20.0}], {"host": world})
	struck[0] = true
	set_piece.queue_free()
	for i in 4:
		await get_tree().process_frame
	assert_eq(late[0], 0, "nothing moves on a set that is gone")
	assert_false(is_instance_valid(set_piece))


## What a film had still to do goes with it when it is skipped, and stays when it is seen to its end.
func test_a_skipped_film_takes_its_cues_with_it() -> void:
	var world := _scene()
	var c := Cinematic.shared(get_tree())
	var story := Node.new()
	world.add_child(story)
	for skipped: bool in [true, false]:
		var said := [0]
		if skipped:
			get_tree().create_timer(0.2).timeout.connect(func() -> void: c.skip())
		await c.play([{"from": Vector3(0, 2, 5), "look": Vector3.ZERO, "time": 9.0 if skipped else 0.2, "call": func() -> void:
			Cinematic.cue(story).tween_callback(func() -> void: said[0] += 1).set_delay(1.4)}], {"host": world})
		await get_tree().create_timer(1.6).timeout
		assert_eq(said[0], 0 if skipped else 1, "skipped: %s" % skipped)


## Skipped by holding Esc, and Esc again just as the bars had gone: the scene struck its set and put you somewhere else under the pause menu
## (the soak bot, 2027-01-01: 13 m, at the Gala).
func test_a_pause_in_the_last_frame_of_a_scene_holds_its_end() -> void:
	var world := _scene()
	var c := Cinematic.shared(get_tree())
	await c.play([{"time": 0.05, "from": Vector3.ZERO, "look": Vector3.FORWARD}], {"host": world})
	assert_true(c._seen_off)
	c.play([{"time": 0.05, "from": Vector3.ZERO, "look": Vector3.FORWARD}], {"host": world})
	for i in 400:
		await get_tree().process_frame
		if not c._seen_off:
			break
	assert_false(c._seen_off, "its last frame")
	Cinematic.held = true
	for i in 10:
		await get_tree().process_frame
	assert_true(c.playing, "it waits for you")
	Cinematic.held = false
	for i in 10:
		await get_tree().process_frame
	assert_false(c.playing, "and then it ends")
