extends SceneTree
## WHO CASTS THE SUN'S SHADOWS (perf_jump.gd: sunrise adds 1700 draws and 3.5M prims, the day's
## real cost; every earlier probe ran in the dawn before it). Waits for the sun's shadows, then
## per group under the ranch (and the Rnl world's own groups) turns cast_shadow off and prints
## SHCAST group=<> casters=<n> draws_saved prims_saved; then all shadows off vs on in main-thread
## CPU at 20 fps (SHCAST_CPU). SHCAST_DONE.
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	while Cinematic.shared(self).playing:
		await process_frame
	var st: Object = ranch.get("_settings")
	if st != null:
		st.set("quality_auto", false)
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--quality="):
				st.set("quality", int(a.substr(10)))
				st.call("apply_graphics", root.get_viewport(), false)
	var sun := root.find_children("*", "DirectionalLight3D", true, false)[0] as DirectionalLight3D
	var t0 := Time.get_ticks_msec()
	while not sun.shadow_enabled:
		await process_frame
		if Time.get_ticks_msec() - t0 > 240000:
			print("SHCAST no sunrise")
			break
	print("SHCAST sunrise after %.0f s, mode=%d max=%.0f" % [(Time.get_ticks_msec() - t0) / 1000.0,
		sun.directional_shadow_mode, sun.directional_shadow_max_distance])
	await Boot.frames(self, 30)
	var base := await _sample()
	print("SHCAST base draws=%.0f prims=%.0f" % base)
	if OS.get_cmdline_user_args().has("--options"):
		await _options(sun)
		print("SHCAST_DONE")
		quit(0)
		return
	var hide := OS.get_cmdline_user_args().has("--hide")
	var groups := {}
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree() or (not hide and g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF):
			continue
		var parts := String(g.get_path()).split("/")
		var key := "/".join(parts.slice(2, mini(5 if parts.size() > 3 and parts[3] == "Rnl" else 4, parts.size())))
		if key.begins_with("Ranch/Spawner/Pony"):
			key = "Ranch/Spawner/ponies"
		elif key.begins_with("Ranch/Npc_"):
			key = "Ranch/npcs"
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append([g, g.cast_shadow])
	var rows := []
	for key: String in groups:
		var list: Array = groups[key]
		for e in list:
			if hide:
				(e[0] as GeometryInstance3D).visible = false
			else:
				(e[0] as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		await Boot.frames(self, 6)
		var s := await _sample()
		for e in list:
			if is_instance_valid(e[0]):
				if hide:
					(e[0] as GeometryInstance3D).visible = true
				else:
					(e[0] as GeometryInstance3D).cast_shadow = e[1]
		await Boot.frames(self, 4)
		rows.append([base[0] - s[0], key, list.size(), base[1] - s[1]])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for r in rows:
		print("SHCAST group=%s casters=%d draws_saved=%.0f prims_saved=%.0fk" % [r[1], r[2], r[0], r[3] / 1000.0])
	if hide:
		print("SHCAST_DONE")
		quit(0)
		return
	Engine.max_fps = 20
	var on := await _cpu()
	sun.shadow_enabled = false
	var off := await _cpu()
	sun.shadow_enabled = true
	var on2 := await _cpu()
	print("SHCAST_CPU shadows_on=%.2f shadows_off=%.2f on_again=%.2f" % [on, off, on2])
	print("SHCAST_DONE")
	quit(0)


func _sample() -> Array:
	var d := 0.0
	var p := 0.0
	for i in 10:
		await process_frame
		d += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		p += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	return [d / 10.0, p / 10.0]


func _cpu() -> float:
	await Boot.frames(self, 10)
	var c0 := _main_cpu_ms()
	var n := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000:
		await process_frame
		n += 1
	return (_main_cpu_ms() - c0) / n


func _main_cpu_ms() -> float:
	var pid := OS.get_process_id()
	var f := FileAccess.open("/proc/%d/task/%d/stat" % [pid, pid], FileAccess.READ)
	if f == null:
		return 0.0
	var txt := f.get_line()
	var parts := txt.substr(txt.rfind(")") + 2).split(" ")
	return (float(parts[11]) + float(parts[12])) * 10.0


## The cheap levers, each against the same view: shorter shadow reach, and the ground not casting.
func _options(sun: DirectionalLight3D) -> void:
	var ground: Array = []
	var g0 := root.find_child("Ground", true, false)
	if g0 != null:
		for n in g0.find_children("*", "GeometryInstance3D", true, false):
			ground.append([n, (n as GeometryInstance3D).cast_shadow])
	var was := sun.directional_shadow_max_distance
	for d: float in [60.0, 45.0, 35.0]:
		sun.directional_shadow_max_distance = d
		await Boot.frames(self, 8)
		var s := await _sample()
		print("SHCAST_OPT max=%.0f draws=%.0f prims=%.0fk" % [d, s[0], s[1] / 1000.0])
	sun.directional_shadow_max_distance = was
	for e in ground:
		(e[0] as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	await Boot.frames(self, 8)
	var s2 := await _sample()
	print("SHCAST_OPT ground_off draws=%.0f prims=%.0fk" % [s2[0], s2[1] / 1000.0])
	for e in ground:
		(e[0] as GeometryInstance3D).cast_shadow = e[1]
	sun.shadow_enabled = false
	await Boot.frames(self, 8)
	var s3 := await _sample()
	print("SHCAST_OPT no_sun_shadow draws=%.0f prims=%.0fk" % [s3[0], s3[1] / 1000.0])
	sun.shadow_enabled = true
	for n in root.find_children("*", "Node3D", true, false):
		if n.get_script() != null and (n.get_script() as Script).resource_path.get_file() == "berrypunch.gd":
			(n as Node3D).visible = false
			await Boot.frames(self, 8)
			var s4 := await _sample()
			print("SHCAST_OPT berry_hidden draws=%.0f prims=%.0fk visuals=%d" % [s4[0], s4[1] / 1000.0,
				n.find_children("*", "VisualInstance3D", true, false).size()])
			(n as Node3D).visible = true
