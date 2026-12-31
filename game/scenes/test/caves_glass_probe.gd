extends SceneTree
## THE ONE IN THE GLASS, by the real keys (world/caves_copy.gd, caves_again.gd): the wall, her faces, who is in
## the last room, let her out / home / back / break it, and the two later visits.
##   -- [--skip] [--out=<abs>] [--parts=wall,faces,nook,out,pen,back,buck,dark,early,press,past] [--gone=octavia,lyra]   CGP_DONE
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var caves: Node3D
var light: Node3D
var tale: Node3D
var copy: Node3D
var again: Node3D
var story: Object
var world: Object
var ev: Object
var out := ""
var n := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("CGP %s %s" % ["ok  " if ok else ("_FAIL" if out == "" else "MISSED"), what])
	fails += 0 if ok else 1


func _shot(tag: String) -> void:
	if out == "":
		if "--where" in OS.get_cmdline_user_args():
			_where(tag)
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(800, 450)
	img.save_jpg("%s/%03d_%s.jpg" % [out, n, tag], 0.88)
	n += 1


## With no picture: who is where in it (0..1 across and down, metres off), and what rock stands before her face.
func _where(tag: String) -> void:
	var cam := root.get_camera_3d()
	if cam == null:
		return
	var size := cam.get_viewport().get_visible_rect().size
	var line := ""
	var who: Array = [player]
	for a: Node in root.find_children("*", "Node3D", true, false).filter(func(x: Node) -> bool: return x is StageActor) + [tale.get("spike"), tale.get("_me")]:
		if a is Node3D and (a as Node3D).is_visible_in_tree():
			who.append(a)
	for a: Node3D in who:
		var f: Vector3 = a.call("face_point") if a.has_method("face_point") else a.global_position + Vector3.UP * 1.2
		if cam.global_position.distance_to(f) > 40.0 or cam.is_position_behind(f):
			continue
		var p := cam.unproject_position(f) / size
		if p.x < -0.1 or p.x > 1.1 or p.y < -0.1 or p.y > 1.1:
			continue
		var hit := root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, f, 3))
		var way := (cam.global_position - f).normalized()
		line += " | %s %.2f,%.2f %.1fm facing %.1f%s" % [a.name, p.x, p.y, cam.global_position.distance_to(f), -a.global_basis.z.dot(way), " BEHIND " + str(hit.collider.name) if not hit.is_empty() and hit.collider != a and (hit.position as Vector3).distance_to(f) > 0.7 else ""]
	print("CGP @%s cam %s%s" % [tag, caves.call("local", cam.global_position) if bool(caves.get("inside")) else cam.global_position, line])


func _wait(secs: float) -> void:
	await create_timer(secs).timeout


func _press(a: StringName) -> void:
	print("CGP   E: film=%s menu_free=%s scene_free=%s list=%s" % [Cinematic.is_playing(), ranch.call("_no_other_menu_open"), ranch.call("scene_free"),
		(ranch.call("interaction_candidates") as Array) if ranch.has_method("interaction_candidates") else []])
	ev.press(a)
	await _wait(0.12)
	ev.release(a)
	await _wait(0.1)


func _here() -> Vector3:
	return caves.call("local", player.global_position)


func _tick() -> void:
	tale.call("tick", world.call("phase"), world.call("cycle_index"))


func _day(add: int) -> void:
	var c := float((world.get_script() as Script).get_script_constant_map()["CYCLE_SECONDS"])
	world.set("_elapsed", (floorf(float(world.get("_elapsed")) / c) + add) * c + c * 0.36)
	world.call("set_elapsed", world.get("_elapsed"))


## Somepony else's scene is not ours to see here.
func _clear() -> void:
	for i in 60:
		if Cinematic.is_playing() and not bool(copy.get("_busy")) and not bool(tale.get("_busy")):
			print("CGP   (skipped a scene of somepony else's)")
			Cinematic.shared(self).skip()
		elif bool(ranch.call("scene_free")) or bool(copy.get("_busy")):
			break
		await _wait(0.25)


## Through a scene, a picture every `gap`.
func _scene(tag: String, limit := 8.0, gap := 1.0) -> bool:
	var t := 0.0
	while not Cinematic.is_playing() and t < limit:
		await _wait(0.1)
		t += 0.1
	if not Cinematic.is_playing():
		_check(false, "no scene: " + tag)
		return false
	if "--skip" in OS.get_cmdline_user_args():
		# As a player in a hurry: away with it in the middle of a line, and look on a while.
		await _wait(1.3)
		Cinematic.shared(self).skip()
		await _wait(3.0)
		return true
	t = 0.0
	while Cinematic.is_playing() and t < 90.0:
		await _wait(gap)
		t += gap
		await _shot(tag)
	await _wait(0.6)
	return true


func _look(d: Vector3, k := 0.16) -> void:
	rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), k)


## On her own hooves to a place in the caves (or out).
func _walk(to: Vector3, near := 0.6, limit := 14.0, stop := Callable()) -> bool:
	ev.press(&"move_forward")
	var t := 0.0
	while t < limit:
		var d := to - player.global_position
		d.y = 0.0
		if d.length() < near or Cinematic.is_playing() or stop.is_valid() and bool(stop.call()):
			break
		_look(d)
		await physics_frame
		t += 1.0 / 60.0
	ev.release(&"move_forward")
	return t < limit


func _in(x: float, z: float) -> Vector3:
	return caves.call("at", x, z, 0.05)


func _put(x: float, z: float) -> void:
	if not bool(caves.get("_built")):
		caves.call("_build")
		light.set("_step", int(story.call("get_var", "caves_step", 0)))
	caves.call("step_in", true)
	ranch.call("_place_player", _in(x, z) + Vector3.UP * 0.1, -PI * 0.5)
	var began := Time.get_ticks_msec()
	while not bool(tale.get("_laid")) and Time.get_ticks_msec() - began < 60000:
		await process_frame
	print("CGP   laid=%s after %d ms" % [tale.get("_laid"), Time.get_ticks_msec() - began])
	await _wait(0.6)


## Along the pane by the rails on her own hooves, the lens on the glass: walk, stop, turn back, run, hop. Every frame
## drawn: how far her image's bones are from where a mirror would have them ("delayed and bugged").
var _off: Array[float] = []


func _measure() -> void:
	var me := tale.get("_me") as Node3D
	var her := tale.call("_herself") as Node3D
	if me == null or her == null or not me.is_visible_in_tree():
		_off.append(-1.0)
		return
	var a := her.find_child("Skeleton3D", true, false) as Skeleton3D
	var b := me.find_child("Skeleton3D", true, false) as Skeleton3D
	var worst := 0.0
	for bone in ["DEF_Head", "DEF_Hoof_F_L", "DEF_Hoof_F_R", "DEF_Hoof_B_L"]:
		var i := a.find_bone(bone)
		var k := b.find_bone(bone)
		if i < 0 or k < 0:
			continue
		var p: Vector3 = caves.call("local", a.global_transform * a.get_bone_global_pose(i).origin)
		var q: Vector3 = caves.call("local", b.global_transform * b.get_bone_global_pose(k).origin)
		p.x = 2.0 * -8.5 - p.x
		worst = maxf(worst, p.distance_to(q))
	if worst > 0.05:
		print("CGP   off by %.3f m at z %.2f, drawn frame %d, shown since %s" % [worst, _here().z, Engine.get_process_frames(), _off.size() - _off.rfind(-1.0)])
	_off.append(worst)


func _past() -> void:
	story.call("set_var", "caves_step", 12)
	if not bool(caves.get("_built")):
		caves.call("_build")
	await _put(-4.6, 11.5)
	light.set("_step", 12)
	# (Her bones have ended up, and the glass has copied them: caves_story.gd _pose hangs on the same signal, before this.)
	var bones := (tale.call("_herself") as Node3D).find_child("Skeleton3D", true, false) as Skeleton3D
	bones.skeleton_updated.connect(_measure)
	for leg: Array in [["walk", &"move_right", false], ["back", &"move_left", false], ["run", &"move_right", true], ["hop", &"move_left", false]]:
		_off.clear()
		if leg[2]:
			ev.press(&"sprint")
		ev.press(leg[1])
		for i in 14:
			if leg[0] == "hop" and i in [3, 9]:
				ev.press(&"jump")
			for f in 9:
				_look(_in(-1, 0) - _in(0, 0), 0.4)
				await physics_frame
			ev.release(&"jump")
			await _shot("past_%s" % leg[0])
		ev.release(leg[1])
		if leg[2]:
			ev.release(&"sprint")
		for i in 3:
			await _wait(0.12)
			await _shot("past_%s_stop" % leg[0])
		var seen := _off.filter(func(x: float) -> bool: return x >= 0.0)
		print("CGP past %s: %d frames, no image in %d, worst %.3f m, she is at %s" % [leg[0], _off.size(), _off.size() - seen.size(), seen.max() if not seen.is_empty() else -1.0, _here()])
		_check(seen.size() > 20 and float(seen.max()) < 0.05, "the glass keeps up: %s" % leg[0])
	bones.skeleton_updated.disconnect(_measure)


func _hid(tag: String) -> void:
	await _wait(0.4)
	await _shot(tag)


func _run() -> void:
	var parts: PackedStringArray = "wall,faces,nook,out,pen,back,buck,dark,early,press".split(",")
	var gone: Array = ["lyra", "berrypunch", "octavia"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out=") and DisplayServer.get_name() != "headless":
			out = a.substr(6)
			DirAccess.make_dir_recursive_absolute(out)
		elif a.begins_with("--parts="):
			parts = a.substr(8).split(",")
		elif a.begins_with("--gone="):
			gone = Array(a.substr(7).split(",", false))
	# A run that waits in the GPU line keeps its place and takes its list from its own folder.
	if out != "" and FileAccess.file_exists(out.path_join("parts.txt")):
		parts = FileAccess.get_file_as_string(out.path_join("parts.txt")).strip_edges().split(",")
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	(load("res://scenes/test/voice_watch.gd") as Script).call("on", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	player = ranch.get("player")
	rig = ranch.get("_rig")
	ev = load("res://test_input/real_input.gd")
	world = ranch.get("_world")
	story = ranch.call("get_story")
	story.call("set_var", ranch.DELIVERED_IDS_VAR, gone)
	caves = ranch.call("crystal_caves")
	light = caves.get("light")
	tale = caves.get("story")
	copy = tale.get("copy")
	again = tale.get("again")
	_day(11)
	var tm := Timer.new()
	tm.wait_time = 0.4
	root.add_child(tm)
	tm.timeout.connect(_tick)
	tm.start()
	if "wall" in parts:
		ranch.call("_place_player", tale.call("_out", 0.0, -26.0, 0.3), -PI * 0.5)
		await _wait(1.0)
		await _walk(tale.call("_out", 0.0, -5.6))
		await _scene("wall", 12.0)
		_check(bool(tale.call("met")), "the wall is eaten")
		await _hid("wall_after")
	story.call("set_flag", "caves_met")
	if "faces" in parts:
		story.call("set_var", "caves_step", 12)
		caves.call("_build")
		await _put(0.0, 147.0)
		light.set("_step", 12)
		for f in [0, 2, 3, 1]:
			var pane := int(light.get("pane"))
			pane = pane if pane >= 0 else 0
			light.set("pane", pane)
			tale.set("_face", f)
			tale.call("_show_face")
			tale.set("_going", false)
			var node: Node3D = (light.get("_panes") as Array)[pane].n
			player.global_position = node.global_transform * Vector3(0, 0.3, 4.2)
			_look(node.global_position - player.global_position, 1.0)
			tale.set("_said_face", -1)
			tale.call("_there", pane)
			tale.set("_face", f)
			await _wait(1.2)
			await _shot("face_%d" % f)
			print("CGP face %d %s '%s'" % [f, tale.get("_hiding"), tale.call("_line", f)])
	if "past" in parts:
		await _past()
	if "nook" in parts:
		story.call("set_var", "caves_step", (light.STEPS as Array).size())
		if not bool(caves.get("_built")):
			caves.call("_build")
		light.set("_step", (light.STEPS as Array).size())
		for i in (light.get("_gates") as Array).size():
			light.call("_open", i, true)
		tale.call("_hide_face")
		await _put(0.0, 181.0)
		await _walk(_in(0.0, 186.5))
		await _scene("her")
		_check(bool(tale.call("found")), "Marble is found")
		await _scene("knock", 8.0, 0.8)
		_check(int(copy.call("state")) == 1, "she asked, as %s" % copy.call("who"))
	else:
		story.call("set_var", "caves_step", (light.STEPS as Array).size())
		story.call("set_flag", "caves_found")
		story.call("set_var", "caves_day", world.call("cycle_index"))
		story.call("set_var", "caves_copy", 1)
		story.call("set_var", "caves_who", str(gone.back()) if not gone.is_empty() else "marblepie")
	var day0: int = world.call("cycle_index")
	if "out" in parts:
		await _put(0.3, 189.0)
		await _hid("ask")
		await _walk(_in(0.3, 193.4), 0.4)
		_check(tale.call("offer", player.global_position) == "let her out", "at the glass: '%s'" % tale.call("offer", player.global_position))
		await _press(&"interact")
		await _scene("let_out")
		_check(int(copy.call("state")) == 2 and copy.get("follows"), "she is out, and follows")
		await _walk(_in(0.4, 187.0))
		await _hid("follows")
		await _walk(_in(-2.7, 188.4), 0.5)
		print("CGP by the cart: '%s'" % tale.call("offer", player.global_position))
		await _walk(_in(-3.4, 189.2), 0.5, 4.0)
		_check(tale.call("offer", player.global_position) == "ride out", "the cart: '%s'" % tale.call("offer", player.global_position))
		await _press(&"interact")
		await _wait(3.0)
		_check(not bool(caves.get("inside")), "rode out")
		await _walk(tale.call("_out", 0.0, -22.0))
		await _hid("follows_out")
		print("CGP she is %.1f m behind" % (copy.get("her") as Node3D).global_position.distance_to(player.global_position))
	if "pen" in parts:
		if int(copy.call("state")) != 2:
			copy.call("put_val", "caves_copy", 2)
			copy.call("put_val", "caves_out_day", world.call("cycle_index"))
			copy.call("put_val", "caves_gem_day", world.call("cycle_index"))
			copy.call("_make_her", player.global_position)
			copy.set("follows", true)
		var spot: Transform3D = copy.call("pen_spot")
		var away := -spot.basis.z
		print("CGP pen '%s' at %s" % [copy.call("val", "caves_pen", ""), spot.origin])
		ranch.call("_place_player", ranch.call("_ground_point", spot.origin + away * 24.0) + Vector3.UP * 0.2, 0.0)
		await _wait(1.0)
		await _clear()
		await _walk(spot.origin, 5.0)
		if not bool(copy.get("_busy")):
			await _clear()
			await _walk(spot.origin, 5.0)
		print("CGP   free=%s mid=%s game=%s menus=%s talking=%s far=%.1f busy=%s" % [ranch.call("scene_free"), ranch.call("mid_story"), ranch.call("at_a_game"), ranch.call("_no_other_menu_open"),
			ranch.get("people").call("is_talking"), player.global_position.distance_to(spot.origin), copy.get("_busy")])
		await _scene("pen")
		_check(bool(copy.call("val", "caves_seen_pen", false)), "you saw her in the pen")
		_check(float((ranch.call("gray_valley") as Object).call("want")) > 0.0, "gray %.2f, shown %.2f" % [ranch.call("gray_valley").call("want"), ranch.call("gray_valley").get("shown")])
		for d in 4:
			_day(1)
			ranch.call("gray_valley").call("go", 1.0)
			await _wait(1.6)
			await _clear()
			if d in [0, 3]:
				var cam := Camera3D.new()
				root.add_child(cam)
				cam.global_position = spot.origin + away * 9.0 + Vector3.UP * 9.0
				cam.look_at(spot.origin + Vector3.UP)
				cam.make_current()
				await _hid("pen_day_%d" % (d + 1))
				cam.queue_free()
		player.global_position = ranch.call("_ground_point", spot.origin + away * 2.0) + Vector3.UP * 0.2
		_look(spot.origin - player.global_position, 1.0)
		await _wait(1.0)
		await _clear()
		await _wait(0.6)
		await _hid("gem")
		_check(tale.call("offer", player.global_position) == "take the gem", "in the morning: '%s'" % tale.call("offer", player.global_position))
		await _press(&"interact")
		await _wait(0.6)
		_check(tale.call("offer", player.global_position) == "take her with you", "then: '%s'" % tale.call("offer", player.global_position))
	if "back" in parts:
		await _press(&"interact")
		await _wait(1.0)
		await _hid("fetched")
		_check(bool(copy.get("follows")), "she comes along")
		await _put(4.4, 10.0)
		_check(tale.call("offer", player.global_position) == "ride in", "the cart in: '%s'" % tale.call("offer", player.global_position))
		again.set("_day", 0)
		await _put(0.3, 189.0)
		await _walk(_in(0.4, 193.4), 0.4)
		_check(tale.call("offer", player.global_position) == "send her back in", "at the glass: '%s'" % tale.call("offer", player.global_position))
		await _press(&"interact")
		await _scene("back")
		_check(int(copy.call("state")) == 3 and float(ranch.call("gray_valley").call("want")) == 0.0, "gone, and the gray with her")
	if "buck" in parts:
		copy.call("_drop_her")
		copy.set("follows", false)
		copy.call("put_val", "caves_copy", 1)
		await _put(0.3, 189.0)
		copy.call("_put_gem")
		await _walk(_in(-1.4, 187.6), 0.4)
		_check(tale.call("offer", player.global_position) == "buck it at the glass", "at the crystal: '%s'" % tale.call("offer", player.global_position))
		await _press(&"interact")
		await _scene("buck", 8.0, 0.4)
		_check(int(copy.call("state")) == 4 and story.call("has_flag", "caves_crystal"), "broken")
		await _hid("rock")
		caves.call("step_in", false)
		var house := ranch.get_node(^"Buildings/Farmhouse") as Node3D
		ranch.call("_place_player", house.to_global(Vector3(1.6, 0.3, float(house.get("depth")) * 0.5 + 3.4)), house.global_rotation.y)
		await _wait(1.5)
		_look(house.global_position - player.global_position, 1.0)
		await _hid("door")
		_day(1)
		# (Her game waits, so that she is outside with her lock.)
		story.call("set_flag", "caves_dark")
		tale.set("_out_day", -1)
		ranch.call("_place_player", tale.call("_out", -1.0, -34.0, 0.3), -PI * 0.5)
		await _wait(2.5)
		ranch.call("_place_player", tale.call("_out", -1.0, -20.0, 0.3), -PI * 0.5)
		await _clear()
		await _walk(tale.call("_out", -2.6, -10.0), 0.8)
		await _wait(1.6)
		for b: Node in root.find_children("*", "Node3D", true, false):
			if b is StageActor and (b as StageActor).id == &"maudpie" and (b as Node3D).is_visible_in_tree():
				var f := (b as StageActor).face_point()
				var cam := Camera3D.new()
				root.add_child(cam)
				cam.global_position = f - (b as Node3D).global_basis.z * 3.2 + Vector3.UP * 0.2
				cam.look_at(f - Vector3.UP * 0.2)
				cam.make_current()
				await _wait(0.2)
				await _shot("maud_next_day")
				cam.queue_free()
		_check(int(copy.call("val", "caves_said", -1)) == 4, "Maud had a word")
		for b: Node in get_nodes_in_group(&"pony_body"):
			if b is Pony and (b as Pony).get_data() != null and String((b as Pony).get_data().id) == "marblepie":
				var p3 := (b as Node3D).global_position
				ranch.call("_place_player", p3 + Vector3(-3.0, 0.3, 0.6), -PI * 0.5)
				await _wait(1.0)
				var cam := Camera3D.new()
				root.add_child(cam)
				for a: float in [-0.7, 0.7, 2.4]:
					cam.global_position = (b as Node3D).global_position + (-(b as Node3D).global_basis.z).rotated(Vector3.UP, a) * 2.4 + Vector3.UP * 1.5
					cam.look_at((b as Node3D).global_position + Vector3.UP * 1.15)
					cam.make_current()
					await _wait(0.15)
					await _shot("lock")
				cam.queue_free()
				_check(b.has_meta(&"pink_lock"), "one pink lock")
	if "dark" in parts:
		story.call("set_flag", "caves_dark", false)
		copy.call("put_val", "caves_copy", 3 if not "buck" in parts else copy.call("state"))
		while again.call("today") != &"dark" and int(world.call("cycle_index")) < day0 + 12:
			_day(1)
			_tick()
		if bool(caves.get("inside")):
			caves.call("step_in", false)
			ranch.call("_place_player", tale.call("_out", 0.0, -20.0, 0.3), 0.0)
			await _wait(1.0)
		print("CGP day %d: '%s' told %s" % [world.call("cycle_index"), again.call("words"), again.get("_told")])
		copy.call("put_val", "caves_copy", 3)
		await _put(0.0, 141.0)
		await _scene("dark")
		_check(int(again.get("state")) == 2, "hiding")
		await _hunt()
		await _scene("dark_end", 14.0)
		_check(story.call("has_flag", "caves_dark") and is_zero_approx(float(light.get("dark"))), "found her three times, the light is back")
	if "early" in parts:
		story.call("set_flag", "caves_dark")
		if int(copy.call("val", "caves_dark_day", -1)) < 0:
			copy.call("put_val", "caves_dark_day", world.call("cycle_index"))
		if out != "":
			story.call("set_flag", "caves_crystal", false)
		for i in 12:
			if again.call("due", story, world.call("cycle_index"), true) == &"early" and again.call("today") == &"early":
				break
			_day(1)
			_tick()
		print("CGP day %d: today %s, the cart stops at %.0f" % [world.call("cycle_index"), again.call("today"), again.call("stop")])
		await _put(0.0, 100.6)
		await _walk(_in(1.0, 109.0), 0.7)
		await _scene("early", 8.0, 0.4)
		_check(int(again.get("state")) == 4, "she is early")
		var t := 0.0
		var next := 0.0
		while int(again.get("state")) == 4 and t < 70.0:
			# Where she is, over on this side.
			var h: Vector2 = again.get("_her_l")
			var to := _in(h.x, h.y) - player.global_position
			to.y = 0.0
			if to.length() > 0.5:
				_look(to, 0.3)
				ev.press(&"move_forward")
			else:
				ev.release(&"move_forward")
			await physics_frame
			t += 1.0 / 60.0
			if t > next:
				next += 0.5 if t < 9.0 else 2.0
				await _shot("mirror")
		ev.release(&"move_forward")
		print("CGP caught %d of %d in %.0f s" % [again.get("got"), again.get("tries"), t])
		await _scene("early_end")
		_check(story.call("has_flag", "caves_early"), "the last look")
	if "press" in parts:
		caves.call("step_in", false)
		var works: Node3D = ranch.call("rainbow_factory")
		works.call("enter", Vector3(0, 1.4, 31.0), PI)
		var room: Node3D = (load("res://world/night_presses.gd") as Script).new()
		ranch.add_child(room)
		room.call("setup", ranch, player, works)
		room.set("crystal", true)
		room.call("begin", [&"lyra", &"carrottop", &"berrypunch"] as Array[StringName])
		var t := 0.0
		player.set("sprint_on", true)
		while t < 60.0 and bool(room.get("crystal")) and int(room.get("state")) == 1:
			(player.get_node(^"CameraPivot/CameraRig") as Node).call("reset_look", PI)
			# On past the first, and then you stand and wait, with them behind you.
			if player.global_position.z - works.global_position.z < float((works.get("PRESS_Z") as Array)[0]) + 1.3 + 0.75 * floorf(t / 8.0):
				ev.press(&"move_right")
			else:
				ev.release(&"move_right")
			await physics_frame
			t += 1.0 / 60.0
		ev.release(&"move_right")
		await _shot("held")
		await _wait(0.3)
		await _shot("held")
		_check(not bool(room.get("crystal")), "the crystal took one; gone=%s with=%d" % [room.get("gone"), (room.get("line").get("line") as Array).size()])
		room.call("end")
	for w: String in ["_story_lead", "mid_story", "at_a_game", "_no_other_menu_open", "in_factory", "in_the_clouds", "on_the_beach"]:
		if ranch.has_method(w):
			print("CGP   %s=%s" % [w, ranch.call(w)])
	print("CGP fails=%d" % fails)
	print("CGP_DONE")
	quit()


## Toward the last sound that did not ring, walking.
func _hunt() -> void:
	var t := 0.0
	var next := 0.0
	player.set("sprint_on", false)
	while int(again.get("state")) in [2, 3] and t < 110.0:
		if int(again.get("state")) == 2:
			var p: Vector2 = again.SPOTS[int(again.get("_at_spot"))]
			var l := _here()
			var here := Vector2(l.x, l.z)
			var mid := Vector2(0, 163)
			var to := p
			# Round the heart, never through it.
			var a := (here - mid).angle()
			var d := angle_difference(a, (p - mid).angle())
			if absf(d) > 0.4 and here.distance_to(p) > 3.0:
				to = mid + Vector2.from_angle(a + signf(d) * 0.4) * 13.0
			var way := _in(to.x, to.y) - player.global_position
			way.y = 0.0
			_look(way, 0.3)
			ev.press(&"walk" if InputMap.has_action(&"walk") else &"move_forward")
			ev.press(&"move_forward")
			# Taps, so her hooves are quiet near her.
			if here.distance_to(p) < 7.0 and Vector2(player.velocity.x, player.velocity.z).length() > 3.6:
				ev.release(&"move_forward")
		else:
			ev.release(&"move_forward")
		await physics_frame
		t += 1.0 / 60.0
		if t > next:
			next += 2.0
			await _shot("hunt")
			if int(t) % 10 < 2:
				print("CGP hunt %.0f s round %d at %s speed %.1f spot %d" % [t, again.get("round_"), _here(), player.velocity.length(), again.get("_at_spot")])
	ev.release(&"move_forward")
	if InputMap.has_action(&"walk"):
		ev.release(&"walk")
	print("CGP hunt took %.0f s" % t)
