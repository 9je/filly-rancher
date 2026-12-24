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
	if "--wood" in OS.get_cmdline_user_args():
		var at := Vector3(86, 0, 99)
		at.y = float(ranch.get("rnl_world").call("surface_at", at.x, at.z)) + 0.3
		player.global_position = at
		await create_timer(1.0).timeout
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
	var scenes := 0
	# Between the leaves (LEAVES has a way through).
	var gaps: Array[Vector2] = [Vector2(-8.4, 32.6), Vector2(-8.6, 34.6), Vector2(-3.4, 37.0), Vector2(-3.0, 38.4), Vector2(-7.4, 41.2), Vector2(-2.6, 44.6), Vector2(-6.4, 48.6), Vector2(-5.6, 53.0), Vector2(-2.0, 57.0)]
	ev.press(&"move_forward")
	while Time.get_ticks_msec() - t0 < 160000 and not bool(tale.call("found")):
		await physics_frame
		if Cinematic.is_playing():
			ev.release(&"move_forward")
			scenes += 1
			var k := 0
			print("EFF scene %d at %.0f s" % [scenes, (Time.get_ticks_msec() - t0) / 1000.0])
			while Cinematic.is_playing():
				await create_timer(0.3).timeout
				if scenes < 3:
					await _shot(out.path_join("c%d_%03d.jpg" % [scenes, k]))
				k += 1
				if scenes == 3:
					Cinematic.shared(self).skip()
			ev.press(&"move_forward")
			continue
		var t := (Time.get_ticks_msec() - t0) / 1000.0
		var a: Node3D = tale.get("angel")
		var p := player.global_position
		var d := a.global_position - p
		var o: Vector3 = deep.get("o")
		var q := Vector2(p.x - o.x, p.z - o.z)
		if bool(deep.get("inside")):
			while not gaps.is_empty() and (q.distance_to(gaps[0]) < 0.6 or q.y > gaps[0].y + 1.5):
				gaps.pop_front()
			if not gaps.is_empty() and q.y > gaps[0].y - 4.0:
				d = Vector3(gaps[0].x - q.x, 0, gaps[0].y - q.y)
			if q.y > 61.0 and (tale.get("_line") as Array).size() < 3:
				for kit: Vector2 in tale.get("KITS"):
					player.global_position = o + Vector3(kit.x, 0.4, kit.y)
					await create_timer(0.8).timeout
					await _shot(out.path_join("k_%03d.jpg" % (tale.get("_line") as Array).size()))
				player.global_position = o + Vector3(6.4, 1.0, 90.5)
				continue
		if q.y > 88.0 and q.y < 134.0:
			d = Vector3(-2.0 - q.x, 0, 3.0 if q.y > 104.0 else 107.0 - q.y)
		var hall := bool(deep.get("inside")) and p.z - (deep.get("o") as Vector3).z > 130.0
		if hall:
			d = (deep.call("at", -2.0, 160.0) as Vector3) - p
		rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), 0.22)
		var near := false
		for w: Node3D in tale.get("wolves"):
			near = near or not tale.get("_run") == 1 and w.global_position.distance_to(p) < 12.0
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
			zmark += 1.0
			if zmark > 12.0:
				break
			print("EFF stuck at %s angel %s s=%.1f far=%.1f" % [p - (deep.get("o") as Vector3) if was_in else p, a.global_position, float(tale.get("_s")), d.length()])
			ev.press(&"jump")
			await create_timer(0.2).timeout
			ev.release(&"jump")
		if t > next:
			next += 4.0
			await _shot(out.path_join("f_%03d.jpg" % shot))
			shot += 1
	print("EFF found=%s at %.0f s, wolf ticks up=%d, shots=%d end=%s" % [tale.call("found"), (Time.get_ticks_msec() - t0) / 1000.0, caught, shot, player.global_position - (deep.get("o") as Vector3)])
	print("EFF_DONE")
	quit()


func _shot(path: String) -> void:
	await preload("res://scenes/test/shot_image.gd").drawn()
	var img := preload("res://scenes/test/shot_image.gd").of(root)
	img.resize(480, 270)
	img.save_jpg(path, 0.9)
