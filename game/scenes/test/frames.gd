extends RefCounted
## A picture of whatever a probe is doing, every so often:   -- --frames=<abs dir> [--every=1.0] (seconds)
## One line in the probe's _run: (load("res://scenes/test/frames.gd") as Script).call("on", self)


static func on(tree: SceneTree) -> void:
	var out := ""
	var every := 1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
		elif a.begins_with("--every="):
			every = float(a.substr(8))
	if out == "" or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(out)
	var n := [0, 0]
	var snap := func() -> void:
		n[0] += 1
		if n[0] % int(every * 60.0) == 0:
			var img := tree.root.get_texture().get_image()
			img.resize(960, 540, Image.INTERPOLATE_BILINEAR)
			img.save_jpg("%s/f_%04d.jpg" % [out, n[1]], 0.88)
			n[1] += 1
	RenderingServer.frame_post_draw.connect(snap)
	# Let go before the engine shuts down: scripts are torn down before the RenderingServer, and
	# a lambda it still holds is then freed through a null pointer (signal 11 at every exit).
	tree.root.tree_exiting.connect(func() -> void: RenderingServer.frame_post_draw.disconnect(snap))
