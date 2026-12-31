extends SceneTree
## THROUGH THE CAVES BY THE CONTROLS (world/crystal_caves.gd): from the ranch behind Spike, or with
## --mouth from the mine, to Marble. The stick, E and the lens; nothing is set for her.
## --gone: Maud was sent away.
## --leave=4,9: before those steps she goes out to the valley by the tunnel's mouth and walks in again.
## --gate: at the heart and at the first pane she shines at the shut gate first, as anypony would.
##   -- --out=<abs> [--mouth] [--from=<steps>] [--until=<steps>] [--every=<s>] [--slow] [--gone]   CVF_DONE
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var caves: Node3D
var light: Node3D
var tale: Node3D
var ev: Object
var out := ""
var every := 4.0
var t0 := 0
var shot := 0
var next := 0.0
var worst := 0.0
var turn := 2.4
var was_busy := false
var low := false
const LEGS: Array = [[[0, 8], [-3.0, 11.0]], [[1.2, 16], [3.4, 20.2]], [[1.5, 25], [0, 29], [0, 33], [1, 38], [2.0, 44.6]],
	[[0.8, 46.6], [2.3, 49.6], [0.6, 60.4], [-0.6, 62.0]], [[2.2, 64.2], [2.7, 67.2], [8.9, 73.9], [9.1, 78], [2.6, 84.8], [1.2, 86.0]], [[1.9, 88], [0, 92], [0, 100], [-2.6, 105.4]],
	[[-1, 111], [0.5, 114.6]], [[-1.2, 118.5], [-3.4, 121.3]], [[0, 126], [0, 136], [0.4, 142.4]], [[-2.8, 144], [-5, 148], [-13.4, 151.2]], [[-7, 151], [6, 151], [14.2, 155.2]], [[15.5, 160], [14.5, 169], [10.6, 175.2]]]


func _initialize() -> void:
	_run.call_deferred()


func _t() -> float:
	return (Time.get_ticks_msec() - t0) / 1000.0


func _run() -> void:
	var mouth := false
	var from := 0
	var until := 99
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--from="):
			from = a.substr(7).to_int()
		elif a.begins_with("--until="):
			until = a.substr(8).to_int()
		elif a.begins_with("--every="):
			every = a.substr(8).to_float()
		mouth = mouth or a == "--mouth"
		if a == "--slow":
			turn = 1.1
	DirAccess.make_dir_recursive_absolute(out)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	player = ranch.get("player")
	rig = ranch.get("_rig")
	ev = load("res://test_input/real_input.gd")
	caves = ranch.call("crystal_caves")
	light = caves.get("light")
	tale = caves.get("story")
	var story: Object = (ranch.get("_game_state") as Object).get("story")
	if OS.get_cmdline_user_args().has("--gone"):
		story.call("set_var", ranch.DELIVERED_IDS_VAR, ["maudpie"])
	if from > 0:
		story.call("set_flag", "caves_met")
		story.call("set_var", "caves_step", from)
	if from > 0:
		caves.call("_build")
	if mouth or from > 0:
		ranch.call("_place_player", tale.call("_out", 0.0, -13.0 if from > 0 else -32.0, 0.3), -PI * 0.5)
	var world: Object = ranch.get("_world")
	world.set("_elapsed", float(world.get("_elapsed")) + 4.0 * float((world.get_script() as Script).get_script_constant_map()["CYCLE_SECONDS"]))
	if DisplayServer.get_name() == "headless":
		# The ranch's own slow tick sleeps without a screen.
		var tm := Timer.new()
		tm.wait_time = 0.4
		root.add_child(tm)
		tm.timeout.connect(func() -> void: tale.call("tick", world.call("phase"), world.call("cycle_index")))
		tm.start()
	await create_timer(1.0).timeout
	print("CVF day %d phase %d due=%s" % [world.call("cycle_index"), world.call("phase"), tale.call("due")])
	t0 = Time.get_ticks_msec()
	if from == 0:
		if not mouth:
			while tale.get("spike") == null and _t() < 40.0:
				await create_timer(0.3).timeout
			print("CVF spike=%s road=%.0f m" % [tale.get("spike") != null, float(tale.get("_road_len"))])
			ev.press(&"move_forward")
			var stuck := 0.0
			var last := player.global_position
			while not bool(tale.call("met")) and _t() < 160.0 and not Cinematic.is_playing():
				var s: Node3D = tale.get("spike")
				if s != null:
					_face(s.global_position - player.global_position)
				await _frame()
				stuck = stuck + 1.0 / 60.0 if player.global_position.distance_to(last) < 0.01 else 0.0
				last = player.global_position
				if stuck > 1.5:
					stuck = 0.0
					print("CVF stuck behind him at ", last)
					ev.press(&"jump")
					await create_timer(0.2).timeout
					ev.release(&"jump")
			ev.release(&"move_forward")
		else:
			await _walk(tale.call("_out", 0.0, -5.6), true)
			while not Cinematic.is_playing() and _t() < 25.0:
				await create_timer(0.2).timeout
		if not Cinematic.is_playing():
			var hunt: Object = ranch.get("hunt")
			print("CVF waits: due=%s busy=%s free=%s menus=%s talking=%s near=%s floor=%s flat=%.1f" % [tale.call("due"), tale.get("_busy"), ranch.call("_free_for_the_end"), ranch.call("_no_other_menu_open"),
				ranch.get("people").call("is_talking") if ranch.get("people") != null else null, hunt.get("encounters").call("busy_near", player) if hunt != null else null, player.is_on_floor(), Vector2(player.global_position.x - 88.0, player.global_position.z + 106.0).length()])
		await _scene("the wall")
	if from == 3 or from == 4:
		for q: Vector2 in [Vector2(2.3, 50.6), Vector2(1.6, 55.0), Vector2(1.0, 58.5), Vector2(5.0, 70.0)]:
			var a: Vector3 = caves.call("place", Vector3(q.x, 4, q.y))
			print("CVF probe ", q, " ", light.get("_rails"), root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a - Vector3(0, 40, 0), 3)))
	print("CVF met=%s at %.0f s" % [tale.call("met"), _t()])
	# In by the tunnel.
	for q: Vector2 in caves.TUNNEL:
		if q.y > 1.0:
			var a: Vector3 = caves.MOUTH + (caves.AWAY if player.global_position.x > 500.0 else Vector3.ZERO)
			await _walk(a + Vector3(q.y, 0, -q.x), true)
	print("CVF in=%s at %.0f s, built=%s" % [caves.get("inside"), _t(), caves.get("_built")])
	var n := (light.STEPS as Array).size()
	var leave := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--leave="):
			leave = a.substr(8).split(",")
	for s in range(int(light.get("_step")), mini(n, until)):
		var began := _t()
		var src: int = light.STEPS[s][2]
		if str(s) in leave:
			await _out_and_in(s)
		if s < LEGS.size():
			if from > 0 and s == from:
				player.global_position = caves.call("at", light.GEMS[src].x if src != 6 else 2.0, light.GEMS[src].y - 2.6, 0.3)
				await create_timer(0.5).timeout
			else:
				for q: Array in LEGS[s]:
					await _walk(caves.call("place", Vector3(q[0], 0, q[1])))
		else:
			if s == from:
				player.global_position = caves.call("at", 0.0, 147.0, 0.3)
				await create_timer(0.5).timeout
			src = _who_sees(s)
			if src >= 0:
				await _round(light.GEMS[src])
		if OS.get_cmdline_user_args().has("--gate") and s in [11, 12]:
			await _at_the_gate(s)
		await _lean(s, src)
		await create_timer(0.7).timeout
		await _scene("after %d" % s)
		print("CVF step %d done=%s by gem %d, %.0f s (at %.0f)" % [s, int(light.get("_step")) > s, src, _t() - began, _t()])
		if int(light.get("_step")) <= s:
			break
	if int(light.get("_step")) >= n:
		if from >= n:
			player.global_position = caves.call("at", 0.0, 147.0, 0.3)
			await create_timer(0.5).timeout
		await _round(Vector2(0, 176))
		for q: Array in [[0, 180], [0, 184], [0, 186]]:
			await _walk(caves.call("place", Vector3(q[0], 0, q[1])))
		await _scene("her")
	print("CVF found=%s at %.0f s, offer='%s'" % [tale.call("found"), _t(), tale.call("offer", player.global_position)])
	if bool(tale.call("found")):
		await _walk(caves.call("place", Vector3(-1.4, 0, 187.0)))
		await _press(&"interact")
		await create_timer(3.0).timeout
		print("CVF rode out: inside=%s at %s" % [caves.get("inside"), player.global_position])
		await _shot("out")
		# Who sits by the mine now?
		ranch.call("_place_player", tale.call("_out", -3.0, -32.0, 0.3), -PI * 0.5)
		await create_timer(3.0).timeout
		var who := []
		for b: Node in get_nodes_in_group(&"pony_body"):
			if b is Pony and (b as Pony).get_data() != null and String((b as Pony).get_data().id) == "marblepie":
				who.append([(b as Node3D).global_position, (b as Node3D).visible])
				var to := (b as Node3D).global_position
				ranch.call("_place_player", to + Vector3(-4.0, 0.3, 1.5), -PI * 0.5)
				# Somepony else may be showing off, and have the lens.
				await create_timer(6.0).timeout
				to = (b as Node3D).global_position - player.global_position
				rig.call("reset_look", atan2(-to.x, -to.z))
				await create_timer(0.3).timeout
				var lens := root.get_camera_3d()
				print("CVF lens %s player %s her %s in view %s" % [lens.global_position, player.global_position, (b as Node3D).global_position, lens.is_position_in_frustum((b as Node3D).global_position + Vector3.UP)])
				every = 1.0
				await _shot("marble_out")
				every = 9999.0
		print("CVF marble outside: %s" % [who])
	print("CVF worst frame %.0f ms" % worst)
	print("CVF_DONE")
	quit()


## Out of the caves and in again on foot, and back to where she was by the open way.
func _out_and_in(s: int) -> void:
	var was: Vector3 = caves.call("local", player.global_position)
	caves.call("step_in", false)
	ranch.call("_place_player", tale.call("_out", 0.0, -5.0, 0.3), -PI * 0.5)
	await create_timer(1.0).timeout
	for q: Vector2 in caves.TUNNEL:
		if q.y > 1.0:
			var a: Vector3 = caves.MOUTH + (caves.AWAY if player.global_position.x > 500.0 else Vector3.ZERO)
			await _walk(a + Vector3(q.y, 0, -q.x), true)
	print("CVF out and in before step %d: inside=%s step=%s pane=%s" % [s, caves.get("inside"), light.get("_step"), light.get("pane")])
	player.global_position = caves.call("place", was + Vector3(0, 0.2, 0))
	await create_timer(0.6).timeout


func _at_the_gate(s: int) -> void:
	await _press(&"interact")
	await create_timer(0.2).timeout
	var said := false
	for i in 200:
		var cam := root.get_camera_3d()
		var d := (caves.call("place", light.get("_gates")[3].at) as Vector3) - cam.global_position
		var look := -cam.global_basis.z
		var m := turn / 60.0
		rig.call("add_look_delta", -clampf(angle_difference(atan2(-look.x, -look.z), atan2(-d.x, -d.z)), -m, m), -clampf(asin(d.normalized().y) - asin(look.y), -m, m))
		await _frame()
		said = said or not (light.get("_runners") as Array).is_empty()
	print("CVF step %d, the light on the shut gate: answered=%s, still step %s" % [s, said, light.get("_step")])
	await _press(&"interact")


func _frame() -> void:
	var a := Time.get_ticks_usec()
	await physics_frame
	if bool(tale.get("_busy")) != was_busy:
		was_busy = not was_busy
		if was_busy and not Cinematic.is_playing():
			print("CVF busy at %s (a fall?)" % caves.call("local", player.global_position))
	var here: Vector3 = caves.call("local", player.global_position)
	if caves.get("inside") and here.z < 140.0 and here.y < -0.3 and not low:
		print("CVF off the edge at %s, floor=%s way=%s speed=%.1f" % [here, player.is_on_floor(), light.call("board", here.x, here.z), player.velocity.length()])
	low = here.y < -0.3
	worst = maxf(worst, (Time.get_ticks_usec() - a) / 1000.0)
	if _t() > next:
		next = _t() + every
		await _shot("f_%03d" % shot)
		shot += 1


func _shot(name: String) -> void:
	if out == "" or every > 900.0:
		return
	await preload("res://scenes/test/shot_image.gd").drawn()
	var img := preload("res://scenes/test/shot_image.gd").of(root)
	img.resize(640, 360)
	img.save_jpg(out.path_join(name + ".jpg"), 0.88)


func _face(d: Vector3) -> void:
	rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), 0.14)


func _walk(to: Vector3, raw := false) -> void:
	ev.press(&"move_forward")
	var t := 0.0
	var still := 0.0
	var last := player.global_position
	while t < 14.0:
		if t > 0.5 and (caves.call("local", player.global_position) as Vector3).y < -9.0 and is_zero_approx(still):
			print("CVF falling at %s for %s" % [caves.call("local", player.global_position), caves.call("local", to)])
			await create_timer(1.5).timeout
		if raw and player.global_position.x > 500.0 and to.x < 500.0:
			to += caves.AWAY
		var d := to - player.global_position
		d.y = 0.0
		if d.length() < 0.9 or Cinematic.is_playing():
			break
		# Slow into a corner: the lens turns, then she goes.
		_face(d)
		await _frame()
		t += 1.0 / 60.0
		still = still + 1.0 / 60.0 if player.global_position.distance_to(last) < 0.01 else 0.0
		last = player.global_position
		if still > 1.0:
			still = 0.0
			print("CVF stuck at %s for %s" % [caves.call("local", last), caves.call("local", to)])
			ev.press(&"jump")
			await create_timer(0.2).timeout
			ev.release(&"jump")
	ev.release(&"move_forward")
	if t >= 14.0:
		print("CVF gave up a walk at %s for %s" % [caves.call("local", player.global_position), caves.call("local", to)])


## Round the heart, never through it.
func _round(to: Vector2) -> void:
	var mid := Vector2(0, 163)
	for k in 14:
		var l: Vector3 = caves.call("local", player.global_position)
		var p := Vector2(l.x, l.z)
		if p.distance_to(to) < 7.0:
			break
		var a := (p - mid).angle()
		var b := (to - mid).angle()
		var d := angle_difference(a, b)
		if absf(d) < 0.35:
			break
		var q := mid + Vector2.from_angle(a + signf(d) * minf(absf(d), 0.55)) * 13.2
		await _walk(caves.call("place", Vector3(q.x, 0, q.y)))
	var l: Vector3 = caves.call("local", player.global_position)
	var off := (Vector2(l.x, l.z) - to).normalized() * (1.9 if to != Vector2(0, 176) else 0.0)
	await _walk(caves.call("place", Vector3(to.x + off.x, 0, to.y + off.y)))


func _clear(i: int, s: int) -> bool:
	var g: Dictionary = light.get("_gems")[i]
	var was: Vector3 = g.dir
	var t: Dictionary = light.call("_target", s)
	g.dir = light.call("_way_to", i, t.at)
	var ok := bool(light.call("_trace", i))
	g.dir = was
	light.call("_trace", i)
	return ok


func _who_sees(s: int) -> int:
	var l: Vector3 = caves.call("local", player.global_position)
	var best := -1
	var seen := []
	for i in range(8, 12):
		if _clear(i, s):
			seen.append(i)
			if best < 0 or light.GEMS[i].distance_to(Vector2(l.x, l.z)) < light.GEMS[best].distance_to(Vector2(l.x, l.z)):
				best = i
	print("CVF pane %d seen by %s" % [light.get("pane"), seen])
	return best


func _press(a: StringName) -> void:
	ev.press(a)
	await create_timer(0.1).timeout
	ev.release(a)


func _lean(s: int, src: int) -> void:
	if int(light.get("on")) >= 0:
		await _press(&"interact")
	await create_timer(0.35).timeout
	await _press(&"interact")
	await create_timer(0.2).timeout
	if int(light.get("on")) < 0:
		print("CVF no lean at %s offer='%s'" % [caves.call("local", player.global_position), tale.call("offer", player.global_position)])
		return
	var t := 0.0
	while int(light.get("_step")) == s and t < 14.0:
		var tg: Dictionary = light.call("_target", s)
		if s >= 12:
			if tg.is_empty():
				break
			if t > 1.0 and not _clear(int(light.get("on")), s) and int(light.get("on")) >= 0:
				# She has slipped off to one this light can't see.
				await _press(&"interact")
				var i := _who_sees(s)
				if i < 0:
					break
				await _round(light.GEMS[i])
				await create_timer(0.3).timeout
				await _press(&"interact")
				await create_timer(0.2).timeout
				t = 0.0
				continue
		var p: Vector3 = tg.at
		if src == 3:
			p.x = 22.0 - p.x
		elif src == 6:
			p.x = 16.0 - p.x
		var cam := root.get_viewport().get_camera_3d()
		var d := (caves.call("place", p) as Vector3) - cam.global_position
		var look := -cam.global_basis.z
		var dy := angle_difference(atan2(-look.x, -look.z), atan2(-d.x, -d.z))
		var dp := asin(clampf(d.normalized().y, -1, 1)) - asin(clampf(look.y, -1, 1))
		var m := turn / 60.0
		rig.call("add_look_delta", -clampf(dy, -m, m), -clampf(dp, -m, m))
		await _frame()
		t += 1.0 / 60.0
	if int(light.get("_step")) == s:
		var g: Dictionary = light.get("_gems")[maxi(int(light.get("on")), 0)]
		print("CVF the light missed: on=%d from %s ends %s, wanted %s" % [light.get("on"), g.at, g.points[g.points.size() - 1], light.call("_target", s).get("at")])


func _scene(id: String) -> void:
	await create_timer(0.35).timeout
	if not Cinematic.is_playing():
		return
	print("CVF scene %s at %.0f s" % [id, _t()])
	ev.release(&"move_forward")
	var k := 0
	while Cinematic.is_playing():
		await create_timer(0.75).timeout
		await _shot("s_%s_%02d" % [id.replace(" ", "_"), k])
		k += 1
