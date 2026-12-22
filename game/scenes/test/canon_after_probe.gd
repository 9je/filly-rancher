extends SceneTree
## AFTER A CANON PONY'S SCENE, IS HER GAME THERE (N51 "Trixie scene then no game", N52 "no idea
## where she is")? For each: the player where her scene leaves you, the scene's own hand-back
## (canon_scenes.gd), then nothing pressed. Her game must begin by itself, near and in view.
##   AFTER <id> dist <m> ahead <cos> game <begins after s, or NONE>     AFTER_DONE <n ok>/<n>
const CanonSpots := preload("res://encounters/canon_spots.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await preload("res://scenes/test/ps_boot.gd").boot(self)
	for i in 1500:
		if bool(ranch.get("boot_done")):
			break
		await process_frame
	var player := ranch.get("player") as CharacterBody3D
	var story: Object = ranch.call("get_story")
	story.call("set_flag", "has_scoop")
	var hunt := ranch.get("hunt") as Node
	var canon: Node = hunt.get("canon")
	canon.set("player", player)
	var spawner := ranch.get("spawner") as Node
	var world: Object = ranch.get("_world")
	world.set("elapsed", 0.0)
	var ok := 0
	var n := 0
	for id: StringName in CanonSpots.ids():
		n += 1
		var terrain: Object = ranch.get("terrain")
		var gy := func(x: float, z: float) -> float: return float(terrain.call("height_at", x, z))
		var at := CanonSpots.spot_of(id, gy)
		var pony: Node3D = null
		for p: Node in spawner.call("get_spawned"):
			if is_instance_valid(p) and p.has_meta(&"canon_id") and StringName(p.get_meta(&"canon_id")) == id:
				pony = p
		if pony == null:
			pony = spawner.call("spawn_guest", spawner.call("data_for", id) if spawner.has_method("data_for") else load("res://data/ponies/%s.tres" % id), {}, at + Vector3(0, 0.3, 0), 0.0)
		if pony == null:
			print("AFTER %s could not be stood up" % id)
			continue
		var talk := at + CanonSpots.you_dir(id) * 3.6
		talk.y = float(gy.call(talk.x, talk.z)) + 0.4
		canon.set("busy", true)
		ranch.call("_place_player", talk, 0.0)
		for i in 20:
			await physics_frame
		canon.call("_hand_back", pony, id)
		canon.set("busy", false)
		for m: StringName in [&"canon_id", &"pinned"]:
			if pony.has_meta(m):
				pony.remove_meta(m)
		pony.set_meta(&"first_turn", true)
		pony.set(&"scene_hold", false)
		pony.set(&"trust_engaged", false)
		var to := pony.global_position - player.global_position
		to.y = 0.0
		var vis := player.get_node(^"Visuals") as Node3D
		var ahead := (-vis.global_basis.z).dot(to.normalized())
		var enc: Object = hunt.get("encounters")
		var t := -1.0
		for i in 600:
			await physics_frame
			if is_instance_valid(pony) and bool(enc.call("active", pony)):
				t = i / 60.0
				break
		print("AFTER %s dist %.1f ahead %.2f game %s" % [id, to.length(), ahead, "NONE" if t < 0.0 else "%.1f" % t])
		if t < 0.0:
			print("AFTER   why: valid %s huntable %s in list %s handles %s near %s room %s blocked %s" % [is_instance_valid(pony),
				hunt.call("_huntable", pony), (hunt.get("ponies") as Callable).call().has(pony), enc.call("handles", pony),
				enc.call("busy_near", pony), (hunt.get("beam") as Object).call("has_follow_room"), player.get(&"hop_blocked")])
		if t >= 0.0 and to.length() < 12.0 and ahead > 0.7:
			ok += 1
		if is_instance_valid(pony):
			enc.call("_char_end", pony)
			pony.queue_free()
		await process_frame
	print("AFTER_DONE %d/%d" % [ok, n])
	quit(0)
