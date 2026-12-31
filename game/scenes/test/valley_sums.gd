extends SceneTree
## THE VALLEY IN NUMBERS, for asking without a picture (headless):  -- --out=<abs folder>      SUMS_DONE
##   cells.bin    a float each: BOUNDS a meter apart, row by row: ground, water, open_ground's room, the hill as drawn (or -99), and
##                whether a pony's body fits there (1)
##   pond.bin     round the last pond of winter, a quarter meter apart: ground, hill as drawn, snow or ice as drawn, the highest solid
##   things.tsv   all that is drawn: path, x, y, z, how wide, how high          trees.tsv   the valley's trees
const Boot := preload("res://scenes/test/ps_boot.gd")
const Layers := preload("res://world/collision_layers.gd")
const Ground := preload("res://world/open_ground.gd")
const POND := Rect2(38, -150, 42, 34)
const MINE := 1 << 20
var out := ""
var ranch: Node3D
var space: PhysicsDirectSpaceState3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	_run.call_deferred()


func _top(x: float, z: float, mask: int, only := "", from := 60.0) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, from, z), Vector3(x, -20, z), mask)
	var past: Array[RID] = []
	for i in 12:
		q.exclude = past
		var hit := space.intersect_ray(q)
		if hit.is_empty() or only == "" or String((hit.collider as Node).name).begins_with(only):
			return hit
		past.append(hit.rid)
	return {}


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	(ranch.get("_world") as Object).call("pin", 1, 0)
	var places: Node3D = ranch.call("valley_places")
	while not bool(places.call("ready_all")):
		await process_frame
	for i in 120:
		await physics_frame
	space = ranch.get_world_3d().direct_space_state
	var rnl: Object = ranch.get("rnl_world")
	var me: CharacterBody3D = ranch.get("player")
	var fit := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.42
	body.height = 1.3
	fit.shape = body
	fit.collision_mask = Layers.WORLD
	var b := RnlLayout.BOUNDS
	var f := FileAccess.open(out + "/cells.bin", FileAccess.WRITE)
	for j in int(b.size.y):
		for i in int(b.size.x):
			var x := b.position.x + i + 0.5
			var z := b.position.y + j + 0.5
			var y: float = rnl.call("height_at", x, z)
			f.store_float(y)
			f.store_float(rnl.call("surface_at", x, z))
			f.store_float(Ground.room(x, z))
			var hill := _top(x, z, Layers.CANOPY, "RimLensStop")
			f.store_float(hill.position.y if not hill.is_empty() else -99.0)
			fit.transform.origin = Vector3(x, y + 1.05, z)
			fit.exclude = [me.get_rid()]
			f.store_float(1.0 if space.intersect_shape(fit, 1).is_empty() else 0.0)
	f.close()
	# What is drawn of the pond, as something a ray can meet.
	var ice: Node3D = (places.get("up") as Dictionary)["ice"]
	var drawn := StaticBody3D.new()
	drawn.name = "Drawn"
	drawn.collision_layer = MINE
	drawn.collision_mask = 0
	ranch.add_child(drawn)
	for mi: MeshInstance3D in ice.find_children("*", "MeshInstance3D", true, false):
		if mi.get_parent() == ice and mi.is_visible_in_tree() and mi.mesh != null:
			var cs := CollisionShape3D.new()
			cs.shape = mi.mesh.create_trimesh_shape()
			drawn.add_child(cs)
			cs.global_transform = mi.global_transform
			(cs.shape as ConcavePolygonShape3D).backface_collision = true
	for i in 3:
		await physics_frame
	f = FileAccess.open(out + "/pond.bin", FileAccess.WRITE)
	var hits := {}
	for j in int(POND.size.y * 4):
		for i in int(POND.size.x * 4):
			var x := POND.position.x + (i + 0.5) * 0.25
			var z := POND.position.y + (j + 0.5) * 0.25
			f.store_float(rnl.call("height_at", x, z))
			var hill := _top(x, z, Layers.CANOPY, "RimLensStop")
			f.store_float(hill.position.y if not hill.is_empty() else -99.0)
			var snow := _top(x, z, MINE)
			f.store_float(snow.position.y if not snow.is_empty() else -99.0)
			var hard := _top(x, z, Layers.WORLD)
			f.store_float(hard.position.y if not hard.is_empty() else -99.0)
			if not hard.is_empty():
				var n := String((hard.collider as Node).get_path())
				if not hits.has(n):
					hits[n] = [0, x, z, hard.position.y]
				hits[n][0] += 1
	f.close()
	for n: String in hits:
		print("POND %s %s" % [n, hits[n]])
	f = FileAccess.open(out + "/things.tsv", FileAccess.WRITE)
	for n: GeometryInstance3D in ranch.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree():
			continue
		var box := n.global_transform * n.get_aabb()
		var c := box.get_center()
		if absf(c.x) > 170 or absf(c.z) > 170:
			continue
		f.store_line("%s\t%s\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f" % [ranch.get_path_to(n), n.get_class(), c.x, c.y, c.z, maxf(box.size.x, box.size.z), box.size.y])
	f.close()
	f = FileAccess.open(out + "/trees.tsv", FileAccess.WRITE)
	for t: Vector3 in rnl.get("tree_spots"):
		f.store_line("%.2f\t%.2f\t%.2f" % [t.x, t.y, t.z])
	f.close()
	# Steven, from where he is first seen: what stands between.
	var river: Node3D = (places.get("up") as Dictionary)["river"]
	var head := (river.get("_all") as Node3D).global_position
	print("STEVEN foot %s" % head)
	for eye: Vector3 in [Vector3(-6, 0, 45), Vector3(-7.5, 0, 42), Vector3(-6, 0, 41), Vector3(-9, 0, 45), Vector3(-6, 0, 48), Vector3(-3, 0, 45)]:
		eye.y = float(rnl.call("height_at", eye.x, eye.z)) + 2.2
		for up: float in [3.0, 4.0, 5.2, 6.2]:
			var q := PhysicsRayQueryParameters3D.create(eye, head + Vector3(0, up, 0), Layers.WORLD | Layers.CANOPY)
			var seen: Array = []
			var past: Array[RID] = []
			for i in 8:
				q.exclude = past
				var hit := space.intersect_ray(q)
				if hit.is_empty():
					break
				past.append(hit.rid)
				seen.append("%s %s" % [(hit.collider as Node).name, (hit.position as Vector3).snappedf(0.1)])
			print("SIGHT %s up %.1f %s" % [eye.snappedf(0.1), up, seen])
	await _walk_out(rnl)
	print("SUMS_DONE")
	quit()


## A body as big as hers every 6 m round the valley, 16 m in: out at a run for 6 s, hopping, and back in for 3. Does the hill stop it, does it
## end up under the grass or on top of the hill, and does it come loose again?
func _walk_out(rnl: Object) -> void:
	var b := RnlLayout.BOUNDS
	var all: Array = []
	for i in 172:
		var p: Vector2
		var out_way: Vector2
		var side := i / 43
		var k := (i % 43 + 0.5) / 43.0
		match side:
			0: p = Vector2(b.position.x + b.size.x * k, b.position.y + 16); out_way = Vector2(0, -1)
			1: p = Vector2(b.position.x + b.size.x * k, b.end.y - 22); out_way = Vector2(0, 1)
			2: p = Vector2(b.position.x + 16, b.position.y + b.size.y * k); out_way = Vector2(-1, 0)
			_: p = Vector2(b.end.x - 16, b.position.y + b.size.y * k); out_way = Vector2(1, 0)
		var c := CharacterBody3D.new()
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.42
		cap.height = 1.3
		cs.shape = cap
		cs.position.y = 0.65
		c.add_child(cs)
		c.collision_layer = 0
		c.collision_mask = (ranch.get("player") as CharacterBody3D).collision_mask
		ranch.add_child(c)
		c.global_position = Vector3(p.x, float(rnl.call("height_at", p.x, p.y)) + 0.1, p.y)
		all.append([c, out_way, c.global_position, -99.0, c.global_position])
	for t in 540:
		for w: Array in all:
			var c: CharacterBody3D = w[0]
			var way: Vector2 = w[1] if t < 360 else -(w[1] as Vector2)
			c.velocity = Vector3(way.x * 7.8, 7.0 if c.is_on_floor() and t % 40 == 0 and t < 360 else c.velocity.y - 18.0 / 60.0, way.y * 7.8)
			c.move_and_slide()
			w[3] = maxf(w[3], c.global_position.y - float(rnl.call("height_at", c.global_position.x, c.global_position.z)))
			if t == 359:
				w[4] = c.global_position
		await physics_frame
	# Those that did not come back: is there no way at all, or was there a house in it?
	var fast: Array = all.filter(func(w: Array) -> bool: return (w[4] as Vector3).distance_to((w[0] as Node3D).global_position) < 3.0)
	for w: Array in fast:
		w.append(0.0)
	for k in 8:
		for w: Array in fast:
			(w[0] as Node3D).global_position = w[4]
		for t in 60:
			for w: Array in fast:
				var c: CharacterBody3D = w[0]
				c.velocity = Vector3(cos(TAU * k / 8.0) * 7.8, c.velocity.y - 0.3 if t != 5 else 6.0, sin(TAU * k / 8.0) * 7.8)
				c.move_and_slide()
				w[5] = maxf(w[5], c.global_position.distance_to(w[4]))
			await physics_frame
	for w: Array in all:
		var at: Vector3 = w[4]
		var hill := _top(at.x, at.z, Layers.CANOPY, "RimLensStop")
		var over := float(hill.position.y) - at.y if not hill.is_empty() else -99.0
		var back := (w[0] as Node3D).global_position
		print("WALK from %s to %s high %.1f %s back %.1f%s" % [(w[2] as Vector3).snappedf(0.1), at.snappedf(0.1), w[3],
			"UNDER %.1f" % over if over > 0.3 else "ok", at.distance_to(back) if w.size() < 6 else w[5], " STUCK" if w.size() > 5 and float(w[5]) < 4.0 else ""])
		(w[0] as Node).queue_free()
