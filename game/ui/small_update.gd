extends Node
## THE SMALL WAY TO A NEW VERSION (owner, 2026-12-26: "300 mb update is this as efficient as it can be?").
## The updater (systems/updater.gd) takes a whole patch: everything since the base install. When the server also has
## the difference from the very patch this copy runs on ("small_<os>": {"<version>": {url, size, sha256, of}} in
## latest.json, made by tools/small_update.py), only that is fetched, and the whole patch is put together here from it
## and the one on disk. The updater's own last step then checks and keeps it as if it had been downloaded: the same
## SHA-256, so what runs is the same to the byte. Whatever goes wrong on the way, the whole patch is fetched as ever.
## (The updater itself is the base's and cannot be changed by a patch. This can.)

signal gave_up
signal progress(fraction: float)

const UpdaterScript := preload("res://systems/updater.gd")
const FILE := UpdaterScript.DIR + "small.part"
const NEW := 0x7FFFFFFFFFFFFFFF
const PIECE := 4 << 20
## A piece of the file on the wire never says it is bigger than this (a damaged one could ask for all the memory).
const MOST := 64 << 20

var updater: Node = null
var _way: Dictionary = {}
var _from := ""
var _http: HTTPRequest = null
var _thread: Thread = null
var _want_size := 0


## What the server offers for the version this copy runs, or {}.
static func offer(info: Dictionary, running: String) -> Dictionary:
	var all: Variant = info.get("small_" + OS.get_name().to_lower(), {})
	if not all is Dictionary:
		return {}
	var one: Variant = (all as Dictionary).get(running, {})
	if not one is Dictionary or String((one as Dictionary).get("url", "")).is_empty() or String((one as Dictionary).get("sha256", "")).is_empty():
		return {}
	return one


func _exit_tree() -> void:
	if _thread != null:
		_thread.wait_to_finish()


func start(info: Dictionary, running: String) -> void:
	_way = offer(info, running)
	_from = String(UpdaterScript._read_json(UpdaterScript.STATE).get("file", ""))
	if _way.is_empty() or _from.is_empty() or not FileAccess.file_exists(_from):
		_give_up("nothing to build on")
		return
	_want_size = int(_way.get("size", 0))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(UpdaterScript.DIR))
	_drop(FILE)
	_http = HTTPRequest.new()
	_http.download_file = FILE
	_http.download_chunk_size = 1 << 20
	_http.use_threads = true
	add_child(_http)
	_http.request_completed.connect(_on_fetched)
	if _http.request(String(_way.url)) != OK:
		_give_up("no request")


func _process(_delta: float) -> void:
	if _http != null and _want_size > 0:
		progress.emit(clampf(float(_http.get_downloaded_bytes()) / _want_size, 0.0, 1.0) * 0.9)


func _on_fetched(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_http.queue_free()
	_http = null
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_give_up("result %d, http %d" % [result, code])
		return
	_thread = Thread.new()
	_thread.start(_work)


func _work() -> void:
	var why := ""
	if FileAccess.get_sha256(FILE) != String(_way.sha256).to_lower():
		why = "came through damaged"
	elif FileAccess.get_sha256(_from) != String(_way.get("of", "")).to_lower():
		why = "the patch here is another one"
	else:
		why = build(_from, FILE, UpdaterScript.PART)
	_over.call_deferred(why)


func _over(why: String) -> void:
	_thread.wait_to_finish()
	_thread = null
	if why != "":
		_give_up(why)
		return
	_drop(FILE)
	progress.emit(1.0)
	print("SMALL_UPDATE put together")
	# From here on it is a finished download like any other: checked against the whole patch's sum, kept, told.
	updater.call(&"_on_patch", HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), PackedByteArray())


func _give_up(why: String) -> void:
	print("SMALL_UPDATE no: %s" % why)
	_drop(FILE)
	_drop(UpdaterScript.PART)
	gave_up.emit()


static func _drop(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## The new patch from the old one and the difference (the format is in tools/small_update.py). "" or what went wrong.
static func build(old_path: String, diff_path: String, out_path: String) -> String:
	var old := FileAccess.open(old_path, FileAccess.READ)
	var d := FileAccess.open(diff_path, FileAccess.READ)
	if old == null or d == null:
		return "cannot read"
	if d.get_buffer(4).get_string_from_ascii() != "FRD1":
		return "not a difference"
	var total := d.get_64()
	var count := d.get_32()
	var packed := d.get_32()
	if count * 16 > MOST or packed > MOST:
		return "damaged"
	var ops := d.get_buffer(packed).decompress(count * 16, FileAccess.COMPRESSION_ZSTD)
	if ops.size() != count * 16:
		return "damaged"
	var out := FileAccess.open(out_path, FileAccess.WRITE)
	if out == null:
		return "cannot write"
	var data := PackedByteArray()
	var at := 0
	for i in count:
		var from := ops.decode_s64(i * 16)
		var left := ops.decode_s64(i * 16 + 8)
		if left < 0 or out.get_position() + left > total:
			return "damaged"
		if from != NEW:
			if from < 0 or from + left > old.get_length():
				return "damaged"
			old.seek(from)
		while left > 0:
			var piece: PackedByteArray
			if from != NEW:
				piece = old.get_buffer(mini(left, PIECE))
			else:
				if at >= data.size():
					if d.get_position() + 8 > d.get_length():
						return "damaged"
					var size := d.get_32()
					var small := d.get_32()
					if size > MOST or small > MOST:
						return "damaged"
					data = d.get_buffer(small).decompress(size, FileAccess.COMPRESSION_ZSTD)
					at = 0
				piece = data.slice(at, at + mini(left, data.size() - at))
				at += piece.size()
			if piece.is_empty():
				return "damaged"
			if not out.store_buffer(piece):
				return "the disk is full"
			left -= piece.size()
	out.flush()
	if out.get_error() != OK:
		return "the disk is full"
	return "" if out.get_position() == total else "damaged"
