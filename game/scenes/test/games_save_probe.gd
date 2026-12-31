extends "res://scenes/test/human_games.gd"
## CLOSED IN THE MIDDLE OF HER GAME, AND COME BACK: the real ranch, her game begun by its own host and played by its own bot as
## far as each part of it, saved there the way the game saves, and the ranch booted again from that file.
##   tools/quiet.sh env XDG_DATA_HOME=<sandbox> tools/bin/godot --headless --audio-driver Dummy --fixed-fps 60 --path game \
##     -s res://scenes/test/games_save_probe.gd -- --people --cases=redheart:0,sunsetshimmer:1:again [--tier=1]
## A case is pony:turn, with ":again" she is one you keep, out for another go. GSV is one save; GSV BAD what is wrong after it.
const TrueSave := preload("res://scenes/test/true_save.gd")
const SaveIO := preload("res://systems/save_io.gd")
var gs: Node
var bad := 0


func _run() -> void:
	ranch = await Boot.boot(self)
	current_scene = ranch
	await _here()
	for f in ranch.call("get_region_fences"):
		gs.get("unlocks").append(String((f.call("region") as RegionData).permit_id()))
	for flag in ["has_scoop", "met_fennel", "met_bramble", "met_pip", "depot_explained", "first_bloomed_delivery"]:
		ranch.call("get_story").call("set_flag", flag)
	var n := 0
	for s: Node in ranch.call("_plot_slots"):
		if n < 3 and s.call("get_built") == null:
			s.call("set_overgrown", false)
			s.call("build", load("res://data/plots/pen_grand.tres"))
		n += 1
	for c in String(args.cases).split(",", false):
		var w := c.split(":")
		if w.size() > 2:
			TrueSave._put(ranch, gs, StringName(w[0]), false)
	ranch.get("_world").call("set_elapsed", 3.0 * 1200.0 + 200.0)
	await _some(20)
	ranch.call("_sync_game_state")
	var base: Dictionary = gs.call("to_dict").duplicate(true)
	for c in String(args.cases).split(",", false):
		var parts := 0
		# Once for each part there is: played as far as that, shut, and opened.
		for k in 4:
			SaveIO.save(0, base.duplicate(true))
			await _load()
			if not await _case(c, k):
				break
			parts += 1
		print("GSV %s: closed in %d parts" % [c, parts])
	print("GSV_DONE bad=%d" % bad)
	quit()


func _some(n: int) -> void:
	for i in n:
		await physics_frame


func _here() -> void:
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	gs = root.get_node("GameState")
	player = ranch.get("player")
	for f in ranch.call("get_region_fences"):
		f.call("set_open", true)
	sp = ranch.get("spawner")
	hunt = ranch.get("hunt")
	enc = hunt.get("encounters")
	rig = enc.get("rig")
	ranch.set("_interactive", true)


func _load() -> void:
	gs.set("autosave_enabled", false)
	gs.set("world_sync", Callable())
	paused = false
	change_scene_to_file("res://world/ranch.tscn")
	ranch = null
	await process_frame
	await process_frame
	await process_frame
	while ranch == null or ranch.get("boot_done") != true:
		await process_frame
		ranch = current_scene
	await _here()
	await _some(30)


func _say_bad(c: String, w: String) -> void:
	bad += 1
	print("GSV BAD ", c, " ", w)


func _kept() -> Array:
	var out := []
	for slot: Node in ranch.call("_plot_slots"):
		var pen := slot.call("get_built") as Node3D
		if pen != null and pen.has_method("body_for"):
			for inst: Variant in pen.call("ponies"):
				if pen.call("body_for", inst.uid) != null:
					out.append(pen.call("body_for", inst.uid))
	return out


## False: there is no part `k`.
func _case(c: String, k: int) -> bool:
	var w := c.split(":")
	var id := StringName(w[0])
	var again := w.size() > 2
	var script: GDScript = load("res://char_games/%s.gd" % id)
	script.set("_last_turn", 1 - int(w[1]))
	var at := _spot(id, 0)
	(hunt.get("canon") as Node).set(&"busy", false)
	enc.set("day_fn", func() -> int: return int(args.get("tier", "1")) + 1)
	for p: Node3D in sp.call("get_spawned"):
		if p.global_position.distance_to(at) < 45.0 or p.call("get_data") != null and p.call("get_data").id == id:
			sp.call("forget", p)
			p.queue_free()
	await _some(3)
	(sp.get("_arrivals") as Array).clear()
	ranch.call("_sync_game_state")
	var had: Dictionary = gs.call("to_dict").duplicate(true)
	var pony: CharacterBody3D
	if again:
		var re: Node = ranch.call("rematch")
		var hers: Array = re.call("_in_pen", id)
		if hers.is_empty():
			_say_bad(c, "not in a pen to begin with")
			return false
		re.set("id", id)
		re.set("uid", hers[0].uid)
		re.set("_kept", hers[1])
		re.set("_data", hers[1].call("get_data"))
		re.call("stand", at + Vector3(0, 0.05, 0))
		pony = re.get("pony")
	else:
		sp.set("owned_ids", Callable())
		sp.set("gone_ids", Callable())
		pony = sp.call("spawn_guest", _data(id), {}, at + Vector3(0, 0.05, 0))
	if pony == null:
		_say_bad(c, "no pony")
		return false
	pony.remove_meta(&"canon_id")
	pony.set_meta(&"first_turn", true)
	player.global_position = at + Vector3(5, 0, 2)
	player.global_position.y = float(ranch.get("terrain").call("height_at", player.global_position.x, player.global_position.z)) + 0.2
	var g: Node3D = null
	var seen: Array[String] = []
	var now := ""
	var held := 0.0
	for i in 60 * 150:
		await physics_frame
		if g == null:
			g = (enc.get("_games") as Dictionary).get(pony.get_instance_id())
			continue
		if not is_instance_valid(g) or bool(g.get("won")):
			return false
		if g.phase != &"play":
			continue
		var part := String(g.get("part_now")) if "part_now" in g else String(g.get("part")) if "part" in g else "play"
		if part not in seen:
			seen.append(part)
			held = 0.0
		held += 1.0 / 60.0
		now = part
		if seen.size() > k and held > 2.6:
			break
		var b: Dictionary = g.call("bot", true)
		var to: Vector3 = b.get("to", Vector3.INF)
		if to != Vector3.INF and not g.get("riding"):
			var d := (to - player.global_position) * Vector3(1, 0, 1)
			var go := d.limit_length(6.5 / 60.0)
			player.global_position += go
			player.velocity = go * 60.0
			player.global_position.y = maxf(player.global_position.y, float(ranch.get("terrain").call("height_at", player.global_position.x, player.global_position.z)))
		if bool(b.get("act", false)) and bool(g.call("can_act")):
			g.call("act")
	if g == null:
		_say_bad(c, "her game never began")
		return false
	if seen.size() <= k:
		print("GSV NOTE %s: this driver (no jump, no stick) got no further than %s" % [c, now])
		return false
	ranch.call("_sync_game_state")
	var file: Dictionary = gs.call("to_dict").duplicate(true)
	for key: String in ["bits", "ponies"]:
		if str(had.get(key)) != str(file.get(key)):
			# (Where they stand in their pens is told by the save as well.)
			if key == "bits" or (had.get(key) as Array).size() != (file.get(key) as Array).size():
				_say_bad(c, "the save has other %s" % key)
	var from := player.global_position
	SaveIO.save(0, file)
	var kept := _kept().size()
	await _load()
	await _some(90)
	var me := "%s in %s:" % [c, now]
	if not player.visible or not (player.get("visuals") as Node3D).is_visible_in_tree():
		_say_bad(me, "you are not to be seen")
	if player.get("carried") != Vector3.INF:
		_say_bad(me, "carried")
	var g_y := float(ranch.get("terrain").call("height_at", player.global_position.x, player.global_position.z))
	if not player.is_on_floor():
		_say_bad(me, "in the air, %.1f over the ground" % (player.global_position.y - g_y))
	if not (enc.get("_games") as Dictionary).is_empty():
		print("GSV NOTE a game is on after the load: ", enc.get("_games"))
	if _kept().size() != kept:
		_say_bad(me, "%d kept, not %d" % [_kept().size(), kept])
	for p: Node3D in _kept():
		if not p.is_visible_in_tree() or p.process_mode == Node.PROCESS_MODE_DISABLED or p.has_meta(StageActor.AWAY):
			_say_bad(me, "%s is out of sight" % p.name)
	var stood := player.global_position
	var went := 0.0
	for way: String in ["move_forward", "move_back", "move_left", "move_right"]:
		Input.action_press(way)
		await _some(40)
		Input.action_release(way)
		went = maxf(went, player.global_position.distance_to(stood))
	if went < 0.5:
		_say_bad(me, "no control")
	print("GSV %s saved at %s, back at %s" % [me, from.round(), stood.round()])
	return true
