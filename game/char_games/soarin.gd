extends "res://char_games/char_game.gd"
## SOARIN: "MY PIE!!!" A pie stand from the palace garden off to the side, a V.I.P. table with eight empty plates, and birds along the
## roof of the stand with their eyes on the pies.
## 1. THE RUN: take a pie (E) and gallop it over to him while it is hot. A little one fills one plate. The big one fills two, and
##    the birds would like that one as well: twice as many. A dark patch runs ahead of you and shrinks to where the next one
##    strikes: swerve, pull up, jink back, and it eats grass. Hit you, and it is off with your pie (soft fail). He eats them
##    whole, and the licked tin rings down on its plate.
## 2. Half the plates done, one of two things (turn_kind): all the birds take the big one TOGETHER, and it is far too heavy: run
##    along under it, and each time it sags, E and a bird lets go; or he can not wait and fetches one himself, and it is HOT:
##    up it goes, and it hops from your head to your head, back to his nose.
## 3. Every plate full. He looks at the stand, he looks at you. Something is rising in there. THE pie. On your back with it, all the
##    birds there are; three steps from his nose they come as one, and up it goes. It gets very quiet up there.
##    "MY PIE!!!" Where is it coming down? Get under it.
## By chance: which of the two, which side the stand is on, which end of the counter the big one is.
##
## THE SHOW ("The Best Night Ever", mlp.fandom.com/wiki/The_Best_Night_Ever/Gallery, looked at 2026-12-25): Applejack's stand in the
## dark garden, green boards behind, pies on red shelves, a white front with hearts; the V.I.P. sign and red velvet ropes, white
## columns with flowers; he goes about with his pie on his nose, turns his head, and off it flies; his face; Rainbow Dash gets
## under it; "My pie! You saved it! Thanks!"; and he puts his whole face in it, crumbs everywhere.
## (Before 2026-12-25: four pies, one more bird each time. That is part 1 and stays.)

const LookHere := preload("res://world/look_here.gd")
const CrittersScript := preload("res://encounters/critters.gd")
const SmashScript := preload("res://world/smash.gd")
## A strike: this long from the mark on the grass to the beak in it, and how near is a hit.
## (Owner 2026-12-24: "a bit hard", then "I don't want to make anything I said was hard too easy, just
## clearer and less jank". The mark shows where the hit is, no wider; as many birds as ever.)
const DIVE := 1.05
const HIT := 0.85
const PATCH := Color(0.12, 0.02, 0.12, 0.85)
const CRUST := Color(0.95, 0.66, 0.28)
const COLD := Color(0.58, 0.62, 0.74)
const TOP := 1.05
const CATCH := 1.45
const PLUMES: Array[Color] = [Color(0.35, 0.6, 1.0), Color(1.0, 0.5, 0.35), Color(0.98, 0.8, 0.3), Color(0.5, 0.8, 0.45)]

static var _last_turn := -1

var turn_kind: StringName = &"thieves"
## run, thieves, hot, giant, sky
var st: StringName = &"run"
var st_t := 0.0
var home := Vector3.ZERO
var stand := Vector3.ZERO
var stand_n: Node3D
## From the stand to him, and the counter's length.
var face := Vector3.FORWARD
var side := Vector3.RIGHT
var table_at := Vector3.ZERO
var table_side := Vector3.RIGHT
var ring: Node3D
## The two on the counter: {"n", "k": plates, "at", "gone"}
var pies: Array[Dictionary] = []
## The one that is going somewhere: {"n", "k", "who": Node3D or null, "heat"}
var pie := {}
var eaten := 0
var need := 8
var plates := 8
var cool_time := 9.0
var birds: Array[Dictionary] = []
var next_bird := 0.0
var sent := 0
var trips := 0
var smash: SmashScript
var _built := false
var _todo: Array[Callable] = []
var _demo := 0
var _at_t := 0.0
var _step := 0
var _turned := false
var _steam_t := 0.0
var _seed := RandomNumberGenerator.new()
var _shot: Array = []
var _shot_until := 0.0
var _look_k := -1
## The turns, and the end.
var haul := {}
var toss := {}
var giant: Node3D
var _tilt := Vector3.ZERO


func begin() -> void:
	timeout = 60.0
	show_seconds = 6.4
	need = by_tier(6, 7, 8)
	plates = need
	_seed.seed = randi()
	var turn := _seed.randi() % 2 if _last_turn < 0 else 1 - _last_turn
	_last_turn = turn
	turn_kind = &"thieves" if turn == 0 else &"hot"


func arena_size() -> float:
	return 6.0


## (The birds come from behind.)
func stands_back() -> float:
	return 6.5


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_lay_out()
	elif not _todo.is_empty():
		(_todo.pop_front() as Callable).call()
	super(delta, show_dist(dist) if _todo.is_empty() else INF)
	if _todo.is_empty():
		_carry(delta)


func outro_step(delta: float) -> void:
	super(delta)
	_fly(delta, player)


func _lay_out() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(arena_size())
	if flat(home, pony.global_position) > 0.5:
		pony_to(home, 6.0)
	var dir := ((player.global_position - home) * Vector3(1, 0, 1))
	dir = dir.normalized() if dir.length() > 0.5 else Vector3(0, 0, 1)
	stand = _stand_spot(dir, Vector3(-dir.z, 0, dir.x) * (1.0 if _seed.randf() < 0.5 else -1.0))
	face = ((home - stand) * Vector3(1, 0, 1)).normalized()
	side = Vector3(-face.z, 0, face.x)
	var big_end := 1.0 if _seed.randf() < 0.5 else -1.0
	# The table behind him, a little to one side, so that you see it past him.
	table_at = open_spot(home + face * 2.6 - dir * 0.8, 1.2, 3.0)
	_todo = [_put_stand, _put_table]
	for i in plates:
		_todo.append(_put_plate.bind(i))
	_todo.append(_put_garden)
	_todo.append(func() -> void: _put_pie(1, -0.75 * big_end))
	_todo.append(func() -> void: _put_pie(2, 0.7 * big_end))
	for i in 4:
		_todo.append(_put_bird.bind(i))
	_todo.append(func() -> void:
		smash = SmashScript.new()
		add_child(smash)
		smash.setup(ground)
		smash.kind(&"crumb", &"imp_bit_chunk", CRUST, 60))
	_todo.append(func() -> void: smash.kind(&"feather", &"leaf", Color(0.6, 0.78, 1.0), 40))
	for i in 4:
		_todo.append(_put_bird.bind(4 + i))


## The stand ~15 m off to one side, on open ground with a clear run to him (other bearings if not).
func _stand_spot(dir: Vector3, right: Vector3) -> Vector3:
	# In plain sight of you before anything (reel 2026-12-22: it stood behind the mill, and there
	# was nothing to say so), and nearer before nowhere: beside the Lake's fence no bearing had
	# 15 m of it.
	for seen: bool in [true, false]:
		for far: float in [15.0, 12.0, 9.5]:
			for a in [0.0, PI, 0.5, -0.5, 1.0, -1.0, 2.0, -2.0]:
				var d := (right * cos(a) + dir * sin(a)).normalized()
				var s := open_spot(home + d * far + dir * 3.0, 1.9, 4.0)
				if open_line(s, home) and flat(s, home) > 7.0 and (not seen or open_line(player.global_position, s)):
					return s
	return open_spot(home + right * 15.0, 1.9)


func _put_stand() -> void:
	stand_n = model(&"so_stand", stand, 1.0, face)
	solid(stand_n)


func _put_table() -> void:
	table_side = Vector3(-face.z, 0, face.x)
	var n := model(&"so_table", table_at, 1.0, -face)
	solid(n, 1.0)


func _plate_at(i: int) -> Vector3:
	var w := 3.4 / plates
	return table_at + table_side * ((i - (plates - 1) * 0.5) * w) + Vector3(0, 0.76, 0)


func _put_plate(i: int) -> void:
	model(&"so_plate", _plate_at(i), 0.58)


## Who he is, and that this is his: ropes, a sign, two columns, none of it in the way of the run.
func _put_garden() -> void:
	for s in [-1.0, 1.0]:
		var at := on_ground(home - face * 1.6 + side * s * 3.0)
		if is_open(at, 0.8):
			model(&"so_rope", at, 1.0, face)
		# (Close up to the ends of the table, one straight front: a gap beside it, or a corner behind, was one to get
		# wedged in.)
		var up := on_ground(table_at + side * s * 2.16)
		if is_open(up, 0.12):
			solid(model(&"so_column", up, 1.0, face), 0.6)
	var sign_at := on_ground(home - face * 1.7 + side * 1.75)
	if is_open(sign_at, 0.4):
		sign_n = model(&"so_sign", sign_at, 1.0, -face)


func _put_pie(k: int, along: float) -> void:
	var at := stand + side * along + face * 0.12 + Vector3(0, TOP, 0)
	var n := model(&"so_pie" if k == 1 else &"so_big", at, 1.0)
	tint(n, CRUST, 0.3)
	pies.append({"n": n, "k": k, "at": at, "gone": 0.0})


func _perch(i: int) -> Vector3:
	return stand - face * 0.2 + side * ((i % 4) - 1.5) * 0.85 + (side * 0.42 if i >= 4 else Vector3.ZERO) + Vector3(0, 2.68, 0)


func _put_bird(i: int) -> void:
	var b := CrittersScript.bird(PLUMES[i % 4].lerp(Color.WHITE, 0.25 if i >= 4 else 0.0))
	add_child(b)
	b.scale = Vector3.ONE * 2.0
	b.global_position = _perch(i)
	b.rotation.y = atan2(-face.x, -face.z)
	b.visible = i < 4
	var cue_n := ground_paint(stand, PATCH, 1.2)
	cue_n.visible = false
	birds.append({"node": b, "perch": _perch(i), "st": &"sit" if i < 4 else &"later", "t": 0.0, "from": _perch(i), "mark": _perch(i), "cue": cue_n, "loot": null})


# --- the birds ----------------------------------------------------------------------------

## Off the roof, at where `who` will be if they keep on as they are.
func _send(who: Node3D, vel: Vector3) -> void:
	for b in birds:
		if b.st != &"sit":
			continue
		b.st = &"dive"
		b.t = 0.0
		b.from = b.perch
		vel.y = 0.0
		b.mark = on_ground(who.global_position + vel * DIVE)
		(b.cue as Node3D).visible = true
		(b.cue as Node3D).global_position = who.global_position
		scene_cue(&"chirps", -4.0, 1.2)
		CrittersScript.flap(b.node, 1.0, 9.0, 3.0)
		return


func _fly(delta: float, who: Node3D) -> void:
	for b in birds:
		if b.st in [&"sit", &"later", &"haul"]:
			continue
		b.t += delta
		var n: Node3D = b.node
		var was := n.global_position
		if b.st == &"dive":
			var k := clampf(b.t / DIVE, 0.0, 1.0)
			# Up, over, and down on the mark.
			n.global_position = (b.from as Vector3).lerp((b.mark as Vector3) + Vector3(0, 0.5, 0), k) + Vector3(0, 3.6 * sin(k * PI), 0)
			var q: Node3D = b.cue
			q.global_position = q.global_position.lerp(b.mark, 1.0 - exp(-delta * 14.0))
			var s := lerpf(1.5, 0.6, k)
			q.scale = Vector3(s, 1, s)
			if k >= 1.0:
				q.visible = false
				b.st = &"away"
				b.t = 0.0
				b.from = n.global_position
				_strike(b, who)
				if done:
					return
		else:
			var k := clampf(b.t / 1.9, 0.0, 1.0)
			if b.loot == null and b.t < 0.7 and not b.has("let_go"):
				# A mouthful of grass: over it goes.
				n.global_position = (b.mark as Vector3) + Vector3(0, 0.25 + 0.5 * absf(sin(b.t * 9.0)) * (0.7 - b.t), 0)
				n.rotation.x = b.t * 9.0
				continue
			n.rotation.x = 0.0
			n.global_position = (b.from as Vector3).lerp(b.perch, k) + Vector3(0, 2.6 * sin(k * PI), 0)
			if b.loot != null:
				(b.loot as Node3D).global_position = n.global_position - Vector3(0, 0.45, 0)
			if k >= 1.0:
				b.st = &"sit"
				b.erase("let_go")
				if b.loot != null:
					(b.loot as Node3D).queue_free()
					b.loot = null
				n.rotation = Vector3(0, atan2(-face.x, -face.z), 0)
				continue
		var v := n.global_position - was
		if v.length() > 0.005:
			n.rotation.y = atan2(-v.x, -v.z)


func _strike(b: Dictionary, who: Node3D) -> void:
	var hit := flat(who.global_position, b.mark) < HIT * (0.75 if eased else 1.0)
	var has: bool = not pie.is_empty() and pie.who == who
	if not hit or not has or who == pony or phase != &"play":
		puff((b.mark as Vector3) + Vector3(0, 0.2, 0), 1.0, Color(0.75, 0.9, 0.55, 0.8), 0.5, 0.5)
		scene_cue(&"rump_thud", -9.0, 1.7)
		if smash != null:
			smash.burst(&"feather", (b.mark as Vector3) + Vector3(0, 0.4, 0), 3, Vector3(0, 2.4, 0), 1.2, 0.9, 0.2)
		if has:
			burst((b.mark as Vector3) + Vector3(0, 0.4, 0), Color(1.0, 0.9, 0.5), 6, 0.04)
		return
	scene_cue(&"bonk", -4.0, 1.3)
	jolt(0.3)
	if who.has_method("play_once"):
		who.call("play_once", &"startle")
	smash.burst(&"crumb", who.global_position + Vector3(0, 1.4, 0), 10, Vector3(0, 3.4, 0), 2.2, 0.45, 0.3)
	if st == &"giant":
		# (Nopony carries that one off. But a beakful is gone, and it was not theirs.)
		if misses < 2:
			say("Not the crust!")
		_tilt = ((who.global_position - (b.from as Vector3)) * Vector3(1, 0, 1)).normalized() * 0.5
		fail()
		return
	# Off with it, crust and all.
	b.loot = pie.n
	b.from = who.global_position + Vector3(0, 1.6, 0)
	pie = {}
	if misses < 2:
		say("NOT THE PIE!")
	fail()


# --- the pies ---------------------------------------------------------------------------------

func _nose(who: Node3D) -> Vector3:
	return who.global_position + way_of(who) * 0.62 + Vector3(0, 1.98, 0)


func _carry(delta: float) -> void:
	# A fresh one on the counter in a moment, where one went.
	for p in pies:
		if p.n == null:
			p.gone = float(p.gone) - delta
			if p.gone <= 0.0 and st != &"giant" and st != &"sky":
				p.n = model(&"so_pie" if p.k == 1 else &"so_big", p.at, 1.0)
				tint(p.n, CRUST, 0.3)
				(p.n as Node3D).scale = Vector3.ONE * 0.1
				(p.n as Node3D).create_tween().tween_property(p.n, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_poof(p.at)
	_steam_t -= delta
	if _steam_t <= 0.0:
		_steam_t = 0.22
		for p in pies:
			if p.n != null and randf() < 0.45:
				_steam((p.at as Vector3) + Vector3(0, 0.3, 0), 0.4)
		if not pie.is_empty() and float(pie.heat) > 0.05 and randf() < 0.4 + float(pie.heat):
			_steam((pie.n as Node3D).global_position + Vector3(0, 0.35, 0), 0.4 + 0.2 * float(pie.k))
	if pie.is_empty() or pie.who == null or not is_instance_valid(pie.n):
		return
	var n: Node3D = pie.n
	if pie.who == pony:
		n.global_position = _nose(pony) + Vector3(0, 0.03 * sin(t * 9.0), 0)
		n.rotation = Vector3(0.08 * sin(t * 6.0), t * 0.6, 0.1 * sin(t * 4.7))
	else:
		# On your back, where the birds want it; it leans when you turn.
		var v: Vector3 = player.get(&"velocity")
		_tilt = _tilt.lerp(Vector3(-v.x, 0, -v.z) * 0.018, 1.0 - exp(-4.0 * delta))
		n.global_position = player.global_position + Vector3(0, BACK + 0.04, 0)
		n.rotation = Vector3(_tilt.z, n.rotation.y, -_tilt.x)
		n.visible = _shot_fade < 0.5
		if st == &"run":
			pie.heat = maxf(float(pie.heat) - delta / cool_time, 0.0)
			# Golden and glowing out of the oven, blue-grey and dull once it is cold.
			tint(n, COLD.lerp(CRUST, float(pie.heat)), 0.3 * float(pie.heat))


func _steam(at: Vector3, z: float) -> void:
	puff(at + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)), z, Color(1, 1, 1, 0.7), 1.0)


func _poof(at: Vector3) -> void:
	for i in 3:
		puff(at + Vector3(randf_range(-0.3, 0.3), 0.1, randf_range(-0.3, 0.3)), 0.6, Color(1, 1, 1, 0.8), 0.5, 0.4)


func _take(p: Dictionary, who: Node3D) -> void:
	pie = {"n": p.n, "k": p.k, "who": who, "heat": 1.0}
	p.n = null
	p.gone = 1.4
	sound(&"forage_pick", stand)
	_tilt = Vector3.ZERO


## Whole. In three bites, if you count.
func _gobble(from_you: bool) -> void:
	var n: Node3D = pie.n
	var k: int = pie.k
	pie = {}
	n.visible = true
	var from := n.global_position
	var tw := n.create_tween()
	if from_you:
		sound(&"scoop_pop")
		tw.tween_method(func(u: float) -> void: n.global_position = from.lerp(_nose(pony), u) + Vector3(0, 3.0 * u * (1.0 - u), 0), 0.0, 1.0, 0.28)
	pony_act(&"hop")
	show_mood(&"happy", 1.4)
	for i in 3:
		tw.tween_callback(func() -> void:
			var at := n.global_position
			smash.burst(&"crumb", at, 5 * k, Vector3(0, 2.4, 0), 1.8, 0.32, 0.15)
			scene_cue(&"rump_thud", -12.0, 2.2 - 0.2 * i))
		tw.tween_property(n, "scale", Vector3.ONE * [0.72, 0.42, 0.05][i], 0.11)
	tw.tween_callback(func() -> void:
		n.queue_free()
		_tin(k))
	hearts(k)


## The tin, licked, spinning over his shoulder and round and round on its plate.
func _tin(k: int) -> void:
	var first := eaten
	eaten += k
	var to := _plate_at(mini(first, plates - 1))
	if k > 1:
		to = (to + _plate_at(mini(first + 1, plates - 1))) * 0.5
	var n := model(&"so_tin", _nose(pony), 0.62 if k == 1 else 1.05)
	var from := n.global_position
	to += Vector3(0, 0.03, 0)
	var tw := n.create_tween()
	tw.tween_method(func(u: float) -> void:
		n.global_position = from.lerp(to, u) + Vector3(0, 7.0 * u * (1.0 - u), 0)
		n.rotation = Vector3(u * TAU * 2.0, 0, 0), 0.0, 1.0, 0.6)
	tw.tween_callback(func() -> void:
		sound(&"gate_latch", to)
		sound(&"sparkle", to)
		burst(to + Vector3(0, 0.2, 0), Color(1.0, 0.85, 0.4), 5 * k, 0.05))
	tw.tween_method(func(u: float) -> void:
		var w := 0.35 * (1.0 - u)
		n.rotation = Vector3(w * sin(u * 40.0), 0, w * cos(u * 40.0)), 0.0, 1.0, 0.7)


# --- show ------------------------------------------------------------------------------------------

## He fetches the first one himself, on his nose, and a bird tries for it.
func demo(delta: float, s: float) -> void:
	if not _todo.is_empty() or pies.size() < 2:
		return
	var by := stand + face * 1.5 + ((pies[0].at as Vector3) - stand).project(side)
	match _demo:
		0:
			_demo = 1
			pony_to(by, 9.0)
		1:
			if flat(pony.global_position, by) < 0.9 or s > 3.0:
				_demo = 2
				_take(pies[0], pony)
				say("Pie! I love pie!")
				pony_to(home, 6.5)
				_send(pony, Vector3.ZERO)
		2:
			if flat(pony.global_position, home) < 0.9 or s > show_seconds - 1.0:
				_demo = 3
				pony_face(stand)
				_gobble(false)
	_fly(delta, pony)


## From behind him, toward the stand.
func show_from() -> Vector3:
	if not _built or not _todo.is_empty():
		return Vector3.INF
	var way := ((stand - pony.global_position) * Vector3(1, 0, 1)).normalized()
	return on_ground(pony.global_position - way * 4.2 + way.cross(Vector3.UP) * 2.4) + Vector3(0, 2.6, 0)


## Him, and the pies he is after. (It was the middle of his ground: an empty rope, and half of him.)
func demo_focus() -> Vector3:
	if not _built or not _todo.is_empty():
		return Vector3.INF
	return pony.global_position.lerp(stand, 0.4) + Vector3(0, 1.0, 0)


func start_play() -> void:
	pony_to(home, 9.0)
	pony_face(stand)
	if not pie.is_empty():
		(pie.n as Node).queue_free()
		pie = {}
	ring = marker(stand + face * 1.5)
	say("Bring me a pie, please!")
	LookHere.at(self, stand)


# --- play --------------------------------------------------------------------------------------------

func _go(to: StringName) -> void:
	st = to
	st_t = 0.0
	_step = 0
	_at_t = 0.0


## His sign on the way home: out of the picture while the lens is on what is behind it (the giant pie, 1.4 s of him behind it).
var sign_n: Node3D = null


func _look(at: Vector3, to: Vector3, secs: float) -> void:
	_shot = [at, to]
	_shot_until = t + secs


func play_shot() -> Array:
	if t < _shot_until:
		return _shot
	# (Him in front, the stand beyond: where from and where to.)
	return LookHere.wide(self, home, stand + face * 1.0, 2.8) if pie.is_empty() and eaten == 0 and phase == &"play" else []


func can_ask() -> bool:
	return t >= _shot_until and st == &"run" and super()


func step(delta: float, _dist: float) -> void:
	st_t += delta
	_fly(delta, player)
	if sign_n != null:
		sign_n.visible = t >= _shot_until
	if done:
		return
	match st:
		&"run":
			_run(delta)
		&"thieves":
			_thieves(delta)
		&"hot":
			_hot(delta)
		&"giant":
			_giant(delta)
		&"sky":
			_up_it_goes(delta)


func _ring_at(p: Vector3) -> void:
	ring.visible = p != Vector3.INF
	if ring.visible:
		ring.global_position = on_ground(p) + Vector3(0, 0.05, 0)


func _run(delta: float) -> void:
	if pie.is_empty():
		if _turned and eaten >= need and st_t > 1.0:
			_go(&"giant")
			_ring_at(Vector3.INF)
			return
		if not _turned and eaten * 2 >= need and birds.all(func(b: Dictionary) -> bool: return b.st != &"dive" and b.st != &"away") and pies[1].n != null:
			_turned = true
			_ring_at(Vector3.INF)
			_go(turn_kind)
			return
		if not _more():
			# (What comes next needs the birds home and the big one on the counter: no pie till then.)
			_ring_at(Vector3.INF)
			return
		_ring_at(stand + face * 1.6)
		_choose()
		return
	_un_choose()
	pony_face(player.global_position)
	_ring_at(home)
	next_bird -= delta
	# One bird the first time, then more; twice as many for the big one; never at the very end of the run.
	var many := 1 + mini(trips, 2) + int(by_tier(0, 0, 1)) + (2 if int(pie.k) > 1 else 0)
	if sent < many and next_bird <= 0.0 and flat(player.global_position, home) > 4.0:
		sent += 1
		next_bird = by_tier(1.2, 1.0, 0.85) * (0.6 if int(pie.k) > 1 else 1.0)
		_send(player, player.get(&"velocity"))
	if flat(player.global_position, home) < 2.4:
		trips += 1
		_gobble(true)
		st_t = 0.0
		if trips in [2, 4]:
			say(["Oh, that's good.", "Next!"][trips / 2 - 1])
	elif float(pie.heat) <= 0.0:
		_drop_cold()
		fail()


## Is there a run to be made now?
func _more() -> bool:
	return eaten < need if _turned else eaten * 2 < need


## The one you would take shines; and the birds have seen which.
func _choose() -> void:
	var at := _nearest_pie() if flat(player.global_position, stand) < 4.5 else -1
	if at == _look_k:
		return
	_un_choose()
	_look_k = at
	if at < 0 or pies[at].n == null:
		return
	tint(pies[at].n, CRUST.lerp(Color.WHITE, 0.12), 0.75)
	var n: Node3D = pies[at].n
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * 1.14, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var up := 1 if pies[at].k == 1 else 4
	for b in birds:
		if b.st == &"sit" and up > 0:
			up -= 1
			var q: Node3D = b.node
			var y: float = (b.perch as Vector3).y
			CrittersScript.flap(q, 1.0, 9.0, 3.0)
			var t2 := q.create_tween()
			t2.tween_property(q, "global_position:y", y + 0.3, 0.12)
			t2.tween_property(q, "global_position:y", y, 0.14)
	if pies[at].k > 1:
		scene_cue(&"chirps", -6.0, 1.3)


func _un_choose() -> void:
	if _look_k >= 0 and pies[_look_k].n != null:
		tint(pies[_look_k].n, CRUST, 0.3)
		var n: Node3D = pies[_look_k].n
		n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.1)
	_look_k = -1


func _nearest_pie() -> int:
	var best := -1
	for i in pies.size():
		if pies[i].n != null and (best < 0 or flat(pies[i].at, player.global_position) < flat(pies[best].at, player.global_position)):
			best = i
	return best


func _drop_cold() -> void:
	var n: Node3D = pie.n
	pie = {}
	n.global_position = on_ground(player.global_position + way_of(player) * 0.8) + Vector3(0, 0.02, 0)
	n.scale = Vector3(1.1, 0.5, 1.1)
	scene_cue(&"rump_thud", -8.0, 1.4)
	var tw := n.create_tween()
	tw.tween_interval(1.0)
	tw.tween_property(n, "scale", Vector3.ONE * 0.02, 0.4)
	tw.tween_callback(n.queue_free)


func can_act() -> bool:
	match st:
		&"run":
			return pie.is_empty() and flat(player.global_position, stand) < 2.7 and _more() and _nearest_pie() >= 0
		&"thieves":
			return _step == 2 and _low() and flat(player.global_position, haul.at) < 2.0
		&"giant":
			return _step == 3 and flat(player.global_position, stand) < 2.9
	return false


func act() -> void:
	match st:
		&"run":
			var i := _nearest_pie()
			_un_choose()
			_take(pies[i], player)
			sent = 0
			next_bird = 0.35
		&"thieves":
			_pull()
		&"giant":
			_step = 4
			pie = {"n": giant, "k": 3, "who": player, "heat": 1.0}
			sound(&"forage_pick", stand)
			scene_cue(&"rump_thud", -4.0, 0.7)
			jolt(0.2)
			sent = 0
			next_bird = 0.5


# --- all four of them, and the big one ------------------------------------------------------------------

func _thieves(delta: float) -> void:
	match _step:
		0:
			_step = 1
			var p := pies[1]
			haul = {"n": p.n, "at": p.at, "a": 0.0, "t": 0.0, "left": int(by_tier(2, 3, 3)), "from": p.at, "way": 1.0 if _seed.randf() < 0.5 else -1.0}
			p.n = null
			p.gone = 3.0
			scene_cue(&"chirps", 0.0, 1.2)
			_look(stand + face * 5.6 + side * 2.4 + Vector3(0, 1.8, 0), stand + Vector3(0, 2.1, 0), 2.5)
			pony_face(stand)
			for i in 4:
				birds[i].st = &"haul"
				birds[i].t = 0.0
				CrittersScript.flap(birds[i].node, 1.0, 9.0, 60.0)
			haul["who"] = [0, 1, 2, 3]
		1:
			# Down to it, and up with it. Very nearly.
			var k := clampf((st_t - 0.7) / 1.5, 0.0, 1.0)
			haul.at = (haul.from as Vector3).lerp(stand + face * 2.2 + Vector3(0, 2.4, 0), k) + Vector3(0, 0.18 * sin(st_t * 13.0) * k, 0)
			_haul_pose(clampf(st_t / 0.6, 0.0, 1.0))
			if st_t > 1.1 and _at_t == 0.0:
				_at_t = st_t
				say("Hey! That's MY pie!")
				show_mood(&"gasp", 1.4)
			if k >= 1.0:
				_step = 2
				haul["mark"] = ground_paint(haul.at, Color(1.0, 0.8, 0.2, 0.9), 1.5)
				haul.a = 0.0
		2:
			# Round and round between the stand and the table, up and down: it is far too heavy.
			haul.t = float(haul.t) + delta
			var mid := (stand + home) * 0.5
			var r := minf(flat(stand, home) * 0.24, 3.8)
			haul.a = float(haul.a) + delta * float(haul.way) * float(by_tier(2.7, 3.2, 3.7)) * (0.7 if eased else 1.0) / r
			var a: float = float(haul.a) + atan2(-face.x, -face.z)
			var want := mid + Vector3(sin(a), 0, cos(a)) * r
			var y := lerpf(2.75, 1.45, _sag())
			var at := (haul.at as Vector3).lerp(Vector3(want.x, ground(want.x, want.z) + y, want.z), 1.0 - exp(-3.0 * delta))
			at.y = ground(want.x, want.z) + y + 0.06 * sin(t * 12.0)
			haul.at = at
			_haul_pose(1.0)
			var m: Node3D = haul.mark
			m.global_position = on_ground(at)
			var z := 1.25 if _low() else 0.6
			m.scale = Vector3(z, 1, z)
			pony_face(at)
			if haul.t > 26.0:
				# (Tired out.)
				haul.left = 1
				_pull()


## 0 up, 1 as low as it gets, and there for a while.
func _sag() -> float:
	return smoothstep(-0.2, 0.45, sin(float(haul.t) * TAU / 2.5 - 0.6))


func _low() -> bool:
	return _sag() > 0.55


func _haul_pose(k: float) -> void:
	var n: Node3D = haul.n
	n.global_position = haul.at
	n.rotation = Vector3(0.14 * sin(t * 5.0), n.rotation.y, 0.16 * sin(t * 6.3))
	var who: Array = haul.who
	for j in who.size():
		var b := birds[who[j]]
		var a := TAU * j / maxf(who.size(), 1) + 0.6
		var o := Vector3(sin(a), 0, cos(a)) * 0.62
		var q: Node3D = b.node
		q.global_position = (b.perch as Vector3).lerp((haul.at as Vector3) + o + Vector3(0, 0.62 + 0.07 * sin(t * 21.0 + j * 2.0), 0), k)
		q.rotation = Vector3(-0.35, atan2(-o.x, -o.z) + PI, 0)
		b.from = q.global_position


## You have hold of it, and one of them has not.
func _pull() -> void:
	haul.left = int(haul.left) - 1
	var who: Array = haul.who
	var i: int = who.pop_back()
	var b := birds[i]
	b.st = &"away"
	b.t = 0.0
	b["let_go"] = true
	scene_cue(&"pop_up", -2.0, 1.4)
	jolt(0.18)
	var at: Vector3 = haul.at
	smash.burst(&"feather", at + Vector3(0, 0.6, 0), 9, Vector3(0, 2.6, 0), 1.8, 1.1, 0.3)
	smash.burst(&"crumb", at, 5, Vector3(0, 1.4, 0), 1.6, 0.35, 0.2)
	if player.has_method("play_once"):
		player.call("play_once", &"jump")
	haul.t = -0.2
	if int(haul.left) > 0:
		return
	# Down it comes, on your back. The others have just remembered something.
	for j: int in who:
		birds[j].st = &"away"
		birds[j].t = 0.0
		birds[j]["let_go"] = true
	(haul.mark as Node).queue_free()
	pie = {"n": haul.n, "k": 2, "who": player, "heat": 1.0}
	haul = {}
	say("You saved it!")
	_ring_at(home)
	sent = 0
	next_bird = 2.2
	_go(&"run")


# --- hot -----------------------------------------------------------------------------------------------------

func _hot(delta: float) -> void:
	var by := stand + face * 1.5 + ((pies[1].at as Vector3) - stand).project(side)
	match _step:
		0:
			_step = 1
			say("I'll just get one myself!")
			pony_to(by, 8.0)
			_look(stand + face * 6.2 - side * 2.2 + Vector3(0, 1.7, 0), stand + face * 1.4 + Vector3(0, 1.5, 0), 3.9)
		1:
			if flat(pony.global_position, by) < 0.9 or st_t > 2.6:
				_step = 2
				_at_t = st_t
				_take(pies[1], pony)
				tint(pie.n, Color(1.0, 0.42, 0.2), 1.0)
				pony_face(home)
				show_mood(&"smug", 0.7)
		2:
			# (So pleased. And then it gets through to him.)
			if st_t > _at_t + 0.75:
				_step = 3
				_at_t = st_t
				say("HOT! HOT! HOT!")
				show_mood(&"gasp", 1.6)
				pony_act(&"startle")
				for i in 5:
					_steam(_nose(pony) + Vector3(0, 0.1 * i, 0), 1.0)
				_shot_until = t + 0.75
				var k := int(by_tier(3, 4, 5))
				toss = {"n": pie.n, "left": k, "all": k, "from": _nose(pony)}
				pie = {}
				_next_hop(_spot_near(player.global_position, 2.2), 1.9)
		3:
			_hop_on(delta)


## Up it goes from where it is, and there it comes down.
func _next_hop(to: Vector3, secs: float) -> void:
	toss["to"] = on_ground(to)
	toss["t"] = 0.0
	toss["secs"] = secs
	toss["cue"] = drop_cue(to, true, CATCH / 0.9)
	scene_cue(&"pinkie_boing", -3.0, randf_range(0.95, 1.1))


func _spot_near(p: Vector3, far: float) -> Vector3:
	# On from here, more or less toward him, now to one hand, now to the other.
	var on := ((home - p) * Vector3(1, 0, 1)).normalized()
	toss["way"] = -float(toss.get("way", 1.0 if _seed.randf() < 0.5 else -1.0))
	for a: float in [0.9, 0.6, 1.4, 0.0, 2.2, 3.0]:
		var q := p + on.rotated(Vector3.UP, a * float(toss.way)) * far
		if is_open(q, 0.8) and flat(q, stand) > 2.6 and flat(q, table_at) > 2.6 and open_line(p, q):
			return q
	return open_spot(p, 0.8, 3.0)


func _hop_on(delta: float) -> void:
	toss.t = float(toss.t) + delta
	var n: Node3D = toss.n
	var k := clampf(float(toss.t) / float(toss.secs), 0.0, 1.0)
	var end := (toss.to as Vector3) + Vector3(0, 1.75, 0)
	n.global_position = (toss.from as Vector3).lerp(end, k) + Vector3(0, 11.0 * k * (1.0 - k), 0)
	n.rotation = Vector3(k * TAU, 0, 0.3 * sin(k * 9.0))
	if toss.cue != null:
		drop_fill(toss.cue, k)
	if int(float(toss.t) / 0.09) != int((float(toss.t) - delta) / 0.09):
		_steam(n.global_position, 0.6)
	if toss.get("last", false):
		pony_face(player.global_position)
	if k < 1.0:
		return
	if toss.cue != null:
		(toss.cue as Node).queue_free()
		toss.cue = null
	toss.from = end
	if toss.get("last", false):
		# Home, on his nose. And it is just right now.
		pie = {"n": n, "k": 2, "who": pony, "heat": 1.0}
		tint(n, CRUST, 0.3)
		toss = {}
		say("...Perfect.")
		_gobble(false)
		_go(&"run")
		return
	if flat(player.global_position, toss.to) > CATCH * (1.3 if eased else 1.0):
		# Splat. There is another one where that came from, and it is no cooler.
		smash.burst(&"crumb", (toss.to as Vector3) + Vector3(0, 0.2, 0), 14, Vector3(0, 3.6, 0), 2.6, 0.5, 0.3)
		scene_cue(&"rump_thud", -2.0)
		n.global_position = (toss.to as Vector3) + Vector3(0, 0.05, 0)
		n.rotation = Vector3.ZERO
		n.scale = Vector3(1.25, 0.35, 1.25)
		var tw := n.create_tween()
		tw.tween_interval(1.4)
		tw.tween_property(n, "scale", Vector3.ONE * 0.02, 0.3)
		tw.tween_callback(n.queue_free)
		toss.n = model(&"so_big", stand + Vector3(0, TOP + 0.3, 0), 1.0)
		tint(toss.n, Color(1.0, 0.42, 0.2), 1.0)
		toss.from = stand + Vector3(0, TOP + 0.3, 0)
		var far := flat(stand, player.global_position)
		_next_hop(_spot_near(player.global_position, 2.0), 1.9 + 0.05 * far)
		fail()
		return
	# Ow, ow, ow.
	toss.left = int(toss.left) - 1
	if player.has_method("play_once"):
		player.call("play_once", &"startle")
	burst(end, Color(1.0, 0.7, 0.3), 7, 0.05)
	smash.burst(&"crumb", end, 3, Vector3(0, 2.0, 0), 1.2, 0.3, 0.1)
	if int(toss.left) <= 0:
		toss["last"] = true
		toss.to = pony.global_position + way_of(pony) * 0.6
		toss.to.y += 0.2
		toss.t = 0.0
		toss.secs = 1.2
		scene_cue(&"pinkie_boing", 0.0, 1.2)
		return
	if int(toss.left) == int(toss.all) - 1:
		pony_to(home, 7.0)
	var to := _spot_near(player.global_position, 3.3)
	_next_hop(to, (float(by_tier(1.75, 1.55, 1.4)) + 0.5 * turn_secs(to)) * (1.2 if eased else 1.0))


# --- the pie ---------------------------------------------------------------------------------------------------

## Which side of him you are on.
func _your_side() -> float:
	return 1.0 if (player.global_position - pony.global_position).dot(side) >= 0.0 else -1.0


func _giant(delta: float) -> void:
	var on := ((stand - home) * Vector3(1, 0, 1)).normalized()
	match _step:
		0:
			_step = 1
			pony_face(stand)
			show_mood(&"sad", 1.6)
			say("...Is that all?")
			_look(pony.global_position + on * 2.9 - side * 1.9 * _your_side() + Vector3(0, 1.6, 0), pony.global_position + Vector3(0, 1.35, 0), 2.1)
		1:
			pony_face(stand)
			if st_t > 2.1:
				_step = 2
				_at_t = st_t
				scene_cue(&"hush", 0.0)
				_look(stand + face * 5.0 - side * 3.4 + Vector3(0, 1.9, 0), stand + Vector3(0, 1.8, 0), 3.4)
				for p in pies:
					if p.n != null:
						(p.n as Node3D).create_tween().tween_property(p.n, "scale", Vector3.ONE * 0.05, 0.3)
		2:
			# It creaks. It steams. The birds look at their feet.
			var k := clampf((st_t - _at_t) / 1.5, 0.0, 1.0)
			stand_n.rotation.z = 0.03 * k * sin(st_t * 34.0)
			if int(st_t / 0.14) != int((st_t - delta) / 0.14):
				_steam(stand + side * randf_range(-1.4, 1.4) + face * 0.5 + Vector3(0, TOP + 0.1, 0), 0.5 + 0.8 * k)
				sound(&"ui_move", stand) if k < 1.0 else null
			if k >= 1.0:
				_step = 25
				stand_n.rotation.z = 0.0
				for p in pies:
					if p.n != null:
						(p.n as Node).queue_free()
						p.n = null
				giant = model(&"so_giant", stand + face * 0.25 + Vector3(0, TOP, 0), 1.0)
				giant.scale = Vector3.ONE * 0.1
				giant.create_tween().tween_property(giant, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				scene_cue(&"fanfare", -4.0)
				scene_cue(&"party_pop", 0.0, 0.7)
				jolt(0.3)
				burst(stand + Vector3(0, 2.2, 0), Color(1.0, 0.85, 0.4), 20, 0.1)
				for i in 4:
					birds[4 + i].st = &"away"
					birds[4 + i]["let_go"] = true
					birds[4 + i].t = 0.4 + 0.2 * i
					birds[4 + i].from = stand - face * 9.0 + side * (i - 1.5) * 2.0 + Vector3(0, 6.0, 0)
					(birds[4 + i].node as Node3D).visible = true
					CrittersScript.flap(birds[4 + i].node, 1.0, 9.0, 3.0)
		25:
			if st_t > _at_t + 3.3:
				_step = 3
				say("Is that... for ME?")
				show_mood(&"gasp", 2.5)
				pony_act(&"hop")
				_ring_at(stand + face * 1.8)
		4:
			_ring_at(home)
			pony_face(player.global_position)
			var far := flat(player.global_position, home)
			next_bird -= delta
			if sent < int(by_tier(4, 6, 8)) and next_bird <= 0.0 and far > 6.0:
				sent += 1
				next_bird = by_tier(0.95, 0.75, 0.6)
				_send(player, player.get(&"velocity"))
			if far < 4.4:
				_go(&"sky")
				_ring_at(Vector3.INF)


## Three steps from his nose.
func _up_it_goes(delta: float) -> void:
	match _step:
		0:
			# All of them, as one.
			_step = 1
			scene_cue(&"chirps", 2.0, 0.9)
			show_mood(&"grin", 1.0)
			var p := player.global_position
			var on := ((home - p) * Vector3(1, 0, 1)).normalized()
			_look(p - on.rotated(Vector3.UP, 1.1) * 6.4 + Vector3(0, 2.0, 0), p + on * 1.2 + Vector3(0, 1.7, 0), 1.35)
			toss = {"flock": []}
			for i in birds.size():
				var b := birds[i]
				b.st = &"haul"
				(b.cue as Node3D).visible = false
				(b.node as Node3D).visible = true
				if b.loot != null:
					(b.loot as Node).queue_free()
					b.loot = null
				CrittersScript.flap(b.node, 1.0, 9.0, 6.0)
				b.from = p + on.cross(Vector3.UP) * (9.0 + (i % 3) * 0.7) + on * (i - 3.5) * 0.35 + Vector3(0, 6.0 + (i % 2) * 0.7, 0)
		1:
			var k := clampf(st_t / 0.85, 0.0, 1.0)
			var at := giant.global_position + Vector3(0, 0.4, 0)
			for b in birds:
				var n: Node3D = b.node
				n.global_position = (b.from as Vector3).lerp(at, k * k)
				var v := at - (b.from as Vector3)
				n.rotation = Vector3(0, atan2(-v.x, -v.z), 0)
			if k >= 1.0:
				_step = 2
				_at_t = st_t
				pie = {}
				giant.visible = true
				scene_cue(&"bonk", 3.0, 0.8)
				sound(&"boom_big", at)
				jolt(0.45)
				smash.burst(&"feather", at, 24, Vector3(0, 4.0, 0), 4.0, 1.3, 0.8)
				smash.burst(&"crumb", at, 16, Vector3(0, 4.0, 0), 3.5, 0.5, 0.8)
				if player.has_method("play_once"):
					player.call("play_once", &"startle")
				for b in birds:
					b.st = &"away"
					b["let_go"] = true
					b.t = 0.0
					b.from = at + Vector3(randf_range(-1, 1), randf_range(0, 1), randf_range(-1, 1))
				toss = {"n": giant, "from": giant.global_position, "way": 1.0}
		2:
			# Up, and up, turning over, and not a sound.
			var s := st_t - _at_t
			var k := clampf(s / 1.5, 0.0, 1.0)
			giant.global_position = (toss.from as Vector3) + Vector3(0, 12.0 * (1.0 - (1.0 - k) * (1.0 - k)), 0)
			giant.rotation = Vector3(s * 1.3, 0, s * 0.4)
			if s > 0.35 and not toss.has("up"):
				toss["up"] = true
				scene_cue(&"hush", 2.0)
				_look(player.global_position + Vector3(2.2, 0.8, 2.2), giant.global_position + Vector3(0, 3.0, 0), 1.3)
			if toss.has("up") and t < _shot_until:
				_shot[1] = giant.global_position
			if s > 1.65:
				_step = 3
				_at_t = st_t
				var f := ((player.global_position - pony.global_position) * Vector3(1, 0, 1)).normalized()
				pony_face(player.global_position)
				# (Past you, not through you.)
				_look(pony.global_position + f.rotated(Vector3.UP, 0.75) * 2.9 + Vector3(0, 1.8, 0), pony.global_position + Vector3(0, 1.8, 0), 1.35)
				show_mood(&"gasp", 3.0)
				pony_act(&"startle")
				say("MY PIE!!!")
		3:
			giant.rotation.x += delta * 1.3
			if st_t > _at_t + 1.35:
				_step = 4
				_down_it_comes(4.6)
		4:
			toss.t = float(toss.t) + delta
			var k := clampf(float(toss.t) / float(toss.secs), 0.0, 1.0)
			var end := (toss.to as Vector3) + Vector3(0, 1.6, 0)
			giant.global_position = (toss.from as Vector3).lerp(end, k * k * 0.6 + k * 0.4) + Vector3(0, 4.0 * float(toss.high) * k * (1.0 - k), 0)
			giant.rotation = Vector3((1.0 - k) * 5.0, 0, (1.0 - k) * 1.5)
			drop_fill(toss.cue, k)
			pony_face(toss.to)
			if k < 1.0:
				return
			(toss.cue as Node).queue_free()
			if flat(player.global_position, toss.to) < 2.0:
				_saved()
				return
			# On its tin, boing, and up again. (It is a very good crust.)
			scene_cue(&"pinkie_boing", 2.0, 0.7)
			jolt(0.3)
			smash.burst(&"crumb", end, 14, Vector3(0, 3.0, 0), 3.0, 0.5, 0.8)
			_down_it_comes(3.4)
			fail()


func _down_it_comes(far: float) -> void:
	var to := _spot_near(player.global_position, far)
	toss["to"] = on_ground(to)
	toss["from"] = giant.global_position
	# (Off the grass it goes up again first; out of the sky it only comes down.)
	toss["high"] = clampf(9.0 - giant.global_position.y + to.y, 0.0, 8.0)
	toss["t"] = 0.0
	toss["secs"] = (float(by_tier(2.7, 2.35, 2.1)) + turn_secs(to)) * (1.25 if eased else 1.0)
	toss["cue"] = drop_cue(to, true, 2.2)
	scene_cue(&"fall_whistle", -2.0, 0.8)


func _saved() -> void:
	jolt(0.4)
	scene_cue(&"rump_thud", 2.0, 0.7)
	smash.burst(&"crumb", giant.global_position, 18, Vector3(0, 3.0, 0), 3.0, 0.5, 1.0)
	_tilt = Vector3.ZERO
	giant.rotation = Vector3.ZERO
	pie = {"n": giant, "k": 3, "who": player, "heat": 1.0}
	say("My pie! You saved it!")
	win()


# --- how it ends --------------------------------------------------------------------------------------------------

func ending(s: float, d: float) -> void:
	if giant == null or not is_instance_valid(giant):
		return
	if _on_beat(0, s, 0.05):
		# He is there before you can put it down. It stands between you.
		var f := ((pony.global_position - player.global_position) * Vector3(1, 0, 1)).normalized()
		var at := on_ground(player.global_position + f * 2.3)
		pie = {}
		giant.visible = true
		var from := giant.global_position
		var tw := giant.create_tween()
		tw.tween_method(func(u: float) -> void: giant.global_position = from.lerp(at, u) + Vector3(0, 2.0 * u * (1.0 - u), 0), 0.0, 1.0, 0.4)
		pony_to(at + f * 1.9, 8.0)
	if _on_beat(1, s, 0.75):
		pony_face(giant.global_position)
		show_mood(&"happy", 3.0)
	# Face first.
	if s > 0.9 and s < 2.0:
		var k := (s - 0.9) / 1.1
		giant.scale = Vector3.ONE * lerpf(1.0, 0.12, k * k)
		if int(s / 0.12) != int((s - d) / 0.12):
			smash.burst(&"crumb", giant.global_position + Vector3(0, 0.6, 0), 6, Vector3(0, 3.6, 0), 2.6, 0.5, 0.5)
			pony_act(&"nod") if int(s / 0.12) % 3 == 0 else null
			scene_cue(&"rump_thud", -12.0, randf_range(1.6, 2.2))
	if _on_beat(2, s, 2.0):
		# And the tin is a hat.
		giant.visible = false
		var hat := model(&"so_tin", pony.global_position + Vector3(0, 2.3, 0), 1.0)
		hat.rotation = Vector3(PI + 0.2, 0, 0.15)
		scene_cue(&"party_pop", -4.0, 1.3)
		scene_cue(&"okay_sparkle", -4.0)
		pony_act(&"hop")
		hearts(6)


# --- again -----------------------------------------------------------------------------------------------------------

func reset_round() -> void:
	pony_act(&"shake")
	if st == &"run" and pie.is_empty():
		sent = 0


func make_easier() -> void:
	cool_time = 13.0


func act_word() -> String:
	return "Pull" if st == &"thieves" else "Take"


func count() -> String:
	return "%d/%d" % [mini(eaten, need), need] if not st in [&"thieves", &"hot", &"sky", &"giant"] else ""


func task() -> String:
	match st:
		&"thieves":
			return "Chase the pie, E when low"
		&"hot", &"sky":
			return "Get under the falling pie"
		&"giant":
			return "Take the giant pie with E" if pie.is_empty() else "Run it to Soarin, dodge birds"
	return "Take pies to Soarin: E" if pie.is_empty() or phase == &"show" else "Run it to Soarin, dodge birds"


func bot(want_win: bool) -> Dictionary:
	if not _built or not _todo.is_empty() or phase != &"play":
		return {}
	var p := player.global_position
	match st:
		&"run", &"giant":
			if pie.is_empty():
				if st == &"giant" and _step != 3:
					return {}
				var i := (trips % 2) if want_win else 0
				var a: Vector3 = (pies[i].at as Vector3) if st == &"run" else stand
				return {"to": stand + face * 1.6 + (a - stand).project(side) * 1.2, "act": can_act() and flat(p, stand + face * 1.6 + (a - stand).project(side) * 1.2) < 0.9 and int(t * 4.0) % 2 == 0}
			if want_win:
				# Out from under the patch, square to the run.
				for b in birds:
					if b.st == &"dive" and flat(p, b.mark) < 4.6 and float(b.t) > 0.12:
						var on := (home - p) * Vector3(1, 0, 1)
						var o := (p - (b.mark as Vector3)) * Vector3(1, 0, 1)
						var s := on.normalized().cross(Vector3.UP)
						return {"to": p + s * (3.0 if o.dot(s) >= 0.0 else -3.0)}
			return {"to": home}
		&"thieves":
			if _step == 2 and want_win:
				return {"to": on_ground(haul.at), "act": can_act()}
		&"hot":
			if _step == 3 and toss.get("cue") != null and want_win:
				return {"to": toss.to}
		&"sky":
			if _step == 4 and want_win:
				return {"to": toss.to}
	return {}
