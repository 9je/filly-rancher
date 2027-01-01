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
	print("FAR fails=%d" % fails)
	print("AREAS_FAR_DONE")
	quit()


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
