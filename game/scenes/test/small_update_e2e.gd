extends SceneTree
## SMALL UPDATES, END TO END, with real patches (tools/test_small_update.sh serves them and reads the result).
## A copy of version --from, with its patch saved, meets the server's manifest; the card's own button is pressed.

func _initialize() -> void:
	await process_frame
	var from := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="): from = a.substr(7)
	var up: Node = root.get_node(^"Updater")
	up.version = from
	var card: CanvasLayer = null
	up.finished.connect(func(ok: bool, msg: String) -> void:
		print("E2E finished ok=%s '%s' state=%s" % [ok, msg, FileAccess.get_file_as_string("user://updates/state.json")])
		print("E2E files %s" % ", ".join(DirAccess.get_files_at("user://updates")))
		quit())
	up.update_found.connect(func(info: Dictionary) -> void:
		card = (load("res://ui/update_card.gd") as GDScript).show_for(root, up, info)
		await process_frame
		print("E2E card: %s" % card._sub.text.replace("\n", " / "))
		var t := Time.get_ticks_msec()
		card._on_go()
		up.finished.connect(func(_o: bool, _m: String) -> void: print("E2E took %d ms" % (Time.get_ticks_msec() - t))))
	up.check()
	await create_timer(70.0).timeout
	print("E2E TIMEOUT")
	quit()
