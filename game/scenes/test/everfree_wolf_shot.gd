extends SceneTree
## The timberwolf, still by still, in the deep Everfree's own light.   -- --out=<abs>   EFW_DONE
var out := ""
var ranch: Node
var cam: Camera3D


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
	var player: CharacterBody3D = ranch.get("player")
	var deep: Node3D = ranch.call("deep_everfree")
	var tale: Node3D = deep.get("story")
	tale.set("force_open", true)
	deep.call("_build")
	deep.set("inside", true)
	(ranch.get("rnl_world") as Node3D).visible = false
	ranch.call("in_the_wood", true)
	await create_timer(3.5).timeout
	var w: Node3D = (tale.get("wolves") as Array)[2]
	w.set_physics_process(false)
	var h := w.global_position
	w.set("_shake", 0.0)
	cam = Camera3D.new()
	root.add_child(cam)
	cam.fov = 42.0
	cam.make_current()
	w.rotation.y = 0.0
	player.global_position = h + Vector3(1.0, 0.4, 9.0)
	for v: float in [0.0, 0.3, 0.4, 0.6, 0.8, 1.0]:
		w.set("wake", v)
		w.call("_pose")
		_look(h, Vector3(3.2, 1.7, 4.6))
		await _shot("rise_%02d" % int(v * 10))
	_look(h, Vector3(0.3, 1.4, 5.4))
	await _shot("front")
	_look(h, Vector3(5.6, 1.6, 0.2))
	await _shot("side")
	# Gathering itself, then a bound, four beats of it.
	w.set("state", 1)
	w.set("_low", 1.0)
	w.set("_open", 1.0)
	w.set("_chase", 0.5)
	w.call("_pose")
	_look(h, Vector3(4.2, 1.4, 3.6))
	await _shot("windup")
	w.set("_chase", 2.0)
	w.set("_speed", 4.6)
	for k in 4:
		w.set("_stride", TAU * k / 4.0)
		w.set("_wag", sin(TAU * k / 4.0 - 1.1))
		w.call("_pose")
		_look(h, Vector3(5.6, 1.5, 0.6))
		await _shot("bound_%d" % k)
	_look(h, Vector3(0.9, 1.1, 5.2))
	await _shot("coming")
	await _live(player, w, h)
	if not "--kits" in OS.get_cmdline_user_args():
		await _shot("last")
		print("EFW_DONE")
		await create_timer(1.0).timeout
		quit()
		return
	w.visible = false
	var o: Vector3 = deep.get("o")
	cam.fov = 60.0
	# The kits, from the near shore, and from over the caps.
	player.global_position = deep.call("at", 7.5, 65.0, 0.3)
	await create_timer(1.2).timeout
	cam.look_at_from_position(deep.call("at", 7.0, 63.5, 2.3), o + Vector3(10, -0.2, 76))
	await _shot("kits_shore")
	cam.look_at_from_position(o + Vector3(9.5, 8.5, 64), o + Vector3(10, -0.5, 77))
	await _shot("kits_over")
	await _walk_caps(player, o)
	print("EFW_DONE")
	await create_timer(1.0).timeout
	quit()


## The real thing with the real player: the warning and its line, then up and still, then up and run.
func _live(player: CharacterBody3D, w: Node3D, h: Vector3) -> void:
	var ev: Object = load("res://test_input/real_input.gd")
	var rig := ranch.get("_rig") as Node3D
	(rig.find_children("*", "Camera3D", true, false)[0] as Camera3D).make_current()
	w.connect(&"caught", func() -> void: print("EFW CAUGHT"))
	for run in 2:
		w.call("reset")
		w.set("_rest", 0.0)
		player.global_position = h + Vector3(1.8, 0.5, -5.0)
		player.velocity = Vector3.ZERO
		w.set_physics_process(true)
		rig.call("reset_look", atan2(1.8, -5.0) + 0.35)
		await create_timer(0.8).timeout
		if run == 0:
			w.call("stir", 0.6)
			await create_timer(0.25).timeout
			await _shot("live_warn")
		w.set("wake", 0.999)
		w.call("_rise")
		w.set("wake", 1.0)
		w.emit_signal(&"rose")
		if run == 1:
			await create_timer(0.8).timeout
			rig.call("reset_look", atan2(1.8, -5.0) + PI)
			ev.press(&"move_forward")
		var near := 99.0
		for i in 60 * 5:
			await physics_frame
			near = minf(near, Vector2(player.global_position.x - w.global_position.x, player.global_position.z - w.global_position.z).length())
			if run == 0 and i == 45:
				await _shot("live_up")
		ev.release(&"move_forward")
		print("EFW %s: nearest %.1f, state %d, busy %s" % ["still" if run == 0 else "ran", near, int(w.get("state")), (ranch.call("deep_everfree") as Node3D).get("story").get("_busy")])


## The real player over every cap by real input, no jump: does she stay dry, do the kits come?
func _walk_caps(player: CharacterBody3D, o: Vector3) -> void:
	var ev: Object = load("res://test_input/real_input.gd")
	var rig := ranch.get("_rig") as Node3D
	var tale: Node3D = (ranch.call("deep_everfree") as Node3D).get("story")
	(rig.find_children("*", "Camera3D", true, false)[0] as Camera3D).make_current()
	var way: Array[Vector2] = [Vector2(6.2, 68.6), Vector2(7.4, 70.1), Vector2(8.6, 71.6), Vector2(6.9, 72.6), Vector2(8.6, 71.6), Vector2(10.2, 72.75),
		Vector2(11.8, 73.9), Vector2(13.5, 74.75), Vector2(11.8, 73.9), Vector2(11.1, 75.75), Vector2(10.4, 77.6), Vector2(11.8, 79.0),
		Vector2(10.4, 77.6), Vector2(9.0, 79.1), Vector2(7.6, 80.6), Vector2(6.7, 82.4), Vector2(5.8, 84.2)]
	player.global_position = o + Vector3(5.2, 0.6, 67.2)
	var wet := 0
	var ticks := 0
	ev.press(&"move_forward")
	for q in way:
		for i in 240:
			var d := Vector2(o.x + q.x - player.global_position.x, o.z + q.y - player.global_position.z)
			if d.length() < 0.45:
				break
			rig.call("reset_look", atan2(-d.x, -d.y))
			await physics_frame
			ticks += 1
			if player.global_position.y - o.y < -0.6:
				wet += 1
	ev.release(&"move_forward")
	print("EFW caps: %.1f s, wet ticks %d, kits with her %d" % [ticks / 60.0, wet, (tale.get("_line") as Array).size()])
	await _shot("kits_after")
	# And out of the deepest of it, by a hop.
	player.global_position = o + Vector3(8.6, -0.6, 75.5)
	player.velocity = Vector3.ZERO
	await create_timer(0.6).timeout
	print("EFW wading at %.2f" % (player.global_position.y - o.y))
	var to := Vector2(o.x + 11.1 - player.global_position.x, o.z + 75.75 - player.global_position.z)
	rig.call("reset_look", atan2(-to.x, -to.y))
	ev.press(&"move_forward")
	await create_timer(0.1).timeout
	ev.press(&"jump")
	for i in 60:
		await physics_frame
		if Vector2(o.x + 11.1 - player.global_position.x, o.z + 75.75 - player.global_position.z).length() < 0.6:
			break
	ev.release(&"jump")
	ev.release(&"move_forward")
	await create_timer(0.8).timeout
	print("EFW hopped out to %.2f" % (player.global_position.y - o.y))


func _look(h: Vector3, off: Vector3) -> void:
	cam.look_at_from_position(h + off, h + Vector3(0, 1.25, 0.2))


func _shot(id: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(960, 540)
	img.save_jpg(out.path_join(id + ".jpg"), 0.9)
	print("SHOT ", id)
