extends "res://systems/watch/rule.gd"
## NO FRAME OVER 33 MS (owner 2026-12-31: "Frame time over 33 ms logged with what was loading; watch day/night switch, casino exit,
## first 5 minutes"; docs/REPEATS.md 4). Every one of them is a line of its own; the watch's own count goes by WHEN it was:
##   WATCH_FRAME {json}   ms, when, at (what was going on), pipelines built, new nodes and files and what they were, the clock's
##                        phase and seconds since it changed, seconds since the casino, minutes since the ranch stood
## AND THE PICTURE COMES BACK after the casino (owner: about 10 fps worse for good): the middle frame of the minute after
## leaving the tables against that of the minute before.
## Without a screen, or while a probe saves pictures, a slow frame says nothing about drawing: those lines are marked `quiet`,
## go to the file only, and count in `quiet` instead.

const Notes := preload("res://systems/frame_notes.gd")
const OVER := 1000.0 / 30.0
const SWITCH := 10.0
const CASINO := 30.0
const FIRST := 300.0
## (The end of the start is not play yet: the last of it is still being put up behind the loading picture.)
const SETTLE := 2.0
const PHASES: Array[String] = ["dawn", "day", "dusk", "night"]
## So much of play is held against so much of play, in seconds, and so much slower is worse: not noise.
const SPAN := 60.0
const WORSE := 1.25
const WORSE_MS := 2.0

var notes: Notes
## How many, by when; and those of runs that draw nothing.
var slow := {}
var quiet := 0
var is_quiet := no_picture()
var _before := PackedFloat32Array()
var _after := PackedFloat32Array()
var _spent := 0.0
var _was_in := false
var _judging := false


static func no_picture() -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames=") or a.begins_with("--shots="):
			return true
	return DisplayServer.get_name() == "headless"


func called() -> String:
	return "frame"


func look(_dt: float) -> void:
	if notes == null and ranch != null:
		notes = Notes.shared(ranch)
		notes.frame.connect(on_frame)


func on_frame(ms: float, what: Dictionary) -> void:
	if notes.t < SETTLE or notes.away:
		return
	_casino(ms)
	if ms <= OVER:
		return
	var when := said_when()
	slow[when] = int(slow.get(when, 0)) + 1
	var line := {"ms": snappedf(ms, 0.1), "when": when, "at": notes.at, "why": why(what), "pipelines": what.get("pipelines", 0), "nodes": what.get("nodes", 0),
		"resources": what.get("resources", 0), "new": most(what.get("new", {})), "did": what.get("did", ""),
		"phase": PHASES[notes.phase] if notes.phase >= 0 and notes.phase < 4 else "?", "since_switch": snappedf(notes.since_switch, 0.1),
		"since_casino": snappedf(notes.since_casino, 0.1), "minutes": snappedf(notes.t / 60.0, 0.1)}
	if is_quiet:
		quiet += 1
		line["quiet"] = true
		_file_only(line)
		return
	watch.call("_say", "WATCH_FRAME", line)
	watch.call("bad", self, "a frame over 33 ms, " + when, Vector3.INF, line)


## The owner's own list first, the rest is "later".
func said_when() -> String:
	if notes.since_switch >= 0.0 and notes.since_switch < SWITCH:
		return "at the day and night switch"
	if notes.since_casino >= 0.0 and notes.since_casino < CASINO:
		return "after the casino"
	return "in the first 5 minutes" if notes.t < FIRST else "later"


## The likeliest one: a pipeline stops the picture, a file is read, things are put up; else it was the work of the frame itself.
static func why(what: Dictionary) -> String:
	if int(what.get("pipelines", 0)) > 0:
		return "pipelines"
	if int(what.get("resources", 0)) > 5:
		return "loading"
	if int(what.get("nodes", 0)) > 20 or (what.get("new", {}) as Dictionary).size() > 5:
		return "new things"
	return "work"


## The five there were most of: "pony_part*12 bush*3".
static func most(new: Dictionary) -> String:
	var names := new.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return int(new[a]) > int(new[b]))
	var out: Array[String] = []
	for n: String in names.slice(0, 5):
		out.append("%s*%d" % [n, new[n]])
	return " ".join(out)


func _file_only(line: Dictionary) -> void:
	var f: FileAccess = watch.get("_file")
	if f != null:
		f.store_line("WATCH_FRAME " + JSON.stringify(line))


## The minute of play before the tables, and the minute after them.
func _casino(ms: float) -> void:
	if notes.in_casino:
		_was_in = true
		_judging = false
		return
	if _was_in:
		_was_in = false
		_judging = _before.size() > 300
		_after.clear()
		_spent = 0.0
	if not notes.at.begins_with("place"):
		return
	if not _judging:
		_before.append(ms)
		if _before.size() > 7200:
			_before = _before.slice(3600)
		return
	_spent += ms / 1000.0
	# (The first seconds outside are the way back, not how it stays.)
	if _spent < 5.0:
		return
	_after.append(ms)
	if _spent < SPAN + 5.0:
		return
	_judging = false
	var a := middle(_before)
	var b := middle(_after)
	_before = _after.duplicate()
	if b > a * WORSE and b > a + WORSE_MS:
		if is_quiet:
			_file_only({"when": "a minute after the casino", "before": a, "after": b, "quiet": true})
		else:
			watch.call("bad", self, "slower for good after the casino", Vector3.INF, {"before_ms": snappedf(a, 0.1), "after_ms": snappedf(b, 0.1)})


static func middle(of: PackedFloat32Array) -> float:
	var s := of.duplicate()
	s.sort()
	return s[s.size() / 2] if not s.is_empty() else 0.0
