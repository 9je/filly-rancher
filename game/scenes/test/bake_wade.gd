extends SceneTree
## Bakes world/wade.gd's two files from the built valley: how deep the hidden floor lies at each
## half metre, and the floor itself as one collision shape.  WADE_BAKE_DONE
##   godot --headless --path game -s res://scenes/test/bake_wade.gd
var _space: PhysicsDirectSpaceState3D


func _initialize() -> void:
	_run.call_deferred()


func _y(x: float, z: float, skip: Array[RID]) -> float:
	var h := _space.intersect_ray(PhysicsRayQueryParameters3D.create(
		Vector3(x, 80, z), Vector3(x, -30, z), CollisionLayers.TERRAIN, skip))
	return -99.0 if h.is_empty() else (h.position as Vector3).y


func _run() -> void:
	var w: Node3D = (load("res://world/rnl_world.gd") as Script).new()
	w.set("wade_off", true)
	root.add_child(w)
	w.call("build")
	for i in 4:
		await physics_frame
	_space = w.get_world_3d().direct_space_state
	var water: Array[RID] = []
	var ground: Array[RID] = []
	for mi: MeshInstance3D in w.get_node(^"Ground").find_children("*", "MeshInstance3D", true, false):
		for b in mi.find_children("*", "StaticBody3D", true, false):
			(water if Wade.is_water(mi) else ground).append((b as StaticBody3D).get_rid())
	for b in w.find_children("*", "StaticBody3D", true, false):
		var id := (b as StaticBody3D).get_rid()
		if not id in water and not id in ground:
			ground.append(id)
	var o: Vector2 = RnlLayout.BOUNDS.position
	var nx := int(RnlLayout.BOUNDS.size.x / Wade.STEP) + 1
	var nz := int(RnlLayout.BOUNDS.size.y / Wade.STEP) + 1
	var top := PackedFloat32Array()
	var dist := PackedFloat32Array()
	top.resize(nx * nz)
	dist.resize(nx * nz)
	var wet := 0
	for j in nz:
		for i in nx:
			var x := o.x + i * Wade.STEP
			var z := o.y + j * Wade.STEP
			var s := _y(x, z, ground)
			var is_wet := s > -90.0 and s > _y(x, z, water) + 0.02
			top[j * nx + i] = s
			dist[j * nx + i] = 1000.0 if is_wet else 0.0
			wet += int(is_wet)
	# Metres to the nearest dry point, two sweeps.
	for back in [false, true]:
		for jj in nz:
			var j := nz - 1 - jj if back else jj
			for ii in nx:
				var i := nx - 1 - ii if back else ii
				var best := dist[j * nx + i]
				for n: Vector2i in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(1, -1)]:
					var a := i + (-n.x if back else n.x)
					var b := j + (-n.y if back else n.y)
					if a >= 0 and b >= 0 and a < nx and b < nz:
						best = minf(best, dist[b * nx + a] + Wade.STEP * Vector2(n).length())
				dist[j * nx + i] = best
	var img := Image.create(nx, nz, false, Image.FORMAT_L8)
	for j in nz:
		for i in nx:
			var d := Wade.value_for(dist[j * nx + i])
			img.set_pixel(i, j, Color(d, d, d))
	var at := func(i: int, j: int) -> Vector3:
		return Vector3(o.x + i * Wade.STEP, top[j * nx + i] - Wade.depth_of(img.get_pixel(i, j).r), o.y + j * Wade.STEP)
	var faces := PackedVector3Array()
	for j in nz - 1:
		var run := -1
		for i in nx:
			var kind := 0  # 0 dry, 1 sloping, 2 full depth
			if i < nx - 1:
				var lo := INF
				var hi := 0.0
				for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
					if top[(j + c.y) * nx + i + c.x] < -90.0:
						lo = -1.0
					var v := img.get_pixel(i + c.x, j + c.y).r
					lo = minf(lo, v)
					hi = maxf(hi, v)
				kind = 0 if hi <= 0.0 or lo < 0.0 else (2 if lo >= 1.0 else 1)
			if run >= 0 and kind != 2:
				faces.append_array([at.call(run, j), at.call(i, j), at.call(i, j + 1),
					at.call(run, j), at.call(i, j + 1), at.call(run, j + 1)])
				run = -1
			if kind == 2 and run < 0:
				run = i
			if kind == 1:
				faces.append_array([at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1),
					at.call(i, j), at.call(i + 1, j + 1), at.call(i, j + 1)])
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	print("WADE_BAKE wet=%d of %d tris=%d err=%d/%d" % [wet, nx * nz, faces.size() / 3,
		ResourceSaver.save(shape, Wade.SHAPE, ResourceSaver.FLAG_COMPRESS),
		ResourceSaver.save(img, Wade.MAP, ResourceSaver.FLAG_COMPRESS)])
	print("WADE_BAKE_DONE")
	quit()
