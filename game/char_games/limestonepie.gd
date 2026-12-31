extends "res://char_games/char_game.gd"
## LIMESTONE PIE: rock smashing day on the rock farm. Gallop into the round boulder and it goes
## rolling off the way you hit it; steer it, bump it again, and it goes through her stacks like
## a bowling ball, stones and crystals flying. At the back, roped off, stands HOLDER'S BOULDER,
## and nopony touches that: hit it and she stomps, one stack goes back up and your boulder is
## put back (soft fail). First the loose stacks, then a rack of them to bowl down in one go, and last the ones
## that stand right round the thing you may not touch.
## SHOW: she rams the boulder herself and flattens a stack. No button: your run is the shove.

const LookHere := preload("res://world/look_here.gd")
const FIELD := 6.3
const BALL := 0.7
const HOLDER := 1.45
const STACK := 0.7
const DRAG := 2.6
## With nothing left standing ahead of it, it is soon at rest: you stood and watched it roll 23 s of a game (2026-12-25).
const SPENT := 7.0
const MAX := 10.5
const CRYSTALS: Array[Color] = [Color(0.45, 0.9, 1.0), Color(1.0, 0.5, 0.85), Color(1.0, 0.8, 0.3), Color(0.6, 1.0, 0.55)]

var c := Vector3.ZERO
## From the middle toward where you came from.
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var ball: Node3D
var ball_at := Vector3.ZERO
var vel := Vector3.ZERO
var ball_home := Vector3.ZERO
var ball_cue: Decal
var egg: Node3D
var egg_at := Vector3.ZERO
## One per stack: {"at", "parts", "up", "fuse"}
var stacks: Array[Dictionary] = []
var waves: Array = []
var wave_i := 0
var shove := 1.0
var assist := 20.0
var seat := Vector3.ZERO
var _cool := 0.0
## Still on the way you sent it. (What comes back off a bank or a trunk and rolls into Holder's Boulder is no fault of yours.)
var _sent := false
var _dust := 0.0
var _rest := 0.0
var _run := 0
var _built := false
var _demo := 0


func begin() -> void:
	timeout = 48.0
	show_seconds = 5.0
	assist = by_tier(32.0, 25.0, 19.0)
	shove = by_tier(1.0, 1.05, 1.1)


func arena_size() -> float:
	return FIELD


## (Where the boulder will go, past the boulder.)
func stands_back() -> float:
	return 6.5


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, show_dist(dist))


func _at(r: float, f: float) -> Vector3:
	return on_ground(c + right * r + dir * f)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	c = arena(arena_size())
	var to_p := player.global_position - c
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	# At the back edge, past the two racks: straight up the middle is the one way not to go,
	# and there is no room behind it for your boulder to get lost in.
	egg_at = _at(0.0, -4.7)
	egg = model(&"holders_boulder", egg_at, 1.0, dir)
	# Solid, so you go round it too.
	var body := StaticBody3D.new()
	body.collision_layer = PROPS_MASK
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.25
	cyl.height = 2.4
	cs.shape = cyl
	body.add_child(cs)
	add_child(body)
	body.global_position = egg_at + Vector3(0, 1.2, 0)
	gives_way(body)
	# The field's edge: a low earth bank the boulder rolls back off.
	for k in 24:
		var a := TAU * k / 24.0
		var out := Vector3(cos(a), 0, sin(a))
		var p := c + out * (FIELD + 0.95)
		if is_open(p, 0.4):
			model(&"earth_bank", on_ground(p), 0.98, out)
	# Two or three loose ones, then the rack: a triangle, its point toward you.
	var loose: Array = by_tier([Vector2(-2.6, 0.2), Vector2(3.4, 0.8)],
		[Vector2(-3.4, 1.4), Vector2(3.8, 0.6), Vector2(-3.0, -3.0)],
		[Vector2(-3.8, 1.4), Vector2(4.0, 0.8), Vector2(3.2, -3.2)])
	var rack := func(at: Vector2, rows: int) -> Array:
		var out := []
		for r in rows:
			for i in r + 1:
				out.append(at + Vector2((i - r * 0.5) * 1.25, -r * 1.1))
		return out
	waves = [loose, rack.call(Vector2(3.0, 0.4), 2) if tier == 0 else rack.call(Vector2(3.0, 0.4), 3),
		rack.call(Vector2(-3.0, 0.4), 3),
		# And last the ones built right up against Holder's Boulder.
		by_tier([Vector2(-2.75, -4.0), Vector2(2.75, -4.0), Vector2(0.0, -1.7)],
			[Vector2(-2.75, -4.0), Vector2(2.75, -4.0), Vector2(-1.7, -2.2), Vector2(1.7, -2.2)],
			[Vector2(-2.7, -4.4), Vector2(2.7, -4.4), Vector2(-1.9, -2.5), Vector2(1.9, -2.5), Vector2(0.0, -1.7)])]
	ball_home = open_spot(_at(-1.2 if tier == 0 else 0.0, 4.0), 0.9, 2.0)
	ball = model(&"ram_boulder", ball_home, 1.0)
	ball_cue = ground_cue(ball_home, Color(1.0, 0.8, 0.35), 1.3, 1.3)
	_put_ball(ball_home)
	seat = open_spot(_at(-4.0, FIELD + 1.6), 0.8, 3.0)
	_set_wave(0)
	pony_to(ball_home + dir * 2.4, 5.0)


func _put_ball(at: Vector3) -> void:
	ball_at = on_ground(at)
	vel = Vector3.ZERO
	ball.global_position = ball_at + Vector3(0, BALL - 0.05, 0)


# --- stacks ---------------------------------------------------------------------------

func _set_wave(i: int) -> void:
	wave_i = i
	stacks.clear()
	for k in (waves[i] as Array).size():
		var v: Vector2 = waves[i][k]
		var at := open_spot(_at(v.x, v.y), 0.6, 2.0)
		# Never on top of the boulder where it lies now.
		if flat(at, ball_at) < BALL + STACK + 0.5:
			at = on_ground(at + (at - ball_at).normalized() * 1.0)
		stacks.append({"at": at, "parts": [], "up": false, "fuse": -1.0, "color": CRYSTALS[(k + i) % CRYSTALS.size()]})
		_raise(stacks[-1], 0.08 * k)


## Its stones drop in one on another, then the crystal.
func _raise(s: Dictionary, wait := 0.0) -> void:
	s["up"] = true
	s["fuse"] = -1.0
	var parts: Array[Node3D] = []
	var y := 0.2
	var turn := randf() * TAU
	for id: StringName in [&"cairn_a", &"cairn_b", &"cairn_c", &"geode"]:
		var at: Vector3 = (s["at"] as Vector3) + Vector3(0, y, 0)
		var n := model(id, at + Vector3(0, 2.2, 0), 1.15 if id != &"geode" else 1.25)
		n.rotation.y = turn + parts.size() * 1.3
		n.scale *= 0.05
		if id == &"geode":
			tint(n, s["color"], 0.6)
		var big := 1.15 if id != &"geode" else 1.25
		var tw := n.create_tween()
		tw.tween_interval(wait + parts.size() * 0.07)
		tw.tween_property(n, "scale", Vector3.ONE * big, 0.1)
		tw.parallel().tween_property(n, "global_position", at, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(n, "scale", Vector3(big * 1.12, big * 0.85, big * 1.12), 0.05)
		tw.tween_property(n, "scale", Vector3.ONE * big, 0.12)
		parts.append(n)
		y += {&"cairn_a": 0.5, &"cairn_b": 0.45, &"cairn_c": 0.22, &"geode": 0.0}[id]
	s["parts"] = parts


## Down it goes, the way the boulder was travelling; its stones take the next stack with them.
func _smash(s: Dictionary, push: Vector3) -> void:
	s["up"] = false
	s["fuse"] = -1.0
	var at: Vector3 = s["at"]
	var way := push
	way.y = 0.0
	way = way.normalized() if way.length() > 0.2 else dir
	var k := 0
	for n: Node3D in s["parts"]:
		k += 1
		var out := way.rotated(Vector3.UP, randf_range(-0.9, 0.9)) * randf_range(1.4, 3.2)
		var land := on_ground(n.global_position + out) + Vector3(0, 0.15, 0)
		var top := n.global_position.lerp(land, 0.5) + Vector3(0, 0.7 + 0.45 * k, 0)
		var secs := 0.24 + 0.05 * k
		var tw := n.create_tween()
		tw.tween_property(n, "global_position", top, secs).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(n, "rotation", n.rotation + Vector3(randf_range(2, 5), 2, randf_range(-4, 4)), secs * 2.0)
		tw.tween_property(n, "global_position", land, secs).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_interval(0.5)
		tw.tween_property(n, "scale", Vector3.ONE * 0.05, 0.3)
		tw.tween_callback(n.queue_free)
	s["parts"] = []
	for j in 5:
		puff(at + Vector3(randf_range(-0.6, 0.6), 0.3 + 0.2 * j, randf_range(-0.6, 0.6)), 1.3, Color(0.86, 0.83, 0.8, 0.85), 0.6, 0.55)
	for j in 8:
		var g := glow_sprite(&"star", at + Vector3(0, 1.2, 0), 0.45, (s["color"] as Color).lightened(0.25))
		var a := TAU * j / 8.0
		var tw2 := g.create_tween()
		tw2.tween_property(g, "global_position", at + Vector3(cos(a) * 1.6, 1.5 + 0.8 * (j % 2), sin(a) * 1.6), 0.4).set_ease(Tween.EASE_OUT)
		tw2.parallel().tween_property(g, "scale", Vector3.ONE * 0.05, 0.45)
		tw2.tween_callback(g.queue_free)
	# Each one in a run rings higher.
	_run += 1
	sound(&"delivery_thud", at)
	sound(StringName("dig_gem_%d" % clampi(_run, 1, 9)), at)
	for o in stacks:
		if o["up"] and float(o["fuse"]) < 0.0 and flat(o["at"], at) < 1.6 and vel.length() > 2.0:
			o["fuse"] = 0.13
			o["push"] = way


# --- the boulder ----------------------------------------------------------------------

## How far to turn from `way` to be aimed at a stack that is within `deg` of it (0 if none is).
func _toward_stack(way: Vector3, deg: float) -> float:
	var best := deg_to_rad(deg)
	var turn := 0.0
	for s in stacks:
		if not s["up"]:
			continue
		var to: Vector3 = s["at"] - ball_at
		to.y = 0.0
		var a := way.signed_angle_to(to.normalized(), Vector3.UP)
		if absf(a) < best and not _egg_between(ball_at, s["at"]):
			best = absf(a)
			turn = a
	return turn


## Is any stack still up within a wide fan of where it is rolling?
func _toward_ahead() -> bool:
	for s in stacks:
		if s["up"]:
			var to: Vector3 = s["at"] - ball_at
			to.y = 0.0
			if absf(vel.angle_to(to)) < 0.6:
				return true
	return false


## Shoved along `way` at `speed`, drawn a little toward a stack it is nearly aimed at.
func _ram(way: Vector3, speed: float) -> void:
	var turn := _toward_stack(way, assist)
	vel = way.rotated(Vector3.UP, turn * 0.9) * minf(speed, MAX)
	_run = 0
	_cool = 0.3
	_sent = true
	sound(&"delivery_thud", ball_at)
	puff(ball_at - way * 0.6 + Vector3(0, 0.6, 0), 1.2, Color(1, 0.97, 0.88, 0.9), 0.2, 0.3)
	for k in 4:
		puff(ball_at + Vector3(randf_range(-0.5, 0.5), 0.15, randf_range(-0.5, 0.5)), 0.9, Color(0.8, 0.74, 0.62, 0.8), 0.4, 0.5)
	var tw := ball.create_tween()
	tw.tween_property(ball, "scale", Vector3(1.12, 0.9, 1.12), 0.05)
	tw.tween_property(ball, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _egg_between(a: Vector3, b: Vector3) -> bool:
	var p := Geometry2D.get_closest_point_to_segment(Vector2(egg_at.x, egg_at.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
	return p.distance_to(Vector2(egg_at.x, egg_at.z)) < HOLDER + BALL + 0.15


## Rolls it on for a frame. True if it ran into Holder's Boulder.
func _roll(delta: float) -> bool:
	var hit := false
	# The field dips a little: near its edge the boulder eases back in, so you can always get
	# round behind it.
	var rim := ball_at - c
	rim.y = 0.0
	if rim.length() > FIELD - 1.5:
		vel -= rim.normalized() * (DRAG + 1.2) * delta
	# Nor does it come to rest up against Holder's Boulder.
	var by := ball_at - egg_at
	by.y = 0.0
	if by.length() < HOLDER + BALL + 1.5:
		vel += by.normalized() * (DRAG + 1.6) * delta
	var sp := vel.length()
	# On the roll it leans a touch toward a stack just off its line.
	if sp > 1.5:
		var lean := _toward_stack(vel.normalized(), assist)
		vel = vel.rotated(Vector3.UP, clampf(lean, -0.9 * delta, 0.9 * delta))
	if sp > 0.02:
		var go := vel * delta
		if sp > 0.6 and not is_open(ball_at + go + vel.normalized() * 0.3, 0.45):
			# A trunk or a wall: back off it, toward the open field (and out of it, if it is in).
			var back := (c - ball_at)
			back.y = 0.0
			back = back.normalized()
			if vel.dot(back) < sp * 0.7:
				vel = (back * 1.4 - vel.normalized() * 0.6).normalized() * clampf(sp * 0.6, 1.5, MAX)
				sound(&"delivery_thud", ball_at)
				puff(ball_at + Vector3(0, 0.6, 0), 1.0, Color(0.86, 0.83, 0.8, 0.8), 0.3, 0.4)
				sp = vel.length()
				_sent = false
			go = back * sp * delta
		ball_at = on_ground(ball_at + go)
		ball.global_basis = (Basis(Vector3.UP.cross(vel.normalized()), sp * delta / BALL) * ball.global_basis).orthonormalized() * Basis.from_scale(ball.scale)
		vel = vel.normalized() * maxf(0.0, sp - (DRAG if _toward_ahead() else DRAG + SPENT) * delta)
		_dust -= delta * sp
		if _dust <= 0.0 and sp > 2.0:
			_dust = 0.9
			puff(ball_at + Vector3(0, 0.12, 0), 0.9, Color(0.8, 0.74, 0.62, 0.7), 0.35, 0.5)
	ball.global_position = ball_at + Vector3(0, BALL - 0.05, 0)
	ball_cue.global_position = ball_at
	ball_cue.visible = sp < 2.5 and phase == &"play"
	rim = ball_at - c
	rim.y = 0.0
	# Holder's Boulder.
	var off := ball_at - egg_at
	off.y = 0.0
	if off.length() < HOLDER + BALL:
		var n := off.normalized() if off.length() > 0.05 else dir
		# A graze off the rope is let go; square on is not.
		hit = _sent and -vel.dot(n) > 2.4
		ball_at = on_ground(egg_at + n * (HOLDER + BALL + 0.02))
		vel = vel.bounce(n) * 0.6 if vel.dot(n) < 0.0 else vel
	# The bank sends it back in.
	elif rim.length() > FIELD:
		var n := rim.normalized()
		ball_at = on_ground(c + n * (FIELD - 0.02))
		if vel.dot(n) > 0.0:
			vel = vel.bounce(n) * 0.7
			_sent = false
			if sp > 2.0:
				sound(&"delivery_thud", ball_at)
				puff(ball_at + n * 0.5 + Vector3(0, 0.3, 0), 1.0, Color(0.86, 0.83, 0.8, 0.8), 0.3, 0.4)
	for s in stacks:
		if not s["up"]:
			continue
		if float(s["fuse"]) >= 0.0:
			s["fuse"] = float(s["fuse"]) - delta
			if float(s["fuse"]) <= 0.0:
				_smash(s, s["push"])
		elif flat(s["at"], ball_at) < BALL + STACK and vel.length() > 0.9:
			_smash(s, vel)
			vel *= 0.9
			# (It has done what you sent it for. The one stack that stands straight before Holder's Boulder could not be hit at all
			# without rolling on into it: 33 times in one game, never won, 2026-12-30.)
			_sent = false
	return hit


# --- show -----------------------------------------------------------------------------

func demo_focus() -> Vector3:
	return c + dir * 1.5 + Vector3(0, 1.0, 0) if _built else Vector3.INF


func demo(delta: float, st: float) -> void:
	_roll(delta)
	var to: Vector3 = stacks[0]["at"] - ball_home
	to.y = 0.0
	to = to.normalized()
	if _demo == 0 and st >= 0.1:
		_demo = 1
		say("Rock smashing day!")
		pony_to(ball_home - to * 2.8, 6.0)
	elif _demo == 1 and (st >= 1.7 or not pony.call("is_dashing")) and st > 0.4:
		_demo = 2
		pony.global_position = on_ground(ball_home - to * 2.6) + Vector3(0, 0.05, 0)
		pony_face(ball_home)
		pony_to(ball_home, 6.5)
	elif _demo == 2 and flat(pony.global_position, ball_at) < BALL + 0.75:
		_demo = 3
		_ram(to, 7.5)
		pony_act(&"rear")
	elif _demo == 3 and st >= 3.9:
		_demo = 4
		pony_face(egg_at)
		say("But NEVER the fenced one.")
		pony_to(seat, 5.0)


func start_play() -> void:
	pony_to(seat, 5.0)
	if flat(ball_at, ball_home) > 0.4:
		_hop_home()
	_set_again()
	LookHere.at(self, ball_at)


## The show's stack back up for you.
func _set_again() -> void:
	for s in stacks:
		if not s["up"]:
			_raise(s)


## The boulder hops back to where it starts.
func _hop_home() -> void:
	vel = Vector3.ZERO
	puff(ball_at + Vector3(0, 0.5, 0), 1.6, Color(0.86, 0.83, 0.8, 0.9), 0.4, 0.45)
	_put_ball(ball_home)
	puff(ball_at + Vector3(0, 0.5, 0), 1.6, Color(0.86, 0.83, 0.8, 0.9), 0.4, 0.45)


# --- play -----------------------------------------------------------------------------

func step(delta: float, _dist: float) -> void:
	if pony != null and not pony.call("is_dashing"):
		pony_face(ball_at)
	_cool = maxf(0.0, _cool - delta)
	var p := player.global_position
	var off := ball_at - p
	off.y = 0.0
	var d := off.length()
	if d < BALL + 0.5 and p.y - ball_at.y < 0.9:
		var way := off.normalized() if d > 0.05 else way_of(player)
		var pv: Vector3 = player.get(&"velocity")
		pv.y = 0.0
		var into := pv.dot(way)
		if _cool <= 0.0 and into > 1.2 and into > vel.dot(way) - 0.5:
			# Where you are going counts for more than the exact spot you hit it.
			_ram((way * 0.45 + pv.normalized() * 0.55).normalized(), (3.4 + pv.length() * 1.15) * shove)
		else:
			ball_at = on_ground(p + way * (BALL + 0.5))
	if _roll(delta):
		_touched()
		return
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			_set_wave(wave_i + 1)
			if wave_i + 1 == waves.size():
				say("Easy now. Mind the Boulder.")
				pony_act(&"startle")
		return
	for s in stacks:
		if s["up"]:
			return
	pony_act(&"hop")
	if wave_i + 1 >= waves.size():
		say("Ha! Now THAT'S rock farming.")
		win()
		return
	if stacks.size() >= 3 and _run >= stacks.size():
		say("Hmph. Not bad.")
	_rest = 0.7


## Holder's Boulder rocks on its nest and everything stops.
func _touched() -> void:
	var tw := egg.create_tween()
	for k in 4:
		var a := 0.09 * pow(0.6, k)
		tw.tween_property(egg, "rotation:z", a, 0.07)
		tw.tween_property(egg, "rotation:z", -a, 0.07)
	tw.tween_property(egg, "rotation:z", 0.0, 0.07)
	sound(&"boom_fall", egg_at)
	say("NOT Holder's Boulder!")
	fail()


func reset_round() -> void:
	pony_act(&"rear")
	_hop_home()
	_run = 0
	# (Twice she puts a stack back. After that the boulder going home is enough: somebody new to it touched it eight times,
	# a stack up for every one down, 100 s, 2026-12-25.)
	if misses > 2 and tier < 2:
		return
	for s in stacks:
		if not s["up"] and _rest <= 0.0:
			_raise(s)
			break


func make_easier() -> void:
	assist = 38.0


var _bot_way := 0.0
var _bot_go := false


func count() -> String:
	return "%d/%d" % [stacks.filter(func(s: Dictionary) -> bool: return not s["up"]).size(), stacks.size()] if phase == &"play" and not stacks.is_empty() else ""


func task() -> String:
	if phase == &"play" and wave_i > 0 and wave_i + 1 >= waves.size():
		return "Hit stacks, not the fenced rock"
	return "Run into the boulder, hit stacks"


func bot(want_win: bool) -> Dictionary:
	if not _built or phase != &"play":
		return {"to": c if _built and not _show_live else Vector3.INF}
	var p := player.global_position
	var aim := Vector3.INF
	if not want_win:
		aim = egg_at
	else:
		var near := INF
		for s in stacks:
			if s["up"] and not _egg_between(ball_at, s["at"]) and flat(s["at"], ball_at) < near:
				near = flat(s["at"], ball_at)
				aim = s["at"]
		if aim == Vector3.INF:
			# The egg is in the way of them all: round it, toward the stacks' side.
			for s in stacks:
				if s["up"]:
					var a: Vector3 = ball_at - egg_at
					var b: Vector3 = s["at"] - egg_at
					a.y = 0.0
					b.y = 0.0
					aim = egg_at + a.normalized().rotated(Vector3.UP, 0.75 * signf(a.signed_angle_to(b, Vector3.UP))) * 4.2
					break
	if aim == Vector3.INF:
		return {"to": Vector3.INF}
	var to := aim - ball_at
	to.y = 0.0
	to = to.normalized()
	if vel.length() > 3.0:
		_bot_go = false
		return {"to": Vector3.INF}
	var from := p - ball_at
	from.y = 0.0
	var behind := -to
	# Lined up behind it: through it.
	var lined := from.normalized().dot(behind)
	# (And then goes, as a hand on the stick would, not hunting for the perfect line.)
	if not _bot_go and lined > 0.92 and from.length() < 4.5:
		# Pull up first, so the run at it is straight.
		var pv: Vector3 = player.get(&"velocity")
		pv.y = 0.0
		if (pv - to * pv.dot(to)).length() > 1.6:
			return {"to": Vector3.INF}
	_bot_go = from.length() < 4.5 and lined > (0.6 if _bot_go else 0.92)
	if _bot_go:
		return {"to": ball_at + to * 0.6}
	# Else round it, out of touch, to a run-up's length behind.
	var ang := from.signed_angle_to(behind, Vector3.UP)
	# One way round, kept: near straight opposite, the shorter way flips from frame to frame.
	if absf(ang) > 2.4 and _bot_way != 0.0:
		ang = absf(ang) * _bot_way
	_bot_way = signf(ang)
	if absf(ang) > 0.5:
		return {"to": ball_at + from.normalized().rotated(Vector3.UP, clampf(ang, -0.6, 0.6)) * 2.3}
	return {"to": ball_at + behind * 2.3 if flat(ball_at + behind * 2.3, p) > 0.4 else ball_at + to * 0.6}
