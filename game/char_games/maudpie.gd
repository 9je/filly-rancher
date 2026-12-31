extends "res://char_games/char_game.gd"
## MAUD PIE: FETCH, WITH A PET ROCK.
##   1. FETCH: Boulder is on his cushion, in his collar. She throws him. "Fetch." He is a rock. So it
##      is you who goes: E lifts him onto your back, E by the cushion puts him on it.
##   2. AMONG FRIENDS: she throws him where the other rocks are. He bounces off two of them and lies
##      down. Only one of them wears a collar. Lift a wrong one: "This is not Boulder." (soft fail)
##   3. UP: she barely nods, and he goes straight up and does not come down. She is beside you now;
##      nopony saw her come. She waits. So do you. Take his cushion (E), and when his shadow shows on
##      the grass be under it: he bounces, and he bounces, and he stays. Dropped, he makes a dent;
##      kick him back up (E).
##      The skill of it: quicker each time, a longer run each time, and from the third the breeze has
##      him: his shadow slides across the grass while he falls, and you go with it.
## No luck in it: every throw is seen from start to finish, and the shadow is under him all the way.
## (2026-12-24, owner: "Maud pie mini game reads random prop": it was a post with a slider and a pond.)

const LIFT_R := 1.5
const GIVE_R := 2.0
const CATCH_R := 1.15
## The shadow lies still for the last of the fall: that far down. (It slid out from under whoever had just got there,
## 2026-12-25: two and a half seconds of warning, and still a step short.)
const SETTLES := 0.85
var catch_r := CATCH_R
const SEAT := 0.13
const COLLAR := Color(0.55, 0.8, 1.0)

var dir := Vector3.BACK
var right := Vector3.RIGHT
var mid := Vector3.ZERO
var home := Vector3.ZERO      # where she stands
var bed := Vector3.ZERO       # where his cushion lies
var boulder: Node3D
var cushion: Node3D
var others: Array[Node3D] = []
var spots: Array[Vector3] = []
var cue: Decal
var shade: Decal
## Where he comes down and when: it is full as he lands, and as wide as it counts. (A pale blue light on the grass, beside a
## blue cushion, did not say either. 2026-12-25.)
var land: Node3D

## &"" (her show), lie, back (he is on your back), pause, throw, up, wait, fall, hop, down, end.
var st: StringName = &""
var st_t := 0.0
var good := 0
var throws := 3
var catches := 4
var caught := 0
var has_cushion := false
var fall_time := 2.4

var _built := false
var _mp_demo := 0
var _mp_path: Array[Vector3] = []
var _mp_hits: Array[Node3D] = []
var _mp_seg := 0
var _mp_seg_t := 0.0
var _mp_seg_len := 0.0
var _mp_spin := 0.0
var _mp_from := Vector3.ZERO
var _mp_to := Vector3.ZERO
## Where his shadow starts, how far it slides, and how long this fall takes.
var _mp_drift := Vector3.ZERO
var _mp_fall := 2.4
var _mp_look := Vector3.INF
var _mp_came := false
var _mp_late := 0.0
## She looks at a wrong rock for a while. You are not to lift another meanwhile.
var _mp_frown := 0.0
var _mp_said := {}


func begin() -> void:
	timeout = 75.0
	show_seconds = 5.2
	catches = by_tier(4, 5, 6)
	fall_time = by_tier(2.4, 2.15, 1.9)
	catch_r = by_tier(1.2, 1.2, 1.1)


func arena_size() -> float:
	return 6.5


## (All round you: seen from further back.)
func stands_back() -> float:
	return 7.0


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, show_dist(dist))


func _build() -> void:
	mid = arena(arena_size())
	var to_p := (player.global_position - mid) * Vector3(1, 0, 1)
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3.BACK
	right = Vector3(-dir.z, 0, dir.x)
	# Her place, on the far side: the cloth her sister packed, her lunch, her hammer, his cushion.
	home = open_spot(mid - dir * 3.0, 0.9, 3.0)
	var cloth := open_spot(home - right * 2.0 - dir * 0.6, 0.9, 1.5)
	if flat(cloth, home) > 1.4:
		model(&"picnic_blanket", cloth, 0.8, dir)
		model(&"maud_lunch", cloth + Vector3(0, 0.06, 0) + dir * 0.25, 1.15, dir)
	model(&"maud_hammer", on_ground(home - dir * 0.75 + right * 0.9), 1.1, dir + right * 0.6)
	bed = on_ground(home + dir * 1.15 + right * 0.55)
	cushion = model(&"maud_cushion", bed, 1.0, dir)
	boulder = model(&"maud_boulder", bed + Vector3(0, SEAT, 0), 1.0, dir)
	# The rocks she has already found, out on the one side; the one in the hat has met Pinkie.
	var kinds: Array[StringName] = [&"maud_rock_a", &"maud_rock_hat", &"maud_rock_b", &"maud_rock_c", &"maud_rock_b", &"maud_rock_a"]
	var laid := [Vector2(-3.9, 1.2), Vector2(-2.3, 3.1), Vector2(-4.5, 2.9), Vector2(-3.1, 4.3), Vector2(-1.3, 4.5), Vector2(-2.6, -0.1)]
	for i in kinds.size():
		var p := on_ground(mid + right * (laid[i] as Vector2).x + dir * (laid[i] as Vector2).y)
		if not is_open(p, 0.4) or not open_line(mid, p):
			continue
		var hat := kinds[i] == &"maud_rock_hat"
		var o := model(kinds[i], p, 1.0 + 0.12 * (i % 3), dir.rotated(Vector3.UP, 0.3 if hat else i * 1.7 - 2.0))
		o.set_meta(&"hat", hat)
		others.append(o)
	pony_to(home, 6.0)
	pony_face(mid)
	_mp_look = home.lerp(mid, 0.35) + Vector3(0, 0.7, 0)


func demo_focus() -> Vector3:
	return _mp_look if _mp_look != Vector3.INF else super()


func _set_st(s: StringName) -> void:
	st = s
	st_t = 0.0


# --- her show -----------------------------------------------------------------------------

func demo(delta: float, s: float) -> void:
	_mp_fly(delta)
	if _mp_demo < 2 and pony.call("is_dashing") and s < 6.0:
		# (Her show begins when she is in her place: it runs its whole length from there.)
		_mp_late = s
		show_seconds = 5.2 + s
	s -= _mp_late
	if _mp_demo == 0:
		_mp_demo = 1
		pony_face(mid)
	elif _mp_demo == 1 and s >= 0.9 and not pony.call("is_dashing"):
		_mp_demo = 2
		pony_face(mid + right * 2.0)
		say("Fetch.")
	elif _mp_demo == 2 and s >= 1.6:
		_mp_demo = 3
		_mp_throw(_plain_spot(), [])
	elif _mp_demo == 3:
		_mp_look = _mp_look.lerp(boulder.global_position.lerp(pony.global_position, 0.45) + Vector3(0, 0.5, 0), 1.0 - exp(-3.0 * delta))
		if s >= 3.9:
			_mp_demo = 4
			pony_face(player.global_position)
			say("He is thinking.")


## A plain bit of grass on her other side.
func _plain_spot() -> Vector3:
	return open_spot(mid + right * 2.4 + dir * 1.6, 0.7, 3.0)


func start_play() -> void:
	# (Whatever of her show was not seen out: he is lying where he fell.)
	if _mp_demo < 3:
		_mp_throw(_plain_spot(), [])
	while not _mp_path.is_empty():
		_mp_fly(0.05)
	shade = ground_paint(mid, Color(0.05, 0.05, 0.12, 0.0), 1.0)
	shade.visible = false
	land = drop_cue(mid, true, catch_r / 0.9)
	land.visible = false
	cue = ground_cue(boulder.global_position, Color(1.0, 0.85, 0.3), 0.8)
	_mp_lie()


func _mp_lie() -> void:
	_set_st(&"lie")
	# The first time he is lit; among the others you have eyes (and the light when it drags on).
	cue.visible = good == 0 or eased
	cue.global_position = on_ground(boulder.global_position)


# --- a rock in the air --------------------------------------------------------------------

## From his cushion, over her nose, to `to`, by way of the tops of `off` (rocks he bounces off).
func _mp_throw(to: Vector3, off: Array[Node3D]) -> void:
	pony_face(off[0].global_position if not off.is_empty() else to)
	# (Throwing is no reason to look any different.)
	show_mood(&"deadpan", 2.5)
	pony_act(&"rear")
	sound(&"ui_move", pony.global_position)
	_mp_path = [boulder.global_position, pony.global_position + way_of(pony) * 0.75 + Vector3(0, 1.5, 0)]
	_mp_hits = [null, null]
	for o in off:
		_mp_path.append(o.global_position + Vector3(0, 0.38, 0))
		_mp_hits.append(o)
	_mp_path.append(on_ground(to))
	_mp_hits.append(null)
	_mp_seg = 0
	_mp_seg_t = 0.0
	_mp_seg_len = 0.4


func _mp_fly(delta: float) -> void:
	if _mp_path.is_empty():
		return
	_mp_seg_t += delta
	var a := _mp_path[_mp_seg]
	var b := _mp_path[_mp_seg + 1]
	var k := clampf(_mp_seg_t / _mp_seg_len, 0.0, 1.0)
	var high := 0.15 if _mp_seg == 0 else flat(a, b) * 0.22 + 0.25
	boulder.global_position = a.lerp(b, k) + Vector3(0, 4.0 * high * k * (1.0 - k), 0)
	_mp_spin += delta * (3.0 if _mp_seg == 0 else 11.0)
	boulder.rotation.x = _mp_spin
	if k < 1.0:
		return
	_mp_seg += 1
	_mp_seg_t = 0.0
	var hit := _mp_hits[_mp_seg]
	if hit != null:
		scene_cue(&"rock_plonk", 0.0, 1.25 + 0.15 * _mp_seg)
		burst(b, Color(0.9, 0.9, 0.95), 5, 0.04)
		var tw := hit.create_tween()
		tw.tween_property(hit, "rotation:z", 0.22, 0.08)
		tw.tween_property(hit, "rotation:z", 0.0, 0.25)
	if _mp_seg < _mp_path.size() - 1:
		_mp_seg_len = clampf(flat(b, _mp_path[_mp_seg + 1]) / 6.5, 0.4, 1.1)
		return
	_mp_path.clear()
	_mp_thud(b, 0.10)


## Down, and that is that.
func _mp_thud(at: Vector3, kick: float) -> void:
	boulder.global_position = at
	_mp_spin = 0.0
	# (His collar toward you, near enough: he is not hiding.)
	boulder.basis = Basis.looking_at(-(dir.rotated(Vector3.UP, 0.4)), Vector3.UP)
	scene_cue(&"rock_plonk", 0.0, 0.8)
	for i in 3:
		puff(at + Vector3(sin(i * 2.1), 0.2, cos(i * 2.1)) * 0.35, 0.9, Color(0.8, 0.72, 0.58, 0.7), 0.4, 0.7)
	jolt(kick)


# --- play -----------------------------------------------------------------------------------

func step(delta: float, _dist: float) -> void:
	st_t += delta
	_mp_frown -= delta
	_mp_fly(delta)
	match st:
		&"pause":
			# (Long enough for how much fun she is having, the once.)
			if st_t > (1.5 if good == 1 else 0.8):
				if good < throws:
					_mp_among()
				else:
					_send_up()
		&"throw":
			if _mp_path.is_empty():
				_mp_lie()
		&"up":
			_going_up()
		&"wait":
			_waiting()
		&"fall":
			_falling()
		&"hop":
			_hopping()
		&"end":
			if st_t > 1.1:
				win()
	if cue.visible and st == &"back":
		cue.global_position = on_ground(cushion.global_position)
	_mp_carry()
	_show_which()


## What is on your back, there. (After you have won too.)
func _mp_carry() -> void:
	var f := way_of(player)
	var top := player.global_position + Vector3(0, BACK, 0) - f * 0.12
	if has_cushion:
		cushion.global_position = top - Vector3(0, 0.05, 0)
		cushion.basis = Basis.looking_at(-f, Vector3.UP)
		top.y += SEAT - 0.05
	if st == &"back" or st == &"end":
		boulder.global_position = top
		boulder.basis = Basis.looking_at(f, Vector3.UP)


func outro_step(delta: float) -> void:
	super(delta)
	if has_cushion and is_instance_valid(player):
		_mp_carry()


func _near_other() -> Node3D:
	var best: Node3D = null
	for o in others:
		if is_instance_valid(o) and flat(player.global_position, o.global_position) < (LIFT_R if best == null else flat(player.global_position, best.global_position)):
			best = o
	return best


func can_act() -> bool:
	var you := player.global_position
	if _can_look_up():
		return true
	match st:
		&"lie":
			return flat(you, boulder.global_position) < LIFT_R or good > 0 and _mp_frown <= 0.0 and _near_other() != null
		&"back":
			return flat(you, bed) < GIVE_R
		&"up", &"wait":
			return not has_cushion and flat(you, bed) < GIVE_R
		&"down":
			return flat(you, boulder.global_position) < LIFT_R
	return false


## His cushion on your back, and nothing in the sky: E, and you look up with her.
func _can_look_up() -> bool:
	return st == &"wait" and has_cushion and not _mp_said.has(&"back") and st_t > 0.5


func act() -> void:
	if _can_look_up():
		_look_up()
		return
	match st:
		&"lie":
			var o := _near_other() if good > 0 else null
			var d := flat(player.global_position, boulder.global_position)
			# (Between the two of them, it is him you meant.)
			if _is_him(o, d):
				_mp_lift()
			elif o != null:
				_mp_wrong(o)
		&"back":
			_mp_give()
		&"up", &"wait":
			has_cushion = true
			cue.visible = false
			sound(&"forage_pick", player.global_position)
		&"down":
			_kick_up()


func _is_him(o: Node3D, d: float) -> bool:
	return d < LIFT_R and (o == null or d < 1.1 or d < flat(player.global_position, o.global_position) + 0.3)


## Under whichever rock you would lift: a pale ring. It does not say if it is him. (2026-12-25: with four rocks a step
## apart nothing told you which of them the button was for.)
var _mp_which: Decal


func _show_which() -> void:
	var o := _near_other() if st == &"lie" and good > 0 and _mp_frown <= 0.0 else null
	var on := st == &"lie" and good > 0 and can_act()
	if on and _mp_which == null:
		_mp_which = ground_cue(boulder.global_position, Color(0.95, 0.95, 1.0), 0.6, 1.0)
	if _mp_which == null:
		return
	_mp_which.visible = on
	if on:
		_mp_which.global_position = on_ground(boulder.global_position if _is_him(o, flat(player.global_position, boulder.global_position)) else o.global_position)


func _mp_lift() -> void:
	_set_st(&"back")
	sound(&"forage_pick", player.global_position)
	cue.visible = true
	cue.global_position = on_ground(bed)
	pony_face(player.global_position)


func _mp_wrong(o: Node3D) -> void:
	_mp_frown = 1.4
	pony_face(o.global_position)
	say("This is not Boulder.")
	var y := ground(o.global_position.x, o.global_position.z)
	var tw := o.create_tween()
	tw.tween_property(o, "global_position:y", y + 0.7, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(o, "global_position:y", y, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if is_instance_valid(o) and is_instance_valid(self):
			scene_cue(&"rock_plonk", -3.0, 0.9)
			puff(o.global_position + Vector3(0, 0.15, 0), 0.8, Color(0.8, 0.72, 0.58, 0.6), 0.3, 0.6))
	if bool(o.get_meta(&"hat", false)):
		# (The hat is Pinkie's work, and so is what is under it.)
		scene_cue(&"party_horn", -8.0)
		burst(o.global_position + Vector3(0, 0.8, 0), Color(1.0, 0.55, 0.8), 10, 0.05)
	fail()


func _mp_give() -> void:
	good += 1
	_set_st(&"pause")
	cue.visible = false
	boulder.basis = Basis.looking_at(-dir, Vector3.UP)
	var tw := boulder.create_tween()
	tw.tween_property(boulder, "global_position", bed + Vector3(0, SEAT, 0), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	scene_cue(&"rock_plonk", -6.0, 1.1)
	pony_face(player.global_position)
	pony_act(&"nod")
	if good == 1:
		say("I'm having so much fun.")


## Where the others are: off two of them, and down among them.
func _mp_among() -> void:
	_set_st(&"throw")
	var off: Array[Node3D] = []
	var to := _plain_spot()
	if others.size() >= 3:
		var a := others[(good * 2) % others.size()]
		var b := others[(good * 2 + 1) % others.size()]
		off = [a, b]
		# (A longer way round each time: keep your eye on him.)
		for i in good - 1:
			off.append(others[(good * 2 + 2 + i) % others.size()])
		var c := others[(good + 3) % others.size()].global_position
		var best := -1.0
		# As near the others as he can lie and still be told from them.
		for i in 24:
			var p := on_ground(c + Vector3(sin(i * 0.8), 0, cos(i * 0.8)) * (1.1 + 0.15 * (i / 8)))
			var gap := 9.0
			for o in others:
				if is_instance_valid(o):
					gap = minf(gap, flat(p, o.global_position))
			if gap > 0.95 and is_open(p, 0.4) and flat(p, mid) < 5.6 and 3.0 - gap > best:
				best = 3.0 - gap
				to = p
	_mp_throw(to, off)
	_look_with(1.9 + 0.5 * (good - 1))


## The camera goes with him for a moment (you were looking at her).
func _look_with(secs: float) -> void:
	_mp_look = boulder.global_position
	frame_camera(secs)


func _keep_framed(delta: float) -> void:
	if phase == &"play" and is_instance_valid(boulder):
		_mp_look = boulder.global_position if st == &"throw" else _mp_look
	super(delta)


# --- up ------------------------------------------------------------------------------------

## A nod. That is all it takes.
func _send_up() -> void:
	_set_st(&"up")
	_mp_from = boulder.global_position
	pony_face(bed)
	pony_act(&"nod")
	# (That way, not at him: a step from him it was straight up, and the lens went into the grass and your chin.)
	_mp_look = _toward(_mp_from) + Vector3(0, 1.6, 0)
	frame_camera(2.0)


func _going_up() -> void:
	var s := st_t - 0.35
	if s < 0.0:
		return
	if not _mp_once(&"boom"):
		scene_cue(&"boulder_plonk", 0.0, 1.1)
		scene_cue(&"fall_whistle", -8.0, 1.5)
		burst(_mp_from + Vector3(0, 0.2, 0), Color(0.95, 0.9, 0.75), 12, 0.2)
		for i in 5:
			puff(_mp_from + Vector3(sin(i * 1.26), 0.15, cos(i * 1.26)) * 0.6, 1.3, Color(0.85, 0.78, 0.65, 0.8), 0.6, 0.9)
	boulder.global_position = _mp_from + Vector3(0, s * 26.0, 0)
	boulder.rotation.x += 0.2
	_mp_look = _toward(_mp_from) + Vector3(0, minf(1.6 + s * 4.0, 3.2), 0)
	if s > 1.3:
		boulder.visible = false
		_set_st(&"wait")
		cue.global_position = on_ground(bed)
		cue.visible = not has_cushion


func _mp_once(k: StringName) -> bool:
	if _mp_said.has(k):
		return true
	_mp_said[k] = true
	return false


## Nothing. She was over there. She is here.
func _waiting() -> void:
	if not _mp_came:
		_come_over()
	if _mp_came and not _mp_once(&"bed"):
		# (Down from the sky again, to the one thing here that is soft.)
		_mp_look = _toward(home if has_cushion else bed)
		frame_camera(0.9)
	if not has_cushion:
		# (He will not come down on the bare ground if it can be helped.)
		st_t = minf(st_t, 1.2)
		return
	if st_t > 1.7 and not _mp_said.has(&"back"):
		_look_up()
	if st_t > 3.4 or _mp_up_t > 0.0 and st_t > _mp_up_t + 1.5:
		_fall_at(_next_place(), 14.0)


## You look up, she looks up. (There was nothing to do here but wait with her, 2026-12-25: whoever looks up of her own
## accord does not wait as long.)
var _mp_up_t := -1.0


func _look_up() -> void:
	_mp_said[&"back"] = true
	_mp_up_t = st_t
	say("It will come back.")
	pony_act(&"look")
	if player.has_method("play_once"):
		player.call("play_once", &"look")
	_mp_look = _toward(bed) + Vector3(0, 2.6, 0)
	frame_camera(1.1)


## Level, that way: aimed at a thing by your hooves the camera looked straight down on you, and the
## sky he falls out of was gone.
func _toward(at: Vector3) -> Vector3:
	var off := (at - player.global_position) * Vector3(1, 0, 1)
	var way := off.normalized() if off.length() > 0.3 else way_of(player)
	return player.global_position + way * 9.0 + Vector3(0, 0.6, 0)


func _come_over() -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var you := player.global_position
	var f := way_of(player)
	var to := Vector3.INF
	for turn: float in [0.9, -0.9, 1.5, -1.5, 2.2, -2.2]:
		var p := on_ground(you + f.rotated(Vector3.UP, turn) * 2.7)
		if is_open(p, 0.6) and flat(p, bed) > 1.2 and not (cam != null and cam.is_position_in_frustum(p + Vector3(0, 1, 0))):
			to = p
			break
	var seen := cam != null and cam.is_position_in_frustum(pony.global_position + Vector3(0, 1, 0))
	if to != Vector3.INF and not seen:
		_mp_came = true
		pony.global_position = to + Vector3(0, 0.05, 0)
		pony.set(&"velocity", Vector3.ZERO)
		pony_face(bed)
	elif st_t > 0.9:
		# (You were watching. She walks, then.)
		_mp_came = true
		var side := on_ground(you + f.rotated(Vector3.UP, 1.4) * 2.7)
		if is_open(side, 0.6) and flat(side, bed) > 1.2:
			pony_to(side, 3.0)


## Where he comes down next: a fair run from you, never where she stands or a rock lies, and always
## the same for the same place to stand.
func _next_place() -> Vector3:
	var best := on_ground(mid)
	var top := -99.0
	var want := minf(2.8 + 0.4 * caught, 4.4)
	for i in 16:
		var a := TAU * i / 16.0
		for r: float in [1.2, 2.8, 4.2]:
			var p := on_ground(mid + Vector3(sin(a), 0, cos(a)) * r)
			if flat(p, pony.global_position) < 2.3 or not is_open(p, 0.7) or not open_line(player.global_position, p):
				continue
			var s := -absf(flat(p, player.global_position) - want)
			for o in others:
				s -= 1.5 if is_instance_valid(o) and flat(p, o.global_position) < 0.8 else 0.0
			# In front of you rather than behind.
			s += 0.8 * look_dir().dot((p - player.global_position).normalized())
			if s > top:
				top = s
				best = p
	return best


func _fall_at(at: Vector3, high: float) -> void:
	_set_st(&"fall")
	# Your eyes were on the sky: down to where he will be, if that is out of the picture.
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null and not cam.is_position_in_frustum(at + Vector3(0, 0.2, 0)):
		_mp_look = _toward(at)
		frame_camera(0.8)
	_mp_to = at
	_mp_from = at + Vector3(0, high, 0)
	# (Never less than it takes to see where, and get there: the last ones came down four metres off in a second and a
	# quarter, and whoever took half a second to look could not have any of them. 2026-12-24.)
	_mp_fall = maxf(fall_time * pow(0.88, caught), (flat(at, player.global_position) - CATCH_R) / 5.2 + 0.95 + 0.4 * turn_secs(at))
	_mp_drift = Vector3.ZERO
	if caught >= 2 and not eased:
		# Across your way, one side and then the other; never through a wall.
		var out := ((at - player.global_position) * Vector3(1, 0, 1)).normalized()
		var side := out.cross(Vector3.UP) * (1.5 if caught % 2 == 0 else -1.5)
		for d: Vector3 in [side, -side]:
			var from := on_ground(at - d)
			if is_open(from, 0.4) and flat(from, pony.global_position) > 1.2:
				_mp_drift = -d
				break
	boulder.visible = true
	boulder.global_position = _mp_from
	shade.global_position = at
	shade.visible = true
	_land_at(at, 0.0)
	scene_cue(&"fall_whistle", -5.0)
	if not pony.call("is_dashing"):
		pony_face(at)


func _falling() -> void:
	var k := clampf(st_t / _mp_fall, 0.0, 1.0)
	var under := on_ground(_mp_to + _mp_drift * (1.0 - smoothstep(0.1, SETTLES, k)))
	shade.global_position = under
	_land_at(under, k)
	boulder.global_position = under + Vector3(0, lerpf(_mp_from.y - _mp_to.y, BACK + 0.2, k * k), 0)
	boulder.rotation.x += 0.12
	_mp_shadow(k)
	if k >= 1.0:
		_mp_down(flat(player.global_position, _mp_to) < catch_r * (1.35 if eased else 1.0))


func _land_at(at: Vector3, k: float) -> void:
	cue.visible = false
	land.visible = true
	land.global_position = on_ground(at)
	land.scale = Vector3(1.35, 1, 1.35) if eased else Vector3.ONE
	drop_fill(land, k)


## His shadow: faint and wide, then small and dark.
func _mp_shadow(k: float) -> void:
	var s := lerpf(1.5, 0.62, k)
	shade.scale = Vector3(s, 1.0, s)
	shade.modulate = Color(0.05, 0.05, 0.12, lerpf(0.25, 0.85, k))


func _mp_down(held: bool) -> void:
	shade.visible = false
	cue.visible = false
	land.visible = false
	if not held:
		_set_st(&"down")
		_mp_thud(_mp_to, 0.22)
		cue.global_position = _mp_to
		cue.visible = true
		say("Rocks don't leave.")
		fail()
		return
	caught += 1
	good += 1
	scene_cue(&"pinkie_boing", 0.0, 0.8 + 0.1 * caught)
	puff(player.global_position + Vector3(0, BACK + 0.2, 0), 1.1, Color(1, 1, 1, 0.7), 0.3, 0.5)
	if player.has_method("play_once"):
		player.call("play_once", &"hop")
	jolt(0.06)
	if caught >= catches:
		_set_st(&"end")
		scene_cue(&"rock_plonk", -2.0, 1.0)
		pony_face(player.global_position)
		say("Boulder approves.")
		return
	_up_again()


## Off the cushion, or off your hoof: up over you, and down somewhere else.
func _up_again() -> void:
	_set_st(&"hop")
	_mp_from = boulder.global_position
	_mp_to = _next_place()


func _hopping() -> void:
	# Over the top in plain sight, and on toward where he is going.
	var k := clampf(st_t / 0.75, 0.0, 1.0)
	boulder.visible = true
	boulder.global_position = _mp_from.lerp(Vector3(_mp_to.x, _mp_from.y, _mp_to.z), k * 0.85) + Vector3(0, 7.0 * (1.0 - (1.0 - k) * (1.0 - k)), 0)
	boulder.rotation.x += 0.2
	# (Where he is going, on the grass already: be off.)
	_land_at(_mp_to, 0.0)
	if k >= 1.0:
		_fall_at(_mp_to, 7.0)


func _kick_up() -> void:
	if player.has_method("play_once"):
		player.call("play_once", &"rear")
	scene_cue(&"rock_plonk", 0.0, 1.3)
	cue.visible = false
	_up_again()


func reset_round() -> void:
	pass


func make_easier() -> void:
	fall_time = maxf(fall_time, 2.8)
	if st == &"lie":
		cue.visible = true


func hint_point() -> Vector3:
	return boulder.global_position if st == &"lie" and good > 0 else Vector3.INF


func act_word() -> String:
	if _can_look_up():
		return "Look up"
	match st:
		&"back":
			return "Put down"
		&"up", &"wait":
			return "Take"
		&"down":
			return "Kick"
	return "Pick up"


func count() -> String:
	return "%d/%d" % [mini(good, throws), throws] if phase == &"play" and st in [&"lie", &"back", &"throw"] else ""


func task() -> String:
	if phase == &"show":
		return "Carry rock to blue cushion: E"
	match st:
		&"lie":
			return "Carry rock to blue cushion: E" if good == 0 else "Find the collared rock, press E"
		&"back":
			return "Put him on the cushion: E"
		&"up", &"wait":
			return "Take the cushion with E" if not has_cushion else ("Look up with E" if _can_look_up() else "Watch for his shadow")
		&"fall", &"hop":
			return "Stand under the falling rock"
		&"down":
			return "Kick him up again with E"
	return "Follow the thrown rock"


func bot(want_win: bool) -> Dictionary:
	if boulder == null:
		return {"to": Vector3.INF}
	match st:
		&"lie":
			if not want_win and good > 0 and not others.is_empty():
				return {"to": others[0].global_position, "act": flat(player.global_position, others[0].global_position) < 0.9}
			return {"to": boulder.global_position, "act": flat(player.global_position, boulder.global_position) < 1.0}
		&"back":
			return {"to": bed, "act": flat(player.global_position, bed) < 1.6}
		&"throw":
			# (After him: he is going to want fetching.)
			if want_win:
				return {"to": on_ground(boulder.global_position), "watch": true}
		&"hop":
			if want_win and land.visible:
				return {"to": _mp_to}
		&"up", &"wait":
			if not has_cushion:
				return {"to": bed, "act": flat(player.global_position, bed) < 1.6}
			return {"to": Vector3.INF, "act": _can_look_up()}
		&"fall":
			return {"to": shade.global_position if want_win else player.global_position, "eyes": shade.global_position}
		&"down":
			return {"to": boulder.global_position, "act": flat(player.global_position, boulder.global_position) < 1.2}
	return {"to": Vector3.INF}
