extends SceneTree
## THE SCENES NO OTHER PROBE STARTS, each called as the game calls it, one after another, for tools/stage_watch.py.
##   -- [--only=twist,sky,...]      CALLS_DONE
var ranch: Node
var player: Node3D
var only: Array = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
	_run.call_deferred()


func _wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await physics_frame
		t += 1.0 / 60.0


## Till nothing plays, `least` seconds at least.
func _over(least := 1.0) -> void:
	await _wait(least)
	while Cinematic.is_playing():
		await physics_frame
	await _wait(0.5)


func _to(at: Vector2, face := 0.0) -> void:
	ranch.call("_place_player", (ranch.call("_ground_point", Vector3(at.x, 3.0, at.y)) as Vector3) + Vector3(0, 0.1, 0), face)
	await _wait(1.0)


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	player = ranch.get("player")
	var story: Object = ranch.call("get_story")
	for f in ["has_scoop", "met_fennel", "depot_explained", "cab_intro"]:
		story.call("set_flag", f)
	await _over(1.0)
	var home := Vector2(player.global_position.x, player.global_position.z)
	var all := {
		"sky": func() -> void: (ranch.get("sky_events") if ranch.get("sky_events") != null else _sky()).call("derpy_crash"),
		"boom": func() -> void: (ranch.get("sky_events") if ranch.get("sky_events") != null else _sky()).call("sonic_rainboom"),
		"sighting": func() -> void:
			var h: Object = ranch.get("happenings")
			h.call("film_sighting", load("res://data/ponies/lyra.tres"), ranch.call("_ground_point", player.global_position + Vector3(22, 3, 8)), ""),
		"debt": func() -> void: ranch.call("_on_debt_cleared"),
		"gate": func() -> void:
			var f: Array = ranch.call("get_region_fences")
			(ranch.get("_region_reveals") as Array).append(f[0])
			ranch.call("_tick_region_reveal"),
		"cart": func() -> void:
			var who: Array[String] = ["Bonnie", "Clover"]
			for s: Node3D in ranch.call("_plot_slots"):
				if s.call("get_built") != null:
					ranch.call("_cart_cinematic", (s.call("get_built") as Node3D).global_position, who)
					break,
		"bong": func() -> void: ranch.call("play_spike_bong"),
		"twist": func() -> void: ranch.call("play_twist"),
		"bloom": _bloom,
	}
	for k: String in all:
		if not only.is_empty() and not only.has(k):
			continue
		print("CALLS ", k)
		if k in ["sky", "boom", "sighting"]:
			await _to(home)
		if k == "bong":
			var sp: Node3D = ranch.get("spike")
			await _to(Vector2(sp.global_position.x + 1.4, sp.global_position.z + 1.6))
		(all[k] as Callable).call()
		await _over(3.0)
	print("CALLS_DONE")
	quit()


func _sky() -> Node:
	for n: Node in ranch.find_children("*", "", true, false):
		if n.has_method("derpy_crash"):
			return n
	return null


func _bloom() -> void:
	for s: Node3D in ranch.call("_plot_slots"):
		var pen: Node = s.call("get_built")
		if pen == null:
			continue
		var inst: PonyInstance = PonyInstance.create(&"bonbon")
		(ranch.get("_game_state") as Object).call("add_pony", inst)
		pen.call("add_pony", inst)
		await _to(Vector2((pen as Node3D).global_position.x, (pen as Node3D).global_position.z + 9.0))
		await _wait(1.0)
		ranch.call("_bloom_ceremony", inst)
		return
