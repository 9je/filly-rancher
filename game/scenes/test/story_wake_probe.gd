extends SceneTree
## THE NIGHT CALLS, for real: the bed at dusk, the door that is still open the night after, and who is led out.
##   SWP ok|BAD ..   SWP_DONE bad=n     [--out=<dir>] takes pictures (scratchpad/gpu_run.sh)
var ranch: Node
var player: CharacterBody3D
var story: Object
var world: Object
var bad := 0
var out := ""
var _n := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	bad += int(not good)
	print("SWP %s %s" % ["ok " if good else "BAD", what])


func _snap(tag: String) -> void:
	if out == "":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%02d_%s.jpg" % [out, _n, tag])
	_n += 1


func _wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await physics_frame
		t += 1.0 / 60.0


## Till `what`, skipping films; false when it never came.
func _till(what: Callable, secs: float, skip := true) -> bool:
	var t := 0.0
	while not bool(what.call()) and t < secs:
		if skip and Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await physics_frame
		t += 1.0 / 60.0
	return bool(what.call())


func _kind() -> String:
	return String(ranch.call("_story_lead_kind"))


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	story = ranch.call("get_story")
	world = ranch.get("_world")
	for f in ["has_scoop", "met_fennel", "met_bramble", "met_pip", "depot_explained", "first_bloomed_delivery", "tumble_joined", "color_jar", "gray_whole"]:
		story.call("set_flag", f)
	((ranch.get("_game_state") as Object).get("ledger") as Object).call("shut", 40)
	story.set("deliveries", 3)
	var fs := ranch.call("first_sight") as Node3D
	# Day 9, dusk, and nopony has shown you anything yet: to bed.
	world.call("set_elapsed", 8.0 * 1200.0 + 700.0)
	await _wait(1.0)
	_ok(ranch.call("night_caller") == &"first_sight", "the bed knows who wants you: %s" % ranch.call("night_caller"))
	ranch.call("_sleep_with_fade")
	await _wait(3.75)
	await _snap("lids")
	await _till(func() -> bool: return not bool(ranch.get("_sleeping")), 8.0)
	_ok(int(world.call("phase")) == 3 and int(world.call("cycle_index")) == 8, "awake in the dark of the same day")
	_ok(ranch.call("night_caller") == &"", "to bed again is dawn")
	_ok(await _till(func() -> bool: return int(fs.get("step")) == 1, 30.0), "she went in, the door is open")
	await _wait(1.0)
	_ok(_kind() == "card:Her door is still open" and String((ranch.call("current_objective") as Dictionary).words) == "Her door is still open", "trail and card: %s" % (ranch.call("current_objective") as Dictionary).words)
	await _snap("card")
	ranch.call("sleep_till_dawn")
	await _wait(1.5)
	_ok(int(fs.get("step")) == 0 and _kind() != "card:Her door is still open", "shut by morning")
	world.call("set_elapsed", 9.0 * 1200.0 + 790.0)
	var film := [false]
	await _till(func() -> bool:
		film[0] = film[0] or Cinematic.is_playing()
		return int(fs.get("step")) == 1, 8.0, false)
	_ok(int(fs.get("step")) == 1 and not film[0], "the next night it is just open, no film again")
	# The steward's: short on color, and one with a name goes.
	story.call("set_flag", "first_sight")
	story.call("set_var", "reveal_route", "steward")
	for s: Node in ranch.call("_plot_slots"):
		s.call("set_overgrown", false) if s.has_method("set_overgrown") else null
		s.call("build", load("res://data/plots/pen_grand.tres"))
	var pen := ((ranch.call("_plot_slots") as Array)[0] as Node).call("get_built") as Node
	for id: StringName in [&"lyra", &"bonbon"]:
		var inst := PonyInstance.create(id)
		(ranch.get("_game_state") as Object).call("add_pony", inst)
		pen.call("add_pony", inst)
	await _wait(0.5)
	var took: Array = ranch.call("collectors_take_owed", 0.1)
	_ok(took.size() == 1 and (story.call("get_var", "led_out", []) as Array).size() == 1, "they take one: %s" % [took])
	world.call("set_elapsed", 10.0 * 1200.0 + 60.0)
	# Only by the road they come down, not wherever she runs.
	var tag: Script = load("res://world/tumble_tag.gd")
	var road: Vector2 = (tag.WAY[0] as Vector2).lerp(tag.WAY[1], 0.5)
	for off: Vector2 in [Vector2(0, 45), Vector2(0, 2)]:
		player.global_position = ranch.call("_ground_point", Vector3(road.x + off.x, 0, road.y + off.y)) + Vector3.UP * 0.1
		player.velocity = Vector3.ZERO
		if off.y > 9.0:
			_ok(not await _till(func() -> bool: return Cinematic.is_playing(), 9.0, false), "not 45 m away from it")
	_ok(await _till(func() -> bool: return Cinematic.is_playing(), 20.0, false), "and you see it")
	for i in 6:
		await _wait(1.9)
		await _snap("led")
	await _till(func() -> bool: return (story.call("get_var", "led_out", []) as Array).is_empty(), 20.0, false)
	_ok((story.call("get_var", "led_out", []) as Array).is_empty() and player.visible, "once")
	await _wait(0.6)
	await _snap("why")
	# On the heist they may not have her.
	story.call("set_var", "reveal_route", "heist")
	story.call("set_var", "heist_day", 9)
	(ranch.get("_economy") as Object).call("grant", 500)
	var bits := int(ranch.call("_current_bits"))
	took = ranch.call("collectors_take_owed", 4.0)
	_ok(took.is_empty() and bits - int(ranch.call("_current_bits")) == 100, "on the heist it is bits: %d" % (bits - int(ranch.call("_current_bits"))))
	# A runaway wakes you.
	story.call("set_var", "reveal_route", "steward")
	story.call("set_var", "gray_sent", 5)
	story.call("set_flag", "tumble_gone")
	world.call("set_elapsed", 11.0 * 1200.0 + 700.0)
	await _till(func() -> bool: return bool(ranch.call("scene_free")) and not Cinematic.is_playing(), 10.0)
	_ok(ranch.call("night_caller") == &"runaway", "a gate is open: %s" % ranch.call("night_caller"))
	await ranch.call("_sleep_with_fade")
	_ok(await _till(func() -> bool: return int((ranch.call("runaway") as Node).get("state")) != 0, 12.0), "and she is out")
	await _till(func() -> bool: return _kind() == "runaway", 20.0)
	_ok(_kind() == "runaway", "with her trail: %s" % _kind())
	print("SWP_DONE bad=%d" % bad)
	quit()
