extends "res://char_games/char_game.gd"
## CARROT TOP (Golden Harvest): pulling carrots. E grabs a carrot top and starts the tug: the
## carrot creeps up out of the soil, then flashes GOLDEN for a moment; E again right then and it
## pops out whole into her basket. Too soon and the leaves tear off; too late and it slips back
## down (soft misses, the carrot is back in the ground). Three carrots.
## SHOW: she tugs the first one, waits for the gold flash, pop, into the basket.

const NEED := 3
const ORANGE := Color(1.0, 0.5, 0.1)
const GOLD := Color(1.0, 0.85, 0.2)
const LEAF := Color(0.3, 0.75, 0.25)

var spots: Array[Vector3] = []
var carrots: Array[Node3D] = []
var bodies: Array[MeshInstance3D] = []
var pulled: Array[bool] = []
var basket := Vector3.ZERO
var toward := Vector3.BACK
var ring: MeshInstance3D
var cur := -1
var pull_t := 0.0
var sweet_from := 1.1
var sweet_len := 0.55
var got := 0
var cool := 0.0
var _shown := 0


var _set_up := false


func begin() -> void:
	pass


## Setup waits for the first frame: by then everything is in the tree and positions are real.
func _process_game(delta: float, dist: float) -> void:
	if not _set_up:
		_set_up = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	show_seconds = 7.0
	timeout = 30.0
	if pony != null:
		pony.set(&"scene_hold", true)
	var her: Vector3 = pony.global_position if pony != null else Vector3.ZERO
	toward = player.global_position - her
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.BACK
	var across := toward.cross(Vector3.UP)
	var mid := her + toward * 3.0
	var bed := prop(&"box", Vector3(6.2, 0.1, 1.4), Color(0.42, 0.27, 0.15), on_ground(mid) + Vector3(0, 0.03, 0))
	bed.basis = Basis.looking_at(toward, Vector3.UP)
	for i in 4:
		var at := on_ground(mid + across * (float(i) - 1.5) * 1.5)
		spots.append(at)
		_make_carrot(at)
		pulled.append(false)
	basket = on_ground(mid + across * 3.9)
	prop(&"cylinder", Vector3(0.9, 0.55, 0.9), Color(0.7, 0.55, 0.3), basket + Vector3(0, 0.28, 0))
	prop(&"cylinder", Vector3(0.78, 0.05, 0.78), Color(0.35, 0.22, 0.1), basket + Vector3(0, 0.54, 0))
	ring = marker(spots[0], GOLD)
	ring.visible = false
	pony_to(spots[0] - toward * 0.7, 3.5)


func demo(delta: float, st: float) -> void:
	if _shown == 0 and st >= 2.0:
		_shown = 1
		pony_face(spots[0])
		_grab(0)
	elif _shown == 1:
		_tug(delta)
		if pull_t >= sweet_from + 0.2:
			_shown = 2
			_pop()
			pony_act(&"hop")
			say("Ooh, a big one!")
	elif _shown == 2 and st >= 5.5:
		_shown = 3
		pony_to(basket - toward * 0.6, 3.0)


func start_play() -> void:
	pass


func step(delta: float, _dist: float) -> void:
	cool = maxf(0.0, cool - delta)
	if pony != null and not pony.call("is_dashing"):
		pony_face(player.global_position)
	if cur < 0:
		return
	if flat(player.global_position, spots[cur]) > 1.8:
		# Walked off mid-tug: it just settles back, no harm done.
		_settle(cur)
		cur = -1
		return
	_tug(delta)
	if pull_t > sweet_from + sweet_len:
		_slip()


func can_act() -> bool:
	if not _set_up:
		return false
	if cool > 0.0:
		return false
	if cur >= 0:
		return true
	return _near() >= 0


func act() -> void:
	if cur < 0:
		_grab(_near())
		if player.has_method("play_once"):
			player.call("play_once", &"struggle")
		return
	if _sweet():
		_pop()
		if got >= NEED:
			win()
		else:
			pony_act(&"hop")
	else:
		# Too soon: the leaves tear off in your teeth.
		sound(&"ui_denied", spots[cur])
		for k in 3:
			var l := prop(&"box", Vector3(0.05, 0.3, 0.12), LEAF, spots[cur] + Vector3(0, 0.4, 0))
			var tw := l.create_tween()
			tw.tween_property(l, "global_position", l.global_position + Vector3(randf_range(-0.6, 0.6), 0.6, randf_range(-0.6, 0.6)), 0.4)
			tw.tween_property(l, "scale", Vector3.ZERO, 0.3)
			tw.tween_callback(l.queue_free)
		pony_act(&"sad")
		fail()


func reset_round() -> void:
	if cur >= 0:
		_settle(cur)
	cur = -1
	cool = 0.4


func make_easier() -> void:
	sweet_from = 0.8
	sweet_len = 1.2


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
	var i := cur
	if i < 0:
		for k in spots.size():
			if not pulled[k]:
				i = k
				break
	if i < 0:
		return {}
	var at := spots[i] + toward * 0.8
	var there := flat(player.global_position, at) < 0.35
	var press := false
	if there and phase == &"play" and can_act():
		if cur < 0:
			press = Engine.get_process_frames() % 2 == 0
		elif want_win:
			press = _sweet() and pull_t > sweet_from + 0.15
		else:
			press = pull_t > 0.3
	return {"to": at, "act": press, "look": spots[i] if there else Vector3.INF}


# --- pieces ---------------------------------------------------------------------------

func _make_carrot(at: Vector3) -> void:
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	var body := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.14
	cm.bottom_radius = 0.02
	cm.height = 0.6
	body.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = ORANGE
	body.material_override = mat
	root.add_child(body)
	body.position = Vector3(0, -0.3, 0)
	for k in 3:
		var l := prop(&"box", Vector3(0.05, 0.38, 0.14), LEAF, Vector3.ZERO)
		l.reparent(root, false)
		l.position = Vector3(0, 0.18, 0)
		l.rotation = Vector3(0.35, k * TAU / 3.0, 0)
	carrots.append(root)
	bodies.append(body)


func _near() -> int:
	var best := -1
	var bd := 1.2
	for i in spots.size():
		if pulled[i]:
			continue
		var d := flat(player.global_position, spots[i])
		if d < bd:
			bd = d
			best = i
	return best


func _grab(i: int) -> void:
	if i < 0:
		return
	cur = i
	pull_t = 0.0
	ring.global_position = spots[i] + Vector3(0, 0.05, 0)
	sound(&"forage_pick", spots[i])


func _sweet() -> bool:
	return pull_t >= sweet_from and pull_t <= sweet_from + sweet_len


## The tug: it creeps up and shivers, then flashes gold in the sweet moment.
func _tug(delta: float) -> void:
	pull_t += delta
	var rise := clampf(pull_t / sweet_from, 0.0, 1.0) * 0.32
	var c := carrots[cur]
	c.global_position = spots[cur] + Vector3(sin(pull_t * 40.0) * 0.03, rise, 0)
	var mat := bodies[cur].material_override as StandardMaterial3D
	var gold := _sweet()
	ring.visible = gold
	mat.albedo_color = GOLD if gold else ORANGE
	mat.emission_enabled = gold
	mat.emission = GOLD
	mat.emission_energy_multiplier = 2.5
	if gold and pull_t - delta < sweet_from:
		sound(&"sparkle", spots[cur])


func _pop() -> void:
	var i := cur
	cur = -1
	cool = 0.5
	ring.visible = false
	pulled[i] = true
	got += 1 if phase == &"play" else 0
	var c := carrots[i]
	var top := basket + Vector3(0, 0.75, 0)
	var tw := c.create_tween()
	tw.tween_property(c, "global_position", spots[i] + Vector3(0, 1.4, 0), 0.25).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "global_position", top, 0.45)
	tw.tween_property(c, "scale", Vector3(0.6, 0.6, 0.6), 0.1)
	sound(&"scoop_pop", spots[i])


func _settle(i: int) -> void:
	carrots[i].global_position = spots[i]
	var mat := bodies[i].material_override as StandardMaterial3D
	mat.albedo_color = ORANGE
	mat.emission_enabled = false
	ring.visible = false


## Too late: it slides back into the soil.
func _slip() -> void:
	sound(&"ui_back", spots[cur])
	pony_act(&"shake")
	fail()
