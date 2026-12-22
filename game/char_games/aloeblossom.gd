extends "res://char_games/char_game.gd"
## ALOE: spa, "Relax!" A ring of steam beside her. Stand in it perfectly still for three slow
## breaths (the ring swells with each, a calm chime at the top). Fidget and that breath starts
## over; the breaths you have taken stay.

const BREATH := 3.0
const NEED := 3
const RING := 1.3
const PUFFS := 12

var spot := Vector3.ZERO
var ring: Node3D
var steam: Array = []
var breath := 0.0
var breaths := 0
var breath_len := BREATH
var _set := false



func _init() -> void:
	# Her show can run again when you ask her (E beside her mid-game; char_game.gd G1).
	replayable = true

func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	timeout = 30.0
	show_seconds = 3.5
	var c := arena(4.5)
	pony_to(c, 3.0)
	var to := player.global_position - c
	to.y = 0.0
	to = to.normalized() if to.length_squared() > 0.01 else Vector3.BACK
	spot = open_spot(c + to * 2.6, RING + 0.3, 3.0)
	ring = marker(spot, Color(0.75, 0.95, 0.95))
	ring.scale = Vector3.ONE * (RING / 0.95)
	# Warm stones in a ring, steam curling up between them.
	GameProps.no_cues(model(&"spa_stones", spot, 0.9, to))
	for i in PUFFS:
		steam.append(glow_sprite(&"puff", spot, 0.95, Color(1.5, 1.55, 1.6, 0.0)))


func _breathe_fx(u: float) -> void:
	# The ring and its steam swell as a breath fills.
	var k := (RING / 0.95) * (1.0 + 0.3 * u)
	ring.scale = Vector3(k, 1.0, k)
	# Each wisp rises, widens and thins out, over and over; higher and thicker as a breath fills.
	for i in steam.size():
		var s := steam[i] as Sprite3D
		var life := fmod(t * 0.35 + float(i) * 0.618, 1.0)
		var a := TAU * float(i) / PUFFS + 0.25 * sin(t * 0.7 + i)
		var r := RING * (0.98 - 0.3 * life)
		s.global_position = spot + Vector3(cos(a) * r, 0.2 + life * (0.9 + 1.0 * u), sin(a) * r)
		s.scale = Vector3.ONE * (0.45 + 0.75 * life)
		s.modulate.a = sin(life * PI) * (0.4 + 0.35 * u)


func demo(_d: float, st: float) -> void:
	if st < 0.05:
		pony.set(&"scene_pose", &"sit")
		say("Relax! Breathe in...")
	# She shows a breath: in, and out.
	_breathe_fx(0.5 - 0.5 * cos(st * TAU / 3.0))


func step(delta: float, _dist: float) -> void:
	var inside := flat(player.global_position, spot) <= RING
	if inside and player_still():
		breath += delta
	elif inside and breath > 0.6:
		# Fidgeting mid-breath.
		if misses < 2:
			say("Shh. Stillness.")
		fail()
		return
	else:
		breath = 0.0
	_breathe_fx(clampf(breath / breath_len, 0.0, 1.0))
	if breath >= breath_len:
		breath = 0.0
		breaths += 1
		if is_inside_tree() and SceneSound.has(&"okay_sparkle"):
			SceneSound.play(self, &"okay_sparkle", -8.0, 0.7)
		pony_act(&"nod")
		if breaths >= NEED:
			pony.set(&"scene_pose", &"")
			say("Ahh. Much better, yes?")
			win()


func reset_round() -> void:
	breath = 0.0


func make_easier() -> void:
	breath_len = BREATH * 0.7


var _fidget := 0.0


func bot(want_win: bool) -> Dictionary:
	if not _set:
		return {}
	if want_win:
		return {"to": spot if flat(player.global_position, spot) > 0.3 else Vector3.INF, "look": pony.global_position + Vector3(0, 1, 0)}
	# Wrong: into the ring, still a moment, then a fidget mid-breath; over and over.
	if flat(player.global_position, spot) > RING:
		return {"to": spot}
	_fidget += 1.0 / 60.0
	if fmod(_fidget, 2.4) < 1.4:
		return {"to": Vector3.INF}
	return {"to": spot + Vector3(cos(_fidget * 3.0), 0, sin(_fidget * 3.0)) * 0.8, "speed": 2.0}
