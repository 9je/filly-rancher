extends SceneTree
## SUNNY ACRES HOMES, RENDERED (docs/CORE_LOOP.md "The Depot arc", Act One). On a new game:
##   sunny_topdown       the homestead from above (to place the family yard)
##   sunny_day1_hud      Day 1 in play: the HUD with no debt and no Requisition
##   sunny_depot         Sunny Acres Homes from the road: sign, bunting, flowers
##   sunny_counter       the counter open: one tab, gifts, no debt
##   sunny_sendoff_N     the send-off, a few frames
##   sunny_yard          Day 2: the first pony placed, in her family's yard
##   sunny_day3_hud      Day 3: the Depot and the debt are back (unchanged Day 3+)
## Run: gpu run, -s res://scenes/test/sunny_shot.gd -- --out=<abs dir> [--stage=<name>]
const BootIntentScript := preload("res://world/boot_intent.gd")
const LayersScript := preload("res://world/collision_layers.gd")
var out := ""
var stage := "all"
var ranch: Node
var player: Node3D
var cam: Camera3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--stage="):
			stage = a.substr(8)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _shot(shot_name: String, frames: int = 4) -> void:
	for i in frames:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join(shot_name + ".png"))
	print("SHOT ", shot_name)


func _frame(from: Vector3, look_at: Vector3, fov := 60.0) -> void:
	if cam == null:
		cam = Camera3D.new()
		ranch.add_child(cam)
	cam.fov = fov
	cam.global_position = from
	if absf((look_at - from).normalized().y) > 0.99:
		cam.look_at(look_at, Vector3(0, 0, -1))
	else:
		cam.look_at(look_at, Vector3.UP)
	cam.make_current()


func _boot() -> void:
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
		await _shot("sunny_welcome", 20)
		lp.call("close")
	paused = false
	player = ranch.get("player")


func _run() -> void:
	await _boot()
	if stage in ["all", "topdown"]:
		for b in ranch.get_node("Buildings").get_children():
			print("BUILDING ", b.name, " ", (b as Node3D).global_position)
		var c: Vector3 = RnlLayout.home(Vector3(0, 0, 4))
		_frame(c + Vector3(0, 140, 0), c + Vector3(0, 0, 0.01), 50.0)
		await _shot("sunny_topdown", 8)
		c = RnlLayout.home(Vector3(22, 0, 6))
		_frame(c + Vector3(0, 60, 0), c + Vector3(0, 0, 0.01), 50.0)
		await _shot("sunny_topdown_near", 8)
	if stage in ["all", "play"]:
		await _play_stages()
	if stage == "twist":
		await _twist_only()
	print("SHOT_OK")
	quit(0)


func _ground(p: Vector3) -> Vector3:
	var space := (ranch as Node3D).get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 30, 0), p + Vector3(0, -60, 0),
		LayersScript.TERRAIN)
	var hit := space.intersect_ray(q)
	return hit["position"] if not hit.is_empty() else p


func _rig_camera() -> void:
	if cam != null:
		cam.clear_current(true)
	var rc := ranch.get("_rig") as Node3D
	var c := rc.find_children("*", "Camera3D", true, false)
	if not c.is_empty():
		(c[0] as Camera3D).make_current()


func _aim_rig(dir: Vector3) -> void:
	var rc := ranch.get("_rig") as Node3D
	if rc != null:
		rc.rotation.y = atan2(-dir.x, -dir.z)


func _wait_physics(n: int) -> void:
	for i in n:
		await physics_frame


## The twist alone (owner test loop: no full run for one shot). A pony record stands in for
## the first one placed.
func _twist_only() -> void:
	var gs: Object = ranch.get("_game_state")
	var data: PonyData = load("res://data/ponies/caramel.tres")
	var inst := PonyInstance.new()
	inst.data_id = data.id
	gs.get("story").call("set_var", "first_placed", {"inst": inst.to_dict(), "cycle": 0, "family": "the Buttercups"})
	var cart: Node3D = ranch.call("twist_cart")
	await _wait_physics(30)
	var fp: Vector3 = cart.call("face_point")
	var cp: Vector3 = cart.global_position
	print("TWIST cart ", cp, " pony ", cart.get("pony"))
	var fwd: Vector3 = -(cart.get("pony") as Node3D).global_basis.z
	_frame(cp + fwd * 7.0 + fwd.cross(Vector3.UP) * 4.0 + Vector3(0, 2.5, 0), cp + Vector3(0, 1.0, 0), 50.0)
	await _shot("twist_wide", 8)
	_frame(fp + fwd * 2.2 + Vector3(0, 0.1, 0), fp + Vector3(0, -0.25, 0), 45.0)
	await _shot("twist_close", 8)


func _play_stages() -> void:
	var people: Node = ranch.get("people")
	if people != null:
		people.get("library").call("mark_seen", &"marigold_arrival")
	var story: Object = ranch.call("get_story")
	for f in ["has_scoop", "met_fennel", "depot_explained", "tumble_joined"]:
		story.call("set_flag", f)
	await _wait_physics(30)
	var depot := ranch.get_node("Buildings/Depot") as Node3D
	var out_dir: Vector3 = depot.global_transform.basis * Vector3(0, 0, 1)
	out_dir.y = 0
	out_dir = out_dir.normalized()
	var side := out_dir.cross(Vector3.UP)
	var crate: Vector3 = ranch.call("crate_position")
	# --- Day 1 HUD, in play, by the Depot -------------------------------------------------
	player.global_position = _ground(crate + out_dir * 6.0 + side * 3.5) + Vector3(0, 0.3, 0)
	_aim_rig(-out_dir)
	await _wait_physics(20)
	_rig_camera()
	await _shot("sunny_day1_hud", 6)
	print("DEBT ", ranch.get_node("HUD").call("debt_state"), " act_one ", ranch.call("act_one"))
	# --- the building -----------------------------------------------------------------------
	_frame(crate + out_dir * 15.0 + side * 3.0 + Vector3(0, 4.0, 0), crate + Vector3(0, 3.5, 0), 60.0)
	await _shot("sunny_depot", 6)
	# --- a pen with two ponies, then the counter ----------------------------------------------
	var spawner: Node = ranch.get("spawner")
	for p in spawner.call("get_spawned"):
		p.visible = false
		p.set_physics_process(false)
	var hunt: Node = ranch.get("hunt")
	var staged: Array = []
	hunt.set("ponies", func() -> Array: return staged.filter(func(p): return is_instance_valid(p)))
	var reg: PonyRegistry = spawner.call("_registry_for_stock")
	var GeneratorScript := load("res://systems/pony_generator.gd")
	for i in 2:
		var data: PonyData = reg.by_id([&"stock_curious", &"stock_bold"][i])
		var look: Dictionary = GeneratorScript.generate(5100 + i).to_dict()
		var at: Vector3 = _ground(player.global_position + side * (1.5 + i)) + Vector3(0, 0.2, 0)
		var pony: Node3D = spawner.call("spawn_guest", data, look, at, 6.0)
		staged.append(pony)
	await _wait_physics(10)
	for pony in staged:
		hunt.call("state_of", pony)["trust"] = 1.0
	await _wait_physics(30)
	var slots: Array = ranch.call("plot_slots")
	var slot0: PlotSlot = slots[0]
	if slot0.is_overgrown():
		slot0.set_overgrown(false)
	if slot0.is_empty():
		for plot: PlotData in ranch.call("plots_catalogue").all():
			if plot.cost == 0:
				slot0.build(plot)
				break
	await _wait_physics(5)
	while ranch.call("_move_pony_into_pen", slot0):
		pass
	await _wait_physics(30)
	var pen: Pen = slot0.get_built() as Pen
	print("PEN ", pen.count() if pen != null else -1)
	var menu: Node = ranch.get("depot_menu")
	player.global_position = _ground(crate + out_dir * 2.0) + Vector3(0, 0.3, 0)
	await _wait_physics(5)
	for r in pen.ponies():
		var bb: Node = pen.body_for(r.uid)
		if bb != null:
			print("ANIMS ", (bb.call("get_animation_player") as AnimationPlayer).get_animation_list())
			break
	menu.call("open")
	for i in 40:
		await process_frame
	await _shot("sunny_counter", 4)
	print("COUNTER lines ", menu.call("drawn_lines"), " clerk ", menu.call("clerk_line"))
	menu.call("confirm")
	await _shot("sunny_counter_ask", 6)
	print("ASK lines ", menu.call("drawn_lines"))
	menu.set("_selected", 0)
	var cine := Cinematic.shared(self)
	var started := [0]
	cine.started.connect(func() -> void: started[0] = Time.get_ticks_msec(), CONNECT_ONE_SHOT)
	cine.finished.connect(func(_s: bool) -> void:
		print("SENDOFF scene length ", Time.get_ticks_msec() - started[0], " ms"), CONNECT_ONE_SHOT)
	menu.call("confirm")
	for i in 600:
		await process_frame
		if started[0] > 0:
			break
	var t0: int = started[0]
	var marks := [400, 800, 1100, 1400, 1800, 2400, 3000, 3500]
	var k := 0
	while k < marks.size() and Time.get_ticks_msec() - t0 < 6000:
		await process_frame
		if Time.get_ticks_msec() - t0 >= marks[k]:
			root.get_texture().get_image().save_png(out.path_join("sunny_sendoff_%d.png" % k))
			print("SHOT sunny_sendoff_%d at %d ms playing %s" % [k, Time.get_ticks_msec() - t0, Cinematic.is_playing()])
			k += 1
	var waited := 0
	while Cinematic.is_playing() and waited < 600:
		await process_frame
		waited += 1
	print("SENDOFF done after ", Time.get_ticks_msec() - t0, " ms; first_placed ",
		(story.call("get_var", "first_placed", {}) as Dictionary).get("family", "?"))
	for i in 20:
		await process_frame
	await _shot("sunny_after_sendoff", 2)
	# --- Day 2: her yard ------------------------------------------------------------------
	ranch.set("_arg_world_time", 1200.0 + 400.0)
	ranch.call("_rebuild_world_state")
	await _wait_physics(60)
	var yp: Node3D = ranch.call("yard_pony")
	print("YARD pony ", yp, " at ", yp.global_position if yp != null else Vector3.ZERO,
		" spot ", SunnyAcres.yard_spot(), " act_one ", ranch.call("act_one"))
	var yard: Vector3 = _ground(SunnyAcres.yard_spot())
	var face := SunnyAcres.YARD_FACING
	await _wait_physics(120)
	_frame(yard + face * 7.0 + face.cross(Vector3.UP) * 2.5 + Vector3(0, 2.6, 0), yard + Vector3(0, 0.7, 0), 55.0)
	await _shot("sunny_yard", 6)
	_frame(yard + face * 3.4 + face.cross(Vector3.UP) * 1.0 + Vector3(0, 1.5, 0), (yp.global_position if yp != null else yard) + Vector3(0, 0.8, 0), 50.0)
	await _shot("sunny_yard_close", 6)
	player.global_position = _ground(yard + face * 6.0) + Vector3(0, 0.3, 0)
	_aim_rig(-face)
	await _wait_physics(40)
	_rig_camera()
	await _shot("sunny_yard_play", 6)
	_frame(yard + Vector3(0, 40, 0), yard + Vector3(0, 0, 0.01), 50.0)
	await _shot("sunny_yard_top", 6)
	# --- Day 3: unchanged from here (the Depot, the debt) -------------------------------------
	ranch.set("_arg_world_time", 2400.0 + 400.0)
	ranch.call("_rebuild_world_state")
	await _wait_physics(30)
	player.global_position = _ground(crate + out_dir * 6.0 + side * 3.5) + Vector3(0, 0.3, 0)
	_aim_rig(-out_dir)
	await _wait_physics(20)
	_rig_camera()
	await _shot("sunny_day3_hud", 30)
	print("DAY3 debt ", ranch.get_node("HUD").call("debt_state"), " yard ", ranch.call("yard_pony"))
	# Day 3's crack: the yard stands empty (FIRST_HOUR Day 3).
	_frame(yard + face * 7.0 + face.cross(Vector3.UP) * 2.5 + Vector3(0, 2.6, 0), yard + Vector3(0, 0.7, 0), 55.0)
	await _shot("sunny_yard_day3_empty", 6)
	print("YARD3 node ", ranch.get_node_or_null("FamilyYard"), " pony ", ranch.call("yard_pony"))
	# --- Day 4's dawn: the twist (world/twist_cart.gd) ------------------------------------
	var cart: Node3D = ranch.call("twist_cart")
	await _wait_physics(30)
	var fp: Vector3 = cart.call("face_point")
	var cp: Vector3 = cart.global_position
	print("TWIST cart ", cp, " pony ", cart.get("pony"))
	_frame(cp + Vector3(6.0, 3.0, 6.0), cp + Vector3(0, 1.0, 0), 50.0)
	await _shot("twist_wide", 8)
	var fwd: Vector3 = -(cart.get("pony") as Node3D).global_basis.z if cart.get("pony") != null else Vector3.FORWARD
	_frame(fp + fwd * 2.2 + Vector3(0, 0.15, 0), fp, 45.0)
	await _shot("twist_close", 8)
