extends SceneTree
## THE TWO ENDS, one after another, each in a ranch of its own (docs/ENDING.md).
##   -- --stages=fall,reload,again,more,after [--films] (else skipped) [--skip=secs] (each film is left after so long)
##      [--strangers] (nopony was ever sent)   ENDING_DONE bad=<n>
var bad := 0
var ranch: Node
var player: CharacterBody3D
var films := false
var skip_at := -1.0
var strangers := false


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	bad += int(not good)
	print("END %s %s" % ["ok  " if good else "BAD ", what])


func _run() -> void:
	var stages := PackedStringArray(["fall", "reload", "more", "after"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--stages="):
			stages = a.substr(9).split(",", false)
		elif a == "--films":
			films = true
		elif a.begins_with("--skip="):
			skip_at = float(a.substr(7))
		elif a == "--strangers":
			strangers = true
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	for s in stages:
		print("END stage %s" % s)
		await call("_" + s)
	print("ENDING_DONE bad=%d" % bad)
	quit()


func _boot(route: String, day: int, at := 1000.0) -> Object:
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	var story: Object = ranch.call("get_story")
	story.call("set_var", "reveal_route", route)
	for f in ["first_sight", "gold_seen", "has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery", "pump_primed"]:
		story.call("set_flag", f)
	ranch.get("_world").call("set_elapsed", day * 1200.0 + at)
	return story


func _fall() -> void:
	var story := await _boot("heist", 13)
	story.call("set_var", "heist_day", 9)
	for f in ["heist_seen", "heist_jar", "heist_key", "heist_hole", "heist_cello", "heist_night", "heist_tea"]:
		story.call("set_flag", f)
	story.call("set_var", "heist_night_day", 12)
	if not strangers:
		story.call("set_var", ranch.get("DELIVERED_IDS_VAR"), ["trixie", "cloudkicker", "carrottop", "berrypunch"])
		story.call("set_var", "heist_gone", ["lyra"])
		story.call("set_var", "gray_sent", 4)
	story.call("set_var", "heist_out", ["minuette", "bonbon"])
	var h: Node3D = ranch.call("heist_board")
	h.call("tick", 3, 13)
	h.call("tick", 3, 13)
	var last: Node3D = h.get("last")
	await last.call("_dark", true, 0.1)
	last.call("comes_down")
	await _till(func() -> bool: return int(last.get("state")) == 4 and not Cinematic.is_playing())
	await _frames(90)
	_ok(int(last.get("state")) == 4 and bool(story.call("has_flag", "heist_end")), "the end")
	_ok(player.visible and not paused, "you have your legs")
	_ok(int(ranch.get("_world").call("cycle_index")) == 14, "a new day: %d" % ranch.get("_world").call("cycle_index"))
	_what_stays(last)
	await _look_round()


func _what_stays(last: Node3D) -> void:
	var fall := last.get("_fall") as Node3D
	var bits: Dictionary = fall.get("_bits") if fall != null else {}
	_ok(bits.has("front") and bits.keys().filter(func(k: Variant) -> bool: return k is not String and (bits[k] as Node3D).visible).is_empty(), "only the front")
	_ok(ranch.get_node_or_null(^"Buildings/Depot/AcresSun") == null, "no sun on the wall")
	_ok(last.get("_bow") != null and (last.get("_bow") as Node3D).visible and (last.get("_mat") as Node3D).visible, "the rainbow and the jar")
	_ok(fall.get("_set") == null and (fall.get("_pals") as Array).is_empty(), "nothing of the film left")


## A walk round what is left, for the pictures.
func _look_round() -> void:
	if not films:
		return
	var d: Transform3D = (ranch.call("first_sight") as Node3D).call("_door")
	for p: Array in [[Vector3(3, 0, 13), Vector3(0, 0, 0)], [Vector3(12, 0, -2), Vector3(0, 0, -2)], [Vector3(1, 0, -12), Vector3(0, 0, 0)]]:
		var at: Vector3 = ranch.call("_ground_point", d * (p[0] as Vector3)) + Vector3(0, 0.1, 0)
		var to := d * (p[1] as Vector3) - at
		ranch.call("_place_player", at, atan2(-to.x, -to.z))
		await _frames(100)


## The same ranch out of its save.
func _reload() -> void:
	if ranch == null or not bool(ranch.call("get_story").call("has_flag", "heist_end")):
		await _fall()
	ranch.call("save_game")
	reload_current_scene()
	await _frames(10)
	ranch = null
	while ranch == null or not bool(ranch.get("boot_done")):
		await process_frame
		ranch = current_scene
	player = ranch.get("player")
	await _frames(240)
	var h: Node3D = ranch.call("heist_board")
	var last: Node3D = h.get("last") if h != null else null
	_ok(last != null and int(last.get("state")) == 4, "after a load: over")
	if last != null:
		_what_stays(last)
	_ok(not Cinematic.is_playing() and player.visible, "after a load: yours")
	await _look_round()


func _steward() -> Node3D:
	var story := await _boot("steward", 13, 600.0)
	story.call("set_flag", "tumble_joined")
	story.call("set_flag", "tumble_gone")
	story.call("set_var", "last_spike", 13)
	story.call("set_var", "gray_sent", 26)
	story.call("set_var", ranch.get("DELIVERED_IDS_VAR"), ["trixie", "cloudkicker", "lyra", "bonbon", "minuette", "octavia", "maudpie", "carrottop"])
	((ranch.get("_game_state") as Object).get("ponies") as Array).clear()
	ranch.get("_world").call("set_elapsed", 14.0 * 1200.0 + 100.0)
	var l: Node3D = ranch.call("last_one")
	await _frames(60)
	return l


func _more() -> void:
	var l := await _steward()
	await l.call("_dark", true, 0.1)
	l.call("_somepony_new")
	if "--peek" in OS.get_cmdline_user_args():
		await _frames(120)
		var m := l.get_node(^"MoreAcres")
		for n: MultiMeshInstance3D in m.find_children("*", "MultiMeshInstance3D", true, false):
			print("PEEK %s vis %s n %d/%d mesh %s t0 %s at %s layers %d par %s" % [n.name, n.is_visible_in_tree(), n.multimesh.visible_instance_count, n.multimesh.instance_count, n.multimesh.mesh, n.multimesh.get_instance_transform(3), n.global_transform.origin, n.layers, n.get_parent().name])
		print("PEEK ball %s" % (m.get("_ball") as Node3D).global_transform)
		quit()
		return
	await _till(func() -> bool: return int(l.get("state")) == 6)
	_ok(int(l.get("state")) == 6, "the end, evil")


## Saved with her door open, and come back to: still open, and both ways to end it.
func _again() -> void:
	var l := await _steward()
	await _opens(l)
	ranch.call("save_game")
	reload_current_scene()
	await _frames(10)
	ranch = null
	while ranch == null or not bool(ranch.get("boot_done")):
		await process_frame
		ranch = current_scene
	player = ranch.get("player")
	await _frames(240)
	l = ranch.call("last_one")
	await _opens(l)
	await _frames(30)
	_ok(player.visible and not Cinematic.is_playing(), "again: yours")
	await _her_place(l)


func _opens(l: Node3D) -> void:
	var t := 0.0
	# (The pause after a scene is 20 s: twelve were not enough, 2026-12-31.)
	while int(l.get("state")) != 4 and t < 40.0:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await physics_frame
		t += 1.0 / 60.0
		if int(t * 60.0) % 300 == 0:
			var on: Object = (ranch.get("hunt") as Object).get("encounters") if ranch.get("hunt") != null else null
			print("DOOR %2.0f s: state %s phase %s, free %s, room %s, nothing on %s, game %s (%s), story %s, talk %s, scene %s, menu '%s', at %s, door %.1f m off, last_spike %s, day %s" % [t, l.get("state"), ranch.get("_world").call("phase"),
				ranch.call("scene_free"), ranch.call("room_since"), ranch.call("_nothing_on"), ranch.call("at_a_game"), on.call("live_id") if on != null and on.has_method("live_id") else "", ranch.call("mid_story"),
				ranch.get("people").call("is_talking"), Cinematic.is_playing(), ranch.call("blocking_menu"), player.global_position.snappedf(0.1), l.call("_flat", (l.call("_door") as Transform3D).origin), ranch.call("get_story").call("get_var", "last_spike", "none"), l.get("_day")])
	_ok(int(l.get("state")) == 4, "the door is open (state %s, day %s)" % [l.get("state"), ranch.get("_world").call("cycle_index")])


func _after() -> void:
	var l := await _steward()
	await _opens(l)
	await _her_place(l)


func _her_place(l: Node3D) -> void:
	var m := l.get("mayor") as Node3D
	if m == null:
		return
	player.global_position = m.global_position + (l.call("_door") as Transform3D).basis.z * 1.3 + Vector3(0, 0.1, 0)
	await _frames(2)
	_ok(l.call("offer", player.global_position) == "after you", "after you: %s" % l.call("offer", player.global_position))
	l.call("use")
	await _till(func() -> bool: return bool(l.get("boss")))
	_ok(bool(l.get("boss")), "her place")
	await _till(func() -> bool: return int(l.get("state")) == 6)
	_ok(int(l.get("state")) == 6, "the end, hers")


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _till(what: Callable, secs := 260.0) -> void:
	var t := 0.0
	var on := 0.0
	while not bool(what.call()) and t < secs:
		on = on + 1.0 / 60.0 if Cinematic.is_playing() else 0.0
		if Cinematic.is_playing() and (not films or skip_at >= 0.0 and on > skip_at):
			Cinematic.shared(self).skip()
		await physics_frame
		t += 1.0 / 60.0
