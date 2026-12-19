extends SceneTree
## Can the player walk into a locked region? From 24 sides the real player gallops at the
## centre for 6 s with real input (move_forward), a probe camera aiming her.
const BootIntentScript := preload("res://world/boot_intent.gd")
var who := &"orchard"
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--region="):
			who = StringName(a.substr(9))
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
	var cs: Node = r.get("creation_screen")
	if cs != null and bool(cs.call("is_open")):
		cs.call("confirm")
	for i in 30:
		await process_frame
	paused = false
	var terrain: Object = r.get("terrain")
	var player := r.get("player") as CharacterBody3D
	var f: Variant = null
	for x in r.call("get_region_fences"):
		if x.region().id == who:
			f = x
	var c: Vector2 = f.region().centre
	var R: float = f.ring_radius()
	var cam := Camera3D.new()
	r.add_child(cam)
	var inside := []
	for i in 24:
		var a := TAU * i / 24.0
		var d := Vector3(cos(a), 0, -sin(a))
		var p := Vector3(c.x, 0, c.y) + d * (R + 4.0)
		p.y = float(terrain.call("height_at", p.x, p.z)) + 0.5
		player.global_position = p
		player.velocity = Vector3.ZERO
		Input.action_press(&"move_forward")
		Input.action_press(&"gallop")
		for t in 360:
			if t % 40 == 20:
				Input.action_press(&"jump")
			elif t % 40 == 24:
				Input.action_release(&"jump")
			cam.global_position = player.global_position + d * 4.0 + Vector3(0, 2, 0)
			cam.look_at(player.global_position - d * 4.0, Vector3.UP)
			cam.make_current()
			await physics_frame
		Input.action_release(&"move_forward")
		Input.action_release(&"gallop")
		var q := player.global_position
		var dd := Vector2(q.x, q.z).distance_to(c)
		if dd < R - 0.5:
			inside.append("%d deg got to %.0f m from centre at (%.0f,%.0f)" % [i * 15, dd, q.x, q.z])
		elif i % 6 == 0:
			print("FENCE_WALK %d deg stopped %.1f m from centre (ring %.1f)" % [i * 15, dd, R])
	print("FENCE_WALK %s open %s: %d of 24 got in: %s" % [who, f.is_open(), inside.size(), "; ".join(inside)])
	quit(0)
