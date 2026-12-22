extends SceneTree
## THE UPDATER, END TO END (systems/updater.gd). --phase=make writes a patch pack; --phase=get
## checks a manifest served on 127.0.0.1, downloads and verifies; --phase=after shows what runs.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var phase := ""
	var out := ""
	for a in args:
		if a.begins_with("--phase="): phase = a.substr(8)
		if a.begins_with("--out="): out = a.substr(6)
	if phase == "make":
		var pk := PCKPacker.new()
		pk.pck_start(out)
		var tmp := OS.get_environment("UPD_TMP")
		pk.add_file("res://build_info.json", tmp + "/bi.json")
		pk.add_file("res://updater_probe.txt", tmp + "/probe.txt")
		pk.flush()
		print("UPD_MADE %s" % out)
		quit()
		return
	await process_frame
	var up: Node = root.get_node(^"Updater")
	print("UPD_RUNNING version=%s base=%s patched=%s" % [up.version, up.base_version, up.patched])
	if phase == "after":
		print("UPD_PROBE %s" % (FileAccess.get_file_as_string("res://updater_probe.txt").strip_edges() if FileAccess.file_exists("res://updater_probe.txt") else "missing"))
		quit()
		return
	var found := [false]
	up.connect(&"update_found", func(info: Dictionary) -> void:
		found[0] = true
		print("UPD_FOUND %s kind=%s" % [info.version, info.kind])
		up.call(&"download"))
	up.connect(&"finished", func(ok: bool, msg: String) -> void:
		print("UPD_FINISHED ok=%s %s" % [ok, msg])
		quit())
	up.call(&"check")
	await create_timer(20.0).timeout
	print("UPD_TIMEOUT found=%s" % found[0])
	quit()
