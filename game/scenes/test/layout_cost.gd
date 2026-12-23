extends SceneTree
## WHAT A PONY'S GAME COSTS TO LAY OUT, in the real valley (char_game.gd arena(), open_spot()).
##   godot --headless --fixed-fps 60 --path game -s res://scenes/test/layout_cost.gd
##     -- [--spots=2] [--ponies=a,b]
##   COST <pony> <n> arena <ms> spots <ms> tick <ms> worst_ahead <ms>/<ticks> at <arena> <sum of spots>
##     (arena and spots called alone; tick: the game's own first one, after its survey if it has one)
##   COST_MAX ...     COST_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const PonyScene := preload("res://actors/pony/pony.tscn")
const CharGames := preload("res://char_games/registry.gd")

var arg := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		arg[a.get_slice("=", 0).trim_prefix("--")] = a.substr(a.find("=") + 1)
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	var sp: Node = ranch.get("spawner")
	for p: Node3D in sp.call("get_spawned"):
		sp.call("forget", p)
		p.queue_free()
	await process_frame
	paused = true
	PhysicsServer3D.set_active(true)
	var rnl: Node = (ranch.get("hunt").get("encounters") as Node).get("world")
	var player: Node3D = ranch.get("player")
	var ids: Array = []
	for f in DirAccess.get_files_at("res://char_games"):
		var id := f.get_basename()
		if f.ends_with(".gd") and id not in ["char_game", "registry", "tumble_helper", "kerfuffle"]:
			if not arg.has("ponies") or id in String(arg.ponies).split(","):
				ids.append(StringName(id))
	var worst := [0.0, 0.0, 0.0, 0.0]
	var sum := [0.0, 0.0, 0.0, 0.0]
	var played := 0
	for id: StringName in ids:
		var data: PonyData = load("res://data/ponies/%s.tres" % ("pinkiepie" if id == &"pinkamena" else String(id)))
		var homes: Array[Node3D] = []
		for m: Node3D in sp.call("get_markers"):
			if data.spawn_zones.is_empty() or StringName(m.get("zone_id")) in data.spawn_zones:
				homes.append(m)
		for n in int(arg.get("spots", "2")):
			seed(hash(id) + n)
			var at: Vector3 = sp.call("_ground_point", homes[n % homes.size()], 900 + n * 17 + absi(hash(id)) % 97)
			var pony: Node3D = PonyScene.instantiate()
			pony.position = at + Vector3(0, 0.1, 0)
			ranch.add_child(pony)
			pony.call("setup", data)
			pony.set(&"scene_hold", true)
			player.global_position = at + Vector3(8, 0.2, 3)
			await physics_frame
			await physics_frame
			var probe: Node3D = _game(id, pony, player, rnl)
			# (The trees round about are listed once a game: not what is measured.)
			probe.call("under_tree", at)
			var t0 := Time.get_ticks_usec()
			var mid: Vector3 = probe.call("arena", 7.0)
			var a := (Time.get_ticks_usec() - t0) / 1000.0
			var spots := Vector3.ZERO
			t0 = Time.get_ticks_usec()
			for k in 6:
				spots += probe.call("open_spot", mid + Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0)) * 5.5, 0.9, 4.0) as Vector3
			var s := (Time.get_ticks_usec() - t0) / 1000.0
			probe.free()
			var g := _game(id, pony, player, rnl)
			await physics_frame
			g.call("begin")
			var ahead := 0.0
			var ticks := 0
			while g.has_method("survey"):
				t0 = Time.get_ticks_usec()
				var ok := bool(g.call("survey"))
				ahead = maxf(ahead, (Time.get_ticks_usec() - t0) / 1000.0)
				ticks += 1
				if ok:
					break
				await physics_frame
			t0 = Time.get_ticks_usec()
			g.call("_process_game", 1.0 / 60.0, 8.0)
			var tick := (Time.get_ticks_usec() - t0) / 1000.0
			print("COST %s %d arena %.1f spots %.1f tick %.1f worst_ahead %.1f/%d at %s %s %s" % [id, n, a, s, tick, ahead, ticks,
				mid.snapped(Vector3.ONE * 0.01), spots.snapped(Vector3.ONE * 0.01), (g.get(&"_arena_c") as Vector3).snapped(Vector3.ONE * 0.01)])
			var row := [a, s, tick, ahead]
			for i in 4:
				worst[i] = maxf(worst[i], row[i])
				sum[i] += row[i]
			played += 1
			g.free()
			pony.queue_free()
			await physics_frame
	print("COST_MAX arena %.1f spots %.1f tick %.1f ahead %.1f   mean %.1f %.1f %.1f %.1f" % (worst + sum.map(func(x: float) -> float: return x / played)))
	print("COST_DONE")
	quit(0)


func _game(id: StringName, pony: Node3D, player: Node3D, rnl: Node) -> Node3D:
	var g: Node3D = CharGames.make(id)
	g.set(&"pony", pony)
	g.set(&"player", player)
	g.set(&"world", rnl)
	rnl.add_child(g)
	return g
