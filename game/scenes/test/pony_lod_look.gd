extends SceneTree
## Ponies at 6, 12 and 22 m on Low (mesh LOD threshold 4 px): are the eyes and the outline still
## right with the LOD chains? --out=/abs/prefix ; with --no-baked-lods for the runtime-built ones.
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var ranch: Node = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	while Cinematic.shared(self).playing:
		await process_frame
	var st: Object = ranch.get("_settings")
	st.set("quality_auto", false)
	st.set("quality", 0)
	st.call("apply_graphics", root.get_viewport(), false)
	var spawner: Node = ranch.get("spawner")
	var cam := root.get_viewport().get_camera_3d()
	var shown: Array[Node3D] = []
	for d: float in [6.0, 12.0, 22.0]:
		for p in shown:
			p.queue_free()
		shown.clear()
		await Boot.frames(self, 5)
		cam = root.get_viewport().get_camera_3d()
		var fwd := -cam.global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		var side := fwd.cross(Vector3.UP)
		var i := 0
		for id: StringName in [&"octavia", &"vinylscratch", &"berrypunch", &"cheerilee", &"minuette", &"roseluck", &"lyra"]:
			if shown.size() >= 2:
				break
			if not ResourceLoader.exists("res://data/ponies/%s.tres" % String(id)):
				continue
			var data := load("res://data/ponies/%s.tres" % String(id)) as PonyData
			var at: Vector3 = ranch.call("_ground_point", cam.global_position + fwd * d + side * (i * 2.4 - 1.2) * d / 6.0)
			var g: Node3D = spawner.call("spawn_guest", data, {}, at, 0.0)
			if g != null:
				g.set(&"scene_hold", true)
				g.call("face", -fwd)
				shown.append(g)
				print("LODLOOK pony=%s at=%s" % [id, at])
			await Boot.frames(self, 90)
		root.get_viewport().get_texture().get_image().save_png("%s_%d.png" % [out, int(d)])
		print("LODLOOK d=%.0f saved" % d)
	print("LODLOOK_DONE")
	quit(0)
