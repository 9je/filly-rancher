extends SceneTree
## PENNED IS WORSE (playtest 2026-12-21 N13: "He penned and its worse"). Main-thread CPU and GPU
## per frame at 20 fps (3 physics ticks), looking at the first pen: empty, then full, then the
## full pen from 80 m away. PEN phase=<> cpu_ms gpu_ms draws penned; PEN_DONE.
const Boot := preload("res://scenes/test/ps_boot.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")
const IDS := [&"lyra", &"bonbon", &"derpyhooves", &"carrottop", &"minuette", &"cloudchaser", &"lotusblossom", &"aloeblossom"]
var ranch: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	ranch = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	while Cinematic.shared(self).playing:
		await process_frame
	var st: Object = ranch.get("_settings")
	if st != null:
		st.set("quality_auto", false)
	Engine.max_fps = 20
	RenderingServer.viewport_set_measure_render_time(root.get_viewport().get_viewport_rid(), true)
	var pen: Pen = null
	for slot in ranch.call("plot_slots"):
		if slot.get_built() is Pen:
			pen = slot.get_built() as Pen
			break
	var at: Vector3 = pen.global_position + Vector3(0, 0, 12)
	ranch.call("_place_player", ranch.call("_ground_point", at) + Vector3(0, 0.1, 0), 0.0)
	await Boot.frames(self, 60)
	await _phase("empty", pen)
	var n := 0
	for id in IDS:
		if pen.is_full():
			break
		var d := PonyInstanceScript.create(id, 990100 + n)
		if pen.add_pony(d):
			n += 1
	await Boot.frames(self, 90)
	await _phase("full", pen)
	ranch.call("_place_player", ranch.call("_ground_point", at + Vector3(0, 0, 80)) + Vector3(0, 0.1, 0), 0.0)
	await Boot.frames(self, 60)
	await _phase("full_far", pen)
	print("PEN_DONE")
	quit(0)


func _phase(name: String, pen: Pen) -> void:
	var vp := root.get_viewport().get_viewport_rid()
	await Boot.frames(self, 10)
	var c0 := _main_cpu_ms()
	var n := 0
	var gpu := 0.0
	var draws := 0.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000:
		await process_frame
		n += 1
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	print("PEN phase=%s cpu_ms=%.2f gpu_ms=%.2f draws=%.0f penned=%d" % [name,
		(_main_cpu_ms() - c0) / n, gpu / n, draws / n, pen.ponies().size()])


func _main_cpu_ms() -> float:
	var pid := OS.get_process_id()
	var f := FileAccess.open("/proc/%d/task/%d/stat" % [pid, pid], FileAccess.READ)
	if f == null:
		return 0.0
	var txt := f.get_line()
	var parts := txt.substr(txt.rfind(")") + 2).split(" ")
	return (float(parts[11]) + float(parts[12])) * 10.0
