extends SceneTree
## MANY PONIES' GAMES IN ONE BOOT, with the real player, camera and controls (real_game.gd, for
## one pony, is the same in more detail). Each game's own bot plays; a row of stills a game.
##   --fixed-fps 60 -s res://scenes/test/games_reel.gd -- --ponies=soarin,trixie@60,-40 --out=<abs dir>
##      [--shots=8] [--every=2.5] [--limit=45] [--wide=640] [--tier=0]  [--late] (all stills spread
##      over play and the ending)   [--wrong=6] (plays it wrong for the first 6 s of play)
##      [--from=20] (with --late: the first still that long into play)
##      [--last] (only her last look, one still each)   [--homes=2] (that many of her spots each)
##      [--beside=applebloom] (that one too, a few steps off, with her own game set out)   [--twin=1] (a story stands
##      another of her up 3 s into play: she must stay the one you see; REEL SEEN says for how long she was not)
##      [--set=turn_kind:bush] (a member of hers, once she has begun)
##      [--close=spike:1.0:0.9] (that one of the game's nodes, from .9 m at 1 m up, all round: <out>/close_<n>.jpg)
##      [--strip=bush:0.2:4] (a still every .2 s of the first 4 s with g.st at that: <out>/strip_<nn>.jpg)
##   files <out>/<nn>_<k>.jpg     REEL <pony> won <s> misses <n> | lost ...      REEL_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const PonyScene := preload("res://actors/pony/pony.tscn")
const CharGames := preload("res://char_games/registry.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const DT := 1.0 / 60.0

var arg := {}
var ranch: Node
var player: CharacterBody3D
var rnl: Node
var rig: Node3D
var row := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			arg[a.get_slice("=", 0).trim_prefix("--")] = a.substr(a.find("=") + 1)
		else:
			arg[a.trim_prefix("--")] = "1"
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(arg.out)
	# (scratchpad/look.sh: a picture every so often as well)
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	var hunt: Node = ranch.get("hunt")
	var enc: Node = hunt.get("encounters")
	hunt.set_physics_process(false)
	for o: Node in (enc.get("_games") as Dictionary).values():
		if is_instance_valid(o):
			o.queue_free()
	(enc.get("_games") as Dictionary).clear()
	# (No rainboom over the meadow in the middle of a still.)
	for n in root.find_children("*", "", true, false):
		if n.get_script() != null and String((n.get_script() as Script).resource_path).ends_with("sky_events.gd"):
			n.set_process(false)
	player = ranch.get("player")
	rnl = enc.get("world")
	rig = enc.get("rig")
	var list := String(arg.ponies).replace("@", "=").split(";" if String(arg.ponies).contains(";") else ",", false)
	for p in list:
		for h in int(arg.get("homes", "1")):
			if arg.has("homes"):
				arg["nth"] = str(h)
			await _play(StringName(p.get_slice("=", 0)), p.get_slice("=", 1) if p.contains("=") else "")
			row += 1
	print("REEL_DONE")
	quit(0)


func _clear_herd(keep: Node = null) -> void:
	var sp: Node = ranch.get("spawner")
	for p: Node3D in sp.call("get_spawned"):
		if p != keep:
			sp.call("forget", p)
			p.queue_free()


var shown: Node3D
var faces: PackedStringArray = []


func _snap(k: int) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var w := int(arg.get("wide", "640"))
	img.resize(w, w * img.get_height() / img.get_width(), Image.INTERPOLATE_BILINEAR)
	img.save_jpg(String(arg.out).path_join("%02d_%d.jpg" % [row, k]), 0.9)
	# The face she has on in this shot, and why not if she has none.
	if is_instance_valid(shown):
		var a: Object = shown.get("_acting")
		faces.append("%d:%.0fm:%s" % [k, player.global_position.distance_to(shown.global_position), a.get("face_name") if is_instance_valid(a) else "none(sees %s detail %s)" % [shown.get("_player") != null, shown.get("detail")]])


func _still(file: String, w: int) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(w, w * img.get_height() / img.get_width(), Image.INTERPOLATE_BILINEAR)
	img.save_jpg(String(arg.out).path_join(file + ".jpg"), 0.9)


## One of the game's own nodes, close, from in front of it and on round.
func _close(g: Node3D) -> void:
	var a := String(arg.close).split(":")
	var n: Node3D = g.get(a[0])
	var was := root.get_camera_3d()
	var cam := Camera3D.new()
	cam.fov = 45.0
	rnl.add_child(cam)
	cam.make_current()
	for k in 6:
		var way := n.global_basis.z.rotated(Vector3.UP, TAU * k / 6.0).normalized()
		var mid := n.global_position + Vector3(0, float(a[1]), 0)
		cam.look_at_from_position(mid + way * float(a[2]) + Vector3(0, 0.15, 0), mid)
		for i in 3:
			await process_frame
		await _still("close_%d" % k, 640)
	cam.queue_free()
	if was != null:
		was.make_current()


## HER LAST LOOK ALONE (--last): laid out, won at once, and photographed at its height.
func _last_look(g: Node3D, pony: Node3D, id: StringName, at: Vector3) -> void:
	# (Nothing is drawn till it matters: a pony took eight seconds.)
	RenderingServer.render_loop_enabled = false
	for i in 40:
		await physics_frame
		g.call("_process_game", DT, player.global_position.distance_to(pony.global_position))
	var mid: Vector3 = g.call("open_spot", (g.get(&"_arena_c") if g.get(&"_arena_c") != Vector3.INF else at), 1.0, 5.0)
	player.global_position = mid + Vector3(0, 0.2, 0)
	for i in 10:
		await physics_frame
	g.set(&"own_faces", false)
	g.call("win")
	var t := 0.0
	var snapped := false
	while t < float(g.call("outro_seconds")):
		await physics_frame
		t += DT
		g.call("outro_step", DT)
		if not snapped and float(g.get(&"_out_t")) >= float(g.call("_outro_len")) - 0.75:
			snapped = true
			RenderingServer.render_loop_enabled = true
			for i in 3:
				await process_frame
			await _snap(0)
			var cam := root.get_camera_3d()
			var fwd: Vector3 = g.call("way_of", pony)
			var to_cam := ((cam.global_position - pony.global_position) * Vector3(1, 0, 1)).normalized()
			faces.append("lens %.2f shot %.2f you %.2f k %.2f" % [fwd.dot(to_cam), fwd.dot(g.get(&"_shot_way")), fwd.dot(g.call("_to_you")), float(g.get(&"_lens_k"))])
			RenderingServer.render_loop_enabled = false
	RenderingServer.render_loop_enabled = true
	print("LAST %02d %s at %.0f,%.0f way %s hide %s h %.2f faces %s" % [row, id, at.x, at.z, "none" if bool(g.get(&"_no_shot")) else "ok", g.get(&"_shot_hide"), g.get(&"_shot_h"), " ".join(faces)] + "  turned %.2f state %s out %.2f shot %.2f" % [(g.call("way_of", g.get(&"pony")) as Vector3).dot(g.call("_to_you")), (g.get(&"pony") as Node).get(&"state"), float(g.get(&"_out_t")), (g.get(&"_shot_way") as Vector3).dot(g.call("way_of", g.get(&"pony")))])
	((ranch.get("hunt") as Node).get("encounters").get("_games") as Dictionary).clear()
	g.free()
	pony.queue_free()
	for i in 5:
		await physics_frame


func _play(id: StringName, where: String) -> void:
	# (Pinkamena is Pinkie, met sad: her own game, the same pony.)
	var data: PonyData = load("res://data/ponies/%s.tres" % ("pinkiepie" if id == &"pinkamena" else String(id)))
	var sp: Node = ranch.get("spawner")
	var night := id in [&"twilight", &"nightlight", &"pinkamena"]
	(ranch.get("_world") as Object).call("set_elapsed", float(arg.get("elapsed", "950" if night else "200")))
	_clear_herd()
	var at := Vector3.ZERO
	if where != "":
		at = Vector3(float(where.get_slice(",", 0)), 0, float(where.get_slice(",", 1)))
		at.y = float(rnl.call("height_at", at.x, at.z))
	else:
		var homes: Array[Node3D] = []
		for m: Node3D in sp.call("get_markers"):
			if data.spawn_zones.is_empty() or StringName(m.get("zone_id")) in data.spawn_zones:
				homes.append(m)
		seed(hash(id))
		at = sp.call("_ground_point", homes[(int(arg.get("home", "0")) + int(arg.get("nth", "0")) * maxi(1, homes.size() / 2)) % homes.size()], 900 + absi(hash(id)) % 97 + 131 * int(arg.get("nth", "0")))
	var pony: CharacterBody3D = PonyScene.instantiate()
	pony.collision_layer = LayersScript.PONY
	pony.collision_mask = LayersScript.PONY_WALKABLE
	pony.position = at + Vector3(0, 0.1, 0)
	# As the spawner makes them: without it she never notices you, and so wears no face.
	(pony.get_node(^"DetectionArea") as Area3D).collision_mask = LayersScript.PLAYER
	ranch.add_child(pony)
	pony.call("setup", data)
	if id == &"pinkamena":
		pony.set_meta(&"sad_pinkie", true)
	pony.set(&"trust_engaged", true)
	pony.set(&"scene_hold", true)
	shown = pony
	faces.clear()
	var g: Node3D = CharGames.make(id)
	g.set(&"pony", pony)
	g.set(&"player", player)
	g.set(&"world", rnl)
	g.set(&"rig", rig)
	g.set(&"tier", int(arg.get("tier", "0")))
	g.set(&"face_time", 8.0)
	rnl.add_child(g)
	var enc: Node = (ranch.get("hunt") as Node).get("encounters")
	enc.set(&"player", player)
	(enc.get("_games") as Dictionary)[pony.get_instance_id()] = g
	var other: CharacterBody3D = null
	var og: Node3D = null
	if arg.has("beside"):
		other = PonyScene.instantiate()
		other.collision_layer = LayersScript.PONY
		other.collision_mask = LayersScript.PONY_WALKABLE
		other.position = at + Vector3(2, 0.1, 4)
		ranch.add_child(other)
		other.call("setup", load("res://data/ponies/%s.tres" % arg.beside))
		og = CharGames.make(StringName(arg.beside))
		og.set(&"pony", other)
		og.set(&"player", player)
		og.set(&"world", rnl)
		og.set(&"rig", rig)
		rnl.add_child(og)
		(enc.get("_games") as Dictionary)[other.get_instance_id()] = og
		og.call("begin")
		for i in 40:
			og.call("_process_game", DT, 30.0)
	var twin: StageActor = null
	var unseen := 0.0
	var by_me := 99.0
	player.global_position = (g.call("open_spot", at + Vector3(8, 0, 3), 1.0, 6.0) as Vector3) + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	var face := at - player.global_position
	rig.call("reset_look", atan2(-face.x, -face.z))
	for i in 70:
		await physics_frame
	_clear_herd(pony)
	g.call("begin")
	if arg.has("set"):
		var was: Variant = g.get(String(arg.set).get_slice(":", 0))
		g.set(String(arg.set).get_slice(":", 0), type_convert(String(arg.set).get_slice(":", 1), typeof(was)))
	var strip := String(arg.get("strip", "::")).split(":")
	var strip_t := 0.0
	var strip_n := 0
	if arg.has("last"):
		await _last_look(g, pony, id, at)
		return
	var t := 0.0
	var tapped := 0.0
	var beside := false
	var k := 0
	var shots := int(arg.get("shots", "8"))
	var late := arg.has("late")
	var wrong := float(arg.get("wrong", "0"))
	var stood := 0.0
	var round_t := 0.0
	var round_way := 1.0
	var won_t := -1.0
	while t < float(arg.get("limit", "45")):
		await physics_frame
		t += DT
		tapped -= DT
		var won := bool(g.get(&"won"))
		if won and won_t < 0.0:
			won_t = t
		var play := float(g.get(&"play_t"))
		var show_s := float(g.get(&"show_seconds"))
		if won:
			if g.has_method("outro_step"):
				g.call("outro_step", DT)
			var left := float(g.call("outro_seconds")) if g.has_method("outro_seconds") else 1.3
			var ends := [0.12, 0.45, 0.95]
			var i := k - (shots - 3)
			if k < shots - 3:
				k = shots - 3
			elif i < 3 and t - won_t >= left * float(ends[i]):
				await _snap(k)
				k += 1
			if t - won_t > left:
				break
			Input.action_release(&"move_forward")
			continue
		g.call("_process_game", DT, player.global_position.distance_to(pony.global_position))
		if arg.has("close") and g.get(&"phase") == &"play":
			await _close(g)
			arg.erase("close")
		if arg.has("strip") and String(g.get(&"st")) in strip[0].split(",") and strip_t < float(strip[2]):
			strip_t += DT
			if strip_t >= strip_n * float(strip[1]):
				await _still("strip_%02d" % strip_n, 640)
				strip_n += 1
		if bool(g.get(&"won")):
			continue
		if not beside:
			# Her game is laid out on open ground up to 17 m off: start beside it, as she is met.
			beside = true
			var mid: Vector3 = g.get(&"_arena_c")
			if mid != Vector3.INF:
				var way := ((player.global_position - mid) * Vector3(1, 0, 1)).normalized()
				player.global_position = (g.call("open_spot", mid + way * 6.0, 1.0, 5.0, [] as Array[Vector3]) as Vector3) + Vector3(0, 0.2, 0)
				rig.call("reset_look", atan2(way.x, way.z))
		if arg.has("twin") and twin == null and play > 3.0:
			twin = StageActor.spawn(rnl, StringName(id), pony.global_position + Vector3(0, 0, 14))
			twin.only_one()
		if play > 0.0 and not (pony.visible and pony.process_mode != Node.PROCESS_MODE_DISABLED):
			unseen += DT
		if is_instance_valid(other) and play > 4.0:
			by_me = minf(by_me, Vector2(other.global_position.x - (g.get(&"_arena_c") as Vector3).x, other.global_position.z - (g.get(&"_arena_c") as Vector3).z).length())
		var b: Dictionary = g.call("bot", play >= wrong)
		var to: Vector3 = b.get("to", Vector3.INF)
		var waiting := bool(g.call("waiting"))
		if waiting:
			to = pony.global_position
		var look: Vector3 = b.get("look", Vector3.INF)
		var d := to - player.global_position if to != Vector3.INF else Vector3.ZERO
		d.y = 0.0
		# "eyes": what a player keeps in view while stepping any way he likes.
		var eyes: Vector3 = b.get("eyes", Vector3.INF)
		for key: StringName in [&"move_back", &"move_left", &"move_right"]:
			Input.action_release(key)
		# (Under a game's own lens the stick goes by what is seen.)
		var lens: Variant = g.get(&"_lens")
		var lensed := lens != null and is_instance_valid(lens)
		if (eyes != Vector3.INF or lensed) and not waiting and g.get(&"phase") == &"play":
			var e := (eyes if eyes != Vector3.INF else pony.global_position) - player.global_position
			if not bool(rig.call("is_framing")) and not lensed:
				rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-e.x, -e.z), minf(1.0, DT * 8.0))
			var f := -(root.get_camera_3d() as Camera3D).global_basis.z
			var mv := d.rotated(Vector3.UP, -(atan2(-f.x, -f.z) if lensed else rig.global_rotation.y))
			if d.length() < 0.25:
				mv = Vector3.ZERO
			mv = mv.limit_length(1.0)
			for pair: Array in [[&"move_forward", -mv.z], [&"move_back", mv.z], [&"move_left", -mv.x], [&"move_right", mv.x]]:
				if float(pair[1]) > 0.08:
					Input.action_press(pair[0], float(pair[1]))
				else:
					Input.action_release(pair[0])
		elif d.length() > 0.2 and (waiting or g.get(&"phase") == &"play"):
			# Something in the way: round it, one side and then the other, as anypony would.
			if stood > 0.7 and round_t <= 0.0:
				round_t = 1.1
				round_way = -round_way
			if round_t > 0.0:
				round_t -= DT
				d = d.rotated(Vector3.UP, 1.3 * round_way)
			var yaw := lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), minf(1.0, DT * 10.0))
			if not bool(rig.call("is_framing")):
				rig.global_rotation.y = yaw
			Input.action_press(&"move_forward", clampf(d.length() / 0.9, 0.3, 1.0))
			stood += DT if player.velocity.length() < 0.5 else -stood
		else:
			Input.action_release(&"move_forward")
			if look != Vector3.INF and g.get(&"phase") == &"play":
				rig.call("frame_point", look, 0.05)
		if bool(b.get("jump", false)) and tapped <= 0.0:
			tapped = 0.3
			Input.action_press(&"jump")
		elif tapped < 0.2:
			Input.action_release(&"jump")
		if bool(b.get("act", false)) and tapped <= 0.0 and g.get(&"phase") == &"play" and bool(g.call("can_act")):
			tapped = 0.3
			g.call("act")
		if k < shots - 3:
			var when: float
			if late:
				when = show_s + 0.5 + float(arg.get("from", "0")) + k * float(arg.get("every", "2.5"))
			else:
				when = [1.0, show_s * 0.65][k] if k < 2 else show_s + 0.8 + (k - 2) * float(arg.get("every", "2.5"))
			if t >= when:
				await _snap(k)
				k += 1
	for key: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right", &"jump"]:
		Input.action_release(key)
	print("REEL %d %s at %.0f,%.0f %s %.1f s misses %d stuck %.1f" % [row, id, at.x, at.z, "won" if won_t >= 0.0 else "LOST", won_t if won_t >= 0.0 else t, int(g.get(&"misses")), stood])
	print("REEL   faces ", " ".join(faces))
	print("REEL SEEN %s unseen %.1f s, nearest neighbor to the middle %.1f m, her game %s" % [id, unseen, by_me, "none" if og == null else "put away" if not is_instance_valid(og) else "still out"])
	if is_instance_valid(twin):
		twin.free()
	if is_instance_valid(og):
		og.free()
	if is_instance_valid(other):
		other.queue_free()
	if won_t < 0.0:
		print("REEL   lost at %s phase %s pony %s bot %s" % [player.global_position.snapped(Vector3.ONE * 0.1), g.get(&"phase"), pony.global_position.snapped(Vector3.ONE * 0.1), g.call("bot", true)])
	((ranch.get("hunt") as Node).get("encounters").get("_games") as Dictionary).clear()
	g.free()
	pony.queue_free()
	for i in 5:
		await physics_frame
