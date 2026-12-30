extends SceneTree
## WHAT ELSE CAN HAPPEN round the three games of the far places (everfree_zap.gd, caves_run.gd, beach_boat.gd), with real keys:
## Esc in the dark before the film, in its first second and in its last; a day that turns in the middle; night on the first day;
## "Get unstuck"; E twice; a save read half way. Nothing is paid twice, and she stands on good ground.
##   --headless ... -- --people [--only=zap|caves|boat]    FRESH_DONE
var ranch: Node
var player: CharacterBody3D
var ev: Object
var world: Object
var story: Object
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("FRESH %s %s" % ["ok  " if ok else "_FAIL", what])
	fails += 0 if ok else 1


func _wait(secs: float) -> void:
	await create_timer(secs).timeout


func _press(a: StringName, secs := 0.1) -> void:
	ev.press(a)
	await _wait(secs)
	ev.release(a)
	await _wait(0.06)


func _until(what: Callable, secs: float) -> bool:
	var till := Time.get_ticks_msec() + int(secs * 1000.0)
	while not bool(what.call()):
		if Time.get_ticks_msec() > till:
			return false
		await process_frame
	return true


func bits() -> int:
	return int(ranch.get("_economy").get("bits"))


func v(id: String) -> int:
	return int(story.call("get_var", id, -1))


func _run() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	player = ranch.get("player")
	ev = load("res://test_input/real_input.gd")
	world = ranch.get("_world")
	story = ranch.call("get_story")
	if only in ["", "zap"]:
		await _zap()
	if only in ["", "caves"]:
		await _caves()
	if only in ["", "boat"]:
		await _boat()
	print("FRESH fails=%d" % fails)
	print("FRESH_DONE")
	quit()


## Half a minute before the day turns.
func _late(day: int) -> int:
	world.call("set_elapsed", 1200.0 * (day + 1) - 30.0)
	return int(world.call("cycle_index"))


func _zap() -> void:
	# The first evening she could: found yesterday, the splinter out, and the fire not yet counted.
	world.call("set_elapsed", 1200.0 * 14 + 775.0)
	var today := int(world.call("cycle_index"))
	for f: String in ["wood_met", "wood_found", "wood_splinter", "wood_kept"]:
		story.call("set_flag", f)
	story.call("set_var", "wood_day", today - 1)
	var deep: Node3D = ranch.call("deep_everfree") if ranch.has_method("deep_everfree") else ranch.get("_deep")
	var tale: Node3D = deep.get("story")
	var zap: Node3D = tale.get("zap")
	tale.call("tick", world.call("phase"), today)
	deep.call("_build")
	deep.set("inside", true)
	if ranch.has_method("in_the_wood"):
		ranch.call("in_the_wood", true)
	ranch.call("_place_player", deep.call("at", 0.0, 2.0, 0.2), PI)
	_check(await _until(func() -> bool: return bool(zap.call("done_laying")), 60.0), "the wood is laid out")
	ranch.call("_place_player", deep.call("at", -1.3, 7.6, 0.2), PI)
	await _wait(1.0)
	var b0 := bits()
	await _press(&"interact")
	_check(int(zap.get("state")) == 1, "begun at dusk, phase %d" % world.call("phase"))
	await _wait(1.0)
	world.call("set_elapsed", 1200.0 * 14 + 785.0)
	await _wait(1.5)
	_check(bool((zap.get("basket") as Node3D).visible) and bool((zap.get("trees")[0].stars as Node3D).visible), "night has come (calls '%s') and the basket stands" % tale.get("after").call("calls"))
	story.call("set_flag", "wood_counted")
	# A pause is a pause.
	var left := float(zap.get("left"))
	await _press(&"ui_cancel")
	await _wait(1.5)
	_check(paused and left - float(zap.get("left")) < 0.5, "paused: the clock waits (%.2f)" % (left - float(zap.get("left"))))
	ranch.get("pause_menu").call("close")
	await _wait(0.3)
	_check(not paused, "and goes on")
	zap.call("_take", 4)
	ranch.call("unstick")
	await _wait(1.0)
	_check(int(zap.get("state")) == 1 and player.is_on_floor(), "unstuck, on the ground, still picking")
	zap.set("_next", 90.0)
	ranch.call("_place_player", deep.call("at", -1.3, 7.6, 0.2), PI)
	await _wait(0.3)
	_check(int(zap.get("count")) == 4, "four in the basket")
	zap.set("left", 60.0)
	await _press(&"interact")
	_check(int(zap.get("state")) == 1, "E as she sets them down does not end the day")
	# And the day turns.
	var d := _late(14)
	zap.set("left", 60.0)
	await _wait(0.6)
	world.call("set_elapsed", 1200.0 * 15 + 5.0)
	await _wait(1.0)
	_check(int(tale.get("_day")) == d + 1, "the day has turned")
	zap.set("left", 0.5)
	await _wait(1.0)
	_check(int(zap.get("state")) == 0 and bits() - b0 == 20, "paid %d for four" % (bits() - b0))
	_check(v("wood_zap_paid") == d, "for the day it began (%d, %d)" % [v("wood_zap_paid"), d])
	deep.set("inside", false)
	if ranch.has_method("in_the_wood"):
		ranch.call("in_the_wood", false)
	await _wait(0.5)


func _caves() -> void:
	world.call("set_elapsed", 1200.0 * 16 + 430.0)
	var today := int(world.call("cycle_index"))
	var caves: Node3D = ranch.call("crystal_caves")
	var tale: Node3D = caves.get("story")
	var run: Node3D = tale.get("run")
	for f: String in ["caves_met", "caves_found", "caves_dark", "caves_early"]:
		story.call("set_flag", f)
	story.call("set_var", "caves_step", ((caves.get("light") as Object).get("STEPS") as Array).size())
	story.call("set_var", "caves_day", today - 7)
	story.call("set_var", "caves_copy", 1)
	tale.call("tick", world.call("phase"), today)
	caves.call("_build")
	caves.call("step_in", true)
	var c: Vector2 = run.CART
	ranch.call("_place_player", caves.call("at", c.x + 2.2, c.y - 0.4, 0.1), 0.0)
	await _wait(2.0)
	await _film_game("caves", tale, func() -> bool: return bool(run.get("on")), func() -> void: run.set("s", (run.get("track") as Object).get("length") - 10.0),
		"caves_run_paid", func() -> bool:
			var l: Vector3 = caves.call("local", player.global_position)
			return Vector2(l.x, l.z).distance_to(c) < 5.0 and absf(l.y) < 2.0, 16, "the long way down")
	caves.call("step_in", false)
	await _wait(0.5)


func _boat() -> void:
	world.call("set_elapsed", 1200.0 * 24 + 430.0)
	var today := int(world.call("cycle_index"))
	var beach: Node3D = ranch.call("tide_beach") if ranch.has_method("tide_beach") else ranch.find_child("TideBeach", true, false)
	var tale: Node3D = beach.get("story")
	var boat: Node3D = tale.get("boat")
	for f: String in ["beach_open", "beach_met", "beach_done", "beach_laid", "beach_lit", "beach_answer"]:
		story.call("set_flag", f)
	story.call("set_var", "beach_step", 7)
	story.call("set_var", "beach_day", today - 9)
	story.call("set_var", "beach_after_day", today - 3)
	tale.call("tick", world.call("phase"), today)
	beach.call("_build")
	beach.call("step_in", true)
	var c: Vector2 = boat.LIES
	ranch.call("_place_player", beach.call("at", c.x - 2.6, c.y - 2.4, 0.1), 0.0)
	await _wait(2.5)
	await _film_game("boat", tale, func() -> bool: return bool(boat.get("on")), func() -> void:
			boat.set("got", 6)
			boat.set("over", true),
		"boat_paid", func() -> bool: return (beach.call("here") as Vector2).distance_to(c) < 6.0, 24, "the boat trip")


## The two that are one film each: `off` it is going, `end` the last second of it, `paid` where the day it paid is kept.
func _film_game(called: String, tale: Node3D, off: Callable, end: Callable, paid: String, good: Callable, day: int, word: String) -> void:
	var free := func() -> bool: return not bool(tale.get("_busy"))
	_check(String(tale.call("offer", player.global_position)) == word, "%s: '%s'" % [called, tale.call("offer", player.global_position)])
	var b0 := bits()
	# Esc in the dark, before there is a film; and E again and again.
	await _press(&"interact")
	await _wait(0.45)
	var dark := not Cinematic.is_playing()
	await _press(&"ui_cancel")
	_check(not paused, "%s: Esc in the dark (%s) opens nothing" % [called, dark])
	if paused:
		ranch.get("pause_menu").call("close")
	await _press(&"interact")
	# Held in the first second of it.
	_check(await _until(func() -> bool: return Cinematic.is_playing(), 40.0), "%s: it begins" % called)
	await _wait(0.3)
	await _press(&"ui_cancel", 1.6)
	_check(await _until(free, 10.0), "%s: held at the first second, and let go" % called)
	await _wait(0.5)
	_check(good.call() and player.is_physics_processing() and not Cinematic.is_playing() and not paused, "%s: on her own hooves where she got on" % called)
	_check(bits() == b0 and v(paid) == -1, "%s: nothing paid" % called)
	# Again, over a dawn.
	_late(day)
	await _wait(0.6)
	var d := int(tale.get("_day"))
	await _press(&"interact")
	_check(await _until(off, 40.0), "%s: again, the same day" % called)
	await _wait(1.0)
	ranch.call("save_game")
	_check(v(paid) == -1, "%s: a save half way says nothing of pay" % called)
	world.call("set_elapsed", 1200.0 * (day + 1) + 5.0)
	await _wait(1.0)
	_check(int(tale.get("_day")) == d + 1, "%s: the day turns under way" % called)
	end.call()
	# Esc is held as it ends.
	ev.press(&"ui_cancel")
	_check(await _until(free, 12.0), "%s: over" % called)
	await _wait(1.2)
	ev.release(&"ui_cancel")
	await _wait(0.4)
	_check(not paused and good.call() and player.is_physics_processing(), "%s: on good ground, no menu up" % called)
	print("FRESH %s: %d bits" % [called, bits() - b0])
	_check(v(paid) in [-1, d], "%s: paid for the day it began (%d, %d)" % [called, v(paid), d])
	if called == "boat":
		_check(bits() > b0, "boat: paid once")
	ranch.call("unstick")
	await _wait(0.8)
	_check(player.is_on_floor() and player.global_position.y > -30.0, "%s: unstuck, on the ground" % called)
