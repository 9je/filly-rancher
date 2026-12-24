extends SceneTree
## Sunny Acres with its sun, after Day 2 and before; and the hearts in the valley.  --out=<abs dir>
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node3D = await Boot.boot(self)
	Cinematic.shared(self).skip()
	var b := ranch.get_node(^"Buildings/Depot") as Node3D
	var f := b.global_basis.z.normalized()
	var s := f.cross(Vector3.UP)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 55.0
	(ranch.get_node(^"HUD") as CanvasLayer).visible = false
	for sunny: bool in [true, false]:
		ranch.call("_stand_depot_sign", sunny)
		ranch.call("_dress_depot", sunny)
		for k in 2:
			cam.global_position = b.global_position + f * (19.0 if k == 0 else 13.0) + s * (2.0 if k == 0 else 7.0) + Vector3(0, 3.0, 0)
			cam.look_at(b.global_position + Vector3(0, 3.4, 0))
			cam.current = true
			for i in 6:
				await process_frame
			root.get_texture().get_image().save_png("%s/sun_%s_%d.png" % [out, sunny, k])
	# The hearts: stand by the wild ones, the lens behind her.
	var player := ranch.get("player") as Node3D
	var got := 0
	for p: Node3D in ranch.get("spawner").call("get_spawned"):
		if got >= 3 or not bool(ranch.get("hunt").call("_huntable", p)):
			continue
		ranch.call("_place_player", p.global_position + Vector3(9, 0.5, 5), 0.0)
		await create_timer(0.7).timeout
		cam.global_position = player.global_position + Vector3(4, 2.4, 2.4)
		cam.look_at(p.global_position + Vector3(0, 1.4, 0))
		cam.current = true
		for i in 6:
			await process_frame
		root.get_texture().get_image().save_png("%s/heart_%d.png" % [out, got])
		got += 1
	# The carpet outside the works: everypony along it looks at who is coming.
	var fs: Node = ranch.call("first_sight") if ranch.has_method("first_sight") else ranch.get("_first_sight")
	if fs != null:
		fs.call("run_mode", "invited")
		var mode: Node = fs.get("mode")
		mode.call("outside", true)
		var d: Transform3D = fs.call("_door")
		ranch.call("_place_player", d * Vector3(0, 0.5, 30.0), 0.0)
		for r: Array in [["carpet_0", Vector3(0.5, 3.2, 16.0), Vector3(0, 1.2, 3.0)], ["carpet_1", Vector3(7.0, 2.6, 9.0), Vector3(0, 1.0, 5.0)]]:
			cam.global_position = d * (r[1] as Vector3)
			cam.look_at(d * (r[2] as Vector3))
			cam.current = true
			for i in 30:
				await process_frame
			root.get_texture().get_image().save_png("%s/%s.png" % [out, r[0]])
		mode.call("outside", false)
	# Who rides beside you.
	var town: Node3D = ranch.call("appleloosa")
	town.set("force_open", true)
	town.call("_stand_halt") if town.get("_halt") == null else null
	town.call("build_all")
	town.call("be_inside", true)
	var tale: Node = town.get("story")
	for id: String in ["scootaloo", "braeburn"]:
		var g := StageActor.spawn(tale, StringName(id), Vector3.ZERO)
		g.clip(&"sit", 0.0)
		town.set("guest", g)
		town.set("_seat_side", -1.0)
		player.set_physics_process(false)
		var tr: Node3D = town.get("train")
		tr.global_position = (town.get_script() as GDScript).get_script_constant_map()["O"] + Vector3(-2, 0, -33)
		tr.rotation.y = PI
		var lamp := OmniLight3D.new()
		tr.add_child(lamp)
		lamp.position = Vector3(0, 2.9, 0)
		for k in 2:
			for i in 12:
				town.call("_sit")
				cam.global_position = tr.to_global([Vector3(-0.1, 2.5, 1.1), Vector3(-1.95, 2.95, 0.75)][k])
				cam.look_at(tr.to_global([Vector3(0.6, 2.0, -0.8), Vector3(0.4, 2.1, -0.7)][k]))
				cam.fov = 80.0
				cam.current = true
				await process_frame
			root.get_texture().get_image().save_png("%s/seat_%s_%d.png" % [out, id, k])
		g.queue_free()
		town.set("guest", null)
	print("SHOTS_DONE")
	quit()
