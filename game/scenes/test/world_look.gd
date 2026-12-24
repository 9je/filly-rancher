extends SceneTree
## PICTURES FROM WHERE A PONY'S LENS WOULD BE, one a view. Needs the GPU.
##   -- --views=<abs json: [{name, place, eye:[x,y,z], to:[x,y,z]}]> --out=<abs dir>     WORLD_LOOK_DONE
## "crawl": true in the first view: shadow_crawl.gd too, before it leaves the valley.
const Boot := preload("res://scenes/test/ps_boot.gd")
const Crawl := preload("res://scenes/test/shadow_crawl.gd")
const Flicker := preload("res://scenes/test/flicker_look.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var file := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--views="):
			file = a.substr(8)
	DirAccess.make_dir_recursive_absolute(out)
	var views: Array = JSON.parse_string(FileAccess.get_file_as_string(file))
	# (Write the valley's first: there is no way back to it from a far place here.)
	var ranch := await Boot.boot(self) as Node
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(ranch.get("_world") as Object).call("pin", 1, 0)
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 4000.0
	cam.fov = 60.0
	ranch.add_child(cam)
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	var at := "valley"
	for v: Dictionary in views:
		if v.get("place", "valley") != at:
			if at == "valley" and (views[0] as Dictionary).has("crawl"):
				await Crawl.measure(self, ranch, cam)
			at = v.place
			Flicker.go(ranch, at)
			await Boot.frames(self, 30)
		(ranch.get("player") as Node3D).visible = false
		var eye := Vector3(v.eye[0], v.eye[1], v.eye[2])
		cam.global_position = eye
		cam.look_at(Vector3(v.to[0], v.to[1], v.to[2]))
		cam.current = true
		await Boot.frames(self, 8)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		img.convert(Image.FORMAT_RGB8)
		img.save_jpg(out.path_join("v_%s.jpg" % v.name), 0.9)
		print("LOOKED %s" % v.name)
	print("WORLD_LOOK_DONE %d" % views.size())
	quit()
