extends SceneTree
## IS ANYPONY AT TRIXIE'S STAGE IN THE FLOOR? Her cabinet's evening crowd, then her three shows, as a save has them:
## the lowest skin of each against the ground under her, through her clips. And the stone ponies' faces close up.
##   gpu run: -s res://scenes/test/trixie_floor_probe.gd -- --out=/abs/dir [--no-show] [--no-statue]   TFP_DONE
const SkinFloor := preload("res://scenes/test/skin_floor.gd")
var ranch: Node3D
var out := ""
var cam: Camera3D
var bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await physics_frame
		t += 1.0 / 60.0


func _shot(name: String, from := Vector3.INF, look := Vector3.ZERO, fov := 45.0) -> void:
	if out == "" or DisplayServer.get_name() == "headless":
		return
	if from != Vector3.INF:
		cam.fov = fov
		cam.global_position = from
		cam.look_at(look)
		cam.make_current()
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, name], 0.93)


## The ground that is solid under a point (the drawn valley is its twin).
func _under(at: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.5, 0), at - Vector3(0, 4, 0), 1)
	var h := ranch.get_world_3d().direct_space_state.intersect_ray(q)
	return (h["position"] as Vector3).y if not h.is_empty() else NAN


func _low(who: Node3D, body: Node3D, floor_y: float, what: String) -> void:
	var sf := SkinFloor.new(body)
	var ap := body.get_node(^"AnimationPlayer") as AnimationPlayer
	var line := ""
	for clip: StringName in [&"idle", &"sit", &"hop", &"rear"]:
		if not ap.has_animation(clip):
			continue
		var least := INF
		var most := -INF
		for k in 5:
			ap.play(clip, 0.0)
			ap.seek(ap.get_animation(clip).length * k / 5.0, true)
			await process_frame
			var y: float = (body.global_transform * Vector3(0, sf.lowest(sf.live_pose()), 0)).y - floor_y
			least = minf(least, y)
			most = maxf(most, y)
		line += "  %s %.2f..%.2f loop %d len %.1f" % [clip, least, most, ap.get_animation(clip).loop_mode, ap.get_animation(clip).length]
		bad += int(clip in [&"idle", &"sit"] and least < -0.12)
	print("TFP %s root %.2f vis %s scale %s%s" % [what, who.global_position.y - floor_y, who.is_visible_in_tree(), body.scale, line])


func _views(tag: String, cab: Node3D) -> void:
	await _shot(tag + "_yours")
	await _shot(tag + "_front", cab.call("_p", Vector2(0.5, 11.5), 2.6), cab.call("_p", Vector2(0, 1.5), 0.9))
	await _shot(tag + "_side", cab.call("_p", Vector2(-9.5, 3.5), 1.7), cab.call("_p", Vector2(0, 3.0), 0.8))
	await _shot(tag + "_low", cab.call("_p", Vector2(-5.5, 6.0), 0.45), cab.call("_p", Vector2(0, 4.5), 0.5))
	await _shot(tag + "_her", cab.call("_p", Vector2(2.2, 4.0), 1.7), cab.call("_p", Vector2(0.3, 0), 1.2))


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--out="):
			out = a.substr(6)
			DirAccess.make_dir_recursive_absolute(out)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	if "--old" in OS.get_cmdline_user_args():
		(load("res://systems/low_clips.gd") as Script).set("enabled", false)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	cam = Camera3D.new()
	ranch.add_child(cam)
	if not "--no-statue" in args:
		await _statues()
	if not "--no-show" in args:
		await _shows()
	print("TFP_DONE bad=%d" % bad)
	if out != "":
		FileAccess.open(out + "/done.txt", FileAccess.WRITE).store_string("done")
	quit()


func _statues() -> void:
	(ranch.get_node(^"HUD") as CanvasLayer).visible = false
	var layer := DecorLayer.new()
	ranch.add_child(layer)
	var k := 0
	for id: StringName in [&"statue_rainbowdash", &"statue_fluttershy"]:
		var s := layer.call("_make", Decor.find(id)) as Node3D
		layer.add_child(s)
		s.global_position = ranch.call("_ground_point", Vector3(-30 + 6 * k, 0, 30))
		s.rotation.y = PI
		k += 1
		await _wait(0.6)
		var sk := s.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var mid := Vector3.ZERO
		var n := 0
		for b in ["CON_UpperEyelid.L", "CON_LowerEyelid.L", "CON_UpperEyelid.R", "CON_LowerEyelid.R"]:
			if sk.find_bone(b) >= 0:
				mid += sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b)).origin
				n += 1
		mid /= maxf(n, 1)
		print("TFP statue %s eyes %s off its spot" % [id, mid - s.global_position])
		for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			if String(mi.name).contains("Iris") or String(mi.name).contains("Eye"):
				print("TFP   %s vis %s at %s" % [mi.name, mi.visible, mi.mesh.get_aabb()])
		var front := s.global_basis.z * -1.0
		for v: Array in [["front", 0.0, 1.5], ["left", 0.9, 1.5], ["right", -0.9, 1.5], ["side", 1.5, 1.6], ["eye", 0.45, 0.75]]:
			await _shot("%s_%s" % [id, v[0]], mid + front.rotated(Vector3.UP, v[1]) * float(v[2]) + Vector3(0, 0.05, 0), mid, 40.0)
		await _shot("%s_whole" % id, s.global_position + front.rotated(Vector3.UP, 0.4) * 5.2 + Vector3(0, 1.7, 0), s.global_position + Vector3(0, 1.5, 0), 45.0)
	# As she was: one dark tone over the whole of each iris cap.
	var was := layer.get_child(0) as Node3D
	for mi: MeshInstance3D in was.find_children("*Iris*", "MeshInstance3D", true, false):
		mi.set_surface_override_material(0, DecorLayer._stone(DecorLayer.STONE.darkened(0.45)))
	var f := was.global_position + Vector3(0, 2.75, 0)
	await _shot("before_front", f - was.global_basis.z * 1.6, f, 40.0)
	layer.queue_free()
	(ranch.get_node(^"HUD") as CanvasLayer).visible = true


func _shows() -> void:
	var story: Object = ranch.call("get_story")
	for f in ["has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery", "cab_intro"]:
		story.call("set_flag", f)
	story.call("set_var", "cab_items", 3)
	story.call("set_flag", (load("res://encounters/canon_spots.gd") as Script).call("flag", &"trixie"))
	((ranch.get("_game_state") as Object).get("ledger") as Object).call("shut", 40)
	var show: Node3D = ranch.call("trixie_show")
	var cab: Node3D = ranch.call("vanishing_cabinet")
	var world: Object = ranch.get("_world")
	story.call("set_flag", "cab_broken")
	var player: Node3D = ranch.get("player")
	# Before she lives with you: the cabinet's own evening.
	var quick := "--quick" in OS.get_cmdline_user_args()
	for night: int in [1] if quick else [0, 1, 2, 3]:
		if night == 1:
			var inst: PonyInstance = PonyInstance.create(&"trixie")
			(ranch.get("_game_state") as Object).call("add_pony", inst)
			for p: Node3D in ranch.call("_plot_slots"):
				if p.call("get_built") != null:
					p.call("get_built").call("add_pony", inst)
					break
		world.call("set_elapsed", (6.0 + night) * 1200.0 + 700.0)
		for q in 14:
			await _wait(1.0)
			for what in ["morning_card", "letter_panel", "show_menu", "depot_menu"]:
				var m := ranch.get(what) as Node
				if m != null and bool(m.call("is_open")):
					m.call("close" if m.has_method("close") else "hide")
			if Cinematic.is_playing():
				Cinematic.shared(self).skip()
			if q > 1 and bool(ranch.call("scene_free")):
				break
		if night > 0:
			story.call("set_var", "show_n", night - 1)
		player.get_viewport().get_camera_3d()
		cam.current = false
		ranch.call("_place_player", cab.call("_p", Vector2(-5.5, 7.5), 0.1), 0.6)
		await _wait(7.0)
		var it: Node3D = cab if night == 0 else show
		var her := it.get("her") as StageActor
		print("TFP night %d: cab state %s, show state %s, her %s" % [night, cab.get("state"), show.get("state"), her])
		if her == null:
			bad += 1
			continue
		var actors := ranch.find_children("Actor_trixie*", "Node3D", true, false)
		print("TFP   actors %s" % [actors.map(func(a: Node) -> String: return str(a.get_path()))])
		for p in get_nodes_in_group(&"pony_body"):
			if (p as Node3D).is_visible_in_tree() and (p as Node3D).global_position.distance_to(cab.call("stage_at")) < 14.0:
				print("TFP   also here: %s %s" % [p.get_path(), (p as Node3D).global_position - (cab.call("stage_at") as Vector3)])
		if not quick:
			await _views("n%d" % night, cab)
		if night == 0:
			# As it was before systems/low_clips.gd: the same crowd on the clip as made.
			for c: Node3D in cab.get("crowd"):
				var ap := c.get_child(0).get_node(^"AnimationPlayer") as AnimationPlayer
				var sit := ap.get_animation(&"sit")
				if sit.has_meta(&"as_made"):
					var lib := AnimationLibrary.new()
					lib.add_animation(&"sit", sit.get_meta(&"as_made"))
					ap.add_animation_library(&"was", lib)
					ap.play(&"was/sit", 0.0)
			await _wait(0.3)
			await _views("n0_before", cab)
		if night == 1:
			show.set("_call_t", 0.0)
			for j in 5:
				await _wait(0.8)
				await _shot("n1_calls_%d" % j, cab.call("_p", Vector2(-5.5, 6.0), 1.9), cab.call("_p", Vector2(0, -0.5), 1.0), 55.0)
			await _shot("n1_door", cab.call("_p", Vector2(-7.5, -7.0), 2.4), cab.call("_p", Vector2(0, -2.6), 0.8), 55.0)
			ranch.call("_place_player", cab.call("_p", Vector2(0, -4.6), 0.1), PI)
			show.call("_begin")
			await _wait(0.7)
			await _shot("n1_ropes")
			for j in 24:
				await _wait(0.25)
				if j % 3 == 0:
					await _shot("n1_play_%02d" % j)
			# Is she to be seen from here, and is E a rope?
			var apple := ranch.get("_apple") as Node3D
			var train := apple.get("train") as Node3D
			print("TFP playing: train drawn %s, by the train '%s'" % [train.visible, apple.call("offer", cab.call("_p", Vector2(0, -4.6)))])
			bad += int(train.visible or String(apple.call("offer", cab.call("_p", Vector2(0, -4.6)))) != "")
			show.call("_pull", int(show.get("cue")) if int(show.get("cue")) >= 0 else 0)
			await _wait(0.3)
			await _shot("n1_pull")
			show.call("_cam_off")
			await _wait(0.2)
			print("TFP after: train drawn %s" % train.visible)
			bad += int(not train.visible)
			show.set("state", 1)
			show.call("_cheer")
			await _wait(0.5)
			await _views("n1_cheer", cab)
		await _low(her, her.body, her.global_position.y, "her")
		for s: Node3D in (it.get("crowd") if night == 0 else it.get("_crowd")):
			await _low(s, s.get_child(0), _under(s.global_position), String(s.name))
		if night == 0:
			cab.call("_send_cast_home")
		elif night == 2:
			# Going with the clock, as it does: the Mayor's evening (job_key.gd) falls on a night she has a show.
			await _key(show, cab, story)
		else:
			show.call("_strike")


func _key(show: Node3D, cab: Node3D, story: Object) -> void:
	var route: Variant = story.call("get_var", "reveal_route", "")
	var board: Node3D = ranch.call("heist_board")
	story.call("set_var", "reveal_route", "heist")
	story.call("set_flag", "heist_seen")
	var key: Node3D = null
	for i in 12:
		await _wait(1.0)
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		key = board.get("key_job")
		if key != null and int(key.get("state")) >= 2 and int(key.get("state")) != 6:
			break
	var on := ranch.find_children("Actor_trixie*", "Node3D", true, false).filter(func(a: Node) -> bool: return not a.is_queued_for_deletion() and (a as Node3D).global_position.distance_to(cab.call("stage_at")) < 14.0)
	print("TFP key: state %s, show %s, cab %s, %d of her" % [key.get("state") if key != null else null, show.get("state"), cab.get("state"), on.size()])
	bad += int(on.size() != 1)
	await _views("key", cab)
	for s: Node3D in (key.get("_crowd") if key != null else []):
		await _low(s, s.get_child(0), _under(s.global_position + Vector3(0.55, 0, 0)), "key " + String(s.name))
	if key != null:
		key.call("strike")
		print("TFP struck: cab %s" % cab.get("state"))
	story.call("set_var", "reveal_route", route)
