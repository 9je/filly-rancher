extends SceneTree
## OCTAVIA'S GAME ON A KEYBOARD: the real valley, player, camera and controls, and somepony who sees the
## light a fifth of a second late, has four keys that are down or up, and chases it.
##   --fixed-fps 60 --headless -s res://scenes/test/octavia_play.gd -- [--late=0.2] [--homes=2] [--limit=90]
##      [--mode=play|idle|wander|hold] [--tier=2] [--game=<another octavia.gd>]   [--out=<abs dir> --every=0.5] (stills, on the GPU)
##   OCT <where> won|lost <s> misses <n> in the light <%> furthest <m> camera turned <deg/s>      OCT_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const PonyScene := preload("res://actors/pony/pony.tscn")
const CharGames := preload("res://char_games/registry.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const KEYS: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right"]
var arg := {}
var ranch: Node
var player: CharacterBody3D
var n := 0
var taps := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		arg[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	_run.call_deferred()


func _clear(keep: Node = null) -> void:
	var sp: Node = ranch.get("spawner")
	for p: Node3D in sp.call("get_spawned"):
		if p != keep:
			sp.call("forget", p)
			p.queue_free()


func _run() -> void:
	if arg.has("out"):
		DirAccess.make_dir_recursive_absolute(arg.out)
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
	player = ranch.get("player")
	# (The night meadow is hers, and it is shut till it is paid for.)
	for f: Node in ranch.call("get_region_fences"):
		f.call("set_open", true)
	for h in int(arg.get("homes", "1")):
		await _play(h, enc.get("world"), enc.get("rig"))
	print("OCT_DONE")
	quit(0)


func _play(h: int, rnl: Node, rig: Node3D) -> void:
	var sp: Node = ranch.get("spawner")
	(ranch.get("_world") as Object).call("set_elapsed", 200.0)
	_clear()
	var data: PonyData = load("res://data/ponies/octavia.tres")
	var homes: Array[Node3D] = []
	for m: Node3D in sp.call("get_markers"):
		if data.spawn_zones.is_empty() or StringName(m.get("zone_id")) in data.spawn_zones:
			homes.append(m)
	seed(hash("octavia") + h)
	var at: Vector3 = sp.call("_ground_point", homes[(h * maxi(1, homes.size() / 3)) % homes.size()], 940 + 131 * h)
	var pony: CharacterBody3D = PonyScene.instantiate()
	pony.collision_layer = LayersScript.PONY
	pony.collision_mask = LayersScript.PONY_WALKABLE
	pony.position = at + Vector3(0, 0.1, 0)
	(pony.get_node(^"DetectionArea") as Area3D).collision_mask = LayersScript.PLAYER
	ranch.add_child(pony)
	pony.call("setup", data)
	pony.set(&"trust_engaged", true)
	pony.set(&"scene_hold", true)
	var g: Node3D = (load(arg.game) as GDScript).new() if arg.has("game") else CharGames.make(&"octavia")
	g.set(&"pony", pony)
	g.set(&"player", player)
	g.set(&"world", rnl)
	g.set(&"rig", rig)
	g.set(&"tier", int(arg.get("tier", "2")))
	rnl.add_child(g)
	player.global_position = (g.call("open_spot", at + Vector3(4, 0, 2), 1.0, 6.0) as Vector3) + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	var face := at - player.global_position
	rig.call("reset_look", atan2(-face.x, -face.z))
	for i in 70:
		await physics_frame
	_clear(pony)
	g.call("begin")
	var dt := 1.0 / 60.0
	var t := 0.0
	var late := int(float(arg.get("late", "0.2")) * 60.0)
	var seen: Array[Vector3] = []
	var next_seen: Array[Vector3] = []
	var inside := 0
	var ticks := 0
	var far := 0.0
	var turned := 0.0
	var yaw_was := 0.0
	var walls := 0
	var beside := false
	var mode: String = arg.get("mode", "play")
	var out_t := -1.0
	var misses := 0
	var next := 0.0
	var top := 0.0
	while t < float(arg.get("limit", "90")):
		await physics_frame
		t += dt
		if bool(g.get(&"won")):
			if out_t < 0.0:
				out_t = t
			g.call("outro_step", dt)
			_keys(Vector3.ZERO)
			if t - out_t > float(g.call("outro_seconds")):
				break
		else:
			g.call("_process_game", dt, player.global_position.distance_to(pony.global_position))
			if not beside and bool(g.get(&"_built")):
				# Her game is laid out up to 17 m off: beside it, as she is met.
				beside = true
				var mid: Vector3 = g.get(&"home")
				var way := g.get(&"dir") as Vector3
				player.global_position = (g.call("open_spot", mid + way * 5.0, 1.0, 5.0) as Vector3) + Vector3(0, 0.2, 0)
				rig.call("reset_look", atan2(way.x, way.z))
			var to := Vector3.INF
			var play: bool = g.get(&"phase") == &"play"
			var light := g.get(&"light") as Node3D
			if bool(g.call("waiting")):
				to = pony.global_position
			elif play and light != null:
				var a: Variant = g.get(&"ahead")
				# (What shows where it is going next: the small light ahead of it, or the note it turns at.)
				next_seen.append(Vector3.INF if a == null or not bool(g.get(&"playing")) else (a[0].global_position if a[0].visible else g.get(&"turn_at")))
				seen.append(light.global_position)
				var i := seen.size() - 1 - late
				if i > 4:
					# (An eye follows a steady thing; it does not see a turn coming.)
					var v := (seen[i] - seen[i - 4]) / 4.0
					to = seen[i] + v.limit_length(0.12) * late
					if next_seen[i] != Vector3.INF:
						to = next_seen[i]
			var d := (to - player.global_position) * Vector3(1, 0, 1) if to != Vector3.INF else Vector3.ZERO
			var st: StringName = g.get(&"st") if "st" in g else &"play"
			if play and st in [&"find", &"bring"]:
				d = ((g.call("bot", true).to as Vector3) - player.global_position) * Vector3(1, 0, 1)
			elif play and mode == "idle":
				d = Vector3.ZERO
			elif play and mode == "wander":
				d = Vector3(sin(t * 0.9), 0, cos(t * 1.7)) * 2.0
			elif play and mode == "hold":
				d = (g.get(&"home") as Vector3) - player.global_position
			var cam := root.get_camera_3d()
			if play and cam != null:
				# The hand on the mouse keeps her in front.
				if g.get(&"_lens") == null and not bool(rig.call("is_framing")):
					var e := pony.global_position - player.global_position
					rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-e.x, -e.z), minf(1.0, dt * 8.0))
				var y := cam.global_rotation.y
				if ticks > 60:
					turned += absf(angle_difference(yaw_was, y))
				yaw_was = y
			_keys(d)
			if play and bool(g.get(&"playing")):
				ticks += 1
				taps = 0 if ticks == 1 else taps
				var off := Vector2(player.global_position.x - light.global_position.x, player.global_position.z - light.global_position.z).length()
				inside += 1 if off <= float(g.get(&"pool")) else 0
				far = maxf(far, off)
				walls += 1 if player.is_on_wall() else 0
				top = maxf(top, Vector2(player.velocity.x, player.velocity.z).length())
			if int(g.get(&"misses")) > misses:
				misses = int(g.get(&"misses"))
				print("OCT  miss %d at %.1f phrase %s bar %.1f you %s light %s speed %.1f wall %s" % [misses, t, g.get(&"phrase_i"), float(g.get(&"bar_t")), (player.global_position - (g.get(&"home") as Vector3)).snapped(Vector3.ONE * 0.1),
					(light.global_position - (g.get(&"home") as Vector3)).snapped(Vector3.ONE * 0.1), player.velocity.length(), player.is_on_wall()])
		if arg.has("out") and t >= next:
			next = t + float(arg.get("every", "0.5"))
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.resize(1280, 720, Image.INTERPOLATE_BILINEAR)
			img.save_jpg(String(arg.out).path_join("%d_%03d.jpg" % [h, n]), 0.9)
			n += 1
	_keys(Vector3.ZERO)
	print("OCT %s %s %.1f s (show %.1f) misses %d, in the light %d%%, furthest %.1f m, camera turned %.0f deg/s, wall ticks %d, top speed %.1f, keys pressed %.1f a second" % [Vector2(at.x, at.z).round(), "won" if out_t >= 0.0 else "lost", out_t if out_t >= 0.0 else t,
		float(g.get(&"show_seconds")), int(g.get(&"misses")), 100 * inside / maxi(1, ticks), far, rad_to_deg(turned) / maxf(1.0, ticks * dt), walls, top, taps / maxf(1.0, ticks * dt)])
	g.free()
	pony.queue_free()
	for i in 5:
		await physics_frame


## Four keys, down or up, as the picture stands.
func _keys(d: Vector3) -> void:
	var cam := root.get_camera_3d()
	var mv := d.rotated(Vector3.UP, -cam.global_rotation.y) if cam != null else Vector3.ZERO
	var want := [-mv.z, mv.z, -mv.x, mv.x]
	for i in 4:
		var down := Input.is_action_pressed(KEYS[i])
		if float(want[i]) > (0.12 if down else 0.4):
			taps += 0 if down else 1
			Input.action_press(KEYS[i], 1.0)
		else:
			Input.action_release(KEYS[i])
