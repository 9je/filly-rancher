extends SceneTree
## The capture picture of everypony, taken in the middle of her laugh (the moment you win her).   CARDS_DONE
##   -- --frames=<dir> [--face=laugh] [--ponies=a,b]
const PonyScene := preload("res://actors/pony/pony.tscn")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var face := &"laugh"
	var ids: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
		if a.begins_with("--face="):
			face = StringName(a.substr(7))
		if a.begins_with("--ponies="):
			ids.assign(a.substr(9).split(","))
	if ids.is_empty():
		for f in DirAccess.get_files_at("res://data/ponies"):
			ids.append(f.get_basename())
	var world := Node3D.new()
	root.add_child(world)
	var cam := Camera3D.new()
	world.add_child(cam)
	var hud: CanvasLayer = (load("res://ui/hud.tscn") as PackedScene).instantiate()
	root.add_child(hud)
	var n := 0
	for id in ids:
		var p: Node3D = PonyScene.instantiate()
		p.position = Vector3(0, -500, 0)
		world.add_child(p)
		var inst: PonyInstance = PonyInstanceScript.create(StringName(id))
		if inst == null:
			continue
		p.call("setup", inst.data())
		for i in 4:
			await process_frame
		var body := (p.get("visuals") as Node3D).get_child(0) as Node3D
		var act := PonyActing.attach(body)
		act.express(face, 0.05)
		for i in 12:
			await process_frame
		var card: Control = hud.call("catch_card")
		card.call("show_catch", inst, p)
		var pic: Texture2D = null
		for i in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		pic = (card.get("_portrait") as TextureRect).texture
		if pic != null:
			var im := pic.get_image()
			im.convert(Image.FORMAT_RGBA8)
			var bg := Image.create(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8)
			bg.fill(Color(0.75, 0.78, 0.86))
			bg.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i.ZERO)
			bg.convert(Image.FORMAT_RGB8)
			bg.save_jpg("%s/f_%04d.jpg" % [out, n], 0.9)
			print("CARD %d %s" % [n, id])
			n += 1
		p.queue_free()
		await process_frame
	print("CARDS_DONE")
	quit()
