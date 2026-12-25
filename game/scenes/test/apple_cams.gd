extends SceneTree
## Pictures of the game from free cameras.
##   -- --out=<abs> [--apple] [--hour=0.4] --cams=name:x,y,z,lx,ly,lz[,fov];...   APC_DONE
## With --apple the places are in Appleloosa's own measure and its town is built.
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var numbered := false
	var shot := 0
	var cams := ""
	var apple := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--frames="): # (scratchpad/look.sh)
			out = a.substr(9)
			numbered = true
		elif a.begins_with("--cams="):
			cams = a.substr(7)
		apple = apple or a == "--apple"
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	await create_timer(1.0).timeout
	var o := Vector3.ZERO
	if apple:
		var town: Node3D = ranch.call("appleloosa")
		town.call("show_for_probe")
		o = town.get("o")
	elif OS.get_cmdline_user_args().has("--halt"):
		var town: Node3D = ranch.call("appleloosa")
		town.set("force_open", true)
		town.call("tick", 0, 0)
	(ranch.get("player") as Node3D).visible = false
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.far = 900.0
	root.add_child(cam)
	cam.current = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hour="):
			ranch.call("appleloosa").set("hour", a.substr(7).to_float())
	for row in cams.split(";", false):
		var id := row.get_slice(":", 0)
		var v := row.get_slice(":", 1).split_floats(",")
		var from := Vector3(v[0], v[1], v[2])
		var to := Vector3(v[3], v[4], v[5])
		if not apple:
			from.y += float(ranch.get("rnl_world").call("surface_at", from.x, from.z))
			to.y += float(ranch.get("rnl_world").call("surface_at", to.x, to.z))
		if apple:
			ranch.call("appleloosa").call("on_line", id.begins_with("line"))
			if id.begins_with("line"):
				from += Vector3(0, 0, -600)
				to += Vector3(0, 0, -600)
		cam.fov = v[6] if v.size() > 6 else 55.0
		cam.current = true
		cam.global_position = o + from
		cam.look_at(o + to, Vector3.UP if absf((to - from).normalized().y) < 0.98 else Vector3.FORWARD)
		for i in 20:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(960, 540)
		img.save_jpg(out.path_join(("f_%04d" % shot if numbered else id) + ".jpg"), 0.9)
		shot += 1
		print("APC %s draws=%d" % [id, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	print("APC_DONE")
	quit()
