extends RefCounted
## THE PICTURES THE GAME DRAWS ITSELF, A POINT AT A TIME (ground cues, cones of light, a spill of color, a spinning
## reel), drawn while it loads, by a worker (lag 1A, 2026-12-25). Each was drawn when it was first wanted, in that frame:
## the cone of the late cart's lantern 120 to 200 ms, the paint before Trixie's cabinet 200, the reels 170, a puff of
## dust 12.
##
##   ahead({key: draw, ..})   early, once for each key. `draw` returns an Array of Images, and touches nothing but
##                            them: it runs on a worker.
##   take(key, draw)          the images, once. Not ready (or never asked for): drawn on the spot, as ever; nobody waits.

static var _asked := {}
## [task, what it has drawn]
static var _tasks: Array = []
static var _done := {}


static func ahead(jobs: Dictionary) -> void:
	# (With one worker, or two, they have files to read.)
	if OS.get_processor_count() < 4 or preload("res://systems/reader.gd").no_picture:
		return
	var new := {}
	for key: Variant in jobs:
		if not _asked.has(key):
			_asked[key] = true
			new[key] = jobs[key]
	if new.is_empty():
		return
	var out := {}
	_tasks.append([WorkerThreadPool.add_task(_draw.bind(new, out), false, "Pictures"), out])


## WORKER THREAD.
static func _draw(jobs: Dictionary, out: Dictionary) -> void:
	for key: Variant in jobs:
		out[key] = (jobs[key] as Callable).call()


static func take(key: Variant, draw: Callable) -> Array:
	for i in range(_tasks.size() - 1, -1, -1):
		# (Only looked at when it is over.)
		if WorkerThreadPool.is_task_completed(_tasks[i][0]):
			WorkerThreadPool.wait_for_task_completion(_tasks[i][0])
			_done.merge(_tasks[i][1])
			_tasks.remove_at(i)
	if _done.has(key):
		var made: Array = _done[key]
		_done.erase(key)
		return made
	return draw.call()
