extends Node3D
## THE LINE (docs/HEIST.md, the night): the ponies you have let out, nose to tail behind you.
##
## They go where you went, not where you are. The longer it is, the longer it takes to get past anything.
##   WALK, and they are careful: each one stops before a press and waits until she can get across.
##   RUN, and they run with you, all of them, whatever is over their heads.
## Get too far ahead and the last of them lose you: they stand where they are, in the dark, until you come
## back for them. One that a press comes down on is gone. Nothing brings her back.
##
## Nothing in here knows the factory. A danger is a box on the ground and a question: will it come down on
## somepony who is in it from `a` to `b` seconds from now? (night_line.gd danger)

signal joined(pony: Node3D, count: int)
signal lost(pony: Node3D)
signal found(pony: Node3D)
signal pressed(pony: Node3D)

const GAP := 1.25
## Her own pace, careful and scared: a little better than your walk, a little less than your run.
const TROT := 3.4
const BOLT := 6.4
## This far behind her place in the line and she has lost you.
const FAR := 7.5
## Come this near and she is with you again.
const NEAR := 2.6
const STEP := 0.15
## She wants this much longer than it takes her.
const SURE := 0.25

## Each: node, on (metres along the trail), lost (bool), waits (bool), gone (bool).
var line: Array[Dictionary] = []
## Each: box (Rect2 on the ground: x, z), down (Callable(a, b) -> bool).
var dangers: Array[Dictionary] = []
var running := false

## Where you went, and how far along each place is.
var _trail: Array[Vector3] = []
var _at: Array[float] = []


func danger(box: Rect2, down: Callable) -> void:
	dangers.append({"box": box, "down": down})


## You, from here on. Clears where you went before; the line stays.
func start(at: Vector3) -> void:
	_trail = [at]
	_at = [0.0]


func length() -> float:
	return _at[-1] if not _at.is_empty() else 0.0


## Those who are with you: not lost, not gone.
func with_you() -> int:
	return line.filter(func(p: Dictionary) -> bool: return not p.lost and not p.gone).size()


## She falls in at the end, from where she stands.
func add(node: Node3D) -> void:
	var p := {"node": node, "on": length(), "lost": false, "waits": false, "gone": false, "in": false}
	line.append(p)
	joined.emit(node, with_you())


## Where on the trail it is `s` metres along.
func place(s: float) -> Vector3:
	if _trail.is_empty():
		return Vector3.INF
	s = clampf(s, _at[0], _at[-1])
	var i := _at.bsearch(s)
	if i <= 0:
		return _trail[0]
	if i >= _at.size():
		return _trail[-1]
	var a := _at[i - 1]
	return _trail[i - 1].lerp(_trail[i], (s - a) / maxf(_at[i] - a, 0.0001))


func tick(delta: float, you: Vector3, run: bool) -> void:
	running = run
	if _trail.is_empty():
		start(you)
	var d := you.distance_to(_trail[-1])
	if d >= STEP:
		_trail.append(you)
		_at.append(_at[-1] + d)
	var end := length()
	var behind := 0
	for p in line:
		if p.gone:
			continue
		if p.lost:
			if _flat(p.node.global_position, you) < NEAR:
				p.lost = false
				# To the end of it, by the way you came to her.
				p.on = end
				line.erase(p)
				line.append(p)
				found.emit(p.node)
				break
			continue
		behind += 1
		_go(p, end - GAP * behind, delta)
	_look_up(delta)
	_forget()


## One of them, on toward her own place in the line.
func _go(p: Dictionary, want: float, delta: float) -> void:
	var node := p.node as Node3D
	var goal := place(want)
	p.waits = false
	if _flat(node.global_position, goal) > FAR + GAP:
		p.lost = true
		lost.emit(node)
		return
	var speed := (BOLT if running else TROT) * delta
	var to: Vector3
	# Just let out, she comes to the trail first; from then on she is on it.
	var here := place(p.on)
	if not p.in and _flat(node.global_position, here) > 0.3:
		to = node.global_position.move_toward(here, speed)
	else:
		p.in = true
		if want <= float(p.on):
			return
		var on := minf(want, float(p.on) + speed)
		if not running and not _clear(node.global_position, float(p.on), on, want):
			p.waits = true
			return
		p.on = on
		to = place(on)
	var way := to - node.global_position
	node.global_position = to
	if Vector2(way.x, way.z).length() > 0.0005:
		node.rotation.y = lerp_angle(node.rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-delta * 10.0))


## May she take this step? In the box already: always, she is not one to stand there.
func _clear(at: Vector3, on: float, next: float, want: float) -> bool:
	var q := place(next)
	for d in dangers:
		var box: Rect2 = d.box
		if box.has_point(Vector2(at.x, at.z)) or not box.has_point(Vector2(q.x, q.z)):
			continue
		# How long until she is out at the far side.
		var s := next
		while s < want and box.has_point(Vector2(place(s).x, place(s).z)):
			s += STEP
		# Not until there is room for her over there.
		if s >= want:
			return false
		if bool((d.down as Callable).call(0.0, (s - on) / TROT + SURE)):
			return false
	return true


## What came down just now, and on whom.
func _look_up(delta: float) -> void:
	for d in dangers:
		if not bool((d.down as Callable).call(-delta, 0.0)):
			continue
		for p in line:
			var at: Vector3 = p.node.global_position
			if not p.gone and (d.box as Rect2).has_point(Vector2(at.x, at.z)):
				p.gone = true
				pressed.emit(p.node)


## The part of the trail nopony needs any more.
func _forget() -> void:
	var need := length()
	for p in line:
		if not p.lost and not p.gone:
			need = minf(need, float(p.on))
	need -= GAP * (line.size() + 2) + FAR
	var n := 0
	while n < _at.size() - 2 and _at[n + 1] < need:
		n += 1
	if n > 60:
		_trail = _trail.slice(n)
		_at = _at.slice(n)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
