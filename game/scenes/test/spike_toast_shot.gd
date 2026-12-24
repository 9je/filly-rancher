extends SceneTree
## Spike's tips as the HUD draws them, at a text size: -- --out=/abs/dir --text=150
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--text="):
			MenuStyle.text_scale = float(a.substr(7)) / 100.0
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	root.get_window().size = Vector2i(1920, 1080)
	var hud: Node = load("res://ui/hud.tscn").instantiate()
	root.add_child(hud)
	for i in 10:
		await process_frame
	var tips := SpikeTips.GENERAL
	for i in [0, 1, 4]:
		hud.call("_show_toast", SpikeTips.line(tips[i][0], tips[i][1], tips[i][2]))
		for k in 25:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/tip%d.png" % [out, i])
	print("SPIKE_DONE")
	quit()
