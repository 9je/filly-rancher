extends Node
## THE SESSION LOG (OVERHAUL.md 4f). Opt-in: the "Session log" setting, or `--session-log=<abs
## path>` on the command line (the bots). When on, it writes one JSON object per line:
##
##   {"t":..,"ev":"sample", day, phase, area, pos, bits, debt, penned, objective, fps}   every 5 s
##   {"ev":"area", from, to}                 the player moved to another area
##   {"ev":"line", who, words, read_s, skipped}   one dialogue box, and whether it was read
##   {"ev":"caught" | "delivered" | "bloomed" | "day" | "cutscene" | "ending" | "stuck" | "error"}
##   {"ev":"summary", ...}                   totals, written at exit
##
## It only READS the game (duck-typed, every read guarded) and never changes it. The files go to
## user://session_logs/ (the player's own computer; nothing is sent anywhere).

const SAMPLE_SECONDS := 5.0
## A stretch without progress longer than this is logged as "stuck" (OVERHAUL 4b: 60 s).
const STUCK_SECONDS := 60.0
## Reading speed for "was that line read": a box that went by faster than this was skipped.
const READ_WPS := 4.0
const READ_GRACE := 0.6

var enabled := false
var path := ""
var _file: FileAccess
var _t := 0.0
var _sample_t := 0.0
var _area := ""
var _area_since := 0.0
var _area_time := {}
var _line_text := ""
var _line_who := ""
var _line_at := 0.0
var _progress_key := ""
var _progress_at := 0.0
var _stuck_logged := false
var _last_cycle := -1
var _cine_on := false
var _hooked_ranch: Node = null
var _totals := {"lines": 0, "lines_skipped": 0, "words": 0, "words_skipped": 0, "caught": 0,
	"delivered": 0, "delivered_named": 0, "delivered_blank": 0, "bloomed": 0, "errors": 0,
	"warnings": 0, "stuck": 0, "stuck_seconds": 0.0, "cutscenes": 0, "cutscenes_skipped": 0,
	"ending": ""}
var _logger: Logger


class _ErrorLogger extends Logger:
	var owner_log: Node
	var _busy := false

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			editor_notify: bool, error_type: int, script_backtrace: Array[ScriptBacktrace]) -> void:
		if _busy or owner_log == null:
			return
		_busy = true
		owner_log.call_deferred(&"_on_engine_error", error_type, "%s %s" % [code, rationale],
			"%s:%d" % [file, line])
		_busy = false

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var want := ""
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a.begins_with("--session-log="):
			want = a.trim_prefix("--session-log=")
	if want == "" and _setting_on():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://session_logs"))
		want = "user://session_logs/session_%s.jsonl" % Time.get_datetime_string_from_system().replace(":", "-")
	if want == "":
		set_process(false)
		return
	start(want)


func _setting_on() -> bool:
	var st: Object = (load("res://systems/settings.gd") as GDScript).new()
	st.call(&"load_from")
	return bool(st.get(&"session_log"))


func start(to_path: String) -> void:
	path = to_path
	DirAccess.make_dir_recursive_absolute(to_path.get_base_dir() if not to_path.begins_with("user://")
		else ProjectSettings.globalize_path(to_path.get_base_dir()))
	_file = FileAccess.open(to_path, FileAccess.WRITE)
	if _file == null:
		push_warning("SessionLog: cannot open %s" % to_path)
		set_process(false)
		return
	enabled = true
	_logger = _ErrorLogger.new()
	_logger.owner_log = self
	OS.add_logger(_logger)
	_write({"ev": "start", "version": str(ProjectSettings.get_setting("application/config/version", "")),
		"os": OS.get_name(), "date": Time.get_datetime_string_from_system()})
	set_process(true)


func _exit_tree() -> void:
	finish()


func finish() -> void:
	if not enabled or _file == null:
		return
	_close_area()
	var s := _totals.duplicate()
	s["ev"] = "summary"
	s["play_seconds"] = snappedf(_t, 0.1)
	s["area_seconds"] = _area_time.duplicate()
	_write(s)
	_file.close()
	_file = null
	enabled = false
	if _logger != null:
		OS.remove_logger(_logger)


func event(ev: String, data: Dictionary = {}) -> void:
	if not enabled:
		return
	var d := data.duplicate()
	d["ev"] = ev
	_write(d)


func _write(d: Dictionary) -> void:
	if _file == null:
		return
	d["t"] = snappedf(_t, 0.01)
	_file.store_line(JSON.stringify(d))
	_file.flush()


func _on_engine_error(error_type: int, text: String, where: String) -> void:
	var warn := error_type == Logger.ERROR_TYPE_WARNING
	_totals["warnings" if warn else "errors"] += 1
	_write({"ev": "warning" if warn else "error", "text": text.strip_edges().left(300), "at": where})


# --- the poll ---------------------------------------------------------------------------

func _ranch() -> Node:
	var cur := get_tree().current_scene
	if cur != null and cur.has_method(&"current_objective"):
		return cur
	return null


func _process(delta: float) -> void:
	if not enabled:
		return
	if get_tree().paused:
		# Paused time is not play time; dialogue boxes can still be read under a pause.
		_poll_line()
		return
	_t += delta
	var ranch := _ranch()
	if ranch != null and ranch != _hooked_ranch:
		_hook(ranch)
	_poll_area(ranch)
	_poll_line()
	_poll_cutscene()
	_poll_day()
	_poll_progress(ranch)
	_sample_t += delta
	if _sample_t >= SAMPLE_SECONDS:
		_sample_t = 0.0
		_sample(ranch)


func _hook(ranch: Node) -> void:
	_hooked_ranch = ranch
	if ranch.has_signal(&"pony_bloomed"):
		ranch.connect(&"pony_bloomed", func(_i: Variant) -> void:
			_totals["bloomed"] += 1
			event("bloomed"))
	if ranch.has_signal(&"ending_played"):
		ranch.connect(&"ending_played", func(e: StringName) -> void:
			_totals["ending"] = String(e)
			event("ending", {"ending": String(e)}))
	var player: Node = ranch.get(&"player")
	if player != null and player.has_method(&"get_magic_beam"):
		var beam: Node = player.call(&"get_magic_beam")
		if beam != null and beam.has_signal(&"captured"):
			beam.connect(&"captured", func(inst: Variant) -> void:
				_totals["caught"] += 1
				var named := false
				if inst != null and (inst as Object).has_method(&"is_stock"):
					named = not bool((inst as Object).call(&"is_stock"))
				event("caught", {"named": named}))
	var bus := get_node_or_null(^"/root/Events")
	if bus != null and not bus.is_connected(&"delivered", _on_delivered):
		bus.connect(&"delivered", _on_delivered)


func _on_delivered(_uid: String, look: Dictionary) -> void:
	_totals["delivered"] += 1
	var named := bool(look.get("named", false))
	var blank := bool(look.get("blank", false))
	if named:
		_totals["delivered_named"] += 1
	if blank:
		_totals["delivered_blank"] += 1
	event("delivered", {"named": named, "blank": blank, "credit": int(look.get("credit", 0))})


func _poll_area(ranch: Node) -> void:
	var a := area_of(ranch)
	if a == _area:
		return
	_close_area()
	if _area != "":
		_write({"ev": "area", "from": _area, "to": a})
	_area = a
	_area_since = _t


func _close_area() -> void:
	if _area != "":
		_area_time[_area] = snappedf(float(_area_time.get(_area, 0.0)) + _t - _area_since, 0.1)
		_area_since = _t


## Where the player is, in words: the scene if it is not the ranch, an interior, the nearest
## pony region within 45 m, the nearest building within 22 m, else "outdoors".
func area_of(ranch: Node) -> String:
	var cur := get_tree().current_scene
	if cur == null:
		return "none"
	if ranch == null:
		return String(cur.name).to_snake_case()
	if bool(ranch.get(&"_in_palace")):
		return "palace"
	var player := ranch.get(&"player") as Node3D
	if player == null:
		return "title"
	var at := player.global_position
	var best := ""
	var best_d := 45.0
	var spawner: Node = ranch.get(&"spawner")
	var markers: Array = spawner.call(&"get_markers") if spawner != null and spawner.has_method(&"get_markers") else []
	for m in markers:
		var n := m as Node3D
		if n == null:
			continue
		var d := n.global_position.distance_to(at)
		if d < best_d:
			best_d = d
			best = String(n.get(&"zone_id"))
	if best != "":
		return best
	var buildings := ranch.get_node_or_null(^"Buildings")
	best_d = 22.0
	if buildings != null:
		for b in buildings.get_children():
			var n := b as Node3D
			if n == null:
				continue
			var d := n.global_position.distance_to(at)
			if d < best_d:
				best_d = d
				best = String(n.name).to_snake_case()
	return best if best != "" else "outdoors"


func _talk_box() -> CanvasLayer:
	var ranch := _ranch()
	if ranch == null:
		return null
	var people: Node = ranch.get(&"people")
	return people.get(&"talk_box") as CanvasLayer if people != null else null


func _poll_line() -> void:
	var tb := _talk_box()
	var text := ""
	var who := ""
	if tb != null and tb.visible:
		var label: Node = tb.get(&"_text")
		var name_label: Node = tb.get(&"_name_label")
		text = str(label.get(&"text")) if label != null else ""
		who = str(name_label.get(&"text")) if name_label != null else ""
	if text == _line_text:
		return
	_end_line()
	_line_text = text
	_line_who = who
	_line_at = Time.get_ticks_msec() / 1000.0


func _end_line() -> void:
	if _line_text == "":
		return
	var words := _line_text.split(" ", false).size()
	var shown := Time.get_ticks_msec() / 1000.0 - _line_at
	var skipped := shown < float(words) / READ_WPS + READ_GRACE
	_totals["lines"] += 1
	_totals["words"] += words
	if skipped:
		_totals["lines_skipped"] += 1
		_totals["words_skipped"] += words
	_write({"ev": "line", "who": _line_who, "words": words, "read_s": snappedf(shown, 0.01),
		"skipped": skipped, "text": _line_text.left(120)})
	_line_text = ""


func _poll_cutscene() -> void:
	var on := false
	var cine: Variant = load("res://systems/cinematic.gd")
	if cine != null:
		on = bool((cine as GDScript).call(&"is_playing"))
	if on == _cine_on:
		return
	_cine_on = on
	if on:
		_totals["cutscenes"] += 1
	event("cutscene", {"on": on})


func _poll_day() -> void:
	var ranch := _ranch()
	if ranch == null:
		return
	var w: Variant = ranch.get(&"_world")
	if w == null:
		return
	var c: int = int((w as Object).call(&"cycle_index"))
	if c != _last_cycle:
		if _last_cycle >= 0:
			event("day", {"day": c + 1})
		_last_cycle = c


func _poll_progress(ranch: Node) -> void:
	if ranch == null:
		return
	var obj: Dictionary = ranch.call(&"current_objective")
	var gs: Node = get_node_or_null(^"/root/GameState")
	var flags := 0
	if gs != null:
		var story: Object = gs.get(&"story")
		if story != null:
			var f: Variant = story.get(&"flags")
			flags = (f as Dictionary).size() if f is Dictionary else 0
	var key := "%s|%d|%d|%d" % [obj.get("id", ""), flags, _totals["caught"], _totals["delivered"]]
	if key != _progress_key:
		if _stuck_logged:
			var lasted := _t - _progress_at
			_totals["stuck_seconds"] += lasted
			_write({"ev": "unstuck", "after_s": snappedf(lasted, 0.1), "area": _area})
		_progress_key = key
		_progress_at = _t
		_stuck_logged = false
		return
	if not _stuck_logged and _t - _progress_at > STUCK_SECONDS and not get_tree().paused:
		_stuck_logged = true
		_totals["stuck"] += 1
		_write({"ev": "stuck", "area": _area, "objective": str(obj.get("words", obj.get("id", "")))})


func _sample(ranch: Node) -> void:
	var d := {"area": _area, "fps": Engine.get_frames_per_second()}
	if ranch != null:
		var w: Variant = ranch.get(&"_world")
		if w != null:
			d["day"] = int((w as Object).call(&"cycle_index")) + 1
			d["phase"] = int((w as Object).call(&"phase"))
		var gs: Node = get_node_or_null(^"/root/GameState")
		if gs != null:
			var econ: Object = ranch.get(&"_economy")
			if econ != null:
				d["bits"] = int(econ.get(&"bits"))
			var ledger: Object = gs.get(&"ledger")
			if ledger != null:
				d["debt"] = int(ledger.get(&"balance"))
		var player := ranch.get(&"player") as Node3D
		if player != null:
			var p := player.global_position
			d["pos"] = [snappedf(p.x, 0.1), snappedf(p.y, 0.1), snappedf(p.z, 0.1)]
		var obj: Dictionary = ranch.call(&"current_objective")
		d["objective"] = str(obj.get("id", ""))
		var penned := 0
		if ranch.has_method(&"_plot_slots"):
			for slot in ranch.call(&"_plot_slots"):
				var pen: Object = (slot as Object).call(&"get_built") if (slot as Object).has_method(&"get_built") else null
				if pen != null and pen.has_method(&"ponies"):
					penned += (pen.call(&"ponies") as Array).size()
		d["penned"] = penned
	_write(d.merged({"ev": "sample"}))
