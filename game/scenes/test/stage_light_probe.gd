extends SceneTree
## THE CREATOR'S STAGE SHOWS THE COLOURS YOU PICK (2026-12-21): for several coats and stage
## lights, the coat asked for and the coat on screen (the lit side of her barrel).
##   STAGE <light set> want (r, g, b) got (r, g, b)     STAGE_DONE
const COATS := [Color(0.80, 0.74, 0.92), Color(0.45, 0.62, 0.90), Color(0.90, 0.35, 0.40), Color(0.35, 0.30, 0.45)]
const SETS := {"now": [], "a": [0.0, 0.9, 0.6], "b": [0.5, 0.75, 0.5], "c": [0.0, 0.7, 0.5], "d": [0.0, 1.1, 0.6]}  # spot, key, ambient


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	root.get_window().size = Vector2i(1600, 900)
	var screen: Node = load("res://ui/creation_screen.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	screen.call("open", PlayerLook.new())
	for i in 30:
		await process_frame
	var vp: Node = screen.get_node(^"Layout/Stage/Viewport/SubViewport")
	var env: Environment = (vp.get_node(^"WorldEnvironment") as WorldEnvironment).environment
	var key: DirectionalLight3D = vp.get_node(^"DirectionalLight3D")
	var table: Node3D = screen.get("_turntable")
	for name: String in SETS:
		var s: Array = SETS[name]
		if not s.is_empty():
			(vp.find_children("*", "SpotLight3D", true, false)[0] as SpotLight3D).light_energy = s[0]
			key.light_energy = s[1]
			env.ambient_light_energy = s[2]
		for c: Color in COATS:
			screen.call("set_custom_colour", &"coat", c)
			for i in 14:
				table.rotation.y = 0.9
				await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			# Her barrel and neck, the brightest tenth left out (rims, shine).
			var px: Array[Color] = []
			for y in range(int(img.get_height() * 0.45), int(img.get_height() * 0.58), 6):
				for x in range(int(img.get_width() * 0.25), int(img.get_width() * 0.31), 6):
					px.append(img.get_pixel(x, y))
			px.sort_custom(func(p: Color, q: Color) -> bool: return p.get_luminance() < q.get_luminance())
			var got: Color = px[int(px.size() * 0.7)]
			print("STAGE %s want (%.2f, %.2f, %.2f) got (%.2f, %.2f, %.2f)" % [name, c.r, c.g, c.b, got.r, got.g, got.b])
			if c == COATS[1]:
				img.save_jpg(out.path_join(name + ".jpg"), 0.9)
	print("STAGE_DONE")
	quit(0)
