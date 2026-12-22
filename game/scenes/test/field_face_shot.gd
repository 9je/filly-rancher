extends SceneTree
## PONIES' FACES OUT IN THE VALLEY, as you would meet them: stands you by each of the first wild
## ponies and shoots her at rest, laughing and sad, from in front.   --out=DIR --n=6
##   FIELD <id> <what> face=<worn> shapes=<on her mesh> weight=<largest>      FIELD_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var o := {"out": "", "n": "6"}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			o[a.substr(2).get_slice("=", 0)] = a.substr(a.find("=") + 1)
	DirAccess.make_dir_recursive_absolute(o.out)
	var ranch: Node = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	var player := (ranch.get("player") if ranch.get("player") != null else ranch.find_child("Player", true, false)) as Node3D
	var cam := Camera3D.new()
	cam.fov = 38.0
	root.add_child(cam)
	var i := 0
	for pony: Node3D in (ranch.get("spawner").get("_spawned") as Array).duplicate():
		if i >= int(o.n) or not is_instance_valid(pony) or pony.get("visuals") == null:
			continue
		pony.set("scene_hold", true)
		var vis := pony.get("visuals") as Node3D
		var fwd := -vis.global_basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		var side := fwd.cross(Vector3.UP)
		player.global_position = pony.global_position + fwd * 4.5 + side * 2.5 + Vector3.UP * 0.4
		var head := pony.global_position + Vector3.UP * 1.45 + fwd * 0.4
		cam.global_position = head + (fwd * 0.8 + side * 0.6).normalized() * 3.0 + Vector3.UP * 0.15
		cam.look_at(head)
		cam.make_current()
		for what: String in ["rest", "laugh", "sad"]:
			if what == "laugh":
				pony.call("show_face", &"laugh", 1.5)
			elif what == "sad":
				pony.call("show_face", &"sad", 1.5)
			await Boot.frames(self, 45 if what == "rest" else 20)
			cam.make_current()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%02d_%s.jpg" % [o.out, i, what])
			var shapes := 0
			var top := 0.0
			for mi: MeshInstance3D in vis.find_children("*", "MeshInstance3D", true, false):
				shapes = maxi(shapes, mi.get_blend_shape_count())
				for b in mi.get_blend_shape_count():
					top = maxf(top, mi.get_blend_shape_value(b))
			var act: Variant = pony.get("_acting")
			print("FIELD %s %s face=%s shapes=%d weight=%.2f" % [pony.name, what, act.face_name if act != null else "none", shapes, top])
		pony.set("scene_hold", false)
		i += 1
	FileAccess.open(o.out + "/done.txt", FileAccess.WRITE).store_string("x")
	print("FIELD_DONE")
	quit()
