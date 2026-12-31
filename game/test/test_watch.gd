extends GutTest
## The watch (systems/watch/watch.gd): a wrong thing is said once, when it has been so long enough, and again after it was right.

const Watch := preload("res://systems/watch/watch.gd")


class Farm:
	extends Node3D
	var boot_done := true
	var player: CharacterBody3D = null
	var _world: Object = null
	func blocking_menu() -> String: return ""
	func at_a_game() -> bool: return false
	func get_pause_menu() -> Object: return null


class Bad:
	extends "res://systems/watch/rule.gd"
	var is_so := false
	var hold := 0.0
	func called() -> String: return "bad"
	func look(_dt: float) -> void:
		if is_so:
			watch.bad(self, "it is so", Vector3.ONE, {}, hold)


func _watch(b: Bad) -> Node:
	var f := Farm.new()
	add_child_autofree(f)
	var w: Node = Watch.new()
	w.set("ranch", f)
	f.add_child(w)
	w.set_process(false)
	w.call("add_rule", b)
	return w


func _run(w: Node, secs: float) -> void:
	for i in int(secs * 60.0):
		w.call("_process", 1.0 / 60.0)


func test_said_once_and_again_after_it_was_right() -> void:
	var b := Bad.new()
	var w := _watch(b)
	_run(w, 2.0)
	assert_eq(int(w.count.bad), 0)
	b.is_so = true
	_run(w, 5.0)
	assert_eq(int(w.count.bad), 1, "once, however long")
	b.is_so = false
	_run(w, 4.0)
	b.is_so = true
	_run(w, 1.0)
	assert_eq(int(w.count.bad), 2)


func test_not_before_it_has_been_so_long_enough() -> void:
	var b := Bad.new()
	b.hold = 1.0
	b.is_so = true
	var w := _watch(b)
	_run(w, 0.8)
	b.is_so = false
	_run(w, 0.5)
	b.is_so = true
	_run(w, 0.8)
	assert_eq(int(w.count.bad), 0, "a break begins it anew")
	_run(w, 0.4)
	assert_eq(int(w.count.bad), 1)
