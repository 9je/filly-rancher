extends "res://char_games/char_game.gd"
## PINKIE PIE: pops up everywhere, and nowhere she could fit.
##   1. PEEK-A-BOO: her head comes out of a barrel, a bush, a present, and the last time out of something she cannot
##      possibly be in (a teapot, a pail, a present the size of a cupcake tin). Reach her and press E before she ducks.
##   2. ALL OF THEM AT ONCE: every one jumps and rattles, and only one holds a Pinkie: it leaks confetti and hops the
##      highest. Open a wrong one and somebody else was in there.
##   3. THE THREE CUPS: they line up, she ducks into one while you watch, and round they go. Which? The second time
##      they go faster, and the one you know she is in is empty. So are the others. It is very quiet. And up you go,
##      sitting on her head.
##   4. THE PARTY CANNON: E, and you are in it; the ring of light swings to and fro past the cake. E again and she
##      fires you. Hit the cake; and who comes up out of what is left of it?
## THE SHOW (Griffon the Brush Off/Gallery, looked at 2026-12-25): Rainbow Dash hides from her. A cloud, the crown of an
## apple tree, a hole in a bush, the far side of a pond: each time Pinkie is there first, pink and beaming, chin on the
## edge of it. In the bush (gallery 62 and 64) Dash looks left, looks right, and rises: she is sitting on Pinkie's
## head. At the pond Pinkie comes up out of the water behind her with only her head showing. So: only her head shows,
## always over the edge of something, and always with the same open grin.
## (2026-12-22: it was the peek-a-boo and no more. 2026-12-25: her head comes out of the things and she no longer
## stands beside them; the cups, the head and the cake are new.)

const LookHere := preload("res://world/look_here.gd")
const Kit := preload("res://systems/game_kit.gd")
const CrittersScript := preload("res://encounters/critters.gd")
const TAGS := 3
const FINDS := 3
## What she leaves you over the run to her (N55): she used to stay out 3.2 s wherever she was
## and go round her three props in order, so you could wait at the next one and never move.
const RUN := 5.2
const LEEWAY := 1.5
const DOWN_TIME := 0.8
## The next one rustles this long before she is out of it: somewhere to be off to, and to look at (2026-12-25: she came
## up behind you, and the run to her began with looking for her).
const RUSTLE := 0.6
var _next := -1
const TAG := 2.3
const FLY := 1.25
const RANGE := 9.5
const SWING := 0.62

## One of these by turn: what she comes out of last. [prop, size, how high its edge is]
const TINY := [[&"tw_teapot", 1.05, 0.5], [&"aj_pail", 1.25, 0.42], [&"present", 0.42, 0.42]]
static var ask_seed := -1
var turn := 0
var rng := RandomNumberGenerator.new()
var spots: Array = []
var things: Array[Node3D] = []
var sizes: Array[float] = []
var at := 0
var up := false
var up_t := 0.0
var down_t := 0.0
var hits := 0
var found := 0
var up_time := 3.0
var leeway := LEEWAY
var need := TAGS
var finds := FINDS
## peek, shake, cups, under, cannon
var stage: StringName = &"peek"
var shake_t := -1.0
var shake_len := 3.2
var _shake_run := 0.0
var _shown := 0
var base := Vector3.ZERO

var cannon: Node3D
var barrel: Node3D
var cake: Node3D
var ring: Decal
var cannon_at := Vector3.ZERO
var cannon_way := Vector3.FORWARD
var aim_t := 0.0
var aim_rate := 1.5
var hit_r := 1.7
## roll (it comes in), wait (get in), aim, fly, splat
var shot: StringName = &"roll"
var shot_t := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO

var _set := false


func _init() -> void:
	# Her show can run again when you ask her (E beside her mid-game; char_game.gd G1).
	replayable = true


func arena_size() -> float:
	return 7.2



## Every sound she will want, read one a frame at the start: the first of a kind used to stop the picture.
const HER_SOUNDS: Array[StringName] = [&"pinkie_boing", &"pop_up", &"pinkie_giggle", &"hush", &"whoosh_by", &"rock_plonk", &"cluck", &"party_horn", &"party_pop", &"rump_thud", &"mud"]

var _jobs: Array[Callable] = []


## Set up on the first frame, once everything is in the tree (positions are real then).
func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
		for id in HER_SOUNDS:
			_jobs.append(SceneSound.stream.bind(id))
	elif not _jobs.is_empty():
		(_jobs.pop_front() as Callable).call()
	super(delta, dist)
	if not done:
		_heads(delta)


func _setup() -> void:
	turn = ask_seed if ask_seed >= 0 else randi() % 1000
	rng.seed = 7 + turn
	fly = Kit.Flight.new(pony, false)
	var sk := Kit.skeleton_of(pony)
	_tail = sk.find_child("Tail", true, false) as Node3D if sk != null else null
	timeout = 32.0
	show_seconds = 3.8
	leeway = by_tier(LEEWAY, 1.1, 0.8)
	need = by_tier(TAGS, 3, 4)
	finds = by_tier(FINDS, 3, 3)
	shake_len = by_tier(3.2, 2.6, 2.1)
	aim_rate = by_tier(1.35, 1.7, 2.1)
	base = arena(arena_size())
	# A cider barrel, a bush, a party present: any of them could hold a Pinkie.
	for k in 3:
		var a := PI * 0.5 + TAU * float(k) / 3.0
		a += [0.0, 0.5, -0.5][turn % 3]
		var p := open_spot(base + Vector3(cos(a), 0, sin(a)) * 5.5, 1.6, 3.0)
		var n: Node3D
		match k:
			0:
				n = model(&"barrel", p, 1.05)
			1:
				n = model(&"wild_bush", p, 1.1)
			_:
				n = model(&"present", p, 1.0, player.global_position - p)
				tint(n, Color(1.0, 0.55, 0.78))
		things.append(n)
		sizes.append(n.scale.x)
		spots.append(p)
		rims.append([1.16, 1.12, 1.08][k])
		solid(n, 0.75)  # (You stood inside the present. Only while they stand still: see step().)
		_peek_boxes.append(get_child(-1))
		LookHere.give_way(self, get_child(-1))
	# And the one she cannot be in.
	var t0: Array = TINY[turn % TINY.size()]
	var tp := open_spot(base + Vector3(1.6, 0, 0).rotated(Vector3.UP, turn * 1.9), 0.8, 3.0)
	var tiny := model(t0[0], tp, t0[1], player.global_position - tp)
	if t0[0] == &"present":
		tint(tiny, Color(0.45, 0.8, 1.0))
	things.append(tiny)
	sizes.append(tiny.scale.x)
	spots.append(tp)
	rims.append(t0[2])


# --- only her head ------------------------------------------------------------------------

var fly: Kit.Flight
var _tail: Node3D
## How high the edge of each is.
var rims: Array[float] = []
## Which she is in (-1: none, she is on her own legs), or where: anywhere at all can have a Pinkie in it.
var _in := -1
var _in_at := Vector3.ZERO
var _in_rim := 0.0
## 0 down inside, 1 her chin on the edge.
var _h := 0.0
var _h_t := 0.0
var _out := false
## Her neck comes out of her shoulders this high, and this far before her middle.
const NECK := 1.0
const FORE := 0.3


## Into it, wherever she was; nobody sees how.
func _get_in(k: int, where := Vector3.INF, rim := 0.0) -> void:
	_in = k
	_in_at = spots[k] if k < spots.size() else where
	_in_rim = rims[k] if k < spots.size() else rim
	_h = 0.0
	_out = false
	pony.visible = false
	fly.hold(&"idle")
	if _tail != null:
		_tail.visible = false


## Boing.
func _spring() -> void:
	_out = true
	_h_t = 0.0


func _duck() -> void:
	_out = false


## On her own four hooves again, at `at`.
func _get_out(at: Vector3) -> void:
	_in = -1
	if _tail != null:
		_tail.visible = true
	pony.global_position = at
	fly.let_go(at.y)
	pony.visible = true


func _heads(delta: float) -> void:
	if _in < 0:
		return
	_h_t += delta
	if _out:
		# A jack in the box: too high, too low, there.
		_h = 1.0 - exp(-6.0 * _h_t) * cos(15.0 * _h_t)
	else:
		_h = move_toward(_h, 0.0, delta * 7.0)
	pony.visible = _h > 0.03
	var to := (player.global_position - _in_at) * Vector3(1, 0, 1)
	var way := to.normalized() if to.length() > 0.3 else Vector3.BACK
	if stage == &"cannon":
		way = -cannon_way
	var lift := _in_rim - NECK - (1.0 - _h) * 1.2 + 0.03 * sin(t * 7.0) * _h
	if _in < things.size() and _in < 3:
		lift += things[_in].global_position.y - (spots[_in] as Vector3).y
	# (In a wide one she has room for the rest of her; in a small one the rest of her is nobody's business.)
	var back := 0.08 if _in < 3 else FORE
	fly.put(_in_at - way * back + Vector3(0, lift, 0), atan2(-way.x, -way.z), 0.0, 0.07 * sin(t * 5.0) * _h)


func demo(_d: float, st: float) -> void:
	if _shown == 0:
		_shown = 1
		pony_act(&"hop")
		say("Peek-a-boo! Tag me!")
		# To the nearest of them...
		for k in 3:
			if flat(pony.global_position, spots[k]) < flat(pony.global_position, spots[at]):
				at = k
		var p: Vector3 = spots[at]
		pony_to(p + ((pony.global_position - p) * Vector3(1, 0, 1)).normalized() * 0.9, 6.0)
	elif _shown == 1 and st >= 1.5:
		# ...in...
		_shown = 2
		puff(pony.global_position + Vector3(0, 0.8, 0), 2.0, Color(1.0, 0.8, 0.9, 0.9))
		_squash(at)
		up_t = 1.0
		at = _next_spot()
		_get_in(at)
	elif _shown == 2 and st >= 2.3:
		# ...and out of another one altogether.
		_shown = 3
		_pop(at)
		up = false


func demo_reset() -> void:
	_shown = 0


func demo_focus() -> Vector3:
	if not _set:
		return super()
	return (spots[at] if _shown == 2 else pony.global_position) + Vector3(0, 1.0, 0)


## (Not while there is no Pinkie to ask.)
func can_ask() -> bool:
	return super() and stage == &"peek" and up


func start_play() -> void:
	up = false
	_pop(_next_spot())
	_here = ground_cue(spots[at], Color(1.0, 0.85, 0.3), 1.5)
	LookHere.at(self, spots[at])


## Under the first one she comes out of: her head was not in the picture, and "her" was nopony (2026-12-31).
var _here: Node3D


## Never where she just was, nor beside you: one of the far ones, picked at random.
func _next_spot() -> int:
	var far: Array[int] = []
	var best := 0
	# (The last of the peeks is out of the one she cannot be in.)
	if stage == &"peek" and phase == &"play" and hits == need - 1:
		return 3
	for k in 3:
		if k == at and up_t > 0.0:
			continue
		var d := flat(player.global_position, spots[k])
		if d > 5.0:
			far.append(k)
		if d > flat(player.global_position, spots[best]):
			best = k
	return far[randi() % far.size()] if not far.is_empty() else best


func _boing(pitch := 1.0) -> void:
	scene_cue(&"pinkie_boing", -4.0, pitch)


func _pop(k: int) -> void:
	at = k
	_next = -1
	var p: Vector3 = spots[at]
	var out := p
	_get_in(k)
	_spring()
	show_mood(&"grin", 4.0)
	_confetti(out + Vector3(0, 1.0 + rims[k], 0), 14)
	_squash(k)
	if k == 3 and misses < 4:
		say("Room for one more!")
	_boing()
	up = true
	up_t = 0.0
	# The run to her, and a little over; a little less over each time you get her.
	up_time = maxf(flat(player.global_position, out) - TAG, 0.0) / RUN + 0.35 + leeway * (1.0 - 0.12 * hits) + turn_secs(out)


func _rustle(k: int) -> void:
	var n := things[k]
	var tw := n.create_tween()
	for i in 6:
		tw.tween_property(n, "rotation:z", 0.14 if i % 2 == 0 else -0.14, 0.07)
	tw.tween_property(n, "rotation:z", 0.0, 0.07)
	_confetti((spots[k] as Vector3) + Vector3(0, 1.2, 0), 4, 0.7)
	scene_cue(&"pop_up", -9.0, 1.3)


func _squash(k: int) -> void:
	var n := things[k]
	var s := sizes[k]
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(s * 1.2, s * 0.7, s * 1.2), 0.07)
	tw.tween_property(n, "scale", Vector3.ONE * s, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _confetti(p: Vector3, n: int, wide := 1.2) -> void:
	for i in n:
		# (Seven a frame: the cake with its cherries, its puffs and all twenty of these in one was 38 ms.)
		if i % 7 == 6:
			await get_tree().process_frame
			while is_inside_tree() and get_tree().paused:
				await get_tree().process_frame
		# (A dozen colors, so that each is mixed once: tint_alike().)
		var c := Color.from_hsv((randi() % 12) / 12.0, 0.7, 1.0)
		var bit := model(&"confetti", p, 1.1)
		tint(bit, c, 0.2)
		bit.rotation = Vector3(randf(), randf(), randf()) * TAU
		var tw := bit.create_tween()
		tw.tween_property(bit, "global_position", p + Vector3(randf_range(-wide, wide), randf_range(0.3, 1.4), randf_range(-wide, wide)), 0.6)
		tw.tween_property(bit, "global_position:y", p.y - 1.2, 0.8)
		tw.parallel().tween_property(bit, "rotation:x", bit.rotation.x + 7.0, 0.8)
		tw.tween_callback(bit.queue_free)


var _peek_boxes: Array[Node] = []


func step(delta: float, _dist: float) -> void:
	if stage != &"peek" and not _peek_boxes.is_empty():
		for b in _peek_boxes.filter(is_instance_valid):
			b.queue_free()
		_peek_boxes.clear()
	match stage:
		&"peek":
			if is_instance_valid(_here):
				_here.visible = up and hits == 0
				_here.global_position = on_ground(spots[at])
			if up:
				up_t += delta
				if up_t >= up_time:
					# Ducked before you got her.
					up = false
					_duck()
					fail()
			else:
				down_t -= delta
				if _next < 0 and down_t <= RUSTLE:
					_next = _next_spot()
					_rustle(_next)
				if down_t <= 0.0:
					_pop(_next)
		&"shake":
			_shake(delta)
		&"cups":
			_cups(delta)
		&"under":
			_under(delta)
		&"cannon":
			_cannon(delta)


func can_act() -> bool:
	match stage:
		&"peek":
			return up and flat(player.global_position, spots[at]) <= TAG
		&"shake":
			return shake_t > 0.5 and _nearest() >= 0
		&"cups":
			return cup == &"pick" and cup_t > 0.15 and _nearest() >= 0
		&"under":
			return false
	return shot == &"aim" and shot_t > 0.25 or shot == &"wait" and flat(player.global_position, cannon_at) < 2.4


func act() -> void:
	match stage:
		&"peek":
			hits += 1
			up = false
			sound(&"sparkle")
			say("You found me!" if hits == 1 else "Hee! You're good!")
			_confetti((spots[at] as Vector3) + Vector3(0, rims[at] + 0.8, 0), 12, 1.6)
			_duck()
			_squash(at)
			down_t = DOWN_TIME
			if hits >= need:
				stage = &"shake"
				shake_t = -0.9
				down_t = 0.0
				# The small one has had its turn.
				var small := things[3]
				small.create_tween().tween_property(small, "scale", Vector3.ONE * 0.01, 0.3).set_delay(0.5)
		&"shake":
			_open(_nearest())
		&"cups":
			_pick(_nearest())
		&"cannon":
			if shot == &"wait":
				shot = &"aim"
				shot_t = 0.0
				aim_t = 0.0
				_boing(1.4)
			else:
				_fire()


# --- all three at once --------------------------------------------------------------------

func _nearest() -> int:
	var best := -1
	for k in 3:
		var d := flat(player.global_position, spots[k])
		if d < 2.2 and (best < 0 or d < flat(player.global_position, spots[best])):
			best = k
	return best


func _shake(delta: float) -> void:
	var was := shake_t
	shake_t += delta
	if shake_t < 0.0:
		return
	if was < 0.0:
		at = _next_spot()
		_get_in(at)
		_shake_run = flat(player.global_position, spots[at]) / RUN + turn_secs(spots[at])
		_boing(0.8)
	for k in 3:
		var n := things[k]
		var real := k == at
		# Hers goes up higher, and cannot keep it in.
		var beat := absf(sin(shake_t * (7.0 if real else 5.6) + k * 1.3))
		n.global_position = (spots[k] as Vector3) + Vector3(0, beat * (0.55 if real else 0.2), 0)
		n.rotation.z = 0.16 * sin(shake_t * 17.0 + k)
		if real and int(shake_t / 0.32) != int(was / 0.32):
			_confetti(n.global_position + Vector3(0, 1.2, 0), 2, 0.8)
		elif int(shake_t / 0.45) != int(was / 0.45):
			puff(spots[k] + Vector3(0, 0.15, 0), 0.7, Color(0.85, 0.95, 0.7, 0.6), 0.2, 0.5)
	if shake_t >= shake_len + _shake_run:
		# Too long about it: she pops out, blows a raspberry, and in again.
		_settle()
		fail()


func _settle() -> void:
	for k in 3:
		things[k].global_position = spots[k]
		things[k].rotation.z = 0.0
	shake_t = -1.0


func _open(k: int) -> void:
	if k < 0:
		return
	_settle()
	_squash(k)
	_boing(1.2)
	var p: Vector3 = spots[k]
	if k != at:
		_somebody_else(p)
		fail()
		return
	found += 1
	sound(&"sparkle", p)
	_confetti(p + Vector3(0, 1.3, 0), 16, 1.8)
	_spring()
	pony_act(&"laugh")
	stage = &"cups"
	_cup(&"found")


# --- the three cups -----------------------------------------------------------------------

## found (there she is), line (they hop into a row), show (watch: this one), swap, pick, wrong, empty
var cup: StringName = &""
var cup_t := 0.0
var round_n := 0
var _row: Array[Vector3] = []
var _row_mid := Vector3.ZERO
var _row_way := Vector3.BACK
var _was: Array[Vector3] = []
var _swaps := 0
var _pair := Vector2i(0, 1)
var _turn_way := 1.0
var swap_len := 0.8
const APART := 2.3


func _cup(to: StringName) -> void:
	cup = to
	cup_t = 0.0


## Three in a row across the way you look at them, on the clearest bit of her yard.
func _lay_row() -> void:
	var from := ((player.global_position - base) * Vector3(1, 0, 1))
	from = from.normalized() if from.length() > 0.5 else Vector3.BACK
	var best := -99.0
	for i in 12:
		var way := from.rotated(Vector3.UP, TAU * i / 12.0)
		var side := way.cross(Vector3.UP)
		for back: float in [2.2, 0.6]:
			var mid := base - way * back
			var n := -absf(angle_difference(0.0, TAU * i / 12.0)) * 0.6
			for q: float in [-APART, 0.0, APART]:
				n += 2.0 if is_open(mid + side * q, 1.0) else -5.0
			n += 1.0 if is_open(mid + way * 4.0, 1.0) else 0.0
			if n > best:
				best = n
				_row_mid = on_ground(mid)
				_row_way = way
	var side := _row_way.cross(Vector3.UP)
	_row = [on_ground(_row_mid + side * -APART), _row_mid, on_ground(_row_mid + side * APART)]
	# Each to the nearest place, so that none goes through another.
	var order := [0, 1, 2]
	order.sort_custom(func(a: int, b: int) -> bool: return (spots[a] as Vector3).dot(side) < (spots[b] as Vector3).dot(side))
	var put: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	for i in 3:
		put[order[i]] = _row[i]
	_row = put


func _cups(delta: float) -> void:
	cup_t += delta
	match cup:
		&"found":
			if cup_t > 1.0 and cup_t - delta <= 1.0:
				_duck()
				_squash(at)
			if cup_t > 1.35:
				_in = -1
				pony.visible = false
				_was = [spots[0], spots[1], spots[2]]
				_lay_row()
				swap_len = by_tier(0.95, 0.8, 0.66)
				_cup(&"line")
				_boing(0.9)
		&"line":
			var k := clampf(cup_t / 0.9, 0.0, 1.0)
			_step_back(delta)
			for i in 3:
				spots[i] = _was[i].lerp(_row[i], k)
				things[i].global_position = (spots[i] as Vector3) + Vector3(0, absf(sin(k * PI * 3.0)) * 0.6, 0)
				things[i].rotation.z = 0.12 * sin(k * PI * 6.0)
			if k >= 1.0:
				for i in 3:
					things[i].rotation.z = 0.0
				at = rng.randi() % 3
				_get_in(at)
				_spring()
				_boing(1.2)
				_squash(at)
				say("Watch me veeery closely!" if round_n == 0 else "Now with extra WHEE!")
				show_mood(&"grin", 3.0)
				_cup(&"show")
		&"show":
			if cup_t > 1.5 and cup_t - delta <= 1.5:
				_duck()
				_squash(at)
			if cup_t > 1.95:
				_swaps = maxi(2, by_tier(2, 3, 4) + round_n * 2 - (1 if eased else 0))
				_next_swap()
		&"swap":
			var k := clampf(cup_t / (swap_len * (1.0 if round_n == 0 else 0.72)), 0.0, 1.0)
			var e := smoothstep(0.0, 1.0, k)
			var a := _was[_pair.x]
			var b := _was[_pair.y]
			var mid := (a + b) * 0.5
			# (The long way round each other: one passes before, one behind.)
			var half := (a - mid)
			for j in 2:
				var i: int = _pair.x if j == 0 else _pair.y
				var arm := (half if j == 0 else -half).rotated(Vector3.UP, PI * e * _turn_way)
				arm = arm - _row_way * arm.dot(_row_way) * (1.0 - 0.62)
				var q := mid + arm
				q.y = lerpf((a if j == 0 else b).y, (b if j == 0 else a).y, e)
				spots[i] = q
				things[i].global_position = q + Vector3(0, absf(sin(k * PI * 2.0)) * 0.22, 0)
				things[i].rotation.z = 0.13 * sin(k * TAU)
			if k >= 1.0:
				spots[_pair.x] = b
				spots[_pair.y] = a
				for i in 3:
					things[i].global_position = spots[i]
					things[i].rotation.z = 0.0
				_swaps -= 1
				if _swaps > 0:
					_next_swap()
				else:
					_in_at = spots[at]
					scene_cue(&"pinkie_giggle", -8.0)
					_cup(&"pick")
		&"pick":
			var k := _nearest()
			if _pickring == null:
				_pickring = ground_cue(spots[0], Color(1.0, 0.85, 0.35), 1.15, 2.0)
			_pickring.visible = k >= 0
			if k >= 0:
				_pickring.global_position = spots[k]
			for i in 3:
				things[i].rotation.z = 0.035 * sin(t * 8.0 + i * 2.0)
		&"wrong":
			if cup_t > 0.7 and cup_t - delta <= 0.7:
				# Here!
				_spring()
				_boing()
				_squash(at)
				show_mood(&"laugh", 1.6)
			if cup_t > 2.0:
				_duck()
			if cup_t > 2.3:
				fail()
		&"empty":
			if cup_t > 0.45 and cup_t - delta <= 0.45:
				scene_cue(&"hush", -3.0)
			if cup_t > 0.9 and cup_t - delta <= 0.9:
				for i in 3:
					if i != at:
						_topple(i, 0.25 * i)
			if cup_t > 1.9:
				stage = &"under"
				under_t = 0.0


var _pickring: Decal


## You are shooed back to where all three are seen: stood among them you were in front of the one to watch.
func _step_back(delta: float) -> void:
	var off := (player.global_position - _row_mid) * Vector3(1, 0, 1)
	var side := off - _row_way * off.dot(_row_way)
	var to := on_ground(_row_mid + _row_way * 3.9 + side.limit_length(0.8))
	if off.dot(_row_way) > 3.6 or not is_open(to, 0.5) or not open_line(player.global_position, to):
		return
	var p := player.global_position.move_toward(to, 6.0 * delta)
	p.y = ground(p.x, p.z) + 0.05
	player.global_position = p


func _next_swap() -> void:
	_was = [spots[0], spots[1], spots[2]]
	var last := _pair
	while _pair == last:
		var out := rng.randi() % 3
		_pair = Vector2i((out + 1) % 3, (out + 2) % 3)
	# Never twice without her in it: that would be nothing to watch.
	if _swaps % 2 == 0 and _pair.x != at and _pair.y != at:
		_pair = Vector2i(at, (at + 1) % 3)
	_turn_way = 1.0 if rng.randf() < 0.5 else -1.0
	scene_cue(&"whoosh_by", -14.0, 1.4)
	_cup(&"swap")


func _pick(k: int) -> void:
	if k < 0:
		return
	_pickring.visible = false
	_squash(k)
	_in_at = spots[at]
	if k != at:
		_somebody_else(spots[k])
		_cup(&"wrong")
		return
	found += 1
	if round_n == 0:
		round_n = 1
		sound(&"sparkle", spots[k])
		_confetti((spots[k] as Vector3) + Vector3(0, 1.3, 0), 16, 1.8)
		_spring()
		_boing(1.2)
		say("Ooh, you're GOOD.")
		pony_act(&"laugh")
		_cup(&"again")
		var tw := create_tween()
		tw.tween_interval(1.1)
		tw.tween_callback(func() -> void:
			if stage == &"cups" and not done:
				_duck()
				_squash(at)
				_was = [spots[0], spots[1], spots[2]]
				_row = [spots[0], spots[1], spots[2]]
				_cup(&"line"))
		return
	# Nobody.
	_in = -1
	pony.visible = false
	_topple(k, 0.0)
	_cup(&"empty")


## Over on its side, and nothing falls out.
func _topple(k: int, wait: float) -> void:
	var n := things[k]
	var tw := n.create_tween()
	if wait > 0.0:
		tw.tween_interval(wait)
	tw.tween_callback(func() -> void: scene_cue(&"rock_plonk", -10.0, 0.8))
	tw.tween_property(n, "rotation:z", 1.45, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(n, "global_position", (spots[k] as Vector3) + Vector3(0, 0.45, 0), 0.35)
	puff((spots[k] as Vector3) + Vector3(0, 0.6, 0), 1.2, Color(1, 1, 1, 0.7), 0.6, 0.7)


# --- hi again -----------------------------------------------------------------------------

## Looks left. Looks right. Goes up. (Griffon the Brush Off: Rainbow Dash, in the bush.)
var under_t := 0.0
var _seat_at := Vector3.ZERO
const RISE := 1.5
const TOP := 1.72


func _under(delta: float) -> void:
	var was := under_t
	under_t += delta
	if was <= 0.0:
		_seat_at = player.global_position
		_seat_at.y = ground(_seat_at.x, _seat_at.z)
	var yaw := atan2(-_row_way.x, -_row_way.z)
	# Left, right.
	var look := 0.0
	if under_t < RISE:
		look = 0.7 * sin(clampf(under_t / RISE, 0.0, 1.0) * TAU)
	var up_k := 0.0
	if under_t > RISE:
		var u := under_t - RISE
		up_k = clampf(1.0 - exp(-7.0 * u) * cos(11.0 * u), 0.0, 1.25)
	if was <= RISE and under_t > RISE:
		_in = -1
		fly.hold(&"idle")
		pony.visible = true
		show_mood(&"grin", 4.0)
		_boing(0.8)
		jolt(0.15)
		_confetti(_seat_at + Vector3(0, 0.6, 0), 14, 1.6)
		for i in 5:
			puff(_seat_at + Vector3(sin(i * 1.26), 0.1, cos(i * 1.26)) * 0.8, 1.0, Color(0.95, 0.88, 0.76, 0.8), 0.3, 0.6)
	if under_t > RISE:
		# (Her head is before her middle: you sit on her head.)
		fly.put(_seat_at - _row_way * 0.42 + Vector3(0, -2.0 * (1.0 - up_k), 0), yaw)
	if was <= RISE + 0.75 and under_t > RISE + 0.75:
		say("Hi again!")
		pony_act(&"talk")
	if under_t < RISE + 2.6:
		ride(_seat_at + Vector3(0, TOP * minf(up_k, 1.15), 0), true)
		ride_facing(yaw + look, 0.0, &"sit" if under_t > RISE else &"")
	elif riding:
		ride_end()
		player.global_position = on_ground(_seat_at + _row_way * 1.3) + Vector3(0, 0.05, 0)
		_get_out(_seat_at - _row_way * 0.42)
		if player.has_method("play_once"):
			player.call("play_once", &"hop")
		for k in 4:
			puff(things[k].global_position + Vector3(0, 0.5, 0), 1.6, Color(1.0, 0.85, 0.93, 0.85), 0.5, 0.6)
			things[k].visible = false
		_roll_in()


func play_shot() -> Array:
	var up_v := Vector3.UP
	# (With her under you, or beside the cake, you are half of the picture.)
	if stage == &"peek":
		# (The first only: where she goes next is for you to find.)
		return LookHere.opening(self, spots[at] + up_v * 0.6, 3.0) if hits == 0 else []
	shot_fades = not (stage == &"under" or stage == &"cannon" and shot == &"splat")
	match stage:
		&"cups":
			if cup in [&"line", &"show", &"swap"]:
				return [_row_mid + _row_way * 7.6 + up_v * 4.1, _row_mid + up_v * 0.6]
			if cup == &"empty" and cup_t > 0.7:
				return [_row_mid + _row_way * 7.4 + up_v * 2.4, _row_mid + up_v * 0.8]
		&"under":
			return [_seat_at + _row_way * (4.6 if under_t < RISE else 6.6) + _row_way.cross(up_v) * 1.6 + up_v * 1.6, _seat_at + up_v * (1.0 if under_t < RISE else 1.8)]
		&"cannon":
			if shot == &"splat":
				var c := cake.global_position
				return [c - cannon_way * 5.4 + cannon_way.cross(up_v) * 1.2 + up_v * 1.7, c + up_v * 1.1]
	return []


func _somebody_else(p: Vector3) -> void:
	var n: Node3D = CrittersScript.chicken(Color(0.93, 0.68, 0.3)) if misses % 2 == 0 else CrittersScript.bunny()
	add_child(n)
	n.scale = Vector3.ONE * 1.3
	n.global_position = p + Vector3(0, 0.6, 0)
	if misses % 2 == 0:
		scene_cue(&"cluck")
	var out := ((p - base) * Vector3(1, 0, 1)).normalized()
	n.look_at(n.global_position + out, Vector3.UP)
	var tw := n.create_tween()
	for i in 5:
		tw.tween_property(n, "global_position", on_ground(p + out * (0.9 * i + 0.45)) + Vector3(0, 0.7 if i == 0 else 0.35, 0), 0.14)
		tw.tween_property(n, "global_position", on_ground(p + out * 0.9 * (i + 1)), 0.14)
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(n.queue_free)


func reset_round() -> void:
	scene_cue(&"pinkie_giggle", -6.0)
	down_t = DOWN_TIME
	if stage == &"shake":
		shake_t = -0.8
	elif stage == &"cups":
		# The same again, from where they stand.
		_was = [spots[0], spots[1], spots[2]]
		_row = [spots[0], spots[1], spots[2]]
		_cup(&"line")


# --- the party cannon ---------------------------------------------------------------------

func _roll_in() -> void:
	stage = &"cannon"
	shot = &"roll"
	shot_t = 0.0
	# Where there is a straight clear shot: from one side of her yard across to the other.
	var best := -1
	var first := ((base - player.global_position) * Vector3(1, 0, 1)).normalized()
	if first == Vector3.ZERO:
		first = Vector3.FORWARD
	for k in 12:
		var d := first.rotated(Vector3.UP, TAU * k / 12.0)
		var a := base - d * 4.6
		var n := 0
		n += 2 if is_open(a, 1.3) else -6
		for s: float in [-SWING, 0.0, SWING]:
			var z := a + d.rotated(Vector3.UP, s) * RANGE
			n += 1 if is_open(z, 1.2) else (-6 if s == 0.0 else 0)
			n += 1 if open_line(a, z) else 0
		for p: Vector3 in spots:
			if flat(p, a) < 2.2:
				n -= 4
		n -= 1 if k in [5, 6, 7] else 0
		if n > best:
			best = n
			cannon_way = d
			cannon_at = on_ground(a)
	cannon = model(&"party_cannon", cannon_at - cannon_way * 5.0, 1.25, cannon_way)
	barrel = cannon.find_child("Barrel", true, false) as Node3D
	var to := on_ground(cannon_at + cannon_way * RANGE)
	cake = model(&"cake", to, 0.05)
	cake.create_tween().tween_property(cake, "scale", Vector3.ONE * 3.4, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ring = ground_cue(to, Color(1.0, 0.5, 0.75), 1.5, 2.6)
	ring.visible = false
	# She has it by the lip, and comes in with it backwards.
	pony.visible = true
	puff(pony.global_position + Vector3(0, 0.8, 0), 2.0, Color(1.0, 0.8, 0.9, 0.9))
	pony.global_position = _her_place() - cannon_way * 5.0 + Vector3(0, 0.05, 0)
	pony_to(_her_place(), 6.0)
	scene_cue(&"party_horn", -4.0)
	show_mood(&"grin", 3.0)


func _her_place() -> Vector3:
	return on_ground(cannon_at + cannon_way.cross(Vector3.UP) * 2.0 - cannon_way * 0.4)


func _aim() -> float:
	return SWING * sin(aim_t * aim_rate + 1.9)


func _cannon(delta: float) -> void:
	shot_t += delta
	match shot:
		&"roll":
			cannon.global_position = on_ground((cannon_at - cannon_way * 5.0).lerp(cannon_at, smoothstep(0.0, 1.0, minf(shot_t, 1.0))))
			if shot_t >= 1.0:
				shot = &"wait"
				shot_t = 0.0
				ring.visible = true
				pony_face(player.global_position)
		&"wait", &"aim":
			aim_t += delta
			var way := cannon_way.rotated(Vector3.UP, _aim())
			cannon.basis = Basis.looking_at(-way, Vector3.UP).scaled(Vector3.ONE * 1.25)
			barrel.rotation.x = -0.42
			var on_cake := absf(_aim()) * RANGE < hit_r
			ring.global_position = on_ground(cannon_at + way * RANGE)
			ring.modulate = Color(1.0, 0.85, 0.3) if on_cake else Color(1.0, 0.5, 0.75)
			if shot == &"aim":
				# (In up to the ears. The view is down the barrel.)
				ride(_mouth(way) - Vector3(0, 0.75, 0), true)
				var r := _find_rig()
				if r != null and r.has_method("frame_point"):
					r.call("frame_point", cake.global_position + Vector3(0, 0.6, 0), 0.1)
				pony_face(cake.global_position)
				if hopped_off() and shot_t > 0.4:
					ride_end()
					shot = &"wait"
			elif int(shot_t / 2.4) != int((shot_t - delta) / 2.4):
				# (In you get!)
				pony_act(&"hop")
				_boing(1.1)
				_confetti(_mouth(way), 5, 0.6)
		&"fly":
			var k := clampf(shot_t / FLY, 0.0, 1.0)
			ride(_from.lerp(_to, k) + Vector3(0, sin(k * PI) * 5.0, 0), true)
			set_flip(TAU * 2.0 * k)
			if int(shot_t / 0.06) != int((shot_t - delta) / 0.06):
				_confetti(player.global_position + Vector3(0, 0.6, 0), 1, 0.4)
			if k >= 1.0:
				set_flip(0.0)
				ride_end()
				_landed()
		&"splat":
			_in_the_cake(delta)


func _mouth(way: Vector3) -> Vector3:
	return cannon.global_position + way * 1.15 + Vector3(0, 1.5, 0)


func _fire() -> void:
	var way := cannon_way.rotated(Vector3.UP, _aim())
	shot = &"fly"
	shot_t = 0.0
	_from = player.global_position
	_to = on_ground(cannon_at + way * RANGE)
	ring.visible = false
	scene_cue(&"party_pop", 0.0)
	jolt(0.4)
	pony_act(&"rear")
	_confetti(_mouth(way), 14, 2.0)
	puff(_mouth(way), 2.6, Color(1.0, 0.85, 0.95, 0.9))
	# (It kicks.)
	var tw := cannon.create_tween()
	tw.tween_property(cannon, "global_position", on_ground(cannon_at - way * 0.8), 0.08)
	tw.tween_property(cannon, "global_position", cannon_at, 0.5).set_trans(Tween.TRANS_BACK)


func _landed() -> void:
	if flat(_to, cake.global_position) > hit_r:
		# Grass. She has to laugh.
		puff(_to + Vector3(0, 0.3, 0), 2.0, Color(0.8, 0.95, 0.6, 0.9))
		if player.has_method("stumble"):
			player.call("stumble", 1.0)
		scene_cue(&"rump_thud", -4.0)
		pony_act(&"laugh")
		shot = &"wait"
		shot_t = 0.0
		ring.visible = true
		misses += 1
		show_mood(&"laugh", 1.8)
		return
	shot = &"splat"
	shot_t = 0.0
	var c := cake.global_position
	# What is left of it.
	cake.create_tween().tween_property(cake, "scale", Vector3(3.5, 1.5, 3.5), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	jolt(0.5)
	scene_cue(&"party_pop", 2.0, 0.7)
	scene_cue(&"mud", -4.0, 1.2)
	for i in 14:
		var a := TAU * i / 14.0
		puff(c + Vector3(sin(a) * 0.8, 0.5 + 0.7 * (i % 3), cos(a) * 0.8), 1.7, [Color(1.0, 0.75, 0.87), Color(1.0, 0.98, 0.92), Color(1.0, 0.55, 0.75)][i % 3], 0.6, 0.8)
	for i in 10:
		var s := model([&"strawberry", &"cupcake"][i % 2], c + Vector3(0, 1.0, 0), [0.45, 1.3][i % 2])
		var out := on_ground(c + Vector3(sin(i * 0.63), 0, cos(i * 0.63)) * randf_range(2.0, 3.4))
		var tw := s.create_tween()
		tw.tween_property(s, "global_position", (c + out) * 0.5 + Vector3(0, 2.4, 0), 0.3).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "global_position", out + Vector3(0, 0.12, 0), 0.3).set_ease(Tween.EASE_IN)
	_confetti(c + Vector3(0, 1.4, 0), 20, 2.6)
	# (You sit where you stopped, and wear the cherry.)
	_from = on_ground(c - cannon_way * 1.75 + cannon_way.cross(Vector3.UP) * -1.35)
	_cherry = model(&"strawberry", _from, 0.5)
	Kit.pin(player, _cherry, Transform3D(Basis().scaled(Vector3.ONE * 0.75), Vector3(0.1, 2.0, -0.38)), ["DEF_Head"])


var _cherry: Node3D


## It is quiet in there. Then it is not.
func _in_the_cake(_delta: float) -> void:
	var c := cake.global_position
	var was := shot_t - _delta
	ride(_from, true)
	# (Sat there seeing stars; then round to see who that is.)
	var to_her := (c - _from).normalized()
	var stars := atan2(cannon_way.x, cannon_way.z) - 0.5
	ride_facing(lerp_angle(stars, atan2(-to_her.x, -to_her.z), smoothstep(1.55, 1.95, shot_t) * 0.8), 0.0, &"sit")
	if was <= 0.55 and shot_t > 0.55:
		# She was over there by the cannon a moment ago.
		puff(cannon.global_position + Vector3(0, 0.8, 0), 3.0, Color(1.0, 0.85, 0.95, 0.9))
		cannon.visible = false
		puff(pony.global_position + Vector3(0, 0.8, 0), 2.0, Color(1.0, 0.8, 0.9, 0.9))
		_get_in(9, c, 0.72)
	if shot_t > 0.8 and shot_t < 1.5:
		cake.rotation.z = 0.05 * sin(shot_t * 40.0)
	if was <= 1.5 and shot_t > 1.5:
		cake.rotation.z = 0.0
		_spring()
		_boing(1.2)
		show_mood(&"laugh", 2.4)
		say("PARTY!!!")
		sound(&"bloom_fanfare", c)
		scene_cue(&"party_horn", -3.0)
		_confetti(c + Vector3(0, 1.8, 0), 30, 3.0)
		for i in 7:
			_balloon(c + Vector3(sin(i * 0.9) * 2.2, 0.4, cos(i * 0.9) * 2.2), i)
	if shot_t > 3.0:
		ride_end()
		player.global_position = _from + Vector3(0, 0.05, 0)
		Kit.unpin(_cherry)
		_cherry = null
		puff(pony.global_position + Vector3(0, 1.4, 0), 2.0, Color(1.0, 0.8, 0.9, 0.9))
		_get_out(_beside_spot(player.global_position))
		pony_face(player.global_position)
		pony_act(&"hop")
		win()


func _balloon(at_: Vector3, i: int) -> void:
	var b := model(&"balloon", at_, 0.9)
	tint(b, Color.from_hsv(i / 7.0, 0.55, 1.0), 0.1)
	var tw := b.create_tween()
	tw.tween_property(b, "global_position", at_ + Vector3(0.4 * sin(i), 9.0, 0.4 * cos(i)), 5.0 + 0.3 * i)
	tw.tween_callback(b.queue_free)


func _exit_tree() -> void:
	if is_instance_valid(player):
		set_flip(0.0)
	super()
	if _cherry != null:
		Kit.unpin(_cherry)
	if is_instance_valid(pony):
		if _tail != null and is_instance_valid(_tail):
			_tail.visible = true
		if fly != null:
			fly.done()
		pony.visible = true


func make_easier() -> void:
	leeway = maxf(leeway, LEEWAY) * 1.8
	shake_len *= 1.6
	swap_len *= 1.25
	aim_rate *= 0.7
	hit_r = 2.4


func hint_point() -> Vector3:
	if phase != &"play":
		return Vector3.INF
	if stage == &"shake" and shake_t > 0.0:
		return spots[at]
	return cannon_at if stage == &"cannon" and shot == &"wait" else Vector3.INF


func act_word() -> String:
	match stage:
		&"shake":
			return "Open"
		&"cups":
			return "Lift"
		&"cannon":
			return "Fire" if shot == &"aim" else "Climb in"
	return "Tag"


func count() -> String:
	match stage:
		&"peek":
			return "%d/%d" % [hits, need]
	return ""


func task() -> String:
	match stage:
		&"shake":
			return "E at the one with confetti"
		&"cups":
			return "Pick her cup with E" if cup == &"pick" else "Watch which cup hides her"
		&"under":
			return "Hold on tight"
		&"cannon":
			return "Fire at the cake with E" if shot in [&"aim", &"fly", &"splat"] else "Climb into the cannon with E"
	return "Find Pinkie, tag her with E"


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play":
		return {}
	match stage:
		&"peek":
			if want_win and not up and _next >= 0:
				var s: Vector3 = spots[_next]
				return {"to": s + ((player.global_position - s) * Vector3(1, 0, 1)).normalized() * 1.7}
			if not want_win or not up:
				return {"to": Vector3.INF}
			return {"to": pony.global_position, "act": can_act(), "look": pony.global_position + Vector3(0, 1.0, 0)}
		&"shake":
			if shake_t <= 0.0:
				return {"to": Vector3.INF}
			var p: Vector3 = spots[at if want_win else (at + 1) % 3]
			var stop := p + ((player.global_position - p) * Vector3(1, 0, 1)).normalized() * 1.7
			return {"to": stop if flat(player.global_position, p) > 2.0 else Vector3.INF, "act": can_act() and spots[_nearest()] == p, "look": p + Vector3(0, 1, 0)}
		&"cups":
			if cup != &"pick" or cup_t < 0.2:
				return {"to": Vector3.INF, "watch": true}
			var p: Vector3 = spots[at if want_win else (at + 1) % 3]
			var stop := p + _row_way * 1.7
			return {"to": stop if flat(player.global_position, stop) > 0.5 else Vector3.INF, "act": can_act() and spots[_nearest()] == p, "look": p + Vector3(0, 1, 0)}
		&"under":
			return {"to": Vector3.INF}
	if shot == &"wait" or shot == &"roll":
		var by := cannon_at + cannon_way.cross(Vector3.UP) * -1.9
		return {"to": by if flat(player.global_position, cannon_at) > 2.3 else Vector3.INF, "act": can_act()}
	if shot == &"aim":
		return {"to": Vector3.INF, "act": (absf(_aim()) * RANGE < 0.9) == want_win, "watch": true}
	return {"to": Vector3.INF}
