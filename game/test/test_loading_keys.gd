extends GutTest
## The creator is open behind the loading screen for the last seconds of a new game: confirmed there, the ranch stood
## still for good. No key may reach it, and only an open menu may hold the ranch still (2026-12-27).

class Under extends Node:
	var heard := 0
	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventKey and event.is_pressed():
			heard += 1


func _enter() -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ENTER
	e.physical_keycode = KEY_ENTER
	e.pressed = true
	get_viewport().push_input(e)


func test_no_key_gets_under_the_loading_screen() -> void:
	var under := Under.new()
	add_child_autofree(under)
	_enter()
	assert_eq(under.heard, 1, "it hears keys at all")
	var scene := PackedScene.new()
	var n := Node.new()
	scene.pack(n)
	n.free()
	scene.take_over_path("res://test/none_such.tscn")
	var screen: CanvasLayer = (load("res://ui/loading_screen.gd") as GDScript).new()
	screen.set("scene_path", "res://test/none_such.tscn")
	add_child(screen)
	screen.set_process(false)
	_enter()
	assert_eq(under.heard, 1, "not while it is up")
	screen.set("_released", true)
	_enter()
	assert_eq(under.heard, 2, "again as it fades")
	screen.free()


class Menu extends CanvasLayer:
	var up := false
	func is_open() -> bool:
		return up


func test_only_an_open_menu_may_hold_the_ranch_still() -> void:
	var ranch: Node = (load("res://world/ranch.gd") as GDScript).new()
	var menu := Menu.new()
	assert_false(ranch.call("_menu_holds_still"))
	ranch.set("creation_screen", menu)
	assert_false(ranch.call("_menu_holds_still"))
	menu.up = true
	assert_true(ranch.call("_menu_holds_still"))
	ranch.free()
	menu.free()
