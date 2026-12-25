extends SceneTree
## THE ODD THINGS (world/odd_things.gd): each stood before, used, and seen.   -- [--out=<abs>]   ODD_DONE
var out := ""
var cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _shot(n: String) -> void:
	if out != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, n])


func _wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await physics_frame


func _look(at: Vector3, from: Vector3) -> void:
	cam.global_position = from
	cam.look_at(at)
	cam.make_current()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out=") and DisplayServer.get_name() != "headless":
			out = a.substr(6)
			DirAccess.make_dir_recursive_absolute(out)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var player := ranch.get("player") as CharacterBody3D
	var eco: Object = ranch.get("_economy")
	eco.call("grant", 50)
	var odd: Node3D = ranch.call("odd_things")
	await _wait(2.0)
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	cam = Camera3D.new()
	cam.fov = 45.0
	root.add_child(cam)
	var all := ["door", "muffin", "sprite", "rock", "well", "scope", "ball", "cloud", "pins"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			all = Array(a.substr(7).split(","))
	if "hi" in all:
		all.erase("hi")
		await _say_hi(ranch, player)
	for id: String in all:
		var at: Vector3 = odd.call("_spot", id)
		ranch.call("_place_player", at + Vector3(0, 0.2, 9.0), 0.0)
		odd.call("tick", 0, 1)
		var hold := (odd.get("_nodes") as Dictionary)[id] as Node3D
		await _wait(0.2)
		at = hold.global_position
		var f := hold.global_basis.z
		if id == "scope":
			_look(at + Vector3(0, 0.6, 0), at + Vector3(2.4, 1.6, 3.4))
			await _wait(4.0)
			await _shot("scope_0")
			ranch.call("_place_player", at + Vector3(0, 0.2, 3.0), 0.0)
			await _wait(0.4)
			await _shot("scope_1")
			await _wait(1.0)
			print("ODD scope seen=%s" % [odd.call("seen")])
			continue
		var by := at + f * float({"well": 3.0, "stone": -1.2, "cannon": -1.7}.get(id, 1.5))
		if id == "hen":
			by = (odd.get("more") as Node).call("place", id, hold) + f * 1.3
		ranch.call("_place_player", ranch.call("_ground_point", by) + Vector3(0, 0.1, 0), atan2(f.x, f.z))
		await _wait(0.5)
		_look(at + Vector3(0, 0.6, 0), at + f * 4.2 + f.cross(Vector3.UP) * 2.2 + Vector3(0, 1.7, 0))
		await _wait(0.3)
		await _shot("%s_0" % id)
		var n: int = {"door": 2, "muffin": 1, "sprite": 6, "rock": 6, "well": 1, "ball": 3, "cloud": 3, "pins": 3,
			"couch": 3, "bench": 2, "band": 5, "cannon": 3, "hen": 2, "stone": 4, "letter": 4, "echo": 4}[id]
		for k in n:
			if id == "cloud" and k > 0:
				at = hold.global_position
				ranch.call("_place_player", ranch.call("_ground_point", at + f * 1.5) + Vector3(0, 0.1, 0), atan2(f.x, f.z))
				_look(at + Vector3(0, 1.3, 0), at + f * 4.4 + f.cross(Vector3.UP) * 3.4 + Vector3(0, 1.7, 0))
				await _wait(1.2)
			if id in ["hen", "letter"] and k > 0:
				at = (odd.get("more") as Node).call("place", id, hold)
				ranch.call("_place_player", ranch.call("_ground_point", at + f * 1.3) + Vector3(0, 0.1, 0), atan2(f.x, f.z))
				_look(at + Vector3(0, 0.6, 0), at + f * 4.4 + f.cross(Vector3.UP) * 2.2 + Vector3(0, 1.7, 0))
				await _wait(0.4)
			if id == "stone" and k == 0:
				_look(at + f * 4.0 + Vector3(0, 0.2, 0), at + f * 1.0 - f.cross(Vector3.UP) * 6.5 + Vector3(0, 3.0, 0))
			if id == "pins" and k == 2:
				_look(at + f * 2.5 + Vector3(0, 0.7, 0), at - f * 1.6 + f.cross(Vector3.UP) * 1.2 + Vector3(0, 1.5, 0))
			print("ODD %s offer='%s' use=%s you=%.1f away" % [id, odd.call("offer", player.global_position), odd.call("use"), player.global_position.distance_to(at)])
			await _wait({"door": 1.6, "muffin": 3.2, "sprite": 1.0, "rock": 1.7, "well": 4.4, "ball": 1.1, "cloud": 0.7, "pins": 2.9,
				"couch": 1.6, "bench": 2.2, "band": 0.6 if k < 4 else 3.5, "cannon": 1.7, "hen": 2.8, "stone": 1.1 if k < 3 else 3.4, "letter": 1.0, "echo": 2.4}[id])
			await _shot("%s_%d" % [id, k + 1])
			await _wait({"sprite": 0.1, "ball": 2.4, "pins": 4.0, "couch": 3.4, "bench": 4.6, "band": 0.8, "stone": 3.4, "letter": 3.4}.get(id, 2.2))
	if all.size() < 9:
		print("ODD seen=%s" % [odd.call("seen")])
		print("ODD_DONE")
		quit()
		return
	ranch.set("_interactive", false)
	for d in range(1, 9):
		_look(Vector3(0, 500, 0), Vector3(0, 400, 1))
		ranch.call("_place_player", ranch.call("_ground_point", Vector3(-75, 0, -20)) + Vector3(0, 0.1, 0), 0.0)
		await _wait(0.2)
		odd.call("tick", 0, d)
		var g: Array = odd.get("_gnomes")
		print("ODD gnome day %d stop %d at %s" % [d, odd.get("_gnome_stop"), (g[0] as Node3D).global_position if not g.is_empty() else null])
		if d in [1, 6, 7] and not g.is_empty():
			var p := (g[0] as Node3D).global_position
			_look(p + Vector3(0, 0.4, 0), p + (g[0] as Node3D).global_basis.z * 4.0 + Vector3(1.4, 1.2, 0))
			await _wait(0.2)
			await _shot("gnome_%d" % d)
		if d == 6:
			ranch.call("_place_player", (g[0] as Node3D).global_position + Vector3(0, 0.2, 1.2), 0.0)
			await _wait(0.2)
			print("ODD kick offer='%s' use=%s" % [odd.call("offer", player.global_position), odd.call("use")])
			await _wait(0.8)
			await _shot("gnome_kick")
			await _wait(2.5)
	print("ODD seen=%s" % [odd.call("seen")])
	print("ODD_DONE")
	quit()


## Nothing in the saddlebag, and E at a pen where two live: twice, with the key.
func _say_hi(ranch: Node, player: CharacterBody3D) -> void:
	var slot: Node = (ranch.call("_plot_slots") as Array)[1]
	if slot.has_method("set_overgrown"):
		slot.call("set_overgrown", false)
	slot.call("build", load("res://data/plots/pen_grand.tres"))
	var pen: Node3D = slot.call("get_built")
	ranch.set("_interactive", true)
	for id: StringName in [&"cheerilee", &"fluttershy"]:
		var inst := PonyInstance.create(id)
		(ranch.get("_game_state") as Object).call("add_pony", inst)
		pen.call("add_pony", inst)
	ranch.call("_place_player", ranch.call("_ground_point", pen.global_position + Vector3(1.2, 0, 4.4)) + Vector3(0, 0.1, 0), 0.0)
	await _wait(3.0)
	_look(pen.global_position + Vector3(0, 0.9, 1.0), pen.global_position + Vector3(4.6, 2.6, 9.5))
	for k in 2:
		print("ODD hi offers %s" % [ranch.call("current_interaction")])
		Input.action_press(&"interact")
		await _wait(0.15)
		Input.action_release(&"interact")
		await _wait(1.5)
		for b in get_nodes_in_group(&"penned"):
			var to := player.global_position - (b as Node3D).global_position
			var v := ((b as Node).get_node(^"Visuals") as Node3D).global_basis.z * -1.0
			print("ODD hi %s turned %.0f degrees off you, moves %.1f" % [(b as Node).name, rad_to_deg(Vector2(v.x, v.z).angle_to(Vector2(to.x, to.z))), (b as CharacterBody3D).velocity.length()])
		await _wait(2.5)
