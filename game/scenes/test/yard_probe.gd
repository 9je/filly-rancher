extends SceneTree
## WHO WAITS IN THE PEN YARD CAN LEAVE IT (follower_line.gd home_at; LINE_STUCK at (-93, 9) on five days, 2026-12-27): what is solid
## there, and the way from where they huddle to each pen's gate.   --headless ... -- --people    YARD_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Nav := preload("res://world/pony_nav.gd")
const LayersScript := preload("res://world/collision_layers.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	ranch.set("_interactive", true)
	for i in 400:
		await physics_frame
	var line: Node = ranch.get("follower_line")
	var home: Vector3 = line.get("home_at")
	var space := ranch.get_world_3d().direct_space_state
	print("YARD home %s nav %s" % [home, Nav.is_ready()])
	for i in 6:
		var at: Vector3 = line.call("_grounded", home + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 1.8 * (1.0 if i > 0 else 0.3))
		var q := PhysicsShapeQueryParameters3D.new()
		var ball := SphereShape3D.new()
		ball.radius = 0.6
		q.shape = ball
		q.transform.origin = at + Vector3.UP * 0.85
		q.collision_mask = LayersScript.PONY_WALKABLE
		var hit := space.intersect_shape(q, 6).map(func(h: Dictionary) -> String: return str((h.collider as Node).get_path()).trim_prefix("/root/Ranch/"))
		var ways: Array[String] = []
		for to: Vector3 in [Vector3(-96.1, 3, 14.5), Vector3(-96.1, 3, 24), Vector3(-115.9, 3, 12), Vector3(-80, 3, 0)]:
			var r: PackedVector3Array = Nav.route(at, to)
			var first := r[0] if r.size() > 0 else Vector3.INF
			ways.append("%d corners, starts %.1f m off, ends %.1f m off%s" % [r.size(), Vector2(first.x - at.x, first.z - at.z).length() if r.size() > 0 else -1.0,
				Vector2(r[-1].x - to.x, r[-1].z - to.z).length() if r.size() > 0 else -1.0, " " + str(Array(r).slice(0, 3).map(func(v: Vector3) -> String: return "%.1f,%.1f" % [v.x, v.z]))])
		print("YARD spot %d (%.1f, %.1f, %.1f) solid %s | %s" % [i, at.x, at.y, at.z, hit, " | ".join(ways)])
	# Clear ground for the huddle (3 m round), by how near both gates it is.
	var found: Array = []
	for x in range(-104, -83):
		for z in range(-6, 32):
			var at: Vector3 = line.call("_grounded", Vector3(x, 0, z))
			var q := PhysicsShapeQueryParameters3D.new()
			var drum := CylinderShape3D.new()
			drum.radius = 3.0
			drum.height = 1.2
			q.shape = drum
			q.transform.origin = at + Vector3.UP * 1.2
			q.collision_mask = LayersScript.PONY_WALKABLE | LayersScript.PONY | LayersScript.PROPS
			if not space.intersect_shape(q, 1).is_empty():
				continue
			var r: PackedVector3Array = Nav.route(at, Vector3(-93, 3, 12))
			if r.is_empty() or Vector2(r[0].x - x, r[0].z - z).length() > 0.3:
				continue
			found.append([maxf(Vector2(x + 96.1, z - 12.0).length(), Vector2(x + 96.1, z - 24.0).length()), x, z, "%.1f" % at.y])
	found.sort()
	for f: Array in found.slice(0, 25):
		print("YARD clear ", f)
	print("YARD_DONE")
	quit()
