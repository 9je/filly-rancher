extends "res://scenes/test/char_game_harness.gd"
## BOTH EYES OF EACH OF THE MANE SIX, FROM BOTH SIDES, IN EACH CLIP THAT TURNS THEM (actors/pony/pony_face.gd
## _keep_irises_out): a row a pony, two pictures a clip.
##   ... -s res://scenes/test/iris_look.gd -- --pony=applejack --out=/abs/dir     IRIS_DONE
const WHO: Array[StringName] = [&"applejack", &"rarity", &"twilight", &"rainbowdash", &"fluttershy"]
const CLIPS := [["idle", 0.2], ["startle", 0.17], ["hop", 0.25], ["jump", 0.4], ["look", 0.7], ["shake", 0.25], ["struggle", 0.35]]
const W := 270
const H := 230


func _initialize() -> void:
	super()
	_go.call_deferred()


func _process(_d: float) -> bool:
	return false


func _go() -> void:
	_game.queue_free()
	_pony.visible = false
	var views: Array[SubViewport] = []
	var cams: Array[Camera3D] = []
	for i in 2:
		var v := SubViewport.new()
		v.size = Vector2i(W, H)
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(v)
		v.world_3d = root.find_world_3d()
		var c := Camera3D.new()
		c.fov = 32.0
		v.add_child(c)
		c.make_current()
		views.append(v)
		cams.append(c)
	var sheet := Image.create(W * 2 * CLIPS.size(), H * WHO.size(), false, Image.FORMAT_RGB8)
	for r in WHO.size():
		var p: Node3D = PonyScene.instantiate()
		p.position = Vector3(0, 0, -4)
		_world.add_child(p)
		p.call("setup", load("res://data/ponies/%s.tres" % WHO[r]))
		for i in 60:
			await process_frame
		p.set_physics_process(false)
		p.set_process(false)
		var an: AnimationPlayer = p.find_children("*", "AnimationPlayer", true, false)[0]
		var li: MeshInstance3D = p.find_child("Base_Iris_L", true, false)
		var ri: MeshInstance3D = p.find_child("Base_Iris_R", true, false)
		for k in CLIPS.size():
			an.speed_scale = 1.0
			an.play(CLIPS[k][0], 0.0)
			an.seek(CLIPS[k][1], true)
			an.speed_scale = 0.0
			for i in 6:
				await process_frame
				var a := li.global_transform * li.get_aabb().get_center()
				var b := ri.global_transform * ri.get_aabb().get_center()
				var mid := (a + b) * 0.5
				# Her own left is +x, ahead of her +z.
				var ahead := (a - b).normalized().cross(Vector3.UP).normalized()
				for j in 2:
					cams[j].global_position = mid + ahead * 1.15 + (a - b).normalized() * (0.75 if j == 0 else -0.75)
					cams[j].look_at(mid)
			await RenderingServer.frame_post_draw
			for j in 2:
				var img := views[j].get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(img, Rect2i(0, 0, W, H), Vector2i((k * 2 + j) * W, r * H))
		p.queue_free()
		await process_frame
	sheet.save_jpg(String(_args.get("out", "")) + "/iris.jpg", 0.9)
	print("IRIS_DONE")
	quit()
