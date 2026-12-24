extends SceneTree
## OCTAVIA AT HER CELLO WHERE SHE REALLY PLAYS, from a camera of its own: the recital's stage (her, the
## score on its stand, you on your chair) and her catching game (char_games/octavia.gd).
##   -- --out=<abs dir> [--only=recital|chair|game|hi]     OCTSHOT_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const CelloPlay := preload("res://world/cello_play.gd")
var out := ""
var only := ""
var ranch: Node3D
var player: CharacterBody3D
var cam: Camera3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = a.substr(7)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


## `at` and `look` in the frame of `on` (she faces -Z in it).
func _shot(name: String, on: Transform3D, at: Vector3, look: Vector3, fov := 38.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(on * at, on * look)
	cam.current = true
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name + ".jpg"), 0.92)
	print("SHOT ", name)


## Front, side and on the strings.
func _round(tag: String, on: Transform3D, wait: Callable) -> void:
	await _shot(tag + "_front", on, Vector3(0.5, 1.5, -4.4), Vector3(0, 1.15, -0.2))
	await _shot(tag + "_right", on, Vector3(4.0, 1.4, -0.9), Vector3(0, 1.15, -0.2))
	await _shot(tag + "_left", on, Vector3(-4.0, 1.4, -0.6), Vector3(0, 1.15, -0.2))
	for i in 4:
		await wait.call(0.55)
		await _shot("%s_strings%d" % [tag, i], on, Vector3(0.5, 1.15, -2.2), Vector3(0.05, 0.9, -0.55), 34.0)
	await _shot(tag + "_strings_side", on, Vector3(1.5, 1.0, -0.95), Vector3(0, 0.85, -0.6), 34.0)
	await _shot(tag + "_neck", on, Vector3(-1.4, 1.7, -1.5), Vector3(0, 1.45, -0.35), 36.0)


func _wait(secs: float) -> void:
	var end := Time.get_ticks_msec() + int(secs * 1000)
	while Time.get_ticks_msec() < end:
		await process_frame


func _run() -> void:
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	player = ranch.get("player")
	cam = Camera3D.new()
	root.add_child(cam)
	for l: Node in root.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	var story: Object = ranch.get("_game_state").get("story")
	for f in ["has_scoop", "met_fennel", "cine_octavia", "cine_fluttershy", "stray_met", "stray_told", "stray_down", "rec_met"]:
		story.call("set_flag", f)
	story.call("set_var", "rec_pages", 15)
	story.call("set_var", "rec_hens", 7)
	ranch.get("_world").call("set_elapsed", 1200.0 * 3 + 330.0)
	ranch.get("_world").call("pin", 1, 0)
	if only == "hi":
		await _hi()
		print("OCTSHOT_DONE")
		quit()
		return
	var it: Node3D = ranch.call("recital")
	var g := it.call("stage_at") as Vector3
	player.global_position = it.call("_s", Vector3(3.5, 0.3, 9.0))
	# (Her own "Please be seated" first.)
	for i in 3000:
		await process_frame
		if int(it.get("state")) == 3 and not Cinematic.is_playing():
			break
	await _wait(1.0)
	for l: Node in root.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	if only in ["", "recital"]:
		var c: Node3D = it.get("cellist")
		# (She is held playing: the stage's own clock would stop her.)
		it.set_process(false)
		await _shot("rec_beside", c.global_transform, Vector3(0.4, 1.4, -4.0), Vector3(-0.3, 1.0, 0))
		c.call("play", true)
		await _wait(1.2)
		await _round("rec", c.global_transform, _wait)
		var st := it.get("_root").get_node("Stand") as Node3D
		# (The stand's front is +z.)
		await _shot("stand_front", st.global_transform, Vector3(0.1, 1.5, 1.3), Vector3(0, 1.17, 0), 34.0)
		await _shot("stand_side", st.global_transform, Vector3(1.1, 1.25, 0.25), Vector3(0, 1.17, 0), 34.0)
		await _shot("stand_back", st.global_transform, Vector3(-0.6, 1.5, -1.2), Vector3(0, 1.17, 0), 34.0)
		await _shot("stand_low", st.global_transform, Vector3(-0.7, 0.8, 0.9), Vector3(0, 1.17, 0), 34.0)
		it.set_process(true)
	if only in ["", "chair"]:
		var at := it.call("_s", it.get("YOURS")) as Vector3
		var way := ((g - at) * Vector3(1, 0, 1)).normalized()
		at.y = float(ranch.get("rnl_world").call("height_at", at.x, at.z))
		var on := Transform3D(Basis.looking_at(way, Vector3.UP), at)
		# (A stand-in for you, on your chair: your own body fades when the game's camera is on it.)
		var you := StageActor.spawn(it, &"pokeypierce", at)
		you.global_basis = on.basis
		var sat := (load("res://world/chair_sit.gd") as GDScript).call("sit", you, it.get("SEAT_UP")) as Node
		await _wait(0.5)
		await _shot("chair_front", on, Vector3(0.7, 1.3, -3.4), Vector3(0, 0.95, 0))
		await _shot("chair_side", on, Vector3(3.2, 1.1, -0.3), Vector3(0, 0.95, 0))
		await _shot("chair_side2", on, Vector3(-2.4, 1.0, -1.9), Vector3(0, 0.8, 0))
		await _shot("chair_back", on, Vector3(1.6, 1.6, 3.0), Vector3(0, 0.95, 0))
		sat.call("rise")
		you.queue_free()
	if only in ["", "game"]:
		await _game(it)
	print("OCTSHOT_DONE")
	quit()


func _game(it: Node3D) -> void:
	var sp: Node = ranch.get("spawner")
	it.set_process(false)
	var c: Node3D = it.get("cellist")
	if c != null:
		c.visible = false
	var rw: Node = ranch.get("rnl_world")
	# The openest lawn round here.
	var probe := (load("res://char_games/char_game.gd") as GDScript).new() as Node3D
	ranch.add_child(probe)
	probe.set("world", rw)
	var at := Vector3(-84, 0, -14)
	var most := -1
	for gx in range(-14, 15):
		for gz in range(-14, 15):
			var q := Vector3(-60 + gx * 7.0, 0, gz * 7.0)
			q.y = float(rw.call("height_at", q.x, q.z))
			var open := 0
			for k in 24:
				var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 8.0) * (2.0 + 2.5 * int(k / 8.0))
				var e := q + way
				e.y = float(rw.call("height_at", e.x, e.z))
				open += 1 if absf(e.y - q.y) < 0.5 and bool(probe.call("is_open", e, 1.2)) else 0
			if open > most:
				most = open
				at = q
	probe.queue_free()
	at.y += 0.2
	print("LAWN ", at, " ", most)
	player.global_position = at + Vector3(0, 0.2, 6)
	var pony: Node3D = sp.call("spawn_guest", load("res://data/ponies/octavia.tres"), {}, at, 4.0)
	if pony == null:
		print("OCTSHOT_FAIL no pony")
		return
	# Hers only: the valley's own hunt is not to start a second one.
	(ranch.get("hunt") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var game := (load("res://char_games/octavia.gd") as GDScript).new() as Node3D
	game.set("pony", pony)
	game.set("player", player)
	game.set("world", ranch.get("rnl_world"))
	game.set("say_fn", func(_s: String) -> void: pass)
	ranch.add_child(game)
	game.call("begin")
	var tick := [Time.get_ticks_usec()]
	process_frame.connect(func() -> void:
		var now := Time.get_ticks_usec()
		var d := minf((now - int(tick[0])) / 1e6, 0.05)
		tick[0] = now
		if is_instance_valid(game):
			# (The recital keeps the one in the valley out of sight while hers is up.)
			pony.visible = true
			pony.process_mode = Node.PROCESS_MODE_INHERIT
			var b: Dictionary = game.call("bot", true)
			var to: Vector3 = b.get("to", Vector3.INF)
			if to != Vector3.INF:
				player.global_position += ((to - player.global_position) * Vector3(1, 0, 1)).limit_length(5.0 * d)
			game.call("_process_game", d, player.global_position.distance_to(pony.global_position)))
	await _wait(9.5)
	for l: Node in root.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	var st := game.get("stand") as Node3D
	await _shot("game_wide", st.global_transform, Vector3(2.5, 3.2, -8.5), Vector3(0, 1.3, 0), 48.0)
	await _round("game", st.global_transform, _wait)
	print("GAME phase=%s k=%s stroke=%s" % [game.get("phase"), game.get("playing_it").get("k"), game.get("playing_it").get("stroke")])


## Her first scene (encounters/scenes/octavia_hi.gd), through its own cameras.
func _hi() -> void:
	cam.current = false
	var at := Vector3(-109, 0, -21)
	at.y = float(ranch.get("rnl_world").call("height_at", at.x, at.z))
	player.global_position = at + Vector3(0, 0.3, 3.4)
	await _wait(1.0)
	var over := [false]
	var go := func() -> void:
		await (load("res://encounters/scenes/octavia_hi.gd") as GDScript).call("run", ranch, player, at, Vector3(0, 0, 1))
		over[0] = true
	go.call()
	for i in 40:
		await _wait(0.6)
		if over[0]:
			break
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("hi_%02d.jpg" % i), 0.92)
	print("HI over=", over[0])
