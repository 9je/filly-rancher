extends "res://char_games/char_game.gd"
## DERPY HOOVES: mail mishaps. Letters slip from her bag high overhead and flutter down; each
## one's shadow on the grass shows where it lands. Stand in the shadow to catch it. Three.

const NEED := 3
const FALL := 3.0
const HIGH := 9.0
const CATCH := 1.3

var letter: Node3D
var shadow: Node3D
var land := Vector3.ZERO
var from := Vector3.ZERO
var ft := 0.0
var fall := FALL
var need := NEED
var caught := 0
var _set := false


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	timeout = 25.0
	show_seconds = 2.5
	fall = by_tier(FALL, 2.4, 2.0)
	need = by_tier(NEED, 4, 5)
	letter = model(&"letter", Vector3(0, -50, 0), 1.15)
	shadow = ground_paint(Vector3.ZERO, Color(0.05, 0.05, 0.12, 0.6), 0.8)
	shadow.global_position = Vector3(0, -50, 0)


func demo(_d: float, st: float) -> void:
	if st < 0.05:
		pony_act(&"startle")
		say("Oops! My letters!")
	# A burst of letters out of her bag, up into the sky.
	if absf(st - 0.4) < 0.02:
		for i in 5:
			var l := model(&"letter", pony.global_position + Vector3(0, 1.4, 0))
			l.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
			var tw := l.create_tween()
			tw.tween_property(l, "global_position", pony.global_position + Vector3(randf_range(-3, 3), HIGH + 3.0, randf_range(-3, 3)), 1.2)
			tw.parallel().tween_property(l, "rotation:x", l.rotation.x + TAU, 1.2)
			tw.tween_callback(l.queue_free)


func start_play() -> void:
	_drop()


func _drop() -> void:
	# Somewhere open within a few steps, with nothing in the way.
	var a := randf() * TAU
	land = Vector3.INF
	for k in 8:
		var q := open_spot(player.global_position + Vector3(cos(a + k * 0.8), 0, sin(a + k * 0.8)) * randf_range(3.0, 5.0), 1.0, 2.0)
		if open_line(player.global_position, q):
			land = q
			break
	if land == Vector3.INF:
		land = open_spot(player.global_position + Vector3(cos(a), 0, sin(a)) * 3.0, 1.0, 4.0)
	from = land + Vector3(randf_range(-1.5, 1.5), HIGH, randf_range(-1.5, 1.5))
	ft = 0.0
	letter.global_position = from
	shadow.global_position = land + Vector3(0, 0.03, 0)
	pony_face(land)
	if is_inside_tree() and SceneSound.has(&"letters_flutter"):
		SceneSound.play(self, &"letters_flutter", -8.0)


func step(delta: float, _dist: float) -> void:
	ft += delta
	var u := clampf(ft / fall, 0.0, 1.0)
	letter.global_position = from.lerp(land + Vector3(0, 1.2, 0), u) + Vector3(sin(u * 10.0) * 0.5 * (1.0 - u), 0, 0)
	# Its face and heart seal toward you: flat, it was a white stick from below.
	var to_you := player.global_position - letter.global_position
	letter.rotation = Vector3(1.15 + sin(ft * 5.0) * 0.25, atan2(to_you.x, to_you.z), sin(ft * 8.0) * 0.45)
	# The shadow sharpens as it comes down.
	var k := lerpf(0.6, 1.0, u) * (1.5 if eased else 1.0)
	shadow.scale = Vector3(k, 1.0, k)
	if u < 1.0:
		return
	if flat(player.global_position, land) <= CATCH * (1.5 if eased else 1.0):
		caught += 1
		sound(&"forage_pick", player.global_position)
		pony_act(&"hop")
		if caught >= need:
			say("All of them! Muffin?")
			letter.global_position = Vector3(0, -50, 0)
			shadow.global_position = Vector3(0, -50, 0)
			win()
			return
		_drop()
	else:
		if misses < 2:
			say("I don't know what went wrong!")
		fail()


func reset_round() -> void:
	_drop()


func make_easier() -> void:
	fall = FALL * 1.4


func bot(want_win: bool) -> Dictionary:
	if not _set:
		return {}
	if want_win and phase == &"play":
		return {"to": land, "look": letter.global_position.lerp(pony.global_position + Vector3(0, 1, 0), 0.5)}
	return {"to": Vector3.INF}
