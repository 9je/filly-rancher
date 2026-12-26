extends SceneTree
## Filly, mare and stallion of each kind on the pony maker's stand.   BODY_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
	var screen: Node = load("res://ui/creation_screen.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	screen.call("open", PlayerLook.new())
	screen.call("set_step", 0)
	var n := 0
	for race in [2, 0, 1]:
		screen.call("set_race", race)
		for body in [-1, 0, 1, 2]:
			screen.call("set_body", body)
			for i in 60:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/f_%04d.jpg" % [out, n], 0.9)
			n += 1
	print("BODY_DONE")
	quit()
