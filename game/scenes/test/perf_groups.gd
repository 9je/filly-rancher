extends SceneTree
## Which parts of the ranch carry the triangles and draw calls (2026-12-20 lag report): the
## player's view from the pens, each top-level group (and each child of the heaviest) hidden in
## turn. Prints PERFGRP lines.
const Boot := preload("res://scenes/test/ps_boot.gd")
var ranch: Node
var shot := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot = a.substr(7)
	_run.call_deferred()


func _info() -> Array:
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var g := 0.0
	for i in 40:
		await process_frame
		g += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), g / 40.0]


func _sweep(parent: Node, base: Array, depth: int) -> void:
	var heavy: Array = []
	for c in parent.get_children():
		if not (c is Node3D) or not (c as Node3D).visible:
			continue
		(c as Node3D).visible = false
		var r: Array = await _info()
		(c as Node3D).visible = true
		var dp := int(base[0]) - int(r[0])
		var dd := int(base[1]) - int(r[1])
		if dp > 200000 or dd > 40:
			print("PERFGRP %s%-30s prims=-%d draws=-%d gpu_ms=-%.2f" % ["  ".repeat(depth), c.name, dp, dd, base[2] - r[2]])
			if (dp > 1500000 or dd > 250) and depth < 3:
				heavy.append(c)
	for c in heavy:
		await _sweep(c, base, depth + 1)


func _run() -> void:
	ranch = await Boot.boot(self)
	root.get_window().size = Vector2i(1600, 900)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await Boot.frames(self, 150)
	var base: Array = await _info()
	print("PERFGRP base prims=%d draws=%d gpu_ms=%.2f" % base)
	# The shadow pass's share: the sun's shadows off.
	var sun: DirectionalLight3D = null
	for l in ranch.find_children("*", "DirectionalLight3D", true, false):
		if (l as Light3D).shadow_enabled and (l as Node3D).visible:
			sun = l
	if sun != null:
		sun.shadow_enabled = false
		var r: Array = await _info()
		sun.shadow_enabled = true
		print("PERFGRP sun_shadow(%s) prims=-%d draws=-%d gpu_ms=-%.2f" % [sun.name, int(base[0]) - int(r[0]), int(base[1]) - int(r[1]), base[2] - r[2]])
	await _sweep(ranch, base, 0)
	if shot != "":
		root.get_texture().get_image().save_png(shot)
	print("PERFGRP_DONE")
	quit(0)
