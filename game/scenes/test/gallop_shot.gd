extends SceneTree
## The gallop from the side, eight moments of one stride: as authored (top row of each pony) and
## with systems/gallop_stretch.gd (bottom). -s res://scenes/test/gallop_shot.gd -- --out=<dir>
const Visuals := preload("res://actors/pony/pony_visuals.gd")
const Stretch := preload("res://systems/gallop_stretch.gd")
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0].trim_prefix("--out=")
	var world := Node3D.new()
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	world.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.7, 0.82, 0.9)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.5
	world.add_child(env)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 8.6
	world.add_child(cam)
	cam.position = Vector3(0, 0.2, 10)
	cam.current = true
	var ids := [&"rainbowdash", &"lightningdust"]
	for p in ids.size():
		for row in 2:
			Stretch.enabled = row == 1
			for k in 8:
				var data: PonyData = load("res://data/ponies/%s.tres" % ids[p])
				var body := Visuals.build(data)
				world.add_child(body)
				body.position = Vector3(-6.6 + k * 1.9, 2.4 - (p * 2 + row) * 2.1, 0)
				body.rotation.y = -PI / 2.0
				var bar := MeshInstance3D.new()
				bar.mesh = BoxMesh.new()
				(bar.mesh as BoxMesh).size = Vector3(1.6, 0.02, 0.4)
				world.add_child(bar)
				bar.position = body.position - Vector3(0, 0.01, 0)
				var an := body.get_node(^"AnimationPlayer") as AnimationPlayer
				if row == 0:
					# A copy, so the stretch below does not reach this row.
					var lib := an.get_animation_library(&"").duplicate(true) as AnimationLibrary
					an.remove_animation_library(&"")
					an.add_animation_library(&"", lib)
				an.play(&"gallop")
				an.seek(an.current_animation_length * k / 8.0, true)
				an.pause()
	await Boot.frames(self, 20)
	await Boot.shot(self, out, "gallop")
	print("GALLOP_DONE")
	quit(0)
