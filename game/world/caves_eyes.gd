extends "res://world/valley_place.gd"
## SOMEPONY IS STILL DOWN HERE (docs/AREA_CAVES.md). "A Canterlot Wedding - Part 2" (wiki gallery 103, 105, 119 to 123, looked at
## 2027-01-01): three bridesmaids with green eyes stand in the way out of the caves, and what gets rid of them is a bouquet.
## Nopony came back for them. There is a hole by the way with three pairs of green eyes in it, and a bouquet on a stone before it.
##
## E: throw it. Six eyes go round, and go after it. One of them has it, and two do not; and then it comes back out, because they would
## like you to do it again. It can not go wrong, nothing is paid and nothing is kept.

const SoundsScript := preload("res://world/wild_sounds.gd")
const HEARD := "beach/scuttle beach/wing_1 beach/wing_2 caves/tick strays/pat strays/pop wild/squeak"
## The hole's mouth, and which way it looks (crystal_caves.gd local; 0 is down the way, z+).
const AT := Vector2(-6.9, 42.2)
const YAW := 0.89
const NEAR := 5.2
const SEEN := 15.0
const GREEN := Color(0.36, 1.0, 0.42)
## Where each pair is: across, up, in.
const EYES: Array[Vector3] = [Vector3(-1.35, 1.15, -0.75), Vector3(0.02, 1.62, -1.05), Vector3(1.38, 1.10, -0.70)]
const BIG := 1.25
const STONE := Vector3(-2.5, 0.0, 1.9)
## Where it comes down.
const LANDS := Vector3(0.1, 0.5, -1.0)
const LINES: Array[String] = ["I want it!", "MINE!", "I saw it first!"]
const AFTER: Array[String] = ["Again!", "Again! Again!", "That didn't count."]

enum { SHUT, MEAN, WIDE, GLAD }

var tale: Node3D
var caves: Node3D
var hole: Node3D
var flowers: Node3D
var pairs: Array[Node3D] = []
var thrown := 0
var _home := Transform3D.IDENTITY
var _faces: Array = []
var _look: Array[int] = [-1, -1, -1]
var _open := PackedFloat32Array([0, 0, 0])
var _blink := PackedFloat32Array([1.0, 2.2, 3.1])
var _turn := 0
var _t := 0.0
var _fight := false
var _sounds := SoundsScript.new()


func setup(tale_: Node3D) -> void:
	name = "CavesEyes"
	tale = tale_
	caves = tale.get("caves")
	ranch = tale.get("ranch")
	player = tale.get("player")


func lay() -> void:
	hole = caves.call("put", &"cv_den", AT.x, AT.y, YAW, 1.0, false)
	var back := (hole.find_child("Dark*", true, false) as MeshInstance3D)
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (A plain board across it: she looks in, and does not go in.)
	var body := StaticBody3D.new()
	body.collision_layer = CollisionLayers.PROPS
	body.collision_mask = 0
	for d: Array in [[Vector3(7.0, 3.4, 1.6), Vector3(0, 1.7, -1.0)], [Vector3(1.1, 0.8, 0.9), STONE + Vector3(0, 0.0, 0)]]:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = d[0]
		cs.shape = box
		cs.position = d[1]
		body.add_child(cs)
	hole.add_child(body)
	for i in 3:
		var n := GameProps.make(&"cv_eyes")
		hole.add_child(n)
		n.position = EYES[i]
		n.scale = Vector3.ONE * BIG
		GameProps.tint(n, GREEN, 1.5)
		GameProps.uncut(n)
		for m: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visibility_range_end = 40.0
		_faces.append([n.find_child("Mean*", true, false), n.find_child("Wide*", true, false), n.find_child("Glad*", true, false), n.find_child("Dot*", true, false)])
		pairs.append(n)
		_wear(i, MEAN)
		n.scale.y = 0.01
		n.visible = false
	var rest := GameProps.make(&"rock_a")
	hole.add_child(rest)
	rest.position = STONE
	flowers = GameProps.make(&"cv_bouquet")
	hole.add_child(flowers)
	_home = Transform3D(Basis.from_euler(Vector3(0.0, 0.5, -1.25)), STONE + Vector3(-0.42, 0.56, 0.0))
	flowers.transform = _home
	small(flowers, 60.0)
	_sounds.ask(HEARD)


func _wear(i: int, how: int) -> void:
	if _look[i] == how:
		return
	_look[i] = how
	for k in 3:
		(_faces[i][k] as Node3D).visible = k == how - 1
	(_faces[i][3] as Node3D).visible = how == MEAN or how == WIDE


func _in(l: Vector3) -> Vector3:
	return hole.global_transform * l


func offer(p: Vector3) -> String:
	if hole == null or busy or Cinematic.is_playing():
		return ""
	return "throw the bouquet" if Vector2(p.x - hole.global_position.x, p.z - hole.global_position.z).length() < NEAR else ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	_throw()
	return true


func stop() -> void:
	_turn += 1
	busy = false
	_fight = false
	if flowers != null:
		flowers.transform = _home
		flowers.visible = true
	for i in pairs.size():
		pairs[i].position = EYES[i]
		_wear(i, MEAN)


func _wait(secs: float, mine: int) -> bool:
	await get_tree().create_timer(secs, false).timeout
	return mine == _turn and is_inside_tree()


## From where it is to there, over the top, end over end.
func _fly(to: Transform3D, secs: float, high: float, turns: float) -> void:
	var from := flowers.transform
	var tw := flowers.create_tween()
	tw.tween_method(func(k: float) -> void:
		var q := from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), k)
		flowers.transform = Transform3D(Basis(Vector3.RIGHT, -TAU * turns * k) * Basis(q), from.origin.lerp(to.origin, k) + Vector3(0, high * 4.0 * k * (1.0 - k), 0)), 0.0, 1.0, secs)


func _throw() -> void:
	busy = true
	_turn += 1
	var mine := _turn
	var who := thrown % 3
	thrown += 1
	player.call("play_once", &"nod")
	# (It goes up before her nose first: it is hers to throw.)
	_fly(Transform3D(_home.basis, hole.to_local(player.global_position) + Vector3(0, 1.9, 0) + Vector3(0, 0, -0.5)), 0.35, 0.3, 0.0)
	snd("strays/pat", player.global_position, -4.0)
	if not await _wait(0.45, mine):
		return
	for i in 3:
		_wear(i, WIDE)
	snd("wild/squeak", _in(EYES[1]), -6.0, 1.3)
	snd("beach/wing_1", player.global_position, -4.0, 1.2)
	_fly(Transform3D(Basis.IDENTITY, LANDS), 0.75, 1.0, 1.0)
	if not await _wait(0.75, mine):
		return
	# Out of sight, and all three on top of it.
	flowers.visible = false
	_fight = true
	say(pairs[who], LINES[who], 1.6, 0.9)
	for k in 5:
		snd(["beach/scuttle", "strays/pat", "wild/squeak"][k % 3], _in(LANDS), -3.0, randf_range(0.9, 1.5))
		burst(&"puff", _in(LANDS + Vector3(randf_range(-0.9, 0.9), 0.4, 0.9)), Color(0.72, 0.74, 0.92, 0.9), 2, 1.0, 0.8, 0.7, 0.5)
		burst(&"heart" if k == 4 else &"star", _in(LANDS + Vector3(randf_range(-0.6, 0.6), 0.5, 1.0)), Color(1, 1, 1) if k % 2 else Color(0.80, 0.68, 1.0), 3, 1.6, 1.5, 1.0, 0.22)
		if not await _wait(0.38, mine):
			return
	_fight = false
	for i in 3:
		_wear(i, GLAD if i == who else MEAN)
	if not await _wait(1.5, mine):
		return
	# Back it comes.
	flowers.transform = Transform3D(Basis.IDENTITY, LANDS)
	flowers.visible = true
	_fly(_home, 0.8, 1.5, 1.0)
	snd("beach/wing_2", _in(LANDS), -3.0, 1.1)
	for i in 3:
		_wear(i, WIDE)
	if not await _wait(0.8, mine):
		return
	flowers.transform = _home
	snd("strays/pop", flowers.global_position, -4.0)
	burst(&"star", flowers.global_position, Color(1, 1, 1), 5, 0.7, 0.9, 0.7, 0.2)
	say(pairs[(who + 1) % 3], AFTER[who], 1.8, 0.9)
	busy = false
	if await _wait(2.2, mine):
		for i in 3:
			_wear(i, MEAN)


func _process(delta: float) -> void:
	_sounds.hold()
	if hole == null or not bool(caves.get("inside")):
		if busy:
			stop()
		return
	_t += delta
	var q := hole.to_local(player.global_position)
	var near_by := Vector2(q.x, q.z).length() < SEEN and q.z > -0.5
	if not near_by and _open[0] + _open[1] + _open[2] == 0.0 and not busy:
		return
	var to := flowers.position if busy and flowers.visible else q + Vector3(0, 1.1, 0)
	for i in 3:
		# One after another, and shut again the other way round.
		var due := near_by and (i == 0 or _open[i - 1] > 0.9) or busy
		var was := _open[i]
		_open[i] = move_toward(was, 1.0 if due else 0.0, delta * (2.4 if due else 5.0))
		if was == 0.0 and _open[i] > 0.0:
			snd("caves/tick", _in(EYES[i]), -2.0, 0.7 + 0.12 * i)
		_blink[i] -= delta
		if _blink[i] < 0.0:
			_blink[i] = randf_range(1.8, 4.6)
		var n := pairs[i]
		n.visible = _open[i] > 0.0
		n.scale.y = BIG * maxf(0.04, smoothstep(0.0, 1.0, _open[i]) * (0.05 if _blink[i] < 0.11 and _look[i] == MEAN else 1.0))
		var at := EYES[i]
		if _fight:
			at = at.lerp(LANDS + Vector3(0, 0.35, 0.25), 0.62) + Vector3(0.30 * sin(_t * 23.0 + i * 2.1), 0.22 * sin(_t * 31.0 + i * 1.3), 0.0)
		elif _look[i] == WIDE:
			at += Vector3(0, 0.07 * absf(sin(_t * 11.0 + i)), 0.15)
		n.position = n.position.lerp(at, 1.0 - exp(-14.0 * delta))
		n.rotation.z = lerpf(n.rotation.z, 0.35 * sin(_t * 27.0 + i) if _fight else 0.05 * sin(_t * 0.9 + i * 2.0), 1.0 - exp(-14.0 * delta))
		var d := to - n.position
		(_faces[i][3] as Node3D).position = Vector3(clampf(d.x / maxf(d.length(), 0.1), -0.7, 0.7) * 0.075, clampf(d.y / maxf(d.length(), 0.1), -0.7, 0.7) * 0.08, 0.0)
