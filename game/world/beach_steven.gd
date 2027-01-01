extends "res://world/valley_place.gd"
## STEVEN MAGNET, ON VACATION (docs/AREA_BEACH.md). The river runs out to this sea, so he comes down it. "Slice of Life" (wiki, his gallery
## 17 to 23, looked at 2027-01-01) has him a day at the spa: rollers, and cucumber. Here he lies back where the water begins, and
## goes out with it and in with it, so at low water he is a long way down the sand.
##
## E: he can not see who it is; she is in his sun. She is a pony and those are cucumbers. First the one eye, then the other. Then he sees
## who it is, and she gets a wave for it, with a rainbow in it. Or, with half a mustache (world/place_river.gd), he does not want to be seen.
## Nothing is paid and nothing is kept: new slices the next time she comes.

const River := preload("res://world/place_river.gd")
const SoundsScript := preload("res://world/wild_sounds.gd")
const HEARD := "beach/splash beach/gulp strays/pop beach/surf wild/blub"
const X := -22.0
## So far past the edge of the water.
const OFF := 10.0
const NEAR := 12.5
const PACE := 9.0
## He sinks this far when it is no time for him.
const UNDER := 7.0
const BONES := 8

var tale: Node3D
var beach: Node3D
var tide: Node3D
## (Himself, as the river has him: place_river.gd builds him and keeps what he has on his lip. It does not move him here.)
var him: Node3D
var all: Node3D
var spa: Node3D
var slices: Array[Node3D] = []
var humps: Array[Node3D] = []
## How many of them she has had.
var eaten := 0
var _solid: CollisionShape3D
var _body: StaticBody3D
var _z := 60.0
var _v := 0.0
var _down := 1.0
var _yaw := PI
var _t := 0.0
var _talk := 0.0
var _up := 0.0
var _turn := 0
var _hides := 0.0
var _wake := 0.0
var _sounds := SoundsScript.new()


func setup(tale_: Node3D) -> void:
	name = "BeachSteven"
	tale = tale_
	beach = tale.get("beach")
	tide = tale.get("tide")
	ranch = tale.get("ranch")
	player = tale.get("player")


func pieces() -> Array[Callable]:
	return [_ask, func() -> void: him.call("_mold"), func() -> void: him.call("_press"), _stand_him]


func _ask() -> void:
	him = River.new()
	him.set("ranch", ranch)
	him.set("player", player)
	him.set("ground_fn", func(_x: float, _z: float) -> float: return 0.0)
	add_child(him)
	him.set_process(false)
	_sounds.ask(HEARD)


func _stand_him() -> void:
	him.call("_body")
	all = him.get("_all")
	all.reparent(self, false)
	for b: Node in him.find_children("*", "StaticBody3D", true, false):
		b.queue_free()
	var head: Node3D = him.get("_head")
	spa = GameProps.make(&"bch_spa")
	head.add_child(spa)
	GameProps.uncut(spa)
	slices = [spa.find_child("SliceL*", true, false) as Node3D, spa.find_child("SliceR*", true, false) as Node3D]
	for d: Array in [[Vector2(1.9, 3.2), 0.5, 0.66], [Vector2(3.6, 5.9), 0.9, 0.5]]:
		var h := put(&"vp_hump", Vector3.ZERO, 0.0, false, d[2])
		h.set_meta(&"off", d)
		GameProps.uncut(h)
		humps.append(h)
	var body := StaticBody3D.new()
	body.collision_layer = CollisionLayers.PROPS
	body.collision_mask = 0
	_solid = CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.8
	cyl.height = 5.0
	_solid.shape = cyl
	_solid.disabled = true
	body.add_child(_solid)
	add_child(body)
	_body = body
	_dress()
	_show(false)


func has_it() -> bool:
	return int(story("steven", 0)) >= 2


func _dress() -> void:
	(him.get("_new") as Node3D).visible = has_it()
	(him.get("_stub") as Node3D).visible = not has_it()
	if has_it():
		GameProps.tint(him.get("_new"), him.call("_your_tail"))


func _show(on: bool) -> void:
	all.visible = on
	for h in humps:
		if is_instance_valid(h):
			h.visible = on


## Any day once the sea has given back everything, and not when the sea is somepony else's.
func open() -> bool:
	return bool(tale.call("flag", "beach_done")) and is_nan(float(tide.get("_goal"))) and float(tide.get("wall_h")) <= 0.0 \
			and int((tale.get("boat") as Node).get("part")) == 0 and int((tale.get("turtles") as Node).get("state")) == 0 \
			and not bool((tale.get("after") as Node).call("is_on")) and float(beach.get("night")) < 0.05


## Where the water begins, at this height of it.
static func edge(slope: Array[Vector2], level: float) -> float:
	for i in range(2, slope.size() - 1):
		if slope[i + 1].y < level:
			return lerpf(slope[i].x, slope[i + 1].x, clampf(inverse_lerp(slope[i].y, slope[i + 1].y, level), 0.0, 1.0))
	return slope[-1].x


func new_visit() -> void:
	if all == null:
		return
	_turn += 1
	busy = false
	eaten = 0
	_hides = 0.0
	_down = 1.0
	_show(false)
	for s in slices:
		if is_instance_valid(s):
			s.visible = true
	_z = edge((beach.get_script() as Script).get_script_constant_map().SLOPE, float(tide.get("level"))) + OFF
	_dress()


func offer(p: Vector3) -> String:
	if all == null or busy or not all.visible or _down > 0.1 or Vector2(p.x - all.global_position.x, p.z - all.global_position.z).length() > NEAR:
		return ""
	return ["say hello", "eat the cucumber", "eat the other one", "say hello"][eaten]


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	match eaten:
		0:
			eaten = 1
			_say("Darling, you're standing in my sun.")
		1:
			_bite(0, "That was my good eye.")
		2:
			_bite(1, "And that was the other one.")
		3:
			if has_it():
				_say(["Mind the hair, darling.", "I come every year. For the salt.", "Nopony ever waves back from the carts."][randi() % 3])
			else:
				_say("My good side. My GOOD side!")
	return true


func _say(line: String, secs := 2.8) -> void:
	_talk = secs * 0.7
	say(him.get("_head"), line, secs, -4.0)


func _bite(i: int, line: String) -> void:
	busy = true
	_turn += 1
	var mine := _turn
	var s := slices[i]
	var shown := GameProps.make(&"bch_spa")
	add_child(shown)
	# (A slice of its own flies to her: the one on his eye is a part of his head.)
	for c: Node in shown.find_children("*", "MeshInstance3D", true, false):
		(c as Node3D).visible = String(c.name).begins_with("SliceL" if i == 0 else "SliceR")
	var part := shown.find_child("SliceL*" if i == 0 else "SliceR*", true, false) as Node3D
	var off := part.position
	shown.scale = Vector3.ONE * River.SIZE
	var from := s.global_position - off * River.SIZE
	shown.global_position = from
	s.visible = false
	snd("strays/pop", s.global_position, -2.0)
	var tw := shown.create_tween()
	tw.tween_method(func(k: float) -> void:
		var to := player.global_position + Vector3(0, 1.15, 0) - off * River.SIZE
		shown.global_position = from.lerp(to, k) + Vector3(0, 2.0 * k * (1.0 - k), 0), 0.0, 1.0, 0.55)
	tw.tween_callback(shown.queue_free)
	await get_tree().create_timer(0.55, false).timeout
	if mine != _turn or not is_inside_tree():
		return
	player.call("play_once", &"nod")
	snd("beach/gulp", player.global_position, -2.0, 1.3)
	burst(&"puff", player.global_position + Vector3(0, 1.1, 0), Color(0.72, 0.92, 0.50), 3, 0.5, 0.5, 0.6, 0.18)
	eaten += 1
	_up = 1.0
	_say(line)
	await get_tree().create_timer(2.6, false).timeout
	if mine != _turn or not is_inside_tree():
		return
	if eaten < 3:
		busy = false
		return
	if not has_it():
		_say("Don't LOOK at me! I'm only half a serpent!", 2.4)
		await get_tree().create_timer(2.0, false).timeout
		if mine == _turn and is_inside_tree():
			_splash(all.global_position + Vector3(0, 1.0, 0), 1.6)
			_hides = 9.0
			busy = false
		return
	_say("Oh! It's YOU! Hold still.", 2.2)
	await get_tree().create_timer(1.7, false).timeout
	if mine != _turn or not is_inside_tree():
		return
	# His tail comes down.
	var at := player.global_position
	var way := (at - all.global_position).normalized()
	_splash(all.global_position + way * 3.0 + Vector3(0, 0.6, 0), 1.5)
	await get_tree().create_timer(0.28, false).timeout
	if mine != _turn or not is_inside_tree():
		return
	at = player.global_position
	_splash(at + Vector3(0, 0.9, 0), 1.3)
	var hues: Array[Color] = [Color(1.0, 0.36, 0.36), Color(1.0, 0.66, 0.28), Color(1.0, 0.92, 0.40), Color(0.45, 0.90, 0.46), Color(0.38, 0.70, 1.0), Color(0.72, 0.48, 1.0)]
	for i2 in 6:
		burst(&"star", at + Vector3(0, 1.3, 0), hues[i2], 3, 2.2, 2.4, 1.4, 0.28)
	player.call("play_once", &"shake")
	await get_tree().create_timer(0.9, false).timeout
	if mine == _turn and is_inside_tree():
		_say("There. Fabulous.")
		busy = false


func _splash(at: Vector3, big_: float) -> void:
	burst(&"puff", at, Color(0.86, 0.95, 1.0, 0.95), int(11 * big_), 2.6 * big_, 2.0 * big_, 1.0, 0.6 * big_)
	snd("beach/splash", at, 1.0)


func _process(delta: float) -> void:
	_sounds.hold()
	if all == null or not bool(beach.get("inside")):
		return
	var here := open()
	_hides = maxf(0.0, _hides - delta)
	if not here and busy:
		_turn += 1
		busy = false
	var want := edge((beach.get_script() as Script).get_script_constant_map().SLOPE, float(tide.get("level"))) + OFF
	var was := _z
	if here:
		_z = move_toward(_z, lerpf(_z, want, 1.0 - exp(-1.2 * delta)), PACE * delta)
	_v = lerpf(_v, absf(_z - was) / maxf(delta, 0.0001), 1.0 - exp(-4.0 * delta))
	_down = move_toward(_down, 0.0 if here and _hides <= 0.0 else 1.0, delta * 0.55)
	var on := _down < 1.0
	if on != all.visible:
		_show(on)
	# (Solid only while he lies still, and it does not bob with him: she shook against it. Nor does it come up where she stands.)
	var still := _down < 0.1 and _v < 0.15
	if still != not _solid.disabled:
		if not still:
			_solid.disabled = true
		elif Vector2(player.global_position.x - all.global_position.x, player.global_position.z - all.global_position.z).length() > 1.8:
			_body.global_position = all.global_position
			_solid.disabled = false
	if not on:
		return
	_t += delta
	_talk = maxf(0.0, _talk - delta)
	var level := float(tide.get("level"))
	var bob := 0.07 * sin(_t * 1.1)
	# (Going along he lies lower, and there is a wave before him.)
	var low := UNDER * smoothstep(0.0, 1.0, _down) + 0.5 * smoothstep(1.0, 6.0, _v)
	all.global_position = beach.call("place", Vector3(X, level - 1.1 + bob - low, _z))
	_wake -= delta
	if _v > 2.0 and _wake < 0.0 and _down < 0.3:
		_wake = 0.35
		burst(&"puff", beach.call("place", Vector3(X, level + 0.15, _z)), Color(0.90, 0.97, 1.0, 0.8), 3, 1.6, 0.5, 1.0, 0.5)
	for i in humps.size():
		var h := humps[i]
		var d: Array = h.get_meta(&"off")
		h.global_position = beach.call("place", Vector3(X + d[0].x * (1.0 if i == 0 else 1.0), level - 0.35 + 0.12 * sin(_t * 1.1 - 1.2 * (i + 1)) - low, _z + d[0].y))
		h.rotation.y = d[1]
	var to := player.global_position - all.global_position
	var close := Vector2(to.x, to.z).length() < 20.0
	# To the sun, till there is somepony worth looking at.
	var sun: Vector3 = (beach.get_script() as Script).get_script_constant_map().SUN
	var look := atan2(to.x, to.z) if close else atan2(sun.x, sun.z)
	_yaw = lerp_angle(_yaw, look, 1.0 - exp(-1.8 * delta))
	all.global_rotation.y = _yaw
	_up = move_toward(_up, 1.0 if eaten >= 2 else 0.0, delta * 0.8)
	var sk: Skeleton3D = him.get("_sk")
	# Lying back, and over toward her to talk.
	var bend := lerpf(-0.035, 0.11, smoothstep(0.0, 1.0, maxf(_up, 1.0 if close else 0.0)))
	for i in BONES:
		sk.set_bone_pose_rotation(i, Quaternion.from_euler(Vector3(bend, 0, 0.03 * sin(_t * 0.6) + 0.02 * sin(_t * 1.1 - i * 0.6))))
	him.call("_turn_head", (0.06 if close else -0.25) - bend * 4.0 + 0.05 * sin(_t * 0.9), 0.10 * sin(_t * 0.7))
	(him.get("_jaw") as Node3D).rotation.x = 0.26 * absf(sin(_t * 9.0)) if _talk > 0.0 else 0.03
	(him.get("_lids") as Node3D).visible = eaten < 2 or eaten >= 3 and fmod(_t, 3.7) < 0.13
	var arms: Array = him.get("_arms")
	(arms[0] as Node3D).rotation = Vector3(-0.5 if _talk > 0.0 else 0.0, 0, 0.2 * sin(_t * 5.0) if _talk > 0.0 else 0.0)
