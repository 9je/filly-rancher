extends Node3D
## WHAT GHASTLY GORGE DOES TO YOU (world/ghastly_gorge.gd): the wind up the zigzag, the thorns, the eels; and the run through
## all of it, with four others in it or against the clock. Nothing here hurts: the wind carries you back, a thorn makes
## you hop, and an eel does not like the taste.
##
## Everything keeps a time you can read (the wind GUST, each eel its round), and it is the same time in a race and out of it.

const EelScript := preload("res://world/gorge_eel.gd")
const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const MenuStyle := preload("res://ui/menu_style.gd")

## x, z, how high its middle is over the floor, which wall (+1: it comes out of the +x one).
const HOLES: Array[Vector4] = [Vector4(0, 184.5, 1.45, 1), Vector4(0, 191.0, 1.45, -1), Vector4(0, 198.5, 1.45, 1), Vector4(0, 205.0, 1.45, -1), Vector4(0, 211.0, 1.45, 1),
	Vector4(0, 219.0, 1.45, -1), Vector4(0, 226.0, 1.45, 1)]
## Higher up, only to be seen: they snap at what flies.
const UPPER: Array[Vector4] = [Vector4(0, 188.0, 8.5, -1), Vector4(0, 202.0, 9.5, 1), Vector4(0, 215.0, 8.0, 1), Vector4(0, 222.5, 10.5, -1), Vector4(0, 40.0, 14.0, 1)]
const WIND := Vector2(66.0, 128.0)
## The wind's round: still, then its warning, then it blows.
const GUST := Vector3(2.3, 1.1, 1.7)
const BLOW := 8.6
const THORNS := Vector2(131.0, 174.0)
## x, z, turn, size.
const THORN_A: Array[Vector4] = [Vector4(-9.5, 138.5, 0.3, 1.0), Vector4(-3.4, 140.0, 2.0, 0.9), Vector4(3.2, 143.0, 0.8, 1.0), Vector4(-11.0, 146.0, 1.5, 1.1), Vector4(-2.6, 149.6, 2.6, 1.0),
	Vector4(4.0, 152.0, 0.2, 1.05), Vector4(-7.6, 153.0, 1.1, 0.8), Vector4(-1.6, 158.5, 1.9, 1.0), Vector4(5.0, 160.5, 0.6, 1.0), Vector4(-3.0, 167.0, 2.9, 1.05), Vector4(4.6, 169.0, 1.4, 0.95), Vector4(-8.8, 169.5, 0.5, 1.1)]
const ARCHES: Array[Vector4] = [Vector4(-0.2, 135.0, 0.1, 1.0), Vector4(1.4, 163.6, 0.35, 1.0), Vector4(1.5, 174.5, -0.5, 1.0)]
## Stones to stand behind in the wind: x, z, size.
const LEES: Array[Vector3] = [Vector3(3.0, 71.0, 1.25), Vector3(8.4, 78.5, 1.2), Vector3(3.4, 87.0, 1.35), Vector3(-5.6, 93.0, 1.2), Vector3(-7.4, 101.5, 1.3), Vector3(-0.4, 107.5, 1.35), Vector3(7.8, 113.6, 1.2), Vector3(5.4, 122.2, 1.3)]
## Where you are put back to: how far along the way (z).
const STAKES: Array[float] = [58.0, 98.0, 131.0, 178.0, 204.0, 236.0, 279.0]
const MEDALS: Array[float] = [52.0, 62.0, 80.0]

signal over(secs: float)
signal caught

var gorge: Node3D
var ranch: Node3D
var player: CharacterBody3D
var eels: Array[Node3D] = []
var upper: Array[Node3D] = []
## The mother of them (world/gorge_story.gd has her come).
var mother: Node3D
var clock := 0.0
## Eels that somepony else has the say of (world/gorge_maud.gd); and with it on, one who is bitten is put back the other way.
var taken := {}
var homeward := false
## The run: 0 not on, 1 about to go, 2 on.
var on := 0
var secs := 0.0
var with_others := false
var rivals: Array[Dictionary] = []
var place := 1
var _stake := 0
var _held: Dictionary = {}
## Eel -> till when it keeps to itself.
var _sulks := {}
var _prick := 0.0
var _ready_ := false
var _snd: Node3D
var _hud: CanvasLayer
var _big: Label
var _small: Label
var _streaks: CPUParticles3D
var _howl: AudioStreamPlayer


func setup(gorge_: Node3D, ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "GorgeRace"
	gorge = gorge_
	ranch = ranch_
	player = player_
	# Before her own tick: what the wind and the eels say of her is said first.
	process_physics_priority = -5


const SOUNDS := "rumble lunge_1 lunge_2 lunge_3 snap_1 snap_2 snap_3 gulp spit wind_warn wind howl prick crack_1 crack_2 slide mother go tick cheer push free egg"


func sounds() -> Array[String]:
	var out: Array[String] = []
	for id: String in SOUNDS.split(" "):
		out.append("res://assets/audio/scenes/gorge/%s.wav" % id)
	return out


## One of what only this has, for the loading screen.
static func warm(on_: Node3D) -> void:
	var e := EelScript.new()
	on_.add_child(e)
	e.position = Vector3(0, 0.6, -9.0)
	e.out = 6.0
	e.pose()
	for p: CPUParticles3D in [_wind_streaks(), EelScript._grit()]:
		on_.add_child(p)
		p.position = Vector3(0, 0.8, -4.0)
		p.emitting = true


func pieces() -> Array[Callable]:
	var out: Array[Callable] = [_lay_line, _lay_lees, _lay_thorns.bind(0), _lay_thorns.bind(1), _lay_thorns.bind(2)]
	for i in HOLES.size():
		out.append(_measure.bind(HOLES[i]))
		out.append(_lay_hole.bind(HOLES[i], i))
		out.append(_lay_eel.bind(HOLES[i], i, eels))
	for i in UPPER.size():
		out.append(_measure.bind(UPPER[i]))
		out.append(_lay_hole.bind(UPPER[i], i + 20))
		out.append(_lay_eel.bind(UPPER[i], i + 20, upper))
	out.append(func() -> void:
		_streaks = _wind_streaks()
		gorge.get("root").add_child(_streaks)
		_ready_ = true)
	return out


func _floor(z: float) -> float:
	return gorge.call("way_at", gorge.call("way", gorge.call("along", Vector2(0, z))).x, z).z


func _lay_line() -> void:
	var s := gorge.call("put", &"gg_line", 0.0, float(gorge.get("START_Z")), 0.0, 1.0, false) as Node3D
	s.position.y = _floor(60.0)
	var f := gorge.call("put", &"gg_line", -6.0, float(gorge.get("FINISH_Z")), 0.0, 1.1, false) as Node3D
	f.position.y = _floor(292.0)


func _lay_lees() -> void:
	for q in LEES:
		var b := gorge.call("put", &"gg_boulder", q.x, q.y, q.x * 3.0, q.z, true, 0.55 * q.z) as Node3D
		b.scale.y *= 1.12
	for q: Vector2 in [Vector2(14.0, 75.0), Vector2(-14.2, 98.0), Vector2(14.0, 116.0)]:
		gorge.call("put", &"gg_blowhole", q.x * 0.86, q.y, 0.0, 0.8, false)


func _lay_thorns(part: int) -> void:
	if part < 2:
		for i in THORN_A.size():
			if i % 2 == part:
				var q := THORN_A[i]
				gorge.call("put", &"gg_thorn_a" if i % 3 != 2 else &"gg_thorn_b", q.x, q.y, q.z, q.w * (1.0 if i % 3 != 2 else 1.25), true, -0.1)
		return
	for q in ARCHES:
		gorge.call("put", &"gg_thorn_arch", q.x, q.y, q.z, q.w, true, -0.1)
	for q: Vector4 in [Vector4(2.6, 139.6, 0.4, 1.0), Vector4(-12.0, 142.4, 2.0, 0.8), Vector4(-5.2, 146.2, 1.0, 1.15), Vector4(1.0, 155.4, 0.0, 0.9), Vector4(5.6, 156.0, 3.0, 1.1), Vector4(-6.0, 172.6, 2.0, 1.0)]:
		gorge.call("put", &"gg_cactus", q.x, q.y, q.z, q.w, true)


## A hole in the wall at the height given, and who lives in it.
## Where the hole being laid is, and the middle of the way there: three pieces to an eel, each in a frame of its own.
var _spot := Vector3.ZERO
var _mid := 0.0


func _measure(q: Vector4) -> void:
	var c: Vector2 = gorge.call("way", gorge.call("along", Vector2(0, q.y)))
	var y: float = gorge.call("way_at", c.x, q.y).z + q.z
	var off: float = gorge.call("wall_front", q.y, y, q.w)
	if off > 40.0:
		off = -float(gorge.call("way_at", c.x, q.y).x)
	_spot = Vector3(c.x + (off - 0.35) * q.w, y, q.y)
	_mid = c.x


func _lay_hole(q: Vector4, i: int) -> void:
	var hole := GameProps.make(&"gg_hole")
	(gorge.get("root") as Node3D).add_child(hole)
	hole.position = _spot
	hole.rotation.y = -PI * 0.5 * q.w
	hole.scale = Vector3.ONE * (0.92 if i < 20 else 0.75)


func _lay_eel(q: Vector4, i: int, into: Array) -> void:
	var e := EelScript.new()
	e.size = 1.0 if i < 20 else 0.8
	e.reach = 2.0 * absf(_spot.x - _mid) * 0.86 / e.size if i < 20 else 7.5
	e.reach = minf(e.reach, EelScript.FULL)
	e.round_s = 4.4 if i < 20 else 6.5 + i % 3
	e.phase = i * 1.31
	e.snd = snd
	(gorge.get("root") as Node3D).add_child(e)
	e.position = _spot + Vector3(0.12 * q.w, 0, 0)
	e.rotation.y = -PI * 0.5 * q.w
	into.append(e)


## Every day they keep another time; never all of them at once, and there is always a way through at a run.
func set_day(day: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91 + day * 7
	var p := rng.randf() * 4.4
	for e in eels:
		if not is_instance_valid(e):
			continue
		e.phase = p
		p += rng.randf_range(1.1, 2.9)


func arrived(inside: bool) -> void:
	if not inside:
		stop()
		_let_go()
	if _howl != null:
		_howl.stop()


func snd(id: String, at: Vector3, db := 0.0) -> void:
	var path := "res://assets/audio/scenes/gorge/%s.wav" % id
	if not is_inside_tree() or not ResourceLoader.exists(path) or at.distance_to(player.global_position) > 90.0 and id != "slide":
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = load(path)
	p.volume_db = db
	p.unit_size = 9.0
	p.max_distance = 110.0
	p.pitch_scale = randf_range(0.95, 1.05)
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


# --- every tick -------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _ready_ or not bool(gorge.get("inside")):
		return
	if not _held.is_empty():
		_in_the_mouth(delta)
		return
	if Cinematic.is_playing():
		return
	clock += delta
	var q: Vector2 = gorge.call("here")
	for i in eels.size():
		if absf(HOLES[i].y - q.y) < 60.0:
			if taken.has(eels[i]) or clock < float(_sulks.get(eels[i], -1.0)):
				continue
			eels[i].run(clock)
			if not eels[i].asleep and eels[i].hits(player.global_position):
				_bite(eels[i])
				return
	for i in upper.size():
		if absf(UPPER[i].y - q.y) < 70.0:
			upper[i].run(clock)
	_wind_blows(delta, q)
	_thorns(delta, q)
	for i in range(_stake + 1, STAKES.size()):
		if q.y > STAKES[i]:
			_stake = i
	if on == 2:
		secs += delta
		_run_rivals(delta, q)
		_count(q)
		if q.y > float(gorge.get("FINISH_Z")):
			finish()


# --- the wind ----------------------------------------------------------------------------------------

## 0 still, 0 to 1 in its warning, 2 blowing.
func wind_at(t: float) -> float:
	var u := fposmod(t, GUST.x + GUST.y + GUST.z)
	if u < GUST.x:
		return 0.0
	if u < GUST.x + GUST.y:
		return (u - GUST.x) / GUST.y
	return 2.0


var _wind_was := 0.0
## Which way this gust goes: it does not turn round the bend with her.
var _blows := Vector2(0, -1)
func _wind_blows(delta: float, q: Vector2) -> void:
	var there := q.y > WIND.x - 14.0 and q.y < WIND.y + 10.0
	var w := wind_at(clock) if there else 0.0
	var begins := w > 0.0 and _wind_was == 0.0
	if begins:
		snd("wind_warn", player.global_position, -2.0)
	if w == 2.0 and _wind_was < 2.0:
		snd("wind", player.global_position, 2.0)
	_wind_was = w
	var m: float = gorge.call("along", q)
	var a: Vector2 = gorge.call("way", m + 3.0)
	var b: Vector2 = gorge.call("way", m - 3.0)
	var against := (b - a).normalized()
	if begins:
		_blows = against
	_streaks.emitting = w > 0.0
	if w > 0.0:
		_streaks.position = Vector3(a.x, _floor(q.y) + 1.8, a.y) - Vector3(_blows.x, 0, _blows.y) * 8.0
		_streaks.rotation.y = atan2(_blows.x, _blows.y)
		_streaks.initial_velocity_min = 24.0 if w == 2.0 else 7.0
		_streaks.initial_velocity_max = 34.0 if w == 2.0 else 10.0
	if w < 2.0 or q.y < WIND.x or q.y > WIND.y or sheltered(q, against):
		return
	var push: Vector3 = Vector3(against.y, 0, -against.x) * BLOW * delta
	player.move_and_collide(push)


## A stone (or the wall of the bend) between her and where it comes from.
func sheltered(q: Vector2, against: Vector2) -> bool:
	for l in LEES:
		var d := Vector2(l.x, l.y) - q
		var ahead := -d.dot(against)
		if ahead > 0.0 and ahead < 4.2 and absf(d.dot(Vector2(against.y, -against.x))) < 1.25 * l.z:
			return true
	return false


static func _wind_streaks() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.018, 0.018, 1.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.94, 0.98, 1.0, 0.62)
	b.material = m
	p.mesh = b
	p.emitting = false
	p.amount = 46
	p.lifetime = 0.75
	p.local_coords = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(5.0, 1.9, 3.0)
	p.direction = Vector3(0, 0, 1)
	p.spread = 3.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 24.0
	p.initial_velocity_max = 34.0
	return p


# --- the thorns ----------------------------------------------------------------------------------------

func _thorns(delta: float, q: Vector2) -> void:
	_prick = maxf(0.0, _prick - delta)
	if _prick > 0.0 or q.y < THORNS.x or q.y > THORNS.y + 3.0:
		return
	for i in player.get_slide_collision_count():
		var c := player.get_slide_collision(i)
		var hit := c.get_collider() as Node
		if hit == null or hit.get_parent() == null or String(hit.get_parent().name) != "Thorn":
			continue
		_prick = 0.9
		var n := c.get_normal()
		n.y = 0.0
		player.velocity = n.normalized() * 5.0 + Vector3(0, 3.0, 0)
		player.call("stumble", 0.7)
		snd("prick", player.global_position, 0.0)
		return


# --- caught ------------------------------------------------------------------------------------------------

func _bite(e: Node3D) -> void:
	_held = {"eel": e, "t": 0.0, "from": e.out, "spat": false}
	snd("gulp", player.global_position, 3.0)
	player.velocity = Vector3.ZERO
	caught.emit()


## The mouth shuts on her. A beat. It thinks. Then back over the stream with her, to the last stake.
func _in_the_mouth(delta: float) -> void:
	var e: Node3D = _held.eel
	_held.t += delta
	var t: float = _held.t
	if t < 1.15:
		e.out = lerpf(_held.from, minf(3.4, _held.from), smoothstep(0.1, 0.5, t))
		e.jaw = 0.28 + (0.10 * sin(t * 26.0) if t > 0.45 and t < 0.85 else 0.0)
		e._t += delta
		e.pose()
		player.call("carry_to", e.mouth() - Vector3(0, 0.5, 0), true)
		player.call("carried_facing", e.global_rotation.y + PI * 0.5, 0.35 * sin(t * 13.0), &"idle")
		return
	if not _held.spat:
		_held.spat = true
		_held["a"] = player.global_position
		var z := STAKES[_back_to(e)]
		var c: Vector2 = gorge.call("way", gorge.call("along", Vector2(0, z)))
		_held["b"] = gorge.call("at", c.x, z, 0.05)
		snd("spit", player.global_position, 3.0)
		e.jaw = 1.0
		e.pose()
	var k := minf(1.0, (t - 1.15) / 0.95)
	e.out = lerpf(3.4, EelScript.GONE, smoothstep(0.35, 1.0, k))
	e.jaw = 1.0 - k
	e.pose()
	var a: Vector3 = _held.a
	var b: Vector3 = _held.b
	player.call("carry_to", a.lerp(b, k) + Vector3(0, sin(PI * k) * 5.0, 0), true)
	player.set("flip", -TAU * 2.0 * k)
	if k >= 1.0:
		_let_go()
		player.call("stumble", 1.0)
		player.call("reset_tick_blend")


func _back_to(e: Node3D) -> int:
	if homeward:
		for k in STAKES.size():
			if STAKES[k] > e.position.z + 4.0:
				return k
	var i := STAKES.size() - 1
	while i > 0 and STAKES[i] > e.position.z - 4.0:
		i -= 1
	return i


func _let_go() -> void:
	if _held.is_empty():
		return
	# It did not like the taste: it stays in for its next round.
	if _held.spat:
		var e: Node3D = _held.eel
		_sulks[e] = clock + 6.5
		e.out = EelScript.GONE
		e.state = &"in"
		e.pose()
	_held = {}
	player.set("flip", 0.0)
	player.call("let_go")


func is_held() -> bool:
	return not _held.is_empty()


## Down the gap: she is up on this side of it again.
func fell() -> void:
	var q: Vector2 = gorge.call("here")
	var z := 256.0 if q.y < 268.0 else 279.0
	if q.y < 200.0 or q.y > 300.0:
		z = STAKES[_stake]
	var c: Vector2 = gorge.call("way", gorge.call("along", Vector2(0, z)))
	player.call("let_go")
	player.global_position = gorge.call("at", c.x, z, 1.6)
	player.velocity = Vector3.ZERO
	player.call("reset_tick_blend")
	player.reset_physics_interpolation()
	player.call("stumble", 1.0)
	snd("spit", player.global_position, 0.0)


# --- the run -------------------------------------------------------------------------------------------------

## `others`: [[node, pace m/s, height, side, z it is out at (0: never)]].
func line_up(others: Array) -> void:
	rivals.clear()
	for r: Array in others:
		rivals.append({"n": r[0], "pace": r[1], "up": r[2], "side": r[3], "out_at": r[4], "m": gorge.call("along", Vector2(0, 61.0)), "out": false, "t": 0.0})
	with_others = not others.is_empty()


func start() -> void:
	on = 1
	secs = 0.0
	_stake = 0
	var root: Node3D = gorge.get("root")
	var c: Vector2 = gorge.call("way", gorge.call("along", Vector2(0, 58.0)))
	ranch.call("_place_player", gorge.call("at", c.x + (1.6 if with_others else 0.0), 57.6, 0.05), -PI * 0.5)
	_show_hud()
	for n in 3:
		_big.text = str(3 - n)
		_pop(_big)
		snd("tick", player.global_position, 0.0)
		var hold := player.global_position
		var left := 0.7
		while left > 0.0:
			await get_tree().physics_frame
			# (Paused at "2", it had begun without her.)
			if get_tree().paused:
				continue
			left -= get_physics_process_delta_time()
			if on != 1 or not is_instance_valid(root):
				return
			if player.global_position.distance_to(hold) > 0.35:
				player.global_position = hold
				player.velocity = Vector3.ZERO
	_big.text = "GO!"
	_pop(_big)
	snd("go", player.global_position, 3.0)
	on = 2


func stop() -> void:
	on = 0
	if _hud != null:
		_hud.visible = false


func finish() -> void:
	stop()
	over.emit(secs)


func _run_rivals(delta: float, q: Vector2) -> void:
	var you: float = gorge.call("along", q)
	place = 1
	for r in rivals:
		var n: Node3D = r.n
		if not is_instance_valid(n):
			continue
		r.t += delta
		if r.out:
			continue
		# They wait for a race to be a race: never out of sight ahead, never far behind.
		var gap: float = r.m - you
		var pace: float = r.pace * clampf(1.0 - (gap - 7.0) * 0.045, 0.45, 1.5)
		r.m += pace * delta
		var c: Vector2 = gorge.call("way", r.m, r.side)
		var d: Vector2 = gorge.call("way", r.m + 1.2, r.side) - c
		n.position = Vector3(c.x, _floor(c.y) + r.up + 0.18 * sin(r.t * 5.0 + r.side), c.y)
		n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.y), minf(1.0, delta * 8.0))
		if r.out_at > 0.0 and c.y > r.out_at:
			r.out = true
			_knock_out(r)
		elif r.m > you:
			place += 1


## Out of the race, each its own way; and you see it go.
func _knock_out(r: Dictionary) -> void:
	var n: Node3D = r.n
	var tw := n.create_tween()
	if r.out_at < WIND.y:
		# Taken by the wind, back over your head.
		snd("wind", n.global_position, 0.0)
		tw.tween_property(n, "position", n.position + Vector3(0, 7.0, -34.0), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(n, "rotation:x", TAU * 3.0, 1.6)
	elif r.out_at < THORNS.y:
		# In the thorns, and stays there, very still.
		snd("prick", n.global_position, 0.0)
		tw.tween_property(n, "position:y", n.position.y + 0.5, 0.1)
		tw.tween_property(n, "rotation:z", 1.2, 0.15)
		return
	else:
		# A mouth out of the upper hole; then the hole; then nothing.
		var best: Node3D = null
		for e in upper:
			if not is_instance_valid(e):
				continue
			if best == null or absf(e.position.z - n.position.z) < absf(best.position.z - n.position.z):
				best = e
		snd("lunge_1", n.global_position, 2.0)
		tw.tween_property(n, "global_position", best.global_position, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(n, "scale", Vector3.ONE * 0.2, 0.35)
		tw.tween_callback(func() -> void: snd("gulp", best.global_position, 2.0))
	tw.tween_callback(func() -> void: n.visible = false)


# --- what is written over it: the place you are in, or the time -----------------------------------------------

func _show_hud() -> void:
	if _hud == null:
		_hud = CanvasLayer.new()
		_hud.layer = 6
		ranch.add_child(_hud)
		_big = _label(92)
		_top(_big, 150.0)
		_small = _label(46)
		_top(_small, 40.0)
	_hud.visible = true
	_big.text = ""
	_small.text = ""


## Across the whole width, so it stays in the middle whatever it says.
func _top(l: Label, y: float) -> void:
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = y
	l.offset_bottom = y + 10.0


func _label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override(&"font", MenuStyle.title_font())
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_outline_color", Color(0.20, 0.16, 0.26))
	l.add_theme_constant_override(&"outline_size", size / 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hud.add_child(l)
	return l


func _pop(l: Label) -> void:
	l.modulate.a = 1.0
	var tw := l.create_tween()
	tw.tween_interval(0.45)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)


static func clock_text(s: float) -> String:
	return "%d:%02d.%d" % [int(s) / 60, int(s) % 60, int(s * 10.0) % 10]


func _count(_q: Vector2) -> void:
	_small.text = "%d / %d" % [place, rivals.size() + 1] if with_others else clock_text(secs)


func _exit_tree() -> void:
	if is_instance_valid(_hud):
		_hud.queue_free()
