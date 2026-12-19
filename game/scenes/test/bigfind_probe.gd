extends SceneTree
## A big find hands over to her own game (friends build, 2026-12-18): Day 2, beside Rarity,
## her scene plays, then her game runs to a win with the game's own bot driving the button.
const BootIntentScript := preload("res://world/boot_intent.gd")
var id := &"rarity"
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--who="):
			id = StringName(a.substr(6))
	_run.call_deferred()
func _run() -> void:
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	var r: Node = null
	for i in 1500:
		await process_frame
		r = current_scene
		if r != null and bool(r.get("boot_done")):
			break
	print("BIGFIND_BOOTED")
	var cs: Node = r.get("creation_screen")
	if cs != null and bool(cs.call("is_open")):
		cs.call("confirm")
	r.call("get_story").call("set_flag", "has_scoop")
	await process_frame
	var pony: Node3D = null
	for p in r.find_children("*", "Node3D", true, false):
		if p.has_meta(&"canon_id") and StringName(p.get_meta(&"canon_id")) == id:
			pony = p
	if pony == null:
		print("BIGFIND_FAIL %s not in the world" % id); quit(1); return
	print("BIGFIND_PONY ", pony)
	var player := r.get("player") as Node3D
	player.global_position = pony.global_position + Vector3(3, 1, 0)
	var t := 0.0
	var phase := "scene"
	while t < 90.0:
		await physics_frame
		t += 1.0 / 60.0
		var cin := Cinematic.shared(self)
		if cin != null and cin.playing:
			cin.skip()
			continue
		var enc: Object = r.get("hunt").get("encounters") if r.get("hunt") != null else null
		if enc == null:
			continue
		var g: Variant = enc.get("_games").get(pony.get_instance_id())
		if int(t * 60) % 120 == 0:
			print("BIGFIND_T %.0f canon %s g %s dist %.1f" % [t, pony.has_meta(&"canon_id"), g, player.global_position.distance_to(pony.global_position)])
		var vis := player.get_node_or_null(^"Visuals") as Node3D
		if vis != null and g == null:
			var tp := pony.global_position; tp.y = vis.global_position.y
			if tp.distance_to(vis.global_position) > 0.1:
				vis.look_at(tp, Vector3.UP)
		if g == null:
			# Walk up and press, as a player would.
			player.global_position = pony.global_position + (player.global_position - pony.global_position).normalized() * 1.8
			Input.action_press(&"interact"); await physics_frame; Input.action_release(&"interact")
			continue
		if phase == "scene":
			phase = "game"; print("BIGFIND_GAME_STARTED %s at %.1f s" % [id, t])
		if bool(g.get("won")):
			print("BIGFIND_OK %s won at %.1f s" % [id, t]); quit(0); return
		var b: Dictionary = g.call("bot", true)
		var to: Vector3 = b.get("to", Vector3.INF)
		if to != Vector3.INF:
			var d := to - player.global_position; d.y = 0
			if d.length() > 0.3:
				player.global_position += d.normalized() * minf(d.length(), 6.0 / 60.0)
		if bool(b.get("act", false)) and int(t * 60) % 18 == 0:
			Input.action_press(&"interact"); await physics_frame; Input.action_release(&"interact")
	var enc2: Object = r.get("hunt").get("encounters")
	var g2: Variant = enc2.get("_games").get(pony.get_instance_id())
	if g2 != null:
		print("BIGFIND_STATE phase %s misses %s bot %s player %s" % [g2.get("phase"), g2.get("misses"), g2.call("bot", true), player.global_position])
	print("BIGFIND_FAIL %s phase %s" % [id, phase]); quit(1)
