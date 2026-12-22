extends SceneTree
## WHERE COULD EACH GATE STAND? (2026-12-22) Every 6 degrees round each locked ring: is a 4 m wide way
## in free of props from 8 m outside to 7 m inside, dry and level? Plus each ring from above, its
## bearings numbered.   -- --out=<abs>    MAP <region> <bearing> ...   GATEMAP_DONE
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
	var space := (ranch as Node3D).get_world_3d().direct_space_state
	(ranch.get("player") as Node3D).global_position = Vector3(-100, 60, -100)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 66.0
	cam.far = 300.0
	root.add_child(cam)
	var terrain: Node = ranch.get("terrain")
	for f: RegionFence in ranch.call("get_region_fences"):
		var r := f.region()
		if r.permit_cost <= 0:
			continue
		var skip: Array[RID] = []
		for b in f.find_children("*", "StaticBody3D", true, false):
			skip.append((b as StaticBody3D).get_rid())
		var rows: Array[String] = []
		for k in 60:
			var deg := k * 6.0
			var dir := Vector3(cos(deg_to_rad(deg)), 0, -sin(deg_to_rad(deg)))
			var side := dir.cross(Vector3.UP)
			var c := Vector3(r.centre.x, 0, r.centre.y)
			var hits := 0
			var wet := 0
			var lo := 1e9
			var hi := -1e9
			var what := {}
			for step in 16:
				for s in [-1.3, 0.0, 1.3]:
					var p := c + dir * (f.ring_radius() + 8.0 - step) + side * float(s)
					var y := float(terrain.call("height_at", p.x, p.z))
					if Wade.depth_at(p.x, p.z) > 0.02:
						wet += 1
					lo = minf(lo, y)
					hi = maxf(hi, y)
					var q := PhysicsShapeQueryParameters3D.new()
					var sh := SphereShape3D.new()
					sh.radius = 0.55
					q.shape = sh
					q.transform = Transform3D(Basis(), Vector3(p.x, y + 1.25, p.z))
					q.collision_mask = 0xFFFFFFFF
					q.exclude = skip
					for h: Dictionary in space.intersect_shape(q, 4):
						if h.collider is StaticBody3D:
							hits += 1
							what[String((h.collider as Node).get_path()).get_file().left(24)] = true
			if hits + wet == 0:
				rows.append("%d(dy%.1f)" % [int(deg), hi - lo])
			elif hits + wet <= 3:
				rows.append("%d[hit%d wet%d dy%.1f %s]" % [int(deg), hits, wet, hi - lo, ",".join(what.keys())])
			if k % 5 == 0:
				var l := Label3D.new()
				l.text = str(int(deg))
				l.font_size = 260
				l.outline_size = 60
				l.no_depth_test = true
				l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				root.add_child(l)
				l.global_position = c + dir * f.ring_radius() + Vector3.UP * 9.0
		print("MAP %s centre=%s now=%.0f: %s" % [r.id, r.centre, r.gate_yaw_degrees, " ".join(rows)])
		cam.global_position = Vector3(r.centre.x, 120.0, r.centre.y)
		cam.rotation = Vector3(-PI / 2, 0, 0)
		cam.make_current()
		for i in 20:
			await process_frame
			cam.make_current()
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_jpg(out.path_join("%s.jpg" % r.id), 0.9)
	print("GATEMAP_DONE")
	quit()
