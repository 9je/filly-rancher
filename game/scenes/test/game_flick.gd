extends "res://scenes/test/games_reel.gd"
## WHAT BLINKS IN A PONY'S OWN GAME: games_reel.gd's bot plays it with the real lens, every picture is kept, and
## tools/flicker_find.py (its walk) looks through them. Ponies and cues move, so each finding has to be looked at:
## <out>/<kind>_<nn>.png, three pictures side by side.   -- --out=/abs --ponies=lyra [--limit=20] [--from_s=4]   REEL_DONE
const B := 4
var _book: FileAccess
var _n := 0
var _size := Vector2i.ZERO


func _play(id: StringName, where: String) -> void:
	var file := String(arg.out).path_join("%s.l8" % id)
	_book = FileAccess.open(file, FileAccess.WRITE)
	_n = 0
	RenderingServer.frame_post_draw.connect(_shot)
	await super._play(id, where)
	RenderingServer.frame_post_draw.disconnect(_shot)
	_book.close()
	var got: Array = []
	OS.execute("python3", [ProjectSettings.globalize_path("res://").path_join("../tools/flicker_find.py"), file, str(_size.x), str(_size.y), "walk", String(arg.get("most", "20"))], got, true)
	var lines := String(got[0]).split("\n", false)
	print("MOTION game_%s frames=%d %s" % [id, _n, lines[0] if not lines.is_empty() else "nothing"])
	for k in range(1, lines.size()):
		var q := lines[k].split(" ")
		if q.size() < 7:
			continue
		var i := int(q[1])
		var px := Vector2i(int(q[2]) * B + B / 2, int(q[3]) * B + B / 2)
		var r := 80
		var sheet := Image.create_empty(r * 6 + 8, r * 2, false, Image.FORMAT_RGB8)
		for j in 3:
			var img := Image.load_from_file(_pic(clampi(i - 1 + j, 0, _n - 1)))
			var from := (px - Vector2i(r, r)).clamp(Vector2i.ZERO, img.get_size() - Vector2i(r * 2, r * 2))
			sheet.blit_rect(img, Rect2i(from, Vector2i(r * 2, r * 2)), Vector2i(j * (r * 2 + 4), 0))
		sheet.save_png(String(arg.out).path_join("game_%s_%02d.png" % [id, k]))
		print("HIT game_%s_%02d %s by=%s cells=%s times=%s frame=%d px=%s" % [id, k, q[0], q[4], q[5], q[6], i, px])
	for i in _n:
		DirAccess.remove_absolute(_pic(i))
	DirAccess.remove_absolute(file)
	FileAccess.open(String(arg.out).path_join("done.l8"), FileAccess.WRITE).store_8(1)


func _pic(i: int) -> String:
	return String(arg.out).path_join("g_%05d.jpg" % i)


func _shot() -> void:
	var img := root.get_texture().get_image()
	img.save_jpg(_pic(_n), 0.9)
	var s := img.duplicate() as Image
	s.convert(Image.FORMAT_RGB8)
	for k in 2:
		s.shrink_x2()
	s.convert(Image.FORMAT_L8)
	_size = s.get_size()
	_book.store_buffer(s.get_data())
	_n += 1
