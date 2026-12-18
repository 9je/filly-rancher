extends SceneTree
## Render of the F9 tuning panel over a sky and a meadow, two rows moved off default.
##   godot --path game -s res://scenes/test/tuning_shot.gd -- --out=/abs/dir
const TuningScript := preload("res://systems/tuning.gd")
const PanelScript := preload("res://ui/tuning_panel.gd")
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	root.get_window().size = Vector2i(1920, 1080)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = sky
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.62, 0.3)
	plane.material = mat
	ground.mesh = plane
	root.add_child(ground)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.global_position = Vector3(0, 1.6, 6)
	cam.look_at(Vector3(0, 1.0, -10), Vector3.UP)
	cam.current = true

	TuningScript.cfg_path = out.path_join("tuning_shot.cfg")
	TuningScript.forget()
	TuningScript.set_value(&"player.run_speed", 6.4)
	TuningScript.set_value(&"trust.fill_mult", 1.5)
	var panel: CanvasLayer = PanelScript.new()
	root.add_child(panel)
	panel.open()
	for i in 30:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join("tuning_panel.png"))
	print("SHOT_OK")
	quit(0)
