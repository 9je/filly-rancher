extends SceneTree
## PASSING BY, each of the six, with somebody running into it (world/passing.gd).
##   look.sh <tag> passing_film PASSING_DONE 10 [--kinds=bunnies,dash] [--again]     PASSING <kind> ...
const Boot := preload("res://scenes/test/ps_boot.gd")
const Shot := preload("res://scenes/test/shot_image.gd")
const RI := preload("res://test_input/real_input.gd")
const Ground := preload("res://world/open_ground.gd")
var out := ""
var every := 10
var kinds: Array = ["gems", "bunnies", "muffin", "apples", "dash", "pops"]
var shots := 0
var f := 0
var _on := false
var worst := 0.0
var _last := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
		elif a.begins_with("--every="):
			every = int(a.substr(8))
		elif a.begins_with("--kinds="):
			kinds = a.substr(8).split(",")
	_run.call_deferred()


func _tick() -> void:
	f += 1
	if out == "" or not _on or f % every != 0:
		return
	var img := Shot.of(root)
	img.resize(960, 540)
	img.save_jpg(out.path_join("f_%04d.jpg" % shots), 0.9)
	shots += 1


func _strip(enc: Object, p: Object) -> Array:
	# The longest clear run in the valley's middle with nopony by it: the place each is tried at.
	var best: Array = []
	var far := 0.0
	for a: Vector2 in Ground.FIELDS:
		for i in 16:
			var d := Vector2.from_angle(i * TAU / 16.0)
			var n := 48.0
			while n > 20.0:
				var b := a + d * n
				if Ground.clear(Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), 1.8) and Ground.room(b.x, b.y) > 1.6 and Ground.room(b.x, b.y) != INF \
						and bool(p.call("_free", [Vector3(a.x, 0, a.y), Vector3((a.x + b.x) / 2.0, 0, (a.y + b.y) / 2.0), Vector3(b.x, 0, b.y)])):
					break
				n -= 4.0
			if n > far:
				far = n
				best = [a, a + d * n]
	return best


func _run() -> void:
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	var player: CharacterBody3D = ranch.get("player")
	var enc: Object = ranch.get("hunt").get("encounters")
	var rig: Object = enc.get("rig")
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 + (1000.0 if OS.get_cmdline_user_args().has("--night") else 300.0))
	var night := OS.get_cmdline_user_args().has("--night")
	(ranch.get("_world") as Object).call("pin", 3 if night else 1, 0)
	for i in 60:
		await process_frame
	var p: Node3D = ranch.call("passing")
	p.call("tick", 3 if night else 1, 1)
	if night:
		for i in 900:
			await process_frame
	RenderingServer.frame_post_draw.connect(_tick)
	var strip := _strip(enc, p)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--strip="):
			var v := a.substr(8).split_floats(",")
			strip = [Vector2(v[0], v[1]), Vector2(v[2], v[3])]
	print("PASSING strip ", strip)
	for kind: String in kinds:
		var a := Vector3(strip[0].x, 0, strip[0].y)
		var b := Vector3(strip[1].x, 0, strip[1].y)
		player.global_position = p.call("g", a, 0.3)
		player.velocity = Vector3.ZERO
		var d := (b - a).normalized()
		rig.call("reset_look", atan2(-d.x, -d.z))
		for i in 20:
			await physics_frame
		_on = true
		_run_on(true)
		var t := 0
		while player.velocity.length() < 4.0 and t < 90:
			await physics_frame
			t += 1
		var id := StringName(kind)
		# (The bunnies want 24 m across: wherever there is that.)
		if kind == "bunnies" and not bool(p.call("may", id)):
			for q: Vector2 in Ground.FIELDS:
				for i in 8:
					d = Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 8.0)
					if bool(p.call("may", id)):
						break
					a = Vector3(q.x, 0, q.y)
					player.global_position = p.call("g", a, 0.3)
					player.velocity = d * 7.0
				if bool(p.call("may", id)):
					rig.call("reset_look", atan2(-d.x, -d.z))
					break
		t = 0
		p.set("s", {})
		p.set("quiet", -999.0)
		# (Her body is put together over a few frames.)
		while kind != "gems" and not bool(p.call("may", id)) and t < 400:
			player.global_position = p.call("g", a, 0.3)
			await physics_frame
			t += 1
		# Read and put together ahead, as may() has it in the game: begun cold she cost 110 ms of a frame.
		var who: Variant = (p.get("WHO") as Dictionary).get(StringName(id))
		while who != null and not StageActor.may_stand(who):
			await process_frame
		var ok: bool = p.call("begin", id)
		print("PASSING %s began %s after %d%s" % [kind, ok, t, "" if ok else " BAD"])
		t = 0
		worst = 0.0
		_last = Time.get_ticks_usec()
		var bits := int((ranch.get("_economy") as Object).get("gems")) if &"gems" in (ranch.get("_economy") as Object) else 0
		while StringName(p.get("now")) != &"" and t < 2400:
			var to := _want(p, player)
			if to == Vector3.INF:
				_run_on(false)
			else:
				var q := (to - player.global_position) * Vector3(1, 0, 1)
				rig.call("reset_look", lerp_angle(float(rig.get("yaw")) if &"yaw" in rig else atan2(-q.x, -q.z), atan2(-q.x, -q.z), 0.2))
				_run_on(true)
			await physics_frame
			t += 1
			var now := Time.get_ticks_usec()
			worst = maxf(worst, (now - _last) / 1000.0)
			_last = now
		_run_on(false)
		print("PASSING %s over after %.1f s, worst frame %.0f ms%s" % [kind, t / 60.0, worst, "" if t < 2400 else " BAD"])
		if StringName(p.get("now")) != &"":
			p.call("end")
		p.set("_done", [] as Array[StringName])
		for i in 20:
			await physics_frame
	_on = false
	print("PASSING_DONE")
	quit()


var _down := false
func _run_on(on: bool) -> void:
	if on != _down:
		_down = on
		if on:
			RI.press(&"move_forward")
		else:
			RI.release(&"move_forward")


## Where somebody would run to now.
func _want(p: Node3D, player: Node3D) -> Vector3:
	var s: Dictionary = p.get("s")
	var you := player.global_position
	match StringName(p.get("now")):
		&"gems":
			return (s.gems[0] as Node3D).global_position if not (s.gems as Array).is_empty() else Vector3.INF
		&"bunnies":
			return Vector3.INF if float(p.get("_t")) > 0.5 else (Vector3(s.a) + Vector3(s.b)) / 2.0
		&"muffin":
			return s.at if not s.has("got") and float(p.get("_t")) > 1.0 else Vector3.INF
		&"apples":
			var best := Vector3.INF
			for a: Dictionary in s.get("apples", []):
				var q: Vector3 = Vector3(a.p) + Vector3(s.way) * 1.2
				if best == Vector3.INF or q.distance_to(you) < best.distance_to(you):
					best = q
			return best
		&"dash":
			return s.to if s.has("asked") and not s.has("done") and float(p.get("_t")) > float(s.asked) + 0.8 else Vector3.INF
		&"hen":
			var hen := (s.hen as Node3D).global_position
			var gap := (hen - you) * Vector3(1, 0, 1)
			# (Twice after her, then the Stare.)
			return hen if int(s.bolts) < 2 or gap.length() > 13.0 or gap.length() < 5.0 and int(s.bolts) < 3 and not s.has("won") else Vector3.INF
		&"sprite":
			return you + (p.call("_look") as Vector3) * 5.0 if float(p.get("_t")) < 3.0 else Vector3.INF
		&"star":
			return s.at if s.has("down") and not s.has("over") else you + (Vector3(s.at) - you).normalized() * 5.0 if not s.has("down") else Vector3.INF
		&"pops":
			if s.has("book"):
				return (s.book as Node3D).global_position if is_instance_valid(s.book) else Vector3.INF
			return you + (Vector3(s.at) - you).normalized() * 5.0 if int(s.i) < 1 else Vector3.INF
	return Vector3.INF
