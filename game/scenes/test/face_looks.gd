extends SceneTree
## THREE FACES CLOSE UP, a lens creeping past, to see a flicker: the Collector, a bunny, Angel.
##   gpu run: -s res://scenes/test/face_looks.gd -- --out=/abs/dir      <who>_N.png, FACES_DONE; WAY lines are the walk
const Boot := preload("res://scenes/test/ps_boot.gd")
const Happenings := preload("res://world/happenings.gd")
const Critters := preload("res://encounters/critters.gd")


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
	var hap: Object = ranch.get("happenings")
	var pen: Node3D = hap.call("_fullest_pen")
	print("WAY pen %s %s" % [pen.global_position if pen != null else null, hap.call("walk_by", pen.global_position if pen != null else Vector3(-100, 3, 12))])
	var at: Vector3 = hap.call("_ground", -88.0, 22.0)
	var who := {"collector": Happenings.collector(ranch, at), "bunny": Critters.bunny(),
		"angel": load("res://encounters/visits/fluttershy_bunnies.gd").call("_angel")}
	for k: String in ["bunny", "angel"]:
		ranch.add_child(who[k])
		(who[k] as Node3D).global_position = at + Vector3(3.0 if k == "bunny" else 5.0, 0, 0)
	await create_timer(0.4).timeout
	(who["collector"] as Node3D).rotation.y = 0.0
	(who["collector"] as Node).set_physics_process(false)
	(who["collector"] as Node).set_process(false)
	(ranch.get_node(^"HUD") as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.fov = 34.0
	ranch.add_child(cam)
	for k: String in who:
		var n: Node3D = who[k]
		var up := 1.25 if k == "collector" else 0.28
		var far := 2.2 if k == "collector" else 1.0
		for i in 6:
			var a := -0.75 + 0.3 * i
			cam.global_position = n.global_position + Vector3(sin(a), 0.12, -cos(a)) * far + Vector3(0, up, 0)
			cam.look_at(n.global_position + Vector3(0, up, 0))
			cam.make_current()
			for f in 8:
				await process_frame
			root.get_texture().get_image().save_png("%s/%s_%d.png" % [out, k, i])
	# The Collector as you meet him, still, frame after frame: what changes on his face is the flicker.
	var c: Node3D = who["collector"]
	for far: float in [3.0, 7.0]:
		for i in 10:
			cam.fov = 60.0 if far < 5.0 else 34.0
			cam.global_position = c.global_position + Vector3(0.9 + 0.004 * i, 1.5, -far)
			cam.look_at(c.global_position + Vector3(0, 1.15, 0))
			await process_frame
			await process_frame
			root.get_texture().get_image().save_png("%s/still%d_%02d.png" % [out, int(far), i])
	print("FACES_DONE")
	quit()
