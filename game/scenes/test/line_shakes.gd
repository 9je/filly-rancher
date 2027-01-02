extends "res://scenes/test/line_gate.gd"
## THOSE BEHIND YOU, SHAKING AS THEY WALK (the soak, 2027-01-02: eight of them, all by the pens). You are walked on the real keys to and fro
## where the bots saw it, stopping and starting as people do; her heading is counted all the way as systems/watch/rule_body.gd counts it.
##   tools/slot.sh godot --headless --audio-driver Dummy --fixed-fps 60 --path game -s res://scenes/test/line_shakes.gd [-- --many=3 --laps=6 --home]
##   LINESHAKE {who, times, wide, ticks: yaw, aim, her step (0: none wished), held, blocked}     LINESHAKE_SUM {shakes, turns_back, walked_s}
const SPOTS: Array[Vector3] = [Vector3(-95.2, 3, 18.4), Vector3(-91.3, 3, 10.6), Vector3(-86.7, 3, 14), Vector3(-92, 3, 8.8), Vector3(-78.2, 3, 21.5),
	Vector3(-88, 3, 11), Vector3(-99, 3, 12), Vector3(-84.8, 3, 21.5)]
var _r: Object = Rule.new()
var _w := {}
var _t := 0
var _shook := 0
var _said := {}
var _was := {}
var _tell := {}
var _back := 0


func _count(line: FollowerLine) -> void:
	_t += 1
	_r.set("_t", _t / 60.0)
	for b: Pony in line.bodies():
		var y := b.visuals.rotation.y
		var l: Array = _tell.get_or_add(b, [])
		l.append([snappedf(y, 0.01), snappedf(b.get("_visual_yaw"), 0.01), snappedf((b.get("_steer") as Vector3).length(), 0.1), int(b.get("_turn_held")),
			snappedf(b.get("_blocked"), 0.01), snappedf(b.get("_turn_latch"), 1),
			int(b.get("_in_place")), snappedf(b.get("_follow_lead"), 0.1), (b.get("_follow_goal") as Vector3).snappedf(0.01), b.global_position.snappedf(0.01), snappedf(b.get("_wall_for"), 0.01)])
		if l.size() > 24:
			l.pop_front()
			var d1 := angle_difference(l[-2][0], l[-1][0])
			var d0 := angle_difference(l[-3][0], l[-2][0])
			if d0 * d1 < 0.0 and minf(absf(d0), absf(d1)) > 0.015:
				_back += 1
		var n: int = _r.call("_to_and_fro", _w, "yaw%s" % b.name, y, 0.006, true)
		if n >= Rule.SHAKES and _t - int(_said.get(b, -999)) > 180:
			_said[b] = _t
			_shook += 1
			print("LINESHAKE ", JSON.stringify({"who": b.get_data().id, "times": n, "at": str(b.global_position.snappedf(0.1)), "ticks": l}))


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	player = ranch.get("player")
	rig = ranch.get("_rig")
	var many := 3
	var laps := 5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--many="):
			many = a.substr(7).to_int()
		if a.begins_with("--laps="):
			laps = a.substr(7).to_int()
	var line: FollowerLine = ranch.get("follower_line")
	# (--home: they go and wait for you by the pens as they do in the game. Without it they stay behind you, and none shook.)
	if not OS.get_cmdline_user_args().has("--home"):
		line.home_at = Vector3.INF
	var beam: Object = player.call("get_magic_beam")
	beam.set("_follow_cap", many)
	var bag: Object = beam.call("get_storage")
	for id: StringName in [&"caramel", &"cheerilee", &"pinkiepie", &"lyra", &"milkyway"].slice(0, many):
		bag.call("set_capacity", many)
		bag.call("store", PonyInstance.create(id))
	line.sync()
	ranch.call("_place_player", SPOTS[0] + Vector3.UP * 0.3, 0.0)
	await _ticks(20)
	for b: Node3D in line.bodies():
		b.global_position = line.call("_grounded", line.call("_spot", line.bodies().find(b))) + Vector3.UP * 0.15
	await _ticks(60)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for lap in laps:
		if OS.get_cmdline_user_args().has("--home"):
			# They are behind you, and off home they go as you walk out of the yard.
			await _walk(Vector3(-72, 3, 8))
			for i in 60 * 14:
				await physics_frame
				_count(line)
		for s in SPOTS:
			var run := rng.randf() < 0.5
			var halt := rng.randi_range(40, 160)
			if run:
				Real.press(&"sprint")
			Real.press(&"move_forward")
			for i in 420:
				var d := (s - player.global_position) * Vector3(1, 0, 1)
				if d.length() < 1.0:
					break
				rig.call("reset_look", atan2(-d.x, -d.z))
				if i == halt and rng.randf() < 0.6:
					Real.release(&"move_forward")
				if i == halt + 30:
					Real.press(&"move_forward")
				await physics_frame
				_count(line)
			Real.release(&"move_forward")
			Real.release(&"sprint")
			for i in rng.randi_range(10, 150):
				await physics_frame
				_count(line)
	print("LINESHAKE_SUM ", JSON.stringify({"shakes": _shook, "turns_back": _back, "walked_s": _t / 60}))
	quit(0)
