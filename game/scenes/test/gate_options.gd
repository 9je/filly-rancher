extends SceneTree
## WHAT MARKS A SHUT AREA (owner, 2026-12-22: "I don't want to make a decision without seeing
## options"): the same two gateways as an arch only, as something in the road, as a gate between
## hedges. -- --out=<abs>   GOPT_DONE
const P := preload("res://world/game_props.gd")
var ranch: Node
var cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _put(id: StringName, at: Vector3, yaw: float, s := 1.0, tilt := Vector3.ZERO, up := 0.0) -> Node3D:
	var n := P.make(id)
	ranch.add_child(n)
	n.global_position = Vector3(at.x, float(ranch.get("terrain").call("height_at", at.x, at.z)) + up, at.z)
	n.rotation = tilt + Vector3(0, yaw, 0)
	n.scale = Vector3.ONE * s
	return n


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var player := ranch.get("player") as CharacterBody3D
	var rig := ranch.get("_rig") as Node3D
	for f: RegionFence in ranch.call("get_region_fences"):
		var id := String(f.region().id)
		if not id in ["lake", "orchard"]:
			continue
		var g := f.gate_point(0.0)
		var o := (f.gate_point(5.0) - g).normalized()
		var s := o.cross(Vector3.UP)
		var yaw := atan2(o.x, o.z)
		for opt in ["a", "b", "c"]:
			var made: Array[Node3D] = []
			var arch := f.get_node_or_null(^"GateArch") as Node3D
			if arch != null:
				arch.visible = opt != "b"
			if opt == "b":
				# A tree down across the road, brambles and rocks at both ends of it.
				made.append(_put(&"apple_tree", g - s * 2.6, yaw, 1.25, Vector3(0, 0, -PI * 0.47), 0.35))
				for r: Array in [[&"rock_a", 3.2, 0.3, 1.5], [&"rock_c", -3.4, 0.2, 1.7], [&"rock_b", 4.1, -0.8, 1.3],
						[&"wild_bush", -4.4, -0.5, 1.5], [&"wild_bush", 4.9, 0.2, 1.7], [&"wild_bush", -5.6, 0.3, 1.8],
						[&"bough", 0.6, 1.3, 1.2], [&"wild_tuft", 2.0, 1.0, 1.5], [&"wild_tuft", -2.2, 1.1, 1.4]]:
					made.append(_put(r[0], g + s * float(r[1]) + o * float(r[2]), yaw + float(r[1]), float(r[3])))
			elif opt == "c":
				for k: float in [-3.4, -5.1, -6.8, 3.4, 5.1, 6.8]:
					made.append(_put(&"show_hedge", g + s * k, yaw, 1.0))
				made.append(_put(&"track_rail", g, yaw, 1.0))
				for k: float in [-2.75, 2.75]:
					made.append(_put(&"flower_tub", g + s * k + o * 0.9, yaw, 1.0))
			var at := f.gate_point(8.0)
			at.y = float(ranch.get("terrain").call("height_at", at.x, at.z)) + 0.2
			player.global_position = at
			player.velocity = Vector3.ZERO
			rig.global_rotation.y = atan2(o.x, o.z)
			player.visible = false
			for c in ranch.find_children("*", "CanvasLayer", true, false):
				(c as CanvasLayer).visible = false
			if cam == null:
				cam = Camera3D.new()
				ranch.add_child(cam)
			cam.fov = 55.0
			cam.global_position = f.gate_point(9.5) + s * 1.5 + Vector3.UP * 3.0
			cam.global_position.y = at.y + 2.8
			cam.look_at(g + Vector3.UP * 1.3)
			cam.make_current()
			for i in 60:
				await process_frame
				cam.make_current()
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.resize(1280, 720)
			img.save_jpg(out.path_join("%s_%s.jpg" % [id, opt]), 0.92)
			for m in made:
				if m != null:
					m.queue_free()
			print("GOPT ", id, " ", opt)
	print("GOPT_DONE")
	quit()
