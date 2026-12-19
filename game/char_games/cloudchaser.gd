extends "res://char_games/char_game.gd"
## CLOUDCHASER: the weather pegasus, keeping a picnic dry. A checkered blanket with a cake on
## it; little gray rain clouds drift in low over the grass toward it, raining as they come.
## She shows it: trots up to the first cloud and bucks it; it puffs white and sails off.
## Then you: run to each cloud and press E beside it to buck it away. A cloud that reaches
## the blanket rains on the cake (soft fail: it splashes, the cloud drifts back to where it
## came from and tries again). Three clouds bucked = win.

const SPEED := 1.25
const LOW := 1.5

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
var blanket := Vector3.ZERO
var cake: MeshInstance3D
## One per cloud: {"node", "shadow", "from", "on", "drops", "wait"}
var clouds: Array[Dictionary] = []
var cleared := 0
var speed := SPEED
var demo_cloud: Dictionary = {}
var demo_stage := 0
var rain_t := 0.0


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
	blanket = open_spot(home + dir * 3.5, 1.5, 3.0)
	for i in 4:
		for j in 4:
			var c := Color(0.9, 0.25, 0.25) if (i + j) % 2 == 0 else Color(1, 1, 1)
			var sq := prop(&"box", Vector3(0.6, 0.03, 0.6), c, blanket + right * (-0.9 + 0.6 * i) + dir * (-0.9 + 0.6 * j) + Vector3(0, 0.02, 0))
			sq.look_at(sq.global_position + dir, Vector3.UP)
	cake = prop(&"cylinder", Vector3(0.5, 0.35, 0.5), Color(1.0, 0.7, 0.85), blanket + Vector3(0, 0.2, 0))
	prop(&"sphere", Vector3(0.12, 0.12, 0.12), Color(0.9, 0.1, 0.2), blanket + Vector3(0, 0.42, 0), 0.5)
	var sides := [right, -right, -dir]
	for i in 3:
		var from := open_spot(blanket + (sides[i] as Vector3) * 12.0, 1.5, 4.0)
		clouds.append(_make_cloud(from, 3.5 * i + 1.0))
	demo_cloud = _make_cloud(open_spot(home - right * 4.0 + dir * 1.5, 1.2, 3.0), 0.0)
	pony_face(demo_cloud["node"].global_position)


func _make_cloud(from: Vector3, wait: float) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	n.global_position = from + Vector3(0, LOW, 0)
	for k in 4:
		var puff := prop(&"sphere", Vector3(0.9, 0.75, 0.9) * (1.0 if k == 0 else 0.75), Color(0.55, 0.58, 0.65),
			n.global_position + Vector3([0.0, 0.5, -0.5, 0.1][k], [0.15, 0.0, 0.0, 0.35][k], [0.0, 0.15, -0.1, 0.0][k]))
		puff.reparent(n)
	var drops: Array[MeshInstance3D] = []
	for k in 5:
		var d := prop(&"box", Vector3(0.04, 0.25, 0.04), Color(0.4, 0.6, 1.0), n.global_position, 0.6)
		d.reparent(n)
		d.position = Vector3(randf_range(-0.5, 0.5), -0.5 - randf() * 1.0, randf_range(-0.4, 0.4))
		drops.append(d)
	var sh := prop(&"cylinder", Vector3(1.4, 0.02, 1.4), Color(0.25, 0.35, 0.25), on_ground(from) + Vector3(0, 0.02, 0))
	n.visible = wait <= 0.0
	sh.visible = n.visible
	return {"node": n, "shadow": sh, "from": from, "on": true, "drops": drops, "wait": wait}


func _drift(c: Dictionary, delta: float, to: Vector3) -> bool:
	var n: Node3D = c["node"]
	if not c["on"]:
		return false
	if c["wait"] > 0.0:
		c["wait"] -= delta
		if c["wait"] <= 0.0:
			n.visible = true
			(c["shadow"] as Node3D).visible = true
		return false
	var p := n.global_position
	var d := to - p
	d.y = 0.0
	if d.length() > 0.05:
		p += d.normalized() * minf(speed * delta, d.length())
	p.y = ground(p.x, p.z) + LOW + sin(t * 2.0 + float(clouds.find(c))) * 0.1
	n.global_position = p
	(c["shadow"] as Node3D).global_position = on_ground(p) + Vector3(0, 0.02, 0)
	for dr: MeshInstance3D in c["drops"]:
		dr.position.y -= delta * 3.0
		if dr.position.y < -LOW + 0.1:
			dr.position.y = -0.4
	return flat(p, blanket) < 1.4


func _buck(c: Dictionary, from: Vector3) -> void:
	c["on"] = false
	var n: Node3D = c["node"]
	(c["shadow"] as Node3D).visible = false
	for dr: MeshInstance3D in c["drops"]:
		dr.visible = false
	for ch in n.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).mesh is SphereMesh:
			((ch as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1)
	var away := n.global_position - from
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else -dir
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", n.global_position + away * 8.0 + Vector3(0, 7, 0), 1.4)
	tw.parallel().tween_property(n, "scale", Vector3(0.3, 0.3, 0.3), 1.4)
	tw.tween_callback(n.hide)
	sound(&"scoop_pop", n.global_position)


func demo(delta: float, s: float) -> void:
	_drift(demo_cloud, delta, blanket)
	var dc: Node3D = demo_cloud["node"]
	if demo_stage == 0:
		demo_stage = 1
		pony_to(on_ground(dc.global_position) - right * 0.2 + dir * 0.9, 4.0)
	elif demo_stage == 1 and (s > 2.2 or flat(pony.global_position, dc.global_position) < 1.4):
		demo_stage = 2
		pony_face(dc.global_position)
		if not pony_act_ok(&"buck"):
			pony_act(&"kick")
		_buck(demo_cloud, pony.global_position)
	elif demo_stage == 2 and s > 3.4:
		demo_stage = 3
		pony_to(home, 4.0)


func pony_act_ok(a: StringName) -> bool:
	return pony != null and pony.has_method("play_action") and bool(pony.call("play_action", a))


func start_play() -> void:
	say("Not on my watch!")


func step(delta: float, _dist: float) -> void:
	rain_t = maxf(rain_t - delta, 0.0)
	for c in clouds:
		if _drift(c, delta, blanket):
			_rained(c)
			return


var _last_rained: Dictionary = {}


func _rained(c: Dictionary) -> void:
	_last_rained = c
	fail()


func _near_cloud() -> Dictionary:
	for c in clouds:
		if c["on"] and c["wait"] <= 0.0 and flat(player.global_position, (c["node"] as Node3D).global_position) < 2.0:
			return c
	return {}


func can_act() -> bool:
	return not _near_cloud().is_empty()


func act() -> void:
	var c := _near_cloud()
	_buck(c, player.global_position)
	pony_act(&"hop")
	cleared += 1
	if cleared >= clouds.size():
		win()


func reset_round() -> void:
	# The cake gets a splash; that cloud goes back where it came from and tries again.
	var splash := marker(blanket, Color(0.4, 0.6, 1.0))
	var tw := splash.create_tween()
	tw.tween_property(splash, "scale", Vector3(2.0, 1, 2.0), 0.6)
	tw.tween_callback(splash.queue_free)
	pony_act(&"shake")
	if _last_rained.is_empty():
		return
	var n: Node3D = _last_rained["node"]
	n.global_position = (_last_rained["from"] as Vector3) + Vector3(0, LOW, 0)
	_last_rained["wait"] = 1.0
	n.visible = false
	(_last_rained["shadow"] as Node3D).visible = false


func make_easier() -> void:
	speed = SPEED * 0.65


func bot(want_win: bool) -> Dictionary:
	if clouds.is_empty() or not want_win:
		return {}
	var best: Dictionary = {}
	var bd := 1e9
	for c in clouds:
		if c["on"] and c["wait"] <= 0.0:
			var d := flat(player.global_position, (c["node"] as Node3D).global_position)
			if d < bd:
				bd = d
				best = c
	if best.is_empty():
		return {"to": blanket + dir * 2.0}
	var at: Vector3 = (best["node"] as Node3D).global_position
	return {"to": at, "act": bd < 1.8 and int(t * 4.0) % 2 == 0}
