extends GutTest
## NO TWO BOXES OF A CASINO MACHINE END ON THE SAME PLANE in two colors: they flicker (owner 2026-12-24, "side of
## cloud drop is glitching and flickery").
const Hall := preload("res://world/palace_interior.gd")


func test_no_flush_faces() -> void:
	var hall: Node3D = Hall.new()
	add_child_autofree(hall)
	hall.call("build")
	await wait_physics_frames(3)
	var bad: Array[String] = []
	var seen := 0
	for cab: Node in hall.find_children("*Cabinet", "Node3D", true, false):
		var boxes: Array = []
		for m: MeshInstance3D in cab.find_children("*", "MeshInstance3D", true, false):
			if m.mesh is BoxMesh and m.is_visible_in_tree():
				var xf := (cab as Node3D).global_transform.affine_inverse() * m.global_transform
				if absf(absf(xf.basis.x.normalized().x) - 1.0) < 0.001 and absf(absf(xf.basis.y.normalized().y) - 1.0) < 0.001:
					boxes.append(xf * m.mesh.get_aabb())
		seen += boxes.size()
		for i in boxes.size():
			for j in range(i + 1, boxes.size()):
				var a: AABB = boxes[i]
				var b: AABB = boxes[j]
				for ax in 3:
					for side in 2:
						var pa := a.position[ax] + a.size[ax] * side
						var pb := b.position[ax] + b.size[ax] * side
						if absf(pa - pb) > 0.0015:
							continue
						var over := 1.0
						for o in 3:
							if o != ax:
								over = minf(over, minf(a.end[o], b.end[o]) - maxf(a.position[o], b.position[o]))
						# (Undersides are never seen.)
						if over > 0.02 and not (ax == 1 and side == 0):
							bad.append("%s: %s and %s on axis %d" % [cab.name, a, b, ax])
	assert_gt(seen, 5, "there are boxes to look at")
	assert_eq(bad, [] as Array[String], "\n".join(bad))
