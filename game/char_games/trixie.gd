extends "res://char_games/char_game.gd"
## THE GREAT AND POWERFUL TRIXIE: the shell game, with her own starry wizard hats. In three acts:
##   1. FAIR: a glowing ball goes under a hat, she shuffles; walk to a hat, E lifts it.
##   2. SHE CHEATS, and badly: in the middle of a shuffle the ball sails out of one hat and into
##      another on a string of stars, while she studies the sky. Watch the ball, not the hats.
##   3. "SOMETHING LIVELIER!": a bang, and she is gone; three hats as big as she is hop round and
##      round. She is in one of them, all but her tail, and she keeps that turned away from you: be
##      quicker round the back than she can turn.
## Nothing in it is luck: the ball is always under the hat you saw it go to (2026-12-22: one game in
## five was lost to a guess). An empty hat costs you a find (acts 1 and 2), or shuffles the big ones.
## You watch her table from one place up over it, picked where nothing is in front of it; the big hats you
## go round with your own eyes, and one that comes between them and you is seen through
## (playtest 2026-12-24: "hard with shit in the way"). What was hard stays hard (owner, the same day:
## "I don't want to make anything I said was hard too easy just needs to be clearer and less jank").
## What is in the wrong ones: a hen, a bunny, and all that is left of the last volunteer.

const CrittersScript := preload("res://encounters/critters.gd")
const ROUNDS := 3
## Seconds you have to walk to a hat before she shuffles once more.
const DAWDLE := 5.0
const BALL := Color(0.45, 0.85, 1.0)
const STARS := Color(0.75, 0.6, 1.0)
const TAIL := Color(0.62, 0.82, 0.97)
const BIG := 1.9
const RING := 2.7

## The big hats: where each is round the ring, and how she stands in hers.
var big := false
var hers := 0
var carousel := 0.0
var turn_speed := 0.9
var tail: Node3D
var tail_a := 0.0
var mid := Vector3.ZERO
var _found_her := -1.0
var _smoke_t := 0.0
var _wrongs := 0
var _wrongs_big := 0
var _order: Array[int] = [0, 1, 2]
## Her cheating: how many times this shuffle, from which hat, and how far over the ball is.
var cheats_left := 0
var cheat_from := 0
var cheat_len := 0.75

var slots: Array[Vector3] = []
var hats: Array[Node3D] = []
var slot_of: Array[int] = [0, 1, 2]
var ball: Node3D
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


## (The ring, you running round the outside of it, and room for the lens.)
func arena_size() -> float:
	return 7.5


## (Hats as big as she is, and you among them: from 3.5 m one of them was the whole picture.)
func stands_back() -> float:
	return 7.0 if big else 0.0


## Setup waits for the first frame: by then everything is in the tree and positions are real.
func _process_game(delta: float, dist: float) -> void:
	if not _set_up:
		_set_up = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	show_seconds = 8.0
	timeout = 34.0
	swap_len = by_tier(0.5, 0.42, 0.34)
	cheat_len = by_tier(0.85, 0.7, 0.55)
	turn_speed = by_tier(0.9, 1.25, 1.6)
	if pony != null:
		pony.set(&"scene_hold", true)
	var her: Vector3 = pony.global_position if pony != null else Vector3.ZERO
	toward = player.global_position - her
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.BACK
	var across := toward.cross(Vector3.UP)
	# Her show cloth needs a clear patch (the hats slide along it).
	mid = arena(arena_size())
	# Her little show table: a starry blue cloth on the grass.
	model(&"magic_cloth", on_ground(mid), 1.0, toward)
	for i in 3:
		slots.append(on_ground(mid + across * float(i - 1) * 2.2) + Vector3(0, 0.04, 0))
		hats.append(_make_hat(slots[i]))
	ball = model(&"magic_ball", slots[1] + Vector3(0, 0.18, 0), 1.0, toward)
	tint(ball, BALL, 0.5)
	ball_hat = 1
	pony_face(player.global_position)


func demo(_d: float, st: float) -> void:
	if _shown == 0:
		_shown = 1
		pony_act(&"rear")
		magic(1.3)
		say("Behold, the Great and Powerful!")
		_hold = 1.4
		_start_reveal(&"shuffle", 2)
	elif _shown == 1 and state == &"pick":
		_shown = 2
		# She taps the right one herself.
		pony_to(_hat_pos(ball_hat) - toward * 0.9, 3.0)
		state_t = 0.0
	elif _shown == 2 and st >= 6.0:
		_shown = 3
		_lift(ball_hat)
		pony_act(&"hop")
	_run(_d)


func start_play() -> void:
	if pony != null:
		pony_to(slots[1] - toward * 1.6, 3.0)
	_hold = 1.4
	_start_reveal(&"shuffle", 3)


## The first time it is held up longer: the ball was under its hat again before a stranger had seen that there was one (2026-12-31).
var _hold := 0.0


## Anypony who has wandered on to her ground walks off it again (not somepony's own game, nor one who is
## with you: dash_to() leaves those be).
var _shoo_t := 0.0


func _shoo(delta: float) -> void:
	_shoo_t -= delta
	var space := _space()
	if _shoo_t > 0.0 or space == null:
		return
	_shoo_t = 0.7
	var ground_ := SphereShape3D.new()
	ground_.radius = RING + 2.6
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ground_
	q.collision_mask = CollisionLayers.PONY
	q.transform = Transform3D(Basis(), on_ground(mid))
	for hit in space.intersect_shape(q, 8):
		var who := hit["collider"] as Node3D
		if who == null or who == pony or not who.has_method("dash_to") or who.get(&"scene_hold") == true or bool(who.call("is_dashing")):
			continue
		var out := ((who.global_position - mid) * Vector3(1, 0, 1)).normalized()
		who.call("dash_to", on_ground(mid + (out if out != Vector3.ZERO else -toward) * (RING + 5.5)), 3.0)


func step(delta: float, _dist: float) -> void:
	_shoo(delta)
	if big:
		_carousel(delta)
		return
	if state == &"cheat":
		_run(delta)
		return
	if pony != null and not pony.call("is_dashing"):
		pony_face(player.global_position)
	_run(delta)


func can_act() -> bool:
	if not _set_up:
		return false
	if big:
		return _found_her < 0.0 and _smoke_t <= 0.0 and _near_big() >= 0
	return state == &"pick" and _near_hat() >= 0


## (Not when there is nothing of her to be seen, nor while you stand and watch her hats, as you should.)
func _may_ask() -> bool:
	return super() and not big and state == &"pick"


func act() -> void:
	if big:
		_lift_big(_near_big())
		return
	var h := _near_hat()
	if h < 0:
		return
	_lift(h)
	if h == ball_hat:
		found += 1
		sound(&"sparkle", ball.global_position)
		pony_act(&"startle")
		burst(ball.global_position + Vector3(0, 0.4, 0), BALL, 8, 0.05)
		state = &"wait"
		state_t = 0.0
		_next = &"big" if found >= ROUNDS else &"shuffle"
	else:
		pony_act(&"laugh")
		_lift(ball_hat)
		_surprise(slots[slot_of[h]], 0.6)
		# Guessing does not pay: a wrong hat loses you one you had (camping one hat and
		# tapping E won it inside a minute; char_game_harness.gd --mode=camp).
		if found > 0:
			found -= 1
		if randf() < 0.5:
			say("Trixie wins again!")
		fail()


func reset_round() -> void:
	if big:
		return
	# Show where it really was, then shuffle again.
	state = &"wait"
	state_t = -0.4
	_next = &"again"


func make_easier() -> void:
	swap_len = 0.9
	cheat_len = 1.1
	turn_speed *= 0.6


func act_word() -> String:
	return "Lift"


func count() -> String:
	return "%d/%d" % [mini(found, ROUNDS), ROUNDS] if not big and phase == &"play" else ""


func task() -> String:
	if big:
		return "Press E at the hiding tail"
	return "Now lift that hat with E" if state == &"pick" and phase == &"play" else "Watch which hat hides the ball"


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
	if phase != &"play":
		return {"to": player.global_position}
	if big:
		if _found_her >= 0.0 or _smoke_t > 0.0:
			return {"to": Vector3.INF}
		var g := hers if want_win else (hers + 1) % 3
		var b := hats[g].global_position
		b.y = 0.0
		var goal := b + (Vector3(sin(tail_a), 0, cos(tail_a)) if want_win else toward) * 1.5
		return {"to": goal, "act": flat(player.global_position, goal) < 0.5, "look": b + Vector3(0, 1.0, 0)}
	# (Watching, while the hats move, and going along with the one it is under: the view is her table's.)
	if state != &"pick" and state != &"wait":
		return {"to": _hat_pos(ball_hat) + toward * 1.5 if want_win else Vector3.INF, "watch": true, "tell": ball.global_position}
	var h := ball_hat if want_win else (ball_hat + 1) % 3
	var at := _hat_pos(h) + toward * 1.0
	var there := flat(player.global_position, at) < 0.3
	return {"to": at, "act": there and state == &"pick" and Engine.get_process_frames() % 2 == 0,
		"look": _hat_pos(h) if there else Vector3.INF}


# --- pieces ---------------------------------------------------------------------------

func _make_hat(at: Vector3) -> Node3D:
	return model(&"wizard_hat", at, 1.0, toward)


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
	tw.tween_interval(0.6 + _hold)
	tw.tween_property(hat, "global_position", base, 0.2).set_ease(Tween.EASE_IN)
	sound(&"card_flip", base)


## Show the ball (lift its hat), then go to `then`.
func _start_reveal(then: StringName, swaps: int) -> void:
	state = &"reveal"
	state_t = 0.0
	swaps_left = swaps
	_next = then
	magic(1.3)
	_lift(ball_hat)


func _run(delta: float) -> void:
	state_t += delta
	if state != &"cheat":
		ball.global_position = _hat_pos(ball_hat) + Vector3(0, 0.18, 0) if state == &"swap" \
			else slots[slot_of[ball_hat]] + Vector3(0, 0.18, 0)
	match state:
		&"reveal":
			if state_t >= 1.2 + _hold:
				_hold = 0.0
				state = &"swap_next"
		&"swap_next":
			if cheats_left > 0 and swaps_left <= 2 * cheats_left - 1:
				_cheat()
				return
			if swaps_left <= 0:
				state = &"pick"
				state_t = 0.0
				return
			swaps_left -= 1
			swap_a = randi() % 3
			swap_b = (swap_a + 1 + randi() % 2) % 3
			state = &"swap"
			state_t = 0.0
			# (Nopony touches them: it is her horn that slides them about.)
			magic(swap_len + 0.15)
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
		&"cheat":
			var k := clampf(state_t / cheat_len, 0.0, 1.0)
			var a := slots[slot_of[cheat_from]]
			var b := slots[slot_of[ball_hat]]
			ball.global_position = a.lerp(b, smoothstep(0.0, 1.0, k)) + Vector3(0, 0.3 + sin(k * PI) * 1.9, 0)
			# (Twice the size on the way: it is the one thing to watch.)
			ball.scale = Vector3.ONE * (1.0 + 1.4 * sin(k * PI))
			if int(state_t / 0.05) != int((state_t - delta) / 0.05):
				glint(ball.global_position + Vector3(0, 0.3, 0), BALL.lerp(STARS, randf()))
			# One hat tips to let it out, the other to let it in.
			hats[cheat_from].rotation.x = _tip * (1.0 - smoothstep(0.1, 0.5, k))
			hats[ball_hat].rotation.x = _tip * smoothstep(0.5, 0.85, k)
			if k >= 1.0:
				hats[cheat_from].rotation.x = 0.0
				hats[ball_hat].rotation.x = 0.0
				tint(ball, BALL, 0.5)
				ball.scale = Vector3.ONE
				HornGlow.drop(pony, ball)
				burst(b + Vector3(0, 0.8, 0), BALL, 7, 0.0)
				sound(&"card_flip", b)
				state = &"swap_next"
				pony_face(player.global_position)
		&"pick":
			# NO TIME TO THINK IT OVER (playtest 2026-12-21 N54, "too easy when you get it and
			# have time"): dawdle and she shuffles again, the ball still under the same hat.
			if phase == &"play" and not eased and state_t >= DAWDLE:
				pony_act(&"laugh")
				swaps_left = 2
				state = &"swap_next"
		&"wait":
			if state_t >= 0.9 and _next == &"big":
				_big_trick()
			elif state_t >= 0.9:
				_start_reveal(&"shuffle", _swaps_for_round())
				cheats_left = found


func _swaps_for_round() -> int:
	if eased:
		return 2
	return 4 + int(by_tier(0, 1, 3))


const _tip := -0.5


## She has seen something very interesting up there. Meanwhile:
func _cheat() -> void:
	cheats_left -= 1
	cheat_from = ball_hat
	ball_hat = (ball_hat + 1 + randi() % 2) % 3
	state = &"cheat"
	state_t = 0.0
	tint(ball, BALL, 3.0)
	magic(cheat_len, [ball])
	sound(&"sparkle", ball.global_position)
	show_mood(&"coy", 1.6)
	pony_face(pony.global_position - toward * 4.0 + toward.cross(Vector3.UP) * 3.0)


# --- act three ----------------------------------------------------------------------------

func _hidden_say(text: String) -> void:
	var at := Node3D.new()
	add_child(at)
	at.global_position = on_ground(mid) + Vector3(0, 1.4, 0)
	(load("res://ui/bark.gd")).game_line(at, text, 2.6, &"trixie")
	at.create_tween().tween_callback(at.queue_free).set_delay(4.0)


## A bang, and there is no Trixie.
func _big_trick() -> void:
	big = true
	say("Something livelier!")
	pony_act(&"rear")
	magic(1.2, [], true)
	_smoke_t = 1.5
	_found_her = -1.0
	ball.visible = false
	scene_cue(&"party_pop", -4.0, 0.8)
	_fuse = 0.75


var _fuse := 0.0


func _vanish() -> void:
	_bang(pony.global_position + Vector3(0, 0.9, 0), 2.6)
	_there(false)
	tail = model(&"trick_tail", mid, 1.5)
	tint(tail, TAIL, 0.35)
	for h in 3:
		hats[h].rotation = Vector3.ZERO
		hats[h].scale = Vector3.ONE * BIG
		_bang(hats[h].global_position + Vector3(0, 1.0, 0), 1.8)
	_deal()


## In a hat she is neither seen nor walked into.
var _layer := -1


func _there(yes: bool) -> void:
	pony.visible = yes
	var body := pony as CollisionObject3D
	if body == null:
		return
	if _layer < 0:
		_layer = body.collision_layer
	body.collision_layer = _layer if yes else 0


func _bang(at: Vector3, size: float) -> void:
	for i in 5:
		puff(at + Vector3(randf_range(-0.6, 0.6), randf_range(-0.5, 0.5), randf_range(-0.6, 0.6)), size,
			Color(0.66, 0.56, 0.95, 0.95) if i % 2 == 0 else Color(0.93, 0.9, 1.0, 0.95), 0.7, 0.8)
	burst(at, STARS, 10, 0.12)
	sound(&"scoop_pop", at)


## Which one she is in, and her back to the wall.
func _deal() -> void:
	hers = randi() % 3
	_order.shuffle()
	var from := (mid - player.global_position) * Vector3(1, 0, 1)
	if tier > 0 and _wrongs_big == 0:
		# (The first look at them is from out front. Later in the week she remembers that.)
		from = -toward
	tail_a = atan2(from.x, from.z)
	_place_big()


func _place_big() -> void:
	for h in 3:
		var a := carousel + TAU * _order[h] / 3.0
		# (Out of step with each other, down on the grass between hops.)
		var hop := maxf(0.0, sin(t * 7.0 + h * 2.1)) * 0.22
		hats[h].global_position = on_ground(mid + Vector3(sin(a), 0, cos(a)) * RING) + Vector3(0, 0.04 + hop, 0)
	var way := Vector3(sin(tail_a), 0, cos(tail_a))
	tail.global_position = hats[hers].global_position + way * 0.86 + Vector3(0, 0.56, 0)
	tail.rotation = Vector3(0, tail_a + 0.35 * sin(t * 5.0), 0)
	pony.global_position = on_ground(hats[hers].global_position)


func _carousel(delta: float) -> void:
	if tail == null:
		_fuse -= delta
		if _fuse <= 0.0:
			_vanish()
		return
	if _found_her >= 0.0:
		_found_her += delta
		if _found_her > 0.75:
			say("Impossible! Trixie is amazed!")
			win()
		return
	_smoke_t -= delta
	carousel += delta * by_tier(0.3, 0.42, 0.55)
	# Round she turns, to keep it behind her.
	var off := (pony.global_position - player.global_position) * Vector3(1, 0, 1)
	var diff := angle_difference(tail_a, atan2(off.x, off.z))
	tail_a += clampf(diff, -turn_speed * delta, turn_speed * delta)
	_place_big()
	_see_past(delta)


## A HAT THAT STANDS BETWEEN THE LENS AND YOU is seen through.
func _see_past(delta: float) -> void:
	for h in hats:
		see_past(h, 0.9, 1.35, delta)


func _near_big() -> int:
	var best := -1
	var bd := 2.1
	for h in 3:
		var d := flat(player.global_position, hats[h].global_position)
		if d < bd:
			bd = d
			best = h
	# (As near hers as another: hers. They hop about, and you had the right one.)
	if best >= 0 and flat(player.global_position, hats[hers].global_position) < minf(bd + 0.3, 2.1):
		best = hers
	return best


func _lift_big(h: int) -> void:
	if h < 0:
		return
	var hat := hats[h]
	see_past_no_more(hat)
	var at := on_ground(hat.global_position)
	sound(&"card_flip", at)
	if h != hers:
		_bang(at + Vector3(0, 1.0, 0), 1.8)
		_surprise(at, 1.0)
		_smoke_t = 1.6
		_wrongs_big += 1
		carousel += PI / 3.0
		_deal()
		fail()
		return
	_found_her = 0.0
	tail.visible = false
	pony.global_position = at + Vector3(0, 0.05, 0)
	_there(true)
	pony_face(player.global_position)
	pony_act(&"startle")
	_bang(at + Vector3(0, 1.2, 0), 1.8)
	sound(&"bloom_fanfare", at)
	# Hers goes up like a rocket; the other two bow out.
	var tw := hat.create_tween()
	tw.tween_property(hat, "global_position:y", at.y + 9.0, 0.9).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(hat, "rotation:y", 14.0, 0.9)
	tw.tween_callback(func() -> void:
		burst(hat.global_position, Color(1.0, 0.85, 0.4), 16, 0.15)
		hat.visible = false)
	for k in 3:
		if k != h:
			var t2 := hats[k].create_tween()
			t2.tween_property(hats[k], "scale", Vector3.ONE * 0.05, 0.35)
			t2.tween_property(hats[k], "visible", false, 0.0)


## What was in it instead: a hen, a bunny, or what is left of the last volunteer.
func _surprise(at: Vector3, size: float) -> void:
	_wrongs += 1
	var out := ((at - mid) * Vector3(1, 0, 1)).normalized() if flat(at, mid) > 1.0 else -toward
	var n: Node3D
	match _wrongs % 3:
		1:
			n = CrittersScript.chicken()
			scene_cue(&"cluck")
		2:
			n = CrittersScript.bunny()
		_:
			n = model(&"collar_bow", at + Vector3(0, 0.25, 0), 2.0, toward)
			n.create_tween().tween_callback(n.queue_free).set_delay(3.0)
			if big:
				_hidden_say("That was a volunteer. Once.")
			else:
				say("That was a volunteer. Once.")
			return
	add_child(n)
	n.scale = Vector3.ONE * lerpf(0.8, 1.3, size)
	n.global_position = at + Vector3(0, 0.1, 0)
	n.look_at(n.global_position + out, Vector3.UP)
	# Off it goes, a hop at a time, glad to be out.
	var tw := n.create_tween()
	for i in 5:
		tw.tween_property(n, "global_position", on_ground(at + out * (0.9 * i + 0.45)) + Vector3(0, 0.4, 0), 0.14)
		tw.tween_property(n, "global_position", on_ground(at + out * 0.9 * (i + 1)), 0.14)
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(n.queue_free)


## Put away unwon in the middle of it: she is not left invisible.
func _exit_tree() -> void:
	super()
	if is_instance_valid(pony):
		_there(true)


func demo_reset() -> void:
	_shown = 0
	state = &"idle"
	cheats_left = 0
	for h in 3:
		hats[h].global_position = slots[slot_of[h]]


## Up over her ground on your side of it, from her first shuffle to the bang: every hat and you in the one
## picture, from wherever nothing stands in front. (With no such place, over your shoulder.) The big hats are
## yours to run round: from up there her tail could be seen without getting behind her.
func play_shot() -> Array:
	if big and (_found_her >= 0.0 or tail != null and (_smoke_t <= 0.5 or _wrongs_big > 0)):
		return []
	var look := mid + toward * 0.2 + Vector3(0, 0.5, 0)
	var pts: Array[Vector3] = [mid + Vector3(0, 0.5, 0)]
	for i in 6:
		pts.append(mid + toward.rotated(Vector3.UP, TAU * i / 6.0) * (RING + 0.9) + Vector3(0, 0.6, 0))
	var at := seen_from(look, toward, pts, [5.2, 4.6, 6.4], [4.4, 5.2, 3.6, 6.4], [0.0, 0.3, -0.3, 0.6, -0.6, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4, PI])
	if at != Vector3.INF:
		return [at, look]
	if not seen_done:
		return []
	if big:
		return [mid + toward * 8.0 + Vector3(0, 3.4, 0), mid + Vector3(0, 1.0, 0)]
	if (state == &"reveal" or state == &"swap" or state == &"swap_next" or state == &"cheat"):
		return [mid + toward * 5.4 + Vector3(0, 3.5, 0), mid - toward * 0.5 + Vector3(0, 0.6, 0)]
	return []


## Her table: the middle hat, between her and you.
func demo_focus() -> Vector3:
	return slots[1] + Vector3(0, 0.6, 0) if slots.size() > 1 else super()
