extends Node
## A LOG A FRIEND CAN SEND (owner 2026-12-31: "write a performance and error log file they can send me"). Plain text, in a folder
## of its own that Settings opens: user://log_to_send/SEND_THIS_filly_rancher_log.txt. In it: the machine, the version, the
## settings, how long the frames took in each scene and minigame (middle, 99th of 100, worst), every frame over 100 ms with what
## was loading, every script error, and THE WHOLE TIME BEFORE: whoever starts the game again to look for the log sends a new one
## with nothing in it but that. The five before stay as files of their own (older_<when>.txt), and so do the last five crashes.
## NOTHING IS EVER SENT BY THE GAME, and nothing in it says whose PC it is: no user name, no folder of theirs (clean()).
## Begun by perf_log.gd with the ranch. NEVER an autoload: this loads a hundred scripts, and an autoload's come from the installed
## base, before the updater has mounted the patch (updater.gd).

const Notes := preload("res://systems/frame_notes.gd")
const FOLDER := "user://log_to_send"
const NAME := "SEND_THIS_filly_rancher_log.txt"
const OLDER := "older_"
const CRASH := "_CRASH"
const RUNS := 5
const LONG := 100.0
const EVERY := 15.0
## An error is on the disk at once, but not more often than this: something that fails each frame must not write each frame.
const SOON := 1.0
const ENDED := "ENDED WELL"
## An update is in: the new copy starts and the old one is ended from outside (ui/update_card.gd). It keeps its hands off the file
## for so many seconds, for it is the new one's by then; if it is still there after that, the new copy did not come up.
const HANDOVER := 120.0
const KEEP_FRAMES := 60
const KEEP_ERRORS := 50
## Frame times are kept as how many fell in each step: half a millisecond up to 100, then ten up to 2 s.
const FINE := 200
const STEPS := FINE + 190

## Where it writes: a test names its own.
static var folder := FOLDER

var ranch: Node
var notes: Notes
## where -> {n, ms, worst, steps}
var scenes := {}
var first_long: Array[String] = []
var last_long: Array[String] = []
var long_ones := 0
## error -> [how often, first at]
var errors := {}
var errors_left_out := 0
## The time before, ready to be put under this one.
var before := ""
var _updating := false
var _hands_off := 0.0
var ended_badly := false
var _in := EVERY
var _dirty := false
var _t0 := 0
var _logger: Logger
var _closed := false
var _bare: Array = []


class Ear:
	extends Logger
	var to: Node
	var _busy := false

	## (From any thread.)
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor: bool, type: int, traces: Array[ScriptBacktrace]) -> void:
		if _busy or not is_instance_valid(to):
			return
		_busy = true
		var at := "%s:%d %s" % [file, line, function]
		for t in traces:
			if t != null and t.get_frame_count() > 0:
				at = "%s:%d %s" % [t.get_frame_file(0), t.get_frame_line(0), t.get_frame_function(0)]
				break
		to.call_deferred(&"heard", type, rationale if rationale != "" else code, at)
		_busy = false

	func _log_message(_message: String, _error: bool) -> void:
		pass


## Not for a probe or a test, which have a script of their own for the tree; `--friend-log` has it all the same.
static func wanted(tree: SceneTree) -> bool:
	return tree.get_script() == null or OS.get_cmdline_user_args().has("--friend-log")


## One for as long as the game runs, whatever is loaded meanwhile.
static func begin(ranch_: Node) -> Node:
	var tree := ranch_.get_tree()
	if not wanted(tree):
		return null
	var l := tree.root.get_node_or_null(^"FriendLog")
	if l == null:
		l = _new()
		tree.root.add_child.call_deferred(l)
	l.call(&"follow", ranch_)
	return l


static func _new() -> Node:
	var l: Node = (load("res://systems/friend_log.gd") as GDScript).new()
	l.name = "FriendLog"
	return l


static func path() -> String:
	return folder + "/" + NAME


## (A test puts its own here: nothing opens on the screen.)
static var shell: Callable = OS.shell_open


## The button in Settings, on the title too: with no ranch yet the log begins here, so there is a file in the folder.
static func open_folder() -> bool:
	var root := (Engine.get_main_loop() as SceneTree).root
	var l := root.get_node_or_null(^"FriendLog")
	if l == null:
		root.add_child(_new())
	else:
		l.call(&"write")
	return FileAccess.file_exists(path()) and int(shell.call(ProjectSettings.globalize_path(folder))) == OK


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not wanted(get_tree()) and folder == FOLDER:
		set_process(false)
		_closed = true
		return
	_t0 = Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(folder)
	_read_the_last_one()
	var up := get_tree().root.get_node_or_null(^"Updater")
	if up != null and up.has_signal(&"finished"):
		up.connect(&"finished", on_update)
	_logger = Ear.new()
	_logger.set("to", self)
	OS.add_logger(_logger)
	write()


func follow(ranch_: Node) -> void:
	ranch = ranch_
	if notes != null and notes.frame.is_connected(on_frame):
		notes.frame.disconnect(on_frame)
	notes = Notes.shared(ranch_)
	notes.frame.connect(on_frame)


func _process(delta: float) -> void:
	if _hands_off > 0.0:
		_hands_off -= delta
		# (Still here: the new copy did not come up, and what ends this one now is something else.)
		if _hands_off <= 0.0:
			_updating = false
			write()
	_in -= delta
	if _in <= 0.0 or _dirty and _in < EVERY - SOON:
		write()


func _exit_tree() -> void:
	close()


func close() -> void:
	if _closed:
		return
	if _logger != null:
		OS.remove_logger(_logger)
	write(true)
	_closed = true


## (From here on it ends because it should, whichever way.)
func on_update(ok: bool, _message := "") -> void:
	if ok and not _closed:
		_updating = true
		_hands_off = 0.0
		write()
		_hands_off = HANDOVER


func on_frame(ms: float, what: Dictionary) -> void:
	if notes.away or _closed:
		return
	var s: Dictionary = scenes.get(notes.at, {})
	if s.is_empty():
		s = {"n": 0, "ms": 0.0, "worst": 0.0, "steps": _none()}
		scenes[notes.at] = s
	s.n += 1
	s.ms += ms
	s.worst = maxf(s.worst, ms)
	s.steps[step_of(ms)] += 1
	if ms > LONG:
		_long(ms, what)


static func _none() -> PackedInt32Array:
	var a := PackedInt32Array()
	a.resize(STEPS)
	return a


static func step_of(ms: float) -> int:
	return clampi(int(ms * 2.0) if ms < 100.0 else FINE + int((ms - 100.0) / 10.0), 0, STEPS - 1)


## The time under which `part` of the frames were.
static func below(steps: PackedInt32Array, n: int, part: float) -> float:
	var left := int(n * part)
	for i in steps.size():
		left -= steps[i]
		if left < 0:
			return (i + 0.5) / 2.0 if i < FINE else 105.0 + (i - FINE) * 10.0
	return 0.0


func _long(ms: float, what: Dictionary) -> void:
	long_ones += 1
	var bits: Array[String] = ["%5.0f ms  %s  %s" % [ms, _clock(), notes.at]]
	if notes.since_switch >= 0.0 and notes.since_switch < 15.0:
		bits.append("%.0f s after the light changed" % notes.since_switch)
	if notes.since_casino >= 0.0 and notes.since_casino < 60.0:
		bits.append("%.0f s after the casino" % notes.since_casino)
	for k: Array in [["pipelines", "shaders built"], ["nodes", "new nodes"], ["resources", "new resources"]]:
		if int(what.get(k[0], 0)) > 0:
			bits.append("%d %s" % [what[k[0]], k[1]])
	if String(what.get("did", "")) != "":
		bits.append("loading: " + String(what.did).left(160))
	var new: String = (load("res://systems/watch/rule_frame.gd") as GDScript).call("most", what.get("new", {}))
	if new != "":
		bits.append("came: " + new.left(160))
	var line := ", ".join(bits)
	if first_long.size() < KEEP_FRAMES:
		first_long.append(line)
	else:
		last_long.append(line)
		if last_long.size() > KEEP_FRAMES:
			last_long.pop_front()
	_dirty = true


func heard(type: int, text: String, at: String) -> void:
	if _closed or type == 1:  # (a warning)
		return
	var k := "%s: %s  (%s)" % [["error", "warning", "script error", "shader error"][clampi(type, 0, 3)], text.replace("\n", " ").left(300), at]
	if errors.has(k):
		errors[k][0] += 1
	elif errors.size() < KEEP_ERRORS:
		errors[k] = [1, _clock()]
		_dirty = true
	else:
		errors_left_out += 1


func _clock() -> String:
	var s := (Time.get_ticks_msec() - _t0) / 1000
	return "%d:%02d" % [s / 60, s % 60]


## The time before moves to a file of its own, and is read for this one. If it does not say it ended well, it did not (a crash, or
## it was shut down from outside).
func _read_the_last_one() -> void:
	# (The name it had for a day.)
	if not FileAccess.file_exists(path()) and FileAccess.file_exists(folder + "/filly_rancher_log.txt"):
		DirAccess.rename_absolute(folder + "/filly_rancher_log.txt", path())
	var all := FileAccess.get_file_as_string(path()) if FileAccess.file_exists(path()) else ""
	if all.strip_edges() == "":
		return
	var own := all.get_slice("\nTHE TIME BEFORE,", 0).strip_edges()
	ended_badly = not own.contains("\n" + ENDED)
	if ended_badly:
		var said := _what_the_engine_said()
		if not said.is_empty():
			own += "\n\n" + clean("\n".join(said))
	before = "\nTHE TIME BEFORE, which %s:\n%s\n" % ["ended WITHOUT CLOSING" if ended_badly else "ended well", own.indent("  | ")]
	var when := Time.get_datetime_string_from_unix_time(FileAccess.get_modified_time(path())).replace("T", "_").replace(":", "-")
	var to := folder + "/" + OLDER + when + (CRASH if ended_badly else "") + ".txt"
	var n := 2
	while FileAccess.file_exists(to):
		to = folder + "/%s%s_%d%s.txt" % [OLDER, when, n, CRASH if ended_badly else ""]
		n += 1
	if put(to, own + "\n"):
		DirAccess.remove_absolute(path())
	else:
		DirAccess.rename_absolute(path(), to)
	_prune()


## The last five that ended well, and the last five that did not, however many there have been of the others.
func _prune() -> void:
	for bad: bool in [false, true]:
		var names := Array(DirAccess.get_files_at(folder)).filter(func(n: String) -> bool: return n.begins_with(OLDER) and n.contains(CRASH) == bad)
		names.sort()
		while names.size() > RUNS:
			DirAccess.remove_absolute(folder + "/" + String(names.pop_front()))


## The engine writes its own log, and where a crash was is in the one of the time before.
func _what_the_engine_said() -> Array[String]:
	var out: Array[String] = []
	var names := Array(DirAccess.get_files_at("user://logs")).filter(func(n: String) -> bool: return n.begins_with("godot") and n != "godot.log")
	names.sort()
	if names.is_empty():
		return out
	var lines := FileAccess.get_file_as_string("user://logs/" + String(names[-1])).split("\n")
	for i in lines.size():
		if lines[i].contains("handle_crash") or lines[i].contains("Program crashed"):
			out.append("The engine said:")
			for l in lines.slice(i, i + 40):
				out.append("  " + l.left(200))
			break
	return out


func text(over := false) -> String:
	var o: Array[String] = ["FILLY RANCHER LOG", "Please send this file. It holds how fast the game ran and what went wrong, and nothing about you.", ""]
	o.append("Last written %s, after %s of play." % [Time.get_datetime_string_from_system(false, true), _clock()])
	o.append("The time before: " + ("ENDED WITHOUT CLOSING (a crash, or it was shut down). It is at the bottom." if ended_badly else "ended well." if before != "" else "there was none."))
	o.append_array(["", "THE PC"])
	o.append_array(machine())
	o.append_array(["", "THE SETTINGS"])
	o.append(_settings())
	o.append_array(["", "FRAMES, in ms (60 a second is 16.7; middle, 99 of 100 under, worst)"])
	var names := scenes.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return scenes[a].ms > scenes[b].ms)
	for n: String in names.slice(0, 80):
		var s: Dictionary = scenes[n]
		o.append("  %-38s middle %5.1f  99th %5.1f  worst %6.1f  %5d frames, %.0f s" % [n, below(s.steps, s.n, 0.5), below(s.steps, s.n, 0.99), s.worst, s.n, s.ms / 1000.0])
	o.append_array(["", "FRAMES OVER 100 ms: %d" % long_ones])
	o.append_array(first_long.map(func(l: String) -> String: return "  " + l))
	if long_ones > first_long.size() + last_long.size():
		o.append("  ... %d more" % (long_ones - first_long.size() - last_long.size()))
	o.append_array(last_long.map(func(l: String) -> String: return "  " + l))
	o.append_array(["", "ERRORS: %d" % (errors.size() + errors_left_out)])
	for e: String in errors:
		o.append("  %s  %s%s" % [errors[e][1], e, "  x%d" % errors[e][0] if errors[e][0] > 1 else ""])
	if errors_left_out > 0:
		o.append("  ... %d more" % errors_left_out)
	o.append_array(["", ENDED + " at " + _clock() if over else ENDED + ": an update was put in, and the game starts itself again." if _updating
		else "STILL RUNNING when this was written."])
	return clean("\n".join(o)) + "\n" + before


func machine() -> Array[String]:
	var up: Node = get_tree().root.get_node_or_null(^"Updater") if is_inside_tree() else null
	var version := String(up.get("version")) if up != null and up.get("version") != null else ""
	if version == "":
		version = str(ProjectSettings.get_setting("application/config/version", "?"))
	return ["  version %s, engine %s%s" % [version, Engine.get_version_info().string, ", debug" if OS.is_debug_build() else ""],
		"  %s %s" % [OS.get_distribution_name() if OS.get_name() == "Linux" else OS.get_name(), OS.get_version()],
		"  processor %s, %d threads" % [OS.get_processor_name(), OS.get_processor_count()],
		"  memory %.1f GB, free %.1f GB" % [_gb("physical"), _gb("available")],
		"  graphics %s (%s), driver %s, by %s" % [RenderingServer.get_video_adapter_name(), ["other", "built in", "card", "virtual", "none"][clampi(RenderingServer.get_video_adapter_type(), 0, 4)],
			" ".join(OS.get_video_adapter_driver_info()), RenderingServer.get_current_rendering_driver_name()],
		"  graphics memory used by the game %.0f MB" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
		"  screen %s at %.0f Hz, window %s" % [DisplayServer.screen_get_size(), DisplayServer.screen_get_refresh_rate(), DisplayServer.window_get_size()]]


func _gb(k: String) -> float:
	return maxf(float(OS.get_memory_info().get(k, 0)), 0.0) / 1073741824.0


func _settings() -> String:
	var st: Variant = ranch.get("_settings") if is_instance_valid(ranch) else null
	if not st is Settings:
		st = Settings.new()
		(st as Settings).load_from()
	var s := st as Settings
	return "  graphics %s (%s), %s, vsync %s, frame cap %s, text %d" % [Settings.quality_name(s.quality), "picked by the game" if s.quality_auto else "picked by the player",
		Settings.WINDOW_MODE_NAMES[s.window_mode], "on" if s.vsync else "off", str(s.max_fps) if s.max_fps > 0 else "none", s.text_size]


## No name and no folder of theirs, wherever it came from (an error names files, an engine's crash lines name more).
func clean(t: String) -> String:
	if _bare.is_empty():
		_bare = _whose()
	for p: Array in _bare:
		t = (p[0] as RegEx).sub(t, p[1], true)
	return t


static func _whose() -> Array:
	var out := []
	for d: String in [OS.get_user_data_dir(), OS.get_executable_path().get_base_dir(), OS.get_environment("HOME"), OS.get_environment("USERPROFILE")]:
		if d.length() > 3:
			for form: String in [d, d.replace("\\", "/"), d.replace("/", "\\")]:
				out.append([RegEx.create_from_string("(?i)" + _plain(form)), "<folder>"])
	out.append([RegEx.create_from_string("(?i)([a-z]:)?[\\\\/]+(users|home)[\\\\/]+[^\\\\/\\n\"']+"), "<folder>"])
	for k in ["USER", "USERNAME", "LOGNAME", "COMPUTERNAME", "HOSTNAME"]:
		var who := OS.get_environment(k)
		if who.length() > 2:
			out.append([RegEx.create_from_string("(?i)(?<![a-z0-9_])" + _plain(who) + "(?![a-z0-9_])"), "<name>"])
	return out


static func _plain(t: String) -> String:
	var out := ""
	for c in t:
		out += c if c.is_valid_identifier() or c.is_valid_int() or c.unicode_at(0) > 127 else "\\" + c
	return out


func write(over := false) -> void:
	if _closed or _hands_off > 0.0:
		return
	_in = EVERY
	_dirty = false
	put(path(), text(over))


## A new file beside it, then in its place, and only when all of it is on the disk: a crash in the middle or a full disk leaves
## the last whole one.
static func put(to: String, what: String) -> bool:
	var part := to + ".new"
	var f := FileAccess.open(part, FileAccess.WRITE)
	if f == null:
		return false
	var well := f.store_string(what)
	f.flush()
	well = well and f.get_error() == OK
	f.close()
	if well:
		var back := FileAccess.open(part, FileAccess.READ)
		well = back != null and back.get_length() == what.to_utf8_buffer().size()
	if well and DirAccess.rename_absolute(part, to) == OK:
		return true
	DirAccess.remove_absolute(part)
	return false
