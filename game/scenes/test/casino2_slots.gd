extends SceneTree
## N48: the slot machine's new paytable, a pair landing, and a dead spin.
const Boot := preload("res://scenes/test/laneb_boot.gd")
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	root.get_window().size = Vector2i(1600, 900)
	var bg := ColorRect.new()
	bg.color = Color(0.45, 0.25, 0.42)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var menu: Node = load("res://ui/slots_menu.tscn").instantiate()
	root.add_child(menu)
	menu.set("can_open", func() -> bool: return true)
	menu.set("chips_provider", func() -> int: return 640)
	menu.call("open")
	await Boot.shot(self, out.path_join("a_open.png"), 20)
	var reels: Array[int] = [2, 0, 2]
	menu.call("show_spin", reels, 100, 50)
	for i in 900:
		await process_frame
		if float(menu.get("_flash")) > 0.6:
			break
	await Boot.shot(self, out.path_join("b_pair.png"), 0)
	print("CASINO2_SLOTS_DONE")
	quit(0)
