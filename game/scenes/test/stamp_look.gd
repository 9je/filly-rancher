extends SceneTree
## The letters of Derpy's round (world/mail_paper.gd) close to: before the pictures are in, then those to
## named ponies, to strangers and wild ones, and what comes back. Prints what each picture cost.
##   -- --out=<abs dir>    STAMP <who> <steps in ms> worst frame <ms>    STAMP_DONE
const Post := preload("res://world/mail_paper.gd")
const Baker := preload("res://world/stamp_baker.gd")
const Recital := preload("res://world/recital.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	root.get_window().size = Vector2i(1600, 900)
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.62, 0.3)
	w.add_child(env)
	var cam := Camera3D.new()
	cam.fov = 40.0
	w.add_child(cam)
	cam.current = true
	cam.position = Vector3(0, 0, 1.08)
	var wild := {"v": 2, "donor": "minuette", "race": "unicorn", "coat": "f7d6e4", "mane": "58b8a8", "mane2": "e8f4a0", "eyes": "b84a78", "eye_shape": 1}
	var story := Story.new()
	story.set_var("sent_stock", {"f7d6e4 58b8a8": wild})
	Post.know(story)
	var sets: Array = [["pinkiepie", "rainbowdash", "berrypunch", "lyra"], ["fluttershy", "trixie", "octavia", "applejack"], ["scootaloo", "rarity", "twilight", "maudpie"]]
	var pages: Array = []
	for s: Array in sets:
		pages.append([s.map(func(id: String) -> Array: return Recital.COLORS[id]), false])
	pages.append([Post.STRANGERS.keys().map(func(k: String) -> Array: return Array(k.split(" "))), false])
	pages.append([[["f7d6e4", "58b8a8"], ["30406a", "e05050"], Post.DERPY, ["fffaf0", "202020"]], false])
	pages.append([pages[0][0], true])
	pages.append([[Post.DERPY, pages[1][0][0], ["f7d6e4", "58b8a8"], pages[2][0][1]], true])
	for k in pages.size():
		var held := Node3D.new()
		w.add_child(held)
		for i in 4:
			var n := Post.envelope(pages[k][0][i], pages[k][1])
			held.add_child(n)
			n.position = Vector3(-0.27 + 0.54 * (i % 2), 0.19 - 0.38 * (i / 2), 0)
			n.scale = Vector3.ONE * 1.1
		if k == 0:
			for i in 20:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(out.path_join("waiting.jpg"), 0.92)
		var worst := 0.0
		var was := Time.get_ticks_usec()
		var said := 0.0
		var end := Time.get_ticks_msec() + 30000
		while not Baker.idle() and Time.get_ticks_msec() < end:
			await process_frame
			worst = maxf(worst, (Time.get_ticks_usec() - was) / 1000.0)
			was = Time.get_ticks_usec()
			var c: Dictionary = Baker._shared.get("cost")
			if c.has("all_took") and float(c.all_took) != said:
				said = c.all_took
				print("STAMP page %d %s worst frame %.1f" % [k, c, worst])
				worst = 0.0
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("page%d.jpg" % k), 0.92)
		held.queue_free()
	print("STAMP_DONE")
	quit()
