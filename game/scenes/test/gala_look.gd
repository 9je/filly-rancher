extends SceneTree
## Stills for the gala: --out=<abs> --shots=<fx,fy,fz,tx,ty,tz,fov;...> [--room=court|hall|...] (the palace's own measure; the valley's without a room), --hour=<elapsed>
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var shots := ""
	var room := ""
	var hour := 6 * 1200.0 + 690.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--shots="): shots = a.substr(8)
		elif a.begins_with("--room="): room = a.substr(7)
		elif a.begins_with("--hour="): hour = a.substr(7).to_float()
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(ranch.get("_world") as Object).call("set_elapsed", hour)
	var place: Node3D = ranch.call("canterlot")
	var tale: Node3D = place.get("story")
	tale.call("tick", 2, 6)
	await create_timer(2.5).timeout
	var o := Vector3.ZERO
	if room != "":
		o = place.get("O")
		tale.call("_over_there")
		place.call("go", StringName(room))
		if room != "court":
			tale.call("_fill_" + room)
	(ranch.get("player") as Node3D).visible = false
	(ranch.get_node(^"HUD") as CanvasLayer).visible = false
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.far = 1500.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var i := 0
	for s in shots.split(";", false):
		var v := s.split_floats(",")
		var from := o + Vector3(v[0], v[1], v[2])
		var to := o + Vector3(v[3], v[4], v[5])
		if room == "":
			from.y += float((ranch.get("rnl_world") as Object).call("surface_at", from.x, from.z))
			to.y += float((ranch.get("rnl_world") as Object).call("surface_at", to.x, to.z))
		cam.global_position = from
		cam.look_at(to, Vector3.UP if absf((to - from).normalized().y) < 0.98 else Vector3.FORWARD)
		cam.fov = v[6]
		cam.make_current()
		for k in 12:
			await process_frame
			if cam.is_current() == false:
				cam.make_current()
		await create_timer(0.7).timeout
		var img := root.get_texture().get_image()
		img.save_jpg(out.path_join("f_%04d.jpg" % i), 0.9)
		print("LOOK %d draws %d" % [i, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		i += 1
	print("GALA_DONE")
	quit()
