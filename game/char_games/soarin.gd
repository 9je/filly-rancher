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
var pie: MeshInstance3D
var pie_mat: StandardMaterial3D
var filling: MeshInstance3D
var ring: MeshInstance3D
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
	var counter := prop(&"box", Vector3(2.2, 1.0, 0.9), Color(0.75, 0.55, 0.35), stand + Vector3(0, 0.5, 0))
	counter.look_at(counter.global_position + face_d, Vector3.UP)
	var side := Vector3(-face_d.z, 0, face_d.x)
	for sgn in [-1.0, 1.0]:
		prop(&"box", Vector3(0.12, 2.4, 0.12), Color(0.6, 0.45, 0.3), stand + side * (1.0 * sgn) - face_d * 0.3 + Vector3(0, 1.2, 0))
	for k in 5:
		var stripe := prop(&"box", Vector3(0.46, 0.12, 1.3), Color(0.9, 0.2, 0.2) if k % 2 == 0 else Color(1, 1, 1),
			stand + side * (-0.92 + 0.46 * k) + Vector3(0, 2.45, 0))
		stripe.look_at(stripe.global_position + face_d, Vector3.UP)
	# Two cooling pies for show at the counter's ends.
	for sgn in [-1.0, 1.0]:
		prop(&"cylinder", Vector3(0.45, 0.12, 0.45), Color(0.85, 0.6, 0.3), stand + side * (0.75 * sgn) + Vector3(0, 1.06, 0))
	# THE pie.
	pie = prop(&"cylinder", Vector3(0.62, 0.16, 0.62), Color(0.95, 0.65, 0.3), Vector3.ZERO, 1.0)
	pie_mat = pie.material_override as StandardMaterial3D
	filling = prop(&"cylinder", Vector3(0.42, 0.02, 0.42), Color(0.75, 0.1, 0.25), Vector3.ZERO)
	filling.reparent(pie)
	filling.position = Vector3(0, 0.08, 0)
	_new_pie()


## The stand ~15 m off to one side, on open ground with a clear run to him (other bearings if not).
func _stand_spot() -> Vector3:
	for a in [0.0, 0.5, -0.5, 1.0, -1.0, PI, 2.0, -2.0]:
		var d := (right * cos(a) + dir * sin(a)).normalized()
		var s := open_spot(home + d * 15.0 + dir * 3.0, 1.6, 4.0)
		if open_line(s, home):
			return s
	return open_spot(home + right * 15.0, 1.6)


func _new_pie() -> void:
	where = &"counter"
	heat = 1.0
	pie.scale = Vector3.ONE
	pie.visible = true
	pie.global_position = stand + Vector3(0, 1.08, 0)
	_tint()


func _tint() -> void:
	var hot := Color(1.0, 0.6, 0.25)
	var cold := Color(0.55, 0.6, 0.7)
	pie_mat.albedo_color = cold.lerp(hot, heat)
	pie_mat.emission = Color(1.0, 0.45, 0.1)
	pie_mat.emission_energy_multiplier = 1.6 * heat


func _steam(delta: float) -> void:
	if not pie.visible or heat <= 0.05:
		return
	steam_t -= delta
	if steam_t > 0.0:
		return
	steam_t = lerpf(0.5, 0.1, heat)
	var puff := prop(&"sphere", Vector3(0.1, 0.1, 0.1), Color(1, 1, 1), pie.global_position + Vector3(randf_range(-0.2, 0.2), 0.15, randf_range(-0.2, 0.2)), 0.6)
	var tw := puff.create_tween()
	tw.tween_property(puff, "global_position:y", puff.global_position.y + 1.0, 0.9)
	tw.parallel().tween_property(puff, "scale", Vector3(1.5, 1.5, 1.5), 0.9)
	tw.tween_callback(puff.queue_free)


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
	var flop := prop(&"cylinder", Vector3(0.62, 0.1, 0.62), Color(0.55, 0.6, 0.7), on_ground(player.global_position) + Vector3(0, 0.05, 0))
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
