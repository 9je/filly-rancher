extends "res://char_games/char_game.gd"
## SUNSET SHIMMER: the mirror portal. Three standing mirrors; she steps into one and comes out
## of another, and the glass she is about to come out of ripples first. Walk into the mirror
## that rippled and you meet her on the other side. Three rounds.
## SHOW: she walks into the left mirror, the right one ripples, she steps out of it.
## PLAY: she steps into a mirror, one ripples for a moment, walk into it. The wrong glass is just
## glass: a bonk (soft miss), and the right one ripples again.

const ROUNDS := 3
const GLASS := Color(0.62, 0.72, 0.9)
const RIPPLE := Color(0.4, 0.95, 1.0)

var mirrors: Array[Vector3] = []
var faces: Array[Vector3] = []
var glass: Array[Node3D] = []
var waves: Array[Sprite3D] = []
var out_k := -1
var in_k := 0
var ripple_left := 0.0
var ripple_len := 1.6
var rounds := 0
var armed := true
var hidden_t := -1.0
var _shown := 0
var _bot_stage := 0
var _bot_k := -1


var _set_up := false


func begin() -> void:
	pass


## Setup waits for the first frame: by then everything is in the tree and positions are real.
func _process_game(delta: float, dist: float) -> void:
	if not _set_up:
		_set_up = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	show_seconds = 7.0
	timeout = 30.0
	if pony != null:
		pony.set(&"scene_hold", true)
	var her: Vector3 = pony.global_position if pony != null else Vector3.ZERO
	var toward := player.global_position - her
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.BACK
	var across := toward.cross(Vector3.UP)
	# The mirrors stand on open ground (never through a trunk).
	var mid := arena(6.0)
	for i in 3:
		var off := float(i - 1)
		# A shallow arc, the middle one set back, all facing the player.
		var at := open_spot(mid + across * off * 3.6 - toward * (0.8 if i == 1 else 0.0), 1.0)
		var face := (toward - across * off * 0.25).normalized()
		mirrors.append(at)
		faces.append(face)
		_build_mirror(at, face)
	pony_to(_front(0), 3.5)


func demo(_d: float, st: float) -> void:
	if _shown == 0 and pony != null and (flat(pony.global_position, _front(0)) < 0.7 or st > 2.6):
		_shown = 1
		pony_to(mirrors[0], 2.5)
	elif _shown == 1 and st >= 3.0:
		_shown = 2
		_vanish(0)
	elif _shown == 2 and st >= 3.4:
		_shown = 3
		_ripple(2, 1.4)
	elif _shown == 3 and st >= 4.6:
		_shown = 4
		_appear(2)
		say("This way!")
	elif _shown == 4 and st >= 5.4:
		_shown = 5
		pony_to(mirrors[1], 2.5)


func start_play() -> void:
	in_k = 1
	_vanish(1)
	_next_round()


func step(delta: float, _dist: float) -> void:
	_animate(delta)
	if ripple_left > 0.0:
		ripple_left -= delta
	if hidden_t > 0.0:
		hidden_t -= delta
		if hidden_t <= 0.0:
			_vanish(in_k)
			_next_round()
		return
	if not armed:
		var near := false
		for i in 3:
			if flat(player.global_position, _front(i)) < 1.6:
				near = true
		armed = not near
		return
	for i in 3:
		if flat(player.global_position, _front(i)) < 0.9 and _into(i):
			armed = false
			if i == out_k:
				_appear(i)
				rounds += 1
				out_k = -1
				sound(&"sparkle", mirrors[i])
				if rounds >= ROUNDS:
					win()
					return
				# She hops back into another glass for the next round.
				in_k = (i + 1 + randi() % 2) % 3
				pony_to(mirrors[in_k], 3.0)
				hidden_t = 1.6
			else:
				_bonk(i)
			return


func reset_round() -> void:
	# The right glass ripples again.
	_ripple(out_k, ripple_len)


func make_easier() -> void:
	ripple_len = 4.0
	if ripple_left > 0.0:
		ripple_left = ripple_len


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
	if phase != &"play" or out_k < 0 or hidden_t > 0.0:
		return {"to": player.global_position}
	var k := out_k if want_win else (out_k + 1) % 3
	if k != _bot_k:
		_bot_k = k
		_bot_stage = 0
	var stand := _front(k) + faces[k] * 2.4
	if _bot_stage == 0:
		if flat(player.global_position, stand) < 0.3:
			_bot_stage = 1
		return {"to": stand}
	if not armed or flat(player.global_position, _front(k)) < 0.4:
		_bot_stage = 0
	return {"to": _front(k) - faces[k] * 0.3}


# --- pieces ---------------------------------------------------------------------------

func _front(i: int) -> Vector3:
	return on_ground(mirrors[i] + faces[i] * 0.5)


## Walking toward the glass (not strolling past it).
func _into(i: int) -> bool:
	var v: Vector3 = player.get(&"velocity") if player is CharacterBody3D else Vector3.ZERO
	v.y = 0.0
	return v.dot(-faces[i]) > 1.0


func _build_mirror(at: Vector3, face: Vector3) -> void:
	var root := model(&"mirror", at, 1.0, face)
	var g := part(&"mirror_glass", root)
	tint(g, GLASS, 0.15)
	glass.append(g)
	# The ripple: a ring of light spreading over the glass.
	var w := glow_sprite(&"ring", Vector3.ZERO, 1.0, RIPPLE)
	w.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	w.reparent(root, false)
	w.position = Vector3(0, 1.35, 0.1)
	w.visible = false
	waves.append(w)


func _ripple(k: int, secs: float) -> void:
	if k < 0:
		return
	out_k = k
	ripple_left = secs
	sound(&"sparkle", mirrors[k])


func _animate(_delta: float) -> void:
	for i in 3:
		var on := i == out_k and ripple_left > 0.0
		var w := waves[i]
		w.visible = on
		if on:
			var ph := fmod(t * 1.6, 1.0)
			var s := 0.4 + ph * 1.1
			w.scale = Vector3(s, s * 1.4, 1.0) * 0.95
			w.modulate.a = 1.0 - ph * 0.6
			tint(glass[i], RIPPLE, 0.55 + 0.3 * sin(t * 10.0))
		else:
			tint(glass[i], GLASS, 0.15)


func _vanish(k: int) -> void:
	if pony != null:
		pony.visible = false
		pony.global_position = mirrors[k] - faces[k] * 0.6
	sound(&"sparkle", mirrors[k])
	tint(glass[k], RIPPLE, 1.2)


func _appear(k: int) -> void:
	ripple_left = 0.0
	if pony != null:
		pony.global_position = _front(k) + faces[k] * 0.4
		pony.visible = true
		pony_face(_front(k) + faces[k] * 3.0)
		pony_act(&"hop")


func _next_round() -> void:
	var k := randi() % 3
	if k == in_k:
		k = (k + 1) % 3
	_ripple(k, ripple_len)


func _bonk(i: int) -> void:
	sound(&"delivery_thud", mirrors[i])
	var g := glass[i]
	var tw := g.create_tween()
	tw.tween_property(g, "scale", Vector3(1.06, 1.03, 1.0), 0.06)
	tw.tween_property(g, "scale", Vector3.ONE, 0.12)
	fail()
