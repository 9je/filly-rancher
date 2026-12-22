extends SceneTree
## THE FIRST LIGHT OF A NEW GAME, SEVERAL WAYS (2026-12-22). From two spots by home at --at=<share of the
## dawn>, each setting photographed.   -- --out=<abs> [--phase=0] [--at=0.5]    DAWN_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const SPOTS := [[Vector3(-79, 0, 4), 300.0], [Vector3(-90, 0, 8), 200.0]]
var _o := {"out": "", "phase": "0", "at": "0.5", "only": "", "hills": "", "spot": "", "t": "", "ray": ""}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			_o[a.substr(2).get_slice("=", 0)] = a.substr(a.find("=") + 1)
	DirAccess.make_dir_recursive_absolute(_o.out)
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	var w: Object = ranch.get("_world")
	var start: float = [0.0, 120.0, 660.0, 780.0][int(_o.phase)]
	var length: float = [120.0, 540.0, 120.0, 420.0][int(_o.phase)]
	w.call("set_elapsed", start + length * float(_o.at))
	var sky: Node = ranch.get("sky_rig")
	sky.call("apply_immediately", w)
	sky.set_process(false)
	if _o.only == "asis":
		await _asis(ranch, w)
		return
	var sun: DirectionalLight3D = sky.get("_sun")
	# The ranch writes the sun every frame: it gets a stand-in, and the real one is ours.
	var dummy := DirectionalLight3D.new()
	dummy.visible = false
	sky.add_child(dummy)
	sky.set("_sun", dummy)
	for l: Light3D in ranch.find_children("*", "DirectionalLight3D", true, false):
		print("DAWN light %s visible=%s e=%.2f shadow=%s" % [l.get_path(), l.is_visible_in_tree(), l.light_energy, l.shadow_enabled])
	var player: Node3D = ranch.get("player")
	var rig: Node = (ranch.get("hunt").get("encounters") as Node).get("rig")
	print("DAWN sun rot=%s energy=%.2f shadow=%s op=%.2f max=%.0f" % [sun.rotation_degrees, sun.light_energy,
		sun.shadow_enabled, sun.shadow_opacity, sun.directional_shadow_max_distance])
	var rot := sun.rotation_degrees
	var env: Environment = (root.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	var now := {}
	RenderingServer.frame_pre_draw.connect(func() -> void:
		if now.is_empty():
			return
		sun.shadow_enabled = now.sh
		sun.rotation_degrees = now.rot
		sun.light_energy = now.e
		sun.light_color = now.c
		env.ambient_light_energy = now.a
		RenderingServer.global_shader_parameter_set(&"shade_air", now.air))
	var col := sun.light_color
	var air := Vector3(0.008, 0.008, 0.02)
	var warm := Color(1.0, 0.86, 0.66)
	var lift := Vector3(0.02, 0.02, 0.05)
	var sets := {"a_shadow_off": [rot, 0.85, col, 0.28, air, false],
		"b_az20": [Vector3(-32, 20, 0), 1.0, warm, 0.30, lift, true],
		"c_az-20": [Vector3(-32, -20, 0), 1.0, warm, 0.30, lift, true],
		"d_az130": [Vector3(-32, 130, 0), 1.0, warm, 0.30, lift, true]}
	for v: String in sets:
		var q: Array = sets[v]
		now.merge({"rot": q[0], "e": q[1], "c": q[2], "a": q[3], "air": q[4], "sh": q[5]}, true)
		for i in SPOTS.size():
			var p: Vector3 = SPOTS[i][0]
			p.y = float(ranch.get("terrain").call("height_at", p.x, p.z)) + 0.2
			player.global_position = p
			rig.call("reset_look", deg_to_rad(SPOTS[i][1]))
			await Boot.frames(self, 25)
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.resize(960, 540)
			img.save_jpg("%s/%s_%d.jpg" % [_o.out, v, i], 0.92)
	print("DAWN_DONE")
	quit()


## --only=asis: the game's own light, untouched, at four moments of the morning.
func _asis(ranch: Node, w: Object) -> void:
	(ranch.get("sky_rig") as Node).set_process(true)
	var player: Node3D = ranch.get("player")
	var rig: Node = (ranch.get("hunt").get("encounters") as Node).get("rig")
	var spots: Array = SPOTS if _o.hills == "" else [[Vector3(-31, 0, -85), 90.0], [Vector3(-56, 0, -48), 70.0],
		[Vector3(-80, 0, 20), 120.0], [Vector3(20, 0, -94), 10.0]]
	if _o.spot != "":
		spots = []
		for one: String in String(_o.spot).split(";"):
			var q := one.split(",")
			spots.append([Vector3(float(q[0]), 0, float(q[1])), float(q[2])])
	for at: float in (Array(_o.t.split_floats(",")) if _o.t != "" else ([0.5, 60.0, 115.0, 330.0] if _o.hills == "" else [100.0, 400.0])):
		w.call("set_elapsed", at)
		ranch.get("sky_rig").call("apply_immediately", w)
		for i in spots.size():
			var p: Vector3 = spots[i][0]
			p.y = float(ranch.get("terrain").call("height_at", p.x, p.z)) + 0.2
			player.global_position = p
			rig.call("reset_look", deg_to_rad(spots[i][1]))
			await Boot.frames(self, 25)
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.resize(960, 540)
			if _o.ray != "":
				# What is under this pixel (of 960x540)? Every mesh whose triangles the ray meets, near to far.
				var cam := root.get_camera_3d()
				var px := Vector2(float(_o.ray.get_slice(",", 0)), float(_o.ray.get_slice(",", 1))) * Vector2(root.size) / Vector2(960, 540)
				px *= root.get_visible_rect().size / Vector2(root.size)
				var from := cam.project_ray_origin(px)
				var dir := cam.project_ray_normal(px)
				var rows := []
				for id in RenderingServer.instances_cull_ray(from, from + dir * 900.0, cam.get_world_3d().scenario):
					# Batched props are only named with their box: their triangles are many copies.
					var mm := instance_from_id(id) as MultiMeshInstance3D
					if mm != null and mm.is_visible_in_tree() and mm.multimesh != null and mm.multimesh.mesh != null:
						for c in mm.multimesh.instance_count:
							var tb: AABB = mm.global_transform * mm.multimesh.get_instance_transform(c) * mm.multimesh.mesh.get_aabb()
							if tb.intersects_ray(from, dir) != null and tb.get_center().distance_to(from) < 90.0:
								print("DAWN batch %.0f m %s box=%s" % [tb.get_center().distance_to(from), mm.get_path(), tb])
						continue
					var g := instance_from_id(id) as MeshInstance3D
					if g == null or g.mesh == null or not g.is_visible_in_tree():
						continue
					var inv := g.global_transform.affine_inverse()
					var a := inv * from
					var d := (inv.basis * dir).normalized()
					var faces := g.mesh.get_faces()
					var best := INF
					for k in range(0, faces.size(), 3):
						var h: Variant = Geometry3D.ray_intersects_triangle(a, d, faces[k], faces[k + 1], faces[k + 2])
						if h != null:
							best = minf(best, (g.global_transform * (h as Vector3)).distance_to(from))
					if best < INF:
						rows.append([best, g])
				rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
				for r: Array in rows.slice(0, 7):
					var g: MeshInstance3D = r[1]
					var m := g.get_active_material(0)
					print("DAWN ray %.0f m %s box=%s mat=%s" % [r[0], g.get_path(), (g.global_transform * g.get_aabb()), g.mesh.surface_get_material(0).resource_name if g.mesh.surface_get_material(0) else str(m)])
			img.save_jpg("%s/m%03d_%d.jpg" % [_o.out, int(at), i], 0.92)
	print("DAWN_DONE")
	quit()
