extends SceneTree
## THE NEW-GAME INTRO, IN THE GAME (2026-12-20, D1-D3): boots a new game as a player does
## (creator confirmed), lets the Mayor's welcome play, and saves a still every 0.5 s of it
## (and of the first tour beat, with --tour) to <out>/s<frame>.png. Prints INTRO_* lines.
##   gpu_run.sh intro "<out>/done.txt" --fixed-fps 30 -s res://scenes/test/intro_probe.gd -- --out=<dir> [--tour]
const BootIntentScript := preload("res://world/boot_intent.gd")
const WorldStateScript := preload("res://systems/world_state.gd")

var out := "/tmp/intro_probe"
var tour := false
## --market: skip the welcome, mark the pens and Sunny Acres seen, walk-free to the Market:
## the tour's Market stop plays Derpy's wall smash (C2); stills of it.
var market := false
var ranch: Node
var player: Node3D
var _grab_on := false
var _n := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a == "--tour":
			tour = true
		elif a == "--market":
			market = true
	DirAccess.make_dir_recursive_absolute(out)
	process_frame.connect(_grab)
	_run.call_deferred()


func _grab() -> void:
	if not _grab_on:
		return
	_n += 1
	if _n % 15 == 0:
		preload("res://scenes/test/shot_image.gd").of(root).save_png(out.path_join("s%05d.png" % _n))


func _run() -> void:
	root.get_window().size = Vector2i(1280, 720)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	for i in 60000:
		await process_frame
		ranch = current_scene
		if ranch != null and ranch.get("people") != null and i > 30:
			break
	var w: Object = null
	for i in 60000:
		await process_frame
		var cs: Node = ranch.get("creation_screen")
		if cs != null and bool(cs.call("is_open")) and bool(ranch.get("boot_done")):
			cs.call("confirm")
		w = ranch.get("_world")
		if w != null and i > 10:
			w.call("pin", WorldStateScript.Phase.DAY, WorldStateScript.Weather.CLEAR)
		if Cinematic.is_playing():
			break
	player = ranch.get("player") as Node3D
	print("INTRO_START player=%s" % str(player.global_position))
	var depot := ranch.get_node_or_null(^"Buildings/Depot") as Node3D
	var market_node := ranch.get_node_or_null(^"Buildings/Market") as Node3D
	print("INTRO_PLACES depot=%s market=%s" % [str(depot.global_position), str(market_node.global_position)])
	if market:
		Cinematic.shared(self).skip()
		while Cinematic.is_playing():
			await process_frame
		for i in 60:
			await process_frame
		var story: Object = ranch.call("get_story")
		story.call("set_flag", "tour_pens")
		story.call("set_flag", "tour_depot")
		player.global_position = market_node.global_position + Vector3(-6.0, 1.0, 4.0)
		for i in 120:
			await process_frame
			if Cinematic.is_playing():
				break
		print("INTRO_DERPY playing=%s" % str(Cinematic.is_playing()))
		_grab_on = true
		while Cinematic.is_playing() or bool(ranch.get("_derpy_opening_on")):
			await process_frame
		for i in 60:
			await process_frame
		print("INTRO_DERPY_END flag=%s next=%s" % [str(story.call("has_flag", "cine_derpyhooves")), str(ranch.call("current_objective"))])
		_grab_on = false
		FileAccess.open(out.path_join("done.txt"), FileAccess.WRITE).store_string("done")
		print("INTRO_OK")
		quit()
		return
	_grab_on = true
	var t0 := Engine.get_process_frames()
	while Cinematic.is_playing():
		await process_frame
	print("INTRO_END frames=%d" % (Engine.get_process_frames() - t0))
	for i in 45:
		await process_frame
	var tumble: Node3D = ranch.get("people").call("npc", &"tumble")
	print("INTRO_AFTER tumble=%s following=%s flags=%s" % [str(tumble.global_position) if tumble != null else "none",
		str(tumble.get("mode")) if tumble != null else "-", str(ranch.call("get_story").flags.keys())])
	print("INTRO_OBJECTIVE %s" % str(ranch.call("current_objective")))
	if tour:
		# Stand a moment (does Tumble lead?), then walk after her toward the pens.
		for i in 120:
			await process_frame
		var goal: Vector3 = (ranch.call("_guide_place", &"pens")[0] as Node3D).global_position
		var rig: Node3D = ranch.get("_rig")
		for i in 240:
			var d := goal - player.global_position
			if Vector2(d.x, d.z).length() < 10.0 or Cinematic.is_playing():
				break
			rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), 0.1)
			Input.action_press(&"move_forward")
			await process_frame
		Input.action_release(&"move_forward")
		print("INTRO_LEAD tumble=%s player=%s pens=%s" % [str(tumble.global_position), str(player.global_position), str(goal)])
		var place: Array = ranch.call("_guide_place", &"pens")
		var at: Vector3 = (place[0] as Node3D).global_position
		player.global_position = at + Vector3(6.0, 1.0, 0.0)
		for i in 120:
			await process_frame
			if Cinematic.is_playing():
				break
		print("INTRO_TOUR_BEAT playing=%s" % str(Cinematic.is_playing()))
		while Cinematic.is_playing():
			await process_frame
		for i in 30:
			await process_frame
		print("INTRO_TOUR_NEXT %s" % str(ranch.call("current_objective")))
	_grab_on = false
	var f := FileAccess.open(out.path_join("done.txt"), FileAccess.WRITE)
	f.store_string("done")
	f.close()
	print("INTRO_OK")
	quit()
