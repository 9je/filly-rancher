extends SceneTree
## EVERY PONY'S GAME AT EVERY PLACE THE GAME CAN PUT IT, and the watch's rule put to each (systems/watch/rule_spawn.gd): her
## canon spot (or the field she is taken to), and where the herd's own search sets her down for so many seeds.
##   -s res://scenes/test/spawn_sweep.gd -- [--part=0/3] [--seeds=30] [--ponies=a,b] [--chased=30] [--play=1.0 (s of play before her places are read)]
##   SPAWN {json} one that is wrong   SPAWN_ROW {json} one pony   SPAWN_TABLE pony by place   SPAWN_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const PonyScene := preload("res://actors/pony/pony.tscn")
const Registry := preload("res://char_games/registry.gd")
const Rule := preload("res://systems/watch/rule_spawn.gd")
const OpenGround := preload("res://world/open_ground.gd")
var args := {}
var ranch: Node3D
var sp: Node
var player: CharacterBody3D
var places := {}
var table := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func _ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for f in DirAccess.get_files_at("res://char_games"):
		var id := f.get_basename()
		if f.ends_with(".gd") and id not in ["char_game", "registry", "tumble_helper", "kerfuffle"] and (not args.has("ponies") or id in String(args.ponies).split(",")):
			out.append(StringName(id))
	var pt := String(args.get("part", "0/1")).split("/")
	var mine: Array[StringName] = []
	for i in out.size():
		if i % int(pt[1]) == int(pt[0]):
			mine.append(out[i])
	return mine


func _run() -> void:
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	# (--bought=lake: that one's gate is open and its neighbors' are not.)
	for f in ranch.call("get_region_fences"):
		if f.call("region") != null and String(f.call("region").id) in String(args.get("bought", "")).split(","):
			f.call("set_open", true)
	# (The fences as in a fresh save; with them all open no game could be laid across a shut one: review, 2026-12-31.)
	sp = ranch.get("spawner")
	if args.has("need"):
		sp.get_script().set("NEED_MOST", float(args.need))
	player = ranch.get("player")
	_lens = Camera3D.new()
	ranch.add_child(_lens)
	await process_frame
	paused = true
	PhysicsServer3D.set_active(true)
	# (The herd that keeps its distance from her is the same one every run: where it stood by chance, whole rows changed.)
	var herd: Array = sp.call("get_spawned")
	var marks: Array = sp.call("get_markers")
	sp.set("spawn_seed", 4242)
	for i in herd.size():
		herd[i].global_position = Vector3(0, -200, 0)
	for i in herd.size():
		herd[i].global_position = sp.call("_ground_point", marks[i % marks.size()], i, 6.0)
	print("SPAWN_HERD ", herd.map(func(p: Node3D) -> Array: return _r(p.global_position)))
	var n := 0
	var wrong := 0
	for id in _ids():
		var data: PonyData = load("res://data/ponies/%s.tres" % ("pinkiepie" if id == &"pinkamena" else String(id)))
		var pony: Node3D = PonyScene.instantiate()
		pony.set(&"scene_hold", true)
		ranch.add_child(pony)
		pony.call("setup", data)
		pony.set(&"trust_engaged", true)
		pony.process_mode = Node.PROCESS_MODE_DISABLED
		var homes: Array[Node3D] = []
		for m: Node3D in sp.call("get_markers"):
			if data.spawn_zones.is_empty() or StringName(m.get("zone_id")) in data.spawn_zones:
				homes.append(m)
		var ask: Array = []
		if CanonSpots.has(id):
			var h := func(x: float, z: float) -> float: return float(ranch.get("terrain").call("height_at", x, z))
			var f: Vector3 = ranch.get("hunt").get("canon").call("_field_for", id)
			ask.append(["canon" if f == Vector3.INF else "field", f if f != Vector3.INF else CanonSpots.spot_of(id, h), -1])
		var seed_was: int = sp.get("spawn_seed")
		for s in int(args.get("seeds", "30")):
			if homes.is_empty():
				break
			var m: Node3D = homes[s % homes.size()]
			sp.set("spawn_seed", 1000 + s * 7717)
			var at: Vector3 = sp.call("_ground_point", m, absi(hash(id)) % 97 + s, sp.call("_need_of", data))
			ask.append([String(m.get("zone_id")), at, s])
		sp.set("spawn_seed", seed_was)
		# (--borders=1: and by the rim of every area, on either side of its fence.)
		if args.has("borders"):
			ask.clear()
			for f in ranch.call("get_region_fences"):
				var reg: Resource = f.call("region")
				for k in 48 if reg != null else 0:
					var p: Vector3 = Vector3(reg.centre.x, 0, reg.centre.y) + Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 24.0) * (float(reg.radius) + (-5.0 if k < 24 else 5.0))
					if OpenGround.room(p.x, p.z) > 1.2 and OpenGround.room(p.x, p.z) != INF and not OpenGround.kept(p.x, p.z):
						p.y = float(ranch.get("terrain").call("height_at", p.x, p.z))
						ask.append(["border", p, k])
		# And wherever she ran to before you had her (--chased=30): 8 to 26 m from her place, anywhere she can stand.
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id)
		var from: Array = ask.duplicate()
		for s in int(args.get("chased", "0")):
			for k in 60:
				var p: Vector3 = from[s % from.size()][1] + Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(8.0, 26.0)
				var hill := absf(float(ranch.get("terrain").call("height_at", p.x + 1.0, p.z)) - float(ranch.get("terrain").call("height_at", p.x - 1.0, p.z)))
				if OpenGround.room(p.x, p.z) > 1.2 and OpenGround.room(p.x, p.z) != INF and not OpenGround.kept(p.x, p.z) and hill < 0.8:
					p.y = float(ranch.get("terrain").call("height_at", p.x, p.z))
					ask.append(["chased", p, 100 + s])
					break
		print("SPAWN_AT ", JSON.stringify({"id": id, "need": sp.call("_need_of", data), "at": ask.filter(func(a: Array) -> bool: return a[0] != "chased").map(func(a: Array) -> Array: return [snappedf(a[1].x, 0.1), snappedf(a[1].z, 0.1)])}))
		var none := 0
		var went := 0
		var after := 0
		var far := 0.0
		var walk := 0.0
		var long := 0.0
		var row := {}
		for a: Array in ask:
			n += 1
			_off = 0.0
			_walk = 0.0
			var got := await _one(id, pony, a[1], int(a[2]))
			if _moved < 0.0:
				none += 1
			else:
				far = maxf(far, _off)
				walk = maxf(walk, _walk)
				after += int(_followed)
				long = maxf(long, _took)
				went += int(_moved > 0.0)
			var cell: Array = row.get(a[0], [0, 0])
			cell[0] += 1
			cell[1] += int(not got.is_empty())
			row[a[0]] = cell
			for f: Dictionary in got:
				wrong += 1
				print("SPAWN ", JSON.stringify({"id": id, "place": a[0], "seed": a[2], "at": _r(a[1]), "what": f.what, "where": _r(f.at), "more": f.more}))
		table[id] = row
		print("SPAWN_ROW ", JSON.stringify({"id": id, "needs": Registry.size_of(id), "row": row, "no_game": none, "moved": went, "followed": after, "far": snappedf(far, 0.1), "walk": snappedf(walk, 0.1), "long": snappedf(long, 0.1)}))
		pony.queue_free()
		await process_frame
	var cols := {}
	for id: StringName in table:
		for z: String in table[id]:
			cols[z] = true
	print("SPAWN_TABLE pony ", " ".join(cols.keys()), "   (wrong/placed)")
	for id: StringName in table:
		print("SPAWN_TABLE %-18s %s" % [id, " ".join(cols.keys().map(func(z: String) -> String: return ("%d/%d" % [table[id][z][1], table[id][z][0]] if table[id].has(z) else "-").rpad(z.length())))])
	print("SPAWN_DONE placed %d faults %d" % [n, wrong])
	quit(0)


func _r(v: Vector3) -> Array:
	return [snappedf(v.x, 0.1), snappedf(v.y, 0.1), snappedf(v.z, 0.1)]


func _shut(a: Vector3, b: Vector3) -> bool:
	var ter: Node = ranch.get("terrain")
	for h: float in [0.6, 1.4]:
		var q := PhysicsRayQueryParameters3D.create(Vector3(a.x, float(ter.call("height_at", a.x, a.z)) + h, a.z),
			Vector3(b.x, float(ter.call("height_at", b.x, b.z)) + h, b.z), CollisionLayers.PROPS | CollisionLayers.PONY)
		var hit := ranch.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and not hit.collider is CharacterBody3D:
			return true
	return false


## She is off the clock here, so her trots are walked for her: Maud's show waits till she is in her place.
func _trot(pony: Node3D, dt: float) -> void:
	if not bool(pony.call("is_dashing")):
		return
	var to: Vector3 = pony.get(&"_dash_point")
	to.y = float(ranch.get("terrain").call("height_at", to.x, to.z)) + 0.05
	pony.global_position = pony.global_position.move_toward(to, float(pony.get(&"_dash_speed")) * dt)
	if pony.global_position.distance_to(to) < 0.6:
		pony.call("_transition_to", Pony.State.IDLE)


const STANDS := 10.0
var _lens: Camera3D
## Of the last one: how far she was moved to where it fits (-1: nowhere, she has no game), how far you were from its ground as play
## began, how far that is from her, how long it took, and whether you had to go after her.
var _moved := 0.0
var _off := 0.0
var _walk := 0.0
var _took := 0.0
var _followed := false


func _one(id: StringName, pony: Node3D, at: Vector3, s: int) -> Array:
	seed(hash(id) + s)
	# (Twilight reads by her telescope till dusk.)
	PonyTraits.night = id == &"twilight"
	pony.global_position = at + Vector3(0, 0.05, 0)
	# (Not still on her way to where the last one sent her.)
	pony.call("_transition_to", Pony.State.IDLE)
	# Where her game does not fit she has none, and goes to where it does (encounters.gd).
	var fit: Node = ranch.get("hunt").get("encounters")
	_moved = 0.0
	if fit.has_method("fits") and not bool(fit.call("fits", pony)):
		fit.get("_least").clear()
		var to_: Vector3 = fit.call("place_for", pony, sp)
		if to_ == Vector3.INF:
			_moved = -1.0
			return []
		_moved = maxf(at.distance_to(to_), 0.01)
		at = to_
		pony.global_position = at + Vector3(0, 0.05, 0)
		fit.set("_fit", {})
		if not bool(fit.call("fits", pony)):
			_moved = -1.0
			return []
	# You come from open ground 4 m off that can see her, as you do.
	var from := at + Vector3(4, 0, 0)
	for j in 32:
		var a := TAU * (s * 0.37 + j / 16.0)
		var q: Vector3 = at + Vector3(cos(a), 0, sin(a)) * (4.0 if j < 16 else 3.0)
		# (Not from inside a pen: what is built is not on the map.)
		if OpenGround.room(q.x, q.z) > 1.0 and OpenGround.clear(at, q, 0.3) and not _shut(at, q) and not bool(ranch.call("_shut_between", at, q)):
			from = q
			break
	from.y = float(ranch.get("terrain").call("height_at", from.x, from.z)) + 0.1
	player.global_position = from
	await physics_frame
	var enc: Node = ranch.get("hunt").get("encounters")
	var world: Node = enc.get("world")
	var g: Node3D = Registry.make(id)
	g.set(&"shut_between", enc.get("shut_between"))
	g.set(&"pony", pony)
	g.set(&"player", player)
	g.set(&"world", world)
	(world if world != null else ranch).add_child(g)
	g.call("begin")
	for i in 400:
		if bool(g.call("survey")):
			break
		await physics_frame
	# YOU STAND WHERE YOU MET HER, 4 m off, for STANDS seconds; if her game still waits you go after her, or to its ground. (You and
	# she were put on it for as long as it waited, and nothing was ever far away: review of 7a39a199, 2026-12-31.)
	var dt := 1.0 / 60.0
	var t := 0.0
	var bots: Array[Vector3] = []
	var out: Array = []
	var was := pony.global_position
	var begun := false
	_followed = false
	_lens.global_position = from + (from - at).normalized() * 4.0 + Vector3(0, 2.2, 0)
	_lens.look_at(at + Vector3(0, 1, 0))
	_lens.make_current()
	while t < 45.0 and float(g.get(&"play_t")) < float(args.get("play", "1.0")) and is_instance_valid(g):
		if bool(g.call("waiting")) and t > STANDS:
			_followed = true
			var mid: Vector3 = g.get(&"_arena_c")
			var after := pony.global_position if mid == Vector3.INF or Rule.Tumble.flat(player.global_position, mid) < 5.0 else mid
			if Rule.Tumble.flat(player.global_position, after) > 2.5:
				var p := player.global_position.move_toward(Vector3(after.x, player.global_position.y, after.z), 5.0 * dt)
				player.global_position = Vector3(p.x, float(ranch.get("terrain").call("height_at", p.x, p.z)) + 0.1, p.z)
			_lens.global_position = player.global_position + (player.global_position - after).normalized() * 4.0 + Vector3(0, 2.2, 0)
			if Rule.Tumble.flat(player.global_position, after) > 0.2:
				_lens.look_at(after + Vector3(0, 1, 0))
		var waits := bool(g.call("waiting"))
		g.call("_process_game", dt, Vector2(player.global_position.x - pony.global_position.x, player.global_position.z - pony.global_position.z).length())
		_trot(pony, dt)
		if waits and Rule.Tumble.flat(pony.global_position, was) > 2.0 and (_lens.is_position_in_frustum(was + Vector3.UP) or _lens.is_position_in_frustum(pony.global_position + Vector3.UP)):
			out.append({"what": "she is set down farther on before your eyes", "at": pony.global_position, "more": {"moved": snappedf(Rule.Tumble.flat(pony.global_position, was), 0.1)}})
		was = pony.global_position
		if not begun and StringName(g.get(&"phase")) == &"play":
			begun = true
			var mid: Vector3 = g.get(&"_arena_c")
			_off = Rule.Tumble.flat(mid, player.global_position) if mid != Vector3.INF else 0.0
			_walk = Rule.Tumble.flat(mid, at) if mid != Vector3.INF else 0.0
			if _walk > float(g.get(&"LOOK_REACH")) + 1.5:
				out.append({"what": "a game's ground is far from her", "at": mid, "more": {"walk": snappedf(_walk, 0.1)}})
			out.append_array(Rule.far_faults(g, player))
			out.append_array(Rule.fence_faults(ranch, g, player))
		t += dt
		if int(t * 60.0) % 20 == 0:
			await physics_frame
	_took = t
	var to: Array[Vector3] = Rule.places(g)
	if StringName(g.get(&"phase")) == &"play":
		var b: Dictionary = g.call("bot", true)
		var p: Vector3 = b.get("to", Vector3.INF)
		if p != Vector3.INF:
			bots.append(p)
	to.append_array(bots)
	var l: RefCounted = Rule.Look.new()
	l.call("set_up", g, player, to, true)
	while not bool(l.call("go_on", 0)):
		pass
	out.append_array(l.get("faults") as Array)
	if StringName(g.get(&"phase")) != &"play":
		out.append({"what": "her game did not get to play", "at": at, "more": {"waiting": g.call("waiting"), "t": t, "phase": g.get(&"phase"),
			"you": player.global_position.snapped(Vector3.ONE * 0.1), "her": pony.global_position.snapped(Vector3.ONE * 0.1), "ground": g.get(&"_arena_c"),
			"her_place": g.call("her_place") if g.has_method("her_place") else Vector3.INF, "dashing": pony.call("is_dashing"),
			"seen": g.call("clear_view", player.global_position, pony.global_position)}})
	out.append_array(Rule.newcomer_faults(pony, id if id != &"pinkamena" else &"pinkiepie"))
	# (Restored: what she wore, rode and held goes with her game.)
	g.get_parent().remove_child(g)
	g.free()
	return out
