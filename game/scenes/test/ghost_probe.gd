extends SceneTree
## THINGS YOU CAN WALK THROUGH (playtest 2026-12-21 N20, "you can walk through the bottom"): what is
## drawn against what is solid. From open ground on a grid, eight short rays at `--h` m up are cast
## at the visible triangles of the map and at the physics; a drawn face at least 0.6 m tall with nothing solid
## within 0.5 m of it is a ghost. Clusters by 3 m.
##   GHOST (<x>,<z>) n=<rays> <mesh node>          GHOSTS_DONE <clusters>
## Args: --rect=x0,z0,x1,z1 --grid=1.0 --h=0.6
## Leaves are meant to be walked through, and are most of the triangles.
const LEAFY := ["bush", "grass", "flower", "plant", "leaf", "reed", "vine"]


static func _leafy(n: String) -> bool:
	return LEAFY.any(func(w: String) -> bool: return n.to_lower().contains(w))


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var rect := [60.0, -60.0, 125.0, 70.0]
	var grid := 1.0
	var h := 0.6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rect="):
			rect = Array(a.substr(7).split(",")).map(func(v: String) -> float: return float(v))
		elif a.begins_with("--grid="):
			grid = float(a.substr(7))
		elif a.begins_with("--h="):
			h = float(a.substr(4))
	preload("res://world/boot_intent.gd").driven = true
	change_scene_to_file("res://world/ranch.tscn")
	var r: Node = null
	for i in 3000:
		await process_frame
		r = current_scene
		if r != null and bool(r.get("boot_done")):
			break
	for i in 20:
		await physics_frame
	var player := r.get("player") as CharacterBody3D
	var sp := player.get_world_3d().direct_space_state
	var box := AABB(Vector3(rect[0], -5, rect[1]), Vector3(rect[2] - rect[0], 40, rect[3] - rect[1]))
	# One triangle soup per 4 m cell, tagged by node.
	var cells := {}
	var names := []
	var tris := 0
	for mi: MeshInstance3D in r.get_node("Rnl").find_children("*", "MeshInstance3D", true, false):
		if not _leafy(mi.name) and mi.is_visible_in_tree() and mi.mesh != null and (mi.global_transform * mi.get_aabb()).intersects(box):
			names.append(String(r.get_path_to(mi)).right(50))
			tris += _soup(mi.mesh, [mi.global_transform], names.size() - 1, cells, box)
	for mm: MultiMeshInstance3D in r.get_node("Rnl").find_children("*", "MultiMeshInstance3D", true, false):
		if _leafy(mm.name) or not mm.is_visible_in_tree() or mm.multimesh == null or mm.multimesh.mesh == null:
			continue
		var xfs := []
		for i in mm.multimesh.instance_count:
			var t := mm.global_transform * mm.multimesh.get_instance_transform(i)
			if (t * mm.multimesh.mesh.get_aabb()).intersects(box):
				xfs.append(t)
		if not xfs.is_empty():
			names.append(String(r.get_path_to(mm)).right(50))
			tris += _soup(mm.multimesh.mesh, xfs, names.size() - 1, cells, box)
	print("GHOST meshes %d tris %d" % [names.size(), tris])
	var found := {}
	var x := float(rect[0])
	while x < float(rect[2]):
		var z := float(rect[1])
		while z < float(rect[3]):
			var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 60, z), Vector3(x, -10, z), 3))
			if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.9:
				var o := (hit["position"] as Vector3) + Vector3(0, h, 0)
				for k in 8:
					var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 8.0)
					var seen := _cast(cells, o, d, grid)
					if seen.is_empty():
						continue
					var at: Vector3 = o + d * float(seen[0])
					var solid := sp.intersect_ray(PhysicsRayQueryParameters3D.create(o, at + d * 0.5, 3))
					if not solid.is_empty():
						continue
					# Tall enough to be a thing, not a blade of grass or a lip: seen again higher up.
					var up := _cast(cells, o + Vector3(0, 0.6, 0), d, grid + 1.0)
					if up.is_empty() or up[1] != seen[1]:
						continue
					var key := [Vector2i(roundi(at.x / 3.0), roundi(at.z / 3.0)), seen[1]]
					if not found.has(key):
						found[key] = [0, at]
					found[key][0] += 1
			z += grid
		print("GHOST_AT %.0f" % x)
		x += grid
	var keys := found.keys()
	keys.sort_custom(func(a: Array, b: Array) -> bool: return found[a][0] > found[b][0])
	for k: Array in keys.slice(0, 45):
		var at: Vector3 = found[k][1]
		print("GHOST (%.1f,%.1f) n=%d %s" % [at.x, at.z, found[k][0], names[k[1]]])
	print("GHOSTS_DONE %d" % keys.size())
	quit(0)


func _soup(mesh: Mesh, xfs: Array, tag: int, cells: Dictionary, box: AABB) -> int:
	var f := mesh.get_faces()
	var n := 0
	for t: Transform3D in xfs:
		for i in range(0, f.size() - 2, 3):
			var a := t * f[i]
			var b := t * f[i + 1]
			var c := t * f[i + 2]
			var lo := a.min(b).min(c)
			var hi := a.max(b).max(c)
			if not AABB(lo, hi - lo).grow(0.01).intersects(box) or absf((b - a).cross(c - a).normalized().y) > 0.85:
				continue
			if hi.y - lo.y < 0.05:
				continue
			n += 1
			for cx in range(floori(lo.x / 4.0), floori(hi.x / 4.0) + 1):
				for cz in range(floori(lo.z / 4.0), floori(hi.z / 4.0) + 1):
					var key := Vector2i(cx, cz)
					if not cells.has(key):
						cells[key] = []
					cells[key].append([a, b, c, tag])
	return n


func _cast(cells: Dictionary, o: Vector3, d: Vector3, reach: float) -> Array:
	var best := reach
	var who := -1
	var e := o + d * reach
	var keys := {Vector2i(floori(o.x / 4.0), floori(o.z / 4.0)): 1, Vector2i(floori(e.x / 4.0), floori(e.z / 4.0)): 1}
	for key: Vector2i in keys:
		for t: Array in cells.get(key, []):
			var lo_y := minf(t[0].y, minf(t[1].y, t[2].y))
			if lo_y > o.y or maxf(t[0].y, maxf(t[1].y, t[2].y)) < o.y:
				continue
			var p: Variant = Geometry3D.ray_intersects_triangle(o, d, t[0], t[1], t[2])
			if p != null and o.distance_to(p) < best:
				best = o.distance_to(p)
				who = t[3]
	return [] if who < 0 else [best, who]
