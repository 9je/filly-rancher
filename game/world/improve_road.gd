extends "res://world/improve.gd"
## A STRAIGHTER ROAD (world/our_town.gd has the why, the where and what stays). You drive the Mayor's road roller.
##   forward  go (it is heavy: it takes a run-up)     back  brake     E  toot
## OUT: three houses on the line. Toot, and everypony comes hopping out to see; then go through it. Not tooted, it
## will not: the drum bonks and rolls back. Too slow, the same. Nothing can be lost, and nopony is ever in there.
## THE RIBBON: it stops an inch from her nose.
## HOME: down your own smooth road, and on both sides, as you come, the fronts go up. The ones who came out of the houses
## stand in the doors, with the color half out of them. "Welcome."
## THE BELL: she rings it, and the first of them has her day.

const Town := preload("res://world/our_town.gd")

const TOP := 2.5
const BACK_TOP := 4.2
const PUSH := 1.7
const NEEDS := 1.5
const IN_HOUSE := 1.0
const HEARS := 17.0
const STOPS := 63.9
const HER_S := 66.75
const HELP := 95.0
## They go up at a toot from this far, or by themselves from the other.
const CALLED := 17.0
const POPS := 6.5
const RIBBON_S := 64.4

enum { GO, TAPE, HOME }

var part := GO
var s := 0.0
var v := 0.0
var _machine: Node3D
var _drum: Node3D
var _wheels: Node3D
var _slab: MultiMeshInstance3D
var _print: MultiMeshInstance3D
var _front: MultiMeshInstance3D
var _ribbon: Node3D
var _bell: Node3D
var _hum_: AudioStreamPlayer3D
var _loose: Array[Dictionary] = []
var _houses: Array[Dictionary] = []
var _out: Array[StageActor] = []
var _row: Array[StageActor] = []
var _lean := PackedFloat32Array()
var _cam := Vector3.ZERO
var _look := Vector3.ZERO
var _u := 0.0
var _part_t := 0.0
var _tooted := 0.0
var _crunched := 0.0
var _hidden: Array = []
var _build := 0.0
var _said := {}
var _wheel := 0.0
## As far as the drum has been: what is flat stays flat when it rolls back.
var _far := 0.0


func id() -> StringName:
	return &"road"


func keys() -> String:
	return "%s  go    %s  brake    %s  toot" % [key(&"move_forward"), key(&"move_back"), key(&"interact")]


func _town() -> Node3D:
	return imp


func p3(s_: float, u := 0.0, up := 0.0) -> Vector3:
	return _town().call("at", s_, u, up)


# --- the stage ---------------------------------------------------------------------------------------------------------

func _lay() -> void:
	part = GO
	s = Town.PARKED
	v = 0.0
	_u = 0.0
	_part_t = 0.0
	_tooted = 0.0
	_said.clear()
	_far = s
	_loose.clear()
	_houses.clear()
	_out.clear()
	_row.clear()
	fov = 56.0
	_hidden = StageActor.clear_set(ranch, p3(35.0), 52.0)
	clear([&"_recital", &"_strays", &"_beach"], true)
	_machine = GameProps.bright(GameProps.make(&"rd_roller"))
	_set.add_child(_machine)
	_drum = _machine.find_child("Drum", true, false) as Node3D
	_wheels = _machine.find_child("Wheels", true, false) as Node3D
	_hum_ = hum("engine", _machine, -13.0)
	var laid: Array = _town().call("road", _set)
	_slab = laid[0]
	_print = laid[1]
	_front = Town._many(&"rd_front", Town.MANY, _set)
	_front.visible = false
	_lean.resize(Town.MANY)
	_lean.fill(1.0)
	_ribbon = GameProps.bright(GameProps.make(&"rd_ribbon"))
	_set.add_child(_ribbon)
	_ribbon.global_transform = Transform3D(Basis(Vector3.UP, Town.heading()), p3(RIBBON_S))
	for k: Array in [[&"wood", &"imp_bit_plank", Color("c9965c")], [&"straw", &"imp_bit_chunk", Color("e2c765")], [&"wall", &"imp_bit_chunk", Color("f4ead2")], [&"leaf", &"imp_bit_chunk", Color("5fae3c")]]:
		smash.call("kind", k[0], k[1], k[2], 72)
	for e: Dictionary in _town().call("things"):
		var l := {"e": e, "n": null, "on": false, "over": false}
		_loose.append(l)
		if e.house:
			_houses.append({"e": e, "s0": e.s0, "s1": e.s1, "toot": false, "clear": false, "entered": false, "over": false, "in": [], "t": 0.0})
	she(p3(s + 2.6, 4.1), p3(s + 8.0, 1.0))
	player.visible = true
	_place(0.0)
	_camera(9.0)


func _hello() -> Array:
	var c := p3(s)
	return [
		{"from": c + _way(11.5, -1.6, 1.5), "to": c + _way(9.4, -0.8, 1.6), "look": c + _way(0, 1.2, 1.9), "time": 3.4, "fov": 50.0,
			"call": func() -> void:
				_whistle(-4.0)
				says("Everypony gets lost on the way to us.", 0.5)},
		{"from": c + _way(-10.0, 0.6, 7.0), "to": c + _way(-10.0, 0.4, 8.2), "look": c + _way(30.0, 0, 1.0), "time": 3.0, "fov": 42.0,
			"call": func() -> void:
				mayor.global_position = p3(HER_S)
				turn_her(p3(40.0))
				says("I want to see your door from my desk.", 0.3)},
	]


## `a` metres on, `u` to the right, `up`.
func _way(a: float, u: float, up: float) -> Vector3:
	var d := Town.flat(a, u) - Town.flat(0.0)
	return Vector3(d.x, up, d.y)


# --- the drive ---------------------------------------------------------------------------------------------------------

func _step(dt: float) -> void:
	_part_t += dt
	_tooted = maxf(0.0, _tooted - dt)
	_people(dt)
	match part:
		GO:
			_go(dt)
		TAPE:
			_tape(dt)
		HOME:
			_home(dt)
	_place(dt)
	_camera(dt)


## The first ten, one at a time, before anypony can see that they are late.
func _people(dt: float) -> void:
	_build -= dt
	var next := _out.size() if _out.size() < Town.MANY and part == GO else _row.size()
	if (next < Town.MANY and not Town.resident_at_hand(next)) or _build > 0.0:
		return
	_build = 0.35
	if _out.size() < Town.MANY and part == GO:
		var a := Town.resident(_set, _out.size(), 0, false, p3(30.0, 0, -30.0))
		a.visible = false
		_out.append(a)
	elif _row.size() < Town.MANY:
		var i := _row.size()
		var b := Town.resident(_set, i, 0, true, _town().call("place", i, Town.PONY_U))
		b.rotation.y = Town.face_road(i) + PI
		b.express(&"grin", 0.0)
		b.visible = false
		_row.append(b)


## Whose house each of the ten came out of.
const WHOSE := [[0, 1, 2], [3, 4, 5], [6, 7, 8, 9]]


func _next_house() -> Dictionary:
	for h in _houses:
		if not h.entered:
			return h
	return {}


func _in_a_house() -> bool:
	return _houses.any(func(h: Dictionary) -> bool: return h.entered and s < float(h.s1))


func _go(dt: float) -> void:
	var gas := Input.get_action_strength(&"move_forward")
	var brake := Input.get_action_strength(&"move_back")
	var h := _next_house()
	var help := t > HELP
	if help:
		gas = 1.0
		brake = 0.0
	var top := TOP
	var into := _in_a_house()
	if into:
		top = IN_HOUSE
	if gas > 0.0:
		v = move_toward(v, top, PUSH * dt * (1.0 if v < top else 2.2))
	v = move_toward(v, 0.0, dt * (4.5 * brake + (0.5 if gas <= 0.0 else 0.0)))
	if pressed(&"interact") or help and not h.is_empty() and not h.toot and float(h.s0) - s < 9.0:
		_toot(h)
	# It goes straight. It is the whole point of it.
	if absf(side()) > 0.5:
		_u = move_toward(_u, side() * 0.35, dt * 0.6)
		if not _said.has("straight") and t > 3.0:
			_said["straight"] = true
			_mayor_says("Straight, dear.", 1.6)
	else:
		_u = move_toward(_u, 0.0, dt * 0.8)
	var to := s + v * dt
	if not h.is_empty():
		var edge := float(h.s0) - Town.R * 0.75
		if to >= edge and not h.clear:
			_bonk("Toot first, dear." if not h.toot else "Let them out, dear.")
			return
		if to >= edge and v < NEEDS and not into:
			_bonk("A run-up, dear.")
			return
		if to >= edge:
			h.entered = true
	s = maxf(Town.FROM + 2.0, to)
	_far = maxf(_far, s)
	_pack(dt)
	_roll_all()
	_hints(h)
	if s >= STOPS - 5.0 and part == GO:
		part = TAPE
		_part_t = 0.0
		says("")


func _hints(h: Dictionary) -> void:
	var text := keys()
	if not h.is_empty() and not h.toot and float(h.s0) - s < 13.0:
		text = "%s  TOOT!" % key(&"interact")
	# (Hers is read first: the keys came back over it on the next frame.)
	if text != str(_said.get("bar", "")) and t >= float(_said.get("hers", 0.0)):
		_said["bar"] = text
		Cinematic.shared(get_tree()).line(text)


func _bonk(why_: String) -> void:
	var c := p3(s + Town.R, 0, 1.6)
	v = -1.7
	snd("bong", c, 2.0, 0.8)
	kick(0.3)
	smash.call("dust", c, 0.6)
	_mayor_says(why_, 1.8)


## In the bar: she is a long way off.
func _mayor_says(text: String, secs: float) -> void:
	_said["bar"] = text
	_said["hers"] = t + secs
	says(text)
	after(secs, func() -> void:
		if part == GO and str(_said.get("bar", "")) == text:
			_said["bar"] = "")
	

const NOTES: Array[float] = [1.0, 1.26, 1.5, 1.26, 1.68]


func _whistle(db := 0.0) -> void:
	for i in NOTES.size():
		after(0.02 + 0.15 * i, func() -> void:
			if _machine != null and is_instance_valid(_machine):
				var at_ := _machine.global_transform * Vector3((i - 2) * 0.38, 3.9, 0.62)
				snd("whistle", at_, db, NOTES[i])
				smash.call("dust", at_, 0.16, Color(0.9, 0.9, 0.95)))


func _toot(h: Dictionary) -> void:
	if _tooted > 0.0:
		return
	_tooted = 0.9
	_whistle()
	if h.is_empty() or h.toot or float(h.s0) - s > HEARS:
		return
	h.toot = true
	var n := _houses.find(h)
	var who: Array = WHOSE[mini(n, 2)]
	for k in who.size():
		after(0.5 + 0.5 * k, _hop_out.bind(h, who[k], k))
	after(0.5 + 0.5 * who.size(), func() -> void: h.clear = true)


const OUT_SAYS := ["Is it Tuesday?", "A parade!", "Ooh, for us?"]
const FLAT_SAYS := ["It's so FLAT!", "I can see my bed!", "My hat was in there."]


## Out by the side away from the drum, and pleased to see you.
func _hop_out(h: Dictionary, who: int, k: int) -> void:
	if who >= _out.size():
		return
	var a := _out[who]
	h.in.append(a)
	var e: Dictionary = h.e
	var u0 := minf(float(e.u0), -Town.HALF)
	var s0 := float(h.s0) + 1.2 + 1.5 * k
	var from := p3(s0, u0 + 0.8)
	var to := p3(s0 - 1.4, u0 - 1.5 - 0.35 * (k % 2))
	a.visible = true
	a.global_position = from
	a.face(to)
	a.clip(&"hop")
	a.express(&"happy", 0.0)
	snd("puff", from, -4.0, 1.3)
	var tw := a.create_tween()
	tw.tween_method(func(q: float) -> void: a.global_position = from.lerp(to, q) + Vector3(0, 1.1 * sin(PI * q), 0), 0.0, 1.0, 0.5)
	tw.tween_callback(func() -> void:
		a.clip(&"idle")
		a.face(_machine.global_position))
	if k == 0:
		tw.tween_callback(func() -> void: BarkScript.pop(a, OUT_SAYS[_houses.find(h) % 3], 2.0))


func _roll_all() -> void:
	var front := s + 4.2
	for l in _loose:
		if l.over:
			continue
		var e: Dictionary = l.e
		if l.n == null and front > float(e.s0) - 3.0:
			l.n = _town().call("loosen", e, _set)
			Town.roll(l.n, _far)
			return  # (One a frame.)
		if l.n == null:
			continue
		Town.roll(l.n, _far)
		if s > float(e.s0) - 1.0 and not l.on:
			l.on = true
			_first_touch(e)
		if s > float(e.s1) + 0.2:
			l.over = true
			Town.roll(l.n, Town.OVER)
			if String(e.called).contains("teather"):
				_town().call("ropes", true)


func _first_touch(e: Dictionary) -> void:
	var c := p3(maxf(s + 0.8, float(e.s0)), clampf((float(e.u0) + float(e.u1)) * 0.5, -Town.HALF, Town.HALF), 0.8)
	if e.house:
		snd("crash", c, 5.0, 0.85)
		kick(0.7)
		smash.call("dust", c, 2.2)
	else:
		snd("crack_%d" % (1 + randi() % 4), c, 2.0, 1.15)
		smash.call("burst", &"leaf" if e.tree or String(e.called).contains("bush") else &"wood", c, 12, _way(3.0, 0, 3.5), 2.6, 0.9, 0.6)
		kick(0.16)
		well += 1.0 / maxf(1.0, _loose.size())


## Under the drum: it goes on breaking for as long as there is any of it.
func _pack(dt: float) -> void:
	for h in _houses:
		if h.over or not h.entered:
			continue
		h.t = float(h.t) + dt
		_crunched -= maxf(0.0, v) * dt
		if _crunched <= 0.0:
			_crunched = 0.42
			var u := randf_range(maxf(float(h.e.u0), -4.5), minf(float(h.e.u1), 4.5))
			var c := p3(s + 1.7, u, randf_range(1.0, 4.0))
			snd("crack_%d" % (1 + randi() % 4), c, 3.0, randf_range(0.7, 1.1))
			if randi() % 2:
				snd("clunk_%d" % (1 + randi() % 2), c, 1.0, randf_range(0.7, 1.0))
			smash.call("burst", &"wood", c, 12, _way(3.5, signf(u) * 2.0, 5.0), 3.4, 1.15, 1.2)
			smash.call("burst", &"straw" if randi() % 2 else &"wall", c + Vector3(0, 1.0, 0), 9, _way(2.0, signf(u) * 2.5, 4.5), 3.2, 1.0, 1.4)
			smash.call("dust", p3(s + 1.6, u, 0.6), 1.5)
			kick(0.22)
		if s > float(h.s1) + 0.3:
			h.over = true
			snd("ding", p3(s), 2.0)
			well += 1.0 / maxf(1.0, _loose.size())
			_flat_now(h)


func _flat_now(h: Dictionary) -> void:
	var n := _houses.find(h)
	for a: StageActor in h.in:
		if is_instance_valid(a):
			a.face(p3((float(h.s0) + float(h.s1)) * 0.5))
			a.clip(&"nod")
	var first: StageActor = h.in[-1] if not h.in.is_empty() else null
	if is_instance_valid(first):
		BarkScript.pop(first, FLAT_SAYS[n % 3], 2.4)
	snd("claps", p3(s), -2.0)


# --- an inch ---------------------------------------------------------------------------------------------------------------

func _tape(dt: float) -> void:
	# Its own brakes, and they are not good.
	v = maxf(0.0, minf(v if v > 0.4 else 2.2, sqrt(maxf(0.0, 2.0 * 0.9 * (STOPS - s))) + 0.02))
	s = minf(STOPS, s + v * dt)
	_roll_all()
	if s + Town.R > RIBBON_S and not _said.has("tape"):
		_said["tape"] = true
		_part_t = 0.0
		snd("ding", p3(RIBBON_S), 2.0, 1.2)
		for n: String in ["L", "R"]:
			var half := _ribbon.find_child(n, true, false) as Node3D
			half.create_tween().tween_property(half, "rotation", Vector3(0.0, 1.3 * (1.0 if n == "L" else -1.0), 0.5 * (-1.0 if n == "L" else 1.0)), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if s >= STOPS - 0.02 and not _said.has("stopped"):
		_said["stopped"] = true
		_part_t = 0.0
		snd("groan", p3(s), 0.0)
		kick(0.2)
		says("Now home! Mind the paint.", 0.7)
	if _said.has("stopped") and _part_t > 3.2 and _row.size() >= Town.MANY:
		_turn_round()


func _turn_round() -> void:
	part = HOME
	_part_t = 0.0
	v = 0.0
	# (Far enough up the road that the camera has room behind her.)
	s = STOPS - 6.0
	for a in _out:
		if is_instance_valid(a):
			a.queue_free()
	_ribbon.visible = false
	_front.visible = true
	for i in Town.MANY:
		_front.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -60, 0)))
	mayor.global_position = p3(22.0, -1.0, 0.09)
	turn_her(p3(16.0, 1.4))
	_whistle()
	_said["bar"] = ""
	_cam = p3(68.4, 3.6, 7.6)
	Cinematic.shared(get_tree()).line("%s  go    %s  toot, and up they go" % [key(&"move_forward"), key(&"interact")])


# --- home --------------------------------------------------------------------------------------------------------------------

func _home(dt: float) -> void:
	var gas := maxf(Input.get_action_strength(&"move_forward"), 1.0 if _part_t > 25.0 else 0.35)
	v = move_toward(v, BACK_TOP * gas, dt * 3.0)
	s = maxf(16.5, s - v * dt)
	var called := pressed(&"interact") and _tooted <= 0.0
	if called:
		_tooted = 0.7
		_whistle()
	# One pair a toot, the nearest; without one they do it at the last moment.
	for k in range(Town.ROW.size() - 1, -1, -1):
		var d := s - Town.ROW[k]
		if _lean[k * 2] < 1.0 or d > CALLED:
			continue
		if called or d < POPS:
			for i: int in [k * 2, k * 2 + 1]:
				_lean[i] = 0.99
				after(0.12 + 0.16 * (i % 2), _pop_up.bind(i))
			break
	if s <= 16.6:
		done_ = true
		well = clampf(well, 0.0, 1.0)


func _pop_up(i: int) -> void:
	var at_: Vector3 = _town().call("place", i, Town.FRONT_U)
	snd("swing", at_, 0.0, 1.1)
	var tw := _front.create_tween()
	tw.tween_method(func(q: float) -> void:
		_lean[i] = q
		_front.multimesh.set_instance_transform(i, _town().call("stand_front", i, q)), 0.98, 0.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		snd("stamp_%d" % (1 + i % 3), at_, 1.0)
		smash.call("dust", at_, 0.7)
		if i < _row.size():
			_row[i].visible = true
			_row[i].express(&"grin", 0.0)
			BarkScript.pop(_row[i], "Welcome.", 1.7))


# --- where everything is -------------------------------------------------------------------------------------------------------

func _place(dt: float) -> void:
	var way := -1.0 if part == HOME else 1.0
	var mid := s - Town.NOSE * way
	var front := p3(s, _u)
	var tail := p3(mid - 2.6 * way, _u)
	var up := 0.09 if part == HOME else 0.0
	# (On what it has just laid, or is about to press: the back wheels are on the road, the drum is not yet.)
	var y := lerpf(tail.y + 0.09, front.y + up, 0.5)
	var c := p3(mid, _u)
	var shake := 0.02 * sin(t * 31.0) * (0.4 + minf(1.0, absf(v) * 0.3))
	_machine.global_transform = Transform3D(Basis(Vector3.UP, Town.heading(way) - _u * 0.1) * Basis(Vector3.RIGHT, atan2(front.y - tail.y, 5.3)), Vector3(c.x, y + shake, c.z))
	# The suns on the road are where the ones on the drum come down.
	_drum.rotation.x = -((s if part != HOME else -s) - Town.print_s(0)) / Town.R + PI
	_wheel -= v * dt / 1.05
	_wheels.rotation.x = _wheel
	_hum_.pitch_scale = 0.7 + 0.16 * absf(v)
	if part != HOME:
		_slab.multimesh.visible_instance_count = clampi(int(_far - Town.FROM), 0, Town.slabs())
		_print.multimesh.visible_instance_count = clampi(int((_far - Town.print_s(0) - 1.2) / (PI * Town.R)) + 1 if _far > Town.print_s(0) + 1.2 else 0, 0, Town.suns())
	else:
		_slab.multimesh.visible_instance_count = -1
		_print.multimesh.visible_instance_count = -1
	player.global_position = _machine.global_transform * Vector3(0, 2.36, 2.62)
	player.velocity = Vector3.ZERO
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.global_rotation = Vector3(0, Town.heading(way), 0)
	var an: AnimationPlayer = player.call("get_animation_player") if player.has_method("get_animation_player") else null
	if an != null and an.has_animation(&"sit") and an.current_animation != &"sit":
		an.play(&"sit", 0.0)


func _camera(dt: float) -> void:
	var k := 1.0 if dt >= 1.0 else 1.0 - exp(-dt * 3.4)
	if part == TAPE and _said.has("tape"):
		# From the side: how near it was.
		_rig.global_position = p3(HER_S - 0.6, 7.4, 1.7)
		_aim.global_position = p3(HER_S - 1.0, 0.0, 1.5)
		_cam = _rig.global_position
		return
	if part == HOME:
		# (Not into the tree on the square.)
		_cam = _cam.lerp(p3(minf(s + 12.8, 68.4), 1.2 if s < 55.0 else 3.6, 5.6 if s < 55.0 else 7.6), k)
		_look = p3(s - 9.0, 0.0, 1.3)
	else:
		var h := _next_house()
		var close := not h.is_empty() and s > float(h.s0) - 5.0
		_cam = _cam.lerp(p3(s - 13.0, -3.6 if close else -1.6, 7.6 if close else 6.6), k)
		_look = p3(s + 5.0, 0.0, 2.6)
	_rig.global_position = _cam
	_aim.global_position = _look


# --- the bell -------------------------------------------------------------------------------------------------------------------

## In line behind her, two and two, when she is `front` along the road.
const PACE := 2.3
func _file(i: int, front: float) -> Vector3:
	return p3(front, 0.0, 0.09) if i == 0 else p3(front + 0.6 + 1.9 * ((i + 1) / 2), 0.95 * Town.side(i), 0.09)


## No clip begins somewhere of her own here (StageActor._own_time): every hoof comes down at once.
func _in_step(a: StageActor, clip: StringName) -> void:
	# (Over a little: from one pose to the other in one frame was up to 70 cm of leg.)
	a.clip(clip, 0.12 if clip != &"idle" else 0.2)
	if a.anim != null:
		a.anim.seek(0.0, true)


func _tramp(db: float) -> void:
	snd("stamp_1", _row[mini(3, _row.size() - 1)].global_position, db)


## All of them (`n` 0) or only the first `n` go `far` meters down the suns.
func _march(front: float, far: float, n: int) -> void:
	for i in _row.size():
		_row[i].global_position = _file(i, front)
		_row[i].face(_file(i, front - 4.0))
		_in_step(_row[i], &"trot")
		if n == 0 or i < n:
			_row[i].glide([_file(i, front - far)], far / PACE)
	for k in 6:
		after(0.4 * k, _tramp.bind(-5.0))


func _bye() -> Array:
	var her := _row[0]
	_bell = GameProps.bright(GameProps.make(&"rd_bell"))
	_set.add_child(_bell)
	_bell.global_position = mayor.global_position + (p3(16.0, 1.4) - mayor.global_position).normalized() * 0.86 + Vector3(0, 0.98, 0)
	var ring := func() -> void:
		snd("ding", _bell.global_position, 5.0, 1.0)
		after(0.35, func() -> void: snd("ding", _bell.global_position, 5.0, 1.0))
		var tw := _bell.create_tween()
		for i in 5:
			tw.tween_property(_bell, "rotation:x", 0.7 * (1.0 if i % 2 else -1.0), 0.12)
		tw.tween_property(_bell, "rotation:x", 0.0, 0.1)
	var d: Transform3D = _town().call("door")
	var walk := func(x: float, z: float, up: float) -> Vector3: return (ranch.call("_ground_point", d * Vector3(x, 0, z)) as Vector3) + Vector3(0, up, 0)
	return [
		{"from": p3(14.6, 0.9, 1.9), "to": p3(15.8, 0.7, 1.75), "look": p3(34.0, 0, 1.3), "time": 3.6, "fov": 44.0, "dof_amount": 0.0,
			"call": func() -> void:
				_machine.visible = false
				player.visible = false
				after(0.7, ring)
				says("Whose day is it?", 1.3)},
		{"from": her.global_position + _way(-1.7, 3.1, 1.6), "to": her.global_position + _way(-1.4, 2.6, 1.55), "look": her.global_position + _way(0, 0.55, 1.35), "time": 2.4, "fov": 36.0,
			"call": func() -> void:
				says("")
				after(0.7, func() -> void:
					her.express(&"grin")
					BarkScript.pop(her, "It's my day!", 1.7))},
		# From up here it is two dashes, one above the other. Out of their doors, as one, and into line behind her.
		{"from": p3(34.0, -15.0, 15.0), "to": p3(33.0, -8.0, 23.0), "look": p3(34.6, 0.6), "look_to": p3(33.6, 0.6), "time": 4.6, "fov": 46.0, "dof_amount": 0.0,
			"call": func() -> void:
				mayor.global_position = p3(21.5, -2.3, 0.09)
				turn_her(p3(10.0))
				_bell.visible = false
				_leaves(false)
				for i in _row.size():
					var a := _row[i]
					var to := _file(i, 24.0)
					a.express(&"grin", 0.0)
					a.face(to)
					_in_step(a, &"trot")
					a.glide([to], 1.5).tween_callback(func() -> void:
						a.face(a.global_position + p3(0.0) - p3(10.0))
						_in_step(a, &"idle"))
				for k in 4:
					after(0.36 * k, _tramp.bind(-6.0))
				after(1.5, _tramp.bind(2.0))
				after(2.3, func() -> void: _march(24.0, 5.0, 0))},
		# Down the suns. They all stop. She does not.
		{"from": p3(8.6, 2.4, 0.95), "to": p3(8.6, 2.2, 1.0), "look": p3(18.0, 0.2, 1.05), "time": 6.0, "fov": 48.0, "dof_amount": 0.0,
			"call": func() -> void:
				_leaves(true)
				_march(21.0, 13.0, 1)
				for i in range(1, _row.size()):
					var a := _row[i]
					a.glide([_file(i, 21.0 - 6.0)], 6.0 / PACE).tween_callback(func() -> void: _in_step(a, &"idle"))
				after(6.0 / PACE, _tramp.bind(4.0))},
		{"from": walk.call(4.4, 11.0, 1.9), "to": walk.call(3.8, 9.8, 1.8), "look": walk.call(0.2, 1.0, 1.7), "time": 4.4, "fov": 44.0,
			"call": func() -> void:
				_town().call("shine", true)
				her.global_position = walk.call(0.3, 6.6, 0.0)
				her.face(d.origin)
				her.clip(&"trot")
				var tw := her.glide([walk.call(0.0, 2.4, 0.0), walk.call(0.0, -0.3, 0.0)], 2.9)
				tw.tween_callback(func() -> void:
					her.visible = false
					snd("clunk_1", d.origin, 4.0, 0.7)
					_town().call("shine", false))},
		# And the others.
		{"from": p3(18.4, 0.0, 1.55), "to": p3(20.6, 0.0, 1.5), "look": p3(34.0, 0, 1.45), "time": 6.4, "fov": 36.0, "dof_amount": 0.0,
			"call": func() -> void:
				mayor.visible = false
				_bell.visible = false
				for i in range(1, _row.size()):
					_row[i].stop()
					_row[i].global_position = _town().call("place", i, Town.PONY_U)
					_row[i].clip(&"idle", 0.0)
					_row[i].rotation.y = Town.face_road(i) + PI
					_row[i].express(&"grin", 0.0)
				after(1.7, func() -> void:
					for i in range(1, _row.size()):
						_row[i].face(p3(18.0)))
				# One after another, away up the road.
				for i in range(1, 7):
					after(2.3 + 0.5 * i, func() -> void: BarkScript.pop(_row[i], "Welcome.", 0.45))},
	]


## What lies pressed along it, for the picture from above: a tree lay over the head of the line, a roof over the suns.
func _leaves(on: bool) -> void:
	for l in _loose:
		if is_instance_valid(l.n):
			(l.n as Node3D).visible = on


func _strike() -> void:
	_leaves(true)
	if done_:
		var pressed: Array = []
		for l in _loose:
			if l.n == null:
				l.n = _town().call("loosen", l.e, _set)
			Town.roll(l.n, Town.OVER)
			pressed.append(l.n)
		_town().call("lay_town", pressed)
		_town().call("adopt", _row)
	else:
		for l in _loose:
			Town.hide_it(l.e, false)
		_town().call("ropes", false)
	_town().call("shine", false)
	StageActor.restore_set(_hidden)
	clear([], false)
	_hidden = []
	_loose.clear()
	_houses.clear()
	_out.clear()
	_row.clear()
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation = Vector3.ZERO


func _back() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, Town.heading()), p3(19.5, 0.0, 0.15)) if done_ else _at
