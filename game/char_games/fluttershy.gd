extends "res://char_games/char_game.gd"
## FLUTTERSHY: gentle with animals, and shy. Three of her bunnies are out in the grass. A bunny
## nibbles, ears back: come on. Up go its ears, it looks straight at you, the light under it goes
## red: not a step. Get to it and it climbs on your back. Move while it looks and it is off across
## the meadow (soft fail). She comes a little further out from behind her bush with each one you
## bring round, and with all three on your back she walks up to you by herself.
## (Rewritten 2026-12-22: it was "press E on a bunny, press E on her", over in four seconds.)
## SHOW: she does it, and hers rides on her back from then on. No button.

const CrittersScript := preload("res://encounters/critters.gd")
const NEED := 3
## It minds you from this near.
const NOTICE := 6.5
const REACH := 1.25
const CALM := Color(0.55, 0.95, 0.5)
const ALERT := Color(1.0, 0.25, 0.3)
const SEAT := 0.62

## {"node", "cue", "st": nibble | up | climb | ride | bolt, "t", "len", "from", "to", "who", "seat"}
var bunnies: Array[Dictionary] = []
var got := 0
var home := Vector3.ZERO
var dir := Vector3.BACK
var bush_at := Vector3.ZERO
## Seconds you may still be moving once its ears are up.
var grace := 0.42
var _demo := 0
var _set := false
var _coming := false
var rng := RandomNumberGenerator.new()


func begin() -> void:
	timeout = 34.0
	show_seconds = 5.4
	grace = by_tier(0.42, 0.34, 0.27)


func arena_size() -> float:
	return 7.5


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	super(delta, dist)
	if not done:
		_live(delta)


func _setup() -> void:
	rng.seed = 41
	var c := arena(arena_size())
	dir = (player.global_position - c) * Vector3(1, 0, 1)
	dir = dir.normalized() if dir.length() > 0.5 else Vector3.BACK
	home = open_spot(c - dir * 3.0, 0.8, 4.0)
	pony_to(home, 4.0)
	bush_at = home + dir * 1.15
	model(&"wild_bush", on_ground(bush_at), 0.8, dir.cross(Vector3.UP))
	var side := dir.cross(Vector3.UP)
	# Hers first, for the show, then your three: left, right, and out past the middle.
	for w: Vector3 in [home + side * 3.4 + dir * 1.4, c + side * 6.0 + dir * 1.0, c - side * 6.0 + dir * 0.5, c + dir * 5.5]:
		_bunny(open_spot(w, 0.6, 4.0, _places(), 2.5))


func _places() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for b in bunnies:
		out.append((b.node as Node3D).global_position)
	return out


func _bunny(at: Vector3) -> void:
	var n := CrittersScript.bunny()
	add_child(n)
	GameProps.no_cues(n)
	n.global_position = at
	n.scale = Vector3.ONE * 1.35
	n.rotation.y = rng.randf() * TAU
	bunnies.append({"node": n, "cue": ground_cue(at, CALM, 0.7, 0.9), "st": &"nibble", "t": rng.randf(), "len": 1.0,
		"from": at, "to": at, "who": null, "seat": 0})


# --- the bunnies --------------------------------------------------------------------------

func _ears(b: Dictionary, back: float, delta: float) -> void:
	for e: String in ["EarL", "EarR"]:
		var ear := (b.node as Node3D).get_node_or_null(e) as Node3D
		if ear != null:
			ear.rotation.x = lerpf(ear.rotation.x, back, 1.0 - exp(-delta * 16.0))


func _live(delta: float) -> void:
	for b in bunnies:
		b.t += delta
		var n: Node3D = b.node
		match b.st:
			&"nibble":
				_ears(b, 1.0, delta)
				# Down to the grass, nibble, nibble.
				n.rotation.x = lerpf(n.rotation.x, -0.42 + 0.05 * sin(b.t * 24.0), 1.0 - exp(-delta * 12.0))
			&"up":
				_ears(b, 0.0, delta)
				n.rotation.x = lerpf(n.rotation.x, 0.12, 1.0 - exp(-delta * 18.0))
			&"bolt", &"climb":
				var secs := 0.85 if b.st == &"bolt" else 0.45
				var k := clampf(b.t / secs, 0.0, 1.0)
				var to: Vector3 = b.to if b.st == &"bolt" else _seat_of(b)
				var hops := 3.0 if b.st == &"bolt" else 1.0
				n.global_position = (b.from as Vector3).lerp(to, k) + Vector3(0, absf(sin(k * PI * hops)) * (0.55 if hops > 1.0 else 0.8), 0)
				_ears(b, 1.3, delta)
				n.rotation.x = 0.0
				if k >= 1.0:
					b.st = &"nibble" if b.st == &"bolt" else &"ride"
					b.t = 0.0
					b.len = 1.0
					(b.cue as Node3D).visible = b.st == &"nibble"
					(b.cue as Node3D).global_position = n.global_position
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


func _look_up(b: Dictionary, at: Vector3) -> void:
	b.st = &"up"
	b.t = 0.0
	b.len = rng.randf_range(0.9, 1.4)
	var n: Node3D = b.node
	var to := at - n.global_position
	n.rotation.y = atan2(-to.x, -to.z)
	GroundCueScript.set_color(b.cue as Decal, ALERT)
	(b.cue as Node3D).scale = Vector3(1.25, 1, 1.25)
	scene_cue(&"pop_up", -8.0, 1.5)


func _back_to_grass(b: Dictionary) -> void:
	b.st = &"nibble"
	b.t = 0.0
	b.len = rng.randf_range(0.75, 1.25) * (1.6 if eased else 1.0)
	GroundCueScript.set_color(b.cue as Decal, CALM)
	(b.cue as Node3D).scale = Vector3.ONE


func _climb_on(b: Dictionary, who: Node3D, seat: int) -> void:
	b.st = &"climb"
	b.t = 0.0
	b.from = (b.node as Node3D).global_position
	b.who = who
	b.seat = seat
	(b.node as Node3D).scale = Vector3.ONE * SEAT * 1.35
	(b.cue as Node3D).visible = false
	scene_cue(&"pinkie_boing", -6.0, 1.5)
	burst((b.from as Vector3) + Vector3(0, 0.5, 0), CALM, 7, 0.0)


# --- show ---------------------------------------------------------------------------------

func demo(_d: float, st: float) -> void:
	var b := bunnies[0]
	var at: Vector3 = (b.node as Node3D).global_position
	if _demo == 0:
		_demo = 1
		say("Oh! The poor little thing...")
		pony_to(home.lerp(at, 0.62), 2.4)
	elif _demo == 1 and st >= 1.5:
		_demo = 2
		_look_up(b, pony.global_position)
		pony_to(pony.global_position, 1.0)
		show_mood(&"oh", 1.2)
	elif _demo == 2 and st >= 2.9:
		_demo = 3
		_back_to_grass(b)
		show_mood(&"happy", 2.4)
		pony_to(at, 2.4)
	elif _demo == 3 and (flat(pony.global_position, at) < 1.2 or st >= 4.2):
		_demo = 4
		_climb_on(b, pony, 0)


func demo_focus() -> Vector3:
	if bunnies.is_empty():
		return super()
	return pony.global_position.lerp((bunnies[0].node as Node3D).global_position, 0.5) + Vector3(0, 0.6, 0)


func start_play() -> void:
	if _demo < 4:
		_climb_on(bunnies[0], pony, 0)
	_her_place()


## How far out she has come: behind her bush, peeping round it, right out in front.
func _her_place() -> void:
	var side := dir.cross(Vector3.UP)
	var at: Vector3 = [home, home + side * 1.5 + dir * 0.6, home + side * 1.6 + dir * 2.2, home + dir * 3.0][mini(got, 3)]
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
		if b.st == &"nibble" or b.st == &"up":
			var q := flat(player.global_position, (b.node as Node3D).global_position)
			if q < d:
				d = q
				best = b
	return best


func step(_delta: float, dist: float) -> void:
	if got >= NEED:
		if not _coming:
			_coming = true
			say("There, there. You're safe now.")
			show_mood(&"happy", 6.0)
		if dist > 2.4:
			if not pony.call("is_dashing"):
				pony_to(player.global_position, 3.0)
		else:
			win()
		return
	if not pony.call("is_dashing"):
		pony_face(player.global_position)
	var near := _nearest()
	for i in range(1, bunnies.size()):
		var b := bunnies[i]
		var n: Node3D = b.node
		var d := flat(player.global_position, n.global_position)
		if b.st == &"nibble":
			if d <= REACH:
				got += 1
				_climb_on(b, player, got - 1)
				sound(&"sparkle", n.global_position)
				_her_place()
			elif b.t >= float(b.len) and b == near and d < NOTICE:
				_look_up(b, player.global_position)
				show_mood(&"oh", 0.9)
		elif b.st == &"up":
			if b.t > grace and player_speed() > 0.8:
				_bolt(b)
				return
			if b.t >= float(b.len):
				_back_to_grass(b)


func _bolt(b: Dictionary) -> void:
	var n: Node3D = b.node
	var away := (n.global_position - player.global_position) * Vector3(1, 0, 1)
	away = away.normalized() if away.length() > 0.1 else dir
	# Off round the meadow, never up against its edge.
	var to := n.global_position + away.rotated(Vector3.UP, rng.randf_range(-0.7, 0.7)) * 4.5
	var mid := _arena_c
	if flat(to, mid) > 7.5:
		to = mid + ((to - mid) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, 0.7) * 6.5
	b.st = &"bolt"
	b.t = 0.0
	b.from = n.global_position
	b.to = open_spot(to, 0.6, 4.0, _places(), 2.0)
	var way := (b.to as Vector3) - n.global_position
	n.rotation.y = atan2(-way.x, -way.z)
	GroundCueScript.set_color(b.cue as Decal, CALM)
	(b.cue as Node3D).scale = Vector3.ONE
	(b.cue as Node3D).visible = false
	scene_cue(&"pinkie_squeak", -6.0, 1.7)
	puff(n.global_position + Vector3(0, 0.2, 0), 0.9, Color(0.85, 0.95, 0.7, 0.7))
	if misses < 2:
		say("Oh! Careful...")
	fail()


func make_easier() -> void:
	grace = 0.75


# --- the end: she rests her head by yours, and the bunnies are hers again ------------------

func ending(s: float, d: float) -> void:
	super(s, d)
	_live(d)


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play" or got >= NEED:
		return {}
	var b := _nearest()
	if b.is_empty():
		return {}
	var at: Vector3 = (b.node as Node3D).global_position
	if want_win and b.st == &"up" and flat(at, player.global_position) < NOTICE + 1.0:
		return {"look": at + Vector3(0, 0.6, 0)}
	if want_win:
		return {"to": at}
	# Wrong: keeps right on, round and round it.
	return {"to": at + ((player.global_position - at) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, 0.9) * 2.4}
