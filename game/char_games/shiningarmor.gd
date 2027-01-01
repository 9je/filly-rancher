extends "res://char_games/char_game.gd"
## SHINING ARMOR: the shield, and you are it.
## 1. Green changeling magic flies in at him from the edges. His bubble stops one, then drifts over to you: get between him and
##    each bolt and it bounces off you. One that reaches him costs a star (soft fail).
## 2. One of two (turn_kind):
##    TWO OF HIM. Green fire goes over him, and there he stands, twice, and both of them ask for a shield. The bolts know which is
##    their own: they go for the other. And now and then something green shows on one of them. Then the bolts stop, and the two run
##    round each other, and round, and stand there. Which? E. (The wrong one: a face full of green, and round they go: soft fail.)
##    NAP TIME. A pram comes rolling up by itself, and there is a very big light in it for its size. It shakes; it sneezes; it
##    is somewhere else. Be before him when it comes. The last sneeze is a long one: lean into it.
## 3. Up goes the great dome, and whoever is not him goes with it.
## No button but the one E.
##
## THE WIKI ("A Canterlot Wedding - Part 2", "The Crystalling - Part 1", their galleries; looked at 2026-12-30): a pink dome over a whole
## city, and black shapes that beat on it till it cracks; the changelings stand face to face with whom they have become ("They
## take the form of somepony you love"), green fire running over them as they turn; and the two in the hall send a ring of pink
## light out, and off they all fly over the hills, small as flies. Flurry Heart is a week old, sneezes a beam through the roof,
## and is not where she was a moment ago. We never see what is in the pram.
## (Playtest 2026-12-21 N53: his was the old hide, chase and press E. 2026-12-30: it was the bolts and no more.)

const LookHere := preload("res://world/look_here.gd")
const SHIELD := preload("res://shaders/shield_dome.gdshader")
const PINK := Color(1.0, 0.45, 0.85)
const GREEN := Color(0.45, 1.0, 0.35)
## Bolts start this far out and must be stopped before they are this close to him, so standing
## on top of him stops nothing.
const FROM := 13.0
const HIS_RING := 2.1
const BUBBLE := 1.25
const HEIGHT := 1.1

var home := Vector3.ZERO
var dir := Vector3(0, 0, 1)
var bubble: MeshInstance3D
var stars: Array[Sprite3D] = []
## In flight: {ang, t, spark, cue, warned}. `t` runs from -WARN (a glow where it will come from) to `flight`.
var bolts: Array[Dictionary] = []
const WARN := 0.7
var need := 7
var blocks := 0
## So many of them are the first part.
var first := 4
var flight := 3.0
var reach := 1.45
var next_t := 0.6
var last_ang := 0.0
var volley := 0
var _built := false
var _flash := 0.0


const PROPS: Array[StringName] = [&"sa_pram"]
const HE := &"shiningarmor"
const GOLD := Color(1.0, 0.85, 0.35)
## &"bolts", &"fire" (over him), &"two", &"round" (they run), &"which", &"pram" (it comes), &"nap", &"long", &"over"
var part_now: StringName = &"bolts"
var part_t := 0.0
static var _last_turn := -1
var turn_kind: StringName = &"two"


func begin() -> void:
	timeout = 45.0
	show_seconds = 4.6
	_last_turn = next_visit(_last_turn)
	turn_kind = [&"two", &"nap"][_last_turn]
	StageActor.may_stand(HE)


func _go(to: StringName) -> void:
	part_now = to
	part_t = 0.0


func arena_size() -> float:
	return 7.0


## (All round you: seen from further back.)
func stands_back() -> float:
	return 7.5


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		if not read_ahead(PROPS):
			super(delta, INF)
			return
		_built = true
		_build()
	_flash = maxf(0.0, _flash - delta * 3.0)
	(bubble.material_override as ShaderMaterial).set_shader_parameter(&"flash", _flash)
	super(delta, dist)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(arena_size())
	if flat(home, pony.global_position) > 0.5:
		pony_to(home, 5.0)
	var to_p := player.global_position - home
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	first = by_tier(4, 5, 6)
	need = first + by_tier(3, 4, 4)
	flight = by_tier(3.0, 2.6, 2.2)
	_his_ring = ground_cue(home, Color(PINK, 0.8), HIS_RING, 0.7)
	bubble = _dome(BUBBLE)
	bubble.global_position = home + Vector3(0, 0.9, 0)
	bubble.visible = false
	for i in need:
		var a := lerpf(-0.75, 0.75, float(i) / (need - 1))
		var side := Vector3(-dir.z, 0, dir.x)
		stars.append(glow_sprite(&"star", home + side * sin(a) * 1.5 + Vector3(0, 2.2 + cos(a) * 0.75, 0), 0.42, _star_color(false)))


func _star_color(lit: bool) -> Color:
	return Color(1.0, 0.35, 0.8) if lit else Color(0.45, 0.42, 0.62, 0.85)


func _dome(r: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	mi.mesh = sm
	var m := ShaderMaterial.new()
	m.shader = SHIELD
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.scale = Vector3.ONE * r
	return mi


func _way(ang: float) -> Vector3:
	return (-dir).rotated(Vector3.UP, ang)


## At whom, from how far off, in what color: his green ones from the edges, or a sneeze.
func _launch(ang: float, whom := Vector3.INF, far := FROM, color := GREEN) -> void:
	var to := home if whom == Vector3.INF else whom
	var at := on_ground(to + _way(ang) * far) + Vector3(0, HEIGHT, 0)
	var spark := glow_sprite(&"puff", at, 1.6, color)
	var core := glow_sprite(&"star", at, 1.15, Color(0.95, 1.0, 0.85))
	core.reparent(spark)
	core.position = Vector3.ZERO
	# On the edge of his circle, where to stand: it is there before the bolt is, whichever way you are looking.
	# (Gold on the grass: green on green nobody saw. It fills as the bolt comes.)
	var post := drop_cue(to + _way(ang) * (HIS_RING + 0.7), true, 1.05)
	# (Behind your back it gathers a little longer.)
	bolts.append({"post": post, "ang": ang, "t": -WARN - 0.7 * turn_secs(post.global_position), "spark": spark, "cue": ground_cue(at, color, 0.7, 1.6), "puff": 0.0,
		"to": to, "far": far, "color": color})
	sound(&"capture_charge", at)


## Moves one bolt; where it is now.
func _fly(b: Dictionary, delta: float, secs: float) -> Vector3:
	b["t"] = float(b["t"]) + delta
	var k := clampf(float(b["t"]) / secs, 0.0, 1.0)
	var at := on_ground((b.to as Vector3) + _way(b["ang"]) * lerpf(b.far, 0.0, k)) + Vector3(0, HEIGHT, 0)
	var spark := b["spark"] as Sprite3D
	spark.global_position = at
	# Swelling where it gathers, so you see where from before it comes.
	spark.scale = Vector3.ONE * (clampf((float(b["t"]) + WARN) / WARN, 0.1, 1.0) + 0.12 * sin(t * 22.0))
	(b["cue"] as Node3D).global_position = on_ground(at)
	drop_fill(b["post"], inverse_lerp(0.0, 1.0 - (HIS_RING + 0.7 + reach) / float(b.far), k))
	b["puff"] = float(b["puff"]) - delta
	if float(b["t"]) > 0.0 and float(b["puff"]) <= 0.0:
		b["puff"] = 0.09
		puff(at, 0.6, Color(b.color as Color, 0.7), 0.15, 0.45)
	return at


func _end_bolt(b: Dictionary, bounced: bool) -> void:
	bolts.erase(b)
	(b["cue"] as Node).queue_free()
	(b["post"] as Node).queue_free()
	var spark := b["spark"] as Sprite3D
	if not bounced:
		puff(spark.global_position, 1.6, b.color, 0.4, 0.5)
		spark.queue_free()
		return
	var away: Vector3 = _way(b["ang"]).rotated(Vector3.UP, randf_range(-0.7, 0.7)) * 9.0 + Vector3(0, 7.0, 0)
	var tw := spark.create_tween().set_parallel()
	tw.tween_property(spark, "global_position", spark.global_position + away, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(spark, "scale", Vector3.ONE * 0.05, 0.7)
	tw.chain().tween_callback(spark.queue_free)
	_flash = 1.0
	HornGlow.flare(_him())
	sound(&"sparkle", spark.global_position)


func demo(delta: float, s: float) -> void:
	if s < 0.5:
		pony_face(home + _way(0.9))
		return
	if bolts.is_empty() and s < 1.0:
		_launch(0.9)
	bubble.visible = s > 1.7
	if s > 1.4:
		HornGlow.keep(pony, self)
	if s < 3.2:
		bubble.global_position = home + Vector3(0, 0.9, 0)
		bubble.scale = Vector3.ONE * lerpf(0.2, 1.7, clampf((s - 1.7) / 0.35, 0.0, 1.0))
	else:
		# Over to you.
		var k := smoothstep(0.0, 1.0, (s - 3.2) / 1.2)
		bubble.global_position = (home + Vector3(0, 0.9, 0)).lerp(player.global_position + Vector3(0, 0.9, 0), k)
		bubble.scale = Vector3.ONE * lerpf(1.7, BUBBLE, k)
	for b: Dictionary in bolts.duplicate():
		if flat(_fly(b, delta, 1.7), home) < 1.9:
			_end_bolt(b, true)
			pony_act(&"rear")
			pony_face(player.global_position)


func demo_reset() -> void:
	for b: Dictionary in bolts.duplicate():
		_end_bolt(b, false)


## His own circle, in his show only: with it there were a pink, a gold and a green one, and only the gold is where you stand.
var _his_ring: Decal


func start_play() -> void:
	_his_ring.visible = false
	demo_reset()
	say("Be my shield!")
	LookHere.at(self, home)


func step(delta: float, _dist: float) -> void:
	part_t += delta
	bubble.visible = part_now != &"which" and part_now != &"over"
	bubble.scale = Vector3.ONE * BUBBLE * (1.0 + _flash * 0.18) * (1.0 + 0.35 * _strain)
	bubble.global_position = player.global_position + Vector3(0, 0.9, 0)
	match part_now:
		&"bolts":
			HornGlow.keep(pony, self)
			next_t -= delta
			if next_t <= 0.0:
				_next()
		&"fire":
			_fire()
		&"two":
			_two(delta)
		&"round":
			_round()
		&"which":
			_which()
		&"pram":
			_pram_comes(delta)
		&"nap":
			_nap(delta)
		&"long":
			_long(delta)
		&"over":
			if part_t > 1.1:
				_great_dome()
				win()
			return
	for b: Dictionary in bolts.duplicate():
		var at := _fly(b, delta, float(b.get("secs", flight)))
		if float(b["t"]) <= 0.0:
			continue
		if flat(at, player.global_position) < reach:
			_end_bolt(b, true)
			blocks += 1
			_show_stars()
			_blocked()
		elif flat(at, b.to) < HIS_RING - 0.6:
			_end_bolt(b, false)
			_him_act(&"shake")
			sound(&"delivery_thud", b.to)
			fail()
			return


## Enough of these: what is next?
func _blocked() -> void:
	match part_now:
		&"bolts":
			if blocks >= first:
				_clear_bolts()
				_go(&"fire" if turn_kind == &"two" else &"pram")
		&"two":
			if blocks >= need:
				_clear_bolts()
				_off_they_go(by_tier(2, 3, 4))
			elif blocks == first + (need - first) / 2:
				_clear_bolts()
				_off_they_go(1)
		&"nap":
			if blocks >= need:
				_clear_bolts()
				_go(&"long")


func _clear_bolts() -> void:
	for b: Dictionary in bolts.duplicate():
		_end_bolt(b, true)
	_close = false
	_after_close = false


# --- two of him ------------------------------------------------------------------------------------

## The two of them, both stood up for it, so that neither moves or looks like the other's copy. `real`: which of them is he.
var pair: Array[StageActor] = []
var real := 0
var mid_side := Vector3.RIGHT
const APART := 2.5
var _spin := 0.0
var _spins := 0
var _spin_from := 0.0
var _then: StringName = &"two"
var _slip_t := 1.6
var _asked := 0
var _tried := -1


## Whoever he is just now: himself, or one of the two.
func _him() -> Node3D:
	return pair[real] if pair.size() == 2 else pony


func _him_act(what: StringName) -> void:
	if pair.size() == 2:
		pair[real].express(&"wince" if what == &"shake" else &"grin", 0.1)
	else:
		pony_act(what)


## Green fire runs over him.
func _fire() -> void:
	if part_t < 0.9:
		if int(part_t / 0.05) % 2 == 0:
			var a := part_t * 9.0
			puff(pony.global_position + Vector3(sin(a) * 0.7, 0.2 + part_t * 1.8, cos(a) * 0.7), 1.3, Color(GREEN, 0.9), 0.7, 0.5)
		if _asked == 0:
			_asked = 1
			sound(&"boom_launch", home)
			pony_act(&"startle")
		# (One of them now, one a little later: two bodies in one tick were 21 ms.)
		if pair.size() < 2 and part_t > 0.3 + 0.3 * pair.size() and StageActor.may_stand(HE):
			_second_self()
		return
	if pair.size() < 2:
		if StageActor.may_stand(HE):
			_second_self()
		elif part_t > 3.0:
			# (No second of him to be had: the pram, then.)
			turn_kind = &"nap"
			_go(&"pram")
		return
	real = randi() % 2
	pony.visible = false
	for a in pair:
		if is_instance_valid(a):
			a.visible = true
	puff(home + Vector3(0, 1.0, 0), 5.0, Color(GREEN, 0.95), 0.6, 0.8)
	sound(&"sparkle", home)
	say_from(1 - real, "Be my shield!")
	next_t = 1.6
	_go(&"two")


func _second_self() -> void:
	mid_side = Vector3(-dir.z, 0, dir.x)
	var a := StageActor.spawn(self, HE, _place(pair.size(), 0.0), 0.0)
	a.twin = true
	a.visible = false
	a.face(player.global_position)
	a.express(&"determined", 0.0)
	pair.append(a)


## Where the one on side `i` stands, `turn` of the way round.
func _place(i: int, turn: float) -> Vector3:
	return on_ground(home + mid_side.rotated(Vector3.UP, turn) * APART * (1.0 if i == 0 else -1.0))


## What one of them says, over his own head: hers would hang in the air where nopony is seen.
func say_from(i: int, words: String) -> void:
	pony.global_position = pair[i].global_position
	say(words)


func _two(delta: float) -> void:
	HornGlow.keep(pair[real], self)
	_slip(delta)
	for a in pair:
		if is_instance_valid(a):
			a.face(player.global_position)
	next_t -= delta
	if next_t > 0.0:
		return
	# From his own side of the two, never through the other one.
	var out := (pair[real].global_position - home).normalized()
	var ang := (-dir).signed_angle_to(out, Vector3.UP) + randf_range(-1.25, 1.25)
	_launch(ang, pair[real].global_position, 11.0)
	# (Time to see where it comes from, if you stood with your back to it.)
	var late := 0.6 * turn_secs(bolts[-1].cue.global_position)
	bolts[-1]["secs"] = flight + late
	next_t = flight * 0.8 + 0.6 + late
	if _asked == 1 and blocks > first:
		_asked = 2
		say_from(1 - real, "HE is the fake!")


## The other one forgets himself for a blink: green at his horn.
func _slip(delta: float) -> void:
	_slip_t -= delta
	if _slip_t > 0.0:
		return
	_slip_t = randf_range(1.5, 2.3)
	var f := pair[1 - real]
	var at := f.face_point() + Vector3(0, 0.55, 0)
	var g := glow_sprite(&"puff", at, 1.1, GREEN)
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, by_tier(0.6, 0.45, 0.35))
	tw.tween_callback(g.queue_free)
	for i in 3:
		glint(at, GREEN)


func _off_they_go(times: int) -> void:
	_spins = times
	_spin = 0.0
	_then = &"two" if blocks < need else &"which"
	for a in pair:
		if is_instance_valid(a):
			a.clip(&"gallop")
			HornGlow.fade(a)
	_go(&"round")


## Round each other, on one ring, half a turn a time: keep your eye on him.
func _round() -> void:
	var secs: float = by_tier(1.25, 1.05, 0.9) * (1.3 if eased else 1.0)
	if part_t < 0.25:
		return
	var was := _spin
	_spin = minf((part_t - 0.25) / secs, float(_spins))
	for i in 2:
		# (Not in a ring as round as a plate: past each other, now on this side, now on that.)
		var u := _spin - floorf(_spin)
		var turn := PI * (floorf(_spin) + smoothstep(0.0, 1.0, u))
		var to := _place(i, turn)
		to = on_ground(home + (to - home) * (1.0 - 0.35 * sin(u * PI)))
		if to.distance_to(pair[i].global_position) > 0.01:
			pair[i].face(to)
		pair[i].global_position = to
		if int(part_t * 12.0) % 3 == 0:
			puff(to + Vector3(0, 0.1, 0), 0.6, Color(0.85, 0.8, 0.68, 0.5), 0.2, 0.4)
	if int(was) != int(_spin):
		scene_cue(&"whoosh_by", -10.0, 1.3)
	if _spin < _spins:
		return
	for i in 2:
		pair[i].clip(&"idle")
		pair[i].global_position = _place(i, PI * _spins)
		pair[i].face(player.global_position)
	if _spins % 2 == 1:
		# (They have changed sides: so do their places.)
		mid_side = -mid_side
	next_t = 1.0
	_slip_t = 1.2
	_go(_then)
	if _then == &"which":
		_tried = -1
		say_from(real, "It's me! He's the fake!")


func _which() -> void:
	_slip(get_physics_process_delta_time())
	for a in pair:
		if is_instance_valid(a):
			a.face(player.global_position)
	if part_t > 1.6 and _tried == -1:
		_tried = -2
		say_from(1 - real, "No, HE'S the fake!")


func _near_one() -> int:
	if part_now != &"which":
		return -1
	for i in pair.size():
		if flat(pair[i].global_position, player.global_position) < 1.7 and flat(pair[i].global_position, player.global_position) \
				<= flat(pair[1 - i].global_position, player.global_position):
			return i
	return -1


func can_act() -> bool:
	return part_t > 0.4 and _near_one() >= 0


func act() -> void:
	var i := _near_one()
	if i < 0:
		return
	if i != real:
		# A face full of green.
		pair[i].express(&"laugh", 0.05)
		puff(player.global_position + Vector3(0, 1.3, 0), 2.6, Color(GREEN, 0.9), 0.5, 0.7)
		scene_cue(&"swarm_honk", -8.0, 0.7)
		jolt(0.2)
		fail()
		return
	pair[real].express(&"grin", 0.05)
	pair[1 - real].express(&"worried", 0.05)
	HornGlow.cast(pair[real], 2.0)
	say_from(real, "Knew you'd know me.")
	_go(&"over")


## The ring of light takes him off his hooves and over the hills, end over end, till he is a small green twinkle.
func _blast_off() -> void:
	var f := pair[1 - real]
	f.clip(&"gallop")
	f.express(&"oh", 0.05)
	var way := ((f.global_position - pair[real].global_position) * Vector3(1, 0, 1)).normalized()
	if way.dot(player.global_position - home) > 0.0:
		way = way.rotated(Vector3.UP, PI * 0.5)
	var end := f.global_position + way * 34.0 + Vector3(0, 21.0, 0)
	scene_cue(&"fall_whistle", -5.0)
	var tw := f.create_tween()
	tw.tween_property(f, "global_position", end, 1.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(f, "rotation:x", TAU * 4.0, 1.5)
	tw.parallel().tween_property(f, "scale", Vector3.ONE * 0.05, 1.5).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		f.visible = false
		var s := glow_sprite(&"star", end, 5.0, GREEN)
		sound(&"sparkle", player.global_position)
		var t2 := s.create_tween()
		t2.tween_property(s, "scale", Vector3.ZERO, 0.6)
		t2.tween_callback(s.queue_free))


# --- nap time --------------------------------------------------------------------------------------

var pram: Node3D
var _hood: Node3D
var _quilt: Node3D
var _light: Sprite3D
var _pram_ang := 0.0
var _from := Vector3.ZERO
var _shake := 0.0
var _strain := 0.0
var _sneezed := true
var _said := 0
const PRAM_FAR := 6.0


func _pram_comes(delta: float) -> void:
	if pram == null:
		pram = model(&"sa_pram", home, 1.15, dir)
		_hood = pram.find_child("Hood", true, false) as Node3D
		_quilt = pram.find_child("Quilt", true, false) as Node3D
		_pram_ang = (-dir).signed_angle_to(((player.global_position - home) * Vector3(1, 0, 1)).normalized(), Vector3.UP) + 1.2
		var end := on_ground(home + _way(_pram_ang) * PRAM_FAR)
		_from = on_ground(home + _way(_pram_ang) * (PRAM_FAR + 6.0))
		if not open_line(_from, end):
			_from = end
		pram.global_position = _from
		_light = glow_sprite(&"puff", _from, 1.2, Color(GOLD, 0.0))
		scene_cue(&"cart_bell", -10.0, 1.5)
		return
	var k := smoothstep(0.0, 1.0, clampf(part_t / 1.5, 0.0, 1.0))
	pram.global_position = on_ground(_from.lerp(on_ground(home + _way(_pram_ang) * PRAM_FAR), k))
	_pram_looks(delta)
	if _said == 0 and part_t > 1.1:
		_said = 1
		pony_face(pram.global_position)
		pony_act(&"startle")
		show_mood(&"oh", 2.0)
		say("Who left the... oh no.")
	if part_t > 2.4:
		next_t = 0.4
		_sneezed = true
		_go(&"nap")


## Its open end to him; it rocks, the light in it swells as the sneeze comes on.
func _pram_looks(delta: float) -> void:
	var to := (home - pram.global_position) * Vector3(1, 0, 1)
	var bas := Basis.looking_at(-to.normalized(), Vector3.UP)
	pram.basis = bas * Basis(Vector3.BACK, sin(t * 40.0) * 0.07 * _shake) * Basis.from_scale(Vector3.ONE * 1.15 * (1.0 + 0.1 * _shake))
	_hood.rotation.x = -0.35 * _shake + 0.04 * sin(t * 2.0)
	_quilt.scale = Vector3(1.0, 1.0 + 0.12 * sin(t * 2.2) + 0.6 * _shake, 1.0)
	_light.global_position = pram.global_position + Vector3(0, 1.15, 0)
	_light.modulate = Color(GOLD, 0.25 + 0.7 * _shake)
	_light.scale = Vector3.ONE * (0.8 + 1.3 * _shake)
	if part_now == &"nap" and not _sneezed:
		_shake = minf(1.0, _shake + delta / _wind_up())
	elif part_now != &"long":
		_shake = move_toward(_shake, 0.0, delta * 4.0)


func _wind_up() -> float:
	return by_tier(1.0, 0.8, 0.65) * (1.4 if eased else 1.0) + 0.6 * turn_secs(pram.global_position)


func _nap(delta: float) -> void:
	HornGlow.keep(pony, self)
	_pram_looks(delta)
	next_t -= delta
	if _sneezed:
		if next_t <= 0.0 and bolts.is_empty():
			_pop_over()
		return
	if _shake >= 1.0:
		_sneezed = true
		next_t = by_tier(0.9, 0.7, 0.5)
		scene_cue(&"g3_bless", -2.0, randf_range(0.95, 1.1))
		_launch(_pram_ang, home, PRAM_FAR, GOLD)
		bolts[-1]["secs"] = by_tier(1.7, 1.45, 1.25)
		bolts[-1].t = 0.0
		var back := pram.global_position + _way(_pram_ang) * 0.5
		pram.create_tween().tween_property(pram, "global_position", on_ground(back), 0.12).set_ease(Tween.EASE_OUT)
		if _said == 1:
			_said = 2
			say("She does that. Block it!")
	else:
		pony_face(pram.global_position)


## Not there any more. There.
func _pop_over() -> void:
	puff(pram.global_position + Vector3(0, 0.7, 0), 2.0, Color(GOLD, 0.9), 0.5, 0.5)
	for i in 14:
		var a := randf_range(-PI, PI)
		if absf(angle_difference(a, _pram_ang)) > 1.0 and absf(angle_difference(a, _pram_ang)) < by_tier(1.9, 2.4, PI) and is_open(home + _way(a) * PRAM_FAR, 0.7):
			_pram_ang = a
			break
	pram.global_position = on_ground(home + _way(_pram_ang) * PRAM_FAR)
	puff(pram.global_position + Vector3(0, 0.7, 0), 2.0, Color(GOLD, 0.9), 0.5, 0.5)
	scene_cue(&"pop_up", -5.0, 1.5)
	if blocks > 0 and randf() < 0.5:
		scene_cue(&"pinkie_squeak", -14.0, 1.6)
	_sneezed = false


# The long one: it comes and does not stop coming.
var _lens_post: Node3D
var _held := 0.0


func _long(delta: float) -> void:
	HornGlow.keep(pony, self)
	_pram_looks(delta)
	var way := _way(_pram_ang)
	if part_t < 1.5:
		if part_t - delta <= 0.0:
			_held = 0.0
			_lens_post = drop_cue(home + way * 3.4, true, 1.15)
			say("Big one! Stand in front of me!")
			pony_act(&"startle")
		_shake = clampf(part_t / 1.5, 0.0, 1.0)
		drop_fill(_lens_post, part_t / 1.5)
		return
	if _lens_post != null:
		_lens_post.queue_free()
		_lens_post = null
		scene_cue(&"g3_bless", 0.0, 0.8)
		sound(&"boom_launch", pram.global_position)
		jolt(0.25)
	var secs: float = by_tier(1.9, 2.3, 2.7)
	var rel := (player.global_position - home) * Vector3(1, 0, 1)
	var on_it := rel.dot(way) > 1.0 and absf(rel.dot(way.cross(Vector3.UP))) < 1.4
	var from := pram.global_position + Vector3(0, 1.1, 0)
	var stop := (player.global_position if on_it else home) + Vector3(0, 1.0, 0)
	# The light, all the way from there to you.
	for i in 3:
		var q := from.lerp(stop, randf())
		var g := glow_sprite(&"puff", q, randf_range(0.7, 1.5), Color(GOLD.lightened(0.3), 0.8))
		var tw := g.create_tween()
		tw.tween_property(g, "global_position", stop, 0.14)
		tw.parallel().tween_property(g, "modulate:a", 0.0, 0.14)
		tw.tween_callback(g.queue_free)
	_shake = 1.0
	if not on_it:
		_strain = 0.0
		_him_act(&"shake")
		sound(&"delivery_thud", home)
		_go(&"long")
		fail()
		return
	_held += delta
	_strain = 0.6 + 0.4 * sin(t * 30.0) * 0.3
	_flash = 0.7
	jolt(0.02)
	# (It pushes. Lean into it: not as hard as you can run.)
	if player is CharacterBody3D:
		(player as CharacterBody3D).move_and_collide(-way * by_tier(2.6, 3.1, 3.5) * (0.7 if eased else 1.0) * delta)
	if _held >= secs:
		_strain = 0.0
		_shake = 0.0
		blocks = need
		_show_stars()
		scene_cue(&"hush", -8.0)
		say("Shh. She's asleep.")
		pony_act(&"nod")
		_go(&"over")


## The next bolt: from well round the ring, so you have to move. Harder: from behind you too, and
## every third one with another right after it.
func _next() -> void:
	var wide: float = by_tier(1.6, 2.3, PI)
	var ang := randf_range(-wide, wide)
	for i in 12:
		if absf(angle_difference(ang, last_ang)) > 0.8:
			break
		ang = randf_range(-wide, wide)
	if _close:
		# (The second of two: round the corner, not round the back of him. A second after the first there was no getting
		# there, whoever you were: 2026-12-24, sixteen through in one game.)
		ang = last_ang + randf_range(0.8, 1.25) * (1.0 if randf() < 0.5 else -1.0)
	last_ang = ang
	volley += 1
	_launch(ang)
	pony_face(home + _way(ang))
	_close = tier > 0 and volley % 3 == 2
	next_t = 0.95 if _close else flight * 0.75 + 0.5
	if _after_close:
		# (As long after the first as it takes to run round to it, and to have seen it. 2026-12-25: 0.95 s was that run and
		# no more, so late for the one was late for both.)
		bolts[-1].t = float(bolts[-1].t) - (absf(angle_difference(ang, _first_ang)) * (HIS_RING + 0.7) / 5.2 + by_tier(1.2, 1.0, 0.65) - 0.95)
	_after_close = _close
	_first_ang = ang


var _close := false
var _after_close := false
var _first_ang := 0.0


func _show_stars() -> void:
	for i in stars.size():
		stars[i].modulate = _star_color(i < blocks)
		stars[i].scale = Vector3.ONE * (1.25 if i < blocks else 1.0)


func reset_round() -> void:
	if part_now == &"which":
		_off_they_go(by_tier(2, 3, 4))
		return
	if part_now == &"long":
		if _lens_post != null:
			_lens_post.queue_free()
			_lens_post = null
		part_t = 0.0
		return
	blocks = maxi(first if part_now != &"bolts" else 0, blocks - 1)
	# A breath, to see the next one come.
	next_t = maxf(next_t, 1.0)
	_close = false
	_after_close = false
	# And whatever else is on its way he holds off for that breath: one late step was two through.
	for b: Dictionary in bolts:
		b["t"] = minf(float(b["t"]), flight * 0.2)
	_show_stars()


func make_easier() -> void:
	flight += 0.8
	reach = 1.8


func _great_dome() -> void:
	if pair.size() == 2:
		pony.global_position = pair[real].global_position
		pony_face(player.global_position)
		pony.visible = true
		pair[real].visible = false
		_blast_off()
	elif pram != null:
		# (She sleeps on; a small light goes up and comes down, slower and slower.)
		_light.modulate = Color(GOLD, 0.4)
		hearts(1)
	for b: Dictionary in bolts.duplicate():
		_end_bolt(b, true)
	bubble.visible = false
	var big := _dome(0.5)
	big.global_position = home + Vector3(0, 0.6, 0)
	var tw := big.create_tween()
	tw.tween_property(big, "scale", Vector3.ONE * 9.0, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_method(func(k: float) -> void: (big.material_override as ShaderMaterial).set_shader_parameter(&"strength", k), 1.0, 0.0, 0.6)
	sound(&"bloom_fanfare", home)


## Put away in the middle of it: he is himself again.
func _exit_tree() -> void:
	super()
	if is_instance_valid(pony) and pair.size() == 2:
		pony.visible = true


func demo_focus() -> Vector3:
	return home + Vector3(0, 0.9, 0) if _built else super()


func can_ask() -> bool:
	return part_now == &"bolts" and super()


func act_word() -> String:
	return "Pick him"


func count() -> String:
	return "%d/%d" % [blocks, need] if part_now in [&"bolts", &"two"] else ""


func task() -> String:
	match part_now:
		&"round", &"fire":
			return "Watch which one is real"
		&"which":
			return "Press E at the real one"
		&"pram", &"nap":
			return "Stand between him and the pram"
		&"long":
			return "Push against the light beam"
		&"over":
			return "Watch the dome"
	return "Shield him: stand in yellow rings"


func bot(want_win: bool) -> Dictionary:
	if not _built or phase != &"play":
		return {}
	if part_now == &"which":
		var i := real if want_win else 1 - real
		return {"to": pair[i].global_position, "act": _near_one() == i}
	if part_now == &"long":
		return {"to": home + _way(_pram_ang) * (4.4 if want_win else -4.4)}
	if bolts.is_empty():
		if part_now == &"nap" and not _sneezed and want_win:
			return {"to": home + _way(_pram_ang) * 2.8}
		return {}
	var b: Dictionary = bolts[0]
	for o: Dictionary in bolts:
		if float(o["t"]) > float(b["t"]):
			b = o
	var mid: Vector3 = b.to
	var way := _way(b["ang"]) * (1.0 if want_win else -1.0)
	var to := mid + way * 2.8
	# Round him, not through him.
	var from := player.global_position - mid
	from.y = 0.0
	if from.length() > 0.5 and from.length() < 5.0 and from.normalized().dot(way) < 0.3:
		to = mid + from.normalized().slerp(way, 0.4).normalized() * 3.0 if absf(from.normalized().dot(way)) < 0.98 \
			else mid + from.rotated(Vector3.UP, 1.0).normalized() * 3.0
	return {"to": to if flat(to, player.global_position) > 0.3 else Vector3.INF}


const FIRST_LOOK := 3.0


## Him, the edge the first bolt comes from and the ring to stand in, past your own shoulder: neither was in the picture (2026-12-31).
func play_shot() -> Array:
	if part_now != &"bolts" or bolts.is_empty() and not has_meta(&"look_a"):
		return []
	if play_t >= FIRST_LOOK:
		return []
	# (From the side: the bolt, the ring it comes over, and him.)
	if not has_meta(&"look_a"):
		var way := _way(float(bolts[0].ang))
		var across := way.cross(Vector3.UP)
		set_meta(&"look_a", home + way * 2.8)
		set_meta(&"look_b", across if across.dot(player.global_position - home) >= 0.0 else -across)
	shot_fades = false
	var on: Vector3 = get_meta(&"look_a")
	# (You at the edge of it no more: half way to you.)
	var mid := on.lerp(player.global_position, 0.4)
	return [mid + (get_meta(&"look_b") as Vector3) * 9.5 + Vector3(0, 4.6, 0), mid + Vector3(0, 0.8, 0)]
