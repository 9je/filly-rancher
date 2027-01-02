extends SceneTree
## EVERY PONY'S GAME, PLAYED BY SOMEBODY (human_player.gd) in the real ranch: her own host starts it (hunt.gd,
## encounters.gd), the herd is about, and she stands where the game would put her.
##   godot --headless --fixed-fps 60 --path game -s res://scenes/test/human_games.gd
##     -- [--ponies=a,b] [--part=0/2] [--spots=3 --from=0] [--skills=new,usual,good] [--limit=110] [--tier=1] [--trace=1]
##        [--shots=/abs/dir --every=2] (with a screen on: a picture every so often)
##        [--turn=N] (which turn of events, for a game that has several) [--all=1] (film the show and six seconds of the end
##        as well) [--big=1] (at full size) [--after=S --till=S] (only that stretch, seconds of play)
##        [--off=1] (won, you walk off at once, five seconds)
##        [--ask=/abs/dir] (two pictures of each game's start, her show and two seconds of play, with every word on the screen: ASK lines)
##        With --trace=1, and in a game of several events, "PART <seconds> <event> <where in it> misses <n>" as each begins.
##   HUMAN {json}   one a game          HUMAN_DONE <n>
const Boot := preload("res://scenes/test/ps_boot.gd")
const Human := preload("res://scenes/test/human_player.gd")
const CharGame := preload("res://char_games/char_game.gd")
const OpenGround := preload("res://world/open_ground.gd")

const ScreenText := preload("res://scenes/test/screen_text.gd")

var _asked: Array[String] = []
var args := {}
var ranch: Node
var sp: Node
var hunt: Node
var enc: Node
var player: CharacterBody3D
var rig: Node3D
var _shot := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	# --was=<abs path of an older script>: that one plays in her game's place (stills of before and after).
	if args.has("was"):
		_old = GDScript.new()
		_old.source_code = FileAccess.get_file_as_string(String(args.was))
		_old.take_over_path("res://char_games/%s.gd" % String(args.ponies))
		print("HUMAN_WAS %s" % error_string(_old.reload()))
	_run.call_deferred()


var _old: GDScript
## --hitch=1: how long each frame took the main thread (no screen), and every one over 60 ms.
var _wall := 0
var _walls: Array[int] = []


func _ids() -> Array[StringName]:
	var out: Array[StringName] = []
	if args.has("ponies"):
		for p in String(args.ponies).split(","):
			out.append(StringName(p))
		return out
	for f in DirAccess.get_files_at("res://char_games"):
		var id := f.get_basename()
		if f.ends_with(".gd") and id not in ["char_game", "registry", "tumble_helper", "kerfuffle"]:
			out.append(StringName(id))
	if args.has("part"):
		var pt := String(args.part).split("/")
		var mine: Array[StringName] = []
		for i in out.size():
			if i % int(pt[1]) == int(pt[0]):
				mine.append(out[i])
		return mine
	return out


func _run() -> void:
	# (With nobody at the keys the ranch makes no townsfolk, and so no Tumble: --tumble=1 stopped on its first line, and
	# what it was to show was never seen. 2026-12-31.)
	if args.has("tumble"):
		(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	for c in root.get_children():
		if c.has_method("skip") and c.has_method("play"):
			c.call("skip")
	for f in ranch.call("get_region_fences"):
		f.call("set_open", true)
	var story: Object = ranch.call("get_story")
	story.call("set_flag", "has_scoop")
	player = ranch.get("player")
	# --tumble=1: with Tumble at your side (owner 2026-12-24: "Tumble gets in the way for games too", "tumble ate an input").
	if args.has("tumble"):
		story.call("set_flag", "tumble_joined")
		ranch.get("people").call("populate")
	sp = ranch.get("spawner")
	hunt = ranch.get("hunt")
	enc = hunt.get("encounters")
	rig = enc.get("rig")
	(hunt.get("canon") as Node).set(&"busy", false)
	var tier := int(args.get("tier", "1"))
	enc.set("day_fn", func() -> int: return tier + 1)
	enc.set("first_fn", func() -> bool: return false)
	# (Headless counts as nobody at the keys, and then E does nothing.)
	ranch.set("_interactive", true)
	print("HUMAN_SEES %d things" % Human.stand_up_drawn(String(args.get("drawn", "/home/admin/Documents/filly-rancher/scratchpad/feel_ground2")), ranch))
	Human.eyes_map(String(args.get("eyes", "")))
	# (`--skills=u` once played twelve games with a player who had none, and measured nothing: 2026-12-31.)
	for skill in String(args.get("skills", "new,usual,good")).split(","):
		if not Human.SKILLS.has(StringName(skill)):
			print("HUMAN_BAD no such skill: %s, only %s" % [skill, Human.SKILLS.keys()])
			quit(2)
			return
	var n := 0
	for id in _ids():
		for spot in range(int(args.get("from", "0")), int(args.get("spots", "3"))):
			var at := _spot(id, spot)
			for skill in String(args.get("skills", "new,usual,good")).split(","):
				n += 1
				await _one(id, at, spot, StringName(skill))
	print("HUMAN_DONE %d" % n)
	quit(0)


## The clock pictures are taken by.
func _now(g: CharGame, t: float) -> float:
	return t if args.has("all") else g.play_t


func _picture(id: StringName, at: float) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if not args.has("big"):
		img.resize(640, 360)
	if args.has("frames"):
		# (scratchpad/look.sh wants them numbered.)
		img.save_jpg("%s/f_%04d.jpg" % [args.frames, _shot], 0.88)
		_shot += 1
	else:
		img.save_jpg("%s/%s_%03d.jpg" % [args.shots, id, int(at * 10.0)], 0.88)


func tier_of() -> int:
	return int(args.get("tier", "1"))


func _data(id: StringName) -> PonyData:
	return load("res://data/ponies/%s.tres" % (&"pinkiepie" if id == &"pinkamena" else id))


## Where she would stand: a big find in her own place (or the field she is taken to), and any of them where the herd is
## set down.
func _spot(id: StringName, i: int) -> Vector3:
	var h := func(x: float, z: float) -> float: return float(ranch.get("terrain").call("height_at", x, z))
	if i == 0 and CanonSpots.has(id):
		var f: Vector3 = hunt.get("canon").call("_field_for", id)
		return f if f != Vector3.INF else CanonSpots.spot_of(id, h)
	var data := _data(id)
	var homes: Array[Node3D] = []
	for m: Node3D in sp.call("get_markers"):
		if data.spawn_zones.is_empty() or StringName(m.get("zone_id")) in data.spawn_zones:
			homes.append(m)
	return sp.call("_ground_point", homes[i % homes.size()], 700 + i * 23 + absi(hash(id)) % 211)


func _one(id: StringName, at: Vector3, spot: int, skill: StringName) -> void:
	seed(hash(id) + spot * 7)
	preload("res://scenes/test/frame_book.gd").part = "game %s" % id
	var world: Object = ranch.get("_world")
	world.call("set_elapsed", 720.0 if id in [&"twilight"] else 200.0)
	# Hers alone starts here: whoever else has one is put back to her day.
	for g: Variant in (enc.get("_games") as Dictionary).values():
		if is_instance_valid(g) and is_instance_valid(g.get("pony")):
			enc.call("_char_end", g.get("pony"))
	enc.set("_rest_at", Vector3.INF)
	for p: Node3D in sp.call("get_spawned"):
		if p.call("get_data") != null and p.call("get_data").id == _data(id).id or p.global_position.distance_to(at) < (45.0 if enc.call("has_char_game", p) else 5.0):
			sp.call("forget", p)
			p.queue_free()
	# One of each, wherever she is: whoever stands somewhere as her (the player's own Twilight too) lends the name.
	for p in get_nodes_in_group(&"pony_body"):
		if p.has_method("get_data") and p.call("get_data") != null and p.call("get_data").id == _data(id).id:
			print("HUMAN_ALSO ", id, " ", p.get_path())
	sp.set("owned_ids", Callable())
	sp.set("gone_ids", Callable())
	await process_frame
	await process_frame
	# (Her hour has just come round, 2026-12-25: she stood in the line of those about to walk in, and so was "here" already.)
	(sp.get("_arrivals") as Array).clear()
	var pony: CharacterBody3D = sp.call("spawn_guest", _data(id), {}, at + Vector3(0, 0.05, 0))
	if pony == null:
		print("HUMAN_FAIL no pony ", id)
		return
	if args.has("turn"):
		(load("res://char_games/%s.gd" % id) as GDScript).set(&"ask_seed", int(args.turn))
	pony.remove_meta(&"canon_id")
	pony.set_meta(&"first_turn", true)
	if id == &"pinkamena":
		pony.set_meta(&"sad_pinkie", true)
	# You come over from open ground some way off, not facing her quite.
	var from := at + Vector3(12, 0, 0)
	for j in 48:
		var a := TAU * (spot * 0.37 + j / 16.0)
		var q: Vector3 = at + Vector3(cos(a), 0, sin(a)) * [13.0, 10.0, 7.0][j / 16]
		if OpenGround.room(q.x, q.z) > 1.0 and OpenGround.clear(at, q, 0.3):
			from = q
			break
	from.y = float(ranch.get("terrain").call("height_at", from.x, from.z)) + 0.2
	player.global_position = from
	player.velocity = Vector3.ZERO
	if args.has("tumble"):
		var she: Node3D = ranch.get("people").call("npc", &"tumble")
		print("HUMAN_TUMBLE with you %s" % ranch.call("tumble_with_you"))
		if she != null:
			she.global_position = from + Vector3(1.2, 0.2, 0.6)
			for r: RefCounted in ranch.get_node("Watch").get("rules") if ranch.has_node("Watch") else []:
				if String(r.call("called")) == "tumble":
					r.set("_was", Vector3.INF)
			she.call("set_mode_follow", player)
	var turn := String(args.get("turn", ""))
	if turn != "":
		(load("res://char_games/%s.gd" % id) as GDScript).set("_last_turn", 1 - int(turn))
	var face := at - from
	rig.call("reset_look", atan2(-face.x, -face.z) + 0.5 * (1 if spot % 2 == 0 else -1))
	var dt := 1.0 / 60.0
	var g: CharGame = null
	var t := 0.0
	while t < 12.0 and g == null:
		await physics_frame
		t += dt
		g = (enc.get("_games") as Dictionary).get(pony.get_instance_id())
	if g == null:
		print("HUMAN ", JSON.stringify({"id": id, "spot": spot, "skill": skill, "at": "%.0f,%.0f" % [at.x, at.z], "why": "her game never started: busy %s blocked %s cine %s menu %s resting %s fenced %s games %s dist %.0f paused %s clock %s" % [hunt.get("canon").get("busy"), player.get("hop_blocked"), Cinematic.is_playing(), not ranch.call("_no_other_menu_open"), enc.call("resting", pony, 13.0), enc.call("_fenced_off", pony), enc.get("_games"), player.global_position.distance_to(pony.global_position), paused, world.call("get_elapsed") if world.has_method("get_elapsed") else "?"]}))
		sp.call("forget", pony)
		pony.queue_free()
		return
	var h: Human = Human.new()
	h.tree = self
	h.pony = pony
	h.player = player
	h.rig = rig
	h.start(skill, id, g, hash(id) + spot * 31 + hash(skill))
	if args.has("leave"):
		h.leave_at = float(args.leave)
	var limit := float(args.get("limit", "110"))
	t = 0.0
	var tr := 0.0
	var shot_at := 0.6
	var part := ""
	var why := ""
	var straight := StringName(args.get("go", ""))
	while t < limit + 25.0 and (g.phase == &"show" or g.play_t < limit):
		await physics_frame
		if straight != &"" and is_instance_valid(g) and g.phase == &"play":
			g.call("_go", straight)
			straight = &""
		if not is_instance_valid(g) and is_instance_valid(pony) and (enc.get("_games") as Dictionary).has(pony.get_instance_id()):
			# (Put away while she waved, and set out again.)
			g = enc.get("_games")[pony.get_instance_id()]
			h.game = g
			g.missed.connect(h._on_missed)
		if not is_instance_valid(g) or not is_instance_valid(pony):
			why = "the game was put away (she is %s, %s)" % ["here" if is_instance_valid(pony) else "gone", pony.global_position.distance_to(player.global_position) if is_instance_valid(pony) else -1.0]
			break
		t += dt
		if paused:
			# Something opened over the game: the hand goes to Esc.
			var what: Array[String] = []
			for c in ranch.find_children("*", "CanvasLayer", true, false) + root.get_children():
				if c is CanvasLayer and c.has_method("is_open") and bool(c.call("is_open")) or c is CanvasLayer and c.visible and String(c.name).contains("etter"):
					what.append(String(c.name))
			h.log["menus"] = (h.log.get("menus", []) as Array) + ["%.0f s %s" % [g.play_t, " ".join(what)]]
			h.let_go()
			for i in 40:
				await process_frame
			for i in 6:
				RealInput.key(KEY_ESCAPE, true)
				await process_frame
				await process_frame
				RealInput.key(KEY_ESCAPE, false)
				for j in 20:
					await process_frame
				if not paused:
					break
			if paused:
				why = "a menu would not shut"
				paused = false
				break
			continue
		if args.has("hitch"):
			var now := Time.get_ticks_usec()
			if _wall > 0:
				_walls.append(now - _wall)
				if now - _wall > 60000:
					print("HITCH %.1f s: %d ms (%s %s)" % [_now(g, t) if args.has("all") else g.play_t, (now - _wall) / 1000, g.get(&"_mode"), g.get(&"sub")])
			_wall = now
		h.tick(dt)
		_through(g, dt)
		if args.has("ask"):
			for when: Array in [["show", g.phase == &"show" and t > 2.5], ["play", g.play_t > 2.0]]:
				if when[1] and not _asked.has("%s_%s" % [id, when[0]]):
					_asked.append("%s_%s" % [id, when[0]])
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_jpg("%s/%s.jpg" % [args.ask, _asked[-1]], 0.9)
					print("ASK %s %s" % [_asked[-1], JSON.stringify(ScreenText.of(self))])
			if g.play_t > 2.0:
				break
		if args.has("tumble") and g.phase == &"play":
			var by: Node3D = ranch.get("people").call("npc", &"tumble")
			if by != null and CharGame.flat(by.global_position, player.global_position) < 1.0:
				_tumble_near += dt
		if g.won:
			if not _walls.is_empty():
				_walls.sort()
				print("HITCHES median %.1f ms, 99th %.1f ms, worst %d ms" % [_walls[_walls.size() / 2] / 1000.0, _walls[_walls.size() * 99 / 100] / 1000.0, _walls[-1] / 1000])
				_walls.clear()
				_wall = 0
			h._tally(g.play_t)
			# (--off=1: won, and off you go at once, as people do, all through her thank-you.)
			if args.has("off"):
				h.let_go()
				h._key(&"move_forward", true)
				for i in 300:
					if i % 75 == 74:
						h._key(&"move_left", (i / 75) % 2 == 0)
					await physics_frame
				h.let_go()
			if args.has("all") and args.has("frames") and g.play_t <= float(args.get("till", "999")):
				h.let_go()
				for i in 360:
					await physics_frame
					if i % maxi(1, int(float(args.get("every", "2")) * 60.0)) == 0:
						await _picture(id, 999.0)
			break
		if args.has("trace") and "sub" in g and "%s %s" % [g.get(&"_mode"), g.get(&"sub")] != part:
			part = "%s %s" % [g.get(&"_mode"), g.get(&"sub")]
			print("PART %.1f %s misses %d" % [g.play_t, part, g.misses])
		if (args.has("shots") or args.has("frames")) and (g.phase != &"show" or args.has("all")) and _now(g, t) >= shot_at \
				and g.play_t >= float(args.get("after", "-1")) and g.play_t <= float(args.get("till", "999")):
			shot_at = _now(g, t) + float(args.get("every", "2"))
			await _picture(id, g.play_t)
		if args.has("trace") and t > tr:
			tr += 0.5
			var b: Dictionary = g.bot(true)
			print("TRACE %.1f %s play %.1f you %s she %s to %s saw %s on %s learnt %s wrong %.1f misses %d tally %d keys %s" % [t, g.phase, g.play_t,
				player.global_position.snapped(Vector3.ONE * 0.1), pony.global_position.snapped(Vector3.ONE * 0.1),
				(b.get("to", Vector3.INF) as Vector3).snapped(Vector3.ONE * 0.1), h._saw, h._on, h._learnt, h._wrong_t, g.misses, g._tally(),
				h._keys.keys().filter(func(q: StringName) -> bool: return h._keys[q])])
	h.let_go()
	var o := h.log
	var row := {"id": id, "spot": spot, "skill": skill, "at": "%.0f,%.0f" % [at.x, at.z], "won": snappedf(o.won, 0.1), "clear": snappedf(o.clear, 0.1),
		"walk": snappedf(o.walk, 0.1), "show_seen": snappedf(o.shows, 0.01), "tier": tier_of(), "misses": h._misses, "whys": o.why, "fails": o.fails,
		"hidden": snappedf(o.hidden, 0.1), "off": snappedf(o.off, 0.1), "stuck": o.stuck, "stuck_s": snappedf(o.stuck_s, 0.1), "on": o.on,
		"idle": snappedf(o.idle, 0.1), "asks": snappedf(o.asks, 0.1), "by": o.by, "menus": o.get("menus", []),
		"show": g.show_seconds if is_instance_valid(g) else -1.0, "dead": snappedf(o.dead, 0.1), "watch": snappedf(o.watch, 0.1), "warn": o.warn, "lens_in": snappedf(o.lens_in, 0.1),
		"lens_by": o.lens_by, "through": _inside.duplicate()}
	_inside.clear()
	if args.has("leave"):
		row["left_far"] = snappedf(float(o.get("left_far", -1.0)), 0.1)
	if is_instance_valid(g):
		var need: float = g._look_r
		var c := g._arena_c
		row["need"] = need
		row["had"] = -1.0 if c == Vector3.INF else snappedf(minf(OpenGround.room(c.x, c.z), 25.5), 0.1)
		row["moved"] = 0.0 if c == Vector3.INF else snappedf(CharGame.flat(c, at), 0.1)
		row["phase"] = g.phase
		if not g.won:
			row["left"] = "%s" % [g.bot(true)]
	if why != "":
		row["why"] = why
	if args.has("tumble"):
		row["tumble_near_s"] = snappedf(_tumble_near, 0.1)
		_tumble_near = 0.0
	print("HUMAN ", JSON.stringify(row))
	if is_instance_valid(pony):
		enc.call("_char_end", pony)
		sp.call("forget", pony)
		pony.queue_free()
	await process_frame
	await process_frame


## Seconds of play with Tumble within a meter of you.
var _tumble_near := 0.0
## Seconds you stood in the middle of something of hers that is taller than your knee: it ought to be solid.
var _inside := {}
var _boxes := {}


func _through(g: Node3D, dt: float) -> void:
	var p := player.global_position
	for n: Node in g.get_children():
		if not n is Node3D or not n.has_meta(&"prop") or not (n as Node3D).is_visible_in_tree():
			continue
		var id: StringName = n.get_meta(&"prop")
		if not _boxes.has(id):
			var bb := AABB()
			var first := true
			for m: Node in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
				var b := (n as Node3D).global_transform.affine_inverse() * (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
				bb = b if first else bb.merge(b)
				first = false
			_boxes[id] = bb
		var box: AABB = _boxes[id]
		var size := (n as Node3D).global_basis.get_scale().x
		if box.size.y * size < 0.8 or minf(box.size.x, box.size.z) * size < 0.35:
			continue
		var q := (n as Node3D).global_transform.affine_inverse() * (p + Vector3(0, 0.5, 0))
		if q.y > box.position.y and q.y < box.end.y and absf(q.x - box.get_center().x) < box.size.x * 0.3 and absf(q.z - box.get_center().z) < box.size.z * 0.3:
			_inside[id] = snappedf(float(_inside.get(id, 0.0)) + dt, 0.001)
