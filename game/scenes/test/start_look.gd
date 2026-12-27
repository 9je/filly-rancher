extends "res://scenes/test/start_probe.gd"
## The same walk with the keys held, filmed from your own camera: --ponies=redheart --thing=Bunny (what you go to; her, if
## there is no such thing) --side=0..3 --secs=16 --frames=<abs> --every=0.5 [--was=<old script>]     LOOKED <what>   HUMAN_DONE


func _one(id: StringName, at: Vector3, spot: int, _skill: StringName) -> void:
	var side := int(args.get("side", "0"))
	# (Sets her out, and says what it is that you see; then she is put away, and it is walked.)
	seed(hash(id) + side * 7)
	for p: Node3D in sp.call("get_spawned"):
		sp.call("forget", p)
		p.queue_free()
	sp.set("owned_ids", Callable())
	sp.set("gone_ids", Callable())
	await process_frame
	await process_frame
	(sp.get("_arrivals") as Array).clear()
	var pony: CharacterBody3D = sp.call("spawn_guest", _data(id), {}, at + Vector3(0, 0.05, 0))
	pony.remove_meta(&"canon_id")
	var from := at + Vector3(cos(TAU * side / 4.0), 0, sin(TAU * side / 4.0)) * 17.0
	from.y = float(ranch.get("terrain").call("height_at", from.x, from.z)) + 0.2
	player.global_position = from
	player.velocity = Vector3.ZERO
	var to0 := at - from
	rig.call("reset_look", atan2(-to0.x, -to0.z))
	var t := 0.0
	var next := 0.0
	var secs := float(args.get("secs", "16"))
	var g: CharGame = null
	var said := false
	while t < secs:
		await physics_frame
		t += 1.0 / 60.0
		if g == null or not is_instance_valid(g):
			g = (enc.get("_games") as Dictionary).get(pony.get_instance_id())
		var goal := pony.global_position
		if g != null:
			for n in g.get_children():
				if n is Node3D and String(n.name).begins_with(String(args.get("thing", "Bunny"))):
					goal = (n as Node3D).global_position
					break
			if not g.waiting() and not said:
				said = true
				print("LOOKED begins at %.1f s, you %.1f m from her" % [t, CharGame.flat(player.global_position, pony.global_position)])
		var d := (goal - player.global_position) * Vector3(1, 0, 1)
		if t > 4.0 and d.length() > 1.6 and (g == null or g.waiting()):
			rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), 0.15)
			RealInput.press(&"move_forward")
		else:
			RealInput.release(&"move_forward")
		if t >= next and args.has("frames"):
			next += float(args.get("every", "0.5"))
			await _picture(id, t)
	RealInput.release(&"move_forward")
	print("LOOKED %s spot %d side %d: %s, %.1f m from her" % [id, spot, side, "begun" if said else "NEVER BEGAN", CharGame.flat(player.global_position, pony.global_position)])
	enc.call("_char_end", pony)
	sp.call("forget", pony)
	pony.queue_free()
