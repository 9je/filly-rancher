extends "res://world/valley_place.gd"
## TOM. "The Return of Harmony, part 2" (mlp.fandom.com, looked at 2026-12-27): a gray-blue boulder with flat sides, taller than
## she is, that Rarity took for a diamond and carried home. Say hello, and you see him as she did. She has kept the card.

const AT := Vector2(109.0, -75.0)
const LINES: Array[String] = ["Hello, Tom.", "He is a very good listener.", "You could swear he moved."]
var _tom: Node3D
var _gem: Node3D
var _shine := 0.0
var _n := 0


func mid() -> Vector2:
	return AT


func pieces() -> Array[Callable]:
	return [_stone, _diamond, _card, _path]


func _stone() -> void:
	_tom = put(&"vp_tom", g(AT.x, AT.y) - Vector3(0, 0.15, 0), 0.5)


func _diamond() -> void:
	_gem = put(&"vp_diamond", g(AT.x, AT.y) - Vector3(0, 0.15, 0), 0.5, false)
	_gem.hide()


func _card() -> void:
	var c := put(&"vp_tomsign", g(AT.x - 2.3, AT.y + 1.0), -0.9)
	small(c)
	letters(c, "TOM\nHe is MINE.\nDo not dust.", Vector3(0, 0.875, 0.052), 0.115, Color(0.36, 0.2, 0.5), 0.0, -0.14)


func _path() -> void:
	stones([Vector2(99.0, -66.5), Vector2(103.5, -69.0), Vector2(107.0, -72.6)])


func offer(p: Vector3) -> String:
	return "say hello" if _shine <= 0.0 and Vector2(p.x - AT.x, p.z - AT.y).length() < 3.3 else ""


func use() -> bool:
	_shine = 4.2
	_gem.show()
	_tom.hide()
	snd("gala/shine", _tom.global_position, 0.0, 0.9)
	burst(&"star", _tom.global_position + Vector3(0, 1.5, 0), Color(1, 1, 1), 14, 2.4, 1.6, 1.4, 0.9)
	say(_tom, LINES[_n % LINES.size()], 2.6, 1.4)
	_n += 1
	return true


func _process(delta: float) -> void:
	if _shine <= 0.0:
		return
	var was := _shine
	_shine -= delta
	if int(was * 2.0) != int(_shine * 2.0) and _shine > 0.5:
		burst(&"star", _tom.global_position + Vector3(randf_range(-1, 1), randf_range(0.6, 2.4), randf_range(-1, 1)), Color(0.85, 0.97, 1), 2, 0.7, 0.5, 0.8, 0.8)
	if _shine <= 0.0:
		stop()


func stop() -> void:
	_shine = 0.0
	if _tom != null:
		_tom.show()
	if _gem != null:
		_gem.hide()
