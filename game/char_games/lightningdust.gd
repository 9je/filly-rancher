extends "res://char_games/char_game.gd"
## LIGHTNING DUST. She only comes out in rain and storms.
## 1. THE TWISTER. Run rings round it WITH the wind: it winds up, taller and faster, and throws barrels round the ring for you to
##    hop. Into a barrel, or too long against the wind = soft fail: it loses some of its wind.
## 2. One of two (turn_kind):
##    LOOSE. Wound all the way it goes for a walk, with somepony in it. "Not my problem." Round it the OTHER way, against the
##    wind, till there is no wind left: now it shoves you back and the barrels come at you head on. Down she comes.
##    THE WASHOUTS. Up you go, and what you come down on is her rocket, strapped. Round the ring on it, between the fires, each pair
##    somewhere else (soft fail: it goes off under you). It is only a rocket: at the end it goes up.
## No button but jump (N53).
##
## THE WIKI ("Wonderbolts Academy", "The Washouts", their galleries; looked at 2026-12-30): she and Dash whip up a twister to bust clouds with,
## it gets away from them, and in it goes a hot air balloon with five friends; "Yeah, but it was AWESOME." Years on she has
## a show of her own, black goggles and torn sleeves, and lashes a filly to a striped rocket with fins on small wheels, to go
## over a row of carts and through fire. Nopony is to say "safe".
## (2026-12-30: it was the first part and no more.)

const LookHere := preload("res://world/look_here.gd")
const TWISTER := preload("res://shaders/twister.gdshader")
const RING := 4.3
const IN := 1.9
const OUT := 8.0
const BARREL_R := 0.85
## From so far off the red under a barrel begins to fill, and at so far it is full.
const HOP_FROM := 5.0
const HOP_AT := 1.7
const GOLD := Color(1.0, 0.82, 0.25)

var home := Vector3.ZERO
## Where it was at first: the middle of the field.
var mid := Vector3.ZERO
var funnel: MeshInstance3D
var mat: ShaderMaterial
## 0 to 1: how far it is wound up. `shown` is what is drawn, easing after it.
var power := 0.0
var shown := 0.0
var laps := 3.0
var lost := 0.28
var spin := 0.0
## {"node", "a", "r", "speed", "safe"}
var barrels: Array[Dictionary] = []
var curls: Array[Dictionary] = []
var _set := false
## &"wind", &"loose", &"rocket"
var part_now: StringName = &"wind"
static var _last_turn := -1
var turn_kind: StringName = &"loose"
const PROPS: Array[StringName] = [&"wind_curl", &"barrel", &"ld_rocket", &"find_flame"]
const RIDERS: Array[StringName] = [&"pinkiepie", &"derpyhooves", &"fluttershy", &"berrypunch", &"bonbon"]
var rider_id: StringName = &""
var rng := RandomNumberGenerator.new()
var _last_a := INF
var _against := 0.0
var _hurt := 0.0
var _her_a := 0.0
var _dust_t := 0.0
var _tick := 0
var _demo := 0
## Seconds since the fling, or -1.
var _fling := -1.0


func begin() -> void:
	timeout = 45.0
	show_seconds = 4.8
	laps = by_tier(1.7, 2.1, 2.5)
	_last_turn = next_visit(_last_turn)
	turn_kind = [&"loose", &"rocket"][_last_turn]
	if turn_kind == &"loose":
		rider_id = whoever(RIDERS)


func demo_focus() -> Vector3:
	return home + Vector3(0, 1.8, 0) if _set else Vector3.INF


func _ring(a: float, r: float) -> Vector3:
	return on_ground(home + Vector3(cos(a), 0, sin(a)) * r)


func _angle(p: Vector3) -> float:
	return atan2(p.z - home.z, p.x - home.x)


func arena_size() -> float:
	return 6.5


## (The next barrel comes round the bend.)
func stands_back() -> float:
	return 7.0


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		if not read_ahead(PROPS):
			super(delta, INF)
			return
		_set = true
		_lay()
	if rider_id != &"" and rider == null:
		StageActor.at_hand(rider_id)
	_blow(delta)
	super(delta, dist)


func _lay() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(arena_size())
	mid = home
	_her_a = _angle(pony.global_position)
	funnel = MeshInstance3D.new()
	funnel.mesh = _funnel_mesh()
	mat = ShaderMaterial.new()
	mat.shader = TWISTER
	funnel.material_override = mat
	funnel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(funnel)
	funnel.global_position = home
	funnel.scale = Vector3.ONE * 0.01
	for k in 12:
		var c := model(&"wind_curl", home)
		tint(c, Color(0.95, 0.99, 1.0), 0.3)
		curls.append({"node": c, "a": TAU * k / 12.0, "r": rng.randf_range(2.6, 6.4), "h": rng.randf_range(0.5, 2.6)})


## A trumpet: narrow at the grass, flaring as it climbs. UV.x goes round, UV.y goes up.
static func _funnel_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 18
	var cols := 28
	for j in rows + 1:
		var h := float(j) / rows
		var r := 0.3 + 0.55 * h + 1.55 * pow(h, 2.4) + 0.12 * exp(-h * 14.0) * 4.0
		for i in cols + 1:
			var a := TAU * i / cols
			st.set_uv(Vector2(float(i) / cols, h))
			st.set_normal(Vector3(cos(a), 0.0, sin(a)))
			st.add_vertex(Vector3(cos(a) * r, h * 6.4, sin(a) * r))
	for j in rows:
		for i in cols:
			var p := j * (cols + 1) + i
			for v: int in [p, p + 1, p + cols + 1, p + 1, p + cols + 2, p + cols + 1]:
				st.add_index(v)
	return st.commit()


## The wind itself, every frame: funnel, curls, dust.
func _blow(delta: float) -> void:
	_hurt = maxf(0.0, _hurt - delta)
	shown = lerpf(shown, power, 1.0 - exp(-delta * 4.0))
	spin -= delta * lerpf(0.7, 2.6, shown)
	mat.set_shader_parameter(&"spin", spin)
	mat.set_shader_parameter(&"power", shown)
	var s := lerpf(0.32, 1.15, shown)
	if _fling >= 0.0:
		s += _fling * 0.9
		mat.set_shader_parameter(&"see", clampf(1.3 - _fling * 1.1, 0.0, 1.0))
	funnel.scale = Vector3(s * 0.85, s, s * 0.85)
	for c in curls:
		c["a"] += delta * lerpf(0.9, 2.0, shown)
		var n: Node3D = c["node"]
		var at := _ring(c["a"], c["r"])
		n.global_position = at + Vector3(0, c["h"], 0)
		n.look_at(n.global_position + Vector3(-sin(c["a"]), 0, cos(c["a"])), Vector3.UP)
	_dust_t -= delta
	if _dust_t <= 0.0:
		_dust_t = lerpf(0.5, 0.16, shown)
		puff(_ring(rng.randf() * TAU, 0.8 + shown), 0.8 + shown, Color(0.86, 0.84, 0.74, 0.55), 0.7, 0.7)


# --- show -----------------------------------------------------------------------------

func demo_reset() -> void:
	_demo = 0
	power = 0.0


func demo(delta: float, st: float) -> void:
	if _demo == 0:
		_demo = 1
		say("Watch THIS, rookie!")
		pony_act(&"rear")
	elif st > 0.8 and st < 4.0:
		_her_a = _angle(pony.global_position)
		pony_to(_ring(_her_a + 0.75, 3.4), 8.0)
		power = clampf((st - 0.8) / 3.0, 0.0, 1.0) * 0.75
	elif st >= 4.0 and _demo == 1:
		_demo = 2
		pony_face(player.global_position)
		pony_act(&"hop")
		say("With the wind! Go go go!")
	if _demo == 2:
		power = maxf(0.1, power - delta * 0.9)


# --- play -----------------------------------------------------------------------------

func start_play() -> void:
	power = 0.1
	_last_a = INF
	var n: int = by_tier(1, 2, 2)
	var from := _angle(player.global_position)
	for k in n:
		var b := part(&"barrel", self, Vector3.ZERO, 0.8)
		b.scale = Vector3.ONE * 0.05
		b.create_tween().tween_property(b, "scale", Vector3.ONE * 0.8, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		barrels.append({"node": b, "a": from + TAU * (k + 0.6) / n, "r": RING + [0.0, 0.9, -0.8][k], "roll": 0.0,
			"cue": drop_cue(home, false, BARREL_R / 0.9)})
	# (Nothing on the grass said where to run, or which way round: strangers, 2026-12-31.)
	_draw_lap()
	LookHere.at(self, home)


## The lap to run, in arrows on the grass, the way the wind goes round.
var _lap_marks: Array[Sprite3D] = []
func _draw_lap() -> void:
	for k in 9:
		# (A hand over the grass, not on it: half of each was between the blades.)
		var d := glow_sprite(&"arrow", home, 1.9, Color(1.0, 0.8, 0.2))
		d.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		d.axis = Vector3.AXIS_Y
		_lap_marks.append(d)
	_turn_lap(1.0)


func _turn_lap(way: float) -> void:
	for k in _lap_marks.size():
		var a := TAU * k / _lap_marks.size()
		_lap_marks[k].global_position = _ring(a, RING) + Vector3(0, 0.42, 0)
		_lap_marks[k].rotation.y = atan2(-sin(a) * way, cos(a) * way)


func _airborne() -> bool:
	return player.global_position.y > ground(player.global_position.x, player.global_position.z) + 0.3


func step(delta: float, _dist: float) -> void:
	if part_now == &"loose":
		_loose(delta)
		return
	if part_now == &"rocket":
		_rocket(delta)
		return
	if _fling >= 0.0:
		_fly(delta)
		return
	var p := player.global_position
	var a := _angle(p)
	var r := flat(p, home)
	_roll(delta)
	# She laps the outside, just ahead of you, like it is a race.
	if pony != null:
		_her_a = _angle(pony.global_position)
		var gap := wrapf(a + 0.7 - _her_a, -PI, PI)
		pony_to(_ring(_her_a + 0.6, 6.4), clampf(5.4 + gap * 3.0, 2.5, 8.0))
	if _last_a != INF and r > IN and r < OUT:
		# Metres run round the ring; hugging the middle is no short cut.
		var ran := clampf(wrapf(a - _last_a, -PI, PI) * minf(r, RING), -0.4, 0.4)
		if ran > 0.002 and _hurt <= 0.0:
			power += ran / (TAU * RING * laps)
			_against = maxf(0.0, _against - ran)
		elif ran < -0.002:
			_against -= ran
			power = maxf(0.06, power + ran / (TAU * RING * laps))
		else:
			power = maxf(0.06, power - delta * 0.03)
	else:
		power = maxf(0.06, power - delta * 0.03)
	_last_a = a
	if _against > 4.0:
		_against = 0.0
		say("Other way! WITH the wind!")
		# (The first time you are told, and that is all: nobody can know it. After that it is a miss.)
		if _told:
			fail()
		_told = true
	# A click at each eighth, rising: you hear it winding up.
	if int(power * 8.0) > _tick:
		_tick = int(power * 8.0)
		sound(&"wheel_ratchet", home)
		puff(home, 2.0 + power * 2.0, Color(GOLD, 0.5), 1.6, 0.5)
		if _tick == 5:
			say("Ha! Keep up!")
	if power >= 1.0:
		if turn_kind == &"loose":
			_off_it_goes()
		else:
			_let_go()


func _roll(delta: float) -> void:
	var p := player.global_position
	var hit := false
	for b in barrels:
		var w := lerpf(0.28, 0.5, power)
		b["a"] += delta * w
		b["roll"] += delta * w * float(b["r"]) / 0.35
		var n: Node3D = b["node"]
		var at := _ring(b["a"], b["r"])
		var out := Vector3(cos(b["a"]), 0, sin(b["a"]))
		var on := out.cross(Vector3.UP)
		n.global_transform = Transform3D(Basis(on, out, on.cross(out)).rotated(out, float(b["roll"])).scaled(n.scale), at + Vector3(0, 0.34, 0) - out * 0.4)
		# (WHEN TO HOP, 2026-12-25: the red fills as you come up to it from behind, and full is now.)
		var before := wrapf(float(b["a"]) - _angle(p), -PI, PI) * RING
		var from := HOP_FROM
		var hop := HOP_AT
		if part_now == &"loose":
			# (Head on: they come at you as fast as you run at them.)
			before = -before
			from = 8.0
			hop = 2.6
		var near := before > 0.0 and before < from and absf(flat(p, home) - float(b["r"])) < 1.6
		var cue: Node3D = b["cue"]
		cue.visible = near
		if near:
			cue.global_position = at
			drop_fill(cue, inverse_lerp(from, hop, before))
		if _hurt <= 0.0 and flat(p, at) < BARREL_R and p.y - at.y < 0.5:
			hit = true
			_hit_at = at
	if caught_by(hit, delta) and _hurt <= 0.0:
		_hurt = 1.2
		puff(_hit_at + Vector3(0, 0.6, 0), 1.2, Color(0.8, 0.65, 0.45, 0.8), 0.5, 0.4)
		sound(&"delivery_thud", _hit_at)
		fail()


var _hit_at := Vector3.ZERO
var _told := false


## Not back to the start: some of its wind goes, and you are on your hooves again.
func reset_round() -> void:
	if part_now == &"loose":
		power = minf(1.0, power + lost * 0.7)
		_tick = int((1.0 - power) * 8.0)
		return
	if part_now == &"rocket":
		return
	power = maxf(0.06, power - lost)
	_tick = int(power * 8.0)


func make_easier() -> void:
	laps *= 0.7
	lost = 0.12


## Wound all the way: up you both go.
func _let_go() -> void:
	_fling = 0.0
	power = 1.0
	sound(&"boom_launch", home)
	say("WOOOOO!")
	for d in _lap_marks:
		if is_instance_valid(d):
			d.visible = false
	for b in barrels:
		(b["cue"] as Node3D).queue_free()
		var n: Node3D = b["node"]
		var tw := n.create_tween()
		tw.tween_property(n, "global_position", n.global_position + Vector3(0, 9, 0) + (n.global_position - home) * 1.6, 0.9)
		tw.parallel().tween_property(n, "scale", Vector3.ONE * 0.05, 0.9)
	for k in 10:
		var s := glow_sprite(&"star", home + Vector3(0, 1.0, 0), 0.5, GOLD)
		var a := TAU * k / 10.0
		var tw := s.create_tween()
		tw.tween_property(s, "global_position", home + Vector3(cos(a) * 5.0, 6.0 + (k % 3) * 1.5, sin(a) * 5.0), 1.0).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(s, "scale", Vector3.ONE * 0.05, 1.3)
	var body := player as CharacterBody3D
	if body != null:
		var a := _angle(player.global_position)
		body.velocity = Vector3(-sin(a) * 3.0, 14.0, cos(a) * 3.0)
		if player.has_method("play_once"):
			player.call("play_once", &"jump")
	var hers: Node3D = pony.get(&"visuals") if pony != null else null
	if hers != null:
		pony_act(&"jump")
		var tw := hers.create_tween()
		tw.tween_property(hers, "position:y", 9.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(hers, "rotation:y", hers.rotation.y + TAU * 2.0, 1.3)
		tw.tween_property(hers, "position:y", 0.0, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _fly(delta: float) -> void:
	_fling += delta
	# Down again, and on to that.
	if _fling > 1.0 and not _airborne() or _fling > 3.5:
		funnel.visible = false
		for c in curls:
			(c["node"] as Node3D).visible = false
		barrels.clear()
		part_now = &"rocket"
		_go(&"come")


var st: StringName = &""
var st_t := 0.0


func _go(to: StringName) -> void:
	st = to
	st_t = 0.0


# --- loose ----------------------------------------------------------------------------------------------

var rider: StageActor
var _rider_a := 0.0
var _to := Vector3.ZERO
var _unwind := 1.6
var _told_loose := 0.0


## It has had enough of standing there.
func _off_it_goes() -> void:
	part_now = &"loose"
	_turn_lap(-1.0)
	power = 1.0
	_tick = 0
	_last_a = INF
	_unwind = by_tier(1.5, 1.9, 2.3)
	_to = home
	sound(&"boom_launch", home)
	scene_cue(&"whoosh_by", -2.0, 0.7)
	jolt(0.3)
	pony_act(&"startle")
	show_mood(&"oh", 2.0)
	say("It's... not supposed to do that.")
	_go(&"wake")


func _loose(delta: float) -> void:
	st_t += delta
	_walk(delta)
	_whirl(delta)
	_turn_lap(-1.0)
	for d in _lap_marks:
		if is_instance_valid(d):
			d.visible = st != &"calm"
	match st:
		&"wake":
			_roll(delta)
			if st_t > 1.6 and (rider != null or rider_id == &"" or st_t > 3.0):
				say("Not my problem! ...Other way!")
				show_mood(&"smug", 30.0)
				pony_to(on_ground(mid + (pony.global_position - mid).normalized() * 7.6), 7.0)
				_go(&"unwind")
		&"unwind":
			_unwinding(delta)
		&"calm":
			# Whoever it was comes down the last of it on her rump.
			if rider != null:
				var k := clampf(st_t / 0.7, 0.0, 1.0)
				rider.global_position = _drop_from.lerp(on_ground(home + Vector3(0.6, 0, 0.6)), k * k)
				if k >= 1.0 and st_t - delta < 0.7:
					rider.clip(&"idle")
					rider.face(player.global_position)
					rider.express(&"laugh" if rider_id == &"pinkiepie" else &"dazed", 0.1)
					scene_cue(&"rump_thud")
					scene_cue(&"dazed_stars", -8.0)
					puff(rider.global_position + Vector3(0, 0.3, 0), 1.8, Color(0.86, 0.84, 0.74, 0.8), 0.4, 0.6)
			if st_t > 1.4 and _told_loose < 1.0:
				_told_loose = 1.0
				pony_face(home)
				say("Okay, but it was AWESOME.")
			if st_t > 2.2:
				win()


## A walk of its own, not far, never still for long.
func _walk(delta: float) -> void:
	if st == &"calm":
		return
	if flat(home, _to) < 0.3:
		var a := rng.randf() * TAU
		_to = mid + Vector3(cos(a), 0, sin(a)) * rng.randf_range(1.5, 3.2)
	home = on_ground(home.move_toward(Vector3(_to.x, home.y, _to.z), delta * by_tier(0.8, 1.05, 1.3) * (0.6 if eased else 1.0)))
	funnel.global_position = home


## Round and round in the mouth of it, hooves everywhere.
func _whirl(delta: float) -> void:
	if rider_id == &"" or st == &"calm":
		return
	if rider == null:
		if not StageActor.may_stand(rider_id):
			return
		rider = StageActor.spawn(self, rider_id, home + Vector3(0, 3.0, 0))
		rider.clip(&"gallop")
		rider.express(&"oh", 0.0)
	_rider_a -= delta * lerpf(2.0, 5.0, power)
	var up := 1.4 + 3.0 * power + 0.3 * sin(t * 3.0)
	rider.global_position = home + Vector3(cos(_rider_a), 0, sin(_rider_a)) * (0.9 + 1.2 * power) + Vector3(0, up, 0)
	rider.rotation = Vector3(0.5 * sin(t * 4.0), t * 5.0, 0.4 * cos(t * 3.0))


func _unwinding(delta: float) -> void:
	var p := player.global_position
	var a := _angle(p)
	var r := flat(p, home)
	_roll(delta)
	if part_now != &"loose" or phase != &"play":
		return
	pony_face(home)
	if r < OUT and player is CharacterBody3D:
		# (It would have you go its own way.)
		var on := Vector3(-sin(a), 0, cos(a))
		(player as CharacterBody3D).move_and_collide(on * by_tier(1.1, 1.5, 1.9) * lerpf(0.5, 1.0, power) * delta)
	if _last_a != INF and r > IN and r < OUT and _hurt <= 0.0:
		var ran := clampf(-wrapf(a - _last_a, -PI, PI) * minf(r, RING), -0.4, 0.4)
		power = clampf(power - ran / (TAU * RING * _unwind), 0.0, 1.0)
		_against = maxf(0.0, _against - ran)
	_last_a = a
	if _against > 5.0:
		_against = 0.0
		say("Other way! AGAINST the wind!")
	if r < 1.25 and _hurt <= 0.0:
		# Into it with you, and out of it.
		_hurt = 1.2
		scene_cue(&"spin_swish")
		jolt(0.2)
		if player is CharacterBody3D:
			(player as CharacterBody3D).velocity = (p - home).normalized() * 7.0 + Vector3(0, 7.0, 0)
		fail()
		return
	if int((1.0 - power) * 8.0) > _tick:
		_tick = int((1.0 - power) * 8.0)
		sound(StringName("dig_gem_%d" % clampi(_tick, 1, 9)), p)
		puff(home, 2.0 + power * 2.0, Color(GOLD, 0.5), 1.6, 0.5)
	if power <= 0.03:
		power = 0.0
		if rider != null:
			_drop_from = rider.global_position
			rider.rotation = Vector3.ZERO
			scene_cue(&"fall_whistle", -8.0, 1.3)
		for b in barrels:
			(b["cue"] as Node3D).visible = false
			var n: Node3D = b["node"]
			n.create_tween().tween_property(n, "scale", Vector3.ONE * 0.05, 0.4)
		for k in 6:
			puff(home + Vector3(rng.randf_range(-1, 1), 0.4 + 0.4 * k, rng.randf_range(-1, 1)), 2.0, Color(0.95, 0.99, 1.0, 0.8), 0.8, 0.7)
		funnel.visible = false
		for c in curls:
			(c["node"] as Node3D).visible = false
		_go(&"calm")


var _drop_from := Vector3.ZERO


# --- the washouts ---------------------------------------------------------------------------------------

const NEAR := 3.3
const FAR := 6.9
## Pairs of fires round the ring: more than a second from each to the next (with four, somebody good at it was in one of them
## eleven times, 2026-12-30).
const GATES := 3.0
const BACK_UP := 0.98
var rocket: Node3D
var _flame: Node3D
var _smoke := 0.0
var _ra := 0.0
var _rr := 5.0
var _gates_done := 0
var _gates_need := 9
## {"a", "r", "l", "o" (the two barrels), "done"}
var gates: Array[Dictionary] = []
var _seat_cue: Decal
var _from := Vector3.ZERO
var _whoosh := 0.0
var _way_in := Vector3.BACK
var _roar: Node


func _out(a: float) -> Vector3:
	return Vector3(cos(a), 0, sin(a))


func _rocket(delta: float) -> void:
	st_t += delta
	match st:
		&"come":
			home = mid
			if rocket == null:
				_gates_need = by_tier(7, 8, 10)
				_way_in = ((player.global_position - mid) * Vector3(1, 0, 1)).normalized()
				if _way_in.length() < 0.5:
					_way_in = Vector3.BACK
				_ra = atan2(_way_in.z, _way_in.x)
				rocket = model(&"ld_rocket", on_ground(mid + _out(_ra) * _rr), 1.0, _tangent())
				_flame = model(&"find_flame", mid, 0.6)
				_flame.visible = false
				puff(rocket.global_position + Vector3(0, 0.7, 0), 2.6, Color(1, 1, 1, 0.9), 0.5, 0.6)
				scene_cue(&"pop_up", -4.0)
				_seat_cue = ground_cue(rocket.global_position, GOLD, 1.5, 2.2)
				pony_to(on_ground(rocket.global_position - _tangent() * 2.6 + _out(_ra) * 1.0), 7.0)
				say("Now for the FUN part.")
				return
			if gates.size() < GATES:
				# (A gate a tick.)
				var g := {"a": _ra + TAU * (gates.size() + 0.75) / GATES, "r": 5.0, "done": false}
				for k: String in ["l", "o"]:
					var b := model(&"barrel", mid, 0.85)
					var f := model(&"find_flame", mid, 0.95)
					f.reparent(b, false)
					f.position = Vector3(0, 0.95, 0)
					f.scale = Vector3.ONE * 1.1
					g[k] = b
				gates.append(g)
				_set_gate(g)
				return
			rocket.global_position = on_ground(mid + _out(_ra) * _rr)
			if st_t > 0.9 and flat(player.global_position, rocket.global_position) < 1.5:
				_seat_cue.visible = false
				_from = player.global_position
				sound(&"gate_latch", rocket.global_position)
				say("Nopony say SAFE.")
				_go(&"lit")
		&"lit":
			_sit(clampf(st_t / 0.3, 0.0, 1.0))
			rocket.rotation.z = 0.05 * sin(t * 45.0)
			_smokes(delta, 0.5)
			if st_t > 0.9:
				rocket.rotation.z = 0.0
				scene_cue(&"g3_rocket", 0.0)
				sound(&"boom_launch", rocket.global_position)
				jolt(0.2)
				_whoosh = 0.0
				pony_to(on_ground(mid + _out(_ra + 0.4) * 9.0), 6.0)
				_go(&"ride")
		&"ride":
			_race(delta)
		&"tumble":
			if st_t > 0.9:
				_go(&"come")
				_seat_cue.global_position = rocket.global_position
				_seat_cue.visible = true
		&"up":
			_going_up(delta)
		&"down":
			if st_t > 0.6 and not _airborne() or st_t > 4.0:
				say("And THAT'S the show, folks!")
				pony_act(&"rear")
				win()


func _tangent() -> Vector3:
	return Vector3(-sin(_ra), 0, cos(_ra))


func _set_gate(g: Dictionary) -> void:
	g.done = false
	# (As far from the last one as there is time to lean.)
	g.r = rng.randf_range(NEAR + 0.6, FAR - 0.4)
	var half := by_tier(1.5, 1.35, 1.25) as float
	for k: String in ["l", "o"]:
		var n: Node3D = g[k]
		n.global_position = on_ground(mid + _out(g.a) * (float(g.r) + (half if k == "o" else -half)))
		n.scale = Vector3.ONE * 0.05
		n.create_tween().tween_property(n, "scale", Vector3.ONE * 0.85, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		puff(n.global_position + Vector3(0, 0.7, 0), 1.0, Color(1.0, 0.6, 0.2, 0.7), 0.4, 0.4)


func _sit(k: float) -> void:
	var seat := rocket.global_position + Vector3(0, BACK_UP, 0)
	ride(_from.lerp(seat, k) + Vector3(0, sin(k * PI) * 0.6, 0), true)
	var w := _tangent()
	ride_facing(atan2(-w.x, -w.z), 0.0, &"sit")


func _smokes(delta: float, much: float) -> void:
	_smoke -= delta
	_flame.visible = true
	var tail := rocket.global_position - _tangent() * 1.45 + Vector3(0, 0.6, 0)
	_flame.global_position = tail - _tangent() * 0.25
	_flame.global_basis = Basis(_tangent().cross(Vector3.UP), -_tangent(), Vector3.UP).scaled(Vector3.ONE * (0.5 + 0.6 * much + 0.15 * sin(t * 40.0)))
	if _smoke <= 0.0:
		_smoke = 0.06
		puff(tail - _tangent() * 0.7, 0.8 + much, Color(0.95, 0.93, 0.9, 0.7), 0.5, 0.7)


func _pace() -> float:
	return by_tier(5.8, 6.6, 7.4) * (0.75 if eased else 1.0) * clampf(0.4 + st_t, 0.0, 1.0)


func _race(delta: float) -> void:
	var v := _pace()
	_whoosh -= delta
	if _whoosh <= 0.0:
		_whoosh = 2.6
		scene_cue(&"g3_rocket", -4.0, 1.1)
	var was := _ra
	_ra += v * delta / maxf(_rr, 4.4)
	var lean := ride_wish().dot(_out(_ra))
	_rr = clampf(_rr + lean * 5.4 * delta, NEAR, FAR)
	rocket.global_position = on_ground(mid + _out(_ra) * _rr)
	rocket.global_basis = Basis.looking_at(-_tangent(), Vector3.UP) * Basis(Vector3.BACK, -lean * 0.22)
	_smokes(delta, 1.0)
	_sit(1.0)
	if pony.global_position.distance_to(mid) > 6.0 and not pony.call("is_dashing"):
		pony_face(rocket.global_position)
	for g in gates:
		if g.done or wrapf(float(g.a) - _ra, -PI, PI) > 0.0 or wrapf(float(g.a) - was, -PI, PI) <= -0.6:
			continue
		if wrapf(float(g.a) - _ra, -PI, PI) < -0.5:
			continue
		g.done = true
		if absf(_rr - float(g.r)) > by_tier(1.25, 1.1, 1.0):
			_crash()
			return
		_gates_done += 1
		sound(StringName("dig_gem_%d" % clampi(_gates_done, 1, 9)), rocket.global_position)
		scene_cue(&"whoosh_by", -12.0, 1.2)
		burst(rocket.global_position + Vector3(0, 1.2, 0), GOLD, 6, 0.0)
		if _gates_done >= _gates_need:
			_from = rocket.global_position
			scene_cue(&"fall_whistle", -4.0, 1.5)
			say("...It does that.")
			_go(&"up")
			return
		if _gates_done == 4:
			say("Yeah! Sign this waiver!")
	for g in gates:
		# (Well behind you, it goes somewhere else.)
		if g.done and wrapf(_ra - float(g.a), -PI, PI) > 0.8:
			_set_gate(g)


func _crash() -> void:
	ride_end()
	_flame.visible = false
	scene_cue(&"bonk")
	sound(&"boom_launch", rocket.global_position)
	jolt(0.35)
	for k in 6:
		puff(rocket.global_position + Vector3(rng.randf_range(-0.8, 0.8), 0.4 + 0.3 * k, rng.randf_range(-0.8, 0.8)), 1.6, Color(1.0, 0.6 + 0.05 * k, 0.3, 0.9), 0.7, 0.6)
	if player is CharacterBody3D:
		(player as CharacterBody3D).velocity = _out(_ra) * -2.5 + Vector3(0, 6.5, 0)
	pony_act(&"laugh")
	_gates_done = maxi(0, _gates_done - (1 if eased else 2))
	for g in gates:
		g.done = false
		_set_gate(g)
	# (On its wheels again, a quarter short of the next one.)
	_ra = float(gates[0].a) - 1.15
	_rr = 5.0
	rocket.global_position = on_ground(mid + _out(_ra) * _rr)
	rocket.global_basis = Basis.looking_at(-_tangent(), Vector3.UP)
	_go(&"tumble")
	fail()


## Off its wheels, up and over, and a very loud flower.
func _going_up(delta: float) -> void:
	var k := clampf(st_t / 1.3, 0.0, 1.0)
	var at := _from + _tangent() * 3.0 * k + Vector3(0, 8.5 * k * k, 0)
	rocket.global_position = at
	rocket.global_basis = Basis.looking_at(-(_tangent() * (1.0 - k) + Vector3(0, k + 0.05, 0) - _out(_ra) * 0.05).normalized(), Vector3.UP)
	_smokes(delta, 1.3)
	ride(at + Vector3(0, BACK_UP * (1.0 - 0.4 * k), 0), true)
	var w := _tangent()
	ride_facing(atan2(-w.x, -w.z), 0.0, &"struggle")
	set_flip(-0.9 * k)
	if k < 1.0:
		return
	ride_end()
	rocket.visible = false
	_flame.visible = false
	scene_cue(&"fanfare", -10.0)
	sound(&"boom_launch", player.global_position)
	jolt(0.3)
	for c: Color in [GOLD, Color(0.2, 0.85, 0.8), Color(1.0, 0.35, 0.3)]:
		burst(at, c, 14, 0.1)
		for j in 8:
			var s := glow_sprite(&"star", at, 0.8, c)
			var a := TAU * (j + c.g) / 8.0
			var tw := s.create_tween()
			tw.tween_property(s, "global_position", at + Vector3(cos(a) * 4.5, sin(a) * 3.0 + 0.5, sin(a * 2.0) * 2.0), 0.7).set_ease(Tween.EASE_OUT)
			tw.tween_property(s, "global_position:y", at.y - 5.0, 1.1).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(s, "scale", Vector3.ONE * 0.05, 1.1)
			tw.tween_callback(s.queue_free)
	for g in gates:
		for q: String in ["l", "o"]:
			puff((g[q] as Node3D).global_position + Vector3(0, 0.6, 0), 1.0, Color(1, 1, 1, 0.8), 0.3, 0.5)
			(g[q] as Node3D).visible = false
	if player is CharacterBody3D:
		(player as CharacterBody3D).velocity = Vector3(0, 2.0, 0)
	_go(&"down")


func ride_lost() -> void:
	super()
	if part_now == &"rocket" and st in [&"lit", &"ride", &"up"]:
		if st == &"up":
			_go(&"down")
			return
		_flame.visible = false
		_go(&"tumble")


## The whole of the ring from one side and above: lean to where you want to be.
func play_shot() -> Array:
	if part_now == &"rocket" and st in [&"lit", &"ride", &"up"]:
		var up := 3.0 * clampf(st_t / 1.3, 0.0, 1.0) if st == &"up" else 0.0
		# (Farther off than it was, 11.5 and 8.0: the near side of the round ran out of the picture. Filmed 2026-12-31.)
		return [on_ground(mid) + _way_in * 14.0 + Vector3(0, 9.8, 0), on_ground(mid) + _way_in * 1.6 + Vector3(0, 0.6 + up, 0)]
	# (The whole round, tornado and arrows, from the place her show was seen from. From behind you it was one arrow and your ear.)
	if part_now == &"wind" and play_t < LookHere.HELD:
		var at := show_from()
		return [at, home + Vector3(0, 1.0, 0)] if at != Vector3.INF else LookHere.opening(self, home)
	return []


func show_from() -> Vector3:
	return LookHere.over(self, home + Vector3(0, 1.0, 0), 10.0, 5.0) if _set else Vector3.INF


func can_ask() -> bool:
	return part_now == &"wind" and super()


func count() -> String:
	match part_now:
		&"wind":
			return "" if phase == &"show" else "%d%%" % (10 * int(clampf((power - 0.1) / 0.9, 0.0, 1.0) * 10.0 + 0.001))
		&"loose":
			return "%d%%" % (10 * int(clampf(1.0 - power, 0.0, 1.0) * 10.0))
	return ""


func task() -> String:
	if part_now == &"loose":
		return "Run back round, jump barrels"
	if part_now == &"rocket":
		return "Get on her rocket" if st == &"come" else ("Steer between the fires" if st in [&"lit", &"ride"] else "Hold on tight")
	return "Run laps with arrows: grow tornado"


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play" or _fling >= 0.0 and part_now == &"wind":
		return {"to": Vector3.INF}
	if part_now == &"rocket":
		if st == &"come" and rocket != null:
			return {"to": rocket.global_position}
		if st != &"ride":
			return {"to": Vector3.INF}
		var next := {}
		var least := INF
		for g in gates:
			var d := wrapf(float(g.a) - _ra, -PI, PI)
			if not g.done and d > 0.0 and d < least:
				least = d
				next = g
		if next.is_empty():
			return {}
		# (Where that is by the time a hand has done it: the ring turns under you.)
		return {"to": mid + _out(_ra + 0.3 * _pace() / maxf(_rr, 4.4)) * (float(next.r) if want_win else (NEAR if float(next.r) > 5.0 else FAR))}
	var p := player.global_position
	var a := _angle(p)
	if part_now == &"loose":
		if st != &"unwind":
			return {"to": Vector3.INF}
		if not want_win:
			return {"to": home}
		for b in barrels:
			var on := wrapf(a - float(b["a"]), -PI, PI) * RING
			if on > 0.2 and on < 3.0 and absf(flat(p, home) - float(b["r"])) < 1.4:
				return {"to": _ring(a - 0.6, RING + 0.4), "jump": not _airborne()}
		return {"to": _ring(a - 0.6, RING + 0.4)}
	if not want_win:
		return {"to": _ring(a - 0.6, RING)}
	for b in barrels:
		var ahead := wrapf(float(b["a"]) - a, -PI, PI) * RING
		if ahead > 0.2 and ahead < 2.1 and absf(flat(p, home) - float(b["r"])) < 1.4:
			return {"to": _ring(a + 0.6, RING), "jump": not _airborne()}
	return {"to": _ring(a + 0.6, RING)}
