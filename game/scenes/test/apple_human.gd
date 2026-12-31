extends "res://scenes/test/apple_play.gd"
## APPLELOOSA PLAYED BY SOMEBODY: runs, hops, looks about, goes off the way, holds keys on into scenes. Real keys.
##   -- --out=<abs> --every=0 --part=salt|goals [--from=..] [--seed=1]     HUMAN_DONE
## JERK: a body or the lens moved farther in one frame than anything there can go, with no cut of the lens to hide it.
## LOST: so long with nothing on the screen or in the world that says what to do next.
var rng := RandomNumberGenerator.new()
var part := "goals"
var _heads := {}
var _lens := Transform3D.IDENTITY
var _said := {}
var _lost := 0.0
var _what := ""


func _run() -> void:
	rng.seed = 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = a.substr(7)
		if a.begins_with("--seed="):
			rng.seed = a.substr(7).to_int()
	_watch()
	await super()


func _count() -> void:
	pass


func mark(s: String) -> void:
	print("HUM %6.1f s  %s" % [Engine.get_physics_frames() / 60.0, s])


func _head(n: Node3D) -> Vector3:
	var sk := n.find_children("*", "Skeleton3D", true, false)
	if sk.is_empty():
		return n.global_position
	var s := sk[0] as Skeleton3D
	return s.global_transform * s.get_bone_global_pose(s.find_bone("Head")).origin


func _watch() -> void:
	while true:
		await process_frame
		if tale == null or player == null or not bool(town.get("inside")):
			continue
		var cam := root.get_viewport().get_camera_3d()
		if cam == null:
			continue
		var x := cam.global_transform
		var moved := x.origin.distance_to(_lens.origin)
		var turned := x.basis.get_rotation_quaternion().angle_to(_lens.basis.get_rotation_quaternion())
		var cut := moved > 1.0 or turned > 0.35
		_lens = x
		var who := {"you": player, "barkeep": (tale.get("salt") as Node3D).get("keep"), "host": tale.get("host")}
		for k: String in who:
			var n := who[k] as Node3D
			if not is_instance_valid(n) or not n.is_visible_in_tree():
				_heads.erase(k)
				continue
			var h := _head(n)
			if _heads.has(k) and not cut and h.distance_to(_heads[k]) > 0.30 and h.distance_to(x.origin) < 25.0 and x.basis.z.dot(x.origin - h) > 0.0:
				_say("JERK %s head %.2f m, body %.2f m, turned %.2f" % [k, h.distance_to(_heads[k]), n.global_position.distance_to(_feet.get(k, n.global_position)), _yaw(n) - float(_yaws.get(k, 0.0))])
			_heads[k] = h
			_feet[k] = n.global_position
			_yaws[k] = _yaw(n)
		if cut and not Cinematic.is_playing() and not _was_film:
			_say("CUTS lens %.1f m, %.2f rad" % [moved, turned])
		_was_film = Cinematic.is_playing()
		_next(root.get_process_delta_time())
var _was_film := false
var _feet := {}
var _yaws := {}


func _yaw(n: Node3D) -> float:
	return (n.get("visuals") as Node3D).global_rotation.y if n == player else n.global_rotation.y


func _say(s: String) -> void:
	print("%s | %s act=%s mode=%s busy=%s at %.1v t %.1f" % [s, _what, (tale.get("salt") as Node3D).get("act"), tale.get("mode"), tale.get("_busy"), here(), Engine.get_physics_frames() / 60.0])


## Something says what is next: the way there, the card, or she is in the middle of it.
func _next(d: float) -> void:
	var host := tale.get("host") as Node3D
	var led: bool = ranch.call("_story_lead") != null or tale.get("mode") == "lead" and host != null and host.global_position.distance_to(player.global_position) < 24.0
	if led or bool(tale.get("_busy")) or Cinematic.is_playing() or tale.get("mode") in ["cart", "duel", "run"]:
		_lost = 0.0
		return
	_lost += d
	if _lost > 8.0:
		_lost = -20.0
		_say("LOST 8 s, card '%s'" % ranch.call("_story_lead_kind"))


## Not straight: a curve, a hop, a stop to look, a bit too far.
func walk(to: Vector2, near := 0.8, stop := Callable(), limit := 40.0, sprint := false) -> bool:
	var end := Engine.get_physics_frames() + int(limit * 90.0)
	var o: Vector3 = town.get("o")
	var bow := rng.randf_range(-0.5, 0.5)
	var hop := rng.randf_range(1.0, 4.0)
	var look := rng.randf_range(2.0, 6.0)
	var fast := sprint or rng.randf() < 0.6
	var yaw: float = rig.global_rotation.y
	var stuck := 0.0
	var was := player.global_position
	while Engine.get_physics_frames() < end:
		await physics_frame
		if stop.is_valid() and bool(stop.call()):
			hold(&"move_forward", false)
			hold(&"sprint", false)
			return true
		if Cinematic.is_playing() or bool(tale.get("_busy")):
			hold(&"move_forward", false)
			continue
		var d := Vector3(o.x + to.x, 0, o.z + to.y) - player.global_position
		var left := Vector2(d.x, d.z).length()
		if left < near:
			hold(&"move_forward", false)
			hold(&"sprint", false)
			return true
		var dt := 1.0 / 60.0
		hop -= dt
		look -= dt
		if look < 0.0:
			look = rng.randf_range(4.0, 9.0)
			hold(&"move_forward", false)
			await create_timer(rng.randf_range(0.2, 0.8)).timeout
		if hop < 0.0:
			hop = rng.randf_range(1.5, 5.0)
			ev.press(&"jump")
			await physics_frame
			await physics_frame
			ev.release(&"jump")
		var want := atan2(-d.x, -d.z) + bow * clampf((left - 2.0) / 6.0, 0.0, 1.0)
		yaw = rotate_toward(yaw, want, 4.0 * dt)
		rig.call("reset_look", yaw)
		hold(&"sprint", fast)
		hold(&"move_forward", absf(angle_difference(yaw, want)) < 1.1)
		# Up against something: a step aside, as anypony would.
		stuck = stuck + dt if player.global_position.distance_to(was) < 0.02 and bool(_held.get(&"move_forward", false)) else 0.0
		was = player.global_position
		if stuck > 0.6:
			stuck = 0.0
			var side: StringName = &"move_left" if rng.randf() < 0.5 else &"move_right"
			hold(side, true)
			await create_timer(rng.randf_range(0.3, 0.7)).timeout
			hold(side, false)
	hold(&"move_forward", false)
	hold(&"sprint", false)
	if limit > 2.0:
		mark("STUCK going to %s at %s y=%.2f" % [to, here(), player.global_position.y - o.y])
	return false


## By the game's own clock: headless runs at another pace than the wall's.
func until(f: Callable, limit := 60.0) -> bool:
	var end := Engine.get_physics_frames() + int(limit * 60.0)
	while Engine.get_physics_frames() < end:
		await process_frame
		if bool(f.call()):
			return true
	mark("GAVE UP waiting, mode=%s busy=%s" % [tale.get("mode"), tale.get("_busy")])
	return false


func _duel() -> void:
	if part == "salt":
		await _salt()
		print("HUMAN_DONE")
		quit()
		await create_timer(5.0).timeout
	await super()


## E from here, with the running key still down as often as not.
func _press_e(wait: Callable, what: String) -> bool:
	_what = what
	for i in 4:
		var on := rng.randf() < 0.5
		hold(&"move_forward", on)
		await tap(&"interact")
		for k in 30:
			await process_frame
			if bool(wait.call()):
				await create_timer(0.25).timeout
				hold(&"move_forward", false)
				return true
		hold(&"move_forward", false)
	mark("E DID NOTHING (%s) offer='%s' prompt at %s" % [what, town.call("offer", player.global_position), here()])
	return false


func _salt() -> void:
	var salt := tale.get("salt") as Node3D
	mark("salt: in from the street")
	var most := 7
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--spots="):
			most = a.substr(8).to_int()
	await walk(Vector2(-3.0, 1.6), 0.9)
	for spot: Vector2 in ([Vector2(-13.4, 0.9), Vector2(-12.9, 3.6), Vector2(-13.3, -0.6), Vector2(-13.0, 2.2), Vector2(-13.2, 4.8), Vector2(-13.6, 0.4), Vector2(-13.1, 1.4)] as Array[Vector2]).slice(0, most):
		await walk(Vector2(-10.6, 1.6), 0.7, Callable(), 14.0)
		await walk(spot, 0.45, Callable(), 6.0)
		_what = "at %s" % spot
		var offer: String = salt.call("offer")
		mark("spot %s here %s offer='%s'" % [spot, here(), offer])
		if offer == "":
			mark("NOTHING TO PRESS at the bar")
			continue
		if not await _press_e(func() -> bool: return salt.get("act") != "", offer):
			continue
		var how: String = ["win", "leave", "lose", "late", "win", "lose", "win"][_k % 7]
		if salt.get("act") == "contest":
			_k += 1
			_what = "contest " + how
			await _contest(salt, how)
		_what += " after"
		await until(func() -> bool: return salt.get("act") == "", 30.0)
		mark("yours again at %s flags lick %s try %s won %s" % [here(), tale.call("flag", "apple_lick"), tale.call("flag", "apple_salt_try"), tale.call("flag", "apple_salt")])
		await create_timer(1.0).timeout
var _k := 0


## Eyes and hooves: sees where the bubble was a third of a second ago, and is a little out.
func _contest(salt: Node3D, how: String) -> void:
	var seen: Array[float] = []
	var top := 0.0
	var t := 0.0
	while salt.get("act") == "contest":
		await process_frame
		t += root.get_process_delta_time()
		seen.append(float(salt.get("lean")))
		var late := 9 if how == "late" else 17
		var x: float = seen[maxi(0, seen.size() - late)] + 0.35 * (seen[-1] - seen[maxi(0, seen.size() - late)])
		top = maxf(top, absf(seen[-1]))
		var on := bool(salt.get("standing")) and how != "lose"
		hold(&"move_left", on and x > 0.16)
		hold(&"move_right", on and x < -0.16)
		if how == "leave" and t > 6.0:
			await tap(&"move_back")
	hold(&"move_left", false)
	hold(&"move_right", false)
	mark("contest %s: licks %d in %.1f s, farthest lean %.2f" % [how, salt.get("round_"), t, top])
