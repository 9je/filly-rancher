extends "res://world/valley_place.gd"
## A TABLE FOR TWO. "Hearts and Hooves Day" (mlp.fandom.com gallery, looked at 2026-12-27): a green pavilion of two roofs with white
## scalloped edges, held up by dark trees; a checked cloth and two glasses of pink punch with hearts coming off it. The Crusaders
## brewed it for Cheerilee and Big Mac, and it was a love poison. Drink, and you will love the first thing you see. It is a stone.
## One of the two glasses is always empty already.

const AT := Vector2(0.0, -119.5)
const DEAR := Vector2(3.9, -118.3)
const LINES: Array[String] = ["Shmoopy-doo?", "You're my sugar bear.", "No, YOU'RE my sugar bear.", "...it is a stone. It was always a stone."]
const EVERY := 2.7
var _full: Node3D
var _dear: Node3D
var _t := -1.0
var _said := 0
var _drunk := -1
var _hearts := 0.0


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
	_t = 0.0
	_said = 0
	_drunk = day
	(_full.find_child("Drink", true, false) as Node3D).hide()
	snd("beach/gulp", _full.global_position)
	burst(&"heart", player.global_position + Vector3(0, 1.4, 0), Color(1.0, 0.42, 0.65), 12, 1.6, 1.8, 1.3, 0.5)
	# (From the open side, south: the both of them.)
	var her := player.global_position + Vector3(0, 1.0, 0)
	var dear := _dear.global_position + Vector3(0, 0.7, 0)
	show_from(her.lerp(dear, 0.5), [her, dear], EVERY * LINES.size(), 5.4, 0.9, 0.45)
	return true


func new_day() -> void:
	if _full != null:
		(_full.find_child("Drink", true, false) as Node3D).show()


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
		_t = -1.0


func stop() -> void:
	_t = -1.0
