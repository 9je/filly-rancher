extends SceneTree
## THE DRAW JUMP (perf log 2026-12-21: standing still, draws 1900 -> 3600 and prims 2.0M -> 5.6M
## in one step about 90 s into play). Stands on Day 1 for --secs; every second prints JUMP_SEC
## (draws, objs, lights casting shadows, sun pitch); when draws step by 400+ it prints what
## became visible (JUMP_NEW, grouped two levels under the root) and which lights changed.
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var secs := 200.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--secs="):
			secs = float(a.substr(7))
	var ranch: Node = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	while Cinematic.shared(self).playing:
		await process_frame
	var prev_vis := _visible_set()
	var prev_lights := _lights()
	var prev_draws := -1.0
	var t0 := Time.get_ticks_msec()
	var mark := 1.0
	while true:
		await process_frame
		var t := (Time.get_ticks_msec() - t0) / 1000.0
		if t < mark:
			continue
		mark += 1.0
		var draws := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var lights := _lights()
		var sun := root.find_children("*", "DirectionalLight3D", true, false)
		var pitch: float = (sun[0] as Node3D).global_rotation_degrees.x if sun.size() > 0 else 0.0
		print("JUMP_SEC t=%.0f draws=%.0f objs=%.0f prims=%.0f shadow_lights=%d sun_pitch=%.1f" % [t,
			draws, Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), lights.size(), pitch])
		if prev_draws >= 0.0 and absf(draws - prev_draws) >= 400.0:
			var now_vis := _visible_set()
			var groups := {}
			for k: String in now_vis:
				if not prev_vis.has(k):
					var g := _group(k)
					groups[g] = int(groups.get(g, 0)) + 1
			for k: String in prev_vis:
				if not now_vis.has(k):
					var g := "-" + _group(k)
					groups[g] = int(groups.get(g, 0)) + 1
			print("JUMP_NEW t=%.0f %s" % [t, groups])
			var lchange := []
			for k: String in lights:
				if not prev_lights.has(k):
					lchange.append("+" + k)
			for k: String in prev_lights:
				if not lights.has(k):
					lchange.append("-" + k)
			print("JUMP_LIGHTS t=%.0f %s" % [t, lchange])
			prev_vis = now_vis
		prev_lights = lights
		prev_draws = draws
		if t >= secs:
			break
	print("JUMP_DONE")
	quit(0)


func _group(path: String) -> String:
	var parts := path.split("/")
	return "/".join(parts.slice(0, mini(5, parts.size())))


func _visible_set() -> Dictionary:
	var out := {}
	for n in root.find_children("*", "VisualInstance3D", true, false):
		if (n as Node3D).is_visible_in_tree():
			out[String(n.get_path())] = true
	return out


func _lights() -> Dictionary:
	var out := {}
	for n in root.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		if l.is_visible_in_tree() and l.shadow_enabled:
			out["%s(%s)" % [String(l.get_path()).get_slice("/", 3) + "/" + l.name, l.get_class()]] = true
	return out
