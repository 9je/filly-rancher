extends "res://char_games/char_game.gd"
## RAINBOW DASH: "20% cooler". Three laps (four later on) round the meadow, between flags in the colors of the rainbow,
## red to purple, and home under her arch. She gives you a head start, then comes after you with her
## rainbow streaming out behind, and she is on your shoulder the whole way: slack and she is past
## you. Under the arch before her = win. Beaten, she laughs, and you go again from right there
## (soft fail). (Rewritten 2026-12-22: it was one straight run to the arch, five seconds.)
## SHOW: she does the lap flat out, and her rainbow hangs there to show the way. No button.

const COLORS := [Color(0.95, 0.25, 0.27), Color(1.0, 0.56, 0.16), Color(1.0, 0.9, 0.25), Color(0.4, 0.85, 0.32), Color(0.25, 0.62, 1.0), Color(0.62, 0.32, 0.86)]
const GATES := 6
const R := 8.5
## Half a gate, and how near its middle counts as through it.
const HALF := 1.75
const THROUGH := 2.7
const TRAIL := 46
const FLAG := 1.0

var c := Vector3.ZERO
## The five flag gates, then the arch.
var gates: Array[Vector3] = []
var flags: Array = []
var ring: Node3D
var next := 0
var her_next := 0
## Seconds till she sets off after you.
var hold := 0.0
var head_start := 1.6
## One lap was over in six seconds (measured 2026-12-24), and she was never near you.
var laps := 3
var lap := 0
var her_lap := 0
## As fast as you have shown you can go: she is always just short of that.
var _top := 5.2
var floor_speed := 4.3
var her_speed := 5.0
var _stuck := 0.0
var _was := Vector3.INF
var _demo := 0
var _set := false
var _led := false
var trail: MeshInstance3D
var _pts: Array[Vector3] = []
var _keep := 0.0


func begin() -> void:
	timeout = 45.0
	show_seconds = 6.2
	head_start = by_tier(2.0, 1.7, 1.4)
	floor_speed = by_tier(3.7, 3.9, 4.2)
	laps = by_tier(3, 4, 4)


func arena_size() -> float:
	return R


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		if not _find_course():
			return
		_set = true
		_setup()
	super(delta, dist)
	if not done:
		_ribbon(delta)


# --- a clear run --------------------------------------------------------------------------

## THE WHOLE LAP IS CLEAR, not only its flags (owner, 2026-12-24: "too many environmental things blocking
## you"): each flag was put on open ground and nobody looked at the ground between them. Middles near her,
## turned a little and drawn in a little, a few each tick; the first with nothing in any lane is it, else
## the one with the least.
const LANE := 1.3
const TURNS: Array[float] = [0.45, 0.28, 0.62]
const SIZES: Array[float] = [8.5, 7.0, 5.8]
const MIDDLES := 41
## On the valley's map of open ground: its roomiest places, this far out.
const FAR := 32.0
var _mids: Array[Vector3] = []
const COURSE_USEC := 2000
var _tried := 0
var _least := INF
var _base := Vector3.INF


func _find_course() -> bool:
	if _base == Vector3.INF:
		_base = arena(arena_size())
		_mids = OpenGround.middles(pony.global_position, 10.0, FAR, MIDDLES - 1)
	var from := Time.get_ticks_usec()
	var all := MIDDLES * TURNS.size() * SIZES.size()
	while _tried < all and _least > 0.0 and Time.get_ticks_usec() - from < COURSE_USEC:
		var m := _tried / (TURNS.size() * SIZES.size())
		var k := _tried % (TURNS.size() * SIZES.size())
		_tried += 1
		var a := TAU * (m - 1) / 8.0
		var mid := _base if m == 0 else on_ground(_base + Vector3(sin(a), 0, cos(a)) * 4.0 * ceilf(m / 8.0))
		if m > 0 and not _mids.is_empty():
			if m > _mids.size():
				_tried = all
				break
			mid = on_ground(_mids[m - 1])
		if k == 0 and m > 0 and (not is_open(mid, 1.2) or not open_line(_base, mid)):
			_tried += TURNS.size() * SIZES.size() - 1
			continue
		var lap := _lap(mid, TURNS[k % TURNS.size()], SIZES[k / TURNS.size()])
		var bad := _lap_blocked(lap, _least)
		if bad < _least:
			_least = bad
			gates = lap
			c = mid
	return _least <= 0.0 or _tried >= all


func _lap(mid: Vector3, turn: float, size: float) -> Array[Vector3]:
	# (Her arch to one side of you: right over you, its post stood in front of everything.)
	var a0 := atan2(player.global_position.x - mid.x, player.global_position.z - mid.z)
	var out: Array[Vector3] = []
	for i in GATES:
		var a := a0 + TAU * (i + turn) / GATES
		out.append(on_ground(mid + Vector3(sin(a), 0, cos(a)) * size))
	return out


## How much of a lap is blocked: a flag on bad ground, or a lane with something in it. Given up on past `most`.
func _lap_blocked(lap: Array[Vector3], most: float) -> float:
	var bad := 0.0
	for i in GATES:
		if not is_open(lap[i], 1.6) or not is_level(lap[i]):
			bad += 1.5
		var to := lap[(i + 1) % GATES]
		var side := ((to - lap[i]) * Vector3(1, 0, 1)).normalized().cross(Vector3.UP) * LANE
		for s: float in [0.0, -1.0, 1.0]:
			if not open_line(lap[i] + side * s, to + side * s):
				bad += 1.0
				break
		for tr in _trees():
			var on := Geometry2D.get_closest_point_to_segment(Vector2(tr.x, tr.z), Vector2(lap[i].x, lap[i].z), Vector2(to.x, to.z))
			if on.distance_to(Vector2(tr.x, tr.z)) < LANE:
				bad += 1.0
				break
		if bad >= most:
			break
	return bad


func _setup() -> void:
	for i in GATES:
		var on := _on(i)
		var side := on.cross(Vector3.UP)
		if i == GATES - 1:
			model(&"finish_arch", gates[i], 0.95, -on)
			flags.append([])
			continue
		var pair := []
		for s: float in [-1.0, 1.0]:
			var f := model(&"track_flag", on_ground(gates[i] + side * HALF * s), FLAG, -on)
			tint(f, COLORS[i], 0.15)
			pair.append(f)
		# Her colors on the grass between them, so the lap reads as one rainbow.
		ground_cue(gates[i], COLORS[i], 1.5, 0.7)
		flags.append(pair)
	ring = ground_cue(gates[0], COLORS[0], 1.7, 3.2)
	ring.visible = false
	trail = MeshInstance3D.new()
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	trail.material_override = m
	add_child(trail)
	pony_to(c.lerp(gates[GATES - 1], 0.75), 6.0)


## The way through gate `i`: along the lap.
func _on(i: int) -> Vector3:
	var d := gates[(i + 1) % GATES] - gates[(i + GATES - 1) % GATES]
	d.y = 0.0
	return d.normalized()


# --- her rainbow --------------------------------------------------------------------------

func _ribbon(delta: float) -> void:
	var at := pony.global_position + Vector3(0, 0.62, 0)
	if _pts.is_empty() or _pts[0].distance_to(at) > 0.22:
		if not _pts.is_empty() and _pts[0].distance_to(at) > 4.0:
			_pts.clear()
		_pts.push_front(at)
		_keep = 0.0
	_keep += delta
	var most := TRAIL * (5 if phase == &"show" else 1)
	# Standing, it runs out behind her.
	if _pts.size() > most or (_keep > 0.12 and _pts.size() > 1):
		_pts.pop_back()
	if _pts.size() > most:
		_pts.pop_back()
	if _pts.size() < 3:
		trail.mesh = null
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := _pts.size()
	for band in COLORS.size():
		for j in n - 1:
			var w0 := 0.105 * minf(1.0, (n - j) / 14.0)
			var w1 := 0.105 * minf(1.0, (n - j - 1) / 14.0)
			var y0 := (2.5 - band) * w0
			var y1 := (2.5 - band) * w1
			var wave0 := Vector3(0, 0.05 * sin(j * 0.5 - t * 9.0), 0)
			var wave1 := Vector3(0, 0.05 * sin((j + 1) * 0.5 - t * 9.0), 0)
			var q := [_pts[j] + wave0 + Vector3(0, y0 + w0 * 0.5, 0), _pts[j] + wave0 + Vector3(0, y0 - w0 * 0.5, 0),
				_pts[j + 1] + wave1 + Vector3(0, y1 + w1 * 0.5, 0), _pts[j + 1] + wave1 + Vector3(0, y1 - w1 * 0.5, 0)]
			for v: int in [0, 1, 2, 1, 3, 2]:
				st.set_color(COLORS[band])
				st.add_vertex(q[v])
	trail.mesh = st.commit()
	trail.global_transform = Transform3D.IDENTITY


# --- show ---------------------------------------------------------------------------------

func demo(delta: float, st: float) -> void:
	if _demo == 0:
		_demo = 1
		say("Once round. Try to keep up!")
		sound(&"race_gallop")
		speed_boost = 1.35
		her_next = 0
	if st > 0.5 and her_next < GATES:
		_she_runs(delta, 11.0)


func demo_focus() -> Vector3:
	# Leaning after her as she goes, with the whole ring of flags in the picture.
	return c.lerp(pony.global_position, 0.45) + Vector3(0, 0.6, 0)


## The lap from over the meadow, above the trees: on your side of it, or the nearest clear way in.
func show_from() -> Vector3:
	if _over == Vector3.INF:
		var you := ((player.global_position - c) * Vector3(1, 0, 1)).normalized()
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
			var at := c + you.rotated(Vector3.UP, turn) * 11.5 + Vector3(0, 7.5, 0)
			if _over == Vector3.INF:
				_over = at
			var q := PhysicsRayQueryParameters3D.create(c + Vector3(0, 1.0, 0), at, PROPS_MASK | 1 | CollisionLayers.CANOPY)
			var space := _space()
			if space != null and space.intersect_ray(q).is_empty() and not under_tree(at, 3.2):
				_over = at
				break
	return _over


var _over := Vector3.INF


## She makes for her next gate; true as she goes through the last.
func _she_runs(delta: float, speed: float) -> bool:
	if phase == &"play":
		return _she_races(delta, speed)
	pony_to(gates[her_next] + _on(her_next) * 0.8, speed)
	_stuck = _stuck + delta if _was.distance_to(pony.global_position) < speed * delta * 0.25 else 0.0
	_was = pony.global_position
	if _stuck > 0.8:
		# Something in her road: she is over it before you can see how.
		_stuck = 0.0
		pony.global_position = gates[her_next]
		_pts.clear()
	if flat(pony.global_position, gates[her_next]) < 1.1:
		if phase == &"show" and her_next < GATES - 1:
			_wave(her_next)
		her_next += 1
		return her_next >= GATES
	return false


## Racing you, she keeps the speed she is given (2026-12-24: left to her own legs she swung wide round every gate and stood
## against its posts, and was 60 m behind at the end of a race she was said to be in front in). Her place runs on along
## the outside of the gates, and she gallops with it.
var _place := Vector3.INF


func _lane(i: int) -> Vector3:
	return gates[i] + ((gates[i] - c) * Vector3(1, 0, 1)).normalized() * 0.9


func _she_races(delta: float, speed: float) -> bool:
	if _place == Vector3.INF:
		_place = pony.global_position
	var left := speed * delta
	while left > 0.0:
		var way := (_lane(her_next) - _place) * Vector3(1, 0, 1)
		if way.length() > left:
			_place += way.normalized() * left
			break
		left -= way.length()
		_place += way
		her_next += 1
		if her_next >= GATES:
			if her_lap + 1 >= laps:
				return true
			her_lap += 1
			her_next = 0
	pony.call("dash_to", _place + (_lane(her_next) - _place).normalized() * 2.5, speed)
	var at := pony.global_position.lerp(_place, 1.0 - exp(-9.0 * delta))
	pony.global_position = Vector3(at.x, pony.global_position.y, at.z)
	return false


## Its flags jump, and shine.
func _wave(i: int) -> void:
	for f: Node3D in flags[i]:
		var tw := f.create_tween()
		tw.tween_property(f, "scale", Vector3.ONE * FLAG * 1.3, 0.1)
		tw.tween_property(f, "scale", Vector3.ONE * FLAG, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- play ---------------------------------------------------------------------------------

func start_play() -> void:
	speed_boost = 1.0
	_line_up()


func _line_up() -> void:
	next = 0
	her_next = 0
	lap = 0
	her_lap = 0
	hold = head_start
	_place = Vector3.INF
	_led = false
	for i in GATES - 1:
		_shine(i)
	ring.visible = true
	ring.global_position = gates[0]
	GroundCueScript.set_color(ring as Decal, COLORS[0])
	if flat(pony.global_position, gates[GATES - 1]) > 3.0:
		pony_to(gates[GATES - 1] - _on(GATES - 1) * 0.5, 8.0)
	sound(&"boom_count", player.global_position)


func _shine(i: int) -> void:
	for f: Node3D in flags[i]:
		tint(f, COLORS[i], 0.55 if i == next else 0.12)


## Metres run of the lap by whoever is making for gate `n` at `p`.
func _run_of(n: int, p: Vector3) -> float:
	return n * R - minf(flat(p, gates[n % GATES]), R * 1.3)


func race_point() -> Vector3:
	return gates[GATES - 1] if not gates.is_empty() else Vector3.INF


func step(delta: float, _dist: float) -> void:
	if next < GATES and flat(player.global_position, gates[next]) < THROUGH:
		if next < GATES - 1:
			_wave(next)
			burst(gates[next] + Vector3(0, 1.2, 0), COLORS[next], 8, 0.05)
			scene_cue(&"okay_sparkle", -3.0, 0.8 + 0.1 * next)
		next += 1
		if next >= GATES and lap + 1 < laps:
			# Under the arch and round again.
			lap += 1
			next = 0
			burst(gates[GATES - 1] + Vector3(0, 2.0, 0), COLORS[lap % COLORS.size()], 12, 0.2)
			scene_cue(&"whoosh_by", -4.0, 1.3)
			jolt(0.08)
			if lap + 1 == laps:
				sound(&"boom_count", player.global_position)
				say("Last lap! Eat my rainbow!")
			for i in GATES - 1:
				_shine(i)
		elif next >= GATES:
			ring.visible = false
			burst(gates[GATES - 1] + Vector3(0, 2.0, 0), COLORS[2], 14, 0.25)
			sound(&"race_win")
			say("Okay, that was kinda awesome.")
			win()
			return
		if next > 0:
			_shine(next - 1)
		if next < GATES - 1:
			_shine(next)
		ring.global_position = gates[next]
		GroundCueScript.set_color(ring as Decal, COLORS[next])
	if hold > 0.0:
		hold -= delta
		pony_face(gates[0])
		if hold <= 0.0:
			sound(&"race_gallop")
			scene_cue(&"whoosh_by", -4.0, 1.2)
		return
	# A RACE YOU SEE (2026-12-24: she ran just behind you the whole way, and in no picture of it was there a Rainbow Dash):
	# she comes past you like the wind on the first lap, stays half a length in front till the last, and over that one
	# you come up on her and past, if you run well. No slower than floor_speed, so dawdling loses it.
	_top = clampf(maxf(_top, player_speed()), 5.2, 8.0)
	var gap := _run_of(lap * GATES + next, player.global_position) - _run_of(her_lap * GATES + her_next, pony.global_position)
	var share: float = by_tier(0.87, 0.91, 0.95) + (0.04 if lap + 1 == laps else 0.0) - (0.12 if eased else 0.0)
	var place := -2.8 if lap + 1 < laps else lerpf(-2.8, 1.6, clampf((next + 1.0) / GATES, 0.0, 1.0))
	her_speed = clampf(_top * share + (gap - place) * 0.6, floor_speed * (0.8 if eased else 1.0), _top * (1.35 if lap + 1 < laps else 1.0))
	speed_boost = 1.35 if lap + 1 < laps else 1.0
	if gap < -4.0 and not _led:
		_led = true
		if misses < 2:
			say("What's the holdup?")
		show_mood(&"laugh", 1.2)
	elif gap > -1.5:
		_led = false
	if _she_runs(delta, her_speed):
		if misses < 2:
			say("Too slow! Again!")
		pony_act(&"laugh")
		fail()


func reset_round() -> void:
	_line_up()
	hold += 1.2


func make_easier() -> void:
	head_start += 1.0


func ending(s: float, d: float) -> void:
	super(s, d)
	t += d
	_ribbon(d)


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play" or not want_win or next >= GATES:
		return {}
	return {"to": gates[next]}
