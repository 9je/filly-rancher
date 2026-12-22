extends "res://char_games/char_game.gd"
## LOTUS: spa, towels. She hands you a tall stack of towels (E) and the stepping stones light
## the way to the spa bench. Carry it along the stones without stepping off: off the path and
## the stack topples (back to her for a fresh one). Set it on the bench (E).

const OFF := 2.4
const TAKE := 2.4
const SET_DOWN := 1.8

const STONE := Color(0.88, 0.85, 0.78)
const LIT := Color(0.66, 0.98, 0.9)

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
			var st := model(&"step_stone", p, 1.1)
			st.rotation.y = float(stones.size()) * 2.4
			tint(st, STONE)
			stones.append(st)
	bench = path[path.size() - 1]
	model(&"spa_bench", bench, 1.1, c - bench)
	var colors := [Color(0.98, 0.98, 1.0), Color(0.6, 0.9, 0.86), Color(1.0, 0.75, 0.86), Color(0.98, 0.98, 1.0)]
	for k in 4:
		var tl := model(&"towel", Vector3.ZERO)
		tint(tl, colors[k])
		towels.append(tl)
	_stack_on_her()


func _stack_on_her() -> void:
	held = false
	_carry(pony, 0.0)


## The stack ON somepony's back, turned with her (playtest 2026-12-21 N22, "floating cube by
## Lotus": it hung in the air half a metre in front of her nose, and stayed there when she moved).
func _carry(who: Node3D, sway: float) -> void:
	var f := way_of(who)
	for k in towels.size():
		var tw := towels[k] as Node3D
		tw.global_basis = Basis.looking_at(f.cross(Vector3.UP), Vector3.UP)
		tw.global_position = who.global_position + f * -0.12 + Vector3(0, BACK + 0.1 + 0.165 * k, 0) \
			+ f.cross(Vector3.UP) * sway * k


func _stone_fx(lit: int) -> void:
	for i in stones.size():
		tint(stones[i], LIT if i <= lit else STONE, 0.3 if i <= lit else 0.0)


func demo(_d: float, st: float) -> void:
	if st < 0.05:
		say("Towels, please! Careful!")
		pony_face(path[1])
	_carry(pony, 0.0)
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
		_carry(pony, 0.0)
		return
	var sway := sin(play_t * 4.0) * 0.04
	_carry(player, sway)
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
		(towels[k] as Node3D).global_position = bench + Vector3(0, 0.64 + 0.165 * k, 0)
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
