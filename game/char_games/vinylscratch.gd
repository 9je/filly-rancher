extends "res://char_games/char_game.gd"
## VINYL SCRATCH: run on her record. It is nine meters across and it turns, and it carries you with it. Eight dark pads on
## it: run over one and it lights, and each time the needle comes to a lit one it PLAYS (a second of a tune each, end to end:
## light them all and you have made the whole tune). The tone arm lies across at your knees: hop it, or it sweeps you up and two lights go out.
## 1. Her side: eight pads, one arm. Then the bass drops. 2. Octavia is on the speaker, and half of the pads are hers now.
## Her bow comes round the other way at the height of your knees. (The other visit: Vinyl scratches. She lifts a hoof,
## everything flashes, and the record jerks backwards under you.) 3. Together, and it turns faster and faster:
## 33, 45, 78. All eight, and it throws everypony into the air, and there you all hang. And then nopony has put the brake on.
## Vinyl never says a word. (Made over 2026-12-27. It was one lit tile a drop, five times.)
##
## THE WIKI ("DJ Pon-3", "Slice of Life" and its gallery; looked at 2026-12-27): she never speaks, never takes the violet
## glasses off, drinks milk from the bottle. A house split down its middle: mirror ball, lights and decks, against a cello, a music
## stand and a red sofa. She tries a beat, Octavia winces ("I'm not sure that's appropriate"), she tries another: "That's more
## like it!" They glare from two halves of one picture. She spins records on her hooves and stands on her head on a deck; both hang still in the air before
## plain violet. "I'm going to be late for the wedding!", and her station (two black towers with cyan rings, a console striped sky and blue,
## wheels under it) bursts out of the house and through town with Octavia still playing on top of a speaker.
## Ours: the record you run on; the music, all of it (tools/synth/games2_sfx.py).

const CelloPlay := preload("res://world/cello_play.gd")
const BarkScript := preload("res://ui/bark.gd")
const Folk := preload("res://world/gala_folk.gd")
const TAVI := &"octavia"
const TOP := 0.35
const R0 := 2.05
const R1 := 4.1
const OUT := 4.55
const SLICE := TAU / 8.0
## A second a pad.
const RPM33 := SLICE
const HERS := Color(0.72, 0.3, 1.0)
const HERS2 := Color(0.2, 0.85, 1.0)
const GOLD := Color(1.0, 0.72, 0.2)

const PROPS: Array = [&"note", &"speaker_cone", &"vs_arm", &"vs_pad", &"vs_platter", &"vs_record", &"vs_rig"]
var _built := false
var _step := 0
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
## The floor of it, as the ground lies: +z to where you came from.
var deck: Node3D
var spin: Node3D
var floor_body: StaticBody3D
var pads: Array[Node3D] = []
var lit: Array[bool] = [false, false, false, false, false, false, false, false]
var omega := 0.0
var want_omega := 0.0
var turned := 0.0
var post: Node3D
var arm: Node3D
const ARM_AT := 2.45
var bow: Node3D
var bow_a := 0.0
var bow_on := 0.0
var rig_: Node3D
var cones: Array[Node3D] = []
var wheels: Array[Node3D] = []
var lamp: OmniLight3D
var number: Label3D
var tavi: StageActor
var stand: Node3D
var playing_it: SkeletonModifier3D
## her (stage 1), drop, split, fast, fly, roll
var st: StringName = &"her"
var st_t := 0.0
var stage := 0
var pump := 0.0
var _said := 0
var _shown := 0
var _on_rig := false
var rig_wall: StaticBody3D = null
var _hang := 0.0
var _toss_t := -1.0
var _toss_from := Vector3.ZERO
var _toss_to := Vector3.ZERO
var _safe := 0.0
var _blink := 0.0
var _scratch_t := 3.0
var _back_t := 0.0
var _rel := {}
var _roll := Vector3.ZERO
var _roll_v := 0.0
var _mash: AudioStreamPlayer
var _kept: Array[AudioStream] = []
var _dipped := false
## &"bow" or &"scratch": never the same visit twice running.
static var _last_turn := -1
var turn_kind: StringName = &"bow"


func begin() -> void:
	timeout = 46.0
	show_seconds = 5.2
	shot_fades = false
	_last_turn = 1 - _last_turn if _last_turn >= 0 else 0
	turn_kind = [&"bow", &"scratch"][_last_turn] if not is_gone(TAVI) else &"scratch"
	StageActor.may_stand(TAVI)


func arena_size() -> float:
	return 8.0


func stands_back() -> float:
	return 6.4


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		if not read_ahead(PROPS):
			super(delta, INF)
			return
		_step += 1
		match _step:
			1:
				_lay()
			2:
				_build_record()
			3:
				_build_pads()
			4:
				_build_rig()
			5:
				_build_arm()
			_:
				# (What it plays, one a frame.)
				var k := _step - 6
				if k < 16:
					_kept.append(SceneSound.stream(StringName("vs_%s%d" % ["d" if k < 8 else "c", k % 8])))
				else:
					_kept.append(SceneSound.stream(&"vs_mash"))
					_built = true
		if _step < 6:
			super(delta, INF)
			return
	_always(delta)
	super(delta, dist)


# --- what stands there -------------------------------------------------------------------

func _lay() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(arena_size())
	_wears()
	var to_p := (player.global_position - home) * Vector3(1, 0, 1)
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	# As the ground lies, and nowhere under it.
	var gx := 0.0
	var gz := 0.0
	var mid := 0.0
	for i in 16:
		var a := TAU * i / 16.0
		var p := home - right * sin(a) * 4.6 + dir * cos(a) * 4.6
		var h := ground(p.x, p.z)
		mid += h / 16.0
		gx += h * sin(a) / 8.0 / 4.6
		gz += h * cos(a) / 8.0 / 4.6
	var x := (-right + Vector3(0, gx, 0)).normalized()
	var z := (dir + Vector3(0, gz, 0)).normalized()
	var y := z.cross(x).normalized()
	deck = Node3D.new()
	add_child(deck)
	deck.global_transform = Transform3D(Basis(x, y, x.cross(y)), Vector3(home.x, mid, home.z))
	var up := 0.0
	for i in 33:
		var a := TAU * (i % 16) / 16.0
		var q := deck.global_transform * (Vector3(sin(a), 0, cos(a)) * (0.0 if i == 32 else (4.6 if i < 16 else 2.6)))
		up = maxf(up, ground(q.x, q.z) - q.y - 0.18)
	deck.global_position += Vector3(0, up, 0)


func _build_record() -> void:
	part(&"vs_platter", deck)
	spin = Node3D.new()
	deck.add_child(spin)
	part(&"vs_record", spin, Vector3(0, 0.3, 0))
	floor_body = StaticBody3D.new()
	floor_body.collision_layer = PROPS_MASK
	var pts := PackedVector3Array()
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(Vector3(sin(a) * 5.6, -0.12, cos(a) * 5.6))
		pts.append(Vector3(sin(a) * 4.55, TOP, cos(a) * 4.55))
	var hull := ConvexPolygonShape3D.new()
	hull.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = hull
	floor_body.add_child(cs)
	deck.add_child(floor_body)
	number = Label3D.new()
	number.text = "33"
	number.font_size = 150
	number.outline_size = 34
	number.pixel_size = 0.0052
	number.modulate = Color(1.0, 0.95, 1.0)
	number.outline_modulate = Color(0.9, 0.2, 0.6)
	number.position = Vector3(0, 0.385, 0.68)
	number.rotation_degrees = Vector3(-90, 0, 0)
	number.visible = false
	deck.add_child(number)


func _build_pads() -> void:
	for i in 8:
		var p := part(&"vs_pad", spin, Vector3(0, TOP, 0))
		p.rotation.y = SLICE * i
		pads.append(p)
	_paint_all()


func _build_rig() -> void:
	var at := on_ground(home - dir * 6.75)
	rig_ = model(&"vs_rig", at, 1.0, dir)
	# (On the far side of the record your camera stood behind her decks and saw their back.)
	rig_wall = lens_wall(rig_)
	for n: Node in rig_.find_children("Wheel*", "Node3D", true, false):
		wheels.append(n as Node3D)
	for s: float in [-1.0, 1.0]:
		cones.append(part(&"speaker_cone", rig_, Vector3(1.55 * s, 0.98, 0.65), 1.1))
		cones.append(part(&"speaker_cone", rig_, Vector3(1.55 * s, 1.95, 0.65), 1.35))
	lamp = OmniLight3D.new()
	lamp.omni_range = 9.0
	lamp.light_energy = 0.0
	lamp.light_color = HERS
	lamp.position = Vector3(0, 3.0, 2.6)
	rig_.add_child(lamp)
	var body := StaticBody3D.new()
	body.collision_layer = PROPS_MASK
	for b: Array in [[Vector3(4.5, 0.5, 2.3), Vector3(0, 0.25, 0)], [Vector3(1.24, 2.1, 1.24), Vector3(-1.55, 1.55, 0)], [Vector3(1.24, 2.1, 1.24), Vector3(1.55, 1.55, 0)],
			[Vector3(1.8, 0.9, 0.9), Vector3(0, 0.95, 0.5)]]:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = b[0]
		cs.shape = box
		cs.position = b[1]
		body.add_child(cs)
	rig_.add_child(body)
	gives_way(body)
	_exit_way()


## The way it will roll when nopony has put the brake on: the longest open one, away from you.
func _exit_way() -> void:
	var most := -1.0
	for turn: float in [1.3, -1.3, 0.9, -0.9, 0.5, -0.5, 0.0]:
		var w := (-dir).rotated(Vector3.UP, turn)
		var far := 0.0
		for k in 8:
			if not is_open(on_ground(rig_.global_position + w * (2.5 + 2.0 * k)), 1.4):
				break
			far = 2.5 + 2.0 * k
		if far > most + 1.5:
			most = far
			_roll = w * far


func _build_arm() -> void:
	post = Node3D.new()
	deck.add_child(post)
	post.position = Vector3(sin(ARM_AT), 0, cos(ARM_AT)) * 5.55
	var whole := part(&"vs_arm", post)
	post.rotation.y = ARM_AT + PI
	arm = whole.find_child("Arm*", true, false) as Node3D
	arm.rotation.x = -0.35
	var body := StaticBody3D.new()
	body.collision_layer = PROPS_MASK
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = 0.4
	c.height = 1.6
	cs.shape = c
	body.add_child(cs)
	post.add_child(body)
	gives_way(body)
	bow = CelloPlay.BOW.instantiate() as Node3D
	ToonStyler.style(bow, &"prop", {})
	bow.scale = Vector3.ONE * 0.01
	bow.visible = false
	deck.add_child(bow)


## Her glasses. (She never takes them off.)
var _glasses: Node3D


func _wears() -> void:
	var v := pony.get(&"visuals") as Node3D if pony != null else null
	var body := v.get_child(0) as Node3D if v != null and v.get_child_count() > 0 else null
	if body != null and Folk.skeleton(body) != null:
		_glasses = Folk.put_on(body, &"vs_glasses")


## But she will push them up, to see a thing better.
func _push_up() -> void:
	if _glasses != null and is_instance_valid(_glasses):
		var tw := _glasses.create_tween().set_parallel()
		tw.tween_property(_glasses, "position", _glasses.position + _glasses.basis.y.normalized() * 0.27 - _glasses.basis.z.normalized() * -0.1, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_glasses, "rotation:x", _glasses.rotation.x + 0.5, 0.2)
	sound(&"scoop_pop")


# --- the pads ----------------------------------------------------------------------------

func _tavis(i: int) -> bool:
	return stage > 0 and i % 2 == 1


func _paint(i: int, k := 1.0) -> void:
	var c := GOLD if _tavis(i) else (HERS if i % 4 == 0 or stage > 0 else HERS2)
	if lit[i]:
		tint(pads[i], c, 0.9 * k)
	else:
		tint(pads[i], c.lerp(Color(0.03, 0.025, 0.06), 0.94 - 0.04 * k), 0.0)


func _paint_all(k := 1.0) -> void:
	for i in pads.size():
		_paint(i, k)


func _count() -> int:
	return lit.count(true)


func _need() -> int:
	return 6 if eased else 8


## Where somepony stands on it: how far out, and at what angle; out: -1 if not on it at all.
func _on(p: Vector3) -> Vector2:
	var q := deck.global_transform.affine_inverse() * p
	return Vector2(Vector2(q.x, q.z).length(), atan2(q.x, q.z))


func _pad_under(p: Vector3) -> int:
	var o := _on(p)
	if o.x < R0 or o.x > R1 + 0.1:
		return -1
	return posmod(roundi((o.y - spin.rotation.y) / SLICE), 8)


func _pad_at(i: int, secs := 0.0) -> Vector3:
	var a := spin.rotation.y + SLICE * i + omega * secs
	return deck.global_transform * Vector3(sin(a) * 3.1, TOP, cos(a) * 3.1)


func _light(i: int) -> void:
	if lit[i]:
		return
	lit[i] = true
	_paint(i, 1.5)
	scene_cue(&"vs_pad", 0.0, 1.0 + 0.09 * _count())
	burst(_pad_at(i) + Vector3(0, 0.3, 0), GOLD if _tavis(i) else HERS, 6, 0.03)


func _put_out(n: int) -> void:
	for k in 8:
		var i := (_last + k) % 8
		if n > 0 and lit[i]:
			lit[i] = false
			_paint(i)
			puff(_pad_at(i) + Vector3(0, 0.2, 0), 0.7, Color(0.4, 0.35, 0.5, 0.6))
			n -= 1


var _last := 0


# --- all the time ------------------------------------------------------------------------

func _always(delta: float) -> void:
	# (Her station has rolled over the hill, and its cones and lamp with it.)
	if deck == null or arm == null or not is_instance_valid(rig_):
		return
	omega = move_toward(omega, want_omega, delta * (9.0 if _back_t > 0.0 else 1.6))
	spin.rotation.y = wrapf(spin.rotation.y + omega * delta, -PI, PI)
	floor_body.constant_angular_velocity = deck.global_basis.y * omega
	pump = maxf(pump - delta * 4.0, 0.0)
	for i in cones.size():
		cones[i].scale = Vector3.ONE * (1.35 if i % 2 else 1.1) * (1.0 + 0.3 * pump)
	lamp.light_energy = 0.5 + 2.6 * pump
	_blink += delta
	if _blink > 0.45:
		_blink = 0.0
		pump = maxf(pump, 0.35)
		_dim = not _dim
		for i in 8:
			if not lit[i]:
				_paint(i, 1.6 if _dim else 0.6)
	# (Up off the record while it can not sweep you: it went through your knees.)
	arm.rotation.x = lerpf(arm.rotation.x, (0.0 if _safe <= 0.3 else -0.7) if absf(omega) > 0.05 else -0.35, 1.0 - exp(-7.0 * delta))
	arm.rotation.y = 0.02 * sin(t * 9.0) * minf(absf(omega), 1.0)
	_needle()
	_bow(delta)
	_tavi_plays()
	lens_wall_on(rig_wall, phase == &"play" and st in [&"split", &"fast"])
	if _on_rig and pony != null:
		pony.global_position = _rig_top() + Vector3(0, _hang, 0)
		pony.set(&"velocity", Vector3.ZERO)
	_toss(delta)
	if phase == &"play" and rig_ != null:
		# (From behind the station you still see the record.)
		var seen := st == &"fly" or st == &"roll"
		for n: Array in [[rig_, 1.6, 2.6], [tavi, 1.0, 1.1], [stand, 1.0, 1.0], [pony, 1.0, 1.0]]:
			if n[0] == null or not is_instance_valid(n[0]):
				continue
			if not seen:
				see_past(n[0], n[1], n[2], delta)
			elif _past.has(n[0]):
				see_past_no_more(n[0])


var _dim := false


func _rig_top() -> Vector3:
	return rig_.global_transform * Vector3(0, 0.51, -0.45)


## The needle comes to a pad: a lit one plays.
func _needle() -> void:
	for i in 8:
		var q := angle_difference(ARM_AT, spin.rotation.y + SLICE * i)
		var was: float = _rel.get(i, q)
		_rel[i] = q
		if absf(q) < 0.6 and absf(was) < 0.6 and signf(q) != signf(was) and absf(omega) > 0.2:
			if lit[i]:
				pump = 1.0
				if st != &"fast":
					var pitch := clampf(absf(omega) / RPM33, 0.6, 1.6)
					scene_cue(StringName("vs_%s%d" % ["c" if _tavis(i) else "d", i]), 0.0, pitch)
				glint(_pad_at(i) + Vector3(0, 0.9, 0), GOLD if _tavis(i) else HERS2)
				_note(_pad_at(i) + Vector3(0, 0.5, 0), GOLD if _tavis(i) else HERS)
			elif st != &"fast":
				sound(&"reel_tick", _pad_at(i))


func _note(at: Vector3, c: Color) -> void:
	var n := model(&"note", at, 0.5, dir)
	tint(n, c, 0.6)
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "global_position", at + Vector3(randf_range(-0.6, 0.6), 1.9, randf_range(-0.6, 0.6)), 1.0).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "scale", Vector3.ONE * 0.02, 0.3).set_delay(0.7)
	tw.chain().tween_callback(n.queue_free)


## Octavia's bow, as long as the record is wide, coming round the other way.
func _bow(delta: float) -> void:
	var on := 1.0 if turn_kind == &"bow" and (st == &"split" and st_t > 1.6 or st == &"fast") else 0.0
	bow_on = move_toward(bow_on, on, delta * 1.6)
	bow.visible = bow_on > 0.02
	if not bow.visible:
		return
	bow_a = wrapf(bow_a - delta * (0.62 if st == &"split" else 0.5), -PI, PI)
	var b := Basis(Vector3.UP, bow_a - PI / 2.0)
	bow.transform = Transform3D(b.scaled(Vector3.ONE * 5.6 * maxf(bow_on, 0.02)), Vector3(sin(bow_a), 0, cos(bow_a)) * 2.5 + Vector3(0, TOP + 0.32 + 0.5 * (1.0 - bow_on), 0))


func _tavi_plays() -> void:
	if tavi == null or playing_it == null or stand == null:
		return
	var up := Vector3(0, _hang, 0)
	stand.global_transform = Transform3D(Basis.looking_at(rig_.global_basis.z, Vector3.UP), rig_.global_transform * Vector3(-1.55, 2.62, 0.1) + up)
	tavi.global_position = stand.global_position
	playing_it.set("k", move_toward(float(playing_it.get("k")), 1.0, 0.03))
	playing_it.set("stroke", sin(t * (5.0 if st == &"split" else 9.0)))
	CelloPlay.lay_props(playing_it.get("cello"), playing_it.get("bow"), playing_it.get("k"), playing_it.get("stroke"))


## Swept up: over the arm and down again behind it.
func _toss(delta: float) -> void:
	if _toss_t < 0.0:
		return
	_toss_t += delta / 0.5
	if _toss_t >= 1.0:
		_toss_t = -1.0
		ride_end()
		return
	ride(_toss_from.lerp(_toss_to, _toss_t) + Vector3(0, 4.4 * _toss_t * (1.0 - _toss_t), 0))


func ride_lost() -> void:
	_toss_t = -1.0
	ride_end()


# --- her show ----------------------------------------------------------------------------

func demo_focus() -> Vector3:
	return home - dir * 1.6 + Vector3(0, 0.9, 0)


## It starts to turn; down she comes, over two pads (each lights), and the needle plays them. That is you, now.
func demo(_delta: float, s: float) -> void:
	if not _built or rig_ == null:
		return
	match _shown:
		0:
			_shown = 1
			_on_rig = true
			pony_face(home)
			show_mood(&"cocky", 5.0)
			puff(_rig_top() + Vector3(0, 0.8, 0), 1.6, Color(0.75, 0.5, 1.0, 0.7))
		1:
			if s > 0.45:
				_shown = 2
				pony_act(&"nod")
				want_omega = -RPM33
				scene_cue(&"vs_pull", -2.0, 0.7)
				_dip(true)
		2:
			if s > 1.1:
				_shown = 3
				_on_rig = false
				pony.global_position = deck.global_transform * Vector3(0, TOP + 0.05, -3.9)
				pony_act(&"hop")
		3:
			var i := _pad_under(pony.global_position)
			if i >= 0 and up_of(pony) < 0.4:
				_last = i
				_light(i)
			if s > 1.4 and s < 4.0:
				var n := _pad_under(pony.global_position)
				if int(s / 0.3) != int((s - _delta) / 0.3):
					# With it, round to the needle, which is on its way to her too.
					var a := _on(pony.global_position).y - 1.0
					if angle_difference(a, ARM_AT) > -0.75 or _count() >= 3:
						a = _on(pony.global_position).y + 0.35
					pony_to(deck.global_transform * Vector3(sin(a) * 3.1, TOP, cos(a) * 3.1), 6.0)
				if n >= 0 and _count() >= 3 and s > 3.2:
					_shown = 4
			if s > 4.0:
				_shown = 4
		4:
			if s > 4.0:
				_shown = 5
				pony_act(&"hop")
				pony_face(player.global_position)


func up_of(who: Node3D) -> float:
	return (deck.global_transform.affine_inverse() * who.global_position).y - TOP


func start_play() -> void:
	_on_rig = true
	_safe = 2.0
	puff(_rig_top() + Vector3(0, 0.8, 0), 1.6, Color(0.75, 0.5, 1.0, 0.7))
	pony_face(home + dir * 4.0)
	want_omega = -RPM33
	_dip(true)
	_to(&"her")
	_hers = _count()


## Pads she lit to show you.
var _hers := 0


func _to(s: StringName) -> void:
	st = s
	st_t = 0.0
	_said = 0


# --- the round ---------------------------------------------------------------------------

func step(delta: float, _dist: float) -> void:
	st_t += delta
	_safe = maxf(_safe - delta, 0.0)
	match st:
		&"her":
			_play_pads(delta)
			if _count() >= _need():
				_drop()
		&"split":
			if st_t < 1.4:
				if _said == 0 and st_t > 0.5:
					_said = 1
					_bark("I'm not sure that's appropriate.")
				return
			if turn_kind == &"scratch":
				_scratches(delta)
			_play_pads(delta)
			if _count() >= _need():
				_drop()
		&"fast":
			_faster()
			if st_t > 0.8:
				_play_pads(delta)
			if _count() >= _need():
				_fly()
		&"drop":
			_dropping()
		&"fly":
			_flying(delta)
		&"roll":
			_rolling(delta)


func _bark(text: String) -> void:
	if tavi != null:
		BarkScript.game_line(tavi, text)


func _play_pads(delta: float) -> void:
	if riding:
		return
	var o := _on(player.global_position)
	if o.x > OUT + 0.6:
		return
	var h := up_of(player)
	var i := _pad_under(player.global_position)
	if i >= 0 and h < 0.25:
		_last = i
		_light(i)
	var hit := INF
	if o.x > 2.0 and o.x < 5.2:
		hit = angle_difference(o.y, ARM_AT) * o.x
	var by_bow := false
	if bow_on > 0.9 and o.x > 0.6 and o.x < 4.5:
		var q := angle_difference(o.y, bow_a) * o.x
		if absf(q) < absf(hit):
			hit = q
			by_bow = true
	if caught_by(absf(hit) < 0.42 and h < 0.5 and _safe <= 0.0, delta):
		_swept(hit, o, by_bow)


## It has you: over it you go, and two lights with you.
func _swept(q: float, o: Vector2, by_bow: bool) -> void:
	_safe = 1.0
	var way := signf(q) if absf(q) > 0.02 else -1.0
	var a := o.y + way * (2.0 + absf(q)) / maxf(o.x, 1.6)
	_toss_from = player.global_position
	_toss_to = deck.global_transform * Vector3(sin(a) * o.x, TOP + 0.02, cos(a) * o.x)
	_toss_t = 0.0
	scene_cue(&"vs_scratch", 0.0, 0.8 if by_bow else 1.0)
	burst(player.global_position + Vector3(0, 0.7, 0), GOLD if by_bow else HERS2, 9, 0.14)
	_put_out(1 if eased else 2)
	if by_bow and tavi != null:
		tavi.express(&"wince")
	fail()


func reset_round() -> void:
	pass


# --- the bass ----------------------------------------------------------------------------

func _drop() -> void:
	_to(&"drop")
	for i in 8:
		lit[i] = true
	_paint_all(1.6)
	scene_cue(&"vs_rise", 0.0, 1.5)
	pony_act(&"nod")


func _dropping() -> void:
	if st_t < 0.95:
		if int(st_t * 14.0) % 2 == 0:
			_paint_all(2.0)
		else:
			_paint_all(0.5)
		return
	if _said == 0:
		_said = 1
		pump = 1.6
		scene_cue(&"vs_drop", 0.0)
		jolt(0.35)
		for i in 8:
			burst(_pad_at(i) + Vector3(0, 0.4, 0), [HERS, HERS2, GOLD][i % 3], 5, 0.0)
		pony_act(&"rear")
		show_mood(&"grin", 2.0)
	if st_t > 1.9:
		stage += 1
		for i in 8:
			lit[i] = false
		_paint_all()
		if stage == 1:
			_tavi_comes()
			_to(&"split")
			_scratch_t = 3.2
			# (Clear of you.)
			bow_a = _on(player.global_position).y + PI
		else:
			_bark("That's more like it!")
			if tavi != null:
				tavi.express(&"grin")
			want_omega = -RPM33 * 1.25
			number.visible = true
			_mash = SceneSound.music(self, &"vs_mash", -2.0)
			if _mash != null:
				_mash.finished.connect(_again)
			_to(&"fast")


func _again() -> void:
	if st == &"fast" and is_inside_tree():
		_mash = SceneSound.music(self, &"vs_mash", -2.0)
		if _mash != null:
			_mash.pitch_scale = clampf(absf(omega) / RPM33, 1.0, 1.6)
			_mash.finished.connect(_again)


## Up on the speaker, behind her cello, and not pleased.
func _tavi_comes() -> void:
	if tavi != null or is_gone(TAVI) or not StageActor.may_stand(TAVI):
		return
	var at := rig_.global_transform * Vector3(-1.55, 2.62, 0.1)
	tavi = StageActor.spawn(self, TAVI, at, rad_to_deg(atan2(-dir.x, -dir.z)))
	if StageActor.out_there(get_tree(), TAVI):
		tavi.twin = true
	else:
		tavi.only_one()
	tavi.express(&"wince", 0.0)
	stand = Node3D.new()
	add_child(stand)
	stand.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), at)
	var ps := CelloPlay.props(stand)
	CelloPlay.lay_props(ps[0], ps[1], 0.0)
	playing_it = CelloPlay.attach(tavi.body, stand, ps[0], ps[1])
	puff(at + Vector3(0, 0.8, 0), 1.7, Color(0.85, 0.8, 0.9, 0.8))
	scene_cue(&"pop_up", -4.0)


## A hoof on the record: a warning, and then it goes backwards.
func _scratches(delta: float) -> void:
	if _back_t > 0.0:
		_back_t -= delta
		if _back_t <= 0.0:
			want_omega = -RPM33
		return
	var was := _scratch_t
	_scratch_t -= delta
	if was > 0.8 and _scratch_t <= 0.8:
		pony_act(&"rear")
		scene_cue(&"vs_pull", 0.0)
		show_mood(&"cocky", 1.5)
	if _scratch_t < 0.8 and int(_scratch_t * 12.0) != int(was * 12.0):
		_paint_all(2.2 if int(_scratch_t * 12.0) % 2 == 0 else 0.6)
	if _scratch_t <= 0.0:
		_scratch_t = by_tier(4.2, 3.6, 3.0)
		_back_t = 1.0
		want_omega = RPM33 * 2.1
		scene_cue(&"vs_scratch", 1.0)
		jolt(0.12)
		if tier > 0 and not eased:
			# (One of them she scratches out.)
			_put_out(1)
		_paint_all()


## 33. 45. 78.
func _faster() -> void:
	var k := clampf(float(_count()) / 7.0, 0.0, 1.0)
	want_omega = -RPM33 * lerpf(1.25, by_tier(1.7, 1.85, 2.0), k)
	var says := "45" if k < 0.55 else "78"
	if number.text != says:
		number.text = says
		number.scale = Vector3.ONE * 1.7
		number.create_tween().tween_property(number, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		scene_cue(&"vs_rise", -6.0, 2.0)
	if _mash != null and is_instance_valid(_mash):
		_mash.pitch_scale = clampf(absf(omega) / RPM33, 1.0, 1.6)


# --- everypony hangs in the air ------------------------------------------------------------

var _fly_from := Vector3.ZERO
var _drop_cloth: Node3D


## Plain violet behind them, with rays in it, as when the two of them hang there in the show.
func _violet() -> void:
	var m := ImmediateMesh.new()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 24:
		var a := TAU * i / 24.0
		var b := TAU * (i + 1) / 24.0
		m.surface_set_color(Color(0.36, 0.12, 0.62) if i % 2 == 0 else Color(0.47, 0.2, 0.76))
		m.surface_add_vertex(Vector3(0, 0, 0))
		m.surface_add_vertex(Vector3(sin(a), cos(a), 0) * 12.0)
		m.surface_add_vertex(Vector3(sin(b), cos(b), 0) * 12.0)
	m.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_transform = Transform3D(rig_.global_basis, rig_.global_transform * Vector3(0, 2.6, -1.35))
	mi.scale = Vector3.ONE * 0.01
	_drop_cloth = mi


func _fly() -> void:
	_to(&"fly")
	for i in 8:
		lit[i] = true
	_paint_all(1.8)
	_toss_t = -1.0
	_fly_from = player.global_position
	SceneSound.stop(_mash, 0.05)
	_mash = null
	scene_cue(&"vs_rise", 0.0, 2.2)


const FLY_TO := Vector3(0.0, 1.9, -1.2)


func _flying(_delta: float) -> void:
	var s := st_t - 0.55
	if s < 0.0:
		return
	if _said == 0:
		_said = 1
		pump = 1.8
		scene_cue(&"vs_drop", 1.0)
		jolt(0.5)
		want_omega = 0.0
		for i in 8:
			burst(_pad_at(i) + Vector3(0, 0.4, 0), [HERS, HERS2, GOLD][i % 3], 5, 0.0)
		show_mood(&"grin", 3.0)
		pony_face(home + dir * 9.0)
		pony_act(&"jump")
		_violet()
		if tavi != null:
			tavi.express(&"gasp")
	# Up, and there they all hang; and down.
	var up := smoothstep(0.0, 0.28, s) * (1.0 - smoothstep(1.55, 1.85, s))
	_hang = 1.15 * up + 0.05 * sin(s * 5.0) * up
	if _drop_cloth != null and is_instance_valid(_drop_cloth):
		_drop_cloth.scale = Vector3.ONE * maxf(0.01, smoothstep(0.04, 0.3, s) * (1.0 - smoothstep(1.5, 1.75, s)))
	if s < 1.85:
		var to := rig_.global_transform * Vector3(-3.1, 0.5, 1.5)
		ride(_fly_from.lerp(to, smoothstep(0.0, 0.3, s)) + Vector3(0, 1.75 * up + 0.05 * sin(s * 4.0) * up, 0), true)
		ride_facing(atan2(-dir.x, -dir.z), 0.0, &"")
		return
	if _said == 1:
		_said = 2
		ride_end()
		_hang = 0.0
		if _drop_cloth != null:
			_drop_cloth.queue_free()
			_drop_cloth = null
		scene_cue(&"rump_thud", -2.0)
		jolt(0.2)
		puff(player.global_position + Vector3(0, 0.3, 0), 1.6, Color(0.9, 0.85, 1.0, 0.7))
	if s > 2.35:
		_to(&"roll")


## The three of you, the violet behind, and nothing else.
func play_shot() -> Array:
	if st == &"fly" and st_t > 0.5 or st == &"roll" and st_t < 2.3:
		var side := -deck.global_basis.x * 0.8
		return [on_ground(home + dir * 2.2 + side) + Vector3(0, 1.9, 0), on_ground(home - dir * 6.0 + side) + Vector3(0, 2.45, 0)]
	return []


## The brake.
func _rolling(delta: float) -> void:
	if _said == 0:
		_said = 1
		_on_rig = false
		pony.global_position = on_ground(rig_.global_position + dir * 1.9 + right * 0.4)
		pony_face(rig_.global_position)
		sound(&"gate_latch", rig_.global_position)
		_push_up()
		show_mood(&"oh", 1.6)
	_roll_out(delta)
	if _said == 1 and st_t > 0.7:
		_said = 2
		_bark("Vinyl? The BRAKE! VINYL!")
		if tavi != null:
			tavi.express(&"oh")
	if _said == 2 and st_t > 2.1:
		_said = 3
		scene_cue(&"party_horn", -8.0)
		win()


func _roll_out(delta: float) -> void:
	if rig_ == null or not is_instance_valid(rig_):
		return
	_roll_v = minf(_roll_v + delta * 2.6, 6.5)
	var way := _roll.normalized() if _roll.length() > 1.0 else -dir
	var next := on_ground(rig_.global_position + way * _roll_v * delta)
	for w in wheels:
		if is_instance_valid(w):
			w.rotate_x(-_roll_v * delta / 0.3)
	rig_.global_position = next
	rig_.rotation.z = 0.02 * sin(st_t * 17.0) * minf(_roll_v, 1.0)
	if int(st_t * 6.0) != int((st_t - delta) * 6.0):
		puff(next + Vector3(0, 0.3, 0) - way * 1.2, 1.1, Color(0.85, 0.8, 0.7, 0.6))
	_gone += _roll_v * delta
	if _gone > maxf(_roll.length() - 1.0, 5.0):
		# Over the hill, still playing.
		var small := move_toward(rig_.scale.x, 0.0, delta * 2.5)
		if small <= 0.05:
			puff(next + Vector3(0, 1.0, 0), 2.6, Color(0.9, 0.86, 0.8, 0.8))
			rig_.queue_free()
			rig_ = null
			if tavi != null:
				tavi.visible = false
				stand.visible = false
			return
		rig_.scale = Vector3.ONE * small
		tavi.scale = Vector3.ONE * small if tavi != null else Vector3.ONE


var _gone := 0.0


func outro_step(delta: float) -> void:
	st_t += delta
	t += delta
	_roll_out(delta)
	if rig_ != null:
		_tavi_plays()
	super(delta)


func make_easier() -> void:
	_paint_all()


## The meadow's own music makes way for hers.
func _dip(on: bool) -> void:
	if on == _dipped:
		return
	_dipped = on
	var ranch := get_node_or_null(^"/root/Ranch")
	if ranch != null and ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


func _exit_tree() -> void:
	super()
	_dip(false)
	if _glasses != null and is_instance_valid(_glasses) and is_instance_valid(pony):
		var v := pony.get(&"visuals") as Node3D
		if v != null and v.get_child_count() > 0:
			Folk.take_off(v.get_child(0) as Node3D, &"vs_glasses")


# --- the bot -----------------------------------------------------------------------------

var _bot_a := NAN
var _bot_v := 0.0


func hint_point() -> Vector3:
	if st != &"her" and st != &"split" and st != &"fast" or _on(player.global_position).x < OUT:
		return Vector3.INF
	return home


func count() -> String:
	var hers := mini(_hers, _need() - 1) if st == &"her" else 0
	return "%d/%d" % [clampi(_count() - hers, 0, _need() - hers), _need() - hers] if st in [&"her", &"split", &"fast"] else ""


func task() -> String:
	if st in [&"drop", &"fly", &"roll"]:
		return "Hold on tight"
	return "Light every pad, jump the arm"


func bot(want_win: bool) -> Dictionary:
	if not _built or st == &"drop" or st == &"fly" or st == &"roll" or riding:
		return {"still": true, "to": Vector3.INF, "watch": true}
	var o := _on(player.global_position)
	var best := Vector3.INF
	var near := INF
	for i in 8:
		if lit[i]:
			continue
		var p := _pad_at(i, 0.4)
		var d := flat(p, player.global_position)
		if d < near:
			near = d
			best = p
	if best == Vector3.INF:
		best = home
	var jump := false
	if want_win and o.x > 1.9 and o.x < 5.0 and up_of(player) < 0.2:
		var dt := get_physics_process_delta_time()
		var marks: Array[float] = [ARM_AT]
		if bow_on > 0.8:
			marks.append(bow_a)
		if not is_nan(_bot_a):
			_bot_v = lerpf(_bot_v, angle_difference(_bot_a, o.y) / maxf(dt, 0.001), 0.3)
		for k in marks.size():
			var v := _bot_v + (0.6 if k == 1 else 0.0)
			var q := angle_difference(o.y, marks[k])
			if q * v > 0.0 and absf(q) - 0.42 / o.x < absf(v) * 0.24:
				jump = true
	_bot_a = o.y
	return {"to": best, "jump": jump, "eyes": deck.global_transform * Vector3(0, TOP, -2.0)}
