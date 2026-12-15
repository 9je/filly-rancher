extends SceneTree
## THE HUNT, RENDERED (docs/CORE_LOOP.md, "Catching: find, read, win over"). Stages, on a new
## game's Day 1, in the open ground near the start:
##   hunt_shy_half       a shy pony, the player sneaking up facing her, the ring half full
##   hunt_skittish_eat   a skittish pony head down over her favourite food, the player stood back
##   hunt_race           a show-off's race: she dashes, the ring stands on her finish
##   hunt_caught         the catch beat: the ring bursts, she hops
##   hunt_followers      two followers walking behind the player in a line
##   hunt_followers_side the same line from the side
##   hunt_bolt           a pony bolting after the player sprinted at her
## Run: gpu run, -s res://scenes/test/hunt_shot.gd -- --out=<abs dir> [--clip]
## --clip: only the follow-line walk, for --write-movie (prints CLIP_FROM <frame>).
const BootIntentScript := preload("res://world/boot_intent.gd")
const GeneratorScript := preload("res://systems/pony_generator.gd")
const LayersScript := preload("res://world/collision_layers.gd")
var out := ""
var clip := false
var ranch: Node
var player: Node3D
var hunt: Hunt
var cam: Camera3D
var staged: Array = []
var frame := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a == "--clip":
			clip = true
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _process(_delta: float) -> bool:
	frame += 1
	return false


func _shot(shot_name: String, frames: int = 4) -> void:
	for i in frames:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join(shot_name + ".png"))
	var people: Node = ranch.get("people") if ranch != null else null
	print("SHOT ", shot_name, " talking=", people.call("is_talking") if people != null else "?",
		" blocked=", player.get(&"hop_blocked") if player != null else "?")


func _wait_physics(n: int) -> void:
	for i in n:
		await physics_frame


func _ground(p: Vector3) -> Vector3:
	var space := (ranch as Node3D).get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 30, 0), p + Vector3(0, -60, 0),
		LayersScript.TERRAIN)
	var hit := space.intersect_ray(q)
	return hit["position"] if not hit.is_empty() else p


func _spawn(seed_value: int, id: StringName, at: Vector3, quirk: StringName) -> Node3D:
	var reg: PonyRegistry = ranch.get("spawner").call("_registry_for_stock")
	var data: PonyData = reg.by_id(id)
	var look: Dictionary = GeneratorScript.generate(seed_value).to_dict()
	var pony: Node3D = ranch.get("spawner").call("spawn_guest", data, look, _ground(at) + Vector3(0, 0.2, 0), 6.0)
	pony.set(&"quirk", quirk)
	staged.append(pony)
	return pony


## A camera of our own for the framed shots (the rig's own lens for the in-play ones).
func _frame(from: Vector3, look_at: Vector3) -> void:
	if cam == null:
		cam = Camera3D.new()
		cam.fov = 60.0
		ranch.add_child(cam)
	cam.global_position = from
	cam.look_at(look_at, Vector3.UP)
	cam.make_current()


func _rig_camera() -> void:
	if cam != null:
		cam.clear_current(true)
	var rc := ranch.get("_rig") as Node3D
	var c := rc.find_children("*", "Camera3D", true, false)
	if not c.is_empty():
		(c[0] as Camera3D).make_current()


## Turn the rig so the game camera, behind the player, looks along `dir`.
func _aim_rig(dir: Vector3) -> void:
	var rc := ranch.get("_rig") as Node3D
	if rc != null:
		rc.rotation.y = atan2(-dir.x, -dir.z)


func _clear() -> void:
	for p in staged:
		if is_instance_valid(p) and not p.call("is_following"):
			ranch.get("spawner").call("forget", p)
			p.queue_free()
	staged = staged.filter(func(p): return is_instance_valid(p) and p.call("is_following"))


func _run() -> void:
	root.get_window().size = Vector2i(1600, 900)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	for i in 1200:
		await process_frame
		ranch = current_scene
		if ranch != null and bool(ranch.get("boot_done")) and i > 30:
			break
	for i in 60:
		await process_frame
	var cs: Node = ranch.get("creation_screen")
	if cs != null and bool(cs.call("is_open")):
		cs.call("confirm")
	var story: Object = ranch.call("get_story")
	if story != null:
		story.call("set_flag", "arrival_flyover")
	for i in 10:
		await process_frame
	for c in root.get_children():
		if c.has_method("skip") and c.has_method("play"):
			c.call("skip")
	var lp: Node = ranch.get("letter_panel")
	if lp != null and bool(lp.call("is_open")):
		lp.call("close")
	paused = false
	var away := InputEventMouseMotion.new()
	away.position = Vector2(2, 2)
	away.global_position = Vector2(2, 2)
	root.push_input(away)
	player = ranch.get("player")
	hunt = ranch.get("hunt")
	var people: Node = ranch.get("people")
	if people != null:
		people.get("library").call("mark_seen", &"marigold_arrival")
	print("HUNT ", hunt, " line ", ranch.get("follower_line"))
	# Only our own ponies, so the herd near the start does not steal the ring.
	hunt.ponies = func() -> Array: return staged.filter(func(p): return is_instance_valid(p))
	# Clear the wild herd from the shots.
	for p in ranch.get("spawner").call("get_spawned"):
		p.visible = false
		p.set_physics_process(false)
	var bag: Storage = player.get_magic_beam().get_storage()
	while bag.count() > 0:
		bag.release()

	var start: Vector3 = player.global_position
	# The North Meadow (Zones/NorthMeadow): open grass, away from the town's people.
	var area_x := float(OS.get_environment("HUNT_X")) if OS.get_environment("HUNT_X") != "" else 2.0
	var area_z := float(OS.get_environment("HUNT_Z")) if OS.get_environment("HUNT_Z") != "" else -58.0
	var base := _ground(Vector3(area_x, start.y, area_z))
	print("HUNT base ", base, " start ", start)
	var east := Vector3(1, 0, 0)
	var north := Vector3(0, 0, -1)

	if clip:
		await _clip_walk(base, north, east)
		root.get_texture().get_image().save_png(out.path_join("done.png"))
		print("CLIP_OK")
		quit(0)
		return

	if OS.get_environment("HUNT_FROM") == "4":
		await _followers_and_bolt(base, north, east, bag)
		print("SHOT_OK")
		quit(0)
		return
	# --- 1. shy, ring half full ---------------------------------------------------------
	var shy := _spawn(4101, &"stock_shy", base + north * 3.2, &"")
	await _wait_physics(20)
	shy.call("face", -north)
	player.global_position = base + Vector3(0, 0.3, 0)
	player.call("face", atan2(-north.x, -north.z))
	_aim_rig(north)
	Input.action_press(&"sneak")
	await _wait_physics(30)
	hunt.state_of(shy)["trust"] = 0.48
	await _wait_physics(10)
	_rig_camera()
	await _shot("hunt_shy_half", 6)
	print("SHY trust ", hunt.trust_of(shy), " focus ", hunt.focus() == shy, " temper ", Hunt.temper_of(shy))
	_frame(base + north * 3.2 + east * 4.5 + Vector3(0, 2.6, 2.5), base + north * 2.0 + Vector3(0, 0.4, 0))
	await _shot("hunt_shy_half_close", 4)
	Input.action_release(&"sneak")
	_clear()
	await _wait_physics(5)

	# --- 2. skittish, eating her favourite, player stood back ------------------------------
	var sk := _spawn(4202, &"stock_bold", base + north * 6.0, &"skittish")
	await _wait_physics(20)
	player.global_position = base + Vector3(0, 0.3, 0)
	_aim_rig(north)
	var fav: StringName = sk.call("favorite_food")
	var drop: Vector3 = _ground(base + north * 4.6 + east * 0.6)
	var tools: Node = ranch.get("tools")
	if tools != null and tools.has_method("_fly"):
		tools.call("_fly", fav, drop)
	sk.call("offer_treat", drop, fav)
	await _wait_physics(150)
	hunt.state_of(sk)["trust"] = 0.4
	await _wait_physics(10)
	print("SKITTISH eating ", sk.call("is_eating_favorite"), " trust ", hunt.trust_of(sk), " fav ", fav)
	_rig_camera()
	await _shot("hunt_skittish_eat", 4)
	_frame(base + north * 2.0 + east * 4.0 + Vector3(0, 2.4, 0), drop + Vector3(0, 0.4, 0))
	await _shot("hunt_skittish_eat_close", 4)
	_clear()
	await _wait_physics(5)

	# --- 3. the show-off's race -------------------------------------------------------------
	var so := _spawn(4303, &"stock_bold", base + north * 4.0, &"showoff")
	await _wait_physics(20)
	player.global_position = base + Vector3(0, 0.3, 0)
	_aim_rig(north)
	await _wait_physics(150)
	var st: Dictionary = hunt.state_of(so)
	print("RACE state ", st["race"], " finish ", st["finish"])
	await _wait_physics(30)
	_rig_camera()
	await _shot("hunt_race", 2)
	print("RACE dashing ", so.call("is_dashing"))
	# Run to her finish to win it.
	var fin: Vector3 = st["finish"] if Vector3(st["finish"]) != Vector3.INF else so.global_position
	_aim_rig(fin - player.global_position)
	await _wait_physics(2)
	Input.action_press(&"move_forward")
	for i in 240:
		await physics_frame
		if int(st["race"]) == 0:
			break
	Input.action_release(&"move_forward")
	print("RACE after ", hunt.trust_of(so))
	await _wait_physics(40)
	_clear()
	await _wait_physics(5)

	await _followers_and_bolt(base, north, east, bag)
	print("SHOT_OK")
	quit(0)


## A tracking camera ahead of the player, looking back at her and her line, for `frames`
## physics ticks while she walks toward it (move_back walks toward the current camera).
## The camera's yaw turns her: `dir` is where she heads.
func _track(dir: Vector3, frames: int, side: float = 4.2, ahead: float = 5.5) -> void:
	if cam == null:
		_frame(player.global_position + dir * ahead, player.global_position)
	cam.make_current()
	var right := dir.cross(Vector3.UP).normalized()
	Input.action_press(&"move_back")
	for i in frames:
		var at: Vector3 = player.global_position
		cam.global_position = at + dir * ahead + right * side + Vector3(0, 2.3, 0)
		cam.look_at(at - dir * 2.8 + Vector3(0, 0.7, 0), Vector3.UP)
		await physics_frame
	Input.action_release(&"move_back")


func _line_report(tag: String) -> void:
	var line: FollowerLine = ranch.get("follower_line")
	var i := 0
	for f in line.bodies():
		var spot: Vector3 = line._spot(i)
		print(tag, " follower ", i, " to player ", snappedf(f.global_position.distance_to(player.global_position), 0.01),
			" off spot ", snappedf(Vector2(f.global_position.x - spot.x, f.global_position.z - spot.z).length(), 0.01),
			" speed ", snappedf(f.call("get_ground_speed"), 0.01), " state ", f.get("state"))
		i += 1


func _followers_and_bolt(base: Vector3, north: Vector3, east: Vector3, bag: Storage) -> void:
	# --- 4. the catch, and two followers ---------------------------------------------------
	player.global_position = base + Vector3(0, 0.3, 0)
	var a := _spawn(4404, &"stock_curious", base + north * 3.0 + east * 1.2, &"")
	var b := _spawn(4505, &"stock_bold", base + north * 3.5 - east * 1.6, &"")
	await _wait_physics(20)
	_aim_rig(north)
	if not clip:
		hunt.state_of(b)["trust"] = 1.0
		await _wait_physics(2)
		print("CAUGHT b following ", b.call("is_following"), " bag ", bag.count())
		_frame(base + east * 3.5 + north * 0.5 + Vector3(0, 2.2, 1.5), b.global_position + Vector3(0, 0.6, 0))
		await _shot("hunt_caught", 3)
	hunt.state_of(a)["trust"] = 1.0
	hunt.state_of(b)["trust"] = 1.0
	await _wait_physics(40)
	print("FOLLOW bag ", bag.count(), " line ", ranch.get("follower_line").count())
	player.set(&"sprint_on", false)
	if clip:
		print("CLIP_FROM ", frame)
	# Walk east, round a corner to the north, the line behind.
	await _track(east, 130)
	_line_report("EAST")
	await _track(east.lerp(north, 0.5).normalized(), 30)
	await _track(north, 70)
	_line_report("NORTH")
	if not clip:
		await _shot("hunt_followers", 3)
		# Side on, mid stride: a few more steps north, then the lens jumps to the side.
		await _track(north, 25)
		var right := north.cross(Vector3.UP)
		var here: Vector3 = player.global_position
		_frame(here + right * 7.5 - north * 2.5 + Vector3(0, 1.9, 0), here - north * 2.8 + Vector3(0, 0.6, 0))
		await _shot("hunt_followers_side", 3)
	await _wait_physics(70)
	_line_report("STOP")
	if clip:
		print("CLIP_TO ", frame)
		return
	_frame(player.global_position + north * 4.5 + east * 2.5 + Vector3(0, 2.0, 0),
		player.global_position - north * 2.5 + Vector3(0, 0.6, 0))
	await _shot("hunt_followers_stand", 4)

	# --- 5. a bolt ---------------------------------------------------------------------------
	var origin: Vector3 = player.global_position
	var bolt := _spawn(4606, &"stock_curious", origin + north * 12.0, &"")
	await _wait_physics(30)
	hunt.state_of(bolt)["trust"] = 0.6
	player.set(&"sprint_on", true)
	_rig_camera()
	_aim_rig(north)
	await _wait_physics(2)
	Input.action_press(&"move_forward")
	var spooked_at := -1
	var alarm_shot := false
	for i in 120:
		await physics_frame
		if i % 10 == 0:
			print("BOLT t ", i, " speed ", snappedf(player.call("get_ground_speed"), 0.01), " dist ",
				snappedf(player.global_position.distance_to(bolt.global_position), 0.01), " alarm ",
				snappedf(float(hunt.state_of(bolt)["alarm"]), 0.01), " trust ", snappedf(hunt.trust_of(bolt), 0.01))
		if not alarm_shot and float(hunt.state_of(bolt)["alarm"]) > 0.22:
			alarm_shot = true
			root.get_texture().get_image().save_png(out.path_join("hunt_alarm.png"))
			print("SHOT hunt_alarm")
		if spooked_at < 0 and bolt.call("is_bolting"):
			spooked_at = i
			Input.action_release(&"move_forward")
		if spooked_at >= 0 and i - spooked_at >= 30:
			break
	Input.action_release(&"move_forward")
	print("BOLT spooked_at ", spooked_at, " bolting ", bolt.call("is_bolting"), " trust ", hunt.trust_of(bolt))
	await _shot("hunt_bolt", 3)
	_frame(player.global_position + east * 6.5 + Vector3(0, 2.4, 0), bolt.global_position + Vector3(0, 0.6, 0))
	await _shot("hunt_bolt_side", 3)

	# --- 6. walking the line in through a pen gate -----------------------------------------
	var grand: PlotData = ranch.call("_plots_catalogue").by_id(&"pen_grand")
	var slot0: PlotSlot = ranch.call("plot_slots")[0]
	if slot0.is_overgrown():
		slot0.set_overgrown(false)
	if slot0.is_empty():
		slot0.build(grand)
	var pen: Pen = slot0.get_built() as Pen
	await _wait_physics(10)
	var gate: Vector3 = pen.gate_point()
	var out_dir: Vector3 = gate - pen.global_position
	out_dir.y = 0.0
	out_dir = out_dir.normalized()
	var line: FollowerLine = ranch.get("follower_line")
	player.global_position = _ground(gate + out_dir * 7.0) + Vector3(0, 0.3, 0)
	var k := 0
	for f in line.bodies():
		f.global_position = _ground(gate + out_dir * (9.5 + 2.5 * k)) + Vector3(0, 0.3, 0)
		k += 1
	await _wait_physics(20)
	print("PEN before ", pen.count(), " bag ", bag.count())
	var walked := 0
	var shot_in := false
	var goal: Vector3 = gate - out_dir * 0.3
	for i in 300:
		var side := out_dir.cross(Vector3.UP)
		if cam == null:
			_frame(gate, gate)
		cam.make_current()
		cam.global_position = gate + side * 8.0 + out_dir * 5.0 + Vector3(0, 4.5, 0)
		cam.look_at(gate + out_dir * 3.0, Vector3.UP)
		# She walks herself to the gateway (a probe cannot steer the stick at a point).
		var to: Vector3 = goal - player.global_position
		to.y = 0.0
		if to.length() > 0.1:
			player.global_position += to.normalized() * minf(0.07, to.length())
			player.call("face", atan2(-to.x, -to.z))
		ranch.call("_pen_followers_at_gates", 1.0 / 60.0)
		if not shot_in and bag.count() < 2:
			shot_in = true
			await _shot("hunt_pen_gate", 2)
		await physics_frame
		walked += 1
		if bag.count() == 0 and walked > 90:
			break
	await _wait_physics(30)
	await _shot("hunt_pen_after", 3)
	print("PEN after ", pen.count(), " bag ", bag.count())


## THE CLIP: two followers walking behind the player, rounding a corner.
func _clip_walk(base: Vector3, north: Vector3, east: Vector3) -> void:
	var bag: Storage = player.get_magic_beam().get_storage()
	await _followers_and_bolt(base, north, east, bag)
	print("SHOT_OK")
