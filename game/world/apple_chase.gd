extends Node3D
## AFTER IT (docs/AREA_APPLELOOSA.md): the handcar, the roofs, the pin, the door.
##
## All of it on world/apple_line.gd, where the train stands still and the desert goes by, so she walks
## a real roof with her own legs.

const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const PITCH := 10.4
const HERS := 10
## Cars with a safety valve in the roof: on for a while, off for a while.
const VENTS: Array[int] = [3, 6, 9]
const VENT_X := 0.6
const SECOND_Z := 5.0
## How fast the desert goes by.
const FAST := 17.0
const ROOF_V := 14.0
const ROOF := 3.82
const START_GAP := 74.0
const BEAM_BACK := 0.36

var story: Node3D
var town: Node3D
var line: Node3D
var player: CharacterBody3D
var handcar: Node3D
var _beam: Node3D
var _pin: Node3D
## How far behind the caboose, and which rails.
var gap := START_GAP
var track := 1
var _z := SECOND_Z
var _hop := 0.0
var _u := 0.0
var _beam_t := 0.0
var _pushes := 0
var _chased := 0.0
var _throw_t := 0.0
## Things on the rails, and over the roofs: {n, z, k...}
var things: Array[Dictionary] = []
var _car_now := 0
var _next := 0.0
var _count := 0
var _knock_t := 0.0
var _pulled := false
var _down := false
var _front_v := 0.0


func setup(s: Node3D) -> void:
	name = "AppleChase"
	story = s
	town = s.get("town")
	line = town.get("line")
	player = s.get("player")


func pieces() -> Array[Callable]:
	return [func() -> void:
		handcar = GameProps.make(&"ap_handcar")
		add_child(handcar)
		handcar.visible = false
		town.solid(handcar, LayersScript.PROPS)
		story.call("_hard", handcar, false)
		_beam = handcar.find_child("Beam", true, false),
	func() -> void:
		var cars: Array = story.get("cars")
		for i in HERS:
			if story.CARS[i] != &"ap_flat":
				continue
			var flat: Node3D = cars[i]
			# A way up: off the deck, on to the cases, on to the next roof. The last step is two crates
			# wide, one of them on a stack, and low enough to be sure of.
			for r: Array in [[Vector3(-3.4, 1.59, 0.75), 1.0], [Vector3(2.4, 1.59, 0.75), 1.0], [Vector3(3.5, 2.93, -0.66), 0.775],
					[Vector3(3.5, 2.93, 0.31), 0.775], [Vector3(3.5, 1.55, 0.31), 0.9], [Vector3(3.5, 2.27, 0.31), 0.9]]:
				var c := GameProps.make(&"crate")
				flat.add_child(c)
				c.position = r[0]
				c.scale.y = r[1]
				town.solid(c, LayersScript.PROPS)
			# And a gangplank up to it: a run at a step this narrow went clean over it.
			var up := GameProps.make(&"ap_ramp")
			flat.add_child(up)
			up.position = Vector3(0.96, 2.655, -0.66)
			town.solid(up, LayersScript.PROPS)
			story.call("_hard", flat, false)
		for i in VENTS:
			var v := GameProps.make(&"ap_vent")
			(cars[i] as Node3D).add_child(v)
			v.position = Vector3(VENT_X, ROOF - 0.08, 0)
		_pin = GameProps.make(&"ap_pin")
		cars[HERS].add_child(_pin)
		_pin.position = Vector3(3.95, ROOF - 0.06, 0.0)]


## Where the handcar waits for you in the town.
func stand_cart() -> void:
	var o: Vector3 = town.get("o")
	handcar.visible = true
	handcar.global_position = o + Vector3(-18.0, 0, town.get("SIDE_Z"))
	story.call("_hard", handcar, true)


func at_pin() -> bool:
	return not _pulled and _pin != null and story.get("mode") == "roofs" and player.global_position.distance_to(_pin.global_position) < 2.3 and player.is_on_floor()


# --- the handcar -----------------------------------------------------------------------------------

func _x() -> float:
	return line.global_position.x


func begin() -> void:
	story.set("_busy", true)
	story.set("mode", "cart")
	var host: StageActor = story.get("host")
	var o: Vector3 = town.get("o")
	story.call("_hard", handcar, false)
	var c := handcar.global_position
	var seat := func() -> void:
		host.stop()
		host.global_position = handcar.global_position + Vector3(1.25, 0.86, 0)
		host.set_yaw(90.0)
		host.clip(&"idle")
		player.global_position = handcar.global_position + Vector3(-1.05, 0.86, 0)
		player.velocity = Vector3.ZERO
		_face_east()
	seat.call()
	await story.call("film", [
		{"from": c + Vector3(2.2, 2.0, 5.2), "to": c + Vector3(2.6, 1.9, 4.4), "look": c + Vector3(0, 1.4, 0), "time": 2.4, "fov": 50.0, "call": func() -> void:
			host.express(&"determined", 0.1)
			story.call("say", host, "stops", "She never stops.")},
		{"from": c + Vector3(-5.0, 2.4, 2.8), "to": c + Vector3(-3.0, 2.6, 3.2), "look": c + Vector3(3.0, 1.6, 0), "look_to": c + Vector3(16.0, 1.6, 0), "time": 2.6, "fov": 56.0, "call": func() -> void:
			story.call("after", 0.3, func() -> void: story.call("say", host, "pump", "So we don't either. Pump!"))
			handcar.create_tween().tween_method(func(k: float) -> void:
				handcar.global_position = c + Vector3(26.0 * k * k, 0, 0)
				_rock(sin(k * 26.0))
				seat.call(), 0.0, 1.0, 2.8)},
	])
	# On the line, a long way behind it.
	gap = START_GAP
	track = 1
	_z = SECOND_Z
	_u = 0.35
	_beam_t = 1.0
	_pushes = 0
	_chased = 0.0
	_throw_t = 3.4
	_clear()
	town.on_line(true)
	line.call("in_open")
	line.set("v", FAST)
	var fr: Node3D = story.get("freight")
	fr.visible = true
	player.set_physics_process(false)
	_place_cart()
	# Up behind and a little aside: the rails ahead are the game.
	_was_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.fov = 62.0
	_cam.far = 900.0
	_cam_at()
	_cam.current = true
	story.call("_loop", "train_loop", -14.0)
	story.call("_hint", "%s: pump, when your end is up" % story.call("key", &"jump"))
	story.set("_busy", false)


var _cam: Camera3D
var _was_cam: Camera3D
func _cam_at() -> void:
	var L := line.global_position
	var x := handcar.global_position.x
	var z := L.z + lerpf(SECOND_Z * 0.5, _z, 0.45)
	_cam.global_position = Vector3(x - 6.8, L.y + 5.0, z + 0.2)
	_cam.look_at(Vector3(x + 9.0, L.y + 0.9, z), Vector3.UP)


func _face_east() -> void:
	var vis := player.get_node(^"Visuals") as Node3D
	vis.rotation = Vector3(0, -PI * 0.5, 0)


## -1 your end down, 1 up.
func _rock(k: float) -> void:
	if _beam != null:
		_beam.rotation.z = -0.30 * k


func _place_cart() -> void:
	var fr: Node3D = story.get("freight")
	fr.global_position = line.global_position
	var x := _x() - 5.6 - gap
	handcar.global_position = Vector3(x, line.global_position.y + 0.9 * sin(PI * _hop), line.global_position.z + _z)
	handcar.rotation.x = 0.16 * sin(TAU * _hop)
	var dip := -0.10 * (1.0 - _beam_t)
	player.global_position = handcar.global_position + Vector3(-1.05, 0.86 + dip, 0)
	var host: StageActor = story.get("host")
	host.global_position = handcar.global_position + Vector3(1.25, 0.86 - 0.10 * _beam_t, 0)
	host.set_yaw(90.0)
	_face_east()
	(player.get_node(^"Visuals") as Node3D).rotation.x = -0.10 * (1.0 - _beam_t)


func beam_up() -> bool:
	return _beam_t >= 1.0


func _cart(delta: float) -> void:
	# Your end comes up by itself: he is on the other one.
	_beam_t = minf(1.0, _beam_t + delta / BEAM_BACK)
	if Input.is_action_just_pressed(&"jump"):
		player.call("swallow_jump")
		if _beam_t >= 1.0:
			_u = minf(1.0, _u + 0.17)
			_pushes += 1
			_beam_t = 0.0
			story.call("snd", "pump", handcar.global_position, 0.0, 10.0, 0.85 + 0.4 * _u)
			if _pushes == 4:
				story.call("_hint", "%s and %s: change rails" % [story.call("key", &"move_left"), story.call("key", &"move_right")])
		else:
			_u = maxf(0.0, _u - 0.06)
			story.call("snd", "knock", handcar.global_position, -8.0, 8.0)
	_rock(_beam_t * 2.0 - 1.0)
	_u = maxf(0.0, _u - 0.20 * delta)
	# Nopony chases it for ever: past three quarters of a minute the grade is with you.
	_chased += delta
	gap = clampf(gap - (lerpf(-3.4, 4.2, _u) + 4.5 * clampf((_chased - 40.0) / 25.0, 0.0, 1.0)) * delta, 0.0, START_GAP + 20.0)
	# The other rails.
	if _hop <= 0.0:
		var want := track
		if Input.is_action_pressed(&"move_left"):
			want = 0
		elif Input.is_action_pressed(&"move_right"):
			want = 1
		if want != track:
			track = want
			_hop = 0.001
			story.call("snd", "creak", handcar.global_position, -4.0, 10.0)
	else:
		_hop += delta / 0.42
		_z = lerpf(_z, 0.0 if track == 0 else SECOND_Z, smoothstep(0.0, 1.0, _hop))
		if _hop >= 1.0:
			_hop = 0.0
			_z = 0.0 if track == 0 else SECOND_Z
			story.call("snd", "rail_clack", handcar.global_position, 0.0, 10.0)
	line.set("v", FAST + 4.0 * _u)
	_place_cart()
	_cam_at()
	story.call("_smoke", delta, FAST, 6.0)
	story.call("_loop_at", -14.0 + 12.0 * (1.0 - gap / START_GAP))
	_throws(delta)
	if gap < 5.0 and _hop <= 0.0:
		_catch_up()


## Off the back of it, on to one pair of rails or the other: seen to land well ahead.
func _throws(delta: float) -> void:
	_throw_t -= delta
	if _throw_t <= 0.0 and gap > 20.0:
		_throw_t = lerpf(1.35, 2.3, clampf(gap / START_GAP, 0.0, 1.0))
		_count += 1
		# Mostly at you; now and then both rails but one after the other.
		var on := track if _count % 3 != 0 else 1 - track
		var id: StringName = [&"ap_case", &"barrel", &"ap_case", &"crate"][_count % 4]
		var n := GameProps.make(id)
		add_child(n)
		n.scale = Vector3.ONE * (1.9 if id == &"ap_case" else 1.15)
		GameProps.tint(n, [Color("ff8fb8"), Color("6fc3f0"), Color("ffd35c"), Color("b48cf0")][_count % 4])
		var from := Vector3(_x() - 5.0, line.global_position.y + 3.0, line.global_position.z)
		n.global_position = from
		things.append({"n": n, "k": 0.0, "z": line.global_position.z + (0.0 if on == 0 else SECOND_Z), "from": from, "up": 0.5 if id == &"crate" else 0.05})
		story.call("snd", "pie_fly", from, 2.0, 30.0)
	for t in things.duplicate():
		var n: Node3D = t.n
		if t.k < 1.0:
			t.k = minf(1.0, t.k + delta / 0.75)
			var k: float = t.k
			n.global_position = Vector3(n.global_position.x - 5.0 * delta, lerpf((t.from as Vector3).y, line.global_position.y + float(t.up), k) + 2.2 * sin(PI * k), lerpf((t.from as Vector3).z, t.z, k))
			n.rotation = Vector3(0, k * 3.0, (1.0 - k) * 6.0)
			if t.k >= 1.0:
				story.call("puff", n.global_position, 0.8, Color("e6a672"), 0.8, 0.7)
				story.call("snd", "thud", n.global_position, -4.0, 16.0)
		else:
			n.global_position.x -= float(line.get("v")) * delta
		var d := n.global_position - handcar.global_position
		if absf(d.x) < 1.7 and absf(d.z) < 1.4 and _hop < 0.15 and not t.has("hit"):
			t["hit"] = true
			_u = maxf(0.0, _u - 0.45)
			gap += 4.0
			story.call("snd", "bonk", handcar.global_position, 0.0, 12.0)
			get_tree().call_group(CameraRig.LENS_GROUP, &"add_trauma", 0.5)
			for i in 5:
				story.call("puff", n.global_position, 0.5, Color("e6a672"), 1.0, 0.6, Vector3(randf_range(-3, 0), 1, randf_range(-2, 2)))
			var tw := n.create_tween()
			tw.tween_property(n, "position", n.position + Vector3(-9, 4.0, 6.0 * (1.0 if track == 1 else -1.0)), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_callback(n.queue_free)
			things.erase(t)
		elif d.x < -30.0:
			n.queue_free()
			things.erase(t)


func _clear() -> void:
	for t in things:
		if is_instance_valid(t.n):
			(t.n as Node3D).queue_free()
	things.clear()


# --- up ------------------------------------------------------------------------------------------------

func _catch_up() -> void:
	story.set("_busy", true)
	_clear()
	var L := line.global_position
	var host: StageActor = story.get("host")
	track = 0
	_z = 0.0
	gap = 1.6
	_place_cart()
	var roof := L + Vector3(-1.6, 3.8, 0)
	await story.call("film", [
		{"from": L + Vector3(-13.0, 3.0, 5.0), "to": L + Vector3(-11.0, 3.4, 4.6), "look": L + Vector3(-5.0, 2.0, 0), "time": 2.6, "fov": 54.0, "call": func() -> void:
			host.express(&"grin", 0.1)
			story.call("say", host, "go", "I'll keep her steady. Go!")},
		{"from": L + Vector3(1.5, 6.4, 5.4), "to": L + Vector3(2.4, 6.0, 4.6), "look": L + Vector3(-4.0, 3.4, 0), "look_to": roof + Vector3(0, 0.9, 0), "time": 1.7, "fov": 54.0, "call": func() -> void:
			var a := player.global_position
			story.call("your_clip", &"jump")
			player.create_tween().tween_method(func(k: float) -> void:
				player.global_position = a.lerp(roof, k) + Vector3(0, 1.6 * sin(PI * k), 0), 0.0, 1.0, 0.8)
			story.call("after", 0.8, func() -> void:
				story.call("your_clip", &"idle")
				story.call("snd", "thud", roof, 0.0, 12.0))},
	])
	if _cam != null:
		_was_cam.current = true
		_cam.queue_free()
		_cam = null
	story.call("_loop", "roof_wind", -9.0)
	line.set("v", ROOF_V)
	var cars: Array = story.get("cars")
	for c: Node3D in cars:
		story.call("_hard", c, true)
	_set_car(0)
	_next = 2.5
	_count = 0
	_pulled = false
	_down = false
	(player.get_node(^"Visuals") as Node3D).rotation = Vector3(0, -PI * 0.5, 0)
	_put_on(0)
	player.set_physics_process(true)
	story.set("mode", "roofs")
	story.set("_busy", false)
	story.call("_hint", "%s: jump. Get to the front." % story.call("key", &"jump"))


func _set_car(i: int) -> void:
	_car_now = i


func _put_on(i: int) -> void:
	var cars: Array = story.get("cars")
	var p: Vector3 = (cars[i] as Node3D).global_position + Vector3(-2.6 if i > 0 else -1.6, 3.95, 0)
	if story.CARS[i] == &"ap_flat":
		p.y = cars[i].global_position.y + 2.75
		p.z -= 0.6
	elif story.CARS[i] == &"ap_tank":
		p.y -= 0.2
	town.get("ranch").call("_place_player", p, -PI * 0.5)


func _roofs(delta: float) -> void:
	var L := line.global_position
	var p := player.global_position
	story.call("_smoke", delta, ROOF_V, 8.0)
	var i := clampi(roundi((p.x - L.x) / PITCH), 0, HERS)
	if player.is_on_floor() and p.y > L.y + 1.05 and absf(p.x - L.x - i * PITCH) < 4.6:
		_set_car(i)
	if p.y < L.y + 0.85 and not _down:
		_fell()
		return
	# Low bridges for a pony: a bar to jump, a spout to go round. One bell, a long way off.
	_next -= delta
	if _next <= 0.0 and i < HERS and not _pulled:
		_next = 4.0
		_count += 1
		var arm := _count % 2 == 1
		var n := GameProps.make(&"ap_arm" if arm else &"ap_crane")
		add_child(n)
		var side := 1.0 if (_count / 2) % 2 == 0 else -1.0
		n.global_position = L + Vector3(p.x - L.x + ROOF_V * 4.2, 0, 0)
		if not arm and side < 0.0:
			n.rotation.y = PI
		things.append({"n": n, "arm": arm, "side": side})
		story.call("snd", "dinner_bell", n.global_position, 6.0, 40.0)
	for t in things.duplicate():
		var n: Node3D = t.n
		var was := n.global_position.x
		n.global_position.x -= float(line.get("v")) * delta
		if was > p.x and n.global_position.x <= p.x and not t.has("hit"):
			var hit := p.y < L.y + 4.30 and p.y + 1.7 > L.y + 4.0 if t.arm else (p.z - L.z) * float(t.side) > 0.02 and p.y > L.y + 2.0
			if hit:
				t["hit"] = true
				_bonk()
		if n.global_position.x < L.x - 60.0:
			n.queue_free()
			things.erase(t)
	_steam(delta, p)
	# Somepony is in there.
	if i == HERS:
		_knock_t -= delta
		if _knock_t <= 0.0:
			_knock_t = 1.7
			var car: Node3D = story.get("cars")[HERS]
			for k in 3:
				story.call("after", 0.17 * k, func() -> void: story.call("snd", "knock", car.global_position + Vector3(0, 2, 0), 4.0, 12.0))


## On 1.5 s, off 1.7: seen from a car away.
var _vent_t := 0.0
var _vent_puff := 0.0
var _vent_was := false
func steam_on() -> bool:
	return fmod(_vent_t, 3.2) < 1.5


func _steam(delta: float, p: Vector3) -> void:
	_vent_t += delta
	_vent_puff -= delta
	var on := steam_on()
	var fresh := on and not _vent_was
	_vent_was = on
	if not on:
		return
	var puffs := _vent_puff <= 0.0
	if puffs:
		_vent_puff = 0.07
	for i in VENTS:
		var at := (story.get("cars")[i] as Node3D).global_position + Vector3(VENT_X, ROOF + 0.35, 0)
		var d := at.x - p.x
		if absf(d) > 26.0:
			continue
		if fresh:
			story.call("snd", "steam", at, 2.0, 10.0)
		if puffs:
			for z: float in [-0.7, 0.0, 0.7]:
				story.call("puff", at + Vector3(0, 0, z * 0.3), 0.5, Color("fffaf2"), 2.6, 0.55, Vector3(-1.2, 0, z))
		if absf(d) < 0.75 and p.y < at.y + 1.6 and not _down and player.is_on_floor():
			_bonk()


func _bonk() -> void:
	story.call("snd", "bonk", player.global_position, 3.0, 12.0)
	player.call("stumble", 1.0)
	player.velocity = Vector3(-7.5, 3.0, 0)
	get_tree().call_group(CameraRig.LENS_GROUP, &"add_trauma", 0.6)
	for i in 5:
		story.call("puff", player.global_position + Vector3(0, 1.6, 0), 0.16, Color("ffe27a"), 0.8, 0.6, Vector3(randf_range(-2, 2), 1, randf_range(-2, 2)))


## Off it: a puff of dust, and she is back on the last roof she had.
var _falls := 0
var _fell_from := -1
func _fell() -> void:
	_down = true
	story.call("snd", "thud", player.global_position, 0.0, 12.0)
	story.call("puff", player.global_position, 1.2, Color("e6a672"), 0.8, 0.8, Vector3(-3, 0, 0))
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	var ranch: Node = town.get("ranch")
	await ranch.call("_palace_fade_to", 1.0, 0.16)
	# Four times off the same car and she is helped over.
	_falls = _falls + 1 if _fell_from == _car_now else 1
	_fell_from = _car_now
	if _falls >= 4 and _car_now < HERS:
		_set_car(_car_now + 1)
	_put_on(_car_now)
	for t in things:
		(t.n as Node3D).queue_free()
	things.clear()
	_next = 3.0
	player.set_physics_process(true)
	await ranch.call("_palace_fade_to", 0.0, 0.3)
	_down = false


# --- the door --------------------------------------------------------------------------------------------

func pull_pin() -> void:
	if _pulled:
		return
	_pulled = true
	_ending()


func _process(delta: float) -> void:
	if story == null or player == null:
		return
	var mode := String(story.get("mode"))
	if _front_v > 0.0:
		var cars: Array = story.get("cars")
		for i in range(HERS + 1, cars.size()):
			(cars[i] as Node3D).position.x += _front_v * delta
	if bool(story.get("_busy")) or Cinematic.is_playing():
		return
	if mode == "cart":
		_cart(delta)
	elif mode == "roofs":
		_roofs(delta)


func _ending() -> void:
	story.set("_busy", true)
	_clear()
	var L := line.global_position
	var cars: Array = story.get("cars")
	var car: Node3D = cars[HERS]
	var host: StageActor = story.get("host")
	var C := car.global_position
	var her := StageActor.spawn(story, &"scootaloo", C + Vector3(0, 1.2, -0.3))
	story.set("her", her)
	her.set_yaw(180.0)
	her.express(&"worried", 0.0)
	var door := car.find_child("Door", true, false) as Node3D
	# Eyes in the last car of those that go on.
	var eyes: Array[Node3D] = []
	for k in 7:
		var e := GameProps.make(&"ef_eyes")
		(cars[HERS + 1] as Node3D).add_child(e)
		e.position = Vector3(-4.10, 1.53 + 0.383 * [2, 4, 1, 3, 4, 2, 3][k], -0.99 + 0.33 * k)
		e.rotation.y = -PI * 0.5
		e.scale = Vector3.ONE * 0.95
		e.visible = false
		eyes.append(e)
	var dark: MeshInstance3D = town.black_box(Vector3(8.0, 2.1, 2.6), Vector3(0.05, 2.32, 0))
	(cars[HERS + 1] as Node3D).add_child(dark)
	player.global_position = _pin.global_position + Vector3(-1.5, 0.05, -0.25)
	var you := C + Vector3(1.5, -0.05, 4.4)
	var him := C + Vector3(-2.6, -0.05, 4.2)
	await story.call("film", [
		{"from": _pin.global_position + Vector3(0.9, 0.9, 1.9), "to": _pin.global_position + Vector3(0.7, 0.8, 1.6), "look": _pin.global_position + Vector3(-0.3, 0.45, 0), "time": 1.5, "fov": 44.0, "call": func() -> void:
			story.call("after", 0.35, func() -> void:
				var rod := _pin.find_child("Pin", true, false) as Node3D
				rod.create_tween().tween_property(rod, "position:y", 0.42, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				story.call("snd", "clunk", _pin.global_position, 6.0, 14.0))},
		# The front of it does not notice. The back of it looks back.
		{"from": C + Vector3(2.6, 4.75, 1.25), "to": C + Vector3(3.6, 4.4, 1.15), "look": C + Vector3(6.4, 2.6, 0), "look_to": C + Vector3(17.0, 2.4, 0), "time": 5.2, "fov": 46.0, "fov_to": 28.0, "call": func() -> void:
			_front_v = 0.35
			var go := create_tween()
			go.tween_interval(1.4)
			go.tween_property(self, "_front_v", 7.0, 4.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			line.create_tween().tween_property(line, "v", 0.0, 7.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			for k in eyes.size():
				story.call("after", 0.7 + 0.14 * k, func() -> void: eyes[k].visible = true)
			story.call("after", 0.4, func() -> void: story.call("snd", "freight_whistle", C + Vector3(40, 3, 0), 4.0, 40.0))},
		{"from": C + Vector3(-9.0, 1.6, 8.5), "to": C + Vector3(-5.0, 1.7, 7.6), "look": C + Vector3(0, 2.2, 0), "time": 3.2, "fov": 50.0, "call": func() -> void:
			story.call("_loop", "", 0.0)
			story.call("snd", "steam", C, 2.0, 16.0)},
		# The door.
		{"from": C + Vector3(1.0, 1.7, 6.6), "to": C + Vector3(0.6, 1.9, 5.0), "look": C + Vector3(0, 2.1, 0), "time": 4.0, "fov": 46.0, "call": func() -> void:
			line.set("v", 0.0)
			player.visible = false
			story.call("after", 0.7, func() -> void:
				story.call("snd", "door_slide", C, 6.0, 14.0)
				door.create_tween().tween_property(door, "position:x", door.position.x + 2.25, 1.1).set_trans(Tween.TRANS_SINE))
			her.clip(&"sit", 0.0)
			story.call("after", 2.4, func() -> void: her.clip(&"idle", 0.3))},
		story.call("face_shot", her, 0.35, 2.1, 3.4, func() -> void:
			her.express(&"gasp", 0.1)
			story.call("after", 0.4, func() -> void:
				her.express(&"happy", 0.3)
				story.call("say", her, "here", "Are we there?"))),
		story.call("face_shot", her, -0.3, 1.7, 3.6, func() -> void:
			her.express(&"happy", 0.1)
			story.call("say", her, "picked", "They said a family picked me.")),
		{"time": 2.6, "fov": 40.0, "dof": "look", "setup": func() -> Dictionary:
			player.visible = true
			player.global_position = you
			(player.get_node(^"Visuals") as Node3D).rotation = Vector3(0, story.call("yaw_to", you, C), 0)
			host.global_position = him
			host.face(C)
			host.clip(&"idle", 0.0)
			host.express(&"sad", 0.0)
			return {"from": C + Vector3(-0.4, 2.0, 0.9), "look": (you + him) * 0.5 + Vector3(0, 1.3, 0), "fov": 56.0, "dof": null}},
		story.call("face_shot", her, 0.2, 1.6, 3.2, func() -> void:
			her.express(&"grin", 0.15)
			story.call("say", her, "house", "So which house is mine?")),
		{"time": 2.0, "fov": 38.0, "dof": "look", "from": you + Vector3(-0.9, 1.6, -2.3), "look": you + Vector3(0, 1.4, 0)},
		story.call("face_shot", host, 0.4, 1.9, 4.2, func() -> void:
			host.express(&"sad", 0.0)
			story.call("after", 1.6, func() -> void:
				host.express(&"happy", 0.5)
				story.call("say", host, "pie", "...You like pie?"))),
	])
	for e in eyes:
		e.queue_free()
	dark.queue_free()
	line.set("v", 0.0)
	_front_v = 0.0
	story.call("_loop", "", 0.0)
	_done()


func _done() -> void:
	story.call("set_flag", "apple_done")
	var cars: Array = story.get("cars")
	for i in cars.size():
		story.call("_hard", cars[i], false)
		(cars[i] as Node3D).position.x = story.car_x(i)
	var door := (cars[HERS] as Node3D).find_child("Door", true, false) as Node3D
	door.position.x = 0.0
	(_pin.find_child("Pin", true, false) as Node3D).position.y = 0.0
	(story.get("freight") as Node3D).visible = false
	handcar.visible = false
	town.on_line(false)
	town.set("hour", 0.92)
	town.set("clock_at", 18.5)
	story.set("mode", "")
	await _supper()


## Back in town, the sun nearly down: pie, and a ramp off the porch.
func _supper() -> void:
	var her: StageActor = story.get("her")
	var host: StageActor = story.get("host")
	var a: Vector3 = story.call("on_ground", 3.0, 13.6)
	var you: Vector3 = story.call("on_ground", 0.9, 14.3)
	var him: Vector3 = story.call("on_ground", 5.1, 14.4)
	her.visible = true
	her.global_position = a
	her.face(a + Vector3(-0.4, 0, 4.0))
	her.clip(&"idle", 0.0)
	host.global_position = him
	host.face(a)
	host.clip(&"idle", 0.0)
	host.express(&"happy", 0.0)
	town.get("ranch").call("_place_player", you, story.call("yaw_to", you, a))
	var scoot := GameProps.make(&"scooter")
	(story.get("_cues") as Node3D).add_child(scoot)
	scoot.global_position = a + Vector3(0.9, 0, -0.7)
	await story.call("film", [
		{"from": town.at(1.6, 19.6, 1.9), "to": town.at(2.0, 18.4, 1.6), "look": a + Vector3(0, 0.95, 0), "time": 3.4, "fov": 48.0, "call": func() -> void:
			story.call("_splat", her)
			her.clip(&"laugh")
			her.express(&"laugh", 0.1)
			story.call("snd", "tada", a, -8.0, 10.0)},
		story.call("face_shot", her, 0.3, 1.8, 3.0, func() -> void:
			story.call("_wipe")
			her.clip(&"idle")
			her.express(&"grin", 0.1)
			story.call("say", her, "yours", "Can it be your house?")),
		story.call("face_shot", host, -0.5, 1.9, 3.6, func() -> void:
			host.express(&"neutral", 0.2)
			story.call("say", host, "tomorrow", "There's another one tomorrow.")),
	])
	story.call("_wipe")
	her.express(&"happy", 0.2)
	town.get("ranch").call("_place_player", you, 0.0)
	story.set("_busy", false)


## She goes where you go, till the train.
func walk_her(delta: float) -> void:
	var her: StageActor = story.get("her")
	if her == null or not her.visible:
		return
	var to := player.global_position - her.global_position
	var d := Vector2(to.x, to.z).length()
	if d > 2.6:
		var v := clampf((d - 2.2) * 2.4, 1.0, 8.4)
		var step := Vector3(to.x, 0, to.z).normalized() * v * delta
		var o: Vector3 = town.get("o")
		var q := her.global_position + step
		her.global_position = story.call("on_ground", q.x - o.x, q.z - o.z)
		her.rotation.y = lerp_angle(her.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-9.0 * delta))
		her.clip(&"gallop" if v > 4.0 else &"trot")
	else:
		her.clip(&"idle")
