extends SceneTree
## Playtest 2026-12-21 screens on their own: the long name in its box and in the welcome letter
## (N1), the settings rows (N7), the Requisition plaque's four moods (N36), the form guide's names.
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
	bg.color = Color(0.42, 0.62, 0.42)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	# N1
	var look := PlayerLook.new()
	look.player_name = "Princess Moonwhisper Wwo"
	var screen: Node = load("res://ui/creation_screen.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	screen.call("open", look)
	screen.call("set_step", 0)
	await Boot.shot(self, out.path_join("a_name.png"), 30)
	screen.free()
	paused = false
	var letter: Node = load("res://ui/letter_panel.tscn").instantiate()
	root.add_child(letter)
	await process_frame
	letter.call("open", Letters.render(Letters.Id.WELCOME, {"name": look.player_name, "balance": 25000, "quota": 0}))
	await Boot.shot(self, out.path_join("b_letter.png"), 90)
	letter.free()
	paused = false
	# N7
	var settings: Node = load("res://ui/settings_menu.tscn").instantiate()
	root.add_child(settings)
	await process_frame
	settings.call("open", Settings.new())
	for i in 4:
		await process_frame
	settings.call("_show_tab", 2, false)
	await process_frame
	(settings.call("row_for", &"key_jump") as Control).grab_focus()
	await Boot.shot(self, out.path_join("c_settings.png"), 20)
	settings.free()
	paused = false
	# N36
	var at := Vector2(80, 60)
	for mood: Array in [[0, 90, "color", 0.1], [55, 90, "color", 0.4], [55, 90, "color", 0.75], [95, 90, "color", 0.75], [40, 220, "yield", 0.9]]:
		var p: Control = load("res://ui/quota_plaque.gd").new()
		p.scale = Vector2.ONE * 1.6
		p.position = at
		root.add_child(p)
		p.call("show_quota", mood[0], mood[1], mood[2], mood[3])
		at.y += 190.0
		if at.y > 700.0:
			at = Vector2(760, 60)
	await Boot.shot(self, out.path_join("d_quota.png"), 90)
	print("CASINO2_UI_DONE")
	quit(0)
