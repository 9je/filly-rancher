extends "res://char_games/char_game.gd"
## MINUETTE: lost again on her way home to Canterlot. Far off, a lamppost glows over a bit of
## white stone road. She shows it: turns about, lost, until a warm lantern-light drifts up;
## she trails after it, then it floats over to you and becomes YOUR lantern, a warm pool of
## light on the ground around you. Then you: lead her to the lamppost. She follows while she
## stands in your light; walk too fast and she drops out of it, sits down lost (soft fail)
## and waits for the light to come back to her. Three times on the way the lantern takes it into its head to go
## off by itself: she stops where she is, in the dark, and you run it down (touch it and it is
## yours again) and bring it back to her. Onto the road = win.

const LIGHT := 4.5
const HER_SPEED := 2.7
## Out of the light this long before she is lost: it goes red and flickers first (2026-12-24: you run at two and a half
## times her walk, and she was lost in the one frame, behind your back).
const GUTTER := 1.00

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
var goal := Vector3.ZERO
var lantern: OmniLight3D
var lamp: Node3D
## Round her when she has lost your light: come back here (playtest 2026-12-21 N33, "Minuet is
## confusing": the light had no lantern, and nothing said where she was wanted or waited).
var her_ring: Node3D
var pool: Decal
var ring: Node3D
var lost := true
## She has stood in your light once (before that she just waits; nothing to fail yet).
var met := false
var follow_t := 0.0
var light := LIGHT
var her_speed := HER_SPEED


var _dim := 0.0
## How often it has been off, and how much of the way is left when it goes.
var strays := 0
const GOES := [0.74, 0.46, 0.2]


## Off by itself: 0 not yet, 1 flying, 2 back with you.
var stray := 0
var stray_t := 0.0
var stray_from := Vector3.ZERO
var stray_to := Vector3.ZERO


func begin() -> void:
	timeout = 44.0
	show_seconds = 4.5


func arena_size() -> float:
	return 6.0


## (She is behind you, and it is she you must not lose.)
func stands_back() -> float:
	return 6.0


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, dist)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(arena_size())
	if flat(home, pony.global_position) > 0.5:
		pony_to(home, 4.0)
	var to_p := player.global_position - home
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	goal = _goal_spot()
	# The bit of Canterlot road: white stones, a lamppost with a warm lamp.
	var road := (goal - home).normalized()
	var rside := Vector3(-road.z, 0, road.x)
	for k in 5:
		model(&"flagstones", goal + road * (k * 1.0), 1.0, road * (1.0 if k % 2 == 0 else -1.0))
	# Stepping stones all the way from her to the lamp: this way.
	var k2 := 2.4
	var far := flat(home, goal)
	while k2 < far - 1.6:
		model(&"step_stone", on_ground(home + road * k2 + rside * (0.25 if int(k2 / 1.9) % 2 == 0 else -0.25)), 1.0, road)
		k2 += 1.9
	var post := goal + rside * 1.4
	model(&"lamp_post", on_ground(post), 1.0, -road)
	# The lantern and its pool of light.
	lantern = OmniLight3D.new()
	lantern.light_color = Color(1.0, 0.8, 0.45)
	lantern.light_energy = 2.2
	lantern.omni_range = LIGHT * 1.6
	lantern.shadow_enabled = false
	add_child(lantern)
	lamp = model(&"lantern", home, 1.0)
	lamp.reparent(lantern)
	lamp.position = Vector3(0, -0.35, 0)
	lantern.global_position = home + right * 3.0 + Vector3(0, 1.6, 0)
	pool = ground_cue(lantern.global_position, Color(1.0, 0.85, 0.4, 0.55), 1.0, 0.9)
	pool.visible = false


## The road ~16 m away, on open ground with a clear walk to it (another bearing if not).
func _goal_spot() -> Vector3:
	# The long way home if there is one (2026-12-24: 16 m was a 13 s game).
	for far: float in [22.0, 16.0]:
		for a in [0.0, 0.6, -0.6, 1.2, -1.2, 2.0, -2.0, PI]:
			var d := right.rotated(Vector3.UP, a)
			var g := open_spot(home + d * far, 1.5, 4.0)
			if open_line(home, g):
				return g
	return open_spot(home + right * 16.0, 1.5)


func _place_pool(at: Vector3) -> void:
	pool.visible = true
	pool.global_position = on_ground(at)
	pool.scale = Vector3(light, 1, light)


func demo(_delta: float, s: float) -> void:
	# Lost: she turns this way and that; the light drifts up; she trails after it; it goes to you.
	if s < 1.2:
		pony_face(pony.global_position + right.rotated(Vector3.UP, s * 4.0))
		lantern.global_position = home + right * 3.0 + Vector3(0, 1.6 + sin(s * 3.0) * 0.2, 0)
	elif s < 2.6:
		var k := (s - 1.2) / 1.4
		lantern.global_position = home + right * lerpf(3.0, 4.5, k) + Vector3(0, 1.6, 0)
		_place_pool(lantern.global_position)
		pony_to(home + right * 2.0, 1.6)
	else:
		var k := clampf((s - 2.6) / 1.6, 0.0, 1.0)
		if k < 1.0:
			magic(0.3, [lamp])
		var from := home + right * 4.5 + Vector3(0, 1.6, 0)
		# (Up and over: straight across, it went through the lens.)
		lantern.global_position = from.lerp(player.global_position + Vector3(0, 2.2, 0), k) + Vector3(0, 3.4 * sin(k * PI), 0)
		_place_pool(lantern.global_position)
		# And she looks to where she wants to go.
		if k >= 1.0:
			pony_face(goal)


## Won: home to the lamp with it (over your head it was all there was to see of her).
func outro_step(delta: float) -> void:
	lantern.global_position = lantern.global_position.lerp(goal + Vector3(0, 4.4, 0), 1.0 - exp(-4.0 * delta))
	super(delta)


func start_play() -> void:
	ring = marker(goal, Color(1.0, 0.85, 0.45))
	her_ring = marker(pony.global_position, Color(1.0, 0.95, 0.75))
	say("Light my way to the lamp!")


func step(delta: float, _dist: float) -> void:
	if stray == 1:
		_strayed(delta)
		return
	var over := player.global_position + Vector3(0, 2.2 + sin(t * 3.0) * 0.06, 0)
	lantern.global_position = lantern.global_position.lerp(over, 1.0 - exp(-14.0 * delta))
	_place_pool(player.global_position)
	if strays < GOES.size() and met and not lost and flat(player.global_position, pony.global_position) < light - 0.4 \
			and flat(pony.global_position, goal) < flat(home, goal) * float(GOES[strays]):
		_off_it_goes()
		return
	var d := flat(player.global_position, pony.global_position)
	if flat(pony.global_position, goal) < 2.6:
		win()
		return
	# At its edge the light gutters, and she calls: wait for her.
	var edge := met and not lost and d > light - 0.4
	if edge and _dim <= 0.0:
		scene_cue(&"fall_whistle", -8.0, 2.2)
		# (She is behind you, where you can not see how far.)
		if misses < 3:
			say("Wait for me!")
		pony_act(&"look")
	_dim = _dim + delta if edge else 0.0
	GroundCueScript.set_color(pool, Color(1.0, 0.45, 0.2, 0.55) if edge else Color(1.0, 0.85, 0.4, 0.55))
	lantern.light_energy = 2.2 * (0.45 + 0.4 * absf(sin(t * 23.0))) if edge else 2.2
	if d > light + 0.3 and (lost or _dim > GUTTER):
		if not lost:
			lost = true
			pony_to(pony.global_position, 1.0)
			pony_act(&"sit")
			if met:
				fail()
		pool.modulate.a = 0.35
		her_ring.visible = true
		her_ring.global_position = on_ground(pony.global_position)
		return
	pool.modulate.a = 0.55
	her_ring.visible = false
	if lost:
		lost = false
		met = true
		pony_act(&"hop")
	follow_t -= delta
	if follow_t <= 0.0:
		follow_t = 0.25
		var back := pony.global_position - player.global_position
		back.y = 0.0
		var at := player.global_position + (back.normalized() if back.length() > 0.1 else -dir) * 1.6
		if flat(at, pony.global_position) > 0.3:
			# dash_to stops 0.6 m short: aim just past where she should stand.
			pony_to(at + (at - pony.global_position).normalized() * 0.5, her_speed)


func _off_it_goes() -> void:
	stray = 1
	strays += 1
	if strays > 1:
		say("Oh, not again!")
	stray_t = 0.0
	stray_from = lantern.global_position
	var way := ((goal - pony.global_position) * Vector3(1, 0, 1)).normalized()
	stray_to = Vector3.INF
	for turn: float in [1.3, -1.3, 1.8, -1.8, 0.8, -0.8, 2.6]:
		var p := player.global_position + way.rotated(Vector3.UP, turn) * 8.0
		if is_open(p, 1.0) and open_line(player.global_position, p) and not under_tree(p, 2.4):
			stray_to = on_ground(p)
			break
	if stray_to == Vector3.INF:
		stray_to = open_spot(player.global_position + way * 6.0, 1.0, 4.0)
	lost = true
	met = false
	pony_to(pony.global_position, 1.0)
	pony_act(&"startle")
	show_mood(&"oh", 2.0)
	scene_cue(&"fall_whistle", -8.0, 1.6)
	her_ring.global_position = on_ground(pony.global_position)


## Bobbing off over the grass like a firefly, and round and round where it stops.
func _strayed(delta: float) -> void:
	stray_t += delta
	var k := smoothstep(0.0, 1.0, minf(stray_t / 1.3, 1.0))
	var ring_at := Vector3(cos(stray_t * 2.6), 0, sin(stray_t * 2.6)) * 0.9 * k
	lantern.global_position = stray_from.lerp(stray_to + Vector3(0, 1.7, 0), k) + ring_at + Vector3(0, 0.25 * sin(stray_t * 7.0), 0)
	_place_pool(lantern.global_position)
	if int(stray_t / 0.2) != int((stray_t - delta) / 0.2):
		glint(lantern.global_position, Color(1.0, 0.85, 0.4))
	if stray_t > 0.9 and flat(player.global_position, lantern.global_position) < 1.7:
		stray = 2
		her_ring.visible = true
		sound(&"sparkle", lantern.global_position)
		burst(lantern.global_position, Color(1.0, 0.85, 0.4), 12, 0.0)
		jolt(0.08)


func reset_round() -> void:
	sound(&"ui_back")


func make_easier() -> void:
	light = LIGHT + 1.5
	her_speed = HER_SPEED + 0.8


func bot(want_win: bool) -> Dictionary:
	if goal == Vector3.ZERO:
		return {}
	if phase == &"show":
		return {}
	if stray == 1:
		return {"to": stray_to}
	var past := goal + (goal - home).normalized() * 2.0
	if not want_win:
		if not met:
			return {"to": pony.global_position}
		return {"to": past}
	if flat(player.global_position, pony.global_position) > 3.0:
		return {"to": pony.global_position}
	return {"to": past, "speed": 2.2}
