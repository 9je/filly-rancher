extends SceneTree
## DAY/NIGHT STALLS AND THE CASINO HANGOVER (owner playtest 2026-12-20 P1, P2): "it always
## stopped pretty hard" at each day/night switch, and after leaving the casino the game ran
## ~10 fps worse for good. A real rendered ranch; the clock is set a few seconds before each
## phase boundary and every frame across it is timed; then the player stands on the Palace
## steps, goes in, comes out, and the same spot is measured before and after.
## Prints PERFTR lines.
##   gpu: godot --path game --audio-driver Dummy -s res://scenes/test/perf_transitions.gd
const Boot := preload("res://scenes/test/ps_boot.gd")
var ranch: Node
var secs := 5.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	ranch = await Boot.boot(self)
	root.get_window().size = Vector2i(1600, 900)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await Boot.frames(self, 90)
	var world: WorldState = ranch.call("get_world_state")
	# DAWN->DAY 120, DAY->DUSK 660, DUSK->NIGHT 780, NIGHT->DAWN 1200 (next day)
	for b in ([] if "--only=casino" in OS.get_cmdline_user_args() else [660.0, 1200.0]) if "--dd" in OS.get_cmdline_user_args() else ([] if "--only=casino" in OS.get_cmdline_user_args() else [660.0, 780.0, 1200.0, 1320.0]):
		world.set_elapsed(b - 2.0)
		await Boot.frames(self, 30)
		await _cross("t%d" % int(b), 6.0)
	# The casino.
	var story: Object = ranch.call("get_story")
	story.call("set_flag", "palace_open")
	var player: Node3D = ranch.get("player")
	player.global_position = ranch.call("_palace_step_point")
	await Boot.frames(self, 120)
	await _phase("casino_before")
	_census("before")
	ranch.call("enter_palace", true)
	await Boot.frames(self, 120)
	await _phase("casino_inside")
	ranch.call("exit_palace", true)
	await Boot.frames(self, 120)
	await _phase("casino_after")
	_census("after")
	await Boot.frames(self, 300)
	await _phase("casino_after_10s")
	print("PERFTR_OK")
	FileAccess.open("/home/admin/Documents/filly-rancher/scratchpad/perftr.done", FileAccess.WRITE).store_string("ok")
	quit(0)


## Frame by frame across a boundary: the worst frames and when they fell.
func _cross(tag: String, span: float) -> void:
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var rows: Array = []
	var t0 := Time.get_ticks_usec()
	var last := t0
	var ph0: int = (ranch.call("get_world_state") as WorldState).phase()
	var added := {}
	var cb := func(n: Node) -> void:
		if not n.is_inside_tree():
			return
		var p := str(ranch.get_path_to(n)) if ranch.is_ancestor_of(n) else str(n.get_path())
		var parts := p.split("/")
		var k := "/".join(parts.slice(0, mini(3, parts.size()))) + " :" + n.get_class()
		added[k] = int(added.get(k, 0)) + 1
	node_added.connect(cb)
	while (Time.get_ticks_usec() - t0) / 1e6 < span:
		await process_frame
		var now := Time.get_ticks_usec()
		var ph: int = (ranch.call("get_world_state") as WorldState).phase()
		rows.append([(now - last) / 1000.0, (now - t0) / 1e6,
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			RenderingServer.viewport_get_measured_render_time_cpu(vp),
			RenderingServer.viewport_get_measured_render_time_gpu(vp), ph,
			Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
			Performance.get_monitor(Performance.OBJECT_COUNT),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
		last = now
	node_added.disconnect(cb)
	var ks := added.keys()
	ks.sort_custom(func(a, b) -> bool: return added[a] > added[b])
	for k in ks.slice(0, 12):
		print("PERFTR   added %4d %s" % [added[k], k])
	var ms: Array = rows.map(func(r: Array) -> float: return r[0])
	var s := ms.duplicate()
	s.sort()
	print("PERFTR %s phase %d->%d frames=%d med_ms=%.2f max_ms=%.1f" % [tag, ph0, rows[-1][6],
		rows.size(), s[s.size() / 2], s[-1]])
	var worst := rows.duplicate()
	worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for r in worst.slice(0, 4):
		var i := rows.find(r)
		var p: Array = rows[maxi(0, i - 1)]
		print("PERFTR   spike %.1f ms at %.2fs phase=%d res %d->%d obj %d->%d nodes %d->%d vram %.0f->%.0f MB" % [r[0], r[1], r[6], p[7], r[7], p[8], r[8], p[9], r[9], p[10], r[10]])


func _census(tag: String) -> void:
	var pi := ranch.get_node_or_null(^"PalaceInterior")
	if pi == null:
		print("PERFTR census %s no interior" % tag)
		return
	var procs := 0
	var phys := 0
	var by := {}
	for n in pi.find_children("*", "", true, false):
		if n.is_processing() or n.is_physics_processing():
			var k: String = n.get_class() if n.get_script() == null else (n.get_script() as Script).resource_path.get_file()
			by[k] = int(by.get(k, 0)) + 1
		procs += int(n.is_processing())
		phys += int(n.is_physics_processing())
	print("PERFTR census %s visible=%s proc=%d phys=%d %s" % [tag, pi.visible, procs, phys, by])


func _phase(tag: String) -> void:
	var times := PackedFloat64Array()
	var proc := 0.0
	var phys := 0.0
	var gpu := 0.0
	var cpu := 0.0
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var t0 := Time.get_ticks_usec()
	var last := t0
	while (Time.get_ticks_usec() - t0) / 1e6 < secs:
		await process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		proc += Performance.get_monitor(Performance.TIME_PROCESS)
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
	var s := times.duplicate()
	s.sort()
	var k := s.size()
	var tot := 0.0
	for v in times:
		tot += v
	print("PERFTR %s frames=%d avg_ms=%.2f p99_ms=%.2f max_ms=%.1f process_ms=%.2f physics_ms=%.2f gpu_ms=%.2f rcpu_ms=%.2f draws=%d prims=%d nodes=%d" % [
		tag, k, tot / k, s[int(k * 0.99)], s[k - 1], proc * 1000.0 / k, phys * 1000.0 / k, gpu / k, cpu / k,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
