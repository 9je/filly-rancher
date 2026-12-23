extends SceneTree
## THE RAINBOW FACTORY (world/rainbow_factory.gd), in the real game.
##   -- --out=<abs> [--views] [--walk] [--fps=12] [--spots=a,b]   FPP_DONE
## Stills from a pony's height in each room; with --walk a film from the sunny door to the Mayor's
## window, walked with the real forward key, one picture each 1/fps of game time.
const SPOTS := {"hall": [Vector3(2.5, 2.9, 4.0), 180.0], "hall_back": [Vector3(3.1, 2.9, 11.6), 8.0], "coats": [Vector3(1.1, 2.9, 12.4), 186.0],
	"hook": [Vector3(5.2, 2.9, 19.4), 222.0], "press": [Vector3(3.0, 2.9, 26.2), 176.0], "press_right": [Vector3(3.6, 2.9, 25.2), 148.0], "steps": [Vector3(9.4, 2.9, 26.6), 176.0],
	"press_near": [Vector3(8.9, 0.1, 41.0), 100.0], "gutter": [Vector3(8.6, 0.1, 33.6), 170.0], "window": [Vector3(8.6, 0.1, 53.0), 164.0], "look_back": [Vector3(8.0, 0.1, 62.6), 40.0],
	"jars_in": [Vector3(9, 0.1, 68.9), 180.0], "jars": [Vector3(8.0, 0.1, 74.0), 190.0], "jars_near": [Vector3(11.0, 0.1, 71.0), 236.0], "jars_back": [Vector3(10, 0.1, 82.0), 14.0],
	"stairs": [Vector3(5.2, 0.1, 86.0), 262.0], "passage": [Vector3(5.3, 8.3, 83.4), 0.0], "office": [Vector3(4.6, 8.3, 74.6), 40.0], "office_win": [Vector3(-0.6, 8.3, 70.4), -6.0],
	"down": [Vector3(-1.0, 8.3, 67.2), -4.0]}
## Pictures of the place alone, she is not in them: from, to, how wide.
const VIEWS := {"v_hall": [Vector3(2.0, 4.3, 0.6), Vector3(2.7, 4.2, 6.0), 72.0], "v_front": [Vector3(5.0, 4.3, 13.0), Vector3(1.8, 4.2, 6.0), 65.0],
	"v_coats": [Vector3(1.2, 4.5, 10.4), Vector3(4.2, 4.2, 22.0), 70.0], "v_hook": [Vector3(4.9, 4.7, 19.4), Vector3(7.0, 4.4, 21.6), 50.0],
	"v_backdoor": [Vector3(0.5, 4.3, 32.5), Vector3(2.5, 4.2, 22.5), 60.0],
	"v_press": [Vector3(3.4, 5.6, 24.2), Vector3(0.6, 5.6, 46.0), 78.0], "v_press_low": [Vector3(8.6, 1.7, 32.0), Vector3(2.0, 4.6, 46.0), 78.0],
	"v_face": [Vector3(4.6, 2.0, 38.6), Vector3(0.0, 3.6, 35.0), 70.0], "v_slide": [Vector3(4.0, 5.2, 25.6), Vector3(-9.0, 5.6, 31.0), 75.0], "v_window": [Vector3(6.4, 5.0, 48.0), Vector3(-10.0, 7.2, 44.0), 60.0],
	"v_end": [Vector3(8.8, 2.0, 50.0), Vector3(2.0, 7.6, 66.0), 80.0], "v_jars": [Vector3(9.0, 1.9, 69.2), Vector3(9.0, 2.7, 84.0), 80.0], "v_jars_up": [Vector3(6.4, 1.5, 81.6), Vector3(10.6, 4.4, 70.0), 82.0],
	"v_empty": [Vector3(9.5, 1.75, 77.6), Vector3(8.95, 1.45, 80.4), 55.0], "v_stairs": [Vector3(5.0, 9.9, 88.2), Vector3(11.0, 5.0, 85.6), 80.0],
	"v_office": [Vector3(5.2, 10.4, 75.2), Vector3(-2.6, 9.3, 68.4), 76.0], "v_office2": [Vector3(-5.8, 10.2, 74.8), Vector3(5.6, 9.6, 69.4), 76.0], "v_down": [Vector3(-1.8, 10.6, 68.0), Vector3(1.0, 6.4, 50.0), 72.0]}
## The way through, for the film.
const WAY: Array[Vector3] = [Vector3(2.5, 0, 8), Vector3(1.2, 0, 11), Vector3(1.2, 0, 20.4), Vector3(2.5, 0, 22), Vector3(2.4, 0, 27.4), Vector3(8.6, 0, 25.6), Vector3(9.4, 0, 28), Vector3(9.3, 0, 33.4), Vector3(8.8, 0, 43.8), Vector3(8.7, 0, 64), Vector3(9, 0, 66),
	Vector3(9, 0, 72), Vector3(7.4, 0, 79), Vector3(5.6, 0, 82.4), Vector3(5.2, 0, 85.4), Vector3(6.6, 0, 85.4), Vector3(12.9, 4.1, 85.4), Vector3(12.9, 4.1, 87.8), Vector3(5.3, 8.2, 87.8),
	Vector3(5.3, 8.2, 83), Vector3(5.3, 8.2, 75.2), Vector3(0.0, 8.2, 71.4), Vector3(-0.6, 8.2, 67.6)]


## Where she stands still a moment: way point, which way she looks, how long.
const STOPS := {4: [172.0, 9.0], 8: [112.0, 6.0], 11: [186.0, 4.0]}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var only: Array = SPOTS.keys()
	var walk := false
	var views := false
	var fps := 12.0
	var weigh := OS.get_cmdline_user_args().has("--weigh")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--spots="):
			only = Array(a.substr(8).split(",", false))
		elif a.begins_with("--fps="):
			fps = float(a.substr(6))
		walk = walk or a == "--walk"
		views = views or a == "--views"
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var player := ranch.get("player") as CharacterBody3D
	var rig := ranch.get("_rig") as Node3D
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	var works: Node3D = ranch.call("rainbow_factory")
	if works == null:
		print("FPP_MISSING the factory")
		quit()
		return
	var t0 := Time.get_ticks_msec()
	works.call("enter")
	print("FPP built in %d ms %s" % [Time.get_ticks_msec() - t0, works.get("cost")])
	if hud != null:
		hud.visible = false
	for id: String in only.filter(func(k: String) -> bool: return SPOTS.has(k)):
		var s: Array = SPOTS[id]
		works.call("enter", s[0], deg_to_rad(float(s[1])))
		for i in 50:
			await process_frame
		print("FPP %s at %s fps=%d draws=%d prims=%d" % [id, player.global_position - Vector3(works.get("ORIGIN")), Engine.get_frames_per_second(),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		await _shot(out.path_join(id + ".jpg"))
	if views:
		var cam := Camera3D.new()
		root.add_child(cam)
		var old := root.get_camera_3d()
		for id: String in VIEWS:
			var v: Array = VIEWS[id]
			if only.any(func(k: String) -> bool: return VIEWS.has(k)) and not id in only:
				continue
			works.call("enter", v[0] + Vector3(0, -1.4 if v[0].y < 8.0 else -2.0, 0), PI)
			player.visible = false
			cam.fov = v[2]
			cam.look_at_from_position(works.call("at", v[0].x, v[0].y, v[0].z), works.call("at", v[1].x, v[1].y, v[1].z))
			cam.make_current()
			for i in 60:
				await process_frame
			print("FPP %s draws=%d prims=%d" % [id, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
			if weigh:
				await _weigh(works)
			await _shot(out.path_join(id + ".jpg"), 1600)
		old.make_current()
		cam.queue_free()
		player.visible = true
	if walk:
		await _walk(out, works, player, rig, fps)
	works.call("leave")
	for i in 20:
		await process_frame
	print("FPP back at ", player.global_position)
	print("FPP_DONE")
	quit()


## What each thing in the picture costs: hide it, and count again.
func _weigh(works: Node3D) -> void:
	var all := func() -> int: return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var rows := []
	for g: GeometryInstance3D in works.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree():
			continue
		var was: int = all.call()
		g.visible = false
		for i in 3:
			await process_frame
		var less: int = was - int(all.call())
		g.visible = true
		for i in 3:
			await process_frame
		if less > 9000:
			rows.append([less, String(works.get_path_to(g))])
	rows.sort()
	rows.reverse()
	for r: Array in rows:
		print("FPP   %7d %s" % r)


func _walk(out: String, works: Node3D, player: CharacterBody3D, rig: Node3D, fps: float) -> void:
	works.call("enter")
	var o: Vector3 = works.get("ORIGIN")
	for i in 40:
		await process_frame
	print("FPP film from frame ", Engine.get_process_frames())
	Input.action_press(&"move_forward", 0.6)
	# The film's clock is the game's own, slowed so that every picture can be written.
	Engine.max_fps = 0
	var leg := 0
	var shot := 0
	var clock := 0.0
	var stuck := 0.0
	var looking := 0.0
	var face := 0.0
	var worst := 0
	var last := player.global_position
	for i in 20000:
		await physics_frame
		var dt := 1.0 / Engine.physics_ticks_per_second
		clock += dt
		var p := player.global_position - o
		while leg < WAY.size() and Vector2(WAY[leg].x - p.x, WAY[leg].z - p.z).length() < 0.8:
			if STOPS.has(leg) and looking <= 0.0:
				looking = STOPS[leg][1]
				face = deg_to_rad(STOPS[leg][0])
				Input.action_release(&"move_forward")
			leg += 1
		if looking > 0.0:
			looking -= dt
			stuck = 0.0
			rig.global_rotation.y = lerp_angle(rig.global_rotation.y, face, 0.05)
			if looking <= 0.0:
				Input.action_press(&"move_forward", 0.6)
		if leg >= WAY.size():
			break
		var way := Vector2(WAY[leg].x - p.x, WAY[leg].z - p.z)
		if looking <= 0.0:
			rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-way.x, -way.y), 0.12)
		stuck = stuck + dt if looking <= 0.0 and player.global_position.distance_to(last) < 0.2 * dt else 0.0
		last = player.global_position
		if stuck > 3.0:
			print("FPP STUCK at ", p, " leg ", leg)
			break
		if fps > 0.0 and clock >= 1.0 / fps:
			clock = 0.0
			worst = maxi(worst, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			await _shot(out.path_join("walk_%04d.jpg" % shot), 960)
			shot += 1
	Input.action_release(&"move_forward")
	# At her window: let it run.
	if fps <= 0.0:
		for i in 5 * Engine.physics_ticks_per_second:
			await physics_frame
			rig.global_rotation.y = lerp_angle(rig.global_rotation.y, 0.0, 0.05)
		print("FPP film to frame ", Engine.get_process_frames())
	for i in int(5.0 * fps):
		for k in int(Engine.physics_ticks_per_second / fps):
			await physics_frame
		rig.global_rotation.y = lerp_angle(rig.global_rotation.y, 0.0, 0.1)
		await _shot(out.path_join("walk_%04d.jpg" % shot), 960)
		shot += 1
	print("FPP WALK end ", player.global_position - o, " shots ", shot, " worst draws ", worst)


func _shot(path: String, w := 1280) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(w, w * 9 / 16)
	img.save_jpg(path, 0.9)
