extends SceneTree
## Where the pass to Ghastly Gorge could go: the valley from straight above, and its rim from the ground.
##   -- --out=<abs dir>     GSITE_DONE
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(ranch.get("_world") as Object).call("pin", 1, 0)
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.visible = false
	var cam := Camera3D.new()
	cam.far = 2000.0
	ranch.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.make_current()
	for q: Array in [["all", Vector2(5, -6), 290.0], ["n", Vector2(20, -112), 90.0], ["w", Vector2(-112, 40), 90.0], ["e", Vector2(120, -50), 90.0], ["ne", Vector2(100, -100), 90.0], ["sw", Vector2(-90, 95), 90.0], ["nw", Vector2(-50, -112), 90.0]]:
		cam.size = q[2]
		cam.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3((q[1] as Vector2).x, 180.0, (q[1] as Vector2).y))
		for i in 20:
			await process_frame
		await _shot("top_" + String(q[0]))
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 70.0
	var rnl: Object = ranch.get("rnl_world")
	for q: Array in [["n1", 10, -112, 10, -140], ["n2", 40, -112, 40, -140], ["n3", 60, -108, 66, -140], ["w1", -112, 46, -140, 46], ["w2", -112, 70, -140, 74], ["e1", 116, -50, 150, -50], ["e2", 118, -66, 150, -72], ["e3", 118, 30, 150, 30], ["e4", 118, 60, 150, 60], ["sw1", -90, 100, -100, 130], ["s1", -50, 100, -50, 130], ["s2", -20, 104, -20, 134]]:
		var y: float = rnl.call("height_at", q[1], q[2])
		cam.look_at_from_position(Vector3(q[1], y + 3.0, q[2]), Vector3(q[3], y + 5.0, q[4]))
		for i in 12:
			await process_frame
		await _shot("eye_" + String(q[0]))
		print("SITE %s ground %.2f" % [q[0], y])
	await _shot("zz_done")
	print("GSITE_DONE")
	quit()


func _shot(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(n + ".jpg"), 0.86)
