extends Node
## PERFORMANCE LOG (lag 1A, 2026-12-21). On the dev PC the game runs ~130 fps at High (GPU
## 2.1 ms a frame); the owner saw ~15 fps on his own machine. So the game measures itself where
## it is played: every SAMPLE_S seconds one CSV line goes to user://perf/<start time>.csv with
## frame rate, the worst frame, CPU (process, physics) and GPU time, physics ticks a frame, draw
## counts, the quality preset, where the player stands and what is on (a cutscene, a game, a
## menu). The first lines name the machine. The last KEEP files are kept.
##
## F3 shows the same numbers on screen.

const SAMPLE_S := 2.0
const KEEP := 12
const DIR := "user://perf"

var ranch: Node
var _file: FileAccess
var _t := 0.0
var _frames := 0
var _worst := 0.0
var _proc := 0.0
var _phys := 0.0
var _gpu := 0.0
var _cpu_render := 0.0
var _ticks0 := 0
var _label: Label
var _layer: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# (The same numbers in words, in one file a friend can send: friend_log.gd.)
	if ranch != null:
		preload("res://systems/friend_log.gd").begin(ranch)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	DirAccess.make_dir_recursive_absolute(DIR)
	_prune()
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	_file = FileAccess.open("%s/%s.csv" % [DIR, stamp], FileAccess.WRITE)
	if _file != null:
		_file.store_line("# Filly Rancher perf log %s" % stamp)
		_file.store_line("# os=%s cpu=%s cores=%d gpu=%s vendor=%s driver=%s api=%s window=%s" % [
			OS.get_name(), OS.get_processor_name(), OS.get_processor_count(),
			RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor(),
			"/".join(OS.get_video_adapter_driver_info()), RenderingServer.get_current_rendering_driver_name(),
			DisplayServer.window_get_size()])
		_file.store_line("t_s,fps,worst_ms,proc_ms,phys_ms,ticks_per_frame,gpu_ms,cpu_render_ms,draws,prims,objs,quality,x,z,state,herd,nodes,vram_mb")
		_file.flush()
	_ticks0 = Engine.get_physics_frames()
	_layer = CanvasLayer.new()
	_layer.layer = 120
	_layer.visible = false
	add_child(_layer)
	_label = Label.new()
	_label.position = Vector2(12, 120)
	_label.add_theme_font_size_override(&"font_size", 15)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 4)
	_layer.add_child(_label)


func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_F3:
		_layer.visible = not _layer.visible
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_t += delta
	_frames += 1
	_worst = maxf(_worst, delta * 1000.0)
	_proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	_phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var vp := get_viewport().get_viewport_rid()
	_gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	_cpu_render += RenderingServer.viewport_get_measured_render_time_cpu(vp)
	if _t < SAMPLE_S:
		return
	var n := float(_frames)
	var ticks := float(Engine.get_physics_frames() - _ticks0) / n
	var p := Vector3.ZERO
	var pl: Node3D = Alive.or_null(ranch.get("player")) as Node3D if ranch != null else null
	if pl != null and is_instance_valid(pl):
		p = pl.global_position
	var row := [
		"%.0f" % (Time.get_ticks_msec() / 1000.0), "%.1f" % (n / _t), "%.1f" % _worst,
		"%.2f" % (_proc / n), "%.2f" % (_phys / n), "%.2f" % ticks, "%.2f" % (_gpu / n),
		"%.2f" % (_cpu_render / n),
		"%d" % Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"%d" % Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"%d" % Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		str(_quality()), "%.0f" % p.x, "%.0f" % p.z, _state(), str(_herd()),
		"%d" % Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"%.0f" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
	]
	if _file != null:
		_file.store_line(",".join(row))
		_file.flush()
	if _layer.visible:
		_label.text = "%s fps  worst %s ms\ncpu %s + phys %s ms (%s ticks)\ngpu %s ms  draws %s  prims %sk\nquality %s  %s" % [
			row[1], row[2], row[3], row[4], row[5], row[6], row[8],
			int(row[9]) / 1000, row[11], row[14]]
	_t = 0.0
	_frames = 0
	_worst = 0.0
	_proc = 0.0
	_phys = 0.0
	_gpu = 0.0
	_cpu_render = 0.0
	_ticks0 = Engine.get_physics_frames()


func _quality() -> int:
	var st: Object = ranch.get("_settings") if ranch != null else null
	return int(st.get("quality")) if st != null else -1


func _herd() -> int:
	var sp: Node = ranch.get("spawner") if ranch != null else null
	if sp != null and sp.has_method("get_spawned"):
		return (sp.call("get_spawned") as Array).size()
	return -1


func _state() -> String:
	if Cinematic.shared(get_tree()).playing:
		return "cutscene"
	if get_tree().paused:
		return "paused"
	return "play"


func _prune() -> void:
	var d := DirAccess.open(DIR)
	if d == null:
		return
	var files := Array(d.get_files()).filter(func(f: String) -> bool: return f.ends_with(".csv"))
	files.sort()
	while files.size() >= KEEP:
		d.remove(files.pop_front())
