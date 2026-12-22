extends SceneTree
## Where the Company's cart can go: the Depot, and walkable ways from behind it. LATEMAP_DONE.
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	var depot := ranch.get_node(^"Buildings/Depot") as Node3D
	var crate: Vector3 = ranch.call("crate_position")
	print("LATEMAP depot %s yaw %.2f crate %s player %s" % [depot.global_position, depot.global_rotation.y, crate, (ranch.get("player") as Node3D).global_position])
	var Nav: GDScript = load("res://world/pony_nav.gd")
	await Boot.frames(self, 200)
	var back := crate + (crate - depot.global_position).normalized() * 4.0
	for to: Vector2 in [Vector2(66.5, 31.5), Vector2(20, -94), Vector2(0, -60), Vector2(-60, -60), Vector2(94, 0), Vector2(0, 90), Vector2(-90, 0), Vector2(40, 60)]:
		var y: float = ranch.get("rnl_world").call("height_at", to.x, to.y)
		var r: PackedVector3Array = Nav.call("route", back, Vector3(to.x, y, to.y))
		var L := 0.0
		var s := ""
		for i in r.size():
			if i > 0:
				L += r[i].distance_to(r[i - 1])
			s += "(%.0f,%.0f) " % [r[i].x, r[i].z]
		print("LATEMAP to %s end %s len %.0f: %s" % [to, r[-1] if r.size() else Vector3.INF, L, s])
	print("LATEMAP_DONE")
	quit()
