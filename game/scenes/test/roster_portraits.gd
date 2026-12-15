extends SceneTree
## Every canon pony's baked portrait, for the encounter roster page (docs/ENCOUNTERS.md).
## Run: gpu run -s res://scenes/test/roster_portraits.gd -- --out=<abs dir>  (writes done.png)
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	root.get_window().size = Vector2i(800, 600)
	var baker := PortraitBaker.shared(self)
	await process_frame
	for f: String in DirAccess.get_files_at("res://assets/converted/ponies"):
		if not f.ends_with(".glb"):
			continue
		var id := f.get_basename()
		var path := "res://data/ponies/%s.tres" % id
		if not ResourceLoader.exists(path):
			print("ROSTER_MISSING ", id)
			continue
		var holder := Node3D.new()
		root.add_child(holder)
		holder.add_child(PonyVisuals.build(load(path)))
		baker.portrait(id, holder)
		for i in 60:
			await process_frame
			if baker.has_portrait(id):
				break
		var tex: Texture2D = baker.portrait(id, null)
		if tex != null:
			tex.get_image().save_png("%s/%s.png" % [out, id])
		holder.queue_free()
		await process_frame
	root.get_texture().get_image().save_png(out.path_join("done.png"))
	print("ROSTER_OK")
	quit(0)
