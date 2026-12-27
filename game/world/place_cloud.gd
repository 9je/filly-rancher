extends "res://world/valley_place.gd"
## UP TO RAINBOW DASH'S. Her house has hung over the valley since the first day, and nopony could get there. (Cloudominium/Gallery,
## mlp.fandom.com, looked at 2026-12-27: white columns, a rainbow over it and rainbows running off the edge, her mailbox with a
## bolt on it. In "Sonic Rainboom", at the rainbow pool, Pinkie dips a hoof in and tastes it. It is spicy.)
## Three clouds that throw you. Nothing up there but the view, the post and the pool. If she was sent, it is to let.

const PADS: Array[Vector3] = [Vector3(100.0, 0.25, 5.0), Vector3(102.5, 6.4, 8.5), Vector3(97.5, 11.3, 6.5)]
const LAWN := Vector3(90.6, 19.7, -1.4)
const BOX := Vector2(88.2, 1.0)
## (The falls' own pool is up against her door, over a step nopony can climb. This is on the lawn.)
const POOL := Vector2(86.8, -3.4)
const SIZE := 0.42
const HOP := 0.85
const TASTES: Array[String] = ["SPICY!", "Still spicy.", "Why is it still spicy?"]
var pads: Array[Node3D] = []
var _hops: Array[Vector3] = []
var _i := 0
var _k := 0.0
var _from := Vector3.ZERO
var _lawn_y := 19.7
var _let: Node3D
var _mail: Node3D
var _tasted := 0
var _swirl: Node3D


func mid() -> Vector2:
	return Vector2(94.0, 1.0)


func pieces() -> Array[Callable]:
	return [_pad.bind(0), _pad.bind(1), _pad.bind(2), _box, _pool, _post]


func _spot(i: int) -> Vector3:
	var at := g(PADS[0].x, PADS[0].z)
	return Vector3(PADS[i].x, at.y + PADS[i].y, PADS[i].z)


func _pad(i: int) -> void:
	var n := GameProps.make_cloud(&"cl_step")
	add_child(n)
	n.position = _spot(i) - Vector3(0, 0.35, 0)
	n.rotation.y = i * 1.3
	n.scale = Vector3.ONE * SIZE
	pads.append(n)


## How high her cloud is there (the lawn of it is solid, and not flat).
func _top(x: float, z: float, or_else: float) -> float:
	if not is_inside_tree():
		return or_else
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 24.0, z), Vector3(x, 14.0, z), 0xffffffff, [player.get_rid()]))
	return float(hit.position.y) if not hit.is_empty() else or_else


func _box() -> void:
	_mail = put(&"vp_mailbox", Vector3(BOX.x, _top(BOX.x, BOX.y, 18.6), BOX.y), 0.5)
	_let = put(&"vp_tolet", Vector3(BOX.x + 1.9, _top(BOX.x + 1.9, BOX.y - 0.2, 18.6), BOX.y - 0.2), PI + 0.3, false)
	letters(_let, "TO LET", Vector3(0, 1.22, 0.082), 0.20)
	letters(_let, "Sunny Acres", Vector3(-0.10, 0.98, 0.082), 0.10)
	_let.visible = sent(&"rainbowdash")


func _pool() -> void:
	var y := func(x: float, z: float) -> float: return _top(POOL.x + x, POOL.y + z, 19.5)
	var up := Vector3(y.call(-1.1, 0.0) - y.call(1.1, 0.0), 2.2, y.call(0.0, -1.0) - y.call(0.0, 1.0)).normalized()
	var p := put(&"vp_pool", Vector3(POOL.x, y.call(0.0, 0.0) + 0.06, POOL.y), 0.0, false)
	p.basis = Basis(Quaternion(Vector3.UP, up))
	_swirl = p.find_child("Swirl", true, false)


func _process(delta: float) -> void:
	if _swirl != null:
		_swirl.rotate_y(-0.7 * delta)


func _post() -> void:
	put(&"vp_to_cloud", g(93.0, 13.5), 0.9)
	stones([Vector2(94.0, 12.0), Vector2(96.5, 9.0), Vector2(98.5, 6.8)], 1.5)


func hours() -> void:
	if _let != null:
		_let.visible = sent(&"rainbowdash")


func _up_there(p: Vector3) -> bool:
	return p.y > 14.0


func offer(p: Vector3) -> String:
	if busy:
		return ""
	if not _up_there(p):
		return "bounce" if Vector2(p.x - PADS[0].x, p.z - PADS[0].z).length() < 2.4 else ""
	if Vector2(p.x - POOL.x, p.z - POOL.y).length() < 2.6:
		return "taste it"
	if Vector2(p.x - BOX.x, p.z - BOX.y).length() < 1.8:
		return "read her mail"
	return "hop off" if Vector2(p.x - LAWN.x, p.z - LAWN.z).length() < 3.0 else ""


func use() -> bool:
	var p := player.global_position
	match offer(p):
		"bounce":
			_lawn_y = _top(LAWN.x, LAWN.z, LAWN.y)
			_go([_spot(0), _spot(1), _spot(2), Vector3(LAWN.x, _lawn_y + 0.05, LAWN.z)])
		"hop off":
			var foot := g(PADS[0].x - 2.6, PADS[0].z + 1.2)
			_go([_spot(2), _spot(1), _spot(0), foot])
		"taste it":
			_taste()
		"read her mail":
			snd("gala/flap", _mail.global_position, -4.0)
			say(_mail, "\"Dear Neighbor. Your falls are loud.\"" if not sent(&"rainbowdash") else "\"Your Sunny Acres pass is inside!\"", 3.0, 0.2)
		_:
			return false
	return true


func _taste() -> void:
	snd("beach/gulp", player.global_position, 0.0, 1.2)
	say(player, TASTES[mini(_tasted, TASTES.size() - 1)], 2.2)
	_tasted += 1
	for c: Color in [Color(0.95, 0.25, 0.25), Color(1.0, 0.62, 0.2), Color(1.0, 0.9, 0.3), Color(0.4, 0.85, 0.4), Color(0.35, 0.65, 1.0), Color(0.7, 0.45, 0.95)]:
		burst(&"puff", player.global_position + Vector3(0, 1.5, 0), c, 3, 1.3, 1.4, 1.1, 0.42)


func _go(to: Array[Vector3]) -> void:
	_hops = to
	_i = 0
	_k = 0.0
	_from = player.global_position
	busy = true


func stop() -> void:
	if busy:
		busy = false
		player.call("carry_to", _hops[-1])
		player.call("let_go")


func _physics_process(delta: float) -> void:
	if not busy:
		return
	var to := _hops[_i]
	var secs := HOP if _i > 0 else 0.45
	_k = minf(1.0, _k + delta / secs)
	var high := maxf(_from.y, to.y) + (2.4 if _i > 0 else 0.8)
	# Up and over: the top of the throw is where the arc says, not halfway along.
	var a := sqrt(high - _from.y)
	var b := sqrt(high - to.y)
	var u := _k * (a + b)
	var at := _from.lerp(to, _k)
	at.y = high - (a - u) * (a - u)
	player.call("carry_to", at)
	var way := to - _from
	if Vector2(way.x, way.z).length() > 0.3:
		player.call("carried_facing", atan2(-way.x, -way.z), clampf((_k - 0.5) * 0.7, -0.35, 0.3) if _i > 0 else 0.0)
	if _k < 1.0:
		return
	var pad := _pad_at(to)
	if pad != null:
		snd("cloud/bounce", to, 0.0, 0.95 + 0.12 * _i)
		burst(&"puff", to, Color(1, 1, 1, 0.9), 7, 1.6, 0.4, 0.6, 0.6)
		var tw := pad.create_tween()
		tw.tween_property(pad, "scale", Vector3(1.2, 0.55, 1.2) * SIZE, 0.07)
		tw.tween_property(pad, "scale", Vector3.ONE * SIZE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	else:
		snd("cloud/land", to)
	_from = to
	_k = 0.0
	_i += 1
	if _i >= _hops.size():
		busy = false
		player.call("let_go")


func _pad_at(p: Vector3) -> Node3D:
	for i in pads.size():
		if _spot(i).distance_to(p) < 0.1:
			return pads[i]
	return null
