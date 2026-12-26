extends SceneTree
## YOU STAND BY A PONY AND NOTHING HAPPENS (owner 2026-12-26): past one, whose game begins; then to another 13 m on.
## What the screen offers there, and what E does. Then a press by a third, by day: Twilight.   HAIL_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")

func _initialize() -> void:
	_run.call_deferred()


var _n := 0
var _t := 0


func _wait(s: float) -> void:
	for i in int(s * 60.0):
		await physics_frame
		_t += 1
		if _t % 45 == 0:
			for a: String in OS.get_cmdline_user_args():
				if a.begins_with("--frames="):
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_jpg("%s/f_%04d.jpg" % [a.trim_prefix("--frames="), _n], 0.85)
					_n += 1


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	paused = false
	ranch.set("_interactive", true)
	var player: CharacterBody3D = ranch.get("player")
	var enc: Node = (ranch.get("hunt") as Node).get("encounters")
	var rnl: Node = ranch.get("rnl_world")
	var ids := ["caramel", "berrypunch", "twilight"]
	var at := [Vector2(20, 20), Vector2(33, 20), Vector2(46, 20)]
	var who: Array[Node3D] = []
	for i in 3:
		var p := Vector3(at[i].x, float(rnl.call("surface_at", at[i].x, at[i].y)), at[i].y)
		var n: Node3D = ranch.get("spawner").call("spawn_guest", load("res://data/ponies/%s.tres" % ids[i]), {}, p, 0.5)
		if n == null:
			# (She is about already: over here with her.)
			for q: Node3D in ranch.get("spawner").call("get_spawned"):
				if q.has_method("get_data") and String((q.call("get_data") as PonyData).id) == ids[i]:
					n = q
					q.global_position = p
		n.set_meta(&"pinned", true)
		who.append(n)
	for i in 3:
		var stand := func() -> void:
			var q := who[i].global_position + Vector3(0, 0.2, 2.2)
			ranch.call("_place_player", q, 0.0)
		stand.call()
		for k in 8:
			await _wait(0.5)
			if player.global_position.distance_to(who[i].global_position) > 3.2:
				stand.call()
		print("HAIL at %s: card '%s' offer '%s' begun %s live %s" % [ids[i], ranch.get("_card_said"), enc.call("offer", "E"), enc.call("under_way", who[i]), (enc.call("live_others", null) as Array).map(func(n: Node3D) -> String: return String(n.name))])
		print("HAIL her game: %s dark %s" % [(enc.get("_games") as Dictionary).get(who[i].get_instance_id()), (enc.get("_games") as Dictionary).get(who[i].get_instance_id()).call("dark") if i == 2 and (enc.get("_games") as Dictionary).has(who[i].get_instance_id()) else "-"])
		if i > 0:
			print("HAIL open: no menu %s, paused %s, processing %s, scene %s" % [ranch.call("_no_other_menu_open"), paused, ranch.is_processing(), Cinematic.shared(self).get("playing")])
			Input.action_press(&"interact")
			for k in 6:
				await process_frame
			Input.action_release(&"interact")
			await _wait(3.0)
			print("HAIL after E: %s begun %s, live %s" % [ids[i], enc.call("under_way", who[i]), (enc.call("live_others", null) as Array).map(func(n: Node3D) -> String: return String(n.name))])
	print("HAIL_DONE")
	quit()
