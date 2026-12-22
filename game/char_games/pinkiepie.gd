extends "res://char_games/char_game.gd"
## PINKIE PIE: pops up everywhere. Three props round about; she pops out of one (boing,
## confetti) and ducks again a moment later. Reach her and press E before she ducks. The
## third time is a party cannon.

const NEED := 4
## What she leaves you over the run to her (N55): she used to stay out 3.2 s wherever she was
## and go round her three props in order, so you could wait at the next one and never move.
const RUN := 5.2
const LEEWAY := 1.5
const DOWN_TIME := 0.8
const TAG := 2.3

var spots: Array = []
var at := 0
var up := false
var up_t := 0.0
var down_t := 0.0
var hits := 0
var up_time := 3.0
var leeway := LEEWAY
var need := NEED


var _set := false


func _init() -> void:
	# Her show can run again when you ask her (E beside her mid-game; char_game.gd G1).
	replayable = true


func arena_size() -> float:
	return 8.0


## Set up on the first frame, once everything is in the tree (positions are real then).
func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	timeout = 25.0
	show_seconds = 2.0
	leeway = by_tier(LEEWAY, 1.1, 0.8)
	need = by_tier(NEED, 5, 6)
	var base := arena(arena_size())
	# A cider barrel, a bush, a party present: any of them could hold a Pinkie.
	for k in 3:
		var a := PI * 0.5 + TAU * float(k) / 3.0
		var p := open_spot(base + Vector3(cos(a), 0, sin(a)) * 6.5, 1.6, 3.0)
		match k:
			0:
				model(&"barrel", p, 1.05)
			1:
				model(&"wild_bush", p, 1.1)
			_:
				tint(model(&"present", p, 1.0, player.global_position - p), Color(1.0, 0.55, 0.78))
		spots.append(p)


func demo(_d: float, st: float) -> void:
	if st < 0.05:
		pony_act(&"hop")
		say("Peek-a-boo! Tag me!")


func start_play() -> void:
	_pop(_next_spot())


## Never where she just was, nor beside you: one of the far ones, picked at random.
func _next_spot() -> int:
	var far: Array[int] = []
	var best := 0
	for k in spots.size():
		if k == at and up_t > 0.0:
			continue
		var d := flat(player.global_position, spots[k])
		if d > 5.0:
			far.append(k)
		if d > flat(player.global_position, spots[best]):
			best = k
	return far[randi() % far.size()] if not far.is_empty() else best


func _pop(k: int) -> void:
	at = k
	var p: Vector3 = spots[at]
	var out := p + (player.global_position - p).normalized() * 1.0
	out.y = p.y
	pony.global_position = out
	pony_to(out, 1.0)
	pony.visible = true
	pony_face(player.global_position)
	pony_act(&"hop")
	_confetti(out + Vector3(0, 1.3, 0), 10)
	SceneSound.play(self, &"pinkie_boing", -4.0, 1.0) if is_inside_tree() and SceneSound.has(&"pinkie_boing") else null
	up = true
	up_t = 0.0
	# The run to her, and a little over; a little less over each time you get her.
	up_time = maxf(flat(player.global_position, out) - TAG, 0.0) / RUN + 0.35 + leeway * (1.0 - 0.12 * hits)


func _confetti(p: Vector3, n: int) -> void:
	for i in n:
		var c := Color.from_hsv(randf(), 0.7, 1.0)
		var bit := model(&"confetti", p, 1.1)
		tint(bit, c, 0.2)
		bit.rotation = Vector3(randf(), randf(), randf()) * TAU
		var tw := bit.create_tween()
		tw.tween_property(bit, "global_position", p + Vector3(randf_range(-1.2, 1.2), randf_range(0.3, 1.4), randf_range(-1.2, 1.2)), 0.6)
		tw.tween_property(bit, "global_position:y", p.y - 1.2, 0.8)
		tw.parallel().tween_property(bit, "rotation:x", bit.rotation.x + 7.0, 0.8)
		tw.tween_callback(bit.queue_free)


func step(delta: float, _dist: float) -> void:
	if up:
		up_t += delta
		if up_t >= up_time:
			# Ducked before you got her.
			up = false
			pony.visible = false
			fail()
	else:
		down_t -= delta
		if down_t <= 0.0:
			_pop(_next_spot())


func can_act() -> bool:
	return up and flat(player.global_position, pony.global_position) <= TAG


func act() -> void:
	hits += 1
	up = false
	sound(&"sparkle")
	if hits >= need:
		# The party cannon.
		_confetti(pony.global_position + Vector3(0, 1.5, 0), 30)
		if is_inside_tree() and SceneSound.has(&"party_pop"):
			SceneSound.play(self, &"party_pop", -2.0)
		say("PARTY!!!")
		win()
		return
	say("You found me!" if hits == 1 else "Hee! You're good!")
	pony.visible = false
	down_t = DOWN_TIME


func reset_round() -> void:
	if is_inside_tree() and SceneSound.has(&"pinkie_giggle"):
		SceneSound.play(self, &"pinkie_giggle", -6.0)
	down_t = DOWN_TIME


func make_easier() -> void:
	leeway = maxf(leeway, LEEWAY) * 1.8


func bot(want_win: bool) -> Dictionary:
	if not _set:
		return {}
	if not want_win:
		return {"to": Vector3.INF}
	if not up:
		return {"to": Vector3.INF}
	return {"to": pony.global_position, "act": can_act(), "look": pony.global_position + Vector3(0, 1.0, 0)}
