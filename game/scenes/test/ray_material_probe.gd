extends SceneTree
## RAY MATERIAL PROBE (headless, docs/MAP_AUDIT.md round 3): which mesh surface (material) a
## fan of rays from a stand point hits, to name what a frame shows.
##   ... -s res://scenes/test/ray_material_probe.gd -- --from=x,z --look=x,z
const BootIntentScript := preload("res://world/boot_intent.gd")
var from := Vector2.ZERO
var look := Vector2(0, -10)
var mask := 0xFFFFFFFF


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			var p := a.substr(7).split(",")
			from = Vector2(float(p[0]), float(p[1]))
		if a.begins_with("--mask="):
			mask = int(a.substr(7))
		if a.begins_with("--look="):
			var p := a.substr(7).split(",")
			look = Vector2(float(p[0]), float(p[1]))
	_run.call_deferred()


func _surface_of(mi: MeshInstance3D, face: int) -> String:
	var n := 0
	for si in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(si)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var tris := (idx.size() if idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		if face < n + tris:
			var m := mi.mesh.surface_get_material(si)
			return m.resource_name if m != null else "-"
		n += tris
	return "?"


var _tm_cache := {}


## The material of the surface of `mi` the ray from `o` along `d` meets first.
func _surface_by_ray(mi: MeshInstance3D, o: Vector3, d: Vector3) -> String:
	var inv := mi.global_transform.affine_inverse()
	var best := INF
	var name := "?"
	for si in mi.mesh.get_surface_count():
		var key := "%s:%d" % [mi.get_instance_id(), si]
		if not _tm_cache.has(key):
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(si))
			_tm_cache[key] = am.generate_triangle_mesh()
		var r: Dictionary = (_tm_cache[key] as TriangleMesh).intersect_ray(inv * o, inv.basis * d)
		if r.is_empty():
			continue
		var dist := (inv * o).distance_to(r.position)
		if dist < best:
			best = dist
			var m := mi.mesh.surface_get_material(si)
			name = m.resource_name if m != null else "-"
	return name


func _run() -> void:
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	var ranch: Node = null
	for i in 1200:
		await process_frame
		ranch = current_scene
		if ranch != null and ranch.get("rnl_world") != null and ranch.get_node_or_null(^"Rnl/Props") != null:
			break
	for i in 10:
		await physics_frame
	var rnl: Node3D = ranch.get("rnl_world")
	var gy := float(rnl.call("height_at", from.x, from.y))
	var eye := Vector3(from.x, gy + 2.2, from.y)
	var fwd := Vector3(look.x - from.x, 0, look.y - from.y).normalized()
	eye -= fwd * 3.3
	var space := (ranch as Node3D).get_world_3d().direct_space_state
	for yaw_deg in [-30, -20, -10, 0, 10, 20, 30]:
		for pitch_deg in [-20, -14, -10, 0, 8, 16]:
			var d := fwd.rotated(Vector3.UP, deg_to_rad(-yaw_deg))
			d = d.rotated(d.cross(Vector3.UP).normalized(), deg_to_rad(pitch_deg))
			var q := PhysicsRayQueryParameters3D.create(eye, eye + d * 200.0, mask)
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				print("RAY yaw %d pitch %d: sky" % [yaw_deg, pitch_deg])
				continue
			var col := hit.collider as Node
			var mi := col.get_parent() as MeshInstance3D
			var what := String(col.get_path())
			if mi != null:
				what = "%s :: %s" % [mi.name, _surface_by_ray(mi, eye, d)]
			print("RAY yaw %d pitch %d: %.1f m %s normal_y %.2f" % [yaw_deg, pitch_deg,
				eye.distance_to(hit.position), what, (hit.normal as Vector3).y])
	print("RAY_PROBE_OK")
	quit(0)
