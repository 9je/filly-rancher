extends Node3D
## TWITCHY TAIL. Pinkie's own story, once she lives with you: when her tail twitches, something is about to fall.
## Three days, on the lawn behind Sunny Acres.
## Day 1: her best mattress on a trolley, and you push it under whatever comes: a teapot, a piano, a bath.
## Day 2: the sun is behind a cloud, so no shadows. She turns to where it will land; how often the tail goes is how far.
## Day 3: the tail will not stop, and nothing falls. Walk her round the lawn: it goes faster the nearer you are to
## whatever it is. It is not up there. (The pipes from sunny_back.gd run right under this lawn.)
## She leaves the mattress there. It stays there.
## vars tail_n (days done), tail_day; flags tail_done.

const Steps := preload("res://systems/steps.gd")
const HeldStill := preload("res://world/held_still.gd")
const CallsYou := preload("res://world/calls_you.gd")
const Turns := preload("res://world/kept_turns.gd")
const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const CanonSpots := preload("res://encounters/canon_spots.gd")
const TailCarry := preload("res://actors/pony/tail_carry.gd")

const HER := &"pinkiepie"
const DAY := 1
const COUNT := 3
const PAY := 15

## The lawn, and how much of it things fall on.
const LAWN := Vector2(-108.5, -6.5)
const ROUND := 6.5
## Where it is on the third day: over the pipe.
const UNDER := Vector2(-107.0, -0.6)
const NEAR := 1.7

const HIGH := 24.0
## The middle of the bed is this far in front of you.
const PUSH := 1.65
const BED_TOP := 0.8
const CATCH := 1.65

## What falls: how it breaks, how wide its shadow is.
const THINGS := {
	&"tw_pillow": ["", 0.6], &"tw_teapot": ["tw_china", 0.5], &"tw_piano": ["tw_piano", 1.0], &"tw_tub": ["tw_china", 0.9],
	&"tw_fish": ["", 0.5], &"tw_anvil": ["tw_anvil", 0.7]}
## An anvil is the one to let go by.
const DAYS: Array = [
	[&"tw_pillow", &"tw_teapot", &"tw_fish", &"tw_anvil", &"tw_piano", &"tw_pillow", &"tw_tub", &"tw_anvil", &"tw_teapot", &"tw_piano"],
	[&"tw_pillow", &"tw_teapot", &"tw_tub", &"tw_fish", &"tw_piano", &"tw_teapot", &"tw_piano"]]
## How far off one, two and three twitches are.
const STEPS: Array[float] = [2.4, 4.4, 6.4]

enum { OFF, WAITS, BUSY, PLAY, SEEK, AFTER }

var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var her: StageActor
var n := 0
## The probe reads these: what is in the air, where it will be, and what you caught.
var falling: Node3D
var lands := Vector3.ZERO
var caught := 0
var missed := 0
var bed_at := Vector3.ZERO

var _phase := 0
var _day := 0
var _set: Node3D
var _bed: Node3D
var _tail: SkeletonModifier3D
var _doubles: Array = []
var _lead: Marker3D
var _cues: Node3D
var _call_t := 0.0
var _yaw := 0.0
var _flat := 0.0
var _heap := 0
var _beat := 0.0
var _kept: Node3D
var _wrong := 0.0


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "TwitchyTail"
	ranch = ranch_
	player = player_
	_lead = Marker3D.new()
	add_child(_lead)


func _story() -> Object:
	return ranch.call("get_story")


func _var(id: String, d: Variant) -> Variant:
	return _story().call("get_var", id, d)


func _has(f: String) -> bool:
	return bool(_story().call("has_flag", f))


func _g(at: Vector2, up := 0.0) -> Vector3:
	return (ranch.call("_ground_point", Vector3(at.x, 3.0, at.y)) as Vector3) + Vector3(0, up, 0)


func _far(at: Vector3) -> float:
	return Vector2(at.x - player.global_position.x, at.z - player.global_position.z).length()


func _penned() -> bool:
	for s: Node3D in ranch.call("_plot_slots"):
		var pen := s.call("get_built") as Pen
		if pen == null:
			continue
		for i: PonyInstance in pen.ponies():
			if StringName(i.data_id) == HER:
				return true
	return false


## By day, one a day; never on the Steward's side of things.
static func due(phase: int, day: int, done: int, last_day: int, steward: bool) -> bool:
	return phase == DAY and done < COUNT and day > last_day and not steward


## Where the tail says: she faces it, `times` twitches off.
static func told(from: Vector3, yaw: float, times: int) -> Vector3:
	return from + Vector3(-sin(yaw), 0, -cos(yaw)) * STEPS[clampi(times, 1, 3) - 1]


## Seconds from one twitch to the next, on the last day.
static func beat(far: float) -> float:
	return clampf(0.32 + far * 0.13, 0.4, 2.0)


func _due() -> bool:
	# Fluttershy has her picnic on this lawn until you have met her. (Or she is yours, or gone: no picnic.)
	return _story() != null and not StageActor.out_there(get_tree(), HER) and (_has(String(CanonSpots.flag(&"fluttershy"))) or (ranch.call("_owned_named_ids") + ranch.call("_delivered_named_ids")).any(func(i: Variant) -> bool: return str(i) == "fluttershy")) and due(_phase, _day, int(_var("tail_n", 0)), int(_var("tail_day", -1)), String(_var("reveal_route", "")) == "steward") and _penned() and Turns.may(_story(), "tail", _day)


func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null:
		return
	_keep_bed()
	if state in [BUSY, PLAY, SEEK]:
		if state != BUSY and (phase > DAY + 1 or _far(_g(LAWN)) > 34.0):
			_strike()
		return
	n = int(_var("tail_n", 0))
	var far := _far(_g(LAWN))
	match state:
		OFF:
			if far < 55.0 and _due() and bool(ranch.call("scene_free")) and StageActor.may_stand(HER):
				_lay()
		WAITS:
			if far > 75.0 or not _due():
				_strike()
			else:
				_away()
		AFTER:
			if _far(her.global_position) > 30.0 or phase > DAY + 1 or day != int(_var("tail_day", -1)):
				_strike()


## Where she left it.
func _keep_bed() -> void:
	var want := _has("tail_done") and state == OFF
	if want and _kept == null:
		_kept = _prop(self, &"tw_mattress", _g(UNDER, -0.42), 0.35)
		(_kept.find_child("Cart", true, false) as Node3D).visible = false
	elif not want and _kept != null:
		_kept.queue_free()
		_kept = null


func _prop(on: Node3D, id: StringName, at: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var m := GameProps.make(id)
	on.add_child(m)
	m.global_position = at
	m.rotation.y = yaw
	m.scale = Vector3.ONE * size
	return m


func _lay() -> void:
	state = WAITS
	_set = Node3D.new()
	add_child(_set)
	her = StageActor.spawn(_set, HER, _g(LAWN + Vector2(4.5, 0)))
	her.face(_g(LAWN + Vector2(20, -4)))
	her.express(&"happy" if n < 2 else &"worried", 0.0)
	_tail = TailCarry.attach(her.body)
	_bed = _prop(_set, &"tw_mattress", _g(LAWN + Vector2(1.6, 2.6)), 0.5)
	_call_t = 1.0
	_beat = 0.0
	_away()


## The one in the pen is away meanwhile.
func _away() -> void:
	for x: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var p := x as Pony
		if p == null or p.get_data() == null or StringName(p.get_data().id) != HER or p.is_stock():
			continue
		if _doubles.any(func(e: Array) -> bool: return is_instance_valid(e[0]) and e[0] == p):
			continue
		_doubles.append([p])
		StageActor.put_away(p)


func _strike() -> void:
	for e: Array in _doubles:
		if is_instance_valid(e[0]):
			StageActor.bring_back(e[0])
	_doubles = []
	her = null
	_tail = null
	_bed = null
	falling = null
	if _set != null:
		_set.queue_free()
	_set = null
	state = OFF


func lead() -> Node3D:
	if _story() == null or state > WAITS or not _due():
		return null
	_lead.global_position = _g(LAWN + Vector2(4.5, 0))
	return _lead


# --- E --------------------------------------------------------------------------------------------------------------

func offer(_from: Vector3) -> String:
	if Cinematic.is_playing() or her == null:
		return ""
	if state == SEEK:
		return "listen here"
	return ["push Pinkie's bed", "read Pinkie's tail", "walk with Pinkie"][n] if state == WAITS and _far(her.global_position) < 3.2 else ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	if state == SEEK:
		_listen()
	else:
		_start()
	return true


# --- the tail ---------------------------------------------------------------------------------------------------------

## One twitch: straight up, and a shiver.
func _twitch(loud := -4.0) -> void:
	if _tail == null or _set == null:
		return
	SceneSound.play(ranch, &"tw_wiggle", loud, randf_range(0.95, 1.06))
	var tw := _set.create_tween()
	tw.tween_method(func(u: float) -> void:
		if is_instance_valid(_tail):
			_tail.set("carry", 3.6 * sin(PI * u))
			_tail.set("phase", u * 3.0), 0.0, 1.0, 0.36)


func _process(delta: float) -> void:
	if her == null or Cinematic.is_playing():
		return
	match state:
		WAITS:
			_call_t -= delta
			if _call_t <= 0.0 and _far(her.global_position) < 20.0:
				_call_t = 9.0 if n < 2 else 5.0
				_twitch()
				if CallsYou.may(ranch, her):
					BarkScript.pop(her, ["Twitchy tail! Take cover!", "No shadows! Watch my tail!", "It won't stop."][n], 3.4, HER)
		PLAY:
			_push(delta)
		SEEK:
			_walk(delta)


# --- days one and two: the bed ----------------------------------------------------------------------------------------

func _push(delta: float) -> void:
	_flat = maxf(0.0, _flat - delta)
	var want := player.global_rotation.y
	_yaw = lerp_angle(_yaw, want, 1.0 - exp(-delta * (2.0 if _flat > 0.0 else 9.0)))
	var to := player.global_position + Vector3(-sin(_yaw), 0, -cos(_yaw)) * PUSH
	to = _g(Vector2(to.x, to.z))
	# An anvil in it, and it drags.
	bed_at = to if _flat <= 0.0 else bed_at.move_toward(to, delta * 2.2)
	_bed.global_position = bed_at
	_bed.rotation.y = _yaw


func _start() -> void:
	state = BUSY
	_cues = Node3D.new()
	add_child(_cues)
	her.face(player.global_position)
	var hidden := StageActor.clear_view(ranch, [her.global_position + (player.global_position - her.global_position).normalized() * 3.0 + Vector3(0, 1.2, 0)], her.global_position + Vector3(0, 0.8, 0), [self, player])
	var shots: Array = [
		{"time": 4.2, "fov": 34.0, "ease": "hold", "dof": "look", "setup": _on_her.bind(0.6, 2.8),
			"call": func() -> void:
				her.express([&"grin", &"happy", &"worried"][n], 0.1)
				_after(0.3, _twitch)
				_after(0.7, _twitch)
				_after(0.9, func() -> void: _speak(["falls", "watch", "stop"][n], ["When my tail twitches, stuff falls!", "I point. My tail counts.", "Something's falling. Right now."][n]))}]
	if n == 2:
		# Is it?
		shots.append({"from": _g(LAWN + Vector2(5, 4), 1.2), "look": _g(LAWN + Vector2(-9, -6), 13.0), "to": _g(LAWN + Vector2(5, 4), 1.35), "time": 3.4, "fov": 52.0, "ease": "linear"})
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	StageActor.restore_set(hidden)
	player.visible = true
	if is_instance_valid(_cues):
		_cues.queue_free()
	_cues = null
	if her == null:
		return
	her.clip(&"idle")
	caught = 0
	missed = 0
	_heap = 0
	if n == 2:
		_beat = 0.5
		state = SEEK
		return
	her.global_position = _g(LAWN + (Vector2(0, -ROUND - 1.6) if n == 0 else Vector2.ZERO))
	her.face(_g(LAWN + Vector2(0, 6)))
	_yaw = player.global_rotation.y
	bed_at = _bed.global_position
	state = PLAY
	_rain()


func _on_her(side: float, back: float) -> Dictionary:
	player.visible = false
	var at := her.face_point()
	var b := Basis(Vector3.UP, her.global_rotation.y + PI)
	return {"from": at + b * Vector3(side, 0.05, back), "look": at}


func _after(secs: float, f: Callable) -> void:
	var tw := (_cues if _cues != null else _set).create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


func _speak(take: String, text: String) -> void:
	her.speak("pinkiepie/tail_" + take, text, Cinematic.shared(get_tree()))


func _wait(secs: float) -> bool:
	await HeldStill.secs(self, secs)
	return state == PLAY and her != null


func _rain() -> void:
	if not await _wait(1.2):
		return
	var list: Array = DAYS[n]
	for i in list.size():
		var id: StringName = list[i]
		var hang := lerpf(3.3, 2.5, float(i) / (list.size() - 1)) if n == 0 else 1.5
		if n == 0:
			lands = _spot()
			her.face(lands)
			_twitch()
		else:
			var times := 1 + randi() % 3
			var turn := randf() * TAU
			var was := her.rotation.y
			var tw := _set.create_tween()
			tw.tween_method(func(u: float) -> void: her.rotation.y = lerp_angle(was, turn, u), 0.0, 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			lands = told(her.global_position, turn, times)
			lands = _g(Vector2(lands.x, lands.z))
			if not await _wait(0.6):
				return
			for k in times:
				_twitch()
				if not await _wait(0.5):
					return
			# Time to get there.
			if not await _wait(1.9 - 0.12 * i):
				return
		if id == &"tw_anvil":
			BarkScript.pop(her, "Not the anvil!", 2.2, HER)
		elif id == &"tw_fish" and n == 1:
			BarkScript.pop(her, "Him again!", 2.2, HER)
		await _fall(id, hang)
		if state != PLAY or her == null:
			return
		if not await _wait(0.7 if n == 0 else 1.2):
			return
	_day_done()


## Somewhere you can be in time.
func _spot() -> Vector3:
	for k in 30:
		var a := randf() * TAU
		var at := LAWN + Vector2(cos(a), sin(a)) * ROUND * sqrt(randf())
		var d := at.distance_to(Vector2(bed_at.x, bed_at.z))
		if d > 3.0 and d < 8.0:
			return _g(at)
	return _g(LAWN)


## A shadow, not a ring: dark in the middle, soft at the rim.
static var _blob_tex: GradientTexture2D


static func _blob() -> GradientTexture2D:
	if _blob_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
		_blob_tex = GradientTexture2D.new()
		_blob_tex.gradient = g
		_blob_tex.fill = GradientTexture2D.FILL_RADIAL
		_blob_tex.fill_from = Vector2(0.5, 0.5)
		_blob_tex.fill_to = Vector2(1.0, 0.5)
		_blob_tex.width = 128
		_blob_tex.height = 128
	return _blob_tex


func _fall(id: StringName, hang: float) -> void:
	var m := _prop(_set, id, lands + Vector3(0, HIGH, 0), randf() * TAU)
	if id == &"tw_pillow":
		GameProps.tint(m, [Color("ff9ccf"), Color("8fd0ff"), Color("ffe08a")][_heap % 3])
	m.set_meta(&"id", id)
	falling = m
	var wide: float = THINGS[id][1]
	var shade := GroundCue.make(Color(0.1, 0.07, 0.2, 0.8), 0.3, 0.0)
	shade.texture_albedo = _blob()
	shade.texture_emission = null
	_set.add_child(shade)
	shade.global_position = lands
	SceneSound.play(ranch, &"fall_whistle", -9.0, clampf(1.9 / hang, 0.6, 1.3))
	var spin := Vector3(randf_range(-2.0, 2.0), randf_range(-3.0, 3.0), randf_range(-2.0, 2.0)) * (0.0 if id == &"tw_fish" else 1.0)
	var t := 0.0
	var got := false
	while t < hang:
		await HeldStill.frame(self)
		if not is_inside_tree():
			return
		if get_tree().paused:
			continue
		if not is_instance_valid(m) or state != PLAY:
			return
		t += get_process_delta_time()
		var u := minf(1.0, t / hang)
		m.global_position = lands + Vector3(0, HIGH * (1.0 - u * u), 0)
		m.rotation = spin * (1.0 - u)
		GroundCue.set_radius(shade, wide * lerpf(0.5, 1.5, u))
		if m.global_position.y < bed_at.y + BED_TOP + 0.25 and Vector2(bed_at.x - lands.x, bed_at.z - lands.z).length() < CATCH:
			got = true
			break
	shade.queue_free()
	falling = null
	if got:
		_catch(id, m)
	else:
		_crash(id, m)


func _catch(id: StringName, m: Node3D) -> void:
	# The bed gives.
	var tw := _bed.create_tween()
	tw.tween_property(_bed, "scale", Vector3(1.12, 0.6, 1.12), 0.08)
	tw.tween_property(_bed, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if id == &"tw_anvil":
		_flat = 2.6
		SceneSound.play(ranch, &"tw_anvil", -2.0, 0.8)
		her.express(&"oh", 0.1)
		BarkScript.pop(her, "My good bed!", 2.4, HER)
		m.reparent(_bed)
		_after(2.5, func() -> void:
			if is_instance_valid(m):
				m.queue_free())
		return
	caught += 1
	SceneSound.play(ranch, &"pinkie_boing", 0.0)
	her.clip(&"hop")
	her.express(&"happy", 0.1)
	(ranch.call("vanishing_cabinet").get("pay") as Callable).call(PAY)
	# Off it goes again, onto the pile at the side.
	var from := m.global_position
	var to := _g(LAWN + Vector2(-ROUND - 2.4 + 1.5 * (_heap % 2), -4.8 + 1.7 * (_heap / 2)))
	_heap += 1
	var fly := m.create_tween()
	fly.tween_method(func(u: float) -> void:
		m.global_position = from.lerp(to, u) + Vector3(0, sin(PI * u) * 4.0, 0)
		m.rotation = Vector3(TAU * u if id != &"tw_fish" else 0.0, 0.6, 0), 0.0, 1.0, 1.1)
	if id == &"tw_piano":
		fly.tween_callback(func() -> void: SceneSound.play(ranch, &"tw_piano", -20.0, 1.3))


func _crash(id: StringName, m: Node3D) -> void:
	m.global_position = lands
	var how := String(THINGS[id][0])
	if how == "":
		# A pillow. And he is fine; he is always fine.
		m.rotation = Vector3(0, 0.5, 0)
		SceneSound.play(ranch, &"rump_thud", -8.0, 1.3)
		if id == &"tw_fish":
			BarkScript.pop(her, "He's fine!", 2.4, HER)
		return
	SceneSound.play(ranch, StringName(how), 0.0)
	_dust(lands)
	m.rotation = Vector3(0.35, randf() * TAU, -0.3)
	m.global_position.y -= 0.22
	if id != &"tw_anvil":
		missed += 1
		her.express(&"oh", 0.1)
		if missed == 1:
			BarkScript.pop(her, "That was somepony's!", 2.4, HER)


func _dust(at: Vector3) -> void:
	for i in 7:
		var b := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.28
		s.height = 0.5
		s.radial_segments = 10
		s.rings = 5
		b.mesh = s
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.93, 0.88, 0.78)
		b.material_override = mat
		_set.add_child(b)
		b.global_position = at + Vector3(0, 0.2, 0)
		var a := TAU * i / 7.0
		var tw := b.create_tween().set_parallel()
		tw.tween_property(b, "global_position", at + Vector3(cos(a) * 1.7, 0.5 + 0.3 * (i % 2), sin(a) * 1.7), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector3.ONE * 0.02, 0.55).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(b.queue_free)


func _day_done() -> void:
	_story().call("set_var", "tail_n", n + 1)
	_story().call("set_var", "tail_day", _day)
	state = AFTER
	her.clip(&"hop")
	her.express(&"happy", 0.1)
	var all := missed == 0
	SceneSound.play(ranch, &"party_horn" if all else &"okay_sparkle", -4.0)
	BarkScript.pop(her, ("Not one crack!" if all else "Same time tomorrow?") if n == 0 else ("You speak tail!" if all else "My tail likes you."), 3.4, HER)


# --- day three: not up there --------------------------------------------------------------------------------------------

func _walk(delta: float) -> void:
	_wrong = maxf(0.0, _wrong - delta)
	# At your shoulder, tail and all.
	var goal := player.global_position + player.global_basis * Vector3(1.5, 0, 0.5)
	goal = _g(Vector2(goal.x, goal.z))
	var was := her.global_position
	var at := was.lerp(goal, 1.0 - exp(-delta * 3.0))
	her.global_position = _g(Vector2(at.x, at.z))
	var go := (her.global_position - was) * Vector3(1, 0, 1)
	var quick := go.length() / maxf(delta, 0.001)
	if quick > 0.5:
		her.rotation.y = lerp_angle(her.rotation.y, atan2(-go.x, -go.z), clampf(delta * 7.0, 0.0, 1.0))
	her.clip(Steps.of(her).pick(quick, delta, [[0.7, &"trot"]]), 0.2)
	_beat -= delta
	if _beat <= 0.0:
		var far := _far(_g(UNDER))
		_beat = beat(far)
		_twitch(lerpf(-2.0, -10.0, clampf(far / 12.0, 0.0, 1.0)))


func _listen() -> void:
	if _far(_g(UNDER)) > NEAR:
		if _wrong <= 0.0:
			_wrong = 1.6
			her.express(&"worried", 0.1)
			BarkScript.pop(her, "Quieter here." if _far(_g(UNDER)) > 5.0 else "Close. Really close.", 1.8, HER)
		return
	state = BUSY
	_cues = Node3D.new()
	add_child(_cues)
	var spot := _g(UNDER)
	# The house stands east of it; the hill, west.
	ranch.call("_place_player", _g(UNDER + Vector2(-1.5, -1.0), 0.05), atan2(-1.5, -1.0))
	her.global_position = _g(UNDER + Vector2(0.6, -1.2))
	her.face(spot)
	her.clip(&"idle")
	_bed.global_position = _g(LAWN + Vector2(-3, -4))
	var stack: Node3D = ranch.get("_sunny_back")
	var top := stack.to_global(Vector3(-1.5, 15.2, 1.5)) if stack != null else _g(UNDER + Vector2(14, 0), 15.0)
	var cams: Array[Vector3] = [spot + Vector3(-2.6, 0.9, 2.6), spot + Vector3(-5.5, 1.5, 3.6), spot + Vector3(-9.0, 1.4, 2.0)]
	var hidden := StageActor.clear_view(ranch, cams, spot + Vector3(0, 0.6, 0), [self, player, stack] if stack != null else [self, player])
	SceneSound.play(ranch, &"hush", -6.0)
	await Cinematic.shared(get_tree()).play([
		# She puts an ear to it.
		{"from": cams[0], "to": spot + Vector3(-2.2, 0.75, 2.2), "look": spot + Vector3(0.3, 0.6, -0.6), "time": 4.4, "fov": 40.0,
			"call": func() -> void:
				player.visible = false
				her.express(&"worried", 0.1)
				her.clip(&"graze", 0.5)
				_after(1.6, func() -> void: SceneSound.play(ranch, &"tw_under", -3.0))},
		# The grass, and what goes by under it.
		{"from": spot + Vector3(-1.5, 0.45, 1.6), "to": spot + Vector3(-1.2, 0.4, 1.3), "look": spot + Vector3(0.1, 0.1, -0.1), "time": 5.6, "fov": 36.0,
			"call": func() -> void:
				_pebbles(spot)
				_after(0.3, func() -> void: _goes_by(0.0))
				_after(2.8, func() -> void: _goes_by(1.0))},
		# From the hill: the pipe goes that way. The chimney puffs when it lands.
		{"from": cams[2], "to": cams[1], "look": (spot + top) * 0.5 + Vector3(0, -1.2, 0), "time": 6.4, "fov": 50.0, "ease": "linear",
			"call": func() -> void:
				her.clip(&"idle", 0.4)
				her.face(Vector3(top.x, spot.y, top.z))
				for k in 3:
					_after(0.2 + 2.0 * k, func() -> void: SceneSound.play(ranch, &"tw_under", -3.0 - k))
					_after(1.75 + 2.0 * k, func() -> void: _puff(top, k))},
		{"time": 7.6, "fov": 32.0, "ease": "hold", "dof": "look", "setup": _on_her.bind(0.6, 2.6),
			"call": func() -> void:
				her.express(&"sad", 0.8)
				_after(0.5, _twitch)
				_after(0.9, func() -> void: _speak("under", "Oh. It's not up there."))
				_after(3.9, _twitch.bind(-8.0))
				_after(4.6, func() -> void: _speak("land", "I hope they land on something soft."))},
		], {"freeze": [player], "host": ranch})
	if her != null:
		# So she leaves them something soft.
		_bed.global_position = _g(UNDER, -0.42)
		_bed.rotation.y = 0.35
		(_bed.find_child("Cart", true, false) as Node3D).visible = false
		her.global_position = _g(UNDER + Vector2(0.9, -2.3))
		her.face(spot)
		await Cinematic.shared(get_tree()).play([
			{"from": spot + Vector3(-4.6, 2.0, 4.2), "to": spot + Vector3(-5.6, 2.5, 5.2), "look": spot + Vector3(0.3, 0.5, -0.8), "time": 5.0, "fov": 40.0,
				"call": func() -> void:
					player.visible = true
					her.clip(&"nod")
					SceneSound.play(ranch, &"pinkie_boing", -10.0, 0.7)
					_after(2.2, _twitch.bind(-10.0))}], {"freeze": [player], "host": ranch})
	StageActor.restore_set(hidden)
	player.visible = true
	if is_instance_valid(_cues):
		_cues.queue_free()
	_cues = null
	_story().call("set_var", "tail_n", COUNT)
	_story().call("set_var", "tail_day", _day)
	_story().call("set_flag", "tail_done")
	(ranch.call("vanishing_cabinet").get("pay") as Callable).call(PAY * 6)
	if her != null:
		her.clip(&"idle")
		state = AFTER
	else:
		state = OFF


var _row: Array[Node3D] = []


## A row of pebbles over the pipe; each hops as it goes by under it.
func _pebbles(spot: Vector3) -> void:
	_row = []
	for i in 9:
		var s := _prop(_cues, [&"rock_a", &"rock_b", &"rock_c"][i % 3], spot + Vector3(1.5 - 0.36 * i, 0.0, 0.32 + 0.1 * sin(i * 2.3)), i * 1.3, 0.13 + 0.035 * (i % 3))
		s.global_position = _g(Vector2(s.global_position.x, s.global_position.z), 0.01)
		_row.append(s)


func _goes_by(db: float) -> void:
	SceneSound.play(ranch, &"tw_under", db, 1.0 + 0.05 * db)
	for i in _row.size():
		var s := _row[i]
		var y := s.position.y
		var tw := s.create_tween()
		tw.tween_interval(0.25 + 0.13 * i)
		tw.tween_property(s, "position:y", y + 0.13, 0.09).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(s, "rotation:z", 0.4, 0.09)
		tw.tween_property(s, "position:y", y, 0.11).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(s, "rotation:z", 0.0, 0.11)


## One more in the chimney: a color of it.
func _puff(at: Vector3, k: int) -> void:
	if _cues == null:
		return
	var b := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.6
	s.height = 1.1
	b.mesh = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = [Color("e88f8f"), Color("eadb80"), Color("8abfe6")][k]
	b.material_override = mat
	_cues.add_child(b)
	b.global_position = at
	b.scale = Vector3.ONE * 0.3
	var tw := b.create_tween().set_parallel()
	tw.tween_property(b, "global_position", at + Vector3(0.6, 4.6, 0.4), 2.4)
	tw.tween_property(b, "scale", Vector3.ONE * 1.7, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "scale", Vector3.ONE * 0.02, 1.1).set_delay(1.3)
