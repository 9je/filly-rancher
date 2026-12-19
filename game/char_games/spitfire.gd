extends "res://char_games/char_game.gd"
## SPITFIRE: the Wonderbolts drill sergeant. Five orange training cones stand in a spread.
## Each drill she SHOWS: sprints to one cone and snaps to a dead-still freeze while a gold
## disc fills under her, then jogs back. Then that cone's tip blinks and a ring circles it:
## sprint there and FREEZE (no input) until the gold disc fills. Fidget inside the ring
## before it is full = soft fail (the disc empties, try again). Three drills = win. Every
## drill she shows first; there is no clock.

const FILL := 1.6
const ORDER := [1, 4, 0]

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
var cones: Array[Vector3] = []
var tips: Array[MeshInstance3D] = []
var disc: MeshInstance3D
var ring: MeshInstance3D
var drill := 0
## her: run, freeze, back; you: go
var st: StringName = &"run"
var st_t := 0.0
var fill := 0.0
var fill_need := FILL


func begin() -> void:
	timeout = 34.0
	show_seconds = 4.2


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, dist)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(8.0)
	var o := home
	if flat(o, pony.global_position) > 0.5:
		pony_to(o, 6.0)
	var to_p := player.global_position - home
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	var offs := [Vector2(-7, 3), Vector2(-3.5, 7), Vector2(0, 4), Vector2(3.5, 7.5), Vector2(7, 3.5)]
	for off: Vector2 in offs:
		var c := open_spot(home + right * off.x + dir * off.y, 1.2, 3.0)
		cones.append(c)
		prop(&"cylinder", Vector3(0.6, 0.06, 0.6), Color(0.95, 0.45, 0.1), c + Vector3(0, 0.03, 0))
		var body := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.24
		cm.height = 0.7
		body.mesh = cm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.5, 0.1)
		body.material_override = mat
		add_child(body)
		body.global_position = c + Vector3(0, 0.38, 0)
		prop(&"cylinder", Vector3(0.36, 0.1, 0.36), Color(1, 1, 1), c + Vector3(0, 0.3, 0))
		tips.append(prop(&"sphere", Vector3(0.18, 0.18, 0.18), Color(1.0, 0.95, 0.4), c + Vector3(0, 0.78, 0), 0.0))
	disc = prop(&"cylinder", Vector3(1.6, 0.03, 1.6), Color(1.0, 0.8, 0.2), Vector3.ZERO, 2.0)
	disc.visible = false
	_her_drill()


func _target() -> Vector3:
	return cones[int(ORDER[drill])]


func _her_drill() -> void:
	st = &"run"
	st_t = 0.0
	pony_to(_target(), 7.5)
	sound(&"race_gallop", home)


func _show_disc(at: Vector3, k: float) -> void:
	disc.visible = k > 0.0
	disc.global_position = at + Vector3(0, 0.05, 0)
	disc.scale = Vector3(maxf(k, 0.01), 1, maxf(k, 0.01))


func _blink(on: bool) -> void:
	for i in tips.size():
		var m := tips[i].material_override as StandardMaterial3D
		var lit: bool = on and i == int(ORDER[drill]) and int(t * 4.0) % 2 == 0
		m.emission_enabled = true
		m.emission = Color(1.0, 0.9, 0.3)
		m.emission_energy_multiplier = 4.0 if lit else 0.0
		tips[i].scale = Vector3.ONE * (1.6 if lit else 1.0)


## Her half of a drill: run, freeze while the disc fills, jog back. True when she is back.
func _her(delta: float) -> bool:
	st_t += delta
	_blink(true)
	match st:
		&"run":
			if flat(pony.global_position, _target()) < 0.9 or st_t > 3.0:
				st = &"freeze"
				st_t = 0.0
				pony_face(home)
				pony_act(&"rear")
		&"freeze":
			_show_disc(_target(), st_t / 1.2)
			if st_t >= 1.2:
				sound(&"ui_confirm", _target())
				_show_disc(_target(), 0.0)
				st = &"back"
				st_t = 0.0
				pony_to(home, 6.0)
		&"back":
			if flat(pony.global_position, home) < 1.0 or st_t > 3.0:
				pony_face(player.global_position)
				st = &"go"
				st_t = 0.0
				fill = 0.0
				if ring == null:
					ring = marker(_target(), Color(1.0, 0.55, 0.15))
				ring.visible = true
				ring.global_position = _target() + Vector3(0, 0.05, 0)
				return true
	return false


func demo(delta: float, _s: float) -> void:
	_her(delta)


func start_play() -> void:
	say("Move it, rookie!")


func step(delta: float, _dist: float) -> void:
	if st != &"go":
		_her(delta)
		return
	_blink(true)
	var inside := flat(player.global_position, _target()) < 1.2
	if not inside:
		fill = 0.0
		_show_disc(_target(), 0.0)
		return
	if player_still():
		fill += delta
		_show_disc(_target(), fill / fill_need)
		if fill >= fill_need:
			sound(&"ui_confirm", _target())
			pony_act(&"nod")
			_show_disc(_target(), 0.0)
			ring.visible = false
			drill += 1
			if drill >= ORDER.size():
				win()
				return
			_her_drill()
	elif fill > 0.1:
		fail()


func reset_round() -> void:
	fill = 0.0
	_show_disc(_target(), 0.0)
	pony_act(&"shake")


func make_easier() -> void:
	fill_need = 1.0


func bot(want_win: bool) -> Dictionary:
	if cones.is_empty():
		return {}
	if st != &"go":
		return {"to": home + dir * 4.0}
	var c := _target()
	if want_win:
		return {"to": c if flat(player.global_position, c) > 0.4 else Vector3.INF}
	# Fidget: hop between two spots inside the ring.
	var side := 0.6 if int(t * 1.5) % 2 == 0 else -0.6
	return {"to": c + right * side}
