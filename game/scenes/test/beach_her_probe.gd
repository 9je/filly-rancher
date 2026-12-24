extends SceneTree
## HOW SHE MOVES ON THE BEACH, frame by frame: starts a step's walk and prints every jump in place, turn, height or clip.
##   -- --step=lowest|bank      HER lines, HER_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var bank := "--step=bank" in OS.get_cmdline_user_args()
	var ranch: Node = await Boot.boot(self)
	Cinematic.shared(self).skip()
	await create_timer(0.5).timeout
	var beach: Node3D = ranch.call("tide_beach")
	var tale: Node3D = beach.get("story")
	for f: String in ["beach_open", "beach_met"]:
		tale.call("set_flag", f)
	tale.call("set_v", "beach_step", 4 if bank else 5)
	beach.call("show_for_probe")
	await create_timer(0.5).timeout
	ranch.call("_place_player", tale.call("_w", Vector2(-13.0, 22.5), 0.05), 0.0)
	var t := 0.0
	var was := Vector3.INF
	var yaw := 0.0
	var clip := ""
	var played := 0.0
	var starts := 0
	var worst := {"step": 0.0, "turn": 0.0, "up": 0.0}
	while t < 22.0:
		await process_frame
		var dt := root.get_process_delta_time()
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
			was = Vector3.INF
			continue
		if bank and t < 1.0:
			await create_timer(0.1).timeout
		var her: Node3D = tale.get("her")
		if her == null:
			continue
		t += dt
		var an: AnimationPlayer = her.get("anim")
		var c := String(an.current_animation)
		if c != clip:
			starts += 1
			if starts < 60:
				print("HER %.2f clip %s -> %s at %s to %s" % [t, clip, c, tale.call("_here", her), tale.get("_to")])
			clip = c
		if was != Vector3.INF:
			var d := her.global_position - was
			var flat := Vector2(d.x, d.z).length() / dt
			worst["step"] = maxf(worst["step"], flat)
			worst["up"] = maxf(worst["up"], absf(d.y) / dt)
			worst["turn"] = maxf(worst["turn"], rad_to_deg(absf(angle_difference(yaw, her.rotation.y))) / dt)
			if flat > 6.0 or absf(d.y) / dt > 3.0:
				print("HER %.2f JUMP %.1f m/s up %.1f" % [t, flat, d.y / dt])
			if flat > 0.5 and an.current_animation_position == played:
				print("HER %.2f SLIDES %.1f m/s in a still %s" % [t, flat, c])
		played = an.current_animation_position if an.is_playing() else played
		was = her.global_position
		yaw = her.rotation.y
	print("HER_DONE %s clips %d" % [worst, starts])
	quit()
