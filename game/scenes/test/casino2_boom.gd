extends SceneTree
## N63, N64, N65: the Rainboom sky on the pad, climbing, auto cashed out, away, and crashed.
const Boot := preload("res://scenes/test/laneb_boot.gd")
const RainboomScript := preload("res://systems/rainboom.gd")
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _fly(menu: Node, seconds: float) -> void:
	menu.call("advance", seconds)


func _run() -> void:
	await process_frame
	root.get_window().size = Vector2i(1600, 900)
	var bg := ColorRect.new()
	bg.color = Color(0.45, 0.25, 0.42)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var menu: Node = load("res://ui/rainboom_menu.tscn").instantiate()
	root.add_child(menu)
	menu.set("can_open", func() -> bool: return true)
	menu.set("chips_provider", func() -> int: return 640)
	menu.connect("cash_out_requested", func(at: float) -> void: menu.call("show_cash_out", at, roundi(50 * at)))
	menu.call("open")
	for c in [1.0, 1.42, 23.5, 2.2, 1.08, 6.3, 1.9]:
		menu.call("show_launch", c, 50)
		menu.call("advance", 1.0)
		menu.call("advance", 60.0)
		menu.call("advance", 9.0)
	menu.call("set_auto", true, 3.0)
	menu.call("show_launch", 4.2, 50)
	await Boot.shot(self, out.path_join("a_pad.png"), 20)
	await Boot.shot(self, out.path_join("a_pad.png"), 5)
	_fly(menu, 0.9)
	_fly(menu, RainboomScript.time_to(1.35))
	await create_timer(0.45).timeout
	await Boot.shot(self, out.path_join("b_climb.png"), 0)
	_fly(menu, maxf(0.0, RainboomScript.time_to(3.25) - float(menu.get("_flight_t"))))
	await create_timer(0.45).timeout
	await Boot.shot(self, out.path_join("c_auto.png"), 0)
	_fly(menu, 3.0)
	await create_timer(0.45).timeout
	await Boot.shot(self, out.path_join("d_away.png"), 0)
	_fly(menu, 9.0)
	menu.call("set_auto", false)
	menu.call("show_launch", 7.5, 50)
	_fly(menu, 0.95)
	_fly(menu, RainboomScript.time_to(6.5))
	await create_timer(0.45).timeout
	await Boot.shot(self, out.path_join("e_fast.png"), 0)
	menu.call("redraw")
	_fly(menu, maxf(0.0, RainboomScript.time_to(7.5) - float(menu.get("_flight_t"))) + 0.01)
	await create_timer(0.45).timeout
	await Boot.shot(self, out.path_join("f_fall.png"), 0)
	await create_timer(0.45).timeout
	await Boot.shot(self, out.path_join("g_fall.png"), 0)
	await create_timer(0.45).timeout
	await Boot.shot(self, out.path_join("h_poof.png"), 0)
	print("CASINO2_BOOM_DONE")
	quit(0)
