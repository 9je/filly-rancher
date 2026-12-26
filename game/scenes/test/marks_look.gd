extends SceneTree
## WHAT TELLS YOU WHERE TO GO: the train's station on the compass from Day 3 (Q26), and the gold twinkle over secrets not
## yet found (Q39), as the player's own camera sees them, from 8 m, three sides.   -- --out=<abs dir>      LOOK_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const NAMES := 11


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	# (Or no story in the valley has its turn: ranch.gd _story_turns.)
	ranch.set("_interactive", true)
	var story: Object = ranch.get("_game_state").get("story")
	for f in ["stray_met", "stray_told", "stray_down", "rec_met", "rec_done", "cine_fluttershy", "cine_octavia", "cine_trixie", "cine_pinkiepie", "mail_met", "cab_intro", "cab_broken"]:
		story.call("set_flag", f)
	ranch.get("_world").call("set_elapsed", 1200.0 * 2 + 330.0)
	var p: Node3D = ranch.get("player")
	for i in 240:
		await process_frame
	Cinematic.shared(self).skip()
	var odd: Node = ranch.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.has_method("to_find"))[0]
	var spots := [["station", Vector3(-20, 0, 0), Vector3(-68, 0, -40)]]
	for id: String in (odd.get("_nodes") as Dictionary):
		var n: Variant = odd.get("_nodes")[id]
		if spots.size() < NAMES and is_instance_valid(n) and (n as Node3D).is_visible_in_tree():
			var at := (n as Node3D).global_position
			for k in 3:
				spots.append(["%s%d" % [id, k], _clear(ranch, at, k * 5), at])
	for s: Array in spots:
		var from: Vector3 = s[1]
		from.y = float(ranch.get("terrain").call("height_at", from.x, from.z)) + 0.3
		p.global_position = from
		(p as CharacterBody3D).velocity = Vector3.ZERO
		var d: Vector3 = (s[2] as Vector3) - from
		p.get_node(^"CameraPivot/CameraRig").call("reset_look", atan2(-d.x, -d.z))
		for i in 90:
			await process_frame
			# (Kept on it, by the lens she really has.)
			var cam := root.get_camera_3d()
			var look := -cam.global_basis.z
			var off := Vector2(look.x, look.z).angle_to(Vector2(s[2].x - cam.global_position.x, s[2].z - cam.global_position.z))
			if absf(off) > 0.02 and i < 80:
				p.get_node(^"CameraPivot/CameraRig").call("add_look_delta", off * 0.5, 0.0)
		for k in 2:
			for i in 14:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(out.path_join("%s_%d.jpg" % [s[0], k]), 0.9)
		var cam := root.get_camera_3d()
		var stars := []
		for n in odd.get_children():
			if n is Sprite3D:
				stars.append("%s size %.2f at %s of 1280x720" % [(n as Sprite3D).global_position.snappedf(0.1), (n as Sprite3D).scale.x, cam.unproject_position((n as Sprite3D).global_position).round() * 1280.0 / root.get_visible_rect().size.x])
		print("LOOK %s at %s: nearest to find %s, stars %s" % [s[0], (s[2] as Vector3).snappedf(0.1), odd.call("to_find"), stars])
	var f := FileAccess.open(out.path_join("done.txt"), FileAccess.WRITE)
	f.store_line("LOOK_DONE")
	f.close()
	print("LOOK_DONE")
	quit()


## A place 8 m off with nothing in the way at eye height, both to see it from and to stand on.
func _clear(ranch: Node3D, at: Vector3, first: int) -> Vector3:
	var space := ranch.get_world_3d().direct_space_state
	for j in 16:
		var k := first + j
		var to := at + Vector3(8, 0, 0).rotated(Vector3.UP, k * TAU / 16.0)
		to.y = float(ranch.get("terrain").call("height_at", to.x, to.z))
		var back := to + (to - at).normalized() * 6.0
		var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.8, Vector3(back.x, to.y + 2.2, back.z))
		var down := PhysicsRayQueryParameters3D.create(to + Vector3.UP * 12.0, to + Vector3.UP * 0.6)
		if space.intersect_ray(q).is_empty() and space.intersect_ray(down).is_empty():
			return to
	return at + Vector3(8, 0, 0)
