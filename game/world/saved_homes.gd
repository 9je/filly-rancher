extends Node3D
## NEIGHBORS (docs/HEIST.md, after the tea): the ponies you brought out do not go back to a home from Sunny
## Acres. They build their own.
##
## From the day after the tea, one house a day, in an open spot of the valley. The house lies on its back in
## the grass with a rope on its roof. Two of them pull. You take the end: E when they pull, and it comes up;
## out of time it slips. (It never fails, it only takes longer.) It stands, it bounces, somepony falls out of
## the chimney. Then she takes the Sunny Acres tag off her neck and hangs it over the door, upside down: he frowns.
## They live there from then on: by their door in the daytime, a lamp on at night, and a hello every morning.
##
## heist_board.gd owns it. In the story: var homes_up ([[id, id]], in the order they were built), home_day.

const Worn := preload("res://world/worn_tag.gd")
const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")
const OpenGround := preload("res://world/open_ground.gd")
const StageActorScript := preload("res://encounters/stage_actor.gd")

const UP_VAR := "homes_up"
## Who is out on a visit (open_house.gd): she is not by her door as well.
static var visiting: StringName = &""
const DAY_VAR := "home_day"
const TEA := "heist_tea"
const TEA_DAY := "heist_tea_day"
## Where: from data/open_ground.bytes, 5 m clear and more, and none of the fields ponies play their games in.
const LOTS: Array[Vector2] = [Vector2(-46.0, -1.0), Vector2(-39.5, -43.5), Vector2(-93.5, 31.5), Vector2(50.5, -110.5),
	Vector2(-113.0, 45.5), Vector2(-24.5, -99.0)]
## The town's own cottages, and how far each is turned to have its door to the front (+z), and where along it that is.
const MODELS: Array = [[&"rnl_ogb_1_revamp", PI, -0.95], [&"rnl_balcony_b_revamp", 0.0, 0.0], [&"rnl_courtyard_b_revamp", 0.0, 0.0]]
const SIZE := 0.0135
const NAMES_SAY: Array[String] = ["Pull when we pull!", "This one's OURS.", "No windows missing. I counted."]
const HELLO: Array[String] = ["Morning, neighbor!", "The door locks from the INSIDE!", "I slept till noon!", "It creaks. I love it.", "Nopony has a clipboard here."]

const BEAT := 1.15
const WINDOW := 0.26
const PULL := 0.135
const SLIP := 0.05
const DOWN := 1.42
const NEAR := 70.0
const FAR := 85.0

enum { OFF, WAIT, BUSY, RAISE, DONE }

var board: Node3D
var ranch: Node3D
var player: CharacterBody3D
var state := OFF
## How far up it is, 0 to 1.
var up := 0.0
var pulls := 0
var _lot := -1
var _pair: Array = []
var _site: Node3D
var _house: Node3D
var _crew: Array = []
var _ropes: Array[MeshInstance3D] = []
var _t := 0.0
var _beat := 0
var _shown := 0.0
var _lean := 0.0
var _spot: Marker3D
## Those that stand: {node, crew, said}, by lot.
var _homes := {}
var _day := 0


func setup(board_: Node3D) -> void:
	name = "SavedHomes"
	board = board_
	ranch = board.get("ranch")
	player = board.get("player")
	_spot = Marker3D.new()
	add_child(_spot)


func _story() -> Object:
	return board.call("_story")


## Who moves in together, in the order they came out of the chimney. The odd one lives alone and likes it.
static func pairs(out: Array) -> Array:
	var all: Array = []
	var ids: Array = out.map(func(i: Variant) -> String: return String(i))
	# These two would not hear of anything else.
	if ids.has("lyra") and ids.has("bonbon"):
		ids.erase("lyra")
		ids.erase("bonbon")
		ids.push_front("bonbon")
		ids.push_front("lyra")
	while not ids.is_empty() and all.size() < LOTS.size():
		all.append(ids.slice(0, 2))
		ids = ids.slice(2)
	return all


## A pull at `t` seconds from the start of the counting: in time or not.
static func in_time(t: float) -> bool:
	return absf(t - roundf(t / BEAT) * BEAT) <= WINDOW and t > BEAT * 0.5


func due(phase: int, day: int) -> bool:
	var s := _story()
	if state != OFF or phase > 1 or not bool(s.call("has_flag", TEA)):
		return false
	var built: Array = s.call("get_var", UP_VAR, [])
	return built.size() < pairs(s.call("get_var", "heist_out", [])).size() and day > int(s.call("get_var", DAY_VAR, s.call("get_var", TEA_DAY, -1)))


func calling() -> bool:
	return state == WAIT


func spot() -> Vector3:
	return _spot.global_position if state == WAIT else Vector3.INF


func tick(phase: int, day: int) -> void:
	_day = day
	_neighbors(phase)
	if due(phase, day):
		_lay()
	elif state == WAIT and phase > 2:
		_strike()


# --- a house --------------------------------------------------------------------------------------------

func _g(p: Vector3) -> Vector3:
	return ranch.call("_ground_point", p)


func _lot_at(i: int) -> Transform3D:
	var at := _g(Vector3(LOTS[i].x, 0, LOTS[i].y))
	# Its door to where you come from: home.
	var home: Vector3 = (ranch.get_node(^"Buildings/Mailbox") as Node3D).global_position
	# Unless something stands there: then the nearest way that is open, for the rope and for the door.
	var yaw := atan2(home.x - at.x, home.z - at.z)
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, PI]:
		var x := Transform3D(Basis(Vector3.UP, yaw + turn), at)
		var free := true
		for far: float in [5.5, 8.0, 10.0]:
			var p := x * Vector3(0, 0, far)
			free = free and Building.rescue_point(_g(p)) == Vector3.INF and OpenGround.room(p.x, p.z) > 1.2
		if free:
			return x
	return Transform3D(Basis(Vector3.UP, yaw), at)


## The house, its floor's back edge at 0 and its door along +z.
func _make(i: int) -> Node3D:
	var hold := Node3D.new()
	var rnl: Object = ranch.get("rnl_world")
	var m: Array = MODELS[i % MODELS.size()]
	var mesh: Mesh = (rnl.get("lib_meshes") as Dictionary).get(String(m[0])) if rnl != null else null
	if mesh == null:
		mesh = BoxMesh.new()
		(mesh as BoxMesh).size = Vector3(400, 400, 400)
	var mi := MeshInstance3D.new()
	mi.name = "House"
	mi.mesh = mesh
	hold.add_child(mi)
	mi.transform = Transform3D(Basis(Vector3.UP, m[1]).scaled(Vector3.ONE * SIZE), Vector3.ZERO)
	var box: AABB = mi.transform * mesh.get_aabb()
	mi.position = Vector3(-box.get_center().x, -box.position.y - 0.12, -box.position.z)
	hold.set_meta(&"size", box.size)
	return hold


func _solid(hold: Node3D) -> void:
	var size: Vector3 = hold.get_meta(&"size")
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size * Vector3(0.94, 1.0, 0.94)
	cs.shape = b
	body.add_child(cs)
	hold.add_child(body)
	cs.position = Vector3(0, size.y * 0.5, size.z * 0.5)


func _strike() -> void:
	if _site != null:
		_site.queue_free()
	for a: Variant in _crew:
		if is_instance_valid(a):
			a.queue_free()
	_site = null
	_house = null
	_crew = []
	_ropes = []
	state = OFF


func _lay() -> void:
	var s := _story()
	var built: Array = s.call("get_var", UP_VAR, [])
	_lot = built.size()
	_pair = pairs(s.call("get_var", "heist_out", []))[_lot]
	for id: String in _pair:
		if not StageActorScript.may_stand(StringName(id)):
			return
	state = WAIT
	_site = Node3D.new()
	add_child(_site)
	_site.global_transform = _lot_at(_lot)
	_house = _make(_lot)
	_site.add_child(_house)
	var deep: float = (_house.get_meta(&"size") as Vector3).z
	_house.position.z = -deep * 0.5
	up = 0.0
	_shown = 0.0
	_tilt()
	for i in _pair.size():
		var a := StageActorScript.spawn(self, StringName(String(_pair[i])), _on(_stand(i)))
		a.face(_on(Vector3(0, 0, 30.0)))
		a.clip(&"idle")
		a.express(&"happy", 0.0)
		Worn.put_on(a)
		_crew.append(a)
	_spot.global_position = _on(_stand(-1))
	for i in _pair.size() + 1:
		var r := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.035
		c.bottom_radius = 0.035
		c.height = 1.0
		c.radial_segments = 6
		c.rings = 1
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.86, 0.72, 0.48)
		c.material = mat
		r.mesh = c
		_site.add_child(r)
		_ropes.append(r)
	_pull_ropes()


## Where each stands on the rope: you (-1) in the middle, one to either side of you and a little nearer.
func _stand(i: int) -> Vector3:
	var deep: float = (_house.get_meta(&"size") as Vector3).z if _house != null else 7.0
	return Vector3(0, 0, deep * 0.5 + 4.4) if i < 0 else Vector3(-1.9 if i == 0 else 1.9, 0, deep * 0.5 + 3.4)


func _on(local: Vector3) -> Vector3:
	return _g(_site.to_global(local))


func _tilt() -> void:
	_house.rotation.x = -DOWN * (1.0 - _shown)


func _pull_ropes() -> void:
	var size: Vector3 = _house.get_meta(&"size")
	for i in _ropes.size():
		var side := 0.0 if i == _ropes.size() - 1 else (-1.0 if i == 0 else 1.0)
		var a := _house.to_global(Vector3(side * size.x * 0.22, size.y * 0.78, size.z * 0.72))
		var b: Vector3
		if i == _ropes.size() - 1:
			b = (player.global_position if state == RAISE else _on(_stand(-1))) + Vector3(0, 0.95 if state == RAISE else 0.1, 0)
		else:
			b = (_crew[i] as Node3D).global_position + Vector3(0, 0.95, 0)
		var way := b - a
		var r := _ropes[i]
		r.global_position = (a + b) * 0.5
		var y := way.normalized()
		var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.BACK).normalized()
		r.global_basis = Basis(x, y * way.length(), x.cross(y))


# --- heave --------------------------------------------------------------------------------------------------

func offer(p: Vector3) -> String:
	if state == WAIT and not Cinematic.is_playing() and Vector2(p.x - _spot.global_position.x, p.z - _spot.global_position.z).length() < 2.6:
		return "take the rope"
	return ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	_raise()
	return true


func _raise() -> void:
	state = BUSY
	var cin := Cinematic.shared(get_tree())
	ranch.call("_place_player", _on(_stand(-1)) + Vector3(0, 0.1, 0), _site.global_rotation.y + PI)
	_t = 0.0
	_beat = 0
	pulls = 0
	var key := "" if DisplayServer.get_name() == "headless" else InputDeviceScript.hint(&"interact")
	var w := func(v: Vector3) -> Vector3: return _site.to_global(v)
	var size: Vector3 = _house.get_meta(&"size")
	var first := _crew[0] as StageActor
	await cin.play([
		{"time": 2.6, "fov": 36.0, "ease": "hold", "dof": "look",
			"setup": func() -> Dictionary:
				var f := first.face_point()
				return {"from": f + _site.global_basis * Vector3(-0.7, 0.2, 2.7), "look": f},
			"call": func() -> void:
				first.express(&"grin")
				board.call("_after", 0.3, func() -> void: BarkScript.pop(first, NAMES_SAY[_lot % NAMES_SAY.size()], 2.2, first.id))},
		{"from": w.call(Vector3(size.x * 0.5 + 5.6, 4.0, size.z * 0.5 + 7.6)), "to": w.call(Vector3(size.x * 0.5 + 5.6, 4.0, size.z * 0.5 + 7.6)),
			"look": w.call(Vector3(0, 2.2, 1.2)), "ease": "hold", "time": 600.0, "fov": 52.0, "dof_amount": 0.0,
			"until": func() -> bool: return up >= 1.0 and _shown >= 0.995,
			"caption": "%s  pull when they pull" % key,
			"call": func() -> void:
				_t = 0.0
				state = RAISE},
	], {"freeze": [player], "host": ranch})
	if up < 1.0:
		# (Skipped: they manage.)
		up = 1.0
		_shown = 1.0
		_tilt()
	state = BUSY
	_stands()


func _process(delta: float) -> void:
	if state != RAISE:
		return
	_t += delta
	var b := int(_t / BEAT)
	if b != _beat:
		_beat = b
		# Heave: you see it, and you hear it.
		_lean = 1.0
		_snd("strays/creak", -6.0, 0.9 + 0.3 * up)
		if _beat % 3 == 1:
			BarkScript.pop(_crew[(_beat / 3) % _crew.size()], "Heave!", 0.8, (_crew[(_beat / 3) % _crew.size()] as StageActor).id)
	_lean = maxf(0.0, _lean - delta * 2.2)
	for i in _crew.size():
		if not is_instance_valid(_crew[i]):
			continue
		var a := _crew[i] as StageActor
		a.global_position = _on(_stand(i) + Vector3(0, 0, 0.45 * _lean))
		a.body.rotation.x = -0.22 * _lean
	if _t > 0.4 and up < 1.0 and InputMap.has_action(&"interact") and Input.is_action_just_pressed(&"interact"):
		pull()
	_shown = move_toward(_shown, up, delta * (0.42 if up > _shown else 0.7))
	_tilt()
	_pull_ropes()


## You pull. In time with them it comes up; out of time the rope runs through your teeth.
func pull() -> void:
	pulls += 1
	if in_time(_t):
		# The last of it goes by itself.
		up = minf(1.0, up + PULL)
		if up > 0.9:
			up = 1.0
		_snd("beach/pull", -4.0, 0.9 + up * 0.4)
	else:
		up = maxf(0.0, up - SLIP)
		_snd("rainbow/boing", -10.0, 1.3)
		var vis := player.get_node_or_null(^"Visuals") as Node3D
		if vis != null:
			var tw := vis.create_tween()
			tw.tween_property(vis, "rotation:x", 0.3, 0.08)
			tw.tween_property(vis, "rotation:x", 0.0, 0.25)


func _snd(file: String, db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://assets/audio/scenes/%s.wav" % file)
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 14.0
	p.max_distance = 90.0
	if AudioServer.get_bus_index(&"Effects") >= 0:
		p.bus = &"Effects"
	add_child(p)
	p.global_position = _spot.global_position
	p.finished.connect(p.queue_free)
	p.play()


# --- it stands ------------------------------------------------------------------------------------------------

func _stands() -> void:
	var size: Vector3 = _house.get_meta(&"size")
	for r in _ropes:
		if is_instance_valid(r):
			r.queue_free()
	_ropes = []
	_snd("strays/slam", 0.0, 0.8)
	_house.scale = Vector3(1.08, 0.86, 1.08)
	_house.create_tween().tween_property(_house, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var w := func(v: Vector3) -> Vector3: return _site.to_global(v)
	var door := Vector3(MODELS[_lot % MODELS.size()][2], 0, size.z * 0.5)
	var her := _crew[0] as StageActor
	var tag := _tag()
	_site.add_child(tag)
	tag.visible = false
	var door_x: float = MODELS[_lot % MODELS.size()][2]
	var over := Vector3(door_x, 2.75, size.z * 0.5 + 0.2)
	var cin := Cinematic.shared(get_tree())
	for a: Variant in _crew:
		if not is_instance_valid(a):
			continue
		a.body.rotation.x = 0.0
		a.face(w.call(Vector3.ZERO))
		a.clip(&"hop")
		a.express(&"laugh")
	await cin.play([
		{"from": w.call(Vector3(4.5, 2.4, size.z * 0.5 + 10.0)), "to": w.call(Vector3(3.6, 2.2, size.z * 0.5 + 9.0)), "look": w.call(Vector3(0, 2.6, 0)), "time": 3.2, "fov": 48.0},
		# Her tag, over the door, face to the wall.
		{"from": w.call(door + Vector3(1.9, 2.5, 4.2)), "to": w.call(door + Vector3(1.2, 2.6, 3.2)), "look": w.call(over - Vector3(0, 0.6, 0)), "time": 4.4, "fov": 40.0,
			"call": func() -> void:
				her.global_position = _on(door + Vector3(-0.2, 0, 1.5))
				her.face(w.call(door))
				her.clip(&"idle")
				# Off over her ears it comes, and up it goes.
				tag.position = over + Vector3(0, -0.9, 0.6)
				tag.rotation = Vector3.ZERO
				for a: Node3D in _crew:
					if is_instance_valid(a) and a != her and Worn.of(a) != null:
						Worn.of(a).call("off")
				var worn := Worn.of(her)
				if worn != null:
					worn.call("fly_off", w.call(tag.position), 0.6, func() -> void:
						tag.visible = true
						worn.call("off"))
				else:
					tag.visible = true
				var tw := tag.create_tween().set_parallel()
				tw.tween_property(tag, "position", over, 0.9).set_delay(0.65).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_property(tag, "rotation:z", PI, 0.8).set_delay(2.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				board.call("_after", 1.5, func() -> void: _snd("heist/hammer_1", -4.0))
				board.call("_after", 2.4, func() -> void: _snd("heist/hammer_2", -4.0))},
		{"time": 3.0, "fov": 34.0, "ease": "hold", "dof": "look",
			"setup": func() -> Dictionary:
				her.face(w.call(door + Vector3(0.6, 0, 9.0)))
				var f := her.face_point()
				return {"from": f + _site.global_basis * Vector3(0.5, 0.15, 2.6), "look": f},
			"call": func() -> void:
				her.express(&"happy")
				board.call("_after", 0.4, func() -> void: BarkScript.pop(her, "Home.", 2.0, her.id))},
	], {"freeze": [player], "host": ranch})
	var s := _story()
	var built: Array = (s.call("get_var", UP_VAR, []) as Array).duplicate()
	built.append(_pair.duplicate())
	s.call("set_var", UP_VAR, built)
	s.call("set_var", DAY_VAR, _day)
	var i := _lot
	_strike()
	_open(i, _pair)


## Her tag, to be turned about its own middle.
func _tag() -> Node3D:
	var hold := Node3D.new()
	var t := GameProps.make(&"sun_tag")
	hold.add_child(t)
	var lo := INF
	var hi := -INF
	for mi: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
		var b := mi.transform * mi.get_aabb()
		lo = minf(lo, b.position.y)
		hi = maxf(hi, b.end.y)
	t.position.y = -(lo + hi) * 0.5
	return hold


# --- who lives there ---------------------------------------------------------------------------------------------

func _neighbors(phase: int) -> void:
	var built: Array = _story().call("get_var", UP_VAR, [])
	for i in built.size():
		if not _homes.has(i):
			_open(i, built[i])
		var h: Dictionary = _homes[i]
		var far := Vector2(player.global_position.x - LOTS[i].x, player.global_position.z - LOTS[i].y).length()
		(h.lamp as Light3D).visible = phase == 3 and far < NEAR
		if visiting != &"" and (h.crew as Array).any(func(a: Node) -> bool: return (a as StageActor).id == visiting):
			for a: Node in h.crew:
				a.queue_free()
			h.crew = []
			_out(i, built[i])
		elif (h.crew as Array).is_empty():
			if far < NEAR and phase < 3:
				_out(i, built[i])
		elif far > FAR or phase == 3:
			for a: Node in h.crew:
				a.queue_free()
			h.crew = []
		elif int(h.said) < _day and phase < 2 and far < 9.0 and bool(ranch.call("scene_free")):
			h.said = _day
			var a := (h.crew as Array)[_day % (h.crew as Array).size()] as StageActor
			a.face(player.global_position)
			a.express(&"happy")
			BarkScript.pop(a, HELLO[(_day + i) % HELLO.size()], 3.0, a.id)


func _open(i: int, ids: Array) -> void:
	var node := Node3D.new()
	add_child(node)
	node.global_transform = _lot_at(i)
	var house := _make(i)
	node.add_child(house)
	var size: Vector3 = house.get_meta(&"size")
	house.position.z = -size.z * 0.5
	_solid(house)
	var tag := _tag()
	node.add_child(tag)
	tag.position = Vector3(MODELS[i % MODELS.size()][2], 2.75, size.z * 0.5 + 0.2)
	tag.rotation.z = PI
	for k in ids.size():
		var pot := GameProps.make(&"flower_pot")
		node.add_child(pot)
		pot.global_position = _g(node.to_global(Vector3(-1.5 if k == 0 else 1.5, 0, size.z * 0.5 + 0.5)))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.78, 0.45)
	lamp.light_energy = 1.6
	lamp.omni_range = 7.0
	node.add_child(lamp)
	lamp.position = Vector3(0, 2.4, size.z * 0.5 + 1.0)
	lamp.visible = false
	_homes[i] = {"node": node, "crew": [], "lamp": lamp, "said": _day, "deep": size.z}


func _out(i: int, ids: Array) -> void:
	for id: String in ids:
		if not StageActorScript.may_stand(StringName(id)):
			return
	var h: Dictionary = _homes[i]
	var node := h.node as Node3D
	for k in ids.size():
		if StringName(String(ids[k])) == visiting:
			continue
		var a := StageActorScript.spawn(self, StringName(String(ids[k])), _g(node.to_global(Vector3(-2.3 if k == 0 else 2.0, 0, float(h.deep) * 0.5 + 1.6 + 0.5 * k))))
		a.face(node.to_global(Vector3(0, 0, 14.0)))
		a.clip(&"idle" if (_day + k) % 2 == 0 else &"sit")
		a.express(&"happy", 0.0)
		(h.crew as Array).append(a)
