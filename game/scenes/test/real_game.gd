extends SceneTree
## ONE PONY'S GAME WITH THE REAL PLAYER, CAMERA AND CONTROLS, IN THE VALLEY (the harness and
## valley_games.gd walk a plain capsule). The game's own bot steers: the look is turned to where
## it wants to go, W is held, Space and E pressed.
##   -- --pony=pokeypierce --at=20,-94 --out=<abs dir> [--every=0.7] [--shots=16] [--tier=0]
##      [--beside=1] (you start 6 m from the middle of her game)
##      [--elapsed=950]  (the clock: 200 day, 700 dusk, 950 night)  [--start=8,3] (you, metres from her)
##   REAL <pony> won <s> misses <n> | lost          REAL_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const PonyScene := preload("res://actors/pony/pony.tscn")
const CharGames := preload("res://char_games/registry.gd")
const LayersScript := preload("res://world/collision_layers.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var arg := {}
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			arg[a.get_slice("=", 0).trim_prefix("--")] = a.substr(a.find("=") + 1)
	DirAccess.make_dir_recursive_absolute(arg.out)
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	# Nobody else's game: not in the running, and any already laid out put away.
	var others := ranch.get("hunt").get("encounters") as Node
	(ranch.get("hunt") as Node).set_physics_process(false)
	for o: Node in (others.get("_games") as Dictionary).values():
		if is_instance_valid(o):
			o.queue_free()
	(others.get("_games") as Dictionary).clear()
	var world: Object = ranch.get("_world")
	if world != null:
		world.call("set_elapsed", float(arg.get("elapsed", "200")))
	var sp: Node = ranch.get("spawner")
	for p: Node3D in sp.call("get_spawned"):
		sp.call("forget", p)
		p.queue_free()
	var player := ranch.get("player") as CharacterBody3D
	var rnl: Node = (ranch.get("hunt").get("encounters") as Node).get("world")
	var xz: PackedStringArray = String(arg.get("at", "20,-94")).split(",")
	var at := Vector3(float(xz[0]), 0, float(xz[1]))
	at.y = float(rnl.call("height_at", at.x, at.z))
	var pony: CharacterBody3D = PonyScene.instantiate()
	pony.collision_layer = LayersScript.PONY
	pony.collision_mask = LayersScript.PONY_WALKABLE
	pony.position = at + Vector3(0, 0.1, 0)
	ranch.add_child(pony)
	pony.call("setup", load("res://data/ponies/%s.tres" % arg.pony))
	pony.set(&"trust_engaged", true)
	pony.set(&"scene_hold", true)
	var g: Node3D = CharGames.make(StringName(arg.pony))
	var rig: Node3D = (ranch.get("hunt").get("encounters") as Node).get("rig")
	g.set(&"pony", pony)
	g.set(&"player", player)
	g.set(&"world", rnl)
	g.set(&"rig", rig)
	g.set(&"tier", int(arg.get("tier", "0")))
	var hunt: Node = ranch.get("hunt")
	if "say" in hunt:
		g.set(&"say_fn", hunt.get(&"say"))
	rnl.add_child(g)
	var off: PackedStringArray = String(arg.get("start", "8,3")).split(",")
	player.global_position = (g.call("open_spot", at + Vector3(float(off[0]), 0, float(off[1])), 1.0, 6.0) as Vector3) + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	var face := at - player.global_position
	rig.call("reset_look", atan2(-face.x, -face.z))
	await Boot.frames(self, 40)
	# The hour just set brings the herd back: out again, or a neighbour's show takes the camera.
	for p: Node3D in sp.call("get_spawned"):
		if p != pony:
			sp.call("forget", p)
			p.queue_free()
	g.call("begin")
	var t := 0.0
	var n := 0
	var every := float(arg.get("every", "0.7"))
	var from := float(arg.get("from", "0"))
	var tapped := 0.0
	var beside := false
	while t < float(arg.get("limit", "60")) and not bool(g.get(&"won")):
		await physics_frame
		var dt := 1.0 / Engine.physics_ticks_per_second
		t += dt
		tapped -= dt
		g.call("_process_game", dt, player.global_position.distance_to(pony.global_position))
		if arg.has("beside") and not beside:
			# Her game is laid out on open ground up to 17 m off: start beside it, as she is met.
			beside = true
			var mid: Vector3 = g.get(&"_arena_c")
			var way := ((player.global_position - mid) * Vector3(1, 0, 1)).normalized()
			player.global_position = (g.call("open_spot", mid + way * 6.0, 1.0, 5.0, [] as Array[Vector3]) as Vector3) + Vector3(0, 0.2, 0)
			rig.call("reset_look", atan2(way.x, way.z))
		var b: Dictionary = g.call("bot", true)
		var to: Vector3 = b.get("to", Vector3.INF)
		if bool(g.call("waiting")):
			to = pony.global_position
		var d := to - player.global_position if to != Vector3.INF else Vector3.ZERO
		d.y = 0.0
		if d.length() > 0.35:
			# The look eases round like a hand on a mouse.
			var yaw := lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), minf(1.0, dt * 10.0))
			if not bool(rig.call("is_framing")):
				rig.global_rotation.y = yaw
			Input.action_press(&"move_forward", 1.0)
		else:
			Input.action_release(&"move_forward")
		if bool(b.get("jump", false)) and tapped <= 0.0:
			tapped = 0.3
			Input.action_press(&"jump")
		elif tapped < 0.2:
			Input.action_release(&"jump")
		if bool(b.get("act", false)) and bool(g.call("can_act")) and tapped <= 0.0:
			tapped = 0.3
			g.call("act")
		if t >= from + n * every and n < int(arg.get("shots", "16")):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(String(arg.out).path_join("%02d.jpg" % n), 0.88)
			n += 1
	Input.action_release(&"move_forward")
	print("REAL %s %s %.1f s misses %d shots %d" % [arg.pony, "won" if bool(g.get(&"won")) else "lost", t, int(g.get(&"misses")), n])
	if not bool(g.get(&"won")):
		print("REAL lost at %s phase %s on wall %s bot %s" % [player.global_position.snapped(Vector3.ONE * 0.1), g.get(&"phase"), player.is_on_wall(), g.call("bot", true)])
	print("REAL_DONE")
	quit(0)
