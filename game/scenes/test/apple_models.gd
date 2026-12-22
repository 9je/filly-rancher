extends SceneTree
## Appleloosa's models on a bare floor beside a pony, one picture each.
##   -- --out=<abs> --ids=a,b[@yaw],...   APM_DONE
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
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 0.7
	sun.shadow_enabled = true
	w.add_child(sun)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.98, 0.78, 0.55)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(1.0, 0.85, 0.75)
	we.environment.ambient_light_energy = 0.35
	w.add_child(we)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	floor.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.82, 0.52, 0.32)
	floor.material_override = ToonStyler.to_toon(fm, ToonStyler.PRESETS[&"prop"])
	w.add_child(floor)
	var her := StageActor.spawn(w, &"braeburn", Vector3.ZERO)
	var cam := Camera3D.new()
	cam.fov = 40.0
	w.add_child(cam)
	cam.current = true
	for row in ids:
		var id := row.get_slice("@", 0)
		var yaw := float(row.get_slice("@", 1)) if "@" in row else 0.0
		var n := GameProps.make(StringName(id))
		w.add_child(n)
		n.rotation.y = deg_to_rad(yaw)
		var box := AABB()
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if mi.name == "Hit":
				mi.visible = false
				continue
			var b := mi.global_transform * mi.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
		her.global_position = Vector3(box.end.x + 0.9, 0, box.end.z + 0.3)
		her.set_yaw(180)
		var c := box.get_center()
		var r := box.size.length() * 0.5 + 0.8
		cam.global_position = c + Vector3(0.45, 0.28, 1.0).normalized() * r * 2.75
		cam.look_at(c)
		for i in 8:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(960, 540)
		img.save_jpg(out.path_join(row.replace("@", "_") + ".jpg"), 0.92)
		n.queue_free()
	print("APM_DONE")
	quit()


const GameProps := preload("res://world/game_props.gd")
