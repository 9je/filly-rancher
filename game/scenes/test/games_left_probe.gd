extends SceneTree
## EVERY PONY'S GAME, LEFT IN THE MIDDLE OF EVERY PART OF IT (2026-12-30). Flat meadow, her real body, your real one, the game's
## own bot. No ranch: what is asked here is what a game leaves behind it when it is taken away, and whether it goes on after
## a stop.
##   tools/quiet.sh tools/bin/godot --headless --audio-driver Dummy --fixed-fps 60 --path game -s res://scenes/test/games_left_probe.gd
##     -- [--ponies=a,b] [--part=0/2] [--how=left,stop,lose,first] [--tier=2] [--trace=1]
## left: put away as encounters.gd does it (you walked off, every other time SHE is gone: night, a load, a story), 0.3 s into each
##   part in turn, and once in her ending. LEFT BAD <pony> <turn> <part>: what is not as it was before she began.
## stop: nothing ticks it for 2.6 s in each part (a film, the menu, your bed), and then it must still be won. STOP BAD ...
## lose: played well as far as the second part, then badly for half a minute of it, then left alone in it for as long, then well: it
##   must have missed, not been won, and be won in the end. LOSE BAD ...
## first (with --as-seen; one process for a handful of games, three times over: tools/first_ticks.py): played well to her last
##   bow, and every tick that took over --over ms (6) told with what it was made of. FIRST <pony> <turn> <ms> [part] parts
## seen: played well to the end, and three times a tenth of a second rays go from the lens that is on (the game's own, or one
##   behind you as yours is) to you, to her and to what is to be looked at. SEEN BAD <pony> <turn> <who>: hidden by the game's own
##   things for more than --most seconds (1) of play, and by which.
const PonyScene := preload("res://actors/pony/pony.tscn")
const PlayerScene := preload("res://actors/player/player.tscn")
const CharGames := preload("res://char_games/registry.gd")
const CharGame := preload("res://char_games/char_game.gd")
const Harness := preload("res://scenes/test/char_game_harness.gd")
const PARTS: Array[StringName] = [&"part_now", &"_mode", &"stage", &"sub", &"st", &"state", &"stand", &"kind", &"g_state", &"big", &"geode_st"]

class Rig extends Node3D:
	var back := 0.0
	var sky := false
	## What a game turned your camera to in this tick, or INF.
	var turned_to := Vector3.INF
	func frame_point(a: Vector3, _s: float) -> void: turned_to = a
	func stand_back(m: float) -> void: back = m
	func set_sky_look(on: bool) -> void: sky = on
	func reset_look(_y: float) -> void: pass
	func add_trauma(_a: float) -> void: pass

var args := {}
var world: Node3D
var rig: Rig
var cam: Camera3D
var player: CharacterBody3D
var pony: CharacterBody3D
var game: CharGame
var bad := 0
var _pressed := false
var _since := 0.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func _ids() -> Array[StringName]:
	var out: Array[StringName] = []
	if args.has("ponies"):
		for p in String(args.ponies).split(","):
			out.append(StringName(p))
		return out
	for f in DirAccess.get_files_at("res://char_games"):
		if f.ends_with(".gd") and f.get_basename() not in ["char_game", "registry", "tumble_helper", "kerfuffle", "pinkamena"]:
			out.append(StringName(f.get_basename()))
	var pt := String(args.get("part", "0/1")).split("/")
	return out.filter(func(i: StringName) -> bool: return out.find(i) % int(pt[1]) == int(pt[0]))


func _run() -> void:
	# (Headless the window is square: a picture as wide as yours.)
	root.size = Vector2i(1280, 720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	world = Harness.HarnessWorld.new()
	root.add_child(world)
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	cs.shape = box
	cs.position.y = -0.5
	ground.add_child(cs)
	world.add_child(ground)
	player = PlayerScene.instantiate()
	world.add_child(player)
	player.set_physics_process(false)
	rig = Rig.new()
	world.add_child(rig)
	cam = Camera3D.new()
	rig.add_child(cam)
	cam.make_current()
	var how := String(args.get("how", "left,stop")).split(",")
	for id in _ids():
		var turns := 2 if "_last_turn" in _script(id) else 1
		if "ask_seed" in _script(id):
			turns = 3
		for turn in turns:
			if "seen" in how:
				await _seen(id, turn)
				continue
			if "first" in how:
				await _first(id, turn)
				continue
			if "lose" in how:
				await _lose(id, turn)
			if "stop" in how:
				await _stop(id, turn)
			if "left" in how:
				var k := 0
				while k < 40 and await _left(id, turn, k):
					k += 1
				print("LEFT %s turn %d: %d places" % [id, turn, k])
	print("LEFT_DONE bad=%d" % bad)
	quit()


func _script(id: StringName) -> GDScript:
	return load("res://char_games/%s.gd" % id)


## --keys: with your own legs, on the keys, by what the picture shows (Vinyl's record, Night Light's swing and Cloudchaser's
## ball push you about themselves: set each frame, your speed was never theirs to push, and nobody got to the end).
var _tap := 0.0

func _press(v: Vector3, jump: bool, delta: float) -> void:
	var f := -root.get_camera_3d().global_basis.z
	var mv := (v / 5.2).limit_length(1.0).rotated(Vector3.UP, -atan2(-f.x, -f.z))
	for pair: Array in [[&"move_forward", -mv.z], [&"move_back", mv.z], [&"move_left", -mv.x], [&"move_right", mv.x]]:
		if float(pair[1]) > 0.08:
			Input.action_press(pair[0], float(pair[1]))
		else:
			Input.action_release(pair[0])
	_tap -= delta
	if jump and _tap <= 0.0:
		_tap = 0.3
		Input.action_press(&"jump")
	elif _tap < 0.2:
		Input.action_release(&"jump")


func _begin(id: StringName, turn: int) -> void:
	for k: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right", &"jump"]:
		Input.action_release(k)
	player.set_physics_process(args.has("keys"))
	player.call("let_go")
	player.global_position = Vector3(0, 0.05, 8)
	player.velocity = Vector3.ZERO
	if not is_instance_valid(pony):
		pony = PonyScene.instantiate()
		pony.position = Vector3(0, 0, -4)
		world.add_child(pony)
		pony.call("setup", load("res://data/ponies/%s.tres" % id))
	pony.global_position = Vector3(0, 0, -4)
	pony.set(&"trust_engaged", true)
	pony.set(&"scene_hold", true)


func _game(id: StringName, turn: int, over := INF) -> void:
	var from := Time.get_ticks_usec()
	game = CharGames.make(id)
	game.pony = pony
	game.player = player
	game.world = world
	game.rig = rig
	game.tier = int(args.get("tier", "1"))
	var s := _script(id)
	if "ask_seed" in s:
		s.set(&"ask_seed", turn)
	if "_last_turn" in s:
		s.set(&"_last_turn", 1 - turn)
	world.add_child(game)
	game.begin()
	if Time.get_ticks_usec() - from > over * 1000.0:
		print("FIRST %s %d %.1f at 0.0 [begin] %s" % [id, turn, (Time.get_ticks_usec() - from) / 1000.0, BootClock.take()])
	# (As the host does: the ground a little at a time, before the game runs.)
	while not game.survey():
		await process_frame
	_pressed = false


func _part() -> String:
	var out := String(game.phase) + (" won" if game.won else "")
	for k in PARTS:
		if k in game:
			out += " " + str(game.get(k))
	return out


var _yaw := 0.0
var _well := true


## What her game alone took of the last _tick(): act() and all.
var _took := 0.0


func _tick(delta: float) -> void:
	_took = 0.0
	if not game.won:
		var b: Dictionary = game.bot(_well)
		var to: Vector3 = b.get("to", Vector3.INF)
		if game.waiting():
			to = pony.global_position
		var v := Vector3.ZERO
		if to != Vector3.INF:
			var d := (to - player.global_position) * Vector3(1, 0, 1)
			if d.length() > 0.25:
				v = d.normalized() * minf(clampf(float(b.get("speed", 5.2)), 0.0, 5.2), d.length() / delta)
				_yaw = atan2(-d.x, -d.z)
		if args.has("keys"):
			_press(v, bool(b.get("jump", false)), delta)
		var vy := player.velocity.y - 9.8 * delta
		if bool(b.get("jump", false)) and player.is_on_floor():
			vy = sqrt(2.0 * 9.8 * 0.9)
		if not args.has("keys"):
			player.velocity = Vector3(v.x, vy, v.z)
			player.move_and_slide()
		var inter := bool(b.get("act", false)) and game.phase == &"play"
		_since += delta
		if inter and (not _pressed or _since > 0.3) and game.can_act():
			_since = 0.0
			var act_from := Time.get_ticks_usec()
			game.act()
			_took += (Time.get_ticks_usec() - act_from) / 1000.0
		_pressed = inter
		var look: Vector3 = b.get("look", Vector3.INF)
		var p := player.global_position
		if look != Vector3.INF and CharGame.flat(look, p) > 0.1:
			cam.global_position = p + Vector3(0, 1.6, 0) - ((look - p) * Vector3(1, 0, 1)).normalized() * 3.0
			cam.look_at(look, Vector3.UP)
		else:
			var back := Vector3(sin(_yaw), 0, cos(_yaw))
			cam.global_position = p + back * 5.0 + Vector3(0, 2.6, 0)
			cam.look_at(p + Vector3(0, 1.0, 0) - back * 3.0, Vector3.UP)
	var from := Time.get_ticks_usec()
	if game.won:
		game.outro_step(delta)
	else:
		game._process_game(delta, CharGame.flat(player.global_position, pony.global_position))
	_took += (Time.get_ticks_usec() - from) / 1000.0


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## All that a game may have touched, one line each.
func _how(who: Node3D) -> Dictionary:
	var out := {}
	if who == null or not is_instance_valid(who):
		return out
	var v := who.get(&"visuals") as Node3D
	out["seen"] = who.visible and v.visible
	out["mode"] = who.process_mode
	out["layer"] = (who as CollisionObject3D).collision_layer
	out["up"] = snappedf(v.position.y, 0.1)
	out["tip"] = (v.rotation * Vector3(1, 0, 1)).snapped(Vector3.ONE * 0.1)
	out["size"] = v.scale.snapped(Vector3.ONE * 0.05)
	out["over"] = who.global_position.y > 0.3
	var hid := []
	var worn := []
	for m: Node in v.find_children("*", "", true, false):
		if m is GeometryInstance3D:
			var k: Variant = (m as GeometryInstance3D).get_instance_shader_parameter(&"dither_fade")
			if not (m as Node3D).visible or (m as GeometryInstance3D).transparency > 0.05 or k != null and float(k) < 0.95:
				hid.append(String(m.name))
		if m is BoneAttachment3D:
			worn.append(String(m.name) + " " + ",".join(m.get_children().map(func(c: Node) -> String: return String(c.name)).filter(func(x: String) -> bool: return x != "HornGlow")))
	hid.sort()
	# (The glow of a horn that has been used once, put out again: that is how it is kept. So is HornGlow.)
	hid = hid.filter(func(x: Variant) -> bool: return not "Aura" in str(x))
	worn = worn.filter(func(x: String) -> bool: return not x.begins_with("MagicHorn"))
	worn.sort()
	out["hidden"] = hid
	out["worn"] = worn
	if who == player:
		out["carried"] = player.get(&"carried")
		out["speed"] = player.get(&"speed_mult")
		out["flip"] = player.get(&"flip")
		out["pose"] = player.get(&"carried_pose")
	else:
		out["pose"] = who.get(&"scene_pose")
	return out


func _round() -> Dictionary:
	var kids := []
	for n in world.get_children():
		if n != game and n != pony and not n.is_queued_for_deletion():
			kids.append(String(n.name).rstrip("0123456789@"))
	kids.sort()
	var loud := []
	for i in AudioServer.bus_count:
		loud.append([snappedf(AudioServer.get_bus_volume_db(i), 0.5), AudioServer.is_bus_mute(i), AudioServer.get_bus_effect_count(i)])
	return {"back": rig.back, "sky": rig.sky, "cam": cam.current, "time": Engine.time_scale, "kids": kids, "loud": loud,
		"sky_games": get_nodes_in_group(&"sky_games").size(), "paused": paused}


func _differs(what: String, was: Dictionary, now: Dictionary) -> String:
	var out := ""
	for k: String in was:
		if str(was[k]) != str(now.get(k)):
			out += " %s.%s was %s is %s;" % [what, k, was[k], now.get(k)]
	return out


## False: there is no k-th part.
func _left(id: StringName, turn: int, k: int) -> bool:
	_begin(id, turn)
	await _frames(20)
	var hers := _how(pony)
	var yours := _how(player)
	var about := _round()
	await _game(id, turn)
	var seen := {}
	var at := -1.0
	var t := 0.0
	var part := ""
	var clock := 0.0
	while clock < 140.0:
		await process_frame
		clock += 1.0 / 60.0
		_tick(1.0 / 60.0)
		var p := _part()
		if not seen.has(p):
			if seen.size() == k:
				part = p
				at = clock
			seen[p] = true
		if at >= 0.0 and clock >= at + 0.3:
			break
		if game.won:
			t += 1.0 / 60.0
			if t > game.outro_seconds():
				break
	var over := at < 0.0
	if over and clock >= 139.0:
		bad += 1
		print("LEFT BAD %s turn %d: never won, in %s" % [id, turn, _part()])
	var she_goes := k % 2 == 1
	var up := player.global_position.y
	if she_goes:
		pony.queue_free()
		await process_frame
	game.queue_free()
	await _frames(3)
	if is_instance_valid(pony):
		pony.set(&"scene_hold", false)
		pony.set(&"scene_pose", &"")
		pony.set(&"trust_engaged", false)
	var g := 0.0
	for i in 150:
		player.velocity = Vector3(0, player.velocity.y - 9.8 / 60.0, 0)
		player.move_and_slide()
		await process_frame
	var why := _differs("you", yours, _how(player)) + _differs("round", about, _round())
	if is_instance_valid(pony):
		why += _differs("her", hers, _how(pony))
	if why != "":
		bad += 1
		print("LEFT BAD %s turn %d %s [%s]%s" % [id, turn, "she goes" if she_goes else "you go", part, why])
	elif args.has("trace"):
		print("left %s turn %d [%s] up %.1f" % [id, turn, part, up])
	if is_instance_valid(pony):
		pony.queue_free()
	pony = null
	await _frames(2)
	return not over


var _told_prof := false
var _letters: Font


func _first(id: StringName, turn: int) -> void:
	const Reader := preload("res://systems/reader.gd")
	seed(7)
	BootClock.on = true
	var over := float(args.get("over", "6"))
	_begin(id, turn)
	if not _told_prof:
		_told_prof = true
		# What the ranch has done by the time you can walk (ranch.gd _ready()).
		(load("res://systems/pictures.gd") as GDScript).call("ahead", (load("res://world/ground_cue.gd") as GDScript).call("pictures"))
		CharGames.keep_all()
		(load("res://world/open_ground.gd") as GDScript).call("ready")
		_letters = MenuStyle.title_font()
		var spike: Node3D = SpikeActor.new()
		root.add_child(spike)
		spike.global_position = Vector3(300, 0, 300)
		for i in 200:
			await process_frame
			OS.delay_usec(16000)
		print("BOOK opens")  # (tools/frame_profile.py waits for this.)
	await _frames(60)
	BootClock.take()
	var from := 0
	await _game(id, turn, over)
	var t := 0.0
	var clock := 0.0
	var worst := 0.0
	while clock < 140.0 and (not game.won or t < game.outro_seconds()):
		await process_frame
		from = Time.get_ticks_usec()
		clock += 1.0 / 60.0
		var was := _part()
		_tick(1.0 / 60.0)
		worst = maxf(worst, _took)
		var of := BootClock.take()
		if _took > over:
			print("FIRST %s %d %.1f at %.1f [%s > %s] %s" % [id, turn, _took, clock, was, _part(), of])
		if game.won:
			t += 1.0 / 60.0
		# (What is on a worker gets the time it would have had.)
		if Reader._busy() > 0 or not Reader._line.is_empty():
			OS.delay_usec(maxi(0, 16600 - (Time.get_ticks_usec() - from)))
	print("FIRST_WORST %s %d %.1f %s" % [id, turn, worst, "won" if game.won else "not won in " + _part()])
	game.queue_free()
	pony.queue_free()
	pony = null
	await _frames(5)


func _lose(id: StringName, turn: int) -> void:
	_begin(id, turn)
	await _frames(5)
	await _game(id, turn)
	var first := ""
	var bad_from := -1.0
	var clock := 0.0
	var had := 0
	while clock < 300.0 and not game.won:
		await process_frame
		clock += 1.0 / 60.0
		if bad_from >= 0.0 and clock > bad_from + 30.0 and clock < bad_from + 60.0:
			# (Nobody at the keys.)
			player.velocity = Vector3(0, player.velocity.y - 0.16, 0)
			player.move_and_slide()
			game._process_game(1.0 / 60.0, CharGame.flat(player.global_position, pony.global_position))
		else:
			_well = bad_from < 0.0 or clock > bad_from + 60.0
			_tick(1.0 / 60.0)
		if game.phase == &"play" and "part_now" in game:
			first = String(game.part_now) if first == "" else first
			if bad_from < 0.0 and String(game.part_now) != first:
				bad_from = clock + 2.5
				had = game.misses
		if bad_from >= 0.0 and absf(clock - bad_from - 60.0) < 0.009:
			print("LOSE %s turn %d: %d misses in a minute of it, eased %s" % [id, turn, game.misses - had, game.eased])
			if game.misses == had:
				bad += 1
				print("LOSE BAD %s turn %d: nothing missed" % [id, turn])
		if args.has("trace") and bad_from >= 0.0 and clock > bad_from + 60.0 and int(clock / 2.0) != int((clock - 1.0 / 60.0) / 2.0) and clock < bad_from + 120.0:
			print("lose %s %.0f s [%s] misses %d you %s she %s bot %s" % [id, clock, _part(), game.misses, player.global_position.snapped(Vector3.ONE * 0.1),
				pony.global_position.snapped(Vector3.ONE * 0.1), game.bot(true)])
		if game.won and bad_from >= 0.0 and clock < bad_from + 60.0:
			bad += 1
			print("LOSE BAD %s turn %d: won in %s by one who does it wrong" % [id, turn, _part()])
	_well = true
	if not game.won:
		bad += 1
		print("LOSE BAD %s turn %d: not won after it, in [%s]" % [id, turn, _part()])
	else:
		print("LOSE %s turn %d won at %.0f s, misses %d" % [id, turn, clock, game.misses])
	game.queue_free()
	pony.queue_free()
	pony = null
	await _frames(3)


func _stop(id: StringName, turn: int) -> void:
	_begin(id, turn)
	await _frames(5)
	await _game(id, turn)
	var seen := {}
	var clock := 0.0
	var at := -1.0
	var stops := 0
	while clock < 260.0 and not game.won:
		await process_frame
		clock += 1.0 / 60.0
		_tick(1.0 / 60.0)
		var p := _part()
		if not seen.has(p):
			seen[p] = true
			if at < 0.0:
				at = clock + 0.3
		if at >= 0.0 and clock >= at and not game.won:
			at = -1.0
			stops += 1
			if args.has("trace"):
				print("stop %s [%s]" % [id, p])
			for i in 156:
				if i == 90:
					player.call("let_go")
				await process_frame
	if not game.won:
		bad += 1
		print("STOP BAD %s turn %d: not won in %.0f s, %d stops, misses %d, in [%s] you %s she %s" % [id, turn, clock, stops, game.misses, _part(),
			player.global_position.snapped(Vector3.ONE * 0.1), pony.global_position.snapped(Vector3.ONE * 0.1)])
	else:
		print("STOP %s turn %d won at %.0f s, %d stops, misses %d" % [id, turn, clock, stops, game.misses])
	game.queue_free()
	pony.queue_free()
	pony = null
	await _frames(3)


# --- can you see it --------------------------------------------------------------------------------------------------

## What a game may call the thing it is all about.
const MATTERS: Array[StringName] = [&"ball", &"goal", &"basket", &"rocket", &"kite", &"sheet", &"target", &"cart", &"tub"]
const SEEN_EVERY := 2
## Looked into, and as it should be (2026-12-31): these are told as FINE.
const FINE := {
	"vinylscratch her": "behind her speakers, seen from far out at the side of the record; it is the pads you watch",
	"flitter her": "in the waterspout she is shot up by", "flitter look": "the spout is what you run round",
	"applebloom look": "the bow hangs on its bough", "applebloom you": "round the trunk", "applebloom her": "round the trunk",
	"applejack you": "round the trunk", "applejack her": "round the trunk", "applejack basket": "behind the tub it is tipped in",
	"berrypunch look": "the bubble is what you wait for", "berrypunch her": "the bubble goes up between you",
	"carrottop look": "it is the carrot itself", "carrottop her": "she is under a carrot top",
	"derpyhooves you": "the parcel on your back is bigger than you: the joke", "pokeypierce her": "the balloon he is after",
	"cloudchaser you": "it hovers, and you only watch", "cloudchaser her": "the ball of cloud, by the end as big as a house", "cloudchaser look": "the ball you push stands before what you push it at", "caramel look": "hens behind hens",
	"caramel her": "round the coop's corner", "sunsetshimmer you": "a wood of mirrors", "sunsetshimmer look": "a wood of mirrors",
	"rarity you out": "the picture is of her, whining",
	"drwhooves her": "round the machine", "redheart her": "the bottle she holds up",
}
## Even so, no longer than this (Vinyl's bot plays on for ever here).
const FINE_MOST := 6.5
var _tris := {}


## The game's own things that could stand before something: [mesh, triangles, its name].
func _own_things() -> Array:
	var out := []
	for mi: MeshInstance3D in game.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.transparency > 0.4 or mi.get_node_or_null(mi.skeleton) is Skeleton3D:
			continue
		var m := mi.get_active_material(0)
		if m is BaseMaterial3D and (m as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		if m is ShaderMaterial and (m as ShaderMaterial).shader != null and _glassy((m as ShaderMaterial).shader):
			continue
		var big := mi.global_transform * mi.get_aabb()
		if big.size.length() < 0.35 or absf(mi.global_basis.determinant()) < 1e-7:
			continue
		if not _tris.has(mi.mesh):
			_tris[mi.mesh] = mi.mesh.generate_triangle_mesh()
		if _tris[mi.mesh] != null:
			out.append([mi, _tris[mi.mesh], big])
	return out


## Seen through: anything that sets its alpha and does not cut by it.
var _glass := {}


func _glassy(sh: Shader) -> bool:
	if not _glass.has(sh):
		var code := sh.code
		_glass[sh] = "blend_add" in code or RegEx.create_from_string("\\bALPHA\\s*[*]?=").search(code) != null and not "ALPHA_SCISSOR" in code
	return _glass[sh]


## Where she is drawn (on a spout, in a swing), not where she is kept.
func _drawn_at(it: Node3D) -> Vector3:
	var v: Variant = it.get(&"visuals") if it == pony or it == player else null
	return (v as Node3D).global_position if v is Node3D else it.global_position


## Your own camera, near enough: behind you, turned by the game (frame_point) or by you to what you are after, no faster than a
## hand turns it.
var _lens_yaw := 0.0


func _behind_you(delta: float, eyes: Vector3) -> void:
	var p := _drawn_at(player)
	var to := rig.turned_to if rig.turned_to != Vector3.INF else eyes
	rig.turned_to = Vector3.INF
	var want := _yaw
	if to != Vector3.INF and CharGame.flat(to, p) > 0.4:
		want = atan2(p.x - to.x, p.z - to.z)
	_lens_yaw = rotate_toward(_lens_yaw, want, delta * maxf(1.0, absf(angle_difference(_lens_yaw, want)) * 4.0))
	var back := Vector3(sin(_lens_yaw), 0, cos(_lens_yaw))
	cam.global_position = p + back * (4.6 + rig.back) + Vector3(0, 2.2 + rig.back * 0.35, 0)
	cam.look_at(p + Vector3(0, 1.1, 0) - back * 3.0, Vector3.UP)
	_pulled_in()


## Your own camera comes nearer when something solid is behind you (actors/player/camera_rig.gd).
func _pulled_in() -> void:
	var head := _drawn_at(player) + Vector3(0, 1.2, 0)
	var q := PhysicsRayQueryParameters3D.create(head, cam.global_position, 1 | CollisionLayers.CANOPY)
	q.exclude = [player.get_rid(), pony.get_rid()]
	var hit := world.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		cam.global_position = head.lerp(hit.position, 0.9)


## What of its own stands between: a name, or "".
func _before(things: Array, from: Vector3, to: Vector3, but: Node3D) -> String:
	var d := from.distance_to(to)
	if d < 1.2:
		return ""
	to = from.lerp(to, (d - 0.55) / d)
	for th: Array in things:
		var mi: MeshInstance3D = th[0]
		if but != null and (mi == but or but.is_ancestor_of(mi)) or not (th[2] as AABB).intersects_segment(from, to):
			continue
		var inv := mi.global_transform.affine_inverse()
		if not (th[1] as TriangleMesh).intersect_segment(inv * from, inv * to).is_empty():
			var n: Node = mi
			while n.get_parent() != game and n.scene_file_path == "":
				n = n.get_parent()
			return n.scene_file_path.get_file().get_basename() if n.scene_file_path != "" else String(n.name).rstrip("0123456789@") + " " + str(mi.mesh.get_class()) + " " + str(mi.get_active_material(0).resource_name if mi.get_active_material(0) != null else "")
	return ""


func _seen(id: StringName, turn: int) -> void:
	seed(7)
	_begin(id, turn)
	await _frames(30)
	await _game(id, turn)
	var hid := {}
	var clock := 0.0
	var n := 0
	while clock < 260.0 and not game.won:
		await process_frame
		clock += 1.0 / 60.0
		_tick(1.0 / 60.0)
		var b: Dictionary = game.bot(true) if game.phase == &"play" and not game.won else {}
		_behind_you(1.0 / 60.0, b.get("eyes", b.get("look", Vector3.INF)))
		if args.has("trace") and n % 600 == 0:
			print("seen %s %.0f s [%s] you %s going %s for %s misses %d" % [id, clock, _part(), player.global_position.snapped(Vector3.ONE * 0.1), player.velocity.snapped(Vector3.ONE * 0.1), b, game.misses])
		n += 1
		if n % SEEN_EVERY != 0 or game.phase != &"play" or game.won:
			continue
		var lens := root.get_camera_3d()
		if lens == null:
			continue
		var from := lens.global_position
		var things := _own_things()
		# [who, the points of it (all hidden is hidden), itself]
		var who := [["you", [Vector3(0, 0.6, 0), Vector3(0, 1.3, 0), Vector3(0, 1.75, 0)], player], ["her", [Vector3(0, 0.6, 0), Vector3(0, 1.3, 0), Vector3(0, 1.75, 0)], pony]]
		for k in MATTERS:
			var v: Variant = game.get(k) if k in game else null
			if v is Node3D and is_instance_valid(v) and (v as Node3D).is_visible_in_tree():
				who.append([String(k), [Vector3.ZERO, Vector3(0, 0.5, 0)], v])
		var look: Vector3 = b.get("look", b.get("eyes", Vector3.INF))
		if look != Vector3.INF:
			who.append(["look", [look + Vector3(0, 0.4, 0), look + Vector3(0, 1.0, 0)], null])
		# Half out of a picture the game itself has framed, while it is you who runs, is not seen either.
		var go: Vector3 = b.get("to", Vector3.INF)
		if lens != cam and player.is_visible_in_tree() and go != Vector3.INF and CharGame.flat(go, player.global_position) > 0.5:
			var see := lens.unproject_position(_drawn_at(player) + Vector3(0, 0.9, 0)) / root.get_visible_rect().size
			if lens.is_position_behind(_drawn_at(player)) or see.x < 0.05 or see.x > 0.95 or see.y < 0.05 or see.y > 0.93:
				if not hid.has("you out"):
					hid["you out"] = {"t": 0.0, "by": {}, "in": {}}
				hid["you out"].t += SEEN_EVERY / 60.0
				var pt := _part().left(40)
				hid["you out"]["in"][pt] = snappedf(float(hid["you out"]["in"].get(pt, 0.0)) + SEEN_EVERY / 60.0, 0.01)
		for w: Array in who:
			var it: Node3D = w[2]
			if it != null and not it.is_visible_in_tree():
				continue
			var by := ""
			for off: Vector3 in w[1]:
				var at := off if it == null else _drawn_at(it) + off
				if not lens.is_position_in_frustum(at):
					by = ""
					break
				by = _before(things, from, at, it)
				if by == "":
					break
			if by != "":
				var key := "%s%s" % [w[0], "" if lens == cam else " (its lens)"]
				if not hid.has(key):
					hid[key] = {"t": 0.0, "by": {}, "in": {}}
				hid[key].t += SEEN_EVERY / 60.0
				hid[key].by[by] = snappedf(float(hid[key].by.get(by, 0.0)) + SEEN_EVERY / 60.0, 0.01)
				var p := _part().left(40)
				hid[key]["in"][p] = snappedf(float(hid[key]["in"].get(p, 0.0)) + SEEN_EVERY / 60.0, 0.01)
	var most := float(args.get("most", "1"))
	var worst := 0.0
	for k: String in hid:
		worst = maxf(worst, hid[k].t)
		# (A cut to something else for a moment is a story's right: out of the picture counts in one part of it.)
		if k == "you out" and float((hid[k]["in"] as Dictionary).values().max()) <= most:
			continue
		if hid[k].t > most:
			var known: String = FINE.get("%s %s" % [id, k if k == "you out" else k.get_slice(" ", 0)], "")
			if known != "" and (hid[k].t < FINE_MOST or not game.won):
				print("SEEN FINE %s %d %s: %.1f s, %s" % [id, turn, k, hid[k].t, known])
				continue
			bad += 1
			print("SEEN BAD %s %d %s: hidden %.1f s by %s in %s" % [id, turn, k, hid[k].t, hid[k].by, hid[k]["in"]])
	print("SEEN %s %d worst %.1f s of %.0f%s" % [id, turn, worst, clock, "" if game.won else " NOT WON"])
	game.queue_free()
	if is_instance_valid(pony):
		pony.queue_free()
	pony = null
	_tris.clear()
	await _frames(3)
