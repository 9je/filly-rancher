class_name ValleyBake
extends RefCounted
## THE VALLEY'S HEAVY SUMS, DONE ONCE (lag 1A, 2026-12-22). Every start read the map's meshes back
## from the graphics card and worked out the same things again: the hills pressed under the ground
## and cut into sectors, the levelled lawn, the props thinned to their budget, where each trunk
## is, what everything is solid as. scenes/test/bake_valley.gd runs a start with `baking` on and
## saves what it made; after that a start asks keep() for each piece and is handed it.
##
## NEVER A STALE ONE. A bake carries the mark of what it was made from: the imported models, the
## height map and the numbers that shaped it (mark()), and in a checkout the text of the very
## functions that made it (code()). Anything else and it is refused, says so, and the start
## does the work itself, as it did before. Bakes stand beside the converted models they come from
## (untracked like them). --no-valley-bake: always do the work.
##
## NO MATERIALS IN IT: the caller puts the live ones on.

const ReaderScript := preload("res://systems/reader.gd")
const DIR := "res://assets/converted/valley_bake/"
const VERSION := 1

static var baking := false
static var off := OS.get_cmdline_user_args().has("--no-valley-bake")
## set name -> {part: {key: value}}, from disk and (when baking) made here.
static var _have := {}
static var _made := {}


## The piece `part`/`key` of `set_name`: the baked one, or `make` run now. null is an answer too.
static func keep(set_name: String, part: String, key: String, make: Callable) -> Variant:
	var shelf: Dictionary = (_have.get(set_name, {}) as Dictionary).get(part, {})
	if shelf.has(key):
		return shelf[key]
	var v: Variant = make.call()
	if baking:
		var parts: Dictionary = _made.get_or_add(set_name, {})
		var made: Dictionary = parts.get_or_add(part, {})
		if made.has(key):
			push_error("ValleyBake: two pieces called %s / %s / %s" % [set_name, part, key])
		made[key] = _bare(v)
	return v


static func path_of(set_name: String) -> String:
	return DIR + set_name + ".res"


## Take `set_name` off the disk if it was made from exactly this. True if it is in hand.
static func open(set_name: String, mark: String, code: String) -> bool:
	_have.erase(set_name)
	var path := path_of(set_name)
	if off or baking or not ResourceLoader.exists(path):
		return false
	var res := grab(path)
	if res == null:
		return false
	if res.get_meta(&"mark", "") != mark or (code != "" and res.get_meta(&"code", "") != code):
		print("VALLEY_BAKE_STALE %s (slower start): run scenes/test/bake_valley.gd" % path)
		return false
	_have[set_name] = res.get_meta(&"parts", {})
	return true


## Done with it: what is in the world is held by the world.
static func close(set_name: String) -> void:
	_have.erase(set_name)


## Save what keep() made. True when it is on the disk. (Not FLAG_COMPRESS: packed, one moved tree changes the whole
## file, and every update carried 47 MB of map for 4 MB of change. 2026-12-26.)
static func save(set_name: String, mark: String, code: String) -> bool:
	if not _made.has(set_name):
		return false
	var res := Resource.new()
	res.set_meta(&"mark", mark)
	res.set_meta(&"code", code)
	res.set_meta(&"parts", _made[set_name])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	return ResourceSaver.save(res, path_of(set_name)) == OK


## `v` without materials (and without touching the live mesh), however deep it sits.
static func _bare(v: Variant) -> Variant:
	if v is ArrayMesh:
		var out := (v as ArrayMesh).duplicate() as ArrayMesh
		for s in out.get_surface_count():
			out.surface_set_material(s, null)
		return out
	if v is Array:
		return (v as Array).map(_bare)
	if v is Dictionary:
		var d := {}
		for k: Variant in v:
			d[k] = _bare(v[k])
		return d
	return v


# --- what it was made from ----------------------------------------------------------------

## One short text for `files` and `numbers`, the same on every machine that has the same ones.
static func mark(files: Array[String], numbers: Array) -> String:
	var parts: Array[String] = [str(VERSION), var_to_str(numbers).md5_text()]
	for f in files:
		parts.append(_file_mark(f))
	return ",".join(parts)


## Length and eight samples of the file the engine really loads (a model's imported scene).
static func _file_mark(path: String) -> String:
	var real := path
	if FileAccess.file_exists(path + ".import"):
		var cfg := ConfigFile.new()
		if cfg.load(path + ".import") == OK:
			real = str(cfg.get_value("remap", "path", path))
	var f := FileAccess.open(real, FileAccess.READ)
	if f == null:
		return "missing"
	var n := f.get_length()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	for k in 8:
		f.seek(n * k / 8)
		ctx.update(f.get_buffer(mini(32768, n - n * k / 8)))
	return "%d:%s" % [n, ctx.finish().hex_encode().left(12)]


## The text of `names` (functions) in `script`; "" in an exported game, which has no source.
static func code(sources: Dictionary) -> String:
	var all := ""
	for script: String in sources:
		if not FileAccess.file_exists(script):
			return ""
		var text := "\n" + FileAccess.get_file_as_string(script)
		for fn: String in sources[script]:
			var at := maxi(text.find("\nfunc %s(" % fn), text.find("\nstatic func %s(" % fn))
			if at < 0:
				push_error("ValleyBake: no function %s in %s" % [fn, script])
				continue
			var end := text.length()
			for stop: String in ["\nfunc ", "\nstatic ", "\nconst ", "\nvar ", "\n##", "\n@"]:
				var e := text.find(stop, at + 6)
				if e >= 0:
					end = mini(end, e)
			all += text.substr(at, end - at).strip_edges()
	return all.md5_text()


# --- read ahead ---------------------------------------------------------------------------

## THE BIG FILES ARE READ ON WORKER THREADS while the title is up or the ranch's scripts compile,
## not in the middle of building. Only models, meshes and pictures, never a scene with scripts
## (ui/staged_loader.gd: those hung a worker for good, one start in six), and the boot never
## stands waiting on a worker: waiting() is polled a frame at a time, and after STUCK_MS the
## file is read here instead, past the cache.
const STUCK_MS := 15000
const BIG_FILES: Array[String] = ["res://assets/converted/rnl/props_lib.glb",
	"res://assets/converted/rnl/backdrop.glb", "res://assets/converted/rnl/ground.glb",
	"res://assets/converted/ponies/pokeypierce.glb",  # the body a new pony starts on
	"res://assets/models/valley_rim.glb", "res://assets/models/prism_works.glb",
	DIR + "rnl.res", DIR + "rim.res"]
## The one the player herself is built from.
const BODY: Array[String] = ["res://assets/converted/ponies/pokeypierce.glb"]
static var _asked := {}
static var _held := {}


static func fetch_ahead(paths: Array[String]) -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().has("--no-read-ahead"):
		return
	for p in paths:
		if _asked.has(p) or _held.has(p) or not ResourceLoader.exists(p):
			continue
		if ReaderScript.ask(p) == OK:
			_asked[p] = Time.get_ticks_msec()


## Is any of `these` (everything, when empty) still being read? (Call once a frame; it also takes in what has arrived.)
static func waiting(these: Array[String] = []) -> bool:
	for p: String in _asked.keys():
		var st := ReaderScript.status(p)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			# (In line is not stuck.)
			if ReaderScript.in_line(p):
				_asked[p] = Time.get_ticks_msec()
			if Time.get_ticks_msec() - int(_asked[p]) < STUCK_MS:
				continue
			push_warning("ValleyBake: %s is stuck on its worker; reading it here" % p)
			_held[p] = ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
		elif st == ResourceLoader.THREAD_LOAD_LOADED:
			_held[p] = ReaderScript.take(p)
		_asked.erase(p)
	if these.is_empty():
		return not _asked.is_empty()
	return these.any(func(p: String) -> bool: return _asked.has(p))


## Done with these: whoever uses them holds them now.
static func let_go(paths: Array[String]) -> void:
	for p in paths:
		_held.erase(p)


## `path`, from what was read ahead if it was. It is not held here any longer after this.
static func grab(path: String) -> Resource:
	if _asked.has(path):
		waiting()
	if _asked.has(path):
		_asked.erase(path)
		return ReaderScript.take(path)
	var out: Resource = _held.get(path)
	_held.erase(path)
	return out if out != null else load(path)
