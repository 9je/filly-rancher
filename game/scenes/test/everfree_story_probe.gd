extends SceneTree
## THE DEEP EVERFREE'S STORY (world/everfree_story.gd), played with real input.
##   -- --out=<abs>   EFS_DONE
## Angel at the mouth; a heap woken at a run, losing it by standing still, being caught; the kits; the hall.
var out := ""
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var deep: Node3D
var tale: Node3D


var ev: Object = load("res://test_input/real_input.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	rig = ranch.get("_rig")
	deep = ranch.call("deep_everfree")
	tale = deep.get("story")
	print("EFS shut open=%s" % tale.call("is_open"))
	var foot: Vector3 = deep.get("MOUTH")
	await _go(Vector3(foot.x, 0, foot.z - 9.0), PI, false)
	await _shot("a_shut")
	tale.set("force_open", true)
	await _wait(3.4)
	await _shot("b_open")
	deep.call("_build")
	deep.set("inside", true)
	(ranch.get("rnl_world") as Node3D).visible = false
	ranch.call("in_the_wood", true)
	tale.set("_s", 6.0)
	await _go(deep.call("at", 0.0, 3.0, 0.3), PI, true)
	await _wait(2.0)
	await _shot("c_angel")
	if not "--hall" in OS.get_cmdline_user_args():
		await _wood_part()
	await _hall_part()
	print("EFS_DONE")
	quit()


func _wood_part() -> void:
	# A heap, at a run.
	var w: Node3D = (tale.get("wolves") as Array)[1]
	w.connect(&"rose", func() -> void: print("EFS ROSE"))
	w.connect(&"caught", func() -> void: print("EFS CAUGHT"))
	var h := w.global_position
	await _go(Vector3(h.x + 5.0, h.y + 0.3, h.z - 5.0), atan2(5.0, -5.0), true)
	for k in 5:
		w.set("wake", 0.05 + 0.23 * k)
		w.call("_pose")
		await _shot("d_wake%d" % k)
	w.call("reset")
	# Softly by it: does it sleep?
	var peak := 0.0
	ev.press(&"sneak")
	ev.press(&"move_forward")
	for i in 90:
		await physics_frame
		peak = maxf(peak, float(w.get("wake")))
	ev.release(&"move_forward")
	ev.release(&"sneak")
	print("EFS soft peak=%.2f sneaking worked=%s" % [peak, InputMap.has_action(&"sneak")])
	w.call("reset")
	await _go(Vector3(h.x + 4.0, h.y + 0.3, h.z - 9.0), PI, true)
	ev.press(&"move_forward")
	var t := 0
	while int(w.get("state")) == 0 and t < 300:
		t += 1
		await physics_frame
	print("EFS run woke after %d ticks, wake=%.2f" % [t, float(w.get("wake"))])
	for i in 50:
		await physics_frame
	ev.release(&"move_forward")
	await _look_at(w)
	await _shot("e_after")
	await _wait(1.0)
	print("EFS still state=%d (2 is looking about)" % int(w.get("state")))
	await _wait(3.5)
	print("EFS then state=%d" % int(w.get("state")))
	# And caught.
	w.set("wake", 1.0)
	w.set("state", 1)
	w.set("_chase", 1.0)
	w.set("_breath", 5.0)
	player.global_position = w.global_position + Vector3(4.5, 0.4, -4.5)
	ev.press(&"move_forward")
	await _look_at(w)
	for k in 8:
		await _wait(0.16)
		await _shot("f_chase%d" % k, 640)
	ev.release(&"move_forward")
	await _wait(2.0)
	print("EFS put back at ", player.global_position - (deep.get("o") as Vector3), " busy=", tale.get("_busy"))
	# The kits on the caps.
	for q: Vector2 in tale.get("KITS"):
		var o: Vector3 = deep.get("o")
		await _go(Vector3(o.x + q.x, o.y + float(deep.get("BOG_WATER")) + 1.2, o.z + q.y - 1.0), PI, true)
		print("EFS kit stand ", player.global_position.y - o.y, " floor=", player.is_on_floor())
	await _shot("g_kits")
	print("EFS with=%d" % (tale.get("_line") as Array).size())


func _hall_part() -> void:
	await _go(deep.call("at", -2.0, 149.0, 0.4), PI, true)
	await _shot("h_hall")
	ev.press(&"move_forward")
	var t := 0
	while not Cinematic.is_playing() and t < 300:
		t += 1
		await physics_frame
	ev.release(&"move_forward")
	print("EFS scene after ", t)
	var n := 0
	while Cinematic.is_playing() and n < 90:
		await _shot("s_%03d" % n, 640)
		n += 1
		await _wait(0.5)
	await _wait(1.0)
	await _shot("t_after")
	print("EFS found=%s frames=%d" % [tale.call("found"), n])


func _look_at(n: Node3D) -> void:
	var d := n.global_position - player.global_position
	rig.call("reset_look", atan2(-d.x, -d.z))
	await process_frame


func _go(p: Vector3, yaw: float, deep_in: bool) -> void:
	if not deep_in:
		p.y = float(ranch.get("rnl_world").call("surface_at", p.x, p.z)) + 0.3
	player.global_position = p
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	rig.call("reset_look", yaw)
	await _wait(0.7)


func _wait(s: float) -> void:
	await create_timer(s).timeout


func _shot(id: String, w := 960) -> void:
	await preload("res://scenes/test/shot_image.gd").drawn()
	var img := preload("res://scenes/test/shot_image.gd").of(root)
	img.resize(w, w * 9 / 16)
	img.save_jpg(out.path_join(id + ".jpg"), 0.9)
