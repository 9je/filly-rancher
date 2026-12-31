extends "res://char_games/char_game.gd"
## CARAMEL, the farmhand: the chickens are loose.
##   1. THE HENS: they scurry away from whoever comes near; walk round behind one and drive it into
##      the ring at the coop door. E is a shoo: every chicken close by bolts away from you. A chicken
##      run clean out of the yard flutters back to where it started (soft miss).
##   2. GLADYS: she is the size of a cart and nothing scares her. She looks at you, scrapes the
##      ground, and comes: dead straight, and she cannot turn. Stand so that the coop door is behind
##      you, and be somewhere else when she gets there. In she goes; and straight out again through
##      the roof, crosser. The second time she stays. Caramel peeks round the coop.
##   Or, the next time (turn_kind, never the same one twice running), THE SEEDS: he had one sack to look after. She has her head
##      in it. She cannot see a thing, but she hears hooves, and runs where she last heard them. Creep and she hears nothing; E is
##      a good loud stamp. Three stacks of hay: be behind one, and loud, and then not there. Each takes a third of the sack off
##      her. Then she can see again, and there is something she has to sit on.
##
## THE WIKI ("Caramel", "Winter Wrap Up"; looked at 2026-12-30): "a forgetful pony, managing to lose his grass seeds for Winter Wrap Up
## more than once"; Applejack has him before the whole team for it, his ears down. (Said here by nopony: they are found.)
## SHOW: he gets behind the first chicken and drives it into the coop.
## (2026-12-22: it was three plain hens and no more. 2026-12-30: and the same Gladys every time.)

const LookHere := preload("res://world/look_here.gd")
const GLADYS := 4.4
const RUSH := 9.0
const NEED := 2
const FLEE_R := 2.4
const YARD := 13.0

var coop := Vector3.ZERO
var door := Vector3.ZERO
var toward := Vector3.BACK
var chicks: Array[Node3D] = []
var homes: Array[Vector3] = []
var penned: Array[bool] = []
var bolt: Array[float] = []
var wander: Array[Vector3] = []
var flee_speed := 2.8
var pen_r := 1.4
var ring: Node3D
var cool := 0.0
var got := 0
var _shown := 0
## Their pecking about is the same every time (a fair yard, a repeatable test).
var rng := RandomNumberGenerator.new()


## Gladys: "" not yet, drop, stare, rush, daze, in.
var gladys: Node3D
var g_state: StringName = &""
var g_t := 0.0
var g_way := Vector3.BACK
var g_run := 0.0
var g_hit := false
var g_tries := 0
var g_ins := 0
var g_met := false
var g_home := Vector3.ZERO
var stare_len := 1.5
var lock := 0.42
var stripe: Array[Decal] = []
var coop_node: Node3D

var _set_up := false


static var _last_turn := -1
var turn_kind: StringName = &"gladys"
var part_now: StringName:
	get: return &"hens" if g_state == &"" else turn_kind


func begin() -> void:
	_last_turn = next_visit(_last_turn)
	turn_kind = [&"gladys", &"seeds"][_last_turn]


## (Nothing of it goes further out than this: asking for 8 m sent him to places with 5.5, 2026-12-25.)
func arena_size() -> float:
	return 6.8


## Setup waits for the first frame: by then everything is in the tree and positions are real.
func _process_game(delta: float, dist: float) -> void:
	if not _set_up:
		_set_up = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	rng.seed = 7
	show_seconds = 7.0
	timeout = 45.0
	stare_len = by_tier(1.5, 1.25, 1.0)
	lock = by_tier(0.42, 0.36, 0.3)
	if pony != null:
		pony.set(&"scene_hold", true)
	var her: Vector3 = pony.global_position if pony != null else Vector3.ZERO
	toward = player.global_position - her
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.BACK
	var across := toward.cross(Vector3.UP)
	# The yard: open ground round the coop, the chickens never start inside a trunk.
	coop = open_spot(arena(arena_size()) - toward * 2.8, 1.8)
	door = on_ground(coop + toward * 1.6)
	_build_coop()
	ring = marker(door, Color(1.0, 0.85, 0.3))
	# One close by for his demo, three out in the yard for you.
	var spots := [door + toward * 2.6 - across * 0.4, door + toward * 4.5 - across * 3.5,
		door + toward * 5.0 + across * 1.5]
	for s: Vector3 in spots:
		var at := open_spot(s, 1.3)
		homes.append(at)
		chicks.append(_chicken(at))
		penned.append(false)
		bolt.append(0.0)
		wander.append(Vector3.ZERO)
	pony_to(_behind(0, 1.4) + _side_of(0) * 2.5, 4.0)


func demo(delta: float, st: float) -> void:
	if _shown == 0 and st >= 1.6:
		_shown = 1
		pony_to(_behind(0, 1.2), 4.0)
	elif _shown == 1 and st >= 2.4:
		_shown = 2
		pony_to(door, 2.6)
	elif _shown == 2 and penned[0]:
		_shown = 3
		pony_act(&"rear")
		say("Easy there, gals!")
		pony_to(coop + toward * 1.5 - toward.cross(Vector3.UP) * 2.2, 3.0)
	_move_chicks(delta, pony.global_position if _shown < 3 else Vector3.INF)


func start_play() -> void:
	if not penned[0]:
		_pen(0)
	LookHere.at(self, door)


func step(delta: float, _dist: float) -> void:
	cool = maxf(0.0, cool - delta)
	if g_state != &"":
		_gladys(delta)
		return
	if pony != null and not pony.call("is_dashing"):
		pony_face(player.global_position)
	_move_chicks(delta, player.global_position)
	for i in range(1, chicks.size()):
		if penned[i]:
			continue
		if flat(chicks[i].global_position, coop) > YARD:
			# Run off the farm: she flutters back home.
			chicks[i].global_position = homes[i]
			bolt[i] = 0.0
			pony_act(&"shake")
			fail()
			return


func can_act() -> bool:
	if not _set_up:
		return false
	if g_state == &"hear":
		return heard < 1.0 and cool <= 0.0
	return g_state == &"" and cool <= 0.0 and _nearest(3.5) >= 0


func act() -> void:
	if g_state == &"hear":
		_stamp()
		return
	cool = 0.5
	if player.has_method("play_once"):
		player.call("play_once", &"rear")
	sound(&"hoof_dirt", player.global_position)
	for i in chicks.size():
		if not penned[i] and flat(chicks[i].global_position, player.global_position) < 3.5:
			bolt[i] = 0.5


func reset_round() -> void:
	pass


func make_easier() -> void:
	pen_r = 2.2
	ring.scale = Vector3(2.0, 1.0, 2.0)
	flee_speed = 2.2
	lock = 0.6
	stare_len = 1.8


func act_word() -> String:
	return "Stamp" if g_state == &"hear" else "Shoo"


func count() -> String:
	return "%d/%d" % [got, NEED] if g_state == &"" else ""


func task() -> String:
	if g_state == &"":
		return "Shoo hens into the coop: E"
	if turn_kind == &"gladys":
		return "Dodge so she hits the coop"
	if g_state == &"hatch":
		return "Watch the hen"
	return "Get away from the hay!" if g_state == &"rush" else "Go behind hay, stamp with E"


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
	if phase != &"play":
		return {"to": player.global_position}
	if g_state != &"":
		return _bot_gladys(want_win)
	var i := -1
	var bd := INF
	for k in range(1, chicks.size()):
		if not penned[k]:
			var d := flat(chicks[k].global_position, player.global_position)
			if d < bd:
				bd = d
				i = k
	if i < 0:
		return {}
	var c := chicks[i].global_position
	# Wrong: herd her away from the coop, off the farm.
	var goal := door if want_win else c + _flat(c - door) * 20.0
	return _herd(c, goal)


## Drive the chicken at `c` toward `goal`: get round behind her (never through her), then
## keep stepping into the spot behind her so she runs on ahead.
func _herd(c: Vector3, goal: Vector3) -> Dictionary:
	var p := player.global_position
	var dir := _flat(c - goal)
	var ang := _flat(p - c).dot(dir)
	var d := flat(p, c)
	if ang > 0.3:
		return {"to": c + dir * 1.0, "speed": 2.6 if d < 2.6 else 5.2, "look": goal if d < 2.6 else Vector3.INF}
	var side := dir.cross(Vector3.UP)
	if side.dot(p - c) < 0.0:
		side = -side
	return {"to": c + side * 3.2 + dir * 1.2}


# --- pieces ---------------------------------------------------------------------------

static func _flat(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.01 else Vector3.FORWARD


## The spot on the far side of chicken `i` from the coop door.
func _behind(i: int, d: float) -> Vector3:
	var c := chicks[i].global_position
	return on_ground(c + _flat(c - door) * d)


func _side_of(i: int) -> Vector3:
	return _flat(chicks[i].global_position - door).cross(Vector3.UP)


func _nearest(r: float) -> int:
	for i in chicks.size():
		if not penned[i] and flat(chicks[i].global_position, player.global_position) < r:
			return i
	return -1


## Every loose chicken: scurry off from the scarer, peck about otherwise.
func _move_chicks(delta: float, scarer: Vector3) -> void:
	for i in chicks.size():
		if penned[i]:
			continue
		var c := chicks[i]
		var v := Vector3.ZERO
		if scarer != Vector3.INF and flat(c.global_position, scarer) < FLEE_R:
			v = _flat(c.global_position - scarer) * flee_speed
		if bolt[i] > 0.0:
			bolt[i] -= delta
			v = _flat(c.global_position - scarer) * 5.0 if scarer != Vector3.INF else v
		if v == Vector3.ZERO:
			if rng.randf() < delta * 0.6:
				# Potter somewhere, or stop and peck a while (her life script pecks).
				wander[i] = Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized() * 0.4
				if rng.randf() < 0.4:
					wander[i] = Vector3.ZERO
			v = wander[i]
		var p := c.global_position + v * delta
		c.global_position = on_ground(p)
		if v.length() > 0.05:
			c.look_at(c.global_position + v, Vector3.UP)
		# (Her bob, legs, wings and pecking: her own life script, critter_life.gd.)
		if flat(c.global_position, door) < pen_r:
			_pen(i)


func _pen(i: int) -> void:
	penned[i] = true
	var c := chicks[i]
	var inside := coop + Vector3(0, 0.1, 0) + toward.cross(Vector3.UP) * (float(i) - 1.5) * 0.35
	var tw := c.create_tween()
	tw.tween_property(c, "global_position", inside, 0.4)
	sound(&"pen_in", door)
	if i == 0:
		return
	got += 1
	if got >= NEED:
		g_state = &"drop"
		g_t = -0.7
	else:
		pony_act(&"hop")


## A hen (encounters/critters.gd: a modelled show hen that pecks about, and runs with her legs
## and wings going when chased; playtest 2026-12-20 G11, "literally 2 spheres and 2
## rectangles"). White, brown, white, gold.
func _chicken(at: Vector3) -> Node3D:
	var cols := [Color(0.97, 0.95, 0.9), Color(0.62, 0.34, 0.16), Color(0.97, 0.95, 0.9), Color(0.93, 0.68, 0.3)]
	var root := Critters.chicken(cols[chicks.size() % cols.size()])
	add_child(root)
	root.global_position = at
	root.scale = Vector3.ONE * 1.05
	return root


const Critters := preload("res://encounters/critters.gd")


## The hen house (modelled: critters.gd coop()), its open front toward the yard.
func _build_coop() -> void:
	var root := Critters.coop()
	coop_node = root
	add_child(root)
	root.global_position = coop
	root.basis = Basis.looking_at(-toward, Vector3.UP)


# --- Gladys ----------------------------------------------------------------------------------

func _make_gladys() -> void:
	gladys = Critters.chicken(Color(0.42, 0.24, 0.2))
	add_child(gladys)
	gladys.scale = Vector3.ONE * GLADYS
	var head := gladys.find_child("Head", true, false) as Node3D
	for s: float in [-1.0, 1.0]:
		var brow := part(&"hen_brow", head, Vector3(0.045 * s, 0.185, -0.12), 0.5)
		brow.rotation.z = 0.5 * s
	# Out in the yard, where the last hen was, with the coop in sight.
	var at := homes[2]
	var step_up := door + toward * 1.2
	var found := false
	for r: float in [6.0, 5.0, 4.0]:
		for a: float in [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9]:
			var p := on_ground(door + toward.rotated(Vector3.UP, a) * r)
			if not found and is_open(p, 1.1) and open_line(p, step_up):
				found = true
				at = p
	g_home = at
	gladys.global_position = at
	for i in 5:
		var d := ground_cue(at, Color(1.0, 0.35, 0.2), 0.7, 1.6)
		d.visible = false
		stripe.append(d)


func _gladys(delta: float) -> void:
	g_t += delta
	if g_t < 0.0:
		return
	if gladys == null:
		_make_gladys()
		# He has seen this before.
		say("Gladys ate the last farmhand." if turn_kind == &"gladys" else "I found the seeds! ...Oh no.")
		if turn_kind == &"seeds":
			_sack_on()
		pony_act(&"startle")
		# (Not right behind it: he peeks round its corner, where you can see him do it.)
		pony_to(on_ground(coop - toward * 1.4 + toward.cross(Vector3.UP) * 2.5), 6.5)
	show_mood(&"oh", 0.5)
	var at := gladys.global_position
	match g_state:
		&"meet":
			# A good look at each other.
			_look(player.global_position - at)
			gladys.rotation.z = 0.05 * sin(g_t * 22.0) * (1.0 if g_t > 0.7 else 0.0)
			if g_t > 0.7 and g_t - delta <= 0.7:
				scene_cue(&"cluck", 3.0, 0.45)
				jolt(0.15)
			if g_t > 1.5:
				_to(_next_up())
				if turn_kind == &"seeds":
					say("Shh! She can only HEAR you!")
		&"up":
			# Out by the roof, and down in the middle of the yard.
			coop_node.rotation.z = 0.1 * sin(g_t * 26.0) * maxf(0.0, 1.0 - g_t)
			gladys.global_position.y += 16.0 * delta
			if g_t > 0.6:
				coop_node.rotation.z = 0.0
				gladys.global_position = g_home
				gladys.scale = Vector3.ONE * GLADYS
				stare_len *= 0.8
				_to(&"drop")
		&"drop":
			var k := clampf(g_t / 0.55, 0.0, 1.0)
			var g := ground(at.x, at.z)
			gladys.global_position.y = g + 7.0 * (1.0 - k * k)
			_look(player.global_position - at)
			if k >= 1.0:
				jolt(0.35)
				scene_cue(&"boulder_plonk", 0.0)
				scene_cue(&"cluck", 2.0, 0.5)
				for i in 6:
					puff(on_ground(at + Vector3(cos(i * 1.05), 0, sin(i * 1.05)) * 1.2), 1.6, Color(0.8, 0.7, 0.5, 0.8), 0.4, 0.7)
				_to(_next_up() if g_met else &"meet")
				g_met = true
		&"stare":
			# Her eye on you, until just before she goes: then she has made up her mind.
			var left := stare_len - g_t
			if left > lock:
				g_way = _flat(player.global_position - at)
				_look(g_way)
			elif left + delta > lock:
				scene_cue(&"cluck", 2.0, 0.62)
			if int(g_t / 0.3) != int((g_t - delta) / 0.3):
				puff(on_ground(at - g_way * 0.5), 1.1, Color(0.75, 0.62, 0.42, 0.9), 0.6, 0.6)
				sound(&"hoof_dirt", at)
			gladys.global_position = on_ground(at) - g_way * 0.012 * sin(g_t * 40.0)
			_stripes(true, left <= lock)
			if left <= 0.0:
				g_run = 0.0
				g_hit = false
				_stripes(false, false)
				_to(&"rush")
		&"rush":
			_rush(delta)
		&"daze":
			gladys.rotation.z = 0.18 * sin(g_t * 9.0)
			if g_t > 1.1:
				gladys.rotation.z = 0.0
				g_tries += 1
				if g_tries % 3 == 0:
					# In a corner by now: up, and down in the middle of the yard again.
					gladys.global_position = g_home
					_to(&"drop")
				else:
					_to(_next_up())
		&"hear":
			_hears(delta)
		&"hatch":
			_hatch(delta)
		&"in":
			# The whole coop has her in it now.
			var shake := maxf(0.0, 1.0 - g_t / 1.2)
			coop_node.rotation.z = 0.12 * sin(g_t * 26.0) * shake
			if g_t > 0.8 and g_ins < 2:
				jolt(0.4)
				scene_cue(&"party_pop", 0.0, 0.6)
				gladys.global_position = coop + Vector3(0, 1.9, 0)
				for i in 10:
					var b := model(&"leaf", coop + Vector3(0, 2.1, 0), 2.0)
					tint(b, Color(0.7, 0.55, 0.38))
					var a := TAU * i / 10.0
					var fl := b.create_tween()
					fl.tween_property(b, "global_position", coop + Vector3(cos(a) * 1.8, 3.4, sin(a) * 1.8), 0.3).set_ease(Tween.EASE_OUT)
					fl.tween_property(b, "global_position", on_ground(coop + Vector3(cos(a) * 2.6, 0, sin(a) * 2.6)), 0.5).set_ease(Tween.EASE_IN)
					fl.tween_callback(b.queue_free)
				_to(&"up")
			elif g_t > 1.4:
				coop_node.rotation.z = 0.0
				pony_to(on_ground(door + toward * 1.0 + toward.cross(Vector3.UP) * 1.8), 4.0)
				win()


func _to(what: StringName) -> void:
	g_state = what
	g_t = 0.0


func _look(way: Vector3) -> void:
	way.y = 0.0
	if way.length() > 0.05:
		gladys.look_at(gladys.global_position + way, Vector3.UP)


## Where she is going to go, on the grass; hot when she can no longer change it.
func _stripes(on: bool, hot: bool) -> void:
	for i in stripe.size():
		stripe[i].visible = on
		if on:
			stripe[i].global_position = on_ground(gladys.global_position + g_way * (1.6 + 1.5 * i))
			stripe[i].modulate = Color(1.0, 0.3, 0.15) if hot else Color(1.0, 0.8, 0.35)


func _rush(delta: float) -> void:
	var at := gladys.global_position
	var to := on_ground(at + g_way * RUSH * delta)
	g_run += RUSH * delta
	gladys.global_position = to
	_look(g_way)
	if int(g_run / 0.8) != int((g_run - RUSH * delta) / 0.8):
		puff(to, 1.2, Color(0.8, 0.7, 0.5, 0.8), 0.3, 0.5)
	if not g_hit and flat(to, player.global_position) < 1.3:
		# Over you.
		g_hit = true
		jolt(0.35)
		scene_cue(&"rump_thud", 0.0)
		if player.has_method("stumble"):
			player.call("stumble", 1.0)
		burst(player.global_position + Vector3(0, 0.8, 0), Color(0.6, 0.4, 0.3), 10, 0.12)
		fail()
	if turn_kind == &"seeds":
		_through_hay(to)
		if g_state != &"rush":
			return
	elif flat(to, door) < 1.25 and g_way.dot(-toward) > 0.25:
		_housed()
		return
	if flat(to, coop) < 1.9:
		# The wall of it, not the door.
		scene_cue(&"bonk", 0.0)
		jolt(0.2)
		gladys.global_position = on_ground(at - g_way * 0.6)
		_to(&"daze")
		return
	# Out of puff; and never off out of the yard, nor into a trunk.
	if g_run > 9.0 or g_run > 1.5 and (flat(to, coop) > YARD - 2.0 or flat(to, door) > 3.2 and not is_open(to + g_way * 0.5, 0.4)):
		_to(&"daze")


func _housed() -> void:
	g_ins += 1
	_to(&"in")
	jolt(0.45)
	sound(&"pen_in", door)
	scene_cue(&"boulder_plonk", 0.0, 0.8)
	scene_cue(&"cluck", 0.0, 0.5)
	var tw := gladys.create_tween()
	tw.tween_property(gladys, "global_position", coop + Vector3(0, 0.05, 0) + toward * 1.0, 0.14)
	tw.parallel().tween_property(gladys, "scale", Vector3.ONE * GLADYS * 0.62, 0.14)
	tw.tween_callback(func() -> void: _look(toward))
	# (Wedged in the door of it. There is no room for anypony else: up on the roof.)
	for i in chicks.size():
		if penned[i]:
			var up := coop + Vector3(0, 2.1, 0) + toward * (0.75 - 0.7 * i)
			var ht := chicks[i].create_tween()
			ht.tween_property(chicks[i], "global_position", (chicks[i].global_position + up) * 0.5 + Vector3(0, 1.6, 0), 0.16)
			ht.tween_property(chicks[i], "global_position", up, 0.14)
	for i in 12:
		var l := model(&"leaf", door + Vector3(0, 1.0, 0), 1.6)
		tint(l, Color(0.42, 0.24, 0.2))
		var a := TAU * i / 12.0
		var fl := l.create_tween()
		fl.tween_property(l, "global_position", door + Vector3(cos(a) * 1.6, 1.4 + randf(), sin(a) * 1.6), 0.35).set_ease(Tween.EASE_OUT)
		fl.tween_property(l, "global_position", door + Vector3(cos(a) * 1.9, 0.1, sin(a) * 1.9), 1.2)
		fl.tween_callback(l.queue_free)


func hint_point() -> Vector3:
	return Vector3.INF if g_state == &"" else door


## Her coming, and her going in and out: seen from where there is room to see it.
var _yard_way := Vector3.ZERO
var _yard_at := Vector3.ZERO


func play_shot() -> Array:
	if g_state == &"" and got == 0:
		# (The hens and where they are to go, in one picture, from behind the hens.)
		if play_t > 2.8:
			return []
		var hens := (chicks[1].global_position + chicks[2].global_position) * 0.5
		if _yard_way == Vector3.ZERO:
			_yard_way = _flat(door - hens)
			_yard_at = hens
		return [on_ground(_yard_at - _yard_way * 5.2) + Vector3(0, 4.4, 0), _yard_at.lerp(door, 0.45) + Vector3(0, 0.4, 0)]
	if gladys == null:
		return []
	if g_state == &"hatch" and g_t > 0.9:
		var d := _flat(player.global_position - pony.global_position)
		return [on_ground(pony.global_position + d.rotated(Vector3.UP, 0.4) * 6.0) + Vector3(0, 1.6, 0), on_ground(pony.global_position) + Vector3(0, 1.5, 0)]
	if g_state == &"drop" and not g_met or g_state == &"meet":
		var d := _flat(player.global_position - g_home)
		return [on_ground(g_home + d.rotated(Vector3.UP, 0.35) * 5.6) + Vector3(0, 0.9, 0), on_ground(g_home) + Vector3(0, 1.5, 0)]
	if g_state == &"in" or g_state == &"up" and g_t < 0.45:
		return [on_ground(door + toward.rotated(Vector3.UP, 0.5) * 6.5) + Vector3(0, 2.0, 0), coop + Vector3(0, 1.7, 0)]
	return []


func _bot_gladys(want_win: bool) -> Dictionary:
	if turn_kind == &"seeds":
		return _bot_seeds(want_win)
	if gladys == null or g_state in [&"in", &"drop", &"meet", &"up"] or not want_win:
		return {"to": Vector3.INF}
	var at := gladys.global_position
	var p := player.global_position
	var from := _flat(at - door)
	if g_state == &"rush" or g_state == &"stare" and stare_len - g_t <= lock:
		var side := g_way.cross(Vector3.UP)
		if side.dot(p - at) < 0.0:
			side = -side
		return {"to": p + side * 2.0, "eyes": at}
	# Between her and the door; or, if she is behind the house, well out in front of it.
	var stand := door + from * 2.2 if from.dot(toward) > 0.45 else door + toward * 6.0
	return {"to": stand if flat(p, stand) > 0.4 else Vector3.INF, "eyes": at, "watch": g_state == &"stare"}


# --- the seeds -------------------------------------------------------------------------------

const HAY := 0.62
## How much of your galloping she needs to hear, seconds, and what is loud.
const LOUD := 3.4
var hays: Array[Dictionary] = []
var heard := 0.0
var heard_at := Vector3.ZERO
var torn := 0
var sack: Node3D
var _told := 0
var _was_you := Vector3.INF


func stands_back() -> float:
	return 6.0 if turn_kind == &"seeds" and g_state != &"" else 0.0


func _next_up() -> StringName:
	heard = 0.0
	return &"stare" if turn_kind == &"gladys" else &"hear"


func _sack_on() -> void:
	var head := gladys.find_child("Head", true, false) as Node3D
	sack = part(&"guest_flour", head, Vector3(0, 0.36, -0.06), 0.52)
	sack.rotation = Vector3(PI + 0.12, 0, 0)
	for i in 3:
		var a: float = [0.95, -0.95, 0.0][i]
		var at := on_ground(door + toward.rotated(Vector3.UP, a) * [5.2, 5.2, 7.6][i])
		at = open_spot(at, 1.2, 2.5)
		if flat(at, g_home) < 2.4:
			at = open_spot(at + _flat(at - g_home) * 2.4, 1.2, 1.5)
		var n := model(&"ursa_hay", at, 0.05, toward.rotated(Vector3.UP, i * 1.3))
		n.create_tween().tween_property(n, "scale", Vector3.ONE * HAY, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		puff(at + Vector3(0, 0.5, 0), 2.0, Color(0.95, 0.85, 0.5, 0.9), 0.4, 0.6)
		hays.append({"n": n, "at": at, "cue": ground_cue(at, Color(1.0, 0.85, 0.3), 1.35, 1.6)})


## A stamp she hears wherever she is.
func _stamp() -> void:
	cool = 0.8
	if player.has_method("play_once"):
		player.call("play_once", &"rear")
	sound(&"hoof_wood", player.global_position)
	scene_cue(&"bonk", -10.0, 0.7)
	jolt(0.06)
	puff(player.global_position + Vector3(0, 0.1, 0), 1.6, Color(0.85, 0.75, 0.55, 0.9), 0.2, 0.4)
	heard = 1.0
	heard_at = player.global_position


## Head up, this way and that; and round to the last thing she heard.
func _hears(delta: float) -> void:
	var at := gladys.global_position
	var you := player.global_position
	var v := flat(you, _was_you) / maxf(delta, 0.001) if _was_you != Vector3.INF else 0.0
	_was_you = you
	if heard < 1.0:
		if v > LOUD:
			heard = minf(1.0, heard + delta / by_tier(1.9, 1.5, 1.2) * (0.6 if eased else 1.0))
			heard_at = you
			if int(t / 0.28) != int((t - delta) / 0.28):
				var s := glow_sprite(&"ring", you + Vector3(0, 0.25, 0), 0.6, Color(1.0, 0.85, 0.5, 0.9))
				var tw := s.create_tween()
				tw.tween_property(s, "scale", s.scale * 2.6, 0.35)
				tw.parallel().tween_property(s, "modulate:a", 0.0, 0.35)
				tw.tween_callback(s.queue_free)
		else:
			heard = maxf(0.0, heard - delta * 0.35)
		var to := _flat(heard_at - at) if heard > 0.1 else g_way.rotated(Vector3.UP, 0.7 * sin(g_t * 1.6))
		g_way = g_way.slerp(to, 1.0 - exp(-(2.0 + 5.0 * heard) * delta)).normalized()
		_look(g_way)
		gladys.rotation.z = 0.12 * sin(g_t * 4.0)
		_stripes(heard > 0.15, false)
		if heard >= 1.0:
			scene_cue(&"cluck", 2.0, 0.62)
		g_run = 0.0
		if heard < 1.0:
			return
	# THERE. And nothing changes her mind now.
	g_run += delta
	g_way = _flat(heard_at - at)
	_look(g_way)
	gladys.rotation.z = 0.0
	gladys.global_position = on_ground(at) - g_way * 0.012 * sin(g_t * 40.0)
	_stripes(true, true)
	if g_run > lock + 0.35:
		g_run = 0.0
		g_hit = false
		heard = 0.0
		_stripes(false, false)
		_to(&"rush")


func _through_hay(at: Vector3) -> void:
	for q in hays:
		if q.n == null or flat(at, q.at) > 1.5:
			continue
		(q.n as Node3D).queue_free()
		(q.cue as Node3D).queue_free()
		q.n = null
		torn += 1
		jolt(0.35)
		scene_cue(&"cc_poomf", 0.0)
		sound(StringName("dig_gem_%d" % (torn * 3 - 1)), q.at)
		for i in 16:
			var l := model(&"leaf", (q.at as Vector3) + Vector3(0, 0.9, 0), 1.6)
			tint(l, Color(0.95, 0.8, 0.38) if i % 4 != 0 else Color(0.6, 0.85, 0.4))
			var a := TAU * i / 16.0
			var far := randf_range(1.4, 2.8)
			var fl := l.create_tween()
			fl.tween_property(l, "global_position", (q.at as Vector3) + Vector3(cos(a) * far, 2.0 + randf(), sin(a) * far), 0.3).set_ease(Tween.EASE_OUT)
			fl.tween_property(l, "global_position", on_ground((q.at as Vector3) + Vector3(cos(a), 0, sin(a)) * far * 1.4) + Vector3(0, 0.05, 0), 0.9)
			fl.tween_callback(l.queue_free)
		sack.scale = Vector3(1, 1.0 - 0.27 * torn, 1) * 0.52
		sack.position.y += 0.05
		if torn < 3:
			say(["", "That's my seed! Some of it!", "One more! She's cross now!"][torn])
			lock = maxf(0.2, lock * 0.85)
		else:
			sack.visible = false
			_to(&"hatch")
			gladys.global_position = on_ground(at)
		return


## The light comes back to Gladys. She looks at you; she looks at him. One of you is hers.
func _hatch(_delta: float) -> void:
	var him := misses < 2
	var at := gladys.global_position
	match _told:
		0:
			_look(player.global_position - at)
			gladys.rotation.z = 0.0
			if g_t > 0.1 and not pony.call("is_dashing"):
				pony_to(on_ground(door + toward * 3.4), 6.0)
			if g_t > 1.3:
				_told = 1
				scene_cue(&"cluck", 2.0, 0.9)
				pony_face(at)
				say("Is she... looking at ME?" if him else "She won't... will she?")
		1:
			_look(pony.global_position - at)
			if g_t > 2.3 and not pony.call("is_dashing") or g_t > 4.0:
				_told = 2
				g_t = 10.0
				g_home = at
		2:
			# Up, and down, very gently. She has never been so happy.
			var k := clampf((g_t - 10.0) / 0.8, 0.0, 1.0)
			var on := pony.global_position + Vector3(0, 0.62, 0)
			gladys.global_position = g_home.lerp(on, k) + Vector3(0, sin(k * PI) * 2.6, 0)
			_look(player.global_position - gladys.global_position)
			if k >= 1.0:
				_told = 3
				pony_act(&"cower")
				pony.set(&"scene_pose", &"lie")
				show_mood(&"deadpan", 4.0)
				scene_cue(&"cc_poomf", -2.0, 0.8)
				jolt(0.25)
				for i in 8:
					puff(pony.global_position + Vector3(cos(i * 0.8), 0.3, sin(i * 0.8)), 1.3, Color(0.85, 0.7, 0.55, 0.8), 0.3, 0.6)
		3:
			gladys.global_position = pony.global_position + Vector3(0, 0.62 + 0.03 * sin(t * 3.0), 0)
			_look(player.global_position - gladys.global_position)
			gladys.scale = Vector3(1.06, 0.94, 1.06) * GLADYS
			if g_t > 11.6:
				_told = 4
				hearts(2)
				scene_cue(&"cluck", -2.0, 1.1)
				say("I've been lost. By a hen." if him else "...It's quite warm, really.")
		4:
			gladys.global_position = pony.global_position + Vector3(0, 0.62 + 0.03 * sin(t * 3.0), 0)
			if g_t > 13.4:
				_told = 5
				# (Off him, for the goodbye. She does not go far.)
				pony.set(&"scene_pose", &"")
				gladys.scale = Vector3.ONE * GLADYS
				var to := on_ground(pony.global_position + _flat(coop - pony.global_position).rotated(Vector3.UP, 0.9) * 2.6)
				gladys.create_tween().tween_property(gladys, "global_position", to, 0.35)
				win()


func _bot_seeds(want_win: bool) -> Dictionary:
	if gladys == null or not want_win or g_state in [&"drop", &"meet", &"hatch"]:
		return {"to": Vector3.INF, "act": not want_win and can_act()}
	var at := gladys.global_position
	var p := player.global_position
	if g_state != &"hear" or heard >= 1.0:
		var side := g_way.cross(Vector3.UP)
		if side.dot(p - at) < 0.0:
			side = -side
		return {"to": p + side * 2.4 if absf(side.dot(p - at)) < 2.2 else Vector3.INF, "eyes": at}
	var best := Vector3.INF
	for q in hays:
		if q.n != null and (best == Vector3.INF or flat(q.at, p) < flat(best, p)):
			best = q.at
	if best == Vector3.INF:
		return {}
	var stand := best + _flat(best - at) * 2.3
	return {"to": stand if flat(p, stand) > 0.5 else Vector3.INF, "speed": 3.0 if flat(p, stand) < 4.0 else 6.0, "act": flat(p, stand) < 0.6 and can_act(), "eyes": at}
