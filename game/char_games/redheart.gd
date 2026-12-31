extends "res://char_games/char_game.gd"
## NURSE REDHEART: rounds. Her cart in the middle, and patients turning up all about it: a hen, a
## bunny, a bluebird, each poorly under a picture of what it needs. Take the match off the cart (E)
## and gallop it over; it goes on by itself. The picture shakes and reddens as a patient gets worse,
## and soon there is more than one waiting: whose turn is it? The wrong thing, or too late, and the
## patient has a little faint (soft fail). See them all right.
## (Rewritten 2026-12-22: it was "fetch her the thing over her head", three times, two steps away.)
## SHOW: she sees to the first one herself.
##
## THEN, one of two (turn_kind, never the same one twice running):
##    NAP TIME. They are all tucked up, and here comes Pinkie with her party horn. Get between, and shove her out: she goes the
##    way you push her, so from the wrong side she lands on the beds. A baby carriage is not always a baby.
##    MEDICINE TIME. It is the smell. They sway, and then they go over: have the mattress under them. Hers is the last nose.
##
## THE WIKI ("Baby Cakes" and its gallery, looked at 2026-12-30): two babies in cots, Pinkie in a striped party hat with a blue horn
## between them, Redheart shushing her with a hoof up, three times, her brows down, and then pushing her out by the rump. "Nurse
## Redheart": impatient with troublemakers and gentle with the sick; Ponyville Hospital's nurse for "sudden stampedes to baking gone
## awry". (2026-12-30: it was the first part, the same three patients, and no more.)

const LookHere := preload("res://world/look_here.gd")
const CrittersScript := preload("res://encounters/critters.gd")
const ITEMS: Array[StringName] = [&"bandage", &"medicine", &"splint"]
const NAMES := ["Bandage!", "Medicine!", "Splint!"]
const NEED := 3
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
	need = by_tier(NEED, 4, 4)
	_last_turn = next_visit(_last_turn)
	turn_kind = [&"hush", &"dose"][_last_turn]
	patience = by_tier(13.0, 11.0, 9.0)


static var _last_turn := -1
var turn_kind: StringName = &"hush"
## &"rounds", then turn_kind.
var part_now: StringName = &"rounds"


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


func _bedside(i: int) -> Vector3:
	# All round the cart, never two together.
	var a: float = atan2(cart_way.x, cart_way.z) + [0.75, 1.75, 2.8, -2.6, 0.0, 1.2, -3.1, 2.3][i % 8]
	return c + Vector3(sin(a), 0, cos(a)) * 5.4


func _patient(secs: float, asks := true) -> void:
	var i := sent
	sent += 1
	var at := open_spot(_bedside(i), 0.8, 3.0)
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
		if phase == &"play" and not _shown_one:
			# Your first one, wherever it lies.
			_shown_one = true
			LookHere.at(self, at)


## Up comes the picture of what it needs, and the light it lies in.
func _wants(p: Dictionary) -> void:
	var icon := Node3D.new()
	add_child(icon)
	icon.global_position = (p.at as Vector3) + Vector3(0, 1.9, 0)
	part(ITEMS[p.want], icon, Vector3.ZERO, 1.9)
	# (In a bubble: a splint loose in the air was a thing lying about. Two rounds of strangers, 2026-12-31.)
	for b: Array in [[Vector3(0, 0, -0.3), 0.78], [Vector3(-0.3, -0.86, -0.3), 0.15], [Vector3(-0.16, -1.1, -0.3), 0.09]]:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = b[1]
		s.height = float(b[1]) * 2.0
		m.mesh = s
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 0.99, 0.95)
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		icon.add_child(m)
		m.position = b[0]
		m.scale.z = 0.06
	icon.scale = Vector3.ONE * 0.01
	icon.create_tween().tween_property(icon, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	p.icon = icon
	p.cue = ground_cue(p.at, Color(1.0, 0.85, 0.3), 1.1, 1.2)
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
		# (To the lens, not to you: in her show it was a plate seen on its edge.)
		var cam := get_viewport().get_camera_3d()
		var eye := cam.global_position if cam != null else player.global_position
		icon.rotation.y = atan2(eye.x - icon.global_position.x, eye.z - icon.global_position.z) + 0.3 * sin(t * 2.2)
		icon.global_position = (p.at as Vector3) + Vector3(sin(t * 38.0) * 0.09 * bad, 1.9 + 0.08 * sin(t * 3.0), 0)
		if (bad > 0.0) != bool(p.hot):
			p.hot = bad > 0.0
			GroundCueScript.set_color(p.cue as Decal, RED if p.hot else Color(1.0, 0.85, 0.3))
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
	p["joy"] = tw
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


var _shown_one := false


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
	_order()
	if part_now != &"rounds":
		st_t += delta
		if part_now == &"hush":
			_hush(delta)
		else:
			_dose(delta)
		return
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
			_second_part()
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
	return part_now == &"rounds" and cool <= 0.0 and _near_item() >= 0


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
	if s == 0.0:
		_on_her_hooves()
	super(s, d)
	if _on_beat(2, s, 1.3):
		for p in patients:
			hop_once(p.node)


func hop_once(n: Node3D) -> void:
	var y := n.global_position.y
	var tw := n.create_tween()
	tw.tween_property(n, "global_position:y", y + 0.6, 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "global_position:y", y, 0.16).set_ease(Tween.EASE_IN)


func act_word() -> String:
	return "Take"


func count() -> String:
	match part_now:
		&"hush":
			return "%d/%d" % [mini(pushes, pushes_need), pushes_need]
		&"dose":
			return "%d/%d" % [mini(caught, catch_need), catch_need]
	return "%d/%d" % [mini(given, need), need] if phase == &"play" else ""


func task() -> String:
	match part_now:
		&"hush":
			return "Push the pink pony away"
		&"dose":
			return "Get the mattress under them"
	return "Fetch what their bubble shows: E" if held < 0 or phase == &"show" else "Bring it to the matching bubble"


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play":
		return {}
	if part_now == &"hush":
		return _bot_hush(want_win)
	if part_now == &"dose":
		return _bot_dose(want_win)
	var p := _worst()
	if p.is_empty():
		return {}
	var want := int(p.want) if want_win else (int(p.want) + 1) % 3
	if held != want:
		var at := homes[want] + cart_way * 0.9 * (1.0 if (player.global_position - c).dot(cart_way) > 0.0 else -1.0)
		return {"to": at, "act": _near_item() == want}
	return {"to": p.at}


# --- the second part ------------------------------------------------------------------------------------

const ACC := preload("res://systems/accessories.gd")
const PESTS: Array[StringName] = [&"pinkiepie", &"vinylscratch", &"berrypunch", &"lyra", &"derpyhooves"]
const FAINT: Array[StringName] = [&"rarity", &"octavia", &"caramel", &"lyra", &"minuette", &"bonbon", &"soarin", &"trixie"]
var st: StringName = &""
var st_t := 0.0
var cast: Array[StringName] = []
var _cast_done := false


## Whoever has a part is put together while the first patients are seen to, one after another.
func _order() -> void:
	if not _cast_done:
		_cast_done = true
		var from := PESTS if turn_kind == &"hush" else FAINT.duplicate()
		if turn_kind == &"dose":
			from.shuffle()
		for id in from:
			if cast.size() < (2 if turn_kind == &"hush" else 3) and whoever([id]) != &"":
				cast.append(id)
	for id in cast:
		if not StageActor.may_stand(id):
			return


func _go(to: StringName) -> void:
	st = to
	st_t = 0.0


func _second_part() -> void:
	for p: Dictionary in _waiting_ones():
		_all_better(p)
	if cast.is_empty():
		# (Nopony left to be a nuisance, or ill.)
		say("Good as new. Thank you, dear.")
		win()
		return
	part_now = turn_kind
	if turn_kind == &"hush":
		say("Nap time. Not. A. Sound.")
		scene_cue(&"hush", -6.0)
		_go(&"tuck")
	else:
		say("Medicine time! Open wide!")
		_go(&"open")


func can_ask() -> bool:
	return part_now == &"rounds" and super()


# --- nap time ---------------------------------------------------------------------------------------------

const SHOVE := 6.5
const TOUCH := 1.35
const OUT := 10.0
## {"a": StageActor, "st", "t", "to" (which bed), "from", "land", "at", "horn", "pram"}
var pests: Array[Dictionary] = []
var beds: Array[Node3D] = []
var pushes := 0
var pushes_need := 6
var _bed_cue: Decal
var _z_t := 0.0


func _tuck() -> void:
	for i in patients.size():
		var p := patients[i]
		var b := model(&"sick_bed", p.at, 1.5, c - (p.at as Vector3))
		b.scale = Vector3.ONE * 0.1
		b.create_tween().tween_property(b, "scale", Vector3.ONE * 1.5, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		beds.append(b)
		var n: Node3D = p.node
		# (Still hopping for joy: it would have come down through the mattress.)
		if p.get("joy") is Tween:
			(p.joy as Tween).kill()
		var tw := n.create_tween()
		tw.tween_property(n, "global_position", (p.at as Vector3) + Vector3(0, 0.55, 0), 0.3).set_delay(0.3)
		tw.parallel().tween_property(n, "rotation:z", 0.0, 0.2)
	sound(&"cloud_soft", c)
	pushes_need = by_tier(5, 6, 7)


func _hush(delta: float) -> void:
	_sleepers(delta)
	match st:
		&"tuck":
			if beds.is_empty() and st_t > 0.9:
				# (They have done hopping.)
				_tuck()
			if st_t > 2.2 and StageActor.may_stand(cast[0]):
				_pest(cast[0])
				_go(&"watch")
		&"watch":
			if pests.size() < 2 and cast.size() > 1 and pushes >= pushes_need - 3 and StageActor.may_stand(cast[1]):
				_pest(cast[1])
			for q in pests:
				_pester(q, delta)
			if pushes >= pushes_need and pests.all(func(q: Dictionary) -> bool: return q.st == &"wait"):
				for q in pests:
					(q.a as StageActor).visible = false
					(q.horn as Node3D).visible = false
				_go(&"quiet")
		&"quiet":
			_all_quiet()


## Up and down with their breath, and a little of it to be seen.
func _sleepers(delta: float) -> void:
	if beds.is_empty() or st == &"tuck" and st_t < 1.8:
		return
	_z_t -= delta
	for i in patients.size():
		var n: Node3D = patients[i].node
		if not patients[i].get("up", false):
			n.rotation.x = 0.05 * sin(t * 2.0 + i)
	if _z_t <= 0.0:
		_z_t = 0.7
		var p := patients[randi() % patients.size()]
		if not p.get("up", false):
			puff((p.at as Vector3) + Vector3(0.2, 1.3, 0), 0.5, Color(0.75, 0.85, 1.0, 0.8), 0.7, 1.1)


func _pest(id: StringName) -> void:
	var a := StageActor.spawn(self, id, c + cart_way * OUT)
	a.visible = false
	var hat: Node3D = ACC.put_on(a.body, {"id": &"mg_hat", "model": "res://assets/models/games/mg_hat.glb", "bone": "Head",
		"at": Vector3(0.0, 1.84, -0.56), "rot": Vector3(-6, 0, -12), "scale": 0.85, "mane_reach": 0.2, "on_mane": 0.08}, &"PartyHat")
	if hat != null:
		GameProps.dress(hat)
		tint(hat, Color(0.45, 0.85, 0.95) if pests.is_empty() else Color(1.0, 0.8, 0.3))
	var horn := model(&"pk_party", a.global_position, 0.9)
	horn.visible = false
	pests.append({"a": a, "st": &"wait", "t": 0.4, "to": -1, "from": Vector3.ZERO, "land": Vector3.ZERO, "at": a.global_position, "horn": horn, "pram": null})


## From the edge, at a bed on that side of the ring. (Never one that another is at.)
func _sets_out(q: Dictionary) -> void:
	var free := range(patients.size()).filter(func(i: int) -> bool:
		return i != q.to and not patients[i].get("up", false) and not pests.any(func(o: Dictionary) -> bool: return o != q and o.to == i))
	q.to = free.pick_random() if not free.is_empty() else randi() % patients.size()
	var bed: Vector3 = patients[q.to].at
	var out := ((bed - c) * Vector3(1, 0, 1)).normalized()
	q.at = on_ground(c + out.rotated(Vector3.UP, randf_range(-0.7, 0.7)) * OUT)
	q.st = &"come"
	q.t = 0.0
	# (Time to find her, if she comes up behind your back.)
	# (And to get between: she jigs on the spot till you could be there with a breath to spare. She gave you a second for nine
	# metres of it at first, 2026-12-31.)
	var run := maxf(0.0, (OUT - flat(bed, c) - 1.15) / _pest_speed())
	var need_secs: float = flat(player.global_position, (q.at as Vector3).lerp(bed, 0.6)) / 6.0 + 0.7 * turn_secs(q.at) + by_tier(1.1, 0.8, 0.6)
	# (Two of them: the second one's turn comes when you could be back from the first.)
	for o in pests:
		if o != q and o.st == &"come":
			var there: Vector3 = patients[o.to].at
			var first: float = maxf(0.0, float(o.hold)) + maxf(0.0, flat(o.at, there) - 1.15) / _pest_speed()
			need_secs = maxf(need_secs, first + flat(there, (q.at as Vector3).lerp(bed, 0.6)) / 6.0 + by_tier(1.0, 0.7, 0.5))
	q["hold"] = maxf(0.35, need_secs - run)
	var a: StageActor = q.a
	a.visible = true
	a.global_position = q.at
	a.rotation = Vector3.ZERO
	a.face(bed)
	a.express(&"grin", 0.0)
	a.clip(&"trot")
	puff((q.at as Vector3) + Vector3(0, 0.8, 0), 1.8, Color(1.0, 0.75, 0.88, 0.9))
	scene_cue(&"party_horn", -9.0, 1.2)
	if pushes == 2 and q == pests[0]:
		# A baby carriage. With a tail.
		q.pram = model(&"sa_pram", q.at, 1.2, bed - (q.at as Vector3))
		say("Oh! A new baby!")
	if _bed_cue == null:
		_bed_cue = ground_cue(bed, RED, 1.5, 1.8)
	_bed_cue.visible = true
	_bed_cue.global_position = bed


func _pest_speed() -> float:
	return by_tier(2.5, 2.9, 3.3) * (0.8 if eased else 1.0) + 0.08 * pushes


func _pester(q: Dictionary, delta: float) -> void:
	q.t += delta
	var a: StageActor = q.a
	var horn: Node3D = q.horn
	match q.st:
		&"wait":
			if pushes < pushes_need and float(q.t) > 0.9:
				_sets_out(q)
			return
		&"come":
			var bed: Vector3 = patients[q.to].at
			q.hold = float(q.hold) - delta
			if float(q.hold) <= 0.0:
				q.at = on_ground((q.at as Vector3).move_toward(Vector3(bed.x, (q.at as Vector3).y, bed.z), _pest_speed() * delta))
			var up := absf(sin(float(q.t) * 5.5)) * 0.45
			a.global_position = (q.at as Vector3) + Vector3(0, up, 0)
			a.face(bed)
			if q.pram != null:
				a.visible = false
				(q.pram as Node3D).global_position = q.at
				(q.pram as Node3D).rotation.z = 0.07 * sin(t * 22.0)
			if int(float(q.t) * 5.5 / PI) != int((float(q.t) - delta) * 5.5 / PI):
				scene_cue(&"pinkie_boing" if q.pram == null else &"pinkie_squeak", -15.0, 1.3)
			var you := player.global_position
			if flat(you, q.at) < TOUCH:
				_shoved(q, ((q.at as Vector3) - you) * Vector3(1, 0, 1))
			elif flat(q.at, bed) < 1.15:
				_blows(q)
		&"fly":
			var k := clampf(float(q.t) / 0.6, 0.0, 1.0)
			a.global_position = (q.from as Vector3).lerp(q.land, k) + Vector3(0, sin(k * PI) * 1.5, 0)
			a.rotation.y += delta * 14.0
			if k >= 1.0:
				q.at = q.land
				a.rotation = Vector3.ZERO
				if bool(q.get("in", false)):
					a.global_position = q.at
					_blows(q)
				else:
					puff(a.global_position + Vector3(0, 0.6, 0), 1.8, Color(1.0, 0.75, 0.88, 0.9))
					scene_cue(&"pinkie_giggle", -8.0)
					a.visible = false
					q.st = &"wait"
					q.t = 0.0
		&"blow":
			horn.scale = Vector3.ONE * (0.9 + 0.5 * maxf(0.0, sin(float(q.t) * 9.0)))
			if float(q.t) > 1.1:
				q["in"] = false
				q.from = q.at
				q.land = on_ground(c + (((q.at as Vector3) - c) * Vector3(1, 0, 1)).normalized() * OUT)
				q.st = &"fly"
				q.t = 0.0
				_lies_down(int(q.to))
	horn.visible = a.visible
	if horn.visible:
		horn.global_position = a.face_point() - a.global_basis.z * 0.42 + Vector3(0, -0.12, 0)
		horn.rotation = Vector3(0, a.rotation.y + PI, 0)


## Out she goes, the way you pushed her; and if that is over the beds, that is where she lands.
func _shoved(q: Dictionary, way: Vector3) -> void:
	way = way.normalized() if way.length() > 0.05 else ((q.at as Vector3) - c).normalized()
	var a: StageActor = q.a
	if q.pram != null:
		(q.pram as Node3D).queue_free()
		q.pram = null
		a.visible = true
		burst((q.at as Vector3) + Vector3(0, 1.0, 0), Color(1.0, 0.6, 0.8), 12, 0.1)
		show_mood(&"oh", 1.5)
	q.from = q.at
	q.land = on_ground((q.at as Vector3) + way * SHOVE)
	q["in"] = false
	for i in patients.size():
		var bed: Vector3 = patients[i].at
		var near := Geometry3D.get_closest_point_to_segment(bed, q.from, q.land)
		if flat(near, bed) < 0.95 and not patients[i].get("up", false) and way.dot(((q.at as Vector3) - c).normalized()) < 0.25:
			q["in"] = true
			q.land = on_ground(bed - way * 0.9)
			q.to = i
			break
	q.st = &"fly"
	q.t = 0.0
	a.express(&"oh", 0.0)
	a.clip(&"struggle")
	scene_cue(&"pinkie_squeak", -4.0)
	sound(&"scoop_pop", q.at)
	jolt(0.08)
	_bed_cue.visible = pests.any(func(o: Dictionary) -> bool: return o != q and o.st == &"come")
	if not bool(q["in"]):
		pushes += 1
		sound(StringName("dig_gem_%d" % clampi(pushes, 1, 9)), q.at)
		glint((q.at as Vector3) + Vector3(0, 1.4, 0), MINT)


func _blows(q: Dictionary) -> void:
	if q.pram != null:
		(q.pram as Node3D).queue_free()
		q.pram = null
		(q.a as StageActor).visible = true
	q.st = &"blow"
	q.t = 0.0
	var a: StageActor = q.a
	a.face(patients[q.to].at)
	a.clip(&"idle")
	a.express(&"grin", 0.1)
	scene_cue(&"party_horn", 0.0)
	_bed_cue.visible = false
	_wakes(int(q.to))
	pony_face(q.at)
	pony_act(&"startle")
	if misses < 3:
		say(["SHHH!", "What did I JUST say?", "OUT!"][misses])
	fail()


func _wakes(i: int) -> void:
	var p := patients[i]
	p["up"] = true
	var n: Node3D = p.node
	var y := (p.at as Vector3).y + 0.55
	var tw := n.create_tween()
	tw.tween_property(n, "global_position:y", y + 1.3, 0.18).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "global_position:y", y, 0.2).set_ease(Tween.EASE_IN)
	for k in 6:
		tw.tween_property(n, "rotation:z", 0.25 * (1 if k % 2 == 0 else -1), 0.07)
	tw.tween_property(n, "rotation:z", 0.0, 0.1)


func _lies_down(i: int) -> void:
	patients[i]["up"] = false


var _said_end := 0
func _all_quiet() -> void:
	if _bed_cue != null:
		_bed_cue.visible = false
	var a: StageActor = pests[0].a
	if misses > 0:
		# She has worn herself out. In she comes, and lies down among them.
		var k := clampf(st_t / 1.3, 0.0, 1.0)
		var from := on_ground(c + cart_way * 7.5)
		var to := on_ground(c + cart_way * 2.6)
		if _said_end == 0:
			_said_end = 1
			a.visible = true
			a.rotation = Vector3.ZERO
			a.express(&"asleep", 0.0)
			a.clip(&"walk")
		a.global_position = from.lerp(to, k)
		if k < 1.0:
			a.face(to)
		elif _said_end == 1:
			_said_end = 2
			a.clip(&"sleep")
			a.express(&"asleep", 0.0)
			pony_face(a.global_position)
			show_mood(&"happy", 4.0)
		if st_t > 2.2 and _said_end == 2:
			_said_end = 3
			say("...Oh, let this one sleep.")
			scene_cue(&"hush", -10.0)
		if st_t > 3.4:
			win()
		return
	if _said_end == 0:
		_said_end = 1
		pony_face(player.global_position)
		show_mood(&"happy", 1.2)
	if _said_end == 1 and st_t > 1.4:
		# Not a sound. So she says so.
		_said_end = 2
		show_mood(&"angry", 1.6)
		pony_act(&"rear")
		say("SHHHHHHHHHHH!")
		scene_cue(&"hush", 4.0, 0.75)
		jolt(0.35)
		for i in patients.size():
			_wakes(i)
		scene_cue(&"squawk", -6.0)
	if _said_end == 2 and st_t > 2.8:
		_said_end = 3
		show_mood(&"wince", 1.5)
		say("...Nap time is over.")
	if st_t > 3.8:
		win()


func _bot_hush(want_win: bool) -> Dictionary:
	if not want_win:
		return {"to": on_ground(c + cart_way * 1.9)}
	var best := {}
	var near := INF
	for q in pests:
		if q.st == &"come":
			var d := flat(q.at, patients[q.to].at)
			if d < near:
				near = d
				best = q
	if best.is_empty():
		return {"to": Vector3.INF}
	var bed: Vector3 = patients[best.to].at
	var in_way: Vector3 = (best.at as Vector3) + ((bed - (best.at as Vector3)) * Vector3(1, 0, 1)).normalized() * 0.9
	if flat(player.global_position, bed) > near + 1.5:
		return {"to": bed}
	return {"to": in_way, "eyes": best.at}


# --- medicine time ------------------------------------------------------------------------------------------

const GREEN := Color(0.55, 0.85, 0.35)
const REACH := 1.35
const BED_AHEAD := 1.9
const SHOVE_IN := 2.1
var _ahead := BED_AHEAD
## {"a", "home", "st", "t", "secs", "land", "side", "cue"}
var ill: Array[Dictionary] = []
var bed: Node3D
## The light under it till you have hold of it.
var _cart_cue: Decal
var bed_at := Vector3.ZERO
var _bed_way := Vector3.FORWARD
var _have_bed := false
var caught := 0
var catch_need := 6
var _next_faint := 0.8
var _last_ill := -1
var _bottle: Node3D
var _reek := 0.0
var _hers := {}
var _dip := 0.0


func _dose(delta: float) -> void:
	_bed(delta)
	_reek -= delta
	if _bottle != null and _reek <= 0.0 and st != &"open" and st != &"lies":
		_reek = 0.45
		puff(_bottle.global_position + Vector3(0, 0.4, 0), 0.8, Color(GREEN, 0.85), 1.0, 1.4)
	match st:
		&"open":
			if _bottle == null:
				catch_need = by_tier(5, 6, 7)
				_bottle = model(&"medicine", pony.global_position + Vector3(0, 2.2, 0), 1.9)
				bed_at = on_ground(c + cart_way * 3.0)
				bed = model(&"tw_mattress", bed_at, 0.8, cart_way)
				_bed_way = cart_way
				_cart_cue = ground_cue(bed_at, MINT, 1.7, 1.8)
			_bottle.global_position = pony.global_position + Vector3(0, 2.1 + 0.05 * sin(t * 3.0), 0)
			if ill.size() < cast.size() and st_t > 0.3 + 0.35 * ill.size() and StageActor.may_stand(cast[ill.size()]):
				_one_ill()
			if st_t > 1.8 and ill.size() == cast.size():
				scene_cue(&"party_pop", -3.0, 1.2)
				for i in 6:
					puff(_bottle.global_position + Vector3(randf_range(-0.5, 0.5), 0.3, randf_range(-0.5, 0.5)), 1.6, Color(GREEN, 0.95), 1.2, 1.2)
				for q in ill:
					(q.a as StageActor).express(&"wince", 0.1)
				say("It only SMELLS like that.")
				_go(&"catch")
		&"catch":
			_bottle.global_position = pony.global_position + Vector3(0, 2.1 + 0.05 * sin(t * 3.0), 0)
			_next_faint -= delta
			var down := 0
			for q in ill:
				_sick(q, delta)
				down += 1 if q.st in [&"sway", &"fall"] else 0
			if caught >= catch_need:
				if down == 0 and ill.all(func(q: Dictionary) -> bool: return q.st == &"ok"):
					say("Such babies! It's only...")
					pony_face(player.global_position)
					_go(&"sniff")
			elif _next_faint <= 0.0 and _have_bed and down < (2 if caught >= 3 and cast.size() > 1 else 1) and caught + down < catch_need:
				_sways()
		&"sniff":
			_bottle.global_position = _bottle.global_position.lerp(pony.global_position + way_of(pony) * 0.9 + Vector3(0, 1.5, 0), 1.0 - exp(-4.0 * delta))
			if st_t > 1.1:
				show_mood(&"dazed", 4.0)
				scene_cue(&"dazed_stars", -8.0)
				_hers = {"secs": by_tier(2.7, 2.3, 2.0) + 0.7 * turn_secs(pony.global_position)}
				var side := cart_way if (player.global_position - pony.global_position).dot(cart_way) > 0.0 else -cart_way
				_hers["from"] = pony.global_position
				_hers["land"] = on_ground(pony.global_position + side * 2.1)
				_hers["cue"] = drop_cue(_hers.land, true, 1.3)
				_go(&"hers")
		&"hers":
			_her_turn()
		&"flop":
			if st_t > 1.7:
				_on_her_hooves()
				pony.global_position = _hers.from
				say("I was... checking the grass.")
				_go(&"sniff")
				st_t = -0.4
		&"lies":
			_hold_nurse(bed_at + Vector3(0, 0.02, 0))
			if st_t > 1.0 and _said_end == 0:
				_said_end = 1
				say("Tell. Nopony." if misses == 0 else "Five more minutes, dear.")
				for q in ill:
					(q.a as StageActor).express(&"laugh", 0.1)
					(q.a as StageActor).clip(&"laugh")
			if st_t > 2.3:
				win()


func _one_ill() -> void:
	var i := ill.size()
	var way := cart_way.rotated(Vector3.UP, [0.0, 2.1, -2.1][i])
	var at := open_spot(c + way * 4.4, 0.9, 2.0)
	var a := StageActor.spawn(self, cast[i], at)
	a.face(c + cart_way * 1.0)
	a.clip(&"idle")
	a.express(&"worried", 0.0)
	puff(at + Vector3(0, 0.8, 0), 1.8, Color(1, 1, 1, 0.9))
	ill.append({"a": a, "home": at, "st": &"ok", "t": 0.0, "secs": 2.0, "land": at, "side": 1.0, "cue": null, "yaw": a.rotation.y})


## Before your nose, and round after you: it is a bed on wheels, and swings wide.
func _bed(delta: float) -> void:
	if bed == null or st == &"lies":
		return
	var p := player.global_position
	if not _have_bed:
		if st != &"open" and flat(p, bed_at) < 1.9:
			_have_bed = true
			_cart_cue.queue_free()
			_cart_cue = null
			sound(&"gate_latch", bed_at)
			_bed_way = ((bed_at - p) * Vector3(1, 0, 1)).normalized() if flat(bed_at, p) > 0.2 else _bed_way
		return
	var v := (player.get(&"velocity") as Vector3) * Vector3(1, 0, 1)
	if v.length() > 0.6:
		var off := _bed_way.signed_angle_to(v.normalized(), Vector3.UP)
		_bed_way = _bed_way.rotated(Vector3.UP, clampf(off, -5.0 * delta, 5.0 * delta)).normalized()
	# THE LAST SHOVE IS THE BED'S OWN (2026-12-31: somebody who stood on the very spot had it two metres past them, 24 times in a
	# row): near where one is coming down it swings round to there, and no further ahead of you than that.
	var due := _due_land()
	var ahead := BED_AHEAD
	if due != Vector3.INF and flat(p, due) < SHOVE_IN:
		var to := (due - p) * Vector3(1, 0, 1)
		ahead = clampf(to.length(), 0.75, BED_AHEAD)
		if to.length() > 0.3:
			_bed_way = _bed_way.slerp(to.normalized(), 1.0 - exp(-11.0 * delta)).normalized() if _bed_way.dot(to.normalized()) > -0.95 else _bed_way.rotated(Vector3.UP, 0.3)
	_ahead = lerpf(_ahead, ahead, 1.0 - exp(-11.0 * delta))
	bed_at = on_ground(p + _bed_way * _ahead)
	bed.global_position = bed_at
	bed.rotation.y = atan2(_bed_way.x, _bed_way.z)
	_dip = maxf(0.0, _dip - delta * 3.0)
	bed.scale = Vector3(0.8, 0.8 * (1.0 - 0.3 * _dip * absf(cos(_dip * 9.0))), 0.8)


## Where the next of them comes down.
func _due_land() -> Vector3:
	if st == &"hers":
		return _hers.land
	var land := Vector3.INF
	var least := INF
	for q in ill:
		if q.st in [&"sway", &"fall"] and float(q.secs) - float(q.t) < least:
			least = float(q.secs) - float(q.t)
			land = q.land
	return land


func _sways() -> void:
	var ready := range(ill.size()).filter(func(i: int) -> bool: return ill[i].st == &"ok" and (i != _last_ill or ill.size() == 1))
	if ready.is_empty():
		return
	_last_ill = ready.pick_random()
	var q := ill[_last_ill]
	var out := (((q.home as Vector3) - c) * Vector3(1, 0, 1)).normalized()
	q.side = 1.0 if randf() < 0.5 else -1.0
	q.land = on_ground((q.home as Vector3) + out.cross(Vector3.UP) * 2.0 * float(q.side))
	q.secs = by_tier(2.7, 2.35, 2.05) * (1.3 if eased else 1.0) + 0.7 * turn_secs(q.land)
	q.st = &"sway"
	q.t = 0.0
	q.cue = drop_cue(q.land, true, 1.25)
	(q.a as StageActor).express(&"dazed", 0.1)
	scene_cue(&"dazed_stars", -12.0, 1.2)
	_next_faint = float(q.secs) * 0.62


## The way she tips, in her own space: toward where she will land.
func _tip(q: Dictionary, k: float) -> void:
	var a: StageActor = q.a
	var axis := Vector3.UP.cross(((q.land as Vector3) - (q.home as Vector3)).normalized()).normalized()
	a.global_basis = Basis(axis, k) * Basis(Vector3.UP, float(q.yaw))


func _sick(q: Dictionary, delta: float) -> void:
	q.t += delta
	var a: StageActor = q.a
	var home: Vector3 = q.home
	var land: Vector3 = q.land
	match q.st:
		&"sway":
			var k := float(q.t) / float(q.secs)
			drop_fill(q.cue, k)
			_tip(q, 0.32 * k + 0.24 * sin(float(q.t) * 5.0) * (0.4 + k))
			if k >= 0.82:
				q.st = &"fall"
		&"fall":
			var k := clampf(float(q.t) / float(q.secs), 0.0, 1.0)
			var f := clampf((k - 0.82) / 0.18, 0.0, 1.0)
			drop_fill(q.cue, k)
			_tip(q, lerpf(0.3, 1.5, f * f))
			a.global_position = home.lerp(land, f) + Vector3(0, 0.55 * f, 0)
			if k < 1.0:
				return
			(q.cue as Node3D).queue_free()
			q.t = 0.0
			if _have_bed and flat(bed_at, land) < REACH * (1.25 if eased else 1.0):
				caught += 1
				_dip = 1.0
				q.st = &"boing"
				scene_cue(&"pinkie_boing", -3.0)
				sound(StringName("dig_gem_%d" % clampi(caught, 1, 9)), land)
				a.express(&"oh", 0.0)
				glint(land + Vector3(0, 1.4, 0), MINT)
			else:
				q.st = &"down"
				a.global_position = land + Vector3(0, 0.25, 0)
				scene_cue(&"rump_thud", -2.0)
				puff(land + Vector3(0, 0.3, 0), 1.8, Color(0.86, 0.84, 0.74, 0.8), 0.4, 0.6)
				a.express(&"dazed", 0.0)
				if misses < 2:
					say("The BED, dear! Under them!")
				fail()
		&"boing":
			# Up off it, right over, and on to four hooves where she stood.
			var k := clampf(float(q.t) / 0.85, 0.0, 1.0)
			a.global_position = land.lerp(home, k) + Vector3(0, 0.6 * (1.0 - k) + sin(k * PI) * 2.3, 0)
			_tip(q, lerpf(1.5, -TAU, k))
			if k >= 1.0:
				_stand_up(q, &"laugh")
				a.clip(&"hop")
		&"down":
			if float(q.t) > 1.6:
				_stand_up(q, &"wince")


func _stand_up(q: Dictionary, face: StringName) -> void:
	var a: StageActor = q.a
	q.st = &"ok"
	q.t = 0.0
	a.global_basis = Basis(Vector3.UP, float(q.yaw))
	a.global_position = q.home
	a.clip(&"idle")
	a.express(face, 0.1)


func _hold_nurse(at: Vector3) -> void:
	pony.global_position = at
	if "velocity" in pony:
		pony.set(&"velocity", Vector3.ZERO)


var _tipped := false


func _tip_her(k: float) -> void:
	var v := pony.get(&"visuals") as Node3D
	if v == null:
		return
	var way: Vector3 = ((_hers.land as Vector3) - (_hers.from as Vector3)).normalized()
	# (Her body turns inside her; sideways as she stands.)
	v.rotation.z = -k * signf(way.dot(v.global_basis.x) + 0.001)
	_tipped = true


func _on_her_hooves() -> void:
	if not _tipped or not is_instance_valid(pony):
		return
	_tipped = false
	pony.set(&"scene_pose", &"")
	pony_up(0.0)
	var v := pony.get(&"visuals") as Node3D
	if v != null:
		v.rotation.z = 0.0


func _exit_tree() -> void:
	_on_her_hooves()
	super()


func _her_turn() -> void:
	var k := clampf(st_t / float(_hers.secs), 0.0, 1.0)
	var f := clampf((k - 0.82) / 0.18, 0.0, 1.0)
	drop_fill(_hers.cue, k)
	_tip_her(lerpf(0.3 * k + 0.2 * sin(st_t * 5.0) * (0.4 + k), 1.4, f * f))
	_hold_nurse((_hers.from as Vector3).lerp(_hers.land, f))
	pony_up(0.5 * f)
	if k < 1.0:
		return
	(_hers.cue as Node3D).queue_free()
	if _bottle != null:
		_bottle.queue_free()
		_bottle = null
	if flat(bed_at, _hers.land) < REACH * (1.25 if eased else 1.0):
		scene_cue(&"pinkie_boing", -4.0, 0.7)
		scene_cue(&"cc_poomf", -4.0)
		jolt(0.12)
		var v := pony.get(&"visuals") as Node3D
		if v != null:
			v.rotation.z = 0.0
		pony_up(0.78)
		pony.set(&"scene_pose", &"sleep")
		show_mood(&"happy", 4.0)
		_go(&"lies")
	else:
		scene_cue(&"rump_thud", 0.0)
		jolt(0.15)
		puff((_hers.land as Vector3) + Vector3(0, 0.3, 0), 1.8, Color(0.86, 0.84, 0.74, 0.8), 0.4, 0.6)
		_go(&"flop")
		_bottle = model(&"medicine", (_hers.from as Vector3) + Vector3(0, 2.1, 0), 1.9)
		fail()


func _bot_dose(want_win: bool) -> Dictionary:
	if not _have_bed:
		return {"to": bed_at if bed != null else Vector3.INF}
	var land := _due_land()
	if land == Vector3.INF:
		return {"to": Vector3.INF}
	if not want_win:
		return {"to": c - (land - c)}
	var off := (player.global_position - land) * Vector3(1, 0, 1)
	return {"to": land + off.normalized() * 1.3 if off.length() > 1.5 else Vector3.INF, "eyes": land}
