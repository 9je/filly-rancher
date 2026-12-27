extends SceneTree
## TRIXIE'S VANISHING CABINET, FILMED IN THE REAL GAME (world/vanishing_cabinet.gd). A bot at the
## keys: it walks up, presses E, gallops into the cabinet.
##   -- --out=<abs dir> --part=one|two|late|alone|after|call [--every=0.2]    CAB <what> ...   CAB_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
var out := ""
var part := "one"
var every := 0.2
var n := 0
var next := 0.0
var ranch: Node3D
var player: CharacterBody3D
var rig: Node3D
var cab: Node3D
var story: Object
var t0 := 0
var saving := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--part="):
			part = a.substr(7)
		elif a.begins_with("--every="):
			every = float(a.substr(8))
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _now() -> float:
	return (Time.get_ticks_msec() - t0) / 1000.0


## A frame of play, filmed when it is due.
func _frame() -> void:
	await process_frame
	if _now() >= next:
		next = _now() + every
		await preload("res://scenes/test/shot_image.gd").drawn()
		var img := preload("res://scenes/test/shot_image.gd").of(root)
		img.resize(800, 450)
		img.save_jpg(out.path_join("%04d.jpg" % n), 0.88)
		n += 1


func _look(p: Vector3) -> void:
	var d := p - player.global_position
	rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), 0.2)


## Walk to `p`; true once within `near`.
func _to(p: Vector3, near: float, secs: float) -> bool:
	var end := _now() + secs
	while _now() < end:
		if Cinematic.is_playing():
			break
		var d := p - player.global_position
		d.y = 0.0
		if d.length() < near:
			Input.action_release(&"move_forward")
			return true
		_look(p)
		Input.action_press(&"move_forward")
		await _frame()
	Input.action_release(&"move_forward")
	return false


func _wait(secs: float) -> void:
	var end := _now() + secs
	while _now() < end:
		await _frame()


func _until(f: Callable, secs: float) -> bool:
	var end := _now() + secs
	while _now() < end:
		if f.call():
			return true
		await _frame()
	return false


func _say(what: String) -> void:
	print("CAB %.1f f%d %s state=%s items=%d hits=%d level=%.2f broken=%s" % [_now(), n, what, cab.get("state"),
		cab.call("items"), cab.get("hits"), cab.get("level"), cab.call("broken")])


func _run() -> void:
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	player = ranch.get("player")
	rig = (ranch.get("hunt").get("encounters") as Node).get("rig")
	story = ranch.get("_game_state").get("story")
	# (Its turn has come: systems/story_calendar.gd.)
	story.call("set_var", "cal_vanishing_cabinet", 0)
	for f in ["has_scoop", "met_fennel", "cine_trixie"]:
		story.call("set_flag", f)
	var day := 2 if part in ["one", "call"] else 3
	if part in ["two", "late", "after"]:
		story.call("set_var", "cab_items", 3)
		story.call("set_var", "cab_day", 3 if part == "two" else 2)
		story.call("set_flag", "cab_intro")
	if part == "after":
		story.call("set_flag", "cab_broken")
	if part == "alone":
		story.call("set_var", "delivered_named_ids", ["trixie"])
		story.call("set_var", ranch.get("DELIVERED_IDS_VAR"), ["trixie"])
	var world: Object = ranch.get("_world")
	world.call("set_elapsed", 1200.0 * day + (690.0 if part in ["after", "two"] else 330.0))
	cab = ranch.call("vanishing_cabinet")
	var stage: Vector3 = cab.call("stage_at")
	# (The change of the hour the clock was set past: whoever has a game where the show is goes home, spawner.gd refresh().)
	# (From somewhere else: whose game you are in stays for it.)
	ranch.call("_place_player", Vector3(4.0, 4.0, 40.0), 0.0)
	await _wait(14.0)
	print("CAB ground kept for stories: %s, the stage %s, %s" % [ranch.call("_story_ground"), stage, ranch.get("spawner").call("refresh", 1, 0, day, player.global_position)])
	await _wait(6.0)
	for pony: Node3D in ranch.get("spawner").call("get_spawned"):
		if pony.global_position.distance_to(stage) < 30.0:
			print("CAB near the stage: %s, %.1f m, leaving %s, pinned %s" % [pony.name, pony.global_position.distance_to(stage), pony.call("is_leaving"), pony.has_meta(&"pinned")])
	player.global_position = stage + Vector3(-9, 0.6, 14)
	var d0 := stage - player.global_position
	rig.call("reset_look", atan2(-d0.x, -d0.z))
	t0 = Time.get_ticks_msec()
	call("_" + part)


func _end() -> void:
	_say("end")
	print("CAB_DONE %d frames" % n)
	quit()


func _fail(why: String) -> void:
	_say(why)
	var near: Variant = ranch.get("hunt").get("encounters").call("busy_near", ranch.get("player"))
	var games: Dictionary = (ranch.get("hunt").get("encounters") as Node).get("_games")
	for g: Variant in games.values():
		if is_instance_valid(g) and is_instance_valid(g.get("pony")):
			var at := (g.get("pony") as Node3D).global_position
			print("CAB game %s %s, %.1f m from you, %.1f m from the stage, took part %s" % [(g.get("pony") as Node).name, g.get("phase"), at.distance_to((ranch.get("player") as Node3D).global_position), at.distance_to(cab.call("stage_at")), (g as Node).has_meta(&"took_part")])
	print("CAB why: scene_free %s room %s nothing on %s, game near %s, out and free %s" % [ranch.call("scene_free"), ranch.call("room_since"), ranch.call("_nothing_on"),
		near, ranch.get("happenings").call("out_and_free")])
	print("CAB_FAIL ", why)
	quit(1)


func _press_e() -> void:
	Input.action_press(&"interact")
	await _wait(0.1)
	Input.action_release(&"interact")


func _one() -> void:
	await _wait(5.0)
	_say("rocket")
	await _to(cab.call("stage_at") + Vector3(1.0, 0, 8.0), 3.0, 8.0)
	if not await _until(func() -> bool: return int(cab.get("state")) == 2, 60.0):
		return _fail("no ask")
	_say("asked")
	for i in 3:
		await _to(cab.call("_p", Vector2(2.2, 4.0)), 0.6, 4.0)
		_look(cab.call("cabinet_at"))
		await _until(func() -> bool: return cab.call("offer", player.global_position) != "", 4.0)
		print("CAB offer '%s'" % cab.call("offer", player.global_position))
		await _press_e()
		if not await _until(func() -> bool: return int(cab.get("state")) in [2, 4], 60.0):
			return _fail("stuck")
		_say("gave %d" % i)
	await _wait(2.0)
	_end()


func _two() -> void:
	await _wait(1.0)
	await _to(cab.call("stage_at") + Vector3(1.0, 0, 8.0), 3.0, 8.0)
	if not await _until(func() -> bool: return int(cab.get("state")) == 5, 60.0):
		return _fail("no finale")
	_say("ram")
	await _ram_it()


func _ram_it() -> void:
	var tries := 0
	while not bool(cab.call("broken")) and tries < 12:
		tries += 1
		var c: Vector3 = cab.call("cabinet_at")
		var way := player.global_position - c
		way.y = 0.0
		await _to(c + way.normalized() * 4.2, 0.7, 2.5)
		var h: int = cab.get("hits")
		var end := _now() + 2.5
		while _now() < end and int(cab.get("hits")) == h and not bool(cab.call("broken")):
			_look(cab.call("cabinet_at"))
			Input.action_press(&"move_forward")
			await _frame()
		Input.action_release(&"move_forward")
		_say("hit")
		await _wait(0.4)
	if not bool(cab.call("broken")):
		return _fail("never broke")
	await _until(func() -> bool: return not Cinematic.is_playing() and int(cab.get("state")) != 3, 26.0)
	_say("over")
	await _wait(1.5)
	var s: Vector3 = cab.call("_p", Vector2(3.5, 2.7))
	await _to(s, 0.4, 3.0)
	await _to(s + Vector3(-3, 0, 6), 0.5, 3.0)
	await _to(s + Vector3(-7, 0, 5), 0.5, 3.0)
	_look(s)
	await _wait(1.0)
	_end()


func _late() -> void:
	await _to(cab.call("stage_at") + Vector3(1.0, 0, 8.0), 3.0, 8.0)
	if not await _until(func() -> bool: return int(cab.get("state")) == 5, 60.0):
		return _fail("no finale")
	await _wait(1.0)
	cab.set("level", 0.93)
	if not await _until(func() -> bool: return int(cab.get("state")) == 4, 25.0):
		return _fail("no end")
	await _wait(2.0)
	print("CAB fail day %s gray %s" % [story.call("get_var", "cab_fail", -1), story.call("get_var", "cab_gray", 0)])
	ranch.get("_world").call("set_elapsed", 1200.0 * 4 + 330.0)
	if not await _until(func() -> bool: return Cinematic.is_playing(), 30.0):
		return _fail("not again the next day")
	await _wait(3.0)
	_end()


func _alone() -> void:
	await _wait(1.0)
	await _to(cab.call("stage_at") + Vector3(1.5, 0, 6.0), 1.0, 8.0)
	await _wait(1.0)
	await _ram_it()


## What you see of it from your own plots, and from the way to town: nothing but play.
func _call() -> void:
	for at: Vector2 in [Vector2(-76, -23), Vector2(-71, -4), Vector2(-88, -14), Vector2(-38, -20)]:
		player.global_position = Vector3(at.x, float(ranch.get("rnl_world").call("height_at", at.x, at.y)) + 0.6, at.y)
		var d: Vector3 = cab.call("stage_at") - player.global_position
		rig.call("reset_look", atan2(-d.x, -d.z))
		await _wait(1.0)
		cab.set("_rocket_t", 0.0)
		await _wait(4.0)
	_end()


func _after() -> void:
	await _wait(6.0)
	await _to(cab.call("stage_at") + Vector3(2.5, 0, 9.0), 1.0, 8.0)
	for m: Node in root.find_children("*", "VisualInstance3D", true, false):
		var g := m as VisualInstance3D
		var b := g.global_transform * g.get_aabb()
		var c := b.get_center()
		if g.is_visible_in_tree() and c.y > player.global_position.y + 5.0 and b.size.length() < 30.0 \
				and Vector2(c.x - player.global_position.x, c.z - player.global_position.z).length() < 60.0:
			print("CAB up %s %s size %.1f" % [g.get_path(), c, b.size.length()])
	# Her fireworks are over the stage: look up at them.
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.global_position = cab.call("stage_at") + Vector3(3.0, 1.4, 13.0)
	cam.look_at(cab.call("stage_at") + Vector3(1.0, 6.5, 0))
	cam.fov = 70.0
	cam.current = true
	await _wait(14.0)
	_end()
