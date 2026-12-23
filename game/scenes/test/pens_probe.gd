extends SceneTree
## THE PENS (world/night_pens.gd) with the real keys. careful: watches the guards, two or three a trip,
## the red lamp first. greedy: everypony in one line. stand: does nothing at all.
##   run it with --fixed-fps 60: it does not wait for the clock.
##   -- [--how=careful|greedy|stand] [--party=2] [--none] [--n=12] [--out=<abs>]   PEN_DONE
const IDS: Array[StringName] = [&"lyra", &"carrottop", &"berrypunch", &"minuette", &"bonbon", &"caramel", &"cheerilee", &"cloudchaser", &"flitter", &"lotusblossom", &"redheart", &"milkyway"]
const Pens := preload("res://world/night_pens.gd")
var room: Node3D
var player: CharacterBody3D
var how := "careful"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var n := 12
	var out := ""
	var have := {"key": true, "cello": true, "lantern": true, "party": 2, "hole": true}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--how="):
			how = a.substr(6)
		elif a.begins_with("--party="):
			have.party = int(a.substr(8))
		elif a == "--none":
			have = {"key": false, "cello": false, "lantern": false, "party": 0, "hole": false}
		elif a.begins_with("--n="):
			n = int(a.substr(4))
		elif a.begins_with("--out="):
			out = a.substr(6)
	if DisplayServer.get_name() == "headless":
		out = ""
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player") as CharacterBody3D
	for i in 60:
		await process_frame
	Cinematic.shared(self).skip()
	var works: Node3D = ranch.call("rainbow_factory")
	works.call("enter")
	room = Pens.new()
	ranch.add_child(room)
	room.call("setup", ranch, player, works)
	var t0 := Time.get_ticks_msec()
	room.call("begin", IDS.slice(0, n), have)
	var got: Array = []
	room.connect("done", func(a: Array, b: Array) -> void: got.append_array([a, b]))
	print("PEN how=%s guards=%d built in %d ms" % [how, (room.get("guards") as Array).size(), Time.get_ticks_msec() - t0])
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	var t := 0.0
	var said := 0.0
	var shot := 0
	var stuck := 0.0
	var last := Vector3.ZERO
	while t < 600.0 and got.is_empty():
		await physics_frame
		var dt := 1.0 / Engine.physics_ticks_per_second
		t += dt
		if how != "stand":
			_drive(dt)
		stuck = 0.0 if player.global_position.distance_to(last) > 0.01 else stuck + dt
		last = player.global_position
		if t > said:
			said += 20.0
			print("PEN  %5.0f s you=%s home=%d with=%d ready=%d taken=%d caught=%d red=%s still=%.0f" % [t, room.call("_flat", player.global_position), room.call("count", 0), room.call("count", 1), room.call("count", 2), room.call("count", 3), room.get("caught"), room.get("red"), stuck])
			if out != "":
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
				img.save_jpg(out.path_join("%s_%02d.jpg" % [how, shot]), 0.9)
				shot += 1
	Input.action_release(&"move_forward")
	print("PEN end %.0f s ready=%d taken=%d caught=%d said=%s" % [t, room.call("count", 2), room.call("count", 3), room.get("caught"), got])
	room.call("end")
	works.call("leave")
	print("PEN_DONE")
	quit()


var _way: Array[Vector2] = []
var _goal := -2
var _wait := 0.0
var _press := 0.0


## On the aisles: outer aisle x = +-5, and three ways across.
func _route(a: Vector2, b: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if a.y < 3.4 and absf(a.x) < 3.0:
		var s := signf(b.x) if absf(b.x) > 1.0 else 1.0
		out.append(Vector2(s * 3.4, 1.5))
		a = Vector2(s * 3.4, 4.0)
	var bx := signf(b.x) * 5.4 if absf(b.x) > 2.7 else 0.0
	if absf(a.x) > 2.7 and bx != 0.0 and signf(a.x) == signf(bx):
		out.append(Vector2(bx, a.y))
		out.append(Vector2(bx, b.y))
	else:
		var best := INF
		var cz := 5.0
		for c: float in [4.6, 16.1, 26.4]:
			var d := absf(c - a.y) + absf(c - b.y)
			if d < best:
				best = d
				cz = c
		if absf(a.x) > 2.7:
			out.append(Vector2(signf(a.x) * 5.4, cz))
		else:
			out.append(Vector2(a.x, cz))
		if bx != 0.0:
			out.append(Vector2(bx, cz))
			out.append(Vector2(bx, b.y))
		elif b.y > 24.0 and cz < 20.0:
			var s := signf(a.x) if a.x != 0.0 else 1.0
			out.append(Vector2(s * 5.4, cz))
			out.append(Vector2(s * 5.4, 26.4))
	out.append(b)
	return out


func _drive(dt: float) -> void:
	_press -= dt
	Input.action_release(&"move_forward")
	if int(room.get("state")) != 1:
		_goal = -2
		return
	var here: Vector2 = room.call("_flat", player.global_position)
	var ponies: Array = room.get("ponies")
	var with: int = room.call("count", 1)
	var home: int = room.call("count", 0)
	var most := 3 if how == "careful" else 4
	var red: int = room.get("red")
	var goal := -1
	if home > 0 and with < most:
		goal = _goal if _goal >= 0 and int(ponies[_goal].where) == 0 and red < 0 else -1
		if red >= 0:
			goal = red
		elif goal < 0:
			var d := INF
			for i in ponies.size():
				if int(ponies[i].where) == 0:
					var s: Dictionary = room.get("stalls")[ponies[i].stall]
					# Together, nearest to the slide last.
					var far := here.distance_to(Vector2(s.x, s.z)) + (0.6 * (28.0 - float(s.z)) if with == 0 else 0.0)
					if far < d:
						d = far
						goal = i
	if goal != _goal or _way.is_empty():
		_goal = goal
		var to := Vector2(0, 27.0)
		if goal >= 0:
			var s: Dictionary = room.get("stalls")[ponies[goal].stall]
			to = Vector2(signf(s.x) * 6.3, s.z)
		_way = _route(here, to)
	if room.call("offer", player.global_position) != "" and _press <= 0.0 and (goal >= 0 and int(room.call("_at_gate", player.global_position)) == goal or goal < 0):
		if goal >= 0 or home == 0:
			room.call("use")
			_press = 0.35
			return
	while not _way.is_empty() and here.distance_to(_way[0]) < 0.35:
		_way.pop_front()
	if _way.is_empty():
		return
	var d2 := _way[0] - here
	# How long until a guard has you in his light: going on, standing, or going back.
	if how == "careful":
		var back := here - d2.normalized() * 2.0
		var on := _free(here, _way, 3.4)
		if on < 2.4:
			var stay := _free(here, [], 0.0)
			var off := _free(here, [back] if Pens.clear(here, back) else [], 3.4)
			if stay >= maxf(on, off):
				return
			if off > on:
				d2 = -d2
	# Straight there, whichever way the camera says is forward (world/pen_cam.gd).
	root.get_viewport().get_camera_3d().set_meta(&"forward", Vector3(d2.x, 0, d2.y).normalized())
	Input.action_press(&"move_forward")


func _free(at: Vector2, way: Array, speed: float) -> float:
	var k := 0
	for i in 13:
		var left := speed * 0.2
		while i > 0 and k < way.size() and left > 0.0:
			var step := minf(left, at.distance_to(way[k]))
			at = at.move_toward(way[k], step)
			left -= step
			if at.distance_to(way[k]) < 0.05:
				k += 1
			else:
				break
		if _seen(at, i * 0.2):
			return i * 0.2
	return 2.6


func _seen(at: Vector2, secs: float) -> bool:
	for g: Dictionary in room.get("guards"):
		if float(g.look) > 0.0:
			secs = 0.0
		var c := g.way as Curve3D
		var len_ := c.get_baked_length()
		var s: float = float(g.at) + (-1.0 if g.back else 1.0) * float(g.speed) * secs
		if g.ring:
			s = fposmod(s, len_)
		var a := c.sample_baked(clampf(s, 0, len_), true)
		var b := c.sample_baked(fposmod(s + (-0.4 if g.back else 0.4), len_), true)
		if Pens.sees(Vector2(a.x, a.z), Vector2(b.x - a.x, b.z - a.z), at):
			return true
	return false
