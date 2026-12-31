extends "res://char_games/char_game.gd"
## LOTUS BLOSSOM: there is no steam in the steam room. It leaves the boiler, you can see it go (a lump in the pipe, on its way), and
## it gets out at a hole. BE THE CORK: stand on the hole when the lump comes by. It goes on under you, hup, and the gauge rises.
## 1. One hole. 2. Two, and a lump in each half of the pipe: across the bend and back. Lotus stuffs a towel in every one you have held.
## 3. Something far too big comes down it, and sticks at every bend: jump on it. (It was the masseur. He leaves by the wall.)
## (The other visit: now it is too MUCH. The needle is in the red, and out come the towels again: jump on them, and up you go with
## the steam. Who has been in there all this time is Rarity.)
## (Made over 2026-12-27. It was a stack of towels along the stepping stones, twice.)
##
## THE WIKI ("Applejack's Day Off", "Castle Sweet Castle", "Green Isn't Your Color", their galleries; looked at 2026-12-27): everypony
## waits in the violet hall for a steam room that has no steam. A gauge, yellow, green and red, with two dots and a mouth under its needle. A cart
## of warm towels to keep them quiet, which must be washed, which takes the steam. A teal pipe with a wheel on it and a small leak that
## nopony had looked at, for they were used to it; mended, the needle swings right over and the steam comes out at the door. "I don't want you to get all... pruney."
## Bulk Biceps is their masseur: Aloe opens the door, "Did somepony order massages?", there is a crash, he
## is through the wall, and through the next one: "I hate it when he does that." There is no model of him here, so there is his hole.
## Ours: that you are the cork.

const LookHere := preload("res://world/look_here.gd")
const BarkScript := preload("res://ui/bark.gd")
const ALOE := &"aloeblossom"
const RARITY := &"rarity"
const STEAM := Color(1.0, 1.0, 1.0, 0.72)
const CUE := Color(1.0, 0.85, 0.3)
const HOT := Color(1.0, 0.45, 0.35)
const HOLD := 1.1
const GOAL_ANGLE := 0.0

const PROPS: Array = [&"lb_boiler", &"lb_bulk", &"lb_flange", &"lb_gauge", &"lb_heap", &"lb_hole", &"lb_joint", &"lb_lump", &"lb_pipe", &"lb_room", &"lb_wad"]
var _built := false
var _step := 0
var _wait := 0.0
var _corner := 0.0
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
## The way the pipe goes, on the grass, from the boiler to the room, and how far along each bend is.
var bends: Array[Vector3] = []
var bend_s: Array[float] = []
var long := 0.0
var boiler: Node3D
var room: Node3D
var door: Node3D
var roof: Node3D
var gauge_: Node3D
var needle: Node3D
var smile: Node3D
var frown: Node3D
var heap: Node3D
var aloe: StageActor
var rarity: StageActor
var glow: OmniLight3D
var lump_big: Node3D
## {"s", "n", "k": &"open" | &"wad" | &"none", "wad", "cue", "at"}
var holes: Array[Dictionary] = []
## {"n", "s", "past": how many holes it is past}
var lumps: Array[Dictionary] = []
## gap, run (lumps are on their way), stuff (she mends), big, boom, over (too much), pruney
var st: StringName = &"gap"
var st_t := 0.0
var stage := 0
var got := 0
var goal := 2
var sent := 0
var _next_lump := 0.0
var _said := 0
var _shown := 0
var _press := 0.0
var _needle := 0.0
var _hup := -1.0
var _hup_from := Vector3.ZERO
var _hup_high := 1.0
var _big_s := 0.0
var _big_to := 0.0
var _big_v := 0.0
var _big_i := 0
var _air := 0.0
var _hiss: AudioStreamPlayer
var _puff_t := 0.0
var _heat := 0.0
var _popped := 0
var _mend := 0
var _gone := Vector3.ZERO
## &"big" or &"over": never the same visit twice running.
static var _last_turn := -1
var turn_kind: StringName = &"big"


func begin() -> void:
	timeout = 46.0
	show_seconds = 5.0
	shot_fades = false
	_last_turn = 1 - _last_turn if _last_turn >= 0 else 0
	turn_kind = [&"big", &"over"][_last_turn] if not is_gone(RARITY) else &"big"
	StageActor.may_stand(ALOE)
	if turn_kind == &"over":
		StageActor.may_stand(RARITY)


## (Her pipe lies 1 m off to the back of `home`: round its own middle it takes 8, not 9, and three times as many places
## in the valley have that. 2026-12-31.)
const OFF_MIDDLE := 1.0


func arena_size() -> float:
	return 8.0


func stands_back() -> float:
	return 6.6


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		if not read_ahead(PROPS):
			super(delta, INF)
			return
		if _step == 10 and not is_gone(ALOE) and not StageActor.may_stand(ALOE) and _wait < 3.0:
			# (She is being read.)
			_wait += delta
			super(delta, INF)
			return
		_step += 1
		match _step:
			1:
				_lay()
			2, 3, 4, 5, 6:
				_pipe(_step - 2)
			7:
				_build_boiler()
			8:
				_build_room()
			9:
				_build_gauge()
			10:
				_build_holes()
			11:
				_build_aloe()
				_built = true
		super(delta, INF)
		return
	_always(delta)
	var d := show_dist(dist)
	if phase == &"show" and not _show_live and _corner < 12.0 and not open_line(player.global_position, home):
		# (Round a corner from it you would miss it.)
		_corner += delta
		d = INF
	super(delta, d)


# --- what stands there -------------------------------------------------------------------

func _lay() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(arena_size())
	var to_p := (player.global_position - home) * Vector3(1, 0, 1)
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	home = on_ground(home + dir * OFF_MIDDLE)
	for q: Vector2 in [Vector2(5.9, -4.4), Vector2(4.7, 2.6), Vector2(-0.2, 3.3), Vector2(-0.7, -1.5), Vector2(-6.4, -0.8), Vector2(-6.2, -5.2)]:
		bends.append(_g(q.x, q.y))
	for i in bends.size():
		if i > 0:
			long += flat(bends[i - 1], bends[i])
		bend_s.append(long)
	pony_to(_g(3.0, 1.0), 7.0)


## x across, z toward where you came from.
func _g(x: float, z: float) -> Vector3:
	return on_ground(home + right * x + dir * z)


## A place along the pipe, on the grass, and the way it goes there.
func _along(s: float) -> Vector3:
	var i := _leg(s)
	return on_ground(bends[i].lerp(bends[i + 1], clampf((s - bend_s[i]) / (bend_s[i + 1] - bend_s[i]), 0.0, 1.0)))


func _leg(s: float) -> int:
	for i in range(bends.size() - 2, -1, -1):
		if s >= bend_s[i]:
			return i
	return 0


func _way(s: float) -> Vector3:
	var i := _leg(s)
	return ((bends[i + 1] - bends[i]) * Vector3(1, 0, 1)).normalized()


const LOW := 0.05


## One leg of it, in pieces that lie as the grass does; a hump you can walk over.
func _pipe(i: int) -> void:
	var a := bends[i]
	var b := bends[i + 1]
	var n := maxi(2, roundi(flat(a, b) / 1.7))
	var body := StaticBody3D.new()
	body.collision_layer = PROPS_MASK
	add_child(body)
	for k in n:
		var p := on_ground(a.lerp(b, float(k) / n)) + Vector3(0, LOW, 0)
		var q := on_ground(a.lerp(b, float(k + 1) / n)) + Vector3(0, LOW, 0)
		var piece := model(&"lb_pipe", p)
		piece.global_transform = Transform3D(Basis.looking_at(-(q - p).normalized(), Vector3.UP) * Basis.from_scale(Vector3(1, 1, p.distance_to(q))), p)
		if k > 0:
			var f := model(&"lb_flange", p)
			f.global_basis = Basis.looking_at(-(q - p).normalized(), Vector3.UP)
		var side := (q - p).cross(Vector3.UP).normalized()
		var pts := PackedVector3Array()
		for e: Vector3 in [p, q]:
			for w: Vector2 in [Vector2(-0.62, -0.15), Vector2(0.62, -0.15), Vector2(-0.14, 0.2), Vector2(0.14, 0.2)]:
				pts.append(e + side * w.x + Vector3(0, w.y, 0))
		var hull := ConvexPolygonShape3D.new()
		hull.points = pts
		var cs := CollisionShape3D.new()
		cs.shape = hull
		body.add_child(cs)
	model(&"lb_joint", b + Vector3(0, LOW, 0), 1.05)


func _build_boiler() -> void:
	var out := ((bends[1] - bends[0]) * Vector3(1, 0, 1)).normalized()
	boiler = solid(model(&"lb_boiler", on_ground(bends[0] - out * 0.75), 1.15, out), 0.85)


func _build_room() -> void:
	room = model(&"lb_room", _g(-4.4, -5.6), 1.0, dir)
	door = room.find_child("Door*", true, false) as Node3D
	roof = room.find_child("Roof*", true, false) as Node3D
	var body := StaticBody3D.new()
	body.collision_layer = PROPS_MASK
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.6, 3.0, 3.4)
	cs.shape = box
	cs.position.y = 1.5
	body.add_child(cs)
	room.add_child(body)
	gives_way(body)
	glow = OmniLight3D.new()
	glow.omni_range = 6.0
	glow.light_color = Color(1.0, 0.86, 0.6)
	glow.light_energy = 0.0
	glow.position = Vector3(0, 1.6, 2.4)
	room.add_child(glow)


func _build_gauge() -> void:
	gauge_ = model(&"lb_gauge", _g(-1.4, -5.0), 1.3, dir)
	needle = gauge_.find_child("Needle*", true, false) as Node3D
	smile = gauge_.find_child("Smile*", true, false) as Node3D
	frown = gauge_.find_child("Frown*", true, false) as Node3D
	smile.visible = false
	heap = solid(model(&"lb_heap", _g(-1.9, -3.6), 1.0, (dir + right).normalized()), 0.7)


## Where it leaks: one, then two, then (the other visit) all three stuffed.
func _build_holes() -> void:
	for s: float in [bend_s[1] + 2.4, bend_s[2] + 3.4, bend_s[3] + 2.7]:
		var at := _along(s)
		var n := model(&"lb_hole", at + Vector3(0, LOW + 0.215, 0), 1.25)
		n.visible = false
		var w := model(&"lb_wad", at + Vector3(0, LOW + 0.2, 0), 1.3, _way(s))
		w.visible = false
		var c := ground_cue(at, CUE, 1.0)
		c.visible = false
		holes.append({"s": s, "n": n, "k": &"none", "wad": w, "cue": c, "at": at})
	lump_big = model(&"lb_lump", _along(0.0), 1.9)
	lump_big.visible = false


func _build_aloe() -> void:
	if is_gone(ALOE) or not StageActor.may_stand(ALOE):
		return
	aloe = StageActor.spawn(self, ALOE, _g(-3.2, -2.6), rad_to_deg(atan2(-dir.x, -dir.z)))
	if StageActor.out_there(get_tree(), ALOE):
		aloe.twin = true
	else:
		aloe.only_one()
	aloe.express(&"worried", 0.0)


# --- all the time ------------------------------------------------------------------------

func _always(delta: float) -> void:
	var a := deg_to_rad(lerpf(-118.0, 0.0, _press) + 6.0 * sin(t * 7.0) * (0.3 + _press))
	_needle = lerpf(_needle, a, 1.0 - exp(-5.0 * delta))
	needle.rotation.z = -_needle
	var good := _press > 0.8 and _press < 1.35
	if smile.visible != good:
		smile.visible = good
		frown.visible = not good
	glow.light_energy = 0.7 * clampf(_press, 0.0, 1.0)
	boiler.scale = Vector3(1.15, 1.15 + 0.03 * sin(t * 6.0), 1.15)
	_steam(delta)
	_lumps(delta)
	_hop(delta)


## What gets out: a column of it, a sputter round your hooves while you stand on it.
func _steam(delta: float) -> void:
	_puff_t -= delta
	var tick := _puff_t <= 0.0
	if tick:
		_puff_t = 0.13
	var open := false
	for h in holes:
		if h.k != &"open":
			continue
		open = true
		var held := phase == &"play" and _corks(player.global_position, h) or phase == &"show" and pony != null and flat(pony.global_position, h.at) < 0.7
		(h.cue as Decal).modulate = Color(0.5, 1.0, 0.5) if held else (CUE if fmod(t, 0.5) < 0.32 else Color.WHITE)
		if not tick:
			continue
		var at: Vector3 = h.at + Vector3(0, LOW + 0.3, 0)
		if held:
			var b := randf() * TAU
			puff(at + Vector3(sin(b), 0, cos(b)) * 0.45, 0.4, STEAM, 0.15, 0.35)
		else:
			puff(at, 0.95, STEAM, 2.5, 0.85)
	if _press > 0.05 and tick and randf() < _press * 0.6:
		puff(room.global_transform * Vector3(randf_range(-0.5, 0.5), 2.3, 1.7), 0.8, STEAM, 0.9, 0.9)
	if open and _hiss == null:
		_hiss = SceneSound.bed(self, &"lb_leak", 0.0, 0.2)
	elif not open and _hiss != null:
		SceneSound.stop(_hiss, 0.2)
		_hiss = null


func _corks(p: Vector3, h: Dictionary) -> bool:
	return flat(p, h.at) < HOLD + (0.3 if eased else 0.0) and up_by() < 0.75


func _open(i: int) -> void:
	var h := holes[i]
	h.k = &"open"
	(h.n as Node3D).visible = true
	(h.wad as Node3D).visible = false
	(h.cue as Node3D).visible = true
	burst(h.at + Vector3(0, 0.4, 0), Color(0.8, 1.0, 0.95), 7, 0.06)
	scene_cue(&"lb_cork", -3.0, 0.7)


func _stuff(i: int) -> void:
	var h := holes[i]
	h.k = &"wad"
	(h.cue as Node3D).visible = false
	var w: Node3D = h.wad
	w.visible = true
	w.create_tween().tween_property(w, "scale", Vector3.ONE * 1.3, 0.3).from(Vector3(1.9, 0.4, 1.9)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	scene_cue(&"cc_puff", -2.0, 0.8)


func _send(from := 0.0) -> void:
	var n := model(&"lb_lump", _along(from))
	var past := 0
	for h in holes:
		if h.k == &"open" and h.s < from:
			past += 1
	lumps.append({"n": n, "s": from, "past": past})
	sent += 1
	boiler.create_tween().tween_property(boiler, "rotation:z", 0.0, 0.4).from(0.12).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	scene_cue(&"lb_gulp", -3.0)


func speed() -> float:
	return (3.0 if stage == 0 else by_tier(3.2, 3.5, 3.9)) * (0.85 if eased else 1.0)


## Each on its way, and what it meets there.
func _lumps(delta: float) -> void:
	for l in lumps.duplicate():
		var n: Node3D = l.n
		if not is_instance_valid(n):
			lumps.erase(l)
			continue
		var was: float = l.s
		l.s += speed() * delta
		if l.s >= long - 0.3:
			lumps.erase(l)
			n.queue_free()
			_arrived()
			continue
		_seat_lump(n, l.s, 1.0)
		for h in holes:
			if h.k == &"open" and not l.get("home_free", false) and was < h.s and l.s >= h.s:
				_at_hole(l, h)
				break


func _seat_lump(n: Node3D, s: float, size: float) -> void:
	var w := 0.12 * sin(t * 16.0 + s)
	n.global_transform = Transform3D(Basis.looking_at(-_way(s), Vector3.UP) * Basis.from_scale(Vector3(1.0 - w, 1.0 - w, 1.0 + w) * size), _along(s) + Vector3(0, LOW, 0))


func _at_hole(l: Dictionary, h: Dictionary) -> void:
	if phase == &"show":
		scene_cue(&"lb_cork", 0.0)
		pony_act(&"hop")
		puff(h.at + Vector3(0, 0.3, 0), 0.8, STEAM, 0.3, 0.4)
		return
	if _corks(player.global_position, h):
		_hup_start(1.0)
		scene_cue(&"lb_cork", 0.0, 1.0 + 0.1 * got)
		burst(h.at + Vector3(0, 0.4, 0), CUE, 7, 0.05)
		if aloe != null:
			aloe.express(&"happy")
		if not holes.any(func(o: Dictionary) -> bool: return o.k == &"open" and float(o.s) > float(h.s)):
			# (That was the last of them: it is as good as there.)
			l["home_free"] = true
			got += 1
			_press = minf(_press + 0.17, 1.0)
		return
	# Out it all goes.
	lumps.erase(l)
	(l.n as Node3D).queue_free()
	for i in 7:
		puff(h.at + Vector3(randf_range(-0.2, 0.2), 0.3 + 0.35 * i, randf_range(-0.2, 0.2)), 1.5 + 0.15 * i, STEAM, 2.2, 1.0)
	scene_cue(&"cc_poomf", -3.0, 1.5)
	jolt(0.15)
	sent -= 1
	_press = maxf(0.0, _press - 0.08)
	fail()


func _arrived() -> void:
	scene_cue(&"lb_ding", 0.0, 0.9 + 0.12 * got)
	puff(room.global_transform * Vector3(0, 2.4, 1.8), 1.5, STEAM, 0.8, 1.0)
	roof.create_tween().tween_property(roof, "position:y", 2.7, 0.35).from(3.0).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if phase == &"show":
		_press = 0.16
		return


## Up under you.
func _hup_start(high: float) -> void:
	_hup = 0.0
	_hup_high = high
	_hup_from = player.global_position


func _hop(delta: float) -> void:
	if _hup < 0.0:
		return
	_hup += delta / (0.36 + 0.13 * _hup_high)
	if _hup >= 1.0:
		_hup = -1.0
		ride_end()
		return
	ride(_hup_from + Vector3(0, 4.0 * _hup_high * _hup * (1.0 - _hup), 0))


func ride_lost() -> void:
	_hup = -1.0
	ride_end()


# --- her show ----------------------------------------------------------------------------

func her_place() -> Vector3:
	return on_ground(holes[0].at - dir * 2.4 + right * 0.6) if _built and holes.size() > 0 else Vector3.INF


func demo_focus() -> Vector3:
	return holes[0].at + Vector3(0, 0.8, 0) - dir * 1.0 if holes.size() > 0 else home


## A lump comes down the pipe and there is a hole in it. She stands on that. Hup.
func demo(_delta: float, s: float) -> void:
	if not _built:
		return
	match _shown:
		0:
			_shown = 1
			_open(0)
			pony.global_position = on_ground(holes[0].at - dir * 2.4 + right * 0.6)
			pony_face(holes[0].at)
			show_mood(&"gasp", 1.4)
		1:
			if s > 0.6:
				_shown = 2
				_send(0.0)
		2:
			if s > 1.2:
				_shown = 3
				pony_to(holes[0].at, 5.0)
		3:
			if s > 1.9:
				_shown = 4
				pony_face(home + dir * 9.0)
				say("Be the CORK!")
				show_mood(&"determined", 2.0)
		4:
			if lumps.size() > 0 and lumps[0].s > float(holes[0].s) + 0.4:
				_shown = 5
				show_mood(&"grin", 2.0)


func start_play() -> void:
	for l in lumps:
		if is_instance_valid(l.n):
			(l.n as Node3D).queue_free()
	lumps.clear()
	_press = 0.16
	pony_to(on_ground(holes[0].at + right * 2.4 + dir * 1.3), 6.0)
	sent = 0
	got = 0
	goal = 2
	_next_lump = 0.2
	_to(&"run")
	# (Where it will blow: there was no hole to be seen, and nothing to stand on.)
	(holes[0].n as Node3D).visible = true
	(holes[0].cue as Node3D).visible = true
	LookHere.at(self, holes[0].at)


func _to(s: StringName) -> void:
	st = s
	st_t = 0.0
	_said = 0


# --- the round ---------------------------------------------------------------------------

func step(delta: float, _dist: float) -> void:
	st_t += delta
	match st:
		&"run":
			_next_lump -= delta
			if _next_lump <= 0.0 and sent < goal:
				_send()
				_next_lump = 2.6 if stage == 0 else by_tier(4.9, 4.4, 3.8)
			if got >= goal:
				_to(&"stuff")
				_mend = 0
		&"stuff":
			_mends()
		&"big":
			_too_big(delta)
		&"boom":
			_boom(delta)
		&"over":
			_too_much(delta)
		&"pruney":
			_pruney()


## She has a towel for each of them.
func _mends() -> void:
	if _said == 0:
		_said = 1
		pony_act(&"hop")
		show_mood(&"grin", 1.5)
		sound(&"sparkle", player.global_position)
		for i in stage + 1:
			_stuff(i)
	if st_t < 0.9:
		return
	stage += 1
	got = 0
	sent = 0
	if stage == 1:
		goal = by_tier(2, 3, 3)
		for i in 2:
			_open(i)
		say("TWO holes?!")
		pony_to(on_ground(holes[1].at + right * 1.9), 6.0)
		_next_lump = 0.7
		_to(&"run")
	elif turn_kind == &"big":
		_comes_big()
	else:
		_too_much_starts()


func reset_round() -> void:
	pass


# --- something far too big -----------------------------------------------------------------

func _comes_big() -> void:
	_to(&"big")
	_big_i = 0
	_big_s = 0.4
	_big_to = bend_s[1]
	_big_v = 4.2
	lump_big.visible = true
	scene_cue(&"lb_groan", 0.0)
	boiler.create_tween().tween_property(boiler, "rotation:z", 0.0, 0.9).from(0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	jolt(0.25)
	show_mood(&"gasp", 2.0)
	if aloe != null:
		aloe.express(&"oh")
	pony_to(_g(2.0, -1.0), 6.0)
	say("What is THAT?")
	(holes[0].cue as Node3D).global_position = on_ground(bends[1])


## It sticks at the bends. On it, with all four.
func _too_big(delta: float) -> void:
	var stuck := _big_s >= _big_to - 0.01
	_big_s = minf(_big_s + _big_v * delta, _big_to)
	var size := 1.9 + (0.14 * sin(t * 11.0) if stuck else 0.0)
	_seat_lump(lump_big, minf(_big_s, long - 0.2), size)
	var cue: Decal = holes[0].cue
	cue.visible = stuck
	if not stuck and int(t * 9.0) != int((t - delta) * 9.0):
		puff(lump_big.global_position + Vector3(0, 0.5, 0), 0.6, Color(0.85, 0.8, 0.7, 0.6), 0.4, 0.5)
	if _big_i >= 4:
		if stuck:
			lump_big.visible = false
			cue.visible = false
			pony_to(_g(-1.5, -2.7), 7.0)
			_to(&"boom")
		return
	if stuck:
		cue.global_position = on_ground(bends[_big_i + 1])
		if _said == 0:
			_said = 1
			say("It's STUCK! Jump on it!")
	var up := up_by()
	var v: Vector3 = player.get(&"velocity")
	_air = maxf(_air - delta, 0.0) if up < 0.25 else 0.18
	if stuck and _hup < 0.0 and flat(player.global_position, lump_big.global_position) < (1.45 if eased else 1.2) and _air > 0.0 and v.y < 0.5:
		_big_i += 1
		_big_to = bend_s[_big_i + 1] if _big_i < 4 else long - 0.2
		_big_v = 6.5
		_big_s += 0.05
		_hup_start(1.5)
		scene_cue(&"lb_cork", 1.0, 0.6)
		scene_cue(&"lb_gulp", 0.0, 0.6)
		jolt(0.2)
		burst(lump_big.global_position + Vector3(0, 0.8, 0), CUE, 10, 0.0)
		BarkScript.game_line(lump_big, ["(oof)", "(yeah)", "(YEAH)", "(YEAH!)"][_big_i - 1], 1.0)
	elif stuck and st_t > 0.0:
		_press = minf(_press + delta * 0.01, 0.9)


## The needle goes right over. The room holds its breath. Then the wall has a hole in it.
func _boom(delta: float) -> void:
	if st_t < 1.0:
		_press = lerpf(_press, 2.0, 1.0 - exp(-4.0 * delta))
		var k := st_t
		room.scale = Vector3(1.0 + 0.09 * k, 1.0 - 0.03 * k, 1.0 + 0.09 * k) + Vector3.ONE * 0.02 * sin(t * 50.0) * k
		if _said == 0:
			_said = 1
			scene_cue(&"lb_groan", 1.0, 1.4)
			if aloe != null:
				aloe.face(room.global_position)
				BarkScript.game_line(aloe, "Did somepony order a massage?")
				aloe.express(&"oh")
		return
	if _said == 1:
		_said = 2
		room.scale = Vector3.ONE
		scene_cue(&"lb_burst", 2.0)
		jolt(0.6)
		# (By the door. Without opening it.)
		var out := dir
		door.visible = false
		var hole := model(&"lb_bulk", room.global_transform * Vector3(0.0, 0.03, 1.68), 1.0, out)
		_gone = hole.global_position + out * 0.6
		BarkScript.game_line(hole, "YEAH!!!", 1.4)
		for i in 12:
			puff(hole.global_position + Vector3(0, 0.3 + 0.2 * i, 0) + right * randf_range(-1.2, 1.2) + out * randf_range(0.1, 1.2), 1.7, Color(0.93, 0.88, 0.78, 0.8), 0.8, 1.3)
		burst(hole.global_position + Vector3(0, 1.3, 0), Color(1.0, 0.85, 0.5), 14, 0.0)
		roof.create_tween().tween_property(roof, "position:y", 2.7, 0.8).from(4.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_press = 1.0
		show_mood(&"gasp", 1.6)
		if aloe != null:
			aloe.express(&"wince")
	# Off he goes, whoever it was: only the dust of him.
	if st_t < 2.6 and int(st_t * 11.0) != int((st_t - delta) * 11.0):
		# Straight at you, and off to the left.
		_gone += dir.rotated(Vector3.UP, clampf((st_t - 1.25) * 1.3, 0.0, 1.5) * signf(dir.cross(-right).y)) * 0.8
		var d := on_ground(_gone)
		puff(d + Vector3(0, 0.45, 0), 1.6, Color(0.88, 0.82, 0.7, 0.8), 0.6, 1.1)
		sound(&"hoof_grass", d)
	if _said == 2 and st_t > 2.7:
		_said = 4
		if aloe != null:
			aloe.face(player.global_position)
			aloe.express(&"deadpan")
			BarkScript.game_line(aloe, "I hate it when he does that.")
		show_mood(&"coy", 2.0)
	if st_t > 4.1:
		win()


# --- too much of it ----------------------------------------------------------------------

func _too_much_starts() -> void:
	_to(&"over")
	_popped = 0
	_heat = 0.0
	_stuff(2)
	scene_cue(&"lb_groan", 0.0, 1.3)
	jolt(0.2)
	show_mood(&"gasp", 2.0)
	say("Too MUCH! Let it OUT!")
	if aloe != null:
		aloe.express(&"oh")
	pony_to(_g(2.4, -1.0), 6.0)


## Every towel out again, before the roof goes: on it with all four, and up you go.
func _too_much(delta: float) -> void:
	_heat += delta / (by_tier(11.0, 9.5, 8.5) * (1.5 if eased else 1.0))
	_press = lerpf(_press, 1.1 + 0.95 * clampf(_heat, 0.0, 1.0) - 0.22 * _popped, 1.0 - exp(-4.0 * delta))
	var shake := clampf(_heat, 0.0, 1.0)
	room.scale = Vector3.ONE + Vector3(0.05, -0.02, 0.05) * shake + Vector3.ONE * 0.015 * sin(t * 45.0) * shake
	roof.position.y = 2.7 + 0.12 * absf(sin(t * 14.0)) * shake
	var up := up_by()
	var v: Vector3 = player.get(&"velocity")
	_air = maxf(_air - delta, 0.0) if up < 0.25 else 0.18
	for h in holes:
		if h.k != &"wad":
			continue
		var c: Decal = h.cue
		c.visible = true
		c.modulate = HOT if fmod(t, 0.4) < 0.25 else Color.WHITE
		var w: Node3D = h.wad
		w.scale = Vector3.ONE * (1.3 + 0.18 * absf(sin(t * 12.0)) * (0.4 + shake))
		if _hup < 0.0 and _air > 0.0 and v.y < 0.5 and flat(player.global_position, h.at) < (1.35 if eased else 1.1):
			_pop(h)
	if _heat >= 1.0:
		# The roof goes up, and comes down again. All of that over again, but for what is out already.
		_heat = 0.35
		scene_cue(&"lb_burst", -2.0, 1.4)
		jolt(0.3)
		roof.create_tween().tween_property(roof, "position:y", 2.7, 0.9).from(5.0).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		for i in 8:
			puff(room.global_position + Vector3(randf_range(-1, 1), 3.2 + 0.3 * i, randf_range(-1, 1)), 2.0, STEAM, 2.0, 1.2)
		fail()
	if _popped >= 3:
		room.scale = Vector3.ONE
		_to(&"pruney")


func _pop(h: Dictionary) -> void:
	h.k = &"none"
	_popped += 1
	_heat = maxf(0.0, _heat - 0.25)
	(h.cue as Node3D).visible = false
	(h.n as Node3D).visible = true
	_hup_start(3.0)
	scene_cue(&"lb_cork", 2.0, 0.8 + 0.2 * _popped)
	scene_cue(&"cc_poomf", 0.0, 1.4)
	jolt(0.2)
	for i in 9:
		puff(h.at + Vector3(randf_range(-0.2, 0.2), 0.3 + 0.35 * i, randf_range(-0.2, 0.2)), 1.3 + 0.12 * i, STEAM, 2.6, 1.1)
	# And the towel comes down on somepony.
	var w: Node3D = h.wad
	var on: Vector3 = (aloe.global_position + Vector3(0, 1.75, 0)) if aloe != null and _popped == 3 else on_ground(h.at + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)))
	var from: Vector3 = h.at
	var tw := w.create_tween()
	tw.tween_method(func(k: float) -> void:
		w.global_position = from.lerp(on, k) + Vector3(0, 24.0 * k * (1.0 - k), 0)
		w.rotation.x = k * 9.0 * (1.0 - k), 0.0, 1.0, 1.5)


## The door opens. She has been in there the whole time.
func _pruney() -> void:
	_press = lerpf(_press, 1.0, 0.1)
	roof.position.y = 2.7
	if _said == 0 and st_t > 0.9:
		_said = 1
		door.create_tween().tween_property(door, "rotation:y", -1.9, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		sound(&"gate_open", door.global_position)
		for i in 9:
			puff(room.global_transform * Vector3(randf_range(-0.5, 0.5), 0.4 + 0.22 * i, 1.9), 1.7, STEAM, 0.6, 1.5)
		if StageActor.may_stand(RARITY):
			rarity = StageActor.spawn(self, RARITY, room.global_transform * Vector3(0, 0.02, 1.9), rad_to_deg(atan2(-dir.x, -dir.z)))
			if StageActor.out_there(get_tree(), RARITY):
				rarity.twin = true
			else:
				rarity.only_one()
			rarity.express(&"grin", 0.0)
			rarity.clip(&"walk")
			var tw := rarity.glide([room.global_transform * Vector3(0.1, 0.0, 2.5)], 1.1)
			tw.tween_callback(func() -> void:
				rarity.clip(&"idle"))
	if _said == 1 and st_t > 1.9:
		_said = 2
		if rarity != null:
			BarkScript.game_line(rarity, "Has it been an hour already?")
	if _said == 2 and st_t > 3.9:
		_said = 3
		if rarity != null:
			BarkScript.hush(rarity)
		if aloe != null:
			aloe.express(&"deadpan")
			BarkScript.game_line(aloe, "She will be all... pruney.")
		show_mood(&"laugh", 2.0)
	if st_t > 5.4:
		win()


func play_shot() -> Array:
	if st == &"boom" and st_t > 0.15 or st == &"pruney" and st_t > 0.5:
		var look := room.global_position + right * 0.5 + Vector3(0, 1.5, 0)
		return [on_ground(room.global_position + dir * 7.9 - right * 0.3) + Vector3(0, 2.7, 0), look]
	return LookHere.opening(self, holes[0].at) if st == &"run" and stage == 0 and phase == &"play" else []


func outro_step(delta: float) -> void:
	t += delta
	super(delta)


func make_easier() -> void:
	pass


# --- the bot -----------------------------------------------------------------------------

func count() -> String:
	return "%d/%d" % [mini(got, goal), goal] if st == &"run" and phase == &"play" else ""


func task() -> String:
	match st:
		&"big":
			return "Jump on the stuck lump"
		&"over":
			return "Jump on the towels"
		&"boom", &"pruney":
			return "Watch the door"
	return "Stand on hole, stop the lumps" if stage == 0 else "Stand on each steaming hole"


func bot(want_win: bool) -> Dictionary:
	if not _built or st in [&"stuff", &"boom", &"pruney"]:
		return {"still": true, "to": Vector3.INF, "watch": true}
	var me := player.global_position
	if st == &"run":
		var best := Vector3.INF
		var soon := INF
		for l in lumps:
			for h in holes:
				if h.k == &"open" and float(h.s) > float(l.s):
					var eta := (float(h.s) - float(l.s)) / speed()
					if eta < soon:
						soon = eta
						best = h.at
					break
		if best == Vector3.INF:
			best = holes[0].at
		if not want_win:
			return {"to": best + dir * 2.5}
		return {"to": best if flat(me, best) > 0.35 else Vector3.INF, "still": flat(me, best) <= 0.35}
	if st == &"big":
		var at := on_ground(bends[mini(_big_i + 1, 5)])
		var ready_ := _big_s >= _big_to - 0.01
		return {"to": at + (Vector3.ZERO if ready_ else dir * 1.6), "jump": want_win and ready_ and flat(me, at) < 1.7, "eyes": lump_big.global_position}
	var near := INF
	var to := Vector3.INF
	for h in holes:
		if h.k == &"wad" and flat(me, h.at) < near:
			near = flat(me, h.at)
			to = h.at
	return {"to": to, "jump": want_win and near < 1.7}
