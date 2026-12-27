extends "res://world/valley_place.gd"
## A TABLE FOR TWO. "Hearts and Hooves Day" (mlp.fandom.com gallery, looked at 2026-12-27): a green pavilion of two roofs with white
## scalloped edges, held up by dark trees; a checked cloth and two glasses of pink punch with hearts coming off it. The Crusaders
## brewed it for Cheerilee and Big Mac, and it was a love poison. Drink, and you will love the first thing you see. It is a stone.
## (In it they cannot stay a hoof apart: "Shmoopy!", hearts, noses together. So she goes to it, round it, and leans on it.)
## One of the two glasses is always empty already.

const AT := Vector2(0.0, -119.5)
## (On the open side, where the way in is: no trunk between it and the lens.)
const DEAR := Vector2(-2.2, -115.3)
const DOOR := Vector2(-0.4, -117.3)
const CLOSE := 0.98
const LINES: Array[String] = ["Shmoopy-doo?", "You're my sugar bear.", "No, YOU'RE my sugar bear.", "...it is a stone. It was always a stone."]
const EVERY := 2.7
var _full: Node3D
var _dear: Node3D
var _t := -1.0
var _said := 0
var _drunk := -1
var _hearts := 0.0
var _from := Vector2.ZERO


func mid() -> Vector2:
	return AT


func pieces() -> Array[Callable]:
	return [_house, _table, _tree.bind(Vector2(-7.0, -121.5), 0.5), _tree.bind(Vector2(6.4, -123.0), -0.5), _post, _path]


func _house() -> void:
	put(&"vp_gazebo", g(AT.x, AT.y))


func _table() -> void:
	_full = put(&"vp_cup", g(AT.x - 0.45, AT.y + 0.45) + Vector3(0, 0.05, 0), 0.0, false)
	var other := put(&"vp_cup", g(AT.x + 0.5, AT.y + 0.35) + Vector3(0, 0.05, 0), 0.0, false)
	(other.find_child("Drink", true, false) as Node3D).hide()
	small(_full)
	small(other)
	_dear = put(&"vp_dear", g(DEAR.x, DEAR.y), 0.4)


func _tree(at: Vector2, yaw: float) -> void:
	put(&"vp_hearttree", g(at.x, at.y), yaw)


func _post() -> void:
	put(&"vp_to_heart", g(-14.0, -100.5), -1.0)


func _path() -> void:
	stones([Vector2(-13.0, -102.5), Vector2(-8.0, -107.5), Vector2(-3.0, -112.0), Vector2(-0.5, -116.2)])


func offer(p: Vector3) -> String:
	return "drink" if _t < 0.0 and _drunk != day and Vector2(p.x - AT.x, p.z - AT.y).length() < 1.7 else ""


func use() -> bool:
	if _t >= 0.0:
		return false
	_t = 0.0
	_said = 0
	_drunk = day
	(_full.find_child("Drink", true, false) as Node3D).hide()
	snd("beach/gulp", _full.global_position)
	burst(&"heart", player.global_position + Vector3(0, 1.4, 0), Color(1.0, 0.42, 0.65), 12, 1.6, 1.8, 1.3, 0.5)
	_from = Vector2(player.global_position.x, player.global_position.z)
	busy = true
	# (From the open side, south: the both of them, and the table behind.)
	var dear := _dear.global_position + Vector3(0, 0.7, 0)
	var mid_of_it := g(-1.6, -116.0) + Vector3(0, 0.95, 0)
	show_from(mid_of_it, [dear, _at_side(0.0) + Vector3(0, 1.0, 0), g(DOOR.x, DOOR.y) + Vector3(0, 1.0, 0)], EVERY * LINES.size() + 0.6, 5.8, 0.9, 0.0)
	return true


func new_day() -> void:
	if _full != null:
		(_full.find_child("Drink", true, false) as Node3D).show()


func _look_at_it(p: Vector2) -> float:
	return atan2(p.x - DEAR.x, p.y - DEAR.y)


## By it, `a` round it from the side the lens is on.
func _at_side(a: float) -> Vector3:
	return g(DEAR.x + cos(a) * CLOSE, DEAR.y + sin(a) * CLOSE)


## Where love takes her: [place, way she looks, how far over she leans].
func _smitten(t: float) -> Array:
	var side := _at_side(0.0)
	var to := Vector2(side.x, side.z)
	if t < 0.9:
		return [g(_from.x, _from.y), _look_at_it(_from), 0.0]
	if t < 2.7:
		# There, in hops.
		var a := _from.distance_to(DOOR)
		var b := DOOR.distance_to(to)
		var k := smoothstep(0.0, 1.0, (t - 0.9) / 1.8) * (a + b)
		var p := _from.lerp(DOOR, k / maxf(a, 0.01)) if k < a else DOOR.lerp(to, (k - a) / b)
		var way := DOOR - _from if k < a and a > 0.3 else to - DOOR
		return [g(p.x, p.y) + Vector3(0, 0.22 * absf(sin((t - 0.9) * 7.0)), 0), atan2(-way.x, -way.y), 0.0]
	if t < 5.9:
		# Twice round it.
		var a := smoothstep(0.0, 1.0, (t - 2.7) / 3.2) * TAU * 2.0
		return [_at_side(a) + Vector3(0, 0.16 * absf(sin((t - 2.7) * 6.0)), 0), atan2(sin(a), -cos(a)), -0.12]
	if t < 0.8 + EVERY * 3.0:
		# Against it, cheek and shoulder.
		if t > 7.0 and t < 8.1:
			# (Once round on the spot, off the ground.)
			var k := (t - 7.0) / 1.1
			return [_at_side(0.0) + Vector3(0, 0.42 * sin(k * PI), 0), PI * 0.5 + 0.35 + TAU * smoothstep(0.0, 1.0, k), 0.0]
		var rub := sin((t - 5.9) * 5.0)
		var q := _at_side(0.10 * rub)
		return [q + (_dear.global_position - q) * Vector3(1, 0, 1) * (0.10 + 0.05 * rub), PI * 0.5 + 0.35 + 0.22 * rub, 0.10 * rub]
	# Oh.
	var back := smoothstep(0.0, 1.0, (t - 0.8 - EVERY * 3.0 - 0.5) / 0.8)
	return [g(to.x + 0.75 * back, to.y + 0.15 * back), PI * 0.5, 0.0]


func _physics_process(_d: float) -> void:
	if _t < 0.0:
		return
	# (The way out of it is to walk away.)
	if _t > 0.6 and Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back").length() > 0.5 or Cinematic.is_playing():
		stop()
		return
	var s := _smitten(_t)
	player.call("carry_to", s[0], _t > 5.9 and _t < 0.8 + EVERY * 3.0)
	player.call("carried_facing", s[1], s[2])


func _process(delta: float) -> void:
	_hearts -= delta
	if _hearts <= 0.0:
		# (Off the glass while it is full; off you, and off your dear, while it lasts.)
		_hearts = 0.55 if _t >= 0.0 else 1.6
		if _t >= 0.0:
			burst(&"heart", player.global_position + Vector3(0, 1.7, 0), Color(1.0, 0.45, 0.68), 2, 0.7, 1.2, 1.3, 0.42)
			if _said < LINES.size():
				burst(&"heart", _dear.global_position + Vector3(0, 0.9, 0), Color(1.0, 0.6, 0.78), 1, 0.5, 1.1, 1.3, 0.36)
		elif _drunk != day:
			burst(&"heart", _full.global_position + Vector3(0, 0.3, 0), Color(1.0, 0.45, 0.68), 1, 0.15, 0.8, 1.5, 0.2)
	if _t < 0.0:
		return
	_t += delta
	if _said < LINES.size() and _t > 0.8 + EVERY * _said:
		say(player, LINES[_said], EVERY - 0.3)
		if _said < LINES.size() - 1:
			snd("caves/heart", _dear.global_position, -4.0, 1.0 + 0.08 * _said)
		_said += 1
	if _t > EVERY * LINES.size() + 0.4:
		stop()


func stop() -> void:
	if _t < 0.0:
		return
	_t = -1.0
	busy = false
	player.call("let_go")
