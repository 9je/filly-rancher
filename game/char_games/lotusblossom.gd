extends "res://char_games/char_game.gd"
## LOTUS: spa, towels. She hands you a tall stack of towels (E) and the stepping stones light
## the way to the spa bench. Carry it along the stones without stepping off: off the path and
## the stack topples (back to her for a fresh one). Halfway a gust has the top three off it: up they
## go, and float down one after another onto the stones ahead, each over its own ring. Be under them
## and they drop back on the pile (one on the grass you can still walk over and pick up). Then set
## it on the bench (E). Then back to her for the warm ones, twice the stack, and the gust has five of those, off the
## stones to either side as well.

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
## Which trip: 0, then the big one. Those already folded on the bench.
var trip := 0
const TRIPS := 2
const PILE: Array[Color] = [Color(0.98, 0.98, 1.0), Color(0.6, 0.9, 0.86), Color(1.0, 0.75, 0.86), Color(0.98, 0.98, 1.0)]
var off := OFF
var _set := false
var _wp := 0
var on_path := false
## The ones the wind took: {"k" which towel, "from", "to", "t", "hold", "ring", "down"}
var loose: Array[Dictionary] = []
var blown := false
var caught := 0
const FALL := 1.9



func _init() -> void:
	# Her show can run again when you ask her (E beside her mid-game; char_game.gd G1).
	replayable = true

func arena_size() -> float:
	return 9.0


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	elif not seen_done and _find_rig() != null:
		show_from()
	super(delta, dist)


func _setup() -> void:
	timeout = 42.0
	show_seconds = 3.0
	var c := arena(arena_size())
	pony_to(c, 3.5)
	_home = c
	var to0 := player.global_position - c
	to0.y = 0.0
	to0 = to0.normalized() if to0.length_squared() > 0.01 else Vector3.BACK
	# A winding path from her side to the bench, about 14 m: every stretch clear of trees and
	# houses (and the bench on open ground), else the whole path turns to another bearing.
	var most := -INF
	var chosen: Array = []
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
		# The one with the most of it out from under the trees.
		var v := 0.0 if ok else -30.0
		for j in 11:
			v -= 1.0 if under_tree(path_at(0.1 * j), 2.6) else 0.0
		v -= 0.1 * absf(ang)
		if v > most:
			most = v
			chosen = path
	path = chosen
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
	_fresh(4)


func _fresh(n: int) -> void:
	towels.clear()
	for k in n:
		var tl := model(&"towel", pony.global_position + Vector3(0, BACK, 0))
		tint(tl, PILE[k % PILE.size()])
		towels.append(tl)
	_stack_on_her()


func _stack_on_her() -> void:
	held = false
	for l in loose:
		(l["ring"] as Node3D).queue_free()
	loose.clear()
	blown = false
	caught = 0
	_carry(pony, 0.0)


## The stack ON somepony's back, turned with her (playtest 2026-12-21 N22, "floating cube by
## Lotus": it hung in the air half a metre in front of her nose, and stayed there when she moved).
func _carry(who: Node3D, sway: float) -> void:
	var f := way_of(who)
	var up := 0
	for k in towels.size():
		if _is_loose(k):
			continue
		var tw := towels[k] as Node3D
		tw.global_basis = Basis.looking_at(f.cross(Vector3.UP), Vector3.UP)
		tw.global_position = who.global_position + f * -0.12 + Vector3(0, BACK + 0.1 + 0.165 * up, 0) \
			+ f.cross(Vector3.UP) * sway * up
		up += 1


func _is_loose(k: int) -> bool:
	for l in loose:
		if int(l["k"]) == k:
			return true
	return false


## Whoosh: the top three, up and along to the stones ahead.
func _blow() -> void:
	blown = true
	scene_cue(&"whoosh_by", -4.0, 1.0)
	pony_act(&"startle")
	show_mood(&"oh", 2.0)
	var n := 3 if trip == 0 else 5
	for i in n:
		var u := lerpf(0.54, 0.9, float(i) / (n - 1))
		var at := path_at(u)
		if trip > 0:
			# To one side of the stones, then the other.
			var wide := at + dir_side() * (2.6 if i % 2 == 0 else -2.6)
			if is_open(wide, 0.8) and open_line(at, wide):
				at = on_ground(wide)
		var cue := ground_cue(at, LIT, 1.0, 2.4)
		loose.append({"k": towels.size() - 1 - i, "from": (towels[towels.size() - 1 - i] as Node3D).global_position,
			"to": at, "t": 0.0, "hold": (1.15 if trip == 0 else 0.95) * i, "ring": cue, "down": false})
	puff(player.global_position + Vector3(0, 1.6, 0), 1.6, Color(1, 1, 1, 0.8))


## A place along the stones, 0 at her end, 1 at the bench.
func path_at(u: float) -> Vector3:
	var all := 0.0
	for i in path.size() - 1:
		all += (path[i] as Vector3).distance_to(path[i + 1])
	var left := all * u
	for i in path.size() - 1:
		var d := (path[i] as Vector3).distance_to(path[i + 1])
		if left <= d:
			return on_ground((path[i] as Vector3).lerp(path[i + 1], left / d))
		left -= d
	return path[path.size() - 1]


func _floating(delta: float) -> void:
	for l in loose.duplicate():
		l["t"] = float(l["t"]) + delta
		var tw := towels[int(l["k"])] as Node3D
		var to: Vector3 = l["to"]
		var k := clampf(float(l["t"]) / (FALL + float(l["hold"])), 0.0, 1.0)
		if not l["down"]:
			# Up, along, and swinging down like a leaf.
			var flat_at := (l["from"] as Vector3).lerp(to, smoothstep(0.0, 0.45, k))
			var high := lerpf((l["from"] as Vector3).y, to.y + 4.6, smoothstep(0.0, 0.3, k)) if k < 0.3 \
				else lerpf(to.y + 4.6, to.y + 0.12, (k - 0.3) / 0.7)
			var side := dir_side() * sin(k * 14.0) * 0.5 * (1.0 - k)
			tw.global_position = Vector3(flat_at.x, high, flat_at.z) + side
			tw.rotation = Vector3(0, k * 5.0, sin(k * 14.0) * 0.5 * (1.0 - k))
			l["down"] = k >= 1.0
		var by := flat(player.global_position, to)
		if by < 1.25 and k > 0.45 and tw.global_position.y < player.global_position.y + 2.2:
			(l["ring"] as Node3D).queue_free()
			loose.erase(l)
			caught += 1
			sound(StringName("dig_gem_%d" % mini(caught * 2 + 1, 9)), to)
			burst(to + Vector3(0, 1.4, 0), LIT, 8, 0.0)


func dir_side() -> Vector3:
	return ((path[path.size() - 1] as Vector3) - (path[0] as Vector3)).normalized().cross(Vector3.UP)


func _stone_fx(lit: int) -> void:
	for i in stones.size():
		tint(stones[i], LIT if i <= lit else STONE, 0.3 if i <= lit else 0.0)


var _home := Vector3.ZERO


func _show_mid() -> Vector3:
	return path_at(0.22) + Vector3(0, 0.6, 0)


## The path and her at the start of it: from out in the open (it stood in a crown).
func show_from() -> Vector3:
	var mid := _show_mid()
	var pts: Array[Vector3] = [_home + Vector3(0, 1.2, 0), _home + Vector3(0, 1.2, 0), _home + Vector3(0, 0.6, 0)]
	for u: float in [0.0, 0.25, 0.5, 0.7]:
		pts.append(path_at(u) + Vector3(0, 0.6, 0))
	var back := ((player.global_position - mid) * Vector3(1, 0, 1)).normalized()
	return seen_from(mid, back, pts, [8.0, 10.5], [2.4, 4.0, 6.5], [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI])


func demo_focus() -> Vector3:
	return super() if show_from() == Vector3.INF else _show_mid()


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


func step(delta: float, _dist: float) -> void:
	if not held:
		_carry(pony, 0.0)
		return
	var sway := sin(play_t * 4.0) * 0.04
	_carry(player, sway)
	# Only once you are on the stones does stepping off count.
	if not on_path:
		on_path = _off_path(player.global_position) <= off * 0.6
		return
	if not blown and flat(player.global_position, path_at(0.36)) < 1.6:
		_blow()
	_floating(delta)
	# (Off after a towel you may be; with the last one caught there is a moment to get back on them.)
	_back_t = 1.6 if not loose.is_empty() else maxf(0.0, _back_t - delta)
	if loose.is_empty() and _off_path(player.global_position) > off * (1.6 if _back_t > 0.0 else 1.0):
		# Off the stones: the stack topples.
		for k in towels.size():
			var tw := towels[k] as Node3D
			tw.global_position = on_ground(player.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))) + Vector3(0, 0.1, 0)
			tw.rotation = Vector3(0, randf() * TAU, randf_range(-0.6, 0.6))
		pony_act(&"sad")
		if misses < 2:
			say("Oh no, the towels!")
		fail()


var _back_t := 0.0


func can_act() -> bool:
	if not held:
		return flat(player.global_position, pony.global_position) <= TAKE
	return blown and loose.is_empty() and flat(player.global_position, bench) <= SET_DOWN


func act() -> void:
	if not held:
		held = true
		on_path = false
		_back_t = 0.0
		for d in get_children():
			if d.is_in_group(&"lotus_here"):
				d.queue_free()
		_wp = 0
		sound(&"forage_pick", player.global_position)
		return
	held = false
	var along := (bench - _home).normalized().cross(Vector3.UP) * (0.42 if trip == 0 else -0.42)
	for k in towels.size():
		var tw := towels[k] as Node3D
		tw.global_position = bench + along + Vector3(0, 0.64 + 0.165 * k, 0)
		tw.scale = Vector3(1.2, 0.7, 1.2)
		tw.create_tween().tween_property(tw, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	burst(bench + Vector3(0, 1.4, 0), LIT, 12, 0.05)
	sound(&"sparkle", bench)
	trip += 1
	if trip < TRIPS:
		pony_act(&"hop")
		say("Lovely! Now the warm ones!")
		_fresh(7)
		ground_cue(pony.global_position, LIT, 1.5, 2.2).add_to_group(&"lotus_here")
		return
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
	if not loose.is_empty():
		target = loose[0]["to"]
		_wp = path.size() - 1
	return {"to": target, "act": can_act(), "look": bench}
