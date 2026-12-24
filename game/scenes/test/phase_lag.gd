extends SceneTree
## WHERE THE SLOW FRAMES OF A CHANGE OF DAY GO (lag 1A, 2026-12-22). Walks a loop through town
## while the clock crosses dusk, nightfall, dawn and morning on its own, or (--part=casino) for
## 60 s after a visit to the casino. Every frame is split into its parts, each in main-thread
## work (other programs on the PC do not count) and in wall time:
##   phys   scripts and physics of the ticks       proc   every _process
##   after  timers, tweens, deferred calls, frees   draw   culling, the driver, waiting for the GPU
## A slow frame is printed with what BootClock saw, the nodes that came and went, the pipelines
## built and the memory taken. wall minus `queued` is what the frame costs on a quiet PC.
##   PLAG_SLOW <part> ...   PLAG <part> frames= median= p99= worst= over20= over33=   PLAG_DONE
## --done=<file> is written at the end. --slow=<ms> (20) prints from there up; --shots=<dir> takes one picture 12 s into each part.
const Boot := preload("res://scenes/test/ps_boot.gd")
const Mark := preload("res://scenes/test/phase_lag_mark.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const SEGS := ["phys", "proc", "after", "draw", "rest"]
var ranch: Node3D
var player: Node3D
var slow := 20.0
var shots := ""
var _cur := {}
var _rows: Array[Dictionary] = []
var _at := {"cpu": 0.0, "wall": 0, "seg": "rest"}
var _came := {}
var _went := {}
var _path: Array[Vector3] = []
var _walked := 0.0
var _go := false
var _told := {}
var _watching := ""
var _since := 0


func _initialize() -> void:
	_run.call_deferred()


## [worked, waited for a turn on a processor], both in ms, of this thread.
func _sched() -> Vector2:
	var f := FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	if f == null:
		return Vector2.ZERO
	var p := f.get_line().split(" ")
	return Vector2(fmod(p[0].to_float() / 1e6, 1e6), fmod(p[1].to_float() / 1e6, 1e6))


func _switch(seg: String) -> void:
	var s := _sched()
	var now := Time.get_ticks_usec()
	var had: String = _at["seg"]
	_cur["c_" + had] = float(_cur.get("c_" + had, 0.0)) + s.x - float(_at["cpu"])
	_cur["w_" + had] = float(_cur.get("w_" + had, 0.0)) + (now - int(_at["wall"])) / 1000.0
	_cur["queued"] = float(_cur.get("queued", 0.0)) + s.y - float(_at.get("q", s.y))
	_at = {"cpu": s.x, "wall": now, "seg": seg, "q": s.y}


func _hit(what: String) -> void:
	match what:
		"first_phys":
			_switch("phys")
			if _go:
				_step()
		"first_proc":
			_switch("proc")
			_close()
		"last_proc":
			_switch("after")


func _mon(m: Performance.Monitor) -> float:
	return Performance.get_monitor(m)


## The frame that ends as this one's _process begins.
func _close() -> void:
	var r := _cur
	_cur = {}
	r["did"] = BootClock.take()
	r["came"] = _came
	r["went"] = _went
	_came = {}
	_went = {}
	r["pipes"] = [int(_mon(Performance.PIPELINE_COMPILATIONS_CANVAS)), int(_mon(Performance.PIPELINE_COMPILATIONS_MESH)),
		int(_mon(Performance.PIPELINE_COMPILATIONS_SURFACE)), int(_mon(Performance.PIPELINE_COMPILATIONS_DRAW)),
		int(_mon(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))]
	r["draws"] = int(_mon(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	r["vram"] = _mon(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	r["tex"] = _mon(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0
	r["objs"] = int(_mon(Performance.OBJECT_COUNT))
	r["gpu"] = RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
	var wall := 0.0
	var cpu := 0.0
	for s in SEGS:
		wall += float(r.get("w_" + s, 0.0))
		cpu += float(r.get("c_" + s, 0.0))
	r["wall"] = wall
	r["cpu"] = cpu
	r["t"] = Time.get_ticks_msec()
	_rows.append(r)


func _who(n: Node, into: Dictionary) -> void:
	var p := n
	while p.get_parent() != null and p.get_parent() != ranch and p.get_parent() != root \
			and not (p is CharacterBody3D):
		p = p.get_parent()
	into[String(p.name)] = int(into.get(String(p.name), 0)) + 1
	if into == _came and n is CharacterBody3D and _watching != "":
		print("PLAG_STANDS %s +%.1fs %s" % [_watching, (Time.get_ticks_msec() - _since) / 1000.0, n.name])
	# Who called, once per kind of newcomer.
	var key := "%s/%s" % [p.name, n.get_script().resource_path.get_file() if n.get_script() != null else n.get_class()]
	if into == _came and not _told.has(key) and _told.size() < 60 and _go:
		_told[key] = true
		var tr: Array[String] = []
		for b: ScriptBacktrace in Engine.capture_script_backtraces(false):
			for i in range(1, mini(b.get_frame_count(), 7)):
				tr.append("%s:%d" % [b.get_frame_file(i).get_file(), b.get_frame_line(i)])
		print("PLAG_CAME ", key, " <- ", " ".join(tr))


## One tick along the loop at a trot, on the ground, the lens turned the way she goes.
func _step() -> void:
	_walked += 5.0 / 60.0
	var left := _walked
	for i in _path.size() * 40:
		var a := _path[i % _path.size()]
		var b := _path[(i + 1) % _path.size()]
		var leg := Vector2(b.x - a.x, b.z - a.z).length()
		if left > leg:
			left -= leg
			continue
		var at := a.lerp(b, left / leg)
		var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 12.0, at + Vector3.DOWN * 12.0, LayersScript.WORLD)
		var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and absf((hit["position"] as Vector3).y - player.global_position.y) < 4.0:
			at.y = (hit["position"] as Vector3).y + 0.05
		else:
			at.y = player.global_position.y
		player.global_position = at
		var rig: Node3D = ranch.get("_rig")
		if rig != null:
			rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(a.x - b.x, a.z - b.z), 0.05)
		return


func _run() -> void:
	var part := "day"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = a.substr(7)
		elif a.begins_with("--slow="):
			slow = float(a.substr(7))
		elif a.begins_with("--shots="):
			shots = a.substr(8)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	(ranch.get("_settings") as Object).set("quality_auto", false)
	player = ranch.get("player")
	var world: WorldState = ranch.call("get_world_state")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 60
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var town: Array[Vector3] = [Vector3(-12, 0, 10), Vector3(0, 0, 9), Vector3(12, 0, 9.5), Vector3(14, 0, 17),
		Vector3(0, 0, 19), Vector3(-13, 0, 19)]
	for p in town:
		_path.append(preload("res://world/rnl_layout.gd").home(p))
	BootClock.on = true
	node_added.connect(func(n: Node) -> void: _who(n, _came))
	node_removed.connect(func(n: Node) -> void: _who(n, _went))
	for t: String in ["first_", "last_"]:
		var m := Mark.new()
		m.tag = t
		m.hit = _hit
		m.process_priority = -1000000 if t == "first_" else 1000000
		m.process_physics_priority = m.process_priority
		root.add_child(m)
	RenderingServer.frame_pre_draw.connect(func() -> void: _switch("draw"))
	RenderingServer.frame_post_draw.connect(func() -> void: _switch("rest"))
	if part == "casino":
		world.set_elapsed(300.0)
		ranch.get("_game_state").get("story").call("set_flag", "palace_open")
		player.global_position = ranch.call("_palace_step_point")
		await create_timer(4.0).timeout
		await _watch("before", 6.0)
		ranch.call("enter_palace")
		await create_timer(5.0).timeout
		_path.push_front(ranch.call("_palace_step_point"))
		ranch.call("exit_palace")
		while bool(ranch.get("_in_palace")):
			await process_frame
		_walked = 0.0
		_go = true
		await _watch("after_casino", 60.0)
	elif part == "dawns":
		# The dawns of later days, each lived through: a set of stories is due on each. A game that got
		# this far has met everypony and sent some home.
		var tale: Object = (ranch.get("_game_state") as Object).get("story")
		for f in ["met_fennel", "has_scoop", "tumble_joined", "met_marigold", "preview_end"]:
			tale.call("set_flag", f)
		tale.call("set_var", ranch.get("DELIVERED_IDS_VAR"), ["carrottop", "berrypunch", "minuette"])
		_go = true
		player.global_position = _path[0]
		for d in range(2, 8 if not OS.get_cmdline_user_args().has("--short") else 5):
			world.set_elapsed(d * 1200.0 - 9.0)
			await create_timer(6.0).timeout
			await _watch("dawn_of_day_%d" % (d + 1), 14.0)
	else:
		_go = true
		player.global_position = _path[0]
		await create_timer(5.0).timeout
		for c: Array in [["dusk", 660.0, 20.0], ["night", 780.0, 22.0], ["dawn", 1200.0, 22.0], ["day", 1320.0, 12.0]]:
			world.set_elapsed(float(c[1]) - 3.0)
			await create_timer(1.0).timeout
			await _watch(c[0], c[2])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--done="):
			FileAccess.open(a.substr(7), FileAccess.WRITE).store_string("ok")
	print("PLAG_DONE")
	quit()


func _watch(what: String, secs: float) -> void:
	_rows.clear()
	var t0 := Time.get_ticks_msec()
	var shot := false
	_watching = what
	_since = t0
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		await process_frame
		if not shots.is_empty() and not shot and Time.get_ticks_msec() - t0 > 12000:
			shot = true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(shots.path_join("%s.png" % what))
	var rows := _rows.duplicate()
	var prev: Dictionary = rows[0]
	for r: Dictionary in rows:
		if maxf(r["cpu"], float(r["wall"]) - float(r["queued"])) >= slow:
			var segs: Array[String] = []
			for s: String in SEGS:
				segs.append("%s %.0f/%.0f" % [s, r.get("c_" + s, 0.0), r.get("w_" + s, 0.0)])
			var built: Array[int] = []
			for i in 5:
				built.append(int(r["pipes"][i]) - int(prev["pipes"][i]))
			print("PLAG_SLOW %s +%.2fs wall=%.0f queued=%.0f work=%.0f [%s] gpu=%.1f pipes=%s vram=%+.1f tex=%+.1f objs=%+d draws=%d did[%s] came%s went%s" % [
				what, (int(r["t"]) - t0) / 1000.0, r["wall"], r["queued"], r["cpu"], " ".join(segs), r["gpu"], built,
				float(r["vram"]) - float(prev["vram"]), float(r["tex"]) - float(prev["tex"]), int(r["objs"]) - int(prev["objs"]), r["draws"], r["did"],
				str(r["came"]).left(160), str(r["went"]).left(120)])
		prev = r
	var walls: Array = rows.map(func(r: Dictionary) -> float: return float(r["wall"]) - float(r["queued"]))
	var cpus: Array = rows.map(func(r: Dictionary) -> float: return r["cpu"])
	var raw: Array = rows.map(func(r: Dictionary) -> float: return r["wall"])
	for a: Array in [walls, cpus, raw]:
		a.sort()
	var n := rows.size()
	var over := func(a: Array, ms: float) -> int: return a.filter(func(x: float) -> bool: return x > ms).size()
	print("PLAG %s frames=%d WORK median=%.1f p99=%.1f worst=%.0f over20=%d over33=%d | QUIET worst=%.0f over33=%d | WALL worst=%.0f over33=%d" % [what, n,
		cpus[n / 2], cpus[int(n * 0.99)], cpus[-1], over.call(cpus, 20.0), over.call(cpus, 33.0),
		walls[-1], over.call(walls, 33.0), raw[-1], over.call(raw, 33.0)])
