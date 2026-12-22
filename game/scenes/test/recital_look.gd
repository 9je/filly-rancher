extends SceneTree
## Octavia at her cello and the recital's props on a plain lawn, from a few sides.
##   -- --out=<abs dir>    RECLOOK_DONE
const Cellist := preload("res://world/cellist.gd")
const GameProps := preload("res://world/game_props.gd")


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
	sun.rotation_degrees = Vector3(-45, 150, 0)
	sun.shadow_enabled = true
	w.add_child(sun)
	var lawn := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.72, 0.25)
	pm.material = m
	lawn.mesh = pm
	w.add_child(lawn)
	var shell := GameProps.make(&"band_shell")
	w.add_child(shell)
	var c := Cellist.new()
	w.add_child(c)
	c.position = Vector3(0, 0.4, 0)
	c.rotation.y = PI
	c.build()
	for i in 3:
		var ch := GameProps.make(&"recital_chair")
		w.add_child(ch)
		ch.position = Vector3(-1.2 + i * 1.2, 0, 5.0)
		ch.rotation.y = PI
		GameProps.tint(ch.get_node(^"Bow") as Node3D, [Color(0.98, 0.7, 0.85), Color(0.4, 0.7, 0.95), Color(0.55, 0.3, 0.75)][i])
		GameProps.tint(ch.get_node(^"Cushion") as Node3D, [Color(1.0, 0.95, 0.6), Color(0.95, 0.6, 0.3), Color(0.95, 0.95, 1.0)][i])
	var page := GameProps.make(&"score_page")
	w.add_child(page)
	page.position = Vector3(2.4, 1.2, 3.4)
	var cam := Camera3D.new()
	cam.fov = 40.0
	w.add_child(cam)
	cam.current = true
	var n := 0
	for s: Array in [[Vector3(0, 1.8, 8.5), Vector3(0, 1.5, 0), false], [Vector3(1.6, 1.7, 3.2), Vector3(0, 1.2, 0), false], [Vector3(0.4, 1.7, 4.2), Vector3(0, 1.4, 0), true],
			[Vector3(-3.2, 1.7, 2.0), Vector3(0, 1.3, 0), true], [Vector3(2.8, 1.8, 1.8), Vector3(0, 1.3, 0), true], [Vector3(2.8, 1.8, 1.8), Vector3(0, 1.3, 0), true],
			[Vector3(-6, 2.5, -6), Vector3(0, 1.4, 0), true], [Vector3(1.4, 1.2, 7.4), Vector3(0.6, 0.8, 5.0), true], [Vector3(-1.0, 1.4, 1.0), Vector3(0.4, 0.9, 5.0), true]]:
		c.play(s[2])
		cam.look_at_from_position(s[0], s[1])
		for i in 45:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("%04d.jpg" % n), 0.9)
		n += 1
	print("RECLOOK_DONE")
	quit()
