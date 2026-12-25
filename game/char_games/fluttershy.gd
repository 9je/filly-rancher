extends "res://char_games/char_game.gd"
## FLUTTERSHY: gentle with animals, and shy. She has counted, and three of her bunnies are still out in
## the grass. A bunny nibbles with its ears back, the ground under it green: come on. Its ears come half
## up and it goes yellow: it has heard something, stop. Ears straight up, red, a big "!" over it: not a
## step. (The red light shrinks as it makes up its mind, so you can see how long.) Then its head goes
## down again. Get to it and it climbs on your back. Run at it while it looks and it hops off a
## way and settles again; a slow walk never frightens one, and one you have, you keep.
## Then take it to her (one at a time or all three): the ground is pink where she stands, and it hops down
## to her and stays by her. Over her: three hearts, pale for one on your back, full for one brought home.
## She comes further out from behind her bush with each, and after the third she is out in the open.
## (2026-12-24, owner: "Getting the flutterhsy bunnies were hard", then "I don't want to make anything I
## said was hard too easy just needs to be clearer and less jank". So it is still red light, green light,
## and running at them loses; but every change is seen coming, stopping when it goes yellow is always in
## time, they mind only somepony who runs AT them, and none crosses the meadow.)
## SHOW: she does it, and hers rides on her back from then on. No button.

const CrittersScript := preload("res://encounters/critters.gd")
const NEED := 3
## It minds you from this near.
const NOTICE := 10.0
## It looks up twice: when it first notices you, and once more from about here. After that it has made
## up its mind about you.
const AGAIN := 6.4
## This near, it is yours; this near and it is calm, it comes to you.
const REACH := 1.5
const COMES := 2.3
const CALM := Color(0.55, 0.95, 0.5)
const WARY := Color(1.0, 0.82, 0.25)
const ALERT := Color(1.0, 0.25, 0.3)
const SEAT := 0.62
## Near enough to her for them to hop down.
const HOME := 2.9
const SIZE := 1.45
## Seconds of warning before the ears go up.
const HEARD := 0.6
## Slower than this never frightens anybody (a sneak is 2.6 m/s).
const SOFT := 2.9
## How far one hops when it takes fright. (3.6 m was no more than you ran while it was at it: charging at them won in
## 18 s, and doing it her way in 30.)
const BOLT := 6.5
const FUR: Array[Color] = [Color(0.95, 0.95, 0.97), Color(0.72, 0.46, 0.26), Color(0.5, 0.52, 0.62), Color(0.95, 0.86, 0.7)]
const NO_HEART := Color(0.25, 0.2, 0.3, 0.55)
const HEART := Color(1.0, 0.45, 0.7)
const HALF := Color(1.0, 0.75, 0.85, 0.8)

## {"node", "cue", "sign", "st": nibble | wary | up | climb | ride | bolt | down | by, "looks", "t", "len", "from", "to", "who", "seat"}
var bunnies: Array[Dictionary] = []
var hearts_up: Array[Sprite3D] = []
var got := 0
## Of those, how many are with her.
var safe := 0
var _pool: Decal = null
var _end_t := 0.0
var home := Vector3.ZERO
var dir := Vector3.BACK
var bush_at := Vector3.ZERO
## Seconds you may still be running once its ears are right up (after HEARD's warning).
var grace := 0.55
## Run this near to one that has heard you and it does not wait to see.
var rush := 2.5
## Longer calm, shorter looks: 1 and up. Grows with every miss.
var kind := 1.0
## Seconds you have been running at one that is looking at you.
var _pushing := 0.0
var _demo := 0
var _set := false
var rng := RandomNumberGenerator.new()


func begin() -> void:
	timeout = 45.0
	show_seconds = 6.4
	grace = by_tier(0.55, 0.46, 0.38)


func arena_size() -> float:
	return 7.6


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	super(delta, dist)
	if not done:
		_live(delta)
	_wear_hearts(delta)


func _setup() -> void:
	rng.seed = 41
	var c := arena(arena_size())
	dir = (player.global_position - c) * Vector3(1, 0, 1)
	dir = dir.normalized() if dir.length() > 0.5 else Vector3.BACK
	home = open_spot(c - dir * 3.0, 0.8, 4.0)
	pony_to(home, 4.0)
	bush_at = open_spot(home + dir * 1.15, 0.9, 2.0)
	GameProps.no_cues(model(&"wild_bush", on_ground(bush_at), 0.8, dir.cross(Vector3.UP)))
	if not pony.find_children("*", "Skeleton3D", true, false).is_empty():
		FluttershyHi._trim_lashes(pony)
	var side := dir.cross(Vector3.UP)
	# Hers first, for the show, then your three: left, right, and round the back of her
	# (none at your feet: it was yours before you knew what for).
	for w: Vector3 in [home + side * 3.4 + dir * 1.4, c + side * 7.3 + dir * 1.0, c - side * 7.3 + dir * 1.5, c - dir * 7.0 - side * 3.3]:
		_bunny(open_spot(w, 0.8, 4.0, _places(), 2.5))
	for i in NEED:
		var h := glow_sprite(&"heart", home + Vector3(0, 2.6, 0), 0.42, NO_HEART)
		h.visible = false
		hearts_up.append(h)
	_pool = ground_cue(home, HEART, HOME * 0.8, 1.2)
	_pool.visible = false


## Where the bunnies are, and her bush: nobody is put down on top of either.
func _places() -> Array[Vector3]:
	var out: Array[Vector3] = [bush_at]
	for b in bunnies:
		out.append((b.node as Node3D).global_position)
	return out


func _bunny(at: Vector3) -> void:
	var n: Node3D = CrittersScript._model(CrittersScript.BUNNY, "Bunny", &"bunny", {"fur": FUR[bunnies.size() % FUR.size()]})
	add_child(n)
	GameProps.no_cues(n)
	var card := part(&"house_tag", n, Vector3(0, 0.2, -0.17), 0.3)
	card.rotation = Vector3(0.14, PI, 0.06)
	n.global_position = at
	n.scale = Vector3.ONE * SIZE
	n.rotation.y = rng.randf() * TAU
	bunnies.append({"node": n, "cue": ground_cue(at, CALM, 1.0, 1.1), "sign": _sign(), "st": &"nibble", "looks": 0, "t": 1.0, "len": 1.0,
		"from": at, "to": at, "who": null, "seat": 0})


## The mark over a bunny that has seen you: a stroke and a dot, thick enough to read across the meadow.
func _sign() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.visible = false
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = WARY
	var rim := StandardMaterial3D.new()
	rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim.albedo_color = Color(0.2, 0.08, 0.16)
	rim.cull_mode = BaseMaterial3D.CULL_FRONT
	rim.grow = true
	rim.grow_amount = 0.035
	m.next_pass = rim
	var bar := CylinderMesh.new()
	bar.top_radius = 0.11
	bar.bottom_radius = 0.055
	bar.height = 0.42
	var dot := SphereMesh.new()
	dot.radius = 0.08
	dot.height = 0.16
	for part_: Array in [[bar, 0.38], [dot, 0.06]]:
		var mi := MeshInstance3D.new()
		mi.mesh = part_[0]
		mi.material_override = m
		mi.position.y = part_[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	root.set_meta(&"mat", m)
	return root


# --- the bunnies --------------------------------------------------------------------------

func _ears(b: Dictionary, back: float, delta: float, tall := 1.0) -> void:
	for e: String in ["EarL", "EarR"]:
		var ear := (b.node as Node3D).get_node_or_null(e) as Node3D
		if ear != null:
			var k := 1.0 - exp(-delta * 16.0)
			ear.rotation.x = lerpf(ear.rotation.x, back, k)
			ear.scale.y = lerpf(ear.scale.y, tall, k)


func _live(delta: float) -> void:
	for b in bunnies:
		b.t += delta
		var n: Node3D = b.node
		var mark: Node3D = b.sign
		if mark.visible:
			mark.global_position = n.global_position + Vector3(0, 1.12 + 0.03 * sin(t * 9.0), 0)
			mark.scale = mark.scale.lerp(Vector3.ONE * (1.25 if b.st == &"up" else 0.75), 1.0 - exp(-delta * 18.0))
		match b.st:
			&"nibble":
				_ears(b, 1.0, delta)
				# Down to the grass, nibble, nibble.
				n.rotation.x = lerpf(n.rotation.x, -0.42 + 0.05 * sin(b.t * 24.0), 1.0 - exp(-delta * 12.0))
			&"wary":
				# It has stopped chewing.
				_ears(b, 0.5, delta)
				n.rotation.x = lerpf(n.rotation.x, -0.12, 1.0 - exp(-delta * 14.0))
			&"up":
				_ears(b, 0.0, delta, 1.35)
				n.rotation.x = lerpf(n.rotation.x, 0.12, 1.0 - exp(-delta * 18.0))
				(b.cue as Node3D).scale = Vector3.ONE * lerpf(1.45, 0.75, clampf(b.t / float(b.len), 0.0, 1.0))
			&"bolt", &"climb", &"down":
				var secs := 0.6 if b.st == &"bolt" else 0.45
				var k := clampf(b.t / secs, 0.0, 1.0)
				var to: Vector3 = b.to if b.st == &"bolt" else (_by_her(b) if b.st == &"down" else _seat_of(b))
				var hops := 2.0 if b.st == &"bolt" else 1.0
				n.global_position = (b.from as Vector3).lerp(to, k) + Vector3(0, absf(sin(k * PI * hops)) * (0.4 if hops > 1.0 else 0.8), 0)
				_ears(b, 1.3, delta)
				n.rotation.x = 0.0
				if k >= 1.0:
					if b.st == &"bolt":
						(b.cue as Node3D).visible = true
						(b.cue as Node3D).global_position = n.global_position
						# Still after it? Then it is not stopping here. (You cannot run one down.)
						if phase == &"play" and player_speed() > SOFT and flat(player.global_position, n.global_position) < 4.5 and _toward(b):
							_hop_off(b, 3.0)
						else:
							_back_to_grass(b, 1.2)
					else:
						b.st = &"by" if b.st == &"down" else &"ride"
			&"by":
				# After her, a hop at a time, and sat round her when she stops.
				var spot := _by_her(b)
				var off := (spot - n.global_position) * Vector3(1, 0, 1)
				var far := off.length()
				if far > 0.12:
					var p := n.global_position.move_toward(spot, minf(4.5, 1.0 + far * 3.0) * delta)
					n.global_position = on_ground(p) + Vector3(0, absf(sin(b.t * 11.0)) * minf(0.22, far * 0.4), 0)
					n.rotation = Vector3(0, atan2(-off.x, -off.z), 0)
				else:
					n.global_position = on_ground(n.global_position)
					var look := player.global_position - n.global_position
					n.rotation = Vector3(0, lerp_angle(n.rotation.y, atan2(-look.x, -look.z), 1.0 - exp(-delta * 6.0)), 0)
				_ears(b, 0.0, delta)
			&"ride":
				n.global_position = _seat_of(b)
				var f := way_of(b.who)
				n.rotation = Vector3(0, atan2(-f.x, -f.z), 0)
				# Ears stream back when you gallop.
				_ears(b, clampf(((b.who as Node3D).get(&"velocity") as Vector3).length() / 5.0, 0.0, 1.3), delta)


## Nose to tail along somepony's back.
func _seat_of(b: Dictionary) -> Vector3:
	var who: Node3D = b.who
	return who.global_position + way_of(who) * (0.16 - 0.3 * int(b.seat)) + Vector3(0, BACK - 0.02, 0)


## Its place on the ground round her.
func _place_by_her(b: Dictionary) -> Vector3:
	var f := way_of(pony)
	var side := f.cross(Vector3.UP)
	var at: Vector3 = [f * 0.75 + side * 0.85, f * 0.75 - side * 0.85, f * 0.1 - side * 1.15][int(b.seat) % 3]
	return on_ground(pony.global_position + at)


## The same, and never in the bush.
func _by_her(b: Dictionary) -> Vector3:
	var p := _place_by_her(b)
	var off := (p - bush_at) * Vector3(1, 0, 1)
	if off.length() < 1.15:
		var way := off.normalized() if off.length() > 0.05 else (bush_at - home).cross(Vector3.UP).normalized()
		p = on_ground(bush_at + way * 1.15)
	return p


func _light(b: Dictionary, color: Color, size: float) -> void:
	GroundCueScript.set_color(b.cue as Decal, color)
	(b.cue as Node3D).scale = Vector3.ONE * size
	var mark: Node3D = b.sign
	mark.visible = color != CALM
	if mark.visible:
		(mark.get_meta(&"mat") as StandardMaterial3D).albedo_color = color


## The warning: half up, yellow, and it turns to where you are.
func _hear(b: Dictionary, at: Vector3) -> void:
	b.st = &"wary"
	b.t = 0.0
	b.len = HEARD
	var n: Node3D = b.node
	var to := at - n.global_position
	n.create_tween().tween_property(n, "rotation:y", n.rotation.y + wrapf(atan2(-to.x, -to.z) - n.rotation.y, -PI, PI), 0.35)
	(b.sign as Node3D).scale = Vector3.ONE * 0.05
	_light(b, WARY, 1.1)
	scene_cue(&"pop_up", -13.0, 1.2)


func _look_up(b: Dictionary) -> void:
	b.st = &"up"
	b.t = 0.0
	b.len = rng.randf_range(1.5, 1.9) / kind
	b.looks += 1
	b.hushed = false
	_pushing = 0.0
	_light(b, ALERT, 1.45)
	scene_cue(&"pop_up", -7.0, 1.6)


func _back_to_grass(b: Dictionary, calm := 0.0) -> void:
	b.st = &"nibble"
	b.t = 0.0
	b.len = maxf(calm, rng.randf_range(1.0, 1.5)) * kind
	_light(b, CALM, 1.0)


func _climb_on(b: Dictionary, who: Node3D, seat: int) -> void:
	b.st = &"climb"
	b.t = 0.0
	b.from = (b.node as Node3D).global_position
	b.who = who
	b.seat = seat
	(b.node as Node3D).scale = Vector3.ONE * SEAT * 1.1
	(b.cue as Node3D).visible = false
	(b.sign as Node3D).visible = false
	scene_cue(&"pinkie_boing", -6.0, 1.5)
	burst((b.from as Vector3) + Vector3(0, 0.5, 0), CALM, 7, 0.0)


# --- the count ----------------------------------------------------------------------------

## A SOFT WORD (E) TO ONE THAT IS LOOKING AT YOU, stood still: its ears come down that much sooner. (Standing still was a
## third of the game, and nothing to do in it, 2026-12-25.) Never while you move.
const HUSHED := 0.7


func _to_hush() -> Dictionary:
	var b := _nearest()
	if phase != &"play" or safe >= NEED or b.is_empty() or b.st != &"up" or bool(b.get("hushed", false)) or player_speed() > 0.7 \
			or b.t < 0.15 or float(b.len) - b.t < HUSHED or flat(player.global_position, (b.node as Node3D).global_position) > NOTICE + 1.0:
		return {}
	return b


func can_act() -> bool:
	return not _to_hush().is_empty()


func act() -> void:
	var b := _to_hush()
	if b.is_empty():
		return
	if player.has_method("play_once"):
		player.call("play_once", &"nod")
	_hush(b, player)


func _hush(b: Dictionary, who: Node3D) -> void:
	b.hushed = true
	b.len = b.t + HUSHED
	sound(&"sparkle", who.global_position)
	var from := who.global_position + Vector3(0, 1.5, 0) + way_of(who) * 0.5
	var h := glow_sprite(&"heart", from, 0.3, HEART)
	var tw := h.create_tween()
	tw.tween_property(h, "global_position", (b.node as Node3D).global_position + Vector3(0, 0.9, 0), 0.4).set_ease(Tween.EASE_OUT)
	tw.tween_property(h, "scale", Vector3.ZERO, 0.15)
	tw.tween_callback(h.queue_free)


## Three hearts over her, side on to you, wherever she goes.
func _wear_hearts(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var side := cam.global_basis.x if cam != null else Vector3.RIGHT
	for i in hearts_up.size():
		var h := hearts_up[i]
		if not is_instance_valid(h):
			continue
		h.visible = phase == &"play" and not done
		h.global_position = pony.global_position + Vector3(0, 3.2 + (0.08 if i == 1 else 0.0), 0) + side * (i - 1) * 0.46


func _fill_heart(i: int, color := HEART) -> void:
	if i >= hearts_up.size() or not is_instance_valid(hearts_up[i]):
		return
	var h := hearts_up[i]
	h.modulate = color
	h.scale = Vector3.ONE * 2.2
	h.create_tween().tween_property(h, "scale", Vector3.ONE * 1.15, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- show ---------------------------------------------------------------------------------

func demo(_d: float, st: float) -> void:
	var b := bunnies[0]
	var at: Vector3 = (b.node as Node3D).global_position
	if _demo == 0:
		_demo = 1
		b.st = &"nibble"
		say("Oh! The poor little thing...")
		pony_to(home.lerp(at, 0.55), 2.4)
	elif _demo == 1 and st >= 1.3:
		_demo = 2
		_hear(b, pony.global_position)
	elif _demo == 2 and st >= 1.3 + HEARD:
		# Ears up: and she is a statue.
		_demo = 3
		_look_up(b)
		b.len = 1.5
		pony_to(pony.global_position, 1.0)
		show_mood(&"oh", 1.5)
	elif _demo == 3 and st >= 2.8 and not bool(b.get("hushed", false)):
		# (She has a word with it.)
		_hush(b, pony)
	elif _demo == 3 and st >= 3.4:
		_demo = 4
		_back_to_grass(b, 4.0)
		show_mood(&"happy", 2.4)
		pony_to(at, 2.4)
	elif _demo == 4 and (flat(pony.global_position, at) < 1.3 or st >= 5.3):
		_demo = 5
		_climb_on(b, pony, 0)


func demo_focus() -> Vector3:
	if bunnies.is_empty():
		return super()
	return pony.global_position.lerp((bunnies[0].node as Node3D).global_position, 0.5) + Vector3(0, 0.6, 0)


func start_play() -> void:
	if _demo < 5:
		_climb_on(bunnies[0], pony, 0)
	_her_place()


## How far out she has come: behind her bush, peeping round it, right out in front.
func _her_place() -> void:
	var side := dir.cross(Vector3.UP)
	var at: Vector3 = [home, home + side * 1.5 + dir * 0.6, home + side * 1.6 + dir * 2.2, home + dir * 3.0][mini(safe, 3)]
	pony_to(at, 2.2)


# --- play ---------------------------------------------------------------------------------

func hint_point() -> Vector3:
	var b := _nearest()
	return (b.node as Node3D).global_position if not b.is_empty() else Vector3.INF


func _nearest() -> Dictionary:
	var best := {}
	var d := INF
	for i in range(1, bunnies.size()):
		var b := bunnies[i]
		if b.st in [&"nibble", &"wary", &"up"]:
			var q := flat(player.global_position, (b.node as Node3D).global_position)
			if q < d:
				d = q
				best = b
	return best


func step(delta: float, dist: float) -> void:
	if safe >= NEED:
		# All of them, round her feet. A breath, and she is yours.
		_end_t += delta
		if not pony.call("is_dashing"):
			pony_face(player.global_position)
		if _end_t >= 1.7:
			win()
		return
	_pool.visible = got > safe
	_pool.global_position = on_ground(pony.global_position)
	if got > safe and dist <= HOME:
		_hand_over()
	if not pony.call("is_dashing"):
		pony_face(player.global_position)
	var near := _nearest()
	var speed := player_speed()
	for i in range(1, bunnies.size()):
		var b := bunnies[i]
		var d := flat(player.global_position, (b.node as Node3D).global_position)
		match b.st:
			&"nibble", &"wary":
				# (Near enough and going gently, or stopped: it comes the rest of the way itself.)
				# (Come at the run right up to one that has just heard you, and it is off.)
				# (One that has seen you run is off from under you whenever you come at it like that, till it has had its look
				# at you: there was time to run them down between two looks.)
				if speed > SOFT and d < rush and _toward(b) and (b.st == &"wary" and b.t > 0.2 or bool(b.get("jumpy", false)) and b.t > 0.1):
					_bolt(b)
					return
				if d <= REACH or (d <= COMES and speed < SOFT):
					_take(b)
				elif b.st == &"wary":
					if b.t >= float(b.len):
						_look_up(b)
				elif b == near and (d < NOTICE and b.t >= float(b.len) or b.looks > 0 and d < AGAIN and b.looks % 2 == 1 and b.t > 0.35 \
						or bool(b.get("jumpy", false)) and speed > SOFT and d < AGAIN and _toward(b) and b.t > 0.3):
					_hear(b, player.global_position)
			&"up":
				_pushing = _pushing + delta if speed > SOFT and d < NOTICE + 1.5 and _toward(b) else maxf(0.0, _pushing - delta)
				if b.t >= float(b.len):
					# (Stood still for it: it has made up its mind about you, and stays calm a little longer.)
					b.jumpy = false
					_back_to_grass(b, 1.4 if b.looks < 2 else 2.2)
				elif _pushing > grace:
					_bolt(b)
					return


## Down off your back, every one that is on it.
func _hand_over() -> void:
	for i in range(1, bunnies.size()):
		var b := bunnies[i]
		if b.who == player and b.st in [&"ride", &"climb"]:
			b.st = &"down"
			b.t = 0.0
			b.from = (b.node as Node3D).global_position
			b.who = pony
			(b.node as Node3D).scale = Vector3.ONE * SIZE * 0.8
			_fill_heart(safe)
			safe += 1
	_pool.visible = false
	sound(&"sparkle", pony.global_position)
	scene_cue(&"pinkie_boing", -8.0, 1.3)
	hearts(2)
	pony_act(&"hop")
	show_mood(&"happy", 2.4)
	if safe >= NEED:
		say("There, there. You're safe now.")
		pony_to(pony.global_position, 1.0)
	else:
		say("Oh, thank you!" if safe == 1 else "Oh my...")
		_her_place()


## Are you running AT it? (Past it, or home to her with another, is nothing to it.)
func _toward(b: Dictionary) -> bool:
	var to := (((b.node as Node3D).global_position - player.global_position) * Vector3(1, 0, 1)).normalized()
	var v: Vector3 = player.get(&"velocity") if player is CharacterBody3D else Vector3.ZERO
	var way := (v * Vector3(1, 0, 1)).normalized()
	# (With one on your back, straight for her: only one you all but run over minds. It minded from 8 m, if it
	# happened to sit beyond her.)
	if got > safe and flat((b.node as Node3D).global_position, player.global_position) > rush:
		if way.dot(((pony.global_position - player.global_position) * Vector3(1, 0, 1)).normalized()) > 0.85:
			return false
	return way.dot(to) > 0.5


func _take(b: Dictionary) -> void:
	got += 1
	_climb_on(b, player, got - 1)
	sound(&"sparkle", (b.from as Vector3))
	_fill_heart(got - 1, HALF)
	show_mood(&"happy", 1.6)


func _hop_off(b: Dictionary, how_far: float) -> void:
	var n: Node3D = b.node
	var away := (n.global_position - player.global_position) * Vector3(1, 0, 1)
	away = away.normalized() if away.length() > 0.1 else dir
	# A hop or two off, never up against the meadow's edge.
	var slant := rng.randf_range(-0.6, 0.6)
	var to := n.global_position
	var best := -1.0
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		var p := n.global_position + away.rotated(Vector3.UP, slant + turn) * how_far
		var in_it := flat(p, _arena_c) <= 7.8
		if not in_it:
			p = _arena_c + ((p - _arena_c) * Vector3(1, 0, 1)).normalized() * 7.0
		# (And not back past you: turned round at the edge, it hopped into the arms of whoever had frightened it.)
		var far := flat(p, player.global_position)
		if far > best + 0.3:
			best = far
			to = p
		if in_it:
			break
	b.looks = 1
	b.jumpy = true
	b.st = &"bolt"
	b.t = 0.0
	b.from = n.global_position
	b.to = open_spot(to, 0.8, 4.0, _places(), 1.6)
	var way := (b.to as Vector3) - n.global_position
	n.rotation.y = atan2(-way.x, -way.z)
	_light(b, CALM, 1.0)
	(b.cue as Node3D).visible = false
	scene_cue(&"pinkie_squeak", -6.0, 1.7)
	puff(n.global_position + Vector3(0, 0.2, 0), 0.9, Color(0.85, 0.95, 0.7, 0.7))


## Frightened: off it goes, and that is a miss.
func _bolt(b: Dictionary) -> void:
	_hop_off(b, BOLT)
	if misses < 2:
		say("Oh! Careful...")
	# A little kinder every time.
	kind = minf(kind + 0.08, 1.25)
	grace = minf(grace + 0.06, 0.75)
	_pushing = 0.0
	fail()


func make_easier() -> void:
	kind = maxf(kind, 1.25)
	grace = maxf(grace, 0.75)
	rush = 1.7


# --- the end: she rests her head by yours, and the bunnies are hers again ------------------

func ending(s: float, d: float) -> void:
	super(s, d)
	_live(d)


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play" or safe >= NEED:
		return {}
	if want_win and got > safe:
		return {"to": pony.global_position}
	var b := _nearest()
	if b.is_empty():
		return {}
	var at: Vector3 = (b.node as Node3D).global_position
	if want_win and b.st in [&"up", &"wary"] and flat(at, player.global_position) < NOTICE + 1.0:
		return {"look": at + Vector3(0, 0.6, 0), "still": true, "act": can_act()}
	if want_win:
		return {"to": at}
	# Wrong: keeps right on, round and round it.
	return {"to": at + ((player.global_position - at) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, 0.9) * 3.2}
