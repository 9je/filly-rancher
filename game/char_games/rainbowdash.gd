extends "res://char_games/char_game.gd"
## RAINBOW DASH: THE IRON PONY. She has a score to keep, and somepony to beat.
##   1. THE LAP: once round the flags, red to purple, weaving through the barrels, home under her arch before her. A barrel
##      you hit goes over, daisies and all, and costs you your stride.
##   2. THE BELL: she bucks the puck up the tower: ding. Your turn: how high it goes is how fast you come at it. Ring it and
##      the bell comes off. It comes down again, on her.
##   3. THE ROPE: tug of war over the mud. She is up on her wings, to one side and then the other; you pull away from her
##      (the light on the grass is where to lean). She hangs over it for a moment first.
##      (2 and 3 come in either order; the barrels stand in one of three ways; who else is in the race is one of two.)
##   After each your horseshoe goes up on the board. So does a bolt of hers. She is keeping the score.
##   4. WINGS TIED: "No excuses." The last race, and she is behind, so the rope goes, and the end of it has you. Once round
##      over the meadow on the end of it, through the clouds, and down, short of the line, the two of you.
##      It is very quiet. The other one in the race walks past, over the line, and gets the medal.
## A miss is a point she already had: the same event again at once. SHOW: she does the lap.
##
## THE PICTURES (mlp.fandom.com, Fall Weather Friends/Gallery, looked at 2026-12-25): a red barrel with teal bands and
## daisies; a cream tower with a blue, white and red target at its foot; the board with a heart of horseshoes over it, her
## bolt in a dark square, and Dash putting up her own point while Fluttershy looks on; pointed tents in stripes; the long
## brown pit with a pony at each end of the rope and Dash above it on her wings; Applejack tying Dash's wings down with
## rope; 11 on Dash's flank and 42 on Twilight's; the two of them in one cloud of dust on the line, tied for last, and
## Twilight, who walked, with a medal on a ribbon.
## (Until 2026-12-25 it was the race alone, three or four times round.)

const Pose := preload("res://encounters/smash_pose.gd")
const LookHere := preload("res://world/look_here.gd")
const Kit := preload("res://systems/game_kit.gd")
const CrittersScript := preload("res://encounters/critters.gd")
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
var laps := 2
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



## What there is to do, in order: the lap, the bell and the rope (either first), and the last race.
var stages: Array[StringName] = [&"race", &"bell", &"rope", &"last"]
var stage_i := 0
## Where in it: each event has its own words for that.
var sub: StringName = &""
var sub_t := 0.0
var rng := RandomNumberGenerator.new()
## (A test asks for one turn of events; else it is drawn.)
static var ask_seed := -1
var barrels: Array[Node3D] = []
## Which side of the lane each stands: -1 in, 1 out. Three ways to stand them.
var sides: Array[float] = []
const WEAVES := [[1.0, -1.0, 1.0, -1.0, 1.0], [-1.0, -1.0, 1.0, 1.0, -1.0], [1.0, 1.0, -1.0, 1.0, -1.0]]
const BESIDE := 0.62
var _weave := 0
var _down: Array[bool] = []
## Metres each barrel you hit has cost you in this race.
var _spilt := 0.0
var _mine_was := -1.0
var board: Node3D
var hits := 0
var hers := 0
var tower: Node3D
var _puck: Node3D
var _bell: Node3D
var _puck_k := 0.0
var _puck_to := 0.0
var _fast := 0.0
var _front := Vector3.FORWARD
var need := 0.72
var pit: Node3D
var _ax := Vector3.FORWARD
var _side := 1.0
var _swing := 0.0
var _swing_t := 0.0
var pull := 0.0
var hold_on := 0.7
var _way: Node3D
var _spot: Node3D
var rope: MeshInstance3D
var fly: Kit.Flight
var her_at := Vector3.ZERO
var her_yaw := 0.0
var _from := Vector3.ZERO
var _wrap: Node3D
var _mud: Array[Node3D] = []
var hen: Node3D
var _hen_u := 0.3
var _clouds: Array[Node3D] = []
var _off_side := 0.0
var _a0 := 0.0
var _a1 := 0.0
var _medal: Node3D
var _mode: StringName = &""


func begin() -> void:
	timeout = 75.0
	show_seconds = 5.4
	head_start = by_tier(2.0, 1.7, 1.4)
	floor_speed = by_tier(3.7, 3.9, 4.2)
	need = by_tier(0.6, 0.74, 0.84)
	hold_on = by_tier(0.45, 0.52, 0.58)
	rng.seed = ask_seed if ask_seed >= 0 else randi()
	var n := rng.randi() if ask_seed < 0 else ask_seed
	_weave = posmod(n, 3)
	if posmod(n / 3, 2) == 1:
		stages = [&"race", &"rope", &"bell", &"last"]


## (The least of her laps and room beside it: a bigger one is run where it fits. She asked for 8.5 all round and then laid a
## smaller lap somewhere else, so nobody else knew where her ground was. 2026-12-31.)
const LEAST := 7.1


func arena_size() -> float:
	return LEAST if not _set else flat(gates[0], c) + LANE


## Back a little: the next flag is off to the side as often as not.
func stands_back() -> float:
	return 5.4


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		if not _find_course():
			return
		_set = true
		_arena_c = c
		_jobs = _things()
		for id in HER_SOUNDS:
			_jobs.append(SceneSound.stream.bind(id))
	if not _jobs.is_empty():
		# One thing a frame.
		(_jobs.pop_front() as Callable).call()
		if _jobs.is_empty():
			pony_to(c.lerp(gates[GATES - 1], 0.75), 6.0)
		return
	super(delta, dist)
	if not done:
		_ribbon(delta)
		_hen_walks(delta)
		_puck_moves(delta)
		_out_of_the_lens()


## A flag of hers a step from the lens filled the picture. And at the bell and the rope, which stand still among the
## flags, those between the lens and either of you are put away till it is over (one hung over her face for the whole
## tug of war, 2026-12-27); the lap needs them all.
var _put_away := {}


func _out_of_the_lens() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var still := _mode == &"bell" or _mode == &"rope"
	if not still:
		_put_away.clear()
	var eye := Vector2(cam.global_position.x, cam.global_position.z)
	for pair: Array in flags:
		for f: Node3D in pair:
			var at := Vector2(f.global_position.x, f.global_position.z)
			if still and not _put_away.has(f):
				for who: Node3D in [player, pony]:
					var to := Vector2(who.global_position.x, who.global_position.z)
					if at.distance_to(Geometry2D.get_closest_point_to_segment(at, eye, to)) < 1.2:
						_put_away[f] = true
			f.visible = at.distance_to(eye) > 2.6 and not _put_away.has(f)


# --- a clear run --------------------------------------------------------------------------

## THE WHOLE LAP IS CLEAR, not only its flags (owner, 2026-12-24: "too many environmental things blocking
## you"): each flag was put on open ground and nobody looked at the ground between them. Middles near her,
## turned a little and drawn in a little, a few each tick; the first with nothing in any lane is it, else
## the one with the least.
const LANE := 1.3
const TURNS: Array[float] = [0.45, 0.28, 0.62]
const SIZES: Array[float] = [8.5, 7.0, 5.8]
const MIDDLES := 41
## On the valley's map of open ground: its roomiest places, LOOK_REACH out like any game's (it was 32 m, 2026-12-31).
var _mids: Array[Vector3] = []
const COURSE_USEC := 2000
var _tried := 0
var _least := INF
var _base := Vector3.INF


func _find_course() -> bool:
	if _base == Vector3.INF:
		_base = arena(arena_size())
		_mids = OpenGround.middles(pony.global_position, 10.0, LOOK_REACH, MIDDLES - 1)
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
		if k == 0 and m > 0 and (flat(mid, _look_from) > LOOK_REACH or walled_off(_look_from, mid) or not is_open(mid, 1.2) or not open_line(_base, mid)):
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


## Every sound she will want, read one a frame at the start: the first of a kind used to stop the picture.
const HER_SOUNDS: Array[StringName] = [&"rock_plonk", &"pop_up", &"party_pop", &"bonk", &"okay_sparkle", &"whoosh_by", &"rope_strain", &"hush", &"fall_whistle", &"head_shake", &"ip_bell", &"ip_dong", &"dazed_stars", &"wing_flaps", &"rope_twang", &"mud", &"rump_thud", &"cluck", &"pinkie_squeak", &"fanfare"]

var _jobs: Array[Callable] = []


func _things() -> Array[Callable]:
	var out: Array[Callable] = []
	for i in GATES:
		out.append(_gate.bind(i))
	for i in GATES - 1:
		out.append(_barrel.bind(i))
	out.append(_line)
	out.append(_put_board)
	out.append(_put_hen)
	for i in 3:
		out.append(_tent.bind(i))
	out.append(func() -> void:
		tower = _stow(&"ip_tower", 0.92)
		_puck = tower.find_child("Puck*", true, false) as Node3D
		_bell = tower.find_child("Bell*", true, false) as Node3D
		_puck_y = _puck.position.y
		_bell_at = _bell.transform)
	out.append(func() -> void:
		pit = _stow(&"ip_mud", 1.0)
		tint(pit, MUD))
	out.append(func() -> void:
		_spot = ground_cue(c, Color(1.0, 0.85, 0.3), 1.0, 2.4)
		_way = ground_cue(c, Color(1.0, 0.85, 0.3), 0.8, 3.2)
		_spot.visible = false
		_way.visible = false
		rope = Kit.rope(self)
		fly = Kit.Flight.new(pony))
	return out


var _puck_y := 0.0
var _bell_at := Transform3D.IDENTITY


## Made now, wanted later.
func _stow(id: StringName, size: float) -> Node3D:
	var n := model(id, c, size)
	n.visible = false
	return n


func _gate(i: int) -> void:
	var on := _on(i)
	var side := on.cross(Vector3.UP)
	if i == GATES - 1:
		model(&"finish_arch", gates[i], 0.95, -on)
		flags.append([])
		return
	var pair := []
	for s: float in [-1.0, 1.0]:
		var f := model(&"track_flag", on_ground(gates[i] + side * HALF * s), FLAG, -on)
		tint(f, COLORS[i], 0.15)
		pair.append(f)
	# Her colors on the grass between them, so the lap reads as one rainbow.
	ground_cue(gates[i], COLORS[i], 1.5, 0.7)
	flags.append(pair)


func _barrel(i: int) -> void:
	barrels.append(model(&"ip_barrel", _barrel_at(i), 0.86, _on(i)))
	_down.append(false)


## Between flag i and the next, a little to one side of the way.
func _barrel_at(i: int) -> Vector3:
	var to := gates[i + 1] - gates[i]
	var out := ((gates[i] + to * 0.5 - c) * Vector3(1, 0, 1)).normalized()
	return on_ground(gates[i] + to * 0.52 + out * BESIDE * float(WEAVES[_weave][i]))


func _line() -> void:
	ring = ground_cue(gates[0], Color(1.0, 0.85, 0.3), 1.7, 3.2)
	ring.visible = false
	trail = MeshInstance3D.new()
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.mesh = ArrayMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	trail.material_override = m
	trail.top_level = true
	add_child(trail)
	trail.global_transform = Transform3D.IDENTITY


## Outside the lap, the nearest open ground to `a` (from the middle), INF if there is none.
func _outside(a: float, need_r: float, off: float) -> Vector3:
	var r := flat(gates[0], c)
	for turn: float in [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9]:
		for more: float in [0.0, 1.5]:
			var p := on_ground(c + Vector3(sin(a + turn), 0, cos(a + turn)) * (r + off + more))
			if is_open(p, need_r) and not under_tree(p, need_r + 1.5):
				return p
	return Vector3.INF


func _angle(i: int) -> float:
	return atan2(gates[i].x - c.x, gates[i].z - c.z)


func _put_board() -> void:
	var p := _outside(_angle(GATES - 1) - 0.55, 1.2, 2.4)
	if p != Vector3.INF:
		board = solid_model(&"ip_board", p, 1.0, (c - p) * Vector3(1, 0, 1))


func solid_model(id: StringName, at: Vector3, size: float, front: Vector3) -> Node3D:
	var n := model(id, at, size, front)
	solid(n)
	LookHere.give_way(self, get_child(-1))
	return n


func _tent(i: int) -> void:
	var p := _outside(_angle(GATES - 1) + [PI - 0.4, PI + 0.5, 1.5][i], 1.7, 4.2 + i * 0.6)
	if p != Vector3.INF:
		solid_model([&"ip_tent_a", &"ip_tent_b", &"ip_tent_c"][i], p, 1.0, (c - p) * Vector3(1, 0, 1))


## THE OTHER ONE IN THE RACE: forty-two on its side, and in no hurry. It is walking the lap from the first gun on.
func _put_hen() -> void:
	var is_hen := posmod(_weave + (1 if stages[1] == &"rope" else 0), 2) == 0
	hen = CrittersScript.chicken() if is_hen else CrittersScript.bunny()
	add_child(hen)
	hen.scale = Vector3.ONE * (1.25 if is_hen else 1.1)
	for s: float in [-1.0, 1.0]:
		var b := part(&"ip_bib42", hen, Vector3(0.17 * s, 0.27, 0.02), 0.62)
		b.rotation.y = PI * 0.5 * s
	hen.global_position = _hen_way(_hen_u)[0]


## [where, which way] at `u` flags round the lap, on the inside of it.
func _hen_way(u: float) -> Array:
	var i := clampi(int(u), 0, GATES - 1)
	var a := gates[(i + GATES - 1) % GATES]
	var b := gates[i]
	var inside := 1.15 if u < GATES - 0.7 else 1.15 * clampf((GATES - 0.25 - u) / 0.45, 0.0, 1.0)
	var p := a.lerp(b, u - i) if u < GATES else b + _on(GATES - 1) * (u - GATES) * R
	p += ((c - p) * Vector3(1, 0, 1)).normalized() * inside
	return [on_ground(p), ((b - a) * Vector3(1, 0, 1)).normalized() if u < GATES else _on(GATES - 1)]


func _hen_walks(delta: float) -> void:
	if hen == null or phase != &"play":
		return
	# (A flag further with every event, and all but home when she is wanted.)
	var till: float = [1.6, 2.9, 4.1, 4.9][stage_i]
	if sub in [&"tow", &"top", &"dive", &"heap"]:
		till = GATES - 0.22
	if sub == &"walks":
		till = GATES + 0.45
	var pace := 0.85 if till < GATES - 0.3 else (2.6 if sub == &"tow" else 0.95)
	if _hen_u >= till:
		return
	_hen_u = minf(till, _hen_u + pace * delta / maxf(1.0, flat(gates[0], gates[1])))
	var w := _hen_way(_hen_u)
	hen.global_position = w[0]
	hen.rotation.y = lerp_angle(hen.rotation.y, atan2(-(w[1] as Vector3).x, -(w[1] as Vector3).z), 1.0 - exp(-6.0 * delta))


# --- the score ----------------------------------------------------------------------------

func _score(mine: bool) -> void:
	var n := hits if mine else hers
	if mine:
		hits += 1
	elif hers < 3:
		hers += 1
	if board == null or n > 2:
		return
	var tok := part(&"ip_tok_shoe" if mine else &"ip_tok_bolt", board, Vector3(0.45 * n, 1.4 if mine else 1.98, 0.17), 0.9)
	tok.scale = Vector3.ONE * 2.2
	var tw := tok.create_tween()
	tw.tween_property(tok, "scale", Vector3.ONE * 0.9, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(burst.bind(board.global_transform * tok.position, Color(1.0, 0.85, 0.35), 10, 0.0))
	scene_cue(&"rock_plonk", -8.0, 1.5)


func fail() -> void:
	if not wandered_off():
		_score(false)
	super()


func _next_stage() -> void:
	_score(true)
	# (She is keeping the score.)
	if hers < hits:
		get_tree().create_timer(1.1, false).timeout.connect(func() -> void:
			if is_instance_valid(self) and not done and hers < hits:
				_score(false))
	stage_i += 1
	_enter(stages[stage_i])


func _enter(st: StringName) -> void:
	_mode = st
	_go(&"up")
	ring.visible = st in [&"race", &"last"]
	match st:
		&"race":
			_line_up()
		&"last":
			_tie()
			_line_up()
			hold = 3.0
		&"bell":
			_front = _open_way(4.6)
			var up := c + _front * -0.4
			_pop(tower, up, _front)
			_bell.transform = _bell_at
			_puck.position.y = _puck_y
			_puck_k = 0.0
			_puck_to = 0.0
			pony_to(_kick_at(), 7.0)
		&"rope":
			_ax = -_open_way(3.6, true)
			_pop(pit, c, _ax.cross(Vector3.UP))
			_dress()
			fly.hold(&"idle")
			her_at = pony.global_position
			_from = her_at


func _go(to: StringName) -> void:
	sub = to
	sub_t = 0.0


## The way out from the middle with the most room, yours first. `both`: and across from it.
func _open_way(far: float, both := false) -> Vector3:
	var you := ((player.global_position - c) * Vector3(1, 0, 1)).normalized()
	if you == Vector3.ZERO:
		you = Vector3.BACK
	for turn: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.3, -1.3, 1.9, -1.9, 2.5, -2.5, PI]:
		var d := you.rotated(Vector3.UP, turn)
		# (Nor with her arch across the picture.)
		if absf(angle_difference(atan2(d.x, d.z), _angle(GATES - 1))) < 0.75 and turn != 0.4:
			continue
		if is_open(c + d * far, 0.7) and open_line(c + d * 1.4, c + d * far) and (not both or is_open(c - d * far, 0.7)):
			return d
	return you


## Up out of a puff of cloud, with a bounce.
func _pop(n: Node3D, at: Vector3, front: Vector3) -> void:
	n.visible = true
	n.global_basis = Basis.looking_at(-front, Vector3.UP)
	n.global_position = on_ground(at)
	n.scale = Vector3.ONE * 0.05
	n.create_tween().tween_property(n, "scale", Vector3.ONE * (0.92 if n == tower else 1.0), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 6:
		var a := TAU * i / 6
		puff(n.global_position + Vector3(sin(a) * 1.3, 0.3, cos(a) * 1.3), 1.9, Color(1, 1, 1, 0.9), 0.9, 0.8)
	scene_cue(&"pop_up", -4.0, 0.8)


func _puff_away(n: Node3D) -> void:
	if n == null or not n.visible:
		return
	for i in 5:
		var a := TAU * i / 5
		puff(n.global_position + Vector3(sin(a) * 1.2, 0.5 + 0.4 * i, cos(a) * 1.2), 2.0, Color(1, 1, 1, 0.9), 0.9, 0.8)
	n.visible = false
	scene_cue(&"party_pop", -10.0, 0.8)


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
	var most := TRAIL * (5 if phase == &"show" else (3 if sub in [&"tow", &"top", &"dive"] else 1))
	# Standing, it runs out behind her.
	if _pts.size() > most or (_keep > 0.12 and _pts.size() > 1):
		_pts.pop_back()
	if _pts.size() > most:
		_pts.pop_back()
	var am := trail.mesh as ArrayMesh
	am.clear_surfaces()
	var n := _pts.size()
	if n < 3:
		return
	# (All six colors in one go, 2026-12-31: a corner at a time it was 3 to 8 ms of every frame she led you.)
	var bands := COLORS.size()
	var corners := PackedVector3Array()
	var hue := PackedColorArray()
	corners.resize(bands * n * 2)
	hue.resize(corners.size())
	var thin := 0.105 if sub not in [&"tow", &"top", &"dive"] else 0.06
	for j in n:
		var w := thin * minf(1.0, (n - j) / 14.0)
		var mid := _pts[j] + Vector3(0, 0.05 * sin(j * 0.5 - t * 9.0) + 3.0 * w, 0)
		for band in bands:
			var k := (band * n + j) * 2
			corners[k] = mid - Vector3(0, band * w, 0)
			corners[k + 1] = mid - Vector3(0, (band + 1) * w, 0)
			hue[k] = COLORS[band]
			hue[k + 1] = COLORS[band]
	if _ribbon_n != n:
		_ribbon_n = n
		_ribbon_order.clear()
		for band in bands:
			for j in n - 1:
				var k := (band * n + j) * 2
				_ribbon_order.append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2]))
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = corners
	all[Mesh.ARRAY_COLOR] = hue
	all[Mesh.ARRAY_INDEX] = _ribbon_order
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)


var _ribbon_n := 0
var _ribbon_order := PackedInt32Array()


# --- show ---------------------------------------------------------------------------------

func demo(delta: float, st: float) -> void:
	if _demo == 0:
		_demo = 1
		say("Iron Pony! You versus me!")
		sound(&"race_gallop")
		speed_boost = 1.35
		her_next = 0
	if st > 0.5 and her_next < GATES:
		_she_runs(delta, 11.0)


func demo_reset() -> void:
	_demo = 0
	her_next = 0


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
	return _she_races(delta, speed)


## She keeps the speed she is given (2026-12-24: left to her own legs she swung wide round every gate and stood
## against its posts, and was 60 m behind at the end of a race she was said to be in front in). Her place runs on along
## the outside of the gates, round the barrels, and she gallops with it.
var _place := Vector3.INF


func _lane(i: int) -> Vector3:
	return gates[i] + ((gates[i] - c) * Vector3(1, 0, 1)).normalized() * 0.9


## How far in she swings here for a barrel that stands out on her side.
func _swerve() -> Vector3:
	var out := Vector3.ZERO
	for i in barrels.size():
		if float(WEAVES[_weave][i]) > 0.0 and not _down[i]:
			var b := barrels[i].global_position
			var d := flat(_place, b)
			if d < 4.5:
				out += ((c - b) * Vector3(1, 0, 1)).normalized() * 1.7 * exp(-pow(d / 2.0, 2.0))
	return out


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
		if phase == &"show" and her_next < GATES - 1:
			_wave(her_next)
		her_next += 1
		if her_next >= GATES:
			if phase == &"show" or her_lap + 1 >= laps:
				return true
			her_lap += 1
			her_next = 0
	var to := _place + _swerve()
	pony.call("dash_to", to + (_lane(her_next) - _place).normalized() * 2.5, speed)
	var at := pony.global_position.lerp(to, 1.0 - exp(-9.0 * delta))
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
	_enter(stages[0])
	LookHere.at(self, gates[0])


func step(delta: float, _dist: float) -> void:
	sub_t += delta
	match _mode:
		&"race":
			_race(delta)
		&"bell":
			_ring_it(delta)
		&"rope":
			_tug(delta)
		&"last":
			if sub in [&"up", &"race"]:
				_race(delta)
			else:
				_finale(delta)


## What went wrong is done again, from where it began; what you have won stays won.
func reset_round() -> void:
	match _mode:
		&"race", &"last":
			_line_up()
			hold += 1.2
		&"bell":
			_puck_to = 0.0
			_go(&"you")
		&"rope":
			_go(&"back")


func make_easier() -> void:
	head_start += 1.0
	need -= 0.14
	hold_on -= 0.14


## Carried off mid-air by something else: the event begins again.
func ride_lost() -> void:
	super()
	if done or _mode == &"":
		return
	if _mode == &"rope":
		_go(&"back")
	elif _mode == &"last" and sub not in [&"heap", &"walks"]:
		_heap()


func can_act() -> bool:
	return _mode == &"bell" and sub == &"you" and flat(player.global_position, _kick_at()) < 2.6


func can_ask() -> bool:
	return _mode == &"race" and super()


# --- the lap, and the last one ------------------------------------------------------------

func _line_up() -> void:
	next = 0
	her_next = 0
	lap = 0
	her_lap = 0
	laps = 2 if _mode == &"race" else 1
	hold = head_start
	_place = Vector3.INF
	_led = false
	_spilt = 0.0
	_mine_was = -1.0
	_top = 5.2
	for i in barrels.size():
		_stand(i)
	for i in GATES - 1:
		_shine(i)
	ring.visible = true
	ring.global_position = gates[0]
	GroundCueScript.set_color(ring as Decal, COLORS[0])
	if flat(pony.global_position, gates[GATES - 1]) > 1.5:
		pony_to(gates[GATES - 1] - _on(GATES - 1) * 0.5, 8.0)
	sound(&"boom_count", player.global_position)


func _shine(i: int) -> void:
	for f: Node3D in flags[i]:
		tint(f, COLORS[i], 0.55 if i == next else 0.12)


func _stand(i: int) -> void:
	if not _down[i]:
		return
	_down[i] = false
	var b := barrels[i]
	b.global_transform = Transform3D(Basis.looking_at(-_on(i), Vector3.UP).scaled(Vector3.ONE * 0.05), _barrel_at(i))
	b.create_tween().tween_property(b, "scale", Vector3.ONE * 0.86, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Over it goes, and rolls, and the daisies go up.
func _tip(i: int, way: Vector3) -> void:
	_down[i] = true
	var b := barrels[i]
	way = (way * Vector3(1, 0, 1)).normalized()
	var axis := Vector3.UP.cross(way)
	var stood := b.global_basis.orthonormalized()
	var from := b.global_position
	var tw := b.create_tween()
	tw.tween_method(func(k: float) -> void:
		var over := 1.0 - pow(1.0 - k, 3.0)
		var fell := minf(1.0, k * 2.6)
		var p := from + way * 2.3 * over
		p.y = ground(p.x, p.z) + 0.44 * sin(fell * PI * 0.5) + 0.5 * maxf(0.0, sin(k * 2.6 * PI)) * float(k < 0.385)
		b.global_transform = Transform3D((Basis(axis, PI * 0.5 * fell + 2.4 * over) * stood).scaled(Vector3.ONE * 0.86), p), 0.0, 1.0, 1.0)
	for k in 7:
		var f := model(&"daisy", from + Vector3(0, 1.3, 0), 0.8)
		var to := from + way.rotated(Vector3.UP, (k - 3) * 0.5) * rng.randf_range(1.0, 2.6)
		to.y = ground(to.x, to.z)
		var h := rng.randf_range(1.2, 2.2)
		var fw := f.create_tween()
		fw.tween_method(func(u: float) -> void:
			f.global_position = (from + Vector3(0, 1.2, 0)).lerp(to, u) + Vector3(0, h * 4.0 * u * (1.0 - u), 0)
			f.rotation = Vector3(u * 7.0, k + u * 4.0, 0), 0.0, 1.0, 0.8)
		fw.tween_property(f, "scale", Vector3.ONE * 0.01, 0.25)
		fw.tween_callback(f.queue_free)
	for k in 5:
		puff(from + Vector3(0.6 * sin(k * 1.3), 0.3, 0.6 * cos(k * 1.3)), 1.3, Color(0.8, 0.66, 0.48, 0.75), 0.7, 0.7)
	scene_cue(&"bonk", -3.0, 0.8)
	jolt(0.14)


func _bumps() -> void:
	for i in barrels.size():
		if _down[i]:
			continue
		var d := (barrels[i].global_position - player.global_position) * Vector3(1, 0, 1)
		if d.length() < 0.82 and up_by() < 1.0:
			_tip(i, d if d.length() > 0.05 else way_of(player))
			_spilt += by_tier(1.0, 1.6, 2.2)
			if player.has_method("stumble"):
				player.call("stumble", 0.8)
			show_mood(&"laugh", 1.0)


## Metres run of the lap by whoever is making for gate `n` at `p`.
func _run_of(n: int, p: Vector3) -> float:
	return n * R - minf(flat(p, gates[n % GATES]), R * 1.3)


func race_point() -> Vector3:
	return gates[GATES - 1] if not gates.is_empty() else Vector3.INF


func _race(delta: float) -> void:
	_bumps()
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
			say("Last lap! Eat my rainbow!")
			for i in GATES - 1:
				_shine(i)
		elif next >= GATES:
			ring.visible = false
			burst(gates[GATES - 1] + Vector3(0, 2.0, 0), COLORS[2], 14, 0.25)
			sound(&"race_win")
			if _mode == &"race":
				say("Lucky! Next one!")
				show_mood(&"worried", 1.4)
				_next_stage()
			else:
				_snap()
			return
		if next > 0:
			_shine(next - 1)
		if next < GATES - 1:
			_shine(next)
		ring.global_position = gates[next]
	if hold > 0.0:
		hold -= delta
		pony_face(gates[0])
		if hold <= 0.0:
			_go(&"race")
			sound(&"race_gallop")
			scene_cue(&"whoosh_by", -4.0, 1.2)
		return
	# A RACE YOU SEE (2026-12-24: she ran just behind you the whole way, and in no picture of it was there a Rainbow Dash):
	# she comes past you like the wind on the first lap, stays half a length in front till the last, and over that one
	# you come up on her and past, if you run well. No slower than floor_speed, so dawdling loses it.
	var last := lap + 1 >= laps
	var mine := _run_of(lap * GATES + next, player.global_position)
	# (As fast as you are getting round, not as fast as you can go: with barrels to go round, 2026-12-25, those are two things.)
	if _mine_was >= 0.0:
		_top = clampf(lerpf(_top, clampf((mine - _mine_was) / maxf(delta, 0.001), 0.0, 9.0), 1.0 - exp(-0.7 * delta)), floor_speed, 8.0)
	_mine_was = mine
	var gap := mine - _run_of(her_lap * GATES + her_next, pony.global_position)
	var share: float = by_tier(0.93, 0.97, 1.0) - (0.12 if eased else 0.0)
	var place := -2.8 if not last else lerpf(-2.8, 1.6, clampf((next + 1.0) / GATES, 0.0, 1.0))
	if _mode == &"last":
		# Her wings tied down: she is not used to being behind, and she is.
		place = 2.2
		share -= 0.03
	place -= _spilt
	her_speed = clampf(_top * share + (gap - place) * 0.8, floor_speed * (0.8 if eased else 1.0), _top * (1.35 if not last else 1.15))
	speed_boost = 1.35 if not last else 1.0
	if gap < -4.0 and not _led:
		_led = true
		if misses < 2:
			say("What's the holdup?")
		show_mood(&"laugh", 1.2)
	elif gap > -1.5:
		_led = false
	if _mode == &"last" and next >= GATES - 2 and flat(pony.global_position, player.global_position) < 9.0:
		_snap()
		return
	if _she_runs(delta, her_speed):
		if misses < 2:
			say("Too slow! Again!")
		pony_act(&"laugh")
		fail()


## "I could beat you with my wings tied!"
func _tie() -> void:
	say("No wings! I'll STILL win!")
	if _wrap == null:
		_wrap = model(&"ip_wrap", pony.global_position)
		_wrap.scale = Vector3.ONE * WRAP
	Kit.pin(pony, _wrap, Transform3D(Basis().scaled(WRAP_SIZE), WRAP_AT), ["DEF_Chest2", "DEF_Chest1", "DEF_Hip"])
	scene_cue(&"rope_strain", -4.0)


const WRAP := 0.6
const WRAP_SIZE := Vector3(0.54, 0.44, 0.8)
const WRAP_AT := Vector3(0, 0.85, 0.0)


# --- the bell -----------------------------------------------------------------------------

## Where you kick it from.
func _kick_at() -> Vector3:
	return on_ground(tower.global_position + _front * 1.25)


func _her_side() -> Vector3:
	return on_ground(tower.global_position + _front * 1.5 + _front.cross(Vector3.UP) * 2.5)


func _puck_moves(delta: float) -> void:
	if tower == null or not tower.visible:
		return
	_puck_k = move_toward(_puck_k, _puck_to, delta * (2.6 if _puck_to > _puck_k else 0.9))
	_puck.position.y = _puck_y + 2.85 * (1.0 - pow(1.0 - _puck_k, 1.6))


func _ring_it(delta: float) -> void:
	_fast = maxf(player_speed(), move_toward(_fast, 0.0, delta * 9.0))
	var kick := _kick_at()
	match sub:
		&"up":
			# Hers first.
			if sub_t > 0.4 and (flat(pony.global_position, kick) < 0.8 or sub_t > 2.6):
				_go(&"hers")
				fly.hold(&"idle")
				her_yaw = atan2(-_front.x, -_front.z)
				if fly.pose != null:
					fly.pose.fore_reach = 0.0
		&"hers":
			var k := smoothstep(0.35, 0.55, sub_t) * (1.0 - smoothstep(0.75, 1.0, sub_t))
			fly.up(0.0, k)
			fly.put(kick.lerp(kick + _front * 0.25, k) + Vector3(0, 0.12 * k, 0), her_yaw, -0.5 * k)
			if sub_t > 0.5 and _puck_to == 0.0 and sub_t < 0.9:
				_kicked(1.0)
			if sub_t > 0.92 and sub_t - delta <= 0.92:
				_ding()
				say("Ding! Beat that.")
				_puck_to = 0.0
			if sub_t > 1.25:
				_let_her_down()
				pony_to(_her_side(), 5.0)
				_go(&"you")
		&"you":
			_spot.visible = true
			_spot.global_position = kick
			_spot.scale = Vector3.ONE * (1.0 + 0.12 * sin(t * 6.0))
			if not pony.call("is_dashing"):
				pony_face(player.global_position)
		&"wind":
			# (Your hooves on their way to it: it gives when they land.)
			if sub_t >= Pose.HIT:
				_go(&"hit")
				_kicked(_blow)
		&"hit":
			if sub_t > 0.5:
				if _puck_to >= 1.0:
					_ding()
					_go(&"off")
					# It comes off its hook.
					var b := _bell.create_tween().set_parallel()
					b.tween_property(_bell, "position:y", _bell_at.origin.y + 14.0, 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
					b.tween_property(_bell, "rotation:x", TAU * 3.0, 0.75)
				else:
					_go(&"short")
		&"short":
			if sub_t > 0.45:
				if misses < 3:
					say("Run at it! Then kick!" if _fast < 1.0 else "Aw. So close.")
				fail()
		&"off":
			_spot.visible = false
			# (Out into the ring, looking for it.)
			pony_face(pony.global_position + _front * 6.0 + _front.cross(Vector3.UP) * 2.5 * sin(sub_t * 2.2))
			if _tick(0.6, delta):
				say("Whoa. Where did it...")
				scene_cue(&"hush", -6.0)
			if _tick(1.75, delta):
				scene_cue(&"fall_whistle", -6.0, 1.4)
				her_at = pony.global_position
			if sub_t > 1.75:
				# Down again. On her.
				var k := clampf((sub_t - 1.75) / 0.62, 0.0, 1.0)
				var on := _crown()
				_bell.global_transform = Transform3D(Basis().scaled(Vector3.ONE * HAT), on + Vector3(0, 9.0 * (1.0 - k * k), 0))
				if k >= 1.0:
					_hatted()
		&"hat":
			var wob := sin(sub_t * 17.0) * 0.16 * exp(-sub_t * 1.1)
			fly.put(her_at + _front.cross(Vector3.UP) * 0.5 * sin(sub_t * 2.6) * smoothstep(0.0, 0.8, sub_t), her_yaw + 0.5 * sin(sub_t * 3.1), wob * 0.5, wob)
			_bell.global_transform = Transform3D(Basis(Vector3.FORWARD, wob * 1.5).scaled(Vector3.ONE * HAT), _crown())
			if sub_t > 2.1:
				_let_her_down()
				pony_act(&"shake")
				scene_cue(&"head_shake", -4.0)
				_go(&"shakes")
				var on := _crown()
				var over := _front.cross(Vector3.UP)
				_bell.create_tween().tween_method(func(k: float) -> void:
					_bell.global_transform = Transform3D(Basis(_front, -k * 9.0).scaled(Vector3.ONE * HAT * (1.0 - 0.9 * k * k)), on + over * 3.0 * k + Vector3(0, 6.0 * k * (1.0 - k) - 0.8 * k, 0)), 0.0, 1.0, 0.7)
		&"shakes":
			if sub_t > 1.0:
				say("...That doesn't count.")
				_puff_away(tower)
				Kit.unpin(_hat_at)
				_hat_at = null
				_next_stage()


const HAT := 2.2


var _hat_at: Node3D


## Where its hook is when its rim is down over her ears.
func _crown() -> Vector3:
	if _hat_at == null or not is_instance_valid(_hat_at):
		_hat_at = Node3D.new()
		Kit.pin(pony, _hat_at, Transform3D(Basis(), Vector3(0, 2.5, -0.42)), ["DEF_Head"])
	return _hat_at.global_position


func _tick(at: float, delta: float) -> bool:
	return sub_t >= at and sub_t - delta < at


## How hard your kick will land.
var _blow := 0.0


func _kicked(k: float) -> void:
	_puck_to = k
	var at := tower.global_position + _front * 0.35 + Vector3(0, 0.75, 0)
	burst(at, Color(1.0, 0.9, 0.5), 10, 0.0)
	for i in 4:
		puff(at + Vector3(sin(i * 1.6), cos(i * 1.6), 0) * 0.35, 0.8, Color(1, 1, 1, 0.8), 0.3, 0.4)
	scene_cue(&"bonk", -2.0, 1.1)
	tower.create_tween().tween_method(func(u: float) -> void: tower.rotation.z = 0.05 * sin(u * 22.0) * (1.0 - u), 0.0, 1.0, 0.5)


func _ding() -> void:
	scene_cue(&"ip_bell", -3.0)
	jolt(0.1)
	burst(tower.global_position + Vector3(0, 4.3, 0) + _front * 0.3, Color(1.0, 0.85, 0.3), 16, 0.0)


func _hatted() -> void:
	_go(&"hat")
	fly.hold(&"idle")
	her_at = pony.global_position
	her_yaw = atan2(-way_of(pony).x, -way_of(pony).z)
	scene_cue(&"ip_dong", 0.0)
	scene_cue(&"dazed_stars", -8.0)
	jolt(0.25)
	burst(_crown() + Vector3(0, 0.3, 0), Color(1.0, 0.9, 0.4), 14, 0.0)
	for i in 6:
		var a := TAU * i / 6
		puff(her_at + Vector3(sin(a) * 0.7, 0.15, cos(a) * 0.7), 1.1, Color(0.85, 0.75, 0.6, 0.7), 0.4, 0.6)


func _let_her_down() -> void:
	fly.up(0.0, 0.0)
	fly.let_go(ground(pony.global_position.x, pony.global_position.z))
	if fly.pose != null:
		fly.pose.fore_reach = deg_to_rad(-62.0)


func act() -> void:
	if not can_act():
		return
	# (It is the run that counts: where along the last step you press costs next to nothing.)
	var near := clampf(1.0 - (flat(player.global_position, _kick_at()) - 1.2) * 0.12, 0.85, 1.0)
	var k := clampf(_fast / 5.0, 0.3, 1.0) * near
	_blow = 1.0 if k >= need else k / need * 0.9
	_spot.visible = false
	if player.has_method("get_animation_player"):
		Pose.kick_at(player, tower.global_position, 1.2)  # (Not the harness's stand-in: it has no body to pose.)
	_go(&"wind")


# --- the rope -----------------------------------------------------------------------------

func _your_end() -> Vector3:
	return on_ground(c - _ax * (3.35 + 0.0))


func _tug(delta: float) -> void:
	var side := _ax.cross(Vector3.UP)
	var beat := 0.12 * sin(t * 7.0)
	match sub:
		&"up", &"back":
			# Over to her side of it, on her wings; the end of the rope lies on yours.
			var k := smoothstep(0.0, 1.0, sub_t / 1.1)
			if sub_t <= delta * 1.5:
				_from = pony.global_position
				fly.hold(&"idle")
				pull = 0.0
				_swing = 0.0
				_side = 1.0 if rng.randf() < 0.5 else -1.0
				if sub == &"up":
					say("Tug of war! Mud loses!")
			her_at = _from.lerp(on_ground(c + _ax * 3.1) + Vector3(0, 1.15, 0), k) + Vector3(0, sin(k * PI) * 0.8, 0)
			her_yaw = lerp_angle(her_yaw, atan2(_ax.x, _ax.z), k)
			fly.up(k, 0.35 * k)
			fly.put(her_at + Vector3(0, beat * k, 0), her_yaw)
			_spot.visible = true
			_spot.scale = Vector3.ONE * (1.0 + 0.12 * sin(t * 6.0))
			_spot.global_position = _your_end()
			Kit.draw_rope(rope, Kit.slack(Kit.mouth(pony), _your_end() + Vector3(0, 0.08, 0), 0.5 * k))
			if k >= 1.0 and flat(player.global_position, _your_end()) < 1.5:
				_from = player.global_position
				_spot.visible = false
				scene_cue(&"wing_flaps", -10.0)
				_swing_t = 1.0
				_go(&"pull")
		&"pull":
			_swing_t -= delta
			if _swing_t <= 0.0:
				_side = -_side
				_swing_t = by_tier(2.9, 2.5, 2.0) * rng.randf_range(0.85, 1.25)
				scene_cue(&"whoosh_by", -12.0, 1.5)
			# (She hangs a moment before she goes over: that is when you see it coming.)
			_swing = lerpf(_swing, _side, 1.0 - exp(-4.5 * delta))
			var lean := (-_ax - side * _side).normalized()
			var wish := ride_wish()
			var ready := smoothstep(0.6, 1.4, sub_t)
			var good := wish.dot(lean) - hold_on
			pull += clampf(good * 0.95, by_tier(-0.25, -0.36, -0.5), 0.42) * ready * delta
			var you := _your_end() + _ax * (-pull * 0.75 if pull < 0.0 else -pull * 0.5)
			you += wish * 0.25 + side * 0.02 * sin(t * 40.0)
			you.y = ground(you.x, you.z)
			var in_k := smoothstep(0.0, 0.35, sub_t)
			ride(_from.lerp(you, in_k), true)
			ride_facing(atan2(-_ax.x, -_ax.z), clampf(wish.dot(side) * 0.3, -0.3, 0.3))
			_struggle(delta, wish.length() > 0.3)
			her_at = on_ground(c + _ax * (3.1 - maxf(pull, 0.0) * 2.0 - pull * 0.3)) + side * _swing * 1.5 + Vector3(0, 1.15 + 0.35 * absf(_swing), 0)
			her_yaw = atan2(_ax.x, _ax.z) + _swing * 0.5
			fly.put(her_at + Vector3(0, beat, 0), her_yaw, 0.25, _swing * 0.45)
			fly.up(1.0, 0.45, 4.2)
			Kit.draw_rope(rope, Kit.slack(Kit.mouth(pony), Kit.mouth(player), 0.04, 0.02, t))
			_way.visible = sub_t > 0.4
			_way.global_position = on_ground(you + lean * 1.5)
			_way.scale = Vector3.ONE * (1.0 + 0.2 * sin(t * 9.0))
			GroundCueScript.set_color(_way as Decal, Color(0.45, 1.0, 0.45) if good > 0.0 else Color(1.0, 0.8, 0.25))
			if int(sub_t / 0.8) != int((sub_t - delta) / 0.8):
				scene_cue(&"rope_strain", -10.0, 1.0 + pull * 0.4)
			if pull >= 1.0:
				_way.visible = false
				_go(&"boast")
			elif pull <= -1.0:
				_way.visible = false
				_go(&"mine")
				_from = you
		&"boast":
			# Out over the middle of it she has something to say. She was holding on with her teeth.
			ride(_your_end() - _ax * 0.5, true)
			ride_facing(atan2(-_ax.x, -_ax.z))
			her_at = her_at.lerp(on_ground(c + _ax * 0.35) + Vector3(0, 1.5, 0), 1.0 - exp(-4.0 * delta))
			if sub_t < 0.75:
				fly.put(her_at + Vector3(0, beat, 0), her_yaw, 0.0, 0.0)
				Kit.draw_rope(rope, Kit.slack(Kit.mouth(pony), Kit.mouth(player), 0.1))
			if _tick(0.75, delta):
				say("Ha! Is that all you g--")
				pony_act(&"talk")
				scene_cue(&"rope_twang", -6.0, 1.3)
			if sub_t >= 0.75:
				# It goes, and so does she: a moment on nothing at all, then down.
				Kit.draw_rope(rope, Kit.slack(on_ground(c - _ax * (0.6 + sub_t)) + Vector3(0, 0.12, 0), Kit.mouth(player), 0.25))
				var fall := maxf(0.0, sub_t - 1.35)
				fly.up(1.0 if fall <= 0.0 else 0.0, 0.45, 7.0 if fall <= 0.0 else 1.0)
				var y := maxf(ground(c.x, c.z) - SUNK, her_at.y - 11.0 * fall * fall)
				fly.put(Vector3(her_at.x, y, her_at.z), her_yaw, 0.0, 0.14 * sin(sub_t * 26.0) * float(fall <= 0.0))
				if fall > 0.0 and y <= ground(c.x, c.z) - SUNK + 0.02:
					her_at.y = y
					_splat(pony.global_position, true)
					_go(&"mud")
		&"mud":
			if sub_t < 0.5:
				ride(_your_end() - _ax * 0.5, true)
				ride_facing(atan2(-_ax.x, -_ax.z))
			else:
				ride_end()
				Kit.no_rope(rope)
			fly.put(her_at, her_yaw)
			fly.hold(&"sit")
			if _tick(1.3, delta):
				scene_cue(&"head_shake", -3.0)
				pony.call("_play", &"shake")
				_flick()
			if sub_t > 1.3:
				fly.hold(&"shake")
			if sub_t > 2.2:
				_out_of_it()
				say("Two out of three? Four?")
				_puff_away(pit)
				_next_stage()
		&"mine":
			# In you go.
			var k := clampf(sub_t / 0.35, 0.0, 1.0)
			var into := on_ground(c - _ax * 1.5) - Vector3(0, 0.15, 0)
			ride(_from.lerp(into, k) + Vector3(0, sin(k * PI) * 0.7, 0), true)
			ride_facing(atan2(-_ax.x, -_ax.z), 0.0, &"sit" if k >= 1.0 else &"")
			Kit.no_rope(rope)
			fly.put(her_at + Vector3(0, beat, 0), her_yaw)
			if _tick(0.35, delta):
				_splat(into, false)
				show_mood(&"laugh", 1.4)
			if sub_t > 1.4:
				ride(_your_end(), true)
				ride_end()
				fail()


var _dig := 0.0
## How deep it is.
const SUNK := 0.42
## (In the sun a flat brown comes out twice as light as it is painted.)
const MUD := Color(0.27, 0.17, 0.1)


## Hooves dug in: dirt, and a pony who means it.
func _struggle(delta: float, hard: bool) -> void:
	_dig -= delta
	if hard and _dig <= 0.0:
		_dig = 0.22
		var at := player.global_position + Vector3(rng.randf_range(-0.3, 0.3), 0.08, rng.randf_range(-0.3, 0.3))
		puff(at, 0.7, Color(0.72, 0.56, 0.38, 0.7), 0.35, 0.5)
		if player.has_method("play_once") and _anim_free():
			player.call("play_once", &"struggle")


var _again := 0.0


func _anim_free() -> bool:
	if t < _again:
		return false
	_again = t + 0.9
	return true


## Up it goes. `her`: and stays on her.
func _splat(at: Vector3, her: bool) -> void:
	scene_cue(&"mud", 0.0)
	jolt(0.3)
	for i in 14:
		var g := model(&"ip_splat", at + Vector3(0, 0.3, 0), rng.randf_range(0.35, 0.9))
		tint(g, MUD)
		var to := at + Vector3(sin(i * 0.9), 0, cos(i * 0.9)) * rng.randf_range(0.8, 2.6)
		to.y = ground(to.x, to.z)
		var h := rng.randf_range(0.8, 2.3)
		var from := at + Vector3(0, 0.3, 0)
		var tw := g.create_tween()
		tw.tween_method(func(u: float) -> void:
			g.global_position = from.lerp(to, u) + Vector3(0, h * 4.0 * u * (1.0 - u), 0)
			g.rotation = Vector3(u * 5.0, i, u * 3.0), 0.0, 1.0, rng.randf_range(0.5, 0.75))
		tw.tween_property(g, "scale", Vector3.ONE * 0.01, 0.3)
		tw.tween_callback(g.queue_free)
	for i in 6:
		puff(at + Vector3(sin(i) * 0.7, 0.3, cos(i) * 0.7), 1.5, Color(0.42, 0.28, 0.18, 0.8), 0.8, 0.6)
	if her:
		for g in _mud:
			if is_instance_valid(g):
				g.visible = true


## The mud she will be wearing, put on her while she stands up straight, and not seen till then.
func _dress() -> void:
	_clean(0)
	for w: Array in [[Vector3(0.21, 0.95, -0.12), PI * 0.5, 0.95, "DEF_Chest2"], [Vector3(-0.22, 0.88, -0.02), -PI * 0.5, 1.1, "DEF_Chest2"],
			[Vector3(0.24, 0.92, 0.28), PI * 0.5, 0.8, "DEF_Hip"], [Vector3(-0.24, 0.98, 0.3), -PI * 0.5, 0.7, "DEF_Hip"],
			[Vector3(0.12, 1.74, -0.66), PI * 0.92, 0.8, "DEF_Head"], [Vector3(-0.31, 1.32, -0.55), -PI * 0.62, 0.75, "DEF_Head"],
			[Vector3(0.05, 0.92, -0.38), PI, 1.0, "DEF_Chest2"], [Vector3(0.05, 1.27, -0.74), PI, 0.36, "DEF_Head"]]:
		var g := model(&"ip_splat", pony.global_position, 1.0)
		tint(g, MUD)
		g.visible = false
		Kit.pin(pony, g, Transform3D(Basis(Vector3.UP, w[1]).scaled(Vector3.ONE * float(w[2]) * 0.8), w[0]), [w[3], "DEF_Hip"])
		_mud.append(g)


## Off with it.
func _flick() -> void:
	for i in 8:
		var a := TAU * i / 8
		puff(pony.global_position + Vector3(sin(a) * 0.9, 0.9, cos(a) * 0.9), 0.6, Color(0.42, 0.28, 0.18, 0.9), 0.1, 0.5)
	_clean(2)


func _clean(leave: int) -> void:
	while _mud.size() > leave:
		Kit.unpin(_mud.pop_front())


func _out_of_it() -> void:
	fly.up(0.0, 0.0)
	var to := on_ground(c + _ax * 3.2)
	fly.put(to, her_yaw)
	fly.let_go(to.y)
	pony_act(&"shake")


# --- the last of it -----------------------------------------------------------------------

const ROUND := 4.6
const TOP := 6.6


## THE ROPE GOES: she is up, and there is a pony on the end of it.
func _snap() -> void:
	ring.visible = false
	_go(&"tow")
	say("Okay. WINGS.")
	scene_cue(&"rope_twang", 0.0)
	scene_cue(&"whoosh_by", -2.0, 1.1)
	jolt(0.25)
	Kit.unpin(_wrap)
	_wrap = null
	fly.hold(&"idle")
	burst(pony.global_position + Vector3(0, 0.9, 0), Color(1.0, 0.85, 0.4), 18, 0.0)
	for i in 6:
		puff(pony.global_position + Vector3(sin(i) * 0.6, 0.3, cos(i) * 0.6), 1.5, Color(1, 1, 1, 0.85), 0.8, 0.6)
	her_at = pony.global_position
	_from = player.global_position
	her_yaw = atan2(-way_of(pony).x, -way_of(pony).z)
	_a0 = atan2(her_at.x - c.x, her_at.z - c.z)
	# Round the way the lap goes, and to a stop over the meadow short of her own arch.
	var arch := _angle(GATES - 1)
	_a1 = _a0 + TAU + fposmod(arch - 0.75 - _a0, TAU) - (TAU if fposmod(arch - 0.75 - _a0, TAU) > PI else 0.0)
	for i in 6:
		var k := 0.26 + i * 0.11
		var p: Vector3 = _air(k) + _across(k) * [0.9, -0.9, 0.7, -0.8, 0.9, -0.7][i]
		var cl := model(&"cloud", p - Vector3(0, 1.3, 0), 0.55)
		_clouds.append(cl)


## Her way through the air, 0 to 1.
func _air(k: float) -> Vector3:
	var a := lerpf(_a0, _a1, k)
	var r := lerpf(flat(her_at, c), clampf(flat(gates[0], c) * 0.72, 4.0, 6.0), smoothstep(0.0, 0.25, k))
	var p := c + Vector3(sin(a), 0, cos(a)) * r
	p.y = lerpf(her_at.y, c.y + TOP, smoothstep(0.0, 0.75, k))
	return p


func _across(k: float) -> Vector3:
	var a := lerpf(_a0, _a1, k)
	return Vector3(sin(a), 0, cos(a))


func _finale(delta: float) -> void:
	match sub:
		&"tow", &"top":
			var u := sub_t / ROUND if sub == &"tow" else 1.0
			var k := 1.0 - pow(1.0 - minf(u, 1.0), 1.35)
			var p := _air(k)
			var ahead := _air(minf(k + 0.01, 1.0)) - _air(minf(k, 0.99))
			var her := p + Vector3(0, 0.18 * sin(t * 5.0), 0)
			if sub == &"tow":
				her_yaw = lerp_angle(her_yaw, atan2(-ahead.x, -ahead.z), 1.0 - exp(-10.0 * delta))
			else:
				var down := _short_of_it() - her
				her_yaw = lerp_angle(her_yaw, atan2(-down.x, -down.z), 1.0 - exp(-5.0 * delta))
			fly.up(1.0, 1.0 if sub == &"tow" else 0.3, 4.5 if sub == &"tow" else 2.4)
			fly.put(her, her_yaw, 0.2 * (1.0 - k), -0.35 if sub == &"tow" else 0.0)
			_off_side = lerpf(_off_side, ride_wish().dot(_across(k)) * 1.5, 1.0 - exp(-5.0 * delta))
			var k2 := maxf(0.0, k - 0.075 * (1.0 if sub == &"tow" else maxf(0.0, 1.0 - sub_t)))
			var you := _air(k2) + _across(k2) * _off_side - Vector3(0, 1.8, 0)
			if sub == &"top":
				you -= Vector3(sin(her_yaw), 0, cos(her_yaw)) * -0.9
			you.y = maxf(you.y, ground(you.x, you.z) + 0.05)
			var on := _from.lerp(you, smoothstep(0.0, 0.5, sub_t) if sub == &"tow" else 1.0)
			ride(on, false)
			ride_facing(her_yaw, clampf(-_off_side * 0.25, -0.4, 0.4), &"jump" if sub == &"tow" else &"")
			Kit.draw_rope(rope, Kit.slack(pony.global_position + Vector3(0, 0.62, 0), player.global_position + Vector3(0, 0.95, 0), 0.05 if sub == &"tow" else 0.35, 0.015, t))
			for cl: Node3D in _clouds.duplicate():
				if not is_instance_valid(cl):
					continue
				if player.global_position.distance_to(cl.global_position + Vector3(0, 0.2, 0)) < 1.35 or pony.global_position.distance_to(cl.global_position) < 1.0:
					_clouds.erase(cl)
					for i in 5:
						puff(cl.global_position + Vector3(sin(i * 1.3), 0.3 * cos(i), cos(i * 1.3)) * 0.6, 1.3, Color(1, 1, 1, 0.95), 0.2, 0.7)
					burst(cl.global_position, COLORS[_clouds.size() % COLORS.size()], 10, 0.0)
					scene_cue(&"okay_sparkle", -3.0, 1.5 - 0.12 * _clouds.size())
					cl.queue_free()
			if sub == &"tow" and u >= 1.0:
				_go(&"top")
				_pts.clear()
				scene_cue(&"hush", -4.0)
				say("Easy win. Watch this.")
			elif sub == &"top" and sub_t > 1.7:
				_go(&"dive")
				her_at = pony.global_position
				_from = player.global_position
				scene_cue(&"fall_whistle", -3.0, 1.1)
		&"dive":
			var k := clampf(sub_t / 0.8, 0.0, 1.0)
			var to := _short_of_it()
			her_yaw = lerp_angle(her_yaw, atan2(-(to - her_at).x, -(to - her_at).z), 1.0 - exp(-12.0 * delta))
			fly.up(0.6, 1.0, 8.0)
			fly.put(her_at.lerp(to, k * k * 0.4 + k * 0.6) * Vector3(1, 0, 1) + Vector3(0, lerpf(her_at.y, to.y + 0.1, k * k), 0), her_yaw, -0.9 * sin(k * PI * 0.8), 5.0 * k * k)
			var you := _from.lerp(to + _on(GATES - 1) * -0.6, k * 0.7 + 0.3 * k * k)
			you.y = lerpf(_from.y, to.y + 0.1, k * k)
			ride(you, false)
			ride_facing(her_yaw, sin(k * 9.0) * 0.5, &"jump")
			Kit.draw_rope(rope, Kit.slack(pony.global_position + Vector3(0, 0.62, 0), player.global_position + Vector3(0, 0.95, 0), 0.1))
			if k >= 1.0:
				_heap()
		&"heap", &"walks":
			_in_a_heap(delta)


func _short_of_it() -> Vector3:
	return on_ground(gates[GATES - 1] - _on(GATES - 1) * 2.3)


## Down, a nose short of the line, in one cloud.
func _heap() -> void:
	ride_end()
	Kit.no_rope(rope)
	for cl in _clouds:
		if is_instance_valid(cl):
			cl.queue_free()
	_clouds.clear()
	_go(&"heap")
	fly.up(0.0, 0.0)
	her_at = _short_of_it() - _in_side() * 0.6
	_pts.clear()
	scene_cue(&"rump_thud", 0.0)
	scene_cue(&"bonk", -2.0)
	jolt(0.4)
	_from = on_ground(her_at + _in_side() * 1.2 - _on(GATES - 1) * 0.2)
	her_yaw = atan2(-(-_on(GATES - 1)).x, -(-_on(GATES - 1)).z) + 2.6
	_brawl = 0.0


var _brawl := 0.0


func _in_a_heap(delta: float) -> void:
	var on := _on(GATES - 1)
	var fight := sub == &"heap" and sub_t < 1.25
	_brawl -= delta
	if fight and _brawl <= 0.0:
		_brawl = 0.03
		var a := rng.randf() * TAU
		var p := her_at.lerp(_from, 0.5) + Vector3(sin(a) * 0.9, rng.randf_range(0.2, 1.3), cos(a) * 0.9)
		puff(p, rng.randf_range(1.8, 2.9), Color(0.9, 0.82, 0.68, 1.0), 0.25, 1.0)
		if rng.randf() < 0.3:
			glint(p + Vector3(0, 0.6, 0), Color(1.0, 0.85, 0.3))
			scene_cue(&"bonk", -12.0, rng.randf_range(0.9, 1.6))
	# Both sat down in it, looking at the line.
	fly.hold(&"sit")
	fly.put(her_at + (Vector3(sin(t * 31.0), 0, cos(t * 27.0)) * 0.12 if fight else Vector3.ZERO), atan2(-on.x, -on.z) + (0.35 if not fight else sin(t * 20.0)))
	if sub_t < 2.0 or sub == &"walks":
		ride(_from, true)
		ride_facing(atan2(-on.x, -on.z) - 0.35 if not fight else t * 9.0, 0.0, &"sit")
	if sub == &"heap" and sub_t > 1.9:
		# It is very quiet.
		_go(&"walks")
		scene_cue(&"hush", -6.0)
	elif sub == &"walks":
		if _hen_u >= GATES + 0.1 and _medal == null:
			_medal = part(&"ip_medal", hen, Vector3(0, 0.42, -0.1), 0.75)
			_medal.rotation.y = PI
			_medal.scale = Vector3.ONE * 0.01
			_medal.create_tween().tween_property(_medal, "scale", Vector3.ONE * 0.95, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			burst(hen.global_position + Vector3(0, 0.8, 0), Color(1.0, 0.85, 0.3), 16, 0.0)
			scene_cue(&"cluck", 0.0) if hen.has_node(^"Tail") and not hen.has_node(^"EarL") and not hen.has_node(^"Head/EarL") else scene_cue(&"pinkie_squeak", -4.0)
			scene_cue(&"fanfare", -10.0)
			_go(&"walks")
			sub_t = 100.0
		if _medal != null and sub_t > 101.5 and sub_t - delta <= 101.5:
			say("Tied... for last.")
			show_mood(&"worried", 1.2)
		if _medal != null and sub_t > 103.0 or sub_t > 6.0 and sub_t < 99.0:
			_finish()


func _finish() -> void:
	ride_end()
	fly.done()
	_clean(0)
	win()


func ending(s: float, d: float) -> void:
	super(s, d)
	t += d
	_ribbon(d)


## Whatever was put on her comes off with the game, wherever it was broken off.
func _exit_tree() -> void:
	if is_instance_valid(pony):
		if fly != null:
			fly.done()
		if _wrap != null:
			Kit.unpin(_wrap)
		if _hat_at != null:
			Kit.unpin(_hat_at)
		_clean(0)
	super()


# --- what you see it from -----------------------------------------------------------------

func play_shot() -> Array:
	var up := Vector3.UP
	match _mode:
		&"bell":
			if sub == &"hers" or sub == &"up" and sub_t > 0.5:
				var side := _front.cross(up)
				return [tower.global_position + _front * 5.6 + side * -2.6 + up * 2.2, tower.global_position + _front * 0.5 + up * 2.2]
			if sub in [&"wind", &"hit"]:
				return [tower.global_position + _front * 6.2 + _front.cross(up) * -2.2 + up * 1.7, tower.global_position + up * 2.5]
			if sub in [&"off", &"hat", &"shakes"]:
				var her := pony.global_position
				return [her + (_front * 3.9 + _front.cross(up) * 1.3) + up * 1.6, her + up * (1.35 if sub != &"off" else 1.6)]
		&"rope":
			shot_fades = false
			if sub in [&"pull", &"mine"]:
				return [c - _ax * 8.0 + up * 3.5 + _ax.cross(up) * 1.1, c + _ax * 0.9 + up * 0.9]
			if sub in [&"boast", &"mud"]:
				return [c - _ax * 2.6 + _ax.cross(up) * 5.0 + up * 1.7, c - _ax * 0.2 + up * (1.65 if sub == &"boast" else 0.8)]
		&"last":
			shot_fades = false
			if sub == &"up" and sub_t > 0.7 and sub_t < 2.5 and not pony.call("is_dashing"):
				# What she has done to herself.
				var f := way_of(pony)
				return [pony.global_position + f * 2.3 + f.cross(up) * 2.0 + up * 1.4, pony.global_position + up * 0.85]
			if sub == &"tow":
				var way := Vector3(sin(her_yaw), 0, cos(her_yaw))
				var you := player.global_position
				return [you + way * 5.6 + up * 1.5 + way.cross(up) * 1.6, you - way * 2.6 + up * 1.2]
			if sub == &"top":
				# Over their shoulders, down on the line, and who is on it.
				var to := gates[GATES - 1] + up * 0.6
				var from := pony.global_position
				var off := ((from - to) * Vector3(1, 0, 1)).normalized()
				return [from + off * 6.6 + up * 1.0 + off.cross(up) * 2.0, from.lerp(to, 0.3) + up * 0.3]
			if sub == &"dive":
				var to := gates[GATES - 1]
				return [to + _on(GATES - 1) * 5.0 + up * 1.15, _short_of_it() + up * 1.9]
			if sub in [&"heap", &"walks"]:
				var on := _on(GATES - 1)
				var mid := gates[GATES - 1] - on * 0.8
				# (Dead ahead, through her own arch: from the side one of its posts stood before the two of you.)
				return [mid + on * 4.4 + up * 1.1, mid + up * 1.0]
	shot_fades = true
	return LookHere.opening(self, gates[next]) if _mode == &"race" and lap == 0 and next < GATES else []


## Across the lap's way at the arch, toward the middle: where nothing of hers stands.
func _in_side() -> Vector3:
	var side := _on(GATES - 1).cross(Vector3.UP)
	return side if side.dot(c - gates[GATES - 1]) > 0.0 else -side


func act_word() -> String:
	return "Kick"


func count() -> String:
	return "%d/%d" % [mini(lap * GATES + next, laps * GATES), laps * GATES] if _mode == &"race" or _mode == &"last" and sub in [&"up", &"race"] else ""


func task() -> String:
	match _mode:
		&"bell":
			return "Run at the tower, press E" if sub in [&"you", &"short"] else "Watch the tower"
		&"rope":
			return "Pull toward the light" if sub in [&"pull", &"mine", &"boast", &"mud"] else "Stand at your rope end"
		&"last":
			return "Race Dash through every flag pair" if sub in [&"up", &"race"] else "Hold on tight"
	return "Race Dash through every flag pair"


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play" or _mode == &"":
		return {}
	match _mode:
		&"race":
			return {"to": _round_it()} if want_win and next < GATES else {}
		&"bell":
			if sub != &"you":
				return {}
			if not want_win:
				return {"to": _kick_at(), "speed": 1.6, "act": can_act() and flat(player.global_position, _kick_at()) < 0.7}
			# A run at it.
			var far := c + _front * 5.0
			if not _runs and flat(player.global_position, _kick_at()) > 3.0:
				_runs = true
			elif _runs and player_speed() < 1.0 and flat(player.global_position, _kick_at()) < 2.2:
				_runs = false
			if not _runs:
				return {"to": far}
			return {"to": tower.global_position + _front * 0.5, "look": tower.global_position + Vector3(0, 1, 0),
				"act": can_act() and flat(player.global_position, _kick_at()) < 1.9}
		&"rope":
			if sub in [&"up", &"back"]:
				return {"to": _your_end()}
			if sub == &"pull":
				var lean := (-_ax - _ax.cross(Vector3.UP) * _side).normalized()
				return {"to": player.global_position + lean * (3.0 if want_win else -3.0)}
		&"last":
			if sub in [&"up", &"race"]:
				return {"to": _round_it()} if want_win and next < GATES else {}
	return {}


var _runs := false


## The next flag, by way of the open side of a barrel.
func _round_it() -> Vector3:
	var to := gates[next]
	if next > 0 and next < GATES:
		var i := next - 1
		if i < barrels.size() and not _down[i]:
			var b := barrels[i].global_position
			var on := ((gates[next] - gates[i]) * Vector3(1, 0, 1)).normalized()
			var gone := (player.global_position - b).dot(on)
			if gone < 0.3 and gone > -5.0:
				var out := ((b - c) * Vector3(1, 0, 1)).normalized() * -float(WEAVES[_weave][i])
				return on_ground(b + out * 1.6 + on * 0.8)
	return to
