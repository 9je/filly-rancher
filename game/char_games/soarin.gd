extends "res://char_games/char_game.gd"
## SOARIN: "My pie!" A pie stand stands off to the side, a hot pie on its counter: glowing
## orange, steaming. He shows it: gallops over, takes the pie, gallops back with it held high
## and gobbles it. Then you: a glowing ring at the stand; press E there to take the next pie
## (it rides over your head). It cools as you carry it: the glow fades, the steam thins,
## it turns gray-blue. Reach him while it still steams: he gobbles it. Cold = it flops (soft fail)
## and a fresh pie is on the counter. Two pies (the second cools a little faster) = win.

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
var stand := Vector3.ZERO
const CRUST := Color(0.95, 0.66, 0.28)
var pie: Node3D
var ring: Node3D
## counter, carried (by player), his (in the show), gone
var where: StringName = &"counter"
var heat := 1.0
var cool_time := 5.2
var steam_t := 0.0
var demo_stage := 0
var eaten := 0


func begin() -> void:
	timeout = 30.0
	show_seconds = 5.0


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, dist)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(6.0)
	var o := home
	if flat(o, pony.global_position) > 0.5:
		pony_to(o, 6.0)
	var to_p := player.global_position - home
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	pony_face(home + dir)
	# The pie stand: a counter, two posts, a red and white awning.
	stand = _stand_spot()
	var face_d := (home - stand).normalized()
	var side := Vector3(-face_d.z, 0, face_d.x)
	model(&"pie_stand", stand, 1.0, face_d)
	for sgn in [-1.0, 1.0]:
		tint(model(&"pie", stand + side * (0.75 * sgn) + Vector3(0, 1.05, 0)), CRUST)
	# THE pie.
	pie = model(&"pie", Vector3.ZERO, 1.15)
	_new_pie()


## The stand ~15 m off to one side, on open ground with a clear run to him (other bearings if not).
func _stand_spot() -> Vector3:
	# Nearer before nowhere: beside the Lake's fence no bearing had 15 m of it.
	for far: float in [15.0, 12.0, 9.5]:
		for a in [0.0, 0.5, -0.5, 1.0, -1.0, PI, 2.0, -2.0]:
			var d := (right * cos(a) + dir * sin(a)).normalized()
			var s := open_spot(home + d * far + dir * 3.0, 1.6, 4.0)
			if open_line(s, home) and flat(s, home) > 7.0:
				return s
	return open_spot(home + right * 15.0, 1.6)


func _new_pie() -> void:
	where = &"counter"
	heat = 1.0
	pie.scale = Vector3.ONE * 1.15
	pie.visible = true
	pie.global_position = stand + Vector3(0, 1.05, 0)
	_tint()


func _tint() -> void:
	# Golden and glowing out of the oven, blue-grey and dull once it is cold.
	tint(pie, Color(0.58, 0.62, 0.74).lerp(CRUST, heat), 0.35 * heat)


func _steam(delta: float) -> void:
	if not pie.visible or heat <= 0.05:
		return
	steam_t -= delta
	if steam_t > 0.0:
		return
	steam_t = lerpf(0.5, 0.1, heat)
	puff(pie.global_position + Vector3(randf_range(-0.2, 0.2), 0.25, randf_range(-0.2, 0.2)), 0.42, Color(1, 1, 1, 0.75), 1.0)


func _carry(delta: float) -> void:
	match where:
		&"carried":
			pie.global_position = player.global_position + Vector3(0, 2.0, 0)
			heat = maxf(heat - delta / cool_time, 0.0)
			_tint()
		&"his":
			pie.global_position = pony.global_position + Vector3(0, 1.9, 0)
	_steam(delta)


func demo(delta: float, s: float) -> void:
	if demo_stage == 0:
		demo_stage = 1
		pony_to(stand + (home - stand).normalized() * 1.2, 9.0)
	elif demo_stage == 1 and flat(pony.global_position, stand) < 1.8:
		demo_stage = 2
		where = &"his"
		pony_to(home, 9.0)
	elif demo_stage == 2 and flat(pony.global_position, home) < 1.0:
		demo_stage = 3
		pony_act(&"hop")
		sound(&"scoop_pop")
		pie.visible = false
		where = &"gone"
	_carry(delta)
	if s > show_seconds - 0.1 and demo_stage < 3:
		pony.global_position = home


func start_play() -> void:
	pony_to(home, 9.0)
	pony_face(stand)
	_new_pie()
	ring = marker(stand + (home - stand).normalized() * 1.3)
	say("My pie!")


func step(delta: float, _dist: float) -> void:
	_carry(delta)
	if where == &"carried":
		ring.global_position = home + Vector3(0, 0.05, 0)
		pony_face(player.global_position)
		if flat(player.global_position, home) < 2.4:
			where = &"gone"
			pie.visible = false
			sound(&"scoop_pop")
			pony_act(&"hop")
			eaten += 1
			if eaten >= 2:
				win()
				return
			# Seconds, please: the next one cools faster.
			cool_time *= 0.85
			_new_pie()
			ring.global_position = stand + (home - stand).normalized() * 1.3 + Vector3(0, 0.05, 0)
		elif heat <= 0.0:
			fail()


func can_act() -> bool:
	return where == &"counter" and flat(player.global_position, stand) < 2.4


func act() -> void:
	where = &"carried"
	sound(&"forage_pick", stand)


func reset_round() -> void:
	# The cold pie flops to the grass and is gone; a fresh one is on the counter.
	var flop := model(&"pie", on_ground(player.global_position) + Vector3(0, 0.02, 0), 1.15)
	flop.scale.y = 0.55
	tint(flop, Color(0.58, 0.62, 0.74))
	var tw := flop.create_tween()
	tw.tween_interval(1.0)
	tw.tween_property(flop, "scale", Vector3.ZERO, 0.4)
	tw.tween_callback(flop.queue_free)
	pony_act(&"shake")
	_new_pie()
	ring.global_position = stand + (home - stand).normalized() * 1.3 + Vector3(0, 0.05, 0)


func make_easier() -> void:
	cool_time = 7.5


func bot(want_win: bool) -> Dictionary:
	if stand == Vector3.ZERO:
		return {}
	if where == &"counter":
		var at := stand + (home - stand).normalized() * 1.3
		return {"to": at, "act": flat(player.global_position, stand) < 2.2 and int(t * 4.0) % 2 == 0}
	if where == &"carried":
		return {"to": home if want_win else stand + right * 8.0}
	return {}
