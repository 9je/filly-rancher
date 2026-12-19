extends SceneTree
## Which region each big-find spot sits in (friends build check, 2026-12-18).
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	change_scene_to_file("res://world/ranch.tscn")
	for i in 900:
		await process_frame
		if current_scene != null and bool(current_scene.get("boot_done")):
			break
	var r := current_scene
	for id in CanonSpots.ids():
		var s: Vector2 = CanonSpots.entry(id)["spot"]
		var reg: Variant = r.call("_regions_registry").call("region_at", s)
		print("SPOT %s %s -> %s" % [id, s, reg.id if reg != null else "open"])
	for f in r.call("get_region_fences"):
		print("FENCE %s gate %s" % [f.region().id, f.gate_position()])
	quit(0)
