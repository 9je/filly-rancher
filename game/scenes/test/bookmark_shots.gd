extends "res://scenes/test/map_audit.gd"
## SHOT BOOKMARKS (owner, 2026-12-18): the same frames, every time, for before|after pairs.
## Run through tools/shots.sh, which wraps the GPU lock and the headless compositor:
##   tools/shots.sh [first_view,yard]
## Writes <out>/<name>.png at 1600x900 and prints SHOTS_OK <n>.
##   first_view  the first gameplay frame of a new game (homestead spawn, the game's own
##               camera as the boot leaves it, no pose, no HUD)
##   yard        the family yard (Act One, the day after the first pony is placed), from the
##               camera sunny_shot.gd's "sunny_yard" uses: 7 m out the gate, 2.5 m aside, 2.6 m up

const SunnyAcresScript := preload("res://systems/sunny_acres.gd")
const LayersScript := preload("res://world/collision_layers.gd")

var names: Array = ["first_view", "yard"]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			names = Array(a.substr(8).split(","))
	super()


func _run() -> void:
	root.get_window().size = Vector2i(1600, 900)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	for i in 600:
		await process_frame
		ranch = current_scene
		if ranch != null and ranch.get("people") != null and i > 30:
			break
	await _frames(40)
	var cs: Node = ranch.get("creation_screen")
	if cs != null and bool(cs.call("is_open")):
		cs.call("confirm")
	await _frames(10)
	var lp: Node = ranch.get("letter_panel")
	if lp != null and bool(lp.call("is_open")):
		lp.call("close")
	paused = false
	for i in 900:
		if bool(ranch.get("boot_done")):
			break
		await process_frame
	for i in 40:
		var cin := Cinematic.shared(self)
		if cin != null and cin.playing:
			cin.skip()
		await _frames(5)
	await _frames(60)
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.visible = false
	if names.has("first_view"):
		await _frames(30)
		await _save(out.path_join("first_view.png"))
		print("SHOT first_view")
	if names.has("yard"):
		await _yard()
	if names.has("dark_spot"):
		for k in 2:
			var cam2 := Camera3D.new()
			ranch.add_child(cam2)
			var at := Vector3(-63.5, 3.0, 40.1)
			cam2.global_position = at + (Vector3(0, 10, 12) if k == 0 else Vector3(14, 4, -4))
			cam2.look_at(at, Vector3.UP)
			cam2.make_current()
			await _frames(20)
			await _save(out.path_join("dark_spot_%d.png" % k))
			cam2.queue_free()
	if names.has("trees_b"):
		# The second apple-tree variant's branch layer (2026-12-19: black lumps past the orchard):
		# a camera on the nearest one, from the orchard path.
		var mmi := ranch.get_node_or_null(^"Rnl/Props/rnl_appleacres_tree_new1_revamp_b") as MultiMeshInstance3D
		if mmi != null and mmi.multimesh != null:
			var from := Vector3(-37, 9, 96)
			var best := Vector3.INF
			for i in mmi.multimesh.instance_count:
				var p := mmi.global_transform * mmi.multimesh.get_instance_transform(i).origin
				if best == Vector3.INF or p.distance_to(from) < best.distance_to(from):
					best = p
			var cam := Camera3D.new()
			ranch.add_child(cam)
			var dir := (best - from)
			dir.y = 0
			cam.global_position = best - dir.normalized() * 22.0 + Vector3(0, 6, 0)
			cam.look_at(best + Vector3(0, 3, 0), Vector3.UP)
			cam.make_current()
			print("TREES_B ", mmi.multimesh.instance_count, " nearest ", best)
			await _frames(20)
			await _save(out.path_join("trees_b.png"))
			_find_dark()
			cam.queue_free()
	if names.has("day3"):
		await _day3()
	print("SHOTS_OK %d" % shots)
	quit(0)


func _yard() -> void:
	var story: Object = ranch.call("get_story")
	story.call("set_var", "first_placed", {"inst": {}, "cycle": 0, "family": "yard"})
	ranch.set("_arg_world_time", 1200.0 + 400.0)
	ranch.call("_rebuild_world_state")
	ranch.call("_refresh_yard")
	for i in 120:
		await physics_frame
	var at := SunnyAcresScript.yard_spot()
	var space := (ranch as Node3D).get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 30, 0),
		at + Vector3(0, -60, 0), LayersScript.TERRAIN))
	var yard: Vector3 = hit["position"] if not hit.is_empty() else at
	var face := SunnyAcresScript.YARD_FACING
	var cam := Camera3D.new()
	cam.far = 3000.0
	cam.fov = 55.0
	ranch.add_child(cam)
	cam.global_position = yard + face * 7.0 + face.cross(Vector3.UP) * 2.5 + Vector3(0, 2.6, 0)
	cam.look_at(yard + Vector3(0, 0.7, 0))
	cam.make_current()
	await _frames(30)
	await _save(out.path_join("yard.png"))
	print("SHOT yard")


## Day 3 as the player sees it, HUD on: the yard is empty, the meter is up (friends build).
func _day3() -> void:
	var story: Object = ranch.call("get_story")
	story.call("set_var", "first_placed", {"inst": {}, "cycle": 0, "family": "yard"})
	ranch.set("_arg_world_time", 2.0 * 1200.0 + 400.0)
	ranch.call("_rebuild_world_state")
	ranch.call("_refresh_yard")
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.visible = true
	for i in 180:
		await physics_frame
	var player := ranch.get("player") as Node3D
	var at := SunnyAcresScript.yard_spot()
	if player != null:
		player.global_position = at + SunnyAcresScript.YARD_FACING * 8.0 + Vector3(0, 3, 0)
	for i in 120:
		await physics_frame
	await _frames(30)
	await _save(out.path_join("day3.png"))
	print("SHOT day3")


## What the dark navy lumps past the orchard are (2026-12-19 review): the frame's dark pixels,
## then every visible mesh whose screen box covers their middle, nearest first.
func _find_dark() -> void:
	var img := root.get_viewport().get_texture().get_image()
	var cam := root.get_viewport().get_camera_3d()
	if img == null or cam == null:
		return
	var sx := 0.0
	var sy := 0.0
	var n := 0
	for y in range(100, img.get_height() - 150, 4):
		for x in range(0, img.get_width(), 4):
			var c := img.get_pixel(x, y)
			if c.r < 0.16 and c.g < 0.16 and c.b < 0.30 and c.b > c.r:
				sx += x
				sy += y
				n += 1
	if n == 0:
		printerr("DARK none")
		return
	var at := Vector2(sx / n, sy / n)
	printerr("DARK pixels=%d centre=%s cam=%s" % [n, at, cam.global_position])
	var o := cam.project_ray_origin(at)
	var d := cam.project_ray_normal(at)
	var q := PhysicsRayQueryParameters3D.create(o, o + d * 400.0, 1 | 2)
	var hit := cam.get_world_3d().direct_space_state.intersect_ray(q)
	printerr("DARK_RAY ", hit.get("position", "none"), " ", hit.get("collider", null), " dist ", o.distance_to(hit.get("position", o)))
	var terrain: Object = ranch.get("terrain")
	if not hit.is_empty() and terrain != null:
		var hp: Vector3 = hit.position
		printerr("DARK_GROUND terrain height there ", terrain.call("height_at", hp.x, hp.z), " hit y ", hp.y)
	var hits: Array = []
	_dark_walk(ranch, cam, at, hits)
	hits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for h in hits.slice(0, 12):
		printerr("DARK_HIT %.0f m %s" % [h[0], h[1]])


func _dark_walk(n: Node, cam: Camera3D, at: Vector2, hits: Array) -> void:
	if n is GeometryInstance3D and (n as Node3D).is_visible_in_tree():
		var g := n as GeometryInstance3D
		var bb := g.global_transform * g.get_aabb()
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		var front := false
		for i in 8:
			var p := bb.get_endpoint(i)
			if cam.is_position_behind(p):
				continue
			front = true
			var q := cam.unproject_position(p)
			lo = lo.min(q)
			hi = hi.max(q)
		if front and Rect2(lo, hi - lo).has_point(at) and bb.size.length() < 400.0:
			var path := str(g.get_path())
			var mesh := ""
			if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
				mesh = (g as MeshInstance3D).mesh.resource_path
			elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null and (g as MultiMeshInstance3D).multimesh.mesh != null:
				mesh = "multimesh:" + (g as MultiMeshInstance3D).multimesh.mesh.resource_path
			hits.append([cam.global_position.distance_to(bb.get_center()), "%s %s size=%s" % [path, mesh, bb.size.snapped(Vector3.ONE)]])
	for c in n.get_children():
		_dark_walk(c, cam, at, hits)
