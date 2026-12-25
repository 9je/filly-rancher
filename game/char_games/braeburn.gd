extends "res://char_games/char_game.gd"
## BRAEBURN: "Welcome to Appleloosa!" He gives his whole tour: a cactus, a water tower, an apple
## cart, the town sign. A ring travels with him; stay inside it while he trots between stops.
## At each stop he shows off the landmark and waits for you before going on. Drift out of his
## ring for long, or be outside it when he arrives, and he loses you: back to the last stop (soft miss).
## The first two at a trot; after that he gallops, and so must you; and at the end the best of it once more, flat out.
## SHOW: he trots to the first landmark, ring and all, and presents it.

const STOPS := 4

var her_start := Vector3.ZERO
var stops: Array[Vector3] = []
var marks: Array[Node3D] = []
var ring: Node3D
var ring_r := 3.3
var speed := 3.0
var leg := 0
var legs := 6
var walking := false
var presenting := 0.0
var out_t := 0.0
var _shown := 0
var _bot_seen_walk := false


var _set_up := false


func begin() -> void:
	pass


## (He laid his tour out round wherever he stood, the only one who never looked for room: 2026-12-24, a well and a
## barrel in the middle of it, and whoever followed him ran into them.)
func arena_size() -> float:
	return 7.5


## Setup waits for the first frame: by then everything is in the tree and positions are real.
func _process_game(delta: float, dist: float) -> void:
	if not _set_up:
		_set_up = true
		_setup()
	super(delta, show_dist(dist))


func _setup() -> void:
	show_seconds = 6.0
	timeout = 40.0
	legs = by_tier(5, 6, 7)
	if pony != null:
		pony.set(&"scene_hold", true)
	var c := arena(arena_size())
	var toward := player.global_position - c
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.BACK
	her_start = on_ground(c - toward * 4.0)
	var across := toward.cross(Vector3.UP)
	var plan := [[-5.0, 1.0], [-6.0, 7.0], [5.0, 7.0], [5.0, 1.0]]
	for i in STOPS:
		var at := open_spot(her_start + across * plan[i][0] + toward * plan[i][1], 0.8)
		stops.append(at)
		var out := (at - her_start - toward * 4.0)
		out.y = 0.0
		marks.append(_landmark(i, open_spot(at + out.normalized() * 1.8, 1.0), -out))
	ring = marker(her_start, Color(1.0, 0.85, 0.3))
	ring.scale = Vector3(3.5, 1.0, 3.5)
	_go(0)


func demo(_d: float, _st: float) -> void:
	_follow_ring()
	if _shown == 0 and walking and not pony.call("is_dashing"):
		_shown = 1
		_arrive()
		leg = 1
		say("Welcome to Appleloosa!")


func start_play() -> void:
	pass


func step(delta: float, _dist: float) -> void:
	_follow_ring()
	var inside := flat(player.global_position, pony.global_position) < ring_r
	var c := Color(1.0, 0.85, 0.3) if inside or not walking else Color(1.0, 0.35, 0.25)
	GroundCueScript.set_color(ring as Decal, c)
	if presenting > 0.0:
		presenting -= delta
		return
	if walking:
		if not pony.call("is_dashing"):
			if not inside:
				_lost()
				return
			_arrive()
			leg += 1
			if leg >= legs:
				win()
			return
		out_t = 0.0 if inside else out_t + delta
		if out_t > 1.6:
			_lost()
		return
	# Waiting at a stop: on he goes once you are with him.
	pony_face(player.global_position)
	if inside:
		_go(leg)


func reset_round() -> void:
	# Back to the stop he last showed you.
	out_t = 0.0
	walking = false
	pony_to(stops[_stop(maxi(leg - 1, 0))], speed)
	presenting = 1.5


func make_easier() -> void:
	ring_r = 5.0
	ring.scale = Vector3(5.2, 1.0, 5.2)
	speed = 2.4


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
	if phase != &"play":
		return {"to": player.global_position}
	var p: Vector3 = pony.global_position
	if not want_win and walking and flat(player.global_position, p) < ring_r:
		_bot_seen_walk = true
	if _bot_seen_walk and not want_win:
		return {"to": her_start + Vector3(0, 0, -20)}
	if flat(player.global_position, p) < 1.6:
		return {"to": Vector3.INF, "look": p + Vector3(0, 1.0, 0)}
	return {"to": p, "speed": 6.0, "look": p + Vector3(0, 1.0, 0)}


# --- pieces ---------------------------------------------------------------------------

## He turns round and you are not there: back to the last stop.
func _lost() -> void:
	pony_act(&"startle")
	say("Y'all keep up now!")
	fail()


func _go(i: int) -> void:
	walking = true
	out_t = 0.0
	var fast := i >= 2
	if fast:
		# He cannot wait to show you the rest: up he rears, and he gallops it.
		scene_cue(&"whoosh_by", -8.0, 1.2)
		puff(on_ground(pony.global_position) + Vector3(0, 0.2, 0), 1.6, Color(0.85, 0.72, 0.5, 0.9))
		show_mood(&"grin", 3.0)
	if i == STOPS:
		say("One more time, partner!")
	pony_to(stops[_stop(i)], speed * (2.0 if i >= STOPS else (1.75 if fast else 1.0)))


## Round the four, then across the middle and back.
func _stop(i: int) -> int:
	return i if i < STOPS else [1, 3, 0][(i - STOPS) % 3]


func _arrive() -> void:
	walking = false
	presenting = 1.2 if leg < STOPS else 0.7
	var m := marks[_stop(leg)]
	pony_face(m.global_position)
	pony_act(&"rear")
	sound(&"sparkle", m.global_position)
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3(1.2, 1.2, 1.2), 0.15)
	tw.tween_property(m, "scale", Vector3.ONE, 0.25)


func _follow_ring() -> void:
	if pony != null:
		ring.global_position = on_ground(pony.global_position) + Vector3(0, 0.05, 0)


## Appleloosa, in four props: a cactus, the water tower, an apple cart, the town sign.
## A cactus, a water tower, an apple cart, the town sign, each turned to face the tour.
func _landmark(i: int, at: Vector3, front: Vector3) -> Node3D:
	return model([&"cactus", &"water_tower", &"apple_cart", &"town_sign"][i], at, 1.0, front)
