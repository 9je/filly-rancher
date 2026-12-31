extends SceneTree
## THE DRAGON BY HIMSELF, a pony beside him: every way he holds himself, and his face near. (No ranch: quick.)
##   -- --out=<abs dir> ; prints DRAGON_LOOK_DONE

const Dragon := preload("res://world/dragon.gd")
const GameProps := preload("res://world/game_props.gd")


func arg(id: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % id):
			return a.split("=", true, 1)[1]
	return ""


func _initialize() -> void:
	_run()


func _run() -> void:
	var out := arg("out") if arg("out") != "" else arg("frames")
	var box := Node3D.new()
	root.add_child(box)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.56, 0.72, 0.76)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.86, 0.88, 0.95)
	e.ambient_light_energy = 0.45
	we.environment = e
	box.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 28, 0)
	sun.shadow_enabled = true
	box.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 46.0
	cam.far = 900.0
	box.add_child(cam)
	cam.make_current()
	for x: Array in [[&"dr_ledge", Vector3.ZERO], [&"dr_mouth", Vector3(0, 0, -12)], [&"dr_cave", Vector3(0, 0, -12)], [&"dr_gold", Vector3(-7, 0, -20)], [&"dr_gold", Vector3(7.5, 0, -21)], [&"dr_gold", Vector3(1, 0, -32)], [&"dr_pillow", Vector3(0, 0, -10.6)],
			[&"dr_stack", Vector3(14, 0, 3)], [&"dr_wall", Vector3(-34, 0, -9)], [&"dr_far", Vector3(60, -30, -190)]]:
		var n := GameProps.make(x[0])
		box.add_child(n)
		n.position = x[1]
	var lid: Node3D = Dragon.Smoke.lid(200.0)
	box.add_child(lid)
	lid.position = Vector3(0, 60, -40)
	var d := Dragon.make()
	box.add_child(d)
	d.position = Vector3(0, 0, -10)
	StageActor.may_stand(&"fluttershy")
	for i in 200:
		if StageActor.may_stand(&"fluttershy"):
			break
		await process_frame
	var f := StageActor.spawn(box, &"fluttershy", Vector3(3.2, 0, 3.0))
	f.rotation.y = PI
	var i := 0
	for s: Array in [
			[&"sleep", {"lids": 1.0}, Vector3(8, 4.5, 15), Vector3(0, 3, -10)], [&"peek", {"lids": 0.45}, Vector3(-7, 2.2, 6), Vector3(0, 3.6, -9)],
			[&"up", {"brow": 1.0, "snarl": 1.0}, Vector3(6, 5, 25), Vector3(0, 7.4, -12)], [&"up", {"brow": 0.4}, Vector3(24, 6, 4), Vector3(0, 6.4, -16)],
			[&"rage", {"brow": 1.0, "jaw": 1.0, "flap": 0.3}, Vector3(-12, 3, 20), Vector3(0, 8.4, -14)], [&"low", {"brow": 1.0, "jaw": 0.7}, Vector3(9, 4, 8), Vector3(0, 5, -9)],
			[&"low", {"brow": 1.0, "front": true}, Vector3(0, 6.5, 6.5), Vector3(0, 6.0, -9)], [&"shrink", {"brow": -1.0, "lows": 0.6, "ears": 1.0, "front": true}, Vector3(1.5, 6.6, 3), Vector3(0, 6.6, -10)],
			[&"shrink", {"brow": -1.0, "lids": 0.2, "ears": 1.0}, Vector3(9, 5, 5), Vector3(0, 5.4, -12)], [&"fly", {"flap": 1.0}, Vector3(22, 20, 24), Vector3(0, 13, -14)]]:
		for id: String in ["lids", "brow", "snarl", "jaw", "flap", "lows", "ears"]:
			d.set(id, 0.0)
		for id: String in (s[1] as Dictionary):
			if id != "front":
				d.set(id, s[1][id])
		var ahead := (s[1] as Dictionary).has("front")
		d.look_at_ = Vector3(0, 5, 40) if ahead else (Vector3(3, 1, 9) if s[0] in [&"up", &"low", &"rage"] else Vector3.INF)
		d.eyes_at = s[2] if ahead else f.face_point()
		f.position = Vector3(0.3, 7.6, -1.0) if ahead else Vector3(3.2, 0, 3.0)
		f.rotation.y = PI if s[0] != &"shrink" else 0.0
		d.position.y = 13.0 if s[0] == &"fly" else 0.0
		d.stand(s[0])
		cam.global_position = s[2]
		cam.look_at(s[3])
		for k in 30:
			d.act(1.0 / 60.0)
			if s[0] == &"sleep":
				d.snort(0.8, 1.0 / 60.0)
			if s[0] == &"rage":
				d.blow(Vector3(5, 0, 8), 1.0 / 60.0)
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/f_%04d.jpg" % [out, i], 0.92)
		i += 1
	print("DRAGON_LOOK_DONE")
	quit(0)
