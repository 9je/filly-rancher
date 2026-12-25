extends SceneTree
## UNICORNS AT THEIR MAGIC, CLOSE: each with a thing in the air, by day and by night.
##   scratchpad/look.sh <tag> magic_look MAGIC_DONE 9 --frames=... [--ponies=a,b] ; it saves its own pictures into --frames
const HornGlow := preload("res://systems/horn_glow.gd")
const HOLDS := {"rarity": "cloth_bolt", "trixie": "magic_ball", "twilight": "tw_diary", "lyra": "lyre", "sweetiebelle": "note", "minuette": "lantern", "vinylscratch": "turntable"}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var o := {"ponies": "twilight,rarity,trixie,starlightglimmer,sweetiebelle,lyra,minuette,moondancer,vinylscratch,nightlight,shiningarmor,sunsetshimmer", "frames": ""}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	print("MAGIC_DONE %d" % await shoot(self, o.ponies, o.frames, 0))
	quit()


## In a little world of its own, so that magic_ranch.gd can do it in the valley's turn.
static func shoot(tree: SceneTree, ponies: String, dir: String, n: int) -> int:
	var view := SubViewport.new()
	view.size = Vector2i(1280, 720)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(view)
	var stage := Node3D.new()
	view.add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.tonemap_white = 4.5
	env.environment.tonemap_exposure = 0.75
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -30, 0)
	stage.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 26.0
	stage.add_child(cam)
	cam.make_current()
	for id: String in ponies.split(","):
		var a := StageActor.spawn(stage, StringName(id), Vector3.ZERO)
		var thing := (load("res://world/game_props.gd") as Script).call("make", StringName(HOLDS.get(id, "apple"))) as Node3D
		stage.add_child(thing)
		thing.global_position = Vector3(-0.95, 1.5, -0.75)
		thing.scale = Vector3.ONE * (0.6 if HOLDS.has(id) else 0.5)
		HornGlow.keep(a, stage, [thing])
		for i in 40:
			await tree.process_frame
		for night in [false, true]:
			env.environment.background_color = Color(0.07, 0.08, 0.2) if night else Color(0.62, 0.78, 0.6)
			env.environment.ambient_light_color = Color(0.4, 0.42, 0.8) if night else Color(0.9, 0.9, 1.0)
			env.environment.ambient_light_energy = 0.5 if night else 0.45
			sun.light_energy = 0.15 if night else 1.0
			var look := Vector3(-0.3, 1.72, -0.5)
			cam.look_at_from_position(look + Vector3(-2.1 if night else -1.2, 0.35, -3.4 if night else -3.9), look)
			if night:
				HornGlow.flare(a)
			for i in 9:
				await tree.process_frame
			if dir == "" or DisplayServer.get_name() == "headless":
				continue
			await RenderingServer.frame_post_draw
			var img := view.get_texture().get_image()
			img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
			img.save_jpg("%s/f_%04d.jpg" % [dir, n], 0.92)
			n += 1
		thing.queue_free()
		a.queue_free()
		await tree.process_frame
	view.queue_free()
	return n
