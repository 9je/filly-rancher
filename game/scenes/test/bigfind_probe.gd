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
	if pony == null and id == &"derpyhooves":
		# Her find is the crash scene by the Market (ranch._derpy_find, interactive only).
		r.get("player").global_position = Vector3(-59, 3, 22)
		r.call("_play_derpy_opening")
		for i in 2400:
			await physics_frame
			var cin := Cinematic.shared(self)
			if cin != null and cin.playing:
				cin.skip()
			if i % 60 == 0:
				for p in r.find_children("*", "CharacterBody3D", true, false):
					if p.has_method("get_data") and p.call("get_data") != null and StringName(p.call("get_data").id) == id:
						pony = p
			if pony != null and i > 300:
				break
	if pony == null:
		print("BIGFIND_FAIL %s not in the world" % id); quit(1); return
	print("BIGFIND_PONY ", pony)
	var player := r.get("player") as Node3D
	player.global_position = pony.global_position + Vector3(3, 1, 0)
	var t := 0.0
	var phase := "scene"
	var last_press := -1.0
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
			for i in 360:
				await physics_frame
			print("BIGFIND_OK %s won at %.1f s, following %s" % [id, t, pony.call("is_following")])
			await _loop(r, player, pony)
			quit(0); return
		var b: Dictionary = g.call("bot", true)
		var to: Vector3 = b.get("to", Vector3.INF)
		if to != Vector3.INF:
			var d := to - player.global_position; d.y = 0
			if d.length() > 0.3:
				player.global_position += d.normalized() * minf(d.length(), 6.0 / 60.0)
		# What the interact button calls (ranch._update_interaction -> encounters.work).
		if bool(b.get("act", false)) and t - last_press >= 0.3:
			last_press = t
			enc.call("work", true)
	var enc2: Object = r.get("hunt").get("encounters")
	var g2: Variant = enc2.get("_games").get(pony.get_instance_id())
	if g2 != null:
		print("BIGFIND_STATE phase %s misses %s bot %s player %s" % [g2.get("phase"), g2.get("misses"), g2.call("bot", true), player.global_position])
	print("BIGFIND_FAIL %s phase %s" % [id, phase]); quit(1)


## THE LOOP AFTER THE WIN: walk her home to a pen (she follows), the Depot places her, the
## bits come in. Prints LOOP_OK with the money, or LOOP_FAIL with the step that stopped.
func _loop(r: Node, player: Node3D, pony: Node3D) -> void:
	var pen: Node3D = null
	for slot in r.call("_plot_slots"):
		var b: Node3D = slot.get_built()
		if b != null and b.has_method("gate_point") and not bool(b.call("is_full")):
			pen = b
	if pen == null:
		# What a new player does: E on an empty plot, the free small pen.
		for slot in r.call("_plot_slots"):
			if slot.is_empty():
				r.call("_on_plot_chosen", load("res://data/plots/pen_small.tres"), slot)
				pen = slot.get_built()
				print("LOOP_BUILT a small pen at %s" % slot.global_position)
				break
	if pen == null:
		print("LOOP_FAIL no pen"); return
	var gate: Vector3 = pen.call("gate_point")
	for i in 30:
		await physics_frame
	print("LOOP_STATE paused %s cinematic %s hop_blocked %s menu %s" % [paused, Cinematic.is_playing(), player.get(&"hop_blocked"), r.call("_no_other_menu_open")])
	# Home in one step (a person steers round the houses; the probe does not): the player
	# a few metres out from the gate, she just behind.
	var outv := gate - (pen as Node3D).global_position
	outv.y = 0
	outv = outv.normalized()
	player.global_position = gate + outv * 3.0 + Vector3(0, 0.5, 0)
	pony.global_position = gate + outv * 5.0 + Vector3(0, 0.5, 0)
	var t := 0.0
	while t < 120.0 and is_instance_valid(pony) and pony.call("is_following"):
		await physics_frame
		t += 1.0 / 60.0
		# Headless runs are not "interactive", so the ranch skips this tick: run it here.
		r.call("_pen_followers_at_gates", 1.0 / 60.0)
		var d := gate - player.global_position
		d.y = 0
		if d.length() > 0.5:
			player.global_position += d.normalized() * minf(d.length(), 5.0 / 60.0)
			player.global_position.y = float(r.get("terrain").call("height_at", player.global_position.x, player.global_position.z)) + 0.1
	if is_instance_valid(pony) and pony.call("is_following"):
		print("LOOP_FAIL still following after %.0f s, %.1f m from the gate, she is %.1f m behind" % [t, player.global_position.distance_to(gate), pony.global_position.distance_to(player.global_position)]); return
	print("LOOP_PENNED after %.0f s" % t)
	for i in 180:
		await physics_frame
	# What the Depot's rows offer (ranch._penned_rows), as the menu would.
	var rows: Array = r.call("_penned_rows")
	print("LOOP_ROWS ", rows.map(func(x): return [x.get("uid"), x.get("name")]))
	var uid: StringName = StringName(str(rows[0].get("uid"))) if not rows.is_empty() else &""
	var before: int = int(r.call("_current_bits"))
	var res: Dictionary = r.call("deliver_pony", uid)
	for i in 120:
		await physics_frame
	var after: int = int(r.call("_current_bits"))
	print("LOOP_%s placed %s, bits %d -> %d (%s)" % ["OK" if bool(res.get("ok")) else "FAIL", res.get("name"), before, after, res])
