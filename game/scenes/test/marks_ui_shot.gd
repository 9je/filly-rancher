extends SceneTree
## The creator's steps (the mark drawn on past its rim, three stamps down) and the casino lobby.
##   -s res://scenes/test/marks_ui_shot.gd -- --out=<abs dir>        MARKS_UI_DONE
const Boot := preload("res://scenes/test/laneb_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	root.get_window().size = Vector2i(1600, 900)
	var screen: Node = load("res://ui/creation_screen.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	screen.call("open", PlayerLook.new())
	screen.call("set_step", 1)
	for i in 20:
		await process_frame
	var canvas: MarkCanvas = screen.call("canvas")
	var n := canvas.size.x
	canvas.set_brush(4)
	for row in 4:
		canvas.set_colour([Color(0.95, 0.3, 0.4), Color(1.0, 0.8, 0.3), Color(0.35, 0.7, 0.95), Color(0.6, 0.4, 0.9)][row])
		canvas.press_at(Vector2(0.5, 0.12 + 0.24 * row) * n)
		for i in 21:
			canvas.drag_to(Vector2(0.5 + 0.55 * sin(i * TAU / 20.0), 0.12 + 0.24 * row + 0.03 * sin(i * 1.3)) * n)
		canvas.end_stroke()
	await Boot.shot(self, out.path_join("a_scribble.png"), 20)
	canvas.clear_all()
	for kind: StringName in [&"talent:music", &"talent:stargazing", &"talent:kindness"]:
		canvas.add_stamp(kind, load("res://systems/mark_layout.gd").palette(kind))
	await Boot.shot(self, out.path_join("b_stamps.png"), 20)
	for step in [2, 3]:
		screen.call("set_step", step)
		await Boot.shot(self, out.path_join("c_step%d.png" % step), 30)
	screen.free()
	var menu: Node = load("res://ui/casino_menu.tscn").instantiate()
	root.add_child(menu)
	menu.set("can_open", func() -> bool: return true)
	menu.call("open")
	await Boot.shot(self, out.path_join("d_lobby.png"), 30)
	print("MARKS_UI_DONE")
	quit(0)
