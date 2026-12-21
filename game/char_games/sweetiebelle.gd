extends "res://char_games/char_game.gd"
## SWEETIE BELLE: singing. Three colored pads round her; she sings three notes, each lighting
## its pad. Then walk onto the pads in her order. A wrong pad: a squeaky giggle and she sings
## it again.

const PAD_R := 0.9
const PITCH := [0.8, 1.0, 1.26]
const COLORS := [Color(1.0, 0.85, 0.3), Color(0.45, 0.7, 1.0), Color(1.0, 0.5, 0.75)]

var pads: Array = []
var tune: Array = []
var next := 0
var inside := -1
var replay_t := -1.0
var pad_r := PAD_R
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
	timeout = 25.0
	show_seconds = 3.2
	var c := arena(5.0)
	pony_to(c, 3.0)
	var to := player.global_position - c
	to.y = 0.0
	to = to.normalized() if to.length_squared() > 0.01 else Vector3.BACK
	for k in 3:
		var d := to.rotated(Vector3.UP, (float(k) - 1.0) * 0.9)
		var at := open_spot(c + d * 3.6, 1.0, 2.0)
		var p := ground_cue(at, COLORS[k], 0.85, 0.3)
		pads.append(p)
	tune = [0, 1, 2]
	tune.shuffle()
	while tune.size() < int(by_tier(3, 4, 5)):
		var n := randi() % 3
		if n == tune[tune.size() - 1]:
			n = (n + 1) % 3
		tune.append(n)
	show_seconds = maxf(show_seconds, 0.8 + 0.8 * tune.size())


func _lit(k: int, on: bool) -> void:
	(pads[k] as Decal).emission_energy = 3.0 if on else 0.3
	(pads[k] as Node3D).scale = Vector3(1.15, 1.0, 1.15) if on else Vector3.ONE


func _note(k: int) -> void:
	_lit(k, true)
	if is_inside_tree() and SceneSound.has(&"okay_sparkle"):
		SceneSound.play(self, &"okay_sparkle", -4.0, float(PITCH[k]))


## Her tune, played over `st` seconds from its start: one pad lit at a time.
func _sing(st: float) -> void:
	var i := int(st / 0.8)
	for k in 3:
		_lit(k, false)
	if i >= 0 and i < tune.size() and fmod(st, 0.8) < 0.55:
		var k: int = tune[i]
		_lit(k, true)
		if fmod(st, 0.8) < 0.02:
			_note(k)
			pony_act(&"nod")


func demo(_d: float, st: float) -> void:
	if st < 0.05:
		say("La la LA!")
	_sing(st - 0.4)


func start_play() -> void:
	for k in 3:
		_lit(k, false)
	pony_face(player.global_position)


func step(delta: float, _dist: float) -> void:
	if replay_t >= 0.0:
		replay_t += delta
		_sing(replay_t - 0.6)
		if replay_t >= 0.6 + 0.8 * tune.size():
			replay_t = -1.0
			for k in 3:
				_lit(k, false)
		return
	var now := -1
	for k in 3:
		if flat(player.global_position, (pads[k] as Node3D).global_position) <= pad_r:
			now = k
	if now == inside:
		return
	inside = now
	if now < 0:
		return
	if now == tune[next]:
		_note(now)
		next += 1
		if next >= tune.size():
			say("We should start a band!")
			win()
	else:
		pony_act(&"laugh")
		if is_inside_tree() and SceneSound.has(&"pinkie_squeak"):
			SceneSound.play(self, &"pinkie_squeak", -6.0, 1.3)
		if misses < 2:
			say("Hee! Again!")
		fail()


func reset_round() -> void:
	next = 0
	replay_t = 0.0


func make_easier() -> void:
	pad_r = PAD_R * 1.5


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play" or replay_t >= 0.0:
		return {"to": Vector3.INF}
	var k: int = tune[next] if want_win else tune[(next + 1) % tune.size()]
	if inside == k:
		# Step off before the next pad (a pad counts as you walk onto it).
		return {"to": pony.global_position}
	return {"to": (pads[k] as Node3D).global_position, "look": pony.global_position + Vector3(0, 1, 0)}
