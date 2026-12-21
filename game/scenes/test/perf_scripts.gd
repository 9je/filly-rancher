extends SceneTree
## WHICH SCRIPT EATS THE FRAME (playtest 2026-12-21 N5: 15 fps in play; perf_play.gd showed it
## is CPU: process 16-58 ms, physics 23-56 ms a frame, on the RX 9070 at Low). A real Day 1;
## every node that processes is grouped by script, then each group's _process and
## _physics_process are switched off for a moment and the frame measured. Prints
##   SCR script=<path> nodes=N proc=P phys=Q avg_ms=<with it off> saved_ms=<base - off>
## sorted by saved_ms, after a BASE line. Quits after --deadline (default 600) with SCR_TIMEOUT.
const Boot := preload("res://scenes/test/ps_boot.gd")
const HOLD_S := 4.0

var ranch: Node


func _initialize() -> void:
	var deadline := 600.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--deadline="):
			deadline = float(a.substr(11))
	create_timer(deadline).timeout.connect(func() -> void:
		print("SCR_TIMEOUT")
		quit(3))
	_run.call_deferred()


func _run() -> void:
	ranch = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	await Boot.frames(self, 60)
	while Cinematic.shared(self).playing:
		await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	# 20 fps exactly: every frame carries 3 physics ticks, so main-thread CPU per frame compares
	# run to run whatever else the machine is doing.
	Engine.max_fps = 20
	var st: Object = ranch.get("_settings")
	if st != null:
		st.set("quality_auto", false)
	await Boot.frames(self, 120)
	var groups := {}
	for n in root.find_children("*", "", true, false):
		var s: Script = n.get_script()
		if s == null or not (n.is_processing() or n.is_physics_processing()):
			continue
		var key := s.resource_path if s.resource_path != "" else "<inline %s>" % n.get_class()
		if not groups.has(key):
			groups[key] = []
		groups[key].append(n)
	var base := await _measure()
	print("SCR_BASE cpu_ms=%.2f proc_ms=%.2f phys_ms=%.2f groups=%d ticks_per_s=%d bodies=%d" % [
		base[0], base[1], base[2], groups.size(), Engine.physics_ticks_per_second,
		Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)])
	var rows: Array = []
	for key: String in groups:
		var nodes: Array = groups[key]
		var was := []
		var np := 0
		var nq := 0
		for v in nodes:
			if not is_instance_valid(v):
				was.append([false, false])
				continue
			var n := v as Node
			was.append([n.is_processing(), n.is_physics_processing()])
			np += int(n.is_processing())
			nq += int(n.is_physics_processing())
			n.set_process(false)
			n.set_physics_process(false)
		var off := await _measure()
		for i in nodes.size():
			if is_instance_valid(nodes[i]):
				(nodes[i] as Node).set_process(was[i][0])
				(nodes[i] as Node).set_physics_process(was[i][1])
		print("SCR_ROW %s saved_ms=%.2f" % [key.get_file(), base[0] - off[0]])
		rows.append([base[0] - off[0], "script=%s nodes=%d proc=%d phys=%d cpu_ms=%.2f saved_ms=%.2f" % [
			key, nodes.size(), np, nq, off[0], base[0] - off[0]]])
		await Boot.frames(self, 10)
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for r: Array in rows.slice(0, 25):
		print("SCR ", r[1])
	print("SCR_DONE")
	quit(0)


## [main-thread CPU ms per frame, avg process ms, avg physics ms] over HOLD_S.
func _measure() -> Array:
	await Boot.frames(self, 8)
	var cpu0 := _main_cpu_ms()
	var n := 0
	var proc := 0.0
	var phys := 0.0
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < HOLD_S * 1e6:
		await process_frame
		n += 1
		proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	return [(_main_cpu_ms() - cpu0) / n, proc / n, phys / n]


func _main_cpu_ms() -> float:
	var pid := OS.get_process_id()
	var f := FileAccess.open("/proc/%d/task/%d/stat" % [pid, pid], FileAccess.READ)
	if f == null:
		return 0.0
	var txt := f.get_line()
	var parts := txt.substr(txt.rfind(")") + 2).split(" ")
	return (float(parts[11]) + float(parts[12])) * 10.0
