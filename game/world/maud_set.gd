extends "res://world/kept_story.gd"
## MAUD'S SET. Her own story, once she lives with you. She does stand-up. It is all in the pause.
## Hold E: she says nothing. The ones on the stools lean in, higher and higher; let go when they are as high as they
## go. Too soon and they tap politely; too late and somepony coughs.
## Evening 1: six on the stools. Evening 2: three, and three door tags. Evening 3: she has put rocks there.
## What stays: the crate, and the rocks, all looking at it.

const CallsYou := preload("res://world/calls_you.gd")
const FIELD := Vector2(-98.0, -17.5)
const BACK := Vector2(0.0, 1.0)
const SEATS: Array[Vector2] = [Vector2(-1.9, 3.4), Vector2(0.0, 3.7), Vector2(1.9, 3.4), Vector2(-2.7, 5.0), Vector2(-0.9, 5.4), Vector2(2.7, 5.0)]
const RISE := 2.3
const GOOD := Vector2(0.72, 1.12)
const PAY := 20
## The first half, the second, and how each is said.
const JOKES: Array = [
	[["bar", "A rock walks into a bar.", "bar2", "Rocks can't walk."], ["sticky", "What is brown and sticky.", "sticky2", "A stick."], ["knock", "Knock knock.", "knock2", "It was a rock. It does not talk."]],
	[["pet", "I had a pet rock.", "pet2", "I still do."], ["party", "My sister throws parties.", "party2", "She has good aim."], ["road", "Why did the pony cross the road.", "road2", "She was sent."]],
	[["tonight", "It is good to see everypony.", "tonight2", "I do not see everypony."], ["seats", "These seats were taken.", "seats2", "So were they."], ["leave", "Do you know why I like rocks.", "leave2", "Rocks don't leave."]]]

## The probe reads these.
var joke := 0
var pause := 0.0
var holds := false
var laughs := 0
var waits := false

var _crowd: Array[Node3D] = []
var _home: Node3D
var _call_t := 0.0
var _busy := false
var _mic: Node3D
var _light: SpotLight3D


func _init() -> void:
	name = "MaudSet"
	HER = &"maudpie"
	KEY = "set"
	hour = 2
	card = "Maud is on tonight"


func place() -> Vector2:
	return FIELD


## They come one evening after another; which stools are full.
static func full(night: int, seat: int) -> bool:
	return night == 0 or night == 1 and seat % 2 == 0


static func how(held: float) -> int:
	var u := held / RISE
	return -1 if u < GOOD.x else 1 if u > GOOD.y else 0


func _seat(i: int, up := 0.0) -> Vector3:
	return _g(FIELD + SEATS[i], up)


func _keep() -> void:
	var want := _has("set_done") and state == OFF and _far(_g(FIELD)) < 85.0
	if want and _home == null:
		_home = Node3D.new()
		add_child(_home)
		_stage(_home)
		for i in SEATS.size():
			_rock(_home, i)
	elif not want and _home != null:
		_home.queue_free()
		_home = null


func _stage(on: Node3D) -> void:
	_prop(on, &"md_stage", _g(FIELD), 0.0)
	_mic = _prop(on, &"md_mic", _g(FIELD + Vector2(0, 0.62), 0.32), 0.0)
	for i in SEATS.size():
		_prop(on, &"stool", _seat(i), i * 1.1, 0.8)


func _rock(on: Node3D, i: int) -> Node3D:
	var r := _prop(on, [&"rock_a", &"rock_b", &"rock_c"][i % 3], _seat(i, 0.42), i * 2.1, 0.34 + 0.05 * (i % 2))
	return r


func _lay() -> void:
	_stage(_set)
	_crowd = []
	for i in SEATS.size():
		if n == 2:
			_crowd.append(_rock(_set, i))
		elif full(n, i):
			var s := _citizen(_set, i, _seat(i, 0.36), _g(FIELD))
			_crowd.append(s)
		else:
			_crowd.append(null)
			var tag := _prop(_set, &"sun_tag", _seat(i, 0.5), i * 0.7, 1.0)
			tag.rotation.x = -PI * 0.5
	her = StageActor.spawn(_set, HER, _g(FIELD + Vector2(3.4, 1.6)))
	her.face(_g(FIELD + Vector2(6.0, 8.0)))
	# (As ever: she stood there with her eyes wide open.)
	her.express(&"deadpan", 0.0)
	_light = SpotLight3D.new()
	_light.light_color = Color(1.0, 0.9, 0.7)
	_light.light_energy = 5.0
	_light.spot_range = 9.0
	_light.spot_angle = 24.0
	_set.add_child(_light)
	_light.look_at_from_position(_g(FIELD + Vector2(0.6, 4.6), 4.6), _g(FIELD, 0.9))
	_call_t = 1.0


func _struck() -> void:
	_cam(false)
	_crowd = []
	waits = false
	_busy = false
	player.set_physics_process(true)


func offer(_from: Vector3) -> String:
	if her == null or Cinematic.is_playing():
		return ""
	if state == WAITS:
		return "sit in on Maud's set" if _far(her.global_position) < 3.2 else ""
	return "hold the pause" if state == PLAY and waits else ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	if state == WAITS:
		_begin()
	return true


func _begin() -> void:
	state = BUSY
	her.face(player.global_position)
	await film([_on_her(4.2, 0.6, 2.7, func() -> void:
		_after(0.5, func() -> void: _speak(["pause", "again", "crowd"][n], ["It is all in the pause.", "Some of them are late.", "I invited a better crowd."][n])))], her.global_position)
	if her == null:
		return
	her.global_position = _g(FIELD + Vector2(0, -0.1), 0.32)
	her.face(_g(FIELD + Vector2(0, 6)))
	her.clip(&"idle")
	# You work the light, from the side of the seats.
	ranch.call("_place_player", _g(FIELD + Vector2(-4.4, 5.9), 0.05), atan2(-4.4, 5.9))
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	joke = 0
	laughs = 0
	state = PLAY
	_cam(true)
	_tell()


## All of it in one picture: her, and the backs of them.
func _cam(on: bool) -> void:
	var c := get_node_or_null(^"SetCam") as Camera3D
	if c == null and on:
		c = Camera3D.new()
		c.name = "SetCam"
		c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(c)
		c.fov = 40.0
		c.look_at_from_position(_g(FIELD + Vector2(3.6, 10.2), 3.0), _g(FIELD + Vector2(0.1, 1.4), 1.0))
	if on:
		c.make_current()
	elif c != null:
		var rig := ranch.get("_rig") as Node
		if rig != null and rig.has_method("get_camera"):
			(rig.call("get_camera") as Camera3D).make_current()
		c.queue_free()


func _tell() -> void:
	_busy = true
	waits = false
	pause = 0.0
	holds = false
	await get_tree().create_timer(0.8, false).timeout
	if state != PLAY or her == null:
		return
	var j: Array = JOKES[n][joke]
	var secs: float = _say(j[0], j[1])
	await get_tree().create_timer(secs + 0.15, false).timeout
	if state != PLAY or her == null:
		return
	_busy = false
	waits = true


## Said out loud in play: the sound of it, and the words over her.
func _say(take: String, text: String) -> float:
	BarkScript.pop(her, text, 2.6)
	return maxf(her.speak("maudpie/set_" + take, text, null), 1.5)


func _process(delta: float) -> void:
	_t += delta
	if her == null or Cinematic.is_playing():
		return
	if state == WAITS:
		_call_t -= delta
		if _call_t <= 0.0 and _far(her.global_position) < 20.0 and CallsYou.may(ranch, her):
			_call_t = 11.0
			BarkScript.pop(her, ["I am very funny.", "It is a new set.", "It is a full house."][n], 3.2, HER)
		return
	if state != PLAY:
		return
	if waits:
		var down := InputMap.has_action(&"interact") and Input.is_action_pressed(&"interact")
		if down:
			holds = true
			pause += delta
		if holds and (not down or pause > RISE * GOOD.y + 0.35):
			_land()
	_lean(delta)


## They lean in with it.
func _lean(delta: float) -> void:
	var u := clampf(pause / RISE, 0.0, 1.15) if waits else 0.0
	for i in _crowd.size():
		var s := _crowd[i]
		if s == null or s.has_meta(&"laughs"):
			continue
		var up := u * u * 0.42
		var to := _seat(i, (0.36 if n < 2 else 0.42) + up)
		s.global_position = s.global_position.lerp(to + Vector3(0, 0.02 * sin(_t * 30.0 + i) * float(u > GOOD.x), 0), clampf(delta * 9.0, 0.0, 1.0))
		if n < 2:
			s.scale = s.scale.lerp(Vector3(1.0 - 0.08 * u, 1.0 + 0.2 * u, 1.0 - 0.08 * u), clampf(delta * 9.0, 0.0, 1.0))
	if _light != null:
		_light.light_energy = lerpf(5.0, 9.0, u)


func _land() -> void:
	waits = false
	_busy = true
	var got := how(pause)
	pause = 0.0
	var j: Array = JOKES[n][joke]
	if got == 1 and n < 2:
		# A cough, into the best of it.
		SceneSound.play(ranch, &"pinkie_squeak", -4.0, 0.5)
		for s in _crowd:
			if s != null:
				BarkScript.pop(s, "Ahem.", 1.2)
				break
		await get_tree().create_timer(0.7, false).timeout
	if state != PLAY or her == null:
		return
	var secs := _say(j[2], j[3])
	await get_tree().create_timer(secs * 0.75, false).timeout
	if state != PLAY or her == null:
		return
	if n == 2:
		await get_tree().create_timer(1.1, false).timeout
		if state != PLAY or her == null:
			return
		if got == 0:
			# One of them rolls over.
			laughs += 1
			var r := _crowd[joke * 2]
			r.set_meta(&"laughs", true)
			var tw := r.create_tween()
			tw.tween_property(r, "rotation:z", r.rotation.z + 1.1, 0.35).set_trans(Tween.TRANS_BOUNCE)
			SceneSound.play(ranch, &"rock_plonk", -4.0)
	elif got == 0:
		laughs += 1
		SceneSound.play(ranch, &"applause", -2.0)
		for i in _crowd.size():
			if _crowd[i] != null:
				_act(_crowd[i], &"laugh")
				_crowd[i].set_meta(&"laughs", true)
		_pay(PAY)
	else:
		SceneSound.play(ranch, &"applause", -16.0, 0.8)
	await get_tree().create_timer(2.3, false).timeout
	if state != PLAY or her == null:
		return
	for s in _crowd:
		if s != null:
			s.remove_meta(&"laughs")
			if n < 2:
				_act(s, &"sit")
	joke += 1
	if joke < 3:
		_tell()
	else:
		_over()


func _over() -> void:
	state = BUSY
	_cam(false)
	var c := _g(FIELD)
	her.global_position = _g(FIELD + Vector2(0, -0.1), 0.32)
	her.express(&"deadpan", 0.0)
	var shots: Array = []
	if n == 2:
		shots = [
			# The house, from where she stands.
			{"from": c + Vector3(1.5, 1.9, -1.9), "to": c + Vector3(1.1, 1.8, -1.6), "look": c + Vector3(-0.3, 0.7, 3.6), "time": 5.4, "fov": 46.0, "ease": "linear",
				"call": func() -> void: SceneSound.play(_cues, &"hush", -6.0)},
			_on_her(6.4, 0.5, 2.5, func() -> void:
				_after(1.4, func() -> void: _speak("best", "Best crowd I ever had."))
				_after(4.2, func() -> void: her.express(&"sad", 0.9))),
			{"from": c + Vector3(-0.6, 1.0, 9.4), "to": c + Vector3(-0.6, 1.3, 10.6), "look": c + Vector3(0, 0.9, 1.0), "time": 5.0, "fov": 40.0, "ease": "linear",
				"call": func() -> void:
					var tw := _light.create_tween()
					tw.tween_interval(2.6)
					tw.tween_callback(func() -> void: SceneSound.play(ranch, &"rock_plonk", -10.0, 1.6))
					tw.tween_property(_light, "light_energy", 0.0, 0.08)}]
	else:
		shots = [_on_her(4.4, 0.5, 2.6, func() -> void:
			_after(0.7, func() -> void:
				if laughs >= 2:
					_speak("fun", "I am having so much fun.")
				else:
					_speak("tough", "Tough crowd.")))]
	await film(shots, c)
	player.set_physics_process(true)
	if her == null:
		return
	ranch.call("_place_player", _g(FIELD + Vector2(-3.4, 4.4), 0.05), atan2(-3.4, 4.4))
	_busy = false
	if n == 2:
		_pay(PAY * 4)
	_done()
	her.global_position = _g(FIELD + Vector2(2.6, 1.2))
	her.clip(&"idle")
	BarkScript.pop(her, ["Same rocks tomorrow.", "They will be back. Rocks are.", "Do not move them."][n], 3.8, HER)
