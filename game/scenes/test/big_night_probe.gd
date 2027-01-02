extends "res://scenes/test/pens_probe.gd"
## THE BIG NIGHT AND THE TEA AFTER IT on a true save (true_save.gd), from Spike's board on, with the real keys and nothing
## skipped: the pens, the presses, the chimney, home; to bed; the Mayor at the table.
##   -- [--jobs=key,hole,lantern,cake,cello,cloud] [--trips=2] [--to=home|tea] [--from=night|tea] [--holes=1]   BNP_DONE
const TrueSave := preload("res://scenes/test/true_save.gd")
var ranch: Node
var board: Node3D
var night: Node3D
var _t := 0.0


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	var flags := ["first_sight", "heist_seen", "heist_jar"]
	for j in TrueSave.arg("jobs", "key,hole,lantern,cake,cello,cloud").split(",", false):
		flags.append("heist_" + j)
	var vars := {"reveal_route": "heist", "reveal_way": "broke_in", "heist_day": 9, "heist_job_day": 15, "heist_party": 2}
	if TrueSave.arg("from", "night") == "tea":
		flags.append("heist_night")
		vars.merge({"heist_night_day": 16, "heist_out": ["berrypunch", "minuette", "cheerilee", "caramel", "flitter"], "heist_gone": ["redheart"], "heist_tries": 1})
	var story := TrueSave.make(ranch, {"day": 16, "at": 860.0, "sent": ["bonbon", "lyra", "carrottop"], "kept": ["fluttershy", "applejack", "pinkiepie", "rarity"], "flags": flags, "vars": vars})
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	Cinematic.shared(self).started.connect(func() -> void:
		print("BNP film from %s" % [get_stack().slice(1, 6).map(func(d: Dictionary) -> String: return "%s:%s" % [String(d.source).get_file(), d.function])]))
	await _secs(2.0)
	await _until(func() -> bool: return not Cinematic.is_playing(), 40.0)
	board = ranch.call("heist_board")
	night = board.get("night")
	print("BNP card '%s' wants %s" % [(ranch.call("current_objective") as Dictionary).get("words"), board.call("wants")])
	if TrueSave.arg("from", "night") == "night":
		await _night(story)
	if TrueSave.arg("to", "tea") == "tea":
		await _tea(story)
	print("BNP_DONE")
	quit()


func _night(story: Object) -> void:
	# Up to the board as you would, from the barn door.
	ranch.call("_place_player", board.call("_b", Vector3(1.0, 0.95, 3.4)), 0.0)
	await _until(func() -> bool: return board.call("offer", player.global_position) == "go tonight", 6.0, board.call("_b", board.get("STAND")))
	await _until(func() -> bool: return not Cinematic.is_playing(), 40.0)
	print("BNP at %s of %s, film %s busy %s" % [player.global_position, board.call("_b", board.get("STAND")), Cinematic.is_playing(), board.get("_busy")])
	print("BNP offer '%s', card '%s', %s" % [board.call("offer", player.global_position), (ranch.call("current_objective") as Dictionary).get("words"), TrueSave.you(player)])
	await _tap()
	await _until(func() -> bool: return int(night.get("state")) == 1 and not bool(night.get("_busy")), 30.0)
	room = night.get("pens")
	await _holes("pens")
	how = "careful"
	var trips := int(TrueSave.arg("trips", "2")) * 3
	var t0 := _t
	while int(night.get("state")) == 1 and not bool(night.get("_busy")) and _t - t0 < 200.0:
		await physics_frame
		_t += 1.0 / Engine.physics_ticks_per_second
		if int(room.call("count", 2)) >= trips and int(room.call("count", 1)) == 0:
			if board.call("offer", player.global_position) == "go down":
				_stop()
				board.call("use")
				await _secs(0.5)
			else:
				_to(works_at(0, 27.0))
		else:
			_drive(1.0 / Engine.physics_ticks_per_second)
	_stop()
	print("BNP pens %.0f s, ready=%d taken=%d caught=%d" % [_t - t0, room.call("count", 2) if is_instance_valid(room) else -1, room.call("count", 3) if is_instance_valid(room) else -1, room.get("caught") if is_instance_valid(room) else -1])
	await _until(func() -> bool: return int(night.get("state")) == 2 and not bool(night.get("_busy")), 20.0)
	await _holes("presses")
	await _presses()
	await _until(func() -> bool: return int(night.get("state")) in [3, 5] and not bool(night.get("_busy")) or int(night.get("state")) == 4, 20.0)
	await _holes("vent")
	await _vent()
	await _until(func() -> bool: return int(night.get("state")) == 4, 90.0)
	print("BNP home: out %s gone %s, %s, card '%s'" % [story.call("get_var", "heist_out", []), story.call("get_var", "heist_gone", []), TrueSave.you(player), (ranch.call("current_objective") as Dictionary).get("words")])
	await _secs(5.0)


## With --holes=1: test/holes.gd from where you stand as each part begins (scenes/test/holes_probe.gd has the other places).
func _holes(of: String) -> void:
	if TrueSave.arg("holes", "") == "":
		return
	await _secs(1.5)
	var not_her: Array[RID] = []
	for n: Node in root.find_children("*", "CharacterBody3D", true, false):
		not_her.append((n as CharacterBody3D).get_rid())
	var r: Dictionary = (load("res://test/holes.gd") as Script).call("find", player.get_world_3d().direct_space_state, player.global_position, player.collision_mask, 60.0, 100000, 0.3, not_her, player.floor_max_angle)
	print("HOLES %s: %d spots, all %s, %d holes, from %s" % [of, r.spots, r.all, (r.holes as Array).size(), player.global_position])
	for w: Array in r.ways:
		print("HOLE %s by %s" % [w[-1], w[maxi(0, w.size() - 4)]])


func _presses() -> void:
	var r: Node3D = night.get("presses")
	var works: Node3D = night.get("works")
	var zs: Array = works.get("PRESS_Z")
	var t0 := _t
	while is_instance_valid(r) and int(r.get("state")) == 1 and _t - t0 < 120.0:
		await physics_frame
		_t += 1.0 / Engine.physics_ticks_per_second
		if not is_instance_valid(r):
			break
		var z := player.global_position.z - works.global_position.z
		var go := z < (61.8 if int(r.get("line").call("with_you")) > 0 else 64.0)
		for i in zs.size():
			if z > zs[i] - 2.3 and z < zs[i] - 1.6:
				go = go and not bool(r.call("shut_in", 0.0, 1.5, i)) and _behind(r, z, works) < 5.3 + 1.1 * (ceili(int(r.get("line").call("with_you")) / 2.0) - 2)
		(player.get_node(^"CameraPivot/CameraRig") as Node).call("reset_look", PI)
		if go:
			Input.action_press(&"move_right")
		else:
			Input.action_release(&"move_right")
	Input.action_release(&"move_right")
	print("BNP presses %.0f s" % (_t - t0))


static func _behind(r: Node3D, z: float, works: Node3D) -> float:
	var most := 0.0
	for p: Dictionary in r.get("line").get("line"):
		if not p.lost and not p.gone:
			most = maxf(most, z - ((p.node as Node3D).global_position.z - works.global_position.z))
	return most


func _vent() -> void:
	var v: Node3D = night.get("vent")
	var t0 := _t
	await _secs(3.0)
	while is_instance_valid(v) and int(night.get("state")) == 5 and _t - t0 < 90.0:
		await physics_frame
		_t += 1.0 / Engine.physics_ticks_per_second
		if is_instance_valid(v) and int(v.get("state")) == 1 and float(v.get("_rest")) <= 0.0 and float(v.get("t")) > float(v.get("takes")) + float(v.get("stops")) - 0.05:
			if board.call("offer", player.global_position) == "open it":
				board.call("use")
			else:
				_to(v.global_position + (v.get("YOU") as Vector3))
	_stop()
	print("BNP chimney %.0f s" % (_t - t0))


func _tea(story: Object) -> void:
	var tea: Node3D = board.get("tea")
	var world: Object = ranch.get("_world")
	world.call("set_elapsed", (int(world.call("cycle_index")) + 1) * 1200.0 + 60.0)
	await _until(func() -> bool: return int(tea.get("state")) == 1, 10.0)
	print("BNP morning: tea %s, card '%s', at %s" % [tea.get("state"), (ranch.call("current_objective") as Dictionary).get("words"), tea.get("at")])
	await _until(func() -> bool: return not Cinematic.is_playing(), 60.0)
	ranch.call("_place_player", (tea.call("_g", Vector2(5.5, 4.0)) as Vector3) + Vector3(0, 0.1, 0), 0.0)
	await _until(func() -> bool: return board.call("offer", player.global_position) != "", 8.0, tea.call("spot"))
	print("BNP you: can %s vel %s floor %s, touching %s" % [player.can_process(), player.velocity, player.is_on_floor(), range(player.get_slide_collision_count()).map(func(i: int) -> String: return str((player.get_slide_collision(i).get_collider() as Node).get_path()))])
	print("BNP tea at %s of %s, film %s, offer '%s'" % [player.global_position, tea.call("spot"), Cinematic.is_playing(), board.call("offer", player.global_position)])
	await _tap()
	var press := 0.0
	var t0 := _t
	while int(tea.get("state")) != 4 and _t - t0 < 160.0:
		await physics_frame
		_t += 1.0 / 60.0
		press -= 1.0 / 60.0
		_stop()
		if int(tea.get("state")) != 3:
			continue
		var here: Vector2 = tea.call("_flat", player.global_position)
		var want := here
		var worst := INF
		for p: Dictionary in tea.get("ponies"):
			if int(p.where) == 1 and float(p.on) > 0.8:
				var q: Vector2 = tea.call("path", p, p.on)
				var off := here.distance_to(q)
				if off < worst:
					worst = off
					want = q.limit_length(5.6)
		var o := str(tea.call("offer", player.global_position))
		if press <= 0.0 and (o == "shoo" or o == "more tea" and worst < 5.0):
			board.call("use")
			press = 0.6
		if worst == INF:
			want = Vector2(0.0, 2.2)
		if here.distance_to(want) > 1.2:
			var d := (want - here).normalized()
			if here.length() < 2.6 and d.dot(-here.normalized()) > 0.5:
				d = Vector2(-here.y, here.x).normalized() * (1.0 if here.cross(want) > 0 else -1.0)
			_to(player.global_position + Vector3(d.x, 0, d.y) * 3.0)
	_stop()
	print("BNP tea over after %.0f s: state %s statues %s slices %s out %s, %s" % [_t - t0, tea.get("state"), tea.get("statues"), tea.get("slices"), story.call("get_var", "heist_out", []), TrueSave.you(player)])
	await _secs(6.0)
	print("BNP card '%s'" % (ranch.call("current_objective") as Dictionary).get("words"))


func works_at(x: float, z: float) -> Vector3:
	return room.call("_p", x, 0.05, z)


func _stop() -> void:
	Input.action_release(&"move_forward")


## Toward it, whatever way the camera has forward.
func _to(at: Vector3) -> void:
	var d := at - player.global_position
	d.y = 0.0
	if d.length() < 0.3:
		_stop()
		return
	var cam := root.get_viewport().get_camera_3d()
	if cam.has_meta(&"forward"):
		cam.set_meta(&"forward", d.normalized())
	else:
		(player.get_node(^"CameraPivot/CameraRig") as Node).call("reset_look", atan2(-d.x, -d.z))
	Input.action_press(&"move_forward")


func _until(f: Callable, most: float, walk := Vector3.INF) -> void:
	var t0 := _t
	while not bool(f.call()) and _t - t0 < most:
		if walk != Vector3.INF:
			_to(walk)
		await physics_frame
		_t += 1.0 / Engine.physics_ticks_per_second
	_stop()
	if _t - t0 >= most:
		print("BNP waited too long (%.0f s): state %s" % [most, night.get("state") if night != null else null])


func _secs(s: float) -> void:
	for i in int(s * Engine.physics_ticks_per_second):
		await physics_frame
	_t += s


func _tap() -> void:
	Input.action_press(&"interact")
	await process_frame
	await process_frame
	Input.action_release(&"interact")
	await process_frame
