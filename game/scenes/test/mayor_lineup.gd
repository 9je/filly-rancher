extends SceneTree
## Mayor Mare stand-in candidates (2026-12-20 intro): each donor recolored to her canon colors,
## in a row, lit, one PNG. Run: gpu_run.sh mayor "<out>/lineup.png" -s res://scenes/test/mayor_lineup.gd -- --out=<dir>
const NpcScript := preload("res://actors/npc/npc.gd")
var out := "/tmp/mayor"
var donors := ["cheerilee", "carrottop", "redheart", "milkyway", "berrypunch", "bonbon"]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--donors="):
			donors = Array(a.substr(9).split(","))
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	root.get_window().size = Vector2i(1600, 700)
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.6, 0.75, 0.9)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	w.add_child(sun)
	var path := "res://data/characters/mayor.tres"
	for i in donors.size():
		var d: CharacterDef = (load(path) as CharacterDef).duplicate() if ResourceLoader.exists(path) else CharacterDef.new()
		d.look = d.look.duplicate()
		d.look["donor"] = donors[i]
		var n: Npc = NpcScript.new()
		w.add_child(n)
		n.position = Vector3(-((donors.size() - 1) * 1.6) * 0.5 + i * 1.6, 0, 0)
		n.setup(d)
		n.set_physics_process(false)
		n.rotation.y = 0.0
		var vis := n.get_node(^"Visuals") as Node3D
		vis.rotation.y = deg_to_rad(150.0)
		var lbl := Label3D.new()
		lbl.text = donors[i]
		lbl.position = Vector3(0, 2.3, 0)
		lbl.font_size = 48
		n.add_child(lbl)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.position = Vector3(0, 1.4, 6.0)
	cam.fov = 50
	cam.look_at(Vector3(0, 1.0, 0))
	cam.current = true
	for k in 40:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out.path_join("lineup.png"))
	# Close-ups of each face.
	for i in donors.size():
		var x := -((donors.size() - 1) * 1.6) * 0.5 + i * 1.6
		cam.position = Vector3(x - 0.9, 1.6, 1.4)
		cam.fov = 40
		cam.look_at(Vector3(x, 1.25, 0))
		for k in 4:
			await process_frame
		root.get_viewport().get_texture().get_image().save_png(out.path_join("face_%s.png" % donors[i]))
	print("MAYOR_OK")
	quit()
