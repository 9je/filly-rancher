extends SceneTree
## TUMBLE'S TOUR SHOTS FROM EVERY SIDE (ranch.gd _tour_eye): for each stop, 24 ways of walking up to it; how many get an open lens
## and how many are left with the camera she had. headless, no arguments.   TOUR_EYES_DONE
const BootIntentScript := preload("res://world/boot_intent.gd")
const Ground := preload("res://world/open_ground.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	var r: Node = null
	for i in 4000:
		await process_frame
		r = current_scene
		if r != null and bool(r.get("boot_done")):
			break
	for i in 20:
		await physics_frame
	var ground := float((r.get("player") as Node3D).global_position.y)
	for goal: StringName in [&"pens", &"catch", &"market", &"send", &"shop", &"sell"]:
		var found: Array = r.call("_guide_place", goal)
		var where := found[0] as Node3D if not found.is_empty() else null
		if where == null:
			continue
		var at := where.global_position
		var ways := {"asked": 0, "straight": 0, "moved": 0, "shut": 0}
		for n in 24:
			var p := at + Vector3(cos(TAU * n / 24), 0, sin(TAU * n / 24)) * 8.6
			p.y = ground
			if Ground.room(p.x, p.z) < 0.5:
				continue
			ways.asked += 1
			var dir := ((at - p) * Vector3(1, 0, 1)).normalized()
			var side := dir.cross(Vector3.UP).normalized()
			var got: Array = r.call("_tour_eye", p, dir, side, at + Vector3.UP)
			var plain := p - dir * 5.5 + side * 3.2 + Vector3(0, 4.4, 0)
			if (got[0] as Vector3).distance_to(plain) < 0.1:
				ways.straight += 1
			elif Ground.room(got[0].x, got[0].z) >= 0.9 and (got[0] as Vector3).distance_to(p) < 9.0:
				ways.moved += 1
			else:
				ways.shut += 1
				print("  shut in at (%.1f, %.1f)" % [p.x, p.z])
		print("TOUR %s at %s: %s" % [goal, at, ways])
	print("TOUR_EYES_DONE")
	quit()
