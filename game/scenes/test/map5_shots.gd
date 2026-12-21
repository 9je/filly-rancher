extends "res://scenes/test/playtest_shots.gd"
## Map fix pass (playtest 2026-12-20 M1 to M8), on the GPU: boots a new game on the valley,
## optionally measures it (--measure: FLOAT lines for every tree and prop whose foot stands
## over the ground under it; the MultiMesh transforms only exist on a real renderer), then
## takes the views listed in a JSON file at noon:
##   [{"label": "x", "kind": "eye", "stand": [x, z], "look": [x, z], "pitch": 0, "zoom": 0},
##    {"label": "y", "kind": "free", "cam": [x, dy, z], "at": [x, dy, z], "fov": 60},
##    {"label": "z", "kind": "top", "center": [x, z], "size": 80}]
## (dy: metres over the ground at that x, z). Run:
##   gpu_run_map5.sh <name> "<out>/zz_done.png" -s res://scenes/test/map5_shots.gd -- \
##     --out=<abs dir> --poses=<abs json> [--measure]
## Prints MAP5_SHOTS_OK <n>.

const LayersScript := preload("res://world/collision_layers.gd")
const RI := preload("res://test_input/real_input.gd")
var poses: Array = []
var measure := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--poses="):
			poses = JSON.parse_string(FileAccess.get_file_as_string(a.substr(8)))
		elif a == "--measure":
			measure = true
	super()


func _run() -> void:
	root.get_window().size = Vector2i(1600, 900)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	for i in 900:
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
	var people: Node = ranch.get("people")
	for i in 60:
		if people == null or not bool(people.call("is_talking")):
			break
		RI.press(&"interact")
		await _frames(3)
		RI.release(&"interact")
		await _frames(20)
	if measure:
		_measure_floaters()
	var w: Object = ranch.get("_world")
	if w != null:
		w.call("pin", WorldStateScript.Phase.DAY, WorldStateScript.Weather.CLEAR)
		var sky: Node = ranch.get("sky_rig")
		if sky != null and sky.has_method("apply_immediately"):
			sky.call("apply_immediately", w)
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.visible = false
	var player: CharacterBody3D = ranch.get("player")
	var rig := player.get_node_or_null(^"CameraPivot/CameraRig") as Node3D
	var game_cam := root.get_viewport().get_camera_3d()
	var free := Camera3D.new()
	free.far = 3000.0
	ranch.add_child(free)
	for p: Dictionary in poses:
		var kind := String(p.get("kind", "eye"))
		if kind == "eye":
			var st := Vector2(p.stand[0], p.stand[1])
			var lk := Vector2(p.look[0], p.look[1])
			player.global_position = Vector3(st.x, _h(st.x, st.y) + 0.3, st.y)
			player.velocity = Vector3.ZERO
			var heading := atan2(-(lk.x - st.x), -(lk.y - st.y))
			game_cam.make_current()
			rig.call("reset_look", heading)
			var zoom := float(p.get("zoom", 0.0))
			var pitch := float(p.get("pitch", 0.0))
			if zoom != 0.0:
				rig.call("add_zoom_delta", zoom)
			if pitch != 0.0:
				rig.call("add_look_delta", 0.0, deg_to_rad(-pitch))
			player.get("visuals").global_rotation.y = heading + PI
			await _frames(40)
			await _save(out.path_join("%s.png" % p.label))
			if zoom != 0.0:
				rig.call("add_zoom_delta", -zoom)
		elif kind == "free":
			var c: Array = p.cam
			var a: Array = p.at
			free.projection = Camera3D.PROJECTION_PERSPECTIVE
			free.fov = float(p.get("fov", 60.0))
			free.global_position = Vector3(c[0], _h(c[0], c[2]) + float(c[1]), c[2])
			free.look_at(Vector3(a[0], _h(a[0], a[2]) + float(a[1]), a[2]))
			free.make_current()
			if p.has("stand"):
				player.global_position = Vector3(p.stand[0], _h(p.stand[0], p.stand[1]) + 0.3, p.stand[1])
			await _frames(30)
			await _save(out.path_join("%s.png" % p.label))
		elif kind == "top":
			free.projection = Camera3D.PROJECTION_ORTHOGONAL
			free.size = float(p.size)
			var cx := float(p.center[0])
			var cz := float(p.center[1])
			free.global_position = Vector3(cx, 300, cz)
			free.look_at(Vector3(cx, 0, cz), Vector3(0, 0, -1))
			free.make_current()
			await _frames(30)
			await _save(out.path_join("%s.png" % p.label))
			free.projection = Camera3D.PROJECTION_PERSPECTIVE
		print("MAP5_SHOT %s" % p.label)
	game_cam.make_current()
	await _frames(5)
	await _save(out.path_join("zz_done.png"))
	print("MAP5_SHOTS_OK %d" % shots)
	quit(0)


func _save(file: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(file)
	shots += 1


## FLOAT <node> <foot> gap=<m>: the foot of each MultiMesh instance (a tree's: the middle of
## its lowest fifth) against the first TERRAIN or PROPS surface a ray meets going down from
## 0.3 m over it (trunks and crowns left out). gap -1: nothing under it within 200 m.
func _measure_floaters() -> void:
	var space := (ranch as Node3D).get_world_3d().direct_space_state
	var skip: Array[RID] = []
	for n: Node in ranch.find_children("*", "StaticBody3D", true, false):
		if n.name == &"TreeTrunks" or n.name == &"PropCanopy":
			skip.append((n as StaticBody3D).get_rid())
	var player: CharacterBody3D = ranch.get("player")
	skip.append(player.get_rid())
	var bases := {}
	var n := 0
	for mmi: MultiMeshInstance3D in ranch.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := mmi.multimesh
		if mm == null or mm.mesh == null:
			continue
		var name := String(mmi.name)
		var is_tree := name.to_lower().contains("tree") or name.begins_with("Ridge")
		if not bases.has(mm.mesh):
			bases[mm.mesh] = _foot(mm.mesh, is_tree)
		var f: Vector3 = bases[mm.mesh]
		for i in mm.instance_count:
			var g := mmi.global_transform * mm.get_instance_transform(i)
			var foot := g * f
			var q := PhysicsRayQueryParameters3D.create(foot + Vector3(0, 0.3, 0), foot - Vector3(0, 200, 0),
				LayersScript.TERRAIN | LayersScript.PROPS, skip)
			var hit := space.intersect_ray(q)
			var gap := foot.y - (float((hit.position as Vector3).y) if not hit.is_empty() else foot.y + 1.0)
			if hit.is_empty() or gap > 0.5:
				n += 1
				print("FLOAT %s %s gap=%.2f h=%.1f grid=%.2f" % [name, foot.snapped(Vector3.ONE * 0.1),
					gap if not hit.is_empty() else -1.0, (g * mm.mesh.get_aabb()).size.y, _h(foot.x, foot.z)])
	print("MAP5_FLOATERS %d" % n)


func _foot(mesh: Mesh, is_tree: bool) -> Vector3:
	var box := mesh.get_aabb()
	var c := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	if not is_tree:
		return c
	var cut := box.position.y + box.size.y * 0.2
	var sum := Vector3.ZERO
	var k := 0
	for si in mesh.get_surface_count():
		for v: Vector3 in mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
			if v.y <= cut:
				sum += v
				k += 1
	return Vector3(sum.x / k, box.position.y, sum.z / k) if k > 0 else c
