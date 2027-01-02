extends SceneTree
## WHAT HOLDS YOU HERE? The solids round a spot and how far she gets from it, each way, on foot and with a jump, by her own body.
##   -- --people --at=-72.9,3.5,39.5[;x,y,z...]     POCKET <at> ...   POCKET_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	for i in 240:
		await physics_frame
	var player: CharacterBody3D = ranch.get("player")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			for s in a.substr(5).split(";"):
				var v := s.split_floats(",")
				_look(player, Vector3(v[0], v[1], v[2]))
				_whose(ranch, Vector3(v[0], v[1], v[2]))
				await _push(ranch, player, Vector3(v[0], v[1], v[2]))
	print("POCKET_DONE")
	quit()


func _look(p: CharacterBody3D, at: Vector3) -> void:
	var space := p.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 1.3
	q.shape = ball
	q.transform.origin = at + Vector3.UP * 0.5
	q.collision_mask = p.collision_mask
	q.exclude = [p.get_rid()]
	print("POCKET %s, floor angle %.0f" % [at, rad_to_deg(p.floor_max_angle)])
	for h: Dictionary in space.intersect_shape(q, 24):
		var b := h.collider as CollisionObject3D
		var cs := b.shape_owner_get_owner(b.shape_find_owner(h.shape)) as CollisionShape3D
		var sh := b.shape_owner_get_shape(b.shape_find_owner(h.shape), 0)
		if sh is ConcavePolygonShape3D:
			_roof(sh, cs, at)
			continue
		print("  %s %s at %s size %s" % [b.get_path(), sh.get_class(), (cs.global_position - at).snappedf(0.01) if cs else "", sh.get("size") if sh is BoxShape3D else ([sh.get("radius"), sh.get("height")] if sh is CylinderShape3D or sh is CapsuleShape3D else "")])
	for up in [0.0, 0.4, 0.8, 1.2]:
		var far := PackedStringArray()
		for i in 16:
			var t := Transform3D(p.global_basis, at)
			var hit := KinematicCollision3D.new()
			if p.test_move(t, Vector3.UP * (up + 0.02), hit):
				far.append("roof")
				break
			t.origin += Vector3.UP * (up + 0.02)
			var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
			far.append("%.1f" % (hit.get_travel().length() if p.test_move(t, way * 3.0, hit) else 3.0))
		print("  up %.1f: %s" % [up, " ".join(far)])


var _done := {}


## Of a mesh's solid: how low and how high it is within her reach, once.
func _roof(sh: ConcavePolygonShape3D, cs: CollisionShape3D, at: Vector3) -> void:
	if _done.has([sh, at]):
		return
	_done[[sh, at]] = true
	var f := sh.get_faces()
	var lo := INF
	var hi := -INF
	for i in range(0, f.size(), 3):
		var m := cs.global_transform * ((f[i] + f[i + 1] + f[i + 2]) / 3.0) - at
		if Vector2(m.x, m.z).length() < 1.0:
			lo = minf(lo, m.y)
			hi = maxf(hi, m.y)
	print("  mesh of %s, %s, from %.2f to %.2f" % [cs.get_parent().name, (cs.global_position - at).snappedf(0.01), lo, hi])
	print("  the solid: %s" % (cs.global_transform * AABB(f[0], Vector3.ZERO).merge(_box(f))))


## What is drawn there.
func _whose(ranch: Node, at: Vector3) -> void:
	for n: Node in ranch.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (n as MultiMeshInstance3D).multimesh
		if mm == null or mm.mesh == null or mm.transform_format != MultiMesh.TRANSFORM_3D:
			continue
		for i in mm.instance_count:
			var t := (n as Node3D).global_transform * mm.get_instance_transform(i)
			if t.origin.distance_to(at) < 20.0 and (t * mm.mesh.get_aabb()).grow(0.1).has_point(at + Vector3.UP * 0.5):
				print("  drawn: %s no. %d at %s" % [ranch.get_path_to(n), i, t.origin.snappedf(0.01)])


	for n: Node in ranch.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var box := mi.global_transform * mi.get_aabb()
		if box.size.length() < 60.0 and box.grow(0.1).has_point(at + Vector3.UP * 0.5):
			print("  drawn: %s, box %s to %s" % [ranch.get_path_to(n), (box.position - at).snappedf(0.1), (box.end - at).snappedf(0.1)])


## With the keys: each way a second and a half, then the same with jumps.
func _push(ranch: Node, p: CharacterBody3D, at: Vector3) -> void:
	for jump in [false, true]:
		var far := PackedStringArray()
		for w in [["move_forward"], ["move_forward", "move_right"], ["move_right"], ["move_right", "move_back"], ["move_back"], ["move_back", "move_left"], ["move_left"], ["move_left", "move_forward"]]:
			p.global_position = at
			p.velocity = Vector3.ZERO
			for i in 20:
				await physics_frame
			var was := p.global_position
			for a in w:
				Input.action_press(a)
			for i in 90:
				if jump and i % 30 == 5:
					Input.action_press(&"jump")
				elif jump and i % 30 == 12:
					Input.action_release(&"jump")
				await physics_frame
			for a in w:
				Input.action_release(a)
			Input.action_release(&"jump")
			far.append("%.1f" % ((p.global_position - was) * Vector3(1, 0, 1)).length())
		print("  keys%s: %s  floor %s" % [" and jumps" if jump else "", " ".join(far), p.is_on_floor()])


static func _box(f: PackedVector3Array) -> AABB:
	var b := AABB(f[0], Vector3.ZERO)
	for v in f:
		b = b.expand(v)
	return b
