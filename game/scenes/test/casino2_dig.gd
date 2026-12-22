extends SceneTree
## N60: Gem Dig on the felt (ready, mid round, taken, eaten), its lobby tile and its table in the hall.
const Boot := preload("res://scenes/test/laneb_boot.gd")
const DigScript := preload("res://systems/gem_dig.gd")
var out := ""
var _dealt: Array[int] = []
var _open: Array[int] = []
var _stake := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _gems(menu: Node, n: int) -> void:
	for b in [12, 6, 18, 8, 16, 2, 22, 10, 14, 0]:
		if n <= 0:
			return
		if not (b in _dealt) and not (b in _open):
			_open.append(b)
			menu.call("show_gem", b, _open.size())
			n -= 1
			for i in 12:
				await process_frame


func _run() -> void:
	await process_frame
	root.get_window().size = Vector2i(1600, 900)
	var bg := ColorRect.new()
	bg.color = Color(0.45, 0.25, 0.42)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var menu: Node = load("res://ui/gem_dig_menu.tscn").instantiate()
	root.add_child(menu)
	menu.set("can_open", func() -> bool: return true)
	menu.set("chips_provider", func() -> int: return 1240)
	menu.call("open")
	await Boot.shot(self, out.path_join("a_ready.png"), 20)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_dealt = DigScript.deal(rng, 3)
	menu.call("show_deal", 50, 3)
	await _gems(menu, 5)
	await Boot.shot(self, out.path_join("b_mid.png"), 3)
	menu.call("show_take", DigScript.payout(50, 3, 5), _dealt)
	await Boot.shot(self, out.path_join("c_took.png"), 45)
	_open = []
	menu.call("show_deal", 50, 3)
	await _gems(menu, 4)
	menu.call("show_bug", _dealt[0], _dealt)
	await Boot.shot(self, out.path_join("d_eaten.png"), 100)
	var t0 := Time.get_ticks_usec()
	for i in 120:
		await process_frame
	print("INFO frame ms ", float(Time.get_ticks_usec() - t0) / 120000.0)
	menu.free()
	paused = false
	var lobby: Node = load("res://ui/casino_menu.tscn").instantiate()
	root.add_child(lobby)
	lobby.call("open")
	await Boot.shot(self, out.path_join("e_lobby.png"), 20)
	lobby.free()
	paused = false
	var hall: Node3D = load("res://world/palace_interior.gd").new()
	bg.free()
	root.add_child(hall)
	hall.visible = true
	hall.call("set_active", true)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.global_position = hall.to_global(Vector3(6.6, 2.0, 6.0))
	cam.look_at(hall.to_global(Vector3(11.2, 1.5, 4.4)))
	cam.make_current()
	await Boot.shot(self, out.path_join("f_hall.png"), 90)
	print("CASINO2_DIG_DONE")
	quit(0)
