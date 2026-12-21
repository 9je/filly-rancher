extends "res://char_games/char_game.gd"
## LOTUS: spa, towels. She hands you a tall stack of towels (E) and the stepping stones light
## the way to the spa bench. Carry it along the stones without stepping off: off the path and
## the stack topples (back to her for a fresh one). Set it on the bench (E).

const OFF := 2.4
const TAKE := 2.4
const SET_DOWN := 1.8

var path: Array = []
var stones: Array = []
var bench := Vector3.ZERO
var towels: Array = []
var held := false
var off := OFF
var _set := false
var _wp := 0
var on_path := false



func _init() -> void:
	# Her show can run again when you ask her (E beside her mid-game; char_game.gd G1).
	replayable = true

func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	timeout = 30.0
	show_seconds = 3.0
	var c := arena(9.0)
	pony_to(c, 3.5)
	var to0 := player.global_position - c
	to0.y = 0.0
	to0 = to0.normalized() if to0.length_squared() > 0.01 else Vector3.BACK
	# A winding path from her side to the bench, about 14 m: every stretch clear of trees and
	# houses (and the bench on open ground), else the whole path turns to another bearing.
	for k in 16:
		var ang := 0.4 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0)
		var side := to0.cross(Vector3.UP).normalized().rotated(Vector3.UP, ang)
		var to := side.cross(Vector3.DOWN).normalized()
		var start := c + side * 1.5
		path = [start, start + side * 4.0 + to * 2.5, start + side * 6.5 - to * 2.0, start + side * 11.0 + to * 0.5, start + side * 14.0]
		for i in path.size():
			path[i] = on_ground(path[i])
		var ok := is_open(path[path.size() - 1], 1.2)
		for i in path.size() - 1:
			ok = ok and open_line(path[i], path[i + 1])
		if ok:
			break
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var n := int(a.distance_to(b) / 1.1)
		for k in n:
			var p := a.lerp(b, float(k) / float(n))
			stones.append(prop(&"cylinder", Vector3(0.7, 0.06, 0.7), Color(0.85, 0.82, 0.75), p + Vector3(0, 0.03, 0), 0.0))
	bench = path[path.size() - 1]
	prop(&"box", Vector3(1.6, 0.45, 0.6), Color(0.6, 0.85, 0.8), bench + Vector3(0, 0.22, 0))
	var colors := [Color(1, 1, 1), Color(0.75, 0.95, 0.9), Color(1.0, 0.85, 0.9), Color(1, 1, 1)]
	for k in 4:
		towels.append(prop(&"box", Vector3(0.6, 0.16, 0.45), colors[k], Vector3.ZERO))
	_stack_on_her()


func _stack_on_her() -> void:
	held = false
	for k in towels.size():
		(towels[k] as Node3D).global_position = pony.global_position + Vector3(0, 1.45 + 0.17 * k, 0) + (path[0] - pony.global_position).normalized() * 0.6
		(towels[k] as Node3D).rotation = Vector3.ZERO


func _stone_fx(lit: int) -> void:
	for i in stones.size():
		var m := (stones[i] as MeshInstance3D).material_override as StandardMaterial3D
		m.emission_enabled = i <= lit
		m.emission = Color(0.6, 1.0, 0.9)
		m.emission_energy_multiplier = 1.2


func demo(_d: float, st: float) -> void:
	if st < 0.05:
		say("Towels, please! Careful!")
		pony_face(path[1])
	# The stones light up one by one to the bench.
	_stone_fx(int(st / 2.6 * stones.size()))


func start_play() -> void:
	_stone_fx(stones.size())


## Flat distance from `p` to the path.
func _off_path(p: Vector3) -> float:
	var best := INF
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var ap := Vector2(p.x - a.x, p.z - a.z)
		var u := clampf(ap.dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		best = minf(best, (ap - ab * u).length())
	return best


func step(_delta: float, _dist: float) -> void:
	if not held:
		return
	var sway := sin(play_t * 4.0) * 0.04
	for k in towels.size():
		var tw := towels[k] as Node3D
		tw.global_position = player.global_position + Vector3(sway * k, 1.6 + 0.17 * k, 0)
	# Only once you are on the stones does stepping off count.
	if not on_path:
		on_path = _off_path(player.global_position) <= off * 0.6
		return
	if _off_path(player.global_position) > off:
		# Off the stones: the stack topples.
		for k in towels.size():
			var tw := towels[k] as Node3D
			tw.global_position = on_ground(player.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))) + Vector3(0, 0.1, 0)
			tw.rotation = Vector3(0, randf() * TAU, randf_range(-0.6, 0.6))
		pony_act(&"sad")
		if misses < 2:
			say("Oh no, the towels!")
		fail()


func can_act() -> bool:
	if not held:
		return flat(player.global_position, pony.global_position) <= TAKE
	return flat(player.global_position, bench) <= SET_DOWN


func act() -> void:
	if not held:
		held = true
		on_path = false
		_wp = 0
		sound(&"forage_pick", player.global_position)
		return
	held = false
	for k in towels.size():
		(towels[k] as Node3D).global_position = bench + Vector3(0, 0.55 + 0.17 * k, 0)
	pony_face(bench)
	say("Perfect! So fluffy!")
	win()


func reset_round() -> void:
	# A fresh stack waits with her (the dropped one is swept up).
	_stack_on_her()


func make_easier() -> void:
	off = OFF * 1.6  # 3.8 m


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play":
		return {"to": Vector3.INF}
	if not held:
		_wp = 0
		return {"to": pony.global_position, "act": can_act()}
	if not want_win and on_path:
		# Wrong: a shortcut straight across the grass to the bench.
		return {"to": bench + (pony.global_position - bench).cross(Vector3.UP).normalized() * 6.0}
	if _wp < path.size() and flat(player.global_position, path[_wp]) < 0.5:
		_wp += 1
	var target: Vector3 = path[mini(_wp, path.size() - 1)]
	return {"to": target, "act": can_act(), "look": bench}
