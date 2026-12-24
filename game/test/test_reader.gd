extends GutTest
## THE FREEZE ON A FIRST START (systems/reader.gd): the workers may never all have a file at once.
const Reader := preload("res://systems/reader.gd")
const DIR := "res://assets/audio/scenes/caves/"


func after_each() -> void:
	Reader.workers = 0


func _there() -> Array[String]:
	# (Sounds: the headless renderer cannot take pictures from two workers at a time.)
	var out: Array[String] = []
	for f in ResourceLoader.list_directory(DIR):
		if f.ends_with(".wav") and out.size() < 8:
			out.append(DIR + f)
	return out


func _all_in(files: Array[String]) -> bool:
	for i in 1500:
		if files.all(func(f: String) -> bool: return Reader.status(f) == ResourceLoader.THREAD_LOAD_LOADED):
			return true
		await get_tree().process_frame
	return false


func test_half_of_the_workers_are_always_free() -> void:
	var files := _there()
	assert_gt(files.size(), 5)
	for n: int in [2, 4, 16]:
		Reader.workers = n
		Reader.most = 0
		for f in files:
			assert_eq(Reader.ask(f), OK)
			assert_ne(Reader.status(f), ResourceLoader.THREAD_LOAD_INVALID_RESOURCE)
		assert_true(await _all_in(files), "all of them come, with %d workers" % n)
		assert_lte(Reader.most, maxi(1, mini(4, n / 2)), "%d workers" % n)
		for f in files:
			assert_true(Reader.take(f) is AudioStream, f)


func test_with_one_worker_it_is_read_when_it_is_taken() -> void:
	Reader.workers = 1
	var f := _there()[0]
	Reader.ask(f)
	assert_eq(Reader.status(f), ResourceLoader.THREAD_LOAD_LOADED)
	assert_true(Reader.take(f) is AudioStream)
	assert_true(Reader.has_room())


func test_taken_before_its_turn_it_is_read_here_and_leaves_the_line() -> void:
	Reader.workers = 2
	var files := _there()
	for f in files:
		Reader.ask(f)
	var last: String = files.back()
	assert_true(Reader.in_line(last))
	assert_true(Reader.take(last) is AudioStream)
	assert_false(Reader.in_line(last))
	files.erase(last)
	assert_true(await _all_in(files))
	for f in files:
		Reader.take(f)


func test_a_file_that_is_not_there_is_refused() -> void:
	assert_ne(Reader.ask("res://nowhere.glb"), OK)


func test_a_body_being_put_together_takes_a_place() -> void:
	Reader.workers = 2
	var go := {"on": false}
	var id := WorkerThreadPool.add_task(func() -> void:
		while not go.on:
			OS.delay_msec(1))
	Reader.task(id)
	assert_false(Reader.has_room())
	Reader.ask(_there()[0])
	assert_true(Reader.in_line(_there()[0]), "it waits for that")
	go.on = true
	Reader.done(id)
	WorkerThreadPool.wait_for_task_completion(id)
	assert_true(await _all_in([_there()[0]]))
	Reader.take(_there()[0])


func test_nobody_asks_the_engine_directly() -> void:
	var bad: Array[String] = []
	var dirs: Array[String] = ["res://"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d):
			if not sub.begins_with(".") and sub not in ["addons", "assets", "test"]:
				dirs.append(d.path_join(sub))
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd") and f != "reader.gd":
				for line in FileAccess.get_file_as_string(d.path_join(f)).split("\n"):
					if line.contains("load_threaded_") and not line.strip_edges().begins_with("#"):
						bad.append("%s: %s" % [d.path_join(f), line.strip_edges()])
	assert_eq(bad, [] as Array[String], "through systems/reader.gd")
