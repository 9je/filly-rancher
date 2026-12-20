extends "res://char_games/char_game.gd"
## TWILIGHT: astronomy, her telescope. At dusk or night she shows you a constellation: three
## stars light up in turn and a line joins them. Then aim the camera at each, in her order.
## By day she sits reading by the telescope: the stars come out at dusk.

const PonyTraitsScript := preload("res://systems/pony_traits.gd")
const AIM_DEG := 9.0
const AIM_LIFT := 7.0
## The stars stand this far from her, this high (radians above the horizon) at least.
const STAR_DIST := 70.0
const STAR_LIFT := 0.62
const STAR_SIZE := 7.0
const DIM := Color(0.62, 0.68, 0.9, 0.75)
const LIT := Color(1.0, 0.93, 0.55, 1.0)
const HOLD := 0.45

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

func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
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
	super(delta, dist)


func _setup() -> void:
	timeout = 25.0
	show_seconds = 3.6
	aim_deg = by_tier(AIM_DEG, 7.0, 5.5)
	hold_need = by_tier(HOLD, 0.6, 0.8)
	var c := arena(3.0)
	pony_to(c, 3.0)
	var to := c - player.global_position
	to.y = 0.0
	to = to.normalized() if to.length_squared() > 0.01 else Vector3.FORWARD
	# Her telescope beside her, pointing at the sky.
	var side := to.cross(Vector3.UP).normalized()
	var base := open_spot(c + side * 1.2, 0.4, 3.0)
	for k in 3:
		var a := TAU * k / 3.0
		prop(&"cylinder", Vector3(0.05, 1.0, 0.05), Color(0.45, 0.3, 0.18), base + Vector3(cos(a) * 0.15, 0.5, sin(a) * 0.15))
	var tube := prop(&"cylinder", Vector3(0.18, 0.9, 0.18), Color(0.55, 0.35, 0.75), base + Vector3(0, 1.15, 0))
	tube.rotation = Vector3(deg_to_rad(-50), atan2(-to.x, -to.z), 0)
	# THE OPEN SKY (playtest 2026-12-20 G6: "we were on the side of the mountain, so the
	# constellation things were in the mountain"). From her spot, the first bearing (her way
	# first, then round both sides) on which every star clears the ground, the trees and the
	# houses; high enough to be sky from anywhere near her, low enough to reach with the sky
	# look (the camera's upward limit widens while her game runs).
	var eye := on_ground(c) + Vector3(0, 1.6, 0)
	var best: Array = []
	for k in 13:
		var turn := 0.5 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0)
		var d := to.rotated(Vector3.UP, turn)
		for lift: float in [0.0, 0.12, 0.24]:
			var pts := _plan(eye, d, lift)
			var ok := true
			for p: Vector3 in pts:
				if not _sky_clear(eye, p) or not _sky_clear(player.global_position + Vector3(0, 1.6, 0), p):
					ok = false
					break
			if ok:
				best = pts
				break
		if not best.is_empty():
			break
	if best.is_empty():
		# Boxed in everywhere: straight up over her, where nothing can stand.
		best = _plan(eye, to, 0.55)
	for p: Vector3 in best:
		stars.append(glow_sprite(&"star", p, STAR_SIZE, DIM))


## Three stars along bearing `d` from `eye`: the Little Dipper's handle, a gentle arc.
func _plan(eye: Vector3, d: Vector3, lift: float) -> Array:
	var out: Array = []
	for o: Array in [[-0.3, 0.0], [0.0, 0.1], [0.3, 0.03]]:
		var dd := d.rotated(Vector3.UP, float(o[0]))
		var el := STAR_LIFT + lift + float(o[1])
		out.append(eye + dd * STAR_DIST * cos(el) + Vector3.UP * STAR_DIST * sin(el))
	return out


## Nothing solid (a hill, a tree, a house) between `from` and the star at `to`, and the
## ground's own height under the line stays below it all the way.
func _sky_clear(from: Vector3, to: Vector3) -> bool:
	var space := _space()
	if space != null:
		var q := PhysicsRayQueryParameters3D.create(from, to)
		if not space.intersect_ray(q).is_empty():
			return false
	for i in range(1, 25):
		var p := from.lerp(to, float(i) / 24.0)
		if ground(p.x, p.z) > p.y - 3.0:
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


func _light(k: int, on: bool) -> void:
	(stars[k] as Sprite3D).modulate = LIT if on else DIM


func _line(a: int, b: int) -> void:
	var pa: Vector3 = (stars[a] as Node3D).global_position
	var pb: Vector3 = (stars[b] as Node3D).global_position
	var l := prop(&"box", Vector3(0.35, 0.35, pa.distance_to(pb)), Color(0.75, 0.85, 1.0), pa.lerp(pb, 0.5), 2.0)
	l.look_at(pb, Vector3.UP)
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
	if k >= 0 and k < stars.size() and lines.size() < k:
		_light(k, true)
		_line(k - 1, k)
	elif k == 0 and lines.is_empty():
		_light(0, true)


func start_play() -> void:
	_clear()
	next = 0


func step(delta: float, _dist: float) -> void:
	if next >= stars.size():
		return
	var s := stars[next] as Node3D
	# The one to find twinkles.
	s.scale = Vector3.ONE * (1.0 + 0.3 * sin(play_t * 7.0)) * (1.6 if eased else 1.0)
	(s as Sprite3D).modulate = DIM.lerp(LIT, 0.5 + 0.5 * sin(play_t * 7.0))
	if _aimed(s.global_position, aim_deg):
		hold += delta
		wrong = 0.0
	else:
		hold = 0.0
		var off := false
		for k in range(next + 1, stars.size()):
			if _aimed((stars[k] as Node3D).global_position, AIM_DEG):
				off = true
		wrong = wrong + delta if off else 0.0
	if hold >= hold_need:
		hold = 0.0
		_light(next, true)
		if next > 0:
			_line(next - 1, next)
		sound(&"sparkle")
		next += 1
		if next >= stars.size():
			say("Ursa Minor! You're a natural!")
			win()
	elif wrong >= 0.6:
		wrong = 0.0
		if misses < 2:
			say("Hmm, not that one.")
		fail()


func reset_round() -> void:
	_clear()
	next = 0
	hold = 0.0


func make_easier() -> void:
	aim_deg = AIM_DEG * 2.0


func bot(want_win: bool) -> Dictionary:
	# The harness plays at night.
	PonyTraitsScript.night = true
	if not _set or stars.is_empty():
		return {}
	if want_win:
		return {"to": Vector3.INF, "look": _bot_look(stars[mini(next, stars.size() - 1)] as Node3D)}
	return {"to": Vector3.INF, "look": _bot_look(stars[stars.size() - 1] as Node3D)}


## The bot aims a little under the star, so it sits where _aimed() wants it.
func _bot_look(s: Node3D) -> Vector3:
	var d := s.global_position.distance_to(player.global_position)
	return s.global_position - Vector3.UP * d * tan(deg_to_rad(AIM_LIFT))


func demo_reset() -> void:
	_clear()


## Her show is in the sky: the lens looks up at the middle star.
func demo_focus() -> Vector3:
	return (stars[1] as Node3D).global_position if stars.size() > 1 else super()
