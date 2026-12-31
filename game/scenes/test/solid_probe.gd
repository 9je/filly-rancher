extends SceneTree
## WHAT IS SOLID AND NOT ON THE MAP OF OPEN GROUND (world/open_ground.gd): the pony games are laid out by that map first.
##   -s res://scenes/test/solid_probe.gd      SOLID {json}, a body: where, how far, how much of it the map has as open
const Boot := preload("res://scenes/test/ps_boot.gd")
const OpenGround := preload("res://world/open_ground.gd")
var ranch: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	for f in ranch.call("get_region_fences"):
		f.call("set_open", true)
	await process_frame
	await physics_frame
	await physics_frame
	var ter: Node = ranch.get("terrain")
	var space := ranch.get_world_3d().direct_space_state
	var ball := PhysicsShapeQueryParameters3D.new()
	ball.shape = SphereShape3D.new()
	(ball.shape as SphereShape3D).radius = 0.35
	ball.collision_mask = CollisionLayers.TERRAIN | CollisionLayers.PROPS
	var got := {}
	for j in OpenGround.H:
		for i in OpenGround.W:
			var x := OpenGround.CORNER.x + (i + 0.5) * OpenGround.CELL
			var z := OpenGround.CORNER.y + (j + 0.5) * OpenGround.CELL
			var room := OpenGround.room(x, z)
			if room < 1.0:
				continue
			var y := float(ter.call("height_at", x, z))
			ball.transform.origin = Vector3(x, y + 0.85, z)
			var hits := {}
			for h: Dictionary in space.intersect_shape(ball, 6):
				hits[h.collider] = "solid"
			var up := PhysicsRayQueryParameters3D.create(Vector3(x, y + 0.5, z), Vector3(x, y + 16.0, z), ball.collision_mask)
			up.hit_back_faces = true
			var roof := space.intersect_ray(up)
			if not roof.is_empty() and not hits.has(roof.collider):
				hits[roof.collider] = "roof %.0f" % ((roof.position as Vector3).y - y)
			for b: Node in hits:
				if b is CharacterBody3D:
					continue
				var k := "%s | %s" % [ranch.get_path_to(b), hits[b]]
				if String(b.name).begins_with("@"):
					# (Whose is it? The first script up from it, and what is drawn beside it.)
					var up_from: Node = b
					while up_from != null and up_from.get_script() == null:
						up_from = up_from.get_parent()
					k += " of %s with %s at %s" % [(up_from.get_script() as Script).resource_path.get_file() if up_from != null else "?",
						b.get_parent().get_children().slice(0, 3).map(func(c: Node) -> String: return String(c.name)), (b as Node3D).global_position.snapped(Vector3.ONE * 0.1)]
				if String(b.name) in ["BackdropSolids", "PropSolids", "TreeTrunks", "ShowStand"]:
					k += " @ %d %d" % [roundi(x / 4.0) * 4, roundi(z / 4.0) * 4]
				var e: Array = got.get(k, [0, INF, INF, -INF, -INF, 0.0])
				got[k] = [e[0] + 1, minf(e[1], x), minf(e[2], z), maxf(e[3], x), maxf(e[4], z), maxf(e[5], room)]
	var all := got.keys()
	all.sort_custom(func(a: String, b: String) -> bool: return got[a][5] > got[b][5])
	for k: String in all:
		print("SOLID ", JSON.stringify([k, got[k]]))
	print("SOLID_DONE")
	quit(0)
