extends SceneTree
## THE PUMP (world/pump.gd), every part of it with the real keys: the crate, the pebble, the dry crank and plug, the wheel
## behind the house; a pony sent and the first scene, the short one, one from far off; the crank; the plug at every kind of
## guard; the mending; Spike's jobs; the fountain. And every scene skipped, at three moments.
##   -- [--only=crate,dry,first,...] [--frames=<abs dir> --every=0.25]      Ends with PUMP_DONE; "BAD" is a failure.
const Boot := preload("res://scenes/test/ps_boot.gd")
const Pump := preload("res://world/pump.gd")
const PARTS: Array[String] = ["crate", "dry", "valve", "first", "again", "job", "far", "crank", "plug0", "plug1", "plug2", "plug3", "skips", "heist", "nogray", "fountain"]
var ranch: Node
var player: CharacterBody3D
var pump: Node3D
var gray: Object
var story: Object
var day := 6


func _initialize() -> void:
	_run.call_deferred()


func arg(key: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
	return d


func bad(what: String) -> void:
	print("BAD ", what)


func check(ok: bool, what: String) -> void:
	print("ok   " + what if ok else "BAD " + what)


func wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await process_frame
		t += root.get_process_delta_time()


func until(f: Callable, most: float, what: String) -> float:
	var t := 0.0
	while t < most and not bool(f.call()):
		await process_frame
		t += root.get_process_delta_time()
	if t >= most:
		bad("waited too long for " + what)
	return t


func tap(a: StringName) -> void:
	Input.action_press(a)
	await process_frame
	await process_frame
	Input.action_release(a)
	await process_frame


func num(k: String, d := 0) -> int:
	return int(story.call("get_var", k, d))


func set_var(k: String, v: Variant) -> void:
	story.call("set_var", k, v)


func bits() -> int:
	return int((ranch.get("_economy") as Object).get("bits"))


func to_day(d: int) -> void:
	day = d
	(ranch.get("_world") as Object).call("set_elapsed", d * 1200.0 + 300.0)


## Where she stands in the pump's own frame, looking at it.
func stand(local: Vector3) -> void:
	player.global_position = pump.call("_lawn", local.x, local.z, 0.1)
	player.velocity = Vector3.ZERO
	var f: Transform3D = pump.get("_f")
	var d := f.origin - player.global_position
	(player.get_node(^"CameraPivot/CameraRig") as Node).call("reset_look", atan2(-d.x, -d.z))


func away() -> void:
	player.global_position = ranch.call("_ground_point", Vector3(-10, 0, 14)) + Vector3(0, 0.1, 0)


func idle() -> bool:
	return not bool(pump.get("busy")) and not Cinematic.is_playing()


## Everything else's scenes, out of the way.
func clear() -> void:
	var t := 0.0
	while t < 8.0 and Cinematic.is_playing() and not bool(pump.get("busy")):
		Cinematic.shared(self).skip()
		await wait(0.2)
		t += 0.2


## E where she stands, and what it says there.
func press(at: Vector3, want: String) -> bool:
	stand(at)
	await wait(1.6)
	await clear()
	stand(at)
	await wait(0.3)
	var said: String = pump.call("offer", player.global_position)
	check(said == want, "E there: '%s' (want '%s')" % [said, want])
	if said != want:
		return false
	await tap(&"interact")
	return true


func gone() -> float:
	return float(gray.get("shown"))


func send() -> void:
	set_var("gray_sent", num("gray_sent") + 1)
	pump.call("note", ["f8b0d0", "78d4f8"])


func level_right(what: String) -> void:
	var w := float(gray.call("drunk"))
	check(absf(float(pump.get("_level")) - w) < 0.02, "%s: tank %.2f, drunk %.2f" % [what, pump.get("_level"), w])
	check(player.visible and not Cinematic.is_playing(), what + ": she is back")


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	story = ranch.call("get_story")
	player = ranch.get("player")
	for f: String in ["has_scoop", "first_sight", "sight_done", "cab_intro", "cab_broken", "stray_met", "stray_told", "stray_down", "dash_met", "dash_raced", "dash_done", "permit_lake", "tour_done", "imp_seen"]:
		story.call("set_flag", f)
	set_var("stray_got", 7)
	set_var("stray_day", 3)
	to_day(6)
	pump = ranch.call("pump")
	gray = ranch.call("gray_valley")
	await wait(2.5)
	_look_for_room()
	_time_it()
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	var only := arg("only")
	for p in PARTS:
		if only == "" or only.split(",").has(p):
			print("--- ", p)
			await call("_" + p)
			await clear()
	print("PUMP_DONE")
	quit()


## What it costs: standing it up, once; and being asked, every frame.
func _time_it() -> void:
	for what: int in [Pump.CRATE, Pump.DRY, Pump.DRY, Pump.NONE]:
		var t := Time.get_ticks_usec()
		pump.call("_stand", what)
		print("stand %d: %.1f ms" % [what, (Time.get_ticks_usec() - t) / 1000.0])
	pump.call("_stand", Pump.DRY)
	stand(Pump.CRANK_AT)
	var t := Time.get_ticks_usec()
	for i in 1000:
		pump.call("offer", player.global_position)
	print("offer: %.2f us" % ((Time.get_ticks_usec() - t) / 1000.0))
	t = Time.get_ticks_usec()
	for i in 100:
		pump.call("tick", 1, day)
	print("tick: %.1f us" % ((Time.get_ticks_usec() - t) / 100.0))
	pump.call("_stand", Pump.NONE)


## Nothing else may stand where it, its rail and its two places are.
func _look_for_room() -> void:
	var space := player.get_world_3d().direct_space_state
	for l: Vector3 in [Vector3.ZERO, Pump.CRANK_AT, Pump.PLUG_AT, Vector3(-2.6, 0, 3.7), Vector3(1.3, 0, 4.6), Vector3(0, 0, 4.5)]:
		var q := PhysicsShapeQueryParameters3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.7
		q.shape = s
		q.transform.origin = pump.call("_lawn", l.x, l.z, 1.0)
		q.exclude = [player.get_rid()]
		for hit: Dictionary in space.intersect_shape(q, 4):
			var n := hit.collider as Node
			if not pump.is_ancestor_of(n):
				bad("in its way at %s: %s" % [l, n.get_path()])
	var g: Vector3 = (pump.get("_f") as Transform3D).origin
	print("ground pump %.2f  hatch foot %.2f  crank %.2f  plug %.2f" % [g.y, (ranch.call("_ground_point", Pump.HATCH) as Vector3).y, (pump.call("_lawn", 3.2, 0.1) as Vector3).y, (pump.call("_lawn", 0, 2.95) as Vector3).y])
	# Is there a wall to have a hatch in?
	var board: Object = ranch.call("heist_board") if ranch.has_method("heist_board") else null
	if board != null:
		var from := Vector3(Pump.HATCH.x, g.y + Pump.HATCH.y + 0.4, Pump.HATCH.z - 4.0)
		var hit: Vector3 = board.call("house_hit", from, Vector3(0, 0, 1))
		print("wall behind the hatch at z %.2f (hatch %.2f)" % [hit.z, Pump.HATCH.z])
		check(absf(hit.z - Pump.HATCH.z) < 0.5, "the hatch is in the wall")


func _crate() -> void:
	set_var("reveal_route", "")
	set_var("pump_day", day)
	away()
	await until(func() -> bool: return int(pump.get("stage")) == Pump.CRATE, 6.0, "the crate")
	stand(Vector3(2, 0, 12))
	await wait(3.0)
	if await press(Vector3(-2.6, 0, 1.6), "drop a pebble"):
		await wait(5.0)


func _dry() -> void:
	set_var("pump_day", day - 2)
	away()
	await until(func() -> bool: return int(pump.get("stage")) == Pump.DRY, 6.0, "it standing dry")
	stand(Vector3(2, 0, 12))
	await wait(2.0)
	for i in 2:
		if await press(Pump.CRANK_AT, "crank it"):
			await wait(4.6)
	check(num("pump_dry_n") == 2, "two daisies gray")
	if await press(Pump.PLUG_AT, "pull the plug"):
		await wait(2.6)
	if await press(Vector3(-3.4, 0, -1.0), "listen"):
		await wait(2.6)
	check(gone() == 0.0 and bits() >= 0, "the valley keeps its color")


func _valve() -> void:
	await wait(0.6)
	var v := pump.get("_valve") as Node3D
	if v == null:
		return bad("no wheel behind the house")
	var out := (v.get_parent() as Node3D).global_basis.z.normalized()
	player.global_position = ranch.call("_ground_point", v.global_position + out * 2.2) + Vector3(0, 0.1, 0)
	(player.get_node(^"CameraPivot/CameraRig") as Node).call("reset_look", atan2(out.x, out.z))
	await wait(1.6)
	await clear()
	var said: String = pump.call("offer", player.global_position)
	check(said == "turn it", "E at the wheel: '%s'" % said)
	await tap(&"interact")
	await wait(3.2)
	check(absf(v.rotation.y) < 0.01, "it wound itself back")


func _steward() -> void:
	set_var("reveal_route", "steward")
	# (Nothing at the easel meanwhile.)
	set_var("imp_from", 99)


func _first() -> void:
	_steward()
	stand(Vector3(2, 0, 12))
	send()
	await until(func() -> bool: return bool(pump.get("busy")), 6.0, "the first scene")
	var t := await until(idle, 20.0, "its end")
	print("first scene %.1f s" % t)
	check(t > 9.0 and t < 16.0, "ten to fifteen seconds")
	level_right("first")
	await until(func() -> bool: return absf(gone() - float(gray.call("want"))) < 0.01, 24.0, "the gray, all the way")
	check(bool(story.call("has_flag", "pump_primed")), "primed")


func _ready_to_run() -> void:
	_steward()
	if not bool(story.call("has_flag", "pump_primed")):
		send()
		story.call("set_flag", "pump_primed")
		pump.call("_mark")
	away()
	await until(func() -> bool: return int(pump.get("stage")) == Pump.RUNS, 6.0, "it running")
	await wait(1.0)


func _again() -> void:
	await _ready_to_run()
	stand(Vector3(2, 0, 12))
	await wait(1.0)
	await clear()
	send()
	await until(func() -> bool: return bool(pump.get("busy")), 6.0, "the short one")
	var t := await until(idle, 8.0, "its end")
	check(t <= 3.0, "three seconds or less: %.1f" % t)
	await wait(2.0)
	level_right("again")


## The Mayor's jobs gray it a step too, and nopony comes down the rail.
func _job() -> void:
	await _ready_to_run()
	stand(Vector3(2, 0, 12))
	await wait(1.0)
	await clear()
	set_var("gray_sent", num("gray_sent") + 1)
	await until(func() -> bool: return bool(pump.get("busy")), 6.0, "a job's gulp")
	await until(idle, 8.0, "its end")
	await wait(2.0)
	level_right("job")


func _far() -> void:
	await _ready_to_run()
	away()
	await clear()
	send()
	await wait(5.0)
	check(num("pump_sent") == num("gray_sent"), "swallowed, far off")
	level_right("far")


func _crank() -> void:
	await _ready_to_run()
	to_day(day + 1)
	await wait(1.0)
	var had := bits()
	if not await press(Pump.CRANK_AT, "crank it"):
		return
	await until(func() -> bool: return bool(pump.get("_playing")), 4.0, "the song")
	var i := 0
	var song: Array = Pump.SONG
	while i < song.size():
		# A person: a few hundredths off, and two missed.
		var at: float = float(song[i][0]) + [0.03, -0.05, 0.1, 0.0, 0.16][i % 5]
		await until(func() -> bool: return float(pump.get("_t")) >= at, 4.0, "a beat")
		if i % 9 != 7:
			await tap(&"move_left" if int(song[i][1]) == 0 else &"move_right")
		i += 1
	var t := float(pump.get("_t"))
	await until(idle, 8.0, "the end of it")
	print("song %.1f s, well %.2f, paid %d" % [t, pump.call("_well"), bits() - had])
	check(bits() - had >= 250 and bits() - had <= 400, "paid")
	check(num("pump_crank_day", -1) == day and num("pump_extra") == 1, "written down")
	level_right("crank")
	had = bits()
	if await press(Pump.CRANK_AT, "crank it"):
		await wait(2.5)
	check(bits() == had and idle(), "once a day")


## Tugs until it is out; waits for his breath when there is a guard.
func _pull(jams: int) -> void:
	await _ready_to_run()
	set_var("pump_jams", jams)
	set_var("pump_jam_day", -1)
	to_day(day + 1)
	away()
	await wait(1.5)
	stand(Vector3(2, 0, 9))
	await wait(2.0)
	var dress := pump.get("_dress") as Node
	check((dress.get_node_or_null(^"PumpLid") != null) == (jams >= 2), "a lid: %s" % (jams >= 2))
	check(bool(pump.call("guarded")) == (jams >= 3), "a guard: %s" % (jams >= 3))
	var had := bits()
	var was := float(gray.call("drunk"))
	if not await press(Pump.PLUG_AT, "pull the plug"):
		return
	await until(func() -> bool: return bool(pump.get("_playing")), 4.0, "the plug")
	await wait(0.6)
	var t := 0.0
	var woke := false
	while bool(pump.get("_playing")) and t < 40.0:
		var tugs := int(pump.get("_tugs"))
		if bool(pump.call("guarded")) and not woke and tugs == 1:
			# Once at the wrong time.
			await until(func() -> bool: return not Pump.breathes_in(float(pump.get("_snored"))), 4.0, "him breathing out")
			await tap(&"interact")
			check(int(pump.get("_tugs")) == 1, "not while he breathes out")
			woke = true
		await until(func() -> bool: return not bool(pump.call("guarded")) or float(pump.get("_hush")) <= 0.0 and Pump.breathes_in(float(pump.get("_snored"))), 6.0, "a snore")
		await wait(0.2)
		await tap(&"interact")
		await wait(0.55)
		t += 0.8
	await until(idle, 9.0, "the end of it")
	check(num("pump_jam_day", -1) == day and num("pump_jams") == jams + 1, "written down")
	check(bits() == had, "no bits in it")
	check(float(gray.call("drunk")) < was * 0.5, "color back: %.2f to %.2f" % [was, gray.call("drunk")])
	level_right("plug")
	await until(func() -> bool: return absf(gone() - float(gray.call("want"))) < 0.02, 24.0, "the color on the grass")
	stand(Vector3(2, 0, 9))
	await wait(1.5)
	if await press(Pump.CRANK_AT, "crank it"):
		await wait(2.0)
	check(bits() == had, "nor at the crank today")
	# And in the morning it is mended.
	to_day(day + 1)
	away()
	await wait(6.0)
	level_right("mended")
	check(float(gray.call("drunk")) > was * 0.8, "it is thirsty again")


func _plug0() -> void:
	await _pull(0)


func _plug1() -> void:
	await _pull(1)


func _plug2() -> void:
	await _pull(2)


func _plug3() -> void:
	await _pull(3)


## Held Esc at any moment leaves it right.
func _skips() -> void:
	for at: float in [0.3, 4.0, 9.0]:
		_steward()
		story.call("clear_flag", "pump_primed") if story.has_method("clear_flag") else (story.get("flags") as Dictionary).erase("pump_primed")
		stand(Vector3(2, 0, 12))
		send()
		await until(func() -> bool: return bool(pump.get("busy")), 8.0, "the first scene again")
		await wait(at)
		Cinematic.shared(self).skip()
		await until(idle, 4.0, "the skip")
		await wait(5.5)
		level_right("skipped at %.1f" % at)
		check(int(pump.get("stage")) == Pump.RUNS and num("pump_sent") == num("gray_sent"), "and it has had her")
	for at: float in [0.2, 1.3]:
		await wait(1.0)
		send()
		await until(func() -> bool: return bool(pump.get("busy")), 8.0, "a short one")
		await wait(at)
		Cinematic.shared(self).skip()
		await until(idle, 4.0, "the skip")
		await wait(3.0)
		level_right("short, skipped at %.1f" % at)
	# Out of the crank and the plug: nothing counted.
	set_var("pump_jams", 1)
	set_var("pump_jam_day", -1)
	to_day(day + 1)
	await wait(1.0)
	var had := [bits(), num("pump_extra"), num("pump_jams")]
	for p: Array in [[Pump.CRANK_AT, "crank it"], [Pump.PLUG_AT, "pull the plug"]]:
		if await press(p[0], p[1]):
			await wait(2.0)
			Cinematic.shared(self).skip()
			await until(idle, 4.0, "the skip")
			await wait(0.5)
			level_right("left the " + p[1])
	check([bits(), num("pump_extra"), num("pump_jams")] == had, "nothing counted")


## Sent some, then walked out: each of Spike's jobs gives some of it back.
func _heist() -> void:
	await _ready_to_run()
	set_var("gray_sent", maxi(6, num("gray_sent")))
	set_var("pump_sent", num("gray_sent"))
	set_var("pump_jam_day", -1)
	set_var("reveal_route", "heist")
	set_var("pump_level", gray.call("drunk"))
	to_day(day + 1)
	stand(Vector3(2, 0, 12))
	await wait(3.0)
	await clear()
	var was := float(gray.call("drunk"))
	story.call("set_flag", "heist_key")
	await until(func() -> bool: return bool(pump.get("busy")), 6.0, "it running backward")
	await until(idle, 8.0, "its end")
	await wait(2.5)
	check(float(gray.call("drunk")) < was, "less in it")
	level_right("heist")
	if await press(Pump.CRANK_AT, "crank it"):
		await wait(2.0)
	check(not bool(pump.call("can_crank")), "no song for you now")


## Never sat down to tea, nothing gray: it is dry, and coughs up a jarful all the same.
func _nogray() -> void:
	set_var("reveal_route", "heist")
	set_var("gray_sent", 0)
	set_var("pump_sent", 0)
	(story.get("flags") as Dictionary).erase("pump_primed")
	(story.get("flags") as Dictionary).erase("heist_hole")
	set_var("pump_jobs", gray.call("jobs_done", story))
	away()
	await until(func() -> bool: return int(pump.get("stage")) == Pump.DRY, 8.0, "it standing dry")
	stand(Vector3(2, 0, 12))
	await wait(1.5)
	await clear()
	story.call("set_flag", "heist_hole")
	await until(func() -> bool: return bool(pump.get("busy")), 6.0, "a jarful")
	await until(idle, 8.0, "its end")
	await wait(1.0)
	level_right("nogray")


func _fountain() -> void:
	set_var("heist_end_day", day)
	story.call("set_flag", "heist_end")
	pump.call("free_it")
	check(int(pump.get("stage")) == Pump.FOUNTAIN, "it gives")
	stand(Vector3(2, 0, 10))
	await wait(4.0)
	await clear()
	for i in 2:
		if await press(Vector3(0, 0, 4.0), "make a wish"):
			await wait(3.6)
	check(int(pump.get("stage")) == Pump.FOUNTAIN and gone() < 0.01 or float(gray.call("want")) == 0.0, "and nothing is gray")
