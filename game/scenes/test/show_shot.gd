extends SceneTree
## The Pony Show (OVERHAUL M5): the stand in the square, the pick on Day 1 and Day 6, and a
## result card. Writes show_stand.png, show_pick_day1.png, show_pick_day6.png, show_result.png.
##   gpu_run.sh show "<out>/show_result.png" -s res://scenes/test/show_shot.gd -- --out=<abs dir>
const BootIntentScript := preload("res://world/boot_intent.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _shot(name: String) -> void:
	for i in 40:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join(name))
	print("SHOWSHOT wrote ", name)


func _run() -> void:
	root.get_window().size = Vector2i(1600, 900)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	var ranch: Node = null
	for i in 900:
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

	# Ponies in the first pen: a blank, a fresh Bloom, a Bloom kept three nights, a named pony.
	var gen: Script = load("res://systems/pony_generator.gd")
	var grand: PlotData = ranch.call("_plots_catalogue").by_id(&"pen_grand")
	var slot0: PlotSlot = ranch.call("plot_slots")[0]
	if slot0.is_overgrown():
		slot0.set_overgrown(false)
	if slot0.is_empty():
		slot0.build(grand)
	var pen: Pen = slot0.get_built() as Pen
	for inst in pen.ponies():
		pen.remove_pony(inst.uid)
	var blank := PonyInstanceScript.create(&"stock_shy", 7001)
	blank.stock = gen.generate(7001).to_dict()
	var fresh := PonyInstanceScript.create(&"stock_curious", 7002)
	fresh.stock = gen.generate(7002).to_dict()
	var kept := PonyInstanceScript.create(&"stock_bold", 7003)
	kept.stock = gen.generate(7003).to_dict()
	pen.add_pony(blank)
	pen.add_pony(fresh)
	pen.add_pony(kept)
	pen.bloom_now(fresh)
	pen.bloom_now(kept)
	kept.level = 3
	kept.happiness = 0.9
	var named := PonyInstanceScript.create(&"fluttershy", 7004)
	named.level = 1
	pen.add_pony(named)
	for i in 20:
		await process_frame

	# The stand, from a step back in the square.
	var stand: Node3D = ranch.get_node_or_null(^"ShowStand")
	var player: Node3D = ranch.get("player")
	if stand != null and player != null:
		player.global_position = stand.global_position + Vector3(-3.5, 0.5, 7.5)
		var rig: Node3D = ranch.get("_rig")
		if rig != null:
			rig.rotation.y = 0.0
		for i in 30:
			await process_frame
		var cands: Array = ranch.call("interaction_candidates")
		print("SHOWSHOT far candidates: ", cands)
		await _shot("show_stand.png")
		player.global_position = stand.global_position + Vector3(0.0, 0.5, 2.2)
		for i in 10:
			await physics_frame
		print("SHOWSHOT near: ", ranch.call("is_near_show"), " ", ranch.call("interaction_candidates"))
	var menu: CanvasLayer = ranch.get("show_menu")
	var world: WorldState = ranch.call("get_world_state")
	menu.call("open")
	await _shot("show_pick_day1.png")
	print("SHOWSHOT lines: ", menu.call("drawn_lines"))
	menu.call("close")
	world.set_elapsed(WorldStateScript.CYCLE_SECONDS * 5.0 + 10.0)
	menu.call("open")
	await _shot("show_pick_day6.png")
	print("SHOWSHOT lines6: ", menu.call("drawn_lines"))
	menu.call("confirm")
	await _shot("show_result.png")
	print("SHOWSHOT result: ", menu.call("drawn_lines"))
	print("SHOT_OK")
	quit()
