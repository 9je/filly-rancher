extends Node
## UPDATES WITHOUT A REINSTALL (owner 2026-12-21: "have the game prompt for updates if it sees
## one and it will update and restart itself so we dont gotta reinstall the whole thing").
##
## A full install is a BASE (res://build_info.json: {"version", "base"}, the two equal). Every
## later release of the same base ships one PATCH pack (godot --export-patch against that base's
## .pck: only the files that changed), cumulative, so a player only ever needs the newest.
## tf2sex.com/fillyrancher/latest.json says what is newest:
##   {"version": "0.1.4", "base": "0.1.3", "patch_url": "...", "patch_sha256": "...",
##    "patch_size": 41234567, "installer_url": "...", "notes": "..."}
## Any patch_* key may carry a platform suffix (patch_url_windows, patch_sha256_linux, ...).
##
## THE PATCH LOADS BEFORE ANYTHING ELSE. This is the first autoload, and _init() mounts the saved
## patch (user://updates/) over the base before the next autoload's script is even read, so the
## patched game is the one that runs. Its own code always comes from the base: a change here needs
## a new full install, which is why this file is kept small.
##
## A patch made for another base (the player ran a newer full installer since) is thrown away.
## A download is checked against the manifest's SHA-256 before it replaces anything; a failed or
## cut download leaves the game as it was.

signal update_found(info: Dictionary)
signal progress(fraction: float)
signal finished(ok: bool, message: String)

const MANIFEST_URL := "https://tf2sex.com/fillyrancher/latest.json"
const DIR := "user://updates/"
const STATE := DIR + "state.json"
const PART := DIR + "download.part"
const BUILD_INFO := "res://build_info.json"

## The base this install was built as, and the version running now (base, or the patch's).
var base_version := ""
var version := ""
var patched := false
var _http: HTTPRequest = null
var _info: Dictionary = {}


func _init() -> void:
	base_version = String(_read_build_info().get("base", ""))
	version = base_version
	_mount_patch()
	version = String(_read_build_info().get("version", base_version))
	print("UPDATER running %s (base %s%s)" % [version, base_version, ", patched" if patched else ""])


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--update-auto"):
		check()


## The saved patch, if it was made for this base and is intact.
func _mount_patch() -> void:
	if base_version.is_empty() or OS.get_cmdline_user_args().has("--no-patch"):
		return
	var state := _read_json(STATE)
	var file := String(state.get("file", ""))
	if file.is_empty():
		return
	if String(state.get("base", "")) != base_version or not FileAccess.file_exists(file):
		print("UPDATER patch for base %s dropped (this is base %s)" % [state.get("base", "?"), base_version])
		_clear()
		return
	if ProjectSettings.load_resource_pack(file, true):
		patched = true
		print("UPDATER mounted %s" % file.get_file())
	else:
		push_warning("Updater: could not mount %s; running the base" % file)


## Ask the server whether there is something newer. Quiet on any failure (offline is normal).
func check() -> void:
	var test_url := _manifest_url() != MANIFEST_URL
	if base_version.is_empty() or _http != null or (OS.has_feature("editor") and not test_url) \
			or OS.get_cmdline_user_args().has("--no-update-check"):
		return
	_http = HTTPRequest.new()
	_http.timeout = 20.0
	_http.use_threads = true  # a loading main thread must not starve it
	add_child(_http)
	_http.request_completed.connect(_on_manifest)
	if _http.request(_manifest_url()) != OK:
		_drop_http()


func _manifest_url() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--update-url="):
			return a.substr(13)
	return MANIFEST_URL


func _on_manifest(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_drop_http()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		print("UPDATER check: no answer (result %d, http %d)" % [result, code])
		return
	var info: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not info is Dictionary:
		return
	var latest := String((info as Dictionary).get("version", ""))
	if latest.is_empty() or newer(latest, version) <= 0:
		return
	_info = info
	# Per platform when the packs differ: patch_url_windows / patch_sha256_linux / ...
	var os_key := OS.get_name().to_lower()
	for k in ["patch_url", "patch_sha256", "patch_size"]:
		if _info.has(k + "_" + os_key):
			_info[k] = _info[k + "_" + os_key]
	# The same base: a patch. Another base: only the full installer can bring it.
	_info["kind"] = "patch" if String(_info.get("base", "")) == base_version \
		and not String(_info.get("patch_url", "")).is_empty() else "installer"
	print("UPDATER found %s (%s) running %s" % [latest, _info.kind, version])
	if OS.get_cmdline_user_args().has("--update-auto") and _info.kind == "patch":
		# Unattended (the update test): take it and restart, no card.
		finished.connect(func(ok: bool, msg: String) -> void:
			print("UPDATER download ok=%s %s" % [ok, msg])
			if ok:
				restart(), CONNECT_ONE_SHOT)
		download()
		return
	update_found.emit(_info)


## Download the patch, check it, keep it, restart into it.
func download() -> void:
	if _info.is_empty() or _info.kind != "patch" or _http != null:
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	if FileAccess.file_exists(PART):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PART))
	_http = HTTPRequest.new()
	_http.download_file = PART
	_http.download_chunk_size = 1 << 20
	_http.use_threads = true
	add_child(_http)
	_http.request_completed.connect(_on_patch)
	if _http.request(String(_info.patch_url)) != OK:
		_drop_http()
		finished.emit(false, "Couldn't start the download.")


func _process(_delta: float) -> void:
	if _http == null or _http.download_file.is_empty():
		return
	var total := float(_info.get("patch_size", _http.get_body_size()))
	if total > 0.0:
		progress.emit(clampf(float(_http.get_downloaded_bytes()) / total, 0.0, 1.0))


func _on_patch(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_drop_http()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		finished.emit(false, "The download didn't finish. Try again later.")
		return
	var want := String(_info.get("patch_sha256", "")).to_lower()
	if want.is_empty() or FileAccess.get_sha256(PART) != want:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PART))
		finished.emit(false, "The download came through damaged. Try again later.")
		return
	var file := DIR + "patch_%s.pck" % String(_info.version)
	var old := String(_read_json(STATE).get("file", ""))
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(PART),
			ProjectSettings.globalize_path(file)) != OK:
		finished.emit(false, "Couldn't save the update.")
		return
	var f := FileAccess.open(STATE, FileAccess.WRITE)
	f.store_string(JSON.stringify({"base": base_version, "version": String(_info.version),
		"file": file, "sha256": want}))
	f.close()
	if not old.is_empty() and old != file and FileAccess.file_exists(old):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(old))
	finished.emit(true, "")


## Start the game again (the new patch mounts on the way up).
func restart() -> void:
	var args := OS.get_cmdline_args()
	var user := OS.get_cmdline_user_args()
	if not user.is_empty():
		args.append("--")
		args.append_array(user)
	OS.set_restart_on_exit(true, args)
	get_tree().quit()


func open_installer() -> void:
	var url := String(_info.get("installer_url", ""))
	if not url.is_empty():
		OS.shell_open(url)


func _drop_http() -> void:
	if _http != null:
		_http.queue_free()
		_http = null


func _clear() -> void:
	var state := _read_json(STATE)
	var file := String(state.get("file", ""))
	if not file.is_empty() and FileAccess.file_exists(file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	if FileAccess.file_exists(STATE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STATE))


## >0 when version a is newer than b ("0.1.10" > "0.1.9").
static func newer(a: String, b: String) -> int:
	var pa := a.split(".")
	var pb := b.split(".")
	for i in maxi(pa.size(), pb.size()):
		var x := int(pa[i]) if i < pa.size() else 0
		var y := int(pb[i]) if i < pb.size() else 0
		if x != y:
			return 1 if x > y else -1
	return 0


static func _read_build_info() -> Dictionary:
	return _read_json(BUILD_INFO)


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}
