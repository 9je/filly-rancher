extends GutTest
## rule_pulled.gd: another pony's thing straight after the last, that nobody asked for, is said; one you pressed E for, one that came later,
## and one that is the same pony's, are not. And two who would both begin with you where you stand.

const Watch := preload("res://systems/watch/watch.gd")
const Rule := preload("res://systems/watch/rule_pulled.gd")


class Her:
	extends Node3D
	var id: StringName
	func get_data() -> PonyData:
		var d := PonyData.new()
		d.id = id
		return d


class Game:
	extends Node3D
	var pony: Node3D
	var won := false
	var done := false
	var waits := false
	func waiting() -> bool: return waits


class FakeEncounters:
	extends Node
	var _games := {}


class FakeHunt:
	extends Node
	var encounters: FakeEncounters


class FakePeople:
	extends Node
	var _speaker: StringName = &""
	func is_talking() -> bool: return _speaker != &""


class Farm:
	extends Node3D
	var boot_done := true
	var player: CharacterBody3D = null
	var _world: Object = null
	var hunt: FakeHunt
	var people: FakePeople
	func blocking_menu() -> String: return ""
	func at_a_game() -> bool: return false


var f: Farm
var w: Node


func before_each() -> void:
	f = Farm.new()
	add_child_autofree(f)
	f.player = CharacterBody3D.new()
	f.add_child(f.player)
	f.hunt = FakeHunt.new()
	f.hunt.encounters = FakeEncounters.new()
	f.hunt.add_child(f.hunt.encounters)
	f.add_child(f.hunt)
	f.people = FakePeople.new()
	f.add_child(f.people)
	w = Watch.new()
	w.set("ranch", f)
	f.add_child(w)
	# (Its own rule only: the others ask things of a ranch that this farm is not.)
	w.rules.clear()
	w._wait.clear()
	w.add_rule((load("res://systems/watch/rule_pulled.gd") as GDScript).new())
	w.set_process(false)


func _run(secs: float) -> void:
	for i in int(secs * 60.0):
		w.call("_process", 1.0 / 60.0)


func _game(id: StringName, at := Vector3(2, 0, 0), waits := false) -> Game:
	var g := Game.new()
	var h := Her.new()
	h.id = id
	f.add_child(h)
	h.position = at
	g.pony = h
	g.waits = waits
	f.add_child(g)
	f.hunt.encounters._games[id] = g
	return g


func _talk(id: StringName, secs := 1.0) -> void:
	f.people._speaker = id
	_run(secs)
	f.people._speaker = &""


## Pressed for one frame, as Input sees it. (The rule asks is_action_just_pressed, which holds within the frame.)
func _press() -> void:
	Input.action_press(&"interact")
	w.call("_process", 1.0 / 60.0)
	Input.action_release(&"interact")
	await wait_process_frames(2)


func test_octavia_then_cloudancer_then_kura() -> void:
	_talk(&"octavia")
	_run(1.0)
	var g := _game(&"cloudancer")
	_run(1.0)
	assert_eq(int(w.count.pulled), 1)
	g.done = true
	_run(1.0)
	_talk(&"coloratura")
	assert_eq(int(w.count.pulled), 2)


func test_later_is_well() -> void:
	_talk(&"octavia")
	_run(Rule.SOON + 0.5)
	_game(&"cloudancer")
	_run(1.0)
	assert_eq(int(w.count.pulled), 0)


func test_her_own_game_after_her_talk_is_one_thing() -> void:
	_talk(&"octavia")
	_run(0.3)
	_game(&"octavia")
	_run(1.0)
	assert_eq(int(w.count.pulled), 0)


func test_you_pressed_for_it() -> void:
	_talk(&"octavia")
	_run(0.5)
	await _press()
	_game(&"cloudancer")
	_run(1.0)
	assert_eq(int(w.count.pulled), 0)


func test_two_who_both_wait_for_you() -> void:
	_game(&"octavia", Vector3(3, 0, 0), true)
	var b := _game(&"cloudancer", Vector3(-9, 0, 0), true)
	_run(2.0)
	assert_eq(int(w.count.pulled), 0, "one of them is out of reach")
	b.pony.position = Vector3(-3, 0, 0)
	_run(2.0)
	assert_eq(int(w.count.pulled), 1)


func test_a_key_for_something_else_is_not_for_her() -> void:
	_talk(&"octavia")
	_run(0.5)
	await _press()
	_game(&"cloudancer", Vector3(11, 0, 0))
	_run(1.0)
	assert_eq(int(w.count.pulled), 1)
