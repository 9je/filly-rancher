extends SceneTree
## EVERY PONY'S GAME WHERE SHE REALLY STANDS (playtest 2026-12-21 N32, N40, N43, N44: "impossible"
## games that win every time on the harness's flat meadow). Boots the valley once, pauses it, and
## for each pony draws spots from her own zone as the spawner does and lets the game's bot play.
##   godot --headless --fixed-fps 60 --path game -s res://scenes/test/valley_games.gd
##     -- [--ponies=a,b] [--part=0/3] [--spots=2] [--limit=75] [--at=x,z]
##   VALLEY <pony> spot <n> (<x>,<z>) WON <s> misses <n> | LOST <where everything stood>
##   VALLEY_DONE <won> of <played>
const Boot := preload("res://scenes/test/ps_boot.gd")
const PonyScene := preload("res://actors/pony/pony.tscn")
const CharGames := preload("res://char_games/registry.gd")
const CharGame := preload("res://char_games/char_game.gd")
const LayersScript := preload("res://world/collision_layers.gd")

class BotPlayer extends CharacterBody3D:
	func play_once(_c: StringName) -> void:
		pass

var args := {}
var ranch: Node


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func _ids() -> Array[StringName]:
	var out: Array[StringName] = []
	if args.has("ponies"):
		for p in String(args["ponies"]).split(","):
			out.append(StringName(p))
	for f in DirAccess.get_files_at("res://char_games"):
		var id := f.get_basename()
		if args.has("ponies"):
			break
		if f.ends_with(".gd") and id not in ["char_game", "registry", "tumble_helper", "kerfuffle"]:
			out.append(StringName(id))
	if args.has("part"):
		var pt := String(args["part"]).split("/")
		var mine: Array[StringName] = []
		for i in out.size():
			if i % int(pt[1]) == int(pt[0]):
				mine.append(out[i])
		return mine
	return out


func _run() -> void:
	ranch = await Boot.boot(self)
	for c in root.get_children():
		if c.has_method("skip") and c.has_method("play"):
			c.call("skip")
	var sp: Node = ranch.get("spawner")
	# The herd and the townsfolk out of the way: one game at a time.
	for p: Node3D in sp.call("get_spawned"):
		sp.call("forget", p)
		p.queue_free()
	await process_frame
	paused = true
	PhysicsServer3D.set_active(true)
	var won := 0
	var played := 0
	for id in _ids():
		var data: PonyData = load("res://data/ponies/%s.tres" % id)
		if data == null:
			continue
		var homes: Array[Node3D] = []
		for m: Node3D in sp.call("get_markers"):
			if data.spawn_zones.is_empty() or StringName(m.get("zone_id")) in data.spawn_zones:
				homes.append(m)
		if homes.is_empty():
			print("VALLEY %s has no zone %s" % [id, data.spawn_zones])
			continue
		for n in int(args.get("spots", "2")):
			seed(hash(id) + n)
			var at: Vector3 = sp.call("_ground_point", homes[n % homes.size()], 900 + n * 17 + absi(hash(id)) % 97)
			# --at=x,z: round that one place instead.
			if args.has("at"):
				var xz := String(args["at"]).split_floats(",")
				at = ranch.call("_ground_point", Vector3(xz[0] + 1.5 * cos(n * 2.4) * minf(n, 1), 0, xz[1] + 1.5 * sin(n * 2.4) * minf(n, 1)))
			played += 1
			if await _play(id, data, at, n):
				won += 1
	print("VALLEY_DONE %d of %d" % [won, played])
	quit(0)


func _play(id: StringName, data: PonyData, at: Vector3, n: int) -> bool:
	var holder := Node3D.new()
	holder.process_mode = Node.PROCESS_MODE_ALWAYS
	ranch.add_child(holder)
	var pony: CharacterBody3D = PonyScene.instantiate()
	pony.collision_layer = LayersScript.PONY
	pony.collision_mask = LayersScript.PONY_WALKABLE
	pony.position = at + Vector3(0, 0.1, 0)
	holder.add_child(pony)
	pony.call("setup", data)
	pony.set(&"trust_engaged", true)
	pony.set(&"scene_hold", true)
	var player := BotPlayer.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.3
	cs.shape = cap
	cs.position.y = 0.66
	player.add_child(cs)
	player.collision_layer = LayersScript.PLAYER
	player.collision_mask = (ranch.get("player") as CharacterBody3D).collision_mask
	player.add_to_group(&"player")
	holder.add_child(player)
	var g: CharGame = CharGames.make(id)
	g.pony = pony
	g.player = player
	g.world = ranch.get("terrain") if not ranch.has_method("height_at") else ranch
	g.world = (ranch.get("hunt").get("encounters") as Node).get("world")
	holder.add_child(g)
	# You walk up from open ground a few metres off.
	var from := g.open_spot(at + Vector3(cos(n * 2.1), 0, sin(n * 2.1)) * 9.0, 1.0, 6.0)
	# From where you can see her: the first bearing put the bot inside a house (Bon Bon, 2026-12-22).
	for k in 12:
		if g.open_line(from, at):
			break
		var turn := n * 2.1 + (k + 1) * TAU / 12.0
		from = g.open_spot(at + Vector3(cos(turn), 0, sin(turn)) * 9.0, 1.0, 3.0)
	player.global_position = from + Vector3(0, 0.3, 0)
	var said := []
	g.say_fn = func(s: String) -> void: said.append(s)
	g.begin()
	var t := 0.0
	var dt := 1.0 / 60.0
	var since := 0.0
	var bumps := {}
	var was := Vector3.INF
	var stuck := 0.0
	var side := 1.0
	var side_t := 0.0
	var tries := 0
	var cam := Camera3D.new()
	holder.add_child(cam)
	cam.make_current()
	while t < float(args.get("limit", "50")) and not g.won:
		await physics_frame
		t += dt
		since += dt
		var b: Dictionary = g.bot(true)
		var to: Vector3 = b.get("to", Vector3.INF)
		if g.waiting():
			to = pony.global_position
		var v := Vector3.ZERO
		if to != Vector3.INF:
			var d := to - player.global_position
			d.y = 0.0
			if d.length() > 0.25:
				v = d.normalized() * minf(clampf(float(b.get("speed", 5.2)), 0.0, 5.2), d.length() / dt)
		# Up against a trunk or a wall she goes round it, as anyone would: a turn to one side for
		# a moment, the other side if that did not free her.
		# (Not on a ride: what carries her sets the pace.)
		if v.length() > 1.0 and not g.riding:
			if side_t > 0.0:
				side_t -= dt
				v = v.rotated(Vector3.UP, 1.35 * side)
			stuck = stuck + dt if player.global_position.distance_to(was) < v.length() * dt * 0.3 else maxf(0.0, stuck - dt)
			if stuck > 0.35:
				stuck = 0.0
				side = -side
				tries += 1
				side_t = minf(0.5 + 0.35 * tries, 3.5) * (0.7 + 0.6 * randf())
		was = player.global_position
		var vy := player.velocity.y - 9.8 * dt
		if bool(b.get("jump", false)) and player.is_on_floor():
			vy = sqrt(2.0 * 9.8 * 0.9)
		player.velocity = Vector3(v.x, vy, v.z)
		player.move_and_slide()
		for ci in player.get_slide_collision_count():
			var col := player.get_slide_collision(ci)
			if absf(col.get_normal().y) < 0.5 and col.get_collider() is Node:
				var nm := String((col.get_collider() as Node).get_path()).right(70)
				bumps[nm] = int(bumps.get(nm, 0)) + 1
		var look: Vector3 = b.get("look", pony.global_position)
		if look == Vector3.INF:
			look = pony.global_position
		cam.global_position = player.global_position + Vector3(0, 1.6, 0)
		if cam.global_position.distance_to(look) > 0.2:
			cam.look_at(look, Vector3.UP)
		if bool(b.get("act", false)) and since >= 0.3 and g.phase == &"play" and g.can_act():
			since = 0.0
			g.act()
		g._process_game(dt, CharGame.flat(player.global_position, pony.global_position))
	var ok := g.won
	if ok:
		print("VALLEY %s spot %d (%.0f,%.0f) WON %.0f s misses %d" % [id, n, at.x, at.z, t, g.misses])
	else:
		print("VALLEY %s spot %d (%.0f,%.0f) LOST misses %d player %s pony %s BUMPS %s" % [id, n, at.x, at.z,
			g.misses, player.global_position.snapped(Vector3.ONE * 0.1), pony.global_position.snapped(Vector3.ONE * 0.1), "%s bumps %s" % [g.bot(true), bumps]])
	cam.current = false
	holder.queue_free()
	await process_frame
	return ok
