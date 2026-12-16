extends SceneTree
## Derpy flying, for judging the flight cycle in motion (cinema proof 2026-12-15).
## Run with the movie writer:
##   gpu_run.sh fly "<out>/f00000150.png" --write-movie <out>/f.png --fixed-fps 30 \
##       -s res://scenes/test/flight_clip.gd -- [--pony=derpyhooves] [--frames=150]
var pony_id := "derpyhooves"
var frames := 150
## --clip=<name>: stand her on the ground playing that clip instead of flying (a clip check).
var clip_name := ""
## --close: a tight tracking frame on her shoulders and mane. --wind=back,up tunes the flight wind.
var close := false
var wind := Vector2(-1, -1)
var cam: Camera3D
var holder: Node3D
var acting: PonyActing
var flight: PonyFlight


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pony="):
			pony_id = a.substr(7)
		elif a == "--close":
			close = true
		elif a.begins_with("--wind="):
			var w := a.substr(7).split(",")
			wind = Vector2(float(w[0]), float(w[1]))
		elif a.begins_with("--clip="):
			clip_name = a.substr(7)
		elif a.begins_with("--frames="):
			frames = int(a.substr(9))
	_run.call_deferred()


func _stage() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.42, 0.62, 0.92)
	sm.sky_horizon_color = Color(0.82, 0.88, 0.95)
	sm.ground_horizon_color = Color(0.7, 0.78, 0.6)
	sm.ground_bottom_color = Color(0.45, 0.6, 0.35)
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.78, 0.84, 0.95)
	e.ambient_light_energy = 0.32
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 4.5
	e.tonemap_exposure = 0.8
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.08
	e.adjustment_saturation = 1.3
	env.environment = e
	root.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, 35, 0)
	key.light_energy = 0.85
	key.shadow_enabled = true
	root.add_child(key)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.48, 0.66, 0.32)
	ground.material_override = gm
	root.add_child(ground)
	# Fence posts every 2 m so speed and height read.
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.55, 0.38, 0.22)
	for i in range(-15, 16):
		var post := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.07
		cm.height = 1.0
		post.mesh = cm
		post.material_override = post_mat
		post.position = Vector3(i * 2.0, 0.5, -2.5)
		root.add_child(post)
	cam = Camera3D.new()
	cam.fov = 40.0
	root.add_child(cam)
	cam.current = true


func _run() -> void:
	root.get_window().size = Vector2i(1280, 720)
	_stage()
	holder = Node3D.new()
	root.add_child(holder)
	var pony := PonyVisuals.build(load("res://data/ponies/%s.tres" % pony_id))
	holder.add_child(pony)
	ToonStyler.style(pony, &"pony", {})
	ToonStyler.cross_eyes(pony, StringName(pony_id))
	var ap := pony.find_children("*", "AnimationPlayer", true, false)
	if not ap.is_empty():
		(ap[0] as AnimationPlayer).play(&"idle")
	acting = PonyActing.attach(pony)
	flight = PonyFlight.attach(pony)
	await process_frame
	acting.express(&"happy", 0.0)
	if clip_name != "":
		(ap[0] as AnimationPlayer).play(StringName(clip_name))
		holder.rotation_degrees.y = -90.0
		for f in frames:
			cam.position = Vector3(0.3, 0.9, 3.4)
			cam.look_at(Vector3(0.3, 0.55, 0))
			await process_frame
		print("FLIGHT_CLIP_DONE")
		quit(0)
		return
	if wind.x >= 0.0:
		flight.wind = wind.x
		flight.wind_lift = wind.y
	flight.take_off(0.01)
	# She flies along +X; the rigs face -Z, so turn her a quarter.
	holder.rotation_degrees.y = -90.0
	var speed := 2.0
	for f in frames:
		var t := f / 30.0
		var x := -6.0 + t * speed
		var y := 1.7 + 0.12 * sin(t * 1.7)
		holder.position = Vector3(x, y, 0)
		# A slight nose-down lean into the flight.
		holder.rotation_degrees.z = 0.0
		if close:
			# Tight, a little above and behind her left shoulder, then her right.
			var zs := -1.0 if f < frames / 2 else 1.0
			cam.fov = 36.0
			cam.position = Vector3(x - 0.9, y + 1.75, 3.0 * zs)
			cam.look_at(Vector3(x + 0.05, y + 1.05, 0))
		elif f < frames / 2:
			# Side tracking shot, a touch below her.
			cam.position = Vector3(x + 0.4, 1.35, 5.2)
			cam.look_at(Vector3(x + 0.4, y + 0.35, 0))
		else:
			# Three-quarter front, closer, leading her.
			cam.position = Vector3(x + 3.0, y + 0.6, 2.6)
			cam.look_at(Vector3(x + 0.2, y + 0.45, 0))
		if f == 60:
			acting.express(&"grin")
		await process_frame
	print("FLIGHT_CLIP_DONE")
	quit(0)
