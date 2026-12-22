extends SceneTree
## The props of Derpy's round on a plain lawn, from the front, the side and close.
##   -- --out=<abs dir>    MAILLOOK_DONE
const GameProps := preload("res://world/game_props.gd")
const Post := preload("res://world/mail_paper.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.75, 0.95)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.85)
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	sun.shadow_enabled = true
	w.add_child(sun)
	for e: Array in [[Vector3(60, 0.1, 60), Vector3(0, -0.05, 0), Color(0.5, 0.72, 0.25)], [Vector3(6, 3, 0.2), Vector3(0, 1.5, -0.1), Color(0.8, 0.8, 0.86)]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = e[0]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = e[2]
		b.material = mat
		m.mesh = b
		w.add_child(m)
		m.position = e[1]
	for e: Array in [[&"mail_slot", Vector3(-0.3, 1.1, 0)], [&"derpy_dent", Vector3(1.0, 1.1, 0)], [&"derpy_bump", Vector3(-1.9, 1.1, 0)], [&"mail_sack", Vector3(0.1, 0, 1.1)],
			[&"street_box", Vector3(-1.5, 0, 1.4)], [&"muffin", Vector3(0.8, 0, 1.6)]]:
		var n := GameProps.make(e[0])
		w.add_child(n)
		n.position = e[1]
		if e[0] == &"derpy_bump":
			GameProps.tint(n, Color(0.8, 0.8, 0.86))
	var all: Array = [["bdc3d0", "f9f9ba"], ["edb5cb", "eb458b"], ["102030", "405060"], ["fdf5a9", "f7b9d4"]]
	for i in 4:
		var n := Post.envelope(all[i], i != 2)
		w.add_child(n)
		n.position = Vector3(1.4 + 0.55 * (i % 2), 0.4 + 0.4 * (i / 2), 1.6)
		n.rotation.y = 0.2
	var back := Post.envelope(all[0], true)
	w.add_child(back)
	back.position = Vector3(1.4, 1.25, 1.6)
	back.rotation.y = PI
	var cam := Camera3D.new()
	cam.fov = 40.0
	w.add_child(cam)
	cam.current = true
	var n := 0
	for s: Array in [[Vector3(0, 1.5, 6.6), Vector3(0, 1.1, 0)], [Vector3(5.0, 1.6, 2.6), Vector3(0, 1.0, 0.6)], [Vector3(-5.0, 1.6, 2.6), Vector3(0, 1.0, 0.6)], [Vector3(1.7, 0.9, 3.6), Vector3(1.7, 0.75, 1.6)],
			[Vector3(-0.1, 1.2, 1.6), Vector3(-0.3, 1.1, 0)], [Vector3(1.0, 1.2, 3.0), Vector3(0.4, 1.1, 0)]]:
		cam.look_at_from_position(s[0], s[1])
		for i in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("%04d.jpg" % n), 0.9)
		n += 1
	print("MAILLOOK_DONE")
	quit()
