extends RefCounted
## EVERY FILE READ ON A WORKER THREAD GOES THROUGH HERE. Never ResourceLoader.load_threaded_request() itself
## (test_reader.gd looks for it).
##
## THE FREEZE (found 2026-12-24 on Windows, in four first starts of six, in every version since v0.1.3): a mesh that
## arrives on a worker has its shaders made there and then, if they are not in the shader cache. That work is
## given to the other workers, and the one with the mesh waits for it, holding the shader's lock (Godot 4.7.2:
## ShaderRD::version_is_valid -> WorkerThreadPool::wait_for_group_task_completion). The title asked for eight files
## at once; on a PC with four cores all four workers sat with a mesh each, and there was nobody left to make a
## shader. Nothing ever moved again. Only with an empty cache: a first start, or the first after an update.
##
## So no more than half of the workers ever have a file, or a body to put together, at one time; the rest wait
## here in line. With a single worker nothing is read ahead at all.

const NEXT := ResourceLoader.THREAD_LOAD_IN_PROGRESS

## There is no picture (tests, most probes): nothing is made ahead, and everypony is there at once, whole and unpainted.
## A probe that times the main thread without a screen says  --as-seen  and gets the ways of a game with a picture:
## bodies and files on workers, painted, near and far (scenes/test/frame_book.gd).
static var no_picture := DisplayServer.get_name() == "headless" and not OS.get_cmdline_user_args().has("--as-seen")

## In line: path -> how often it was asked for. (A Dictionary keeps its order.)
static var _line := {}
## With a worker now.
static var _out: Array[String] = []
## Bodies being put together: WorkerThreadPool task ids.
static var _tasks: Array[int] = []
static var _polling := false
## For the tests: how many workers there are (0: ask the PC), and the most that were ever out at once.
static var workers := 0
static var most := 0


static func room() -> int:
	var n := workers
	# Without a screen (tests, probes) nothing is read ahead: that renderer's own lists are not made for two threads at a
	# time ("Attempting to initialize the wrong RID", test_crusaders five times in eight). The real one's are: RID_Owner
	# <Mesh, true> in renderer_rd/storage_rd/mesh_storage.h against dummy/storage/mesh_storage.h, Godot 4.7.2.
	if n <= 0 and no_picture:
		return 0
	if n <= 0:
		n = int(ProjectSettings.get_setting("threading/worker_pool/max_threads", -1))
		if n <= 0:
			n = OS.get_processor_count()
	return clampi(n / 2, 0, 4)


static func _busy() -> int:
	for i in range(_out.size() - 1, -1, -1):
		if ResourceLoader.load_threaded_get_status(_out[i]) != NEXT:
			_out.remove_at(i)
	# (A task somebody has waited for already is no task any longer, and asking after it is an error: they are taken
	# off by done().)
	for i in range(_tasks.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(_tasks[i]):
			_tasks.remove_at(i)
	return _out.size() + _tasks.size()


## Have `path` read. OK, as from ResourceLoader; take() it when status() says it is there.
static func ask(path: String) -> Error:
	if not ResourceLoader.exists(path):
		return ERR_FILE_NOT_FOUND
	if room() == 0:
		return OK  # (status() says it is there, and take() reads it.)
	_line[path] = int(_line.get(path, 0)) + 1
	_step()
	return OK


static func _step() -> void:
	if not _line.is_empty():
		var busy := _busy()
		while busy < room() and not _line.is_empty():
			var path: String = _line.keys()[0]
			var times: int = _line[path]
			_line.erase(path)
			# (Each asking is one taking: the engine counts them too.)
			for i in times:
				ResourceLoader.load_threaded_request(path)
			_out.append(path)
			busy += 1
			most = maxi(most, busy)
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or _polling == (not _line.is_empty()):
		return
	_polling = not _line.is_empty()
	if _polling:
		tree.process_frame.connect(_step)
	else:
		tree.process_frame.disconnect(_step)


## Still in line, no worker has it yet.
static func in_line(path: String) -> bool:
	return _line.has(path)


## As ResourceLoader.load_threaded_get_status(): in progress as long as it is in line.
static func status(path: String) -> ResourceLoader.ThreadLoadStatus:
	if room() == 0:
		return ResourceLoader.THREAD_LOAD_LOADED if ResourceLoader.exists(path) else ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	return NEXT if _line.has(path) else ResourceLoader.load_threaded_get_status(path)


## As ResourceLoader.load_threaded_get(). What no worker has yet is read here.
static func take(path: String) -> Resource:
	if room() == 0:
		return load(path)
	if _line.has(path):
		drop(path)
		return load(path)
	var out := ResourceLoader.load_threaded_get(path)
	_step()
	return out


## Not wanted any longer. (One that a worker has comes in, and is let go when it is next asked for.)
static func drop(path: String) -> void:
	if _line.has(path):
		_line[path] = int(_line[path]) - 1
		if _line[path] <= 0:
			_line.erase(path)


## Is there a worker to put a body together? If so, tell task() its id.
static func has_room() -> bool:
	return room() == 0 or _busy() < room()


static func task(id: int) -> void:
	_tasks.append(id)
	most = maxi(most, _out.size() + _tasks.size())


## Before WorkerThreadPool.wait_for_task_completion(id).
static func done(id: int) -> void:
	_tasks.erase(id)
