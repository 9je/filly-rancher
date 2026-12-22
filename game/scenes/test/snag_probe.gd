extends SceneTree
## WHAT A PLAYER SNAGS ON between two points in the valley: the real player's own body and mask swept
## along the line, a little above the ground.  -- --lines=x,z,x,z;...      SNAG ... <collider> <its path>
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	var player: CharacterBody3D = ranch.get("player")
	var rnl: Node = (ranch.get("hunt").get("encounters") as Node).get("world")
	var lines := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lines="):
			lines = a.trim_prefix("--lines=")
	await physics_frame
	for l in lines.split(";"):
		var v := l.split_floats(",")
		var a := Vector3(v[0], 0, v[1])
		var b := Vector3(v[2], 0, v[3])
		print("SNAG line %s ground %.2f to %.2f" % [l, float(rnl.call("height_at", a.x, a.z)), float(rnl.call("height_at", b.x, b.z))])
		var seen := {}
		for i in 41:
			var p := a.lerp(b, i / 40.0)
			p.y = float(rnl.call("height_at", p.x, p.z))
			var sh := CapsuleShape3D.new()
			sh.radius = 0.35
			sh.height = 1.3
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = sh
			q.transform = Transform3D(Basis(), p + Vector3(0, 0.65 + 0.12, 0))
			q.collision_mask = player.collision_mask
			q.exclude = [player.get_rid()]
			for hit in root.get_world_3d().direct_space_state.intersect_shape(q, 6):
				var c := hit["collider"] as Node
				var key := str(c.get_path()).right(110) + " shape %d" % hit["shape"]
				if not seen.has(key):
					seen[key] = true
					var cs := (c as CollisionObject3D).shape_owner_get_owner((c as CollisionObject3D).shape_find_owner(hit["shape"])) as Node3D
					var aabb := ""
					if cs is CollisionShape3D and (cs as CollisionShape3D).shape != null:
						var s := (cs as CollisionShape3D).shape
						var bx := s.get_debug_mesh().get_aabb()
						bx = cs.global_transform * bx
						aabb = "%s y %.2f..%.2f (ground %.2f) size %s" % [s.get_class(), bx.position.y, bx.end.y, p.y, bx.size.snapped(Vector3.ONE * 0.1)]
					print("SNAG   at %.1f,%.1f layer %d %s %s" % [p.x, p.z, (c as CollisionObject3D).collision_layer, key, aabb])
	print("SNAG_DONE")
	quit(0)
