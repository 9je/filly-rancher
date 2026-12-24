extends SceneTree
## How far under the floor each pony's lowest bone goes in each low clip (headless). LOW lines, HEIGHTS_DONE.
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	for id: StringName in [&"fluttershy", &"applejack", &"rarity", &"pinkiepie", &"octavia", &"twilight", &"rainbowdash", &"maudpie", &"derpy", &"lyra"]:
		var a: Node3D = load("res://encounters/stage_actor.gd").call("spawn", world, id, Vector3.ZERO)
		if a == null or a.get("anim") == null:
			print("LOW no ", id)
			continue
		await process_frame
		var an: AnimationPlayer = a.get("anim")
		var sk: Skeleton3D = a.find_children("*", "Skeleton3D", true, false)[0]
		for c: String in ["idle", "cower", "sit", "lie", "sleep"]:
			if not an.has_animation(c):
				continue
			an.play(c)
			an.seek(an.get_animation(c).length * 0.9, true)
			await process_frame
			var all := []
			for i in sk.get_bone_count():
				all.append([snappedf((sk.global_transform * sk.get_bone_global_pose(i).origin).y, 0.01), sk.get_bone_name(i)])
			all.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
			print("LOW %s %s %s" % [id, c, all.slice(0, 4)])
		a.queue_free()
	print("HEIGHTS_DONE")
	quit()
