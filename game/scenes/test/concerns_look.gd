extends SceneTree
## The owner's concerns of 2026-12-24, looked at: the pause page's next step, a pony placed on Day 5 and the tag she leaves,
## their sun first seen on the beach and on the train.   -- --frames=<abs> --every=0.5   CONCERNS_DONE
var ranch: Node
var player: CharacterBody3D


func _initialize() -> void:
	_run.call_deferred()


func _wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await physics_frame


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	player = ranch.get("player")
	var story: Object = ranch.call("get_story")
	for f in ["has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery", "tour_done"]:
		story.call("set_flag", f)
	ranch.get("_world").call("set_elapsed", 5.0 * 1200.0 + 300.0)
	await _wait(3.0)
	var menu: Node = ranch.get("pause_menu")
	menu.call("open")
	await _wait(1.5)
	print("CONCERNS next: ", ranch.call("next_words"))
	menu.call("close")
	# Placed from Day 3 on: she is coins, and her tag is left.
	var depot := ranch.get_node(^"Buildings/Depot") as Node3D
	var crate: Vector3 = ranch.call("crate_position")
	ranch.call("_place_player", crate + depot.global_basis.z * 5.0 + Vector3(0, 0.1, 0), depot.global_rotation.y)
	var body: Node3D = ranch.get("spawner").call("spawn_guest", load("res://data/ponies/lyra.tres"), {}, crate + depot.global_basis.z * 1.5)
	await _wait(2.0)
	ranch.call("_poof_to_coins", body)
	await _wait(5.0)
	for place: Array in [["tide_beach", "bch_wreck"], ["tide_beach", "bch_pipe"], ["appleloosa", ""]]:
		var there := ranch.call(place[0]) as Node3D
		if there == null:
			print("CONCERNS no ", place[0])
			continue
		there.call("show_for_probe")
		await _wait(3.0)
		there.set("inside", true)
		for n: Node3D in get_nodes_in_group(&"acres_suns"):
			if not there.is_ancestor_of(n) or (story.call("get_var", "suns_seen", []) as Array).has(n.get_meta(&"sun_place")):
				continue
			var eye := Camera3D.new()
			root.add_child(eye)
			var at := n.global_position + Vector3(0, 2.4, 0)
			eye.global_position = at + n.global_basis.z.normalized() * 11.0 + Vector3(0, 1.5, 0)
			eye.look_at(at)
			eye.fov = 60.0
			eye.make_current()
			await _wait(3.0)
			print("CONCERNS %s %s in view=%s free=%s seen=%s" % [n.get_meta(&"sun_place"), n.get_parent().name, n.is_visible_in_tree(), ranch.call("scene_free"), story.call("get_var", "suns_seen", [])])
			eye.queue_free()
		there.set("inside", false)
	print("CONCERNS_DONE")
	quit()
