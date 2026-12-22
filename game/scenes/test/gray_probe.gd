extends SceneTree
## THE VALLEY GOING GRAY (world/gray_valley.gd): the same three views at four stages.
##   -- --out=<abs>   GRP_DONE
const VIEWS := {"home": [Vector3(-58, 9, 26), Vector3(-90, 3, 0)], "town": [Vector3(-10, 14, 40), Vector3(-10, 3, -10)], "far": [Vector3(-70, 26, 70), Vector3(20, 6, -40)]}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var story: Object = ranch.get("_game_state").get("story")
	(ranch.get("_world") as Object).call("set_elapsed", 7.0 * 1200.0 + 420.0)
	story.call("set_var", "reveal_route", "steward")
	(ranch.get_node(^"HUD") as CanvasLayer).visible = false
	var g: Node = ranch.call("gray_valley")
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 60.0
	for n: int in [0, 1, 5, 14, 60]:
		story.call("set_var", "gray_sent", n)
		g.call("_show", g.call("want"))
		for id: String in VIEWS:
			var v: Array = VIEWS[id]
			cam.make_current()
			cam.look_at_from_position(v[0], v[1])
			for i in 45:
				await process_frame
			var img := root.get_texture().get_image()
			img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
			img.save_jpg(out.path_join("%02d_%s.jpg" % [n, id]), 0.9)
		print("GRP %d gone=%.2f fps=%d" % [n, g.get("shown"), Engine.get_frames_per_second()])
	print("GRP_DONE")
	quit()
