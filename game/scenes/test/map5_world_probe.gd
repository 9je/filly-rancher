extends "res://scenes/test/playtest_shots.gd"
## Map fix pass (playtest 2026-12-20 M1/M4/M5/M8), headless: boots a new game on the valley and
## measures it.
##  FLOAT <name> <pos> gap=<m>   a tree or prop whose foot stands this far over the ground
##                               under it (physics ray on TERRAIN|PROPS, trunks and crowns left out)
##  BUILDING <key> <pos> yaw= foot=<x0,z0,x1,z1>   each RnL building's world footprint
##  TENT <key> <pos>
##  LEDGE <x,z> <dx,dz> rise=<m>  a step on the walkable floor higher than a pony's jump
## Ends MAP5_WORLD_OK <floaters> <ledges>.
##   godot --headless --path game -s res://scenes/test/map5_world_probe.gd [-- --no-ledges]

const LayersScript := preload("res://world/collision_layers.gd")
const BUILDING_KEYS := ["barn", "shed", "balcony", "bridged", "castle", "courtyard", "clubhouse",
	"library", "henhouse", "ogb_", "pink_b", "burger", "hospital", "kiosk", "townhall",
	"trainstation", "windmill", "boutique", "schoolhouse", "spa", "sugarcube", "farmhouse",
	"tower_b", "octavia", "wide_b", "cottage", "tent", "hotdog"]


func _run() -> void:
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	for i in 900:
		await process_frame
		ranch = current_scene
		if ranch != null and ranch.get("people") != null and i > 30:
			break
	for i in 900:
		if bool(ranch.get("boot_done")):
			break
		await process_frame
	await _frames(10)
	for i in 3:
		await physics_frame
	var space := (ranch as Node3D).get_world_3d().direct_space_state
	var skip: Array[RID] = []
	for n: Node in ranch.find_children("*", "StaticBody3D", true, false):
		if n.name == &"TreeTrunks" or n.name == &"PropCanopy":
			skip.append((n as StaticBody3D).get_rid())
	# The region fences (shut on a new game) are gates, not terrain: left out of the walk.
	for f: Node in ranch.find_children("Fence_*", "", true, false):
		for body: Node in f.find_children("*", "CollisionObject3D", true, false):
			skip.append((body as CollisionObject3D).get_rid())
	var player: CharacterBody3D = ranch.get("player")
	if player != null:
		skip.append(player.get_rid())
	var floaters: int = await _floaters(space, skip)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			for pt: String in a.substr(5).split(";"):
				var xz := pt.split_floats(",")
				var gy := _h(xz[0], xz[1])
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(xz[0], gy + 6.0, xz[1]),
					Vector3(xz[0], gy - 6.0, xz[1]), LayersScript.TERRAIN | LayersScript.PROPS, skip))
				print("AT %s grid=%.2f hit=%s n=%s by=%s" % [pt, gy, hit.get("position", "-"), hit.get("normal", "-"),
					(hit.collider as Node).get_path() if not hit.is_empty() else "-"])
	if OS.get_cmdline_user_args().has("--overlaps"):
		_overlaps()
	if OS.get_cmdline_user_args().has("--kerbs"):
		_kerbs(space, skip)
	var ledges := 0
	if not OS.get_cmdline_user_args().has("--no-ledges"):
		ledges = _ledges(space, skip)
	print("MAP5_WORLD_OK %d %d" % [floaters, ledges])
	quit(0)


const SEEN := 1 << 20


func _ray(a: Vector3, b: Vector3, skip: Array[RID]) -> PhysicsRayQueryParameters3D:
	var q := PhysicsRayQueryParameters3D.create(a, b, LayersScript.TERRAIN | LayersScript.PROPS | SEEN, skip)
	return q


## The mesh's foot in its own space: the middle of its lowest fifth for a tree (the trunk; the
## Sweet Apple trees are not modelled round their origin), else the middle of its bounds.
func _base(mesh: Mesh, is_tree: bool) -> Vector3:
	var box := mesh.get_aabb()
	if not is_tree:
		return box.get_center()
	var cut := box.position.y + box.size.y * 0.2
	var sum := Vector3.ZERO
	var n := 0
	for si in mesh.get_surface_count():
		for v: Vector3 in mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
			if v.y <= cut:
				sum += v
				n += 1
	return sum / n if n > 0 else box.get_center()


## OVERLAP (M8, "fix the jank"): RnL props and dressing whose footprint runs into one of the
## game's own buildings (Buildings/*, the plots and pens), shrunk by 0.3 m.
func _overlaps() -> void:
	var rnl: RnlWorld = ranch.get("rnl_world")
	var boxes := {}
	for root_name: String in ["Buildings", "Plots", "PenPlots", "Strip"]:
		var r := ranch.get_node_or_null(root_name)
		if r == null:
			continue
		for b: Node in r.get_children():
			var box := AABB()
			var first := true
			for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh == null:
					continue
				var wb := mi.global_transform * mi.get_aabb()
				box = wb if first else box.merge(wb)
				first = false
			if not first:
				boxes["%s/%s" % [root_name, b.name]] = Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(-0.3)
	var n := 0
	for key: String in rnl.placements:
		var e: Dictionary = rnl.placements[key]
		var local := RnlWorld._local_aabb(RnlWorld._vec(e.aabb[0]), RnlWorld._vec(e.aabb[1]))
		for raw: Variant in e.xf:
			var xf := RnlWorld.to_godot(raw)
			if RnlLayout.cleared(xf.origin.x, xf.origin.z):
				continue
			var wb := xf * local
			if wb.size.x > 60.0 or wb.size.z > 60.0:
				continue
			if not OS.get_cmdline_user_args().has("--raw") and wb.size.x <= 40.0 and wb.size.z <= 40.0 \
					and rnl._in_keep_out(wb):
				continue  # left out by rnl_world.gd's keep-out, as built
			var r := Rect2(wb.position.x, wb.position.z, wb.size.x, wb.size.z)
			for bn: String in boxes:
				if (boxes[bn] as Rect2).intersects(r):
					n += 1
					print("OVERLAP %s %s with %s" % [key, xf.origin.snapped(Vector3.ONE * 0.1), bn])
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(RnlWorld.DRESSING))
	for row: Array in rows:
		var p := Vector2(float(row[1]), float(row[2]))
		if not OS.get_cmdline_user_args().has("--raw") and rnl._in_keep_out(AABB(Vector3(p.x, 0, p.y), Vector3.ZERO)):
			continue
		for bn: String in boxes:
			if (boxes[bn] as Rect2).has_point(p):
				n += 1
				print("OVERLAP dressing %s %s with %s" % [row[0], p, bn])
	print("MAP5_OVERLAPS %d (%d game footprints)" % [n, boxes.size()])


## KERBS (M5): on the ground alone (TERRAIN), places where two flat cells a quarter metre apart
## differ by a step she cannot walk up (over 0.12 m: her capsule meets it above the 45 degree
## floor limit) but could jump (under 0.9 m). One line per 4 m square, with the step's height.
func _kerbs(space: PhysicsDirectSpaceState3D, skip: Array[RID]) -> void:
	var b: Rect2 = RnlLayout.BOUNDS
	var c := 0.25
	var nx := int(b.size.x / c)
	var nz := int(b.size.y / c)
	var hs := PackedFloat32Array()
	hs.resize(nx * nz)
	var flat := PackedByteArray()
	flat.resize(nx * nz)
	for i in nx:
		for j in nz:
			var x := b.position.x + (i + 0.5) * c
			var z := b.position.y + (j + 0.5) * c
			var gy := _h(x, z)
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, gy + 6.0, z), Vector3(x, gy - 6.0, z),
				LayersScript.TERRAIN, skip)
			var hit := space.intersect_ray(q)
			hs[i * nz + j] = (hit.position as Vector3).y if not hit.is_empty() else -1000.0
			flat[i * nz + j] = 1 if not hit.is_empty() and (hit.normal as Vector3).y > 0.9 else 0
	var seen := {}
	var n := 0
	for i in nx - 1:
		for j in nz - 1:
			var k := i * nz + j
			if flat[k] == 0:
				continue
			for k2: int in [k + nz, k + 1]:
				if flat[k2] == 0:
					continue
				var d := absf(hs[k2] - hs[k])
				if d > 0.12 and d < 0.9:
					var sq := Vector2i(floori(i * c / 4.0), floori(j * c / 4.0))
					n += 1
					if not seen.has(sq):
						seen[sq] = d
					else:
						seen[sq] = maxf(float(seen[sq]), d)
	for sq: Vector2i in seen:
		print("KERB %.0f,%.0f step=%.2f" % [b.position.x + sq.x * 4.0 + 2.0, b.position.y + sq.y * 4.0 + 2.0, float(seen[sq])])
	print("MAP5_KERBS pairs=%d squares=%d" % [n, seen.size()])


## What the eye sees as ground has no collider everywhere: the backdrop's hills and the valley
## rim are drawn only. They get one here (SEEN; clouds left out), so "floating" means over
## nothing drawn. The terrain's own body is the invisible boundary walls in the valley: left out.
func _add_seen(skip: Array[RID]) -> void:
	var seen := StaticBody3D.new()
	seen.collision_layer = SEEN
	seen.collision_mask = 0
	ranch.add_child(seen)
	var drawn: Array[Node] = []
	for path: NodePath in [^"Rnl/Backdrop", ^"ValleyFrame/Rim"]:
		var n := ranch.get_node_or_null(path)
		if n != null:
			drawn.append_array(n.find_children("*", "MeshInstance3D", true, false))
	var used := 0
	for mi: MeshInstance3D in drawn:
		var cloud := false
		for si in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(si)
			if m != null and String(m.resource_name).contains("cloud"):
				cloud = true
		if cloud:
			continue
		var cs := CollisionShape3D.new()
		cs.shape = mi.mesh.create_trimesh_shape()
		cs.transform = mi.global_transform
		seen.add_child(cs)
		used += 1
	var terrain := ranch.get("terrain") as CollisionObject3D
	if terrain != null:
		skip.append(terrain.get_rid())
	for i in 3:
		await physics_frame
	print("MAP5_SEEN %d of %d drawn meshes" % [used, drawn.size()])


## FLOATERS from the data, as rnl_world.gd places them (a headless MultiMesh keeps no
## transforms): every placements.json copy (with its pad shift) and every dressing row, the
## tree's foot (the middle of its lowest fifth) against the first surface a ray meets going
## down from 0.3 m over it.
func _floaters(space: PhysicsDirectSpaceState3D, skip: Array[RID]) -> int:
	var rnl: RnlWorld = ranch.get("rnl_world")
	await _add_seen(skip)
	space = (ranch as Node3D).get_world_3d().direct_space_state
	var n := 0
	var foot := {}
	for key: String in rnl.placements:
		var mesh: Mesh = rnl.lib_meshes.get(key)
		if mesh == null:
			continue
		var tree := key.to_lower().contains("tree")
		for raw: Variant in rnl.placements[key].xf:
			var xf := RnlWorld.to_godot(raw)
			if RnlLayout.cleared(xf.origin.x, xf.origin.z):
				continue
			xf.origin.y += rnl.pad_delta(xf.origin.x, xf.origin.z)
			n += _float_one(space, skip, key, xf, mesh, tree, foot, "placed")
	var rows: Variant = JSON.parse_string(FileAccess.get_file_as_string(RnlWorld.DRESSING))
	for r: Array in rows:
		var key := String(r[0])
		var mesh: Mesh = rnl.lib_meshes.get(key)
		if mesh == null:
			continue
		var x := float(r[1])
		var z := float(r[2])
		var xf := Transform3D(Basis(Vector3.UP, float(r[4])).scaled(Vector3.ONE * float(r[5])),
			Vector3(x, rnl.height_at(x, z) + float(r[3]), z))
		n += _float_one(space, skip, key, xf, mesh, key.contains("tree"), foot, "dressing dy=%.1f" % float(r[3]))
	return n


func _float_one(space: PhysicsDirectSpaceState3D, skip: Array[RID], key: String, xf: Transform3D,
		mesh: Mesh, tree: bool, cache: Dictionary, tag: String) -> int:
	if not cache.has(mesh):
		cache[mesh] = _base(mesh, tree)
	var f: Vector3 = cache[mesh]
	var p := xf * Vector3(f.x, mesh.get_aabb().position.y, f.z)
	var hit := space.intersect_ray(_ray(p + Vector3(0, 0.3, 0), p - Vector3(0, 200, 0), skip))
	var gap := p.y - (float((hit.position as Vector3).y) if not hit.is_empty() else -1000.0)
	if gap > 0.5:
		print("FLOAT %s %s gap=%.2f h=%.1f %s" % [key, p.snapped(Vector3.ONE * 0.1), gap,
			(xf * mesh.get_aabb()).size.y, tag])
		return 1
	return 0


## TRAPS (M5, "some parts hard to navigate, gaps hard to jump"): the walkable floor on a
## CELL grid (the highest surface a ray from 12 m over the height grid meets: ground, bridges,
## rocks, roofs), and two floods from the player's spawn: where she can get to (up a step of at
## most CLIMB, down any drop) and where she can get BACK from. A cell in the first and not the
## second is a pit she can fall into and not climb out of. Printed as clusters; returns how
## many trap cells there are.
const CELL := 0.5
const CLIMB := 0.8
## A step she walks up without jumping (a 45 degree slope over one cell is 0.5).
const WALK := 0.45


func _ledges(space: PhysicsDirectSpaceState3D, skip: Array[RID]) -> int:
	var b: Rect2 = RnlLayout.BOUNDS
	var nx := int(b.size.x / CELL)
	var nz := int(b.size.y / CELL)
	var hs := PackedFloat32Array()
	hs.resize(nx * nz)
	for i in nx:
		for j in nz:
			var x := b.position.x + (i + 0.5) * CELL
			var z := b.position.y + (j + 0.5) * CELL
			var gy := _h(x, z)
			var hit := space.intersect_ray(_ray(Vector3(x, gy + 12.0, z), Vector3(x, gy - 8.0, z), skip))
			hs[i * nz + j] = (hit.position as Vector3).y if not hit.is_empty() else -1000.0
	var player: Node3D = ranch.get("player")
	var sp := player.global_position
	var start := Vector2i(int((sp.x - b.position.x) / CELL), int((sp.z - b.position.y) / CELL))
	var jump := _flood(hs, nx, nz, start, false, CLIMB, 0)
	var jump_wide := _flood(hs, nx, nz, start, false, CLIMB, 1)
	var walk_wide := _flood(hs, nx, nz, start, false, WALK, 1)
	var back := _flood(hs, nx, nz, start, true, CLIMB, 1)
	var n := 0
	n += _clusters("TRAP", nx, nz, b, hs, func(k: int) -> bool: return jump_wide[k] == 1 and back[k] == 0)
	_clusters("NARROW", nx, nz, b, hs, func(k: int) -> bool: return jump[k] == 1 and jump_wide[k] == 0)
	_clusters("JUMPONLY", nx, nz, b, hs, func(k: int) -> bool: return jump_wide[k] == 1 and walk_wide[k] == 0)
	# Where the walk meets the jump-only ground: the steps she has to jump.
	var steps := {}
	for k in nx * nz:
		if walk_wide[k] != 1:
			continue
		var c := Vector2i(k / nz, k % nz)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q := c + d
			if q.x < 0 or q.y < 0 or q.x >= nx or q.y >= nz:
				continue
			var kq := q.x * nz + q.y
			if jump_wide[kq] == 1 and walk_wide[kq] == 0:
				var sq := Vector2i(floori(q.x * CELL / 3.0), floori(q.y * CELL / 3.0))
				if not steps.has(sq):
					steps[sq] = true
					print("STEP %.1f,%.1f rise=%.2f" % [b.position.x + (q.x + 0.5) * CELL,
						b.position.y + (q.y + 0.5) * CELL, hs[kq] - hs[k]])
	var reach := 0
	for k in jump_wide.size():
		reach += jump_wide[k]
	print("MAP5_REACH cells=%d (%.0f m2) of %d" % [reach, reach * CELL * CELL, nx * nz])
	return n


func _clusters(tag: String, nx: int, nz: int, b: Rect2, hs: PackedFloat32Array, pick: Callable) -> int:
	var marked := {}
	for k in nx * nz:
		if pick.call(k):
			marked[Vector2i(k / nz, k % nz)] = true
	var n := 0
	var done := {}
	for c: Vector2i in marked:
		if done.has(c):
			continue
		var stack: Array[Vector2i] = [c]
		done[c] = true
		var cells := 0
		var lo := Vector2(INF, INF)
		var hi := -lo
		var floor_y := INF
		while not stack.is_empty():
			var q: Vector2i = stack.pop_back()
			cells += 1
			var w := Vector2(b.position.x + (q.x + 0.5) * CELL, b.position.y + (q.y + 0.5) * CELL)
			lo = lo.min(w)
			hi = hi.max(w)
			floor_y = minf(floor_y, hs[q.x * nz + q.y])
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if marked.has(q + d) and not done.has(q + d):
					done[q + d] = true
					stack.append(q + d)
		n += cells
		if cells * CELL * CELL >= 6.0:
			print("%s cells=%d area=%.0fm2 x=%.0f..%.0f z=%.0f..%.0f floor=%.1f" % [tag, cells,
				cells * CELL * CELL, lo.x, hi.x, lo.y, hi.y, floor_y])
	return n


## 1 for each cell the flood reaches. Forward: a step to a neighbour may rise at most CLIMB.
## Back (reverse edges): a cell counts if from it the flood's cell can be stepped to.
func _flood(hs: PackedFloat32Array, nx: int, nz: int, start: Vector2i, back: bool, climb: float,
		wide: int) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(nx * nz)
	var stack: Array[Vector2i] = [start]
	seen[start.x * nz + start.y] = 1
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		var hc := hs[c.x * nz + c.y]
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q := c + d
			if q.x < 0 or q.y < 0 or q.x >= nx or q.y >= nz or seen[q.x * nz + q.y] == 1:
				continue
			var hq := hs[q.x * nz + q.y]
			if hq < -999.0:
				continue
			# Forward: c -> q allowed if q is at most CLIMB higher. Back: q -> c allowed.
			var rise := (hq - hc) if not back else (hc - hq)
			if rise > climb:
				continue
			# Her body is about a metre across: no wall (a rise over `climb`) within `wide` cells.
			var blocked := false
			for ox in range(-wide, wide + 1):
				for oz in range(-wide, wide + 1):
					var r := q + Vector2i(ox, oz)
					if r.x >= 0 and r.y >= 0 and r.x < nx and r.y < nz and hs[r.x * nz + r.y] - hq > climb:
						blocked = true
			if blocked:
				continue
			seen[q.x * nz + q.y] = 1
			stack.append(q)
	return seen
