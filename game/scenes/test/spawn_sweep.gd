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
	for f in ranch.call("get_region_fences"):
		f.call("set_open", true)
	sp = ranch.get("spawner")
	player = ranch.get("player")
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
		var row := {}
		for a: Array in ask:
			n += 1
			var got := await _one(id, pony, a[1], int(a[2]))
			var cell: Array = row.get(a[0], [0, 0])
			cell[0] += 1
			cell[1] += int(not got.is_empty())
			row[a[0]] = cell
			for f: Dictionary in got:
				wrong += 1
				print("SPAWN ", JSON.stringify({"id": id, "place": a[0], "seed": a[2], "at": _r(a[1]), "what": f.what, "where": _r(f.at), "more": f.more}))
		table[id] = row
		print("SPAWN_ROW ", JSON.stringify({"id": id, "needs": Registry.size_of(id), "row": row}))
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


func _one(id: StringName, pony: Node3D, at: Vector3, s: int) -> Array:
	seed(hash(id) + s)
	# (Twilight reads by her telescope till dusk.)
	PonyTraits.night = id == &"twilight"
	pony.global_position = at + Vector3(0, 0.05, 0)
	# You come from open ground 9 m off that can see her, as you do.
	var from := at + Vector3(9, 0, 0)
	for j in 32:
		var a := TAU * (s * 0.37 + j / 16.0)
		var q: Vector3 = at + Vector3(cos(a), 0, sin(a)) * (9.0 if j < 16 else 6.0)
		# (Not from inside a pen: what is built is not on the map.)
		if OpenGround.room(q.x, q.z) > 1.0 and OpenGround.clear(at, q, 0.3) and not _shut(at, q):
			from = q
			break
	from.y = float(ranch.get("terrain").call("height_at", from.x, from.z)) + 0.1
	player.global_position = from
	await physics_frame
	var world: Node = (ranch.get("hunt").get("encounters") as Node).get("world")
	var g: Node3D = Registry.make(id)
	g.set(&"pony", pony)
	g.set(&"player", player)
	g.set(&"world", world)
	(world if world != null else ranch).add_child(g)
	g.call("begin")
	for i in 400:
		if bool(g.call("survey")):
			break
		await physics_frame
	# Her show, with you beside her ground, and the first of play: everything is set out then.
	var dt := 1.0 / 60.0
	var t := 0.0
	var bots: Array[Vector3] = []
	while t < 14.0 and float(g.get(&"play_t")) < float(args.get("play", "1.0")) and is_instance_valid(g):
		var mid: Vector3 = g.get(&"_arena_c")
		if mid != Vector3.INF and Vector2(mid.x - pony.global_position.x, mid.z - pony.global_position.z).length() > 2.5 and bool(g.call("waiting")):
			# (She goes there and you after her.)
			pony.global_position = mid
			player.global_position = mid + (from - at).limit_length(5.0)
		elif bool(g.call("waiting")):
			player.global_position = pony.global_position + (from - at).limit_length(5.0)
		g.call("_process_game", dt, Vector2(player.global_position.x - pony.global_position.x, player.global_position.z - pony.global_position.z).length())
		_trot(pony, dt)
		t += dt
		if int(t * 60.0) % 20 == 0:
			await physics_frame
	var to: Array[Vector3] = Rule.places(g)
	if StringName(g.get(&"phase")) == &"play":
		var b: Dictionary = g.call("bot", true)
		var p: Vector3 = b.get("to", Vector3.INF)
		if p != Vector3.INF:
			bots.append(p)
	to.append_array(bots)
	player.global_position = from
	var l: RefCounted = Rule.Look.new()
	l.call("set_up", g, player, to, true)
	while not bool(l.call("go_on", 0)):
		pass
	var out: Array = (l.get("faults") as Array).duplicate()
	if StringName(g.get(&"phase")) != &"play":
		out.append({"what": "her game did not get to play", "at": at, "more": {"waiting": g.call("waiting"), "t": t}})
	out.append_array(Rule.newcomer_faults(pony, id if id != &"pinkamena" else &"pinkiepie"))
	# (Restored: what she wore, rode and held goes with her game.)
	g.get_parent().remove_child(g)
	g.free()
	return out
