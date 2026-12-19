extends "res://char_games/char_game.gd"
## CARAMEL, the farmhand: the chickens are loose. Chickens scurry away from whoever comes near;
## walk round behind one and drive it into the ring at the coop door. E is a shoo: every chicken
## close by bolts away from you. A chicken run clean out of the yard flutters back to where it
## started (soft miss). Three chickens.
## SHOW: he gets behind the first chicken and drives it into the coop.

const NEED := 3
const FLEE_R := 2.4
const YARD := 13.0

var coop := Vector3.ZERO
var door := Vector3.ZERO
var toward := Vector3.BACK
var chicks: Array[Node3D] = []
var homes: Array[Vector3] = []
var penned: Array[bool] = []
var burst: Array[float] = []
var wander: Array[Vector3] = []
var flee_speed := 2.8
var pen_r := 1.4
var ring: MeshInstance3D
var cool := 0.0
var got := 0
var _shown := 0
## Their pecking about is the same every time (a fair yard, a repeatable test).
var rng := RandomNumberGenerator.new()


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
	rng.seed = 7
	show_seconds = 7.0
	timeout = 30.0
	if pony != null:
		pony.set(&"scene_hold", true)
	var her: Vector3 = pony.global_position if pony != null else Vector3.ZERO
	toward = player.global_position - her
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.BACK
	var across := toward.cross(Vector3.UP)
	# The yard: open ground round the coop, the chickens never start inside a trunk.
	coop = open_spot(arena(8.0) - toward * 3.0, 1.8)
	door = on_ground(coop + toward * 1.6)
	_build_coop()
	ring = marker(door, Color(1.0, 0.85, 0.3))
	# One close by for his demo, three out in the yard for you.
	var spots := [door + toward * 2.6 - across * 0.4, door + toward * 4.5 - across * 3.5,
		door + toward * 5.0 + across * 1.5, door + toward * 3.0 - across * 6.0]
	for s: Vector3 in spots:
		var at := open_spot(s, 0.5)
		homes.append(at)
		chicks.append(_chicken(at))
		penned.append(false)
		burst.append(0.0)
		wander.append(Vector3.ZERO)
	pony_to(_behind(0, 1.4) + _side_of(0) * 2.5, 4.0)


func demo(delta: float, st: float) -> void:
	if _shown == 0 and st >= 1.6:
		_shown = 1
		pony_to(_behind(0, 1.2), 4.0)
	elif _shown == 1 and st >= 2.4:
		_shown = 2
		pony_to(door, 2.6)
	elif _shown == 2 and penned[0]:
		_shown = 3
		pony_act(&"rear")
		say("Easy there, gals!")
		pony_to(coop + toward * 1.5 - toward.cross(Vector3.UP) * 2.2, 3.0)
	_move_chicks(delta, pony.global_position if _shown < 3 else Vector3.INF)


func start_play() -> void:
	if not penned[0]:
		_pen(0)


func step(delta: float, _dist: float) -> void:
	cool = maxf(0.0, cool - delta)
	if pony != null and not pony.call("is_dashing"):
		pony_face(player.global_position)
	_move_chicks(delta, player.global_position)
	for i in range(1, chicks.size()):
		if penned[i]:
			continue
		if flat(chicks[i].global_position, coop) > YARD:
			# Run off the farm: she flutters back home.
			chicks[i].global_position = homes[i]
			burst[i] = 0.0
			pony_act(&"shake")
			fail()
			return


func can_act() -> bool:
	if not _set_up:
		return false
	return cool <= 0.0 and _nearest(3.5) >= 0


func act() -> void:
	cool = 0.5
	if player.has_method("play_once"):
		player.call("play_once", &"rear")
	sound(&"hoof_dirt", player.global_position)
	for i in chicks.size():
		if not penned[i] and flat(chicks[i].global_position, player.global_position) < 3.5:
			burst[i] = 0.5


func reset_round() -> void:
	pass


func make_easier() -> void:
	pen_r = 2.2
	ring.scale = Vector3(2.0, 1.0, 2.0)
	flee_speed = 2.2


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
	if phase != &"play":
		return {"to": player.global_position}
	var i := -1
	var bd := INF
	for k in range(1, chicks.size()):
		if not penned[k]:
			var d := flat(chicks[k].global_position, player.global_position)
			if d < bd:
				bd = d
				i = k
	if i < 0:
		return {}
	var c := chicks[i].global_position
	# Wrong: herd her away from the coop, off the farm.
	var goal := door if want_win else c + _flat(c - door) * 20.0
	return _herd(c, goal)


## Drive the chicken at `c` toward `goal`: get round behind her (never through her), then
## keep stepping into the spot behind her so she runs on ahead.
func _herd(c: Vector3, goal: Vector3) -> Dictionary:
	var p := player.global_position
	var dir := _flat(c - goal)
	var ang := _flat(p - c).dot(dir)
	var d := flat(p, c)
	if ang > 0.3:
		return {"to": c + dir * 1.0, "speed": 2.6 if d < 2.6 else 5.2, "look": goal if d < 2.6 else Vector3.INF}
	var side := dir.cross(Vector3.UP)
	if side.dot(p - c) < 0.0:
		side = -side
	return {"to": c + side * 3.2 + dir * 1.2}


# --- pieces ---------------------------------------------------------------------------

static func _flat(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.01 else Vector3.FORWARD


## The spot on the far side of chicken `i` from the coop door.
func _behind(i: int, d: float) -> Vector3:
	var c := chicks[i].global_position
	return on_ground(c + _flat(c - door) * d)


func _side_of(i: int) -> Vector3:
	return _flat(chicks[i].global_position - door).cross(Vector3.UP)


func _nearest(r: float) -> int:
	for i in chicks.size():
		if not penned[i] and flat(chicks[i].global_position, player.global_position) < r:
			return i
	return -1


## Every loose chicken: scurry off from the scarer, peck about otherwise.
func _move_chicks(delta: float, scarer: Vector3) -> void:
	for i in chicks.size():
		if penned[i]:
			continue
		var c := chicks[i]
		var v := Vector3.ZERO
		if scarer != Vector3.INF and flat(c.global_position, scarer) < FLEE_R:
			v = _flat(c.global_position - scarer) * flee_speed
		if burst[i] > 0.0:
			burst[i] -= delta
			v = _flat(c.global_position - scarer) * 5.0 if scarer != Vector3.INF else v
		if v == Vector3.ZERO:
			if rng.randf() < delta * 0.6:
				wander[i] = Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized() * 0.4
			v = wander[i]
		var p := c.global_position + v * delta
		c.global_position = on_ground(p)
		if v.length() > 0.05:
			c.look_at(c.global_position + v, Vector3.UP)
		# A little bob while she runs.
		c.get_child(0).position.y = 0.25 + absf(sin(t * 18.0)) * (0.06 if v.length() > 1.0 else 0.0)
		if flat(c.global_position, door) < pen_r:
			_pen(i)


func _pen(i: int) -> void:
	penned[i] = true
	var c := chicks[i]
	var inside := coop + Vector3(0, 0.1, 0) + toward.cross(Vector3.UP) * (float(i) - 1.5) * 0.35
	var tw := c.create_tween()
	tw.tween_property(c, "global_position", inside, 0.4)
	sound(&"pen_in", door)
	if i == 0:
		return
	got += 1
	if got >= NEED:
		win()
	else:
		pony_act(&"hop")


func _chicken(at: Vector3) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	root.scale = Vector3(1.6, 1.6, 1.6)
	var body := prop(&"sphere", Vector3(0.45, 0.4, 0.55), Color(0.98, 0.96, 0.9), Vector3.ZERO)
	body.reparent(root, false)
	body.position = Vector3(0, 0.25, 0)
	var head := prop(&"sphere", Vector3(0.24, 0.24, 0.24), Color(0.98, 0.96, 0.9), Vector3.ZERO)
	head.reparent(body, false)
	head.position = Vector3(0, 0.2, -0.24)
	var comb := prop(&"box", Vector3(0.04, 0.1, 0.14), Color(0.9, 0.1, 0.1), Vector3.ZERO)
	comb.reparent(head, false)
	comb.position = Vector3(0, 0.14, 0)
	var beak := prop(&"box", Vector3(0.07, 0.06, 0.1), Color(1.0, 0.7, 0.1), Vector3.ZERO)
	beak.reparent(head, false)
	beak.position = Vector3(0, 0, -0.14)
	return root


func _build_coop() -> void:
	var root := Node3D.new()
	add_child(root)
	root.global_position = coop
	root.basis = Basis.looking_at(-toward, Vector3.UP)
	var red := Color(0.75, 0.2, 0.15)
	var parts := [
		[Vector3(2.2, 1.3, 0.1), Vector3(0, 0.65, -0.95), red],
		[Vector3(0.1, 1.3, 2.0), Vector3(-1.05, 0.65, 0), red],
		[Vector3(0.1, 1.3, 2.0), Vector3(1.05, 0.65, 0), red],
		[Vector3(0.6, 1.3, 0.1), Vector3(-0.8, 0.65, 0.95), red],
		[Vector3(0.6, 1.3, 0.1), Vector3(0.8, 0.65, 0.95), red],
		[Vector3(2.5, 0.12, 2.4), Vector3(0, 1.4, 0), Color(0.45, 0.3, 0.2)],
		[Vector3(1.0, 0.1, 0.12), Vector3(0, 1.25, 0.95), Color.WHITE],
	]
	for p in parts:
		var m := prop(&"box", p[0], p[2], Vector3.ZERO)
		m.reparent(root, false)
		m.position = p[1]
