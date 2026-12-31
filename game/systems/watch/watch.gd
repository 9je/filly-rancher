extends Node
## THE GAME WATCHES ITSELF (owner 2026-12-31: "Turn each repeat issue into a rule the game checks on itself every frame in debug
## builds, logging any violation with scene, time, and position"; docs/WORK_RULES.md). One file a rule, in RULES. In a debug
## build always; in an exported one with `--watch` behind the `--`; never for a player.
##   WATCH_BAD {json}   rule, what, where [x, y, z], day, hour (s into the day), t (s since the ranch), scene, doing, menu, more
##   WATCH_END {json}   the same thing over: how long it lasted
##   WATCH_SUM {json}   at the end: how often each, over how many seconds
## The same lines go to user://watch/<start>.jsonl.
## A thing that is wrong is said once, when it has been so for `hold` seconds, and again only after it was right for GAP.

const RULES := [
	"res://systems/watch/rule_frame.gd", "res://systems/watch/rule_overlap.gd", "res://systems/watch/rule_body.gd",
	"res://systems/watch/rule_pulled.gd", "res://systems/watch/rule_tumble.gd", "res://systems/watch/rule_spawn.gd",
	"res://systems/watch/rule_scene.gd", "res://systems/watch/rule_stuck.gd", "res://systems/watch/rule_pause.gd",
	"res://systems/watch/rule_fall.gd"]
const GAP := 3.0
const KEEP := 20
const DIR := "user://watch"

## Whoever drives the game says what she is doing (a bot).
var doing := ""
var ranch: Node3D
var rules: Array = []
## rule -> how often, since the start.
var count := {}
## Microseconds the looking has cost, and frames: it must not be what is slow.
var cost_us := 0
var frames := 0
var t := 0.0
## [rule called, what] -> {since, seen (last time it was so), told}
var _open := {}
var _wait: Array[float] = []
var _file: FileAccess


static func wanted() -> bool:
	return (OS.is_debug_build() or OS.get_cmdline_user_args().has("--watch")) and not OS.get_cmdline_user_args().has("--no-watch")


## Beside the ranch, once. Null where nobody watches.
static func begin(ranch_: Node3D) -> Node:
	if not wanted():
		return null
	var w: Node = (load("res://systems/watch/watch.gd") as GDScript).new()
	w.name = "Watch"
	w.set("ranch", ranch_)
	ranch_.add_child(w)
	return w


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# (After everything else has had its frame: it sees what is drawn.)
	process_priority = 4000
	for path: String in RULES:
		if ResourceLoader.exists(path):
			add_rule((load(path) as GDScript).new())
	DirAccess.make_dir_recursive_absolute(DIR)
	var old := Array(DirAccess.get_files_at(DIR))
	old.sort()
	while old.size() >= KEEP:
		DirAccess.remove_absolute(DIR + "/" + String(old.pop_front()))
	_file = FileAccess.open("%s/%s.jsonl" % [DIR, Time.get_datetime_string_from_system().replace(":", "-")], FileAccess.WRITE)


func add_rule(r: RefCounted) -> void:
	r.set("watch", self)
	r.set("ranch", ranch)
	rules.append(r)
	_wait.append(0.0)
	count[String(r.call("called"))] = 0


func _process(delta: float) -> void:
	if not bool(ranch.get("boot_done")):
		return
	var t0 := Time.get_ticks_usec()
	t += delta
	frames += 1
	for i in rules.size():
		_wait[i] += delta
		if _wait[i] >= float(rules[i].call("every")):
			rules[i].set("player", ranch.get("player"))
			rules[i].call("look", _wait[i])
			_wait[i] = 0.0
	for k: Array in _open.keys():
		if t - float(_open[k].seen) > GAP:
			if bool(_open[k].told):
				_say("WATCH_END", {"rule": k[0], "what": k[1], "t": snappedf(t, 0.1), "lasted": snappedf(float(_open[k].seen) - float(_open[k].since), 0.01)})
			_open.erase(k)
	cost_us += Time.get_ticks_usec() - t0


## `what` in few words, the same words for the same thing (names in it, no numbers: those go in `more`). `hold`: only when it has
## been so without a break for that long.
func bad(rule: RefCounted, what: String, where := Vector3.INF, more := {}, hold := 0.0) -> void:
	var k := [String(rule.call("called")), what]
	var o: Dictionary = _open.get(k, {})
	# (A break: longer than the rule's own step and a little.)
	if o.is_empty() or not bool(o.told) and t - float(o.seen) > maxf(float(rule.call("every")) * 1.5, 0.15):
		o = {"since": t, "told": false}
		_open[k] = o
	o["seen"] = t
	if bool(o.told) or t - float(o.since) < hold:
		return
	o["told"] = true
	count[k[0]] = int(count.get(k[0], 0)) + 1
	var line := {"rule": k[0], "what": what}
	line.merge(here(where))
	if not more.is_empty():
		line["more"] = more
	_say("WATCH_BAD", line)


## Where the game is just now, for a line.
func here(where := Vector3.INF) -> Dictionary:
	var p: Node3D = ranch.get("player")
	if where == Vector3.INF and p != null:
		where = p.global_position
	var w: Object = ranch.get("_world")
	var e := float(w.call("elapsed")) if w != null else 0.0
	return {"where": [snappedf(where.x, 0.1), snappedf(where.y, 0.1), snappedf(where.z, 0.1)], "day": int(e / 1200.0) + 1, "hour": int(fposmod(e, 1200.0)),
		"t": snappedf(t, 0.1), "scene": Cinematic.is_playing(), "menu": String(ranch.call("blocking_menu")), "game": bool(ranch.call("at_a_game")), "doing": doing}


func _say(word: String, line: Dictionary) -> void:
	var s := word + " " + JSON.stringify(line)
	print(s)
	if _file != null:
		_file.store_line(s)
		_file.flush()


func sum() -> Dictionary:
	return {"seconds": snappedf(t, 0.1), "frames": frames, "count": count, "us_a_frame": cost_us / maxi(frames, 1)}


func _exit_tree() -> void:
	_say("WATCH_SUM", sum())
