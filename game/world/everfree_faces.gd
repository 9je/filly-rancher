extends "res://world/valley_place.gd"
## GIGGLE AT THE GHOSTIES (docs/AREA_EVERFREE.md). "Friendship is Magic - Part 2": the trees have faces, everypony screams, and Pinkie
## Pie laughs at one until it is only a tree. For the walk in, on any later day, where there was nothing at all.
##
## Five trees by the way are trees until you are near. Then they have eyes. Keep going, right up to one, and it is smiling; from there
## on it smiles for the rest of the day. All five: a few bits, once a day. From the day after she is found.

const PiecePace := preload("res://world/piece_pace.gd")
const ReaderScript := preload("res://systems/reader.gd")
const DayPay := preload("res://systems/day_pay.gd")
const JokeScript := preload("res://world/everfree_joke.gd")
const MODEL := &"wd_scary"
const PLACES: Array[float] = [13.0, 27.0, 38.0, 55.0, 104.0]
const SEES := 12.0
const NEAR := 3.3
const PAY := 15

var tale: Node3D
var deep: Node3D
## {n, scary, happy, s: 0 a tree, 1 a face, 2 a friend; t}
var trees: Array[Dictionary] = []
var _asked := false
var _day_of := -1


func setup(tale_: Node3D) -> void:
	name = "EverfreeFaces"
	tale = tale_
	deep = tale.get("deep")
	ranch = tale.get("ranch")
	player = tale.get("player")


func _val(id: String, or_else: Variant) -> Variant:
	var s: Object = tale.call("_story")
	return s.call("get_var", id, or_else) if s != null else or_else


func _keep(id: String, v: Variant) -> void:
	(tale.call("_story") as Object).call("set_var", id, v)


## Its trunk at the foot of the bank, clear of the way.
static func place(way: GDScript, i: int) -> Vector2:
	var side := 1.0 if i % 2 == 0 else -1.0
	var b := JokeScript.bed(way, PLACES[i], side)
	for k in 30:
		var w: Vector2 = way.call("way_at", b.x, b.y)
		if w.x - w.y > 1.2:
			break
		b.x += 0.25 * side
	return b


func _lay(i: int) -> void:
	var q := place(deep.get_script(), i)
	var n := small(put(MODEL, deep.call("at", q.x, q.y, -0.1), 0.0, true, 1.0), 95.0)
	# It looks at the way, a little toward where you come from.
	var mid := JokeScript._mid(deep.get_script(), q.y - 4.0)
	n.rotation.y = atan2(mid - q.x, -4.0)
	var d := {"n": n, "scary": n.find_child("Scary*", true, false), "happy": n.find_child("Happy*", true, false), "s": 0, "t": 0.0, "yaw": n.rotation.y}
	trees.append(d)
	_face(d, 0)


func _face(d: Dictionary, s: int) -> void:
	d.s = s
	d.t = 0.0
	(d.scary as Node3D).visible = s == 1
	(d.happy as Node3D).visible = s == 2


func _process(delta: float) -> void:
	if player == null or deep == null or not bool(deep.get("inside")):
		return
	if trees.size() < PLACES.size():
		if not bool(tale.get("_laid")) or not bool(tale.call("found")) or not PiecePace.may() or Cinematic.is_playing():
			return
		if not _asked:
			_asked = true
			ReaderScript.ask("res://assets/models/games/%s.glb" % MODEL)
			return
		if ReaderScript.status("res://assets/models/games/%s.glb" % MODEL) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		var from := Time.get_ticks_usec()
		var next := _lay.bind(trees.size())
		next.call()
		PiecePace.took(from, next)
		return
	if Cinematic.is_playing():
		return
	var today := int(tale.get("_day"))
	if _day_of != today:
		_day_of = today
		for d in trees:
			_face(d, 0)
	for i in trees.size():
		var d := trees[i]
		var n: Node3D = d.n
		if not is_instance_valid(n):
			continue
		d.t = float(d.t) + delta
		var far_ := Vector2(player.global_position.x - n.global_position.x, player.global_position.z - n.global_position.z).length()
		match int(d.s):
			0:
				if far_ < SEES and float(d.t) > 0.5:
					_face(d, 1)
					snd("strays/groan", n.global_position + Vector3(0, 2, 0), 3.0, 0.8 + 0.07 * i)
			1:
				# It leans out at you, more the nearer you are; and if you go, so does it.
				var k := clampf(1.0 - (far_ - NEAR) / (SEES - NEAR), 0.0, 1.0)
				n.rotation.x = lerpf(n.rotation.x, 0.13 * k + 0.012 * sin(float(d.t) * 17.0) * k, delta * 5.0)
				if far_ < NEAR:
					_giggle(d, i)
				elif far_ > SEES + 5.0:
					_face(d, 0)
			2:
				n.rotation.x = lerpf(n.rotation.x, 0.0, delta * 4.0)
				n.rotation.z = 0.05 * sin(float(d.t) * 9.0) * exp(-float(d.t) * 0.8)


func _giggle(d: Dictionary, i: int) -> void:
	_face(d, 2)
	var n: Node3D = d.n
	var at := n.global_position + Vector3(0, 2.4, 0)
	snd("strays/pop", at, 3.0, 1.1)
	snd("vegas/ding", at, 0.0, [1.0, 1.122, 1.26, 1.498, 2.0][trees.filter(func(o: Dictionary) -> bool: return int(o.s) == 2).size() - 1])
	burst(&"star", at + n.global_basis.z * 1.2, Color(1.0, 0.86, 0.45), 6, 1.4, 1.0, 0.9, 0.35)
	if i == 0 and not bool(tale.call("_flag", "wood_giggled")):
		(tale.call("_story") as Object).call("set_flag", "wood_giggled")
		say(player, "Oh. Hello.", 2.0, 1.4)
	if trees.all(func(o: Dictionary) -> bool: return int(o.s) == 2):
		var bits := DayPay.take(_val, _keep, "wood_faces", _day_of, PAY, 0)
		if bits > 0:
			ranch.get("_economy").call("grant", bits)
			ranch.call("_toast", "All smiles  +%d bits" % bits)
