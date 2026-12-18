extends "res://scenes/test/playtest_shots.gd"
## MAP AUDIT (docs/MAP_AUDIT.md, friends build 2026-12-19): the whole RnL valley at noon and
## dusk, from the game's own third-person camera (the player stands at `stand` and looks toward
## `look`) and a few from above with a free lens. Run on the GPU:
##   bash scratchpad/gpu_run.sh <name> "<out>/zz_done.png" -s res://scenes/test/map_audit.gd -- --out=<abs dir> [--only=a,b] [--phases=day,dusk]
## Writes <label>_<phase>.png; prints MAP_AUDIT_OK <n>.

## [label, stand (x, z), look-at (x, z), extra pitch down (deg), zoom (m)]
const EYE := [
	["square_s", Vector2(-4, 6), Vector2(-4, -12), 0.0, 0.0],
	["square_e", Vector2(12, -8), Vector2(-6, -8), 0.0, 0.0],
	["square_floor", Vector2(0, -2), Vector2(-8, -10), 15.0, 0.0],
	["townhall", Vector2(4, 4), Vector2(8, -14), 0.0, 1.0],
	["town_north", Vector2(0, -30), Vector2(2, -56), 0.0, 0.0],
	["town_west", Vector2(-28, -20), Vector2(-6, -20), 0.0, 0.0],
	["library", Vector2(12, -36), Vector2(15, -50), 0.0, 0.0],
	["castle", Vector2(72, -36), Vector2(87, -54), 0.0, 2.0],
	["lake", Vector2(52, -16), Vector2(64, -30), 0.0, 0.0],
	["home_spawn", Vector2(-86, 0), Vector2(-86, -30), 0.0, 1.0],
	["home_pens", Vector2(-70, -20), Vector2(-100, -20), 0.0, 1.0],
	["home_to_town", Vector2(-58, -4), Vector2(-10, -6), 0.0, 0.0],
	["path_mid", Vector2(-38, -6), Vector2(-60, -6), 0.0, 0.0],
	["orchard", Vector2(-52, 28), Vector2(-52, 52), 0.0, 0.0],
	["sa_barn", Vector2(-58, 36), Vector2(-72, 44), 0.0, 1.0],
	["south_orchard", Vector2(-48, 76), Vector2(-48, 104), 0.0, 0.0],
	["west_hollow", Vector2(-92, 36), Vector2(-108, 60), 0.0, 0.0],
	["nightmeadow", Vector2(-80, -56), Vector2(-96, -86), 0.0, 0.0],
	["north_meadow", Vector2(-30, -78), Vector2(-30, -112), 0.0, 0.0],
	["east_field", Vector2(84, -68), Vector2(84, -104), 0.0, 0.0],
	["everfree", Vector2(64, 42), Vector2(80, 62), 0.0, 0.0],
	["cottage", Vector2(72, 26), Vector2(81, 35), 0.0, 0.0],
	["strip_gate", Vector2(28, 44), Vector2(28, 76), 0.0, 1.0],
	["strip_in", Vector2(28, 92), Vector2(28, 60), 0.0, 1.0],
	["river_bridge", Vector2(4, 20), Vector2(24, 30), 0.0, 0.0],
	["edge_west", Vector2(-120, 0), Vector2(-150, 0), 0.0, 0.0],
	["edge_north", Vector2(0, -124), Vector2(0, -160), 0.0, 0.0],
	["edge_south", Vector2(-20, 112), Vector2(-20, 150), 0.0, 0.0],
	["edge_east", Vector2(130, -10), Vector2(170, -10), 0.0, 0.0],
	["edge_sw", Vector2(-118, 110), Vector2(-150, 140), 0.0, 0.0],
	["nightmeadow2", Vector2(-66, -46), Vector2(-90, -80), 0.0, 0.0],
	["meadow_ne", Vector2(20, -100), Vector2(60, -124), 0.0, 0.0],
	["edge_east2", Vector2(108, -40), Vector2(140, -40), 0.0, 0.0],
	["edge_south2", Vector2(60, 100), Vector2(60, 130), 0.0, 0.0],
	["hollow2", Vector2(-108, 20), Vector2(-128, 44), 0.0, 0.0],
	["strip_ring", Vector2(28, 40), Vector2(0, 80), 0.0, 1.0],
	# Round 2 (docs/MAP_AUDIT.md M11 to M16).
	["north_meadow2", Vector2(-18, -84), Vector2(-34, -106), 0.0, 0.0],
	["north_meadow3", Vector2(-44, -112), Vector2(-24, -92), 0.0, 0.0],
	["meadow_valley", Vector2(-60, -70), Vector2(10, -10), 0.0, 1.0],
	["southbank", Vector2(40, 98), Vector2(60, 70), 0.0, 0.0],
	["southbank2", Vector2(90, 100), Vector2(60, 120), 0.0, 0.0],
]
## [label, camera (x, y above ground at look, z), look-at (x, z), fov]
const AIR := [
	["air_town", Vector3(-30, 45, 40), Vector2(0, -15), 55.0],
	["air_home", Vector3(-40, 40, 30), Vector2(-86, -6), 55.0],
	["air_strip", Vector3(60, 40, 120), Vector2(28, 76), 55.0],
	["air_lake", Vector3(20, 45, 10), Vector2(70, -40), 55.0],
	["air_west", Vector3(-20, 50, 120), Vector2(-80, 40), 55.0],
	["air_north", Vector3(10, 55, -20), Vector2(-40, -90), 55.0],
]

const RI := preload("res://test_input/real_input.gd")

var only: Array = []
var phases := ["day", "dusk"]
## --grass=r,g,b,var,marks;... : shoot every view once per grass setting (suffix _g<i>).
var grass_sets: Array = []
## --perf: at each eye view, also time 120 frames (vsync off) and print MAP_PERF lines.
var perf := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7).split(",")
		if a.begins_with("--phases="):
			phases = Array(a.substr(9).split(","))
		if a == "--perf":
			perf = true
		if a.begins_with("--grass="):
			for g: String in a.substr(8).split(";"):
				grass_sets.append(Array(g.split_floats(",")))
	super()


func _run() -> void:
	root.get_window().size = Vector2i(1600, 900)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	for i in 600:
		await process_frame
		ranch = current_scene
		if ranch != null and ranch.get("people") != null and i > 30:
			break
	await _frames(40)
	var cs: Node = ranch.get("creation_screen")
	if cs != null and bool(cs.call("is_open")):
		cs.call("confirm")
	await _frames(10)
	var lp: Node = ranch.get("letter_panel")
	if lp != null and bool(lp.call("is_open")):
		lp.call("close")
	paused = false
	for i in 900:
		if bool(ranch.get("boot_done")):
			break
		await process_frame
	for i in 40:
		var cin := Cinematic.shared(self)
		if cin != null and cin.playing:
			cin.skip()
		await _frames(5)
	await _frames(60)
	var people: Node = ranch.get("people")
	for i in 60:
		if people == null or not bool(people.call("is_talking")):
			break
		RI.press(&"interact")
		await _frames(3)
		RI.release(&"interact")
		await _frames(20)
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	var player: CharacterBody3D = ranch.get("player")
	var rig := player.get_node_or_null(^"CameraPivot/CameraRig") as Node3D
	var game_cam := root.get_viewport().get_camera_3d()
	var free := Camera3D.new()
	free.far = 3000.0
	ranch.add_child(free)
	if only.is_empty() or only.has("first"):
		# Round 3: the very first gameplay view of a new game, as the boot leaves it (no pose).
		if hud != null:
			hud.visible = false
		await _frames(30)
		await _save(out.path_join("first_view.png"))
		print("MAP_EYE first at %s yaw %.2f" % [player.global_position, rig.global_rotation.y if rig != null else 0.0])
		if hud != null:
			hud.visible = true
	var sets: Array = grass_sets if not grass_sets.is_empty() else [[]]
	for gi in sets.size():
		var gs: Array = sets[gi]
		var suffix := "" if gs.is_empty() else "_g%d" % gi
		if not gs.is_empty():
			var rw: Object = ranch.get("rnl_world")
			for m: ShaderMaterial in rw.get("grass_mats"):
				m.set_shader_parameter(&"ground_tint", Color(gs[0], gs[1], gs[2]))
				m.set_shader_parameter(&"ground_var", gs[3])
				m.set_shader_parameter(&"ground_marks", gs[4])
		await _shoot_all(hud, player, rig, game_cam, free, suffix)
	if game_cam != null:
		game_cam.make_current()
	await _frames(5)
	await _save(out.path_join("zz_done.png"))
	print("MAP_AUDIT_OK %d" % shots)
	quit(0)


func _shoot_all(hud: CanvasLayer, player: CharacterBody3D, rig: Node3D, game_cam: Camera3D,
		free: Camera3D, suffix: String) -> void:
	for ph: String in phases:
		var phase: int = {"day": WorldStateScript.Phase.DAY, "dusk": WorldStateScript.Phase.DUSK, "night": WorldStateScript.Phase.NIGHT}.get(ph, WorldStateScript.Phase.DAY)
		var w: Object = ranch.get("_world")
		if w != null:
			w.call("pin", phase, WorldStateScript.Weather.CLEAR)
			var sky: Node = ranch.get("sky_rig")
			if sky != null and sky.has_method("apply_immediately"):
				sky.call("apply_immediately", w)
		var lamps: Node = ranch.get_node_or_null(^"NightLights")
		if lamps != null:
			lamps.call("set_level", {"day": 0.0, "dusk": 0.6, "night": 1.0}.get(ph, 0.0))
		for s: Array in EYE:
			if not only.is_empty() and not only.has(s[0]):
				continue
			if hud != null:
				hud.visible = false
			var st: Vector2 = s[1]
			var lk: Vector2 = s[2]
			player.global_position = Vector3(st.x, _h(st.x, st.y) + 0.3, st.y)
			player.velocity = Vector3.ZERO
			var heading := atan2(-(lk.x - st.x), -(lk.y - st.y))
			if game_cam != null:
				game_cam.make_current()
			if rig != null:
				rig.call("reset_look", heading)
				if float(s[4]) != 0.0:
					rig.call("add_zoom_delta", float(s[4]))
				if float(s[3]) != 0.0:
					rig.call("add_look_delta", 0.0, deg_to_rad(-float(s[3])))
			player.get("visuals").global_rotation.y = heading + PI
			await _frames(40)
			var shade_node: Node = ranch.get_node_or_null(^"CharacterShade")
			if shade_node != null:
				shade_node.call("settle")
			await _frames(2)
			if perf:
				await _measure("%s_%s" % [s[0], ph])
			await _save(out.path_join("%s_%s%s.png" % [s[0], ph, suffix]))
			print("MAP_EYE %s %s at %s" % [s[0], ph, player.global_position])
			if rig != null and float(s[4]) != 0.0:
				rig.call("add_zoom_delta", -float(s[4]))
		for s: Array in AIR:
			if not only.is_empty() and not only.has(s[0]):
				continue
			var c: Vector3 = s[1]
			var lk: Vector2 = s[2]
			var gy := _h(lk.x, lk.y)
			free.fov = float(s[3])
			free.global_position = Vector3(c.x, gy + c.y, c.z)
			free.look_at(Vector3(lk.x, gy, lk.y))
			free.make_current()
			await _frames(30)
			await _save(out.path_join("%s_%s%s.png" % [s[0], ph, suffix]))
		if only.is_empty() or only.has("top"):
			# The whole valley straight down, orthographic, at noon only.
			if ph == "day":
				free.projection = Camera3D.PROJECTION_ORTHOGONAL
				free.size = 280.0
				free.global_position = Vector3(5, 200, -6)
				free.look_at(Vector3(5, 0, -6), Vector3(0, 0, -1))
				free.make_current()
				await _frames(30)
				await _save(out.path_join("top_day%s.png" % suffix))
				free.projection = Camera3D.PROJECTION_PERSPECTIVE


func _measure(label: String) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	await _frames(20)
	var t0 := Time.get_ticks_usec()
	var gpu := 0.0
	var n := 120
	for i in n:
		await process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0 / n
	print("MAP_PERF %s frame_ms=%.2f fps=%.0f gpu_ms=%.2f draws=%d prims=%d" % [label, ms, 1000.0 / ms, gpu / n,
		int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))])


func _save(file: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(file)
	shots += 1
