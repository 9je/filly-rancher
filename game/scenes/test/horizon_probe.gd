extends SceneTree
## WHAT IS THAT ON THE HORIZON. From --at=x,z, eight looks round by day and by night, and for a
## night look (--yaw=deg, with --who; the world must hold still) which backdrop mesh, hidden, changes the middle-right of the picture.
##   -s res://scenes/test/horizon_probe.gd -- --out=<dir> --at=20,-94 --yaw=60 ; HORIZON_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
var args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func _img() -> Image:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _run() -> void:
	var out: String = args["out"]
	DirAccess.make_dir_recursive_absolute(out)
	var xy: PackedStringArray = String(args["at"]).split(",")
	var ranch: Node = await Boot.boot(self)
	for c in root.get_children():
		if c.has_method("skip") and c.has_method("play"):
			c.call("skip")
	(ranch.get_node(^"HUD") as CanvasLayer).visible = false
	var x := float(xy[0])
	var z := float(xy[1])
	var y := float(ranch.get("terrain").call("height_at", x, z))
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 4000.0
	ranch.add_child(cam)
	cam.global_position = Vector3(x, y + 2.2, z)
	cam.make_current()
	var world: Object = ranch.call("get_world_state")
	for phase in [1, 3]:
		world.call("pin", phase, WorldStateScript.Weather.CLEAR)
		await Boot.frames(self, 150)
		cam.make_current()
		for k in 8:
			cam.rotation = Vector3(deg_to_rad(4.0), TAU * k / 8.0, 0)
			var im := await _img()
			if args.has("only") and k not in [0, 1, 7]:
				continue
			im.resize(800, 450)
			im.save_jpg(out.path_join("p%d_%03d.jpg" % [phase, k * 45]))
	cam.rotation = Vector3(deg_to_rad(4.0), deg_to_rad(float(args.get("yaw", "45"))), 0)
	var base := await _img()
	base.save_jpg(out.path_join("base.jpg"))
	if not args.has("who"):
		print("HORIZON_DONE")
		quit(0)
		return
	for mi: MeshInstance3D in ranch.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or (mi.global_transform * mi.get_aabb()).get_longest_axis_size() < 60.0:
			continue
		mi.visible = false
		var im := await _img()
		mi.visible = true
		var n := 0
		for i in 400:
			var px := (i % 20) * base.get_width() / 20
			var py := (i / 20) * base.get_height() / 40
			var a := base.get_pixel(px, py)
			var b := im.get_pixel(px, py)
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.12:
				n += 1
		if n > 20:
			var m := mi.get_active_material(0)
			print("HORIZON %s covers %d%% mat=%s box=%s" % [mi.get_path(), n / 4, m.resource_name if m != null else "-", mi.global_transform * mi.get_aabb()])
	print("HORIZON_DONE")
	quit(0)
