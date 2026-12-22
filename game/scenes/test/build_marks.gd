extends SceneTree
## tools/marks/svg/*.svg -> assets/marks/<name>.png (see tools/marks/build_marks.py).
func _init() -> void:
	var from := ProjectSettings.globalize_path("res://").path_join("../tools/marks/svg")
	var n := 0
	for f in DirAccess.get_files_at(from):
		if not f.ends_with(".svg"):
			continue
		var img := Image.new()
		if img.load_svg_from_string(FileAccess.get_file_as_string(from.path_join(f)), 1.0) != OK:
			print("MARK_BAD ", f)
			continue
		img.convert(Image.FORMAT_RGBA8)
		img.save_png("res://assets/marks/%s.png" % f.get_basename())
		n += 1
	print("MARKS_BUILT ", n)
	quit()
