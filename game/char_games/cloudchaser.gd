extends "res://char_games/char_game.gd"
## CLOUDCHASER: the weather pegasus, keeping a picnic dry. A checkered blanket with a cake on
## it; little gray rain clouds drift in low over the grass toward it, raining as they come.
## She shows it: trots up to the first cloud and bucks it; it puffs white and sails off.
## Then you: run to each cloud and press E beside it to buck it away. A cloud that reaches
## the blanket rains on the cake (soft fail: it splashes, the cloud drifts back to where it
## came from and tries again). Two of those, and then the big dark one: buck it and it breaks in
## two, one going round each side. See both off, and the last of the weather comes
## in from everywhere at once, a quick little squall. Then the sun is out on the picnic.

const SPEED := 1.25
const LOW := 1.5
const RAIN := Color(0.6, 0.64, 0.76)

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
var blanket := Vector3.ZERO
var cake: Node3D
## One per cloud: {"node", "shadow", "from", "on", "drops", "wait"}
var clouds: Array[Dictionary] = []
var cleared := 0
var speed := SPEED
var demo_cloud: Dictionary = {}
var demo_stage := 0
var rain_t := 0.0


func begin() -> void:
	timeout = 44.0
	show_seconds = 4.2


func arena_size() -> float:
	return 8.0


## (The clouds come in from every side.)
func stands_back() -> float:
	return 7.5


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, dist)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(arena_size())
	var o := home
	if flat(o, pony.global_position) > 0.5:
		pony_to(o, 6.0)
	var to_p := player.global_position - home
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	blanket = open_spot(home + dir * 3.5, 1.5, 3.0)
	model(&"picnic_blanket", blanket, 1.0, dir)
	cake = model(&"cake", blanket + Vector3(0, 0.05, 0), 1.0, dir)
	# In over open grass (they came across the lake, and you waded out to meet them).
	var ways: Array[Vector3] = []
	for turn: float in [1.4, -1.4, 0.7, -0.7, 2.1, -2.1, 0.0, 2.8, 0.35, -0.35]:
		var p := blanket + dir.rotated(Vector3.UP, turn) * 9.5
		if is_open(p, 1.2) and open_line(blanket, p):
			ways.append(on_ground(p))
	while ways.size() < 3:
		ways.append(open_spot(blanket + dir.rotated(Vector3.UP, 1.4 - 1.4 * ways.size()) * 7.0, 1.2, 4.0))
	_blown = ways
	for i in 3:
		clouds.append(_make_cloud(ways[i], [0.6, 3.4, 7.5][i]))
	clouds[2]["big"] = true
	(clouds[2]["node"] as Node3D).scale = Vector3.ONE * 1.8
	tint(clouds[2]["body"], RAIN.darkened(0.45))
	demo_cloud = _make_cloud(open_spot(home - right * 4.0 + dir * 1.5, 1.2, 3.0), 0.0)
	pony_face(demo_cloud["node"].global_position)


func _make_cloud(from: Vector3, wait: float) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	n.global_position = from + Vector3(0, LOW, 0)
	n.basis = Basis.looking_at(-dir, Vector3.UP)
	var body := part(&"raincloud", n)
	tint(body, RAIN)
	var drops: Array[Node3D] = []
	for k in 7:
		var d := part(&"drop", n, Vector3(randf_range(-0.6, 0.6), -0.5 - randf() * 0.8, randf_range(-0.3, 0.3)))
		tint(d, Color(0.45, 0.7, 1.0), 0.25)
		drops.append(d)
	var sh := ground_paint(from, Color(0.1, 0.16, 0.12, 0.55), 0.75)
	n.visible = wait <= 0.0
	sh.visible = n.visible
	return {"node": n, "body": body, "shadow": sh, "from": from, "on": true, "drops": drops, "wait": wait}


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
	if c.has("fling"):
		# (Off the burst: fast, and only then in toward the cake.)
		var f := (c["fling"] as Vector3) - p
		f.y = 0.0
		p += f.limit_length(9.0 * delta)
		if f.length() < 0.3:
			c.erase("fling")
		to = p
	var d := to - p
	d.y = 0.0
	if d.length() > 0.05:
		p += d.normalized() * minf(speed * delta, d.length())
	p.y = ground(p.x, p.z) + LOW + sin(t * 2.0 + float(clouds.find(c))) * 0.1
	n.global_position = p
	(c["shadow"] as Node3D).global_position = on_ground(p) + Vector3(0, 0.02, 0)
	for dr: Node3D in c["drops"]:
		dr.position.y -= delta * 3.0
		if dr.position.y < -LOW + 0.1:
			dr.position.y = -0.4
	return flat(p, blanket) < 1.4


func _buck(c: Dictionary, from: Vector3) -> void:
	c["on"] = false
	var n: Node3D = c["node"]
	(c["shadow"] as Node3D).visible = false
	for dr: Node3D in c["drops"]:
		dr.visible = false
	tint(c["body"], Color(0.98, 0.99, 1.0))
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
		if c["on"] and c["wait"] <= 0.0 and not c.has("fling") and flat(player.global_position, (c["node"] as Node3D).global_position) < (2.6 if c.has("big") else 2.0):
			return c
	return {}


func can_act() -> bool:
	return not _near_cloud().is_empty()


func act() -> void:
	var c := _near_cloud()
	if c.has("big"):
		_split(c)
		return
	_buck(c, player.global_position)
	pony_act(&"hop")
	cleared += 1
	for o in clouds:
		if o["on"]:
			return
	if squalled:
		win()
	else:
		_squall()


## One off each quarter, one after another, and quicker.
var squalled := false
var _blown: Array[Vector3] = []


func _squall() -> void:
	squalled = true
	speed *= 1.2
	say("Here comes the rest of it!")
	show_mood(&"angry", 2.0)
	scene_cue(&"whoosh_by", -4.0, 0.8)
	jolt(0.12)
	clouds.clear()
	var n: int = by_tier(4, 5, 6)
	for i in n:
		clouds.append(_make_cloud(_blown[(i * 2 + 1) % _blown.size()], 0.5 + 1.15 * i))


## Crack: two of it, flung out to either side, and round they come.
func _split(c: Dictionary) -> void:
	c["on"] = false
	var n: Node3D = c["node"]
	n.visible = false
	(c["shadow"] as Node3D).visible = false
	var at := on_ground(n.global_position)
	puff(n.global_position, 3.0, Color(0.8, 0.84, 0.95, 0.9))
	sound(&"boom_launch", at)
	jolt(0.25)
	clouds.erase(c)
	show_mood(&"oh", 1.5)
	pony_act(&"startle")
	var out := ((at - blanket) * Vector3(1, 0, 1)).normalized()
	for side: float in [-1.0, 1.0]:
		var to := open_spot(blanket + out.rotated(Vector3.UP, side * 1.0) * 7.5, 1.0, 3.0)
		var h := _make_cloud(at, 0.0)
		h["from"] = to
		h["fling"] = to
		clouds.append(h)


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
		if c["on"] and c["wait"] <= 0.0 and not c.has("fling"):
			var d := flat(player.global_position, (c["node"] as Node3D).global_position)
			if d < bd:
				bd = d
				best = c
	if best.is_empty():
		return {"to": blanket + dir * 2.0}
	var at: Vector3 = (best["node"] as Node3D).global_position
	return {"to": at, "act": bd < 1.8 and int(t * 4.0) % 2 == 0}
