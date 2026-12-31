extends "res://world/valley_place.gd"
## MOVING DAY ("Feeling Pinkie Keen", S1E15; mlp.fandom.com, looked at 2026-12-30): Fluttershy carts the frogs from the pond to
## Froggy Bottom Bogg, because there are too many of them, and they fall out of the cart, on ponies. Five have got off. Walk up to
## one and it rides on your back; run at it and it is gone. The sixth comes the way they do.
## They are back in the morning. Frogs are.

const CART := Vector2(-8.2, 102.6)
const CART_YAW := 0.9
const FROGS: Array[Vector2] = [Vector2(-3.4, 100.4), Vector2(-3.2, 104.4), Vector2(-10.4, 98.8), Vector2(-12.6, 105.0), Vector2(-14.2, 101.0)]
const PAY := 20
## Faster than this, and it hops.
const STARTLES := 3.4
const HOPS := 3
const ALL := 6

var got := 0
var _frogs: Array[Node3D] = []
var _home: Array[Vector3] = []
## Of each: 0 on the grass, 1 in the air, 2 on your back, 3 in the cart.
var _is: Array[int] = []
var _hopped: Array[int] = []
var _cart: Node3D
var _t := 0.0
var _falls := -1.0
var _riding := false


func mid() -> Vector2:
	return CART


func pieces() -> Array[Callable]:
	var out: Array[Callable] = [_the_cart, _board, _reeds]
	for i in ALL:
		out.append(_frog.bind(i))
	return out


func _the_cart() -> void:
	_cart = put(&"vp_frogcart", g(CART.x, CART.y), CART_YAW)


func _board() -> void:
	var b := put(&"vp_notice", g(CART.x + 2.3, CART.y - 1.9), PI + 0.3, true, 1.1)
	small(b)
	letters(b, "TO FROGGY BOTTOM\nSix to a cart.\nWalk. They startle. F.", Vector3(0, 0.93, 0.052), 0.096, Color(0.36, 0.20, 0.30), 0.05, 0.0, 0.78)


func _reeds() -> void:
	for q: Vector2 in [Vector2(-2.2, 99.0), Vector2(-1.8, 102.2), Vector2(-2.4, 105.8)]:
		small(put(&"reed", g(q.x, q.y), q.y, false, 1.0))


func _frog(i: int) -> void:
	var f := GameProps.make(&"imp_frog")
	add_child(f)
	small(f)
	f.scale = Vector3.ONE * (1.0 + 0.16 * sin(i * 2.6))
	_frogs.append(f)
	_is.append(0)
	_hopped.append(0)
	var q := _sits(i)
	_home.append(g(q.x, q.y))
	if i == ALL - 1:
		_as_it_is()


## Where each starts. Once she who drives the cart has been sent they do not run about any more: they sit round it and wait.
func _sits(i: int) -> Vector2:
	if i >= FROGS.size():
		return CART
	if sent(&"fluttershy"):
		var a := CART_YAW + PI + (i - 2) * 0.42
		return CART + Vector2(sin(a), cos(a)) * 2.7
	return FROGS[i]


func _done() -> bool:
	return int(story("frogs_day", -1)) == day


func _as_it_is() -> void:
	if _frogs.size() < ALL:
		return
	got = 0
	_falls = -1.0
	_riding = false
	for i in ALL:
		_hopped[i] = 0
		var q := _sits(i)
		_home[i] = g(q.x, q.y)
		if _done():
			_is[i] = 3
			_in_the_cart(i)
		else:
			_is[i] = 0
			_frogs[i].visible = i < FROGS.size()
			_frogs[i].position = _home[i]
			_frogs[i].rotation = Vector3(0, atan2(CART.x - q.x, CART.y - q.y) if sent(&"fluttershy") else i * 1.7, 0)


func _in_the_cart(i: int) -> void:
	_frogs[i].visible = true
	_frogs[i].global_position = _seat(i)
	_frogs[i].rotation = Vector3(0, CART_YAW + i * 1.1, 0)


func _seat(i: int) -> Vector3:
	return _cart.to_global(Vector3(-0.34 + 0.34 * (i % 3), 0.66, -0.55 if i < 3 else 0.35))


func new_day() -> void:
	_as_it_is()


func hours() -> void:
	if got == 0 and _falls < 0.0:
		_as_it_is()


## Out of sight of them they get down again.
func stop() -> void:
	top_line("")
	if not _riding:
		_as_it_is()


func _near_one(p: Vector3) -> int:
	for i in FROGS.size():
		if _is[i] == 0 and Vector2(p.x - _frogs[i].position.x, p.z - _frogs[i].position.z).length() < 1.75:
			return i
	return -1


func offer(p: Vector3) -> String:
	if _frogs.size() < ALL or _riding or _falls >= 0.0 or _done():
		return ""
	if _near_one(p) >= 0:
		return "pick up"
	if got == ALL and Vector2(p.x - CART.x, p.z - CART.y).length() < 3.4:
		return "all aboard"
	return ""


func use() -> bool:
	var i := _near_one(player.global_position)
	if got == ALL:
		_all_aboard()
		return true
	if i < 0:
		return false
	_up(i)
	snd("visits/bunny_hop", player.global_position, 0.0, 1.3)
	if got == FROGS.size():
		# (Twitch-a-twitch.)
		_falls = 0.0
		say(player, "Twitch-a twitch-a twitch.", 1.8, 2.7)
	return true


func _up(i: int) -> void:
	_is[i] = 2
	got += 1
	top_line("%d / %d" % [got, ALL])


func _visuals() -> Node3D:
	var v := player.get_node_or_null(^"Visuals") as Node3D
	return v if v != null else player


## On your back, one on top of the other, and not one of them sits still.
func _on_you(k: int) -> Vector3:
	var v := _visuals()
	return v.global_position + v.global_basis.orthonormalized() * Vector3(0.06 * sin(_t * 3.0 + k) * k, 1.0 + 0.25 * k + 0.03 * absf(sin(_t * 7.0 + k)), 0.05)


func _all_aboard() -> void:
	_riding = true
	top_line("")
	var tw := create_tween()
	for i in ALL:
		var f := _frogs[ALL - 1 - i]
		var k := ALL - 1 - i
		tw.tween_callback(func() -> void:
			_is[k] = 1
			snd("visits/bunny_hop", f.global_position, -2.0, 1.1 + 0.08 * i)
			var a := f.global_position
			var b := _seat(k)
			var hop := create_tween()
			hop.tween_method(func(u: float) -> void:
				f.global_position = a.lerp(b, u) + Vector3(0, sin(PI * u) * 0.9, 0), 0.0, 1.0, 0.34)
			hop.tween_callback(func() -> void: _is[k] = 3))
		tw.tween_interval(0.24)
	tw.tween_interval(0.4)
	tw.tween_callback(func() -> void:
		keep("frogs_day", day)
		_riding = false
		got = 0
		ranch.call("_pay_winnings", PAY)
		ranch.call("_toast", "+%d bits" % PAY)
		say(_cart, "They will be back by morning.", 2.2, 1.7))
	tw.tween_interval(2.6)
	tw.tween_callback(func() -> void: say(_cart, "Frogs always are.", 2.2, 1.7))


func _process(delta: float) -> void:
	if _frogs.size() < ALL:
		return
	_t += delta
	var k := 0
	for i in ALL:
		var f := _frogs[i]
		match _is[i]:
			2:
				f.global_position = f.global_position.lerp(_on_you(k), 1.0 - exp(-22.0 * delta))
				f.rotation.y = _visuals().global_rotation.y + 0.4 * sin(_t * 1.3 + i * 2.0)
				k += 1
			0:
				if i < FROGS.size():
					_minds(i, f)
			3:
				f.scale.y = f.scale.x * (1.0 + 0.05 * sin(_t * 4.0 + i))
	if _falls >= 0.0:
		_falls += delta
		if _falls > 1.5:
			var u := minf(1.0, (_falls - 1.5) / 0.75)
			var last := _frogs[ALL - 1]
			last.visible = true
			var on := _on_you(got)
			last.global_position = on + Vector3(0, 13.0 * (1.0 - u * u), 0)
			last.rotation = Vector3(u * 9.0, 0, u * 5.0)
			if u >= 1.0:
				_falls = -1.0
				last.rotation = Vector3.ZERO
				_up(ALL - 1)
				snd("strays/pop", on, 2.0, 0.6)
				burst(&"star", on, Color(1, 1, 1), 6, 1.0, 0.6, 0.6, 0.5)
				if player.has_method("stumble"):
					player.call("stumble", 0.8)


## It sits, it swells, and it goes off if it is run at.
func _minds(i: int, f: Node3D) -> void:
	f.scale.y = f.scale.x * (1.0 + 0.05 * sin(_t * 4.0 + i))
	if sent(&"fluttershy") or _hopped[i] >= HOPS:
		return
	var d := f.position - player.global_position
	d.y = 0.0
	if d.length() > 2.5 or Vector2(player.velocity.x, player.velocity.z).length() < STARTLES:
		return
	_hopped[i] += 1
	_is[i] = 1
	var a := f.position
	# Off to the side of you, and never far from where it lives.
	var to := a + d.normalized().rotated(Vector3.UP, 0.6 if i % 2 else -0.6) * 2.4
	if to.distance_to(_home[i]) > 3.0:
		to = _home[i]
	to = g(to.x, to.z)
	f.rotation.y = atan2(to.x - a.x, to.z - a.z)
	snd("visits/bunny_hop", a, -4.0, 1.5)
	var tw := create_tween()
	tw.tween_method(func(u: float) -> void:
		f.position = a.lerp(to, u) + Vector3(0, sin(PI * u) * 0.8, 0), 0.0, 1.0, 0.42)
	tw.tween_callback(func() -> void:
		if _is[i] == 1:
			_is[i] = 0)
