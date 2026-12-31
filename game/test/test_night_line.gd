extends GutTest
## THE LINE (world/night_line.gd): who follows, who waits, who is lost, and who is pressed.

const Line := preload("res://world/night_line.gd")
const DT := 1.0 / 60.0

var line: Node3D
var you := Vector3.ZERO
var t := 0.0


func before_each() -> void:
	line = add_child_autofree(Line.new())
	you = Vector3.ZERO
	t = 0.0
	line.start(you)


func _pony(at: Vector3) -> Node3D:
	var n := Node3D.new()
	line.add_child(n)
	n.global_position = at
	line.add(n)
	return n


func _walk(way: Vector3, secs: float, speed: float, run := false) -> void:
	for i in int(secs / DT):
		you += way * speed * DT
		t += DT
		line.tick(DT, you, run)


## A press over z 6 to 8 that comes down every `every` seconds, `first` seconds in.
func _press(every: float, first: float) -> void:
	line.danger(Rect2(-2, 6, 4, 2), func(a: float, b: float) -> bool:
		return floorf((t + b - first) / every) > floorf((t + a - first) / every) and t + b >= first)


func test_they_go_where_you_went_not_across_the_corner() -> void:
	var a := _pony(Vector3(0, 0, -1))
	_walk(Vector3.BACK, 2.0, 3.0)
	_walk(Vector3.RIGHT, 0.6, 3.0)
	# You are round the corner; she is still on the way to it.
	assert_almost_eq(a.global_position.x, minf(1.8 - Line.GAP, 1.8), 0.25)
	assert_gt(a.global_position.z, 5.0)


func test_nose_to_tail() -> void:
	var all: Array = []
	for i in 4:
		all.append(_pony(Vector3(0.4 * i, 0, -1)))
	_walk(Vector3.BACK, 6.0, 2.6)
	for i in 4:
		assert_almost_eq(you.z - all[i].global_position.z, Line.GAP * (i + 1), 0.35, "number %d" % i)


func test_two_and_two() -> void:
	line.beside = 0.5
	var all: Array = []
	for i in 4:
		all.append(_pony(Vector3(0.4 * i, 0, -1)))
	_walk(Vector3.BACK, 6.0, 2.6)
	assert_almost_eq(all[0].global_position.z, all[1].global_position.z, 0.05)
	assert_almost_eq(absf(all[0].global_position.x - all[1].global_position.x), 1.0, 0.1)
	assert_almost_eq(you.z - all[3].global_position.z, Line.GAP * 2, 0.35)


func test_walk_and_each_waits_for_her_turn() -> void:
	_press(4.0, 3.4)
	watch_signals(line)
	for i in 5:
		_pony(Vector3(0, 0, -1 - i))
	_walk(Vector3.BACK, 4.0, 2.6)
	# You wait on the other side for as long as it takes.
	_walk(Vector3.ZERO, 0.5, 0.0)
	you.z = maxf(you.z, 10.0)
	_walk(Vector3.BACK, 1.8, 2.6)
	_walk(Vector3.ZERO, 14.0, 0.0)
	assert_signal_not_emitted(line, "pressed")
	assert_eq(line.with_you(), 5)
	for p: Dictionary in line.line:
		assert_gt((p.node as Node3D).global_position.z, 8.0)


func test_run_and_they_run_whatever_is_over_them() -> void:
	_press(100.0, 1.9)
	watch_signals(line)
	for i in 5:
		_pony(Vector3(0, 0, -1 - i))
	_walk(Vector3.BACK, 3.0, 5.4, true)
	assert_signal_emitted(line, "pressed")
	assert_lt(line.with_you(), 5)


func test_leave_them_behind_and_they_stand_there_till_you_come_back() -> void:
	watch_signals(line)
	var a := _pony(Vector3(0, 0, -1))
	_walk(Vector3.BACK, 4.0, 9.0)
	assert_signal_emitted(line, "lost")
	assert_eq(line.with_you(), 0)
	var where := a.global_position
	_walk(Vector3.BACK, 1.0, 3.0)
	assert_eq(a.global_position, where, "she stands where she lost you")
	you = where + Vector3(1, 0, 0)
	_walk(Vector3.ZERO, 0.1, 0.0)
	assert_signal_emitted(line, "found")
	assert_eq(line.with_you(), 1)


func test_a_pressed_pony_never_moves_again() -> void:
	_press(100.0, 0.5)
	you = Vector3(0, 0, 7)
	line.start(you)
	var a := _pony(you)
	_walk(Vector3.ZERO, 0.6, 0.0)
	assert_eq(line.with_you(), 0)
	var where := a.global_position
	_walk(Vector3.BACK, 2.0, 3.0)
	assert_eq(a.global_position, where)


## She walks when you walk, in every frame: no step, stop, step (clip watch, 2026-12-31).
func test_behind_you_she_does_not_stop_between_two_marks() -> void:
	var a := _pony(Vector3(0, 0, -1))
	_walk(Vector3.BACK, 6.0, 1.5)
	var stood := 0
	for i in 60:
		var was := a.global_position
		_walk(Vector3.BACK, DT * 1.01, 1.5)
		stood += int(a.global_position.distance_to(was) < 0.01)
	assert_eq(stood, 0)
