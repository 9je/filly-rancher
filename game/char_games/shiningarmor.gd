extends "res://char_games/char_game.gd"
## SHINING ARMOR: the shield (the show: the pink force field he holds over all of Canterlot).
## Green changeling magic flies in at him from the edges. He shows it: his bubble stops one bolt,
## then drifts over to you: you are the shield now. Get between him and each bolt and it bounces
## off you. One that reaches his ring costs a star. All the stars lit = win, and up goes the
## great dome. (Playtest 2026-12-21 N53: his was the old hide, chase and press E.)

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
var need := 6
var blocks := 0
var flight := 3.0
var reach := 1.45
var next_t := 0.6
var last_ang := 0.0
var volley := 0
var _built := false
var _flash := 0.0


func begin() -> void:
	timeout = 45.0
	show_seconds = 4.6


func arena_size() -> float:
	return 7.0


## (All round you: seen from further back.)
func stands_back() -> float:
	return 7.5


func _process_game(delta: float, dist: float) -> void:
	if not _built:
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
	need = by_tier(6, 8, 10)
	flight = by_tier(3.0, 2.6, 2.2)
	ground_cue(home, Color(PINK, 0.8), HIS_RING, 0.7)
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


func _launch(ang: float) -> void:
	var at := on_ground(home + _way(ang) * FROM) + Vector3(0, HEIGHT, 0)
	var spark := glow_sprite(&"puff", at, 1.6, GREEN)
	var core := glow_sprite(&"star", at, 1.15, Color(0.95, 1.0, 0.85))
	core.reparent(spark)
	core.position = Vector3.ZERO
	# On the edge of his circle, where to stand: it is there before the bolt is, whichever way you are looking.
	# (Gold on the grass: green on green nobody saw. It fills as the bolt comes.)
	var post := drop_cue(home + _way(ang) * (HIS_RING + 0.7), true, 1.05)
	# (Behind your back it gathers a little longer.)
	bolts.append({"post": post, "ang": ang, "t": -WARN - 0.7 * turn_secs(post.global_position), "spark": spark, "cue": ground_cue(at, GREEN, 0.7, 1.6), "puff": 0.0})
	sound(&"capture_charge", at)


## Moves one bolt; where it is now.
func _fly(b: Dictionary, delta: float, secs: float) -> Vector3:
	b["t"] = float(b["t"]) + delta
	var k := clampf(float(b["t"]) / secs, 0.0, 1.0)
	var at := on_ground(home + _way(b["ang"]) * lerpf(FROM, 0.0, k)) + Vector3(0, HEIGHT, 0)
	var spark := b["spark"] as Sprite3D
	spark.global_position = at
	# Swelling where it gathers, so you see where from before it comes.
	spark.scale = Vector3.ONE * (clampf((float(b["t"]) + WARN) / WARN, 0.1, 1.0) + 0.12 * sin(t * 22.0))
	(b["cue"] as Node3D).global_position = on_ground(at)
	drop_fill(b["post"], inverse_lerp(0.0, 1.0 - (HIS_RING + 0.7 + reach) / FROM, k))
	b["puff"] = float(b["puff"]) - delta
	if float(b["t"]) > 0.0 and float(b["puff"]) <= 0.0:
		b["puff"] = 0.09
		puff(at, 0.6, Color(GREEN, 0.7), 0.15, 0.45)
	return at


func _end_bolt(b: Dictionary, bounced: bool) -> void:
	bolts.erase(b)
	(b["cue"] as Node).queue_free()
	(b["post"] as Node).queue_free()
	var spark := b["spark"] as Sprite3D
	if not bounced:
		puff(spark.global_position, 1.6, GREEN, 0.4, 0.5)
		spark.queue_free()
		return
	var away: Vector3 = _way(b["ang"]).rotated(Vector3.UP, randf_range(-0.7, 0.7)) * 9.0 + Vector3(0, 7.0, 0)
	var tw := spark.create_tween().set_parallel()
	tw.tween_property(spark, "global_position", spark.global_position + away, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(spark, "scale", Vector3.ONE * 0.05, 0.7)
	tw.chain().tween_callback(spark.queue_free)
	_flash = 1.0
	HornGlow.flare(pony)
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


func start_play() -> void:
	demo_reset()
	say("Be my shield!")


func step(delta: float, _dist: float) -> void:
	bubble.visible = true
	HornGlow.keep(pony, self)
	bubble.scale = Vector3.ONE * BUBBLE * (1.0 + _flash * 0.18)
	bubble.global_position = player.global_position + Vector3(0, 0.9, 0)
	next_t -= delta
	if next_t <= 0.0:
		_next()
	for b: Dictionary in bolts.duplicate():
		var at := _fly(b, delta, flight)
		if float(b["t"]) <= 0.0:
			continue
		if flat(at, player.global_position) < reach:
			_end_bolt(b, true)
			blocks += 1
			_show_stars()
			if blocks >= need:
				_great_dome()
				win()
				return
		elif flat(at, home) < HIS_RING - 0.6:
			_end_bolt(b, false)
			pony_act(&"shake")
			sound(&"delivery_thud", home)
			fail()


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
	blocks = maxi(0, blocks - 1)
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
	for b: Dictionary in bolts.duplicate():
		_end_bolt(b, true)
	bubble.visible = false
	var big := _dome(0.5)
	big.global_position = home + Vector3(0, 0.6, 0)
	var tw := big.create_tween()
	tw.tween_property(big, "scale", Vector3.ONE * 9.0, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_method(func(k: float) -> void: (big.material_override as ShaderMaterial).set_shader_parameter(&"strength", k), 1.0, 0.0, 0.6)
	sound(&"bloom_fanfare", home)


func demo_focus() -> Vector3:
	return home + Vector3(0, 0.9, 0) if _built else super()


func bot(want_win: bool) -> Dictionary:
	if not _built or bolts.is_empty():
		return {}
	var first: Dictionary = bolts[0]
	for b: Dictionary in bolts:
		if float(b["t"]) > float(first["t"]):
			first = b
	var way := _way(first["ang"]) * (1.0 if want_win else -1.0)
	var to := home + way * 2.8
	# Round him, not through him.
	var from := player.global_position - home
	from.y = 0.0
	if from.length() > 0.5 and from.normalized().dot(way) < 0.3:
		to = home + from.normalized().slerp(way, 0.4).normalized() * 3.0 if absf(from.normalized().dot(way)) < 0.98 \
			else home + from.rotated(Vector3.UP, 1.0).normalized() * 3.0
	return {"to": to if flat(to, player.global_position) > 0.3 else Vector3.INF}
