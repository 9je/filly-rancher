extends "res://scenes/test/human_games.gd"
## HOW DO I START HER GAME (playtest 2026-12-26: "nurse red heart game didn't trigger or is it that spinny thing and
## you have to go farther")? You come from four sides, and go not to her but to what you see: each of her things in
## turn. You stop there, look about for six seconds, hop, press E. Does it begin?
##   godot --headless --fixed-fps 60 --path game -s res://scenes/test/start_probe.gd -- [--ponies=redheart] [--spots=1] [--other=1] (a neighbor 9 m off)
##   START <pony> spot <n>: began <n> of <n>, longest wait <s>; never at: <thing> <m from her> ...      HUMAN_DONE


func _one(id: StringName, at: Vector3, spot: int, _skill: StringName) -> void:
	var began := 0
	var tries := 0
	var worst := 0.0
	var never: Array[String] = []
	for side in 4:
		var seen := await _come(id, at, side, 0)
		var things: int = seen.get("things", 0)
		for k in mini(things, 4):
			var r: Dictionary = seen if k == 0 else await _come(id, at, side, k)
			tries += 1
			if r.get("began", false):
				began += 1
				worst = maxf(worst, r.secs)
			else:
				never.append("side %d %s" % [side, r.get("why", "?")])
	print("START %s spot %d: began %d of %d, longest wait %.1f s; never at: %s" % [id, spot, began, tries, worst, "; ".join(never)])


func _come(id: StringName, at: Vector3, side: int, k: int) -> Dictionary:
	seed(hash(id) + side * 7)
	var world: Object = ranch.get("_world")
	world.call("set_elapsed", 720.0 if id in [&"twilight"] else 200.0)
	for g: Variant in (enc.get("_games") as Dictionary).values():
		if is_instance_valid(g) and is_instance_valid(g.get("pony")):
			enc.call("_char_end", g.get("pony"))
	enc.set("_rest_at", Vector3.INF)
	for p: Node3D in sp.call("get_spawned"):
		sp.call("forget", p)
		p.queue_free()
	sp.set("owned_ids", Callable())
	sp.set("gone_ids", Callable())
	await process_frame
	await process_frame
	(sp.get("_arrivals") as Array).clear()
	var pony: CharacterBody3D = sp.call("spawn_guest", _data(id), {}, at + Vector3(0, 0.05, 0))
	if pony == null:
		return {"why": "no pony"}
	pony.remove_meta(&"canon_id")
	if args.has("other"):
		var o: Node3D = sp.call("spawn_guest", _data(&"caramel" if id != &"caramel" else &"lyra"), {}, sp.call("_ground_point_at", at + Vector3(9, 0, 0)) if sp.has_method("_ground_point_at") else at + Vector3(9, 0.05, 0))
		if o != null:
			o.remove_meta(&"canon_id")
	var from := at + Vector3(cos(TAU * side / 4.0), 0, sin(TAU * side / 4.0)) * 18.0
	from.y = float(ranch.get("terrain").call("height_at", from.x, from.z)) + 0.2
	player.global_position = from
	player.velocity = Vector3.ZERO
	var g: CharGame = null
	for i in 600:
		await physics_frame
		player.global_position = from
		g = (enc.get("_games") as Dictionary).get(pony.get_instance_id())
		if g != null and i > 240:
			break
	if g == null:
		pony.queue_free()
		return {"why": "never set up"}
	var things: Array[Node3D] = []
	for n in g.get_children():
		if n is Node3D and not n is Camera3D and (n as Node3D).is_visible_in_tree() and not things.any(func(q: Node3D) -> bool: return CharGame.flat(q.global_position, n.global_position) < 2.0):
			things.append(n)
	var to: Vector3 = things[k].global_position if k < things.size() else pony.global_position
	var what := "%s at %.1f m from her" % [(things[k].get_meta(&"prop", things[k].name) if k < things.size() else "her"), CharGame.flat(to, pony.global_position)]
	var near := from
	# Up to it, not into it.
	var t := 0.0
	var stood := 0.0
	while stood < 14.0 and is_instance_valid(g):
		await physics_frame
		t += 1.0 / 60.0
		if not g.waiting():
			break
		var off := (to - near) * Vector3(1, 0, 1)
		if off.length() > 1.4:
			near += off.normalized() * 5.0 / 60.0
			near.y = float(ranch.get("terrain").call("height_at", near.x, near.z)) + 0.05
			player.global_position = near
		else:
			stood += 1.0 / 60.0
			if stood > 6.0:
				if int(stood * 60.0) == 400:
					RealInput.press(&"jump")
				elif int(stood * 60.0) == 410:
					RealInput.release(&"jump")
				elif int(stood * 60.0) == 540:
					RealInput.press(&"interact")
				elif int(stood * 60.0) == 545:
					RealInput.release(&"interact")
	var out := {"began": is_instance_valid(g) and not g.waiting(), "secs": stood, "things": things.size(),
		"why": what + (", you %.1f m from her" % CharGame.flat(player.global_position, pony.global_position)) + ("" if is_instance_valid(g) else ", PUT AWAY")}
	if is_instance_valid(pony):
		enc.call("_char_end", pony)
		sp.call("forget", pony)
		pony.queue_free()
	return out
