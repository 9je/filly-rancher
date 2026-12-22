extends SceneTree
## PINKIE MET SAD, THE REAL FLOW: Day 2, the game places her itself, you walk up, the hunt starts her
## tea party, a bot plays it, she poofs and follows you.   -- --out=<abs dir>      SAD_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
var out := ""
var n := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	_run.call_deferred()


func _shoot() -> void:
	if DisplayServer.get_name() == "headless":
		n += 1
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(960, 540)
	img.save_jpg(out.path_join("%02d.jpg" % n), 0.9)
	n += 1


func _run() -> void:
	var ranch: Node3D = await Boot.boot(self)
	var story: Object = ranch.get("_game_state").get("story")
	for f in ["intro_mayor", "has_scoop", "met_fennel", "tour_done"]:
		story.call("set_flag", f)
	ranch.get("_world").call("set_elapsed", 1200.0 + 200.0)
	var hunt: Node = ranch.get("hunt")
	var enc: Node = hunt.get("encounters")
	var sp: Node = ranch.find_child("Spawner", true, false)
	hunt.get("canon").call("place_all", sp, {})
	var pinkies := []
	for p: Node in sp.call("get_spawned"):
		if p.call("get_data") != null and p.call("get_data").id in [&"pinkiepie", &"pinkamena"]:
			pinkies.append(p)
	print("SAD day=%s placed=%d flat=%s" % [ranch.get("_world").call("cycle_index"), pinkies.size(), pinkies.map(func(p: Node) -> String: return str(p.get("body_path")).get_file())])
	if pinkies.is_empty():
		print("SAD_DONE none")
		quit(1)
		return
	var pk: Node3D = pinkies[0]
	var player: CharacterBody3D = ranch.get("player")
	var rig: Node3D = enc.get("rig")
	player.global_position = pk.global_position + Vector3(0.6, 0.2, 0.8).normalized() * 9.0
	var d := pk.global_position - player.global_position
	rig.call("reset_look", atan2(-d.x, -d.z))
	for i in 30:
		await physics_frame
	await _shoot()
	var t := 0.0
	var next := 0.0
	var poof := -1.0
	while t < 55.0:
		await physics_frame
		t += 1.0 / 60.0
		var g: Node3D = (enc.get("_games") as Dictionary).get(pk.get_instance_id())
		var to := pk.global_position
		if g != null and is_instance_valid(g):
			var b: Dictionary = g.call("bot", true)
			to = b.get("to", player.global_position)
		var way := (to - player.global_position) * Vector3(1, 0, 1)
		if way.length() > 0.35 and poof < 0.0:
			rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-way.x, -way.z), 0.16)
			Input.action_press(&"move_forward")
		else:
			Input.action_release(&"move_forward")
		if poof < 0.0 and not pk.has_meta(&"sad_pinkie"):
			poof = t
			next = t
			print("SAD poof at %.1f s, body '%s', flag=%s" % [t, pk.get("body_path"), story.call("has_flag", "cine_pinkiepie")])
		if t >= next and n < 28:
			next = t + (0.45 if poof >= 0.0 or t > 14.5 else 4.0)
			await _shoot()
		if poof >= 0.0 and t > poof + 5.5:
			break
	print("SAD acting_left=%d" % pk.find_children("Acting", "", true, false).size())
	print("SAD end t=%.1f state=%s id=%s following=%s" % [t, pk.get("state"), pk.call("get_data").id, int(pk.get("state")) == 7])
	print("SAD_DONE")
	quit()
