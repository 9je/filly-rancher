extends GutTest
## Update restarts the game from the card: the new copy first, then this one ends, and a new
## copy that does not stay up gives the old game back.

class Card extends "res://ui/update_card.gd":
	var pid := 4242
	var up := true
	var clean := false
	var log: Array[String] = []

	func _start_copy(_args: PackedStringArray) -> int:
		log.append("start")
		return pid

	func _is_up(_pid: int) -> bool:
		return up

	func _closed_cleanly(_pid: int) -> bool:
		return clean

	func _step_aside(aside: bool) -> void:
		log.append("aside" if aside else "back")

	func _end_this_copy() -> void:
		log.append("end")


func _card(pid: int, up: bool) -> Card:
	var c := Card.new()
	c.pid = pid
	c.up = up
	c.watch_seconds = 0.5
	c._info = {"kind": "patch", "version": "9.9.9"}
	add_child_autofree(c)
	return c


func test_the_new_copy_is_up_before_the_old_one_ends() -> void:
	var c := _card(4242, true)
	c._on_finished(true, "")
	await wait_seconds(2.0)
	assert_eq(c.log, ["start", "aside", "end"] as Array[String])


func test_a_copy_that_dies_gives_the_old_game_back() -> void:
	var c := _card(4242, false)
	c._on_finished(true, "")
	await wait_seconds(2.0)
	assert_eq(c.log, ["start", "aside", "back"] as Array[String])
	assert_true(c._row.visible, "with a way on")
	assert_eq(c._go.text, "Restart")


func test_a_new_copy_she_closed_does_not_bring_the_old_one_back() -> void:
	var c := _card(4242, false)
	c.clean = true
	c._on_finished(true, "")
	await wait_seconds(2.0)
	assert_eq(c.log, ["start", "aside", "end"] as Array[String])


func test_a_copy_that_never_starts_leaves_the_game_alone() -> void:
	var c := _card(-1, true)
	c._on_finished(true, "")
	await wait_seconds(1.5)
	assert_eq(c.log, ["start"] as Array[String])
	assert_true(c._row.visible)


func test_it_starts_with_the_same_arguments() -> void:
	var Script_ := preload("res://ui/update_card.gd")
	assert_eq(Script_.restart_args(["--a"], []), PackedStringArray(["--a"]))
	assert_eq(Script_.restart_args(["--a"], ["--b"]), PackedStringArray(["--a", "--", "--b"]))
