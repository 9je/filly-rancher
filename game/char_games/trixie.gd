extends "res://char_games/char_game.gd"
## THE GREAT AND POWERFUL TRIXIE: the shell game, with her own starry wizard hats.
## SHOW: a glowing ball goes under a hat, she shuffles, then taps the right hat herself: ta-da.
## PLAY: she shows the ball, shuffles (faster each round); walk to a hat, E lifts it. The ball:
## a point. Empty: she laughs and takes a point back (soft miss), shows the ball and shuffles again. Three finds.

const ROUNDS := 3
## Seconds you have to walk to a hat before she shuffles once more.
const DAWDLE := 5.0
const HAT := Color(0.33, 0.3, 0.78)
const STAR := Color(1.0, 0.85, 0.25)
const BALL := Color(0.45, 0.85, 1.0)

var slots: Array[Vector3] = []
var hats: Array[Node3D] = []
var slot_of: Array[int] = [0, 1, 2]
var ball: MeshInstance3D
var ball_hat := 1
var toward := Vector3.BACK
var state: StringName = &"idle"
var state_t := 0.0
var swaps_left := 0
var swap_len := 0.55
var swap_a := -1
var swap_b := -1
var lifted := -1
var found := 0
var _shown := 0
var _next: StringName = &""


var _set_up := false



func _init() -> void:
	# Her show can run again when you ask her (E beside her mid-game; char_game.gd G1).
	replayable = true

func begin() -> void:
	pass


## Setup waits for the first frame: by then everything is in the tree and positions are real.
func _process_game(delta: float, dist: float) -> void:
	if not _set_up:
		_set_up = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	show_seconds = 9.0
	timeout = 30.0
	swap_len = by_tier(0.5, 0.42, 0.34)
	if pony != null:
		pony.set(&"scene_hold", true)
	var her: Vector3 = pony.global_position if pony != null else Vector3.ZERO
	toward = player.global_position - her
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.BACK
	var across := toward.cross(Vector3.UP)
	# Her show cloth needs a clear patch (the hats slide along it).
	var mid := arena(4.5)
	# Her little show table: a starry blue cloth on the grass.
	var cloth := prop(&"box", Vector3(6.6, 0.04, 1.6), Color(0.2, 0.22, 0.55), on_ground(mid) + Vector3(0, 0.02, 0))
	cloth.basis = Basis.looking_at(toward, Vector3.UP)
	for i in 3:
		slots.append(on_ground(mid + across * float(i - 1) * 2.2) + Vector3(0, 0.04, 0))
		hats.append(_make_hat(slots[i]))
	ball = prop(&"sphere", Vector3(0.36, 0.36, 0.36), BALL, slots[1] + Vector3(0, 0.18, 0), 2.5)
	ball_hat = 1
	pony_face(player.global_position)


func demo(_d: float, st: float) -> void:
	if _shown == 0:
		_shown = 1
		pony_act(&"rear")
		say("Behold, the Great and Powerful!")
		_start_reveal(&"shuffle", 3)
	elif _shown == 1 and state == &"pick":
		_shown = 2
		# She taps the right one herself.
		pony_to(_hat_pos(ball_hat) - toward * 0.9, 3.0)
		state_t = 0.0
	elif _shown == 2 and st >= 6.6:
		_shown = 3
		_lift(ball_hat)
		pony_act(&"hop")
	_run(_d)


func start_play() -> void:
	if pony != null:
		pony_to(slots[1] - toward * 1.6, 3.0)
	_start_reveal(&"shuffle", 3)


func step(delta: float, _dist: float) -> void:
	if pony != null and not pony.call("is_dashing"):
		pony_face(player.global_position)
	_run(delta)


func can_act() -> bool:
	if not _set_up:
		return false
	return state == &"pick" and _near_hat() >= 0


func act() -> void:
	var h := _near_hat()
	if h < 0:
		return
	_lift(h)
	if h == ball_hat:
		found += 1
		sound(&"sparkle", ball.global_position)
		pony_act(&"startle")
		if found >= ROUNDS:
			say("Impossible! Trixie is amazed!")
			win()
			return
		state = &"wait"
		state_t = 0.0
		_next = &"shuffle"
	else:
		pony_act(&"laugh")
		# Guessing does not pay: a wrong hat loses you one you had (camping one hat and
		# tapping E won it inside a minute; char_game_harness.gd --mode=camp).
		if found > 0:
			found -= 1
		if randf() < 0.5:
			say("Trixie wins again!")
		fail()


func reset_round() -> void:
	# Show where it really was, then shuffle again.
	state = &"wait"
	state_t = -0.4
	_next = &"again"


func make_easier() -> void:
	swap_len = 0.9


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
	if phase != &"play":
		return {"to": player.global_position}
	var h := ball_hat if want_win else (ball_hat + 1) % 3
	var at := _hat_pos(h) + toward * 1.0
	var there := flat(player.global_position, at) < 0.3
	return {"to": at, "act": there and state == &"pick" and Engine.get_process_frames() % 2 == 0,
		"look": _hat_pos(h) if there else Vector3.INF}


# --- pieces ---------------------------------------------------------------------------

func _make_hat(at: Vector3) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.04
	cm.bottom_radius = 0.42
	cm.height = 1.1
	cone.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = HAT
	cone.material_override = mat
	root.add_child(cone)
	cone.position = Vector3(0, 0.62, 0)
	var brim := prop(&"cylinder", Vector3(1.05, 0.06, 1.05), HAT.darkened(0.25), Vector3.ZERO)
	brim.reparent(root, false)
	brim.position = Vector3(0, 0.06, 0)
	for k in 4:
		var s := prop(&"sphere", Vector3(0.12, 0.12, 0.12), STAR, Vector3.ZERO, 1.5)
		s.reparent(root, false)
		var a := k * TAU / 4.0 + 0.4
		var y := 0.35 + 0.15 * float(k % 2) + 0.12 * k
		var r := 0.42 * (1.0 - (y - 0.07) / 1.1) + 0.03
		s.position = Vector3(cos(a) * r, y, sin(a) * r)
	return root


func _hat_pos(h: int) -> Vector3:
	return hats[h].global_position


func _near_hat() -> int:
	var best := -1
	var bd := 1.4
	for h in 3:
		var d := flat(player.global_position, _hat_pos(h))
		if d < bd:
			bd = d
			best = h
	return best


## Raise a hat and set it down again.
func _lift(h: int) -> void:
	var hat := hats[h]
	var base := slots[slot_of[h]]
	lifted = h
	var tw := hat.create_tween()
	tw.tween_property(hat, "global_position", base + Vector3(0, 0.9, 0), 0.2).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.6)
	tw.tween_property(hat, "global_position", base, 0.2).set_ease(Tween.EASE_IN)
	sound(&"card_flip", base)


## Show the ball (lift its hat), then go to `then`.
func _start_reveal(then: StringName, swaps: int) -> void:
	state = &"reveal"
	state_t = 0.0
	swaps_left = swaps
	_next = then
	_lift(ball_hat)


func _run(delta: float) -> void:
	state_t += delta
	ball.global_position = _hat_pos(ball_hat) + Vector3(0, 0.18, 0) if state == &"swap" \
		else slots[slot_of[ball_hat]] + Vector3(0, 0.18, 0)
	match state:
		&"reveal":
			if state_t >= 1.2:
				state = &"swap_next"
		&"swap_next":
			if swaps_left <= 0:
				state = &"pick"
				state_t = 0.0
				return
			swaps_left -= 1
			swap_a = randi() % 3
			swap_b = (swap_a + 1 + randi() % 2) % 3
			state = &"swap"
			state_t = 0.0
			sound(&"card_slide", slots[1])
		&"swap":
			# A little quicker after each one you find.
			var k := clampf(state_t / (swap_len * (1.0 - 0.1 * found)), 0.0, 1.0)
			var pa := slots[slot_of[swap_a]]
			var pb := slots[slot_of[swap_b]]
			var bulge := toward * sin(k * PI) * 0.7
			hats[swap_a].global_position = pa.lerp(pb, k) + bulge
			hats[swap_b].global_position = pb.lerp(pa, k) - bulge
			if k >= 1.0:
				var s := slot_of[swap_a]
				slot_of[swap_a] = slot_of[swap_b]
				slot_of[swap_b] = s
				state = &"swap_next"
		&"pick":
			# NO TIME TO THINK IT OVER (playtest 2026-12-21 N54, "too easy when you get it and
			# have time"): dawdle and she shuffles again, the ball still under the same hat.
			if phase == &"play" and not eased and state_t >= DAWDLE:
				pony_act(&"laugh")
				swaps_left = 2
				state = &"swap_next"
		&"wait":
			if state_t >= 1.2:
				_start_reveal(&"shuffle", _swaps_for_round())


func _swaps_for_round() -> int:
	if eased:
		return 2
	return 4 + found + int(by_tier(0, 1, 3))


func demo_reset() -> void:
	_shown = 0
	state = &"idle"
	for h in 3:
		hats[h].global_position = slots[slot_of[h]]


## Her table: the middle hat, between her and you.
func demo_focus() -> Vector3:
	return slots[1] + Vector3(0, 0.6, 0) if slots.size() > 1 else super()
