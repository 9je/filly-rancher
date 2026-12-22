extends SceneTree
## WHAT THE FIRST SECONDS OF LOADING ARE: loads each thing ranch.tscn needs, in order, and times
## it (a thing's time is its own plus whatever it was the first to need).   LOADP_DONE
func _initialize() -> void:
	print("LOADP engine up %d ms" % Time.get_ticks_msec())
	var rows := []
	var t0 := Time.get_ticks_msec()
	var deps := Array(ResourceLoader.get_dependencies("res://world/ranch.tscn"))
	var order := []
	_deep("res://world/ranch.gd", order, {})
	for d: String in order + deps.map(func(d: String) -> String: return d.get_slice("::", 2) if "::" in d else d) + ["res://world/ranch.tscn"]:
		if d == "" or not ResourceLoader.exists(d):
			continue
		var t := Time.get_ticks_usec()
		load(d)
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		if ms >= 25.0:
			rows.append([ms, d])
	print("LOADP total %d ms of %d files" % [Time.get_ticks_msec() - t0, order.size()])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for r in rows.slice(0, 40):
		print("LOADP %6.0f %s" % r)
	var t := Time.get_ticks_msec()
	var n := (load("res://world/ranch.tscn") as PackedScene).instantiate()
	print("LOADP instantiate %d ms" % (Time.get_ticks_msec() - t))
	n.free()
	print("LOADP_DONE")
	quit()


## Preloads named in scripts, deepest first, so each is charged for itself.
func _deep(path: String, out: Array, seen: Dictionary) -> void:
	if seen.has(path):
		return
	seen[path] = true
	if path.ends_with(".gd"):
		var re := RegEx.create_from_string("preload\\(\"([^\"]+)\"\\)")
		for m in re.search_all(FileAccess.get_file_as_string(path)):
			_deep(m.get_string(1), out, seen)
	out.append(path)
