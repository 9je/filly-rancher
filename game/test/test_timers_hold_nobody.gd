extends GutTest
## A TIMER OF THE TREE OUTLIVES WHO IT IS FOR (the soak bot, 2026-12-31: "Lambda capture at index 0 was freed", led_out.gd: the Collector's
## mouth was to shut in 1.8 s, and the film was skipped). A lambda on get_tree().create_timer() that asks whether somepony it holds is still
## there says by that that she may not be, and then the engine has complained already. Hers: her.create_tween().tween_callback(f).set_delay(s)
## goes when she goes. (Or hold weakref(her).)

func _scripts(dir: String, out: PackedStringArray) -> void:
	for d in DirAccess.get_directories_at(dir):
		if d not in ["test", "addons", "test_input"]:
			_scripts(dir.path_join(d), out)
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))


func test_no_timer_asks_after_somepony_it_holds() -> void:
	var asks := RegEx.create_from_string("is_instance_valid\\((\\w+)\\)|\\b(\\w+) != null")
	var files := PackedStringArray()
	_scripts("res://", files)
	assert_gt(files.size(), 400)
	var bad: Array[String] = []
	var timers := 0
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		if not text.contains("timeout.connect(func("):
			continue
		var lines := text.split("\n")
		for i in lines.size():
			var at := lines[i].find("timeout.connect(func(")
			if at < 0 or not lines[i].contains("create_timer("):
				continue
			timers += 1
			var deep := _deep(lines[i])
			var body := lines[i].substr(at)
			for k in range(i + 1, lines.size()):
				if lines[k].strip_edges() != "" and _deep(lines[k]) <= deep:
					break
				body += "\n" + lines[k]
			for m in asks.search_all(body):
				var who := m.get_string(1) + m.get_string(2)
				# (Her script's own, or found by the lambda itself.)
				if who != "self" and not body.contains("var %s" % who) and RegEx.create_from_string("(?m)^[@\\w( ),\"^]*var %s\\b" % who).search(text) == null:
					bad.append("%s:%d holds %s" % [path, i + 1, who])
	assert_gt(timers, 20)
	assert_eq(bad.size(), 0, "\n".join(bad))


func _deep(l: String) -> int:
	return l.length() - l.lstrip("\t").length()
