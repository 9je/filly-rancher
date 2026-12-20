extends SceneTree
## PENS FULL OF PONIES (owner playtest 2026-12-19: "pretty freaking laggy ... especially when you
## got pens full of ponies"). A real rendered ranch; every plot slot gets a pen filled to
## capacity; the player stands by them with the game's own camera. Frame time is measured in
## phases so the cost can be split:
##   empty   no pens
##   full    every slot a pen, every pen full
##   frozen  the same, the penned ponies' process + physics switched off (script cost out)
##   hidden  the same, the penned ponies invisible (render cost out)
## Prints PERFPEN lines.
##   gpu: godot --path game --audio-driver Dummy -s res://scenes/test/perf_pens.gd -- [--plot=pen_large] [--secs=6]
const Boot := preload("res://scenes/test/ps_boot.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")
const CAST := [&"twilight", &"fluttershy", &"rarity", &"applejack", &"rainbowdash", &"pinkiepie",
	&"derpyhooves", &"applebloom", &"lyra", &"bonbon", &"carrottop", &"octavia", &"trixie",
	&"cheerilee", &"redheart", &"berrypunch", &"caramel", &"lotusblossom", &"minuette", &"soarin"]
var plot_id := "pen_large"
var secs := 6.0
var ranch: Node
var shot := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--plot="):
			plot_id = a.substr(7)
		elif a.begins_with("--shot="):
			shot = a.substr(7)
		elif a.begins_with("--secs="):
			secs = float(a.substr(7))
	_run.call_deferred()


func _run() -> void:
	ranch = await Boot.boot(self)
	root.get_window().size = Vector2i(1600, 900)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await Boot.frames(self, 60)
	ranch.call("get_story").call("set_flag", "has_scoop")
	var slots: Array = ranch.call("plot_slots")
	var player: Node3D = ranch.get("player")
	var centre := Vector3.ZERO
	for s: Node3D in slots:
		centre += s.global_position
	centre /= maxf(1.0, slots.size())
	var terrain: Node = ranch.get("terrain")
	# Stand south of the pens' middle, looking at them, as a player tending them would.
	var stand := centre + Vector3(0, 0, 12)
	stand.y = float(terrain.call("height_at", stand.x, stand.z)) + 0.05
	player.global_position = stand
	if player.has_method("face"):
		player.call("face", 0.0)
	await Boot.frames(self, 90)
	await _phase("empty")
	var plot: PlotData = null
	for p: PlotData in ranch.call("plots_catalogue").all():
		if String(p.id) == plot_id:
			plot = p
	var n := 0
	var ci := 0
	for s: PlotSlot in slots:
		var old := s.get_built() as Pen
		if old != null and old.capacity < plot.capacity:
			s.demolish()
		if s.is_empty() or s.is_overgrown():
			if s.is_overgrown():
				s.set_overgrown(false)
			s.build(plot)
		var pen := s.get_built() as Pen
		if pen == null:
			continue
		while not pen.is_full():
			pen.add_pony(PonyInstanceScript.create(CAST[ci % CAST.size()]))
			ci += 1
			n += 1
	print("PERFPEN slots=%d penned=%d plot=%s" % [slots.size(), n, plot_id])
	await Boot.frames(self, 180)
	await _phase("full")
	for which in ["SpringBoneSimulator3D", "hoof_planter.gd", "pony_face.gd", "PhysicalBoneSimulator3D", "ALL"]:
		var off: Array = []
		for b0 in get_nodes_in_group(&"penned"):
			for m in b0.find_children("*", "SkeletonModifier3D", true, false):
				var nm: String = m.get_class() if m.get_script() == null else (m.get_script() as Script).resource_path.get_file()
				if (which == "ALL" or nm == which) and m.active:
					m.active = false
					off.append(m)
		await Boot.frames(self, 30)
		await _phase("off_" + which + "_n%d" % off.size())
		for m in off:
			m.active = true
	await Boot.frames(self, 30)
	var pen_b := get_nodes_in_group(&"penned")
	var all_p := 0
	for nb in ranch.find_children("*", "CharacterBody3D", true, false):
		if nb.has_method("set_stock"):
			all_p += 1
	print("PERFPEN ponies_total=%d penned=%d" % [all_p, pen_b.size()])
	var areas: Array = []
	for b0 in pen_b:
		for ar in b0.find_children("*", "Area3D", true, false):
			areas.append(ar)
			ar.monitoring = false
			ar.monitorable = false
	await Boot.frames(self, 30)
	await _phase("noarea")
	var keep := {}
	for b0: CollisionObject3D in pen_b:
		keep[b0] = [b0.collision_layer, b0.collision_mask]
		b0.collision_layer = 0
		b0.collision_mask = 0
	await Boot.frames(self, 30)
	await _phase("noarea_nocol")
	for b0: CollisionObject3D in pen_b:
		b0.collision_layer = keep[b0][0]
		b0.collision_mask = keep[b0][1]
	for ar in areas:
		ar.monitoring = true
		ar.monitorable = true
	await Boot.frames(self, 30)
	var bodies := get_nodes_in_group(&"penned")
	print("PERFPEN penned_group=%d" % bodies.size())
	for b in bodies:
		b.set_process(false)
		b.set_physics_process(false)
		for c in b.find_children("*", "", true, false):
			c.set_process(false)
			c.set_physics_process(false)
	await Boot.frames(self, 30)
	await _phase("frozen")
	for b in bodies:
		b.set_process(true)
		b.set_physics_process(true)
		for c in b.find_children("*", "", true, false):
			c.set_process(true)
			c.set_physics_process(true)
		(b as Node3D).visible = false
	await Boot.frames(self, 30)
	await _phase("hidden")
	for b in bodies:
		(b as Node3D).visible = true
	await Boot.frames(self, 10)
	if shot != "":
		root.get_texture().get_image().save_png(shot)
	print("PERFPEN_DONE")
	quit(0)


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
	print("PERFPEN %s frames=%d avg_ms=%.2f p95_ms=%.2f p99_ms=%.2f max_ms=%.1f process_ms=%.2f physics_ms=%.2f gpu_ms=%.2f rcpu_ms=%.2f draws=%d prims=%d nodes=%d" % [
		tag, k, tot / k, s[int(k * 0.95)], s[int(k * 0.99)], s[k - 1], proc * 1000.0 / k, phys * 1000.0 / k, gpu / k, cpu / k,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])


## Which scripts the idle frame is spent in: every processing node's _process, timed by
## hand for 120 frames and summed by script.
func _proc_timing() -> void:
	var nodes: Array = []
	for n in root.find_children("*", "", true, false):
		if n.is_processing() and n.get_script() != null and n.has_method("_process"):
			nodes.append(n)
	for n in nodes:
		n.set_process(false)
	var by: Dictionary = {}
	var count: Dictionary = {}
	for f in 120:
		await process_frame
		var dt := root.get_process_delta_time()
		for n in nodes:
			if not is_instance_valid(n):
				continue
			var t0 := Time.get_ticks_usec()
			n._process(dt)
			var k := (n.get_script() as Script).resource_path.get_file()
			by[k] = int(by.get(k, 0)) + Time.get_ticks_usec() - t0
			count[k] = int(count.get(k, 0)) + 1
	var keys := by.keys()
	keys.sort_custom(func(a, b) -> bool: return by[a] > by[b])
	for k in keys.slice(0, 14):
		print("PERF_PROC %-28s %7.2f ms/frame  nodes=%d" % [k, by[k] / 120000.0, count[k] / 120])
	for n in nodes:
		if is_instance_valid(n):
			n.set_process(true)


## Which scripts the physics ticks are spent in, the same way as _proc_timing().
func _phys_timing() -> void:
	var nodes: Array = []
	for n in root.find_children("*", "", true, false):
		if n.is_physics_processing() and n.get_script() != null and n.has_method("_physics_process"):
			nodes.append(n)
	for n in nodes:
		n.set_physics_process(false)
	var by: Dictionary = {}
	var count: Dictionary = {}
	for f in 120:
		await physics_frame
		for n in nodes:
			if not is_instance_valid(n):
				continue
			var t0 := Time.get_ticks_usec()
			n._physics_process(1.0 / 60.0)
			var k := (n.get_script() as Script).resource_path.get_file()
			by[k] = int(by.get(k, 0)) + Time.get_ticks_usec() - t0
			count[k] = int(count.get(k, 0)) + 1
	var keys := by.keys()
	keys.sort_custom(func(a, b) -> bool: return by[a] > by[b])
	for k in keys.slice(0, 14):
		print("PERF_PHYS %-28s %7.2f ms/tick  nodes=%d" % [k, by[k] / 120000.0, count[k] / 120])
	for n in nodes:
		if is_instance_valid(n):
			n.set_physics_process(true)