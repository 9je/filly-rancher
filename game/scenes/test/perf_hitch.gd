extends SceneTree
## HITCHES IN THE FIRST MINUTES (playtest 2026-12-21 N4/N12/N13: laggy at first, "normal 5
## mins in", worse after penning). A real Day 1 for --secs (default 120) of play, the player
## standing; every frame slower than 40 ms is printed with the wild herd's size then, and a
## line each second sums it up:
##   HITCH t=<s> ms=<frame> herd=<n> nodes=<n>
##   HSEC t=<s> frames=<n> worst_ms=<n> herd=<n>
## Ends with HITCH_DONE (or HITCH_TIMEOUT after --secs + 300 s).
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


var _after := false
var _snap := {}


func _geo_snap() -> Dictionary:
	var out := {}
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		var sig := "%s|%s|%s|%s" % [gi.get_class(), gi.material_override, gi.material_overlay, gi.visible]
		if gi is MeshInstance3D:
			for k in (gi as MeshInstance3D).get_surface_override_material_count():
				sig += "|%s" % (gi as MeshInstance3D).get_surface_override_material(k)
		out[gi.get_instance_id()] = [sig, String(gi.get_path()).right(90)]
	return out

const PonyScript := preload("res://actors/pony/pony.gd")
var _prof_prev: Array[float] = []


func _run() -> void:
	var secs := 120.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--secs="):
			secs = float(a.substr(7))
	create_timer(secs + 300.0).timeout.connect(func() -> void:
		print("HITCH_TIMEOUT")
		quit(3))
	var ranch: Node = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	while Cinematic.shared(self).playing:
		await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport().get_viewport_rid(), true)
	Engine.max_fps = 0
	PonyScript.PROF_ON = true
	NavigationServer3D.map_changed.connect(func(m: RID) -> void:
		print("NAV_MAP_CHANGED msec=%d map=%s" % [Time.get_ticks_msec(), m]))
	if OS.get_cmdline_user_args().has("--nav-off"):
		NavigationServer3D.set_active(false)
		print("HITCH nav off")
	var pst := {"flush_at": 0, "proc_at": 0, "ticks": 0, "scripts": 0, "engine": 0, "max_scripts": 0, "last_end": 0, "cur_start": 0}
	for f in [true, false]:
		var mk: Node = (load("res://scenes/test/phys_mark.gd") as GDScript).new()
		mk.set(&"first", f)
		mk.set(&"stats", pst)
		mk.process_physics_priority = -1000000 if f else 1000000
		root.add_child(mk)
	var pst_prev := pst.duplicate()
	process_frame.connect(func() -> void: pst.proc_at = Time.get_ticks_usec(), CONNECT_REFERENCE_COUNTED)
	var spawner: Node = ranch.get("spawner")
	var added: Array[String] = []
	node_added.connect(func(n: Node) -> void:
		if added.size() < 400:
			added.append(String(n.name) + ":" + (n.get_script().resource_path.get_file() if n.get_script() != null else n.get_class())))
	# Frame split: first physics tick, process start, draw start, draw end (all usec).
	var mark := {"phys": 0, "proc": 0, "pre": 0, "post": 0, "prev_post": 0}
	physics_frame.connect(func() -> void:
		if mark.phys == 0:
			mark.phys = Time.get_ticks_usec())
	process_frame.connect(func() -> void: mark.proc = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: mark.pre = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void:
		mark.prev_post = mark.post
		mark.post = Time.get_ticks_usec()
		mark.split = "gap=%.0f phys=%.0f proc=%.0f draw=%.0f" % [
			(mark.phys - mark.prev_post) / 1000.0 if mark.phys > 0 else -1.0,
			(mark.proc - mark.phys) / 1000.0 if mark.phys > 0 else 0.0,
			(mark.pre - mark.proc) / 1000.0, (mark.post - mark.pre) / 1000.0]
		mark.phys = 0)
	var t0 := Time.get_ticks_usec()
	var last := t0
	var sec_frames := 0
	var sec_worst := 0.0
	var sec_mark := 1.0
	while true:
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		var t := (now - t0) / 1e6
		var herd := int((spawner.call("get_spawned") as Array).size()) if spawner.has_method("get_spawned") else -1
		var _pn: Array[float] = PonyScript.PROF.duplicate()
		if _after and _prof_prev.size() == _pn.size():
			var dd := []
			for k in _pn.size():
				dd.append(int((_pn[k] - _prof_prev[k]) / 1000.0) if k > 1 else int(_pn[k] - _prof_prev[k]))
			print("HITCH_PONY ticks=%d skip=%d head=%d think=%d space=%d slide=%d tail=%d total=%d ms" % dd)
		_prof_prev = _pn
		if _after:
			print("HITCH_TAIL deferred_until_mine=%.1f after_mine_to_process=%.1f ms" % [(pst.flush_at - pst.last_end) / 1000.0, (pst.proc_at - pst.flush_at) / 1000.0])
			print("HITCH_TICKS ticks=%d scripts=%.0f engine=%.0f max_tick_scripts=%.0f ms" % [pst.ticks - pst_prev.ticks, (pst.scripts - pst_prev.scripts) / 1000.0, (pst.engine - pst_prev.engine) / 1000.0, pst.max_scripts / 1000.0])
		pst_prev = pst.duplicate()
		pst.max_scripts = 0
		var tt := (now - t0) / 1e6
		if _snap.is_empty() and tt > 21.5:
			_snap = _geo_snap()
			print("SNAP taken %d" % _snap.size())
		if not _snap.is_empty() and tt > 24.0 and not _snap.has("done"):
			var now_s := _geo_snap()
			var n := 0
			for id in now_s:
				if not _snap.has(id) or _snap[id][0] != now_s[id][0]:
					n += 1
					if n <= 40:
						print("SNAPDIFF %s %s %s" % ["NEW" if not _snap.has(id) else "CHG", now_s[id][1], now_s[id][0].left(120)])
			print("SNAPDIFF total %d" % n)
			_snap["done"] = true
		if _after:
			_after = false
			var vq := root.get_viewport().get_viewport_rid()
			print("HITCH_NEXT_SPLIT %s" % mark.get("split", ""))
			print("HITCH_NEXT render_cpu=%.1f gpu=%.1f proc=%.1f phys=%.1f pipe_draw=%d pipe_spec=%d pipe_mesh=%d" % [RenderingServer.viewport_get_measured_render_time_cpu(vq), RenderingServer.viewport_get_measured_render_time_gpu(vq), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH)])
		if ms > 40.0:
			print("HITCH_SPLIT %s" % mark.get("split", ""))
			_after = true
			var vpr := root.get_viewport().get_viewport_rid()
			print("HITCH_R render_cpu=%.1f gpu=%.1f proc=%.1f phys=%.1f" % [RenderingServer.viewport_get_measured_render_time_cpu(vpr), RenderingServer.viewport_get_measured_render_time_gpu(vpr), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
			print("HITCH msec=%d" % Time.get_ticks_msec())
			print("HITCH t=%.1f ms=%.0f herd=%d nodes=%d pipe_draw=%d pipe_spec=%d pipe_mesh=%d added=%s" % [t, ms, herd, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH), ",".join(added.slice(0, 60))])
		added.clear()
		sec_frames += 1
		sec_worst = maxf(sec_worst, ms)
		if t >= sec_mark:
			print("HSEC t=%.0f frames=%d worst_ms=%.0f herd=%d" % [t, sec_frames, sec_worst, herd])
			sec_frames = 0
			sec_worst = 0.0
			sec_mark += 1.0
		if t >= secs:
			break
	print("HITCH_DONE")
	quit(0)
