extends SceneTree
## The same pony in the valley and in Appleloosa, one lens (docs/AREA_STYLE.md).
##   -- --out=<abs>   APS_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	await create_timer(1.0).timeout
	var town: Node3D = ranch.call("appleloosa")
	town.set("force_open", true)
	town.call("tick", 0, 3)
	var rnl: Object = ranch.get("rnl_world")
	(ranch.get("player") as Node3D).visible = false
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.fov = 48.0
	root.add_child(cam)
	var who: Array[StageActor] = []
	for id: StringName in [&"applejack", &"rarity", &"scootaloo"]:
		who.append(StageActor.spawn(ranch, id, Vector3.ZERO))
	var o: Vector3 = town.get("o")
	var spots := [["a_square", (ranch.get("player") as Node3D).global_position, (ranch.get("player").get_node(^"Visuals") as Node3D).rotation.y + PI, -1.0], ["b_station", Vector3(-61.0, 0, -36.0), 0.3, -1.0], ["c_platform", Vector3(-2, 0, -29.2) + o, PI * 0.5, 0.0], ["d_noon", Vector3(0, 0, 4) + o, 0.3, 0.0],
		["e_afternoon", Vector3(0, 0, 4) + o, 0.3, 0.62], ["f_evening", Vector3(0, 0, 4) + o, 0.3, 0.92]]
	for s: Array in spots:
		if float(s[3]) >= 0.0:
			town.call("show_for_probe")
			town.set("hour", s[3])
		var p: Vector3 = s[1]
		var b := Basis(Vector3.UP, s[2])
		cam.current = true
		for i in 3:
			var q := p + b * Vector3((i - 1) * 1.7, 0, 0)
			q.y = float(rnl.call("surface_at", q.x, q.z)) if float(s[3]) < 0.0 else (town.get("story").call("on_ground", q.x - o.x, q.z - o.z) as Vector3).y
			who[i].global_position = q
			who[i].face(p + b * Vector3(0, 0, 6))
		cam.global_position = Vector3(p.x, who[1].global_position.y + 1.7, p.z) + b * Vector3(0, 0, 6.4)
		cam.look_at(Vector3(p.x, who[1].global_position.y + 1.35, p.z))
		for i in 30:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(960, 540)
		img.save_jpg(out.path_join(String(s[0]) + ".jpg"), 0.92)
		print("APS ", s[0])
	print("APS_DONE")
	quit()
