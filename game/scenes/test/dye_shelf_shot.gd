extends SceneTree
## OVERHAUL M4 render: the gift shop's dye shelf, jars named for delivered ponies.
##   godot --path game -s res://scenes/test/dye_shelf_shot.gd -- --out=/abs/dir
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	root.get_window().size = Vector2i(1600, 900)
	var fi := FactoryInterior.new()
	var names := ["Sunny Day", "Little Sprout", "Mossy Glimmer", "Cinder Heart", "Pepper Mint", "Blue Bell",
		"Cherilee", "Apple Bloom", "Honey Drop"]
	for i in names.size():
		fi.dye_shades.append({"name": names[i], "coat": Color.from_hsv(float(i) / 9.0, 0.5, 0.9)})
	# _ready builds; set shades before it enters the tree.
	root.add_child(fi)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	root.add_child(env)
	var room: Node3D = fi.rooms[&"giftshop"]
	var half := FactoryInterior.ROOM_SIZE * 0.5
	var cam := Camera3D.new()
	root.add_child(cam)
	var shelf := room.global_position + Vector3(-3.0, 1.2, -1.0)
	cam.global_position = shelf + Vector3(2.6, 0.5, 0.0)
	cam.look_at(shelf, Vector3.UP)
	cam.current = true
	for i in 30:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join("dye_shelf_close.png"))
	cam.global_position = room.global_position + Vector3(half - 1.0, 1.7, 3.0)
	cam.look_at(shelf, Vector3.UP)
	for i in 20:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join("dye_shelf_room.png"))
	print("SHOT_OK")
	quit(0)
