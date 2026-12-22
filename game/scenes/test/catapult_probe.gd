extends SceneTree
## THE TOWN'S CATAPULT (N69): walk to its plate, press the ranch's E action, fly at the bullseye,
## land. Three goes. With a display, --out=<abs dir> keeps frames.
##   CATAPULT go <n> aimed <m from the star> landed <m from it> hits <n> bits <n>   CATAPULT_DONE
const CatapultScript := preload("res://world/catapult.gd")
var out := ""
var shot := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	_run.call_deferred()


func _snap() -> void:
	if out == "" or DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_jpg(out.path_join("%02d.jpg" % shot), 0.9)
	shot += 1


func _run() -> void:
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	root.get_window().size = Vector2i(1280, 720)
	preload("res://world/boot_intent.gd").driven = true
	change_scene_to_file("res://world/ranch.tscn")
	var ranch: Node = null
	for i in 3000:
		await process_frame
		ranch = current_scene
		if ranch != null and bool(ranch.get("boot_done")):
			break
	var cfg: Object = ranch.get("_settings")
	if cfg != null:
		cfg.set("pause_on_focus_loss", false)
	paused = false
	var player := ranch.get("player") as CharacterBody3D
	var cata: CatapultScript = ranch.call("town_catapult")
	if cata == null:
		print("CATAPULT_FAIL none in the valley")
		quit(1)
		return
	var bits0: int = ranch.call("_current_bits")
	for n in 3:
		var s := cata.seat_point()
		ranch.call("_place_player", s + cata.global_basis.x * 1.6 + Vector3(0, 0.4, 0), 0.0)
		for i in 60:
			await physics_frame
		var way := cata.target - s
		way.y = 0.0
		var rig: Node = player.get_node_or_null(^"CameraPivot/CameraRig")
		if rig != null and rig.has_method("reset_look") and cata.target != Vector3.INF:
			rig.call("reset_look", atan2(-way.x, -way.z))
		for i in 30:
			await physics_frame
		_snap()
		var c3 := root.get_camera_3d()
		print("CATAPULT cam %s fwd %s way %s" % [c3.get_path(), (-c3.global_basis.z).snapped(Vector3.ONE * 0.1), way.normalized().snapped(Vector3.ONE * 0.1)])
		var kinds := []
		for c: Dictionary in ranch.call("interaction_candidates"):
			kinds.append(int(c["kind"]))
		var star := cata.target
		var ok := cata.use()
		var top := 0.0
		for i in 420:
			await physics_frame
			top = maxf(top, player.global_position.y - s.y)
			if n == 0 and i % 22 == 0 and i < 340:
				_snap()
			if i > 90 and not cata.flying:
				break
		var land := player.global_position
		print("CATAPULT go %d offered %s used %s star %s range %.1f landed %.1f m from it, top %.1f, hits %d bits +%d" % [n,
			kinds.has(int(Interaction.Kind.LAUNCH)), ok, star.snapped(Vector3.ONE * 0.1), Vector2(way.x, way.z).length(),
			Vector2(land.x - star.x, land.z - star.z).length(), top, cata.hits, int(ranch.call("_current_bits")) - bits0])
		for i in 200:
			await physics_frame
			if not cata.busy:
				break
	print("CATAPULT_DONE")
	quit(0)
