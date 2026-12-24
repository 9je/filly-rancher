extends SceneTree
## THE GULL, LOOKED AT (world/gull.gd): the guide in the valley, led by a player who walks, stops and walks on; frames
## from beside it, and what its flight measures.   -- --out=<abs dir> [--start=x,z]   GULL_DONE
## --stage: close, on a plain sky: a beat, a turn, a landing, frame by frame. No ranch.
const GullScript := preload("res://world/gull.gd")
var out := ""
var cam: Camera3D
var a := {}


func _initialize() -> void:
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	out = a.out
	DirAccess.make_dir_recursive_absolute(out)
	(_stage if a.has("stage") else (_flock if a.has("flock") else _road)).call_deferred()


func _shot(n: String) -> void:
	if a.has("nopic"):
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))


func _done() -> void:
	print("GULL_DONE")
	FileAccess.open(out.path_join("done.txt"), FileAccess.WRITE).store_string("ok")
	quit()


func _stage() -> void:
	root.size = Vector2i(640, 480)
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.68, 0.9)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	w.add_child(sun)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	fl.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.68, 0.36)
	fl.material_override = m
	w.add_child(fl)
	cam = Camera3D.new()
	cam.fov = 40.0
	w.add_child(cam)
	cam.make_current()
	var g: Node3D = GullScript.new()
	w.add_child(g)
	g.call("setup", func(_x: float, _z: float) -> float: return 0.0, Callable(), 1.55)
	var hat := preload("res://world/game_props.gd").make(&"bch_hat")
	(g.call("head") as Node3D).add_child(hat)
	hat.position = Vector3(0, 0.196, -0.055)
	hat.scale = Vector3.ONE * 0.27
	hat.rotation.z = 0.15
	preload("res://world/game_props.gd").tint(hat, Color(0.95, 0.36, 0.42))
	g.call("start", Vector3(0, 4, 0), 0.0)
	var k := 0
	for i in 420:
		if i < 60:
			g.call("go", Vector3(0, 4, -60), 7.0)
		elif i < 190:
			g.call("wheel", Vector3(-3, 4, -10), 5.0, 6.0)
		elif i == 190:
			var f: Vector3 = g.get("vel")
			g.call("land", (g.global_position + f.normalized() * 6.0) * Vector3(1, 0, 1))
		elif i == 330:
			g.set("look", g.global_position + Vector3(3, 0, 3))
			g.call("call_out", "gull_3")
		elif i == 385:
			g.call("go", Vector3(0, 5, -80), 7.0)
		g.call("step", 1.0 / 30.0)
		var behind: Vector3 = (Vector3(2.3, 0.7, 1.6) if i < 60 else Vector3(1.2, 1.4, 3.4)) if i < 190 else Vector3(2.6, 0.9, -1.2)
		cam.global_position = g.global_position + Basis(Vector3.UP, g.rotation.y) * behind
		cam.global_position.y = maxf(cam.global_position.y, 0.4)
		cam.look_at(g.global_position + Vector3(0, 0.4, 0))
		await process_frame
		var want := i >= 20 and i < 34 and i % 1 == 0 or i >= 60 and i < 190 and i % 14 == 0 or i >= 192 and i < 262 and i % 5 == 0 or i >= 320 and i < 384 and i % 9 == 0 or i >= 386 and i < 400 and i % 2 == 0
		if want:
			await _shot("%s_%03d" % ["beat" if i < 60 else ("turn" if i < 190 else ("land" if i < 300 else ("stand" if i < 385 else "up"))), i])
			k += 1
	_done()


func _road() -> void:
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(ranch.get_node(^"HUD") as CanvasLayer).visible = false
	var player: CharacterBody3D = ranch.get("player")
	var rnl: Object = ranch.get("rnl_world")
	var beach: Node3D = ranch.call("tide_beach")
	var st: Node3D = beach.get("story")
	var xz := String(a.get("start", "30,-8")).split_floats(",")
	var nav := preload("res://world/pony_nav.gd")
	ranch.set_physics_process(false)
	ranch.set_process(false)
	for i in 600:
		if nav.is_ready():
			break
		await physics_frame
	var road: PackedVector3Array = nav.route(Vector3(xz[0], float(rnl.call("surface_at", xz[0], xz[1])), xz[1]), Vector3(124.0, 1.2, -4.4))
	print("GULL road %d ready %s" % [road.size(), nav.is_ready()])
	cam = Camera3D.new()
	cam.fov = 38.0
	root.add_child(cam)
	cam.make_current()
	player.set_physics_process(false)
	var at := road[0]
	var leg := 1
	var last := Vector3.INF
	var lv := Vector3.ZERO
	var worst := {"speed": 0.0, "jerk": 0.0, "turn": 0.0, "low": 9.0, "far": 0.0, "clipped": 0, "unseen": 0, "ticks": 0}
	var yaw := 0.0
	var states := ""
	for i in 1500:
		var t := i / 30.0
		var walk := t < 14.0 or t > 26.0
		if walk and leg < road.size():
			at = at.move_toward(Vector3(road[leg].x, at.y, road[leg].z), 4.6 / 30.0)
			if Vector2(at.x - road[leg].x, at.z - road[leg].z).length() < 0.1:
				leg += 1
		at.y = float(rnl.call("surface_at", at.x, at.z))
		player.global_position = at
		if i % 15 == 0:
			st.set("_day", 2)
			st.call("_call_her")
		st.call("_lead", 1.0 / 30.0)
		st.set_process(false)
		var g: Node3D = st.get("_guide")
		if g == null:
			await process_frame
			continue
		var v := (g.global_position - last) * 30.0 if last != Vector3.INF else Vector3.ZERO
		if last != Vector3.INF and i > 5:
			worst.speed = maxf(worst.speed, v.length())
			var j := (v - lv).length() * 30.0
			if j > 45.0:
				print("JERK %.0f t %.1f state %d" % [j, t, g.get("state")])
			worst.jerk = maxf(worst.jerk, j)
			worst.turn = maxf(worst.turn, absf(wrapf(g.global_rotation.y - yaw, -PI, PI)) * 30.0)
			worst.low = minf(worst.low, g.global_position.y - float(rnl.call("surface_at", g.global_position.x, g.global_position.z)))
			worst.far = maxf(worst.far, g.global_position.distance_to(at))
		var sp := cam.get_world_3d().direct_space_state
		var q := PhysicsShapeQueryParameters3D.new()
		var ball := SphereShape3D.new()
		ball.radius = 0.3
		q.shape = ball
		q.transform.origin = g.global_position + Vector3(0, 0.45, 0)
		q.collision_mask = 3
		worst.ticks += 1
		if not sp.intersect_shape(q, 1).is_empty():
			worst.clipped += 1
			print("CLIP t %.1f at %s" % [t, g.global_position.snapped(Vector3.ONE * 0.1)])
		if not sp.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 2.0, 0), g.global_position + Vector3(0, 0.6, 0), 3)).is_empty():
			worst.unseen += 1
		last = g.global_position
		lv = v
		yaw = g.global_rotation.y
		if i % 15 == 0:
			states += str(g.get("state"))
		var to := (g.global_position - at) * Vector3(1, 0, 1)
		cam.global_position = cam.global_position.lerp(at - to.normalized() * 2.2 + to.normalized().cross(Vector3.UP) * 1.3 + Vector3(0, 1.9, 0), 0.15) if i > 3 else at + Vector3(0, 2, 3)
		cam.look_at(g.global_position)
		await process_frame
		if i % 60 == 30:
			await _shot("road_%04d" % i)
	print("GULL states (0 fly 1 land 2 stand, two a second) ", states)
	print("GULL worst ", worst)
	_done()


## The shore's own nine, as the sea goes out, stays, and turns.
func _flock() -> void:
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(ranch.get_node(^"HUD") as CanvasLayer).visible = false
	var beach: Node3D = ranch.call("tide_beach")
	beach.call("show_for_probe")
	var tide: Node3D = beach.get("tide")
	tide.set_physics_process(false)
	beach.set("inside", true)
	cam = Camera3D.new()
	cam.fov = 45.0
	cam.far = 1500.0
	root.add_child(cam)
	ranch.call("_place_player", beach.call("at", -4.0, 40.0, 0.1), 0.0)
	var OUT: float = tide.get("OUT")
	var BARE: float = tide.get("BARE")
	tide.set("clock", OUT - 6.0)
	tide.set("level", tide.get("LOW_AT"))
	var log_ := ""
	for i in 1140:
		if i == 720:
			tide.set("clock", OUT + BARE - float(tide.get("WARN")) - 0.5)
		tide.call("_physics_process", 1.0 / 30.0)
		var gulls: Array = tide.get("gulls")
		if i % 60 == 0:
			var n := [0, 0, 0]
			for g in gulls:
				n[int((g.n as Node3D).get("state"))] += 1
			log_ += "%s " % str(n)
		cam.make_current()
		var one: Vector3 = (gulls[2].n as Node3D).global_position
		cam.global_position = (beach.call("at", -4.0, 44.0, 2.2) as Vector3).lerp(one, 0.35)
		cam.global_position.y = maxf(cam.global_position.y, (beach.call("at", -4.0, 44.0, 2.2) as Vector3).y)
		cam.look_at(one)
		await process_frame
		if i % 95 == 60:
			await _shot("flock_%04d" % i)
	print("GULL flock [fly, land, stand] every 2 s ", log_)
	_done()
