extends "res://char_games/char_game.gd"
## RAINBOW DASH: "20% cooler". A lap round the meadow, between flags in the colors of the rainbow,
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
const THROUGH := 2.3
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
	head_start = by_tier(1.6, 1.2, 0.9)
	floor_speed = by_tier(4.2, 4.5, 4.75)


func arena_size() -> float:
	return R


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	super(delta, dist)
	if not done:
		_ribbon(delta)


func _setup() -> void:
	c = arena(arena_size())
	var a0 := atan2(player.global_position.x - c.x, player.global_position.z - c.z)
	for i in GATES:
		# (Her arch to one side of you: right over you, its post stood in front of everything.)
		var a := a0 + TAU * (i + 0.45) / GATES
		gates.append(open_spot(c + Vector3(sin(a), 0, cos(a)) * R, 1.6, 3.5, gates, 5.0))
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
	hold = head_start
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
	return n * R - minf(flat(p, gates[mini(n, GATES - 1)]), R * 1.3)


func race_point() -> Vector3:
	return gates[GATES - 1] if not gates.is_empty() else Vector3.INF


func step(delta: float, _dist: float) -> void:
	if next < GATES and flat(player.global_position, gates[next]) < THROUGH:
		if next < GATES - 1:
			_wave(next)
			burst(gates[next] + Vector3(0, 1.2, 0), COLORS[next], 8, 0.05)
			scene_cue(&"okay_sparkle", -3.0, 0.8 + 0.1 * next)
		next += 1
		if next >= GATES:
			ring.visible = false
			burst(gates[GATES - 1] + Vector3(0, 2.0, 0), COLORS[2], 14, 0.25)
			sound(&"race_win")
			say("Okay, that was kinda awesome.")
			win()
			return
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
	# ON YOUR SHOULDER: she runs to be just behind you if you run well, and no slower than
	# floor_speed, so dawdling loses it.
	var gap := _run_of(next, player.global_position) - _run_of(her_next, pony.global_position)
	her_speed = clampf(5.0 + (gap - 1.6) * 0.9, floor_speed * (0.8 if eased else 1.0), DASH_TOP)
	if gap < -1.0 and not _led:
		_led = true
		if misses < 2:
			say("What's the holdup?")
		show_mood(&"laugh", 1.2)
	elif gap > 0.5:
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
