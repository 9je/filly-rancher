extends SceneTree
## FLOATING AND SUNK THINGS (owner 2026-12-22, "trees especially floating ones"), headless: every tree
## and prop drawn in the valley and on the hills round it (placed, dressing, the backdrop's, the rim's
## tree lines, the game's own), its foot against the DRAWN ground under it: the valley floor, the
## backdrop's hills, the rim. A tree's foot is the middle of its lowest tenth.
##  FLOAT <name> <node> at= gap=<m over the ground> h=   gap over --gap= (0.35)
##  SUNK  <name> <node> at= gap=  more than half its height under
## Run it with a real renderer (gpu_run.sh): the headless one lacks the meshes made at start.
##   -s res://scenes/test/float_probe.gd -- [--gap=0.35] [--fix=<abs json>]    FLOATS_DONE
## --fix: how far each has to move to stand on the topmost drawn ground, for tools/valley_sizes.py.
const Boot := preload("res://scenes/test/ps_boot.gd")
const SEEN := 1 << 20
var _feet := {}
var _n := 0
var _seen := 0
var _gap := 0.35
var _fix := {}
## Things that lie on other things on purpose.
const STACKED := ["barrel", "crate", "haybale", "juice", "daniels", "teatherball", "airballoon", "plantpot",
	"applebucket", "couch", "picnictable", "soda_case", "cloudom", "catapult"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var fix_to := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gap="):
			_gap = float(a.substr(6))
		if a.begins_with("--fix="):
			fix_to = a.substr(6)
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	var rnl: RnlWorld = ranch.get("rnl_world")
	var body := StaticBody3D.new()
	body.collision_layer = SEEN
	body.collision_mask = 0
	var back: Node = rnl.get_node(^"Backdrop")
	var ground: Array[Node] = rnl.get_node(^"Ground").find_children("*", "MeshInstance3D", true, false)
	for n: Node in back.find_children("*", "MeshInstance3D", true, false):
		if not _is_tree(n as MeshInstance3D) and not _is(n as MeshInstance3D, "cloud"):
			ground.append(n)
	ground.append_array(ranch.find_children("Rim*", "MeshInstance3D", true, false))
	ground.append_array(rnl.find_children("*hill*", "MeshInstance3D", true, false))
	for mi: MeshInstance3D in ground:
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var cs := CollisionShape3D.new()
		var tri := mi.mesh.create_trimesh_shape()
		if tri == null:
			continue
		tri.backface_collision = true
		cs.shape = tri
		cs.transform = mi.global_transform
		body.add_child(cs)
	# Hills placed as props: a headless MultiMesh keeps no copies, the placements do.
	for key: String in rnl.placements:
		if key.contains("hill") and rnl.lib_meshes.has(key):
			for raw: Variant in rnl.placements[key].xf:
				var cs := CollisionShape3D.new()
				cs.shape = (rnl.lib_meshes[key] as Mesh).create_trimesh_shape()
				cs.transform = RnlWorld.to_godot(raw)
				body.add_child(cs)
	ranch.add_child(body)
	for i in 4:
		await physics_frame
	var space := (ranch as Node3D).get_world_3d().direct_space_state
	for key: String in rnl.placements:
		var mesh: Mesh = rnl.lib_meshes.get(key)
		if mesh == null or key.contains("hill") or key.contains("cloudom") or key.contains("bridge"):
			continue
		for i in (rnl.placements[key].xf as Array).size():
			var xf := RnlWorld.to_godot(rnl.placements[key].xf[i])
			if RnlLayout.cleared(xf.origin.x, xf.origin.z):
				continue
			xf.origin.y += rnl.pad_delta(xf.origin.x, xf.origin.z)
			_one(space, key, "placed", mesh, xf, key.to_lower().contains("tree"), "placed/%s/%d" % [key, int(rnl.source_index(key, i))])
	var row := -1
	for r: Array in JSON.parse_string(FileAccess.get_file_as_string(RnlWorld.DRESSING)):
		row += 1
		var key := String(r[0])
		var mesh: Mesh = rnl.lib_meshes.get(key)
		if mesh == null or RnlWorld.DRESS_SKIP.any(func(k: String) -> bool: return key.begins_with(k)):
			continue
		_one(space, key, "dressing", mesh, rnl.dressing_xf(r, mesh, key), key.contains("tree"), "dressing//%d" % row)
	for mi: MeshInstance3D in back.find_children("*", "MeshInstance3D", true, false):
		if _is_tree(mi) and mi.is_visible_in_tree():
			_one(space, String(mi.name), "backdrop", mi.mesh, mi.global_transform, true, "backdrop//%s" % mi.name)
	for n: Node in ranch.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or rnl.is_ancestor_of(mi) or not mi.is_visible_in_tree() or not _is_tree(mi):
			continue
		_one(space, String(mi.name), String(ranch.get_path_to(mi)), mi.mesh, mi.global_transform, true)
	if fix_to != "":
		FileAccess.open(fix_to, FileAccess.WRITE).store_string(JSON.stringify(_fix))
	print("FLOATS_DONE floating=%d of %d" % [_n, _seen])
	quit()


static func _is(mi: MeshInstance3D, word: String) -> bool:
	if mi.mesh == null:
		return false
	for si in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(si)
		if m != null and String(m.resource_name).to_lower().contains(word):
			return true
	return false


static func _is_tree(mi: MeshInstance3D) -> bool:
	return _is(mi, "tree") or String(mi.name).to_lower().contains("tree")


func _foot(mesh: Mesh, tree: bool) -> Vector3:
	if not _feet.has(mesh):
		var box := mesh.get_aabb()
		var c := box.get_center()
		c.y = box.position.y
		if tree:
			var sum := Vector3.ZERO
			var n := 0
			for si in mesh.get_surface_count():
				for v: Vector3 in mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
					if v.y <= box.position.y + box.size.y * 0.1:
						sum += v
						n += 1
			c = Vector3(sum.x / n, box.position.y, sum.z / n) if n > 0 else c
		_feet[mesh] = c
	return _feet[mesh]


func _one(space: PhysicsDirectSpaceState3D, called: String, where: String, mesh: Mesh, xf: Transform3D, tree: bool, id: String = "") -> void:
	_seen += 1
	var p := xf * _foot(mesh, tree)
	var h := (xf * mesh.get_aabb()).size.y
	# The topmost drawn ground there: the lowest of five spots round the trunk, so no root hangs.
	var top := INF
	for o: Vector2 in [Vector2.ZERO, Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.3), Vector2(0, -0.3)]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x + o.x, p.y + 90.0, p.z + o.y),
			Vector3(p.x + o.x, p.y - 200.0, p.z + o.y), SEEN))
		if not hit.is_empty():
			top = minf(top, (hit.position as Vector3).y)
	if top == INF:
		print("NOGROUND %s %s at=%s h=%.1f" % [called, where, p.snapped(Vector3.ONE * 0.1), h])
		return
	var best := p.y - top
	if STACKED.any(func(k: String) -> bool: return called.contains(k)):
		return
	if id != "" and (best > 0.2 or best < -maxf(h * 0.3, 0.6)):
		_fix[id] = snappedf(-best - 0.05, 0.01)
	if best > _gap:
		_n += 1
		print("FLOAT %s %s at=%s gap=%.2f h=%.1f" % [called, where, p.snapped(Vector3.ONE * 0.1), best, h])
	elif best < -h * 0.5:
		print("SUNK %s %s at=%s gap=%.2f h=%.1f" % [called, where, p.snapped(Vector3.ONE * 0.1), best, h])
