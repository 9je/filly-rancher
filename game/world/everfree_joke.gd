extends "res://world/valley_place.gd"
## POISON JOKE (docs/AREA_EVERFREE.md). "Bridle Gossip": blue flowers across the path, and next morning everypony is the wrong way
## round somehow; Applejack is Appletini, the size of an apple. "Leaves of three let it be, leaves of blue... " and nopony minds it.
##
## THREE BEDS of it beside the way. Go through one and nothing happens; for as long as it takes to be sure that nothing has. Then she
## is a quarter of her size, for forty seconds, and what lives in the grass is not. Once a day.

const PiecePace := preload("res://world/piece_pace.gd")
const BEDS: Array[float] = [22.0, 50.0, 99.0]
const R := 1.5
const WAITS := 3.2
const LASTS := 40.0
const SMALL := 0.27

var tale: Node3D
var deep: Node3D
var beds: Array[Vector2] = []
## -1: not on her. Else seconds since she went through.
var t := -1.0
var small_now := false
var _day_of := -1
var _laid := false


func setup(tale_: Node3D) -> void:
	name = "EverfreeJoke"
	tale = tale_
	deep = tale.get("deep")
	ranch = tale.get("ranch")
	player = tale.get("player")


## At the side of the way, where a pony cuts the corner.
static func bed(way: GDScript, z: float, side: float) -> Vector2:
	var best := Vector2(0, z)
	var low := INF
	# (Once: asked again for every one of the ninety it was 65 ms, five times over, in the wood's first second.)
	var mid := _mid(way, z)
	for i in 90:
		var x := -22.0 + 0.5 * i
		var w: Vector2 = way.call("way_at", x, z)
		var off := absf(w.y - w.x - 1.0) + (0.0 if signf(x - mid) == side else 50.0)
		if off < low:
			low = off
			best = Vector2(x, z)
	return best


static func _mid(way: GDScript, z: float) -> float:
	var x := 0.0
	var low := INF
	for i in 90:
		var w: Vector2 = way.call("way_at", -22.0 + 0.5 * i, z)
		if w.x < low:
			low = w.x
			x = -22.0 + 0.5 * i
	return x


func _lay() -> void:
	_laid = true
	for i in BEDS.size():
		var b := bed(deep.get_script(), BEDS[i], 1.0 if i % 2 == 0 else -1.0)
		beds.append(b)
		for k in 6:
			var q := b + Vector2(sin(k * 2.4), cos(k * 2.4)) * 0.42 * sqrt(float(k))
			small(put(&"ef_joke", deep.call("at", q.x, q.y, -0.03), k * 1.7, false, 1.2 + 0.25 * (k % 3)), 60.0)


func _process(delta: float) -> void:
	if player == null or deep == null:
		return
	if not bool(deep.get("inside")):
		if t >= 0.0:
			_over(false)
		return
	if not _laid:
		if bool(tale.get("_laid")) and bool(tale.call("found")) and PiecePace.may() and not Cinematic.is_playing():
			var from := Time.get_ticks_usec()
			_lay()
			PiecePace.took(from, _lay)
		return
	if t < 0.0:
		var today := int(tale.get("_day"))
		if _day_of == today or not _free():
			return
		var o: Vector3 = deep.get("o")
		var p := Vector2(player.global_position.x - o.x, player.global_position.z - o.z)
		for b in beds:
			if p.distance_to(b) < R:
				_day_of = today
				t = 0.0
				snd("strays/pat", player.global_position, -2.0, 1.5)
				burst(&"puff", player.global_position + Vector3(0, 0.4, 0), Color(0.45, 0.62, 1.0), 9, 1.3, 0.9, 1.1, 0.35)
		return
	# (A story, a film or a game has first call on the size of her.)
	if not _free():
		if small_now:
			_over(false)
		return
	t += delta
	if not small_now and t > WAITS:
		small_now = true
		snd("wild/sneeze", player.global_position, 3.0, 1.2)
		snd("strays/pop", player.global_position, 4.0, 1.7)
		burst(&"star", player.global_position + Vector3(0, 0.8, 0), Color(0.5, 0.68, 1.0), 8, 1.3, 1.0, 0.9, 0.35)
		_size(1.0, SMALL, 0.45)
		(func() -> void:
			await get_tree().create_timer(1.3, false).timeout
			if small_now:
				say(player, "Did everything get bigger?", 2.6, 0.6)).call()
	elif small_now and t > WAITS + LASTS:
		_over(true)


func _free() -> bool:
	return not Cinematic.is_playing() and not bool(tale.get("_busy")) and int((tale.get("hydra") as Node).get("state")) == 0 \
			and int((tale.get("organ") as Node).get("state")) == 0 and int((tale.get("zap") as Node).get("state")) == 0


var _tw: Tween
func _size(from: float, to: float, secs: float) -> void:
	var v := player.get("visuals") as Node3D
	if v == null:
		return
	if _tw != null:
		_tw.kill()
	v.scale = Vector3.ONE * from
	if secs <= 0.0:
		v.scale = Vector3.ONE * to
		return
	_tw = create_tween()
	_tw.tween_property(v, "scale", Vector3.ONE * to, secs).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _over(shown: bool) -> void:
	t = -1.0
	if not small_now:
		return
	small_now = false
	_size(SMALL, 1.0, 0.4 if shown else 0.0)
	if shown:
		snd("strays/pop", player.global_position, 4.0, 0.9)
