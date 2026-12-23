extends SceneTree
## Canterlot's models on a bare floor beside a pony; `id!Bone` puts it on her instead, `a+b+c` several.
##   -- --out=<abs> --ids=a,b[@yaw],...   GAM_DONE
const GameProps := preload("res://world/game_props.gd")
const Accessories := preload("res://systems/accessories.gd")
const RoyalScript := preload("res://world/gala_folk.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var ids := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--ids="):
			ids = a.substr(6).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	root.get_window().size = Vector2i(1280, 720)
	var w := Node3D.new()
	root.add_child(w)
	current_scene = w
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 38, 0)
	sun.light_color = Color(1.0, 0.94, 0.88)
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	w.add_child(sun)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.62, 0.52, 0.82)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.80, 0.74, 0.95)
	we.environment.ambient_light_energy = 0.28
	w.add_child(we)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	ground.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.72, 0.66, 0.84)
	ground.material_override = ToonStyler.to_toon(fm, ToonStyler.PRESETS[&"prop"])
	w.add_child(ground)
	var her := StageActor.spawn(w, &"rarity", Vector3.ZERO)
	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.far = 400.0
	w.add_child(cam)
	cam.current = true
	var k := 0
	for row in ids:
		var id := row.get_slice("@", 0)
		var yaw := float(row.get_slice("@", 1)) if "@" in row else 0.0
		var n: Node3D
		her.visible = not "!" in id
		if "!" in id:
			var who := id.get_slice("!", 0)
			n = Node3D.new()
			w.add_child(n)
			var body: Node3D = RoyalScript.make(who, n)
			for piece in id.get_slice("!", 1).split("+", false):
				RoyalScript.put_on(body, StringName(piece), Color("7a5fd0"))
			n.rotation.y = deg_to_rad(yaw)
		else:
			n = GameProps.make(StringName(id))
			w.add_child(n)
			n.rotation.y = deg_to_rad(yaw)
		var box := AABB()
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if "!" in id:
				box = AABB(Vector3(-0.8, 0, -1.0), Vector3(1.6, 2.0, 2.0) * (1.6 if id.begins_with("celestia") else 1.3 if id.begins_with("luna") else 1.0))
				break
			var b := mi.global_transform * mi.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
		ground.position.y = minf(0.0, box.position.y)
		her.global_position = Vector3(box.end.x + 0.9, ground.position.y, box.end.z + 0.3)
		her.set_yaw(180)
		var c := box.get_center()
		var r := box.size.length() * 0.5 + 0.4
		cam.global_position = c + Vector3(0.45, 0.28, 1.0).normalized() * r * 2.6
		cam.look_at(c)
		for i in 10:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(640, 360)
		img.save_jpg(out.path_join("m_%03d.jpg" % k), 0.92)
		print("GAM ", k, " ", row)
		k += 1
		n.queue_free()
	print("GAM_DONE")
	quit()
