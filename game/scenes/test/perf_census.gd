extends SceneTree
## WHAT FILLS THE WORST VIEW (playtest 2026-12-21 N5/N14): perf_map.gd found views drawing
## 6000+ draws and 9000 objects. At a spot and direction (default the worst, x=0 z=-120 looking
## 180), every visible GeometryInstance3D whose box is in the camera frustum is counted by its
## path two levels under the scene root, with how many cast shadows, how many have no
## visibility range, and how many are farther than 60 m. Prints CENSUS lines, biggest first.
const Boot := preload("res://scenes/test/ps_boot.gd")

var ranch: Node


func _initialize() -> void:
	create_timer(400.0).timeout.connect(func() -> void:
		print("CENSUS_TIMEOUT")
		quit(3))
	_run.call_deferred()


func _run() -> void:
	ranch = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	await Boot.frames(self, 60)
	while Cinematic.shared(self).playing:
		await process_frame
	var spots := [[Vector3(0, 0, -60), 180], [Vector3(-100, 0, 12), 270]]
	for s: Array in spots:
		var at: Vector3 = ranch.call("_ground_point", s[0])
		ranch.call("_place_player", at + Vector3(0, 0.1, 0), 0.0)
		(ranch.get("_rig") as Node3D).global_rotation.y = deg_to_rad(float(s[1]))
		await Boot.frames(self, 40)
		_census(at, int(s[1]))
	print("CENSUS_DONE")
	quit(0)


func _census(at: Vector3, dir: int) -> void:
	var cam := root.get_viewport().get_camera_3d()
	var planes := cam.get_frustum()
	var rows := {}
	var total := 0
	for v in current_scene.find_children("*", "GeometryInstance3D", true, false):
		var g := v as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var box := g.global_transform * g.get_aabb()
		var c := box.get_center()
		var r := box.size.length() * 0.5
		var inside := true
		for p: Plane in planes:
			if p.distance_to(c) > r:
				inside = false
				break
		if not inside:
			continue
		var d := cam.global_position.distance_to(c)
		if g.visibility_range_end > 0.0 and d > g.visibility_range_end + g.visibility_range_end_margin:
			continue
		var path := String(current_scene.get_path_to(g)).split("/")
		var key := "/".join(path.slice(0, mini(2, path.size() - 1)))
		if not rows.has(key):
			rows[key] = [0, 0, 0, 0, 0]
		var row: Array = rows[key]
		row[0] += 1
		row[1] += int(g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		row[2] += int(g.visibility_range_end <= 0.0)
		row[3] += int(d > 60.0)
		row[4] += int(g is MultiMeshInstance3D)
		total += 1
	var keys := rows.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return rows[a][0] > rows[b][0])
	print("CENSUS_VIEW x=%.0f z=%.0f dir=%d in_view=%d" % [at.x, at.z, dir, total])
	for k: String in keys.slice(0, 18):
		var r: Array = rows[k]
		print("CENSUS %s n=%d shadow=%d no_range=%d far60=%d multimesh=%d" % [k, r[0], r[1], r[2], r[3], r[4]])
