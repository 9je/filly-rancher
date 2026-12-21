extends SceneTree
## WHERE THE MAIN THREAD'S TIME GOES BY ENGINE SYSTEM (lag 1A, 2026-12-21). At 20 fps (3
## physics ticks a frame) main-thread CPU per frame is measured with one system off at a time:
##   CPUSPLIT phase=<name> cpu_ms=<per frame> saved_ms=<vs base>
## Ends with CPUSPLIT_DONE.
const Boot := preload("res://scenes/test/ps_boot.gd")
const HOLD_S := 4.0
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
	await Boot.frames(self, 100)
	var base := await _measure()
	print("CPUSPLIT phase=base cpu_ms=%.2f" % base)
	var anims: Array = []
	for n in root.find_children("*", "AnimationMixer", true, false):
		anims.append([n, (n as AnimationMixer).active])
	await _try("anim_off", base, func(on: bool) -> void:
		for a in anims:
			if is_instance_valid(a[0]):
				(a[0] as AnimationMixer).active = (a[1] if on else false))
	await _try("physics_step_off", base, func(on: bool) -> void:
		PhysicsServer3D.set_active(on))
	var layers: Array = []
	for n in root.find_children("*", "CanvasLayer", true, false):
		layers.append([n, (n as CanvasLayer).visible])
	await _try("ui_hidden", base, func(on: bool) -> void:
		for l in layers:
			if is_instance_valid(l[0]):
				(l[0] as CanvasLayer).visible = (l[1] if on else false))
	var herd: Array = ranch.get("spawner").call("get_spawned")
	await _try("herd_hidden", base, func(on: bool) -> void:
		for p in herd:
			if is_instance_valid(p):
				(p as Node3D).visible = on)
	var npcs := root.find_children("Npc_*", "", true, false)
	await _try("npcs_hidden", base, func(on: bool) -> void:
		for p in npcs:
			if is_instance_valid(p) and p is Node3D:
				(p as Node3D).visible = on)
	var cam := root.get_viewport().get_camera_3d()
	await _try("look_at_sky", base, func(on: bool) -> void:
		if on:
			cam.rotation_degrees.x = cam.get_meta(&"rx", cam.rotation_degrees.x)
		else:
			cam.set_meta(&"rx", cam.rotation_degrees.x)
			cam.rotation_degrees.x = 80.0)
	var suns := root.find_children("*", "DirectionalLight3D", true, false)
	await _try("sun_shadow_off", base, func(on: bool) -> void:
		for l in suns:
			(l as DirectionalLight3D).shadow_enabled = on)
	var props: Array = []
	var rnl := root.find_child("Rnl", true, false)
	if rnl != null:
		var pr := rnl.get_node_or_null(^"Props")
		if pr != null:
			for g in pr.find_children("*", "GeometryInstance3D", true, false):
				props.append([g, (g as GeometryInstance3D).cast_shadow])
	await _try("props_shadow_off", base, func(on: bool) -> void:
		for g in props:
			if is_instance_valid(g[0]):
				(g[0] as GeometryInstance3D).cast_shadow = (g[1] if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF))
	await _try("props_hidden", base, func(on: bool) -> void:
		for g in props:
			if is_instance_valid(g[0]):
				(g[0] as Node3D).visible = on)
	var back: Node3D = rnl.get_node_or_null(^"Backdrop") if rnl != null else null
	await _try("backdrop_hidden", base, func(on: bool) -> void:
		if back != null:
			back.visible = on)
	await _try("all_off", base, func(on: bool) -> void:
		for a in anims:
			if is_instance_valid(a[0]):
				(a[0] as AnimationMixer).active = (a[1] if on else false)
		PhysicsServer3D.set_active(on)
		for l in layers:
			if is_instance_valid(l[0]):
				(l[0] as CanvasLayer).visible = (l[1] if on else false)
		for p in herd:
			if is_instance_valid(p):
				(p as Node3D).visible = on)
	print("CPUSPLIT_DONE")
	quit(0)


func _try(name: String, base: float, toggle: Callable) -> void:
	toggle.call(false)
	var c := await _measure()
	toggle.call(true)
	print("CPUSPLIT phase=%s cpu_ms=%.2f saved_ms=%.2f" % [name, c, base - c])
	await Boot.frames(self, 20)


func _measure() -> float:
	await Boot.frames(self, 10)
	var c0 := _main_cpu_ms()
	var n := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < HOLD_S * 1000.0:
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
