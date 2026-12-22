extends SceneTree
## SEVERAL PONIES' GAMES, ONE BOOT: each game is set out on open ground in the real valley and
## played by its own bot, and photographed from behind the player (N25: "use real graphics").
##   gpu run: -s res://scenes/test/game_layouts_shot.gd -- --out=/abs/dir --ponies=lyra,maudpie
##     [--ts=2,9] (game seconds of the stills) [--at=x,z] [--side] (from beside the player) [--face] (the pony, from in front) [--forage] (the four wild food bushes)
## Writes <pony>_<n>.png. Prints LAYOUTS_DONE, or LAYOUTS_FAIL <why>.
const BootIntentScript := preload("res://world/boot_intent.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const CharGames := preload("res://char_games/registry.gd")
const CharGame := preload("res://char_games/char_game.gd")
const PonyScene := preload("res://actors/pony/pony.tscn")
const LayersScript := preload("res://world/collision_layers.gd")


class Ground extends Node3D:
	var terrain: Object
	func height_at(x: float, z: float) -> float:
		return float(terrain.call("height_at", x, z))


var out := ""
var ponies: PackedStringArray = []
var ts: Array[float] = [2.0, 9.0]
var at := Vector2.INF
var forage := false
var ranch: Node
var side := false
var face := false
var cam: Camera3D
var born := Time.get_ticks_msec()


func _process(_d: float) -> bool:
	if Time.get_ticks_msec() - born > 280000:
		print("LAYOUTS_FAIL watchdog")
		quit(1)
	return false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		var v := kv[1] if kv.size() > 1 else ""
		match kv[0]:
			"out": out = v
			"ponies": ponies = v.split(",", false)
			"forage": forage = true
			"side": side = true
			"face": face = true
			"at": at = Vector2(float(v.split(",")[0]), float(v.split(",")[1]))
			"ts":
				ts.clear()
				for x in v.split(","):
					ts.append(float(x))
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _skip() -> void:
	for c in root.get_children():
		if c.has_method("skip") and c.has_method("play"):
			c.call("skip")
	var lp: Node = ranch.get("letter_panel")
	if lp != null and bool(lp.call("is_open")):
		lp.call("close")
	paused = false


func _run() -> void:
	root.get_window().size = Vector2i(1280, 720)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	for i in 1500:
		await process_frame
		ranch = current_scene
		if ranch != null and bool(ranch.get("boot_done")) and i > 30:
			break
	if ranch == null or ranch.get("terrain") == null:
		print("LAYOUTS_FAIL no ranch")
		quit(1)
		return
	var cs: Node = ranch.get("creation_screen")
	if cs != null and bool(cs.call("is_open")):
		cs.call("confirm")
	var story: Object = ranch.call("get_story")
	if story != null:
		story.call("set_flag", "arrival_flyover")
	for i in 20:
		await process_frame
	_skip()
	var ws: Object = ranch.call("get_world_state")
	ws.call("set_elapsed", 60.0 + float(WorldStateScript.PHASE_SECONDS[0]))
	ws.call("pin", 1, WorldStateScript.Weather.CLEAR)
	# The sky eases into the hour.
	for i in 260:
		await process_frame
		_skip()
	var ui: Array[Node] = ranch.find_children("*", "CanvasLayer", true, false)
	for c: CanvasLayer in ui:
		c.visible = false
	for c in root.get_children():
		if c is CanvasLayer:
			c.visible = false
	cam = Camera3D.new()
	cam.fov = 60
	ranch.add_child(cam)
	var ground := Ground.new()
	ground.terrain = ranch.get("terrain")
	ranch.add_child(ground)
	var player: Node3D = ranch.get("player")
	player.set_physics_process(false)
	player.set_process(false)
	for p: Node in ranch.find_children("*", "CharacterBody3D", true, false):
		if p != player:
			(p as Node3D).visible = false
			(p as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
			(p as CharacterBody3D).collision_layer = 0
	if forage:
		await _forage()
	if at == Vector2.INF:
		at = _meadow(ground)
	for pid in ponies:
		await _one(StringName(pid), ground, player)
	print("LAYOUTS_DONE")
	quit(0)


func _shoot(tag: String) -> void:
	for i in 2:
		cam.current = true
		await process_frame
	root.get_texture().get_image().save_png(out.path_join(tag + ".png"))
	print("LAYOUTS shot ", tag)


## The flattest clear ground 13 m round, off the paths' middle.
func _meadow(ground: Node3D) -> Vector2:
	var space := (ranch as Node3D).get_world_3d().direct_space_state
	var sh := SphereShape3D.new()
	sh.radius = 5.0
	var best := Vector2.ZERO
	var best_s := INF
	for gx in range(-14, 15):
		for gz in range(-14, 8):  # (Not the race track: it lies over the ground.)
			var c := Vector2(gx, gz) * 7.0
			var h: float = ground.call("height_at", c.x, c.y)
			var bad := 0.0
			for k in 13:
				var q := c + (Vector2.from_angle(TAU * k / 12.0) * 9.0 if k < 12 else Vector2.ZERO)
				var hq: float = ground.call("height_at", q.x, q.y)
				bad += absf(hq - h)
				var pq := PhysicsShapeQueryParameters3D.new()
				pq.shape = sh
				pq.transform = Transform3D(Basis(), Vector3(q.x, hq + 6.2, q.y))
				pq.collision_mask = 3
				bad += 6.0 * space.intersect_shape(pq, 4).size()
			if bad < best_s:
				best_s = bad
				best = c
	print("LAYOUTS meadow ", best, " roughness ", snappedf(best_s, 0.1))
	return best


func _forage() -> void:
	var f: Node3D = null
	for n in ranch.find_children("*", "", true, false):
		if n is Forage:
			f = n
	if f == null:
		print("LAYOUTS_FAIL no wild food")
		return
	f.set_process(false)
	for i in 4:
		var s: Vector3 = f.get("spots")[i]
		cam.global_position = s + Vector3(1.6, 1.7, 2.2)
		cam.look_at(s + Vector3(0, 0.5, 0))
		for k in 5:
			await process_frame
		await _shoot("forage_%d" % i)


func _one(pid: StringName, ground: Node3D, player: Node3D) -> void:
	var home := Vector3(at.x, ground.call("height_at", at.x, at.y), at.y)
	var pony: Node3D = PonyScene.instantiate()
	pony.position = home + Vector3(0, 0.1, 0)
	ranch.add_child(pony)
	pony.call("setup", load("res://data/ponies/%s.tres" % pid))
	pony.set(&"trust_engaged", true)
	pony.set(&"scene_hold", true)
	player.global_position = Vector3(at.x + 9.0, ground.call("height_at", at.x + 9.0, at.y), at.y)
	await physics_frame
	await physics_frame
	var game: CharGame = CharGames.make(pid)
	game.pony = pony
	game.player = player
	game.world = ground
	ranch.add_child(game)
	game.begin()
	var t := 0.0
	var left := ts.duplicate()
	var n := 0
	var look := home
	while not left.is_empty() and t < 60.0:
		await physics_frame
		_skip()
		var dt := 1.0 / 60.0
		t += dt
		var b: Dictionary = game.bot(true) if game.phase == &"play" else {}
		var to: Vector3 = b.get("to", Vector3.INF)
		if to != Vector3.INF:
			var d := to - player.global_position
			d.y = 0.0
			if d.length() > 0.2:
				var p := player.global_position + d.limit_length(5.0 * dt)
				p.y = ground.call("height_at", p.x, p.z)
				player.global_position = p
				(player.get("visuals") as Node3D).rotation.y = atan2(-d.x, -d.z)
		if bool(b.get("act", false)) and game.can_act():
			game.act()
		game._process_game(dt, CharGame.flat(player.global_position, pony.global_position))
		if t >= left[0]:
			left.pop_front()
			n += 1
			# Over the player's shoulder at the middle of the game.
			look = game._arena_c if game._arena_c != Vector3.INF else pony.global_position
			var back := player.global_position - look
			back.y = 0.0
			back = back.normalized() if back.length() > 0.5 else Vector3.RIGHT
			var eye := player.global_position + back * 2.4 + back.cross(Vector3.UP) * 2.6
			if eye.distance_to(look) > 13.0:
				eye = look + (eye - look).normalized() * 13.0
			eye.y = maxf(ground.call("height_at", eye.x, eye.z), look.y) + 3.4
			cam.global_position = eye
			cam.look_at(look + Vector3(0, 0.9, 0))
			if side:
				# From beside the player, close: what she carries and what falls by her.
				var s := player.global_position + back.cross(Vector3.UP) * 4.6 - back * 2.2
				s.y = player.global_position.y + 2.1
				cam.global_position = s
				cam.look_at(player.global_position + Vector3(0, 1.4, 0) - back * 0.5)
			if face:
				var f := game.way_of(pony)
				var e := pony.global_position + f * 3.4 + f.cross(Vector3.UP) * 1.6
				cam.global_position = Vector3(e.x, pony.global_position.y + 1.8, e.z)
				cam.look_at(pony.global_position + Vector3(0, 1.1, 0))
			await _shoot("%s_%d" % [pid, n])
	game.queue_free()
	pony.queue_free()
	await process_frame
