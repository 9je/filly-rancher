extends "res://char_games/char_game.gd"
## SUNSET SHIMMER: through the mirror, and she has a crown on that is not hers.
## 1. Four standing glasses in a ring. She gallops into one and it stays open behind her for a moment: jump in after her and you
##    come flying out of another, on her tail. Too slow and it shuts in your face (soft fail); she leans out and laughs.
## 2. One of two (turn_kind):
##    THE CROWN. It flies off her head on to yours, and now SHE is after YOU: there is always one glass open, and she comes out
##    of it a moment after you do. Caught, she has it back, and it drops over her eyes: bump her and it is yours again.
##    The last one shuts on her nose.
##    DOWN AND DOWN. She lays one glass on the grass and hangs another in the sky over it. In you go, and out of the
##    sky, and in again, faster each time, and she slides the glass about: lean, and be over it. Beside it is grass (soft
##    fail). Till she slides it under her own hooves.
## No button.
##
## THE WIKI ("Equestria Girls" and its gallery; looked at 2026-12-30): she takes Twilight's crown out of the bedroom by night, leaves a
## copy, and is chased along the halls; she looks back, winks, and backs into the glass, and the crown falls in after her. The crown
## is gold with a pink star of a gem, and too big for anypony but the one it was made for.
## (Rewritten 2026-12-21, N37 "sunset's game is dumb as rocks": it was "walk to the mirror that is glowing", three times.
## 2026-12-30: after that it was the first part and no more.)

const LookHere := preload("res://world/look_here.gd")
const MIRRORS := 4
const RING := 6.2
const GLASS := Color(0.62, 0.72, 0.9)
const RIPPLE := Color(0.4, 0.95, 1.0)
const HER_SPEED := 5.6

var mirrors: Array[Vector3] = []
var faces: Array[Vector3] = []
var glass: Array[Node3D] = []
var waves: Array[Sprite3D] = []
## run (she is off to `cur`), open (its glass is open behind her), shut (it closed on you)
var st: StringName = &"run"
var st_t := 0.0
var cur := 0
var open_len := 3.0
var hops := 0
var need := 3
## &"chase", &"crown", &"fall"
var part_now: StringName = &"chase"
static var _last_turn := -1
var turn_kind: StringName = &"crown"
const PROPS: Array[StringName] = [&"mirror", &"ss_crown"]
var _shown := 0
var _set_up := false
var mid := Vector3.ZERO
var toward := Vector3.BACK


func begin() -> void:
	_last_turn = next_visit(_last_turn)
	turn_kind = [&"crown", &"fall"][_last_turn]


func arena_size() -> float:
	return RING + 1.0


## Setup waits for the first frame: by then everything is in the tree and positions are real.
func _process_game(delta: float, dist: float) -> void:
	if not _set_up:
		if not read_ahead(PROPS):
			super(delta, INF)
			return
		_set_up = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	show_seconds = 4.6
	timeout = 45.0
	open_len = by_tier(3.0, 2.5, 2.1)
	need = by_tier(3, 3, 4)
	if pony != null:
		pony.set(&"scene_hold", true)
	wears(&"ss_crown")
	mid = arena(arena_size())
	toward = player.global_position - mid
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.BACK
	for i in MIRRORS:
		# On the diagonals, so none stands between you and the ring as you walk up.
		var out := toward.rotated(Vector3.UP, TAU * (i + 0.5) / MIRRORS)
		var at := open_spot(mid + out * RING, 1.1, 5.0, mirrors, 4.0)
		var face := mid - at
		face.y = 0.0
		face = face.normalized() if face.length() > 0.5 else -out
		mirrors.append(at)
		faces.append(face)
		_build_mirror(at, face)
	pony_to(_front(1), 4.0)


func demo(_d: float, s: float) -> void:
	_animate()
	if _shown == 0 and (flat(pony.global_position, _front(1)) < 0.8 or s > 2.4):
		_shown = 1
		cur = 1
		_vanish(1)
	elif _shown == 1 and s >= 3.0:
		_shown = 2
		_flash(3)
		_appear(3)
		say("Keep up!")


## The first glass she makes for, lit: that one.
var _that_one: Node3D


func start_play() -> void:
	# (The far one: she is in the picture still when you have read whom to follow. The near one had her gone in a second.)
	var far := 0
	for i in MIRRORS:
		if flat(_front(i), pony.global_position) > flat(_front(far), pony.global_position):
			far = i
	_run_to(far)
	_that_one = marker(_front(cur))
	LookHere.at(self, mirrors[cur])


func step(delta: float, _dist: float) -> void:
	st_t += delta
	_animate()
	if is_instance_valid(_that_one) and hops > 0:
		_that_one.queue_free()
	if part_now == &"crown":
		_crown(delta)
		return
	if part_now == &"fall":
		_fall(delta)
		return
	match st:
		&"run":
			if flat(pony.global_position, _front(cur)) < 2.6:
				magic(0.5)
			# In she goes (or, held up on the way for any reason, in she goes anyway).
			if flat(pony.global_position, _front(cur)) < 0.8 or st_t > 4.0:
				_vanish(cur)
				st = &"open"
				st_t = 0.0
		&"open":
			if _through(cur):
				_follow()
			elif st_t > _window():
				st = &"shut"
				st_t = 0.0
				sound(&"delivery_thud", mirrors[cur])
				fail()
		&"shut":
			if st_t > 1.0 and not pony.visible:
				_appear(cur)
				pony_act(&"laugh")
			if st_t > 2.0:
				_run_to(cur)


## How long this glass stays open: a little less after every one you make.
func _window() -> float:
	return open_len * (1.0 - 0.055 * hops) * (1.6 if eased else 1.0)


## You come out of another glass at the pace you went in, the lens turned with you.
func _follow() -> void:
	hops += 1
	var e := _next(cur)
	_come_out(e)
	_appear(e, 2.6)
	if hops >= need:
		part_now = turn_kind
		hops = 0
		if turn_kind == &"crown":
			_snatch()
		else:
			_lay_out()
		return
	_run_to(_next(e))


func _come_out(e: int) -> void:
	_flash(cur)
	_flash(e)
	var speed := maxf(player_speed(), 3.0)
	player.global_position = _front(e) + faces[e] * 0.7 + Vector3(0, 0.1, 0)
	if player is CharacterBody3D:
		(player as CharacterBody3D).velocity = faces[e] * speed
	var yaw := atan2(-faces[e].x, -faces[e].z)
	if player.has_method("face"):
		player.call("face", yaw)
	var r := _find_rig() if is_inside_tree() else null
	if r != null and r.has_method("reset_look"):
		r.call("reset_look", yaw)


## Any glass but `k`.
func _next(k: int) -> int:
	return (k + 1 + randi() % (MIRRORS - 1)) % MIRRORS


func _run_to(k: int) -> void:
	cur = k
	st = &"run"
	st_t = 0.0
	pony.visible = true
	pony_to(_front(k), HER_SPEED)


func reset_round() -> void:
	pass


func make_easier() -> void:
	pass  # `eased`: a glass stays open longer, she is slower after you, you fall slower.


# --- the crown ----------------------------------------------------------------------------------------

const PINK := Color(1.0, 0.5, 0.85)
var crown: Node3D
var _crown_from := Vector3.ZERO
var _behind := 0.0
var _out_of := -1
var _hers: Decal


func _go(to: StringName) -> void:
	st = to
	st_t = 0.0


## Off her head and on to yours.
func _snatch() -> void:
	cur = -1
	wears_no_more()
	_crown_from = pony.global_position + Vector3(0, 1.9, 0)
	crown = model(&"ss_crown", _crown_from, 1.0)
	pony_act(&"startle")
	show_mood(&"oh", 1.5)
	scene_cue(&"pop_up", -5.0)
	_go(&"fly")


func _crown(delta: float) -> void:
	var p := player.global_position
	match st:
		&"fly", &"back":
			var k := clampf(st_t / 0.55, 0.0, 1.0)
			crown.global_position = _crown_from.lerp(p + Vector3(0, 1.75, 0), k) + Vector3(0, sin(k * PI) * 1.2, 0)
			crown.rotation.y = TAU * 2.0 * k
			if k < 1.0:
				return
			crown.visible = false
			you_wear(&"ss_crown")
			sound(&"dig_gem_7", p)
			burst(p + Vector3(0, 1.7, 0), PINK, 10, 0.05)
			show_mood(&"angry", 30.0)
			if st == &"fly":
				say("Hey! That's MINE!")
			_open_one()
			_go(&"hunt")
			# (She has to believe it first: time to turn and see which glass.)
			_behind = 1.1 + turn_secs(mirrors[cur])
		&"hunt":
			_hunt(delta)
		&"gloat":
			pony_face(p)
			crown.global_position = pony.global_position + Vector3(0, 1.62 + 0.03 * sin(t * 9.0), 0)
			crown.rotation.z = 0.18 * sin(t * 6.0)
			_hers.global_position = pony.global_position
			if st_t > 0.7 and flat(p, pony.global_position) < 1.5:
				_hers.visible = false
				scene_cue(&"bonk", -5.0, 1.3)
				pony_act(&"shake")
				_crown_from = crown.global_position
				_go(&"back")
		&"shut":
			if st_t > 0.12 and st_t - delta <= 0.12:
				# (Her nose, from the other side.)
				scene_cue(&"bonk", 0.0)
				jolt(0.2)
				_flash(cur)
				var root := glass[cur].get_parent() as Node3D
				var tw := root.create_tween()
				for j in 4:
					tw.tween_property(root, "rotation:z", 0.1 * pow(-0.6, j), 0.07)
				tw.tween_property(root, "rotation:z", 0.0, 0.07)
			elif st_t > 1.1 and not pony.visible:
				_appear(cur, 0.9)
				show_mood(&"dazed", 4.0)
				scene_cue(&"dazed_stars", -10.0)
			elif st_t > 1.9:
				say("Keep it. It itches.")
				win()


## The open one: far from her, near enough to you, never the one you came out of.
func _open_one() -> void:
	var best := -INF
	var k := 0
	for i in MIRRORS:
		if i == _out_of:
			continue
		var her := _behind_you(i)
		var score := her - 0.5 * flat(mirrors[i], player.global_position) + randf() * 2.5
		if score > best:
			best = score
			k = i
	cur = k
	sound(&"capture_charge", mirrors[k])


## How far out of the way of you and glass `i` she stands.
func _behind_you(i: int) -> float:
	var h := pony.global_position
	var q := Geometry2D.get_closest_point_to_segment(Vector2(h.x, h.z), Vector2(player.global_position.x, player.global_position.z), Vector2(mirrors[i].x, mirrors[i].z))
	return q.distance_to(Vector2(h.x, h.z)) * 2.0


func _hunt(delta: float) -> void:
	_behind -= delta
	var p := player.global_position
	if _through(cur):
		hops += 1
		var was := cur
		var last: bool = hops >= by_tier(5, 6, 7)
		_out_of = _next(cur)
		_come_out(_out_of)
		sound(StringName("dig_gem_%d" % clampi(hops, 1, 9)), player.global_position)
		pony.visible = false
		pony_to(pony.global_position, 1.0)
		pony.global_position = on_ground(mirrors[was] - faces[was] * 0.8)
		if last:
			cur = _out_of
			_go(&"shut")
			return
		_open_one()
		_behind = by_tier(1.25, 1.0, 0.8) * (1.4 if eased else 1.0) + 0.6 * turn_secs(mirrors[cur])
		return
	if _behind > 0.0:
		if pony.visible:
			pony_face(p)
		return
	if not pony.visible:
		_flash(_out_of)
		_appear(_out_of, 0.6)
		show_mood(&"angry", 30.0)
		if hops == 2:
			say("Get back here!")
	pony_to(p, by_tier(4.5, 4.9, 5.3) * (0.8 if eased else 1.0))
	if flat(p, pony.global_position) < 1.05 and up_by() < 0.9:
		you_wear_no_more()
		crown.visible = true
		pony_to(pony.global_position, 1.0)
		pony_act(&"laugh")
		show_mood(&"smug", 30.0)
		say(["Ha! ...Who turned off the sun?", "Mine! ...Where did you go?"][misses % 2])
		if _hers == null:
			_hers = ground_cue(pony.global_position, PINK, 1.3, 2.2)
		_hers.visible = true
		hops = maxi(0, hops - 1)
		_go(&"gloat")
		fail()


# --- down and down --------------------------------------------------------------------------------------

const TOP := 7.2
const WIDE := 4.2
const CATCH := 1.4
var side := Vector3.RIGHT
var gx := 0.0
var _gto := 0.0
var _x := 0.0
var _y := 0.0
var _vy := 0.0
var laps := 0
var _first := true
var many := 8
var _her_y := INF
var _her_x := 0.0
var _under: Node3D
var _twirl := 0.0


## One glass on the grass, one in the sky; the other two go.
func _lay_out() -> void:
	cur = -1
	side = toward.cross(Vector3.UP).normalized()
	many = by_tier(7, 8, 10)
	for i in [2, 3]:
		var root := glass[i].get_parent() as Node3D
		puff(root.global_position + Vector3(0, 1.3, 0), 2.4, Color(RIPPLE, 0.9), 0.5, 0.6)
		root.visible = false
	for i in 2:
		var root := glass[i].get_parent() as Node3D
		var tw := root.create_tween().set_parallel()
		tw.tween_property(root, "global_transform", _lying(i, 0.0), 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	pony_to(_her_post(), 6.0)
	magic(1.2)
	say("Okay, try THIS one.")
	scene_cue(&"whoosh_by", -6.0)
	_go(&"lay")


func _her_post() -> Vector3:
	return on_ground(mid - toward * 2.6 + side * 1.0)


## Glass 0 flat on its back in the grass, glass 1 on its face in the sky. (Its long way lies along `side`.)
func _lying(i: int, x: float) -> Transform3D:
	var up := Vector3.UP if i == 0 else Vector3.DOWN
	var bas := Basis(side.cross(up), side, up) if side.cross(up).cross(side).dot(up) > 0.0 else Basis(-side.cross(up), side, up)
	var at := on_ground(mid) + side * x + Vector3(0, 0.16 if i == 0 else TOP, 0)
	return Transform3D(bas, at - side * 1.35)


func _set_glass() -> void:
	(glass[0].get_parent() as Node3D).global_transform = _lying(0, gx)


func _fall(delta: float) -> void:
	tint(glass[0], RIPPLE, 0.9 + 0.2 * sin(t * 9.0))
	tint(glass[1], RIPPLE, 0.7)
	for i in 2:
		waves[i].visible = st != &"lay" and st != &"end"
		waves[i].scale = Vector3(0.85, 1.15, 1.0) * (1.0 + 0.08 * sin(t * 8.0 + i * 2.0))
	if st != &"lay" and st != &"end":
		gx = move_toward(gx, _gto, delta * 7.5)
		_set_glass()
	match st:
		&"lay":
			if st_t > 1.0:
				if _hers == null:
					_hers = ground_cue(mid, RIPPLE, 1.7, 2.2)
				_go(&"in")
		&"in":
			_gto = 0.0
			_hers.visible = true
			pony_face(player.global_position)
			if st_t > 0.4 and flat(player.global_position, mid) < 1.2:
				_hers.visible = false
				_x = clampf((player.global_position - mid).dot(side), -0.8, 0.8)
				_vy = by_tier(3.2, 3.6, 4.0)
				_twirl = 0.0
				_first = true
				_drop()
				_go(&"down")
		&"down":
			_down(delta)
		&"both":
			_both(delta)
		&"end":
			if st_t > 1.0:
				say("Okay! Okay. You win.")
				pony_act(&"laugh")
				win()


## Out of the sky with you; and where will the glass be by the time you are down?
func _drop() -> void:
	_y = TOP - 0.2
	scene_cue(&"whoosh_by", -12.0, 0.8 + 0.05 * laps)
	_flash_flat(TOP - 0.1, _x)
	var secs := TOP / _speed()
	var most := clampf((secs - 0.6) * 3.6 + 1.0, 1.4, 3.1) * (0.8 if eased else 1.0)
	if laps >= many - 1:
		return
	if _first:
		# (Straight down again the first time: the lens is still on its way round to where it sees you from.)
		_first = false
		_gto = 0.0
	else:
		# (So far from where YOU come out, not from the middle: it was more than anypony can run in the time.)
		var far := most * randf_range(0.6, 1.0)
		var way := 1.0 if randf() < 0.5 else -1.0
		_gto = _x + far * (way if absf(_x + far * way) < 3.3 else -way)
		HornGlow.cast(pony, 0.6)
	if _under == null:
		_under = drop_cue(mid, true, 0.8)
	_under.visible = true


func _speed() -> float:
	return (_vy + by_tier(0.25, 0.3, 0.36) * laps) * (0.8 if eased else 1.0)


func _down(delta: float) -> void:
	_y -= _speed() * delta
	_x = clampf(_x + ride_wish().dot(side) * 5.0 * delta, -WIDE, WIDE)
	_twirl += delta * 3.0
	ride(on_ground(mid) + side * _x + Vector3(0, _y, 0))
	ride_facing(atan2(-side.x, -side.z), 0.25 * sin(_twirl), &"struggle")
	_under.global_position = on_ground(mid + side * _x) + Vector3(0, 0.05, 0)
	drop_fill(_under, 1.0 - _y / TOP)
	pony_face(on_ground(mid) + side * _x)
	if _y > 0.2:
		return
	if absf(_x - gx) > CATCH:
		_under.visible = false
		ride_end()
		scene_cue(&"rump_thud")
		jolt(0.2)
		puff(player.global_position + Vector3(0, 0.2, 0), 1.6, Color(0.85, 0.8, 0.65, 0.8), 0.3, 0.6)
		pony_act(&"laugh")
		laps = maxi(0, laps - (1 if eased else 2))
		_go(&"in")
		fail()
		return
	laps += 1
	sound(StringName("dig_gem_%d" % clampi(laps, 1, 9)), player.global_position)
	_flash_flat(0.3, _x)
	# (Out of the one in the sky just as far off its middle as you went into the other.)
	_x -= gx
	if laps >= many:
		# It has slid under her own hooves.
		_under.visible = false
		_her_x = gx
		_her_y = 0.0
		_go(&"both")
		_y = TOP - 0.2
		_gto = 0.0
		show_mood(&"oh", 6.0)
		scene_cue(&"fall_whistle", -5.0, 1.2)
		return
	_drop()
	if laps == many - 1:
		say("Hold still, you little...")
		_gto = clampf((_her_post() - mid).dot(side), -3.0, 3.0)
		pony_to(on_ground(mid + side * _gto - toward * 1.3), 4.0)


## She too, a little behind you: round twice, and then there is no glass.
func _both(delta: float) -> void:
	var v := _speed()
	_y -= v * delta
	_her_y -= v * delta
	_x = lerpf(_x, -0.9, 1.0 - exp(-3.0 * delta))
	_her_x = lerpf(_her_x, 0.9, 1.0 - exp(-3.0 * delta))
	if st_t < 1.9:
		if _y < 0.2:
			_y += TOP - 0.4
			_flash_flat(0.3, _x)
		if _her_y < 0.2:
			_her_y += TOP - 0.4
			_flash_flat(TOP - 0.1, _her_x)
	elif _y < 0.05 and _her_y < 0.05 or st_t > 4.0:
		ride_end()
		scene_cue(&"rump_thud")
		pony.global_position = on_ground(mid + side * 0.9)
		pony_up(0.0)
		show_mood(&"dazed", 1.0)
		for i in 2:
			puff(mid + side * (0.9 - 1.8 * i) + Vector3(0, 0.3, 0), 1.8, Color(0.85, 0.8, 0.65, 0.8), 0.4, 0.6)
			puff((glass[i].get_parent() as Node3D).global_position, 2.6, Color(RIPPLE, 0.9), 0.5, 0.6)
			(glass[i].get_parent() as Node3D).visible = false
		_go(&"end")
		return
	_y = maxf(_y, 0.0)
	_her_y = maxf(_her_y, 0.0)
	ride(on_ground(mid) + side * _x + Vector3(0, _y, 0))
	ride_facing(atan2(-side.x, -side.z), 0.25 * sin(st_t * 5.0), &"struggle")
	pony.global_position = on_ground(mid + side * _her_x)
	pony_up(_her_y)
	pony_face(player.global_position)


func ride_lost() -> void:
	super()
	if part_now == &"fall" and st in [&"down", &"both"]:
		if _under != null:
			_under.visible = false
		laps = mini(laps, many - 2)
		_go(&"in")


func _flash_flat(y: float, x: float) -> void:
	var r := glow_sprite(&"ring", on_ground(mid) + side * x + Vector3(0, y, 0), 0.8, RIPPLE)
	r.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	r.rotation.x = PI * 0.5
	var tw := r.create_tween()
	tw.tween_property(r, "scale", Vector3.ONE * 2.6, 0.4).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(r, "modulate:a", 0.0, 0.4)
	tw.tween_callback(r.queue_free)


## It begins with all four glasses, her, and you in one picture (strangers saw a blank mirror and no pony, 2026-12-31).
const OPENS := 3.4


func play_shot() -> Array:
	if part_now == &"chase" and play_t < OPENS and hops == 0 and st in [&"run", &"open"]:
		return LookHere.wide(self, player.global_position, _front(cur), OPENS)
	shot_fades = true
	# Falling is seen from one side, a little from above, so that the glass in the grass is a glass and not a line.
	if part_now == &"fall" and st in [&"down", &"both", &"end"]:
		var g := on_ground(mid)
		return [g + toward * 11.0 + Vector3(0, 5.6, 0), g + Vector3(0, 3.0, 0)]
	return []


func can_ask() -> bool:
	return part_now == &"chase" and super()


func can_act() -> bool:
	return false


func count() -> String:
	match part_now:
		&"crown":
			return "%d/%d" % [hops, by_tier(5, 6, 7)] if st != &"gloat" else ""
		&"fall":
			return "%d/%d" % [mini(laps, many), many]
	return "%d/%d" % [hops, need]


func task() -> String:
	match part_now:
		&"crown":
			return "Bump her, take the crown" if st == &"gloat" else "Escape through the open mirror"
		&"fall":
			return "Steer into the mirror below" if st in [&"down", &"both", &"end"] else "Jump into the mirror below"
	return "Follow Sunset into the lit mirror"


func bot(want_win: bool) -> Dictionary:
	if not _set_up or phase != &"play":
		return {}
	if part_now == &"crown":
		if st == &"gloat":
			return {"to": pony.global_position}
		if st != &"hunt" or cur < 0 or not want_win:
			return {"to": player.global_position}
		# (From behind it: round the frame first, and in by the front.)
		var rel := (player.global_position - mirrors[cur]) * Vector3(1, 0, 1)
		if rel.dot(faces[cur]) < 0.2:
			var by := faces[cur].cross(Vector3.UP) * (1.0 if rel.dot(faces[cur].cross(Vector3.UP)) >= 0.0 else -1.0)
			return {"to": mirrors[cur] + by * 1.8 + faces[cur] * (1.4 if rel.dot(by) > 1.2 else rel.dot(faces[cur]) - 0.2)}
		return {"to": mirrors[cur] - faces[cur] * 0.6, "look": mirrors[cur] + Vector3(0, 1, 0)}
	if part_now == &"fall":
		if st == &"in":
			return {"to": mid}
		if st == &"down":
			return {"to": on_ground(mid) + side * (_gto if want_win else -signf(_gto + 0.01) * WIDE)}
		return {}
	if not want_win:
		return {"to": player.global_position}
	if st == &"run":
		# On her tail, not through a glass that is still shut.
		return {"to": _front(cur) + faces[cur] * 1.4, "look": _front(cur) + Vector3(0, 1, 0)}
	if st == &"open":
		return {"to": mirrors[cur] - faces[cur] * 0.6, "look": mirrors[cur] + Vector3(0, 1, 0)}
	return {"to": _front(cur) + faces[cur] * 2.0}


# --- pieces ---------------------------------------------------------------------------

func _front(i: int) -> Vector3:
	return on_ground(mirrors[i] + faces[i] * 0.5)


## Are you at glass `i`, inside its frame, and going in (not strolling past it)?
func _through(i: int) -> bool:
	var rel := player.global_position - mirrors[i]
	rel.y = 0.0
	var deep := rel.dot(faces[i])
	if deep > 0.7 or deep < -0.8 or (rel - faces[i] * deep).length() > 0.95:
		return false
	var v: Vector3 = player.get(&"velocity") if player is CharacterBody3D else Vector3.ZERO
	v.y = 0.0
	return v.dot(-faces[i]) > 0.8


func _build_mirror(at: Vector3, face: Vector3) -> void:
	var root := model(&"mirror", at, 1.0, face)
	var g := part(&"mirror_glass", root)
	tint(g, GLASS, 0.15)
	glass.append(g)
	# The ripple: a ring of light spreading over the glass.
	var w := glow_sprite(&"ring", Vector3.ZERO, 1.0, RIPPLE)
	w.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	w.reparent(root, false)
	w.position = Vector3(0, 1.35, 0.1)
	w.visible = false
	waves.append(w)


## In dots, over a moment (shaders/dither.gdshaderinc): switched whole, a mirror as tall as she is blinked (2026-12-25).
var _shows: Array[float] = []
func _aside(i: int, on: bool) -> void:
	while _shows.size() < MIRRORS:
		_shows.append(1.0)
	var want := 0.0 if on else 1.0
	if _shows[i] == want:
		return
	_shows[i] = move_toward(_shows[i], want, get_physics_process_delta_time() / 0.2)
	var root := glass[i].get_parent() as Node3D
	root.visible = _shows[i] > 0.0
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		m.set_instance_shader_parameter(&"dither_fade", _shows[i])


## An open glass burns bright and its ring of light draws in as it closes; the rest are glass.
func _animate() -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	for i in MIRRORS:
		# The one you just flew out of stands between you and the lens: it steps aside until the
		# lens has come round its front.
		if part_now == &"fall":
			continue
		if cam != null:
			var rel := cam.global_position - mirrors[i]
			_aside(i, rel.dot(faces[i]) < 0.3 and flat(cam.global_position, mirrors[i]) < 4.0)
		var on := i == cur and (st == &"open" and phase == &"play" or phase == &"show" and _shown == 1)
		var w := waves[i]
		w.visible = on
		if on:
			var left := clampf(1.0 - st_t / _window(), 0.0, 1.0)
			w.scale = Vector3(0.25 + 0.95 * left, 0.35 + 1.3 * left, 1.0)
			w.modulate.a = 1.0
			tint(glass[i], RIPPLE, 0.6 + 0.5 * left + 0.15 * sin(t * 12.0))
		elif i == cur and st == &"run" and phase == &"play" and hops == 0:
			# (The first she makes for is the lit one, glass and all: it was gray in a gold ring. Not open yet: no ripple.)
			tint(glass[i], RIPPLE, 0.6)
		else:
			tint(glass[i], GLASS, 0.15)


func _flash(k: int) -> void:
	sound(&"sparkle", mirrors[k])
	for j in 2:
		var r := glow_sprite(&"ring", mirrors[k] + faces[k] * 0.15 + Vector3(0, 1.35, 0), 1.0, RIPPLE)
		var tw := r.create_tween()
		tw.tween_interval(0.12 * j)
		tw.tween_property(r, "scale", Vector3.ONE * 3.0, 0.5).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(r, "modulate:a", 0.0, 0.5)
		tw.tween_callback(r.queue_free)


func _vanish(k: int) -> void:
	pony.visible = false
	pony_to(pony.global_position, 1.0)
	pony.global_position = on_ground(mirrors[k] - faces[k] * 0.8)
	_flash(k)


## Out of glass `k`, `ahead` metres clear of it.
func _appear(k: int, ahead := 0.5) -> void:
	pony.global_position = on_ground(_front(k) + faces[k] * ahead)
	pony.visible = true
	pony_face(pony.global_position + faces[k])
	magic(0.7, [], true)
	pony_act(&"hop")
