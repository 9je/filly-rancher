extends SceneTree
## SAVED AND LOADED AT EVERY STAGE OF docs/ENDING.md: what the game wants of you must be the same afterwards, with your
## legs under you and no film running. (The two ends themselves: ending_probe.gd --stages=reload,again.)
##   -- [--stages=a,b]   headless; RLS_DONE bad=N
const TrueSave := preload("res://scenes/test/true_save.gd")
const JOBS: Array[String] = ["key", "hole", "lantern", "cake", "cello", "cloud"]
const SENT: Array[String] = ["lyra", "bonbon", "trixie"]
const KEPT: Array[String] = ["fluttershy", "applejack", "rarity"]
var ranch: Node
var player: Node3D
var bad := 0


func _initialize() -> void:
	_run.call_deferred()


## name: day, second of it, route, flags, vars, sent, kept
func _all() -> Dictionary:
	var walked := {"reveal_route": "heist", "heist_day": 9}
	var sat := {"reveal_route": "steward", "imp_from": 9, "gray_sent": 5, "depot_trust_day": 9}
	var out := {}
	out["before"] = [9, 300.0, [], {}]
	out["walked_out"] = [9, 1000.0, ["first_sight"], walked]
	out["board"] = [10, 40.0, ["first_sight"], walked]
	for n in range(1, 7):
		var f: Array = ["first_sight", "heist_seen", "heist_jar"]
		for j in n:
			f.append("heist_" + JOBS[j])
		out["jobs_%d" % n] = [10 + n, [700.0, 860.0, 300.0][n % 3], f, walked]
	var six: Array = (out["jobs_6"] as Array)[2]
	var night := walked.merged({"heist_night_day": 17, "heist_out": ["minuette", "berrypunch", "bonbon"], "heist_tries": 1})
	out["big_night_due"] = [17, 860.0, six, walked]
	out["tea_due"] = [18, 40.0, six + ["heist_night"], night]
	out["last_night_due"] = [18, 860.0, six + ["heist_night", "heist_tea"], night.merged({"heist_tea_day": 18})]
	out["sat_down"] = [9, 1000.0, ["first_sight"], {"reveal_route": "steward"}]
	out["easel"] = [10, 300.0, ["first_sight"], sat]
	out["two_done"] = [12, 300.0, ["first_sight", "imp_seen", "imp_ball", "imp_press"], sat.merged({"imp_day": 11})]
	out["road_done"] = [13, 300.0, ["first_sight", "imp_seen", "imp_ball", "imp_press", "road_done"], sat.merged({"imp_day": 11, "road_day": 12, "road_n": 0})]
	out["tumble"] = [13, 40.0, ["first_sight", "imp_seen", "tumble_joined"], sat.merged({"gray_sent": 7})]
	out["spike"] = [14, 200.0, ["first_sight", "imp_seen", "tumble_joined", "tumble_gone"], sat.merged({"gray_sent": 10}), SENT, []]
	out["door"] = [15, 200.0, ["first_sight", "imp_seen", "tumble_joined", "tumble_gone"], sat.merged({"gray_sent": 24, "last_spike": 14}), SENT, []]
	return out


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var all := _all()
	var want := TrueSave.arg("stages")
	for id: String in (Array(want.split(",")) if want != "" else all.keys()):
		await _one(id, all[id])
	print("RLS_DONE bad=%d" % bad)
	quit()


func _one(id: String, s: Array) -> void:
	if ranch != null:
		ranch.queue_free()
		ranch = null
		await _frames(5)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	current_scene = ranch
	await _ready_()
	TrueSave.make(ranch, {"day": s[0], "at": s[1], "sent": s[4] if s.size() > 4 else SENT, "kept": s[5] if s.size() > 5 else KEPT, "flags": s[2], "vars": s[3]})
	await _settle()
	var was := _now()
	print("RLS %-15s %s" % [id, was])
	if not bool(ranch.call("save_game")):
		bad += 1
		print("RLS BAD %s: not saved" % id)
		return
	reload_current_scene()
	await _frames(10)
	ranch = null
	while ranch == null or not bool(ranch.get("boot_done")):
		await process_frame
		ranch = current_scene
	await _ready_()
	await _settle()
	var now := _now()
	for k: String in was:
		if str(was[k]) != str(now[k]):
			bad += 1
			print("RLS BAD %s: %s was %s, is %s" % [id, k, was[k], now[k]])


func _ready_() -> void:
	while not bool(ranch.get("boot_done")):
		await process_frame
	player = ranch.get("player")
	Cinematic.shared(self).skip()


## Twelve seconds without a film.
func _settle() -> void:
	var quiet := 0
	var t := 0
	while quiet < 720 and t < 7200:
		await process_frame
		t += 1
		quiet += 1
		if Cinematic.is_playing():
			quiet = 0
			Cinematic.shared(self).skip()


func _now() -> Dictionary:
	var h: Node3D = ranch.call("heist_board")
	var o: Dictionary = ranch.call("current_objective")
	var story: Object = ranch.call("get_story")
	var out := {"card": o.get("words", ""), "goal": ranch.call("guide_goal"), "yours": player.visible and not paused and not Cinematic.is_playing(),
		"board": h.get("up"), "day": ranch.get("_world").call("cycle_index"), "phase": ranch.get("_world").call("phase"),
		"route": story.call("get_var", "reveal_route", ""), "sent": ranch.call("_delivered_named_ids"), "kept": ranch.call("_owned_named_ids"),
		"last": (ranch.call("last_one") as Node3D).get("state") if ranch.has_method("last_one") else -1,
		"easel": (ranch.call("improvements") as Node3D).get("_easel") != null, "tumble": (ranch.call("tumble_tag") as Node3D).get("state")}
	for j in JOBS:
		out[j] = h.get(j + "_job") != null and bool((h.get(j + "_job") as Node3D).call("due", out.phase))
	for n in ["night", "last"]:
		out[n + "_due"] = h.get(n) != null and bool((h.get(n) as Node).call("ready_for_it", 3))
	out["tea"] = (h.get("tea") as Node3D).get("state") if h.get("tea") != null else -1
	return out


func _frames(n: int) -> void:
	for i in n:
		await process_frame
