extends Node3D
## What the watch's rules read off the ranch, with nothing behind it (test_rule_scene.gd, test_rule_stuck.gd, test_rule_pause.gd).
class Pm extends Node:
	var up := false
	var _letter_id := &""
	var _want := 0.0

	func is_open() -> bool:
		return up

	func page() -> int:
		return 0

	func settings_menu_open() -> bool:
		return false


class Runner extends RefCounted:
	var text := "Hi."

	func current() -> Dictionary:
		return {"text": text}


class Folk extends Node:
	var talking := false
	var runner := Runner.new()
	var talk_box := CanvasLayer.new()

	func _init() -> void:
		add_child(talk_box)

	func is_talking() -> bool:
		return talking


class You extends CharacterBody3D:
	var carried := Vector3.INF

	func _physics_process(_d: float) -> void:
		pass


class Clock extends RefCounted:
	var now := 100.0

	func elapsed() -> float:
		return now


class Lines extends Node:
	## The watch, seen from a rule: what it was told, in order.
	var said: Array[String] = []
	var t := 0.0
	var held := {}

	func bad(_rule: RefCounted, what: String, _at := Vector3.INF, _more := {}, hold := 0.0) -> void:
		if not held.has(what) or t - float(held[what][1]) > 0.35:
			held[what] = [t, t, false]
		held[what][1] = t
		if not held[what][2] and t - float(held[what][0]) >= hold:
			held[what][2] = true
			said.append(what)


var boot_done := true
var _sleeping := false
var _world := Clock.new()
var people := Folk.new()
var pm := Pm.new()
var you := You.new()
var game := false
var menu := ""
var hunt: Object = null
var _recital: Object = null
var _guide_goal := &""
var lines := Lines.new()


func _init() -> void:
	for n: Node in [people, pm, you, lines]:
		add_child(n)
	var vis := Node3D.new()
	vis.name = "Visuals"
	you.add_child(vis)
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	vis.add_child(m)


func get_pause_menu() -> Node:
	return pm


func blocking_menu() -> String:
	return "PauseMenu" if pm.up else "talk" if people.talking else menu


func at_a_game() -> bool:
	return game


var came := false
func _came_for_it() -> bool:
	return came


func in_another_place() -> bool:
	return true


func guide_target() -> Node3D:
	return null


func _black() -> bool:
	return false


## A rule on this ranch, asked `secs` long at 30 a second; `each` runs before every look.
func watch(rule: RefCounted, secs: float, each := Callable()) -> void:
	rule.set("watch", lines)
	rule.set("ranch", self)
	rule.set("player", you)
	var step := maxf(1.0 / 30.0, float(rule.call("every")))
	for i in ceili(secs / step):
		lines.t += step
		if each.is_valid():
			each.call(i * step)
		rule.call("look", step)
