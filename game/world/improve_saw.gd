extends "res://world/improve.gd"
## MORE LIGHT (docs/IMPROVEMENTS.md): the Everfree side of the stream, by Fluttershy's, and you drive the
## Super Speedy Cider Squeezy 6000 (season 2), which the Mayor has of two brothers.
##   up / down, left / right   drive
## Its hose takes whatever is before it: trees, bushes, boulders. A tree falls away from you, and what it falls on
## falls too; then up the hose with it. Owlowiscious rides along on the pipe, and looks at you.
##
## The trees are the map's own (rnl_world.gd's MultiMeshes): one that is eaten is drawn no more, its trunk is no
## wall any more, and there is a stump, and on the stump there is a tag.

## Where it may drive, and what in there it has come for.
const YARD := Rect2(63.6, 32.5, 12.6, 33.5)
## Fluttershy's garden is hers.
const HERS := Rect2(69.4, 28.0, 20.0, 17.0)
const START := Vector2(66.2, 44.2)
const FAST := 4.6
const TURN := 2.1
const BITE := 1.55
const FALLS := 7.5
const ENOUGH := 100.0

var at := Vector2.ZERO
var yaw := 0.0
var trees: Array[Dictionary] = []
var bits: Array[Dictionary] = []
var eaten := 0
var _v := 0.0
var _machine: Node3D
var _hose: Node3D
var _fly: Node3D
var _wheel_f: Node3D
var _wheel_b: Node3D
var _puff := 0.0
var _owl: Node3D
var _hum: AudioStreamPlayer3D
var _full := 0.0
var _chew := 0.0
var _falling: Array[Dictionary] = []
var _birds: Array = []
var _cam := Vector3.ZERO
var _last: Dictionary = {}
var _gone: Array = []
var _piles := 0


func id() -> StringName:
	return &"saw"


func may() -> bool:
	return true


func keys() -> String:
	return "%s %s %s %s  drive. Eat the trees" % [key(&"move_forward"), key(&"move_left"), key(&"move_back"), key(&"move_right")]


# --- what stands there -----------------------------------------------------------------------------------------

const FOOD: Array[String] = ["tree", "bush", "boulder", "everfree_plant"]
const NOT: Array[String] = ["stump", "pebbles", "fence"]


## Everything it could eat: [the MultiMesh, which, where, how big]. (With no picture there is nothing in them:
## then the trunks alone.)
func _find() -> void:
	trees.clear()
	bits.clear()
	var rnl := ranch.get("rnl_world") as Node3D
	if rnl == null:
		return
	var props := rnl.get_node_or_null(^"Props")
	var near := YARD.grow(2.5)
	var sizes := {}
	if props != null and DisplayServer.get_name() != "headless":
		for n: Node in props.get_children():
			var m := n as MultiMeshInstance3D
			if m == null or m.multimesh == null or not _food(String(m.name)):
				continue
			var tree := String(m.name).to_lower().contains("tree")
			var box := m.multimesh.mesh.get_aabb()
			for i in m.multimesh.instance_count:
				var x := m.multimesh.get_instance_transform(i)
				if not near.has_point(Vector2(x.origin.x, x.origin.z)) or x.basis.get_scale().x < 0.001:
					continue
				var b: AABB = x * box
				if b.size.x > 14.0 or b.size.y < 0.3:
					continue
				var c := b.get_center()
				var e := {"m": m, "i": i, "x": x, "at": Vector2(c.x, c.z), "high": b.size.y, "wide": maxf(b.size.x, b.size.z), "up": true}
				if tree:
					var spot: Vector3 = rnl.call("tree_near", x.origin, 6.0)
					if spot != Vector3.INF:
						e["at"] = Vector2(spot.x, spot.z)
					trees.append(e)
				else:
					bits.append(e)
			sizes[m] = true
	else:
		for t0: Vector3 in rnl.get("tree_spots"):
			if near.has_point(Vector2(t0.x, t0.z)):
				trees.append({"m": null, "i": 0, "x": Transform3D(Basis.IDENTITY, t0), "at": Vector2(t0.x, t0.z), "high": 6.0, "wide": 6.0, "up": true})
	trees = trees.filter(func(e: Dictionary) -> bool: return may_go(e["at"], 1.0))


static func _food(called: String) -> bool:
	var k := called.to_lower()
	return FOOD.any(func(f: String) -> bool: return k.contains(f)) and not NOT.any(func(f: String) -> bool: return k.contains(f))


## On the grass on this side, and not in her garden.
static func may_go(p: Vector2, slack := 0.0) -> bool:
	return YARD.grow(slack).has_point(p) and not HERS.grow(-slack).has_point(p)


func _hide(e: Dictionary) -> void:
	if e.m != null and is_instance_valid(e.m):
		(e.m as MultiMeshInstance3D).multimesh.set_instance_transform(e.i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(e.at.x, -40, e.at.y)))


func _unhide(e: Dictionary) -> void:
	if e.m != null and is_instance_valid(e.m):
		(e.m as MultiMeshInstance3D).multimesh.set_instance_transform(e.i, e.x)


## The same thing, by itself, to be thrown about.
func _loose(e: Dictionary) -> Node3D:
	var n := Node3D.new()
	_set.add_child(n)
	n.global_position = Vector3(e.at.x, ground(e.at.x, e.at.y), e.at.y)
	if e.m != null and is_instance_valid(e.m):
		var from := e.m as MultiMeshInstance3D
		var mi := MeshInstance3D.new()
		mi.mesh = from.multimesh.mesh
		mi.material_override = from.material_override
		n.add_child(mi)
		mi.global_transform = e.x
	return n


# --- the drive ---------------------------------------------------------------------------------------------------

func _lay() -> void:
	_find()
	at = START
	yaw = PI
	_v = 0.0
	eaten = 0
	_full = 0.0
	_chew = 0.0
	_piles = 0
	_gone.clear()
	_falling.clear()
	_birds.clear()
	_last = {}
	fov = 58.0
	_machine = prop(&"imp_squeezy", g(Vector3(at.x, 0, at.y)), yaw)
	_hose = _machine.find_child("Hose", true, false) as Node3D
	_fly = _machine.find_child("Fly", true, false) as Node3D
	_wheel_f = _machine.find_child("WheelF", true, false) as Node3D
	_wheel_b = _machine.find_child("WheelB", true, false) as Node3D
	_puff = 0.0
	_owl = GameProps.make(&"imp_owl")
	_machine.add_child(_owl)
	_owl.position = Vector3(0.66, 3.2, 1.5)
	_hum = hum("saw", _machine, -14.0)
	for k: Array in [[&"wood", &"imp_bit_plank", Color("c9965c")], [&"leaf", &"imp_bit_chunk", Color("3fae6a")], [&"purple", &"imp_bit_chunk", Color("6a4bb8")], [&"stone", &"imp_bit_chunk", Color("b7bcc6")]]:
		smash.call("kind", k[0], k[1], k[2], 56)
	she(g(Vector3(71.4, 0, 43.4)), g(Vector3(START.x, 0, START.y + 6)))
	player.visible = true
	_place(0.0)
	_camera(1.0)


func _hello() -> Array:
	var c := g(Vector3(at.x, 0, at.y))
	return [
		{"from": c + Vector3(-1.5, 1.7, 6.6), "to": c + Vector3(-1.1, 1.9, 5.5), "look": c + Vector3(0, 1.95, 0), "time": 3.4, "fov": 46.0,
			"call": func() -> void:
				_lens_clear(c, c + Vector3(-1.5, 1.7, 6.6))
				snd("horn", c, 0.0)
				says("It's so gloomy out here.", 0.6)},
	]


## The forest hung its leaves in that picture: what is between the lens and the machine is gone till you drive.
var _aside: Array[Dictionary] = []
func _lens_clear(a: Vector3, b: Vector3) -> void:
	var rnl := ranch.get("rnl_world") as Node3D
	var props := rnl.get_node_or_null(^"Props") if rnl != null else null
	if props == null or DisplayServer.get_name() == "headless":
		return
	var room := AABB(a, Vector3.ZERO).expand(b).grow(1.6)
	for n: Node in props.get_children():
		var m := n as MultiMeshInstance3D
		if m == null or m.multimesh == null or not String(m.name).to_lower().contains("tree"):
			continue
		var box := m.multimesh.mesh.get_aabb()
		for i in m.multimesh.instance_count:
			var x := m.multimesh.get_instance_transform(i)
			if x.basis.get_scale().x > 0.001 and (m.global_transform * x * box).intersects(room):
				_aside.append({"m": m, "i": i, "x": x, "at": Vector2(x.origin.x, x.origin.z)})
				_hide(_aside.back())


func _lens_back() -> void:
	for e in _aside:
		_unhide(e)
	_aside.clear()


func _step(dt: float) -> void:
	if not _aside.is_empty():
		_lens_back()
	var go := Input.get_axis(&"move_back", &"move_forward")
	var turn := side()
	# With its mouth full it is slower, and will not be hurried.
	_full = maxf(0.0, _full - dt * 0.9)
	var top := FAST * (1.0 - 0.55 * minf(1.0, _full)) * (1.0 if go >= 0.0 else 0.5)
	_v = move_toward(_v, go * top, dt * 9.0)
	yaw -= turn * TURN * dt * (0.55 + 0.45 * minf(1.0, absf(_v) / 2.0)) * (1.0 if _v >= -0.1 else -1.0)
	var to := at + Vector2(-sin(yaw), -cos(yaw)) * _v * dt
	for tryit: Vector2 in [to, Vector2(to.x, at.y), Vector2(at.x, to.y)]:
		if may_go(tryit) and not Wade.wet_at(tryit.x, tryit.y):
			at = tryit
			break
	_chew = maxf(0.0, _chew - dt)
	_eat()
	_topple(dt)
	_place(dt)
	_camera(dt)
	if eaten >= trees.size() and _falling.is_empty() and _chew <= 0.0:
		well = clampf(1.0 - (t - 40.0) / 50.0, 0.0, 1.0)
		snd("claps", mayor.global_position, 4.0)
		after(1.2, func() -> void: done_ = true)
		_chew = 99.0
	elif t > ENOUGH and eaten < trees.size() and int(t * 60.0) % 50 == 0:
		# The rest of it is rotten anyway.
		for e in trees:
			if e.up:
				_fell(e, Vector2(-sin(yaw), -cos(yaw)))
				break


func _mouth() -> Vector2:
	return at + Vector2(-sin(yaw), -cos(yaw)) * 1.9


func _eat() -> void:
	var m := _mouth()
	for e in trees:
		if e.up and m.distance_to(e.at) < BITE:
			_fell(e, Vector2(-sin(yaw), -cos(yaw)))
			_full = 1.0
			_chew = 0.7
			_v *= 0.35
	for e in bits:
		if e.up and m.distance_to(e.at) < BITE + minf(1.0, float(e.wide) * 0.2):
			e.up = false
			_hide(e)
			_gone.append(e.at)
			_full = maxf(_full, 0.45)
			_chew = maxf(_chew, 0.35)
			var stone := String((e.m as Node).name).contains("boulder")
			var p := g(Vector3(m.x, 0.8, m.y))
			snd("chomp_%d" % (1 + randi() % 3), p, 0.0, 0.8 if stone else 1.2)
			_spit(&"stone" if stone else &"leaf", 14)
			kick(0.14 if stone else 0.06)


## Out of the shorter stack.
func _spit(what: StringName, n: int) -> void:
	var back := Vector3(sin(yaw), 0, cos(yaw))
	var pipe := _machine.global_transform * Vector3(-0.32, 3.4, 1.75)
	smash.call("burst", what, pipe, n, back * 5.0 + Vector3(0, 4.0, 0), 1.6, 0.85, 0.15)


## It goes over, `way` first.
func _fell(e: Dictionary, way: Vector2) -> void:
	if not e.up:
		return
	e.up = false
	eaten += 1
	_last = e
	var n := _loose(e)
	_hide(e)
	_falling.append({"n": n, "way": way.normalized(), "a": 0.02, "w": 0.35, "e": e, "hit": false, "t": 0.0})
	var p := g(Vector3(e.at.x, 0.6, e.at.y))
	snd("chomp_%d" % (1 + eaten % 3), p, 3.0)
	snd("lean", p, 0.0, 0.9 + randf() * 0.2)
	_spit(&"wood", 12)
	smash.call("dust", p, 0.7)
	kick(0.22)
	# (One thing a frame or so.)
	var nth := eaten
	after(0.06, func() -> void: _stump(_set, e.at, nth))
	after(0.14, func() -> void: _birds_off(p + Vector3(0, 4, 0)))
	match eaten:
		1:
			# (After the race, world/cider_race.gd, she had what was left of it for nothing.)
			calls("Two brothers sold it to me!" if not bool((ranch.call("get_story") as Object).call("has_flag", "cider_done")) else "Good as new! The sun came with it.", 2.8)
		3:
			calls("Let there be light!", 1.8)
		5:
			calls("Mind the owl. Or don't.", 2.0)
			after(1.4, func() -> void:
				if is_instance_valid(_owl):
					BarkScript.pop(_owl, "Who?", 1.4))
		7:
			calls("I can see my HOUSE!", 1.8)


func _birds_off(p: Vector3) -> void:
	if DisplayServer.get_name() == "headless" or eaten % 2 == 0:
		return
	preload("res://encounters/critters.gd").burst_birds(_set, p, Vector3(randf_range(-1, 1), 0.6, randf_range(-1, 1)), 4)


func _topple(dt: float) -> void:
	for i in range(_falling.size() - 1, -1, -1):
		var f := _falling[i]
		var n: Node3D = f.n
		if not is_instance_valid(n):
			_falling.remove_at(i)
			continue
		f.t += dt
		var e: Dictionary = f.e
		if not f.hit:
			f.w += sin(float(f.a)) * 7.0 * dt + 0.35 * dt
			f.a = minf(float(f.a) + float(f.w) * dt, 1.45)
			var way := Vector3(f.way.x, 0, f.way.y)
			n.basis = Basis(Vector3.UP.cross(way).normalized(), float(f.a))
			if float(f.a) > 0.85 and not f.has("next"):
				f["next"] = true
				_knock_on(e, f.way)
			if float(f.a) >= 1.45:
				f.hit = true
				f.t = 0.0
				var tip := g(Vector3(e.at.x + f.way.x * e.high * 0.6, 0.4, e.at.y + f.way.y * e.high * 0.6))
				snd("crash", tip, 3.0, 0.85 + randf() * 0.2)
				kick(0.46)
				smash.call("dust", tip, 2.0)
				smash.call("burst", &"purple" if "multicolor" in _name(e) else &"leaf", tip, 24, Vector3(0, 3, 0), 4.5, 1.1, 1.6)
				smash.call("burst", &"wood", tip, 8, Vector3(0, 3, 0), 3.0, 1.0, 1.0)
		elif float(f.t) > 0.5:
			# And up the hose with it, foot first.
			var k := clampf((float(f.t) - 0.5) / 0.7, 0.0, 1.0)
			n.scale = Vector3.ONE * maxf(0.02, 1.0 - k)
			n.global_position = n.global_position.lerp(_machine.global_transform * Vector3(0, 1.05, -2.2), k * 0.3)
			if k > 0.0 and not f.has("in"):
				f["in"] = true
				snd("gulp", n.global_position, 2.0, 0.9 + randf() * 0.2)
			_chew = maxf(_chew, 0.2)
			if k >= 1.0:
				_spit(&"wood", 16)
				_planks()
				n.queue_free()
				_falling.remove_at(i)


static func _name(e: Dictionary) -> String:
	return String((e.m as Node).name) if e.m != null and is_instance_valid(e.m) else ""


## What it falls on.
func _knock_on(e: Dictionary, way: Vector2) -> void:
	for o in trees:
		if not o.up:
			continue
		var d: Vector2 = (o.at as Vector2) - (e.at as Vector2)
		if d.length() < FALLS and absf(way.normalized().angle_to(d)) < 0.5:
			_fell(o, d)
			if _piles < 9:
				calls("Oh, TWO!", 1.4)


## Every second one makes a neat pile, by the way it came.
func _planks() -> void:
	_piles += 1
	if _piles > 3:
		return
	var p := prop(&"imp_planks", _pile_at(_piles - 1), 0.3 * _piles)
	p.scale = Vector3.ONE * 0.05
	p.create_tween().tween_property(p, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _pile_at(i: int) -> Vector3:
	return g(Vector3(68.6 - 0.2 * i, 0, 42.0 + 1.7 * i))


## `n` picks how it is turned. The tag faces the way you came.
func _stump(on: Node3D, where: Vector2, n: int) -> void:
	var s := prop(&"imp_stump", g(Vector3(where.x, 0, where.y)), n * 1.3, 1.5, on)
	var tag := GameProps.make(&"imp_stump_tag")
	on.add_child(tag)
	tag.global_position = s.global_position + Vector3(0, 0.62, -0.60)
	tag.rotation = Vector3(0.12, PI, 0.1 * sin(n * 2.0))
	tag.scale = Vector3.ONE * 1.4


func _place(dt: float) -> void:
	var y := ground(at.x, at.y)
	var f := Vector2(-sin(yaw), -cos(yaw))
	var nose := ground(at.x + f.x * 1.4, at.y + f.y * 1.4)
	var tail := ground(at.x - f.x * 1.4, at.y - f.y * 1.4)
	var shake := 0.03 * sin(t * 34.0) * (0.3 + minf(1.0, _chew * 3.0))
	_machine.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, atan2(nose - tail, 2.8) + shake * 0.5), Vector3(at.x, maxf(y, (nose + tail) * 0.5) + shake, at.y))
	# The hose sniffs about; with something in it, it bucks and swells.
	var gulp := float(_chew > 0.0)
	_hose.rotation.x = lerpf(0.04 * sin(t * 2.3), 0.12 + 0.1 * sin(t * 17.0), gulp)
	var fat := 1.0 + 0.07 * gulp * sin(t * 26.0)
	_hose.scale = Vector3(fat, fat, 1.0)
	_fly.rotation.x -= dt * (5.0 + 9.0 * gulp)
	_wheel_f.rotation.x -= _v * dt / 0.6
	_wheel_b.rotation.x -= _v * dt / 0.34
	# Smoke, out of the tall stack.
	_puff -= dt * (1.0 + 1.5 * gulp)
	if _puff <= 0.0 and dt > 0.0:
		_puff = 0.8
		smash.call("dust", _machine.global_transform * Vector3(-0.6, 3.85, 1.25), 0.26, Color(0.34, 0.34, 0.38))
	# It does not look where it is going. It looks at you.
	_owl.rotation.y = lerp_angle(_owl.rotation.y, 0.35 * sin(t * 0.5), minf(1.0, dt * 2.0))
	_hum.pitch_scale = 0.8 + 0.1 * absf(_v) + 0.25 * float(_chew > 0.0)
	var seat := _machine.global_transform * Vector3(0, 1.52, -0.05)
	player.global_position = seat
	player.velocity = Vector3.ZERO
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.global_rotation = Vector3(0, yaw, 0)
	var an: AnimationPlayer = player.call("get_animation_player") if player.has_method("get_animation_player") else null
	if an != null and an.has_animation(&"sit") and an.current_animation != &"sit":
		an.play(&"sit", 0.0)


func _camera(dt: float) -> void:
	var f := Vector3(-sin(yaw), 0, -cos(yaw))
	var c := _machine.global_position
	var want := c - f * 8.2 + Vector3(0, 4.1, 0)
	_cam = want if dt >= 1.0 else _cam.lerp(want, 1.0 - exp(-dt * 3.2))
	_cam.y = maxf(_cam.y, ground(_cam.x, _cam.z) + 1.6)
	_rig.global_position = _cam
	_aim.global_position = c + f * 4.0 + Vector3(0, 1.7, 0)


## The last one had a swing on it.
func _bye() -> Array:
	var e: Vector2 = _last.get("at", START)
	var p := g(Vector3(e.x, 0, e.y))
	var mid := g(Vector3(67.5, 0, 52.0))
	var sw := prop(&"imp_swing", p + Vector3(1.25, 0.12, -0.35), 0.5)
	sw.rotation = Vector3(-PI * 0.5, 0.6, 0)
	var card := _drawing(_set, p)
	card.visible = true
	return [
		{"from": mid + Vector3(-1.5, 9.0, -15.0), "to": mid + Vector3(-1.0, 7.0, -12.0), "look": mid, "time": 4.0, "fov": 55.0,
			"call": func() -> void: says("Doesn't that let the light in!", 0.6)},
		{"from": p + Vector3(0.8, 2.4, -3.0), "to": p + Vector3(0.5, 2.05, -2.0), "look": p + Vector3(0.35, 0.45, 0), "time": 5.0, "fov": 40.0,
			"call": func() -> void:
				_machine.visible = false
				player.visible = false},
	]


## Somepony small had drawn it, and pinned it to the trunk. A tree, and a swing, and her.
func _drawing(on: Node3D, stump: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.62, 0.62)
	m.mesh = q
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	s.albedo_texture = load("res://assets/textures/improve/my_tree.png")
	m.material_override = s
	on.add_child(m)
	m.global_position = stump + Vector3(-0.1, 0.68, -0.12)
	m.rotation = Vector3(-PI * 0.5 + 0.12, PI + 0.25, 0)
	return m


func _strike() -> void:
	_lens_back()
	if done_:
		var out: Array = []
		for e: Vector2 in _gone:
			out.append([snappedf(e.x, 0.1), snappedf(e.y, 0.1)])
		imp.call("story").call("set_var", "imp_saw_ate", out)
		imp.call("story").call("set_var", "imp_saw_last", [snappedf(float(_last.at.x), 0.1), snappedf(float(_last.at.y), 0.1)] if not _last.is_empty() else [])
	else:
		for e in trees + bits:
			if not e.up:
				_unhide(e)
	_falling.clear()
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation = Vector3.ZERO


func _back() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI), g(Vector3(66.0, 0, 43.0)) + Vector3(0, 0.1, 0)) if done_ else _at


# --- for good --------------------------------------------------------------------------------------------------------

func left(on: Node3D) -> void:
	# (Straight after the job they are eaten already: it finds what is still there, and that is nothing.)
	if trees.is_empty() or trees.all(func(e: Dictionary) -> bool: return e.up):
		_find()
	var n := 0
	var spots: Array[Vector2] = []
	for e in trees:
		n += 1
		_hide(e)
		e.up = false
		spots.append(e.at)
		_stump(on, e.at, n)
	var ate: Array = imp.call("story").call("get_var", "imp_saw_ate", [])
	for e in bits:
		for a: Array in ate:
			if (e.at as Vector2).distance_to(Vector2(a[0], a[1])) < 0.3:
				_hide(e)
				e.up = false
	_no_walls(spots)
	for i in 3:
		prop(&"imp_planks", _pile_at(i), 0.3 * (i + 1), 1.0, on)
	solid(on, _pile_at(1), Vector3(2.2, 0.8, 4.6))
	var m := g(Vector3(65.4, 0, 46.4))
	prop(&"imp_squeezy", m, PI + 0.5, 1.0, on)
	solid(on, m, Vector3(2.3, 2.4, 3.6), 0.5)
	var last: Array = imp.call("story").call("get_var", "imp_saw_last", [])
	if last.size() == 2:
		var p := g(Vector3(float(last[0]), 0, float(last[1])))
		var sw := prop(&"imp_swing", p + Vector3(1.25, 0.12, -0.35), 0.5, 1.0, on)
		sw.rotation = Vector3(-PI * 0.5, 0.6, 0)
		_drawing(on, p)


## Their trunks stop nopony any more; a stump is stepped round.
func _no_walls(spots: Array[Vector2]) -> void:
	var rnl := ranch.get("rnl_world") as Node3D
	for called: String in ["TreeTrunks", "PropCanopy"]:
		var body := rnl.get_node_or_null(NodePath(called)) as StaticBody3D if rnl != null else null
		if body == null:
			continue
		for o in body.get_shape_owners():
			var c := body.shape_owner_get_transform(o).origin
			for s in spots:
				if s.distance_to(Vector2(c.x, c.z)) < (0.9 if called == "TreeTrunks" else 3.0):
					body.shape_owner_set_disabled(o, true)


func views() -> Array:
	return [[g(Vector3(66.0, 0, 39.0)) + Vector3(0, 6.5, 0), g(Vector3(67.5, 0, 53)) + Vector3(0, 0.5, 0)], [g(Vector3(72.5, 0, 58.0)) + Vector3(0, 2.2, 0), g(Vector3(67.0, 0, 50)) + Vector3(0, 0.8, 0)]]
