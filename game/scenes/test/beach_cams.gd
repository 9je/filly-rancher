extends SceneTree
## PICTURES FROM ANYWHERE, for the beach (world/tide_beach.gd) and the river's end in the valley.
##   -- --out=<abs dir> --cams="name:x,y,z:x,y,z[:fov][:px,pz,yaw];..."   BCAMS_DONE
## y is over the ground there. fov 0: straight down, y the height of the picture in meters.
## --beach: the numbers are the beach's own (x along it, z out to sea), and it is put up first.
## --tide=0..1 holds the water; so does a sixth field, for one picture.
const WorldStateScript := preload("res://systems/world_state.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var out := String(a.out)
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(ranch.get("_world") as Object).call("pin", int(a.get("phase", WorldStateScript.Phase.DAY)), WorldStateScript.Weather.CLEAR)
	(ranch.get("sky_rig") as Node).call("apply_immediately", ranch.get("_world"))
	(ranch.get_node(^"HUD") as CanvasLayer).visible = false
	if a.has("dread"):
		(ranch.get("world_tone") as WorldTone).snap(String(a.dread).to_float())
		ranch.set("_dread_pinned", true)
	var player: Node3D = ranch.get("player")
	var rnl: Object = ranch.get("rnl_world")
	var base := Vector3.ZERO
	if a.has("beach"):
		var b: Node3D = ranch.call("tide_beach")
		b.call("show_for_probe")
		base = b.get("o")
		b.get("tide").set("gentle", true)
		if a.has("tide"):
			b.get("tide").set("hold", String(a.tide).to_float())
		if a.has("wall"):
			var wl := _v(a.wall)
			b.get("tide").set("wall_z", wl.x)
			b.get("tide").set("wall_h", wl.y)
			b.get("tide").set("wall_level", wl.z)
		if a.has("flags"):
			for f in String(a.flags).split(","):
				(b.get("story") as Node).call("set_flag", f)
			(b.get("story") as Node).call("lay")
	if a.has("run"):
		for f in String(a.run).split(","):
			await create_timer(f.to_float()).timeout
	var cam := Camera3D.new()
	cam.far = 1500.0
	root.add_child(cam)
	for c in String(a.cams).split(";", false):
		var p := c.split(":")
		var f := _v(p[1])
		var l := _v(p[2])
		var fov := p[3].to_float() if p.size() > 3 else 50.0
		if p.size() > 4:
			var q := _v(p[4])
			var at := base + (Vector3(q.y, 0, -q.x) if a.has("beach") else Vector3(q.x, 0, q.y))
			at.y = float(rnl.call("height_at", at.x, at.z)) + 0.1
			ranch.call("_place_player", at, deg_to_rad(q.z - (90.0 if a.has("beach") else 0.0)))
		var from := base + (Vector3(f.z, 0, -f.x) if a.has("beach") else Vector3(f.x, 0, f.z))
		var look := base + (Vector3(l.z, 0, -l.x) if a.has("beach") else Vector3(l.x, 0, l.z))
		if p.size() > 5:
			ranch.call("tide_beach").get("tide").set("hold", p[5].to_float())
		if fov <= 0.0:
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = f.y
			from.y = 200.0
			cam.global_position = from
			cam.rotation_degrees = Vector3(-90, 0, 0)
		else:
			cam.projection = Camera3D.PROJECTION_PERSPECTIVE
			from.y = float(rnl.call("surface_at", from.x, from.z)) + f.y
			look.y = float(rnl.call("surface_at", look.x, look.z)) + l.y
			cam.fov = fov
			cam.global_position = from
			cam.look_at(look)
		cam.make_current()
		for i in 24:
			await process_frame
			cam.make_current()
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_jpg(out.path_join(p[0] + ".jpg"), 0.9)
		print("SHOT %s draws=%d ground=%.2f" % [p[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), float(rnl.call("surface_at", from.x, from.z))])
	FileAccess.open(out.path_join("done.txt"), FileAccess.WRITE).store_string("ok")
	print("BCAMS_DONE")
	quit()


static func _v(s: String) -> Vector3:
	var n := s.split_floats(",")
	return Vector3(n[0], n[1], n[2] if n.size() > 2 else 0.0)
