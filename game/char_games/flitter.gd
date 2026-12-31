extends "res://char_games/char_game.gd"
## FLITTER: a hurricane, on foot. (She and Cloudchaser read the gauge for Rainbow Dash's water lift.)
## 1. DRAGONFLIES (three of them are her mark). Run through the cattails and the three sitting there fall in behind you, nose
##    to tail, a ribbon that winds everywhere you have been. Run into your own ribbon and its end breaks off (soft fail); hop.
## 2. ROUND THE POOL. They fly to the water and whirl, and up it comes as you run round it: a waterspout, higher every lap.
##    What it has sucked up comes round the ring at you; hop that too, or some of the water falls back (soft fail). (The other
##    visit it goes for a walk, and you round it.)
## 3. SOMEPONY IS IN IT. Round they come, quite happy: jump and grab them; up you both go, out at the top, and it rains frogs.
## (Made over 2026-12-27: it was the ribbon alone, and to catch your own tail.)
##
## THE WIKI ("Hurricane Fluttershy" and its gallery; looked at 2026-12-27): Flitter, lilac-gray, a big pink bow in a teal
## mane, giggles at the gauge with Cloudchaser. Fluttershy makes 0.5 wing power, Thunderlane 9.3, the hurricane needs 800.
## A round reservoir at sunset, pegasi circling low; the water comes up in a lump, falls back in splashes, and then goes up
## in a teal spout and bursts at the top. Ours: seven meters and not a mile, and nopony is flying it.

const LookHere := preload("res://world/look_here.gd")
const R := 5.4
const GAP := 0.5
const HIGH := 0.55
const NECK := 7
const GOLD := Color(1.0, 0.82, 0.3)
const Spout := preload("res://world/hurricane_spout.gd")
const BarkScript := preload("res://ui/bark.gd")
const TEAL := Color(0.45, 0.95, 0.85)
## Hop here. (Teal is "run through it", gold is "jump and catch it".)
const HOP := Color(1.0, 0.24, 0.12)

var c := Vector3.ZERO
var goal := 21
var bite := 0.42
var lose := 3
## One per clump of cattails: {"at", "node", "flies", "cue"}
var perches: Array[Dictionary] = []
## The ribbon, first behind the leader first: {"node", "wl", "wr", "p"}
var train: Array[Dictionary] = []
## Broken off or sent home: {"fly", "to", "t", "perch"}
var loose: Array[Dictionary] = []
## Where the leader has been, newest first, a point every STEP metres.
const STEP := 0.12
var trail: Array[Vector3] = []
var leader: Node3D
## ribbon, spin (round the pool), grab (somepony is in it), up, rain
var st: StringName = &"ribbon"
var st_t := 0.0
var seat := Vector3.ZERO
var _built := false
var _demo := 0
var _safe := 0.0
var pool: Node3D
var gauge: Node3D
var needle: Node3D
var cups: Node3D
var spout: Node3D
## The middle of it, on the ground: it may go for a walk.
var eye := Vector3.ZERO
## How much of a hurricane it is, 0 to 1; and how many times round that takes.
var power := 0.0
var laps := 4.0
var way_round := 0.0
var _was_a := NAN
var _turned := 0.0
var _next_thing := 1.2
var _told := 0
## What it throws round: {"node", "a" where on the ring, "r", "left", "cue"}
var things: Array[Dictionary] = []
var guest: StageActor
var guest_a := 0.0
var guest_cue: Decal
var _calm := 0.0
static var _last_turn := -1
var turn_kind: StringName = &"stays"
var _ring := 0.0
var _hop_cue: Decal


func begin() -> void:
	timeout = 30.0
	show_seconds = 6.2
	shot_fades = false
	goal = by_tier(10, 14, 17)
	laps = by_tier(2.6, 3.4, 4.2)
	_last_turn = 1 - _last_turn if _last_turn >= 0 else 0
	turn_kind = [&"stays", &"walks"][_last_turn]
	StageActor.may_stand(_who())
	bite = by_tier(0.38, 0.44, 0.48)


func arena_size() -> float:
	return R + 0.8


## (Your own ribbon is behind you as often as before you.)
func stands_back() -> float:
	return 6.0


func _who() -> StringName:
	if _guest_id == &"":
		var first: Array[StringName] = [&"derpyhooves", &"cloudchaser"]
		if turn_kind != &"stays":
			first.reverse()
		_guest_id = whoever(first + ([&"lyra", &"bonbon", &"berrypunch", &"carrottop", &"rarity", &"cheerilee"] as Array[StringName]))
	return _guest_id


var _guest_id: StringName = &""


## What is said of whoever it is, and by her.
const GUEST_SAYS := {
	&"derpyhooves": ["Derpy?! GRAB her!", "Hi, Flitter! Bye, Flitter!", "AGAIN!"],
	&"cloudchaser": ["Cloudchaser?! GRAB her!", "This is NOT the spa!", "...Do me next. The spa."]}


func _guest_says(i: int) -> String:
	return (GUEST_SAYS.get(_who(), ["Who is THAT?! GRAB her!", "This is NOT the spa!", "AGAIN!"]) as Array)[i]


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, show_dist(dist))
	_fly(delta)
	_whirl(delta)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	leader = pony
	c = arena(arena_size())
	eye = on_ground(c)
	pool = model(&"fl_pool", eye, 1.0)
	var a0 := atan2(player.global_position.z - c.z, player.global_position.x - c.x)
	var taken: Array[Vector3] = [c]
	for k in 8:
		var out := (R - 0.3) if k < 6 else 2.9
		var a := a0 + 0.5 + TAU * k / 6.0 if k < 6 else a0 + PI * (k - 6)
		var at := open_spot(c + Vector3(cos(a), 0, sin(a)) * out, 0.7, 3.0, taken, 2.2)
		taken.append(at)
		var n := model(&"cattail", at, 0.9)
		n.rotation.y = k * 1.7
		perches.append({"at": at, "node": n, "flies": [], "cue": null})
	seat = open_spot(c - Vector3(cos(a0), 0, sin(a0)) * (R + 2.0), 0.8, 3.0)
	_settle(perches[2])
	_settle(perches[4])
	gauge = model(&"hf_gauge", on_ground(open_spot(seat + (c - seat).cross(Vector3.UP).normalized() * 1.6, 0.6, 2.0)), 0.95, c - seat)
	needle = gauge.find_child("Needle*", true, false) as Node3D
	cups = gauge.find_child("Cups*", true, false) as Node3D
	needle.rotation.z = deg_to_rad(132.0)
	_hop_cue = ground_cue(c, HOP, 1.15, 2.4)
	_hop_cue.visible = false


## Three dragonflies come down on a clump, and the grass under it lights.
func _settle(p: Dictionary) -> void:
	var at: Vector3 = p["at"]
	for k in 3:
		var f := _new_fly(at + Vector3(randf_range(-2, 2), 4.0 + k * 0.5, randf_range(-2, 2)))
		(p["flies"] as Array).append(f)
	if p["cue"] == null:
		p["cue"] = ground_cue(at, Color(1.0, 0.85, 0.3), 1.05, 1.8)
	(p["cue"] as Node3D).visible = true


func _new_fly(at: Vector3) -> Dictionary:
	var n := model(&"dragonfly", at, 1.0)
	return {"node": n, "wl": n.find_child("WingL", true, false), "wr": n.find_child("WingR", true, false),
		"beat": randf() * TAU}


## Off its clump, onto the end of the ribbon.
func _join(p: Dictionary) -> void:
	for f in p["flies"]:
		train.append(f)
	p["flies"] = []
	(p["cue"] as Node3D).visible = false
	var at: Vector3 = p["at"]
	var n: Node3D = p["node"]
	var tw := n.create_tween()
	tw.tween_property(n, "rotation:z", 0.35, 0.08)
	tw.tween_property(n, "rotation:z", -0.2, 0.14)
	tw.tween_property(n, "rotation:z", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	puff(at + Vector3(0, 0.9, 0), 1.3, Color(TEAL, 0.7), 0.6, 0.45)
	sound(StringName("dig_gem_%d" % clampi(train.size() / 3, 1, 9)), at)


## The next clump: not the one you stand at, and best across your own ribbon.
func _next_perch() -> void:
	var from := leader.global_position
	var best: Dictionary = {}
	var score := -INF
	for p in perches:
		if not (p["flies"] as Array).is_empty():
			continue
		var at: Vector3 = p["at"]
		var d := flat(at, from)
		var v := randf() * 1.5 + minf(d, 6.0) * 0.6 - (6.0 if d < 3.0 else 0.0)
		for i in range(NECK, train.size(), 2):
			var q: Vector3 = (train[i]["node"] as Node3D).global_position
			var s := Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.z), Vector2(from.x, from.z), Vector2(at.x, at.z))
			if s.distance_to(Vector2(q.x, q.z)) < 0.6:
				v += 1.6
				break
		if v > score:
			score = v
			best = p
	if not best.is_empty():
		_settle(best)


# --- wings ----------------------------------------------------------------------------

func _track() -> void:
	var p := leader.global_position
	if trail.is_empty():
		trail.push_front(p)
	var far := trail[0].distance_to(p)
	if far > 3.0:
		trail.clear()
		trail.push_front(p)
	while far >= STEP:
		trail.push_front(trail[0].move_toward(p, STEP))
		far -= STEP
	var keep := int((train.size() + 4) * GAP / STEP) + 12
	if trail.size() > keep:
		trail.resize(keep)


func _fly(delta: float) -> void:
	_track()
	for i in train.size():
		var to: Vector3
		if st != &"ribbon":
			# Round and round over the water, and up with it.
			var k := float(i) / train.size()
			var a := TAU * k * 2.0 + _ring
			to = eye + Vector3(cos(a), 0.0, sin(a)) * (1.3 + 0.9 * k) + Vector3(0, 0.7 + (0.6 + 4.6 * power) * k, 0)
		else:
			var k := _spot(i)
			to = trail[k] + Vector3(0, HIGH + 0.07 * sin(t * 5.0 + i * 0.9), 0)
			# Run back along your own ribbon and it parts for you.
			if i >= NECK and flat(leader.global_position, to) < 1.1 and _along(i):
				to += _heading(i).cross(Vector3.UP) * (0.85 if i % 2 == 0 else -0.85)
		_wing(train[i], to, delta, 11.0 if st == &"ribbon" else 6.0)
	for p in perches:
		var fl: Array = p["flies"]
		for k in fl.size():
			var a := t * 1.1 + TAU * k / 3.0
			_wing(fl[k], (p["at"] as Vector3) + Vector3(cos(a) * 0.42, 1.12 + 0.1 * sin(t * 2.3 + k * 2.0), sin(a) * 0.42), delta, 4.5)
	for i in range(loose.size() - 1, -1, -1):
		var l := loose[i]
		l["t"] = float(l["t"]) - delta
		_wing(l["fly"], l["to"], delta, 2.2)
		if float(l["t"]) <= 0.0:
			var n: Node3D = l["fly"]["node"]
			var tw := n.create_tween()
			tw.tween_property(n, "scale", Vector3.ONE * 0.05, 0.2)
			tw.tween_callback(n.queue_free)
			loose.remove_at(i)


## Where in the trail number `i` flies.
func _spot(i: int) -> int:
	return mini(trail.size() - 1, int((0.75 + i * GAP) / STEP))


func _heading(i: int) -> Vector3:
	var k := maxi(1, _spot(i))
	var d := trail[maxi(0, k - 3)] - trail[mini(trail.size() - 1, k + 2)]
	d.y = 0.0
	return d.normalized()


## Is the leader running along the ribbon there (either way), rather than across it?
func _along(i: int) -> bool:
	var v: Vector3 = leader.get(&"velocity") if leader is CharacterBody3D else Vector3.ZERO
	v.y = 0.0
	return v.length() < 0.5 or absf(v.normalized().dot(_heading(i))) > 0.72


## One dragonfly on its way to `to`: nose along its flight, wings a blur.
func _wing(f: Dictionary, to: Vector3, delta: float, keen: float) -> void:
	var n: Node3D = f["node"]
	var was := n.global_position
	n.global_position = was.lerp(to, 1.0 - exp(-keen * delta))
	var way := n.global_position - was
	way.y *= 0.5
	if way.length() > 0.004:
		var b := Basis.looking_at(way.normalized(), Vector3.UP)
		n.basis = n.basis.orthonormalized().slerp(b, minf(1.0, delta * 12.0)).scaled(n.scale)
	f["beat"] = float(f["beat"]) + delta * 46.0
	var s := sin(float(f["beat"])) * 0.55
	(f["wl"] as Node3D).rotation.z = 0.15 + s
	(f["wr"] as Node3D).rotation.z = -0.15 - s


## From number `i` back they let go, whirl up and are gone.
func _snap(i: int) -> void:
	var first := maxi(i, train.size() - lose)
	for k in range(first, train.size()):
		var at: Vector3 = (train[k]["node"] as Node3D).global_position
		loose.append({"fly": train[k], "to": at + Vector3(randf_range(-3, 3), 4.5, randf_range(-3, 3)), "t": 0.9})
	train.resize(first)


# --- the water ----------------------------------------------------------------------------

## They go to the pool, and up it comes.
func _to_the_pool() -> void:
	st = &"spin"
	st_t = 0.0
	_hop_cue.visible = false
	for p in perches:
		for f in p["flies"]:
			train.append(f)
		p["flies"] = []
		if p["cue"] != null:
			(p["cue"] as Node3D).visible = false
	spout = Spout.make()
	add_child(spout)
	spout.global_position = eye
	spout.scale = Vector3.ONE * 0.19
	spout.call("grow", 0.02)
	say("Now ROUND the pool! RUN!")
	pony_act(&"hop")
	scene_cue(&"wing_flaps", -4.0)
	burst(eye + Vector3(0, 0.8, 0), TEAL, 12, 0.08)
	_arrows()


var _way_marks: Array[Decal] = []


## Round here: a ring of light on the grass, brighter ahead of you.
func _arrows() -> void:
	for k in 10:
		_way_marks.append(ground_cue(eye, TEAL, 0.5, 1.6))


func _ways_on() -> void:
	var a := _angle(player.global_position)
	var s := way_round if way_round != 0.0 else 1.0
	for k in _way_marks.size():
		var w := _way_marks[k]
		w.visible = st == &"spin"
		if w.visible:
			var b := a + s * (0.45 + 0.42 * k)
			w.global_position = on_ground(eye + Vector3(cos(b), 0, sin(b)) * RUN)
			w.scale = Vector3.ONE * (1.0 + 0.35 * sin(t * 9.0 - k * 1.1))


const RUN := 3.5
const TALL := 6.4


func _angle(p: Vector3) -> float:
	return atan2(p.z - eye.z, p.x - eye.x)


## All of it that moves, whatever the game is at.
func _whirl(delta: float) -> void:
	_calm = maxf(0.0, _calm - delta)
	cups.rotation.y += delta * (1.0 + 26.0 * power)
	var to := deg_to_rad(132.0 - 264.0 * power + (7.0 * sin(t * 31.0) * power if st != &"ribbon" else 0.0))
	needle.rotation.z = lerpf(needle.rotation.z, to, 1.0 - exp(-6.0 * delta))
	if st == &"ribbon" or spout == null:
		return
	_ring += delta * (2.5 + 5.0 * power) * -1.0
	if turn_kind == &"walks" and st in [&"spin", &"grab"]:
		var k := smoothstep(0.15, 0.5, power)
		eye = on_ground(c + Vector3(sin(t * 0.55), 0, cos(t * 0.43) - 1.0) * 1.5 * k)
	spout.global_position = eye + Vector3(0, 0.1, 0)
	spout.call("turn", delta * 4.0)
	var up := power if st in [&"spin", &"grab"] else maxf(0.0, 1.0 - st_t * 1.6) if st == &"rain" else 1.0
	_shown_up = move_toward(_shown_up, maxf(up, 0.06) if st != &"rain" else up, delta * (0.5 if st == &"spin" else 2.0))
	spout.call("grow", _shown_up)
	spout.visible = _shown_up > 0.01
	if int(t * 7.0) != int((t - delta) * 7.0) and spout.visible:
		var a := randf() * TAU
		puff(eye + Vector3(cos(a), 0.3, sin(a)) * Vector3(1.4, 1, 1.4), 0.5 + 0.7 * power, Color(0.85, 0.97, 1.0, 0.8), 0.9, 0.6)


var _shown_up := 0.0


func _spin(delta: float) -> void:
	_ways_on()
	var p := player.global_position
	var a := _angle(p)
	if not is_nan(_was_a):
		var da := angle_difference(_was_a, a)
		var r := flat(p, eye)
		if r > 1.7 and r < 6.2 and absf(da) < 0.5 and player_speed() > 2.0:
			_turned = lerpf(_turned, da / delta, 1.0 - exp(-4.0 * delta))
			# (Which way is up to you. Turned round, you undo it.)
			if way_round == 0.0 and absf(_turned) > 0.6:
				way_round = signf(_turned)
			if way_round != 0.0:
				if _turned * way_round < -0.8:
					way_round = -way_round
				power = clampf(power + da * way_round / TAU / laps, 0.0, 1.0)
		else:
			_turned = lerpf(_turned, 0.0, 1.0 - exp(-4.0 * delta))
	_was_a = a
	if absf(_turned) < 0.4:
		power = maxf(0.0, power - delta * 0.04)
	# She reads it off.
	var marks := [0.12, 0.42, 0.72]
	if _told < 3 and power >= marks[_told]:
		say(["Wing power... 0.5!", "9.3! That beats Thunderlane!", "It's working! FASTER!"][_told])
		pony_act([&"look", &"hop", &"hop"][_told])
		_told += 1
	_next_thing -= delta
	if _next_thing <= 0.0 and power > 0.08 and way_round != 0.0:
		_next_thing = float(by_tier(2.1, 1.75, 1.5)) * (1.6 if _gently() else 1.0) * randf_range(0.9, 1.15)
		_throw(a)
	if power >= 1.0:
		_all_up()


const FROG: Array[Color] = [Color(0.36, 0.72, 0.3), Color(0.5, 0.78, 0.28), Color(0.25, 0.6, 0.4)]
const THROWN: Array = [[&"imp_duck", 1.5], [&"barrel", 0.62], [&"late_frog", 1.3], [&"crate", 0.62]]
var _no := 0


## Out of the spout and round the ring at you.
func _throw(a: float) -> void:
	var what: Array = THROWN[_no % THROWN.size()]
	_no += 1
	var r := clampf(flat(player.global_position, eye), 2.4, 4.8)
	var n := model(what[0], eye + Vector3(0, 2.0, 0), what[1])
	if what[0] == &"late_frog":
		tint(n, FROG[0])
	things.append({"node": n, "a": a + way_round * TAU * 0.56, "r": r, "left": 3.6, "t": 0.0, "cue": ground_cue(eye, HOP, 0.8, 2.0)})
	scene_cue(&"whoosh_by", -14.0, 1.4)


func _things(delta: float) -> void:
	var touched := false
	for i in range(things.size() - 1, -1, -1):
		var o := things[i]
		var n: Node3D = o.node
		o.t = float(o.t) + delta
		o.left = float(o.left) - delta
		var k := clampf(float(o.t) / 0.45, 0.0, 1.0)
		o.a = float(o.a) - way_round * delta * (1.0 if _gently() else 1.7) / float(o.r)
		var at := on_ground(eye + Vector3(cos(o.a), 0, sin(o.a)) * float(o.r) * k)
		n.global_position = at + Vector3(0, 2.0 * (1.0 - k) + 1.6 * sin(k * PI) + 0.16 * absf(sin(float(o.t) * 9.0)) * k, 0)
		n.rotation = Vector3(0, -float(o.a) + (PI if way_round > 0.0 else 0.0), 0.25 * sin(float(o.t) * 9.0))
		(o.cue as Decal).global_position = at
		if float(o.left) <= 0.0 or st != &"spin":
			(o.cue as Node).queue_free()
			var tw := n.create_tween()
			tw.tween_property(n, "scale", Vector3.ONE * 0.02, 0.2)
			tw.tween_callback(n.queue_free)
			things.remove_at(i)
			continue
		if k >= 1.0 and _calm <= 0.0 and flat(player.global_position, at) < 0.72 and up_by() < 0.45:
			touched = true
			_hit = o
	if st == &"spin" and caught_by(touched, delta) and not _hit.is_empty():
		_calm = 1.4
		_splash(_hit)
		_hit = {}
		if misses < 3:
			say("Hop OVER the ducks!")
		fail()


var _hit := {}


## Hit twice, and what flies out comes slower and less often.
func _gently() -> bool:
	return eased or _hits >= 2


var _hits := 0


func _splash(o: Dictionary) -> void:
	_hits += 1
	power = maxf(0.0, power - (0.09 if _gently() else 0.16))
	o.left = 0.0
	jolt(0.25)
	scene_cue(&"bonk", -5.0)
	for k in 6:
		var a := TAU * k / 6.0
		puff(eye + Vector3(cos(a), 0.4, sin(a)) * Vector3(1.6, 1, 1.6), 1.2, Color(0.75, 0.93, 1.0, 0.9), 0.5, 0.6)


# --- somepony is in it ----------------------------------------------------------------------

func _all_up() -> void:
	st = &"grab"
	st_t = 0.0
	power = 1.0
	guest_a = _angle(player.global_position) + PI
	_hop_cue.visible = false
	guest_cue = ground_cue(eye, GOLD, 1.0, 2.4)
	for w in _way_marks:
		w.visible = false
	jolt(0.2)
	scene_cue(&"fanfare", -8.0)


## Three seconds of them going round overhead, then low enough to be had.
func _guest(delta: float) -> void:
	if guest == null:
		if not StageActor.may_stand(_who()):
			return
		guest = StageActor.spawn(self, _who(), eye + Vector3(0, 5.0, 0))
		if StageActor.out_there(get_tree(), _who()):
			guest.twin = true
		else:
			guest.only_one()
		guest.express(&"happy" if turn_kind == &"stays" else &"dazed", 0.0)
		guest.clip(&"gallop")
		say(_guest_says(0))
		show_mood(&"gasp", 2.0)
		BarkScript.game_line(guest, _guest_says(1))
	var low := smoothstep(0.2, 1.4, st_t)
	guest_a -= delta * GUEST_TURN * (0.72 if eased else 1.0)
	var r := lerpf(1.6, 2.9, low)
	var h := lerpf(4.8, 0.85, low) + 0.16 * sin(t * 4.0)
	var at := on_ground(eye + Vector3(cos(guest_a), 0, sin(guest_a)) * r)
	guest.global_position = at + Vector3(0, h, 0)
	guest.rotation = Vector3(0.25 * sin(t * 3.0), -guest_a, 0.35)
	guest_cue.global_position = at
	guest_cue.scale = Vector3.ONE * (1.0 + 0.15 * sin(t * 12.0))
	if low >= 0.95:
		var p := player.global_position
		if flat(p, at) < 1.15 and up_by() > 0.28:
			_got_her()
		elif landed() and _jumped and flat(p, at) < 3.2:
			_jumped = false
			scene_cue(&"spin_swish", -10.0)
	if up_by() > 0.4:
		_jumped = true


const GUEST_TURN := 1.75
var _jumped := false


## Hold of each other, up round the outside of it, and out at the top.
func _got_her() -> void:
	st = &"up"
	st_t = 0.0
	_ride_a = _angle(player.global_position)
	guest_cue.visible = false
	sound(&"bloom_fanfare", player.global_position)
	burst(player.global_position + Vector3(0, 1, 0), GOLD, 14, 0.15)
	say("That's NOT on the gauge!")
	pony_act(&"jump")


var _ride_a := 0.0
const UP_SECS := 1.7
const DOWN_SECS := 0.9
var _down := Vector3.INF


func _carry(delta: float) -> void:
	st_t += 0.0
	if st == &"up":
		var k := clampf(st_t / UP_SECS, 0.0, 1.0)
		_ride_a -= delta * lerpf(4.0, 11.0, k)
		var r := lerpf(2.6, 1.7, sin(k * PI))
		var at := eye + Vector3(cos(_ride_a), 0, sin(_ride_a)) * r + Vector3(0, 0.6 + (TALL - 0.2) * k * k, 0)
		ride(at)
		ride_facing(-_ride_a, 0.0, &"gallop")
		var b := _ride_a + PI
		guest.global_position = eye + Vector3(cos(b), 0, sin(b)) * r + Vector3(0, at.y - eye.y, 0)
		guest.rotation = Vector3(0, -b, 0.4)
		if k >= 1.0:
			st = &"rain"
			st_t = 0.0
			_from = at
			_down = on_ground(open_spot(eye + Vector3(cos(_ride_a), 0, sin(_ride_a)) * 3.6, 0.8, 2.0))
			_guest_from = guest.global_position
			_guest_to = on_ground(_down + (_down - eye).cross(Vector3.UP).normalized() * 1.7)
			_boom()
	else:
		var k := clampf(st_t / DOWN_SECS, 0.0, 1.0)
		if riding:
			ride(_from.lerp(_down, k) + Vector3(0, 2.2 * sin(k * PI) + (_from.y - _down.y) * (k - k * k) * 0.6, 0))
			if k >= 1.0:
				ride_end()
				jolt(0.2)
				scene_cue(&"rump_thud", -4.0)
		guest.global_position = _guest_from.lerp(_guest_to, k) + Vector3(0, 2.6 * sin(k * PI), 0)
		guest.rotation = Vector3(0, atan2(guest.global_position.x - _down.x, guest.global_position.z - _down.z), 0) if k >= 1.0 else Vector3(st_t * 7.0, 0, 0)
		if k >= 1.0 and _told < 10:
			_told = 10
			guest.clip(&"sit")
			guest.express(&"dazed_goofy")
			BarkScript.game_line(guest, _guest_says(2))
		if _told == 10 and st_t > DOWN_SECS + 1.1:
			_told = 11
			say("800 wing power! By HOOF!")
			pony_act(&"rear")
		if st_t > 0.25 and st_t < 2.4 and int(st_t * 11.0) != int((st_t - delta) * 11.0):
			_frog()
		if st_t > 3.6:
			win()


var _from := Vector3.ZERO
var _guest_from := Vector3.ZERO
var _guest_to := Vector3.ZERO


func _boom() -> void:
	jolt(0.35)
	sound(&"boom_big", eye)
	power = 1.0
	var top := eye + Vector3(0, TALL, 0)
	for k in 14:
		var a := TAU * k / 14.0
		var s := glow_sprite(&"puff", top, 1.7, Color(0.7, 0.93, 1.0, 0.95))
		var tw := s.create_tween()
		tw.tween_property(s, "global_position", top + Vector3(cos(a) * 3.4, 0.7 + 0.5 * (k % 3), sin(a) * 3.4), 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(s, "global_position:y", eye.y, 0.8).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(s, "scale", Vector3.ONE * 0.3, 0.8)
		tw.tween_callback(s.queue_free)
	for f in train:
		loose.append({"fly": f, "to": top + Vector3(randf_range(-6, 6), 3.0, randf_range(-6, 6)), "t": 1.2})
	train.clear()


## It rains frogs. And a duck, who does not mind.
func _frog() -> void:
	_no += 1
	var a := _no * 2.4
	var r := 1.8 + fmod(_no * 1.37, 3.6)
	var to := on_ground(c + Vector3(cos(a), 0, sin(a)) * r)
	var duck := _no % 6 == 0
	var n := model(&"imp_duck" if duck else &"late_frog", to + Vector3(0, 8.5, 0), 1.4 if duck else 1.1)
	n.rotation.y = a
	if not duck:
		tint(n, FROG[_no % 3])
	var tw := n.create_tween()
	tw.tween_property(n, "global_position:y", to.y, 0.75).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(puff.bind(to + Vector3(0, 0.2, 0), 0.8, Color(0.75, 0.93, 1.0, 0.9), 0.4, 0.4))
	tw.tween_callback(sound.bind(&"hoof_water", to))
	tw.tween_property(n, "scale", n.scale * Vector3(1.25, 0.6, 1.25), 0.07)
	tw.tween_property(n, "scale", n.scale, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Round the pool you are seen from without, the spout behind you: one key held is all the way round.
## Then from across the pool, when you go up.
func play_shot() -> Array:
	if st == &"ribbon":
		return LookHere.opening(self, _lit_at)
	if st == &"spin" or st == &"grab":
		var a := _angle(player.global_position)
		if is_nan(_look_a):
			_look_a = a
		_look_a = lerp_angle(_look_a, a, 1.0 - exp(-7.0 * get_process_delta_time()))
		var out := Vector3(cos(_look_a), 0, sin(_look_a))
		var high := 4.7 if st == &"spin" else 4.3
		# (Run wide, and it backs off with you.)
		_look_far = lerpf(_look_far, maxf(9.6, flat(player.global_position, eye) + 5.2), 1.0 - exp(-5.0 * get_process_delta_time()))
		return [eye + out * _look_far + Vector3(0, high, 0), eye + out * 1.6 + Vector3(0, 1.3 + (0.9 * power if st == &"spin" else 0.9), 0)]
	if st == &"rain":
		_look_for_end()
	if st == &"up" or st == &"rain" and st_t < 1.0:
		if _shot_at == Vector3.INF:
			var away := ((seat - c) * Vector3(1, 0, 1)).normalized()
			var points: Array[Vector3] = [eye + Vector3(0, 2.0, 0), eye + Vector3(0, 5.0, 0)]
			var fars: Array[float] = [9.0, 7.5]
			var ups: Array[float] = [1.2, 2.5]
			var turns: Array[float] = [0.0, 40.0, -40.0, 80.0, -80.0, 120.0, -120.0, 180.0]
			_shot_at = seen_from(eye + Vector3(0, 2.6, 0), -away, points, fars, ups, turns)
		if _shot_at != Vector3.ZERO and _shot_at != Vector3.INF:
			return [_shot_at, eye + Vector3(0, 3.4, 0)]
	if st == &"rain" and _end_at != Vector3.INF and guest != null and is_instance_valid(guest):
		return [_end_at, (player.global_position + guest.global_position) * 0.5 + Vector3(0, 1.3, 0)]
	return []


var _shot_at := Vector3.INF
var _look_a := NAN
var _look_far := 9.6
var _end_at := Vector3.INF


## The two of you and her, side by side: nopony behind anypony. One place looked at a frame.
func _look_for_end() -> void:
	if _end_k >= 6:
		return
	var a := _down
	var b := _guest_to
	var mid := (a + b) * 0.5
	var across := ((b - a) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, PI * 0.5)
	var turn: float = [0.0, PI, 0.35, -0.35, PI + 0.35, PI - 0.35][_end_k]
	_end_k += 1
	var p := on_ground(mid + across.rotated(Vector3.UP, turn) * 5.6) + Vector3(0, 1.7, 0)
	var v := -0.2 * absf(sin(turn))
	for q: Vector3 in [a, b, pony.global_position]:
		var to := q + Vector3(0, 1.1, 0)
		v += 1.0 if clear_view(p, to) and not drawn_between(p, to) else 0.0
	# (She belongs behind the two of you, not between you and the lens.)
	v += 0.8 if flat(p, pony.global_position) > flat(p, mid) else 0.0
	if v > _end_v:
		_end_v = v
		_end_at = p


var _end_k := 0
var _end_v := -INF


func ride_lost() -> void:
	super()
	if st == &"up":
		st = &"rain"
		st_t = DOWN_SECS
		_down = on_ground(player.global_position)
		_guest_from = guest.global_position
		_guest_to = on_ground(_down + Vector3(1.7, 0, 0))


# --- show -----------------------------------------------------------------------------

func demo_focus() -> Vector3:
	return c + Vector3(0, 0.9, 0) if _built else Vector3.INF


func show_from() -> Vector3:
	return LookHere.over(self, c, 9.0, 5.0) if _built else Vector3.INF


## She has wings: straight there, whatever a shore or a stone has to say about it.
func _go(to: Vector3, delta: float) -> void:
	pony_to(to, 8.0)
	var at := pony.global_position
	var left := (to - at) * Vector3(1, 0, 1)
	if left.length() > 0.3:
		at += left.normalized() * minf(left.length(), 8.0 * delta)
		pony.global_position = on_ground(at) + Vector3(0, 0.05, 0)
		pony_face(to)


func demo(delta: float, st: float) -> void:
	var a: Vector3 = perches[2]["at"]
	var b: Vector3 = perches[4]["at"]
	if _demo == 0:
		_demo = 1
		say("Dragonflies! Fall in!")
		scene_cue(&"wing_flaps", -8.0)
	elif _demo == 1:
		_go(a, delta)
		if flat(pony.global_position, a) < 1.2 or st > 2.6:
			_demo = 2
			_join(perches[2])
	elif _demo == 2:
		_go(b, delta)
		if flat(pony.global_position, b) < 1.2 or st > 4.0:
			_demo = 3
			_join(perches[4])
	elif _demo == 3 and st < 5.4:
		# Round the pool, her ribbon winding after her.
		var now := atan2(pony.global_position.z - c.z, pony.global_position.x - c.x)
		_go(on_ground(c + Vector3(cos(now + 0.8), 0, sin(now + 0.8)) * 2.9), delta)
	elif _demo == 3:
		_demo = 4
		pony_face(player.global_position)
		pony_act(&"hop")
		say("Longer! Mind your own tail!")
		for f in train:
			loose.append({"fly": f, "to": pony.global_position + Vector3(randf_range(-4, 4), 5.0, randf_range(-4, 4)), "t": 1.0})
		train.clear()


# --- play -----------------------------------------------------------------------------

func start_play() -> void:
	leader = player
	trail.clear()
	pony_to(seat, 5.0)
	_next_perch()
	_next_perch()
	_lit_at = INF * Vector3.ONE
	for p in perches:
		if not (p["flies"] as Array).is_empty() and (_lit_at == Vector3.INF or flat(p["at"], player.global_position) < flat(_lit_at, player.global_position)):
			_lit_at = p["at"]
	LookHere.at(self, _lit_at)


## The clump of them nearest you as your turn begins.
var _lit_at := Vector3.INF


func step(delta: float, _dist: float) -> void:
	st_t += delta
	match st:
		&"spin":
			_spin(delta)
			_things(delta)
		&"grab":
			_things(delta)
			_guest(delta)
		&"up", &"rain":
			_carry(delta)
	if pony != null and not pony.call("is_dashing"):
		pony_face(player.global_position)
	if st != &"ribbon":
		return
	_safe = maxf(0.0, _safe - delta)
	var p := player.global_position
	for q in perches:
		if not (q["flies"] as Array).is_empty() and flat(p, q["at"]) < 1.25 and up_by() < 1.6:
			_join(q)
			if train.size() >= goal:
				_to_the_pool()
				return
			_next_perch()
			break
	_ahead(delta)
	if up_by() > 0.4 and _touch_t < 0.0:
		caught_by(false, delta)
		return
	var touched := -1
	for i in range(NECK, train.size()):
		var at: Vector3 = (train[i]["node"] as Node3D).global_position
		if touched < 0 and _safe <= 0.0 and flat(p, at) < bite and not _along(i):
			touched = i
	if touched >= 0:
		_bit = touched
	if caught_by(touched >= 0, delta) and _bit < train.size():
		_safe = 2.0
		puff((train[_bit]["node"] as Node3D).global_position, 1.2, Color(1, 1, 1, 0.8), 0.5, 0.4)
		_snap(_bit)
		say(["Eep! Hop OVER them!", "Tangled! Hop it!"].pick_random())
		fail()


## Which of them you ran into.
var _bit := 0


## THE PIECE OF IT YOU ARE ABOUT TO RUN INTO swells and bobs up, from the better part of a second off: that is what
## to hop, and when. (It all looked alike, and the ribbon that crosses your way is behind you till you turn.)
## And the grass under it lights orange: the size of a dragonfly alone was hardly to be seen (filmed 2026-12-25).
func _ahead(delta: float) -> void:
	var p := player.global_position
	var v := ((player as CharacterBody3D).velocity if player is CharacterBody3D else Vector3.ZERO) * Vector3(1, 0, 1)
	var on := v.length() > 2.0
	var next := Vector3.INF
	var next_far := INF
	for i in train.size():
		var n: Node3D = train[i]["node"]
		var hot := false
		if on and i >= NECK:
			var off := (n.global_position - p) * Vector3(1, 0, 1)
			var far := off.dot(v.normalized())
			hot = far > 0.0 and far < v.length() * 0.75 and (off - v.normalized() * far).length() < 0.9 and not _along(i)
			if hot and far < next_far:
				next_far = far
				next = n.global_position
		var was := n.scale.x
		var to := 1.9 if hot else 1.0
		if absf(was - to) > 0.01:
			n.scale = Vector3.ONE * lerpf(was, to, 1.0 - exp(-14.0 * delta))
	if _hop_cue != null:
		_hop_cue.visible = next != Vector3.INF
		if _hop_cue.visible:
			_hop_cue.global_position = on_ground(next)


func reset_round() -> void:
	pony_act(&"startle")


func make_easier() -> void:
	bite = 0.28
	goal = maxi(7, goal - 4)
	laps *= 0.75


func count() -> String:
	return "%d/%d" % [mini(train.size(), goal), goal] if st == &"ribbon" and phase == &"play" else ""


func task() -> String:
	match st:
		&"spin":
			return "Circle the water, jump what comes"
		&"grab":
			return "Jump and grab the pony"
		&"up", &"rain":
			return "Hold on tight"
	return "Get more, jump over your trail" if train.size() > 3 and phase == &"play" else "Run to the ringed dragonflies"


func bot(want_win: bool) -> Dictionary:
	if not _built or phase != &"play" or st in [&"up", &"rain"]:
		return {"to": c if _built and not _show_live else Vector3.INF}
	var p := player.global_position
	if not want_win and train.size() >= 9:
		return {"to": (train[NECK + 1]["node"] as Node3D).global_position}
	if st == &"spin":
		var a := _angle(p)
		var s := way_round if way_round != 0.0 else 1.0
		var on := eye + Vector3(cos(a + s * 0.75), 0, sin(a + s * 0.75)) * RUN
		for o in things:
			var far := angle_difference(a, float(o.a)) * s * float(o.r)
			if want_win and far > 0.1 and far < 2.1 and float(o.t) > 0.45 and absf(flat(p, eye) - float(o.r)) < 1.3:
				return {"to": on, "jump": up_by() < 0.1}
		return {"to": on}
	if st == &"grab":
		if guest == null or st_t < 1.2:
			return {"to": Vector3.INF, "eyes": eye + Vector3(0, 2, 0), "watch": true}
		# She comes round to you: up, as she does.
		var a := _angle(p)
		var stand := eye + Vector3(cos(a), 0, sin(a)) * 2.9
		var coming := fposmod(guest_a - a, TAU)
		if flat(p, stand) > 0.6:
			return {"to": stand}
		return {"to": Vector3.INF, "jump": coming < 0.6 and coming > 0.15 and up_by() < 0.1, "still": true, "eyes": guest.global_position}
	var to := Vector3.INF
	var near := INF
	for q in perches:
		if not (q["flies"] as Array).is_empty() and flat(p, q["at"]) < near:
			near = flat(p, q["at"])
			to = q["at"]
	if to == Vector3.INF:
		return {"to": c}
	var way := to - p
	way.y = 0.0
	way = way.normalized()
	for i in range(NECK, train.size()):
		var off: Vector3 = (train[i]["node"] as Node3D).global_position - p
		off.y = 0.0
		var ahead := off.dot(way)
		if ahead > 0.2 and ahead < 1.7 and not _along(i) and (off - way * ahead).length() < 0.8:
			return {"to": to, "jump": up_by() < 0.1}
	return {"to": to}
