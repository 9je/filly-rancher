extends SceneTree
## Does somepony from the far end of the valley really come over (world/coming_over.gd, AFAR)? She is followed from where she was.
##   --headless --fixed-fps 60 ... -s res://scenes/test/afar_probe.gd      AFAR lines, AFAR_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	var player := ranch.get("player") as CharacterBody3D
	ranch.get("_world").call("set_elapsed", 1200.0 * 3 + 300.0)
	ranch.set("_interactive", true)
	for i in 240:
		await physics_frame
	var over: Node = ranch.get("_coming_over")
	over.set_physics_process(false)
	var bad := 0
	var none := 0
	var held := 0
	var bad_turn := 0
	var guest: Node3D = null
	for spot: Vector2 in [Vector2(-100, 17), Vector2(-36, 14), Vector2(-60, 40), Vector2(-20, 30), Vector2(20, 20), Vector2(-76, -27), Vector2(-100, 0), Vector2(-50, -20)]:
		var at: Vector3 = ranch.call("_ground_point", Vector3(spot.x, 0, spot.y))
		ranch.call("_place_player", at + Vector3(0, 0.1, 0), 0.0)
		for i in 30:
			await physics_frame
		(over.get("had") as Array).clear()
		var far: Array = (ranch.get("hunt").call("winnable") as Array).filter(func(q: Node3D) -> bool: return q.has_method("dash_to") and not q.has_meta(&"pinned"))
		far.sort_custom(func(a: Node3D, b: Node3D) -> bool:
			return a.global_position.distance_to(player.global_position) > b.global_position.distance_to(player.global_position))
		if guest != null:
			guest.queue_free()
			guest = null
		if bad_turn % 2 == 1:
			# (And one of yours out for another go: a guest, with no field of her own.)
			guest = ranch.get("spawner").call("spawn_guest", load("res://data/ponies/cheerilee.tres"), {}, ranch.call("_ground_point", Vector3(44, 0, -39)), 3.0, "", true)
			guest.set_meta(&"plays_again", true)
			far = [guest]
			for i in 60:
				await physics_frame
		bad_turn += 1
		player.velocity = Vector3(0, 0, -5)
		if far.is_empty():
			print("AFAR %s nopony far off" % spot)
			continue
		var p := far[0] as Node3D
		# Every way she might be walking: is there room ahead for the game, and a start out of sight?
		var room := 0
		var ways := 0
		var good := Vector3.ZERO
		for k in 12:
			player.velocity = Vector3(0, 0, -5).rotated(Vector3.UP, TAU * k / 12.0)
			for spot_at: Vector3 in over.call("_ahead", player.velocity):
				if ranch.get("spawner").call("ground_for", p, spot_at, 13.0) != Vector3.INF:
					room += 1
					break
			if not (over.call("from_afar", p) as Array).is_empty():
				ways += 1
				good = player.velocity
		print("AFAR %s %s: room ahead %d of 12 ways, out of sight too %d" % [spot, p.call("get_data").id, room, ways])
		player.velocity = good
		var was := p.global_position
		var c := Time.get_ticks_usec()
		var set_out: Array = over.call("from_afar", p)
		var ms := (Time.get_ticks_usec() - c) / 1000.0
		if set_out.is_empty():
			print("AFAR %s %s: no way, %.1f ms" % [spot, p.call("get_data").id, ms])
			none += 1
			continue
		var from: Vector3 = set_out[0]
		var to: Vector3 = set_out[1]
		print("AFAR %s %s was %s from %s (%.0f m) to %s, %.1f ms" % [spot, p.call("get_data").id, was, from, from.distance_to(player.global_position), to, ms])
		p.global_position = from
		over.call("begin", p, to)
		for i in 540:
			await physics_frame
			if paused or Cinematic.is_playing():
				held += 1
				paused = false
				Cinematic.shared(self).skip()
			if i in [0, 60, 180, 360, 539]:
				print("  AFAR %d at %s state %s dashing %s hold %s posed %s menu '%s' held %d phys %s can %s vel %s stuck %s timer %s blocked %s route %d/%d vis %s metas %s shut %s" % [i, p.global_position.snapped(Vector3.ONE * 0.1), p.get("state"), p.call("is_dashing"), p.get("scene_hold"), p.get("posed"), ranch.call("blocking_menu"), held, p.is_physics_processing(), p.can_process(), p.velocity, p.get("_dash_stuck"), p.get("_state_timer"), p.get("_blocked"), p.get("_route_i"), (p.get("_route") as PackedVector3Array).size(), p.visible, p.get_meta_list(), ranch.call("_behind_shut_gate", p.global_position)])
		if Vector2(p.global_position.x - to.x, p.global_position.z - to.z).length() > 4.0:
			bad += 1
		over.set("her", null)
		p.remove_meta(&"coming_over")
	print("AFAR_DONE bad=%d, no way %d" % [bad, none])
	quit(0)
