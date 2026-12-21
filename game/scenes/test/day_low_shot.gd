extends SceneTree
## Low preset in daylight, after sunrise: one PNG to --out (look at the sun shadows).
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var q := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--quality="):
			q = int(a.substr(10))
	var ranch: Node = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	while Cinematic.shared(self).playing:
		await process_frame
	var st: Object = ranch.get("_settings")
	st.set("quality_auto", false)
	st.set("quality", q)
	st.call("apply_graphics", root.get_viewport(), false)
	var sun := root.find_children("*", "DirectionalLight3D", true, false)[0] as DirectionalLight3D
	while not sun.shadow_enabled:
		await process_frame
	await Boot.frames(self, 60)
	for yaw: float in [0.0, 90.0, 180.0, 270.0]:
		var pl: Node3D = ranch.get("player")
		ranch.call("_place_player", pl.global_position, deg_to_rad(yaw))
		await Boot.frames(self, 20)
		var d := 0.0
		var pr := 0.0
		for i in 10:
			await process_frame
			d += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			pr += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		print("DAYSHOT yaw=%.0f draws=%.0f prims=%.0fk" % [yaw, d / 10.0, pr / 10000.0])
		if yaw < 360.0 and out != "":
			root.get_viewport().get_texture().get_image().save_png(out.replace(".png", "_%d.png" % int(yaw)))
	root.get_viewport().get_texture().get_image().save_png(out)
	print("DAYSHOT mode=%d reach=%.0f saved" % [sun.directional_shadow_mode, sun.directional_shadow_max_distance])
	quit(0)
