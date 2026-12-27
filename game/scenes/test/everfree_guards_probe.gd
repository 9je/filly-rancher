extends SceneTree
## THE ONES WHO GUARD (docs/AREA_DEPTH.md 1), played with real keys: Angel's list, her camp, the bridge,
## the hall, the Mayor's counter, and the two visits after.
##   -- --out=<abs> [--only=draws,want,camp,bridge,hall,offer,splinter,count,gone] [--sent] [--take]    EFG_DONE
## Every part can be begun by itself. A picture every 0.45 s of all of it, numbered, by part.
var out := ""
var only: PackedStringArray = []
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var deep: Node3D
var tale: Node3D
var turn: Node3D
var ev: Object = load("res://test_input/real_input.gd")
var _part := ""
var _n := 0
var _on := false
var _held := {}


func _initialize() -> void:
	_run.call_deferred()


func _arg(k: String) -> bool:
	return k in OS.get_cmdline_user_args()


func _does(k: String) -> bool:
	return only.is_empty() or k in only


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = a.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	rig = ranch.get("_rig")
	deep = ranch.call("deep_everfree")
	tale = deep.get("story")
	turn = tale.get("turn")
	if _arg("--sent"):
		_story().call("set_var", "delivered_ids", ["fluttershy"])
	_camera()
	for part: String in ["draws", "want", "camp", "bridge", "hall", "splinter", "count", "gone", "offer"]:
		if _does(part) and has_method("_do_" + part):
			_part = part
			_n = 0
			_on = true
			var t0 := Time.get_ticks_msec()
			await call("_do_" + part)
			_on = false
			_let_go()
			print("EFG %s took %.0f s, %d pictures" % [part, (Time.get_ticks_msec() - t0) / 1000.0, _n])
	await create_timer(0.3).timeout
	print("EFG_DONE")
	quit()


## A picture every so often, whatever is going on.
func _camera() -> void:
	while true:
		await create_timer(0.45).timeout
		if _on and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.resize(800, 450)
			img.save_jpg(out.path_join("%s_%03d.jpg" % [_part, _n]), 0.88)
			_n += 1


func _hold(a: StringName, on: bool) -> void:
	if bool(_held.get(a, false)) == on:
		return
	_held[a] = on
	if on:
		ev.press(a)
	else:
		ev.release(a)


func _let_go() -> void:
	for a: StringName in _held.keys():
		_hold(a, false)


func _tap(a: StringName) -> void:
	ev.press(a)
	await create_timer(0.08).timeout
	ev.release(a)


func _here() -> Vector2:
	var o: Vector3 = deep.get("o")
	return Vector2(player.global_position.x - o.x, player.global_position.z - o.z)


## The camera round toward `to`, as a hand on the mouse does it: not at once, and not quite.
func _aim(to: Vector2, delta: float, sway := 0.0) -> void:
	var d := to - _here()
	var want := atan2(-d.x, -d.y) + sway
	var now: float = rig.global_rotation.y
	rig.global_rotation.y = lerp_angle(now, want, clampf(delta * 7.0, 0.0, 1.0))


## Walks there on the W key. False: it took too long, or `stop` came true.
func _walk(to: Vector2, soft := false, stop := Callable(), secs := 25.0, near := 0.7) -> bool:
	var t := 0.0
	while t < secs:
		await physics_frame
		t += 1.0 / 60.0
		if stop.is_valid() and bool(stop.call()):
			_let_go()
			return false
		if Cinematic.is_playing() or bool(tale.get("_busy")):
			_let_go()
			continue
		if _here().distance_to(to) < near:
			_let_go()
			return true
		_aim(to, 1.0 / 60.0, 0.22 * sin(t * 1.9))
		_hold(&"sneak", soft)
		_hold(&"move_forward", true)
		# Off a step and in the water, up against the next one: she hops, as anypony would.
		if bool(player.call("is_on_wall")) and int(t * 60.0) % 50 == 49:
			_tap(&"jump")
	_let_go()
	print("EFG_LATE %s: could not get to %s, at %s" % [_part, to, _here()])
	return false


func _film_over(secs := 60.0) -> void:
	await create_timer(0.3).timeout
	var t := Time.get_ticks_msec()
	while (Cinematic.is_playing() or bool(tale.get("_busy"))) and Time.get_ticks_msec() - t < secs * 1000.0:
		await process_frame


func _story() -> Object:
	return ranch.call("get_story")


func _go_in(x: float, z: float, yaw := PI) -> void:
	tale.set("force_open", true)
	if not bool(deep.get("inside")):
		deep.call("_build")
		while not bool(tale.get("_laid")):
			await process_frame
		deep.set("inside", true)
		(ranch.get("rnl_world") as Node3D).visible = false
		ranch.call("in_the_wood", true)
	tale.call("_have_angel")
	player.global_position = deep.call("at", x, z, 0.3)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	rig.call("reset_look", yaw)
	tale.get("_trail").clear()
	tale.set("_s", tale.call("_s_at", z + 3.0))
	await create_timer(0.6).timeout


# --- the parts ----------------------------------------------------------------------------------

func _do_want() -> void:
	tale.set("force_open", true)
	var t := Time.get_ticks_msec()
	while not Cinematic.is_playing() and Time.get_ticks_msec() - t < 45000:
		await process_frame
	print("EFG want film=%s after %d ms" % [Cinematic.is_playing(), Time.get_ticks_msec() - t])
	await _film_over()
	print("EFG met=%s" % _story().call("has_flag", "wood_met"))
	await create_timer(1.6).timeout


func _do_camp() -> void:
	_story().call("set_flag", "wood_met")
	await _go_in(3.0, 66.0)
	var caps := [Vector2(7.4, 70.1), Vector2(10.2, 72.75), Vector2(13.5, 74.75), Vector2(15.2, 75.6), Vector2(13.5, 74.75), Vector2(10.2, 72.75), Vector2(6.9, 72.6), Vector2(5.2, 73.6)]
	for q: Vector2 in caps:
		await _walk(q, false, Callable(), 8.0, 0.55)
	print("EFG on the bog: with=%d" % (tale.get("_line") as Array).size())
	for q: Vector2 in [Vector2(3.0, 79.0), Vector2(3.6, 84.5), Vector2(6.6, 86.6)]:
		await _walk(q, false, Callable(), 12.0)
	rig.call("reset_look", atan2(-5.0, -3.0))
	await create_timer(1.2).timeout
	await _walk(Vector2(9.2, 87.6), true)
	await create_timer(1.0).timeout
	print("EFG wolves by the fire: %.2f %.2f" % [tale.get("wolves")[6].get("wake"), tale.get("wolves")[7].get("wake")])
	await _walk(Vector2(7.7, 90.6), true)
	print("EFG at the paws: with=%d" % (tale.get("_line") as Array).size())
	await create_timer(1.0).timeout
	await _walk(Vector2(3.5, 93.0), true)


func _do_bridge() -> void:
	_story().call("set_flag", "wood_met")
	await _go_in(3.0, 94.0)
	if not _arg("--none"):
		for i in 2:
			if not (tale.get("_kits")[i] as Node3D).has_meta(&"with"):
				tale.call("_joins", i)
	await _walk(Vector2(-1.0, 100.0))
	await _walk(Vector2(-2.0, 106.0), false, func() -> bool: return int(turn.get("state")) != 0)
	await _film_over()
	print("EFG they come, state=%d" % int(turn.get("state")))
	# Away, late, and not quite straight.
	await create_timer(0.5).timeout
	var t := Time.get_ticks_msec()
	while int(turn.get("state")) == 1 and Time.get_ticks_msec() - t < 12000:
		await physics_frame
		_aim(Vector2(1.0, 88.0), 1.0 / 60.0, 0.3)
		_hold(&"move_forward", true)
	_let_go()
	print("EFG they passed after %d ms, you at %s" % [Time.get_ticks_msec() - t, _here()])
	while int(turn.get("state")) == 2:
		await process_frame
	await create_timer(1.2).timeout
	# Over the boards: first as somepony who has not understood, then stopping in the light.
	await _walk(Vector2(-2.0, 108.0), false, Callable(), 12.0)
	t = Time.get_ticks_msec()
	var silly := not _arg("--good")
	while int(turn.get("state")) in [3, 4] and Time.get_ticks_msec() - t < 90000:
		await physics_frame
		if bool(tale.get("_busy")):
			_let_go()
			continue
		_aim(Vector2(-2.0, 137.0), 1.0 / 60.0, 0.0)
		var near := bool(turn.get("in_light"))
		for b: Dictionary in turn.get("beams"):
			var gap := float(b.z) - _here().y
			if absf(gap) < 2.6:
				near = true
		if silly and int(turn.get("caught")) > 0:
			silly = false
		_hold(&"move_forward", silly or not near)
	print("EFG over the bridge after %.1f s, caught %d, state=%d" % [(Time.get_ticks_msec() - t) / 1000.0, turn.get("caught"), turn.get("state")])
	await _film_over()
	print("EFG after: with=%d you at %s" % [(tale.get("_line") as Array).size(), _here()])
	await _walk(Vector2(-2.0, 141.0))
	await create_timer(0.6).timeout


## What there is to draw at the spots everfree_probe stands at, in the empty-handed wood.
func _do_draws() -> void:
	var spots: Dictionary = (load("res://scenes/test/everfree_probe.gd") as Script).get("SPOTS")
	# (Or standing in the hall is finding her.)
	tale.set("_busy", true)
	for id: String in ["out", "wood2", "wood3", "bog", "gorge", "bridge", "castle", "hall"]:
		var p: Vector3 = spots[id][0]
		if not deep.get("_built"):
			deep.call("_build")
		deep.set("inside", true)
		(ranch.get("rnl_world") as Node3D).visible = false
		ranch.call("in_the_wood", true)
		player.global_position = deep.call("at", p.x, p.z, p.y + 0.3)
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		rig.call("reset_look", deg_to_rad(float(spots[id][1])))
		for i in 45:
			await process_frame
		print("EFG %s draws=%d" % [id, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	tale.set("_busy", false)
	deep.set("inside", false)
	(ranch.get("rnl_world") as Node3D).visible = true
	ranch.call("in_the_wood", false)


func _do_hall() -> void:
	_story().call("set_flag", "wood_met")
	await _go_in(-2.0, 141.0)
	turn.set("state", 6)
	tale.set("_run", 2)
	for i in 3:
		if not (tale.get("_kits")[i] as Node3D).has_meta(&"with"):
			tale.call("_joins", i)
	turn.call("lie_at_the_gate", tale.get("_pack"))
	await _walk(Vector2(-2.0, 152.0))
	await _walk(Vector2(-2.0, 156.0), false, func() -> bool: return Cinematic.is_playing())
	await _film_over(90.0)
	print("EFG found=%s her=%s" % [tale.call("found"), is_instance_valid(tale.get("her"))])
	# (What a player is left with, 2026-12-24: "not immediately clear what to do after".)
	await create_timer(14.0 if _arg("--linger") else 1.0).timeout
	# And back in, another day: they are there.
	await _go_in(-2.0, 148.0)
	await create_timer(1.0).timeout
	print("EFG hall draws=%d" % RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	await _walk(Vector2(-2.0, 160.0))
	print("EFG hall near draws=%d" % RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	await create_timer(1.0).timeout


## The hall again, by itself, in a valley that sent her.
func _do_gone() -> void:
	for f: String in ["wood_found", "wood_kept", "wood_sold", "wood_splinter", "wood_counted", "wood_pack"]:
		_story().call("set_flag", f, false)
	_story().call("set_var", "delivered_ids", ["fluttershy"])
	await _do_hall()


## As it is on a later day: found her, `flags` set, the last of it yesterday.
func _later(flags: Array, into_day := 200.0) -> void:
	ranch.get("_world").call("set_elapsed", 5.0 * 1200.0 + into_day)
	for f: String in ["wood_kept", "wood_sold", "wood_splinter", "wood_counted"]:
		_story().call("set_flag", f, false)
	for f: String in ["wood_met", "wood_found"] + flags:
		_story().call("set_flag", f)
	var after: Node3D = tale.get("after")
	var day := int(ranch.get("_world").call("cycle_index"))
	_story().call("set_var", "wood_day", day - 1)
	after.set("_day", day)


func _do_offer() -> void:
	_later([])
	if bool(deep.get("inside")):
		deep.call("_cross", -(deep.get("AWAY") as Vector3), false)
	var after: Node3D = tale.get("after")
	var depot := ranch.get_node(^"Buildings/Depot") as Node3D
	var f := depot.global_basis.z.normalized()
	var s := depot.global_basis.x.normalized()
	var from := depot.global_position + f * 17.0 - s * 1.0
	from.y = float(ranch.get("rnl_world").call("surface_at", from.x, from.z)) + 0.3
	player.global_position = from
	player.reset_physics_interpolation()
	rig.call("reset_look", atan2(f.x, f.z))
	var t := Time.get_ticks_msec()
	while int(after.get("state")) != 1 and Time.get_ticks_msec() - t < 15000:
		await process_frame
	print("EFG counter open=%s after %d ms, lead=%s" % [int(after.get("state")) == 1, Time.get_ticks_msec() - t, ranch.call("_story_lead_kind")])
	await create_timer(1.5).timeout
	var stand: Node3D = after.get("_stand")
	if stand == null:
		print("EFG_LATE no counter: free=%s phase=%s day=%s since=%s found=%s" % [ranch.call("scene_free"), after.get("_phase"), after.get("_day"), after.call("_since"), tale.call("found")])
		return
	var o: Vector3 = deep.get("o")
	var at := Vector2(stand.global_position.x - o.x, stand.global_position.z - o.z)
	await _walk(at, false, func() -> bool: return Cinematic.is_playing(), 20.0, 1.5)
	await _film_over()
	print("EFG offer=\"%s\"" % after.call("offer", player.global_position))
	await create_timer(1.5).timeout
	var bits: int = ranch.get("_economy").get("bits")
	if _arg("--take"):
		await _tap(&"interact")
		await create_timer(0.5).timeout
		await _film_over()
		await create_timer(1.5).timeout
	else:
		await _walk(at + Vector2(f.x, f.z) * 13.0, false, Callable(), 12.0)
		var d := stand.global_position - player.global_position
		rig.call("reset_look", atan2(-d.x, -d.z))
		await create_timer(3.0).timeout
	print("EFG sold=%s kept=%s bits %d to %d" % [_story().call("has_flag", "wood_sold"), _story().call("has_flag", "wood_kept"), bits, ranch.get("_economy").get("bits")])
	if _arg("--take"):
		await _go_in(-2.0, 146.0)
		await _walk(Vector2(-2.0, 158.0), false, Callable(), 12.0)
		await create_timer(1.5).timeout


func _do_splinter() -> void:
	_later(["wood_kept"])
	await _go_in(-2.0, 143.0)
	tale.call("_safe")
	var after: Node3D = tale.get("after")
	print("EFG calls=%s" % after.call("calls"))
	await _walk(Vector2(-2.0, 153.0), false, func() -> bool: return int(after.get("state")) != 0)
	await _film_over_state(after, 2)
	var t := Time.get_ticks_msec()
	var cam := root.get_viewport().get_camera_3d()
	var top := 0
	var idle := 0.0
	while int(after.get("state")) == 2 and Time.get_ticks_msec() - t < 90000:
		await process_frame
		var secs := (Time.get_ticks_msec() - t) / 1000.0
		top = maxi(top, int(after.get("pulls")))
		if int(secs) != int(secs - 0.017):
			print("EFGH %.0f off %.1f calm %.2f pulls %d" % [secs, after.call("off_her_eyes"), after.get("calm"), after.get("pulls")])
		# A hand on the mouse: a little behind it, and now and then looking at the hen.
		if fmod(secs, 9.0) > 7.2:
			idle += 1.0
			continue
		var face: Vector3 = after.call("face_of", after.get("wolf"))
		var d := cam.global_basis.inverse() * (face - cam.global_position)
		rig.call("add_look_delta", atan2(d.x, -d.z) * 0.09, -atan2(d.y, Vector2(d.x, d.z).length()) * 0.09)
	print("EFG splinter %.1f s, pulls=%d slips=%d" % [(Time.get_ticks_msec() - t) / 1000.0, top, after.get("slips")])
	await _film_over()
	print("EFG splinter done=%s" % _story().call("has_flag", "wood_splinter"))


func _film_over_state(after: Node3D, want: int) -> void:
	var t := Time.get_ticks_msec()
	while int(after.get("state")) != want and Time.get_ticks_msec() - t < 40000:
		await process_frame


func _do_count() -> void:
	_later(["wood_kept", "wood_splinter"], 800.0)
	await _go_in(-2.0, 143.0)
	tale.call("_safe")
	var after: Node3D = tale.get("after")
	print("EFG calls=%s" % after.call("calls"))
	await _walk(Vector2(-2.0, 153.0), false, func() -> bool: return int(after.get("state")) != 0)
	await _film_over_state(after, 3)
	var t := Time.get_ticks_msec()
	var o: Vector3 = deep.get("o")
	var ran := false
	while int(after.get("state")) == 3 and Time.get_ticks_msec() - t < 120000:
		await physics_frame
		var foal: Node3D = after.get("foal")
		if bool(after.get("_moving")):
			_let_go()
			continue
		var q := Vector2(foal.global_position.x - o.x, foal.global_position.z - o.z)
		_aim(q, 1.0 / 60.0, 0.15 * sin(t * 0.001))
		# At a run, the first time.
		_hold(&"sneak", ran)
		_hold(&"move_forward", true)
		if int(after.get("flights")) > 0:
			ran = true
	print("EFG count %.1f s, places=%d flights=%d" % [(Time.get_ticks_msec() - t) / 1000.0, int(after.get("stage_n")) + 1, after.get("flights")])
	_let_go()
	await _film_over()
	print("EFG after: state=%s busy=%s phase=%s film=%s you %s" % [after.get("state"), tale.get("_busy"), after.get("_phase"), Cinematic.is_playing(), _here()])
	print("EFG counted=%s pack=%s" % [_story().call("has_flag", "wood_counted"), _story().call("has_flag", "wood_pack")])
