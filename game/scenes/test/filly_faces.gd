extends SceneTree
## The Crusaders' heads close up: one row a filly, one column a smile, without and with a filly's build.   FACES_DONE
const TRY := {
	"happy now": {&"MouthGrin": 0.55, &"DelightBrows": 0.5},
	"grin now": {&"MouthGrin": 1.0, &"Cheeks": 0.35, &"DelightBrows": 0.8},
	"grin, no brows": {&"MouthGrin": 1.0, &"Cheeks": 0.5},
	"grin, up": {&"MouthGrin": 0.8, &"Cheeks": 0.5, &"SurpriseBrows": 0.45},
	"curve, open": {&"MouthCurve": 1.0, &"JawOpen": 0.25, &"Cheeks": 0.5, &"SurpriseBrows": 0.35},
	"sing": {&"MouthO": 0.5, &"JawOpen": 0.4, &"SurpriseBrows": 0.6},
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
	root.size = Vector2i(1500, 800)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.8, 0.55)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.92, 0.9, 1.0)
	env.environment.ambient_light_energy = 0.4
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 150, 0)
	world.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 5.4
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.55, -20), Vector3(0, 0.55, 0))
	var n := 0
	for big in [false, true]:
		var all: Array[Node3D] = []
		var row := 0
		for id: String in ["applebloom", "sweetiebelle", "scootaloo"]:
			var col := 0
			for words: String in TRY:
				var b: Node3D = PonyVisuals.build(load("res://data/ponies/%s.tres" % id))
				world.add_child(b)
				b.position = Vector3(4.2 - col * 1.7, 1.75 - row * 1.8, 0)
				b.rotation.y = 0.45
				load("res://actors/pony/filly_build.gd").fit(b, big)
				var ap := b.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
				if ap != null and ap.has_animation(&"idle"):
					ap.play(&"idle")
				var act := PonyActing.attach(b)
				act.blinks = false
				act.set_weights(TRY[words], 0.05)
				all.append(b)
				col += 1
			row += 1
		for i in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/f_%04d.jpg" % [out, n], 0.92)
		n += 1
		for b in all:
			b.queue_free()
		await process_frame
	print("FACES_DONE")
	quit()
