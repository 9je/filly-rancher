extends SceneTree
## EVERY TREE ON A BANK TOO STEEP TO STAND ON (playtest 2026-12-24 P133, "weird cliffs": with nothing at its foot a tree
## on a steep green hill reads as hanging in the air). Asks the ground under each trunk and writes where a knoll belongs:
##   -s res://scenes/test/ledge_probe.gd -- [--fix]     LEDGE ...  LEDGE_DONE
## --fix writes world/data/valley_ledges.json ([x, foot y, z, size]), which rnl_world.gd lays.
const OUT := "res://world/data/valley_ledges.json"
const STEEP := 33.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	for i in 10:
		await physics_frame
	var world: Node = root.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.get("tree_spots") is Array or n.get("tree_spots") is PackedVector3Array)[0]
	var feet: Array[Vector3] = []
	for p: Vector3 in world.get("tree_spots"):
		feet.append(p)
	var props := feet.size()
	# (Without a renderer a MultiMesh keeps nothing: the rows are asked for anew, as valley_frame.gd _plant_ridges does.)
	var frame: Node = root.find_children("*", "ValleyFrame", true, false)[0]
	var up: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RnlWorld.SEATS)).ridge
	for row: Array in frame.call("_ridge_rows", frame.get_node(^"Rim")):
		var buf: PackedFloat32Array = row[3]
		var seats: Dictionary = up.get(String(row[1]), {})
		for i in int(row[2]):
			var add: Variant = seats.get(str(i), 0.0)
			if add != null:
				feet.append((frame as Node3D).global_transform * Vector3(buf[i * 16 + 3], buf[i * 16 + 7] + float(add), buf[i * 16 + 11]))
	var space := root.get_world_3d().direct_space_state
	var rows := []
	var tally := {"flat": 0, "steep": 0, "hangs": 0, "sunk": 0, "no ground": 0, "off": 0}
	for k in feet.size():
		var f := feet[k]
		if absf(f.y) > 150.0 or Vector2(f.x, f.z).length() > 330.0:
			tally.off += 1
			continue
		var y := []
		for d: Vector2 in [Vector2.ZERO, Vector2(1.2, 0), Vector2(-1.2, 0), Vector2(0, 1.2), Vector2(0, -1.2)]:
			var q := PhysicsRayQueryParameters3D.create(f + Vector3(d.x, 5.0, d.y), f + Vector3(d.x, -9.0, d.y), preload("res://world/collision_layers.gd").TERRAIN)
			var hit := space.intersect_ray(q)
			y.append((hit.position as Vector3).y if not hit.is_empty() else NAN)
		if is_nan(y[0]):
			tally["no ground"] += 1
			continue
		var fall := 0.0
		for i in range(1, 5):
			if not is_nan(y[i]):
				fall = maxf(fall, absf(y[i] - y[0]) / 1.2)
		if absf(f.y - y[0]) > 0.6:
			tally["hangs" if f.y > y[0] else "sunk"] += 1
			if f.y > y[0] and tally.hangs < 40:
				print("LEDGE %s foot %.2f m over the ground at %s" % ["prop" if k < props else "ridge", f.y - y[0], f])
		# (Low ones stand where she walks, at a kerb or the river's bank.)
		if rad_to_deg(atan(fall)) < STEEP or absf(f.y - y[0]) > 3.0 or f.y < 5.6:
			tally.flat += 1
			continue
		tally.steep += 1
		rows.append([snappedf(f.x, 0.01), snappedf(maxf(f.y, y[0]), 0.01), snappedf(f.z, 0.01), 1.0])
	print("LEDGE trees=%d (props %d) %s" % [feet.size(), props, tally])
	if "--fix" in OS.get_cmdline_user_args():
		FileAccess.open(OUT, FileAccess.WRITE).store_string(JSON.stringify({"ledges": rows}))
	print("LEDGE_DONE")
	quit()
