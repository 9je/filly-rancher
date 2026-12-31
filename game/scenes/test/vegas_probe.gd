extends SceneTree
## LAS PEGASUS (world/las_pegasus.gd, vegas_story.gd), looked at and played by a bot with keys.
##   -- [--frames=<abs> --every=0.5] [--do=look,ride,hello,cups,show,yonder,con,office,back,home,again,contest] [--wide=960]
##      [--rooms=port,hall] (of look) [--bad] (falls, and guesses wrong) [--skip] (every film) [--sent=<ids>] [--dark] (pulls the
##      switch) [--mine=<ids>] (in your pens)       VEGAS_DONE
## Prints for each part its state and the longest frame's work; BAD if one took over 25 ms (after the load).
var ev: Object = load("res://test_input/real_input.gd")
const DAY := 6
const LOOKS := {
	"port": [
		[0.0, [-22.0, 13.0, 128.0], [0.0, 13.0, 0.0], 62.0], [0.0, [4.0, 2.4, 104.0], [0.0, 6.0, 40.0], 62.0], [0.0, [0.0, 2.3, 68.0], [0.0, 14.0, 0.0], 64.0],
		[0.0, [10.0, 4.0, 50.0], [-60.0, 12.0, -20.0], 60.0], [0.0, [-10.0, 6.0, 40.0], [80.0, 14.0, 10.0], 62.0], [1.0, [-22.0, 13.0, 128.0], [0.0, 13.0, 0.0], 62.0], [1.0, [0.0, 2.3, 62.0], [0.0, 14.0, 0.0], 64.0],
		[1.0, [60.0, 60.0, 130.0], [-10.0, 6.0, 0.0], 60.0]],
	"yonder": [[1.0, [0.0, 3.4, -42.6], [0.0, 3.0, -65.0], 66.0], [1.0, [-10.0, 3.0, -48.0], [4.0, 2.6, -64.0], 60.0], [1.0, [6.0, 3.0, -57.0], [-40.0, 14.0, -58.0], 60.0], [1.0, [-6.6, 1.8, -50.4], [-9.6, 1.2, -53.0], 50.0]],
	"hall": [[1.0, [0.0, 2.4, 18.0], [0.0, 3.4, 0.0], 66.0], [1.0, [-13.0, 7.0, 14.0], [6.0, 3.0, -4.0], 66.0], [1.0, [13.0, 2.6, -13.0], [-14.0, 3.6, 4.0], 66.0], [1.0, [-6.0, 3.0, 8.0], [12.0, 7.0, -20.0], 60.0], [1.0, [6.4, 1.8, 11.0], [6.4, 1.6, 7.4], 40.0],
		[1.0, [10.6, 1.9, 0.6], [7.8, 1.3, 2.9], 46.0], [1.0, [-8.6, 2.0, 11.0], [-6.0, 1.2, 13.8], 46.0], [1.0, [0.0, 4.2, 9.6], [0.0, 5.2, 0.0], 50.0], [1.0, [9.0, 8.0, -6.0], [10.5, 7.6, -17.0], 60.0]],
	"arcade": [[1.0, [46.0, 2.3, 6.2], [46.0, 1.7, 11.0], 58.0], [1.0, [30.0, 3.0, 2.0], [48.0, 1.6, -4.0], 62.0], [1.0, [52.0, 3.0, -8.0], [34.0, 1.6, 9.0], 62.0], [1.0, [44.0, 2.4, 0.0], [36.0, 1.4, -10.0], 56.0], [1.0, [44.0, 2.0, 6.6], [46.0, 1.4, 11.0], 50.0]],
	"stage": [[1.0, [-28.0, 3.6, 10.0], [-52.0, 5.0, -6.0], 64.0], [1.0, [-48.5, 6.0, 11.0], [-48.5, 6.0, -8.0], 66.0], [1.0, [-60.0, 4.0, -10.0], [-44.0, 2.4, 6.0], 62.0], [1.0, [-48.0, 2.6, -1.4], [-53.0, 1.2, 2.4], 46.0]],
	"back": [[1.0, [0.0, 3.0, -92.0], [0.0, 2.6, -111.0], 66.0], [1.0, [9.0, 2.4, -98.0], [-12.0, 2.6, -108.0], 64.0], [1.0, [0.0, 2.0, -106.0], [0.0, 1.8, -111.0], 50.0]],
}
var frames := ""
var every := 0.5
var wide := 960
var args: PackedStringArray
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var place: Node3D
var tale: Node3D
var part := "boot"
var _n := 0
var _next := 0.0
var _held := {}
var _clock := 0.0
var _worst := {}
var _was := 0
var _draws := {}


func _initialize() -> void:
	_run.call_deferred()


func arg(key: String, other := "") -> String:
	for a in args:
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
	return other


func _run() -> void:
	args = OS.get_cmdline_user_args()
	frames = arg("frames")
	every = float(arg("every", "0.5"))
	wide = int(arg("wide", "960"))
	OS.set_environment("FILLY_OPEN", "las_pegasus")
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	rig = ranch.get("_rig")
	ranch.set("_interactive", true)
	place = ranch.call("las_pegasus")
	tale = place.get("story")
	if arg("sent") != "":
		tale.call("set_val", ranch.get("DELIVERED_IDS_VAR"), Array(arg("sent").split(",")))
	for id in arg("mine").split(",", false):
		var g: Node3D = (ranch.get("spawner") as Object).call("spawn_guest", load("res://data/ponies/%s.tres" % id), {}, player.global_position + Vector3(3, 0.1, 0), 4.0)
		(ranch.get("hunt") as Object).call("_win", g)
	for f in ["show_done", "ink_done", "set_done", "sick_done", "tune_done", "dead_done", "tail_done", "aj_done", "kite_done", "thread_done", "rec_met", "rec_done", "lz_done", "saw_done", "sight_done", "stray_down"]:
		tale.call("set_flag", f)
	tale.call("set_val", "cal_las_pegasus", DAY)
	tale.call("set_val", "cal_day", DAY)
	(ranch.get("_world") as Object).call("set_elapsed", DAY * 1200.0 + 300.0)
	await create_timer(1.0).timeout
	process_frame.connect(_every_frame)
	process_frame.connect(_who_paused)
	_who_paused()
	if "--skip" in args:
		_skipper()
	var todo := arg("do", "look").split(",")
	if todo[0] != "ride" and todo[0] != "look":
		await _jump_in(todo[0])
	for p in todo:
		part = p
		preload("res://scenes/test/frame_book.gd").part = p
		mark("BEGIN")
		await call("_" + p)
		mark("END")
		await _film_left(p)
		if p == "home":
			await create_timer(5.0).timeout
			_what_is_left()
	for k: String in _worst:
		if k != "boot":
			print("VEGAS work in %s: worst %d ms, most draws %d" % [k, _worst[k], int(_draws.get(k, 0))])
	print("VEGAS flags %s" % [["vegas_met", "vegas_hi", "vegas_flim", "vegas_flam", "vegas_flitter", "vegas_rode", "vegas_told", "vegas_out", "vegas_dark", "vegas_cut", "vegas_done", "vegas_hers"].filter(func(f: String) -> bool: return tale.call("flag", f))])
	print("VEGAS_DONE")
	quit()


## The game stood still in two films and nothing on them said why (2026-12-27).
var _paused_was := false
func _who_paused() -> void:
	if paused == _paused_was:
		return
	_paused_was = paused
	var up: Array[String] = []
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		if (n as CanvasLayer).visible:
			up.append(String(root.get_path_to(n)))
	var menu: Object = ranch.get("pause_menu")
	print("VEGAS PAUSED %s at %d ms, menu open %s, focus %s, layers %s" % [paused, Time.get_ticks_msec(), menu != null and bool(menu.call("is_open")), root.has_focus(), up])


## A FILM THAT WAS SKIPPED LEAVES WHAT A FILM THAT WAS SEEN LEAVES. Prints VEGAS SKIPPED <part> ok / BAD.
func _film_left(p: String) -> void:
	await create_timer(1.5).timeout
	var bad: Array[String] = []
	match p:
		"show":
			if (tale.get("show") as Node).get_child_count() > 0:
				bad.append("the act is still up: %d" % (tale.get("show") as Node).get_child_count())
		"office":
			if tale.has_node(^"Ropes"):
				bad.append("the ropes are still up")
			if (tale.get("statue") as Node3D).visible:
				bad.append("the statue stands")
		"back":
			if tale.call("flag", "vegas_dark"):
				for j: MultiMeshInstance3D in place.get("jars"):
					if j.multimesh.visible_instance_count != 0:
						bad.append("%d in the jars" % j.multimesh.visible_instance_count)
	print("VEGAS SKIPPED %s %s" % [p, "ok" if bad.is_empty() else "BAD " + "; ".join(bad)])


## WHAT IT LEFT BEHIND: the valley before you climbed in, against the valley you came home to.
var _before := {}
func _state() -> Dictionary:
	var out := {}
	var sky: Object = ranch.get("sky_rig")
	var env := sky.get("_environment") as Environment
	for q: Dictionary in env.get_property_list():
		if int(q.usage) & PROPERTY_USAGE_STORAGE:
			out["env." + String(q.name)] = env.get(q.name)
	for n: Node in ranch.get_children() + ranch.get_node(^"HUD").get_children() + player.get_children():
		if n is CanvasItem or n is Node3D:
			out["seen." + String(ranch.get_path_to(n))] = n.get("visible")
	for n: Node in player.find_children("Wear_*", "", true, false):
		out["worn." + n.name] = true
	for i in AudioServer.bus_count:
		out["bus." + AudioServer.get_bus_name(i)] = [snappedf(AudioServer.get_bus_volume_db(i), 0.1), AudioServer.is_bus_mute(i), AudioServer.get_bus_effect_count(i)]
	for n: Node in root.find_children("*", "AudioStreamPlayer", true, false) + root.find_children("*", "AudioStreamPlayer3D", true, false):
		if n.get("playing") and n.get("stream") != null and ("vegas" in String(n.get("stream").resource_path) or place.is_ancestor_of(n) or tale.is_ancestor_of(n)):
			out["sound." + String(n.get("stream").resource_path)] = n.get("volume_db")
	out["time_scale"] = Engine.time_scale
	out["physics"] = player.is_physics_processing()
	out["camera"] = String(root.get_camera_3d().get_path())
	out["inside"] = place.get("inside")
	out["room"] = place.get("room")
	out["mode"] = tale.get("mode")
	var c := ranch.get_node_or_null(^"HUD/Compass")
	if c != null:
		out["compass"] = (c.get("places") as Array).map(func(d: Dictionary) -> String: return String(d.get("name", "?")))
	return out


func _what_is_left() -> void:
	if _before.is_empty():
		return
	var now := _state()
	for k: String in now:
		if str(now[k]) != str(_before.get(k)):
			print("VEGAS LEFT %s: %s -> %s" % [k, str(_before.get(k, "nothing")).left(120), str(now[k]).left(120)])
	for k: String in _before:
		if not now.has(k):
			print("VEGAS LEFT %s: %s -> gone" % [k, str(_before[k]).left(120)])


func mark(s: String) -> void:
	print("VEGAS %6.1f s #%d %s: %s  mode=%s room=%s at %s bits=%d" % [_clock, _n, part, s, tale.get("mode"), place.get("room"), place.call("here"), int(tale.call("bits"))])


func _every_frame() -> void:
	var now := Time.get_ticks_usec()
	var d := root.get_process_delta_time()
	_clock += d
	if "--hair" in args and int(_clock * 2.0) != int((_clock - d) * 2.0) and tale.get("gladmane") != null:
		var h := (tale.get("gladmane") as Node3D).find_child("Wear_vg_pomp", true, false) as Node3D
		if h != null and h.get_child_count() > 0:
			var c := h.get_child(0) as Node3D
			var up := (tale.get("gladmane") as Node3D).global_basis.orthonormalized().inverse() * c.global_basis.orthonormalized()
			print("HAIR %.1f child rot %s scale %.2f pos %s seen in body %s clip %s" % [_clock, c.rotation, c.scale.x, c.position, up.get_euler(), (tale.get("gladmane") as Node3D).get("anim").current_animation])
	var ms := int(1000.0 * (Performance.get_monitor(Performance.TIME_PROCESS) + 0.0))
	if ms > int(_worst.get(part, 0)):
		_worst[part] = ms
		if ms > 25 and part != "boot":
			mark("BAD frame of %d ms" % ms if DisplayServer.get_name() != "headless" else "slow frame of %d ms" % ms)
	_was = now
	_draws[part] = maxi(int(_draws.get(part, 0)), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	if DisplayServer.get_name() == "headless" and Engine.get_process_frames() % 24 == 0:
		var w: Object = ranch.get("_world")
		tale.call("tick", w.call("phase"), w.call("cycle_index"))
	if frames != "" and part != "look" and _clock >= _next and DisplayServer.get_name() != "headless":
		_next = _clock + every
		_snap()


func _snap() -> void:
	var img := root.get_texture().get_image()
	img.resize(wide, wide * 9 / 16)
	img.save_jpg(frames.path_join("f_%04d.jpg" % _n), 0.88)
	_n += 1


func _skipper() -> void:
	while true:
		await create_timer(0.5).timeout
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()


# --- keys -------------------------------------------------------------------------------------------

func hold(a: StringName, on: bool) -> void:
	if bool(_held.get(a, false)) == on:
		return
	_held[a] = on
	if on:
		ev.press(a)
	else:
		ev.release(a)


func tap(a: StringName) -> void:
	ev.press(a)
	for i in 3:
		await process_frame
	ev.release(a)
	await process_frame


func idle() -> bool:
	return not Cinematic.is_playing() and not bool(tale.get("_busy"))


func until(f: Callable, limit := 90.0) -> bool:
	var end := _clock + limit
	while _clock < end:
		await process_frame
		if bool(f.call()):
			return true
	mark("_TIMEOUT waiting, busy=%s" % tale.get("_busy"))
	quit(1)
	await create_timer(5.0).timeout
	return false


func walk(x: float, z: float, near := 0.9, limit := 22.0, stop := Callable()) -> bool:
	var goal: Vector3 = place.call("at", x, z)
	return await go_to(goal, near, limit, stop)


func go_to(goal: Vector3, near := 0.9, limit := 22.0, stop := Callable()) -> bool:
	var end := _clock + limit
	while _clock < end:
		await physics_frame
		if stop.is_valid() and bool(stop.call()):
			hold(&"move_forward", false)
			return true
		if not idle():
			hold(&"move_forward", false)
			continue
		var d := goal - player.global_position
		if Vector2(d.x, d.z).length() < near:
			hold(&"move_forward", false)
			return true
		rig.call("reset_look", atan2(-d.x, -d.z))
		hold(&"move_forward", true)
	hold(&"move_forward", false)
	mark("STUCK going to %s, against %s" % [goal - (place.get("O") as Vector3), range(player.get_slide_collision_count()).map(func(i: int) -> String: return str((player.get_slide_collision(i).get_collider() as Node3D).position))])
	return false


func in_room(r: StringName) -> Callable:
	return func() -> bool: return place.get("room") == r and idle()


func press_e() -> void:
	mark("offer '%s'" % place.call("offer", player.global_position))
	await tap(&"interact")
	await create_timer(0.3).timeout


# --- the parts --------------------------------------------------------------------------------------------

func _jump_in(to: String) -> void:
	tale.call("_wait_there")
	place.call("build_all")
	tale.call("set_flag", "vegas_met")
	const BEFORE := ["ride", "hello", "swarm", "cups", "show", "yonder", "con", "office", "back", "home", "again", "contest"]
	const LEAVES := {"hello": ["vegas_hi"], "cups": ["vegas_flim"], "show": ["vegas_flam", "vegas_flitter"], "yonder": ["vegas_rode"], "con": ["vegas_told"], "office": ["vegas_out"], "home": ["vegas_done", "vegas_cut"]}
	for p: String in BEFORE:
		if p == to:
			break
		for f: String in LEAVES.get(p, []):
			tale.call("set_flag", f)
	if to in ["again", "contest"]:
		tale.call("set_val", "vegas_day", DAY - 3)
		if to == "contest":
			tale.call("set_flag", "vegas_last")
		return
	tale.set("mode", "ride")
	tale.call("_over_there")
	tale.call("_arrive")
	await create_timer(0.3).timeout


func _look() -> void:
	tale.call("_wait_there")
	place.call("build_all")
	place.call("port_balloon")
	place.call("be_inside", true)
	(ranch.get_node(^"HUD") as CanvasLayer).visible = false
	player.set_physics_process(false)
	(tale.get("guide") as Node3D).visible = false
	var cam := Camera3D.new()
	cam.far = 900.0
	root.add_child(cam)
	for r: String in arg("rooms", ",".join(PackedStringArray(LOOKS.keys()))).split(","):
		tale.set("_said", {})
		place.call("go", StringName(r))
		tale.call("_fill", StringName(r))
		for row: Array in LOOKS[r]:
			place.call("set_night", row[0])
			var o: Vector3 = place.get("O")
			cam.look_at_from_position(o + Vector3(row[1][0], row[1][1], row[1][2]), o + Vector3(row[2][0], row[2][1], row[2][2]))
			cam.fov = row[3]
			cam.make_current()
			player.global_position = cam.global_position + cam.global_basis.z * 3.0
			for i in 14:
				await process_frame
			if frames != "" and DisplayServer.get_name() != "headless":
				_snap()
				print("VEGAS look #%d %s %s draws %d" % [_n - 1, r, row[1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	cam.queue_free()


func _ride() -> void:
	var p: Vector3 = place.call("valley_at", 0.2, Vector2(15.0, 3.0))
	ranch.call("_place_player", p, PI * 0.5)
	await until(func() -> bool: return place.get("balloon") != null and (place.get("balloon") as Node3D).visible, 12.0)
	mark("a balloon; lead=%s" % (tale.call("lead") != null))
	await until(func() -> bool: return bool(place.get("_built")), 60.0)
	mark("built while you walked")
	if _before.is_empty():
		_before = _state()
	await go_to(place.call("valley_at", 0.0, Vector2(3.6, -1.6)), 1.0)
	await create_timer(1.0).timeout
	await press_e()
	await until(in_room(&"port"), 60.0)


func _hello() -> void:
	await walk(0.0, 80.0)
	await walk(0.0, 60.0)
	await walk(0.0, 40.0)
	await walk(0.0, 26.0, 0.5, 14.0, func() -> bool: return place.get("room") == &"hall")
	await until(in_room(&"hall"), 60.0)


func _cups() -> void:
	if place.get("room") == &"port":
		await _hello()
	await walk(7.0, 9.5, 1.2)
	await walk(15.0, 2.5, 1.2)
	await walk(22.5, 0.0, 0.5, 14.0, func() -> bool: return place.get("room") == &"arcade")
	await create_timer(0.6).timeout
	await walk(46.0, -3.2, 1.0)
	await press_e()
	var c: Node3D = tale.get("cups")
	await until(func() -> bool: return bool(c.get("on")), 40.0)
	var wrong := 2 if "--bad" in args else 0
	while bool(c.get("on")):
		await process_frame
		if c.get("phase") != "pick" or float(c.get("_t")) < 0.8:
			continue
		var want: int = c.get("pea")
		if wrong > 0:
			wrong -= 1
			want = (want + 1) % 3
		if want == 3:
			await tap(&"move_forward")
		else:
			while int(c.get("pick")) != want:
				await tap(&"move_left" if int(c.get("pick")) > want else &"move_right")
		mark("picks %d, round %d" % [want, c.get("round_")])
		await tap(&"interact")
	await until(in_room(&"arcade"), 40.0)


## The machine that works, with keys pressed: --waves=N, then she lets them eat.
func _swarm() -> void:
	if place.get("room") == &"port":
		await _hello()
	(ranch.get("_economy") as Object).call("grant", 50)
	tale.call("enter", &"arcade", 46.0, 4.0, 50.3, 9.4)
	await create_timer(0.6).timeout
	await walk(50.3, 9.0, 0.5)
	await press_e()
	var m: Node3D = (tale.get("finds") as Node).get("machine")
	var last := int(arg("waves", "4"))
	while m.get("_phase") == "play":
		await process_frame
		var g: RefCounted = m.get("game")
		var way := 0.0
		if int(g.get("wave")) <= last:
			way = (load("res://world/swarm_game.gd") as GDScript).call("aim", g)
		hold(&"move_left", way < 0.0)
		hold(&"move_right", way > 0.0)
		hold(&"interact", int(g.get("wave")) <= last)
	mark("points %d wave %d parade %d" % [m.get("game").points, m.get("game").wave, m.get("game").parade.size()])
	for a: StringName in [&"move_left", &"move_right", &"interact"]:
		hold(a, false)
	await create_timer(3.0).timeout
	await tap(&"move_back")
	await until(idle, 10.0)
	await create_timer(1.0).timeout
	mark("left it: offer '%s'" % place.call("offer", player.global_position))


func _show() -> void:
	if place.get("room") == &"port":
		await _hello()
	if place.get("room") == &"arcade":
		await walk(35.0, 0.0, 1.0)
		await walk(28.0, 0.0, 0.4, 14.0, func() -> bool: return place.get("room") == &"hall")
		await create_timer(0.4).timeout
	await walk(5.0, 11.0, 1.4)
	await walk(-8.0, 9.0, 1.4)
	await walk(-14.0, 1.0, 1.2)
	await walk(-22.6, 0.0, 0.5, 14.0, func() -> bool: return place.get("room") == &"stage")
	await create_timer(0.6).timeout
	await walk(-29.9, 2.2, 0.8)
	await walk(-29.9, -3.6, 0.8)
	await press_e()
	var c: Node3D = tale.get("show")
	await until(func() -> bool: return bool(c.get("on")), 40.0)
	var bad := 2 if "--bad" in args else 0
	var fell := 0
	while bool(c.get("on")):
		await process_frame
		if int(c.get("falls")) != fell:
			fell = int(c.get("falls"))
			mark("fell from bar %d" % int(c.get("bar")))
			if fell > 9:
				mark("_TIMEOUT falling")
				quit(1)
		if Cinematic.is_playing():
			continue
		match c.get("phase"):
			"perch":
				if c.call("_perch_can") and float(c.get("_t")) > 0.4:
					await tap(&"jump")
			"swing":
				var last := int(c.get("bar")) == 3
				if float(c.get("_t")) < 1.0:
					continue
				if last:
					if c.call("_over_it", c.call("landing")):
						await tap(&"jump")
				elif bool(c.call("_can")) != (bad > 0):
					bad -= int(bad > 0)
					await tap(&"jump")
			"fly":
				if int(c.get("bar")) == 1 and not bool(c.get("_tucked")) and c.call("_near_fire"):
					await tap(&"move_back")
			"dive":
				var off: float = place.call("at", c.call("tank_x", c.get("_clock")), 0.0).x - (c.get("_from") as Vector3).x
				off -= (c.get("_vel") as Vector3).x * 0.3
				hold(&"move_right", off > 0.4)
				hold(&"move_left", off < -0.4)
	hold(&"move_left", false)
	hold(&"move_right", false)
	mark("falls %d" % int(c.get("falls")))
	await until(in_room(&"stage"), 60.0)


func _home() -> void:
	if place.get("room") != &"port":
		tale.call("enter", &"port", 0.0, 30.0, 0.0, 60.0)
	await walk(0.0, 60.0)
	await walk(0.0, 84.0)
	await walk(1.0, 98.0, 1.4)
	await press_e()
	await until(func() -> bool: return tale.get("mode") == "" and idle(), 40.0)
	await create_timer(4.0).timeout


func _yonder() -> void:
	tale.call("enter", &"yonder", 0.0, -45.0, 0.0, -60.0)
	await create_timer(0.5).timeout
	await walk(0.0, -56.6, 0.8)
	await press_e()
	var c: Node3D = tale.get("coaster")
	await until(func() -> bool: return bool(c.get("on")) or idle(), 30.0)
	var was := -1
	var bad := "--bad" in args
	while bool(c.get("on")) and not bool(c.get("over")):
		await process_frame
		if int(c.get("leg")) != was:
			was = c.get("leg")
			mark("leg %s, stars %d bumps %d" % [c.get("_legs")[was].id, c.get("stars"), c.get("bumps")])
		var want: StringName = &"" if bad else (c.get("_shown") as Dictionary).get("key", &"")
		for k: StringName in [&"move_left", &"move_right", &"move_back", &"move_forward"]:
			hold(k, k == want)
	for k: StringName in [&"move_left", &"move_right", &"move_back", &"move_forward"]:
		hold(k, false)
	mark("stars %d bumps %d bags %d bonks %d" % [c.get("stars"), c.get("bumps"), c.get("bags"), c.get("_bonks")])
	await until(in_room(&"yonder"), 60.0)


## From guest to guest while he looks elsewhere (--bad: straight across, and hope).
func _con() -> void:
	tale.call("enter", &"hall", 0.0, 16.0, 0.0, 0.0)
	await create_timer(0.4).timeout
	var c: Node3D = tale.get("con")
	var o: Vector3 = place.get("O")
	var end := _clock + 260.0
	# Round 0 he only looks to the front: a pony with sense goes round behind him. --front: the hard way.
	var back := "--front" not in args
	var were := 0
	while bool(c.get("on")) and _clock < end:
		var a: Node3D = c.call("target")
		var side := signf(a.global_position.x - o.x)
		var from_side := signf((place.call("here") as Vector2).x)
		if from_side != side and (place.call("here") as Vector2).length() > 3.0:
			var way: Array = [Vector2(-12.4, -5.4), Vector2(-7.0, -11.6), Vector2(0.0, -15.6), Vector2(7.0, -11.6), Vector2(13.6, -4.0)] if back else [Vector2(-7.4, 13.8), Vector2(-3.0, 16.4), Vector2(4.6, 14.4), Vector2(9.0, 13.4), Vector2(12.6, 15.0), Vector2(17.4, 9.6)]
			if side < 0.0:
				way.reverse()
			for p: Vector2 in way:
				var w := 0.0
				while "--bad" not in args and c.get("carrying") and c.call("eye_on", o + Vector3(p.x, 0, p.y)) and w < 9.0:
					await process_frame
					w += root.get_process_delta_time()
				await walk(p.x, p.y, 1.0, 9.0)
				if int(c.get("caught")) != were:
					were = c.get("caught")
					mark("CAUGHT %d going to %s, he at %s turned %.2f" % [were, p, (tale.get("gladmane") as Node3D).global_position - o, (tale.get("gladmane") as Node3D).rotation.y])
					break
		if _clock > end:
			break
		if signf((place.call("here") as Vector2).x) != side:
			continue
		await go_to(a.global_position, 2.6, 9.0)
		if c.call("offer", player.global_position) != "":
			await press_e()
			mark("round %d, carrying %s, caught %d" % [c.get("round_"), c.get("carrying"), c.get("caught")])
	mark("caught %d" % int(c.get("caught")))


func _office() -> void:
	var b: Node3D = tale.get("brag")
	if place.get("room") != &"hall":
		tale.call("enter", &"hall", -8.0, 6.8, -8.0, 4.0)
	if part == "office" and not bool(tale.get("_busy")):
		tale.call("_con_over", true)
	await until(func() -> bool: return bool(b.get("on")), 60.0)
	var bad := 2 if "--bad" in args else 0
	var line := -1
	while bool(b.get("on")):
		await process_frame
		if Cinematic.is_playing():
			continue
		if int(b.get("line")) != line:
			line = b.get("line")
			mark("line %d strikes %d" % [line, b.get("strikes")])
		var strikes: int = b.get("strikes")
		hold(&"interact", b.get("phase") == "brag" or strikes < bad)
		if b.get("phase") == "nod" and float(b.get("_t")) > 0.5:
			hold(&"interact", false)
			await tap(&"move_back")
	hold(&"interact", false)
	mark("strikes %d" % int(b.get("strikes")))
	# (The office is in the hall: only his box says that all of it has been played.)
	await until(func() -> bool: return bool(tale.call("flag", "vegas_box")) and not Cinematic.is_playing(), 90.0)


func _back() -> void:
	tale.call("enter", &"hall", -12.0, -5.0, -16.0, -9.0)
	await create_timer(0.4).timeout
	await walk(-15.6, -9.0, 1.2)
	await press_e()
	await create_timer(1.2).timeout
	if "--dark" in args:
		await walk(0.0, -107.8, 0.7)
	else:
		await walk(0.0, -100.0, 0.7)
		await create_timer(1.0).timeout
		await walk(0.0, -91.4, 0.7)
	await press_e()
	await until(in_room(&"hall"), 60.0)
	await create_timer(4.0).timeout


func _again() -> void:
	await _ride()
	await _yonder()


func _contest() -> void:
	if place.get("room") != &"stage":
		if place.get("room") == &"":
			await _ride()
		tale.call("enter", &"stage", -29.9, 2.2, -29.9, -4.0)
	await create_timer(0.5).timeout
	await walk(-29.9, -3.2, 0.8)
	await press_e()
	var c: Node3D = tale.get("contest")
	while not bool(tale.call("flag", "vegas_contest")):
		await process_frame
		var w: String = c.get("wanted")
		if w != "":
			await tap({"up": &"move_forward", "down": &"move_back", "left": &"move_left", "right": &"move_right", "hop": &"jump"}[w])
	mark("contest over")
