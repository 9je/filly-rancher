extends "res://char_games/char_game.gd"
## BRAEBURN: "Welcome to Appleloosa!" He gives his whole tour: a cactus, a water tower, an apple
## cart, the town sign. A ring travels with him; stay inside it while he trots between stops.
## At each stop he shows off the landmark and waits for you before going on. Drift out of his
## ring for long, or be outside it when he arrives, and he loses you: back to the last stop (soft miss).
## SHOW: he trots to the first landmark, ring and all, and presents it.

const STOPS := 4

var her_start := Vector3.ZERO
var stops: Array[Vector3] = []
var marks: Array[Node3D] = []
var ring: MeshInstance3D
var ring_r := 3.3
var speed := 3.0
var leg := 0
var walking := false
var presenting := 0.0
var out_t := 0.0
var _shown := 0
var _bot_seen_walk := false


var _set_up := false


func begin() -> void:
	pass


## Setup waits for the first frame: by then everything is in the tree and positions are real.
func _process_game(delta: float, dist: float) -> void:
	if not _set_up:
		_set_up = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	show_seconds = 6.0
	timeout = 30.0
	if pony != null:
		pony.set(&"scene_hold", true)
	her_start = pony.global_position if pony != null else Vector3.ZERO
	var toward := player.global_position - her_start
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.BACK
	var across := toward.cross(Vector3.UP)
	var plan := [[-5.0, 1.0], [-6.0, 7.0], [5.0, 7.0], [5.0, 1.0]]
	for i in STOPS:
		var at := open_spot(her_start + across * plan[i][0] + toward * plan[i][1], 0.8)
		stops.append(at)
		var out := (at - her_start - toward * 4.0)
		out.y = 0.0
		marks.append(_landmark(i, open_spot(at + out.normalized() * 1.8, 1.0)))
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
	var mat := ring.material_override as StandardMaterial3D
	var c := Color(1.0, 0.85, 0.3) if inside or not walking else Color(1.0, 0.35, 0.25)
	mat.albedo_color = c
	mat.emission = c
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
			if leg >= STOPS:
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
	pony_to(stops[maxi(leg - 1, 0)], speed)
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
	if _bot_seen_walk:
		return {"to": her_start + Vector3(0, 0, -20)}
	if flat(player.global_position, p) < 1.6:
		return {"to": Vector3.INF, "look": p + Vector3(0, 1.0, 0)}
	return {"to": p, "speed": 4.0, "look": p + Vector3(0, 1.0, 0)}


# --- pieces ---------------------------------------------------------------------------

## He turns round and you are not there: back to the last stop.
func _lost() -> void:
	pony_act(&"startle")
	say("Y'all keep up now!")
	fail()


func _go(i: int) -> void:
	walking = true
	out_t = 0.0
	pony_to(stops[i], speed)


func _arrive() -> void:
	walking = false
	presenting = 1.2
	var m := marks[mini(leg, STOPS - 1)]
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
func _landmark(i: int, at: Vector3) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	var parts := []
	var green := Color(0.35, 0.65, 0.3)
	var wood := Color(0.6, 0.4, 0.22)
	match i:
		0:
			parts = [[&"cylinder", Vector3(0.45, 2.0, 0.45), green, Vector3(0, 1.0, 0)],
				[&"cylinder", Vector3(0.3, 0.8, 0.3), green, Vector3(0.45, 1.3, 0)],
				[&"cylinder", Vector3(0.3, 0.7, 0.3), green, Vector3(-0.45, 1.0, 0)],
				[&"sphere", Vector3(0.18, 0.18, 0.18), Color(1.0, 0.5, 0.7), Vector3(0, 2.05, 0)]]
		1:
			parts = [[&"cylinder", Vector3(1.4, 1.1, 1.4), wood, Vector3(0, 2.4, 0)],
				[&"cylinder", Vector3(1.6, 0.15, 1.6), wood.darkened(0.3), Vector3(0, 3.0, 0)]]
			for k in 4:
				var a := k * TAU / 4.0 + 0.78
				parts.append([&"box", Vector3(0.12, 1.9, 0.12), wood.darkened(0.2), Vector3(cos(a) * 0.55, 0.95, sin(a) * 0.55)])
		2:
			parts = [[&"box", Vector3(1.6, 0.5, 0.9), wood, Vector3(0, 0.7, 0)],
				[&"cylinder", Vector3(0.7, 0.1, 0.7), wood.darkened(0.4), Vector3(-0.6, 0.35, 0.5)],
				[&"cylinder", Vector3(0.7, 0.1, 0.7), wood.darkened(0.4), Vector3(0.6, 0.35, 0.5)]]
			for k in 6:
				parts.append([&"sphere", Vector3(0.28, 0.28, 0.28), Color(0.9, 0.15, 0.1), Vector3(-0.55 + k * 0.22, 1.05, randf_range(-0.2, 0.2))])
		_:
			parts = [[&"box", Vector3(0.12, 1.8, 0.12), wood, Vector3(-0.7, 0.9, 0)],
				[&"box", Vector3(0.12, 1.8, 0.12), wood, Vector3(0.7, 0.9, 0)],
				[&"box", Vector3(1.8, 0.6, 0.08), Color(0.85, 0.65, 0.35), Vector3(0, 1.5, 0)],
				[&"sphere", Vector3(0.35, 0.35, 0.1), Color(0.9, 0.15, 0.1), Vector3(0, 1.5, 0.06)]]
	for p in parts:
		var m := prop(p[0], p[1], p[2], Vector3.ZERO, 0.3)
		m.reparent(root, false)
		m.position = p[3]
	return root
