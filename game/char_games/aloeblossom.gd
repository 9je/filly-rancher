extends "res://char_games/char_game.gd"
## ALOE: bubble bath, spa style.
## 1. A big round bath with one warm jet welling up in it. Gallop onto the jet: it throws you sky high, and you steer in the air
##    and come down like a cannonball. Every splash whips the water up into suds, so you aim for the bare patches; the
##    next jet wells up somewhere else. The suds sink slowly. The lotus candles round the rim light as the bath fills. Come
##    down outside it and a cold gust of grass knocks some of your foam flat (soft fail).
## 2. Five candles on, one of two (turn_kind):
##    SPA DAY. A shadow on the water, and it is not yours: another guest, from very high up. Be out from under (soft fail); she takes
##    the foam round her with her, and stays. Three of them.
##    THE PLUG. Somepony has pulled it. Round goes the water, and you with it, and down go the suds: off the jet and rump first on
##    to the plug till it is in again.
## No button: run, fly, splash.
##
## THE WIKI ("Green Isn't Your Color", "Aloe" and its gallery; looked at 2026-12-30): two sisters in white bands, a pink one and a blue one; a bath
## of hot water with petals on it, mud, steam, towels on heads and cucumber on eyes; whoever comes for one thing gets all of
## it, and the shyest guest sits up to her nose in the foam.
## (2026-12-30: it was the first part and no more.)

const LookHere := preload("res://world/look_here.gd")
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
var jet_hoop: Sprite3D
## Up on a jet (and not down yet); how long off the ground.
var flying := false
var air_t := 0.0
var _was_up := false
var _up_y := 0.0
var _built := false
var _demo := 0
var _bub_t := 0.0
var _her_down := 0.0
## &"bath", &"guests", &"plug"
var part_now: StringName = &"bath"
static var _last_turn := -1
var turn_kind: StringName = &"guests"
const SOME := 5
const PROPS: Array[StringName] = [&"spa_tub", &"suds", &"lotus", &"spout", &"bubble", &"barrel", &"wind_curl"]


func begin() -> void:
	timeout = 45.0
	_last_turn = next_visit(_last_turn)
	turn_kind = [&"guests", &"plug"][_last_turn]
	show_seconds = 5.2
	show_lens = false
	goal = by_tier(0.78, 0.83, 0.86)
	sink = by_tier(0.010, 0.014, 0.017)
	splash = by_tier(2.1, 2.05, 1.95)
	jet_life = by_tier(7.0, 5.0, 3.8)


func arena_size() -> float:
	return R + 1.2


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		if not read_ahead(PROPS):
			super(delta, INF)
			return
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
		jet_cue = ground_cue(jet, Color(1.0, 0.85, 0.3), 0.95, 2.0)
	jet_cue.visible = true
	jet_cue.global_position = jet
	# (And a hoop over the foam: under a heap of it the light was not to be seen.)
	if jet_hoop == null:
		jet_hoop = glow_sprite(&"hoop", jet, 2.4, Color(1.0, 0.82, 0.2))
		jet_hoop.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		jet_hoop.axis = Vector3.AXIS_Y
	jet_hoop.visible = true
	jet_hoop.global_position = jet + Vector3(0, 0.75, 0)
	spout.visible = true
	spout.global_position = jet - Vector3(0, 0.05, 0)
	_spout_to(0.05)


func _close_jet() -> void:
	jet = Vector3.INF
	if jet_cue != null:
		jet_cue.visible = false
		jet_hoop.visible = false


## It wells up, simmering and throwing bubbles, till somepony steps on it.
func _simmer(delta: float) -> void:
	if jet == Vector3.INF:
		return
	jet_t += delta
	var k := clampf(jet_t / 0.5, 0.0, 1.0)
	# (Out over the foam: strangers saw a hoop and no jet, twice.)
	_spout_to((1.0 + 0.12 * sin(t * 11.0)) * k + 0.03)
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
	if part_now == &"plug" and _in < _hits:
		# (Where the water has it: half way out, never on the plug.)
		var a := randf() * TAU
		_open_jet(c + Vector3(cos(a), 0, sin(a)) * R * 0.62)
		return
	var score := -INF
	for s in cells:
		var at: Vector3 = s["at"]
		if flat(at, c) > R - 1.0:
			continue
		var d := flat(at, player.global_position)
		var v := randf() * 0.5 - float(s["amt"]) * (0.6 if lit > 0 or part_now != &"bath" else 2.0) - absf(d - 3.0) * 0.4 - (3.0 if d < 1.7 else 0.0)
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
	LookHere.at(self, c)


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
	match part_now:
		&"guests":
			_guests(delta)
		&"plug":
			_drain(delta)
	if phase == &"play":
		_light()


func _launch() -> void:
	_blow()
	flying = true
	if part_now == &"bath" and lit < 4:
		LookHere.at(self, c)  # (Up in the air the bath was behind you, and where it wants foam with it.)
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
			if part_now == &"plug":
				_on_plug(p)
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
	if lit >= SOME and part_now == &"bath":
		part_now = turn_kind
		if part_now == &"plug":
			_unplug()
		else:
			say("Your next guest is here!")
	if lit >= LIGHTS and (part_now == &"guests" and came >= _coming() and _faller == null or part_now == &"plug" and _in >= _hits):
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


# --- spa day ----------------------------------------------------------------------------------------------

const GUESTS: Array[StringName] = [&"berrypunch", &"rarity", &"minuette", &"cheerilee", &"octavia", &"milkyway", &"lyra", &"derpyhooves", &"trixie"]
const SPOTS: Array[Vector2] = [Vector2(-1.7, -1.3), Vector2(1.8, -0.9), Vector2(0.2, 1.7)]
const DROP := 1.9
var came := 0
var guests: Array[StageActor] = []
var _faller: StageActor
var _fall_t := 0.0
var _wait := 1.2
var _under: Node3D
var _spot := Vector3.ZERO
var _them: Array[StringName] = []
var _hit := false


func _coming() -> int:
	return mini(3, _names().size())


## Who comes: nopony who has been sent away.
func _names() -> Array[StringName]:
	if _them.is_empty():
		var hers := StringName(str(pony.call("get_data").get(&"id"))) if pony != null and pony.has_method("get_data") else &""
		var all := GUESTS.duplicate()
		all.shuffle()
		for id: StringName in all:
			if _them.size() < 3 and not is_gone(id) and id != hers:
				_them.append(id)
	return _them


func _guests(delta: float) -> void:
	for i in guests.size():
		# (Up to the neck, and up and down with the water.)
		guests[i].global_position.y = c.y + WATER - 0.42 + 0.05 * sin(t * 1.7 + i * 2.0)
	if _faller == null:
		if came >= _coming():
			return
		if not StageActor.may_stand(_names()[came]):
			return
		_wait -= delta
		if _wait > 0.0:
			return
		var v := SPOTS[came]
		_spot = c + Vector3(v.x, 0, v.y)
		_faller = StageActor.spawn(self, _names()[came], _spot + Vector3(0, 30, 0))
		_faller.clip(&"gallop")
		_faller.express(&"laugh", 0.0)
		_under = drop_cue(_spot, false, 1.45)
		_under.global_position.y = c.y + WATER + 0.06
		_fall_t = 0.0
		_hit = false
		scene_cue(&"fall_whistle", -6.0, 0.9 + 0.1 * came)
		return
	var secs := DROP * by_tier(1.15, 1.0, 0.85) as float
	_fall_t += delta
	var k := clampf(_fall_t / secs, 0.0, 1.0)
	drop_fill(_under, k)
	_faller.global_position = _spot + Vector3(0, 26.0 * (1.0 - k * k) - 0.2, 0)
	_faller.rotation = Vector3(0.4 * sin(_fall_t * 5.0) * (1.0 - k), _fall_t * 3.0, 0)
	if k < 1.0:
		return
	_under.queue_free()
	var got := flat(player.global_position, _spot) < 1.45 and up_by() < 2.0
	# Her own foam goes with her, over the side; what is farther off gets some.
	for s in cells:
		var d := flat(s["at"], _spot)
		s["amt"] = float(s["amt"]) * 0.35 if d < 1.6 else minf(1.0, float(s["amt"]) + 0.12)
	_splash_fx(_spot, 3.0)
	scene_cue(&"cc_poomf", -2.0)
	jolt(0.2)
	_faller.clip(&"sit")
	_faller.rotation = Vector3.ZERO
	_faller.face(player.global_position)
	_faller.express([&"asleep", &"happy", &"grin"][came % 3], 0.4)
	add_to_group(&"has_guests")
	guests.append(_faller)
	_faller = null
	came += 1
	_wait = by_tier(3.4, 2.7, 2.2)
	pony_act(&"hop")
	if came == 1:
		say("Hello! ...Next!")
	if got:
		if player is CharacterBody3D:
			var out := ((player.global_position - _spot) * Vector3(1, 0, 1)).normalized()
			(player as CharacterBody3D).velocity = out * 5.0 + Vector3(0, 4.0, 0)
		fail()


# --- the plug -----------------------------------------------------------------------------------------------

const PLUG_UP := 0.75
var _in := 0
var _hits := 3
var plug: Node3D
var _plug_y := PLUG_UP
var _plug_cue: Decal
var _whirls: Array[Node3D] = []
var _gurgle := 0.0


func _unplug() -> void:
	_hits = by_tier(2, 3, 3)
	plug = model(&"barrel", c + Vector3(0, -0.5, 0), 0.8)
	tint(plug, Color(1.0, 0.72, 0.5))
	for i in 6:
		var w := model(&"wind_curl", c, 0.8)
		tint(w, Color(0.85, 0.98, 1.0), 0.3)
		_whirls.append(w)
	_plug_cue = ground_cue(c + Vector3(0, WATER, 0), Color(1.0, 0.85, 0.35), 1.1, 2.4)
	scene_cue(&"pop_up", -2.0, 0.7)
	jolt(0.15)
	pony_act(&"startle")
	say("The plug! Sit on it! Hard!")
	_close_jet()


func _drain(delta: float) -> void:
	var on := _in < _hits
	var want := PLUG_UP * (1.0 - float(_in) / _hits)
	_plug_y = lerpf(_plug_y, want, 1.0 - exp(-10.0 * delta))
	plug.global_position = c + Vector3(0, WATER + _plug_y - 0.75, 0)
	plug.rotation.z = 0.12 * sin(t * 6.0) * (1.0 if on else 0.0)
	_plug_cue.visible = on
	for i in _whirls.size():
		var a := t * 3.4 + TAU * i / _whirls.size()
		var r := 0.9 + 0.28 * i
		var n := _whirls[i]
		n.visible = on
		n.global_position = c + Vector3(cos(a) * r, WATER + 0.12, sin(a) * r)
		n.look_at(n.global_position + Vector3(-sin(a), 0, cos(a)), Vector3.UP)
	if not on:
		# In: up it comes again, all of it.
		for s in cells:
			s["amt"] = minf(1.0, float(s["amt"]) + 0.9 * delta)
		return
	for s in cells:
		s["amt"] = maxf(0.25, float(s["amt"]) - 0.02 * delta)
	_gurgle -= delta
	if _gurgle <= 0.0:
		_gurgle = 1.1
		scene_cue(&"spin_swish", -14.0, 0.6)
	if flying:
		# (In the air you go where you lean; lean at it, and you come down on it or near it.)
		glide_to(c, maxf(0.15, _down_in()), delta, 2.2 - 0.5 * tier + (2.0 if eased else 0.0))
	# (Round you go, and in, if you stand in it.)
	var off := (player.global_position - c) * Vector3(1, 0, 1)
	if not flying and off.length() < R and player is CharacterBody3D and off.length() > 0.1:
		var way := off.normalized()
		(player as CharacterBody3D).move_and_collide((way.cross(Vector3.DOWN) * by_tier(1.0, 1.5, 2.0) - way * 0.5) * delta)


## Seconds till you are down.
func _down_in() -> float:
	var body := player as CharacterBody3D
	if body == null:
		return 0.5
	var g := maxf(absf(body.get_gravity().y), 1.0)
	return (body.velocity.y + sqrt(maxf(0.0, body.velocity.y * body.velocity.y + 2.0 * g * maxf(0.0, up_by())))) / g


## Down from a jet: on it, or beside it?
func _on_plug(p: Vector3) -> void:
	if _in >= _hits:
		return
	if flat(p, c) > by_tier(1.5, 1.35, 1.2) * (1.3 if eased else 1.0):
		if misses < 2:
			say("To the left! The other left!")
		fail()
		return
	_in += 1
	sound(StringName("dig_gem_%d" % (3 * _in)), c)
	scene_cue(&"bonk", -2.0, 0.7)
	jolt(0.15)
	burst(c + Vector3(0, 0.8, 0), Color(1.0, 0.85, 0.35), 10, 0.0)
	if _in >= _hits:
		say("It's in! Quick, bubbles!")
		scene_cue(&"cc_poomf", -4.0)


func can_ask() -> bool:
	return part_now == &"bath" and super()


func count() -> String:
	if _faller != null:
		return ""
	return "%d/%d" % [_in, _hits] if part_now == &"plug" and _in < _hits else "%d/%d" % [lit, LIGHTS]


func task() -> String:
	if _faller != null:
		return "Dodge the big shadow"
	var out := part_now == &"plug" and _in < _hits
	if phase == &"show":
		return "Ride jet up, splash into bath"
	if flying:
		return "Land on the plug" if out else "Steer down where foam is missing"
	return "Ride the jet to the plug" if out else "Run onto the ringed water jet"


func bot(want_win: bool) -> Dictionary:
	if not _built or phase != &"play":
		return {"to": c if _built and not _show_live else Vector3.INF}
	var p := player.global_position
	if flying:
		var out := p - c
		out.y = 0.0
		if not want_win:
			return {"to": c + (out.normalized() if out.length() > 0.2 else Vector3.RIGHT) * (R + 4.0)}
		if part_now == &"plug" and _in < _hits:
			return {"to": c if flat(c, p) > 0.25 else Vector3.INF}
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
	if _faller != null and flat(p, _spot) < 2.1:
		return {"to": c + (p - _spot).normalized() * 3.0 if want_win else _spot}
	return {"to": jet if jet != Vector3.INF else c}


func play_shot() -> Array:
	return LookHere.opening(self, jet) if part_now == &"bath" and lit < 4 else []
