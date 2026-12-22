extends "res://char_games/char_game.gd"
## ALOE: bubble bath, spa style. A big round bath with one warm jet welling up in it. Gallop onto
## the jet: it throws you sky high, and you steer in the air and come down like a cannonball.
## Every splash whips the water up into suds, so you aim for the bare patches; the next jet wells
## up somewhere else. The suds slowly sink, so keep going. The lotus candles round the rim light
## as the bath fills with foam; all of them lit = win. Come down outside the bath and a cold gust
## of grass knocks some of your foam flat (soft fail).
## SHOW: she trots in, up she goes, splash. No button: run, fly, splash.

const R := 3.6
const WATER := 0.24
const CELL := 1.12
const LIGHTS := 8
const LAUNCH := 2.7
const DRIFT := 2.3
const PINK := Color(1.0, 0.5, 0.75)
const DULL := Color(0.62, 0.66, 0.78)

var c := Vector3.ZERO
## The bath's floor level (y 0 of the tub): the highest ground under it.
var base := 0.0
var seat := Vector3.ZERO
## One per heap of suds: {"node", "at", "amt", "shown"}
var cells: Array[Dictionary] = []
var candles: Array[Node3D] = []
var lit := 0
var goal := 0.8
var sink := 0.012
var splash := 2.3
var jet := Vector3.INF
var jet_t := 0.0
var jet_life := 6.0
var spout: Node3D
var _spout_tw: Tween
var jet_cue: Decal
## Up on a jet (and not down yet); how long off the ground.
var flying := false
var air_t := 0.0
var _was_up := false
var _up_y := 0.0
var _built := false
var _demo := 0
var _bub_t := 0.0
var _her_down := 0.0


func begin() -> void:
	timeout = 34.0
	show_seconds = 5.2
	show_lens = false
	goal = by_tier(0.74, 0.78, 0.81)
	sink = by_tier(0.010, 0.014, 0.017)
	splash = by_tier(2.1, 2.05, 1.95)
	jet_life = by_tier(7.0, 5.0, 3.8)


func arena_size() -> float:
	return R + 1.2


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, show_dist(dist))
	_suds(delta)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	c = arena(arena_size())
	base = c.y
	for k in 24:
		var a := TAU * k / 24.0
		for q: float in [0.5, 1.0]:
			base = maxf(base, ground(c.x + cos(a) * R * q, c.z + sin(a) * R * q))
	c.y = base
	var to := player.global_position - c
	to.y = 0.0
	to = to.normalized() if to.length_squared() > 0.01 else Vector3.BACK
	GameProps.no_cues(model(&"spa_tub", c, 1.0))
	# Her place is beside the bath, out of your way in.
	var side := to.cross(Vector3.UP)
	seat = open_spot(c + side * (R + 2.7) + to * 0.4, 0.8, 3.0)
	pony_to(seat, 5.0)
	var n := int(R / CELL) + 1
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var at := Vector3((i + 0.5 * absi(j % 2)) * CELL, 0, j * CELL * 0.87)
			if at.length() > R - 0.55:
				continue
			var s := model(&"suds", c + at + Vector3(0, WATER - 0.12, 0), 0.05)
			s.rotation.y = i * 2.1 + j * 1.3
			s.visible = false
			cells.append({"node": s, "at": c + at, "amt": 0.0, "shown": 0.0, "big": 0.92 + 0.12 * float(absi(i * 3 + j) % 4)})
	for k in LIGHTS:
		var a := TAU * k / LIGHTS + 0.2
		var l := model(&"lotus", c + Vector3(cos(a) * 3.89, 0.35, sin(a) * 3.89), 1.0)
		tint(l, DULL)
		candles.append(l)
	spout = model(&"spout", c, 1.0)
	_spout_to(0.0)


# --- suds -----------------------------------------------------------------------------

func _full() -> float:
	var sum := 0.0
	for s in cells:
		sum += float(s["amt"])
	return sum / maxf(1.0, cells.size())


## They swell toward what they hold, with a jelly wobble, and drift on the water.
func _suds(delta: float) -> void:
	for i in cells.size():
		var s := cells[i]
		var amt: float = s["amt"]
		s["shown"] = lerpf(float(s["shown"]), amt, 1.0 - exp(-9.0 * delta))
		var k: float = s["shown"]
		var n: Node3D = s["node"]
		n.visible = k > 0.06
		if n.visible:
			var w := 1.0 + 0.045 * sin(t * 3.1 + i)
			var big := float(s["big"]) * lerpf(0.45, 1.12, k)
			n.scale = Vector3(big * w, big * lerpf(0.5, 1.02, k) * (2.0 - w), big * w)


## A splash at `at`: suds out to `r`, `amount` in the middle, less toward the edge.
func _froth(at: Vector3, r: float, amount: float) -> void:
	for s in cells:
		var d := flat(s["at"], at)
		if d < r:
			s["amt"] = minf(1.0, float(s["amt"]) + amount * lerpf(1.0, 0.55, d / r))


func _splash_fx(at: Vector3, r: float) -> void:
	var top := Vector3(at.x, c.y + WATER, at.z)
	for k in int(6 + r * 5):
		var a := TAU * k / int(6 + r * 5)
		var out := Vector3(cos(a), 0, sin(a))
		# Flecks of foam, not water drops.
		var d := model(&"suds", top, randf_range(0.14, 0.3))
		var tw := d.create_tween()
		var far := top + out * r * randf_range(0.45, 0.9)
		tw.tween_property(d, "global_position", top.lerp(far, 0.55) + Vector3(0, randf_range(0.9, 1.8), 0), 0.24).set_ease(Tween.EASE_OUT)
		tw.tween_property(d, "global_position", far, 0.3).set_ease(Tween.EASE_IN)
		tw.tween_callback(d.queue_free)
	for k in 7:
		var a := TAU * k / 7.0
		puff(top + Vector3(cos(a), 0.15, sin(a)) * r * 0.45, 1.3, Color(1, 1, 1, 0.8), 0.5, 0.5)
	for k in int(3 + r * 2):
		_bubble(top + Vector3(randf_range(-r, r) * 0.5, 0.3, randf_range(-r, r) * 0.5))
	sound(&"scoop_pop", top)
	sound(&"cloud_soft", top)


## One soap bubble, wobbling up and away.
func _bubble(at: Vector3) -> void:
	var b := model(&"bubble", at, randf_range(0.18, 0.5))
	var tw := b.create_tween()
	var up := randf_range(1.6, 3.4)
	var secs := randf_range(1.3, 2.4)
	tw.tween_property(b, "global_position", at + Vector3(randf_range(-0.7, 0.7), up, randf_range(-0.7, 0.7)), secs)
	tw.tween_property(b, "scale", b.scale * 1.3, 0.06)
	tw.tween_callback(b.queue_free)


# --- the jet --------------------------------------------------------------------------

func _open_jet(at: Vector3) -> void:
	jet = Vector3(at.x, c.y + WATER, at.z)
	jet_t = 0.0
	if _spout_tw != null:
		_spout_tw.kill()
	if jet_cue == null:
		jet_cue = ground_cue(jet, PINK, 0.95, 2.0)
	jet_cue.visible = true
	jet_cue.global_position = jet
	spout.visible = true
	spout.global_position = jet - Vector3(0, 0.05, 0)
	_spout_to(0.05)


func _close_jet() -> void:
	jet = Vector3.INF
	if jet_cue != null:
		jet_cue.visible = false


## It wells up, simmering and throwing bubbles, till somepony steps on it.
func _simmer(delta: float) -> void:
	if jet == Vector3.INF:
		return
	jet_t += delta
	var k := clampf(jet_t / 0.5, 0.0, 1.0)
	_spout_to((0.5 + 0.1 * sin(t * 11.0)) * k + 0.03)
	spout.rotation.y += delta * 2.5
	_bub_t -= delta
	if _bub_t <= 0.0:
		_bub_t = 0.16
		_bubble(jet + Vector3(randf_range(-0.4, 0.4), 0.4, randf_range(-0.4, 0.4)))


## The jet stands `h` high: its column stretched, its frothy head riding on top.
func _spout_to(h: float) -> void:
	spout.visible = h > 0.02
	var column := spout.find_child("Column", true, false) as Node3D
	var head := spout.find_child("Head", true, false) as Node3D
	column.scale = Vector3(1.0, maxf(h, 0.02), 1.0)
	head.position.y = h
	head.scale = Vector3.ONE * clampf(0.55 + h * 0.4, 0.55, 1.15)


## Whoosh: the column goes up under her and falls away.
func _blow() -> void:
	var tw := spout.create_tween()
	tw.tween_method(_spout_to, 0.6, 2.7, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_method(_spout_to, 2.7, 0.0, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if _spout_tw != null:
		_spout_tw.kill()
	_spout_tw = tw
	sound(&"boom_launch", spout.global_position)
	for k in 5:
		_bubble(spout.global_position + Vector3(randf_range(-0.5, 0.5), 0.6, randf_range(-0.5, 0.5)))
	_close_jet()


## The barest patch, not right where you are: that is where the next jet comes up, so there is
## always somewhere to fly to.
func _next_jet() -> void:
	var best := c
	var score := -INF
	for s in cells:
		var at: Vector3 = s["at"]
		if flat(at, c) > R - 1.0:
			continue
		var d := flat(at, player.global_position)
		var v := randf() * 0.5 - float(s["amt"]) * 0.6 - absf(d - 3.0) * 0.4 - (3.0 if d < 1.7 else 0.0)
		if v > score:
			score = v
			best = at
	_open_jet(best)


# --- show -----------------------------------------------------------------------------

func demo_focus() -> Vector3:
	return c + Vector3(0, 1.2, 0) if _built else Vector3.INF


func demo(delta: float, st: float) -> void:
	_simmer(delta)
	if _demo == 0:
		_demo = 1
		say("Time for a bubble bath!")
		_open_jet(c)
		pony_to(c, 5.0)
	elif _demo == 1 and (flat(pony.global_position, c) < 0.9 or st > 2.6):
		_demo = 2
		_blow()
		pony_act(&"jump")
		var v := pony.get(&"visuals") as Node3D
		if v != null:
			var tw := v.create_tween()
			tw.tween_property(v, "position:y", 2.6, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(v, "position:y", 0.0, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		_her_down = st + 1.0
	elif _demo == 2 and st >= _her_down:
		_demo = 3
		_splash_fx(pony.global_position, 2.2)
		_froth(pony.global_position, 1.9, 0.8)
		pony_act(&"hop")
	elif _demo == 3 and st >= _her_down + 0.8:
		_demo = 4
		pony_to(seat, 5.0)


# --- play -----------------------------------------------------------------------------

func start_play() -> void:
	var v := pony.get(&"visuals") as Node3D if pony != null else null
	if v != null:
		v.position.y = 0.0
	pony_to(seat, 5.0)
	_next_jet()


func _in_bath(p: Vector3, more := 0.0) -> bool:
	return flat(p, c) < R + more


func step(delta: float, _dist: float) -> void:
	if pony != null and not pony.call("is_dashing"):
		pony_face(player.global_position)
	for s in cells:
		s["amt"] = maxf(0.0, float(s["amt"]) - sink * delta)
	_simmer(delta)
	var p := player.global_position
	var over := p.y - ground(p.x, p.z)
	var up := over > 0.22
	if up:
		air_t += delta
		_up_y = maxf(_up_y, over)
	if _was_up and not up:
		_land(p)
	elif not up and _in_bath(p) and player_speed() > 1.0:
		# Wading kicks up a little of it.
		_froth(p, 0.8, 0.22 * delta)
		if fmod(t, 0.22) < delta:
			puff(Vector3(p.x, c.y + WATER + 0.1, p.z), 0.7, Color(1, 1, 1, 0.7), 0.3, 0.35)
	_was_up = up
	if jet != Vector3.INF:
		if jet_t > 0.35 and flat(p, jet) < 0.95 and over < 1.2:
			_launch()
		elif jet_t > jet_life:
			_close_jet()
			_next_jet()
	elif not flying:
		_next_jet()
	_light()


func _launch() -> void:
	_blow()
	flying = true
	air_t = 0.0
	_up_y = 0.0
	var body := player as CharacterBody3D
	if body != null:
		var g := absf(body.get_gravity().y) if body.get_gravity().length() > 0.1 else 9.8
		body.velocity.y = sqrt(2.0 * g * LAUNCH)
		body.global_position.y += 0.05
		# Mostly up: what is left of your run carries you about half across the bath.
		var run := Vector2(body.velocity.x, body.velocity.z).limit_length(DRIFT)
		body.velocity.x = run.x
		body.velocity.z = run.y
	if player.has_method("play_once"):
		player.call("play_once", &"jump")


func _land(p: Vector3) -> void:
	var from_jet := flying
	var h := _up_y
	flying = false
	air_t = 0.0
	_up_y = 0.0
	if _in_bath(p, 0.25):
		if h < 0.35:
			return
		var big := clampf(h / LAUNCH, 0.3, 1.0)
		_froth(p, splash * lerpf(0.6, 1.0, big), 0.6 * big)
		_splash_fx(p, splash * big)
		if from_jet:
			pony_act(&"hop")
	elif from_jet:
		fail()


func _light() -> void:
	var now := mini(LIGHTS, int(floor(_full() / goal * LIGHTS + 0.001)))
	while lit < now:
		tint(candles[lit], PINK, 0.7)
		var l := candles[lit]
		var tw := l.create_tween()
		tw.tween_property(l, "scale", Vector3.ONE * 1.6, 0.12)
		tw.tween_property(l, "scale", Vector3.ONE * 1.15, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		sound(&"sparkle", l.global_position)
		lit += 1
	# A little slack, so one never flickers on the line.
	while lit > now and _full() / goal * LIGHTS < lit - 0.35:
		lit -= 1
		tint(candles[lit], DULL)
		candles[lit].scale = Vector3.ONE
	if lit >= LIGHTS:
		_overflow()
		win()


## Full to the brim: every heap swells and the air fills with bubbles.
func _overflow() -> void:
	_close_jet()
	_spout_to(0.0)
	for s in cells:
		s["amt"] = 1.25
	for k in 26:
		var a := randf() * TAU
		_bubble(c + Vector3(cos(a), 0, sin(a)) * randf() * R + Vector3(0, 0.6, 0))
	say("Ahh! Squeaky clean!")


## Down on the grass: some of the foam goes flat.
func reset_round() -> void:
	for s in cells:
		s["amt"] = maxf(0.0, float(s["amt"]) - 0.14)
	puff(player.global_position + Vector3(0, 0.3, 0), 1.4, Color(0.8, 0.85, 0.6, 0.8), 0.3, 0.5)
	pony_act(&"shake")


func make_easier() -> void:
	sink = 0.0
	splash += 0.5


func bot(want_win: bool) -> Dictionary:
	if not _built or phase != &"play":
		return {"to": c if _built and not _show_live else Vector3.INF}
	var p := player.global_position
	if flying:
		var out := p - c
		out.y = 0.0
		if not want_win:
			return {"to": c + (out.normalized() if out.length() > 0.2 else Vector3.RIGHT) * (R + 4.0)}
		# Down into the barest patch in reach.
		var best := c
		var score := INF
		for s in cells:
			var near := 0.0
			for o in cells:
				if flat(o["at"], s["at"]) < 1.6:
					near += minf(1.0, float(o["amt"])) - 1.0
			near += flat(s["at"], p) * 0.35
			if near < score:
				score = near
				best = s["at"]
		return {"to": best if flat(best, p) > 0.3 else Vector3.INF}
	return {"to": jet if jet != Vector3.INF else c}
