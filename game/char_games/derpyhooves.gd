extends "res://char_games/char_game.gd"
## DERPY HOOVES: HER ROUND, AND HER HELP. The mail is coming down out of the sky, and so is everything else that was on the cart.
## 1. CATCH AND SORT: a gold ring on the grass is a letter, a red one is a barrel. What you catch stands in her bag on your back,
##    and each has its mark: apple, balloon, diamond. Three boxes with the same marks: run by one and its letters fly in.
##    Get flattened and the whole bag goes up in the air and comes down again (soft fail). So: one more, or bring in what you have?
## 2. Half of it in, and she helps (turn_kind): on top of a black THUNDERCLOUD that comes after you, hopping, and each hop is a
##    bolt where its ring fills (one finds a letter box, which gives back what was in it); or behind a PARCEL she can not see
##    past, straight at you, until she finds the letter box with it.
## 3. All in, three flags up. What a good job. And the boxes begin to shake.
##    She just doesn't know what went wrong. It rains letters: no sorting now, run!
## 4. ONE MORE: a shadow over half the meadow, and a whistle, for a long time. A muffin. She comes up through the top of it.
## By chance: what the help is, which box stands where, whose letters come, what lands on you.
## No button: running.
##
## THE SHOW ("The Last Roundup", mlp.fandom.com/wiki/The_Last_Roundup/Gallery, looked at 2026-12-25; the site laid a dark
## question over the pictures, so shapes more than colors): a round black heap of a cloud with her standing on it, all fours, happy;
## white lightning out from under her on every side; the town hall smoking; the post she backs into, and the hole in the boards with
## only her tail out of it; and "I just don't know what went wrong". From her own gallery's captions (S9E5, "The Point of No
## Return"): the parcel too big to see past, the lamp post, the parcel put right side up, "really heavy delivery today"; the
## avalanche of packages at the post office. And the muffin.
## (Before 2026-12-25: letters under gold rings and barrels under red ones till she had eight. That is part 1 and stays.)

const LookHere := preload("res://world/look_here.gd")
const SmashScript := preload("res://world/smash.gd")
const FlightScript := preload("res://actors/pony/pony_flight.gd")
const HIGH := 11.0
const CATCH := 1.35
const FLAT_R := 0.85
## A letter hangs over the grass this long before it is lost.
const LATE_BY := 0.3
## The run from one letter to the next is allowed this much over a straight one.
const SPARE := 1.15
const GOLD := Color(1.0, 0.82, 0.25)
const HEAVY: Array[StringName] = [&"flower_tub", &"barrel", &"present", &"crate"]
const LETTERS: Array[StringName] = [&"pm_let_a", &"pm_let_b", &"pm_let_c"]
const BOXES: Array[StringName] = [&"pm_box_a", &"pm_box_b", &"pm_box_c"]
const MARKS: Array[Color] = [Color(0.45, 0.85, 0.3), Color(1.0, 0.56, 0.75), Color(0.35, 0.62, 1.0)]
const TIP := 2.0
const CLOUD_Y := 2.75
const CLOUD_Z := 1.45
const DUST := Color(0.7, 0.65, 0.52)
const DARK := Color(0.2, 0.2, 0.27)

static var _last_turn := -1

var turn_kind: StringName = &"cloud"
## round, cloud, parcel, proud, rain, muffin
var st: StringName = &"round"
var st_t := 0.0
var c := Vector3.ZERO
var out := Vector3.FORWARD
var side := Vector3.RIGHT
var stand := Vector3.ZERO
## Brought in, and how many of them.
var got := 0
var need := 8
## In the last rain.
var caught := 0
var rain_need := 10
var fall := 2.7
## {"n", "at", "door", "flag", "has", "no": till it may refuse again}
var boxes: Array[Dictionary] = []
## {"node", "cue", "land", "from", "t", "fall", "which": -1 for a heavy one, "spin"}
var drops: Array[Dictionary] = []
## In the bag: {"n", "which", "from", "t"}
var mine: Array[Dictionary] = []
var bag: Node3D
var wearer: Node3D
var cloud: Node3D
var bolt: Node3D
var parcel: Node3D
var shade: Decal
var muffin: Node3D
var smash: SmashScript
var next_t := 0.5
var wave := 0
var stun := 0.0
var _todo: Array[Callable] = []
var _built := false
var _turned := false
var _step := 0
var _at_t := 0.0
var _demo := 0
var _hops := 0
var _hop_t := 0.0
var _strikes: Array[Dictionary] = []
var _tip_t := 0.0
var _rain_n := 0
var _big := {}
var _flight: SkeletonModifier3D
var _hers: Node3D
var _hers_y := 0.0
var _shot: Array = []
var _shot_until := 0.0
var _was_layer := -1
var _seed := RandomNumberGenerator.new()


func begin() -> void:
	timeout = 75.0
	show_seconds = 6.6
	need = by_tier(6, 8, 9)
	rain_need = by_tier(8, 10, 12)
	fall = by_tier(2.6, 2.25, 1.95)
	_seed.seed = randi()
	var turn := _seed.randi() % 2 if _last_turn < 0 else 1 - _last_turn
	_last_turn = turn
	turn_kind = &"cloud" if turn == 0 else &"parcel"


func arena_size() -> float:
	return 6.5


## (All round you: seen from further back.)
func stands_back() -> float:
	return 7.5


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_lay_out()
	elif not _todo.is_empty():
		(_todo.pop_front() as Callable).call()
	super(delta, show_dist(dist) if _todo.is_empty() else INF)
	_carry(delta)
	_up_there()


func outro_step(delta: float) -> void:
	super(delta)
	_carry(delta)
	_up_there()


func _lay_out() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
		_hers = pony.get(&"visuals") as Node3D
	c = arena(arena_size())
	out = ((player.global_position - c) * Vector3(1, 0, 1)).normalized()
	if out.length() < 0.5:
		out = Vector3.BACK
	side = out.cross(Vector3.UP)
	# (Out of your way.)
	stand = open_spot(c - out * 4.1 + side * 1.8, 0.8, 3.0)
	pony_to(stand, 5.0)
	_todo = [_put_bag]
	# Along the back of it, or one at each hand; and which is which.
	var sets: Array = [
		[-out * 5.2 - side * 3.4, -out * 6.0, -out * 5.2 + side * 3.4],
		[-side * 5.8 - out * 1.2, -out * 5.8, side * 5.8 - out * 1.2],
		[-side * 5.6 + out * 0.6, -out * 5.6 - side * 1.6, -out * 4.6 + side * 3.8]]
	var places: Array = sets[_seed.randi() % 3]
	var order := [0, 1, 2]
	for i: int in [2, 1]:
		var j: int = _seed.randi() % (i + 1)
		var was: int = order[i]
		order[i] = order[j]
		order[j] = was
	boxes = [{}, {}, {}]
	for i in 3:
		_todo.append(_put_box.bind(int(order[i]), c + (places[i] as Vector3)))
	_todo.append(_put_smash)
	_todo.append(func() -> void: smash.kind(&"letter", &"letter", Color.WHITE, 60))
	_todo.append(func() -> void: smash.kind(&"chip", &"imp_bit_chunk", Color(0.75, 0.55, 0.35), 30))
	_todo.append(func() -> void: smash.kind(&"crumb", &"imp_bit_chunk", Color(0.93, 0.66, 0.3), 48))
	_todo.append(_put_sky)


func _put_bag() -> void:
	bag = model(&"pm_bag", pony.global_position + Vector3(0, BACK, 0))
	wearer = pony


func _put_box(which: int, at: Vector3) -> void:
	at = open_spot(at, 0.8, 3.0)
	var n := model(BOXES[which], at, 1.15, c - at)
	solid(n, 0.5)
	var flag := n.find_child("Flag", true, false) as Node3D
	flag.rotation.x = -PI * 0.5
	boxes[which] = {"n": n, "at": at, "door": n.find_child("Door", true, false), "flag": flag, "has": 0, "no": 0.0}


func _put_smash() -> void:
	smash = SmashScript.new()
	add_child(smash)
	smash.setup(ground)


func _put_sky() -> void:
	cloud = model(&"raincloud", c + Vector3(0, CLOUD_Y, 0), CLOUD_Z)
	tint(cloud, DARK)
	cloud.visible = false
	bolt = model(&"pm_bolt", c, 0.85)
	tint(bolt, Color(1.0, 0.9, 0.4), 1.6)
	bolt.visible = false
	shade = ground_paint(c, Color(0.1, 0.1, 0.2, 0.55), 1.7)
	shade.visible = false


func _exit_tree() -> void:
	_come_down()
	# (Left while she was up on her cloud, she stood in the grass with her wings out for good. 2026-12-31.)
	if is_instance_valid(_flight) and _flight.is_inside_tree() and is_instance_valid(_hers):
		_flight.call(&"land", 0.3)
	super()


# --- in the air -------------------------------------------------------------------------------------

func _throw(land: Vector3, which: int, secs: float, from := Vector3.INF) -> void:
	land = on_ground(land)
	var letter := which >= 0
	var id: StringName = LETTERS[which] if letter else HEAVY[randi() % HEAVY.size()]
	if from == Vector3.INF:
		from = land + Vector3(randf_range(-2.0, 2.0), HIGH, randf_range(-2.0, 2.0))
	var n := model(id, from, 1.25 if letter else 1.0)
	if id == &"present":
		tint(n, Color(1.0, 0.55, 0.78))
	# (As wide as it counts: inside the gold you have it, inside the red it has you.)
	var q := drop_cue(land, letter, (_reach() if letter else FLAT_R) / 0.9)
	drops.append({"node": n, "cue": q, "land": land, "from": from, "t": 0.0, "fall": secs, "which": which,
		"spin": Vector3(randf_range(1.0, 3.0), randf_range(-2.0, 2.0), 0)})
	if letter:
		scene_cue(&"letters_flutter", -8.0)
	else:
		scene_cue(&"fall_whistle", -9.0, randf_range(0.9, 1.1))


## Everything in the air, a frame further down. `under`: who may catch it, or be under it.
func _fall(delta: float, under: Node3D) -> void:
	for d: Dictionary in drops.duplicate():
		if not drops.has(d):
			continue
		var letter: bool = d.which >= 0
		# (Seeing stars, you can not go for a letter: they flutter up there till you can.)
		d.t += delta * (0.25 if letter and stun > 0.0 else 1.0)
		var u := clampf(d.t / d.fall, 0.0, 1.0)
		var n: Node3D = d.node
		var land: Vector3 = d.land
		drop_fill(d.cue, u)
		if letter:
			n.global_position = (d.from as Vector3).lerp(land + Vector3(0, 1.3, 0), u) + Vector3(sin(u * 11.0) * 0.8 * (1.0 - u), 0, 0)
			# (Its mark to the lens, always, flapping. Turned to you, it was a thin line in any picture not taken from where you stand.)
			var cam := get_viewport().get_camera_3d()
			var to := (cam.global_position if cam != null else player.global_position) - n.global_position
			n.rotation = Vector3(sin(d.t * 5.0) * 0.3, atan2(to.x, to.z) + sin(d.t * 3.1) * 0.35, sin(d.t * 8.0) * 0.4)
			var near := flat(under.global_position, land) <= _reach()
			# In the rain what is over your head is yours a little early.
			if st == &"rain" and u > 0.72 and near:
				u = 1.0
		else:
			# Hangs up there, and then it does not.
			n.global_position = (d.from as Vector3).lerp(land, u * u)
			n.rotation = (d.spin as Vector3) * (1.0 - u) * 2.0
		if u < 1.0:
			continue
		if letter and phase == &"play" and d.t < float(d.fall) + LATE_BY and flat(under.global_position, land) > _reach():
			continue
		drops.erase(d)
		(d.cue as Node3D).queue_free()
		var here := flat(under.global_position, land)
		if letter:
			_letter_down(n, land, int(d.which), here <= _reach(), under)
		else:
			_thud(n, land, here <= FLAT_R, under)
		if done:
			return


func _reach() -> float:
	return CATCH * (1.35 if eased else 1.0)


func _letter_down(n: Node3D, land: Vector3, which: int, got_it: bool, under: Node3D) -> void:
	if not got_it:
		# Face down in the grass.
		n.global_position = land + Vector3(0, 0.08, 0)
		n.rotation = Vector3(-PI * 0.5, randf() * TAU, 0)
		var tw := n.create_tween()
		tw.tween_interval(1.2)
		tw.tween_property(n, "scale", Vector3.ONE * 0.02, 0.3)
		tw.tween_callback(n.queue_free)
		if phase == &"play" and st == &"round":
			if misses < 2:
				say("Letter down!")
			fail()
		return
	burst(under.global_position + Vector3(0, 1.5, 0), MARKS[which], 9, 0.05)
	sound(&"forage_pick", land)
	if st == &"rain":
		# Straight home, every one.
		_post(n, which)
		caught += 1
		return
	mine.append({"n": n, "which": which, "from": n.global_position, "t": 0.0})


func _thud(n: Node3D, land: Vector3, on_somepony: bool, under: Node3D) -> void:
	n.global_position = land + Vector3(0, 0.4 if n.get_meta(&"prop") == &"crate" else 0.0, 0)
	n.rotation = Vector3.ZERO
	smash.dust(land + Vector3(0, 0.2, 0), 0.32, DUST)
	smash.burst(&"chip", land + Vector3(0, 0.2, 0), 4, Vector3(0, 2.4, 0), 1.6, 0.4, 0.3)
	scene_cue(&"rump_thud", -4.0, randf_range(0.8, 1.0))
	jolt(0.3 if on_somepony else 0.12)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(1.25, 0.65, 1.25), 0.06)
	tw.tween_property(n, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.5)
	tw.tween_property(n, "scale", Vector3.ONE * 0.02, 0.25)
	tw.tween_callback(n.queue_free)
	if phase != &"play":
		return
	if on_somepony:
		_knocked(under)


## Flattened, zapped or walked into: stars, and the bag goes up.
func _knocked(under: Node3D) -> void:
	if stun > 0.0:
		return
	scene_cue(&"bonk", -2.0)
	if under.has_method("play_once"):
		under.call("play_once", &"startle")
	_stars_round(under)
	stun = 0.9
	var at := player.global_position + Vector3(0, 1.6, 0)
	if not mine.is_empty():
		scene_cue(&"letters_burst", -3.0)
		var a0 := randf() * TAU
		for i in mine.size():
			var g := mine[i]
			(g.n as Node3D).queue_free()
			var a := a0 + TAU * i / mine.size()
			var to := _near_c(player.global_position + Vector3(sin(a), 0, cos(a)) * randf_range(2.0, 3.2))
			_throw(to, int(g.which), 2.4 + 0.85 * i, at)
		mine.clear()
	if misses < 2:
		say("My bad!")
	fail()


func _near_c(p: Vector3) -> Vector3:
	var d := (p - c) * Vector3(1, 0, 1)
	p = c + d.limit_length(5.4)
	for b in boxes:
		if flat(p, b.at) < 1.5:
			p = b.at + ((c - (b.at as Vector3)) * Vector3(1, 0, 1)).normalized() * 1.7
	return open_spot(p, 0.6, 2.0)


## Seeing stars.
func _stars_round(who: Node3D, up := 0.0) -> void:
	for i in 5:
		var s := glow_sprite(&"star", who.global_position + Vector3(0, 1.9 + up, 0), 0.34, GOLD)
		var tw := s.create_tween()
		tw.tween_method(func(k: float) -> void:
			var a := TAU * (i / 5.0 + k)
			if is_instance_valid(who):
				s.global_position = who.global_position + Vector3(cos(a) * 0.55, 1.95 + up, sin(a) * 0.55), 0.0, 1.5, 1.4)
		tw.tween_callback(s.queue_free)


func _clear() -> void:
	for d in drops:
		(d.node as Node3D).queue_free()
		(d.cue as Node3D).queue_free()
	drops.clear()


# --- the bag and the boxes ---------------------------------------------------------------------------

func _carry(delta: float) -> void:
	if bag == null or wearer == null or not is_instance_valid(wearer):
		return
	bag.visible = wearer != player or _shot_fade < 0.5
	var f := way_of(wearer)
	var v := wearer.get(&"visuals") as Node3D
	var up := v.position.y if v != null else 0.0
	bag.global_position = wearer.global_position + f * -0.1 + Vector3(0, BACK - 0.02 + up, 0)
	bag.rotation.y = atan2(f.x, f.z)
	# They stand up out of it in a fan, marks to the back of you, where you see them.
	var s := f.cross(Vector3.UP)
	for i in mine.size():
		var g := mine[i]
		g.t = float(g.t) + delta
		var n: Node3D = g.n
		var k := i - (mine.size() - 1) * 0.5
		var want := bag.global_position + s * k * 0.44 - f * (0.1 + 0.02 * i) + Vector3(0, 0.78 - absf(k) * 0.09 + 0.03 * sin(t * 9.0 + i) * minf(player_speed() * 0.2, 1.0), 0)
		var u := clampf(float(g.t) / 0.35, 0.0, 1.0)
		n.global_position = (g.from as Vector3).lerp(want, u) + Vector3(0, 3.0 * u * (1.0 - u), 0)
		n.scale = Vector3.ONE * lerpf(1.25, 0.72, u)
		n.rotation = Vector3(0, atan2(-f.x, -f.z), -k * 0.2)
		n.visible = bag.visible


## Its own letters go in as you run by; one that has nothing for it shakes its head.
func _deliver(delta: float) -> void:
	_tip_t -= delta
	for which in 3:
		var b := boxes[which]
		b.no = float(b.no) - delta
		if flat(player.global_position, b.at) > TIP or mine.is_empty() or _tip_t > 0.0:
			continue
		var at := -1
		for i in mine.size():
			if int(mine[i].which) == which:
				at = i
				break
		if at >= 0:
			_tip_t = 0.16
			var g: Dictionary = mine[at]
			mine.remove_at(at)
			got += 1
			_post(g.n, which)
			b.no = 1.5
		elif float(b.no) <= 0.0:
			b.no = 2.0
			sound(&"ui_denied", b.at)
			var n: Node3D = b.n
			var tw := n.create_tween()
			for a: float in [0.35, -0.35, 0.25, -0.2, 0.0]:
				tw.tween_property(n, "rotation:y", atan2((c - (b.at as Vector3)).x, (c - (b.at as Vector3)).z) + a, 0.07)


## Up, over, and in at the door.
func _post(n: Node3D, which: int) -> void:
	var b := boxes[which]
	var door: Node3D = b.door
	var box: Node3D = b.n
	var from := n.global_position
	var face := box.global_basis.z.normalized()
	var mouth := (b.at as Vector3) + face * 0.5 + Vector3(0, 1.48, 0)
	b.has = int(b.has) + 1
	var secs := clampf(from.distance_to(mouth) * 0.07, 0.34, 0.7)
	var tw := n.create_tween()
	tw.tween_method(func(k: float) -> void:
		n.global_position = from.lerp(mouth, k) + Vector3(0, 5.0 * k * (1.0 - k), 0)
		n.scale = Vector3.ONE * lerpf(0.8, 0.45, k)
		n.rotation = Vector3(0, atan2(face.x, face.z) + (1.0 - k) * 6.0, 0), 0.0, 1.0, secs)
	tw.tween_callback(func() -> void:
		n.queue_free()
		sound(&"mail_arrive", mouth)
		burst(mouth, MARKS[which], 5, 0.0)
		(b.flag as Node3D).rotation.x = 0.0
		var t2 := box.create_tween()
		t2.tween_property(box, "scale", Vector3(1.3, 1.02, 1.3), 0.07)
		t2.tween_property(box, "scale", Vector3.ONE * 1.15, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))
	var t3 := door.create_tween()
	t3.tween_property(door, "rotation:x", 1.9, 0.12)
	t3.tween_interval(secs + 0.05)
	t3.tween_property(door, "rotation:x", 0.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- show -----------------------------------------------------------------------------------------------

func demo_focus() -> Vector3:
	if not _todo.is_empty() or boxes.size() < 3 or (boxes[0] as Dictionary).is_empty():
		return Vector3.INF
	return pony.global_position.lerp(boxes[_demo_box()].at, 0.35) + Vector3(0, 1.5, 0)


## (The one nearest her.)
func _demo_box() -> int:
	var best := 0
	for i in 3:
		if flat(boxes[i].at, stand) < flat(boxes[best].at, stand):
			best = i
	return best


## One on her nose, and home with it, to the box with the same mark. She does not notice the barrel.
func demo(delta: float, s: float) -> void:
	if not _todo.is_empty() or boxes[0].is_empty():
		return
	var b := boxes[_demo_box()]
	if _demo == 0 and s >= 0.4:
		_demo = 1
		say("Oops! My deliveries!")
		scene_cue(&"letters_burst", -4.0)
		_throw(pony.global_position, _demo_box(), 1.5)
	elif _demo == 1 and not mine.is_empty():
		_demo = 2
		_at_t = s
		pony_act(&"hop")
	elif _demo == 2 and s > _at_t + 0.5:
		_demo = 3
		_at_t = s
		_throw(pony.global_position, -1, 1.15)
		pony_to(on_ground((b.at as Vector3) + ((pony.global_position - (b.at as Vector3)) * Vector3(1, 0, 1)).normalized() * 1.5), 4.2)
	elif _demo == 3 and (flat(pony.global_position, b.at) < 1.9 or s > _at_t + 1.8):
		_demo = 4
		_at_t = s
		var g: Dictionary = mine.pop_back() if not mine.is_empty() else {}
		if not g.is_empty():
			_post(g.n, _demo_box())
	elif _demo == 4 and s > _at_t + 1.0:
		_demo = 5
		_toss()
	_fall(delta, pony)


## The bag, over to you.
func _toss() -> void:
	if wearer == player or wearer == null:
		return
	pony_face(player.global_position)
	pony_act(&"hop")
	wearer = null
	var from := bag.global_position
	var tw := bag.create_tween()
	tw.tween_method(func(k: float) -> void:
		var to := player.global_position + Vector3(0, BACK, 0)
		bag.global_position = from.lerp(to, k) + Vector3(0, 5.0 * k * (1.0 - k), 0)
		bag.rotation.y = k * TAU, 0.0, 1.0, 0.6)
	tw.tween_callback(func() -> void:
		wearer = player
		sound(&"gate_latch", player.global_position))


# --- play ----------------------------------------------------------------------------------------------

func start_play() -> void:
	# (The first one is in the air as your turn begins, and in the picture.)
	next_t = 0.0
	for g in mine:
		(g.n as Node).queue_free()
	mine.clear()
	if wearer == pony:
		_toss()
	pony_to(stand, 3.0)
	LookHere.at(self, c)


func _go(to: StringName) -> void:
	st = to
	st_t = 0.0
	_step = 0
	_at_t = 0.0


func _look(at: Vector3, to: Vector3, secs: float) -> void:
	_shot = [at, to]
	_shot_until = t + secs


func play_shot() -> Array:
	if t < _shot_until:
		return _shot
	if st == &"round" and wave <= 1 and got == 0:
		if drops.is_empty() and not has_meta(&"look_a"):
			return []
		return LookHere.wide(self, player.global_position, (drops[0].land as Vector3) + Vector3(0, 1.6, 0) if not drops.is_empty() else c, 3.2)
	return []


func can_ask() -> bool:
	return t >= _shot_until and st == &"round" and super()


func step(delta: float, _dist: float) -> void:
	st_t += delta
	stun = maxf(0.0, stun - delta)
	_fall(delta, player)
	_deliver(delta)
	if done:
		return
	match st:
		&"round":
			_round(delta)
		&"cloud":
			_on_a_cloud(delta)
			_mail(delta, 1)
		&"parcel":
			_behind_a_parcel(delta)
			_mail(delta, 1)
		&"proud":
			_proud()
		&"rain":
			_rain(delta)
		&"muffin":
			_muffin(delta)
	if st in [&"round", &"rain"] and not pony.call("is_dashing"):
		pony_face(drops[0].land if not drops.is_empty() else player.global_position)


## Letters of this part still to be brought in, less what is on its way.
func _wanted() -> int:
	var goal := need if _turned else int(ceil(need * 0.5))
	var n := goal - got - mine.size()
	for d in drops:
		n -= 1 if d.which >= 0 else 0
	return n


func _round(delta: float) -> void:
	if got >= int(ceil(need * 0.5)) and not _turned and drops.is_empty():
		_turned = true
		_go(turn_kind)
		return
	if got >= need and drops.is_empty() and mine.is_empty():
		_go(&"proud")
		return
	_mail(delta, 2 if got >= 2 and not eased else 1)


## One letter in the air at a time (two late on), and what else there is.
func _mail(delta: float, most: int) -> void:
	next_t -= delta
	var letters := drops.filter(func(d: Dictionary) -> bool: return d.which >= 0).size()
	if next_t > 0.0 or letters >= most or _wanted() <= 0 or t < _shot_until or flat(player.global_position, c) > 13.0:
		return
	next_t = 1.1
	wave += 1
	var at := _spot(player.global_position, 3.0, 5.2)
	# (Time to look round for it and to get there: the first one comes down in the middle, and you may be ten metres off.)
	var secs := fall * (1.3 if eased else 1.0) + 0.7 * turn_secs(at)
	secs = maxf(secs, (flat(player.global_position, at) - CATCH) / 5.2 + 1.2)
	if wave == 1:
		secs += 1.2
	# Two in the air can both be had: the second is down a short run from the first, and that much after it.
	for d: Dictionary in drops:
		if d.which >= 0:
			at = _spot(d.land, 2.6, 4.2)
			secs = maxf(secs, float(d.fall) - float(d.t) + maxf(0.0, flat(at, d.land) - CATCH) / 5.2 + by_tier(SPARE + 0.2, SPARE, SPARE - 0.25) + 0.5 * turn_secs(at))
	# (The first from no higher than the picture is: strangers saw a ring and no letter. It is as long on its way.)
	_throw(at, _whose(), secs, on_ground(at) + Vector3(0.6, 4.6, 0.6) if wave == 1 else Vector3.INF)
	if st != &"round":
		return
	# And what else: first where you stand, then in your way as well.
	if wave >= 2 and not eased:
		_drop_heavy(player.global_position, fall * 0.72)
	if wave >= 5:
		_drop_heavy(at + (player.global_position - at).normalized().rotated(Vector3.UP, randf_range(-0.6, 0.6)) * 2.6, fall * 0.8)


## Never the same box three times running.
var _whose_was := [-1, -1]
func _whose() -> int:
	var w := _seed.randi() % 3
	if w == _whose_was[0] and w == _whose_was[1]:
		w = (w + 1 + _seed.randi() % 2) % 3
	_whose_was = [_whose_was[1], w]
	return w


## NEVER ON TOP OF A LETTER THAT IS JUST COMING DOWN: it takes that much longer, and lands when you have it and can be off.
func _drop_heavy(land: Vector3, secs: float) -> void:
	for d: Dictionary in drops:
		var left := float(d.fall) - float(d.t)
		if d.which >= 0 and flat(d.land, land) < CATCH + FLAT_R and absf(left - secs) < 0.9:
			secs = left + 0.9
	_throw(land, -1, secs)


func _spot(p: Vector3, near: float, far: float) -> Vector3:
	# Where you are looking: the first two right in front, later on well out to the sides too, and only from the
	# seventh behind you (you can not run for what comes down where you are not looking).
	var see := look_dir()
	var wide := 0.35 if wave <= 2 else (1.3 if wave <= 6 else PI)
	var a := atan2(see.x, see.z) + randf_range(-wide, wide)
	for k in 14:
		var turn := 0.45 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0)
		var q := p + Vector3(sin(a + turn), 0, cos(a + turn)) * randf_range(near, far)
		if flat(q, c) < 5.6 and flat(q, pony.global_position) > 1.6 and boxes.all(func(b: Dictionary) -> bool: return flat(q, b.at) > 1.6) \
				and is_open(q, 0.8) and open_line(p, q):
			return on_ground(q)
	return open_spot(c, 0.8, 4.0)


# --- she helps: the thundercloud ---------------------------------------------------------------------------

## Off the ground, on whatever she is on: her shape is up there, she herself stands under it and is in nobody's way.
func _lift(y: float) -> void:
	_hers_y = y
	if _was_layer < 0 and pony is CollisionObject3D:
		_was_layer = (pony as CollisionObject3D).collision_layer
		(pony as CollisionObject3D).collision_layer = 0


func _up_there() -> void:
	if _hers == null or not is_instance_valid(_hers) or _was_layer < 0:
		return
	_hers.position.y = _hers_y


func _come_down() -> void:
	if _was_layer >= 0 and is_instance_valid(pony):
		(pony as CollisionObject3D).collision_layer = _was_layer
		if is_instance_valid(_hers):
			_hers.position.y = 0.0
	_was_layer = -1
	_hers_y = 0.0


func _wings(on: bool) -> void:
	if _flight == null and _hers != null:
		_flight = FlightScript.attach(_hers)
	if _flight != null:
		_flight.call(&"take_off" if on else &"land", 0.3)


func _hold_at(p: Vector3) -> void:
	pony.global_position = on_ground(p)
	pony.set(&"velocity", Vector3.ZERO)
	pony.set(&"_dash_point", pony.global_position)


func _on_a_cloud(delta: float) -> void:
	var at := cloud.global_position * Vector3(1, 0, 1)
	# (Its broad side to you.)
	var see := look_dir()
	cloud.rotation.y = atan2(-see.x, -see.z)
	var most := int(by_tier(3, 4, 5))
	match _step:
		0:
			_step = 1
			say("Let me help!")
			_wings(true)
			_lift(0.0)
			cloud.visible = true
			cloud.global_position = pony.global_position + Vector3(0, CLOUD_Y, 0)
			cloud.scale = Vector3.ONE * 0.1
			cloud.create_tween().tween_property(cloud, "scale", Vector3.ONE * CLOUD_Z, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			var f := ((c - pony.global_position) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, 0.5)
			_look(pony.global_position + f * 6.6 + Vector3(0, 2.2, 0), pony.global_position + Vector3(0, 3.1, 0), 2.7)
			pony_face(c)
		1:
			# Up, and down on all fours on top of it.
			var k := clampf(st_t / 0.9, 0.0, 1.0)
			_hers_y = lerpf(0.0, _top() + 0.9, sin(k * PI * 0.5)) if st_t < 0.9 else maxf(_top(), _top() + 0.9 - 6.0 * (st_t - 0.9))
			if st_t > 1.15:
				_step = 2
				_at_t = st_t
				_wings(false)
				_squash()
				shade.visible = true
		2:
			# She is so pleased with it. (It growls.)
			if st_t > _at_t + 0.7 and _hops == 0:
				_hops = 1
				pony_act(&"hop")
				_strike(on_ground(at + out * 1.2 + side * 1.2), 0.3, false)
			if st_t > _at_t + 1.6:
				_step = 3
				_hop_t = 0.9
		3:
			# After you with it, hop, hop.
			var to := (player.global_position - at) * Vector3(1, 0, 1)
			var p := on_ground(at + to.limit_length(float(by_tier(2.4, 2.9, 3.3)) * (0.7 if eased else 1.0) * delta))
			cloud.global_position = p + Vector3(0, CLOUD_Y + 0.1 * sin(t * 2.0), 0)
			_hold_at(p)
			pony_face(player.global_position)
			shade.global_position = p
			_hop_t -= delta
			if _hop_t <= 0.0:
				_hops += 1
				_hop_t = by_tier(2.1, 1.85, 1.6)
				pony_act(&"hop")
				get_tree().create_timer(0.35, false).timeout.connect(func() -> void:
					if is_instance_valid(self):
						_squash())
				if _hops == 3:
					# This one finds a letter box.
					var b := _fullest()
					_strike(b.at, 0.75, true)
				else:
					_strike(p, by_tier(0.95, 0.85, 0.75), false)
				if _hops > most:
					_step = 4
					_at_t = st_t
		4:
			if st_t > _at_t + 1.3:
				# One hop too many.
				_step = 5
				_at_t = st_t
				pony_act(&"hop")
				show_mood(&"grin", 0.6)
				_look(at + out * 6.6 + side * 2.0 + Vector3(0, 2.2, 0), at + Vector3(0, 2.6, 0), 3.6)
		5:
			if st_t > _at_t + 0.4:
				_step = 6
				_at_t = st_t
				for i in 7:
					puff(cloud.global_position + Vector3(randf_range(-1.3, 1.3), randf_range(-0.2, 0.7), randf_range(-0.8, 0.8)), 1.7, Color(0.3, 0.3, 0.38, 0.9), 0.4, 0.7)
				cloud.visible = false
				shade.visible = false
				scene_cue(&"party_pop", -4.0, 0.6)
				scene_cue(&"fall_whistle", -6.0)
				show_mood(&"oh", 1.0)
		6:
			# (There she still is. Then she is not.)
			var s := st_t - _at_t
			_hers_y = maxf(0.0, _top() - 13.0 * maxf(0.0, s - 0.45) * maxf(0.0, s - 0.45))
			if _hers_y <= 0.0:
				_step = 7
				_at_t = st_t
				_come_down()
				scene_cue(&"rump_thud", 0.0)
				jolt(0.3)
				smash.dust(pony.global_position + Vector3(0, 0.2, 0), 0.6, DUST)
				_stars_round(pony)
				show_mood(&"dazed_goofy", 2.4)
		7:
			if st_t > _at_t + 0.6:
				_step = 8
				say("I don't know what went wrong!")
		8:
			if st_t > _at_t + 1.6:
				pony_to(stand, 3.0)
				_go(&"round")
	_bolts(delta)


func _top() -> float:
	return CLOUD_Y + 0.8


func _squash() -> void:
	var tw := cloud.create_tween()
	tw.tween_property(cloud, "scale", Vector3(1.75, 0.95, 1.75), 0.08)
	tw.tween_property(cloud, "scale", Vector3.ONE * CLOUD_Z, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	sound(&"scoop_pop", cloud.global_position)


func _fullest() -> Dictionary:
	var best := boxes[0]
	for b in boxes:
		if int(b.has) > int(best.has):
			best = b
	return best


func _strike(at: Vector3, secs: float, box: bool) -> void:
	_strikes.append({"at": on_ground(at), "t": 0.0, "secs": secs, "box": box, "cue": drop_cue(at, false, 1.15 if not box else 1.5)})


func _bolts(delta: float) -> void:
	for s: Dictionary in _strikes.duplicate():
		s.t = float(s.t) + delta
		var k := clampf(float(s.t) / float(s.secs), 0.0, 1.0)
		drop_fill(s.cue, k)
		if k < 1.0:
			continue
		_strikes.erase(s)
		(s.cue as Node).queue_free()
		var at: Vector3 = s.at
		bolt.global_position = at + Vector3(0, 1.2 if s.box else 0.0, 0)
		var see := look_dir()
		bolt.rotation.y = atan2(-see.x, -see.z)
		bolt.visible = true
		bolt.scale = Vector3(0.85, (CLOUD_Y + 0.3) / 5.0, 0.85)
		var tw := bolt.create_tween()
		for v: bool in [false, true, false]:
			tw.tween_interval(0.07)
			tw.tween_callback(bolt.set_visible.bind(v))
		sound(&"boom_big", at)
		jolt(0.35)
		burst(at + Vector3(0, 0.3, 0), Color(1.0, 0.95, 0.6), 12, 0.0)
		smash.burst(&"chip", at + Vector3(0, 0.1, 0), 5, Vector3(0, 3.0, 0), 1.8, 0.35, 0.3)
		for i in 3:
			puff(at + Vector3(randf_range(-0.4, 0.4), 0.2 + 0.2 * i, randf_range(-0.4, 0.4)), 0.9, Color(0.25, 0.25, 0.3, 0.8), 1.2, 0.9)
		if s.box:
			_spat_out(_fullest())
		elif phase == &"play" and flat(player.global_position, at) < 1.1:
			_knocked(player)


## What was in it, out of it: three of them, up, and down again to be had again.
func _spat_out(b: Dictionary) -> void:
	var which := boxes.find(b)
	var n := mini(int(b.has), 2)
	b.has = int(b.has) - n
	got -= n
	if int(b.has) <= 0:
		(b.flag as Node3D).rotation.x = -PI * 0.5
	scene_cue(&"letters_burst", 0.0)
	var door: Node3D = b.door
	var tw := door.create_tween()
	tw.tween_property(door, "rotation:x", 2.4, 0.06)
	tw.tween_interval(0.8)
	tw.tween_property(door, "rotation:x", 0.0, 0.3)
	var mouth := (b.at as Vector3) + Vector3(0, 1.6, 0)
	smash.burst(&"letter", mouth, 10, Vector3(0, 6.0, 0), 2.4, 1.0, 0.2)
	for i in n:
		_throw(_near_c((b.at as Vector3) + ((c - (b.at as Vector3)) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, (i - 0.5) * 1.1) * 3.4), which, 2.6 + 1.1 * i, mouth)


# --- she helps: the parcel ----------------------------------------------------------------------------------

func _behind_a_parcel(delta: float) -> void:
	match _step:
		0:
			_step = 1
			pony_act(&"hop")
			parcel = model(&"pm_parcel", pony.global_position + Vector3(0, 9.0, 0), 1.15)
			say("Really heavy delivery today!")
			pony_face(player.global_position)
			var f := ((player.global_position - pony.global_position) * Vector3(1, 0, 1)).normalized()
			_look(pony.global_position + f.rotated(Vector3.UP, 0.6) * 5.6 + Vector3(0, 1.7, 0), pony.global_position + Vector3(0, 1.7, 0), 2.2)
			_big = {"cue": drop_cue(pony.global_position, false, 1.45), "at": pony.global_position, "to": player.global_position, "t": 0.0, "dust": 0.0}
		1:
			# It comes down on her nose. She has it. She has it!
			var y := maxf(1.45, 9.0 - 11.0 * st_t * st_t)
			_hold_parcel(y)
			if y <= 1.45:
				_step = 2
				_at_t = st_t
				scene_cue(&"rump_thud", -2.0)
				jolt(0.2)
				smash.dust(pony.global_position, 0.45, DUST)
				show_mood(&"wince", 1.0)
		2:
			_hold_parcel(1.45)
			if st_t > _at_t + 1.0:
				_step = 3
				_at_t = st_t
		3:
			# After where you were a moment ago, faster and faster, tottering: she stops for nothing.
			_big.t = float(_big.t) + delta
			var p := pony.global_position
			_big.to = (_big.to as Vector3).lerp(player.global_position, 1.0 - exp(-1.6 * delta))
			var way := (((_big.to as Vector3) - p) * Vector3(1, 0, 1))
			var speed: float = float(by_tier(3.0, 3.5, 4.0)) * (0.7 if eased else 1.0) * clampf(float(_big.t) / 2.0, 0.5, 1.15)
			var on: Vector3 = (_big.get("way", way.normalized()) as Vector3).slerp(way.normalized() if way.length() > 0.6 else _big.get("way", out), minf(1.0, 2.4 * delta)) if way.length() > 0.05 else Vector3(_big.get("way", out))
			on.y = 0.0
			on = on.normalized() if on.length() > 0.1 else out
			_big["way"] = on
			var q := p + on.rotated(Vector3.UP, 0.35 * sin(float(_big.t) * 5.0)) * speed * delta
			if flat(q, c) > 6.6:
				q = c + ((q - c) * Vector3(1, 0, 1)).normalized() * 6.6
			for b in boxes:
				var off := (q - (b.at as Vector3)) * Vector3(1, 0, 1)
				if off.length() < 1.5:
					q = (b.at as Vector3) + off.normalized() * 1.5
			_hold_at(q)
			pony.call("face", on)
			(_big.cue as Node3D).global_position = on_ground(q + on * 0.6)
			drop_fill(_big.cue, 0.75 + 0.25 * sin(t * 12.0))
			_hold_parcel(1.45)
			if int(float(_big.t) / 0.3) != int((float(_big.t) - delta) / 0.3):
				puff(q + Vector3(0, 0.15, 0), 0.7, Color(0.9, 0.85, 0.7, 0.7), 0.2, 0.4)
				sound(&"race_gallop", q) if int(float(_big.t) / 0.3) % 4 == 0 else null
			if flat(player.global_position, q + on * 0.6) < 1.25 and stun <= 0.0 and play_shot().is_empty():
				_knocked(player)
				_big.to = q - on * 5.0
			if _big.t > float(by_tier(7.5, 8.5, 9.5)):
				_step = 4
				_at_t = st_t
				(_big.cue as Node).queue_free()
				_big["box"] = _nearest_box(q)
				var b: Dictionary = _big.box
				var face := ((c - (b.at as Vector3)) * Vector3(1, 0, 1)).normalized()
				_look((b.at as Vector3) + face.rotated(Vector3.UP, 1.0) * 5.4 + Vector3(0, 1.7, 0), (b.at as Vector3) + face * 0.8 + Vector3(0, 1.4, 0), 4.2)
		4:
			# Straight into the letter box.
			var b: Dictionary = _big.box
			var face := ((c - (b.at as Vector3)) * Vector3(1, 0, 1)).normalized()
			var to := on_ground((b.at as Vector3) + face * 1.25)
			var p := pony.global_position
			var way := (to - p) * Vector3(1, 0, 1)
			_hold_at(p + way.limit_length(6.5 * delta))
			pony.call("face", way if way.length() > 0.2 else -face)
			_hold_parcel(1.45)
			if way.length() < 0.25 or st_t > _at_t + 2.2:
				_step = 5
				_at_t = st_t
				scene_cue(&"bonk", 2.0)
				jolt(0.35)
				burst(to + Vector3(0, 1.5, 0) - face * 0.6, GOLD, 12, 0.0)
				show_mood(&"dazed_goofy", 3.0)
				_stars_round(pony)
				var n: Node3D = b.n
				var tw := n.create_tween()
				for a: float in [0.5, -0.4, 0.3, -0.2, 0.1, 0.0]:
					tw.tween_property(n, "rotation:z", a, 0.07)
				var from := parcel.global_position
				var end := on_ground(to + face * 2.3)
				var t2 := parcel.create_tween()
				t2.tween_method(func(k: float) -> void:
					parcel.global_position = from.lerp(end, k) + Vector3(0, 5.0 * k * (1.0 - k) + 1.4 * sin(k * PI), 0)
					parcel.rotation.x = k * PI
					parcel.global_position.y += 1.38 * k, 0.0, 1.0, 0.7)
				t2.tween_callback(func() -> void:
					scene_cue(&"rump_thud", 0.0)
					jolt(0.25)
					smash.dust(parcel.global_position * Vector3(1, 0, 1) + Vector3(0, end.y + 0.2, 0), 0.6, DUST))
		5:
			# (Which way up was it?) It gives a creak, and there it all goes.
			if st_t > _at_t + 1.5:
				_step = 6
				_at_t = st_t
				var at := parcel.global_position - Vector3(0, 0.6, 0)
				scene_cue(&"letters_burst", 0.0)
				smash.burst(&"chip", at, 14, Vector3(0, 4.0, 0), 3.0, 1.1, 0.6)
				smash.burst(&"letter", at, 18, Vector3(0, 7.5, 0), 3.0, 1.1, 0.5)
				smash.dust(at, 0.7, DUST)
				parcel.queue_free()
				parcel = null
				say("I don't know what went wrong!")
		6:
			if st_t > _at_t + 1.2:
				pony_to(stand, 3.0)
				_go(&"round")


func _hold_parcel(y: float) -> void:
	var f := way_of(pony)
	parcel.global_position = pony.global_position + f * 0.62 + Vector3(0, y + 0.05 * sin(t * 11.0), 0)
	parcel.rotation = Vector3(0.05 * sin(t * 7.0), atan2(f.x, f.z), 0.13 * sin(t * 5.0))


func _nearest_box(p: Vector3) -> Dictionary:
	var best := boxes[0]
	for b in boxes:
		if flat(b.at, p) < flat(best.at, p):
			best = b
	return best


# --- what a good job -----------------------------------------------------------------------------------------

func _middle() -> Vector3:
	return ((boxes[0].at as Vector3) + (boxes[1].at as Vector3) + (boxes[2].at as Vector3)) / 3.0


func _proud() -> void:
	match _step:
		0:
			_step = 1
			_clear()
			say("We did it! Every letter!")
			pony_act(&"hop")
			show_mood(&"grin", 3.0)
			for b in boxes:
				(b.flag as Node3D).rotation.x = 0.0
			scene_cue(&"okay_sparkle", -4.0)
			var way := ((player.global_position - _middle()) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, 0.7)
			var m := _middle()
			_look(m + out.lerp(way, 0.35).normalized() * 10.5 + Vector3(0, 4.6, 0), m + Vector3(0, 1.3, 0), 5.5)
		1:
			if st_t > 1.5:
				_step = 2
				scene_cue(&"hush", 0.0)
		2:
			# One of them creaks. She looks at it. All of them creak.
			var k := clampf((st_t - 1.9) / 1.5, 0.0, 1.0)
			for i in 3:
				var on := clampf(k * 3.0 - i * 0.5, 0.0, 1.0)
				var n: Node3D = boxes[i].n
				n.rotation.z = 0.1 * on * sin(st_t * 38.0 + i)
				n.scale = Vector3(1.15 + 0.4 * on * k, 1.15 - 0.08 * on * sin(st_t * 21.0), 1.15 + 0.4 * on * k)
			if k > 0.0 and int(st_t / 0.16) != int((st_t - 0.0167) / 0.16):
				sound(&"ui_move", boxes[randi() % 3].at)
				puff((boxes[randi() % 3].at as Vector3) + Vector3(0, 1.8, 0), 0.5, Color(1, 1, 1, 0.7), 0.5, 0.4)
			if k > 0.35:
				show_mood(&"oh", 1.0)
			if k >= 1.0:
				_step = 3
				_at_t = st_t
				_boom()
		3:
			# (Up after it all.)
			_shot[1] = (_shot[1] as Vector3).lerp(_middle() + Vector3(0, 4.2 if st_t < _at_t + 0.9 else 1.6, 0), 1.0 - exp(-5.0 * (1.0 / 60.0)))
			if st_t > _at_t + 1.0:
				_step = 4
				say("I don't know what went wrong!")
				show_mood(&"dazed_goofy", 2.0)
		4:
			if st_t > _at_t + 1.9:
				_go(&"rain")
				next_t = 0.0


func _boom() -> void:
	sound(&"boom_big", _middle())
	scene_cue(&"letters_burst", 2.0)
	scene_cue(&"party_pop", 0.0, 0.8)
	jolt(0.6)
	for i in 3:
		var b := boxes[i]
		var at := (b.at as Vector3) + Vector3(0, 1.7, 0)
		smash.burst(&"letter", at, 20, Vector3(0, 12.0, 0), 3.2, 1.5, 0.3)
		smash.dust(at - Vector3(0, 0.6, 0), 0.5)
		burst(at, MARKS[i], 14, 0.0)
		var door: Node3D = b.door
		door.create_tween().tween_property(door, "rotation:x", 2.5, 0.05)
		var n: Node3D = b.n
		n.rotation.z = [0.16, -0.12, 0.2][i]
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector3(0.9, 1.6, 0.9), 0.06)
		tw.tween_property(n, "scale", Vector3.ONE * 1.15, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	pony_act(&"startle")


## All of it, down again: round and round the middle, so there is a way to run it.
func _rain(delta: float) -> void:
	next_t -= delta
	var up := drops.size()
	if next_t <= 0.0 and up < 6 and caught + drops.filter(func(d: Dictionary) -> bool: return d.which >= 0).size() < rain_need + 2 and caught < rain_need:
		next_t = by_tier(0.75, 0.62, 0.52)
		_rain_n += 1
		var a := atan2(out.x, out.z) + _rain_n * 0.78 * _rain_way
		var to := _near_c(c + Vector3(sin(a), 0, cos(a)) * (2.7 + 0.9 * sin(_rain_n * 1.7)))
		if _rain_n % 5 == 4 and not eased:
			_throw(to, -1, fall * 0.9)
		else:
			_throw(to, _rain_n % 3, fall + 0.7)
	if caught >= rain_need:
		for d: Dictionary in drops.duplicate():
			if d.which >= 0:
				# (The stragglers find their own way.)
				drops.erase(d)
				(d.cue as Node).queue_free()
				_post(d.node, int(d.which))
		if drops.is_empty():
			_go(&"muffin")


var _rain_way := 1.0 if randf() < 0.5 else -1.0


# --- one more --------------------------------------------------------------------------------------------------

func _muffin(delta: float) -> void:
	match _step:
		0:
			_step = 1
			scene_cue(&"hush", 0.0)
			pony_face(player.global_position)
			show_mood(&"happy", 2.0)
			say("One more thing...")
			pony_to(stand, 4.0)
		1:
			if st_t > 1.3:
				_step = 2
				_at_t = st_t
				var at := _near_c(player.global_position)
				at = c + ((at - c) * Vector3(1, 0, 1)).limit_length(3.0)
				_big = {"at": on_ground(at), "cue": drop_cue(at, false, 3.0), "secs": float(by_tier(3.0, 2.7, 2.4))}
				muffin = model(&"muffin", at + Vector3(0, 26.0, 0), 1.0)
				muffin.scale = Vector3.ONE * _muffin_size()
				scene_cue(&"fall_whistle", 0.0, 0.6)
				shade.global_position = at
		2:
			var k := clampf((st_t - _at_t) / float(_big.secs), 0.0, 1.0)
			drop_fill(_big.cue, k)
			var at: Vector3 = _big.at
			muffin.global_position = at + Vector3(0, 26.0 * (1.0 - k * k), 0)
			muffin.rotation = Vector3(0.5 * (1.0 - k), st_t * 0.8, 0.2 * sin(st_t * 4.0) * (1.0 - k))
			if pony.call("is_dashing") == false and flat(pony.global_position, at) < 3.4:
				pony_to(at + ((pony.global_position - at) * Vector3(1, 0, 1)).normalized() * 4.2, 5.0)
			jolt(0.03)
			if k >= 1.0:
				_step = 3
				_at_t = st_t
				(_big.cue as Node).queue_free()
				_landed()
		3:
			if st_t > _at_t + 1.25:
				_step = 4
				_at_t = st_t
				_up_through()
		4:
			var k := clampf((st_t - _at_t) / 0.28, 0.0, 1.0)
			_hers_y = lerpf(_muffin_top() - 2.2, _muffin_top() - 0.75, 1.0 - (1.0 - k) * (1.0 - k)) + 0.35 * sin(k * PI)
			_hold_at(_big.at)
			pony_face(player.global_position)
			if st_t > _at_t + 0.9:
				say("Muffin!")
				win()
	next_t = maxf(next_t - delta, 0.0)


func _muffin_size() -> float:
	return 9.0


func _muffin_top() -> float:
	return muffin_high * _muffin_size()


## (Measured off the model as it lands.)
var muffin_high := 0.5


func _landed() -> void:
	var at: Vector3 = _big.at
	muffin.rotation = Vector3(0, muffin.rotation.y, 0)
	muffin.global_position = at
	for m: Node in muffin.find_children("*", "MeshInstance3D", true, false):
		muffin_high = (m as MeshInstance3D).get_aabb().end.y
	sound(&"boom_big", at)
	scene_cue(&"rump_thud", 3.0, 0.6)
	jolt(0.8)
	for i in 3:
		var a := TAU * i / 3.0
		smash.dust(at + Vector3(sin(a) * 1.4, 0.3, cos(a) * 1.9), 0.8, Color(0.72, 0.6, 0.38))
	smash.burst(&"crumb", at + Vector3(0, 1.0, 0), 26, Vector3(0, 6.0, 0), 5.0, 1.0, 1.4)
	var z := _muffin_size()
	var tw := muffin.create_tween()
	tw.tween_property(muffin, "scale", Vector3(1.22, 0.7, 1.22) * z, 0.07)
	tw.tween_property(muffin, "scale", Vector3.ONE * z, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	# Out from under it with you, if you did not see it coming.
	var off := (player.global_position - at) * Vector3(1, 0, 1)
	if off.length() < 2.5:
		var way := off.normalized() if off.length() > 0.2 else out
		player.global_position = on_ground(at + way * 3.2) + Vector3(0, 0.1, 0)
		_stars_round(player)
		scene_cue(&"bonk", 0.0)
	solid(muffin, 0.8)
	# Where has she got to?
	var f := ((player.global_position - at) * Vector3(1, 0, 1)).normalized()
	_look(at + f.rotated(Vector3.UP, 0.45) * 9.0 + Vector3(0, 2.6, 0), at + Vector3(0, 2.5, 0), 2.9)
	_wings(false)
	pony_to(pony.global_position, 1.0)


func _up_through() -> void:
	var at: Vector3 = _big.at
	_lift(_muffin_top() - 2.2)
	_hold_at(at)
	scene_cue(&"pop_up", 2.0)
	smash.burst(&"crumb", at + Vector3(0, _muffin_top(), 0), 16, Vector3(0, 5.0, 0), 2.6, 0.8, 0.5)
	burst(at + Vector3(0, _muffin_top() + 0.4, 0), GOLD, 14, 0.2)
	show_mood(&"laugh", 3.0)


# --- how it ends ----------------------------------------------------------------------------------------------

## She has what she came for.
func ending(s: float, _d: float) -> void:
	_hold_at(_big.at)
	if _on_beat(0, s, 0.1):
		show_mood(&"laugh", 1.4)
		hearts(3)
	if _on_beat(1, s, 1.0):
		pony_act(&"nod")
		show_mood(&"dazed_goofy", 2.0)
	if s > 1.0 and int(s / 0.3) != int((s - _d) / 0.3):
		smash.burst(&"crumb", pony.global_position + Vector3(0, _hers_y + 1.4, 0), 3, Vector3(0, 2.0, 0), 1.4, 0.4, 0.2)
		sound(&"forage_pick")
	if _on_beat(2, s, 1.9):
		hearts(2)


func reset_round() -> void:
	next_t = maxf(next_t, 0.5)


func make_easier() -> void:
	pass  # `eased`: slower letters, a wider catch, nothing aimed at you.


func count() -> String:
	if st == &"rain":
		return "%d/%d" % [mini(caught, rain_need), rain_need]
	return "%d/%d" % [got, need] if st == &"round" else ""


func task() -> String:
	match st:
		&"cloud", &"parcel":
			return "Dodge her, catch the letters"
		&"proud":
			return "Watch the mailboxes"
		&"rain":
			return "Catch letters, dodge red rings"
		&"muffin":
			return "Get out of the big shadow"
	if not mine.is_empty() and phase == &"play":
		return "Bring letters to matching boxes"
	return "Catch her falling letters" if wave < 2 else "Catch letters, dodge red rings"


func bot(want_win: bool) -> Dictionary:
	var b := _bot(want_win)
	var to: Vector3 = b.get("to", Vector3.INF)
	if to == Vector3.INF:
		return b
	# Round a box, and round her, not into them.
	var p := player.global_position
	var way := (to - p) * Vector3(1, 0, 1)
	for q: Dictionary in boxes + [{"at": pony.global_position}]:
		if q.is_empty() or way.length() < 1.0:
			continue
		var o := ((q.at as Vector3) - p) * Vector3(1, 0, 1)
		var on := way.normalized()
		var s := on.cross(Vector3.UP)
		if o.dot(on) > 0.0 and o.dot(on) < minf(2.0, way.length()) and absf(o.dot(s)) < 0.9:
			b["to"] = p + s * (-1.5 if o.dot(s) > 0.0 else 1.5) + on * 0.4
	return b


func _bot(want_win: bool) -> Dictionary:
	if not _built or not _todo.is_empty() or phase != &"play" or not want_win:
		return {}
	var p := player.global_position
	# Out from under whatever is about to land.
	for d in drops:
		if d.which < 0 and flat(p, d.land) < 1.5 and float(d.fall) - float(d.t) < 1.2:
			return {"to": _out_of(d.land, p)}
	for s in _strikes:
		if flat(p, s.at) < 1.9:
			return {"to": _out_of(s.at, p)}
	if st == &"muffin" and _step >= 2 and flat(p, _big.at) < 4.2:
		return {"to": _out_of(_big.at, p, 3.0)}
	if st == &"parcel" and _step == 3:
		var on: Vector3 = _big.get("way", out)
		var q := pony.global_position + on * 1.0
		if flat(p, q) < 2.6:
			var s := on.cross(Vector3.UP)
			return {"to": p + s * (3.0 if (p - q).dot(s) >= 0.0 else -3.0)}
	var letter := {}
	for d in drops:
		if d.which >= 0 and (letter.is_empty() or float(d.fall) - float(d.t) < float(letter.fall) - float(letter.t)):
			letter = d
	# In with what you have, if there is time before the next one is down.
	if not mine.is_empty():
		var b: Dictionary = boxes[int(mine[0].which)]
		var there := flat(p, b.at)
		if letter.is_empty() or (there + flat(b.at, letter.land)) / 5.0 < float(letter.fall) - float(letter.t):
			return {"to": (b.at as Vector3) + ((c - (b.at as Vector3)) * Vector3(1, 0, 1)).normalized() * 1.4}
	return {"to": letter.land} if not letter.is_empty() else {"to": c}


func _out_of(at: Vector3, p: Vector3, far := 2.0) -> Vector3:
	var o := (p - at) * Vector3(1, 0, 1)
	o = o.normalized() if o.length() > 0.1 else side
	var q := p + o * far
	if flat(q, c) > 7.0:
		q = p + (o + ((c - p) * Vector3(1, 0, 1)).normalized() * 1.2).normalized() * far
	return q
