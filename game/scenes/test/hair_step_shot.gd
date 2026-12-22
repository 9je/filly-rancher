extends SceneTree
## N2 RENDER: the creator's Mane and tail step in the real game with the new hair picked, on all
## three kinds of pony, and both strips scrolled to their ends.
const BootIntentScript := preload("res://world/boot_intent.gd")
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _shot(name: String, frames: int = 30) -> void:
	for i in frames:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("SHOT ", name)


func _turn(cs: Node, deg: float) -> void:
	var tt := cs.get_node_or_null(^"Layout/Stage/Viewport/SubViewport/Turntable") as Node3D
	tt.rotation.y = deg_to_rad(deg)
	cs.set("_drag_rest", 999.0)


func _run() -> void:
	root.get_window().size = Vector2i(1600, 900)
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	var ranch: Node = null
	for i in 900:
		await process_frame
		ranch = current_scene
		if ranch != null and ranch.get("people") != null and i > 30:
			break
	for i in 90:
		await process_frame
	# The xvfb pointer sits mid screen and would hover a card: park it in a corner.
	var mm := InputEventMouseMotion.new()
	mm.position = Vector2(2, 2)
	Input.parse_input_event(mm)
	var cs: Node = ranch.get("creation_screen")
	cs.call("set_step", CreationScreen.Step.HAIR)
	for pick: Array in [[&"twilight", 0, 25.0], [&"rarity", 0, 25.0], [&"fluttershy", 1, -60.0],
			[&"rainbowdash", 1, 40.0], [&"applejack", 0, -130.0], [&"kerfuffle", 2, 25.0],
			[&"scootaloo", 1, 25.0]]:
		cs.call("set_race", pick[1])
		cs.call("set_part", &"mane", pick[0])
		cs.call("set_part", &"tail", pick[0])
		cs.call("set_mane2", 3)
		_turn(cs, pick[2])
		await _shot("creator_%s" % pick[0])
	# The end of each strip.
	for scroll: String in ["ManePartScroll", "TailPartScroll"]:
		(cs.find_child(scroll, true, false) as ScrollContainer).scroll_horizontal = 9999
	await _shot("creator_strip_end")
	print("SHOT_OK")
	quit(0)
