extends SceneTree
## A LATER VISIT to the beach, the caves or the deep wood, when its story is over: walked from end to end and back with real keys, day
## after day on one boot, and what there is to do, hear or meet on the way written down.
##   -- --people --place=beach|caves|wood [--days=1,2,4] [--gone=a,b] [--night]      WILD_VISITS_DONE
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var place: Node3D
var tale: Node3D
var story: Object
var world: Object
var ev: Object
var _held := {}
var _seen := {}


func _initialize() -> void:
	_run.call_deferred()


func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k):
			return a.substr(k.length() + 3)
	return d


func hold(a: StringName, on: bool) -> void:
	if bool(_held.get(a, false)) != on:
		_held[a] = on
		if on:
			ev.press(a)
		else:
			ev.release(a)


func _wait(secs: float) -> void:
	await create_timer(secs).timeout


func _run() -> void:
	var which := _arg("place", "wood")
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	player = ranch.get("player")
	rig = ranch.get("_rig")
	ev = load("res://test_input/real_input.gd")
	world = ranch.get("_world")
	story = ranch.call("get_story")
	var gone: Array = Array(_arg("gone", "").split(",", false))
	story.call("set_var", ranch.DELIVERED_IDS_VAR, gone)
	var way: Array[Vector2] = []
	var first := 14
	world.call("set_elapsed", 1200.0 * first + (1000.0 if "--night" in OS.get_cmdline_user_args() else 430.0))
	var d0 := int(world.call("cycle_index"))
	match which:
		"beach":
			place = ranch.call("tide_beach")
			for f: String in ["beach_open", "beach_met", "beach_done", "beach_laid", "beach_hers"]:
				story.call("set_flag", f)
			story.call("set_var", "beach_step", 7)
			story.call("set_var", "beach_day", d0)
			way = [Vector2(0, 6), Vector2(3, 22), Vector2(6, 36), Vector2(-6, 60), Vector2(-10, 90), Vector2(-4, 120), Vector2(-14, 90), Vector2(4, 50), Vector2(0, 20)]
		"caves":
			place = ranch.call("crystal_caves")
			for f: String in ["caves_met", "caves_found"]:
				story.call("set_flag", f)
			story.call("set_var", "caves_step", ((place.get("light") as Node).STEPS as Array).size())
			story.call("set_var", "caves_day", d0)
			# In, round the cart, and over the Split by the line the boulder takes, which is the one there is ground under.
			way = [Vector2(0, 3), Vector2(3.4, 15), Vector2(3.4, 23)]
			var line: Array = (load("res://world/caves_roll.gd") as GDScript).get_script_constant_map().PATH.duplicate()
			line.reverse()
			way.append_array(Array(line, TYPE_VECTOR2, &"", null))
			way.append_array([Vector2(0, 186), Vector2(0, 192)] as Array[Vector2])
		_:
			place = ranch.call("deep_everfree")
			for f: String in ["wood_met", "wood_found", "wood_kept", "wood_splinter", "wood_counted"]:
				story.call("set_flag", f)
			story.call("set_var", "wood_day", d0)
			for w: Variant in place.WAY:
				way.append(Vector2(w.x, w.y))
	# (The way's last point is in the wall behind it: she would walk on the spot.)
	if which == "wood":
		way[-1].y = minf(way[-1].y, 168.0)
	tale = place.get("story")
	for d in _arg("days", "1,2,4").split(","):
		var day := d0 + d.to_int()
		world.call("set_elapsed", 1200.0 * (first + d.to_int()) + (1000.0 if "--night" in OS.get_cmdline_user_args() else 430.0))
		tale.call("tick", world.call("phase"), day)
		if d == _arg("days", "1,2,4").split(",")[0]:
			place.call("_build")
			await _wait(3.0)
		place.set("inside", false)
		await _wait(0.3)
		place.call("step_in", true) if place.has_method("step_in") else place.set("inside", true)
		if which == "wood":
			(place.get("rnl") as Node3D).visible = false
			ranch.call("in_the_wood", true)
		ranch.call("_place_player", place.call("at", way[0].x, maxf(way[0].y, 2.0), 0.2), PI)
		await _wait(6.0)
		print("VISIT %s, day +%s ------------------" % [which, d])
		_seen.clear()
		await _walk(way)
	print("WILD_VISITS_DONE")
	quit()


func _here() -> Vector2:
	var l: Vector3 = place.call("local", player.global_position) if place.has_method("local") else player.global_position - (place.get("o") as Vector3)
	return Vector2(l.x, l.z)


func _walk(way: Array[Vector2]) -> void:
	var t := 0.0
	var quiet := 0.0
	var longest := 0.0
	var where := Vector2.ZERO
	for i in range(1, way.size()):
		var to: Vector3 = place.call("at", way[i].x, way[i].y)
		var leg := 0.0
		while leg < 22.0:
			var d := to - player.global_position
			if Vector2(d.x, d.z).length() < 1.6:
				break
			if not Cinematic.is_playing():
				rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), 0.2)
				hold(&"move_forward", true)
			else:
				hold(&"move_forward", false)
			var fresh := _news(t)
			quiet = 0.0 if fresh else quiet + 1.0 / 60.0
			if quiet > longest:
				longest = quiet
				where = _here()
			await physics_frame
			leg += 1.0 / 60.0
			t += 1.0 / 60.0
		if leg >= 22.0:
			print("  STUCK on the way to %s, at %s" % [way[i], _here().round()])
	hold(&"move_forward", false)
	print("VISIT_SUM %.0f s walked, longest with nothing new %.0f s (ends at %s)" % [t, longest, where.round()])


## What is new since she came: a word over E, somepony near, a line said, a scene.
func _news(t: float) -> bool:
	var what: Array[String] = []
	var word := String(tale.call("offer", player.global_position))
	if word != "":
		what.append("E " + word)
	if Cinematic.is_playing():
		what.append("a film")
	for n: Node3D in get_nodes_in_group(&"wild_visits"):
		if n.is_visible_in_tree() and n.global_position.distance_to(player.global_position) < 16.0:
			what.append("sees " + String(n.get_meta(&"wild", n.name)))
	if tale.get("meets") != null:
		if bool(tale.get("joke").get("small_now")):
			what.append("she is small")
		for m: StringName in tale.get("meets").get("met"):
			what.append("meets the %s" % m)
		for i in (tale.get("faces").get("trees") as Array).size():
			if int(tale.get("faces").get("trees")[i].s) == 1:
				what.append("a tree makes a face (%d)" % i)
	for a in root.find_children("*", "StageActor", true, false) if Engine.get_physics_frames() % 30 == 0 else []:
		if (a as Node3D).is_visible_in_tree() and (a as Node3D).global_position.distance_to(player.global_position) < 16.0:
			what.append("meets %s" % a.get("id"))
	for l in root.find_children("*", "Label3D", true, false) if Engine.get_physics_frames() % 30 == 0 else []:
		if (l as Label3D).is_visible_in_tree() and (l as Label3D).text.length() > 5 and (l as Node3D).global_position.distance_to(player.global_position) < 20.0:
			what.append("reads '%s'" % (l as Label3D).text.replace("\n", " "))
	var fresh := false
	for w in what:
		if not _seen.has(w):
			_seen[w] = true
			fresh = true
			print("  %3.0f s %s  %s" % [t, _here().round(), w])
	return fresh
