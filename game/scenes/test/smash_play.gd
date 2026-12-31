extends SceneTree
## BARRELS, PLAYED WITH THE REAL KEYS (world/barrels.gd) in the real ranch, no screen:
##   tools/slot.sh tools/bin/godot-4.7.2 --headless --audio-driver Dummy --fixed-fps 60 --path game -s res://scenes/test/smash_play.gd -- [--part=paths,stand,ways,not,hold,pieces]
## ways: each of the three walks up, smashes one, and walks on through where it stood.   not: E by a barrel in a talk, a scene, a pony's
## game and a menu does nothing to it.   paths: nowhere you could walk to without them is shut off by them.   hold: a unicorn holding one
## up when a scene or a menu comes.      PLAY <ok|BAD> ...   SMASHPLAY_DONE <bad>
const Boot := preload("res://scenes/test/ps_boot.gd")
const RI := preload("res://test_input/real_input.gd")
const OpenGround := preload("res://world/open_ground.gd")
var ranch: Node3D
var player: CharacterBody3D
var b: Node3D
var rig: Object
var bad := 0
var parts: PackedStringArray = ["paths", "stand", "ways", "not", "hold"]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			parts = a.substr(7).split(",")
	_run.call_deferred()


func say(ok: bool, words: String) -> void:
	bad += 0 if ok else 1
	print("PLAY ", "ok  " if ok else "BAD ", words)


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	OS.set_environment("FILLY_LIVE", "1")
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	player = ranch.get("player")
	rig = ranch.get("_rig")
	ranch.get("_world").call("set_elapsed", 1500.0)
	ranch.get("_world").call("pin", 1, 0)
	var t := 0
	while (ranch.get("_barrels") == null or (ranch.get("_barrels").get("_up") as Array).size() < 5) and t < 900:
		await process_frame
		t += 1
	b = ranch.get("_barrels")
	if b == null:
		say(false, "the ranch never put them up")
		quit()
		return
	await ticks(120)
	print("PLAY up %d of %d by the ranch's own turn" % [(b.get("_up") as Array).size(), (b.get("SPOTS") as Array).size()])
	# Nopony's game near while we look at the barrels alone.
	for p in parts:
		await call("_part_" + p)
	print("SMASHPLAY_DONE ", bad)
	quit()


func _be(race: String) -> void:
	var look: PlayerLook = (ranch.get("_game_state") as Object).get("player")
	look.race = ["earth", "pegasus", "unicorn"].find(race)
	player.call("apply_look", look)
	await ticks(20)


## Whoever has a game is sent home, so that it is the barrel and nothing else.
func _clear_herd() -> void:
	var enc: Object = ranch.get("hunt").get("encounters")
	for g: Variant in (enc.get("_games") as Dictionary).values():
		if is_instance_valid(g) and is_instance_valid(g.get("pony")):
			enc.call("_char_end", g.get("pony"))
	var sp: Node = ranch.get("spawner")
	for p: Node3D in sp.call("get_spawned"):
		sp.call("forget", p)
		p.queue_free()
	await ticks(3)


func _spot(i: int) -> Vector3:
	var s: Array = b.get("SPOTS")[i]
	return b.call("g", Vector3(s[0], 0, s[1]))


## Set down some way off it, on ground that is clear, and walked there on the keys. True if E would do it.
func _walk_up(i: int) -> bool:
	var at := _spot(i)
	await _clear_herd()
	for k in 24:
		var d := Vector3(sin(float(b.get("SPOTS")[i][2])), 0, cos(float(b.get("SPOTS")[i][2]))).rotated(Vector3.UP, [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9, 1.2][k % 8])
		var far := [4.5, 3.6, 2.8][k / 8] as float
		player.global_position = b.call("g", at + d * far, 0.15)
		player.velocity = Vector3.ZERO
		rig.call("reset_look", atan2(d.x, d.z))
		await ticks(12)
		RI.press(&"move_forward")
		var t := 0
		while _gap(at) > 1.9 and t < 80:
			await physics_frame
			t += 1
		RI.release(&"move_forward")
		await ticks(25)
		if String(b.call("offer", player.global_position)) == "smash" and String(ranch.get("_card_said")).ends_with("smash"):
			return true
	print("PLAY      spot %d: offer '%s' card '%s' action %s near a game %s nothing_on %s" % [i, b.call("offer", player.global_position), ranch.get("_card_said"), ranch.get("_on_offer"),
		ranch.get("hunt").get("encounters").call("any_near", player.global_position), ranch.call("_nothing_on")])
	return false


func _gap(at: Vector3) -> float:
	return Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length()


func _tap(secs := 0.07) -> void:
	RI.press(&"interact")
	await ticks(int(secs * 60.0))
	RI.release(&"interact")
	await ticks(2)


func _whole(i: int) -> bool:
	return (b.get("_up") as Array).any(func(u: Dictionary) -> bool: return u.i == i and u.big == 1.0)


func _part_ways() -> void:
	var n := (b.get("SPOTS") as Array).size()
	var races := ["earth", "pegasus", "unicorn"]
	for i in n:
		var race: String = races[i % 3]
		await _be(race)
		await _fresh(i)
		if not await _walk_up(i):
			say(false, "%s spot %d: no way up to it" % [race, i])
			continue
		var had: int = (b.get("had") as Array).size()
		await _tap()
		var t := 0
		while (b.get("had") as Array).size() == had and t < 200:
			await physics_frame
			t += 1
		var got: Array = (b.get("had") as Array).slice(had)
		var free_at := 0
		while bool(b.get("busy")) and free_at < 200:
			await physics_frame
			free_at += 1
		# On through where it stood, on the keys.
		var at := _spot(i)
		var from := player.global_position
		RI.press(&"move_back")
		await ticks(30)
		RI.release(&"move_back")
		var went := from.distance_to(player.global_position)
		await ticks(20)
		var open: bool = b.call("_nearest", at).is_empty() or b.call("_nearest", at).i != i or b.call("_nearest", at).big < 1.0
		say(not got.is_empty() and went > 0.8 and open and not _whole(i), "%s spot %d: burst in %.2f s, %s; walks on %.1f m" % [race, i, (t + 6) / 60.0, got.map(func(x: Array) -> StringName: return x[1]), went])
	await ticks(420)
	say((b.get("_bits") as Array).is_empty() and (b.get("_loose") as Array).is_empty() and (b.get("_finds") as Array).is_empty(), "all swept up")
	var solid := b.find_children("*", "CollisionObject3D", true, false).filter(func(c: CollisionObject3D) -> bool: return c.collision_layer != 0 and not (b.get("_up") as Array).any(func(u: Dictionary) -> bool: return u.body == c))
	say(solid.is_empty(), "nothing solid left behind but whole ones (%d)" % solid.size())


## By a whole one, with `what` on: E, five times and held. It stands there after.
func _press_all(i: int, what: String, on: Callable) -> void:
	var had: int = (b.get("had") as Array).size()
	var busy := false
	var was_on := 0
	for k in 5:
		if on.call():
			was_on += 1
			RI.press(&"interact")
			for j in 5:
				await process_frame
			RI.release(&"interact")
			for j in 9:
				await process_frame
				busy = busy or bool(b.get("busy"))
	say(was_on > 0 and not busy and (b.get("had") as Array).size() == had and _whole(i), "%s: pressed %d times while it was on, the barrel %s" % [what, was_on, "stands" if _whole(i) else "is gone"])


func _fresh(i: int) -> void:
	# (The next days: all of them back.)
	(ranch.call("get_story") as Object).call("set_var", b.get("VAR"), {})
	if not _whole(i):
		b.call("_stand_up", i)
	await ticks(5)


func _part_not() -> void:
	for race: String in ["earth", "pegasus", "unicorn"]:
		await _be(race)
		var i: int = {"earth": 9, "pegasus": 11, "unicorn": 6}[race]
		await _fresh(i)
		if not await _walk_up(i):
			say(false, "%s: could not walk up to %d" % [race, i])
			continue
		var people: Node = ranch.get("people")
		# A talk.
		var talks := false
		for id: String in ["fennel", "bramble", "marigold", "tumble"]:
			talks = bool(people.call("talk", id))
			if talks:
				break
		await ticks(4)
		print("PLAY      talk began ", talks)
		await _press_all(i, race + ", a talk", func() -> bool: return bool(people.call("is_talking")))
		var t := 0
		var had: int = (b.get("had") as Array).size()
		while bool(people.call("is_talking")) and t < 80:
			await _tap(0.05)
			await ticks(8)
			t += 1
		await ticks(20)
		say(not bool(people.call("is_talking")) and (b.get("had") as Array).size() == had, race + ", the E that ends the talk is not a smash as well")
		# A menu, on its own key.
		RI.press(&"pause")
		await process_frame
		RI.release(&"pause")
		for k in 20:
			await process_frame
		await _press_all(i, race + ", the pause menu", func() -> bool: return String(ranch.call("blocking_menu")) != "" or bool(ranch.get("pause_menu").call("is_open")))
		if bool(ranch.get("pause_menu").call("is_open")):
			ranch.get("pause_menu").call("close")
		paused = false
		for k in 20:
			await process_frame
		# A scene.
		var c := Cinematic.shared(self)
		var over := player.global_position + Vector3(0, 3, 5)
		c.play([{"from": over, "to": over + Vector3(1, 0, 0), "look": player.global_position, "time": 4.0}], {})
		await ticks(20)
		await _press_all(i, race + ", a scene", func() -> bool: return Cinematic.is_playing())
		c.skip()
		await ticks(40)
		# A pony's game, on the nearest open ground.
		await _game(i, race)
		await _clear_herd()


func _game(i: int, race: String) -> void:
	var enc: Object = ranch.get("hunt").get("encounters")
	var sp: Node = ranch.get("spawner")
	enc.set("day_fn", func() -> int: return 2)
	enc.set("first_fn", func() -> bool: return false)
	enc.set("_rest_at", Vector3.INF)
	(ranch.get("hunt").get("canon") as Node).set(&"busy", false)
	sp.set("owned_ids", Callable())
	sp.set("gone_ids", Callable())
	(ranch.call("get_story") as Object).call("set_flag", "has_scoop")
	var at := _spot(i)
	var near := OpenGround.nearest(at, 4.0, 60.0)
	var data: PonyData = load("res://data/ponies/berrypunch.tres")
	(sp.get("_arrivals") as Array).clear()
	var pony: CharacterBody3D = sp.call("spawn_guest", data, {}, b.call("g", near, 0.05))
	if pony == null:
		say(false, race + ": no pony for the game")
		return
	pony.remove_meta(&"canon_id")
	pony.set_meta(&"first_turn", true)
	player.global_position = b.call("g", near + (at - near).normalized() * 5.0, 0.2)
	rig.call("reset_look", atan2(-(near - at).x, -(near - at).z))
	var t := 0
	while not (enc.get("_games") as Dictionary).has(pony.get_instance_id()) and t < 900:
		await physics_frame
		t += 1
	var g: Variant = (enc.get("_games") as Dictionary).get(pony.get_instance_id())
	print("PLAY      %s's game %s after %d, %.1f m from the barrel" % [data.id, g != null, t, near.distance_to(at)])
	if g == null:
		say(false, race + ": the game never began")
		return
	# In the middle of it you stand by the barrel.
	while g.phase == &"show" and t < 2400:
		await physics_frame
		t += 1
	var front := Vector3(sin(float(b.get("SPOTS")[i][2])), 0, cos(float(b.get("SPOTS")[i][2])))
	player.global_position = b.call("g", at + front * 1.7, 0.1)
	await ticks(10)
	print("PLAY      gap %.1f, at a game %s" % [_gap(at), ranch.call("at_a_game")])
	await _press_all(i, race + ", a pony's game", func() -> bool: return is_instance_valid(g) and bool(ranch.call("at_a_game")))


func _part_hold() -> void:
	await _be("unicorn")
	for what: String in ["let go", "scene", "menu", "talk"]:
		var i := 9
		await _fresh(i)
		if not await _walk_up(i):
			say(false, "hold: could not walk up")
			return
		var had: int = (b.get("had") as Array).size()
		RI.press(&"interact")
		await ticks(50)
		var up: bool = int(b.get("state")) == 2
		var card := String(ranch.get("_card_said"))
		var from := player.global_position
		RI.press(&"move_left")
		await ticks(25)
		RI.release(&"move_left")
		var walks := from.distance_to(player.global_position)
		match what:
			"let go":
				RI.release(&"interact")
				await ticks(70)
				say(up and walks > 0.5 and (b.get("had") as Array).size() > had, "held up (%s), walked %.1f m with it, let go: it flies and bursts" % [card, walks])
			"scene":
				Cinematic.shared(self).play([{"from": from + Vector3(0, 3, 5), "to": from + Vector3(1, 3, 5), "look": from, "time": 2.0}], {})
				await ticks(20)
				RI.release(&"interact")
				say(up and not bool(b.get("busy")) and _whole(i) and (b.get("had") as Array).size() == had, "a scene begins with it held up: it is back where it stood")
				Cinematic.shared(self).skip()
				await ticks(40)
			"menu":
				RI.press(&"pause")
				await process_frame
				RI.release(&"pause")
				for k in 20:
					await process_frame
				var open: bool = ranch.get("pause_menu").call("is_open")
				RI.release(&"interact")
				for k in 5:
					await process_frame
				ranch.get("pause_menu").call("close")
				paused = false
				await ticks(70)
				say(up and open and not bool(b.get("busy")), "the pause menu opens (%s) with it held up: nothing is stuck after" % open)
			"talk":
				ranch.get("people").call("talk", "tumble") if bool(ranch.get("people").call("talk", "fennel")) == false else null
				await ticks(10)
				RI.release(&"interact")
				say(up and not bool(b.get("busy")) and _whole(i), "a talk begins with it held up: it is back where it stood")
				var t := 0
				while bool(ranch.get("people").call("is_talking")) and t < 80:
					await _tap(0.05)
					await ticks(8)
					t += 1
		var go := player.global_position
		RI.press(&"move_back")
		await ticks(30)
		RI.release(&"move_back")
		say(go.distance_to(player.global_position) > 0.6, "   and the keys are hers after it (%s)" % what)


## 14 m round each: every place you can walk to without them, you can walk to with them.
func _part_paths() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.3
	var bodies: Array[RID] = []
	for u: Dictionary in b.get("_up"):
		bodies.append((u.body as StaticBody3D).get_rid())
	var space := player.get_world_3d().direct_space_state
	for i in (b.get("SPOTS") as Array).size():
		var at := _spot(i)
		var front := Vector3(sin(float(b.get("SPOTS")[i][2])), 0, cos(float(b.get("SPOTS")[i][2])))
		player.global_position = b.call("g", at + front * 7.0, 0.3)
		await ticks(12)
		const N := 40
		const STEP := 0.35
		var open := [{}, {}]
		for x in range(-N / 2, N / 2 + 1):
			for z in range(-N / 2, N / 2 + 1):
				var p: Vector3 = b.call("g", at + Vector3(x, 0, z) * STEP, 1.05)
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = shape
				q.transform = Transform3D(Basis.IDENTITY, p)
				q.collision_mask = player.collision_mask
				var ex: Array[RID] = [player.get_rid()]
				q.exclude = ex
				if space.intersect_shape(q, 1).is_empty():
					open[1][Vector2i(x, z)] = true
				q.exclude = ex + bodies
				if space.intersect_shape(q, 1).is_empty():
					open[0][Vector2i(x, z)] = true
		var start := Vector2i(roundi(front.x * 5.0), roundi(front.z * 5.0))
		var reach := [_flood(open[0], start), _flood(open[1], start)]
		var lost := 0
		for c: Vector2i in reach[0]:
			if open[1].has(c) and not reach[1].has(c):
				lost += 1
		say((reach[0] as Dictionary).size() > 100 and lost < 8, "paths by spot %d: %d places, %d under it, %d shut off" % [i, reach[0].size(), open[0].size() - open[1].size(), lost])


func _flood(open: Dictionary, start: Vector2i) -> Dictionary:
	var out := {}
	if not open.has(start):
		return out
	var todo: Array[Vector2i] = [start]
	out[start] = true
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if open.has(c + d) and not out.has(c + d):
				out[c + d] = true
				todo.append(c + d)
	return out


## A crate's pieces lie as long as a barrel's (asked 2026-12-31: in a film the crate had none; it had flown out of the picture).
func _part_pieces() -> void:
	await _be("earth")
	var gone := {}
	for i: int in [10, 11]:
		await _fresh(i)
		if not await _walk_up(i):
			say(false, "pieces: no way up to %d" % i)
			continue
		var kind: StringName = b.get("SPOTS")[i][3]
		var had: int = (b.get("had") as Array).size()
		await _tap()
		var t := 0
		while (b.get("had") as Array).size() == had and t < 200:
			await physics_frame
			t += 1
		var at: Vector3 = (b.get("had") as Array)[-1][2]
		var many: int = (b.get("_bits") as Array).size()
		print("PLAY      %s: burst %.1f m from where it stood, in %d pieces" % [kind, _spot(i).distance_to(Vector3(at.x, _spot(i).y, at.z)), many])
		var frames := 0
		while not (b.get("_bits") as Array).is_empty() and frames < 600:
			await physics_frame
			frames += 1
			if frames in [60, 120, 150, 180, 240]:
				var lying := 0
				var far := 0.0
				for x: Dictionary in b.get("_bits"):
					var n: Node3D = x.n
					if n.is_visible_in_tree() and absf(n.global_position.y - (b.call("g", n.global_position) as Vector3).y) < 0.12:
						lying += 1
					far = maxf(far, n.global_position.distance_to(at))
				print("PLAY      %s: %.1f s after, %d pieces, %d on the ground, the farthest %.1f m off" % [kind, frames / 60.0, (b.get("_bits") as Array).size(), lying, far])
		gone[kind] = frames / 60.0
		say(many >= 14 and frames > 180, "%s: its last piece went after %.1f s" % [kind, frames / 60.0])


## The player's own capsule a tenth slimmer, at `p`: what she would be in.
func _in(p: Vector3, slack: float) -> Array:
	var cs := player.get_node(^"CollisionShape3D") as CollisionShape3D
	var c := (cs.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
	c.radius -= slack
	c.height -= slack * 2.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = c
	q.transform = Transform3D(Basis.IDENTITY, p + cs.position + Vector3(0, 0.2, 0))
	q.collision_mask = CollisionLayers.WORLD | CollisionLayers.PROPS
	q.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_shape(q, 4).map(func(h: Dictionary) -> String: return str((h.collider as Node).name))


## From all round each, near and far: where an earth pony and a pegasus are put for it is never in anything. Then with the key, twice each.
func _part_stand() -> void:
	for race: String in ["earth", "pegasus"]:
		await _be(race)
		await _clear_herd()
		for i in (b.get("SPOTS") as Array).size():
			await _fresh(i)
			var u: Dictionary = (b.get("_up") as Array).filter(func(x: Dictionary) -> bool: return x.i == i and x.big == 1.0)[0]
			var ways := 0
			var into := 0
			var moved := 0
			var short := 0
			var from_all: Array[Vector3] = []
			for a in 24:
				for d: float in [1.4, 2.2]:
					var from: Vector3 = b.call("g", u.at + Vector3(sin(TAU * a / 24), 0, cos(TAU * a / 24)) * d)
					if not _in(from, 0.0).is_empty() or not (b.call("_ray", from + Vector3(0, 0.7, 0), u.at + Vector3(0, 0.7, 0)) as Dictionary).is_empty():
						continue
					ways += 1
					player.global_position = from
					player.velocity = Vector3.ZERO
					b.call("_begin", u)
					var stand: Vector3 = b.get("_stand")
					b.call("_let_go")
					if not _in(stand, 0.1).is_empty():
						into += 1
					var off := stand.distance_to(u.at)
					moved += 1 if from.distance_to(stand) > 0.05 else 0
					short += 1 if race == "earth" and off > 1.8 else 0
					from_all.append(from)
			say(ways > 0 and into == 0, "stand %s spot %d: from %d places, %d put into something, %d too far off to touch it" % [race, i, ways, into, short])
			for k in 2:
				if from_all.is_empty():
					break
				await _fresh(i)
				player.global_position = from_all[k * (from_all.size() - 1)] + Vector3(0, 0.1, 0)
				player.velocity = Vector3.ZERO
				await ticks(20)
				if String(b.call("offer", player.global_position)) != "smash" or not (ranch.get("_on_offer") as Dictionary).is_empty():
					continue
				var had: int = (b.get("had") as Array).size()
				RI.press(&"interact")
				var held := 0
				var worst: Array = []
				for t in 60:
					await physics_frame
					held += 1 if bool(b.get("busy")) else 0
					if worst.is_empty():
						worst = _in(player.global_position, 0.1)
				RI.release(&"interact")
				await ticks(60)
				say(worst.is_empty() and (b.get("had") as Array).size() > had and held <= 20, "   played: in %s, E hers for %d ticks" % [worst, held])
