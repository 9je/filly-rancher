extends "res://char_games/char_game.gd"
## NURSE REDHEART: rounds. Her cart in the middle, and patients turning up all about it: a hen, a
## bunny, a bluebird, each poorly under a picture of what it needs. Take the match off the cart (E)
## and gallop it over; it goes on by itself. The picture shakes and reddens as a patient gets worse,
## and soon there is more than one waiting: whose turn is it? The wrong thing, or too late, and the
## patient has a little faint (soft fail). See them all right.
## (Rewritten 2026-12-22: it was "fetch her the thing over her head", three times, two steps away.)
## SHOW: she sees to the first one herself.

const CrittersScript := preload("res://encounters/critters.gd")
const ITEMS: Array[StringName] = [&"bandage", &"medicine", &"splint"]
const NAMES := ["Bandage!", "Medicine!", "Splint!"]
const NEED := 5
const PICK := 1.5
const GIVE := 1.5
## This long beside one that wants something else is a wrong guess; less is running past it (2026-12-25: half the
## misses were patients passed on the way to the right one).
const STAY := 0.45
## Among her things: her show begins, wherever she is herself.
const GROUND := 7.4
const RED := Color(1.0, 0.3, 0.3)
const MINT := Color(0.5, 0.95, 0.75)

var c := Vector3.ZERO
var cart_way := Vector3.BACK
var items: Array[Node3D] = []
var homes: Array[Vector3] = []
var held := -1
## {"node", "at", "want", "icon", "cue", "left", "well"}
var patients: Array[Dictionary] = []
var given := 0
var need := NEED
var patience := 13.0
var next_t := 0.0
var sent := 0
var _bag: Array[int] = []
var _demo := 0
var _set := false
var cool := 0.0
## The pool of light before her cart, till she begins: that is where to go.
var _come: Decal
var _called := false
var _beside := 0.0


func begin() -> void:
	timeout = 40.0
	show_seconds = 4.8
	need = by_tier(NEED, 6, 7)
	patience = by_tier(13.0, 11.0, 9.0)


func arena_size() -> float:
	return 6.5


## (Patients turn up on every side of the cart.)
func stands_back() -> float:
	return 5.5


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	if waiting():
		# HER ROUND IS WHERE HER CART IS (playtest 2026-12-26: "didn't trigger or is it that spinny thing and you have to
		# go farther"). Only she was measured to, and she stands at one end of it: whoever went to the patient, with the
		# turning bandage over it, stood 8 m from her and nothing ever began (start_probe.gd, 7 times out of 16).
		if flat(player.global_position, c) <= GROUND:
			dist = minf(dist, SHOW_RADIUS)
		elif not _called and dist < 14.0:
			_called = true
			say("Nurse needed over here!")
	super(delta, dist)
	if _come != null and not waiting():
		_come.queue_free()
		_come = null
		_wants(patients[0])


func _setup() -> void:
	c = arena(arena_size())
	cart_way = ((player.global_position - c) * Vector3(1, 0, 1)).normalized()
	if cart_way.length() < 0.5:
		cart_way = Vector3.BACK
	var side := cart_way.cross(Vector3.UP)
	solid(model(&"nurse_cart", c, 1.25, cart_way))
	for k in 3:
		var at := c + side * (float(k) - 1.0) * 1.05 + Vector3(0, [1.12, 1.17, 0.95][k], 0)
		items.append(model(ITEMS[k], at, 1.6, cart_way))
		homes.append(at)
	pony_to(_her_post(), 5.0)
	_bag = [0, 1, 2]
	_bag.shuffle()
	while _bag.size() < need + 1:
		var n := randi() % 3
		_bag.append(n if n != _bag[-1] else (n + 1) % 3)
	# (Only a poorly bunny till she begins: a bandage turning in the air over it looked like the game itself.)
	_patient(patience, false)
	_come = ground_cue(on_ground(c + cart_way * 1.9), MINT, 1.5, 1.6)


## At the end of the cart, out from between you and it.
func _her_post() -> Vector3:
	return on_ground(c + cart_way.cross(Vector3.UP) * 2.7)


func _bed(i: int) -> Vector3:
	# All round the cart, never two together.
	var a: float = atan2(cart_way.x, cart_way.z) + [0.75, 1.75, 2.8, -2.6, 0.0, 1.2, -3.1, 2.3][i % 8]
	return c + Vector3(sin(a), 0, cos(a)) * 5.4


func _patient(secs: float, asks := true) -> void:
	var i := sent
	sent += 1
	var at := open_spot(_bed(i), 0.8, 3.0)
	var n: Node3D
	match i % 3:
		0:
			n = CrittersScript.bunny()
			n.scale = Vector3.ONE * 1.1
		1:
			n = CrittersScript.chicken()
			n.scale = Vector3.ONE * 1.0
		_:
			n = CrittersScript.bird(Color(0.35, 0.62, 1.0))
			n.scale = Vector3.ONE * 2.2
	add_child(n)
	GameProps.no_cues(n)
	n.global_position = at
	var to := c - at
	n.rotation = Vector3(0, atan2(-to.x, -to.z), 0.3)
	var p := {"node": n, "at": at, "want": _bag[i], "icon": null, "cue": null, "left": secs, "of": secs, "well": false, "hot": false}
	patients.append(p)
	if asks:
		_wants(p)


## Up comes the picture of what it needs, and the light it lies in.
func _wants(p: Dictionary) -> void:
	var icon := Node3D.new()
	add_child(icon)
	icon.global_position = (p.at as Vector3) + Vector3(0, 1.9, 0)
	part(ITEMS[p.want], icon, Vector3.ZERO, 1.9)
	icon.scale = Vector3.ONE * 0.01
	icon.create_tween().tween_property(icon, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	p.icon = icon
	p.cue = ground_cue(p.at, MINT, 1.1, 1.2)
	scene_cue(&"pop_up", -6.0, 1.3)


func _tend(delta: float) -> void:
	for p in patients:
		var n: Node3D = p.node
		if p.well or p.icon == null:
			continue
		var k := clampf(float(p.left) / float(p.of), 0.0, 1.0)
		var bad := clampf((0.45 - k) / 0.45, 0.0, 1.0)
		# Wobbly, and the more so the longer it waits.
		n.rotation.z = 0.3 + sin(t * 3.0) * 0.06 + sin(t * 36.0) * 0.07 * bad
		var icon: Node3D = p.icon
		# Turned to you, and swaying: a thing it asks for, not a prize going round.
		icon.rotation.y = atan2(player.global_position.x - icon.global_position.x, player.global_position.z - icon.global_position.z) + 0.3 * sin(t * 2.2)
		icon.global_position = (p.at as Vector3) + Vector3(sin(t * 38.0) * 0.09 * bad, 1.9 + 0.08 * sin(t * 3.0), 0)
		if (bad > 0.0) != bool(p.hot):
			p.hot = bad > 0.0
			GroundCueScript.set_color(p.cue as Decal, RED if p.hot else MINT)
		var s := 1.0 + 0.22 * bad * absf(sin(t * 7.0))
		(p.cue as Node3D).scale = Vector3(s, 1, s)


func _all_better(p: Dictionary) -> void:
	p.well = true
	var n: Node3D = p.node
	(p.icon as Node3D).queue_free()
	(p.cue as Node3D).queue_free()
	burst((p.at as Vector3) + Vector3(0, 0.9, 0), MINT, 10, 0.06)
	sound(&"sparkle", p.at)
	var h := glow_sprite(&"heart", (p.at as Vector3) + Vector3(0, 1.3, 0), 0.45, Color(1.0, 0.45, 0.7))
	var ht := h.create_tween()
	ht.tween_property(h, "global_position:y", h.global_position.y + 1.0, 0.8)
	ht.parallel().tween_property(h, "scale", Vector3.ZERO, 0.8)
	ht.tween_callback(h.queue_free)
	# Up it gets, and hops on the spot for joy.
	var tw := n.create_tween()
	tw.tween_property(n, "rotation:z", 0.0, 0.15)
	for k in 5:
		tw.tween_property(n, "global_position:y", (p.at as Vector3).y + 0.5, 0.15).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "global_position:y", (p.at as Vector3).y, 0.15).set_ease(Tween.EASE_IN)
		tw.tween_interval(0.12 + 0.4 * (k % 2))


# --- show ---------------------------------------------------------------------------------

func demo(delta: float, st: float) -> void:
	var p := patients[0]
	var k: int = p.want
	var stand := homes[k] - cart_way * 0.9
	if _demo == 0 and st >= 0.4:
		_demo = 1
		say(NAMES[k])
		pony_to(on_ground(stand), 4.0)
	elif _demo == 1 and st >= 1.4:
		_demo = 2
		sound(&"forage_pick", homes[k])
		pony_to(p.at, 6.0)
	elif _demo == 2 and (flat(pony.global_position, p.at) < 1.5 or st >= 3.6):
		_demo = 3
		items[k].global_position = homes[k]
		_all_better(p)
		pony_act(&"nod")
	if _demo == 2:
		items[k].global_position = pony.global_position + Vector3(0, BACK + 0.15, 0)
	_tend(delta)


## Side on, her cart at one end of the picture and the patient at the other. (From your side of it the lens stood in the
## patient's own medicine: filmed 2026-12-26.)
func demo_focus() -> Vector3:
	return super() if patients.is_empty() else c.lerp(patients[0].at, 0.5) + Vector3(0, 1.0, 0)


func show_from() -> Vector3:
	if patients.is_empty() or _lens_spot != Vector3.INF:
		return _lens_spot
	var bed: Vector3 = patients[0].at
	var mid := demo_focus()
	var out := ((bed - c) * Vector3(1, 0, 1)).normalized().cross(Vector3.UP)
	if out.dot(player.global_position - c) < 0.0:
		out = -out
	for far: float in [6.8, 5.6]:
		for turn: float in [0.0, 0.35, -0.35, 0.7, -0.7, PI, PI + 0.35, PI - 0.35]:
			for up: float in [1.6, 3.4]:
				var at := mid + out.rotated(Vector3.UP, turn) * far
				at.y = ground(at.x, at.z) + 1.0 + up
				if not _in_wall(at) and flat(at, player.global_position) > 1.8 and _sees(at, bed + Vector3(0, 1.0, 0)) and _sees(at, _her_post() + Vector3(0, 1.2, 0)):
					_lens_spot = at
					return at
	return Vector3.INF


var _lens_spot := Vector3.INF


func start_play() -> void:
	for k in 3:
		items[k].global_position = homes[k]
	if not patients[0].well:
		_all_better(patients[0])
	pony_to(_her_post(), 4.0)
	say("Your turn, dear!")
	next_t = 0.1


# --- play ---------------------------------------------------------------------------------

func _waiting_ones() -> Array:
	return patients.filter(func(p: Dictionary) -> bool: return not p.well)


func _worst() -> Dictionary:
	var best := {}
	for p: Dictionary in _waiting_ones():
		if best.is_empty() or p.left < best.left:
			best = p
	return best


func step(delta: float, _dist: float) -> void:
	cool = maxf(0.0, cool - delta)
	_tend(delta)
	var open := _waiting_ones()
	next_t -= delta
	# One, one, then two at a time.
	if sent <= need and (open.is_empty() or (next_t <= 0.0 and given >= 1 and open.size() < 2)):
		_patient(patience * (1.5 if eased else 1.0))
		next_t = 3.4
	var w := _worst()
	if not w.is_empty() and not pony.call("is_dashing"):
		pony_face(w.at)
	# The one you would take stands up out of the cart (three in a row, and no telling which you had).
	var near := _near_item() if cool <= 0.0 else -1
	for k in items.size():
		var big := 1.6 * (1.4 if k == near else 1.0)
		items[k].scale = items[k].scale.lerp(Vector3.ONE * big, 1.0 - exp(-14.0 * delta))
		if k != held:
			items[k].global_position = homes[k] + Vector3(0, 0.22 + 0.05 * sin(t * 7.0) if k == near else 0.0, 0)
	if held >= 0:
		items[held].global_position = player.global_position + Vector3(0, BACK + 0.12, 0)
		var by_wrong := {}
		for p: Dictionary in open:
			if flat(player.global_position, p.at) < GIVE:
				if held == int(p.want):
					_beside = 0.0
					_give(p)
					return
				by_wrong = p
		_beside = _beside + delta if not by_wrong.is_empty() else 0.0
		if _beside >= STAY:
			_beside = 0.0
			_give(by_wrong)
			return
	for p: Dictionary in open:
		p.left -= delta
		if p.left <= 0.0:
			# A little faint, a splash of water, and round again.
			p.left = float(p.of) * 0.8
			puff((p.at as Vector3) + Vector3(0, 0.5, 0), 1.0, Color(0.7, 0.85, 1.0, 0.8))
			if misses < 2:
				say("Quickly, nurse!")
			fail()
			return


func _give(p: Dictionary) -> void:
	var k := held
	_put_back()
	if k == int(p.want):
		given += 1
		_all_better(p)
		if given >= need:
			say("Good as new. Thank you, dear.")
			win()
		return
	var n: Node3D = p.node
	var tw := n.create_tween()
	for i in 3:
		tw.tween_property(n, "rotation:x", 0.25, 0.06)
		tw.tween_property(n, "rotation:x", -0.1, 0.06)
	tw.tween_property(n, "rotation:x", 0.0, 0.06)
	pony_act(&"shake")
	if misses < 2:
		say("Not that one, dear.")
	fail()


func _put_back() -> void:
	if held >= 0:
		items[held].global_position = homes[held]
	held = -1


func _near_item() -> int:
	var best := -1
	var bd := PICK
	for k in items.size():
		if k == held:
			continue
		var d := flat(player.global_position, homes[k])
		if d <= bd:
			bd = d
			best = k
	return best


func can_act() -> bool:
	return cool <= 0.0 and _near_item() >= 0


func act() -> void:
	# (Taking another puts the first one back. Not on the same press, nor on the one after it by mistake.)
	cool = 0.8
	var k := _near_item()
	_put_back()
	held = k
	sound(&"forage_pick", player.global_position)


func reset_round() -> void:
	pass


func make_easier() -> void:
	for p: Dictionary in _waiting_ones():
		p.left += 6.0


## Every patient she has hops along to see you off.
func ending(s: float, d: float) -> void:
	super(s, d)
	if _on_beat(2, s, 1.3):
		for p in patients:
			hop_once(p.node)


func hop_once(n: Node3D) -> void:
	var y := n.global_position.y
	var tw := n.create_tween()
	tw.tween_property(n, "global_position:y", y + 0.6, 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "global_position:y", y, 0.16).set_ease(Tween.EASE_IN)


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play":
		return {}
	var p := _worst()
	if p.is_empty():
		return {}
	var want := int(p.want) if want_win else (int(p.want) + 1) % 3
	if held != want:
		var at := homes[want] + cart_way * 0.9 * (1.0 if (player.global_position - c).dot(cart_way) > 0.0 else -1.0)
		return {"to": at, "act": _near_item() == want}
	return {"to": p.at}
