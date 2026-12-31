extends SceneTree
## THE WORDS IN THE SAND: every corner of every letter against the sand as it is drawn (never under it, never floating), and no
## word into another, into a card, or under a thing that lies there.     WORDS_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var beach: Node3D = ranch.call("tide_beach")
	var tale: Node3D = beach.get("story")
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * 2 + 330.0)
	tale.call("tick", 1, 2)
	for f: String in ["beach_open", "beach_met"]:
		tale.call("set_flag", f)
	beach.call("show_for_probe")
	await create_timer(3.0).timeout
	var root: Node3D = beach.get("root")
	var sand := (root.find_child("Sand", true, false) as MeshInstance3D).mesh.generate_triangle_mesh()
	var words: Array[Dictionary] = []
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if m.get_script() != null and String((m.get_script() as Script).resource_path).ends_with("sand_writing.gd"):
			m.call("finish")
			var called := "?"
			for l: Dictionary in (tale.get("_names") as Array) + (tale.get("_card_names") as Array):
				if l.n == m:
					called = String(l.get("name", "big at %s" % l.get("at")))
			var v: PackedVector3Array = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var least := INF
			var most := -INF
			var box := Rect2(v[0].x, v[0].z, 0, 0)
			for i in range(0, v.size() - 2, 3):
				box = box.expand(Vector2(v[i].x, v[i].z)).expand(Vector2(v[i + 1].x, v[i + 1].z)).expand(Vector2(v[i + 2].x, v[i + 2].z))
				# The corners, and the middle: a triangle can bridge a bump.
				for p: Vector3 in [v[i], v[i + 1], (v[i] + v[i + 1] + v[i + 2]) / 3.0]:
					var hit := sand.intersect_ray(p + Vector3.UP * 3.0, Vector3.DOWN)
					if not hit.is_empty():
						least = minf(least, p.y - (hit.position as Vector3).y)
						most = maxf(most, p.y - (hit.position as Vector3).y)
			words.append({"name": called, "box": box})
			print("WORDS %-28s %s  over the sand %.3f to %.3f" % [called, box, least, most])
	for i in words.size():
		for j in range(i + 1, words.size()):
			if (words[i].box as Rect2).intersects(words[j].box):
				print("WORDS_OVER %s and %s" % [words[i].name, words[j].name])
	# What lies there: cards, hats, cases, castles, shells.
	var things: Array = []
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m.get_script() != null or not m.is_visible_in_tree():
			continue
		var b := root.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
		if b.size.x < 6.0 and b.size.z < 6.0:
			things.append([m.get_parent().name if m.get_parent() != null else m.name, Rect2(b.position.x, b.position.z, b.size.x, b.size.z)])
	var card := ((load("res://world/game_props.gd") as Script).call("make", &"bch_tag").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.get_aabb()
	for c: Dictionary in tale.get("cards"):
		var b := (c.xf as Transform3D) * card
		things.append(["card", Rect2(b.position.x, b.position.z, b.size.x, b.size.z)])
	for w in words:
		for t: Array in things:
			if (w.box as Rect2).intersects(t[1]):
				print("WORDS_UNDER %s has %s by %s" % [w.name, t[0], (w.box as Rect2).intersection(t[1]).size])
	print("WORDS_DONE")
	quit()
