extends Node3D
## THE PLACES BETWEEN THE PLACES (owner 2026-12-27: "it feels bigger and better", "a bit boring", "clear references to iconic
## scenes are the best"). Eleven of them, where a walk used to pass nothing for ten seconds: docs/VALLEY_PLACES.md. Each is
## seen from afar, and has one thing to do. Nothing here comes to you; you go there or you do not.
##   river   Steven Magnet, and half a mustache            leaves  the Running of the Leaves
##   temple  Daring Do's, and it is not a trap             ice     the last pond of winter
##   hearts  a table for two                               cloud   up to Rainbow Dash's house
##   star    the hill, the telescope and the wish          tom     Tom
##   falls   Winsome Falls, and you leave a rainbow        dogs    a gem, and somedog who wants it more
##   frogs   moving day for Froggy Bottom Bogg
## They go up a piece a frame (world/piece_pace.gd) from the moment the valley is there. What moves only does so while near.
## In the story: valley_seen ([id]), valley_steven, valley_run_best, valley_wish_day, and a day for each thing that pays.

const Pace := preload("res://world/piece_pace.gd")
const ReaderScript := preload("res://systems/reader.gd")
const PLACES := {
	"river": preload("res://world/place_river.gd"), "leaves": preload("res://world/place_leaves.gd"), "temple": preload("res://world/place_temple.gd"),
	"ice": preload("res://world/place_ice.gd"), "hearts": preload("res://world/place_hearts.gd"), "cloud": preload("res://world/place_cloud.gd"),
	"star": preload("res://world/place_star.gd"), "tom": preload("res://world/place_tom.gd"),
	"falls": preload("res://world/place_falls.gd"), "dogs": preload("res://world/place_dogs.gd"), "frogs": preload("res://world/place_frogs.gd")}
const MODELS := "res://assets/models/games/"
const PAY := 30
const PAY_ALL := 200
const NEAR := 55.0

var ranch: Node3D
var player: CharacterBody3D
var up := {}
## With --boot-times: what each piece took, [ms, place, piece] (scenes/test/valley_cost.gd).
var took: Array = []
var _todo: Array = []
## Their models, read by other threads before the first piece goes up, and kept.
var _reads: Array[String] = []
var _models: Array[Resource] = []
var _phase := -1
var _day := -999


func setup(ranch_: Node3D, player_: CharacterBody3D, ground: Callable, world: Node3D = null) -> void:
	name = "ValleyPlaces"
	ranch = ranch_
	player = player_
	for id: String in PLACES:
		var p: Node3D = (PLACES[id] as GDScript).new()
		p.name = id.capitalize()
		p.set("ranch", ranch)
		p.set("player", player)
		p.set("ground_fn", ground)
		p.set("world", world)
		add_child(p)
		p.set_process(false)
		p.set_physics_process(false)
		up[id] = p
		_todo.append([id, p.call("pieces")])
	for f in ResourceLoader.list_directory(MODELS):
		if f.begins_with("vp_") and f.ends_with(".glb") and ReaderScript.ask(MODELS + f) == OK:
			_reads.append(MODELS + f)


func ready_all() -> bool:
	return _todo.is_empty()


## The nearest place first.
func _process(_d: float) -> void:
	if _todo.is_empty():
		set_process(false)
		return
	while not _reads.is_empty() and Pace.may() and ReaderScript.status(_reads[0]) != ReaderScript.NEXT:
		var t := Time.get_ticks_usec()
		_models.append(ReaderScript.take(_reads.pop_front()))
		Pace.took(t)
	if not _reads.is_empty():
		return
	_todo.sort_custom(func(a: Array, b: Array) -> bool: return _far(a[0]) < _far(b[0]))
	while not _todo.is_empty() and Pace.may():
		var left: Array = _todo[0][1]
		if left.is_empty():
			(up[_todo[0][0]] as Node3D).call("hours")
			_todo.remove_at(0)
			continue
		var c: Callable = left.pop_front()
		var t0 := Time.get_ticks_usec()
		c.call()
		Pace.took(t0, c)
		if BootClock.on:
			took.append([(Time.get_ticks_usec() - t0) / 1000.0, _todo[0][0], String(c.get_method())])


func _is_up(id: String) -> bool:
	return not _todo.any(func(t: Array) -> bool: return t[0] == id)


func _far(id: String) -> float:
	var m: Vector2 = up[id].call("mid")
	return Vector2(player.global_position.x - m.x, player.global_position.z - m.y).length()


func tick(phase: int, day: int) -> void:
	for id: String in up:
		var p: Node3D = up[id]
		p.set("phase", phase)
		p.set("day", day)
		if not _is_up(id):
			continue
		if phase != _phase:
			p.call("hours")
		if day != _day and _day != -999:
			p.call("new_day")
		var is_near := _far(id) < NEAR
		if is_near != bool(p.get("near")):
			p.set("near", is_near)
			p.set_process(is_near)
			p.set_physics_process(is_near)
			if not is_near:
				p.call("stop")
	if _todo.is_empty():
		_phase = phase
		_day = day


## The one E is at.
func _at(p: Vector3) -> String:
	if Cinematic.is_playing() or ranch.has_method("at_a_game") and bool(ranch.call("at_a_game")):
		return ""
	for id: String in up:
		if bool(up[id].get("busy")):
			return id
	for id: String in up:
		if bool(up[id].get("near")) and String(up[id].call("offer", p)) != "":
			return id
	return ""


func offer(p: Vector3) -> String:
	var id := _at(p)
	return String(up[id].call("offer", p)) if id != "" else ""


func use() -> bool:
	var id := _at(player.global_position)
	if id == "" or not bool(up[id].call("use")):
		return false
	_found(id)
	return true


func seen() -> Array:
	var s: Object = ranch.call("get_story")
	return s.call("get_var", "valley_seen", []) if s != null else []


func _found(id: String) -> void:
	var got := seen().duplicate()
	if got.has(id):
		return
	got.append(id)
	(ranch.call("get_story") as Object).call("set_var", "valley_seen", got)
	var all := got.size() >= PLACES.size()
	ranch.call("_pay_winnings", PAY_ALL if all else PAY)
	ranch.call("_toast", "That is every place in the valley. +%d bits" % PAY_ALL if all else "Place %d of %d. +%d bits" % [got.size(), PLACES.size(), PAY])



## Those no worker has yet are not wanted any longer.
func _exit_tree() -> void:
	for path in _reads:
		ReaderScript.drop(path)
	_reads.clear()
