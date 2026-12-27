extends SceneTree
## WHERE THEY STAND, DAY AFTER DAY (playtest 2026-12-24, P21, P28, P86, P113, P115: "PONY GAMES SPAWNING IN WALLS SUCK LIKE LYRA
## TOO", "Vinyl scratch soawnes inside a closed building", "he went into Octavia to cloudancee ... immediately forced"). The real
## ranch and its own draw, nobody placed by hand: each day whoever of --ids is out is walked up to from open ground with the
## real keys, and what a player sees is filmed as she comes near and as the game begins.
##   -- --ids=lyra,vinylscratch,octavia,cloudchaser [--days=1,2,3] [--frames=/abs] (odd days by day, even ones at night)
##   STAND <day> <id> at x,z room r next <who> d m  game <whose>      STAND_DONE <n>
const Boot := preload("res://scenes/test/ps_boot.gd")
const OpenGround := preload("res://world/open_ground.gd")
var args := {}
var ranch: Node
var _shot := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func _picture(tag: String) -> void:
	if not args.has("frames"):
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(1280, 720)
	img.save_jpg("%s/f_%04d.jpg" % [args.frames, _shot], 0.85)
	print("PIC %d %s" % [_shot, tag])
	_shot += 1


func _run() -> void:
	Cinematic.name_callers = true
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	var story: Object = ranch.call("get_story")
	for f: String in ["has_scoop", "met_fennel", "tumble_joined", "met_bramble", "met_pip", "depot_explained", "palace_open", "permit_lake"]:
		story.call("set_flag", f)
	for d: Dictionary in load("res://systems/story_calendar.gd").ORDER:
		for f: String in d.begun:
			story.call("set_flag", f)
		story.call("set_flag", d.done)
	# (Every area bought, as by somebody who has: set_open() alone is shut again at the next purchase or load.)
	for f in ranch.call("get_region_fences"):
		if f.call("region") != null:
			(ranch.get("_game_state").get("unlocks") as Array).append(String(f.call("region").call("permit_id")))
	# (Not in play yet: each area bought in play has its own short film.)
	ranch.set("_interactive", false)
	ranch.call("_apply_permits")
	var bag: Object = ranch.get("player").call("get_magic_beam").call("get_storage")
	var sp: Node = ranch.get("spawner")
	var hunt: Node = ranch.get("hunt")
	var enc: Node = hunt.get("encounters")
	var rig: Node = enc.get("rig")
	var world: Object = ranch.get("_world")
	var player: CharacterBody3D = ranch.get("player")
	ranch.set("_interactive", true)
	# (Everypony's own scene has been, but for Octavia's.)
	for id: StringName in CanonSpots.ids():
		if id != &"octavia":
			story.call("set_flag", CanonSpots.flag(id))
	var n := 0
	for ds in String(args.get("days", "1,2,3,4,5,6,7,8,9,10")).split(","):
		var day := int(ds)
		sp.set("spawn_seed", 1000 + day * 13)
		for p: Node in sp.call("get_spawned").duplicate():
			if p.has_meta(&"pinned"):
				continue
			enc.call("_char_end", p)
			sp.call("forget", p)
			p.queue_free()
		world.call("set_elapsed", (day - 1) * 1200.0 + (860.0 if day % 2 == 0 else 200.0))
		await process_frame
		sp.call("populate", world.call("phase"), 0)
		for i in 240:
			await physics_frame
		var out: Array = sp.call("get_spawned")
		print("HERD ", day, " ", out.size(), " ", " ".join(out.map(func(p: Node3D) -> String: return "%s@%.0f,%.0f" % [p.call("get_data").id, p.global_position.x, p.global_position.z])))
		while bag.call("count") > 0:
			bag.call("release")
		# Whoever was not drawn today is set down as the draw would have done it.
		for id in String(args.get("ids", "lyra,vinylscratch,octavia,cloudchaser")).split(","):
			if (sp.call("get_spawned") as Array).any(func(p: Node3D) -> bool: return String(p.call("get_data").id) == id):
				continue
			var d: PonyData = load("res://data/ponies/%s.tres" % id)
			var where: Array = (sp.call("get_markers") as Array).filter(func(m: Node) -> bool: return StringName(m.get("zone_id")) in d.spawn_zones)
			var m: Node = where[day % where.size()]
			var made: Node3D = sp.call("_spawn_one", d, m, 40 + day * 3 + hash(id) % 7)
			if made != null:
				(sp.get("_spawned") as Array).append(made)
				(sp.get("_marker_by_pony") as Dictionary)[made.get_instance_id()] = m
		for i in 200:
			await physics_frame
		for id in String(args.get("ids", "lyra,vinylscratch,octavia,cloudchaser")).split(","):
			var she: Node3D = null
			for p: Node3D in sp.call("get_spawned"):
				if is_instance_valid(p) and p.call("get_data") != null and String(p.call("get_data").id) == id:
					she = p
			if she == null:
				continue
			n += 1
			var at := she.global_position
			var next := INF
			var who := ""
			for p: Node3D in sp.call("get_spawned"):
				if p != she and is_instance_valid(p) and p.global_position.distance_to(at) < next:
					next = p.global_position.distance_to(at)
					who = String(p.call("get_data").id)
			# The roomiest middle within a short walk of her: her game is laid out there.
			var best := 0.0
			for a in 24:
				for r in 11:
					var q := at + Vector3(cos(TAU * a / 24.0), 0, sin(TAU * a / 24.0)) * r
					best = maxf(best, OpenGround.room(q.x, q.z))
			var from := at + Vector3(13, 0, 0)
			for j in 48:
				var a := TAU * (day * 0.31 + j / 16.0)
				var q: Vector3 = at + Vector3(cos(a), 0, sin(a)) * [15.0, 12.0, 9.0][j / 16]
				if OpenGround.room(q.x, q.z) > 1.0 and OpenGround.clear(at, q, 0.3):
					from = q
					break
			from.y = float(ranch.get("terrain").call("height_at", from.x, from.z)) + 0.1
			enc.set("_rest_at", Vector3.INF)
			ranch.set("_room", 0.0)
			player.global_position = from
			player.velocity = Vector3.ZERO
			rig.call("reset_look", atan2(-(at - from).x, -(at - from).z))
			for i in 40:
				await physics_frame
			await _picture("%d %s far" % [day, id])
			var begun := ""
			for i in 420:
				ranch.set("_room", 0.0)
				var to := she.global_position - player.global_position if is_instance_valid(she) else Vector3.ZERO
				if Vector2(to.x, to.z).length() > 4.0 and begun == "":
					rig.call("reset_look", atan2(-to.x, -to.z))
					RealInput.key(KEY_W, true)
				else:
					RealInput.key(KEY_W, false)
				await physics_frame
				if begun == "":
					if Cinematic.is_playing() and Cinematic.now_from.contains("canon"):
						begun = "scene " + Cinematic.now_from
					elif Cinematic.is_playing():
						print("OTHER_SCENE ", Cinematic.now_from)
						Cinematic.shared(self).skip()
					# (Begun, and not only waving: encounters.gd live_others().)
					for p: Node3D in enc.call("live_others", null):
						begun = "%s's, %.0f m off" % [p.call("get_data").id, p.global_position.distance_to(player.global_position)]
					if begun != "":
						for k in 100:
							await physics_frame
						await _picture("%d %s begun %s" % [day, id, begun])
						break
			RealInput.key(KEY_W, false)
			if begun == "":
				await _picture("%d %s near, nothing begun" % [day, id])
			print("STAND %d %s at %.0f,%.0f room %.1f next %s %.1f m  her games ground %.1f  you %.1f m from her  begun: %s" % [day, id, at.x, at.z, OpenGround.room(at.x, at.z), who, next, best,
				player.global_position.distance_to(she.global_position) if is_instance_valid(she) else -1.0, begun])
			Cinematic.shared(self).skip()
			for i in 30:
				await physics_frame
			for g: Variant in (enc.get("_games") as Dictionary).values().duplicate():
				if is_instance_valid(g) and is_instance_valid(g.get("pony")):
					enc.call("_char_end", g.get("pony"))
			paused = false
	print("STAND_DONE %d" % n)
	quit()
