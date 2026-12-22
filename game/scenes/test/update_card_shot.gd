extends SceneTree
## The update card over the real title: offer, downloading, and the installer variant.
const Card := preload("res://ui/update_card.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	root.size = Vector2i(1920, 1080)
	var title: Node = (load("res://ui/title_screen.tscn") as PackedScene).instantiate()
	title.set(&"has_save_provider", func() -> bool: return true)
	root.add_child(title)
	for i in 30:
		await process_frame
	var card: Node = Card.show_for(title, null, {"version": "0.1.4", "kind": "patch",
		"patch_size": 38000000, "notes": "Smoother days, and Fluttershy's bunnies behave."})
	for i in 20:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out.replace(".png", "_offer.png"))
	card.call(&"_on_progress", 0.42)
	card.get(&"_row").visible = false
	card.get(&"_bar").visible = true
	card.get(&"_sub").text = "Fetching the update..."
	for i in 10:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out.replace(".png", "_bar.png"))
	card.queue_free()
	Card.show_for(title, null, {"version": "0.2.0", "kind": "installer"})
	for i in 20:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out.replace(".png", "_installer.png"))
	print("CARDSHOT saved")
	quit(0)
