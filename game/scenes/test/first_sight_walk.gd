extends SceneTree
## THE FIRST SIGHT, WALKED (world/first_sight.gd): in by the door, through every room and out again on her
## own hooves with the real keys, and how long each stretch takes. Needs no picture.
##   -- [--end=out|sit] [--who=lyra] [--outside] (FOLLOWED from the valley: the night, her at the door, up the path and in)   FSW_DONE
const LEGS := [
	["hall and coats", [Vector2(2.5, 10), Vector2(2.5, 25.2)]],
	["presses", [Vector2(5.5, 25.4), Vector2(9.4, 25.6), Vector2(9.4, 33.5), Vector2(9.0, 50), Vector2(9.0, 65), Vector2(9.0, 79.2)]],
	["stairs", [Vector2(6.6, 80.4), Vector2(5.5, 83), Vector2(5.4, 85.35), Vector2(13.0, 85.35), Vector2(13.0, 87.8), Vector2(5.2, 87.8), Vector2(5.3, 80), Vector2(5.0, 75.6)]],
]
var ranch: Node
var fs: Node3D
var player: CharacterBody3D
var _all := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var end := "out"
	var who := "lyra"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--end="):
			end = a.substr(6)
		elif a.begins_with("--who="):
			who = a.substr(6)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	fs = ranch.call("first_sight")
	var story: Object = ranch.get("_game_state").get("story")
	story.call("set_var", "fs_her", who if not "--outside" in OS.get_cmdline_user_args() else "")
	for i in 60:
		await process_frame
	Cinematic.shared(self).skip()
	if "--outside" in OS.get_cmdline_user_args():
		await _follow_her()
	else:
		fs.call("enter_works")
	await _settle()
	var bits0: int = _bits()
	for leg: Array in LEGS:
		if not await _walk(leg[0], leg[1]):
			print("FSW_DONE stuck")
			quit(1)
			return
		if leg[0] == "presses":
			print("FSW at the jars: step=%d offer='%s'" % [fs.get("step"), fs.call("offer", player.global_position)])
			await _e()
	await _settle()
	print("FSW after tea: step=%d" % fs.get("step"))
	if end == "sit":
		await _walk("to the chair", [Vector2(2.6, 72.4), Vector2(0.4, 70.2)])
		print("FSW offer='%s'" % fs.call("offer", player.global_position))
		await _e()
	else:
		await _walk("out", [Vector2(5.3, 75.4), Vector2(5.3, 79.0)])
	var t := 0.0
	while t < 40.0 and (int(fs.get("step")) != 6 or bool(fs.get("_busy"))):
		await process_frame
		t += root.get_process_delta_time()
	for i in 30:
		await process_frame
	var works: Node3D = fs.get("works")
	print("FSW route='%s' flag=%s step=%d inside=%s bits=%+d jar='%s' at=%s floor=%s seen=%s door offer='%s' total %.0f s" % [
		story.call("get_var", "reveal_route", ""), story.call("has_flag", "first_sight"), fs.get("step"), works.get("inside"), _bits() - bits0,
		story.call("get_var", "her_jar", ""), player.global_position.snapped(Vector3.ONE * 0.1), player.is_on_floor(), player.visible,
		fs.call("offer", player.global_position), _all])
	print("FSW_DONE")
	quit()


## E, on the key.
func _e() -> void:
	Input.action_press(&"interact")
	for i in 4:
		await physics_frame
	Input.action_release(&"interact")
	for i in 20:
		await process_frame


func _follow_her() -> void:
	# (Three sent and no clue found: any other save finds the hole in the wall, or has a ticket.)
	var story: Object = ranch.call("get_story")
	for f: String in ["has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery", "cine_lyra", "cine_bonbon", "cine_minuette"]:
		story.call("set_flag", f)
	story.set("deliveries", 3)
	story.call("set_var", ranch.get("DELIVERED_IDS_VAR"), ["bonbon", "lyra", "minuette"])
	ranch.get("_world").call("set_elapsed", 9.0 * 1200.0 + 1050.0)
	for i in 5400:
		await process_frame
		if int(fs.get("step")) == 1 and not bool(fs.get("_busy")):
			break
	print("FSW way '%s' step %d her '%s' lead %s card %s" % [fs.call("kind"), fs.get("step"), story.call("get_var", "fs_her", ""), fs.call("lead"), ranch.call("current_objective")])
	var d: Transform3D = fs.call("_door")
	ranch.call("_place_player", ranch.call("_ground_point", d * Vector3(2.5, 0, 22.0)) + Vector3(0, 0.1, 0), 0.0)
	var t := 0.0
	while str(fs.call("offer", player.global_position)) != "go in" and t < 40.0:
		await physics_frame
		t += root.get_physics_process_delta_time()
		var to := d.origin - player.global_position
		(player.get_node(^"CameraPivot/CameraRig") as Node).call("reset_look", atan2(-to.x, -to.z))
		Input.action_press(&"move_forward")
	Input.action_release(&"move_forward")
	print("FSW at the door after %.1f s, E says '%s'" % [t, fs.call("offer", player.global_position)])
	await _e()
	for i in 900:
		await process_frame
		if int(fs.get("step")) >= 2 and not bool(fs.get("_busy")):
			break
	print("FSW inside: step %d %s" % [fs.get("step"), (fs.get("works") as Node3D).get("inside") if fs.get("works") != null else "no works"])


func _bits() -> int:
	return int((ranch.get("_economy") as Object).get("bits"))


## Until nothing is playing and she may move.
func _settle() -> void:
	var t := 0.0
	var quiet := 0
	while t < 70.0 and quiet < 20:
		await process_frame
		t += root.get_process_delta_time()
		quiet = 0 if Cinematic.is_playing() or bool(fs.get("_busy")) else quiet + 1
	_all += t


func _walk(called: String, path: Array) -> bool:
	var t := 0.0
	var still := 0.0
	var shown := 0.0
	var i := 0
	var was := player.global_position
	while i < path.size():
		await physics_frame
		var dt := root.get_physics_process_delta_time()
		if Cinematic.is_playing() or bool(fs.get("_busy")):
			Input.action_release(&"move_forward")
			shown += dt
			was = player.global_position
			if shown > 80.0:
				print("FSW a scene never ended")
				return false
			continue
		# Leaving is a scene of its own: from there on nothing is left to walk to.
		if int(fs.get("step")) == 6:
			break
		t += dt
		var q: Vector3 = player.global_position - ((fs.get("works") as Node3D).global_position)
		var d: Vector2 = path[i] - Vector2(q.x, q.z)
		if d.length() < 0.5:
			i += 1
			print("FSW   reached %s at height %.2f" % [path[i - 1], q.y])
			continue
		if "--trace" in OS.get_cmdline_user_args() and called != "hall and coats" and int(t * 60.0) % 6 == 0:
			print("FSW     %s v=%s floor=%s wall=%s" % [q.snapped(Vector3.ONE * 0.01), player.velocity.snapped(Vector3.ONE * 0.1), player.is_on_floor(), player.is_on_wall()])
		(player.get_node(^"CameraPivot/CameraRig") as Node).call("reset_look", atan2(-d.x, -d.y))
		Input.action_press(&"move_forward")
		still = 0.0 if was.distance_to(player.global_position) > 0.004 else still + dt
		was = player.global_position
		if still > 2.0:
			Input.action_release(&"move_forward")
			print("FSW STUCK in '%s' at %s on the way to %s" % [called, q.snapped(Vector3.ONE * 0.01), path[i]])
			return false
	Input.action_release(&"move_forward")
	_all += t + shown
	print("FSW %-15s walked %.1f s, shown %.1f s" % [called, t, shown])
	return true
