extends "res://char_games/char_game.gd"
## SUNSET SHIMMER: through the mirror. Four standing mirrors in a ring. She gallops into one and
## the glass stays open behind her for a moment: jump in after her and you come flying out of
## another, right on her tail, and she is off to the next. Each glass shuts sooner than the last.
## Too slow and it closes in your face (a soft miss); she leans out, laughs, and goes in again.
## Keep up through all of them and she lets you catch her.
## (Rewritten 2026-12-21, N37 "sunset's game is dumb as rocks": it was "walk to the mirror that
## is glowing", three times.)
## SHOW: she trots into one glass and pops out of the one across from it.

const MIRRORS := 4
const RING := 6.2
const GLASS := Color(0.62, 0.72, 0.9)
const RIPPLE := Color(0.4, 0.95, 1.0)
const HER_SPEED := 5.6

var mirrors: Array[Vector3] = []
var faces: Array[Vector3] = []
var glass: Array[Node3D] = []
var waves: Array[Sprite3D] = []
## run (she is off to `cur`), open (its glass is open behind her), shut (it closed on you)
var st: StringName = &"run"
var st_t := 0.0
var cur := 0
var open_len := 3.0
var hops := 0
var need := 4
var _shown := 0
var _set_up := false


func begin() -> void:
	pass


func arena_size() -> float:
	return RING + 1.0


## Setup waits for the first frame: by then everything is in the tree and positions are real.
func _process_game(delta: float, dist: float) -> void:
	if not _set_up:
		_set_up = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	show_seconds = 4.6
	timeout = 42.0
	open_len = by_tier(3.0, 2.5, 2.1)
	need = by_tier(5, 6, 7)
	if pony != null:
		pony.set(&"scene_hold", true)
	var mid := arena(arena_size())
	var toward := player.global_position - mid
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.BACK
	for i in MIRRORS:
		# On the diagonals, so none stands between you and the ring as you walk up.
		var out := toward.rotated(Vector3.UP, TAU * (i + 0.5) / MIRRORS)
		var at := open_spot(mid + out * RING, 1.1, 5.0, mirrors, 4.0)
		var face := mid - at
		face.y = 0.0
		face = face.normalized() if face.length() > 0.5 else -out
		mirrors.append(at)
		faces.append(face)
		_build_mirror(at, face)
	pony_to(_front(1), 4.0)


func demo(_d: float, s: float) -> void:
	_animate()
	if _shown == 0 and (flat(pony.global_position, _front(1)) < 0.8 or s > 2.4):
		_shown = 1
		cur = 1
		_vanish(1)
	elif _shown == 1 and s >= 3.0:
		_shown = 2
		_flash(3)
		_appear(3)
		say("Keep up!")


func start_play() -> void:
	_run_to(_next(3))


func step(delta: float, _dist: float) -> void:
	st_t += delta
	_animate()
	match st:
		&"run":
			if flat(pony.global_position, _front(cur)) < 2.6:
				magic(0.5)
			# In she goes (or, held up on the way for any reason, in she goes anyway).
			if flat(pony.global_position, _front(cur)) < 0.8 or st_t > 4.0:
				_vanish(cur)
				st = &"open"
				st_t = 0.0
		&"open":
			if _through(cur):
				_follow()
			elif st_t > _window():
				st = &"shut"
				st_t = 0.0
				sound(&"delivery_thud", mirrors[cur])
				fail()
		&"shut":
			if st_t > 1.0 and not pony.visible:
				_appear(cur)
				pony_act(&"laugh")
			if st_t > 2.0:
				_run_to(cur)


## How long this glass stays open: a little less after every one you make.
func _window() -> float:
	return open_len * (1.0 - 0.055 * hops) * (1.6 if eased else 1.0)


## You come out of another glass at the pace you went in, the lens turned with you.
func _follow() -> void:
	hops += 1
	var e := _next(cur)
	_flash(cur)
	_flash(e)
	var speed := maxf(player_speed(), 3.0)
	player.global_position = _front(e) + faces[e] * 0.7 + Vector3(0, 0.1, 0)
	if player is CharacterBody3D:
		(player as CharacterBody3D).velocity = faces[e] * speed
	var yaw := atan2(-faces[e].x, -faces[e].z)
	if player.has_method("face"):
		player.call("face", yaw)
	var r := _find_rig() if is_inside_tree() else null
	if r != null and r.has_method("reset_look"):
		r.call("reset_look", yaw)
	_appear(e, 2.6)
	if hops >= need:
		say("Okay! You got me.")
		win()
		return
	_run_to(_next(e))


## Any glass but `k`.
func _next(k: int) -> int:
	return (k + 1 + randi() % (MIRRORS - 1)) % MIRRORS


func _run_to(k: int) -> void:
	cur = k
	st = &"run"
	st_t = 0.0
	pony.visible = true
	pony_to(_front(k), HER_SPEED)


func reset_round() -> void:
	pass


func make_easier() -> void:
	pass


func can_act() -> bool:
	return false


func bot(want_win: bool) -> Dictionary:
	if not _set_up or phase != &"play":
		return {}
	if not want_win:
		return {"to": player.global_position}
	if st == &"run":
		# On her tail, not through a glass that is still shut.
		return {"to": _front(cur) + faces[cur] * 1.4, "look": _front(cur) + Vector3(0, 1, 0)}
	if st == &"open":
		return {"to": mirrors[cur] - faces[cur] * 0.6, "look": mirrors[cur] + Vector3(0, 1, 0)}
	return {"to": _front(cur) + faces[cur] * 2.0}


# --- pieces ---------------------------------------------------------------------------

func _front(i: int) -> Vector3:
	return on_ground(mirrors[i] + faces[i] * 0.5)


## Are you at glass `i`, inside its frame, and going in (not strolling past it)?
func _through(i: int) -> bool:
	var rel := player.global_position - mirrors[i]
	rel.y = 0.0
	var deep := rel.dot(faces[i])
	if deep > 0.7 or deep < -0.8 or (rel - faces[i] * deep).length() > 0.95:
		return false
	var v: Vector3 = player.get(&"velocity") if player is CharacterBody3D else Vector3.ZERO
	v.y = 0.0
	return v.dot(-faces[i]) > 0.8


func _build_mirror(at: Vector3, face: Vector3) -> void:
	var root := model(&"mirror", at, 1.0, face)
	var g := part(&"mirror_glass", root)
	tint(g, GLASS, 0.15)
	glass.append(g)
	# The ripple: a ring of light spreading over the glass.
	var w := glow_sprite(&"ring", Vector3.ZERO, 1.0, RIPPLE)
	w.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	w.reparent(root, false)
	w.position = Vector3(0, 1.35, 0.1)
	w.visible = false
	waves.append(w)


## In dots, over a moment (shaders/dither.gdshaderinc): switched whole, a mirror as tall as she is blinked (2026-12-25).
var _shows: Array[float] = []
func _aside(i: int, on: bool) -> void:
	while _shows.size() < MIRRORS:
		_shows.append(1.0)
	var want := 0.0 if on else 1.0
	if _shows[i] == want:
		return
	_shows[i] = move_toward(_shows[i], want, get_physics_process_delta_time() / 0.2)
	var root := glass[i].get_parent() as Node3D
	root.visible = _shows[i] > 0.0
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		m.set_instance_shader_parameter(&"dither_fade", _shows[i])


## An open glass burns bright and its ring of light draws in as it closes; the rest are glass.
func _animate() -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	for i in MIRRORS:
		# The one you just flew out of stands between you and the lens: it steps aside until the
		# lens has come round its front.
		if cam != null:
			var rel := cam.global_position - mirrors[i]
			_aside(i, rel.dot(faces[i]) < 0.3 and flat(cam.global_position, mirrors[i]) < 4.0)
		var on := i == cur and st == &"open" and phase == &"play"
		var w := waves[i]
		w.visible = on
		if on:
			var left := clampf(1.0 - st_t / _window(), 0.0, 1.0)
			w.scale = Vector3(0.25 + 0.95 * left, 0.35 + 1.3 * left, 1.0)
			w.modulate.a = 1.0
			tint(glass[i], RIPPLE, 0.6 + 0.5 * left + 0.15 * sin(t * 12.0))
		else:
			tint(glass[i], GLASS, 0.15)


func _flash(k: int) -> void:
	sound(&"sparkle", mirrors[k])
	for j in 2:
		var r := glow_sprite(&"ring", mirrors[k] + faces[k] * 0.15 + Vector3(0, 1.35, 0), 1.0, RIPPLE)
		var tw := r.create_tween()
		tw.tween_interval(0.12 * j)
		tw.tween_property(r, "scale", Vector3.ONE * 3.0, 0.5).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(r, "modulate:a", 0.0, 0.5)
		tw.tween_callback(r.queue_free)


func _vanish(k: int) -> void:
	pony.visible = false
	pony_to(pony.global_position, 1.0)
	pony.global_position = on_ground(mirrors[k] - faces[k] * 0.8)
	_flash(k)


## Out of glass `k`, `ahead` metres clear of it.
func _appear(k: int, ahead := 0.5) -> void:
	pony.global_position = on_ground(_front(k) + faces[k] * ahead)
	pony.visible = true
	pony_face(pony.global_position + faces[k])
	magic(0.7, [], true)
	pony_act(&"hop")
