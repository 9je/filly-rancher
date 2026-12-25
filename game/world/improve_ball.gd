extends "res://world/improve.gd"
## A NICER VIEW (docs/IMPROVEMENTS.md): the west lawn, and the Mayor has lent you a crane. What hangs from it is
## the smiling sun, and it weighs two tons.
##   left / right   drive. The ball swings as you go and as you stop: that is all there is to it, and it is enough
##   E              let the chain go: down it comes
## The tool shed, the old water tower, and the bunnies' little house, which somepony has kindly stood up again.
## Every board of them is its own; what nothing holds up any longer comes down by itself.
## The bunnies hop out in good time. Afterwards they sit where their windows were.

const CrossRoads := preload("res://world/strays.gd")

## Where it all stands: along x -117, from the south lawn to the tunnel.
const LINE_X := -117.0
const FROM_Z := 7.0
## [model, how far along, half as wide as it is, which heap it leaves]
const TARGETS: Array = [[&"imp_shed", 13.5, 2.6, &"imp_heap_red"], [&"imp_tower", 25.0, 1.9, &"imp_heap_teal"], [&"imp_home", 38.4, 4.0, &"imp_heap_home"]]
const TIP := Vector2(6.45, 10.35)
const CHAIN := 7.7
const DROP := 9.1
const G := 27.0
const R := 1.08
const BREAKS := 2.8
const FAST := 5.2
const PULL := 8.5
const ENOUGH := 80.0
const FRONT := 2.1
## What is left of it when it gives up.
const LAST_BITS := 0.22

var crane_x := 0.0
var _v := 0.0
var _a := 0.0
var _w := 0.0
var _len := CHAIN
var _dropping := 0.0
var _drop_v := 0.0
var _frame := Transform3D.IDENTITY
var _crane: Node3D
var _ball: Node3D
var _links: MultiMesh
var _y := 0.0
var _stop := 0.0
var houses: Array[Dictionary] = []
var turn := 0
var broken := 0
var hits := 0
var _bunnies: Array[Node3D] = []
var _fled := false
var _engine: AudioStreamPlayer3D
var _chain_t := 0.0
var _was_a := 0.0
var _look := Vector3.ZERO
var _late := 0.0


func id() -> StringName:
	return &"ball"


func may() -> bool:
	return true


## Theirs is only here once it is theirs (world/strays.gd): till then there are two to knock down.
func _theirs() -> bool:
	var s := ranch.call("strays") as Node3D
	return s != null and bool(s.call("down"))


static func home_at() -> Transform3D:
	var f := frame()
	return Transform3D(f.basis, f * Vector3(float(TARGETS[2][1]), 0, 0))


func keys() -> String:
	return "%s %s  drive    %s  drop" % [key(&"move_left"), key(&"move_right"), key(&"interact")]


## Along the line, up from the lawn, and toward the ranch.
func _f(x: float, y: float, z := 0.0) -> Vector3:
	var p := _frame * Vector3(x, 0, z)
	return Vector3(p.x, _y + y, p.z)


static func frame() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(LINE_X, 0, FROM_Z))


func _lay() -> void:
	_frame = frame()
	_y = ground(LINE_X, FROM_Z - 14.0)
	crane_x = 0.0
	_v = 0.0
	_a = 0.0
	_w = 0.0
	_len = CHAIN
	_dropping = 0.0
	turn = 0
	broken = 0
	hits = 0
	_fled = false
	fov = 47.0
	houses.clear()
	var there := imp.call("left_of", &"sheds") as Node3D
	if there != null:
		there.visible = false
	clear([&"_strays", &"_cloud", &"_recital"], true)
	# (What is behind that house, for the last picture. Before its days the old station is not there yet: only for now.)
	var line := ranch.call("appleloosa") as Node3D if _theirs() else null
	if line != null and line.get("_halt") == null:
		line.call("_stand_halt")
		_halt_lent = not bool(line.call("is_open"))
	for e: Array in TARGETS:
		if e[0] != &"imp_home" or _theirs():
			houses.append(_house(e))
	_crane = prop(&"imp_crane", _f(0, 0), PI * 0.5)
	_ball = prop(&"imp_ball", _f(TIP.x, TIP.y - CHAIN), PI * 0.5)
	_links = MultiMesh.new()
	_links.transform_format = MultiMesh.TRANSFORM_3D
	var l := bright(GameProps.make(&"imp_link"))
	_links.mesh = (l.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	l.free()
	_links.instance_count = 20
	var ln := MultiMeshInstance3D.new()
	ln.multimesh = _links
	ln.material_override = GameProps.palette()
	ln.custom_aabb = AABB(Vector3(-200, -20, -80), Vector3(300, 60, 160))
	_set.add_child(ln)
	for k: Array in [[&"red", &"imp_bit_plank", Color("d83a3a")], [&"wood", &"imp_bit_plank", Color("c08a52")], [&"teal", &"imp_bit_plank", Color("63cfc0")],
			[&"cream", &"imp_bit_chunk", Color("fff0cf")], [&"straw", &"imp_bit_straw", Color("e2b765")], [&"drop", &"drop", Color("7fd0f5")]]:
		smash.call("kind", k[0], k[1], k[2])
	_engine = hum("engine", _crane, -9.0)
	she(g(_frame * Vector3(17.5, 0, -5.0)), _f(13, 0))
	_let_in_bunnies()
	_move(0.0)
	_camera(1.0)
	player.visible = false


func _house(e: Array) -> Dictionary:
	var at := g(_frame * Vector3(e[1], 0, 0))
	var n := prop(e[0], at, PI * 0.5)
	var bits: Array[Dictionary] = []
	for m: Node in n.find_children("B*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var b := (n.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		bits.append({"n": mi, "box": b, "at": b.get_center(), "need": int(String(mi.name).get_slice("_n", 1)) if "_n" in String(mi.name) else 1, "up": true, "on": []})
	hold(bits)
	return {"node": n, "x": float(e[1]), "half": float(e[2]), "bits": bits, "all": bits.size(), "down": false, "heap": e[3], "id": e[0]}


## Who stands on whom: anything a piece touches that begins lower than it does.
static func hold(bits: Array[Dictionary]) -> void:
	for i in bits.size():
		var a := (bits[i].box as AABB).grow(0.09)
		for j in bits.size():
			var b: AABB = bits[j].box
			if i != j and b.position.y < (bits[i].box as AABB).position.y - 0.12 and a.intersects(b):
				(bits[i].on as Array).append(j)


## The ones that have nothing under them any more.
static func loose(bits: Array[Dictionary]) -> Array[int]:
	var ok := {}
	var more := true
	for i in bits.size():
		if bits[i].up and (bits[i].box as AABB).position.y < 0.35:
			ok[i] = true
	while more:
		more = false
		for i in bits.size():
			if not bits[i].up or ok.has(i):
				continue
			var n := 0
			for j: int in bits[i].on:
				n += int(ok.has(j))
			if n >= int(bits[i].need):
				ok[i] = true
				more = true
	var out: Array[int] = []
	for i in bits.size():
		if bits[i].up and not ok.has(i):
			out.append(i)
	return out


# --- the crane -------------------------------------------------------------------------------------------------

func _ball_at() -> Vector2:
	return Vector2(crane_x + TIP.x + sin(_a) * _len, TIP.y - cos(_a) * _len)


func _step(dt: float) -> void:
	if _stop > 0.0:
		_stop -= dt
		return
	var want := side() * FAST
	var was := _v
	_v = move_toward(_v, want, (PULL if want != 0.0 else PULL * 1.1) * dt)
	crane_x += _v * dt
	var wall := 48.0
	if turn < houses.size():
		wall = float(houses[turn].x) - float(houses[turn].half) - FRONT
	if crane_x > wall:
		crane_x = wall
		_v = minf(_v, 0.0)
	elif crane_x < -3.0:
		crane_x = -3.0
		_v = maxf(_v, 0.0)
	var pull := (_v - was) / maxf(dt, 0.001)
	_w += (-(G / _len) * sin(_a) - (pull / _len) * cos(_a) - 0.10 * _w) * dt
	_a = clampf(_a + _w * dt, -1.25, 1.25)
	if absf(_a) >= 1.25:
		_w *= -0.2
	# The chain.
	if _dropping <= 0.0 and pressed(&"interact"):
		_dropping = 1.0
		_drop_v = 0.0
		snd("chain", _f(crane_x + TIP.x, TIP.y), 2.0)
	if _dropping > 0.0:
		var most := minf(DROP, (TIP.y - R * 0.9) / maxf(0.35, cos(_a)))
		if _drop_v >= 0.0 and _len < most:
			_drop_v += 46.0 * dt
			_len += _drop_v * dt
			if _len >= most:
				_len = most
				_ground_hit()
				_drop_v = -1.0
		else:
			_dropping -= dt * 0.8
			_len = lerpf(_len, CHAIN, 1.0 - exp(-dt * 3.2))
			if _dropping <= 0.0:
				_len = CHAIN
	# Through the bottom of its swing: you hear it.
	if signf(_a) != signf(_was_a) and absf(_w) > 0.35:
		snd("swing", _ball.global_position, -10.0 + minf(9.0, absf(_w) * 6.0), 0.8 + absf(_w) * 0.25)
	_was_a = _a
	_move(dt)
	_hit_things()
	_camera(dt)
	_watch(dt)


func _move(_dt: float) -> void:
	var b := _ball_at()
	_crane.global_position = _f(crane_x, 0.03 * sin(t * 30.0) * minf(1.0, absf(_v)))
	_crane.rotation.x = 0.0
	_crane.rotation.z = -0.012 * _v + 0.02 * sin(_a)
	_ball.global_position = _f(b.x, b.y)
	_ball.global_basis = _frame.basis * Basis(Vector3.BACK, _a)
	var top := _f(crane_x + TIP.x, TIP.y)
	var foot := _ball.global_position + _ball.global_basis.y * 1.45
	var n := _links.instance_count
	for i in n:
		var k := (i + 0.5) / n
		var bs := _frame.basis * Basis(Vector3.BACK, _a) * Basis(Vector3.UP, PI * 0.5 * (i % 2))
		_links.set_instance_transform(i, Transform3D(bs.scaled(Vector3(1, foot.distance_to(top) / n / 0.42, 1)), top.lerp(foot, k)))
	_engine.pitch_scale = 0.8 + 0.12 * absf(_v)


func _camera(dt: float) -> void:
	var b := _ball_at()
	var mid := crane_x + 6.6
	if turn < houses.size():
		mid = lerpf(mid, float(houses[turn].x), 0.42)
	var at := _f(lerpf(mid, b.x, 0.12), 4.9)
	_look = at if dt >= 1.0 else _look.lerp(at, 1.0 - exp(-dt * 3.0))
	_aim.global_position = _look
	_rig.global_position = _look + _frame.basis.z * 17.5 + Vector3(0, 1.3, 0)


func _ground_hit() -> void:
	var b := _ball_at()
	var hard := clampf(_drop_v / 14.0, 0.3, 1.0)
	snd("bong", _ball.global_position, 2.0, 0.9)
	smash.call("dust", _f(b.x, 0.1), 1.0)
	smash.call("burst", &"cream", _f(b.x, 0.3), 8, Vector3(0, 3, 0), 3.0, 0.7)
	kick(0.34 * hard)


# --- and what it meets -------------------------------------------------------------------------------------------

func _hit_things() -> void:
	if turn >= houses.size():
		return
	var h := houses[turn]
	var b := _ball_at()
	var y0: float = (h.node as Node3D).global_position.y - _y
	var p := Vector2(b.x - float(h.x), b.y - y0)
	# The way the ball goes, in the picture.
	var way := Vector2(cos(_a), sin(_a)) * _w * _len + Vector2(_v, -maxf(_drop_v, 0.0) if _dropping > 0.0 else 0.0)
	var speed := way.length()
	var got := 0
	var bits: Array[Dictionary] = h.bits
	for i in bits.size():
		if not bits[i].up:
			continue
		var box: AABB = bits[i].box
		var near := Vector2(clampf(p.x, box.position.x, box.end.x), clampf(p.y, box.position.y, box.end.y))
		if near.distance_to(p) > R:
			continue
		if speed < BREAKS:
			# Too slow: it only leans on it.
			if signf(p.x - near.x) != signf(way.x) and absf(_w) > 0.05:
				_w = -_w * 0.3
				_v *= 0.4
			continue
		_off(h, i, way, 1.0)
		got += 1
	if got == 0:
		return
	hits += 1
	var hard := clampf(speed / 9.0, 0.25, 1.0)
	_w *= pow(0.9, got)
	_stop = 0.028 + 0.035 * hard
	kick(0.16 + 0.42 * hard)
	var at := _ball.global_position + _frame.basis.z * 0.8
	snd("crack_%d" % (1 + randi() % 4), at, 1.0 + 4.0 * hard, 0.85 + 0.25 * randf())
	if got > 4:
		snd("crash", at, 1.0)
	smash.call("dust", at, 0.55 + 0.5 * hard)
	_bits_of(h, at, 6 + got * 2, way)
	_fall(h)


func _bits_of(h: Dictionary, at: Vector3, n: int, way: Vector2) -> void:
	var v := _frame.basis.x * way.x * 0.7 + Vector3(0, 2.0 + absf(way.y) * 0.3, 0) + _frame.basis.z * 1.5
	match h.id:
		&"imp_shed":
			smash.call("burst", &"red", at, n, v)
			smash.call("burst", &"straw", at + Vector3.UP, n / 2, v)
		&"imp_tower":
			smash.call("burst", &"teal", at, n, v)
			smash.call("burst", &"wood", at, n / 2, v)
		_:
			smash.call("burst", &"cream", at, n, v)
			smash.call("burst", &"wood", at, n / 2, v)
			smash.call("burst", &"straw", at + Vector3.UP, n / 2, v)


func _off(h: Dictionary, i: int, way: Vector2, k: float) -> void:
	var b: Dictionary = h.bits[i]
	b.up = false
	broken += 1
	var side_ := signf((b.at as Vector3).z + randf_range(-0.4, 0.4))
	var v := _frame.basis.x * way.x * randf_range(0.6, 1.15) * k + Vector3(0, way.y * 0.5 + randf_range(1.0, 4.0) * k, 0) + _frame.basis.z * side_ * randf_range(0.4, 2.6)
	smash.call("chuck", b.n, v, Vector3(randf_range(-3, 3), randf_range(-3, 3), -way.x * 0.5) * k)
	# The tank had water in it.
	if h.id == &"imp_tower" and (b.at as Vector3).y > 4.0 and (b.at as Vector3).y < 6.0 and not h.has("wet"):
		h["wet"] = true
		var at: Vector3 = (h.node as Node3D).global_position + Vector3(0, 4.6, 0)
		snd("splash", at, 4.0)
		smash.call("burst", &"drop", at, 40, v * 0.4, 4.5, 1.5, 1.0)
		after(0.35, func() -> void: smash.call("burst", &"drop", at - Vector3(0, 1, 0), 30, Vector3.ZERO, 5.0, 1.2, 1.2))


func _fall(h: Dictionary) -> void:
	var n := 0
	for i in loose(h.bits):
		_off(h, i, Vector2(randf_range(-0.8, 0.8), 0.0), 0.25)
		n += 1
	if n > 5:
		var at: Vector3 = (h.node as Node3D).global_position + Vector3(0, 1.5, 0)
		snd("crash", at, 2.0, 0.9 + randf() * 0.2)
		smash.call("dust", at, 1.7)
		kick(0.4)
	var up := (h.bits as Array).filter(func(b: Dictionary) -> bool: return b.up).size()
	if up > 0 and up <= int(h.all) * LAST_BITS:
		for i in (h.bits as Array).size():
			if h.bits[i].up:
				_off(h, i, Vector2(randf_range(-1.5, 1.5), 1.0), 0.4)
		up = 0
	if up == 0 and not h.down:
		_down(h)


func _down(h: Dictionary) -> void:
	h.down = true
	turn += 1
	var at: Vector3 = (h.node as Node3D).global_position
	smash.call("dust", at + Vector3(0, 0.4, 0), 2.0)
	snd("crash", at, 3.0, 0.8)
	snd("claps" if turn == houses.size() else "clap", mayor.global_position, 2.0)
	var heap := prop(h.heap, at, 0.4 + turn)
	heap.scale = Vector3(1, 0.05, 1)
	var tw := heap.create_tween()
	tw.tween_property(heap, "scale", Vector3.ONE * (1.15 if h.id == &"imp_home" else 1.0), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	calls(["Oh, well swung!", "Watch the puddle!", "So much SKY!"][turn - 1], 2.2)
	if turn < houses.size():
		var to := g(_frame * Vector3(float(houses[turn].x) - 7.0, 0, -5.0))
		mayor.create_tween().tween_property(mayor, "global_position", to, 3.0)
		after(3.1, func() -> void: turn_her(_f(float(houses[mini(turn, houses.size() - 1)].x), 0)))
	else:
		well = clampf(1.0 - (t - 35.0) / 50.0, 0.0, 1.0)
		after(2.4, func() -> void: done_ = true)


## Her egg timer: what you have not done by now does itself.
func _watch(_dt: float) -> void:
	if turn < houses.size() and String(houses[turn].id) == "imp_home" and not _fled and crane_x > float(houses[turn].x) - 13.5:
		_flee()
	_late -= _dt
	if t > ENOUGH and turn < houses.size() and _late <= 0.0:
		_late = 3.0
		var h := houses[turn]
		for i in (h.bits as Array).size():
			if h.bits[i].up:
				_off(h, i, Vector2(randf_range(1.0, 4.0), 1.0), 0.6)
		_fall(h)


# --- the bunnies ---------------------------------------------------------------------------------------------------

const SILLS: Array[Vector3] = [Vector3(-2.32, 1.56, 0.12), Vector3(2.32, 1.56, 0.12), Vector3(-1.95, 0.0, 0.9), Vector3(1.9, 0.0, 0.9), Vector3(0.5, 0.0, 1.0)]


func _let_in_bunnies() -> void:
	_bunnies.clear()
	if not _theirs():
		return
	var home: Node3D = houses[-1].node
	for i in SILLS.size():
		var b := CrossRoads._bunny([CrossRoads.LOOSE[0][0], CrossRoads.LOOSE[1][0], CrossRoads.LOOSE[2][0], CrossRoads.FIRST_FUR, CrossRoads.LOOSE[1][0]][i], 1.15 if i == 0 else 1.4)
		_set.add_child(b)
		b.global_position = home.global_transform * SILLS[i]
		b.global_rotation = Vector3(0, PI * 0.5 + PI + 0.3 * sin(i * 2.0), 0)
		_bunnies.append(b)
	CrossRoads._wear_tag(_bunnies[0])


## One after another, and not in any hurry.
func _flee() -> void:
	_fled = true
	snd("horn", _crane.global_position, 0.0)
	for i in _bunnies.size():
		var b := _bunnies[i]
		_hop(b, g(_frame * Vector3(float(houses[-1].x) - 3.0 + 1.5 * i, 0, 6.5)), 3, 0.25 * i)


func _hop(b: Node3D, to: Vector3, hops: int, wait := 0.0) -> Tween:
	var from := b.global_position
	var d := to - from
	var tw := b.create_tween()
	tw.tween_interval(maxf(wait, 0.01))
	tw.tween_callback(func() -> void: b.global_rotation = Vector3(0, atan2(-d.x, -d.z), 0))
	for k in hops:
		var a := from.lerp(to, float(k) / hops)
		var c := from.lerp(to, float(k + 1) / hops)
		a.y = from.y if k == 0 else ground(a.x, a.z)
		c.y = ground(c.x, c.z)
		tw.tween_method(func(u: float) -> void: b.global_position = a.lerp(c, u) + Vector3(0, 3.2 * u * (1.0 - u), 0), 0.0, 1.0, 0.36)
	return tw


func _hello() -> Array:
	var out: Array = [
		{"from": _f(-7.5, 3.0, 9.0), "to": _f(-5.0, 3.6, 8.5), "look": _f(4.0, 4.8), "look_to": _f(5.5, 3.6), "time": 3.4, "fov": 50.0,
			"call": func() -> void:
				snd("horn", _crane.global_position, 0.0)
				says("It's a bit cluttered over here.", 0.6)},
		{"from": _f(33.0, 2.2, 8.5), "to": _f(35.5, 2.0, 7.0), "look": _f(38.2, 2.2), "time": 2.6, "fov": 44.0},
	]
	return out if _theirs() else out.slice(0, 1)


## Where their windows were.
func _bye() -> Array:
	if not _theirs():
		return [{"from": _f(19.0, 6.0, 15.0), "to": _f(19.0, 4.6, 12.0), "look": _f(19.0, 1.4), "time": 3.4, "fov": 50.0,
			"call": func() -> void: says("There. Now you can see the hill.", 0.5)}]
	var home: Transform3D = (houses[-1].node as Node3D).global_transform
	return [
		# Over what was their house, to what stood behind it: the line, the hole in the hill, and here it comes.
		{"from": _f(20.0, 5.8, 8.0), "to": _f(23.0, 4.8, 7.6), "look": _f(47.0, 2.2, 1.0), "look_to": _f(47.0, 2.6, 5.0), "time": 5.6, "fov": 48.0, "as_framed": true, "sets": false, "dof_amount": 0.0,
			"call": func() -> void:
				_train_comes()
				# The five of them have the best seats. (Where they had run to they stood one behind the other: a pole of bunnies.)
				for i in _bunnies.size():
					if not is_instance_valid(_bunnies[i]):
						continue
					_bunnies[i].global_position = g(_frame * Vector3(36.6, 0, 5.6 + 1.25 * i))
					_bunnies[i].global_rotation = Vector3.ZERO
				for b in _bunnies:
					if is_instance_valid(b):
						b.global_position = g(b.global_position * Vector3(1, 0, 1))
				says("There. Now you can see the train.", 0.5)},
		{"from": home * Vector3(-0.4, 1.5, 6.8), "to": home * Vector3(-0.2, 1.1, 5.4), "look": home * Vector3(0.0, 0.7, 0.6), "time": 6.0, "fov": 40.0,
			"call": func() -> void:
				for i in _bunnies.size():
					var to := seat(home, i)
					var b := _bunnies[i]
					b.global_position = g(home * Vector3(3.4 + 0.7 * i, 0, 4.0) * Vector3(1, 0, 1))
					_hop(b, to, 4, 0.35 * i).tween_callback(func() -> void: b.global_rotation = Vector3(0, PI * 1.5, 0))},
	]


## The real one (world/appleloosa.gd), out of its tunnel and by. _strike() puts it back where it was.
var _train_was: Array = []
var _halt_lent := false
func _train_comes() -> void:
	var line := ranch.call("appleloosa") as Node3D
	var train := line.get("train") as Node3D if line != null else null
	if train == null:
		return
	_train_was = [train, train.global_transform, train.visible]
	var hole: float = line.get("PORTAL_X")
	train.visible = true
	train.global_transform = Transform3D(Basis.IDENTITY, Vector3(hole - 17.0, line.get("RAIL_Y"), line.get("RAIL_Z")))
	Cinematic.cue(self).tween_property(train, "global_position:x", hole + 22.0, 5.4)
	(line.get("story") as Object).call("snd", "whistle", Vector3(hole, 6.0, line.get("RAIL_Z")), -4.0, 30.0, 1.0)


## Their old places, by the rubble: the same gaps between them.
static func seat(home: Transform3D, i: int) -> Vector3:
	return home * (Vector3(SILLS[i].x, 0.12, 2.3) if i < SILLS.size() else Vector3(-3.4 + 0.9 * i, 0.0, 3.4))


func _strike() -> void:
	if not _train_was.is_empty() and is_instance_valid(_train_was[0]):
		(_train_was[0] as Node3D).global_transform = _train_was[1]
		(_train_was[0] as Node3D).visible = _train_was[2]
	_train_was.clear()
	if _halt_lent:
		_halt_lent = false
		var line := ranch.call("appleloosa") as Node3D
		(line.get("_halt") as Node3D).queue_free()
		line.set("_halt", null)
	houses.clear()
	_bunnies.clear()
	clear([], false)
	var there := imp.call("left_of", &"sheds") as Node3D
	if there != null:
		there.visible = not done_


func _back() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.3), g(_frame * Vector3(30.0, 0.0, 9.0)) + Vector3(0, 0.1, 0)) if done_ else _at


# --- for good -------------------------------------------------------------------------------------------------------

## The sheds, before. They have always been there (improvements.gd stands them for everypony).
func sheds(on: Node3D) -> void:
	for i in 2:
		var at := g(frame() * Vector3(TARGETS[i][1], 0, 0))
		# (In one piece each: sixty boards, and nothing knocks these ones apart.)
		var shed := prop(TARGETS[i][0], at, PI * 0.5, 1.0, on)
		var boards := shed.find_children("*", "MeshInstance3D", true, false)
		var whole := preload("res://systems/one_piece.gd").join(boards, shed)
		if whole != null:
			for b: Variant in boards:
				if is_instance_valid(b):
					b.free()
			shed.add_child(whole)
		if i == 0:
			solid(on, at, Vector3(3.3, 4.0, 4.8))
			continue
		# You can walk under the tower.
		for k in 4:
			solid(on, at + Vector3(1.2 if k % 2 else -1.2, 0, 1.4 if k > 1 else -1.4), Vector3(0.35, 3.6, 0.35))


## The heaps, and the crane where it stopped, still smiling. (The bunnies' house is strays.gd's.)
func left(on: Node3D) -> void:
	var f := frame()
	for i in 2:
		var at := g(f * Vector3(TARGETS[i][1], 0, 0))
		prop(TARGETS[i][3], at, 0.4 + i + 1, 1.0, on)
		solid(on, at, Vector3(2.0, 0.5, 2.0), 0.5)
	var c := g(f * Vector3(30.5, 0, -1.6))
	prop(&"imp_crane", c, PI * 0.5 - 0.35, 1.0, on)
	solid(on, c, Vector3(2.8, 3.6, 3.8), -0.35)
	var hook := Basis(Vector3.UP, PI * 0.5 - 0.35) * Vector3(TIP.x, 0, 0) + c
	var ball := prop(&"imp_ball", Vector3(hook.x, ground(hook.x, hook.z) + 1.0, hook.z), PI * 0.5, 1.0, on)
	ball.rotation = Vector3(-0.12, PI * 0.5, 0.2)
	solid(on, Vector3(hook.x, ground(hook.x, hook.z), hook.z), Vector3(1.7, 1.9, 1.7))
	var top := Vector3(hook.x, c.y + TIP.y, hook.z)
	var foot := ball.global_position + Vector3(0, 1.4, 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var l := bright(GameProps.make(&"imp_link"))
	mm.mesh = (l.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	l.free()
	mm.instance_count = 18
	for i in 18:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI * 0.5 * (i % 2)), top.lerp(foot, (i + 0.5) / 18.0)))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = GameProps.palette()
	on.add_child(n)


## For a look at it afterwards: from, at.
func views() -> Array:
	var f := frame()
	return [[g(f * Vector3(22.0, 0, 17.0)) + Vector3(0, 4.0, 0), g(f * Vector3(24.0, 0, 0)) + Vector3(0, 3.0, 0)],
		[g(f * Vector3(38.0, 0, 10.0)) + Vector3(0, 2.0, 0), g(f * Vector3(38.4, 0, 1.0)) + Vector3(0, 0.8, 0)]]
