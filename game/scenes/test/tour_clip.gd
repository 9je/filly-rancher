extends SceneTree
## core-loop review: the player trots a route through the valley with real input (the four
## move actions, analog), the camera turned toward the way she is going with the rig's own
## look call. Record with the movie writer:
##   gpu_run.sh tour "<dir>/done.png" --write-movie <dir>/f.png --fixed-fps 30 \
##     -s res://scenes/test/tour_clip.gd -- --out=<dir> --route=x,z;x,z;... [--walk] [--hour=day]
## Prints TOUR_START <frame>, TOUR_WP <i> <frame> at each waypoint, TOUR_STUCK when she makes no
## progress for 3 s (the clip skips her to the next waypoint), TOUR_END <frame>.
const BootIntentScript := preload("res://world/boot_intent.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
var out := ""
var route: Array[Vector2] = []
var walk := false
var phase := "day"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--route="):
			for p in a.substr(8).split(";"):
				var xz := p.split(",")
				route.append(Vector2(float(xz[0]), float(xz[1])))
		elif a == "--walk":
			walk = true
		elif a.begins_with("--hour="):
			phase = a.substr(7)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	root.get_window().size = Vector2i(1600, 900)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	var ranch: Node = null
	for i in 3000:
		await process_frame
		ranch = current_scene
		if ranch != null and ranch.get("people") != null and i > 30:
			break
	for i in 3000:
		var cs: Node = ranch.get("creation_screen")
		if cs != null and bool(cs.call("is_open")):
			cs.call("confirm")
		var lp: Node = ranch.get("letter_panel")
		if lp != null and bool(lp.call("is_open")):
			lp.call("close")
		var cin := Cinematic.shared(self)
		if cin != null and cin.playing:
			cin.skip()
		if bool(ranch.get("boot_done")) and (cin == null or not cin.playing) and i > 120:
			break
		await process_frame
	paused = false
	var w: Object = ranch.get("_world")
	if w != null:
		var ph: int = {"dawn": WorldStateScript.Phase.DAWN, "dusk": WorldStateScript.Phase.DUSK,
			"night": WorldStateScript.Phase.NIGHT}.get(phase, WorldStateScript.Phase.DAY)
		w.call("pin", ph, WorldStateScript.Weather.CLEAR)
		var sky: Node = ranch.get("sky_rig")
		if sky != null and sky.has_method("apply_immediately"):
			sky.call("apply_immediately", w)
	var player := ranch.get("player") as Node3D
	var rig: Node = null
	for n in player.find_children("*", "", true, false):
		if n.has_method("add_look_delta"):
			rig = n
			break
	if walk and player.has_method("toggle_sprint") and bool(player.call("is_sprinting")):
		player.call("toggle_sprint")
	var start: Vector2 = route[0]
	var terrain: Node = ranch.get("terrain")
	player.global_position = Vector3(start.x, float(terrain.call("height_at", start.x, start.y)) + 0.3, start.y)
	for i in 45:
		await process_frame
	print("TOUR_START ", Engine.get_frames_drawn())
	var sign := 1.0
	for wi in range(1, route.size()):
		var goal: Vector2 = route[wi]
		var best := INF
		var since_best := 0.0
		while true:
			await physics_frame
			var p := Vector2(player.global_position.x, player.global_position.z)
			var to := goal - p
			if to.length() < 2.5:
				break
			if to.length() < best - 0.3:
				best = to.length()
				since_best = 0.0
			else:
				since_best += 1.0 / 60.0
				if since_best > 3.0:
					print("TOUR_STUCK ", wi, " at ", p)
					player.global_position = Vector3(goal.x, float(terrain.call("height_at", goal.x, goal.y)) + 0.3, goal.y)
					break
			var basis: Basis = player.call("_movement_basis")
			var fwd := Vector3(-basis.z.x, 0.0, -basis.z.z).normalized()
			var right := Vector3(basis.x.x, 0.0, basis.x.z).normalized()
			var dir := Vector3(to.x, 0.0, to.y).normalized()
			var ix := dir.dot(right)
			var iy := -dir.dot(fwd)
			_press("move_right", maxf(ix, 0.0))
			_press("move_left", maxf(-ix, 0.0))
			_press("move_back", maxf(iy, 0.0))
			_press("move_forward", maxf(-iy, 0.0))
			# Swing the camera round behind her, gently, toward where she is heading.
			if rig != null:
				var ang := fwd.signed_angle_to(dir, Vector3.UP)
				var step := clampf(ang, -0.03, 0.03) * sign
				rig.call("add_look_delta", step, 0.0)
				await process_frame
				var basis2: Basis = player.call("_movement_basis")
				var fwd2 := Vector3(-basis2.z.x, 0.0, -basis2.z.z).normalized()
				if absf(fwd2.signed_angle_to(dir, Vector3.UP)) > absf(ang) + 0.001 and absf(ang) > 0.05:
					sign = -sign
		print("TOUR_WP ", wi, " ", Engine.get_frames_drawn())
	for a in ["move_right", "move_left", "move_back", "move_forward"]:
		Input.action_release(a)
	for i in 45:
		await process_frame
	print("TOUR_END ", Engine.get_frames_drawn())
	root.get_texture().get_image().save_png(out.path_join("done.png"))
	print("TOUR_OK")
	quit()


func _press(action: String, strength: float) -> void:
	if strength > 0.01:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)
