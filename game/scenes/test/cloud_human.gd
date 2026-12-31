extends "res://scenes/test/cloud_play.gd"
## CLOUDSDALE PLAYED BY SOMEBODY: curves, hops, stops to look, keys still down when a scene begins. Real keys.
##   -- --out=<abs> --every=0 [--seed=1] [--from=..] [--to=..]     CLOUD_DONE
## JERK: a body moved farther in one frame than it can go, with no cut of the lens to hide it. LOST: so long with nothing to do offered.
var rng := RandomNumberGenerator.new()
var _heads := {}
var _lens := Transform3D.IDENTITY
var _said := {}
var _still := 0.0


func _run() -> void:
	rng.seed = 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			rng.seed = a.substr(7).to_int()
	_watch()
	await super()


func _head(n: Node3D) -> Vector3:
	var sk := n.find_children("*", "Skeleton3D", true, false)
	if sk.is_empty():
		return n.global_position
	var s := sk[0] as Skeleton3D
	return s.global_transform * s.get_bone_global_pose(s.find_bone("Head")).origin


func _watch() -> void:
	while true:
		await process_frame
		if tale == null or player == null or not bool(city.get("inside")):
			continue
		var cam := root.get_viewport().get_camera_3d()
		if cam == null:
			continue
		var x := cam.global_transform
		var cut := x.origin.distance_to(_lens.origin) > 1.5 or x.basis.get_rotation_quaternion().angle_to(_lens.basis.get_rotation_quaternion()) > 0.35
		_lens = x
		for k: String in ["player", "guide", "her"]:
			var n := (player if k == "player" else tale.get(k)) as Node3D
			if not is_instance_valid(n) or not n.is_visible_in_tree():
				_heads.erase(k)
				continue
			var h := _head(n)
			if _heads.has(k) and not cut and h.distance_to(_heads[k]) > 0.45 and h.distance_to(x.origin) < 25.0 and x.basis.z.dot(x.origin - h) > 0.0:
				var key := "%s %s %s" % [k, tale.get("mode"), Cinematic.is_playing()]
				_said[key] = int(_said.get(key, 0)) + 1
				if _said[key] in [1, 2, 10, 50, 200]:
					mark("JERK %s head %.2f m x%d film=%s mode=%s at %.1v" % [k, h.distance_to(_heads[k]), _said[key], Cinematic.is_playing(), tale.get("mode"), here()])
			_heads[k] = h


func walk(to: Vector3, near := 0.9, limit := 20.0, hop := false, stop := Callable()) -> bool:
	# (Bouncing up the steps and on to a cloud is aimed at: only the walks wander.)
	if hop or limit < 6.0:
		return await super(to, near, limit, hop, stop)
	var goal: Vector3 = city.call("at", to)
	var end := ms() + int(limit * 1700.0)
	var bow := rng.randf_range(-0.5, 0.5)
	var up := rng.randf_range(0.8, 3.0)
	var look := rng.randf_range(2.0, 6.0)
	var stuck := 0.0
	var was := player.global_position
	hold(&"sprint", rng.randf() < 0.6)
	while ms() < end:
		await physics_frame
		if stop.is_valid() and bool(stop.call()):
			break
		if Cinematic.is_playing():
			continue
		var left := flat(goal, player.global_position)
		if left < near:
			hold(&"move_forward", false)
			hold(&"sprint", false)
			return true
		up -= 1.0 / 60.0
		look -= 1.0 / 60.0
		if look < 0.0:
			look = rng.randf_range(4.0, 9.0)
			hold(&"move_forward", false)
			await create_timer(rng.randf_range(0.2, 0.8)).timeout
		if up < 0.0:
			up = rng.randf_range(1.2, 4.0)
			await tap(&"jump")
		var d := goal - player.global_position
		rig.call("reset_look", atan2(-d.x, -d.z) + bow * clampf((left - 2.0) / 6.0, 0.0, 1.0))
		hold(&"move_forward", true)
		stuck = stuck + 1.0 / 60.0 if player.global_position.distance_to(was) < 0.02 else 0.0
		was = player.global_position
		if stuck > 0.6:
			stuck = 0.0
			var side: StringName = &"move_left" if rng.randf() < 0.5 else &"move_right"
			hold(side, true)
			await create_timer(rng.randf_range(0.3, 0.7)).timeout
			hold(side, false)
	hold(&"move_forward", false)
	hold(&"sprint", false)
	if limit > 3.0 and not stop.is_valid():
		mark("STUCK going to %s at %s" % [to, here()])
	return false
