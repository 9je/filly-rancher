extends SceneTree
## WHAT EACH PRESET LOOKS LIKE AND HOW MUCH IT DRAWS, at a few places of the valley. On the GPU.
##   -s res://scenes/test/quality_look.gd -- --frames=<abs dir> [--every=..]     QLOOK .. lines, then QLOOK_DONE
## Draws, triangles, objects and memory are the same however busy the PC is; the milliseconds only count when it runs alone.
const Boot := preload("res://scenes/test/ps_boot.gd")
const Shot := preload("res://scenes/test/shot_image.gd")
## Where, and seconds into the day.
const SPOTS := [["start", Vector2.INF, 400.0], ["herd", Vector2(1, 0), 500.0], ["night", Vector2.INF, 1050.0]]
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	await _wait(240)
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var player := ranch.get("player") as Node3D
	var first := player.global_position
	var marks: Array = (ranch.get("spawner") as Node).call("get_markers")
	var st: Settings = ranch.get("_settings")
	st.quality_auto = false
	var n := 0
	for spot: Array in SPOTS:
		(ranch.get("_world") as Object).call("set_elapsed", spot[2])
		player.global_position = first if spot[1] == Vector2.INF else (marks[0] as Node3D).global_position + Vector3(6, 1.5, 6)
		await _wait(120)
		Cinematic.shared(self).skip()
		for q in [2, 1, 0, -1]:
			st.quality = q
			st.apply_graphics(root, false)
			await _wait(90)
			var gpu := PackedFloat32Array()
			var cpu := PackedFloat32Array()
			for i in 60:
				await process_frame
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
			gpu.sort()
			cpu.sort()
			print("QLOOK %-6s %-7s draws=%d tris=%dk objects=%d vram=%dMB scale=%.2f gpu=%.2f cpu=%.2f" % [spot[0], Settings.quality_name(q),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
				Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
				root.scaling_3d_scale, gpu[30], cpu[30]])
			if out != "":
				await Shot.drawn()
				Shot.of(root).save_jpg("%s/f_%04d.jpg" % [out, n], 0.92)
			n += 1
	print("QLOOK_DONE")
	quit()
