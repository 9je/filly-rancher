extends "res://char_games/char_game.gd"
## COCO POMMEL: her scarf, Rarity's gift. White wind streaks blow one way across the meadow, and a
## gust has it off her neck. Run it down (no button): the first few times you are nearly on it, it
## slips off again downwind. Then the big gust: up it goes, high as a kite, and comes down slowly,
## swinging from side to side over its own shadow. Be under it when it lands and it comes down round
## your own neck; anywhere else and the next gust has it up again (soft fail). On the way home the wind has one more
## try at it, quicker this time. Then walk it home to
## her, and she winds it on.
## SHOW: the gust, the scarf, and she reaches after it.
## THE HATS (every other time): the big gust has been at her work basket first. Up go the hats, and come down one after another
## all over the meadow, each over its own ring. Be under each: they go one on another on your head. One in the grass goes
## up again (soft fail). Then the scarf, with all of them on.
## (The wiki, "Rarity Takes Manehattan", looked at 2026-12-30: she sews all night for somepony who shouts at her, and gives
## Rarity the one thing she made for herself.)
## (2026-12-22: it was run up and press E, nine seconds.)

const LookHere := preload("res://world/look_here.gd")
const NEARLY := 2.6
const UNDER := 1.35
const SCARF := Color(0.35, 0.8, 0.85)
const UP_HIGH := 9.0
const RISE := 1.1

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
var wind := Vector3(1, 0, 0)
var scarf: Node3D
var segs: Array[Node3D] = []
var worn: Node3D
var _sk: Skeleton3D
var _sk_of: Node3D
var rest_ring: Node3D
var streaks: Array[Node3D] = []
## worn, rest, warn, fly, kite (up and coming down), yours, caught
var st: StringName = &"worn"
var st_t := 0.0
var fly_from := Vector3.ZERO
var fly_to := Vector3.ZERO
var fly_len := 0.9
var rest_len := 1.8
var teases := 3
var fall_len := 4.6
var drift_from := Vector3.ZERO
var drift_to := Vector3.ZERO
var shadow: Decal
var _swing := 1.0
var rng := RandomNumberGenerator.new()
static var _last_turn := -1
var turn_kind: StringName = &"scarf"
const HATS: Array[StringName] = [&"cr_boater", &"vg_cap", &"ap_hat", &"vg_bellhat", &"aj_hat"]
const HAT_COLORS: Array[Color] = [Color(1.0, 0.95, 0.85), Color(1.0, 0.55, 0.7), Color(0.95, 0.8, 0.55), Color(0.55, 0.75, 1.0), Color(0.95, 0.75, 0.45)]
## {"n", "to", "from", "t" (till it lands), "secs", "cue", "k" (which on your head, or -1)}
var hats: Array[Dictionary] = []
var _on_you := 0
var _last_lands := 0.0


func begin() -> void:
	timeout = 45.0
	_last_turn = next_visit(_last_turn)
	turn_kind = [&"scarf", &"hats"][_last_turn]
	teases = by_tier(4, 5, 6) - (3 if turn_kind == &"hats" else 0)
	one_more = turn_kind == &"scarf"
	fall_len = by_tier(4.6, 4.2, 3.8)
	show_seconds = 3.6


func arena_size() -> float:
	return 8.0


## (The scarf comes down over your head.)
func stands_back() -> float:
	return 6.0


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		if turn_kind == &"hats" and not read_ahead(HATS):
			super(delta, INF)
			return
		_built = true
		_build()
	super(delta, dist)
	if worn.visible:
		_wrap_neck()


func _build() -> void:
	rng.seed = 1077
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(arena_size())
	if flat(home, pony.global_position) > 0.5:
		pony_to(home, 4.0)
	var to_p := player.global_position - home
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	wind = _wind_dir()
	scarf = Node3D.new()
	add_child(scarf)
	worn = model(&"scarf_worn", pony.global_position)
	tint(worn, SCARF, 0.12)
	for k in 5:
		var c := SCARF if k % 4 != 0 else Color(1.0, 0.55, 0.7)
		var sg := part(&"scarf_seg", scarf, Vector3(0, 0, 0.46 * k))
		tint(sg, c, 0.45)
		if k % 4 == 0:
			# Tassels at both ends.
			var fr := part(&"scarf_fringe", sg, Vector3(0, 0, -0.25 if k == 0 else 0.25))
			fr.rotation.y = PI if k == 0 else 0.0
			tint(fr, c, 0.45)
		segs.append(sg)
	for k in 14:
		var s := model(&"wind_curl", Vector3.ZERO)
		tint(s, Color(0.95, 0.99, 1.0), 0.35)
		s.look_at(s.global_position + wind, Vector3.UP) if s.is_inside_tree() else null
		streaks.append(s)
		_reset_streak(s, rng.randf() * 20.0)
	rest_ring = marker(home, Color(1.0, 0.85, 0.3))
	rest_ring.scale = Vector3(1.2, 1, 1.2)
	rest_ring.visible = false
	shadow = ground_paint(home, Color(0.05, 0.12, 0.2, 0.75), 1.0)
	shadow.visible = false
	_wear()


## Downwind is open: the bearing with the longest clear run from her.
func _wind_dir() -> Vector3:
	for a in [0.0, PI, 0.7, -0.7, PI - 0.7, PI + 0.7]:
		var d := right.rotated(Vector3.UP, a)
		if open_line(home, home + d * 14.0) and is_open(home + d * 14.0, 1.0):
			return d
	return right


func _reset_streak(s: Node3D, along: float) -> void:
	var side := Vector3(-wind.z, 0, wind.x)
	var p := home - wind * 10.0 + wind * along + side * rng.randf_range(-9.0, 9.0)
	s.global_position = on_ground(p) + Vector3(0, rng.randf_range(0.4, 2.4), 0)
	s.look_at(s.global_position + wind, Vector3.UP)


func _wear() -> void:
	st = &"worn"
	scarf.global_position = pony.global_position + Vector3(0, 1.05, 0)


func _lift(dist_m: float, shy := Vector3.ZERO) -> void:
	st = &"fly"
	st_t = 0.0
	rest_ring.visible = false
	fly_from = scarf.global_position
	var side := Vector3(-wind.z, 0, wind.x) * rng.randf_range(-1.5, 1.5)
	var tgt := fly_from + (wind + shy).normalized() * dist_m + side
	# Too far from her: the wind swings round and blows it back (it never leaves the meadow).
	if flat(tgt, home) > 16.0:
		wind = -wind
		tgt = fly_from + wind * dist_m + side
	fly_to = open_spot(tgt, 0.8, 4.0)
	# (Lit from the moment it is off: strangers took it for a ribbon in the grass, 2026-12-31.)
	rest_ring.visible = true
	rest_ring.global_position = on_ground(fly_to) + Vector3(0, 0.05, 0)
	sound(&"ui_move", fly_from)


func _joint(k: int, flap: float) -> Vector3:
	# (In a loose S, and waving at both ends: dead straight, it was a painted board.)
	return Vector3(sin(k * 1.5 + t * 3.0 * flap) * 0.2, sin(t * 12.0 + k * 1.2) * 0.09 * flap * (k + 1.0), 0.44 * k - 0.23)


## The wound scarf on her neck, following it as she nods and hops.
func _wrap_neck() -> void:
	var who := player if st == &"yours" else pony
	if who != _sk_of:
		_sk = null
		_sk_of = who
	var at := who.global_position + way_of(who) * 0.3 + Vector3(0, 1.15, 0)
	var up := Vector3.UP
	if _sk == null:
		var all := who.find_children("*", "Skeleton3D", true, false)
		_sk = all[0] as Skeleton3D if not all.is_empty() else null
	if _sk != null:
		var lo := _sk.find_bone("DEF_Neck")
		var hi := _sk.find_bone("DEF_Head")
		if lo < 0 or hi < 0:
			lo = _sk.find_bone("Neck")
			hi = _sk.find_bone("Head")
		if lo >= 0 and hi >= 0:
			var a := _sk.global_transform * _sk.get_bone_global_pose(lo).origin
			var b := _sk.global_transform * _sk.get_bone_global_pose(hi).origin
			at = a.lerp(b, 0.4)
			up = (b - a).normalized()
	var x := up.cross(way_of(who)).normalized()
	worn.global_transform = Transform3D(Basis(x, up, x.cross(up)), at)


func _scarf(delta: float) -> void:
	st_t += delta
	# Round her neck it is the wound scarf; loose, one strip of knit bending through its joints.
	var on_her := st == &"worn" or st == &"caught" or st == &"yours"
	worn.visible = on_her
	scarf.visible = not on_her
	var flap := 1.0 if st == &"fly" or st == &"warn" else 0.08
	for k in segs.size():
		var a := _joint(k, flap)
		var b := _joint(k + 1, flap)
		segs[k].position = (a + b) * 0.5
		segs[k].rotation = Vector3(-atan2(b.y - a.y, b.z - a.z), atan2(b.x - a.x, b.z - a.z), 0)
	scarf.look_at(scarf.global_position + wind, Vector3.UP)
	match st:
		&"worn":
			scarf.global_position = pony.global_position + Vector3(0, 1.05, 0)
		&"fly":
			var k := clampf(st_t / fly_len, 0.0, 1.0)
			var p := fly_from.lerp(on_ground(fly_to) + Vector3(0, 0.1, 0), k)
			p.y += sin(k * PI) * 1.6
			p += Vector3(-wind.z, 0, wind.x) * sin(k * TAU) * 0.6
			scarf.global_position = p
			if k >= 1.0:
				st = &"rest"
				st_t = 0.0
				rest_ring.visible = true
				rest_ring.global_position = on_ground(scarf.global_position) + Vector3(0, 0.05, 0) + scarf.global_basis.z * 0.4
		&"rest":
			pass
		&"kite":
			_kiting()
		&"yours":
			pass
		&"warn":
			scarf.global_position.y = ground(scarf.global_position.x, scarf.global_position.z) + 0.1 + absf(sin(st_t * 20.0)) * 0.15
	# The steady wind: streaks run downwind and wrap.
	for s in streaks:
		var spd := 9.0 if st == &"warn" or st == &"fly" else 5.0
		s.global_position += wind * spd * delta
		if (s.global_position - home).dot(wind) > 12.0:
			_reset_streak(s, 0.0)


func demo(delta: float, s: float) -> void:
	if st == &"worn" and s > 0.8:
		_lift(7.0)
		pony_act(&"startle")
	if s > 2.2 and s < 2.3:
		pony_face(scarf.global_position)
		pony_to(home + wind * 1.5, 2.0)
	_scarf(delta)


func start_play() -> void:
	say("My scarf!")
	LookHere.at(self, scarf.global_position)


func step(delta: float, _dist: float) -> void:
	_scarf(delta)
	_tower()
	match st:
		&"rest", &"warn":
			var d := flat(player.global_position, scarf.global_position)
			if teases <= 0 and turn_kind == &"hats" and hats.is_empty():
				_hats_up()
			elif teases <= 0:
				_up()
			elif d < NEARLY and st_t > 0.15:
				# All but on it, and it is off again.
				teases -= 1
				found += 1
				var away := (scarf.global_position - player.global_position) * Vector3(1, 0, 1)
				_lift(rng.randf_range(4.5, 6.0), away.normalized() * 0.8)
				puff(on_ground(scarf.global_position) + Vector3(0, 0.3, 0), 1.2, Color(1, 1, 1, 0.8))
				scene_cue(&"whoosh_by", -10.0, 1.5)
				pony_act(&"startle")
			elif st == &"rest" and st_t >= rest_len * 2.0:
				st = &"warn"
				st_t = 0.0
			elif st == &"warn" and st_t >= 0.45:
				_lift(rng.randf_range(3.0, 4.0))
		&"hats":
			_shower(delta)
		&"yours":
			# Round your neck, till you are home with it.
			var home_way := flat(player.global_position, pony.global_position)
			if one_more and st_t > 0.4:
				# The wind is not done with it.
				one_more = false
				fall_len *= 0.86
				scarf.global_position = player.global_position + Vector3(0, 1.3, 0)
				say("Not again!")
				_up()
			elif home_way < 2.7:
				_give()
			elif home_way > 30.0:
				fail()
		&"caught":
			if st_t > 0.9:
				win()


var one_more := true


## How often it has slipped you (and a good face for each).
var found := 0


# --- high as a kite -----------------------------------------------------------------------

func _up() -> void:
	st = &"kite"
	st_t = 0.0
	rest_ring.visible = false
	fly_from = scarf.global_position
	drift_from = on_ground(scarf.global_position)
	# Never down on top of you: somewhere else in the meadow, in the open.
	var best := home
	var most := -INF
	for k in 12:
		var a := TAU * k / 12.0 + rng.randf() * 0.4
		var p := home + Vector3(sin(a), 0, cos(a)) * rng.randf_range(3.6, 6.6)
		if not is_open(p, 0.9) or not open_line(home, p):
			continue
		var far := flat(p, player.global_position)
		var v := (minf(far, 8.0) if far > 4.6 else -9.0) - (4.0 if under_tree(p, 2.6) else 0.0)
		if v > most:
			most = v
			best = p
	drift_to = on_ground(best)
	_swing = 1.0 if rng.randf() < 0.5 else -1.0
	shadow.visible = true
	sound(&"boom_launch", fly_from)
	burst(fly_from + Vector3(0, 0.4, 0), Color(0.9, 0.98, 1.0), 12, 0.2)
	pony_act(&"startle")
	show_mood(&"oh", 2.0)


# --- the hats -------------------------------------------------------------------------------

func _hats_up() -> void:
	st = &"hats"
	st_t = 0.0
	rest_ring.visible = false
	scarf.global_position = on_ground(home) + Vector3(0, 60.0, 0)
	sound(&"boom_launch", pony.global_position)
	scene_cue(&"whoosh_by", -4.0)
	pony_act(&"startle")
	show_mood(&"oh", 3.0)
	say("Not the hats!")
	_last_lands = 2.2


## One hat a tick goes up; each comes down so long after the last, never too far from there to run.
func _toss_hat(n: Node3D) -> void:
	var prev := player.global_position if hats.is_empty() else hats[-1].to as Vector3
	var best := home
	var most := -INF
	for k in 10:
		var a := rng.randf() * TAU
		var p := home + Vector3(sin(a), 0, cos(a)) * rng.randf_range(2.4, 6.4)
		if not is_open(p, 0.8):
			continue
		var v := -absf(flat(p, prev) - 5.0)
		if v > most:
			most = v
			best = p
	_last_lands = maxf(_last_lands + by_tier(1.9, 1.65, 1.45) * (1.3 if eased else 1.0), 2.4)
	var to := on_ground(best)
	hats.append({"n": n, "from": pony.global_position + Vector3(0, 1.2, 0), "to": to, "t": _last_lands, "secs": _last_lands,
		"cue": drop_cue(to, true, UNDER), "k": -1})


func _shower(delta: float) -> void:
	_last_lands -= delta
	var many: int = by_tier(3, 4, 5)
	if _thrown < many:
		var i := _thrown
		_thrown += 1
		var n := model(HATS[i], pony.global_position, 1.35)
		tint(n, HAT_COLORS[i])
		_toss_hat(n)
	pony_face(player.global_position)
	for h in hats:
		if int(h.k) >= 0 or h.cue == null:
			continue
		h.t = float(h.t) - delta
		var k := clampf(1.0 - float(h.t) / float(h.secs), 0.0, 1.0)
		var n: Node3D = h.n
		var to: Vector3 = h.to
		# Up in a moment, and down like a leaf.
		var up := clampf(k * float(h.secs) / 0.9, 0.0, 1.0)
		var fall := clampf(1.0 - float(h.t) / 2.3, 0.0, 1.0)
		var at := (h.from as Vector3).lerp(to + Vector3(0, UP_HIGH, 0), up)
		if fall > 0.0:
			at = to + Vector3(sin(fall * 8.0) * 0.9 * (1.0 - fall), lerpf(UP_HIGH, 1.6, fall), 0)
		n.global_position = at
		n.rotation = Vector3(0.25 * sin(t * 3.0), t * 3.0, 0.3 * sin(fall * 8.0) * (1.0 - fall))
		(h.cue as Node3D).visible = fall > 0.0
		drop_fill(h.cue, fall)
		if float(h.t) > 0.0:
			continue
		if flat(player.global_position, to) <= UNDER * (1.35 if eased else 1.0):
			(h.cue as Node3D).queue_free()
			h.cue = null
			h.k = _on_you
			_on_you += 1
			found += 1
			sound(StringName("dig_gem_%d" % clampi(_on_you * 2, 1, 9)), to)
			burst(to + Vector3(0, 1.7, 0), HAT_COLORS[_on_you - 1], 8, 0.05)
			if _on_you >= many:
				say("Your head! ...And my scarf!")
				scarf.global_position = on_ground(home) + Vector3(0, 0.1, 0)
				_up()
			return
		# In the grass: up it goes again, after the others.
		(h.cue as Node3D).queue_free()
		puff(to + Vector3(0, 0.3, 0), 1.0, Color(1, 1, 1, 0.8))
		hats.erase(h)
		h.n.global_position = to
		_toss_hat(n)
		hats[-1].from = to
		fail()
		return


## How many of them have gone up.
var _thrown := 0


## They go one on another, and lean after you as you run.
func _tower() -> void:
	if _on_you == 0:
		return
	var body := player as CharacterBody3D
	var v := body.velocity * Vector3(1, 0, 1) if body != null else Vector3.ZERO
	_sway = _sway.lerp(-v * 0.018, 0.12)
	var on := _your_crown()
	# (Your head goes down and they go with it; the higher ones not so far, or they would be before your nose.)
	var up := on.basis.y.normalized().slerp(Vector3.UP, 0.3)
	for h in hats:
		var k := int(h.k)
		if k < 0:
			continue
		var n: Node3D = h.n
		n.global_position = on.origin + up * 0.27 * k + _sway * float(k + 1) * (0.6 + 0.4 * k)
		n.global_basis = (Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, atan2(way_of(player).x, way_of(player).z) + 0.4 * sin(k * 2.0))
			* Basis(Vector3.BACK, 0.08 * sin(t * 5.0 + k) * k)).scaled(n.scale)


## The top of your head as it is held now, up along it. (They were set down over where you stand: as you bowed to her at the end
## the whole tower stayed in the air beside your ear. Film, 2026-12-31.)
var _your_sk: Skeleton3D = null
var _your_head := -1
var _on_head := Transform3D.IDENTITY


func _your_crown() -> Transform3D:
	var stood := Transform3D(Basis(Vector3.UP, atan2(way_of(player).x, way_of(player).z)), player.global_position + way_of(player) * 0.42 + Vector3(0, 1.62, 0))
	if not is_instance_valid(_your_sk):
		_your_head = -1
		var v := player.get(&"visuals") as Node3D
		for sk: Skeleton3D in (v if v != null else player).find_children("*", "Skeleton3D", true, false):
			_your_head = maxi(sk.find_bone("Head"), sk.find_bone("DEF_Head"))
			if _your_head >= 0:
				_your_sk = sk
				# Where that is on a head held as the rig has it.
				_on_head = (sk.global_transform * sk.get_bone_global_rest(_your_head)).affine_inverse() * stood
				break
	if _your_head < 0:
		return stood
	return (_your_sk.global_transform * _your_sk.get_bone_global_pose(_your_head) * _on_head).orthonormalized()


func outro_step(delta: float) -> void:
	super(delta)
	_tower()
	# (And the scarf on her neck: it was left standing on the paving behind her as she came up to you.)
	if worn != null and worn.visible:
		_wrap_neck()


var _sway := Vector3.ZERO


## Where its shadow is `k` of the way down: it swings out to one side, then the other, less each time.
func _drift(k: float) -> Vector3:
	var way := (drift_to - drift_from) * Vector3(1, 0, 1)
	var side := way.normalized().cross(Vector3.UP) if way.length() > 0.1 else right
	return on_ground(drift_from.lerp(drift_to, smoothstep(0.0, 0.85, k)) + side * _swing * sin(k * TAU * 1.5) * 2.3 * (1.0 - k))


func _kiting() -> void:
	if st_t < RISE:
		var u := st_t / RISE
		scarf.global_position = fly_from + Vector3(0, UP_HIGH * sin(u * PI * 0.5), 0)
		shadow.global_position = on_ground(scarf.global_position)
		shadow.scale = Vector3.ONE * lerpf(1.0, 0.45, u)
		return
	var k := clampf((st_t - RISE) / (fall_len * (1.35 if eased else 1.0)), 0.0, 1.0)
	var at := _drift(k)
	scarf.global_position = at + Vector3(0, lerpf(UP_HIGH, 1.35, k), 0)
	scarf.rotation.z = sin(k * TAU * 1.5) * 0.5 * (1.0 - k)
	# The nearer the ground, the wider and brighter where it will be.
	shadow.global_position = at
	shadow.scale = Vector3.ONE * lerpf(0.45, 1.25, k)
	rest_ring.visible = k > 0.35
	rest_ring.global_position = on_ground(drift_to) + Vector3(0, 0.05, 0)
	if k < 1.0:
		return
	shadow.visible = false
	rest_ring.visible = false
	if flat(player.global_position, at) <= UNDER * (1.4 if eased else 1.0):
		st = &"yours"
		st_t = 0.0
		found += 2
		sound(&"sparkle", at)
		sound(&"dig_gem_7", at)
		burst(at + Vector3(0, 1.4, 0), SCARF, 14, 0.12)
		if player.has_method("play_once"):
			player.call("play_once", &"jump")
		pony_act(&"hop")
		pony_face(player.global_position)
		ground_cue(pony.global_position, Color(1.0, 0.85, 0.4), 1.7, 2.6)
	else:
		puff(at + Vector3(0, 0.3, 0), 1.2, Color(1, 1, 1, 0.8))
		fail()


## Off your neck and onto hers.
func _give() -> void:
	st = &"caught"
	st_t = 0.0
	pony_face(player.global_position)
	pony_act(&"nod")
	sound(&"sparkle", pony.global_position)
	for i in 5:
		glint(pony.global_position + Vector3(randf_range(-0.5, 0.5), 1.5 + 0.15 * i, randf_range(-0.5, 0.5)), SCARF)


func can_ask() -> bool:
	return st != &"hats" and st != &"kite" and super()


func can_act() -> bool:
	return false


func act() -> void:
	pass


## The next gust has it up again, from where it lies.
func reset_round() -> void:
	pony_act(&"shake")
	if st == &"hats":
		return
	scarf.global_position = on_ground(scarf.global_position) + Vector3(0, 0.1, 0)
	teases = 0
	st = &"rest"
	st_t = 0.0


func make_easier() -> void:
	rest_len = 3.0
	teases = mini(teases, 1)
	fly_len = 1.5


func count() -> String:
	return "%d/%d" % [mini(_on_you, by_tier(3, 4, 5)), by_tier(3, 4, 5)] if st == &"hats" else ""


func task() -> String:
	match st:
		&"kite":
			return "Stand under the falling scarf"
		&"hats":
			return "Stand under every falling hat"
		&"yours", &"caught":
			return "Take the scarf to her"
	return "Run and catch the flying scarf"


func bot(want_win: bool) -> Dictionary:
	if scarf == null or phase == &"show":
		return {}
	if st == &"yours":
		return {"to": pony.global_position}
	if st == &"hats":
		for h in hats:
			if int(h.k) < 0:
				return {"to": h.to} if want_win else {"to": (h.to as Vector3) + (home - (h.to as Vector3)).normalized() * 5.0}
		return {}
	if st == &"kite":
		if want_win:
			return {"to": shadow.global_position if st_t < RISE + fall_len * 0.5 else drift_to}
		return {"to": drift_to + (drift_to - home).normalized() * 4.0}
	return {"to": scarf.global_position}


func play_shot() -> Array:
	return LookHere.opening(self, scarf.global_position) if is_instance_valid(scarf) and st in [&"worn", &"fly", &"rest", &"warn"] else []
