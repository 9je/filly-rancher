extends RefCounted
## EVERY FRAME, WRITTEN DOWN (lag 1A, 2026-12-25). Any probe that starts through ps_boot.gd takes  --hitches[=<ms>]:
## each frame whose own work is over that (25), or that came more than a frame and a third late, is printed with what
## it was made of, and at the end a table by scene and a summary. (The frame rate is held at 60: the rest is waiting.)
##   HITCH <ms> work=<main thread's own time, whatever else the PC does> phys= script= draw= rest= gpu= ticks= pipes= nodes= res= [where] did ..
##   BOOK  <where> frames, middle / 95 % / 99 % / worst of the work, gpu, and how many frames' work was over 17, 25 and 50 ms
## script= from the frame's start to the drawing (every _process, tween and timer), draw= the drawing on the main thread,
## rest= what is neither: the wait for the screen or the graphics card, and the engine's own work.
## Which function it was: GPU_WRAP="python3 <abs tools/frame_profile.py>" (tools/frame_profile.py).
static var part := ""
static var on := false
static var _me: RefCounted

var tree: SceneTree
var over := 25.0
var _end := 0
var _cpu := 0.0
var _phys := 0
var _proc := 0
var _pre := 0
var _post := 0
var _ticks := 0
var _pipes := 0
var _nodes := 0
var _res := 0
var _fresh: Array[String] = []
var _rows := {}
var _mine := 0
var _vram := 0
var _went := ""
var _was_at := Vector3.ZERO


static func begin(t: SceneTree) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hitches"):
			on = true
			_me = (load("res://scenes/test/frame_book.gd") as GDScript).new()
			_me.call("_start", t, float(a.get_slice("=", 1)) if a.contains("=") else 25.0)
			return


func _start(t: SceneTree, ms: float) -> void:
	tree = t
	over = ms
	BootClock.on = true
	BootClock.take()
	Engine.max_fps = 60
	RenderingServer.viewport_set_measure_render_time(tree.root.get_viewport_rid(), true)
	tree.physics_frame.connect(_on_tick)
	tree.process_frame.connect(_on_frame)
	tree.node_added.connect(_on_node)
	RenderingServer.frame_pre_draw.connect(_on_pre)
	RenderingServer.frame_post_draw.connect(_on_post)
	tree.root.tree_exiting.connect(_finish)
	_vram = _video()
	print("BOOK opens, video memory %d MB" % _vram)


static func _video() -> int:
	return int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)


func _on_tick() -> void:
	if _ticks == 0:
		_phys = Time.get_ticks_usec()
	_ticks += 1


func _on_node(n: Node) -> void:
	if _fresh.size() < 3000:
		var p := n.get_parent()
		_fresh.append(String(p.name) if p != null else String(n.name))


func _on_pre() -> void:
	_pre = Time.get_ticks_usec()


func _on_post() -> void:
	_post = Time.get_ticks_usec()


static func _cpu_ms() -> float:
	var f := FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	return f.get_line().get_slice(" ", 0).to_float() / 1e6 if f != null else 0.0


static func _built() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))


func _where() -> String:
	var w := part
	if Cinematic.is_playing():
		w += " (film)"
	return w


## Called as a frame begins: the one before it is over.
func _on_frame() -> void:
	var now := Time.get_ticks_usec()
	var cpu := _cpu_ms()
	var pipes := _built()
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var res := int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	var did := BootClock.take()
	if _end > 0:
		# This frame's ticks have been run by now, and belong to it: a frame here is from one process_frame to the next,
		# so: scripts, drawing, and then the ticks of the next.
		var ms := (now - _end) / 1000.0
		var work := cpu - _cpu
		var script := (_pre - _end) / 1000.0 if _pre > _end else 0.0
		var draw := (_post - _pre) / 1000.0 if _pre > _end else 0.0
		var phys := (now - _phys) / 1000.0 if _ticks > 0 else 0.0
		var rid := tree.root.get_viewport_rid()
		var gpu := RenderingServer.viewport_get_measured_render_time_gpu(rid)
		var w := _where()
		if not _rows.has(w):
			_rows[w] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), 0]
		var row: Array = _rows[w]
		row[0].append(work)
		row[1].append(gpu)
		row[2].append(ms)
		row[3].append(phys)
		row[4] += pipes - _pipes
		if ms > 33.4 or work > over:
			var who := {}
			for s in _fresh:
				who[s] = int(who.get(s, 0)) + 1
			var names := who.keys()
			names.sort_custom(func(a: String, b: String) -> bool: return who[a] > who[b])
			var most: Array[String] = []
			for n: String in names.slice(0, 5):
				most.append("%s*%d" % [n, who[n]])
			print("HITCH %5.1f work=%.1f phys=%.1f script=%.1f draw=%.1f rest=%.1f gpu=%.1f ticks=%d pipes=%d nodes=%+d res=%+d f=%d t=%.1f [%s] new: %s did: %s" % [ms, work, phys, script, draw,
				ms - phys - script - draw, gpu, _ticks, pipes - _pipes, nodes - _nodes, res - _res, Engine.get_process_frames() - 1, now / 1e6, w, " ".join(most), did])
	# (The game's settings put it on. The headless screen the probes draw on then holds every slow frame another 9 ms.)
	if Engine.get_process_frames() % 60 == 0 and DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_ticks = 0
	_fresh.clear()
	_pipes = pipes
	_nodes = nodes
	_res = res
	_cpu = _cpu_ms()
	_end = Time.get_ticks_usec()


func _finish() -> void:
	tree.process_frame.disconnect(_on_frame)
	RenderingServer.frame_pre_draw.disconnect(_on_pre)
	RenderingServer.frame_post_draw.disconnect(_on_post)
	var all := [0, 0, 0, 0]
	for w: String in _rows:
		var r: Array = _rows[w]
		var ms: PackedFloat32Array = r[2]
		var n := [0, 0, 0]
		for x: float in r[0]:
			n[0] += int(x > 16.7)
			n[1] += int(x > 25.0)
			n[2] += int(x > 50.0)
		all[0] += ms.size()
		for i in 3:
			all[i + 1] += n[i]
		var line := "BOOK %-34s %5d frames" % [w, ms.size()]
		for k: Array in [["work", 0], ["gpu", 1], ["frame", 2], ["ticks", 3]]:
			var a: PackedFloat32Array = r[k[1]]
			a.sort()
			line += "  %s %.1f/%.1f/%.1f/%.1f" % [k[0], a[a.size() / 2], a[int(a.size() * 0.95)], a[int(a.size() * 0.99)], a[-1]]
		print(line, "  work over 17/25/50: %d %d %d  pipes %d" % [n[0], n[1], n[2], r[4]])
	print("BOOK closes: %d frames, work over 17: %d, over 25: %d, over 50: %d. Video memory %d MB, was %d" % [all[0], all[1], all[2], all[3], _video(), _vram])
