extends Node3D
## THE FLOWERS (late_shift.gd). A ring of them has gone gray, and one of theirs is putting it right with a tin and a brush. Paint does not
## hold on them: one that is done goes back in eight seconds, so he never gets round. With two of you it can be done, if you are
## quick. All of them bright at once, and he is happy. One of the gray things in the grass is not a flower.
## The tin is the coat of somepony you sent. He knows the shade by name.

const Shift := preload("res://world/late_shift.gd")
const GameProps := preload("res://world/game_props.gd")
const Recital := preload("res://world/recital.gd")

const SPOTS: Array[Array] = [[Vector2(-79.0, 20.0), 0.0], [Vector2(18.0, -15.0), 0.0], [Vector2(98.0, 22.0), 0.0], [Vector2(71.0, -48.0), 0.0], [Vector2(50.0, -95.0), 0.0], [Vector2(23.0, 84.0), 0.0], [Vector2(-50.0, 63.0), 0.0], [Vector2(102.0, 50.0), 0.0], [Vector2(-19.0, -109.0), 0.0], [Vector2(-109.0, -25.0), 0.0], [Vector2(-61.0, -26.0), 0.0], [Vector2(-115.0, 2.0), 0.0], [Vector2(-76.0, 63.0), 0.0]]
const FLOWERS := 11
const RING := 4.0
const HOLDS := 8.0
const REACH := 1.2
const PAYS := 25
const GRAY := Color(0.6, 0.6, 0.62)
const HIS := 5.5
## If you have sent nopony: their own yellow.
const OURS := ["ffd75e", "fff3da"]

var shift: Node3D
var up := false
var done := false
var busy := false
var at := Vector3.ZERO
var who: Npc
var shade := Color.WHITE
var _root: Node3D
var _f: Array[Node3D] = []
var _wet: Array[float] = []
var _frog: Node3D
var _frog_at := Vector3.ZERO
var _frogged := false
var _his := 0
var _his_t := 4.0
var _said := {}
var _t := 0.0
var _tin: Node3D


func new_day(_day: int) -> void:
	done = false


func stand(i: int, day: int) -> void:
	up = true
	at = shift.call("g", SPOTS[i][0].x, SPOTS[i][0].y)
	_root = Node3D.new()
	add_child(_root)
	_root.global_position = at
	_f.clear()
	_wet.clear()
	_said.clear()
	_frogged = false
	_his_t = 4.0
	var gone: Array = shift.call("sent")
	var c: Array = OURS
	if not gone.is_empty():
		c = Recital.COLORS.get(String(gone[day % gone.size()]), OURS)
	shade = Color(String(c[0]))
	for k in FLOWERS:
		var a := TAU * k / FLOWERS + 0.4
		var r := RING * (1.0 if k % 2 == 0 else 0.62)
		var n := GameProps.make(&"pump_daisy")
		_root.add_child(n)
		n.global_position = shift.call("g", at.x + sin(a) * r, at.z + cos(a) * r)
		n.rotation.y = a * 3.0
		n.scale = Vector3.ONE * 1.6
		GameProps.tint(n, GRAY)
		_f.append(n)
		_wet.append(0.0)
	_frog = GameProps.make(&"late_frog")
	_root.add_child(_frog)
	_frog_at = shift.call("g", at.x - 0.9, at.z + 0.5)
	_frog.global_position = _frog_at
	_frog.scale = Vector3.ONE * 1.5
	_frog.rotation.y = 0.7
	GameProps.tint(_frog, GRAY)
	_tin = GameProps.make(&"pk_tin")
	_root.add_child(_tin)
	_tin.global_position = shift.call("g", at.x + 0.7, at.z - 0.4)
	GameProps.tint(_tin, shade, 0.12)
	_his = 0
	var p := _by(0)
	who = shift.call("pony", _root, p, _f[0].global_position)
	Shift.lamp(_root, _root.to_local(_tin.global_position + Vector3(0, 1.0, 0)), Color(1.0, 0.8, 0.45), 8.0, 1.5)
	var lantern := GameProps.make(&"lantern")
	_root.add_child(lantern)
	lantern.global_position = shift.call("g", at.x + 1.05, at.z - 0.2)
	_root.add_to_group(&"small_thing")
	set_process(true)


## Where he stands to do that one: on the inside of it.
func _by(i: int) -> Vector3:
	var p := _f[i].global_position
	var in_ := (at - p) * Vector3(1, 0, 1)
	var q := p + in_.normalized() * 1.25
	return shift.call("g", q.x, q.z)


func down() -> void:
	up = false
	set_process(false)
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	who = null
	_f.clear()


func tick(_phase: int, _day: int) -> void:
	pass


## The gray thing you stand at: a flower, the frog (-1), or nothing (-2).
func at_hoof(from: Vector3) -> int:
	var best := -2
	var near := REACH
	for i in _f.size():
		var d := Shift.flat(from).distance_to(Shift.flat(_f[i].global_position))
		if d < near and _wet[i] <= 0.0:
			near = d
			best = i
	if not _frogged and Shift.flat(from).distance_to(Shift.flat(_frog_at)) < minf(near, 1.0):
		best = -1
	return best


func word(from: Vector3) -> String:
	return "" if done or at_hoof(from) == -2 else "paint it"


func use() -> void:
	var i := at_hoof((shift.get("player") as Node3D).global_position)
	if i == -1:
		_the_frog()
	elif i >= 0:
		_paint(i, true)


func _once(id: String, text: String, secs := 2.4) -> void:
	if not _said.has(id):
		_said[id] = true
		shift.call("say", who, text, secs)


func _paint(i: int, yours: bool) -> void:
	_wet[i] = HOLDS
	var n := _f[i]
	GameProps.tint(n, shade, 0.25)
	var s := Vector3.ONE * 1.6
	n.scale = s * Vector3(1.25, 0.6, 1.25)
	n.create_tween().tween_property(n, "scale", s, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var bright := _wet.filter(func(w: float) -> bool: return w > 0.0).size()
	shift.call("snd", "pinkies/pop.wav", n.global_position, -6.0 if yours else -14.0, 0.8 + 0.09 * bright)
	if yours:
		if (shift.call("sent") as Array).is_empty():
			_once("shade", "New shade. Not opened yet.")
		else:
			_once("shade", "Easy. That's the last of the %s." % StockPalette.colour_name(shade).to_lower())
	if bright >= FLOWERS:
		_all()


func _all() -> void:
	done = true
	shift.call("finished", self)
	shift.call("snd", "improve/ding.wav", at, 0.0, 1.1)
	for n in _f:
		if not is_instance_valid(n):
			continue
		var t := n.create_tween()
		t.tween_property(n, "position:y", n.position.y + 0.25, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(n, "position:y", n.position.y, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	shift.call("say", who, "Good as new. Till lunch.", 2.8)
	shift.call("pay", PAYS)


func _the_frog() -> void:
	_frogged = true
	GameProps.tint(_frog, shade, 0.2)
	shift.call("snd", "pump/hiccup.wav", _frog_at, -4.0, 1.5)
	_said["frog"] = true
	shift.call("say", who, "That was a frog.", 1.8)
	var dir := (_frog_at - (shift.get("player") as Node3D).global_position) * Vector3(1, 0, 1)
	dir = dir.normalized() if dir.length() > 0.1 else Vector3.FORWARD
	_frog.rotation.y = atan2(dir.x, dir.z)
	var t := _frog.create_tween()
	t.tween_interval(1.1)
	t.tween_method(func(k: float) -> void:
		var q := _frog_at + dir * 14.0 * k
		_frog.global_position = shift.call("g", q.x, q.z, 0.55 * absf(sin(k * PI * 9.0))), 0.0, 1.0, 5.0)
	t.tween_callback(func() -> void:
		_frog.visible = false
		shift.call("say", who, "He'll do.", 1.6))


func _process(delta: float) -> void:
	if _root == null or not is_instance_valid(who):
		return
	var far: float = shift.call("far", Vector2(at.x, at.z))
	if far > 45.0:
		return
	_t += delta
	if done:
		return
	for i in _f.size():
		if _wet[i] > 0.0:
			_wet[i] -= delta
			if _wet[i] < 3.0:
				# It goes from the edges in: you have seen it going.
				GameProps.tint(_f[i], shade.lerp(GRAY, 1.0 - _wet[i] / 3.0), 0.06 * _wet[i])
			if _wet[i] <= 0.0:
				GameProps.tint(_f[i], GRAY)
				if far < 14.0:
					_once("holds", "It doesn't hold. Be quick.")
	_his_t -= delta
	if _his_t <= 0.0:
		_his_t = HIS
		_his_turn(far)
	if far < 9.0:
		_once("hello", "They were fine this morning. Grab a brush!", 2.8)


## On to the next gray one round, at his own pace.
func _his_turn(_far: float) -> void:
	for k in FLOWERS:
		var i := (_his + 1 + k) % FLOWERS
		if _wet[i] <= 0.0:
			_his = i
			break
	var to := _by(_his)
	Shift.face(who, to)
	Shift.gait(who, &"walk")
	var from := who.global_position
	var secs := maxf(0.4, from.distance_to(to) / 1.5)
	var t := who.create_tween()
	t.tween_method(func(k: float) -> void:
		var q := from.lerp(to, k)
		who.global_position = shift.call("g", q.x, q.z), 0.0, 1.0, secs)
	t.tween_callback(func() -> void:
		if _f.size() <= _his:
			return
		Shift.face(who, _f[_his].global_position)
		Shift.gait(who, &"idle"))
	t.tween_interval(0.7)
	t.tween_callback(func() -> void:
		if not done and _f.size() > _his and _wet[_his] <= 0.0:
			_paint(_his, false))
