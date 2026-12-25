extends "res://scenes/test/motion_book.gd"
## A SIGN IN THE LENS'S WAY GOES IN DOTS, NOT ALL AT ONCE (world/place_sign.gd): the lens walks up to a sign and past it, and
## the pictures of the moment it thins are laid side by side.   -- --out=/abs/dir [--which=Market]   MOTION_BOOK_DONE


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	await _open()
	(ranch.get("player") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	cam = Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	ranch.add_child(cam)
	(ranch.get("_world") as Object).call("order", [24, 0, false])
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * 24 + 420.0)
	var n := 0
	for s: Node in ranch.find_children("*", "Node3D", true, false):
		if not s is PlaceSign or not (s as Node3D).is_visible_in_tree() or n >= 2:
			continue
		var sign_ := s as Node3D
		var mid := sign_.global_position
		var way := sign_.global_basis.z.normalized()
		cam.make_current()
		var strip: Array[Image] = []
		var was := -1.0
		for k in 400:
			cam.global_position = mid + way * (5.0 - k * 0.02) + Vector3(0.1, 0.1, 0)
			cam.look_at(mid - way * 3.0)
			if cam.global_position.distance_to(mid) < 0.15:
				break
			await process_frame
			await RenderingServer.frame_post_draw
			var now := float(s.get("_drawn"))
			if now != was and strip.size() < 12 and (now < 1.0 or was >= 0.0):
				var img := root.get_texture().get_image()
				img.resize(640, 360)
				img.convert(Image.FORMAT_RGB8)
				strip.append(img)
				print("THIN %s k=%d drawn=%.2f far=%.2f" % [s.get_path(), k, now, cam.global_position.distance_to(mid)])
			was = now
		if strip.is_empty():
			continue
		var sheet := Image.create_empty(640 * 4, 360 * 3, false, Image.FORMAT_RGB8)
		for i in strip.size():
			sheet.blit_rect(strip[i], Rect2i(0, 0, 640, 360), Vector2i(i % 4 * 640, i / 4 * 360))
		sheet.save_jpg(out.path_join("sign_%d.jpg" % n), 0.85)
		n += 1
	FileAccess.open(out.path_join("done.l8"), FileAccess.WRITE).store_8(1)
	print("MOTION_BOOK_DONE")
	quit(0)
