extends RefCounted
## WHAT A FRAME WAS BUSY WITH: how long it really took, and what came in it (pipelines built, things put up, files read). Read by
## the watch's rule for slow frames (systems/watch/rule_frame.gd) and by the log a friend can send (systems/friend_log.gd).
## It only looks. A frame is counted from one `process_frame` to the next by the clock on the wall: the engine's own `delta` is
## smoothed, and cut short just after the worst ones.

const PIPES := [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
	Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]
## Names of new things kept a frame.
const NAMES := 40
const TABLES: Array[StringName] = [&"casino_menu", &"slots_menu", &"wheel_menu", &"blackjack_menu"]
## The big days, what each is called in a log and the `state`s in which you are at it (ranch.gd mid_story has the same).
const DAYS := {&"_swarm_day": ["the parasprite swarm", [2]], &"_cider_race": ["the cider race", [2, 3, 4, 6]], &"_rainboom_day": ["the rainboom", [2]],
	&"_pinkie_day": ["too many Pinkies", [2]], &"_hurricane": ["the hurricane", [3]], &"_want_it": ["the smarty pants day", [2]], &"_see_saw": ["the see-saw", [2]],
	&"_magic_duel": ["the magic duel", [2]], &"_dragonshy": ["the dragon", [2]], &"_crusaders": ["the Crusaders", [2]], &"_last_one": ["the last one", [2, 3, 5, 6]]}
const BUSY := {&"_our_town": "our town", &"_camp": "the camp", &"_late": "the late shift", &"_home_slumber": "the slumber party"}
## Probes that read BootClock themselves (scenes/test/frame_book.gd): two readers would each get half.
static var others_read := false

signal frame(ms: float, what: Dictionary)

var ranch: Node
## Where the game is, in a few words: "game applejack", "scene", "place meadow". Looked up a few times a second.
var at := ""
## Seconds since the ranch stood there, since the last change of dawn, day, dusk, night, and since the tables were left (-1: not yet).
var t := 0.0
var since_switch := -1.0
var since_casino := -1.0
var phase := -1
var in_casino := false
## Somebody else stood in the way of the clock (the window was put away): this frame says nothing.
var away := false

var _tree: SceneTree
var _last := 0
var _pipes := 0
var _nodes := 0
var _res := 0
var _fresh := {}
var _fresh_n := 0
var _look_in := 0.0


static var _one: WeakRef
static var _clock_ours := false


## One for the whole ranch, whoever asks first (BootClock.take() gives a thing once).
static func shared(ranch_: Node) -> RefCounted:
	var had: Variant = _one.get_ref() if _one != null else null
	if had != null and had.ranch == ranch_:
		return had
	var n := new()
	n.begin(ranch_.get_tree(), ranch_)
	_one = weakref(n)
	return n


func begin(tree: SceneTree, ranch_: Node) -> void:
	_tree = tree
	ranch = ranch_
	if not BootClock.on:
		BootClock.on = true
		_clock_ours = true
	elif not _clock_ours:
		others_read = true
	_count()
	tree.process_frame.connect(_on_frame)
	tree.node_added.connect(_on_node)


func _count() -> void:
	_pipes = 0
	for p: int in PIPES:
		_pipes += int(Performance.get_monitor(p))
	_nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_res = int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))


func _on_node(n: Node) -> void:
	_fresh_n += 1
	if _fresh_n > NAMES:
		return
	var s := n.get_script() as Script
	var k := s.resource_path.get_file().get_basename() if s != null and s.resource_path != "" else n.get_class() if n.name.begins_with("@") else String(n.name)
	_fresh[k] = int(_fresh.get(k, 0)) + 1


func _on_frame() -> void:
	var now := Time.get_ticks_usec()
	if _last == 0:
		_last = now
		return
	var ms := (now - _last) / 1000.0
	_last = now
	var pipes := _pipes
	var nodes := _nodes
	var res := _res
	_count()
	var did := "" if others_read else BootClock.take()
	step(ms, {"pipelines": _pipes - pipes, "nodes": _nodes - nodes, "resources": _res - res, "new": _fresh, "did": did})
	_fresh = {}
	_fresh_n = 0


## One frame of `ms`, and what came in it.
func step(ms: float, what: Dictionary) -> void:
	if ranch == null or not is_instance_valid(ranch) or not bool(ranch.get("boot_done")):
		return
	var s := ms / 1000.0
	t += s
	var ph := _phase()
	if ph != phase:
		since_switch = 0.0 if phase >= 0 else -1.0
		phase = ph
	elif since_switch >= 0.0:
		since_switch += s
	if since_casino >= 0.0:
		since_casino += s
	_look_in -= s
	if _look_in <= 0.0:
		_look_in = 0.25
		_look()
	frame.emit(ms, what)


func _look() -> void:
	away = DisplayServer.get_name() != "headless" and not DisplayServer.window_is_focused()
	# (The casino is a house you go into: ranch.gd enter_palace. The tables open over the ranch too, from its older doors.)
	var tables: bool = ranch.get("_in_palace") == true
	for k in TABLES:
		var m: Variant = ranch.get(k)
		tables = tables or m is Node and (m as Node).has_method(&"is_open") and bool((m as Node).call(&"is_open"))
	if tables:
		since_casino = -1.0
	elif in_casino:
		since_casino = 0.0
	in_casino = tables
	at = where()


func _phase() -> int:
	var w: Variant = ranch.get("_world")
	return int((w as Object).call(&"phase")) if is_instance_valid(w) and w is Object and (w as Object).has_method(&"phase") else -1


## Where the game is, in few words, the same for the same thing.
func where() -> String:
	if Cinematic.is_playing():
		return ("scene " + Cinematic.now_from).strip_edges()
	var menu := String(ranch.call(&"blocking_menu")) if ranch.has_method(&"blocking_menu") else ""
	if menu != "" and menu != "talk":
		return "menu " + menu
	for k: StringName in DAYS:
		var d: Variant = ranch.get(k)
		if is_instance_valid(d) and d is Node and (d as Node).get(&"state") in DAYS[k][1]:
			return "story " + String(DAYS[k][0])
	for k: StringName in BUSY:
		var d: Variant = ranch.get(k)
		if is_instance_valid(d) and d is Node and bool((d as Node).get(&"busy")):
			return "story " + String(BUSY[k])
	var g := _game()
	if g != "":
		return "game " + g
	if menu == "talk":
		return "talk"
	return "place " + ("casino" if ranch.get("_in_palace") == true else _place())


func _game() -> String:
	var hunt: Variant = ranch.get(&"hunt")
	var enc: Variant = (hunt as Object).get(&"encounters") if is_instance_valid(hunt) and hunt is Object else null
	if not is_instance_valid(enc) or not (enc is Object) or not (enc as Object).has_method(&"live_others"):
		return ""
	if ranch.has_method(&"at_a_game") and not bool(ranch.call(&"at_a_game")):
		return ""
	for p: Variant in (enc as Object).call(&"live_others", null):
		if is_instance_valid(p) and p is Node:
			var games: Variant = (enc as Object).get(&"_games")
			var g: Variant = games.get((p as Node).get_instance_id()) if games is Dictionary else null
			var script := (g as Node).get_script() as Script if is_instance_valid(g) and g is Node else null
			return script.resource_path.get_file().get_basename() if script != null else "game"
	return "game"


func _place() -> String:
	var log: Node = _tree.root.get_node_or_null(^"SessionLog") if _tree != null else null
	return String(log.call(&"area_of", ranch)) if log != null and log.has_method(&"area_of") else "outdoors"
