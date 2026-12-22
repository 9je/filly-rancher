extends SceneTree
## A SECTION THROUGH A BANK: every collider hit from the top down, each 10 cm along a line.
##   -- x0,z0 x1,z1     RIVERD_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var w: Node3D = (load("res://world/rnl_world.gd") as Script).new()
	root.add_child(w)
	w.call("build")
	for i in 4:
		await physics_frame
	var space := w.get_world_3d().direct_space_state
	var ar := OS.get_cmdline_user_args()
	for l in range(0, ar.size(), 2):
		var a := Vector2(float(ar[l].split(",")[0]), float(ar[l].split(",")[1]))
		var b := Vector2(float(ar[l + 1].split(",")[0]), float(ar[l + 1].split(",")[1]))
		for k in int(a.distance_to(b) / 0.1) + 1:
			var p := a.move_toward(b, k * 0.1)
			var y := 30.0
			var got := []
			for h in 5:
				var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, y, p.y), Vector3(p.x, -30, p.y), 0xFFFFFFFF)
				q.hit_back_faces = true
				var r := space.intersect_ray(q)
				if r.is_empty():
					break
				got.append("%s:%.2f" % [String((r.collider as Node).get_parent().name).right(8), r.position.y])
				y = r.position.y - 0.02
			print("RIVERD %s d=%.2f %s" % [p.snapped(Vector2.ONE * 0.1), Wade.depth_at(p.x, p.y), got])
	print("RIVERD_DONE")
	quit()
