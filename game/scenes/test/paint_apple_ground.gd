extends SceneTree
## Paints game/assets/areas/apple_ground.png from world/appleloosa.gd's own h() and paint_at().
##   godot --headless --path game -s res://scenes/test/paint_apple_ground.gd
func _initialize() -> void:
	var t: Node3D = (load("res://world/appleloosa.gd") as Script).new()
	var noise: FastNoiseLite = t.get("_noise")
	noise.seed = 21
	noise.frequency = 0.045
	var size: Rect2 = t.get("SIZE")
	var w := 1500
	var h := 1200
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for j in h:
		for i in w:
			img.set_pixel(i, j, t.call("paint_at", size.position.x + size.size.x * (i + 0.5) / w, size.position.y + size.size.y * (j + 0.5) / h))
	DirAccess.make_dir_recursive_absolute("res://assets/areas")
	img.save_png("res://assets/areas/apple_ground.png")
	print("PAINTED")
	t.free()
	quit()
