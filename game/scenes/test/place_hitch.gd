extends SceneTree
## WHERE A NEW PLACE STOPS THE GAME (lag 1A): she comes to it as a player does, at a gallop, and its first
## scene starts. Every frame over 45 ms says what the main thread did in it: pieces of the place put up,
## physics ticks, pipelines built, who joined the tree. The jumps the probe makes itself are named PROBE.
##   -- --place=beach|gorge|cloud|apple|caves|deep|magic|settings|casino|meadow|none [--boot-times] [--old-pace] (a piece a physics tick) [--shots=<abs dir>]   PLACE_HITCH_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const PACE := 8.5
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var place: Node3D
var tale: Node3D
var rnl: Object
var shots := ""
var part := ""
var _ticks := 0
var _fresh: Array[String] = []
var _worst := {}
var _built := {}
var _draw := 0.0
var _drew := 0
var _n := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var id := "beach"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--place="):
			id = a.substr(8)
		elif a.begins_with("--shots="):
			shots = a.substr(8)
			DirAccess.make_dir_recursive_absolute(shots)
		elif a == "--old-pace":
			(load("res://world/piece_pace.gd") as GDScript).set("ms", 1e9)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	Engine.max_fps = 60
	player = ranch.get("player")
	rig = ranch.get("_rig")
	rnl = ranch.get("rnl_world")
	physics_frame.connect(func() -> void: _ticks += 1)
	node_added.connect(func(n: Node) -> void: _fresh.append(String(n.name) if n.get_parent() == null else String(n.get_parent().name) + "/" + String(n.name)))
	RenderingServer.frame_pre_draw.connect(func() -> void: _drew = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _draw = (Time.get_ticks_usec() - _drew) / 1000.0)
	_watch()
	part = "PROBE settling"
	(ranch.get("_economy") as Object).call("grant", 1000)
	await create_timer(3.0).timeout
	await call("_" + id)
	for p: String in _worst:
		var w: Array = _worst[p]
		w.sort()
		w.reverse()
		print("PLACE_HITCH %-7s %-28s over 45 ms: %2d, over 100: %d, pipes %d, worst %s" % [id, p, w.size(), w.filter(func(x: int) -> bool: return x > 100).size(), _built[p], str(w.slice(0, 6))])
	for k: String in _all:
		var f := (_all[k] as Array).map(func(x: Array) -> float: return x[0])
		var g := (_all[k] as Array).map(func(x: Array) -> float: return x[1])
		f.sort()
		g.sort()
		print("HITCH_USUAL [%s] frames=%d ms: median %.0f, 95%% %.0f, worst %.0f; gpu ms: median %.1f, 95%% %.1f" % [k, f.size(), f[f.size() / 2], f[f.size() * 95 / 100], f[-1], g[g.size() / 2], g[g.size() * 95 / 100]])
	print("PLACE_HITCH_DONE")
	quit()


func _cpu_ms() -> float:
	var f := FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	return f.get_line().get_slice(" ", 0).to_float() / 1e6 if f != null else 0.0


func _pipes() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))


func _todo() -> Array:
	return (place.get("_steps") as Array).map(func(c: Callable) -> String: return String(c.get_method()) + str(c.get_bound_arguments()).left(24)) if place != null else []


## Part -> [ms, gpu ms] of every frame of it.
var _all := {}


func _watch() -> void:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var last := Time.get_ticks_usec()
	var cpu := _cpu_ms()
	var pipes := _pipes()
	var was: Array = []
	var next := 0
	while true:
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		var c := _cpu_ms()
		var pi := _pipes()
		var todo := _todo()
		preload("res://scenes/test/frame_book.gd").part = part
		if not _worst.has(part):
			_worst[part] = []
		var did := BootClock.take()
		_built[part] = int(_built.get(part, 0)) + pi - pipes
		if not _all.has(part):
			_all[part] = []
		(_all[part] as Array).append([ms, RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())])
		if ms > 45.0:
			(_worst[part] as Array).append(roundi(ms))
			var who := {}
			for s in _fresh:
				var k := s.get_slice("/", 0)
				who[k] = int(who.get(k, 0)) + 1
			var up := was.slice(0, maxi(was.size() - todo.size(), 0))
			print("HITCH [%s] %4.0f ms cpu=%.0f draw=%.0f ticks=%d pipes=%d built=%s new=%d %s %s" % [part, ms, c - cpu, _draw, _ticks, pi - pipes, str(up).left(200), _fresh.size(), str(who).left(140), did])
		cpu = c
		pipes = pi
		was = todo
		_ticks = 0
		_fresh.clear()
		if shots != "" and Time.get_ticks_msec() > next:
			next = Time.get_ticks_msec() + 700
			var img := root.get_texture().get_image()
			img.resize(480, 270)
			img.save_jpg(shots.path_join("f_%04d.jpg" % _n), 0.8)
			_n += 1
			last = Time.get_ticks_usec()
			cpu = _cpu_ms()


func _ground(x: float, z: float) -> float:
	return float(rnl.call("surface_at", x, z))


func _put(x: float, z: float) -> void:
	ranch.call("_place_player", Vector3(x, _ground(x, z) + 0.2, z), 0.0)


## At a gallop to there. `at` gives the world's place for a point of the way; `stop` ends it.
func _glide(to: Vector2, at: Callable, from: Callable, stop := Callable()) -> void:
	# Straight through what stands in the way: only the time it takes counts here.
	var mask := player.collision_mask
	player.collision_mask = 0
	for i in 900:
		await physics_frame
		if stop.is_valid() and bool(stop.call()):
			player.collision_mask = mask
			return
		if Cinematic.is_playing():
			# Somepony else's scene on the way there.
			if i % 60 == 59:
				print("PLACE_HITCH a scene in the way, skipped")
				Cinematic.shared(self).skip()
			continue
		var q: Vector2 = from.call()
		var d := to - q
		if d.length() < 0.3:
			player.collision_mask = mask
			return
		q += d.normalized() * minf(PACE / 60.0, d.length())
		var was := player.global_position
		player.global_position = at.call(q)
		player.velocity = Vector3.ZERO
		var w := player.global_position - was
		rig.call("reset_look", atan2(-w.x, -w.z))
	print("PLACE_HITCH_FAIL stuck at %s on the way to %s, scene=%s paused=%s" % [player.global_position, to, Cinematic.is_playing(), paused])


func _over(to: Vector2, stop := Callable()) -> void:
	await _glide(to, func(q: Vector2) -> Vector3: return Vector3(q.x, _ground(q.x, q.y) + 0.1, q.y),
		func() -> Vector2: return Vector2(player.global_position.x, player.global_position.z), stop)


## Along the place's own tunnel. `side`: which way it runs from its mouth (east for the beach and the caves).
func _through(east: bool) -> void:
	var foot := func() -> Vector3: return (place.get("MOUTH") as Vector3) + ((place.get("AWAY") as Vector3) if bool(place.get("inside")) else Vector3.ZERO)
	var c: Variant = (place.get_script() as Script).get_script_constant_map().get("CLIMB", 0.0)
	for t: Vector2 in place.get("TUNNEL"):
		await _glide(t, func(q: Vector2) -> Vector3:
				return (foot.call() as Vector3) + (Vector3(q.y, q.y * float(c) + 0.2, -q.x) if east else Vector3(q.x, q.y * float(c) + 0.2, q.y)),
			func() -> Vector2:
				var l: Vector3 = player.global_position - (foot.call() as Vector3)
				return Vector2(-l.z, l.x) if east else Vector2(l.x, l.z))


func _until(f: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		if bool(f.call()):
			return true
	print("PLACE_HITCH waited %.0f s for nothing in [%s]" % [secs, part])
	return false


## Aboard, once nopony else's scene is on.
func _board(who: Object) -> void:
	for i in 40:
		if bool(who.get("_riding")):
			return
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		elif i > 0:
			place.call("use")
		await create_timer(0.25).timeout
	print("PLACE_HITCH_FAIL no ride: offer '%s' at %s, scene=%s, busy %s, waiting %s, phase %s" % [place.call("offer", player.global_position), player.global_position, Cinematic.is_playing(),
		tale.get("_busy"), tale.get("_wait"), (ranch.get("_world") as Object).call("phase")])
	print("PLACE_HITCH open %s, its day %s, the day %s, guide %s" % [place.call("is_open") if place.has_method("is_open") else "?", tale.call("val", "cloud_day", -1) if tale.has_method("val") else "?", tale.get("_day"), tale.get("guide")])


## Her horn: lit, a big spell, and the beam at a pony. And again.
func _magic() -> void:
	const Glow := preload("res://systems/horn_glow.gd")
	part = "PROBE jump"
	_put(20.0, -94.0)
	await create_timer(3.0).timeout
	for go in 2:
		part = "first cast" if go == 0 else "second cast"
		Glow.cast(player, 1.4)
		Glow.flare(player)
		await create_timer(2.0).timeout
	part = "PROBE a pony"
	var her: Node3D = ranch.get("spawner").call("spawn_guest", load("res://data/ponies/caramel.tres"), {}, player.global_position + Vector3(4, 0.2, 0), 6.0)
	if her == null:
		for p: Node3D in ranch.get("spawner").call("get_spawned"):
			her = p
	await ranch.call("_stand_player_near", her, 5.0)
	await ranch.call("_aim_rig_at", her.global_position + Vector3(0, 0.65, 0))
	await create_timer(2.0).timeout
	part = "the beam"
	var beam: Node = player.call("get_magic_beam")
	beam.set("follow_mode", false)
	beam.call("grab")
	beam.set("_beaming", true)
	beam.call("_begin_hold", her)
	await create_timer(2.5).timeout


func _settings() -> void:
	var menu: CanvasLayer = ranch.get("pause_menu")
	for go in 2:
		part = "pause menu %d" % go
		menu.call("open")
		await create_timer(1.0).timeout
		part = "settings %d" % go
		menu.call("_open_settings")
		await create_timer(1.0).timeout
		if shots != "":
			root.get_texture().get_image().save_jpg(shots.path_join("settings_%d.jpg" % go), 0.9)
		var set: Control = menu.call("settings_menu")
		for tab in [1, 2, 3, 0]:
			part = "settings %d, tab %d" % [go, tab]
			set.call("_switch_tab", tab)
			await create_timer(0.6).timeout
		part = "closing"
		menu.call("close")
		await create_timer(1.0).timeout


## The Palace's hall: up to its doors, in, and round it once.
func _casino() -> void:
	part = "PROBE another day"
	await _day(3)
	var step: Vector3 = ranch.call("_palace_step_point")
	part = "PROBE jump"
	_put(step.x + 60.0, step.z + 30.0)
	await create_timer(3.0).timeout
	part = "coming to it"
	await _over(Vector2(step.x, step.z))
	await create_timer(0.5).timeout
	part = "in"
	ranch.call("_palace_walk", true)
	await _until(func() -> bool: return bool(ranch.get("_in_palace")) and not bool(ranch.get("_palace_moving")), 20.0)
	part = "there"
	for i in 120:
		rig.call("reset_look", i * TAU / 120.0)
		await physics_frame
	await create_timer(1.0).timeout


## Over the open grass, and back over what she trod.
func _meadow() -> void:
	part = "PROBE jump"
	_put(20.0, -94.0)
	await create_timer(3.0).timeout
	part = "walk"
	for q: Vector2 in [Vector2(60, -90), Vector2(40, -50), Vector2(-40, -60), Vector2(-60, -100), Vector2(20, -94)]:
		await _over(q)


## The start and nothing else: what the shader caches hold when play begins (tools/hitch_run.sh keeps them).
func _none() -> void:
	pass


func _day(n: int) -> void:
	part = "PROBE another day"
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * n + 330.0)
	await create_timer(3.0).timeout


func _beach() -> void:
	place = ranch.call("tide_beach")
	tale = place.get("story")
	await _day(2)
	part = "PROBE jump"
	_put(70.0, 4.0)
	await create_timer(4.0).timeout
	part = "coming to it"
	await _over(Vector2(100.0, 4.0))
	await _over(Vector2(123.0, -3.2))
	part = "the toll"
	tale.call("pay")
	await _until(func() -> bool: return not bool(tale.get("_busy")), 10.0)
	part = "in"
	await _over(Vector2(123.0, -9.5))
	await _through(true)
	part = "there"
	var at := func(q: Vector2) -> Vector3: return place.call("at", q.x, q.y, 0.1)
	await _glide(Vector2(-2.0, 10.0), at, place.here)
	await _glide(Vector2(-12.6, 44.0), at, place.here, func() -> bool: return bool(tale.get("_busy")))
	part = "first scene"
	await _until(Cinematic.is_playing, 5.0)
	await create_timer(12.0).timeout


## The jump scenes/test/beach_play.gd makes: another day, a second, and from the ranch to the river at once.
func _beachjump() -> void:
	place = ranch.call("tide_beach")
	part = "PROBE as beach_play"
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * 2 + 330.0)
	place.get("story").call("tick", 1, 2)
	await create_timer(1.0).timeout
	_put(96.0, 4.0)
	await create_timer(6.0).timeout


func _caves() -> void:
	place = ranch.call("crystal_caves")
	tale = place.get("story")
	await _day(5)
	# (Open from the start, or it is only begun as she runs in.)
	tale.call("_story").call("set_flag", "caves_met")
	part = "PROBE jump"
	_put(62.0, -101.0)
	await create_timer(4.0).timeout
	part = "coming to it"
	await _over(Vector2(83.0, -105.0), Cinematic.is_playing)
	await _until(Cinematic.is_playing, 5.0)
	part = "first scene"
	await create_timer(8.0).timeout
	Cinematic.shared(self).skip()
	await _until(func() -> bool: return bool(tale.call("met")) and not Cinematic.is_playing() and not bool(tale.get("_busy")), 12.0)
	tale.call("_story").call("set_flag", "caves_met")
	part = "in"
	await _through(true)
	part = "there"
	await _glide(Vector2(0, 14), func(q: Vector2) -> Vector3: return place.call("at", q.x, q.y, 0.15), func() -> Vector2:
		var l: Vector3 = place.call("local", player.global_position)
		return Vector2(l.x, l.z))
	await create_timer(5.0).timeout


func _gorge() -> void:
	place = ranch.call("ghastly_gorge")
	tale = place.get("story")
	await _day(2)
	part = "PROBE jump"
	_put(30.0, 30.0)
	await create_timer(4.0).timeout
	part = "coming to it"
	await _over(Vector2(100.0, 30.0))
	await _until(func() -> bool: return bool(place.get("_built")), 30.0)
	part = "to the mouth"
	await _over(Vector2(123.0, 30.0))
	part = "in"
	await _through(true)
	part = "first look"
	var at := func(q: Vector2) -> Vector3: return place.call("at", q.x, q.y, 0.1)
	await _glide(Vector2(0.0, 9.0), at, place.here, func() -> bool: return bool(tale.get("_busy")))
	await _until(Cinematic.is_playing, 5.0)
	await create_timer(10.5).timeout
	part = "down"
	for q: Vector2 in [Vector2(-9, 17), Vector2(-10.2, 34), Vector2(1.6, 49.6)]:
		await _glide(q, at, place.here)
	await create_timer(1.0).timeout
	part = "the race's scene"
	tale.call("use")
	await _until(Cinematic.is_playing, 5.0)
	await _until(func() -> bool: return int(place.get("race").get("on")) == 2, 40.0)
	part = "running it"
	for z: float in [80.0, 100.0, 120.0, 150.0, 180.0, 205.0, 230.0, 245.0]:
		await _glide(place.call("way", place.call("along", Vector2(0, z))), at, place.here, Cinematic.is_playing)
	if not Cinematic.is_playing():
		# (An eel had it.)
		ranch.call("_place_player", at.call(Vector2(-9.0, 246.0)), 0.0)
	part = "her wing"
	await _until(func() -> bool: return int(tale.get("state")) == 2 and not bool(tale.get("_busy")), 40.0)
	tale.set("_pushed", 12)
	tale.set("_tank_m", 1.0)
	tale.call("_push")
	part = "the slide"
	await _until(func() -> bool: return not bool(tale.get("_busy")) and not Cinematic.is_playing(), 40.0)
	# (Over the gap, not along the bottom of it.)
	var over := func(q: Vector2) -> Vector3: return place.call("place", Vector3(q.x, float(place.call("way_at", q.x, q.y).z) + 0.15, q.y))
	await _glide(Vector2(-10.0, 276.0), over, place.here)
	await _glide(Vector2(-6.0, 292.0), at, place.here)
	part = "the end"
	await create_timer(30.0).timeout


func _deep() -> void:
	place = ranch.call("deep_everfree")
	tale = place.get("story")
	await _day(3)
	part = "PROBE jump"
	tale.set("force_open", true)
	_put(70.0, 52.0)
	await create_timer(4.0).timeout
	part = "coming to it"
	await _over(Vector2(86.0, 104.0))
	part = "in"
	await _through(false)
	part = "there"
	var at := func(q: Vector2) -> Vector3: return place.call("at", q.x, q.y, 0.15)
	var from := func() -> Vector2:
		var o: Vector3 = place.get("o")
		return Vector2(player.global_position.x - o.x, player.global_position.z - o.z)
	for q: Vector2 in [Vector2(2, 14), Vector2(-5, 32), Vector2(-4, 48)]:
		await _glide(q, at, from)
	part = "PROBE to the hall"
	player.global_position = place.call("at", -2.0, 146.0, 0.4)
	player.velocity = Vector3.ZERO
	await create_timer(1.0).timeout
	part = "first scene"
	await _glide(Vector2(-2, 158), at, from, Cinematic.is_playing)
	await _until(Cinematic.is_playing, 5.0)
	await create_timer(10.0).timeout


func _cloud() -> void:
	place = ranch.call("cloudsdale")
	tale = place.get("shift")
	place.set("force_open", true)
	# (Between two days the ranch counts none, -1, which is also what "not been today" is written as.)
	tale.call("_story").call("set_var", "cloud_day", -2)
	await _day(5)
	part = "PROBE jump"
	var f: Vector2 = place.get("FIELD")
	_put(f.x + 40.0, f.y + 2.0)
	# (It comes down while she is a little way off.)
	await _until(func() -> bool:
		if Engine.get_process_frames() % 30 == 0:
			place.call("tick", 1, 5)
		return tale.get("_wait") != null, 20.0)
	await create_timer(3.0).timeout
	part = "coming to it"
	await _over(f + Vector2(3.0, 1.0))
	await create_timer(2.5).timeout
	part = "first scene (the ride)"
	await _board(tale)
	await _until(func() -> bool: return bool(place.get("inside")), 40.0)
	part = "there"
	await _until(func() -> bool: return not Cinematic.is_playing(), 40.0)
	await create_timer(2.0).timeout


func _apple() -> void:
	place = ranch.call("appleloosa")
	tale = place.get("story")
	place.set("force_open", true)
	await _day(4)
	place.call("tick", 1, 4)
	part = "PROBE jump"
	_put(-14.0, -30.0)
	await create_timer(3.0).timeout
	part = "coming to it"
	await _over(Vector2(-60.0, -37.0))
	part = "PROBE onto the platform"
	ranch.call("_place_player", Vector3(-66.0, 4.6, -40.4), 0.0)
	await create_timer(1.0).timeout
	part = "first scene (the ride)"
	await _board(place)
	await _until(func() -> bool: return bool(place.get("inside")), 30.0)
	part = "there"
	await _until(func() -> bool: return not Cinematic.is_playing() and not bool(place.get("_riding")), 40.0)
	await create_timer(3.0).timeout
