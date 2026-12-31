extends GutTest
## The rule for slow frames (systems/watch/rule_frame.gd): a frame over 34 ms is a line with what came in it, counted by when it
## was; a good minute says nothing; a run without a screen counts and does not shout; slower for good after the casino is said.

const Watch := preload("res://systems/watch/watch.gd")
const Rule := preload("res://systems/watch/rule_frame.gd")
const Notes := preload("res://systems/frame_notes.gd")
const NOTHING := {"pipelines": 0, "nodes": 0, "resources": 0, "new": {}, "did": ""}


class Menu:
	extends Node
	var open := false
	func is_open() -> bool: return open


class Clock:
	extends RefCounted
	var now := 1
	func phase() -> int: return now
	func elapsed() -> float: return 200.0


class Farm:
	extends Node3D
	var boot_done := true
	var player: CharacterBody3D = null
	var _world: Object = Clock.new()
	var casino_menu: Node = Menu.new()
	var _in_palace := false
	func blocking_menu() -> String: return "CasinoMenu" if casino_menu.open else ""
	func at_a_game() -> bool: return false
	func mid_story() -> bool: return false
	func _init() -> void: add_child(casino_menu)


var _farm: Farm
var _watch: Node
var _rule: Rule
var _said: Array = []


func before_each() -> void:
	_said = []
	_farm = Farm.new()
	add_child_autofree(_farm)
	_watch = Watch.new()
	_watch.set("ranch", _farm)
	_farm.add_child(_watch)
	_watch.set_process(false)
	_rule = Rule.new()
	_rule.is_quiet = false
	_rule.notes = Notes.new()
	_rule.notes.ranch = _farm
	_rule.notes.frame.connect(_rule.on_frame)
	_watch.call("add_rule", _rule)


func _play(secs: float, ms := 16.0) -> void:
	for i in int(secs * 1000.0 / ms):
		_rule.notes.step(ms, NOTHING)
		_watch.set("t", float(_watch.get("t")) + ms / 1000.0)


func _slow() -> int:
	var n := 0
	for k: String in _rule.slow:
		n += int(_rule.slow[k])
	return n


func test_a_good_minute_says_nothing() -> void:
	_play(60.0)
	assert_eq(_slow(), 0)
	assert_eq(int(_watch.count.frame), 0)


func test_a_slow_frame_is_said_with_what_came_in_it() -> void:
	_play(10.0)
	_rule.notes.step(80.0, {"pipelines": 3, "nodes": 40, "resources": 2, "new": {"bush": 9, "pony": 1}, "did": "stand bush 30"})
	assert_eq(_rule.slow, {"in the first 5 minutes": 1})
	assert_eq(int(_watch.count.frame), 1)
	_rule.notes.step(50.0, NOTHING)
	assert_eq(_slow(), 2, "each of them counts")
	assert_eq(int(_watch.count.frame), 1, "and the watch says it once a spell")
	_play(310.0)
	_rule.notes.step(40.0, NOTHING)
	assert_eq(int(_rule.slow.get("later", 0)), 1)


func _lines() -> Array:
	return _said.filter(func(l: Dictionary) -> bool: return l.has("ms"))


## A slow night: 30 frames of 40 ms a second are one line a second, not thirty.
func test_one_line_a_second() -> void:
	_rule.is_quiet = true
	_rule.wrote = func(l: Dictionary) -> void: _said.append(l)
	_play(3.0)
	_play(10.0, 40.0)
	_rule.notes.step(90.0, NOTHING)
	_play(3.0)
	assert_eq(_rule.quiet, 251)
	assert_between(_lines().size(), 9, 12)
	var n := 0
	var worst := 0.0
	for l: Dictionary in _lines():
		n += 1 + int(l.get("more", 0))
		worst = maxf(worst, maxf(l.ms, l.get("worst", 0.0)))
	assert_eq(n, 251, "none of them is lost")
	assert_eq(worst, 90.0)


func test_two_scenes_have_a_line_each_and_the_last_is_not_lost() -> void:
	_rule.wrote = func(l: Dictionary) -> void: _said.append(l)
	_play(10.0)
	_rule.notes.step(50.0, NOTHING)
	_rule.notes.at = "game applejack"
	_rule.notes._look_in = 9.0
	_rule.notes.step(60.0, NOTHING)
	_rule.flush(true)
	assert_eq(_lines().size(), 2)
	assert_true(_watch.tree_exiting.is_connected(_rule.flush), "at the end of the run too")


func test_33_is_two_pictures_at_60() -> void:
	_play(10.0)
	_rule.notes.step(33.6, NOTHING)
	assert_eq(_slow(), 0)


func test_why() -> void:
	assert_eq(Rule.why({"pipelines": 1, "resources": 50}), "pipelines")
	assert_eq(Rule.why({"resources": 50}), "loading")
	assert_eq(Rule.why({"nodes": 50}), "new things")
	assert_eq(Rule.why(NOTHING), "work")
	assert_eq(Rule.most({"a": 1, "b": 4}), "b*4 a*1")


func test_the_switch_of_the_day() -> void:
	_play(20.0)
	(_farm._world as Clock).now = 2
	_rule.notes.step(60.0, NOTHING)
	assert_eq(_rule.slow, {"at the day and night switch": 1})
	_play(11.0)
	_rule.notes.step(60.0, NOTHING)
	assert_eq(int(_rule.slow.get("in the first 5 minutes", 0)), 1)


func test_no_screen_counts_and_does_not_shout() -> void:
	_rule.is_quiet = true
	_play(10.0)
	_rule.notes.step(80.0, NOTHING)
	assert_eq(_rule.quiet, 1)
	assert_eq(int(_watch.count.frame), 0)


func _casino(after_ms: float) -> void:
	_play(80.0)
	_farm.casino_menu.open = true
	_play(20.0)
	_farm.casino_menu.open = false
	_play(80.0, after_ms)


func test_slower_for_good_after_the_casino() -> void:
	_casino(22.0)
	assert_eq(int(_watch.count.frame), 1)


func test_as_quick_as_before_after_the_casino() -> void:
	_casino(16.5)
	assert_eq(int(_watch.count.frame), 0)


## It is a house: with no table open you are still in it (missed at first, 2026-12-31: only the tables were asked).
func test_out_of_the_house_of_the_casino() -> void:
	_play(20.0)
	_farm._in_palace = true
	_play(2.0)
	_rule.notes.step(70.0, NOTHING)
	assert_eq(_rule.notes.at, "place casino")
	_farm._in_palace = false
	_play(1.0)
	_rule.notes.step(70.0, NOTHING)
	assert_eq(int(_rule.slow.get("after the casino", 0)), 1)


func test_a_slow_frame_just_out_of_the_casino() -> void:
	_play(20.0)
	_farm.casino_menu.open = true
	_play(5.0)
	_farm.casino_menu.open = false
	_play(1.0)
	_rule.notes.step(70.0, NOTHING)
	assert_eq(_rule.slow, {"after the casino": 1})
