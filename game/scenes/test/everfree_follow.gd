extends SceneTree
## FROM HOME TO THE HALL behind Angel, by the controls (world/everfree_story.gd). Soft past the heaps.
##   -- --out=<abs>   EFF_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	var player := ranch.get("player") as CharacterBody3D
	var rig := ranch.get("_rig") as Node3D
	var story: Object = (ranch.get("_game_state") as Object).get("story")
	story.call("set_flag", "stray_down")
	story.call("set_var", "stray_day", -1)
	var deep: Node3D = ranch.call("deep_everfree")
	var tale: Node3D = deep.get("story")
	var ev: Object = load("res://test_input/real_input.gd")
	var t0 := Time.get_ticks_msec()
	while tale.get("angel") == null and Time.get_ticks_msec() - t0 < 25000:
		await create_timer(0.3).timeout
		if tale.get("angel") == null:
			tale.call("tick", 1, 0)
	print("EFF angel=%s road=%.0f m from %s" % [tale.get("angel") != null, float(tale.get("_road_len")), player.global_position])
	if tale.get("angel") == null:
		quit()
		return
	t0 = Time.get_ticks_msec()
	var shot := 0
	var next := 0.0
	var soft := false
	var was_in := false
	var still := 0.0
	var last := player.global_position
	var caught := 0
	var zmark := 0.0
	ev.press(&"move_forward")
	while Time.get_ticks_msec() - t0 < 200000 and not Cinematic.is_playing():
		await physics_frame
		var t := (Time.get_ticks_msec() - t0) / 1000.0
		var a: Node3D = tale.get("angel")
		var p := player.global_position
		var d := a.global_position - p
		var hall := bool(deep.get("inside")) and p.z - (deep.get("o") as Vector3).z > 130.0
		if hall:
			d = (deep.call("at", -2.0, 160.0) as Vector3) - p
		rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), 0.1)
		var near := false
		for w: Node3D in tale.get("wolves"):
			near = near or w.global_position.distance_to(p) < 12.0
			if int(w.get("state")) == 1:
				caught += 1
		if near != soft:
			soft = near
			if soft: ev.press(&"sneak")
			else: ev.release(&"sneak")
		if bool(deep.get("inside")) and not was_in:
			was_in = true
			print("EFF in the wood at %.0f s" % t)
		still = still + 1.0 / 60.0 if p.distance_to(last) < 0.01 else 0.0
		last = p
		if still > 1.2:
			still = 0.0
			print("EFF stuck at %s angel %s s=%.1f far=%.1f" % [p - (deep.get("o") as Vector3) if was_in else p, a.global_position, float(tale.get("_s")), d.length()])
			ev.press(&"jump")
			await create_timer(0.2).timeout
			ev.release(&"jump")
		if t > next:
			next += 4.0
			await _shot(out.path_join("f_%03d.jpg" % shot))
			shot += 1
	print("EFF scene=%s at %.0f s, wolf ticks up=%d, shots=%d end=%s" % [Cinematic.is_playing(), (Time.get_ticks_msec() - t0) / 1000.0, caught, shot, player.global_position - (deep.get("o") as Vector3)])
	print("EFF_DONE")
	quit()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(480, 270)
	img.save_jpg(path, 0.9)
