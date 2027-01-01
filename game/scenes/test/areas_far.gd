extends SceneTree
## THE FAR ENDS OF THE WOOD, THE CAVES AND THE BEACH, walked to with the real keys (everfree_stand.gd and the like).
##   -- --what=stand [--gone=rarity,...]      AREAS_FAR_DONE
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var place: Node3D
var tale: Node3D
var ev: Object
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k):
			return a.substr(k.length() + 3)
	return d


func _check(ok: bool, what: String) -> void:
	print("FAR %s %s" % ["ok  " if ok else "BAD ", what])
	fails += 0 if ok else 1


func _wait(secs: float) -> void:
	await create_timer(secs).timeout


func _press(a: StringName) -> void:
	ev.press(a)
	await _wait(0.1)
	ev.release(a)
	await _wait(0.1)


func _go(x: float, z: float, near := 0.8, limit := 16.0) -> bool:
	var to: Vector3 = place.call("at", x, z)
	var t := 0.0
	ev.press(&"move_forward")
	while t < limit:
		var d := to - player.global_position
		if Vector2(d.x, d.z).length() < near:
			break
		rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), 0.22)
		await physics_frame
		t += 1.0 / 60.0
	ev.release(&"move_forward")
	_check(t < limit, "walked to %.0f, %.0f in %.1f s" % [x, z, t])
	return t < limit


func _run() -> void:
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	player = ranch.get("player")
	rig = ranch.get("_rig")
	ev = load("res://test_input/real_input.gd")
	var story: Object = ranch.call("get_story")
	story.call("set_var", ranch.DELIVERED_IDS_VAR, Array(_arg("gone", "").split(",", false)))
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * 14 + 430.0)
	var today := int((ranch.get("_world") as Object).call("cycle_index"))
	match _arg("what", "stand"):
		"stand":
			for f: String in ["wood_met", "wood_found", "wood_kept", "wood_splinter", "wood_counted"]:
				story.call("set_flag", f)
			place = ranch.call("deep_everfree")
			tale = place.get("story")
			tale.call("tick", 1, today)
			place.call("_build")
			place.set("inside", true)
			(place.get("rnl") as Node3D).visible = false
			ranch.call("in_the_wood", true)
			ranch.call("_place_player", place.call("at", -2.0, 146.0, 0.2), PI)
			await _wait(3.0)
			await _stand()
		"eyes":
			for f: String in ["caves_met", "caves_found"]:
				story.call("set_flag", f)
			story.call("set_var", "caves_step", 17)
			story.call("set_var", "caves_day", today - 1)
			place = ranch.call("crystal_caves")
			tale = place.get("story")
			tale.call("tick", 1, today)
			await _inside(0.0, 23.0)
			await _eyes()
		"steven":
			for f: String in ["beach_open", "beach_met", "beach_done", "beach_laid", "beach_hers"]:
				story.call("set_flag", f)
			story.call("set_var", "beach_step", 7)
			story.call("set_var", "beach_day", today)
			story.call("set_var", "valley_steven", int(_arg("tail", "2")))
			place = ranch.call("tide_beach")
			tale = place.get("story")
			tale.call("tick", 1, today)
			place.call("show_for_probe")
			await _steven()
	print("FAR fails=%d" % fails)
	print("AREAS_FAR_DONE")
	quit()


func _inside(x: float, z: float) -> void:
	place.call("_build")
	(place.get("rnl") as Node3D).visible = false
	place.call("step_in", true)
	ranch.call("_place_player", place.call("at", x, z, 0.2), PI)
	await _wait(3.0)
	_check(bool(place.get("inside")), "she is in")


## The hole, the flowers, and who is in it (world/caves_eyes.gd).
func _eyes() -> void:
	var it: Node3D = tale.get("eyes")
	var open := func() -> float: return (it.get("_open") as PackedFloat32Array)[2]
	_check(float(open.call()) == 0.0, "shut")
	await _go(0.5, 39.0)
	await _go(-4.4, 44.0)
	await _wait(1.5)
	_check(float(open.call()) > 0.9, "three pairs, open")
	for k in 3:
		_check(String(tale.call("offer", player.global_position)) == "throw the bouquet", "E says '%s'" % tale.call("offer", player.global_position))
		await _press(&"interact")
		_check(bool(it.get("busy")), "thrown")
		var t := 0.0
		while bool(it.get("busy")) and t < 12.0:
			await process_frame
			t += root.get_process_delta_time()
		_check(t < 11.0, "and back after %.1f s" % t)
		var f: Node3D = it.get("flowers")
		_check(f.visible and f.position.distance_to((it.get("_home") as Transform3D).origin) < 0.01, "on its stone")
	# Against it, along it, and away.
	for p: Vector2 in [Vector2(-7.2, 42.3), Vector2(-9.0, 45.5), Vector2(-3.0, 46.0)]:
		await _go(p.x, p.y, 1.6)
	await _go(0.5, 39.0)
	await _go(0.5, 33.0)
	await _go(0.0, 23.0)
	await _wait(1.0)
	_check(float(open.call()) == 0.0, "shut behind her")


## Steven Magnet on vacation (world/beach_steven.gd).
func _steven() -> void:
	var it: Node3D = tale.get("steven")
	var tide: Node3D = place.get("tide")
	_check(it.get("all") != null, "he is laid out")
	for sea: float in [1.0, 0.0]:
		tide.set("hold", sea)
		ranch.call("_place_player", place.call("at", -24.0, 40.0, 0.3), PI)
		it.call("new_visit")
		await _wait(6.0 if sea > 0.5 else 22.0)
		var at: Vector3 = place.call("local", (it.get("all") as Node3D).global_position)
		print("FAR sea %.0f: he is at %.1f, %.1f, %.1f; the sea %.2f" % [sea, at.x, at.y, at.z, tide.get("level")])
		_check((it.get("all") as Node3D).visible and float(it.get("_down")) < 0.05, "he is up")
		await _go(at.x + 2.0, at.z - 7.0, 0.8, 30.0)
		for word: String in ["say hello", "eat the cucumber", "eat the other one"]:
			_check(String(tale.call("offer", player.global_position)) == word, "E says '%s'" % tale.call("offer", player.global_position))
			await _press(&"interact")
			var t := 0.0
			while (t < 0.5 or bool(it.get("busy"))) and t < 14.0:
				await process_frame
				t += root.get_process_delta_time()
			_check(t < 13.0, "done in %.1f s" % t)
		_check(int(it.get("eaten")) == 3, "both eyes")
		if _arg("tail", "2") != "2":
			await _wait(2.5)
			_check(not (it.get("all") as Node3D).visible, "gone under")
	# The sea goes out and comes in by itself: he goes with it.
	# (From the dry sand: let go of, it jumps to high water, and she was carried off in a spin.)
	ranch.call("_place_player", place.call("at", -22.0, 30.0, 0.3), PI)
	tide.set("hold", NAN)
	tide.call("let_run")
	var far := 0.0
	var t2 := 0.0
	while t2 < 45.0:
		await process_frame
		t2 += root.get_process_delta_time()
		far = maxf(far, (place.call("local", (it.get("all") as Node3D).global_position) as Vector3).z)
	_check(far > 120.0, "as far out as %.0f" % far)


func _stand() -> void:
	var it: Node3D = tale.get("stand")
	_check(it.get("stand") != null, "it stands there")
	# Up the aisle, round the end of the wall.
	await _go(1.8, 160.0)
	await _go(5.4, 168.0)
	await _go(4.6, 175.0)
	await _go(-2.0, 176.6)
	_check(String(tale.call("offer", player.global_position)) == "make a spark", "E says '%s'" % tale.call("offer", player.global_position))
	await _press(&"interact")
	_check(bool(it.get("busy")), "it has begun")
	_check(String(tale.call("offer", player.global_position)) == "", "and is not asked again")
	var most: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var t := 0.0
	while bool(it.get("busy")) and t < 30.0:
		for i in 6:
			most[i] = maxf(most[i], (it.get("lit") as PackedFloat32Array)[i])
		await process_frame
		t += root.get_process_delta_time()
	var gone := _arg("gone", "").split(",", false)
	for i in 5:
		var dark := String((it.get("WHO") as Array)[i]) in gone
		_check((float(most[i]) > 0.95) != dark, "%s %.2f" % [(it.get("WHO") as Array)[i], most[i]])
	_check((float(most[5]) > 0.95) == gone.is_empty(), "the star %.2f" % most[5])
	_check(t < 29.0 and not bool(it.get("busy")), "over after %.1f s" % t)
	# All the way round it, and out again.
	for p: Vector2 in [Vector2(2.6, 180.5), Vector2(-2.0, 185.0), Vector2(-6.6, 180.5), Vector2(-2.0, 176.0), Vector2(4.6, 175.0), Vector2(5.4, 168.0), Vector2(1.0, 160.0)]:
		await _go(p.x, p.y)
	# Begun, and walked away from; and the place left in the middle of it.
	await _go(5.4, 168.0)
	await _go(4.6, 175.0)
	await _go(-2.0, 176.6)
	await _press(&"interact")
	await _wait(1.0)
	place.set("inside", false)
	await _wait(0.5)
	_check(not bool(it.get("busy")), "left in the middle: let go")
	place.set("inside", true)
	await _wait(1.5)
	_check((it.get("lit") as PackedFloat32Array)[0] < 0.05, "and dark again")
