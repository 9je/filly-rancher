extends Node
## SHE HAS DONE HER BIT, AND GOES HOME: off across open ground, a stretch at a time, till nopony is looking. With no
## way open to her she stands about till you turn round. Somepony whose story goes on has a mark (`back`), too far or
## with a wall between: she is on it as soon as you see neither her nor it. A story that moves her has her at once.
const OpenGround := preload("res://world/open_ground.gd")
const PACE := 1.25
const GROUP := &"goes_home"
const STRETCH := 7.0
var _wait := 0.6
var _way := Vector3.ZERO
## Where her story wants her, and how she stands there; null for one who is gone when she is gone.
var back: Variant = null
var _then: StringName = &"idle"
var _mine: Tween
var _at := Vector3.INF


func _enter_tree() -> void:
	add_to_group(GROUP)


## Off with her now (a cut hides it).
func strike() -> void:
	var a := get_parent() as StageActor
	if back == null:
		a.queue_free()
		return
	a.stop()
	a.global_transform = back
	a.clip(_then, 0.0)
	_let_go()


func _let_go() -> void:
	set_process(false)
	name = &"HomewardDone"
	queue_free()


func sent_back(to: Transform3D, then: StringName) -> void:
	back = to
	_then = then


static func _seen(cam: Camera3D, at: Vector3) -> bool:
	var p := at + Vector3(0, 0.8, 0)
	var d := p.distance_to(cam.global_position)
	return d < 60.0 and (cam.is_position_in_frustum(p) or d < 3.0)


func _process(delta: float) -> void:
	var a := get_parent() as StageActor
	var cam := get_viewport().get_camera_3d()
	if a == null or cam == null:
		return
	# Her story has moved her.
	if back != null and (_at != Vector3.INF and _at.distance_to(a.global_position) > 1.0 or _mine != null and a._move != _mine):
		_let_go()
		return
	_at = a.global_position
	if not _seen(cam, a.global_position) and (back == null or not _seen(cam, (back as Transform3D).origin)):
		strike()
		return
	_wait -= delta
	if _wait > 0.0:
		return
	var to := _next(a, cam)
	if to == Vector3.INF:
		_wait = 0.5
		a.clip(&"idle", 0.3)
		return
	_way = ((to - a.global_position) * Vector3(1, 0, 1)).normalized()
	a.face(to)
	a.clip(&"walk", 0.25)
	var from := a.global_position
	var off := from.y - _ground(from)
	var stops: Array = []
	for i in range(1, 13):
		var q := from.lerp(to, i / 12.0)
		q.y = _ground(q) + off
		stops.append(q)
	_wait = STRETCH / PACE
	_mine = a.glide(stops, _wait)


## The end of her next stretch: open all the way, away from you, and on the way she was going.
func _next(a: StageActor, cam: Camera3D) -> Vector3:
	var from := a.global_position
	var from_you := ((from - cam.global_position) * Vector3(1, 0, 1)).normalized()
	var best := Vector3.INF
	var most := -INF
	for k in 16:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 16.0)
		var to := from + d * STRETCH
		to.y = _ground(to)
		var good := d.dot(from_you) + d.dot(_way if _way != Vector3.ZERO else -a.global_basis.z * 0.5)
		if good <= most or good < -0.3 or absf(to.y - _ground(from)) > 2.0:
			continue
		if OpenGround.ready() and not OpenGround.clear(from + d * 0.8, to, 0.45) or _walled(a, from, to):
			continue
		most = good
		best = to
	return best


static func _ground(p: Vector3) -> float:
	return float(Pony.ground_height.call(p.x, p.z)) if Pony.ground_height.is_valid() else p.y


## Something she would walk through.
static func _walled(a: Node3D, from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from + Vector3(0, 0.45, 0), to + Vector3(0, 0.45, 0))
	q.collide_with_areas = false
	return not a.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
