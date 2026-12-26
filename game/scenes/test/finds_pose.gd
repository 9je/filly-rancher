extends SceneTree
## Flutterbat (world/flutterbat.gd) standing still for her picture, on her bough with the bats: from in front, from the side, from
## behind, her head, her tail on the branch, a bat, and then open and hissing.  --frames=<abs dir>   POSE_DONE
const Finds := preload("res://world/show_finds.gd")
const Bat := preload("res://world/flutterbat.gd")
const GameProps := preload("res://world/game_props.gd")
var n := 0
var dir := ""
var cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _shot(from: Vector3, at: Vector3, fov := 40.0) -> void:
	cam.fov = fov
	cam.position = from
	cam.look_at(at)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % n), 0.9)
	n += 1


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			dir = a.substr(9)
	var stage := Node3D.new()
	root.add_child(stage)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("6b7fb8")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.7
	stage.add_child(we)
	var sun := DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation = Vector3(-0.8, 0.4, 0)
	cam = Camera3D.new()
	stage.add_child(cam)
	stage.add_child(GameProps.make(&"find_bough"))
	for i in 3:
		var b := GameProps.make(&"find_bat")
		stage.add_child(b)
		b.position = Finds.BATS[i]
		b.rotation.y = Finds.BAT_YAW[i]
		b.scale = Vector3.ONE * Finds.BAT_SIZE[i]
		var open := i == 2
		(b.find_child("Red*", true, false) as Node3D).visible = i > 0
		(b.find_child("Lids*", true, false) as Node3D).visible = i == 0
		(b.find_child("Wrap*", true, false) as Node3D).visible = not open
		for w: String in ["WingL*", "WingR*"]:
			(b.find_child(w, true, false) as Node3D).visible = open
	var her := StageActor.spawn(stage, &"fluttershy", Vector3.ZERO)
	Bat.dress(her)
	her.transform = Finds.hung_at(her, Finds.UNDER, Vector3(1.0, -0.06, 0.12), Finds.THICK)
	for i in 50:
		await process_frame
	var u := Finds.UNDER
	await _shot(u + Vector3(0.3, -0.9, 6.0), u + Vector3(0, -1.0, 0))
	await _shot(u + Vector3(1.0, -1.6, 3.2), u + Vector3(0, -1.3, 0), 60)
	await _shot(u + Vector3(4.2, -0.9, 1.0), u + Vector3(0, -1.2, 0))
	await _shot(u + Vector3(-1.5, -0.8, -4.0), u + Vector3(0, -1.2, 0))
	await _shot(u + Vector3(0.5, -1.7, 2.6), u + Vector3(0, -1.7, 0), 34)
	await _shot(u + Vector3(1.0, 0.4, 1.9), u + Vector3(0, -0.1, 0), 40)
	await _shot(Finds.BATS[1] + Vector3(0.6, -0.3, 2.4), Finds.BATS[1] + Vector3(0.35, -0.35, 0), 40)
	her.express(&"angry", 0.0)
	Bat.wings(her, 1.0, 0.0)
	await _shot(u + Vector3(0.3, -1.2, 5.0), u + Vector3(0, -1.2, 0), 46)
	await _shot(u + Vector3(0.5, -1.7, 2.6), u + Vector3(0, -1.7, 0), 34)
	Bat.wings(her, 0.5, 0.0)
	await _shot(u + Vector3(0.3, -1.2, 5.0), u + Vector3(0, -1.2, 0), 46)
	Bat.hang(her, 0.0)
	Bat.wings(her, 1.0, 0.0)
	her.position = Vector3(0, 0.4, 8)
	her.rotation = Vector3(0, PI, 0)
	for i in 40:
		await process_frame
	await _shot(Vector3(0.6, 1.6, 13.5), Vector3(0, 1.5, 8), 44)
	await _shot(Vector3(4.6, 1.9, 9.5), Vector3(0, 1.4, 8), 44)
	await _shot(Vector3(0.5, 2.0, 10.6), Vector3(0, 2.0, 8), 34)
	Bat.hiss(her)
	for i in 20:
		await process_frame
	await _shot(Vector3(0.5, 2.0, 10.6), Vector3(0, 2.0, 8), 34)
	print("POSE_DONE")
	quit(0)
