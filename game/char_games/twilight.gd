extends "res://char_games/char_game.gd"
## TWILIGHT: astronomy, her telescope. At dusk or night she shows you the handle of the Little
## Dipper: three stars light up in turn and a line joins them. Then aim the camera at each, in her
## order. Halfway a shooting star comes over: keep your eyes on it all the way, and where it stops it
## is the next star of the picture. Then the bowl, quicker, and the whole Dipper shines and pours.
## Then the Little Bear itself gets up out of them, its tail the handle, and looks at you; and if you never once missed,
## its mother comes up behind it (owner, 2026-12-24: "are we going to bring the ursa bears into the twilight game").
## By day she sits reading by the telescope: the stars come out at dusk.
## (2026-12-22: it was the three stars and no more, five seconds.)

const PonyTraitsScript := preload("res://systems/pony_traits.gd")
const Bear := preload("res://world/ursa_bear.gd")
const AIM_DEG := 6.5
const AIM_LIFT := 7.0
## The stars stand this far from her, this high (radians above the horizon) at least.
const STAR_DIST := 70.0
const STAR_LIFT := 0.62
const STAR_SIZE := 6.0
const DIM := Color(0.55, 0.62, 0.9, 0.5)
const LIT := Color(1.0, 0.93, 0.55, 1.0)
const HOLD := 0.45

## Round from the middle and up from STAR_LIFT, in radians: the handle, then the bowl.
const DIPPER := [[-0.56, 0.18], [-0.33, 0.25], [-0.09, 0.19], [0.14, 0.15], [0.19, -0.03], [0.47, -0.03], [0.45, 0.17]]
## The one that comes as a shooting star.
const COMET := 3
## How long you must follow it, and how long it takes to cross.
const FOLLOW := 1.3
const CROSS := 3.6
var _cross := CROSS
const LOOK_ROUND := 2.2

var comet: Sprite3D
var comet_t := 0.0
var followed := 0.0
var _pour := -1.0
var _faint := 0.0
var _eye := Vector3.ZERO
var _bearing := Vector3.FORWARD
var _lifted := 0.0
var stars: Array = []
var lines: Array = []
var next := 0
var hold := 0.0
var wrong := 0.0
var aim_deg := AIM_DEG
var hold_need := HOLD
var _set := false
var _day_wait := 0.0


static func dark() -> bool:
	return PonyTraitsScript.night or PonyTraitsScript.dusk



func _init() -> void:
	# Her show can run again when you ask her (E beside her mid-game; char_game.gd G1).
	replayable = true
	# Up in the sky: the camera may look higher while it runs (M11).
	sky_game = true

func arena_size() -> float:
	return 3.0


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		if not _open_sky(_spots[0] if not _spots.is_empty() else arena(arena_size())):
			return
		if not _look_up():
			return
		_set = true
	# Once her show has begun she sees it through, even if dawn comes (G7: a game must never
	# be dropped because the hour changed).
	if not dark() and not _show_live:
		# Daytime: she reads by her telescope; nothing runs until dusk.
		pony.set(&"scene_pose", &"sit")
		# G8: said again whenever you come back to her, not only the first time.
		_day_wait -= delta
		if dist < 8.0 and _day_wait <= 0.0:
			_day_wait = 20.0
			pony_face(player.global_position)
			say("Stars come out at dusk!")
		return
	pony.set(&"scene_pose", &"")
	_read_bears()
	# (Her show waits till you have come over to her: from back there a house stood in it.)
	if not _show_live:
		_go_to_desk(delta)
	super(delta, dist if _show_live or pony.has_meta(&"first_turn") or _lost_t > LOST or flat(player.global_position, _desk) < 5.5 else INF)


## Asked by day (encounters.gd hail): she says when.
func too_early() -> bool:
	if dark() or _show_live:
		return false
	_day_wait = 20.0
	pony_face(player.global_position)
	say("Stars come out at dusk!")
	return true


## Something in her way after all: she sets off again; and after so long she shows you from where she is.
const LOST := 12.0
var _lost_t := 0.0
var _again_t := 0.0


func _go_to_desk(delta: float) -> void:
	if flat(pony.global_position, _desk) < 2.0:
		_lost_t = 0.0
		return
	_lost_t += delta
	_again_t += delta
	if _again_t > 1.5 and not (pony.has_method("is_dashing") and pony.call("is_dashing")):
		_again_t = 0.0
		_road_next = 0.0
		pony_to(_desk, 3.5)


var _desk := Vector3.ZERO


## Her telescope goes where there is sky to see: the widest run of it within a short walk of `c`.
## Looked for a little each tick, like the bearing after it (all at once the two were 150 ms).
const BUDGET := 1500
var _spots: Array[Vector3] = []
var _spot_i := 0
var _spot_most := -INF


func _open_sky(c: Vector3) -> bool:
	if _spots.is_empty():
		_desk = c
		_find_lamps(c)
		_spots.append(c)
		for r: float in [6.0, 10.0, 14.0]:
			for k in 8:
				_spots.append(c + Vector3(sin(TAU * k / 8.0), 0, cos(TAU * k / 8.0)) * r)
	var from := Time.get_ticks_usec()
	while _spot_i < _spots.size() and Time.get_ticks_usec() - from < BUDGET:
		var p := on_ground(_spots[_spot_i])
		_spot_i += 1
		if _spot_i > 1 and (not is_open(p, 1.2) or not open_line(c, p) or under_tree(p, 3.0)):
			continue
		var open: Array[float] = []
		for j in 12:
			var d := Vector3(sin(TAU * j / 12.0), 0, cos(TAU * j / 12.0))
			var n := 0.0
			for up: float in [0.2, 0.45, 0.8]:
				n += 1.0 if _sky_clear(p + Vector3(0, 1.2, 0), _in_sky(p, d, 0.0, up - STAR_LIFT), 0.0) else 0.0
			open.append(n)
		var wide := 0.0
		for j in 12:
			var n := 0.0
			for o in 5:
				n += open[(j + o) % 12]
			wide = maxf(wide, n)
		wide -= 0.12 * flat(p, c)
		# Not under a street lamp: it is in the picture whichever way you look.
		for h in _lamps:
			wide -= 3.0 * maxf(1.0 - flat(h, p) / 8.0, 0.0)
		if wide > _spot_most:
			_spot_most = wide
			_desk = p
	return _spot_i >= _spots.size()


var _to := Vector3.ZERO
var _turn_i := 0
var _plan_most := -INF
var _plan_best: Array = []


## Where in the sky, a bearing or so a tick; then everything is put up. True when it is.
func _look_up() -> bool:
	var c := _desk
	if _to == Vector3.ZERO:
		timeout = 32.0
		show_seconds = 3.6
		show_lens = false
		aim_deg = by_tier(AIM_DEG, 5.8, 5.0)
		hold_need = by_tier(HOLD, 0.6, 0.8)
		pony_to(c, 3.5)
		_to = (c - player.global_position) * Vector3(1, 0, 1)
		_to = _to.normalized() if _to.length_squared() > 0.01 else Vector3.FORWARD
	var to := _to
	var eye := on_ground(c) + Vector3(0, 1.6, 0)
	var from := Time.get_ticks_usec()
	while _turn_i < 39 and Time.get_ticks_usec() - from < BUDGET:
		_try_bearing(eye, c, _turn_i / 3, [0.0, 0.12, 0.23][_turn_i % 3])
		_turn_i += 1
	if _turn_i < 39:
		return false
	var best := _plan_best
	# Her telescope beside her, pointing at the sky.
	var side := to.cross(Vector3.UP).normalized()
	var base := open_spot(c + side * 1.2, 0.4, 3.0)
	model(&"telescope", base, 1.0, to)
	if best.is_empty():
		# Boxed in everywhere: as high as you can look (58 degrees; at 0.55 more it was past that, and
		# the game could not be won there).
		best = _plan(eye, to, 0.23)
		_bearing = to
		_lifted = 0.23
	_eye = eye
	for p: Vector3 in best:
		stars.append(glow_sprite(&"star", p, STAR_SIZE, DIM))
		# (The bowl is hers to know: it is not up there until its turn.)
		(stars[-1] as Node3D).visible = stars.size() <= COMET
	comet = glow_sprite(&"star", eye, STAR_SIZE * 1.5, LIT)
	comet.visible = false
	return true


## THE OPEN SKY (playtest 2026-12-20 G6: "we were on the side of the mountain, so the
## constellation things were in the mountain"). From her spot, the first bearing (her way
## first, then round both sides) on which every star clears the ground, the trees and the
## houses; high enough to be sky from anywhere near her, low enough to reach with the sky
## look (the camera's upward limit widens while her game runs).
func _try_bearing(eye: Vector3, c: Vector3, k: int, lift: float) -> void:
	var turn := 0.5 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0)
	var d := _to.rotated(Vector3.UP, turn)
	var pts := _plan(eye, d, lift)
	for p: Vector3 in pts:
		if not _sky_clear(eye, p) or not _sky_clear(eye - d * 2.0, p):
			return
	# The most sky round about it, as you will see it: a house filled half the picture. (From where
	# the camera will be: behind you, and low, looking up.)
	var v := -0.35 * absf(turn) - lift * 2.0
	var you := on_ground(c) + Vector3(0, 1.3, 0)
	var cam := you
	for back: float in [3.6, 2.4, 1.2]:
		if cam == you and _sky_clear(you, you - d * back, 0.0):
			cam = you - d * back - Vector3(0, 0.5, 0)
	for x: float in [-0.95, -0.7, -0.35, 0.0, 0.35, 0.7, 0.95]:
		for y: float in [-0.48, -0.38, -0.25, -0.12, 0.3]:
			v += 1.0 if _sky_clear(cam, _in_sky(eye, d, x, lift + y), 0.0) else 0.0
	v -= _lamps_before(you, d)
	if v > _plan_most:
		_plan_most = v
		_plan_best = pts
		_bearing = d
		_lifted = lift


## A lamppost is too thin for the lines above to meet, and stood right through the picture: what those between you and
## the stars cost that way.
func _lamps_before(from: Vector3, d: Vector3) -> float:
	var cost := 0.0
	for h in _lamps:
		var to := (h - from) * Vector3(1, 0, 1)
		var off := d.signed_angle_to(to, Vector3.DOWN)
		# (You stand a few steps from her, either side: the nearer the lamp, the more that moves it.)
		var give := atan(3.5 / maxf(to.length(), 1.0))
		if to.length() < 22.0 and off > -0.6 - give and off < 0.55 + give:
			cost += 5.0 + 14.0 * (1.0 - minf(to.length() / 22.0, 1.0))
	return cost


var _lamps: Array[Vector3] = []


func _find_lamps(c: Vector3) -> void:
	var scene := get_tree().current_scene if is_inside_tree() else null
	var lights := scene.get_node_or_null(^"NightLights") if scene != null else null
	if lights == null or lights.get("_street_heads") == null:
		return
	for h: Vector3 in lights.get("_street_heads"):
		if flat(h, c) < 36.0:
			_lamps.append(h)


## The seven along bearing `d` from `eye`.
func _plan(eye: Vector3, d: Vector3, lift: float) -> Array:
	var out: Array = []
	for o: Array in DIPPER:
		out.append(_in_sky(eye, d, float(o[0]), lift + float(o[1])))
	return out


## (Turned the way you read it, handle on the left.)
func _in_sky(eye: Vector3, d: Vector3, round: float, up: float) -> Vector3:
	var dd := d.rotated(Vector3.UP, -round)
	var el := STAR_LIFT + up
	return eye + dd * STAR_DIST * cos(el) + Vector3.UP * STAR_DIST * sin(el)


## Nothing solid (a hill, a tree, a house) between `from` and the star at `to`, and the
## ground's own height under the line stays below it all the way.
func _sky_clear(from: Vector3, to: Vector3, over := 3.0) -> bool:
	var space := _space()
	if space != null:
		var q := PhysicsRayQueryParameters3D.create(from, to)
		if not space.intersect_ray(q).is_empty():
			return false
	for i in range(1, 13):
		var p := from.lerp(to, float(i) / 12.0)
		if ground(p.x, p.z) > p.y - over:
			return false
	return true


## AIMED AT A STAR: the star sits just above the middle of the screen. Dead centre is behind
## the player's own head (the lens looks over her), so the aim is lifted AIM_LIFT degrees;
## a star held in the middle still counts (the tolerance is wider than the lift).
func _aimed(p: Vector3, deg: float) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return false
	var fwd := (-cam.global_basis.z).rotated(cam.global_basis.x.normalized(), deg_to_rad(AIM_LIFT))
	return fwd.dot((p - cam.global_position).normalized()) >= cos(deg_to_rad(deg + 2.0))


# --- the eyepiece -----------------------------------------------------------------------------

## WHERE YOU ARE AIMING (owner, 2026-12-24: "tough without cross hair"; 2026-12-26: "Twilight cross hair too big": it was
## drawn as wide as the aim forgives, a quarter of the screen). A small one, AIM_LIFT above the middle. The aim forgives
## as much as ever: a star near enough draws the ring onto itself, and it fills gold there while you hold it.
const RING := 0.021
var _ring_at := Vector2.INF
var _ring_ms := 0
var _eyepiece: Control


func _show_eyepiece() -> void:
	if _eyepiece == null:
		var layer := CanvasLayer.new()
		add_child(layer)
		_eyepiece = Control.new()
		_eyepiece.set_anchors_preset(Control.PRESET_FULL_RECT)
		_eyepiece.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_eyepiece.draw.connect(_draw_eyepiece)
		layer.add_child(_eyepiece)
	_eyepiece.visible = phase == &"play" and _pour < 0.0
	_eyepiece.queue_redraw()


func _draw_eyepiece() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var half := _eyepiece.size.y * 0.5
	var px := half / tan(deg_to_rad(cam.fov * 0.5))
	var c := Vector2(_eyepiece.size.x * 0.5, half - px * tan(deg_to_rad(AIM_LIFT)))
	var following := comet != null and comet.visible
	var full := clampf(followed / FOLLOW if following else hold / hold_need, 0.0, 1.0)
	var to := c
	var star := comet if following else (stars[next] if next < stars.size() else null) as Node3D
	if star != null and star.visible and _aimed(star.global_position, aim_deg + (3.0 if following else 0.0)):
		to = cam.unproject_position(star.global_position)
	var now := Time.get_ticks_msec()
	_ring_at = to if _ring_at == Vector2.INF or now - _ring_ms > 250 else _ring_at.lerp(to, 1.0 - exp(-18.0 * (now - _ring_ms) / 1000.0))
	_ring_ms = now
	var u := _eyepiece.size.y / 1080.0
	var r := _eyepiece.size.y * RING
	var ink := Color(0.16, 0.1, 0.3, 0.55)
	var cream := Color(1.0, 0.97, 0.88, 0.9)
	_eyepiece.draw_arc(_ring_at, r, 0.0, TAU, 48, ink, 5.0 * u, true)
	_eyepiece.draw_arc(_ring_at, r, 0.0, TAU, 48, cream, 2.0 * u, true)
	for k in 4:
		var d := Vector2.RIGHT.rotated(TAU * k / 4.0)
		_eyepiece.draw_line(_ring_at + d * r * 0.62, _ring_at + d * r * 1.3, ink, 5.0 * u, true)
		_eyepiece.draw_line(_ring_at + d * r * 0.62, _ring_at + d * r * 1.3, cream, 2.0 * u, true)
	if full > 0.0:
		_eyepiece.draw_arc(_ring_at, r, -PI * 0.5, -PI * 0.5 + TAU * full, 48, LIT, 6.0 * u, true)


func _light(k: int, on: bool) -> void:
	if on:
		magic(0.8)
	(stars[k] as Sprite3D).modulate = LIT if on else DIM


func _line(a: int, b: int) -> void:
	var pa: Vector3 = (stars[a] as Node3D).global_position
	var pb: Vector3 = (stars[b] as Node3D).global_position
	var l := model(&"beam", pa.lerp(pb, 0.5))
	tint(l, Color(0.78, 0.87, 1.0), 1.2)
	l.look_at(pb, Vector3.UP)
	l.scale = Vector3(1.0, 1.0, pa.distance_to(pb))
	lines.append(l)


func _clear() -> void:
	for l: Node in lines:
		l.queue_free()
	lines.clear()
	for k in stars.size():
		_light(k, false)


func demo(_d: float, st: float) -> void:
	if st < 0.05:
		pony_face(stars[1].global_position)
		pony_act(&"nod")
		say("Look! The Little Dipper!")
	# She traces it: each star lights, a line joins it to the last.
	var k := int((st - 0.3) / 0.8)
	if k >= 0 and k < COMET and lines.size() < k:
		_light(k, true)
		_line(k - 1, k)
	elif k == 0 and lines.is_empty():
		_light(0, true)


func start_play() -> void:
	# She steps up beside you: behind you, her head was in every picture.
	pony_to(on_ground(player.global_position + _bearing.cross(Vector3.UP) * 3.4 + _bearing * 2.6), 3.0)
	_clear()
	next = 0
	# Your eyes come down near the first of them, not on it: finding it is the game.
	var r := _find_rig()
	if r != null and r.has_method("glance"):
		r.call("glance", (stars[0] as Node3D).global_position, 1.4, 0.16)


## The star to look for next beats, and calls out if you are a while about it.
func step(delta: float, _dist: float) -> void:
	# Looking up from under your own chin, your head was half the sky.
	var cam := get_viewport().get_camera_3d()
	var up := cam != null and -cam.global_basis.z.y > 0.12 and (_pour < 1.0 or minor != null)
	_faint = move_toward(_faint, 1.0 if up else 0.0, delta / 0.3)
	_fade_you(_faint)
	_show_eyepiece()
	if _pour >= 0.0:
		_pouring(delta)
		return
	if next == COMET and not (stars[COMET] as Node3D).visible:
		_shooting(delta)
		return
	var s := stars[next] as Node3D
	# (Half as big again as the rest, and they are fainter: two of them looked alike, 2026-12-31.)
	s.scale = Vector3.ONE * (1.6 + 0.35 * sin(play_t * 7.0)) * (1.3 if eased else 1.0)
	(s as Sprite3D).modulate = DIM.lerp(LIT, 0.8 + 0.2 * sin(play_t * 7.0))
	if _aimed(s.global_position, aim_deg):
		# Held: it swells till it catches. (And you are at her game, however far off you look up from: encounters.gd any_live.)
		hold += delta
		set_meta(&"left_t", 0.0)
		set_meta(&"gone_t", 0.0)
		s.scale = Vector3.ONE * (1.7 + 0.9 * hold / hold_need)
		wrong = 0.0
	else:
		hold = 0.0
		var off := false
		for k in range(next + 1, stars.size()):
			if (stars[k] as Node3D).visible and _aimed((stars[k] as Node3D).global_position, aim_deg - 1.5):
				off = true
		# (Your eyes come down from her show on one of the later stars: time to find the first before it counts.)
		wrong = (wrong + delta if off else minf(wrong, 0.0)) if play_t > LOOK_ROUND else 0.0
	if hold >= hold_need:
		hold = 0.0
		_catch()
	elif wrong >= 0.8:
		wrong = -1.2
		if misses < 2:
			say("Hmm, not that one.")
		fail()


## The one you were on is lit, and joined to the last.
func _catch() -> void:
	var s := stars[next] as Node3D
	_light(next, true)
	s.scale = Vector3.ONE * 2.2
	s.create_tween().tween_property(s, "scale", Vector3.ONE * 1.25, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if next > 0:
		_line(next - 1, next)
	sound(StringName("dig_gem_%d" % clampi(next + 2, 1, 9)))
	sound(&"sparkle")
	next += 1
	if next == COMET:
		comet_t = -0.7
		followed = 0.0
		pony_act(&"startle")
		show_mood(&"oh", 2.0)
	if next >= stars.size():
		# The bowl is closed, and the whole of it shines.
		_line(stars.size() - 1, COMET)
		_pour = 0.0
		sound(&"bloom_fanfare")
		pony_act(&"hop")


# --- the shooting star --------------------------------------------------------------------

## Over from the left, high, and down to its own place in the picture.
func _comet_at(k: float) -> Vector3:
	var to: Array = DIPPER[COMET]
	var from := -1.15
	return _in_sky(_eye, _bearing, lerpf(from, float(to[0]), k), _lifted + float(to[1]) + 0.2 * sin(k * PI) - 0.12 * (1.0 - k))


func _shooting(delta: float) -> void:
	comet_t += delta * (0.65 if eased else 1.0)
	if comet_t < 0.0:
		return
	if not comet.visible:
		comet.visible = true
		scene_cue(&"whoosh_by", -8.0, 1.4)
	var k := clampf(comet_t / _cross, 0.0, 1.0)
	var at := _comet_at(smoothstep(0.0, 1.0, k))
	var was := comet.global_position
	comet.global_position = at
	var on := _aimed(at, aim_deg + 3.0)
	if on:
		followed += delta
	comet.scale = Vector3.ONE * (1.0 + 0.7 * clampf(followed / FOLLOW, 0.0, 1.0) + 0.15 * sin(comet_t * 20.0))
	comet.modulate = Color(0.8, 0.9, 1.0).lerp(LIT, clampf(followed / FOLLOW, 0.0, 1.0))
	if int(comet_t / 0.05) != int((comet_t - delta) / 0.05) and k < 1.0:
		var g := glow_sprite(&"star", was, STAR_SIZE * 0.7, Color(0.75, 0.88, 1.0, 0.9))
		var tw := g.create_tween().set_parallel()
		tw.tween_property(g, "scale", Vector3.ONE * 0.1, 0.8)
		tw.tween_property(g, "modulate:a", 0.0, 0.8)
		tw.chain().tween_callback(g.queue_free)
	if k < 1.0:
		return
	if followed < FOLLOW:
		# You lost it: here it comes again.
		comet.visible = false
		comet_t = -1.0
		# (Half of what you had of it stays, and it comes over a little slower: five in a row went by a slow hand the
		# same way, 2026-12-25.)
		followed *= 0.5
		_cross = minf(_cross * 1.15, CROSS * 1.5)
		fail()
		return
	comet.visible = false
	for i in range(COMET, stars.size()):
		var s := stars[i] as Node3D
		s.visible = true
		s.scale = Vector3.ONE * 0.1
		s.create_tween().tween_property(s, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	hold_need *= 0.75
	_catch()


## All seven, and out of the bowl comes a little starlight, down to the two of you.
func _pouring(delta: float) -> void:
	_pour += delta
	for i in stars.size():
		var s := stars[i] as Node3D
		s.scale = Vector3.ONE * (1.5 + 0.35 * sin(_pour * 9.0 - i * 0.8))
	if int(_pour / 0.08) != int((_pour - delta) / 0.08) and _pour < 1.1:
		var from := (stars[6] as Node3D).global_position
		var to := player.global_position.lerp(pony.global_position, randf()) + Vector3(randf_range(-1, 1), 1.6, randf_range(-1, 1))
		var g := glow_sprite(&"star", from, 3.0, LIT)
		var tw := g.create_tween()
		tw.tween_property(g, "global_position", to, 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(g, "scale", Vector3.ONE * 0.12, 0.8)
		tw.tween_callback(g.queue_free)
	if _files.has(Bear.MODEL):
		_bears(delta)
	# (Said while they are up there: at the end it lay over her "You did it!")
	if _since(4.4 if _files.has(Bear.MODEL) else 0.6, delta):
		say("Ursa Minor! You're a natural!")
	if _pour >= (6.2 if minor != null else 1.5):
		win()
		for b: Node3D in [minor, major]:
			if b != null:
				b.create_tween().tween_method(_there.bind(b), 1.0, 0.0, 1.4)


# --- the bears in it ------------------------------------------------------------------------

var minor: Node3D
var major: Node3D
var _asked: Array[String] = []
var _files := {}


const HEARD := "res://assets/audio/scenes/ursa/%s.wav"


func _heard(what: String, db: float, pitch := 1.0) -> void:
	if not _files.has(HEARD % what):
		return
	var a := AudioStreamPlayer.new()
	a.stream = _files[HEARD % what]
	a.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	a.volume_db = db
	a.pitch_scale = pitch
	add_child(a)
	a.finished.connect(a.queue_free)
	a.play()


## Both of them, off the disk while you look for stars. (Not in yet: the stars pour, and that is all.)
func _read_bears() -> void:
	for path: String in [Bear.MODEL, Bear.MAJOR, HEARD % "stars", HEARD % "huff", HEARD % "roar", HEARD % "mother"]:
		if _files.has(path):
			continue
		if not path in _asked:
			if ReaderScript.ask(path) == OK:
				_asked.append(path)
		elif ReaderScript.status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			_files[path] = ReaderScript.take(path)


## One made of the sky, standing in it: its middle at `round`, `up`, so far off and so big, its head to the right.
func _sky_bear(big: bool, round: float, up: float, far: float, size: float, turn: float) -> Node3D:
	var b: Node3D = Bear.make(110.0 if big else 80.0, big)
	add_child(b)
	b.scale = Vector3.ONE * size
	var at := _eye + (_in_sky(_eye, _bearing, round, _lifted + up) - _eye) * (far / STAR_DIST) - Vector3(0, 5.3 * size, 0)
	b.set("ground", func(_x: float, _z: float) -> float: return at.y)
	b.set("picky", false)
	var right := _bearing.cross(Vector3.UP).rotated(Vector3.UP, turn)
	b.call("stand_at", at, atan2(right.x, right.z), &"stand")
	_there(0.0, b)
	return b


func _there(k: float, b: Node3D) -> void:
	(b.get("mat") as ShaderMaterial).set_shader_parameter(&"here", k)
	# (Not her teeth and claws by themselves.)
	b.visible = k > 0.3


func _bears(delta: float) -> void:
	if minor == null and _pour > 0.7:
		# (Beside each other: owner 2026-12-26, "Ursa major and minor were like stacked on each other". You see the stars
		# through them both, so where one stood before the other there was one heap with two heads.)
		minor = _sky_bear(false, 0.44, 0.02, 86.0, 3.1, -0.75)
		_heard("stars", -8.0)
	if major == null and minor != null and misses == 0 and _pour > 3.2 and _files.has(Bear.MAJOR):
		major = _sky_bear(true, -0.36, -0.07, 92.0, 4.05, -0.6)
	if minor != null:
		if _since(1.0, delta):
			_heard("huff", -8.0)
		if _since(2.6, delta):
			_heard("roar", -12.0, 1.25)
		_there(smoothstep(0.7, 1.7, _pour), minor)
		var up := _pour > 2.3 and _pour < 4.0
		minor.set("pose", &"low" if up else &"stand")
		minor.set("jaw", 1.0 if _pour > 2.6 and _pour < 3.6 else 0.0)
		minor.set("lids", 0.0 if _pour < 4.2 else 0.35)
		minor.call("look_to", player.global_position if major == null or _pour < 4.2 or _pour > 5.2 else major.call("brow"))
		minor.call("act", delta)
	if major != null:
		if _since(3.6, delta):
			_heard("mother", -12.0)
			pony_act(&"startle")
		_there(smoothstep(3.2, 4.4, _pour), major)
		major.set("lids", 0.4)
		major.call("look_to", minor.call("brow") if _pour < 5.2 else player.global_position)
		major.call("act", delta)


func _since(t: float, delta: float) -> bool:
	return _pour >= t and _pour - delta < t


## Back to the first star of the bit you were on: what you have drawn stays drawn.
func reset_round() -> void:
	hold = 0.0
	if next < COMET:
		_clear()
		next = 0


func make_easier() -> void:
	aim_deg = AIM_DEG * 1.6


func count() -> String:
	return "%d/%d" % [next, stars.size()] if phase == &"play" and _pour < 0.0 and not stars.is_empty() else ""


func task() -> String:
	return "Follow the shooting star" if comet != null and comet.visible else "Look straight at the big star"


func bot(want_win: bool) -> Dictionary:
	# The harness plays at night.
	PonyTraitsScript.night = true
	if not _set or stars.is_empty():
		return {}
	if want_win:
		return {"to": Vector3.INF, "look": _bot_look(comet if comet.visible else stars[mini(next, stars.size() - 1)] as Node3D)}
	return {"to": Vector3.INF, "look": _bot_look(stars[2 if next < 2 else 0] as Node3D)}


## The bot aims a little under the star, so it sits where _aimed() wants it.
func _bot_look(s: Node3D) -> Vector3:
	var d := s.global_position.distance_to(player.global_position)
	return s.global_position - Vector3.UP * d * tan(deg_to_rad(AIM_LIFT))


func demo_reset() -> void:
	_clear()


## Her show is in the sky: the lens looks up at the middle star.
func demo_focus() -> Vector3:
	return (stars[1] as Node3D).global_position if stars.size() > 1 else super()
