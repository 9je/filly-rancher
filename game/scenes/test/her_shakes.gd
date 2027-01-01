extends "res://scenes/test/human_games.gd"
## WHICH OF THEM SHAKE AT THEIR OWN GAMES, AND WHO TURNS THEM (2026-12-31: Mane Allgood and Applejack, day 5). human_games.gd plays each
## game with the real keys; here her heading and place are read before and after her own tick and before and after everybody's frame, so
## a turn back is known for whose it was. Counted as systems/watch/rule_body.gd counts it.
##   tools/slot.sh godot --headless --audio-driver Dummy --fixed-fps 30 --path game -s res://scenes/test/her_shakes.gd
##     -- --part=0/4 --spots=1 --skills=usual --limit=45 [--ponies=a,b] [--every=1: a line for every turn back, shake or no]
##   SHAKES {who, times, of (yaw/x/z), phase, turns: the last of them}     SHAKE_SUM {who: worst}

const Rule := preload("res://systems/watch/rule_body.gd")


class Eye extends Node:
	var tell: Callable
	var word: StringName
	func _physics_process(_d: float) -> void:
		tell.call(word, true)
	func _process(_d: float) -> void:
		tell.call(word, false)


var _rule: Object = Rule.new()
var _w := {}
var _her: Node3D
var _mark := {}
var _turns: Array = []
var _worst := {}
var _last_said := -99.0
var _clock := 0.0
var _by := {}


func _initialize() -> void:
	for word: StringName in [&"before", &"after"]:
		var e := Eye.new()
		e.word = word
		e.tell = _eye
		e.process_mode = Node.PROCESS_MODE_ALWAYS
		e.process_priority = -9000 if word == &"before" else 9000
		e.process_physics_priority = e.process_priority
		root.add_child.call_deferred(e)
	super()


func _finalize() -> void:
	print("SHAKE_SUM ", JSON.stringify(_worst))


func _now_her() -> CharGame:
	if enc == null:
		return null
	for g: Variant in (enc.get("_games") as Dictionary).values():
		if is_instance_valid(g) and is_instance_valid(g.get("pony")):
			return g
	return null


func _at() -> Vector3:
	var v: Node3D = _her.get("visuals")
	return Vector3(v.global_position.x, v.global_rotation.y, v.global_position.z)


func _eye(word: StringName, physics: bool) -> void:
	var g := _now_her()
	if g == null:
		_her = null
		return
	if _her != g.pony:
		_her = g.pony
		_w = {}
		_turns.clear()
		_by = {}
		_mark = {}
	var now := _at()
	if word == &"before":
		_mark["m"] = now
		return
	if _mark.has("m"):
		var d := now - (_mark.m as Vector3)
		d.y = angle_difference((_mark.m as Vector3).y, now.y)
		if d.length() > 0.0005:
			_by["tick" if physics else "frame"] = [snappedf(d.x, 0.001), snappedf(d.y, 0.001), snappedf(d.z, 0.001)]
	if physics:
		return
	_clock += root.get_process_delta_time()
	_rule.set("_t", _clock)
	var id := String(g.get("id")) if g.get("id") != null else String(_her.call("get_data").id)
	var g3 := (_her.get("visuals") as Node3D).global_transform
	var n := {"yaw": _rule.call("_to_and_fro", _w, "yaw", atan2(g3.basis.z.x, g3.basis.z.z), 0.006, true),
		"x": _rule.call("_to_and_fro", _w, "x", g3.origin.x, 0.004, false), "z": _rule.call("_to_and_fro", _w, "z", g3.origin.z, 0.004, false)}
	var dash: Vector3 = _her.get("_dash_point")
	var fp := Engine.get_physics_frames()
	_turns.append({"t": snappedf(_clock, 0.01), "yaw": snappedf(now.y, 0.001), "by": _by, "st": _her.get("state"),
		"faced": fp - int(_her.get("_turned_at")), "aim": snappedf(float(_her.get("_visual_yaw")), 0.001), "held": _her.get("_turn_held"),
		"latch": _her.get("_turn_latch"), "v": snappedf((_her as CharacterBody3D).velocity.length(), 0.01),
		"to_dash": snappedf(Vector2(dash.x - _her.global_position.x, dash.z - _her.global_position.z).length(), 0.01) if dash.is_finite() else -1.0,
		"you": snappedf(_her.global_position.distance_to(player.global_position), 0.01), "trust": _her.get("trust_engaged")})
	_by = {}
	while _turns.size() > 14:
		_turns.pop_front()
	var most := 0
	var of := ""
	for k: String in n:
		if int(n[k]) > most:
			most = n[k]
			of = k
	if most > int(_worst.get(id, 0)):
		_worst[id] = most
	if most >= int(Rule.SHAKES) and _clock - _last_said > 3.0:
		_last_said = _clock
		print("SHAKES ", JSON.stringify({"who": id, "times": most, "of": of, "phase": g.phase, "play": snappedf(g.play_t, 0.1), "mode": str(g.get(&"_mode")), "sub": str(g.get(&"sub")), "clip": str((_her.get("visuals") as Node).name), "turns": _turns}))
