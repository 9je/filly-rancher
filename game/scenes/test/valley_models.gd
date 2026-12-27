extends SceneTree
## THE MODELS OF THE PLACES BETWEEN THE PLACES (props_valley.py), up close, a pony's height beside each.
##   look.sh valley_models valley_models VMODELS_DONE 12 --only=vp_steven,vp_tom:120 (name:turn in degrees)
const GameProps := preload("res://world/game_props.gd")
const Shot := preload("res://scenes/test/shot_image.gd")
var out := ""
var only: PackedStringArray = []
var born := Time.get_ticks_msec()


func _process(_d: float) -> bool:
	if Time.get_ticks_msec() - born > 180000:
		print("VMODELS_FAIL watchdog")
		quit(1)
	return false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
		elif a.begins_with("--only="):
			only = a.substr(7).split(",")
	_run.call_deferred()


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.74, 0.9)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.9)
	e.ambient_light_energy = 0.42
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	world.add_child(sun)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(80, 80)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.52, 0.74, 0.30)
	floor_.material_override = fm
	world.add_child(floor_)
	var tall := MeshInstance3D.new()
	tall.mesh = CapsuleMesh.new()
	(tall.mesh as CapsuleMesh).height = 1.9
	(tall.mesh as CapsuleMesh).radius = 0.3
	world.add_child(tall)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.fov = 38.0
	cam.current = true
	var k := 0
	for id in only:
		var n: Node3D = GameProps.make(StringName(id.get_slice(":", 0)))
		world.add_child(n)
		GameProps.tint(n, Color(0.95, 0.45, 0.7))
		n.rotation_degrees.y = float(id.get_slice(":", 1)) if id.contains(":") else 25.0
		var box := AABB()
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if mi.name == "Hit":
				mi.hide()
				continue
			var b := mi.global_transform * mi.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
		var r := maxf(box.size.length() * 0.5, 0.3)
		tall.position = Vector3(box.position.x - 0.6, 0.95, box.get_center().z)
		floor_.visible = box.position.y > -1.0
		cam.position = box.get_center() + Vector3(0, 0.34, 1.0).normalized() * r * 3.1
		cam.look_at(box.get_center())
		for i in 8:
			await process_frame
		var img := Shot.of(root)
		img.resize(960, 540)
		img.save_jpg(out.path_join("f_%04d.jpg" % k), 0.9)
		print("MODEL %d %s %s" % [k, id, box.size])
		k += 1
		n.queue_free()
		await process_frame
	print("VMODELS_DONE")
	quit()
