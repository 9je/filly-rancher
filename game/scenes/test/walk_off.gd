extends SceneTree
## What the cast do when a film's set is struck under them (systems/after_scene.gd, homeward.gd), seen by the game's own lens.
##   -- [--frames=<abs dir>]   WALKOFF <s> <who> <m from where the film left her>   WALKOFF_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node3D = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var player: Node3D = ranch.get("player")
	ranch.call("_place_player", ranch.call("_ground_point", Vector3(-6, 3, 40)), 0.0)
	for i in 60:
		await process_frame
	var set_ := Node3D.new()
	ranch.add_child(set_)
	var from := {}
	for w: Array in [[&"pinkiepie", Vector3(-1.2, 0, -4.0)], [&"lyra", Vector3(1.2, 0, -4.4)]]:
		var a := StageActor.spawn(set_, w[0], ranch.call("_ground_point", player.global_position + w[1]), 180.0)
		from[w[0]] = a.global_position
	for i in 10:
		await process_frame
	var mid := player.global_position + Vector3(0, 1.0, -4.0)
	await Cinematic.shared(self).play([{"from": mid + Vector3(0.5, 0.4, 4.5), "look": mid, "time": 1.2, "ease": "hold", "fov": 45.0}], {"freeze": [player], "host": ranch})
	set_.queue_free()
	for i in 12:
		for k in 30:
			await process_frame
		for n: Node in get_nodes_in_group(&"goes_home"):
			var a := n.get_parent() as StageActor
			print("WALKOFF %.1f %s %.1f m" % [(i + 1) * 0.5, a.id, a.global_position.distance_to(from[a.id])])
		if out != "" and DisplayServer.get_name() != "headless":
			root.get_texture().get_image().save_jpg(out.path_join("f_%04d.jpg" % i), 0.88)
	print("WALKOFF_DONE")
	quit()
