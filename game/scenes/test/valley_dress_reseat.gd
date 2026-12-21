extends "res://scenes/test/map5_world_probe.gd"
## RESEAT THE VALLEY DRESSING (playtest 2026-12-20 M4, "floating trees in the sky"), headless.
## valley_dress_bake.gd seated its rows with a ray that met the valley's invisible boundary walls
## (TERRAIN, 70 m tall: 31 belt trees stood on their tops, 55 to 66 m in the air) and, outside
## the walls, surfaces that are no longer under them. This keeps every row whose foot stands on
## what is drawn there (within 0.5 m; map5_world_probe.gd's FLOAT test, the backdrop and rim
## counted as ground, the walls not), lowers each other one onto the first surface under it,
## and drops a row with nothing under it. Writes world/data/valley_dressing.json in place.
##   godot --headless --path game -s res://scenes/test/valley_dress_reseat.gd
## Prints RESEAT_OK kept=<n> lowered=<n> dropped=<n>.


func _run() -> void:
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	for i in 3000:
		await process_frame
		ranch = current_scene
		if ranch != null and bool(ranch.get("boot_done")):
			break
	for i in 10:
		await physics_frame
	var skip: Array[RID] = []
	for n: Node in ranch.find_children("*", "StaticBody3D", true, false):
		if n.name == &"TreeTrunks" or n.name == &"PropCanopy":
			skip.append((n as StaticBody3D).get_rid())
	skip.append((ranch.get("player") as CollisionObject3D).get_rid())
	await _add_seen(skip)
	var space := (ranch as Node3D).get_world_3d().direct_space_state
	var rnl: RnlWorld = ranch.get("rnl_world")
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(RnlWorld.DRESSING))
	var out: Array = []
	var kept := 0
	var lowered := 0
	var dropped := 0
	var cache := {}
	for r: Array in rows:
		var key := String(r[0])
		var mesh: Mesh = rnl.lib_meshes.get(key)
		if mesh == null:
			out.append(r)
			continue
		var x := float(r[1])
		var z := float(r[2])
		var ground := rnl.height_at(x, z)
		var xf := Transform3D(Basis(Vector3.UP, float(r[4])).scaled(Vector3.ONE * float(r[5])),
			Vector3(x, ground + float(r[3]), z))
		if not cache.has(mesh):
			cache[mesh] = _base(mesh, key.contains("tree"))
		var f: Vector3 = cache[mesh]
		var foot := xf * Vector3(f.x, mesh.get_aabb().position.y, f.z)
		var hit := space.intersect_ray(_ray(foot + Vector3(0, 0.3, 0), foot - Vector3(0, 200, 0), skip))
		if hit.is_empty():
			# Buried (the ray starts under the surface) or over nothing: a buried foot is left be.
			var up := space.intersect_ray(_ray(foot + Vector3(0, 30, 0), foot, skip))
			if up.is_empty():
				dropped += 1
				print("RESEAT drop %s (%.1f, %.1f) dy=%.2f" % [key, x, z, float(r[3])])
				continue
			out.append(r)
			kept += 1
			continue
		var gap := foot.y - (hit.position as Vector3).y
		if gap <= 0.5:
			out.append(r)
			kept += 1
			continue
		var dy := float(r[3]) - gap - 0.05
		print("RESEAT lower %s (%.1f, %.1f) dy %.2f -> %.2f" % [key, x, z, float(r[3]), dy])
		out.append([r[0], r[1], r[2], snappedf(dy, 0.01), r[4], r[5]])
		lowered += 1
	var fw := FileAccess.open(RnlWorld.DRESSING, FileAccess.WRITE)
	fw.store_string(JSON.stringify(out))
	fw.close()
	print("RESEAT_OK kept=%d lowered=%d dropped=%d" % [kept, lowered, dropped])
	quit(0)
