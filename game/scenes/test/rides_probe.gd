extends SceneTree
## CAN YOU GET ON BY WALKING UP AND PRESSING E (the soak bot started all five by hand, 2026-12-31). Headless, --fixed-fps 60  -- --people [--ids=a,b]
## The story is jumped to; from eight sides you walk up on real keys till the button names the ride, and the last time E takes it.
## You are there then, so it ends with the first you get on: --ids= for the others.
## RIDE <id> side <deg> word at <m>|NO WORD (what it said, where you stood)   RIDE <id> on|BAD, in|BAD   RIDES_DONE <bad>
const RealInput := preload("res://test_input/real_input.gd")
const RIDES := {
	&"appleloosa": ["to Appleloosa", "ticket"], &"cloudsdale": ["climb on"], &"canterlot": ["go to the gala"], &"las_pegasus": ["climb in"], &"balloon": ["balloon ride"],
}
var ranch: Node
var player: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	ranch.set("_interactive", true)
	player = ranch.get("player")
	var j: RefCounted = (load("res://world/jumps.gd") as GDScript).new(ranch)
	var ids: Array = RIDES.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ids="):
			ids = Array(a.substr(6).split(",")).map(func(s: String) -> StringName: return StringName(s))
	var bad := 0
	for id: StringName in ids:
		if id == &"balloon":
			j.call("hour", 300.0)
		elif not await j.call("story", id):
			print("RIDE %s BAD no jump" % id)
			bad += 1
			continue
		for i in 90:
			await physics_frame
		for k in 9:
			var at := _at(id)
			if at == Vector3.INF:
				print("RIDE %s BAD nothing there" % id)
				bad += 1
				break
			var a := TAU * (k % 8) / 8.0
			var from := at + Vector3(sin(a), 0, cos(a)) * 10.0
			var room: float = load("res://world/open_ground.gd").room(from.x, from.z)
			if k == 8:
				j.call("place", at, 9.0)
			elif room < 0.8:
				print("RIDE %s side %d no ground" % [id, int(rad_to_deg(a))])
				continue
			else:
				ranch.call("_place_player", ranch.call("_ground_point", from) + Vector3(0, 0.2, 0), 0.0)
			# (What the button said where you stood before goes first.)
			for i in 90:
				await physics_frame
				if i > 20 and not _names(id):
					break
			var said := await _walk(id, at)
			var d := Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length()
			if said[0]:
				print("RIDE %s side %d word at %.1f m '%s'" % [id, int(rad_to_deg(a)), d, said[1]])
			else:
				print("RIDE %s side %d NO WORD '%s' %.1f m off, at %s, menu '%s', scene %s" % [id, int(rad_to_deg(a)), said[1], d, player.global_position.round(), ranch.call("blocking_menu"), Cinematic.is_playing()])
				bad += int(k == 8)
			if k == 8 and said[0]:
				bad += int(not await _board(id))
				print("RIDES_DONE %d" % bad)
				quit()
				return
	print("RIDES_DONE %d" % bad)
	quit()


func _place_of(id: StringName) -> Node3D:
	return ranch.call(&"balloon_ride" if id == &"balloon" else id)


func _at(id: StringName) -> Vector3:
	return (_place_of(id).get("bag") as Node3D).global_position if id == &"balloon" else ranch.call("_valley_place", id, ranch.get("_world").call("phase"))


func _word() -> String:
	return String(ranch.get_node(^"HUD").call("prompt_text"))


func _names(id: StringName) -> bool:
	return (RIDES[id] as Array).any(func(w: String) -> bool: return _word().contains(w))


## [it named the ride, what it said last]
func _walk(id: StringName, at: Vector3) -> Array:
	var held := {}
	var got := false
	for i in 420:
		if _names(id):
			got = true
			break
		if paused:
			paused = false
		var cam := root.get_camera_3d()
		var way := ((at - player.global_position) * Vector3(1, 0, 1)).normalized()
		var f := (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
		var want := {&"move_forward": way.dot(f) > 0.38, &"move_back": way.dot(f) < -0.38,
			&"move_right": way.dot(f.cross(Vector3.UP)) > 0.38, &"move_left": way.dot(f.cross(Vector3.UP)) < -0.38}
		for a: StringName in want:
			if bool(held.get(a, false)) != want[a]:
				held[a] = want[a]
				RealInput.press(a) if want[a] else RealInput.release(a)
		await physics_frame
	for a: StringName in held:
		if held[a]:
			RealInput.release(a)
	for i in 12:
		await physics_frame
	return [got and _names(id), _word()]


func _board(id: StringName) -> bool:
	var bits: Object = ranch.get("_economy")
	print("  you have the fare: %s" % bits.call("can_afford", 600))
	RealInput.press(&"interact")
	for i in 5:
		await physics_frame
	RealInput.release(&"interact")
	var p := _place_of(id)
	if id == &"balloon":
		for i in 1200:
			await physics_frame
		print("RIDE balloon %s, %.0f m up" % ["on" if int(p.get("state")) != 0 else "BAD", player.global_position.y])
		return int(p.get("state")) != 0
	var on := false
	for i in 120:
		await physics_frame
		on = on or Cinematic.is_playing()
	var inside := false
	for i in 9000:
		if bool(p.get("inside")):
			inside = true
			break
		if i % 60 == 0 and Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await physics_frame
	print("RIDE %s %s, %s" % [id, "on" if on else "BAD not on", "in" if inside else "BAD not in"])
	if not inside:
		return false
	return on
